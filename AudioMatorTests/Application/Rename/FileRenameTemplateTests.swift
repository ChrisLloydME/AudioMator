import XCTest
@testable import AudioMator

nonisolated final class FileRenameTemplateTests: XCTestCase {
    func testTemplateParserSplitsLiteralsAndKnownFields() {
        let document = FileRenameTemplateDocument(rawValue: "{{trackNumber}} - {{artist}} - {{title}}")

        XCTAssertEqual(
            document.segments,
            [
                .field(.trackNumberText),
                .literal(" - "),
                .field(.artist),
                .literal(" - "),
                .field(.title)
            ]
        )
        XCTAssertTrue(document.containsFieldSegments)
    }

    func testUnknownAndUnterminatedPlaceholdersAreReported() {
        let document = FileRenameTemplateDocument(rawValue: "{{artist}} - {{unknown}} - {{title}}")

        XCTAssertEqual(
            document.segments,
            [
                .field(.artist),
                .literal(" - {{unknown}} - "),
                .field(.title)
            ]
        )
        XCTAssertEqual(document.unknownPlaceholderNames, ["unknown"])
        XCTAssertFalse(document.hasUnterminatedPlaceholder)

        let unterminated = FileRenameTemplateDocument(rawValue: "{{artist}} - {{title")
        XCTAssertTrue(unterminated.hasUnterminatedPlaceholder)
    }

    @MainActor
    func testRenamePlanSanitizesInvalidFilenameCharactersAndPreservesExtension() {
        let fileURL = URL(fileURLWithPath: "/tmp/source.mp3")
        let file = AudioFileTestFactory.make(
            url: fileURL,
            title: "Track/Name: Mix",
            artist: "Artist",
            fileFingerprint: AudioFileTestFactory.fingerprint(for: fileURL)
        )

        let plan = makeFileRenamePlan(template: "{{artist}} - {{title}}", targetFiles: [file])

        XCTAssertEqual(plan.rows.count, 1)
        XCTAssertEqual(plan.rows[0].previewName, "Artist - Track-Name- Mix.mp3")
        XCTAssertEqual(plan.rows[0].status, .ready)
        XCTAssertEqual(plan.operations.count, 1)
    }

    @MainActor
    func testRenamePlanRejectsInvalidTemplatesAndOverlongNames() {
        let fileURL = URL(fileURLWithPath: "/tmp/source.mp3")
        let file = AudioFileTestFactory.make(
            url: fileURL,
            title: String(repeating: "a", count: 253),
            fileFingerprint: AudioFileTestFactory.fingerprint(for: fileURL)
        )

        let unknown = makeFileRenamePlan(template: "{{titel}}", targetFiles: [file])
        XCTAssertEqual(unknown.validationMessage, "“{{titel}}” isn't a supported field. Choose a field from the available list.")
        XCTAssertFalse(unknown.canApply)

        let oversizedTemplate = makeFileRenamePlan(
            template: String(repeating: "a", count: maximumFileRenameTemplateUTF8ByteCount + 1),
            targetFiles: [file]
        )
        XCTAssertEqual(oversizedTemplate.validationMessage, "This filename template is too long. Shorten it before continuing.")
        XCTAssertTrue(oversizedTemplate.rows.isEmpty)
        XCTAssertFalse(oversizedTemplate.canApply)

        let overlongName = makeFileRenamePlan(template: "{{title}}", targetFiles: [file])
        XCTAssertEqual(overlongName.rows.first?.status, .nameTooLong)
        XCTAssertTrue(overlongName.operations.isEmpty)
        XCTAssertFalse(overlongName.canApply)
    }

    @MainActor
    func testRenamePlanRejectsAFileWhoseIdentityCannotBeCaptured() {
        let file = AudioFileTestFactory.make(
            url: URL(fileURLWithPath: "/tmp/missing-audiomator-file.mp3"),
            title: "Renamed",
            includeDefaultFileFingerprint: false
        )

        let plan = makeFileRenamePlan(template: "{{title}}", targetFiles: [file])

        XCTAssertEqual(plan.rows.first?.status, .sourceUnavailable)
        XCTAssertTrue(plan.operations.isEmpty)
        XCTAssertFalse(plan.canApply)
    }

    @MainActor
    func testRenamePlanDetectsDestinationSymlinkToSourceAndDanglingSymlinkAsExistingFile() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorRenameSymlink-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: directory) }

        let sourceURL = directory.appendingPathComponent("source.flac")
        try Data("audio".utf8).write(to: sourceURL)
        let aliasURL = directory.appendingPathComponent("alias.flac")
        try FileManager.default.createSymbolicLink(at: aliasURL, withDestinationURL: sourceURL)
        let danglingURL = directory.appendingPathComponent("dangling.flac")
        try FileManager.default.createSymbolicLink(
            at: danglingURL,
            withDestinationURL: directory.appendingPathComponent("missing-target.flac")
        )

        let fingerprint = try AudioFileFingerprint.capture(at: sourceURL)

        let aliasFile = AudioFileTestFactory.make(
            url: sourceURL,
            title: "alias",
            fileFingerprint: fingerprint
        )
        let aliasPlan = makeFileRenamePlan(template: "{{title}}", targetFiles: [aliasFile])
        XCTAssertEqual(aliasPlan.rows.first?.status, .existingFile)
        XCTAssertTrue(aliasPlan.operations.isEmpty)
        XCTAssertFalse(aliasPlan.canApply)

        let danglingFile = AudioFileTestFactory.make(
            url: sourceURL,
            title: "dangling",
            fileFingerprint: fingerprint
        )
        let danglingPlan = makeFileRenamePlan(template: "{{title}}", targetFiles: [danglingFile])
        XCTAssertEqual(danglingPlan.rows.first?.status, .existingFile)
        XCTAssertTrue(danglingPlan.operations.isEmpty)
        XCTAssertFalse(danglingPlan.canApply)

        let unchangedFile = AudioFileTestFactory.make(
            url: sourceURL,
            title: "source",
            fileFingerprint: fingerprint
        )
        let unchangedPlan = makeFileRenamePlan(template: "{{title}}", targetFiles: [unchangedFile])
        XCTAssertEqual(unchangedPlan.rows.first?.status, .unchanged)

        let caseEditFile = AudioFileTestFactory.make(
            url: sourceURL,
            title: "Source",
            fileFingerprint: fingerprint
        )
        let caseEditPlan = makeFileRenamePlan(template: "{{title}}", targetFiles: [caseEditFile])
        XCTAssertEqual(caseEditPlan.rows.first?.status, .ready)
        XCTAssertEqual(caseEditPlan.operations.count, 1)
    }

    @MainActor
    func testRenamePlanEnforcesMaximumEntryCountAndMapsTooManyEntriesMessage() {
        let count = RenameJournalFormat.maximumEntryCount + 1
        let files: [AudioFile] = (0..<count).map { index in
            let url = URL(fileURLWithPath: "/tmp/rename-cap/src-\(index).mp3")
            return AudioFileTestFactory.make(
                url: url,
                title: "dest-\(index)",
                fileFingerprint: AudioFileTestFactory.fingerprint(for: url)
            )
        }

        let plan = makeFileRenamePlan(template: "{{title}}", targetFiles: files)
        XCTAssertNotNil(plan.validationMessage)
        XCTAssertTrue(plan.operations.isEmpty)
        XCTAssertFalse(plan.canApply)

        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: TagLibAudioMetadataPipeline())
        let rejectionMessage = viewModel.renamePreflightRejectionMessage(.invalidPlan(.tooManyEntries))
        XCTAssertTrue(
            rejectionMessage.contains("\(RenameJournalFormat.maximumEntryCount)")
                || rejectionMessage.contains("4,096"),
            "Expected batch limit message, got \(rejectionMessage)"
        )
        XCTAssertFalse(rejectionMessage.contains("Close and reopen"))
    }

    @MainActor
    func testRenameCommitSurfacesDirectoryBarrierUnsupportedWarning() async throws {
        let sourceURL = try MetadataTestTokens.makeFixtureCopy(fileExtension: "mp3")
        let directory = sourceURL.deletingLastPathComponent()
        let journalDirectory = directory.appendingPathComponent("journal", isDirectory: true)
        try FileManager.default.createDirectory(at: journalDirectory, withIntermediateDirectories: true)
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: sourceURL) }

        let pipeline = TagLibAudioMetadataPipeline()
        let file = try await pipeline.loadAudioFile(at: sourceURL, id: UUID())

        let unsupportedSyncFS = BarrierUnsupportedRenameFileSystem()
        let journal = LocalRenameJournalStore(directoryURL: journalDirectory)
        let viewModel = AudioViewModelTestFactory.make(
            metadataPipeline: pipeline,
            renameFileSystem: unsupportedSyncFS,
            renameJournalStore: journal,
            writableFixtures: [file]
        )
        viewModel.mergeQuickImportFiles([file])

        let plan = makeFileRenamePlan(template: "renamed-barrier", targetFiles: [file])
        XCTAssertTrue(plan.canApply)

        let result = await viewModel.renameFiles(using: plan)
        XCTAssertEqual(result.renamed, 1)
        XCTAssertNil(result.failureMessage)
        XCTAssertEqual(result.warnings.count, 1)
        XCTAssertTrue(
            result.warnings.first?.contains("durability sync") == true,
            "Expected durability sync warning, got \(result.warnings)"
        )
        XCTAssertEqual(viewModel.metadataWriteHUD?.style, MetadataWriteHUDStyle.warning)
        XCTAssertEqual(viewModel.metadataWriteHUD?.title, "Files Renamed with Warnings")

        // The committed manifest must be retained for explicit user acknowledgement
        // rather than deleted immediately when directory fsync is unsupported.
        let retainedManifests = journal.loadManifests().manifests
        XCTAssertEqual(retainedManifests.count, 1)
        let retained = try XCTUnwrap(retainedManifests.first)
        XCTAssertEqual(retained.phase, .committed)
        XCTAssertTrue(retained.diagnostics.contains(RenameJournalDiagnosticCode.directoryBarrierUnsupported.rawValue))

        XCTAssertEqual(viewModel.renameJournalRecovery.operations.count, 1)
        let presentation = try XCTUnwrap(viewModel.renameJournalRecovery.operations.first)
        XCTAssertFalse(presentation.isPrepared)
        XCTAssertFalse(presentation.canRestore)
        XCTAssertFalse(presentation.canAuthorizeAndRestore)
        XCTAssertTrue(presentation.canAcknowledge)
        XCTAssertTrue(presentation.phaseTitle.contains("Durability Unverified"))
        XCTAssertTrue(presentation.statusTitle.contains("durability sync"))

        // Simulated restart with the retained committed manifest: it must not install
        // mutation blocks, must not trigger rollback, and must remain explicitly removable.
        let destinationURL = directory.appendingPathComponent("renamed-barrier.mp3")
        let restartedViewModel = AudioViewModelTestFactory.make(
            metadataPipeline: pipeline,
            renameFileSystem: unsupportedSyncFS,
            renameJournalStore: journal
        )
        await restartedViewModel.refreshRenameJournalRecovery(presentStartupWarning: true)
        XCTAssertFalse(restartedViewModel.isRenameJournalBlocked(url: destinationURL))
        XCTAssertEqual(restartedViewModel.metadataWriteHUD?.title, "Saved Rename Record Needs Review")
        XCTAssertEqual(restartedViewModel.renameJournalRecovery.operations.count, 1)
        let restartedOp = try XCTUnwrap(restartedViewModel.renameJournalRecovery.operations.first)
        XCTAssertFalse(restartedOp.isPrepared)
        XCTAssertFalse(restartedOp.canRestore)
        XCTAssertTrue(restartedOp.canAcknowledge)

        let ackResult = await restartedViewModel.acknowledgeRenameJournalOperation(id: restartedOp.id)
        guard case .success = ackResult else {
            return XCTFail("Expected explicit acknowledgement to remove retained barrier record, got \(ackResult)")
        }
        XCTAssertTrue(journal.loadManifests().manifests.isEmpty)
        XCTAssertTrue(restartedViewModel.renameJournalRecovery.operations.isEmpty)
        XCTAssertTrue(FileManager.default.fileExists(atPath: destinationURL.path))
    }
}

