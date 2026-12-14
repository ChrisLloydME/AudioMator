import XCTest
@testable import AudioMator

nonisolated final class MetadataRawValuePresentationTests: XCTestCase {
    @MainActor
    func testElementTextShowsEmbeddedLineBreakWithoutCreatingAnotherElement() {
        XCTAssertEqual(
            MetadataRawValueDisplay.elementText("line one\nline two"),
            "line one\u{23CE}\nline two"
        )
    }

    @MainActor
    func testCompactElementTextKeepsOneLineForListRows() {
        XCTAssertEqual(
            MetadataRawValueDisplay.compactElementText("line one\r\nline two\rline three"),
            "line one \u{23CE} line two \u{23CE} line three"
        )
    }

    @MainActor
    func testJoinedLabelIsDisplayOnlyAndPreservesElementOrder() {
        XCTAssertEqual(MetadataRawValueDisplay.joinedLabel(["Alpha", "Beta"]), "Alpha\nBeta")
        XCTAssertEqual(MetadataRawValueDisplay.joinedLabel([]), MetadataRawValueDisplay.noValuesPlaceholder)
    }

    @MainActor
    func testElementLabelUsesExplicitEmptyValuePlaceholder() {
        XCTAssertEqual(MetadataRawValueDisplay.elementLabel(""), MetadataRawValueDisplay.emptyValuePlaceholder)
        XCTAssertEqual(MetadataRawValueDisplay.elementLabel("A"), "A")
    }

    @MainActor
    func testDraftChangesDistinguishMissingKeyEmptyArrayAndBlankElement() {
        let targetID = UUID()
        let changes = MetadataEditorDraftChanges.changes(
            original: [targetID: ["MISSING_TO_EMPTY": ["x"], "BLANK": ["x"], "KEEP": ["same"]]],
            draft: [targetID: ["MISSING_TO_EMPTY": [], "BLANK": [""], "KEEP": ["same"], "NEW_KEY": []]],
            targetIDs: [targetID]
        )

        XCTAssertEqual(changes.map(\.key), ["BLANK", "MISSING_TO_EMPTY", "NEW_KEY"])
        XCTAssertEqual(
            changes.first { $0.key == "MISSING_TO_EMPTY" }?.afterValues,
            [],
            "An empty array is an existing key with no values, not a missing key"
        )
        XCTAssertEqual(changes.first { $0.key == "BLANK" }?.afterValues, [""])
        XCTAssertEqual(
            changes.first { $0.key == "NEW_KEY" }?.beforeValues,
            nil,
            "A missing key must remain distinguishable from an empty array"
        )
        XCTAssertFalse(changes.contains { $0.key == "KEEP" }, "Unchanged arrays never produce a change")
    }

    @MainActor
    func testDraftChangesEncodeDeleteFieldAsNilAfterValues() {
        let targetID = UUID()
        let changes = MetadataEditorDraftChanges.changes(
            original: [targetID: ["COMMENT": ["Delete me"]]],
            draft: [targetID: [:]],
            targetIDs: [targetID]
        )

        XCTAssertEqual(changes.count, 1)
        XCTAssertEqual(changes.first?.key, "COMMENT")
        XCTAssertEqual(changes.first?.beforeValues, ["Delete me"])
        XCTAssertNil(changes.first?.afterValues)
    }

    @MainActor
    func testDraftChangesKeepReorderingAndDuplicatesAsChanges() {
        let targetID = UUID()
        let changes = MetadataEditorDraftChanges.changes(
            original: [targetID: ["GENRE": ["A", "B", "B"]]],
            draft: [targetID: ["GENRE": ["B", "A", "B"]]],
            targetIDs: [targetID]
        )

        XCTAssertEqual(changes.count, 1)
        XCTAssertEqual(changes.first?.afterValues, ["B", "A", "B"])
        XCTAssertFalse(changes.first?.isNoOp == true)
    }

    @MainActor
    func testMetadataDumpSessionCancelsObsoleteReadAndIgnoresLateCompletion() async throws {
        let session = MetadataDumpSession()
        let firstFile = AudioFileTestFactory.makeDisplayOnly(url: URL(fileURLWithPath: "/tmp/am039-first.mp3"))
        let secondFile = AudioFileTestFactory.makeDisplayOnly(url: URL(fileURLWithPath: "/tmp/am039-second.mp3"))

        var firstContinuation: CheckedContinuation<String, Never>?
        var firstSawCancellation = false

        session.present(files: [firstFile]) { _ in
            let text = await withTaskCancellationHandler {
                await withCheckedContinuation { continuation in
                    firstContinuation = continuation
                }
            } onCancel: {
                Task { @MainActor in
                    firstSawCancellation = true
                }
            }
            return text
        }
        XCTAssertTrue(session.isPresented)
        XCTAssertEqual(session.text, "Loading metadata…")

        let deadline = ContinuousClock.now.advanced(by: .seconds(2))
        while firstContinuation == nil, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        XCTAssertNotNil(firstContinuation)

        // Close first dump and reopen for second file before the first read returns.
        session.dismiss()
        XCTAssertFalse(session.isPresented)

        session.present(files: [secondFile]) { _ in
            "Dump for second file"
        }
        let publishDeadline = ContinuousClock.now.advanced(by: .seconds(2))
        while session.text != "Dump for second file", ContinuousClock.now < publishDeadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        XCTAssertEqual(session.text, "Dump for second file")

        // Now resolve the stale first read; it must not overwrite the second dump.
        firstContinuation?.resume(returning: "Stale dump for first file")
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertTrue(firstSawCancellation, "Dismissing/superseding the dump must cancel the older read task")
        XCTAssertEqual(session.text, "Dump for second file")
    }
}
