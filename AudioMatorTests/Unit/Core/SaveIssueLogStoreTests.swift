import Foundation
import XCTest
@testable import AudioMator

nonisolated final class SaveIssueLogStoreTests: XCTestCase {
    @MainActor
    func testSuccessSummaryDoesNotCreateLogEntry() {
        let store = SaveIssueLogStore(fileURL: temporaryLogURL(), limit: 10)
        var summary = BatchMetadataOperationSummary(totalTargets: 1)
        summary.succeeded = 1

        store.record(summary: summary)

        XCTAssertTrue(store.entries.isEmpty)
    }

    @MainActor
    func testWarningSummaryCreatesPersistentLogEntry() {
        let url = temporaryLogURL()
        let store = SaveIssueLogStore(fileURL: url, limit: 10)
        let date = Date(timeIntervalSince1970: 1_789_000_000)
        var summary = BatchMetadataOperationSummary(totalTargets: 2)
        summary.succeeded = 2
        summary.warningIssues = [
            BatchMetadataWriteIssue(fileName: "one.flac", messages: ["Reload failed."])
        ]

        store.record(summary: summary, date: date)

        XCTAssertEqual(store.entries.count, 1)
        XCTAssertEqual(store.entries[0].title, "Changes Saved with Warnings")
        XCTAssertEqual(store.entries[0].operation, .write)
        XCTAssertEqual(store.entries[0].severity, .warning)
        XCTAssertEqual(store.entries[0].issues[0].fileName, "one.flac")
        XCTAssertEqual(store.entries[0].issues[0].messages, ["Reload failed."])

        let reloadedStore = SaveIssueLogStore(fileURL: url, limit: 10)
        XCTAssertEqual(reloadedStore.entries, store.entries)
    }

    @MainActor
    func testFailureSummaryCreatesFailureLogEntry() {
        let store = SaveIssueLogStore(fileURL: temporaryLogURL(), limit: 10)
        var summary = BatchMetadataOperationSummary(totalTargets: 2)
        summary.failureIssues = [
            BatchMetadataWriteIssue(fileName: "bad.flac", messages: ["Permission denied."])
        ]

        store.record(summary: summary)

        XCTAssertEqual(store.entries.count, 1)
        XCTAssertEqual(store.entries[0].title, "Changes Couldn’t Be Saved")
        XCTAssertEqual(store.entries[0].severity, .failure)
        XCTAssertEqual(store.entries[0].issues[0].messages, ["Permission denied."])
    }

    @MainActor
    func testMixedSummaryKeepsFailureAndWarningIssues() {
        let store = SaveIssueLogStore(fileURL: temporaryLogURL(), limit: 10)
        var summary = BatchMetadataOperationSummary(totalTargets: 2)
        summary.succeeded = 1
        summary.failureIssues = [
            BatchMetadataWriteIssue(fileName: "failed.flac", messages: ["Permission denied."])
        ]
        summary.warningIssues = [
            BatchMetadataWriteIssue(fileName: "warning.flac", messages: ["Reload failed."])
        ]

        store.record(summary: summary)

        XCTAssertEqual(store.entries.count, 1)
        XCTAssertEqual(store.entries[0].severity, .warning)
        XCTAssertEqual(
            store.entries[0].issues.map(\.fileName),
            ["failed.flac", "warning.flac"]
        )
    }

    @MainActor
    func testBatchClearSummaryPresentedByViewModelCreatesLogEntry() {
        let store = SaveIssueLogStore(fileURL: temporaryLogURL(), limit: 10)
        let viewModel = AudioViewModelTestFactory.make(
            metadataPipeline: TagLibAudioMetadataPipeline(),
            saveIssueLogStore: store
        )
        var summary = BatchMetadataOperationSummary(totalTargets: 1, operation: .clear)
        summary.failureIssues = [
            BatchMetadataWriteIssue(fileName: "bad.flac", messages: ["Permission denied."])
        ]

        viewModel.presentBatchMetadataOperationSummary(summary)

        XCTAssertEqual(store.entries.count, 1)
        XCTAssertEqual(store.entries[0].operation, .clear)
        XCTAssertEqual(store.entries[0].title, "Metadata Couldn’t Be Cleared")
    }

    @MainActor
    func testLogLimitKeepsNewestEntries() {
        let store = SaveIssueLogStore(fileURL: temporaryLogURL(), limit: 2)

        for index in 1...3 {
            store.recordSingleIssue(
                title: "Changes Couldn’t Be Saved",
                subtitle: "file-\(index).flac\nDenied.",
                fileName: "file-\(index).flac",
                messages: ["Denied."],
                severity: .failure,
                date: Date(timeIntervalSince1970: TimeInterval(index))
            )
        }

        XCTAssertEqual(store.entries.map { $0.issues[0].fileName }, ["file-3.flac", "file-2.flac"])
    }

    @MainActor
    func testCorruptLogIsQuarantinedBeforeBeingReplaced() throws {
        let url = temporaryLogURL()
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let corruptData = Data("not a save issue log".utf8)
        try corruptData.write(to: url)
        let store = SaveIssueLogStore(fileURL: url, limit: 10)

        XCTAssertTrue(store.entries.isEmpty)
        let quarantineURL = url.appendingPathExtension("corrupt")
        XCTAssertTrue(FileManager.default.fileExists(atPath: quarantineURL.path))
        XCTAssertEqual(try Data(contentsOf: quarantineURL), corruptData)
    }

    @MainActor
    func testRepeatedCorruptionPreservesEachUnreadableLog() throws {
        let url = temporaryLogURL()
        let directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let first = Data("first damaged history".utf8)
        let second = Data("second damaged history".utf8)
        try first.write(to: url)
        _ = SaveIssueLogStore(fileURL: url)
        try second.write(to: url)
        let store = SaveIssueLogStore(fileURL: url)
        store.recordSingleIssue(title: "Failed", subtitle: "Failure", fileName: "a.flac", messages: ["Denied"], severity: .failure)
        let backups = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.contains(".corrupt") }
        XCTAssertEqual(backups.count, 2)
        XCTAssertEqual(Set(try backups.map { try Data(contentsOf: $0) }), Set([first, second]))
        XCTAssertEqual(SaveIssueLogStore(fileURL: url).entries.count, 1)
    }

    @MainActor
    func testUnwritableLogDoesNotTrapOrLoseInMemoryEntries() {
        let store = SaveIssueLogStore(
            fileURL: URL(fileURLWithPath: "/dev/null/AudioMator/SaveIssueLog.json"),
            limit: 10
        )

        store.recordSingleIssue(
            title: "Changes Couldn’t Be Saved",
            subtitle: "one.flac\nDenied.",
            fileName: "one.flac",
            messages: ["Denied."],
            severity: .failure
        )

        XCTAssertEqual(store.entries.count, 1)
    }

    @MainActor
    func testClearPreservesEntriesAndReportsErrorWhenDiskUpdateFails() throws {
        let url = temporaryLogURL()
        let directory = url.deletingLastPathComponent()
        addTeardownBlock {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: directory.path)
            try? FileManager.default.removeItem(at: directory)
        }

        let store = SaveIssueLogStore(fileURL: url, limit: 10)
        store.recordSingleIssue(
            title: "Changes Couldn’t Be Saved",
            subtitle: "locked.flac\nDenied.",
            fileName: "locked.flac",
            messages: ["Denied."],
            severity: .failure
        )
        XCTAssertEqual(store.entries.count, 1)

        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: directory.path)
        let failedClear = store.clear()
        XCTAssertFalse(failedClear)
        XCTAssertEqual(store.entries.count, 1, "Failed clear must retain in-memory entries")
        XCTAssertNotNil(store.lastClearErrorMessage)
        XCTAssertEqual(SaveIssueLogStore(fileURL: url, limit: 10).entries.count, 1)

        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: directory.path)
        let succeededClear = store.clear()
        XCTAssertTrue(succeededClear)
        XCTAssertTrue(store.entries.isEmpty)
        XCTAssertNil(store.lastClearErrorMessage)
        XCTAssertTrue(SaveIssueLogStore(fileURL: url, limit: 10).entries.isEmpty)
    }

    private func temporaryLogURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorTests-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("SaveIssueLog.json")
    }
}
