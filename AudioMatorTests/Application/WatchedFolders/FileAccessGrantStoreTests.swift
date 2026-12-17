import Foundation
import XCTest
@testable import AudioMator

nonisolated final class FileAccessGrantStoreTests: XCTestCase {
    @MainActor
    func testCorruptGrantCollectionIsQuarantinedAndCannotBeSilentlyOverwritten() throws {
        let suiteName = "FileAccessGrantStoreCorruptionTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let corruptData = Data("not-json".utf8)
        defaults.set(corruptData, forKey: "fileAccessGrantRecords")

        let store = FileAccessGrantStore(userDefaults: defaults)
        XCTAssertTrue(store.loadGrants().isEmpty)
        XCTAssertEqual(store.loadState, .corrupt)
        XCTAssertEqual(defaults.data(forKey: "fileAccessGrantRecords.corruptBackup"), corruptData)

        XCTAssertFalse(store.saveGrants([]))
        XCTAssertEqual(defaults.data(forKey: "fileAccessGrantRecords"), corruptData)
    }

    @MainActor
    func testSaveWithoutPriorLoadStillProtectsCorruptGrantCollection() throws {
        let suiteName = "FileAccessGrantStorePreflightCorruptionTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let corruptData = Data([0xFF, 0x00, 0x7F])
        defaults.set(corruptData, forKey: "fileAccessGrantRecords")

        let store = FileAccessGrantStore(userDefaults: defaults)
        XCTAssertFalse(store.saveGrants([]))
        XCTAssertEqual(store.loadState, .corrupt)
        XCTAssertEqual(defaults.data(forKey: "fileAccessGrantRecords"), corruptData)
        XCTAssertEqual(defaults.data(forKey: "fileAccessGrantRecords.corruptBackup"), corruptData)
    }

    @MainActor
    func testViewModelSurfacesCorruptBookmarkCollections() throws {
        let suiteName = "BookmarkCollectionWarningTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(Data("bad grants".utf8), forKey: "fileAccessGrantRecords")
        defaults.set(Data("bad folders".utf8), forKey: "watchedFolderRecords")

        let viewModel = makeViewModel(defaults: defaults)

        XCTAssertEqual(viewModel.bookmarkPersistenceWarnings.count, 2)
        XCTAssertTrue(viewModel.fileAccessGrants.isEmpty)
        XCTAssertTrue(viewModel.watchedFolders.isEmpty)
    }

    @MainActor
    func testGrantRoundTripsAsPersistentFolderBookmark() throws {
        let suiteName = "FileAccessGrantStoreTests-\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return XCTFail("Could not create isolated defaults.")
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let folderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorFileAccessGrant-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let store = FileAccessGrantStore(userDefaults: defaults)
        let grant = try store.makeGrant(from: folderURL)
        store.saveGrants([grant])

        let restoredGrants = FileAccessGrantStore(userDefaults: defaults).loadGrants()

        XCTAssertEqual(restoredGrants.count, 1)
        XCTAssertEqual(restoredGrants.first?.id, grant.id)
        XCTAssertEqual(restoredGrants.first?.url.standardizedFileURL, folderURL.standardizedFileURL)
    }

    @MainActor
    func testStaleGrantBookmarkIsRefreshedAndPersisted() throws {
        let suiteName = "FileAccessGrantStoreStaleBookmarkTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let rootURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorFileAccessGrant-Stale-\(UUID().uuidString)", isDirectory: true)
        let originalURL = rootURL.appendingPathComponent("Original", isDirectory: true)
        try FileManager.default.createDirectory(at: originalURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: rootURL) }

        // Moving the folder makes its bookmark stale. Loading must resolve the
        // new location and rewrite the stored bookmark, not just refresh the
        // in-memory value.
        let staleBookmarkData = try originalURL.bookmarkData(
            options: [],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        let record = FileAccessGrantRecord(
            id: UUID(),
            displayName: "Original",
            bookmarkData: staleBookmarkData
        )
        defaults.set(try JSONEncoder().encode([record]), forKey: "fileAccessGrantRecords")
        let movedURL = rootURL.appendingPathComponent("Moved", isDirectory: true)
        try FileManager.default.moveItem(at: originalURL, to: movedURL)

        // Confirm the scenario really produced a stale bookmark before relying on it.
        let staleResolution = try resolveBookmark(staleBookmarkData)
        XCTAssertTrue(staleResolution.isStale)
        XCTAssertEqual(staleResolution.url.standardizedFileURL, movedURL.standardizedFileURL)

        let store = FileAccessGrantStore(userDefaults: defaults)
        let restoredGrants = store.loadGrants()

        XCTAssertEqual(store.loadState, .loaded)
        XCTAssertEqual(restoredGrants.map(\.id), [record.id])
        XCTAssertEqual(restoredGrants.first?.url.standardizedFileURL, movedURL.standardizedFileURL)
        XCTAssertEqual(restoredGrants.first?.displayName, "Original")

        let persistedData = try XCTUnwrap(defaults.data(forKey: "fileAccessGrantRecords"))
        let persistedRecords = try JSONDecoder().decode([FileAccessGrantRecord].self, from: persistedData)
        let persistedRecord = try XCTUnwrap(persistedRecords.first)
        XCTAssertEqual(persistedRecord.id, record.id)
        XCTAssertNotEqual(persistedRecord.bookmarkData, staleBookmarkData)
        let refreshedBookmark = try resolveBookmark(persistedRecord.bookmarkData)
        XCTAssertFalse(refreshedBookmark.isStale)
        XCTAssertEqual(refreshedBookmark.url.standardizedFileURL, movedURL.standardizedFileURL)

        // The persisted bookmark is current, so reloading must not rewrite it again.
        let reloadedStore = FileAccessGrantStore(userDefaults: defaults)
        XCTAssertEqual(reloadedStore.loadGrants().map(\.id), [record.id])
        XCTAssertEqual(defaults.data(forKey: "fileAccessGrantRecords"), persistedData)
    }

    @MainActor
    func testSavingRemainingGrantsRemovesDeletedGrant() throws {
        let suiteName = "FileAccessGrantStoreTests-\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return XCTFail("Could not create isolated defaults.")
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let firstFolderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorFileAccessGrant-\(UUID().uuidString)", isDirectory: true)
        let secondFolderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorFileAccessGrant-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: firstFolderURL, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: secondFolderURL, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: firstFolderURL)
            try? FileManager.default.removeItem(at: secondFolderURL)
        }

        let store = FileAccessGrantStore(userDefaults: defaults)
        let firstGrant = try store.makeGrant(from: firstFolderURL)
        let secondGrant = try store.makeGrant(from: secondFolderURL)
        store.saveGrants([firstGrant, secondGrant])

        store.saveGrants([secondGrant])

        let restoredGrants = FileAccessGrantStore(userDefaults: defaults).loadGrants()
        XCTAssertEqual(restoredGrants.map(\.id), [secondGrant.id])
    }

    @MainActor
    func testViewModelRemovalUpdatesPublishedAndPersistedGrants() throws {
        let suiteName = "FileAccessGrantStoreTests-\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return XCTFail("Could not create isolated defaults.")
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let firstFolderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorFileAccessGrant-\(UUID().uuidString)", isDirectory: true)
        let secondFolderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorFileAccessGrant-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: firstFolderURL, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: secondFolderURL, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: firstFolderURL)
            try? FileManager.default.removeItem(at: secondFolderURL)
        }

        let fileAccessGrantStore = FileAccessGrantStore(userDefaults: defaults)
        let firstGrant = try fileAccessGrantStore.makeGrant(from: firstFolderURL)
        let secondGrant = try fileAccessGrantStore.makeGrant(from: secondFolderURL)
        fileAccessGrantStore.saveGrants([firstGrant, secondGrant])
        let viewModel = makeViewModel(defaults: defaults)

        viewModel.removeFileAccessGrant(id: firstGrant.id)

        XCTAssertEqual(viewModel.fileAccessGrants.map(\.id), [secondGrant.id])
        XCTAssertEqual(
            FileAccessGrantStore(userDefaults: defaults).loadGrants().map(\.id),
            [secondGrant.id]
        )
    }

    @MainActor
    func testViewModelRemovesMultipleSelectedGrantsTogether() throws {
        let suiteName = "FileAccessGrantStoreTests-\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return XCTFail("Could not create isolated defaults.")
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let folderURLs = (0..<3).map { index in
            FileManager.default.temporaryDirectory
                .appendingPathComponent("AudioMatorFileAccessGrant-\(index)-\(UUID().uuidString)", isDirectory: true)
        }
        for folderURL in folderURLs {
            try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        }
        defer {
            for folderURL in folderURLs {
                try? FileManager.default.removeItem(at: folderURL)
            }
        }

        let fileAccessGrantStore = FileAccessGrantStore(userDefaults: defaults)
        let grants = try folderURLs.map(fileAccessGrantStore.makeGrant)
        fileAccessGrantStore.saveGrants(grants)
        let viewModel = makeViewModel(defaults: defaults)

        viewModel.removeFileAccessGrants(ids: [grants[0].id, grants[2].id])

        XCTAssertEqual(viewModel.fileAccessGrants.map(\.id), [grants[1].id])
        XCTAssertEqual(
            FileAccessGrantStore(userDefaults: defaults).loadGrants().map(\.id),
            [grants[1].id]
        )
    }

    @MainActor
    func testViewModelIgnoresRemovalOfUnknownGrant() throws {
        let suiteName = "FileAccessGrantStoreTests-\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return XCTFail("Could not create isolated defaults.")
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let folderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorFileAccessGrant-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let fileAccessGrantStore = FileAccessGrantStore(userDefaults: defaults)
        let grant = try fileAccessGrantStore.makeGrant(from: folderURL)
        fileAccessGrantStore.saveGrants([grant])
        let viewModel = makeViewModel(defaults: defaults)

        viewModel.removeFileAccessGrant(id: UUID())

        XCTAssertEqual(viewModel.fileAccessGrants.map(\.id), [grant.id])
        XCTAssertEqual(
            FileAccessGrantStore(userDefaults: defaults).loadGrants().map(\.id),
            [grant.id]
        )
    }

    @MainActor
    func testStrictSecurityScopedPolicyRejectsUnscopedFallbackOnCreateAndResolve() throws {
        let suiteName = "FileAccessGrantStoreStrictScopeTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let folderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorStrictGrant-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folderURL) }

        var unscopedCreateCalled = false
        var unscopedResolveCalled = false
        let failingScopedCoder = BookmarkCoder(
            createScopedBookmarkData: { _ in throw CocoaError(.fileWriteNoPermission) },
            createUnscopedBookmarkData: { url in
                unscopedCreateCalled = true
                return try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
            },
            resolveScopedBookmarkData: { _ in throw CocoaError(.fileReadNoPermission) },
            resolveUnscopedBookmarkData: { data in
                unscopedResolveCalled = true
                var isStale = false
                let url = try URL(
                    resolvingBookmarkData: data,
                    options: [.withoutUI],
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                return (url, isStale)
            }
        )

        let strictGrantStore = FileAccessGrantStore(
            userDefaults: defaults,
            securityScopePolicy: .securityScopedOnly,
            bookmarkCoder: failingScopedCoder
        )
        XCTAssertThrowsError(try strictGrantStore.makeGrant(from: folderURL))
        XCTAssertFalse(unscopedCreateCalled)

        let unscopedBookmark = try folderURL.bookmarkData(
            options: [],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        let record = FileAccessGrantRecord(
            id: UUID(),
            displayName: "Audio Library",
            bookmarkData: unscopedBookmark
        )
        defaults.set(try JSONEncoder().encode([record]), forKey: "fileAccessGrantRecords")

        let strictWatchStore = WatchedFolderStore(
            userDefaults: defaults,
            securityScopePolicy: .securityScopedOnly,
            bookmarkCoder: failingScopedCoder
        )
        let watchedRecord = WatchedFolderRecord(
            id: UUID(),
            displayName: "Watched Music",
            bookmarkData: unscopedBookmark
        )
        defaults.set(try JSONEncoder().encode([watchedRecord]), forKey: "watchedFolderRecords")

        let viewModel = AudioViewModel(
            watchedFolderStore: strictWatchStore,
            fileAccessGrantStore: strictGrantStore,
            metadataPipeline: TagLibAudioMetadataPipeline(),
            saveIssueLogStore: AudioViewModelTestFactory.makeIssueLogStore(),
            conflictPolicyDefaults: defaults
        )

        XCTAssertFalse(unscopedResolveCalled)
        XCTAssertTrue(viewModel.fileAccessGrants.isEmpty)
        XCTAssertTrue(viewModel.watchedFolders.isEmpty)
        XCTAssertEqual(strictGrantStore.unresolvedRecordCount, 1)
        XCTAssertEqual(strictWatchStore.unresolvedRecordCount, 1)
        XCTAssertEqual(viewModel.bookmarkPersistenceWarnings.count, 2)
        XCTAssertTrue(viewModel.bookmarkPersistenceWarnings.contains { $0.contains("Watched Music") })
        XCTAssertTrue(viewModel.bookmarkPersistenceWarnings.contains { $0.contains("Audio Library") })

        // Saving while unresolved records exist retains the original records instead of deleting them.
        XCTAssertTrue(strictGrantStore.saveGrants([]))
        let persistedGrantData = try XCTUnwrap(defaults.data(forKey: "fileAccessGrantRecords"))
        let persistedGrants = try JSONDecoder().decode([FileAccessGrantRecord].self, from: persistedGrantData)
        XCTAssertEqual(persistedGrants.map(\.id), [record.id])
    }

    @MainActor
    func testStrictSecurityScopedPolicyRejectsRealUnscopedBookmarkWithoutFallback() throws {
        let suiteName = "FileAccessGrantStoreRealUnscopedTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let folderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorRealUnscoped-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folderURL) }

        let unscopedBookmark = try folderURL.bookmarkData(
            options: [],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        let record = WatchedFolderRecord(
            id: UUID(),
            displayName: "Legacy Unscoped",
            bookmarkData: unscopedBookmark
        )
        defaults.set(try JSONEncoder().encode([record]), forKey: "watchedFolderRecords")

        let strictStore = WatchedFolderStore(
            userDefaults: defaults,
            securityScopePolicy: .securityScopedOnly
        )
        XCTAssertTrue(strictStore.loadFolders().isEmpty)
        XCTAssertEqual(strictStore.unresolvedRecordCount, 1)
        XCTAssertEqual(strictStore.unresolvedDisplayNames, ["Legacy Unscoped"])
    }

    @MainActor
    func testReauthorizationAndForgetRetireUnresolvedBookmarksAcrossReloads() throws {
        let suite = "AudioMatorBookmarkRetirement-\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Reauthorized")
        let goodData = Data([1])
        let badData = Data([0])
        let coder = BookmarkCoder(
            createScopedBookmarkData: { _ in goodData },
            createUnscopedBookmarkData: { _ in throw CocoaError(.fileReadNoPermission) },
            resolveScopedBookmarkData: { data in
                guard data == goodData else { throw CocoaError(.fileReadNoPermission) }
                return (url, false)
            },
            resolveUnscopedBookmarkData: { _ in throw CocoaError(.fileReadNoPermission) }
        )
        let forgottenID = UUID()
        defaults.set(try JSONEncoder().encode([
            WatchedFolderRecord(id: UUID(), displayName: "Previous name", bookmarkData: badData,
                                lastKnownPath: url.standardizedFileURL.path),
            WatchedFolderRecord(id: forgottenID, displayName: "Other", bookmarkData: badData)
        ]), forKey: "watchedFolderRecords")
        defaults.set(try JSONEncoder().encode([
            FileAccessGrantRecord(id: UUID(), displayName: FileManager.default.displayName(atPath: url.path),
                                  bookmarkData: badData)
        ]), forKey: "fileAccessGrantRecords")

        let watch = WatchedFolderStore(userDefaults: defaults, bookmarkCoder: coder)
        let access = FileAccessGrantStore(userDefaults: defaults, bookmarkCoder: coder)
        XCTAssertTrue(watch.loadFolders().isEmpty)
        XCTAssertTrue(access.loadGrants().isEmpty)
        let folder = try watch.makeFolder(from: url)
        let grant = try access.makeGrant(from: url)
        XCTAssertTrue(watch.saveFolders([folder], reauthorizing: [folder.id]))
        XCTAssertTrue(access.saveGrants([grant], reauthorizing: [grant.id]))
        XCTAssertEqual(watch.unresolvedBookmarks.map(\.id), [forgottenID])
        XCTAssertTrue(access.unresolvedBookmarks.isEmpty)

        let reopenedWatch = WatchedFolderStore(userDefaults: defaults, bookmarkCoder: coder)
        let reopenedAccess = FileAccessGrantStore(userDefaults: defaults, bookmarkCoder: coder)
        let folders = reopenedWatch.loadFolders()
        XCTAssertEqual(folders.map(\.id), [folder.id])
        XCTAssertEqual(reopenedAccess.loadGrants().map(\.id), [grant.id])
        XCTAssertTrue(reopenedAccess.unresolvedBookmarks.isEmpty)
        XCTAssertTrue(reopenedWatch.saveFolders(folders, forgetting: forgottenID))
        XCTAssertEqual(reopenedWatch.loadFolders().map(\.id), [folder.id])
        XCTAssertTrue(reopenedWatch.unresolvedBookmarks.isEmpty)
    }

    private func resolveBookmark(_ bookmarkData: Data) throws -> (url: URL, isStale: Bool) {
        var isStale = false
        do {
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: [.withSecurityScope, .withoutUI],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            return (url, isStale)
        } catch {
            var fallbackIsStale = false
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: [.withoutUI],
                relativeTo: nil,
                bookmarkDataIsStale: &fallbackIsStale
            )
            return (url, fallbackIsStale)
        }
    }

    @MainActor
    private func makeViewModel(defaults: UserDefaults) -> AudioViewModel {
        AudioViewModel(
            watchedFolderStore: WatchedFolderStore(userDefaults: defaults),
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: TagLibAudioMetadataPipeline(),
            saveIssueLogStore: AudioViewModelTestFactory.makeIssueLogStore(),
            conflictPolicyDefaults: defaults
        )
    }
}
