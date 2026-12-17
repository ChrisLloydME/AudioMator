import TagLibAudioMetadata
import XCTest
@testable import AudioMator

nonisolated final class InspectorDirtyStateTests: XCTestCase {
    @MainActor
    private func model(_ files: [AudioFile]) -> AudioViewModel {
        let vm = AudioViewModelTestFactory.make(metadataPipeline: TagLibAudioMetadataPipeline())
        vm.mergeQuickImportFiles(files)
        vm.setSelectedAudioIDs(Set(files.map(\.id)))
        return vm
    }

    @MainActor
    func testReenteringEverySharedBatchValueDoesNotBecomeDirty() {
        let files = ["a", "b"].map { name in
            AudioFileTestFactory.make(url: URL(fileURLWithPath: "/tmp/dirty-\(name).m4a"),
                title: "Shared", album: "Album", track: 7, trackTotal: 12,
                disc: 2, discTotal: 3, trackNumberText: "07 / 12", discNumberText: "02 / 03")
        }
        let vm = model(files)
        for field in MultiFileEditableTextField.allCases {
            vm.cancelEditing()
            let original = vm.multiEdit!.text(for: field)
            vm.multiEdit?.setText(original, for: field)
            XCTAssertFalse(vm.hasUnsavedInspectorChanges, "Same value for \(field)")
        }
    }

    @MainActor
    func testBatchEditThenRevertDoesNotRequestDiscardConfirmation() {
        let vm = model(["a", "b"].map { name in
            AudioFileTestFactory.make(url: URL(fileURLWithPath: "/tmp/revert-\(name).m4a"), album: "Shared")
        })
        vm.multiEdit?.setText("Changed", for: .album)
        XCTAssertTrue(vm.hasUnsavedInspectorChanges)
        vm.multiEdit?.setText("Shared", for: .album)
        var confirmations = 0
        var transitions = 0
        ContentView.confirmInspectorDiscard(
            using: vm,
            suppressesDiscardWarning: false,
            requestDiscardConfirmation: { _ in confirmations += 1 },
            action: { transitions += 1 }
        )
        XCTAssertEqual(confirmations, 0)
        XCTAssertEqual(transitions, 1)
    }

    @MainActor
    func testBatchChoosingExistingAdvisoryAndRemovingAbsentArtworkAreClean() {
        let vm = model(["a", "b"].map { name in
            AudioFileTestFactory.make(url: URL(fileURLWithPath: "/tmp/advisory-\(name).m4a"), contentAdvisory: .clean)
        })
        vm.multiEdit?.explicitEditState = .set(.clean)
        XCTAssertFalse(vm.hasUnsavedInspectorChanges)
        vm.multiEdit?.setArtworkEditAction(.remove)
        XCTAssertFalse(vm.hasUnsavedInspectorChanges)
        vm.multiEdit?.explicitEditState = .set(.explicit)
        XCTAssertTrue(vm.hasUnsavedInspectorChanges)
    }

    @MainActor
    func testMixedBlankIsAnExplicitClearAndStillRequiresConfirmation() {
        let vm = model([AudioFileTestFactory.make(url: URL(fileURLWithPath: "/tmp/mixed-a.m4a"), title: "A"),
                        AudioFileTestFactory.make(url: URL(fileURLWithPath: "/tmp/mixed-b.m4a"), title: "B")])
        XCTAssertFalse(vm.hasUnsavedInspectorChanges)
        vm.multiEdit?.setText("", for: .title)
        XCTAssertTrue(vm.hasUnsavedInspectorChanges, "Mixed placeholder must not hide explicit clears")
        vm.cancelEditing()
        XCTAssertFalse(vm.hasUnsavedInspectorChanges)
    }

    @MainActor
    func testUnchangedSplitNumberBindingPreservesStoredRepresentation() {
        let file = AudioFileTestFactory.make(track: 7, trackTotal: 12, disc: 2, discTotal: 3,
                                            trackNumberText: "07 / 12", discNumberText: "02 / 03")
        var edit = SingleFileEditModel(from: file)
        edit.setTrackNumberFieldText(edit.trackNumberFieldText)
        edit.setTrackTotalFieldText(edit.trackTotalFieldText)
        edit.setDiscNumberFieldText(edit.discNumberFieldText)
        edit.setDiscTotalFieldText(edit.discTotalFieldText)
        XCTAssertEqual(edit.trackNumberText, file.trackNumberText)
        XCTAssertEqual(edit.discNumberText, file.discNumberText)
        XCTAssertFalse(edit.hasUnsavedChanges(comparedTo: file))
        edit.setTrackNumberFieldText("8")
        XCTAssertTrue(edit.hasUnsavedChanges(comparedTo: file))
        edit.setTrackNumberFieldText("07")
        XCTAssertFalse(edit.hasUnsavedChanges(comparedTo: file), "Undo restores the displayed component intent")
        edit.setDiscTotalFieldText("4")
        XCTAssertTrue(edit.hasUnsavedChanges(comparedTo: file))
        edit.setDiscTotalFieldText("03")
        XCTAssertFalse(edit.hasUnsavedChanges(comparedTo: file))
        edit.setTrackNumberFieldText("7")
        XCTAssertTrue(edit.hasUnsavedChanges(comparedTo: file), "Changed zero-padding remains text intent")
    }

    @MainActor
    func testRemovingAlreadyAbsentContainerValueIsCleanButFalseAndZeroArePresent() {
        let files = ["a", "b"].map { name in
            AudioFileTestFactory.make(url: URL(fileURLWithPath: "/tmp/container-\(name).m4a"))
        }
        let vm = model(files)
        vm.multiEdit?.setContainerValue(.text(""), for: .tvShow)
        XCTAssertFalse(vm.hasUnsavedInspectorChanges)
        vm.multiEdit?.setContainerValue(.boolean(false), for: .itunesGapless)
        XCTAssertTrue(vm.hasUnsavedInspectorChanges)
        vm.cancelEditing()
        vm.multiEdit?.setContainerValue(.integer(0), for: .tvSeason)
        XCTAssertTrue(vm.hasUnsavedInspectorChanges)
        var edit = SingleFileEditModel(from: files[0])
        edit.containerValues[.tvShow] = .text("")
        XCTAssertFalse(edit.hasUnsavedChanges(comparedTo: files[0]))
    }

    @MainActor
    func testCleanReloadFollowsNewBaselineButDirtyReloadRetainsDraft() {
        let file = AudioFileTestFactory.make(title: "Original")
        let vm = model([file])
        vm.replaceLoadedFile(AudioFileTestFactory.make(id: file.id, url: file.url, title: "External"))
        XCTAssertEqual(vm.edit?.title, "External")
        XCTAssertFalse(vm.hasUnsavedInspectorChanges)
        vm.edit?.title = "Draft"
        vm.replaceLoadedFile(AudioFileTestFactory.make(id: file.id, url: file.url, title: "External again"))
        XCTAssertEqual(vm.edit?.title, "Draft")
        XCTAssertTrue(vm.hasUnsavedInspectorChanges)
    }
    @MainActor
    func testDirtyDraftRetainsCapturedBaselineAcrossPassivePublication() {
        let file = AudioFileTestFactory.make(
            url: URL(fileURLWithPath: "/tmp/f3b-passive.m4a"),
            title: "Original"
        )
        let vm = model([file])
        vm.edit?.title = "Dirty"
        let capturedSnapshotID = vm.inspectorDraft?.baselinesByID[file.id]?.snapshotID

        vm.mergeQuickImportFiles([
            AudioFileTestFactory.make(id: file.id, url: file.url, title: "External")
        ])

        XCTAssertEqual(vm.edit?.title, "Dirty")
        XCTAssertEqual(vm.inspectorDraft?.baselinesByID[file.id]?.snapshotID, capturedSnapshotID)
        XCTAssertTrue(vm.hasUnsavedInspectorChanges)
    }

    @MainActor
    func testDirtyDraftPruneCreatesPendingReviewAndSuspendsSave() {
        let file = AudioFileTestFactory.make(
            url: URL(fileURLWithPath: "/tmp/f3b-prune.m4a"),
            title: "Original"
        )
        let vm = model([file])
        vm.edit?.title = "Dirty"

        vm.removeQuickImportFile(id: file.id)

        XCTAssertTrue(vm.selectedAudioIDs.isEmpty)
        XCTAssertNotNil(vm.inspectorPendingReview)
        XCTAssertTrue(vm.isInspectorSaveSuspended)
        XCTAssertEqual(vm.edit?.title, "Dirty")

        vm.discardInspectorPendingReview()
        XCTAssertNil(vm.inspectorPendingReview)
        XCTAssertFalse(vm.hasUnsavedInspectorChanges)
    }

    @MainActor
    func testClearingMalformedZeroValuedNumberComponentPopulatesExplicitComponentRemovals() throws {
        let file = AudioFileTestFactory.make(
            url: URL(fileURLWithPath: "/tmp/malformed.mp3"),
            track: 0,
            trackTotal: 12,
            disc: 0,
            discTotal: 0,
            trackNumberText: "A1/12",
            discNumberText: "B2/xyz"
        )
        var edit = SingleFileEditModel(from: file)
        edit.setTrackNumberFieldText("")
        let trackPayload = MetadataEditPayload(edit, comparedTo: file)
        XCTAssertEqual(trackPayload.explicitComponentRemovals, [.track])
        XCTAssertEqual(trackPayload.requestedFields, [.track])
        let trackProjection = try TagLibAudioMetadataPipeline().projectMetadataWrite(
            .semantic(trackPayload),
            fileExtension: "mp3"
        )
        XCTAssertTrue(trackProjection.isExecutable)
        XCTAssertFalse(trackProjection.isNoOp)

        edit.setDiscNumberFieldText("")
        edit.setDiscTotalFieldText("")
        let bothPayload = MetadataEditPayload(edit, comparedTo: file)
        XCTAssertEqual(bothPayload.explicitComponentRemovals, [.track, .disc, .discTotal])
        XCTAssertEqual(bothPayload.requestedFields, [.track, .disc, .discTotal])
    }

    @MainActor
    func testLeadingZeroInspectorSavePersistsFormattedSpellingOnTextContainers() async throws {
        let bundle = Bundle(for: Self.self)
        let pipeline = TagLibAudioMetadataPipeline()

        for ext in ["mp3", "flac"] {
            let source = try XCTUnwrap(
                bundle.url(forResource: "testAudioFile", withExtension: ext, subdirectory: "Fixtures/Audio")
                    ?? bundle.url(forResource: "testAudioFile", withExtension: ext)
            )
            let directory = FileManager.default.temporaryDirectory
                .appendingPathComponent("AudioMatorLeadingZero-\(ext)-\(UUID().uuidString)", isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            addTeardownBlock { try? FileManager.default.removeItem(at: directory) }
            let url = directory.appendingPathComponent("leading-zero.\(ext)")
            try FileManager.default.copyItem(at: source, to: url)
            _ = try TagLibMetadataManager.applyMetadataPatch(
                MetadataPatch(numberText: MetadataNumberTextPatch(trackNumberText: "7/12")),
                to: url
            )

            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            XCTAssertEqual(file.trackNumberText, "7/12", ext)
            var edit = SingleFileEditModel(from: file)
            edit.setTrackNumberFieldText("07")
            XCTAssertTrue(edit.hasUnsavedChanges(comparedTo: file), ext)

            let payload = MetadataEditPayload(edit, comparedTo: file)
            XCTAssertEqual(payload.requestedFields, [.track], ext)
            let projection = try pipeline.projectMetadataWrite(.semantic(payload), fileExtension: ext)
            XCTAssertTrue(projection.isExecutable, ext)
            XCTAssertFalse(projection.isNoOp, ext)

            let writeResult = try pipeline.writeMetadata(
                payload,
                to: url,
                expectedVersion: try XCTUnwrap(file.metadataFileVersion)
            )
            XCTAssertTrue(writeResult.warnings.isEmpty, "\(ext) unexpected warnings: \(writeResult.warnings)")

            let reloaded = try await pipeline.loadAudioFile(at: url, id: file.id)
            XCTAssertEqual(reloaded.track, 7, ext)
            XCTAssertEqual(reloaded.trackTotal, 12, ext)
            XCTAssertEqual(reloaded.trackNumberText, "07/12", ext)

            // Removing leading zero back to "7" must also persist.
            var unpadEdit = SingleFileEditModel(from: reloaded)
            unpadEdit.setTrackNumberFieldText("7")
            let unpadPayload = MetadataEditPayload(unpadEdit, comparedTo: reloaded)
            XCTAssertEqual(unpadPayload.requestedFields, [.track], ext)
            _ = try pipeline.writeMetadata(
                unpadPayload,
                to: url,
                expectedVersion: try XCTUnwrap(reloaded.metadataFileVersion)
            )
            let unpadded = try await pipeline.loadAudioFile(at: url, id: file.id)
            XCTAssertEqual(unpadded.trackNumberText, "7/12", ext)
        }
    }

    @MainActor
    func testLeadingZeroInspectorSaveReportsContainerNormalizationOnMP4() async throws {
        let bundle = Bundle(for: Self.self)
        let source = try XCTUnwrap(
            bundle.url(forResource: "testAudioFile", withExtension: "m4a", subdirectory: "Fixtures/Audio")
                ?? bundle.url(forResource: "testAudioFile", withExtension: "m4a")
        )
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorLeadingZeroMP4-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("leading-zero.m4a")
        try FileManager.default.copyItem(at: source, to: url)
        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(fields: [.track: .integer(7), .trackTotal: .integer(12)]),
            to: url
        )

        let pipeline = TagLibAudioMetadataPipeline()
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        var edit = SingleFileEditModel(from: file)
        edit.setTrackNumberFieldText("07")
        let payload = MetadataEditPayload(edit, comparedTo: file)
        XCTAssertEqual(payload.requestedFields, [.track])

        let writeResult = try pipeline.writeMetadata(
            payload,
            to: url,
            expectedVersion: try XCTUnwrap(file.metadataFileVersion)
        )
        XCTAssertFalse(
            writeResult.warnings.isEmpty,
            "MP4 numeric-only storage should report container normalization when padded text is requested"
        )

        let reloaded = try await pipeline.loadAudioFile(at: url, id: file.id)
        XCTAssertEqual(reloaded.track, 7)
        XCTAssertEqual(reloaded.trackTotal, 12)
        XCTAssertEqual(reloaded.trackNumberText, "7/12")
    }

    @MainActor
    func testNoOpDirtyInspectorSaveRejectsInsteadOfReportingFakeSuccess() async throws {
        let bundle = Bundle(for: Self.self)
        let source = try XCTUnwrap(
            bundle.url(forResource: "testAudioFile", withExtension: "mp3", subdirectory: "Fixtures/Audio")
                ?? bundle.url(forResource: "testAudioFile", withExtension: "mp3")
        )
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorNoOpSave-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("noop-dirty.mp3")
        try FileManager.default.copyItem(at: source, to: url)

        let file = try await TagLibAudioMetadataPipeline().loadAudioFile(at: url, id: UUID())
        let vm = AudioViewModelTestFactory.make(
            metadataPipeline: NoOpProjectionPipeline(base: TagLibAudioMetadataPipeline()),
            writableFixtures: [file]
        )
        vm.mergeQuickImportFiles([file])
        vm.setSelectedAudioIDs([file.id])
        vm.edit?.title = file.title + " changed"
        XCTAssertTrue(vm.hasUnsavedInspectorChanges)

        vm.saveInspectorEdits()

        XCTAssertEqual(vm.metadataWriteHUD?.style, .failure)
        XCTAssertNotEqual(vm.metadataWriteHUD?.title, "Changes Saved")
        XCTAssertTrue(vm.hasUnsavedInspectorChanges, "Unsaved draft must remain intact when no writable change was produced")
    }
}