private nonisolated final class BarrierUnsupportedRenameFileSystem: RenameFileSystem, @unchecked Sendable {
    private let base = LocalRenameFileSystem()

    func fileExists(at url: URL) -> Bool { base.fileExists(at: url) }
    func fingerprint(at url: URL) throws -> AudioFileFingerprint { try base.fingerprint(at: url) }
    func entryIdentity(at url: URL) throws -> RenameEntryIdentity { try base.entryIdentity(at: url) }
    func entryIdentityIfPresent(at url: URL) throws -> RenameEntryIdentity? {
        try base.entryIdentityIfPresent(at: url)
    }
    func linkTarget(at url: URL) -> String? { base.linkTarget(at: url) }
    func volumeIdentifier(forDirectoryAt url: URL) -> String? { base.volumeIdentifier(forDirectoryAt: url) }
    func volumeSupportsExclusiveRename(forDirectoryAt url: URL) throws -> Bool {
        try base.volumeSupportsExclusiveRename(forDirectoryAt: url)
    }
    func openDirectory(at url: URL) throws -> RenameDirectoryHandle { try base.openDirectory(at: url) }
    func directoryIdentity(_ handle: RenameDirectoryHandle) throws -> RenameDirectoryIdentity {
        try base.directoryIdentity(handle)
    }
    func authorizedPathStillIdentifiesDirectory(_ handle: RenameDirectoryHandle) -> Bool {
        base.authorizedPathStillIdentifiesDirectory(handle)
    }
    func entryIdentity(named name: String, in handle: RenameDirectoryHandle) throws -> RenameEntryIdentity? {
        try base.entryIdentity(named: name, in: handle)
    }
    func actualEntryName(inDirectoryAt url: URL, matching name: String) throws -> String? {
        try base.actualEntryName(inDirectoryAt: url, matching: name)
    }
    func exclusiveMove(named sourceName: String, to destinationName: String, in handle: RenameDirectoryHandle) throws {
        try base.exclusiveMove(named: sourceName, to: destinationName, in: handle)
    }
    func syncDirectory(_ handle: RenameDirectoryHandle) throws {
        throw RenameFileSystemError.directorySyncUnsupported
    }
}