private struct NoOpProjectionPipeline: AudioMetadataPipeline {
    let base: TagLibAudioMetadataPipeline
    nonisolated var requiresTransactionalDirectoryAccess: Bool { false }
    nonisolated func loadAudioFile(at url: URL, id: UUID) async throws -> AudioFile {
        try await base.loadAudioFile(at: url, id: id)
    }
    nonisolated func conflictSnapshot(for url: URL) throws -> MetadataSnapshot {
        try base.conflictSnapshot(for: url)
    }
    nonisolated func metadataFileVersion(at url: URL) throws -> MetadataFileVersion {
        try base.metadataFileVersion(at: url)
    }
    nonisolated func rawMetadataDumpText(for url: URL) -> String? {
        base.rawMetadataDumpText(for: url)
    }
    nonisolated func rawMetadataValueMap(for url: URL) throws -> RawMetadataValueMap {
        try base.rawMetadataValueMap(for: url)
    }
    nonisolated func writeMetadata(
        _ edit: MetadataEditPayload,
        to url: URL,
        expectedVersion: MetadataFileVersion?
    ) throws -> AudioMetadataWriteResult {
        try base.writeMetadata(edit, to: url, expectedVersion: expectedVersion)
    }
    nonisolated func writeRawMetadataPatch(
        _ patch: RawMetadataPatch,
        to url: URL,
        expectedVersion: MetadataFileVersion?
    ) throws -> AudioMetadataWriteResult {
        try base.writeRawMetadataPatch(patch, to: url, expectedVersion: expectedVersion)
    }
    nonisolated func writeMetadata(
        _ edit: MetadataEditPayload,
        to url: URL,
        expectedVersion: MetadataFileVersion,
        expectedAudioContent: MetadataAudioContentIdentity
    ) throws -> AudioMetadataWriteResult {
        try base.writeMetadata(edit, to: url, expectedVersion: expectedVersion, expectedAudioContent: expectedAudioContent)
    }
    nonisolated func writeRawMetadataPatch(
        _ patch: RawMetadataPatch,
        to url: URL,
        expectedVersion: MetadataFileVersion,
        expectedAudioContent: MetadataAudioContentIdentity
    ) throws -> AudioMetadataWriteResult {
        try base.writeRawMetadataPatch(patch, to: url, expectedVersion: expectedVersion, expectedAudioContent: expectedAudioContent)
    }
    nonisolated func eraseAllMetadata(
        at url: URL,
        expectedVersion: MetadataFileVersion?
    ) throws -> AudioMetadataWriteResult {
        try base.eraseAllMetadata(at: url, expectedVersion: expectedVersion)
    }
    nonisolated func projectMetadataWrite(
        _ intent: ReviewedMetadataWrite.Intent,
        fileExtension: String
    ) throws -> MetadataWriteProjection {
        .noOp
    }
}
