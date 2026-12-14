import Foundation
import TagLibAudioMetadata
import XCTest
@testable import AudioMator

#if os(macOS)
nonisolated final class WatchedFolderRefreshOrderingTests: XCTestCase {
    @MainActor
    func testRescanCannotReplaceNewerMutationSnapshot() async throws {
        let applicationSupport = try XCTUnwrap(
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        )
        let rootURL = applicationSupport
            .appendingPathComponent("AudioMatorWatchedOrdering-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: rootURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: rootURL) }

        let fileURL = rootURL.appendingPathComponent("track.mp3")
        XCTAssertTrue(FileManager.default.createFile(atPath: fileURL.path, contents: Data()))

        let suiteName = "AudioMatorWatchedOrdering.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let folderStore = WatchedFolderStore(userDefaults: defaults)
        let folder = try folderStore.makeFolder(from: rootURL)
        folderStore.saveFolders([folder])

        let pipeline = GatedWatchedFolderPipeline()
        let logURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorWatchedOrdering-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: logURL) }
        let viewModel = AudioViewModel(
            watchedFolderStore: folderStore,
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: logURL),
            conflictPolicyDefaults: defaults
        )
        viewModel.setSidebarSelection(.watchedFolder(folder.id))
        viewModel.scheduleWatchedFolderRescan(for: folder.id, debounceMilliseconds: 0)

        let didLoadInitial = try await waitUntil {
            viewModel.files.count == 1 && viewModel.files.first?.title == "Old"
        }
        let directoryContents = (try? FileManager.default.contentsOfDirectory(atPath: rootURL.path)) ?? []
        XCTAssertTrue(
            didLoadInitial,
            "watchedFolders=\(viewModel.watchedFolders.count) files=\(viewModel.files.count) mode=\(viewModel.currentFileSourceMode) root=\(rootURL.path) resolved=\(viewModel.watchedFolders.first?.url.path ?? "nil") contents=\(directoryContents) readable=\(AudioFormatSupport.readableExtensions.contains("mp3")) status=\(String(describing: viewModel.directoryMonitoringStatuses))"
        )
        let old = try XCTUnwrap(viewModel.files.first)

        pipeline.prepareToBlockNextLoad()
        viewModel.scheduleWatchedFolderRescan(for: folder.id, debounceMilliseconds: 0)
        let didBlock = await pipeline.waitUntilBlocked()
        XCTAssertTrue(didBlock)

        let refreshed = AudioFileTestFactory.make(
            id: old.id,
            url: old.url,
            title: "New",
            fileFingerprint: old.fileFingerprint
        )
        XCTAssertTrue(viewModel.replaceLoadedFile(
            refreshed,
            refreshGeneration: viewModel.makeFileModelRefreshGeneration()
        ))
        pipeline.setCurrentTitle("New")
        await pipeline.release()
        let didReturn = await pipeline.waitUntilReturned()
        XCTAssertTrue(didReturn)

        // The aborted rescan may schedule a short retry; allow it to run and
        // confirm the newer mutation snapshot is still authoritative.
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(viewModel.files.first?.title, "New")
        XCTAssertEqual(viewModel.files.first?.id, old.id)
    }

    @MainActor
    func testRescanReusesUnchangedFilesAndReloadsOnlyChangedOnes() async throws {
        let applicationSupport = try XCTUnwrap(
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        )
        let rootURL = applicationSupport
            .appendingPathComponent("AudioMatorWatchedReuse-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: rootURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: rootURL) }

        let firstURL = rootURL.appendingPathComponent("a.mp3")
        let secondURL = rootURL.appendingPathComponent("b.mp3")
        try Data("first".utf8).write(to: firstURL)
        try Data("second".utf8).write(to: secondURL)

        let suiteName = "AudioMatorWatchedReuse.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let folderStore = WatchedFolderStore(userDefaults: defaults)
        let folder = try folderStore.makeFolder(from: rootURL)
        folderStore.saveFolders([folder])

        let pipeline = CountingWatchedFolderPipeline()
        let logURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorWatchedReuse-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: logURL) }
        let viewModel = AudioViewModel(
            watchedFolderStore: folderStore,
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: logURL),
            conflictPolicyDefaults: defaults
        )
        viewModel.setSidebarSelection(.watchedFolder(folder.id))

        let didLoadInitial = try await waitUntil { viewModel.files.count == 2 }
        XCTAssertTrue(didLoadInitial)
        XCTAssertEqual(pipeline.loadCount, 2)

        try Data("second changed".utf8).write(to: secondURL, options: .atomic)
        viewModel.scheduleWatchedFolderRescan(for: folder.id, debounceMilliseconds: 0)

        let didReload = try await waitUntil { pipeline.loadCount == 3 }
        XCTAssertTrue(didReload)
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(pipeline.loadCount, 3, "Only the changed file should be fully reloaded")
        XCTAssertEqual(viewModel.files.map(\.url.lastPathComponent).sorted(), ["a.mp3", "b.mp3"])
    }

    @MainActor
    func testRescanPreservesRecoveryAndSupersedesOlderDeferredReload() async throws {
        let rootURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: rootURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: rootURL) }
        let url = rootURL.appendingPathComponent("track.mp3")
        try Data("controlled fixture".utf8).write(to: url)
        let suite = "WatchedRecovery.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = WatchedFolderStore(userDefaults: defaults)
        let folder = try store.makeFolder(from: rootURL)
        store.saveFolders([folder])
        let pipeline = CountingWatchedFolderPipeline()
        let viewModel = AudioViewModel(watchedFolderStore: store,
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: rootURL.appendingPathComponent("issues.json")),
            conflictPolicyDefaults: defaults)
        viewModel.setSidebarSelection(.watchedFolder(folder.id))
        let loaded = try await waitUntil { viewModel.files.count == 1 }
        XCTAssertTrue(loaded)
        let original = try XCTUnwrap(viewModel.files.first)
        viewModel.flushPendingMetadataReloads()
        let stale = AudioFileTestFactory.make(id: original.id, url: url, title: "Deferred old")
        viewModel.replaceLoadedFile(stale, refreshGeneration: viewModel.makeFileModelRefreshGeneration(),
                                   deferVisibleRefresh: true)
        viewModel.scheduleWatchedFolderRescan(for: folder.id, debounceMilliseconds: 0)
        // The scan reuses the verified disk snapshot, which supersedes the deferred observation.
        let scanned = try await waitUntil { viewModel.loadedFile(withID: original.id)?.title == "track.mp3" }
        XCTAssertTrue(scanned)
        viewModel.flushPendingMetadataReloads()
        XCTAssertEqual(viewModel.files.first?.title, "track.mp3")

        viewModel.markFileRequiresRefresh(id: original.id)
        let previousRevision = viewModel.filesRevision
        viewModel.scheduleWatchedFolderRescan(for: folder.id, debounceMilliseconds: 0)
        let rescanned = try await waitUntil { viewModel.filesRevision != previousRevision }
        XCTAssertTrue(rescanned)
        XCTAssertTrue(try XCTUnwrap(viewModel.files.first).requiresMetadataRefreshBeforeWriting)
        XCTAssertNil(viewModel.files.first?.metadataFileVersion)
    }

    @MainActor
    func testFailedRescanDoesNotDiscardAcceptedPendingCommit() async throws {
        let rootURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: rootURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: rootURL) }
        let url = rootURL.appendingPathComponent("track.mp3")
        try Data("controlled fixture".utf8).write(to: url)
        let suite = "WatchedFailure.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = WatchedFolderStore(userDefaults: defaults)
        let folder = try store.makeFolder(from: rootURL)
        store.saveFolders([folder])
        let pipeline = CountingWatchedFolderPipeline()
        let viewModel = AudioViewModel(watchedFolderStore: store,
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults), metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: rootURL.appendingPathComponent("issues.json")),
            conflictPolicyDefaults: defaults)
        viewModel.setSidebarSelection(.watchedFolder(folder.id))
        let loaded = try await waitUntil { viewModel.files.count == 1 }
        XCTAssertTrue(loaded)
        let original = try XCTUnwrap(viewModel.files.first)
        viewModel.flushPendingMetadataReloads()
        let committed = AudioFileTestFactory.make(id: original.id, url: url, title: "Committed")
        viewModel.replaceLoadedFile(committed, refreshGeneration: viewModel.makeFileModelRefreshGeneration(),
                                   deferVisibleRefresh: true)
        // Force a full read instead of the unchanged-revision reuse path.
        pipeline.failReads()
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1_600_000_000)],
                                              ofItemAtPath: url.path)
        let previousRevision = viewModel.filesRevision
        viewModel.scheduleWatchedFolderRescan(for: folder.id, debounceMilliseconds: 0)
        let rescanned = try await waitUntil { viewModel.filesRevision != previousRevision }
        XCTAssertTrue(rescanned)
        viewModel.flushPendingMetadataReloads()
        XCTAssertEqual(viewModel.files.first?.title, "Committed")
    }

    @MainActor
    func testWatchedFolderRescanSyncsQuickImportAndAllowsStrictWriteOnDualMembershipFLAC() async throws {
        let rootURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorDualSourceFLAC-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: rootURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: rootURL) }

        let flacURL = rootURL.appendingPathComponent("dual.flac")
        try FileManager.default.copyItem(at: try bundledFLACFixtureURL(), to: flacURL)

        let suite = "AudioMatorDualSourceFLAC.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = WatchedFolderStore(userDefaults: defaults)
        let folder = try store.makeFolder(from: rootURL)
        store.saveFolders([folder])

        let pipeline = TagLibAudioMetadataPipeline()
        let viewModel = AudioViewModel(
            watchedFolderStore: store,
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: rootURL.appendingPathComponent("issues.json")),
            conflictPolicyDefaults: defaults
        )
        viewModel.mutationDirectoryAccessRequester = { _ in nil }

        // Deliver an admitted Quick Import read after a newer watched read of
        // the same entry. The import must keep its membership without
        // publishing the older observation.
        let importGeneration = viewModel.makeFileModelRefreshGeneration()
        let trackID = try XCTUnwrap(viewModel.prepareStableIDEntries(for: [flacURL]).first?.id)
        let oldImport = try await pipeline.loadAudioFile(at: flacURL, id: trackID)
        viewModel.setSidebarSelection(.watchedFolder(folder.id))
        let loadedWatched = try await waitUntil { viewModel.files.first?.id == trackID }
        XCTAssertTrue(loadedWatched)
        let watched = try XCTUnwrap(viewModel.files.first)
        XCTAssertGreaterThan(viewModel.fileModelRefreshGeneration(for: trackID), importGeneration)
        let requestID = UUID()
        let taskID = UUID()
        let generation = viewModel.quickImportGeneration
        let sequence = viewModel.quickImportBookkeeping.allocateSequence()
        let authorizationEpoch = viewModel.quickImportBookkeeping.leases.beginAuthorizationEpoch()
        viewModel.quickImportBookkeeping.requests[requestID] = QuickImportRequestState(
            requestID: requestID, sequence: sequence, generation: generation,
            refreshGeneration: importGeneration, taskID: taskID, authorizationEpoch: authorizationEpoch
        )
        let candidates = await AudioViewModel.prepareQuickImportCandidates(
            urls: [flacURL], requestID: requestID, sequence: sequence,
            provider: viewModel.quickImportEnvironment.identityProvider
        )
        let admitted = viewModel.admitQuickImportCandidates(candidates, requestID: requestID, generation: generation)
        let entry = try XCTUnwrap(admitted.first)
        let input = AudioFileLoadInput(
            index: 0, url: entry.candidate.identity.operationalURL, id: trackID, previousFile: nil,
            expected: QuickImportObservationExpectation(
                operationalURL: entry.candidate.identity.operationalURL,
                canonicalPath: entry.candidate.identity.canonicalPath,
                entryIdentity: entry.candidate.identity.fileIdentity
            )
        )
        viewModel.publishQuickImportBatch(
            [AudioFileLoadOutcome(input: input, file: oldImport, failureReason: nil)],
            admitted: admitted, requestID: requestID, generation: generation, refreshGeneration: importGeneration
        )
        viewModel.finishQuickImportRequest(requestID: requestID, taskID: taskID, generation: generation, cancelled: false)
        XCTAssertEqual(viewModel.quickImportFiles.map(\.snapshotID), [watched.snapshotID])
        let v1Fingerprint = try XCTUnwrap(viewModel.quickImportFiles.first?.fileFingerprint)

        // A disjoint progressive import must do one membership lookup and
        // update no watched rows. The watched file remains in the index.
        let unrelated = try MetadataTestTokens.makeFixtureCopy()
        defer { MetadataTestTokens.removeFixtureCopy(at: unrelated) }
        let beforeDisjointImport = viewModel.quickImportDiagnostics().metrics
        viewModel.setSidebarSelection(.quickImport)
        viewModel.importQuickFiles(from: [unrelated])
        let loadedUnrelated = try await waitUntil { viewModel.quickImportFiles.count == 2 }
        XCTAssertTrue(loadedUnrelated)
        let afterDisjointImport = viewModel.quickImportDiagnostics().metrics
        XCTAssertEqual(afterDisjointImport.watchedObservationLookups, beforeDisjointImport.watchedObservationLookups + 1)
        XCTAssertEqual(afterDisjointImport.watchedObservationRowsUpdated, beforeDisjointImport.watchedObservationRowsUpdated)
        viewModel.setSidebarSelection(.watchedFolder(folder.id))
        XCTAssertEqual(viewModel.files.map(\.id), [trackID])

        // Mutate the real FLAC externally on disk so disk advances to V2.
        _ = try pipeline.writeRawMetadataPatch(
            RawMetadataPatch(valuesToSet: ["TITLE": ["External V2"]]),
            to: flacURL,
            expectedVersion: nil
        )

        // Rescan the watched folder while Quick Import still holds V1.
        viewModel.scheduleWatchedFolderRescan(for: folder.id, debounceMilliseconds: 0)
        let rescannedToV2 = try await waitUntil {
            viewModel.files.first?.title == "External V2"
        }
        XCTAssertTrue(rescannedToV2)

        let freshWatchedFile = try XCTUnwrap(viewModel.files.first)
        XCTAssertNotEqual(freshWatchedFile.fileFingerprint, v1Fingerprint)
        XCTAssertEqual(
            viewModel.committedFile(withID: trackID)?.fileFingerprint,
            freshWatchedFile.fileFingerprint,
            "committedFile(withID:) must reflect the fresh watched-folder observation even when Quick Import also holds the file"
        )
        XCTAssertEqual(
            viewModel.quickImportFilesByID[trackID]?.title,
            "External V2",
            "Quick Import membership must stay synchronized with the accepted watched-folder observation"
        )
        XCTAssertTrue(viewModel.quickImportDiagnostics().consistencyIssues.isEmpty)

        // Strict write built from the fresh watched-folder review must succeed on disk.
        viewModel.setSelectedAudioIDs([trackID])
        let capture = try XCTUnwrap(viewModel.captureConfirmedSelectionAction())
        viewModel.executeConfirmedCreateMuseAmpIDs(capture)

        let finishedStrictWrite = try await waitUntil {
            viewModel.metadataSaveProgress == nil
                && (viewModel.committedFile(withID: trackID)?.comment.contains("\"albumID\"") == true)
        }
        XCTAssertTrue(finishedStrictWrite, "Strict write against fresh watched-folder review should succeed")

        let reloadedFromDisk = try await pipeline.loadAudioFile(at: flacURL, id: trackID)
        XCTAssertEqual(reloadedFromDisk.title, "External V2")
        XCTAssertTrue(reloadedFromDisk.comment.contains("\"albumID\""))
        XCTAssertTrue(reloadedFromDisk.comment.contains("\"trackID\""))

        // A stopped folder must lose its reverse-index entries. Reimporting a
        // previously shared track must not update any removed watched row.
        viewModel.removeWatchedFolders(ids: [folder.id])
        let beforeReimport = viewModel.quickImportDiagnostics().metrics
        viewModel.mergeQuickImportFiles([reloadedFromDisk])
        let afterReimport = viewModel.quickImportDiagnostics().metrics
        XCTAssertEqual(afterReimport.watchedObservationLookups, beforeReimport.watchedObservationLookups + 1)
        XCTAssertEqual(afterReimport.watchedObservationRowsUpdated, beforeReimport.watchedObservationRowsUpdated)
    }

    @MainActor
    func testWatchedFolderRescanSyncsOverlappingWatchedFoldersAndAllowsStrictWrite() async throws {
        let parentURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorOverlapWatched-\(UUID().uuidString)", isDirectory: true)
        let childURL = parentURL.appendingPathComponent("Album", isDirectory: true)
        try FileManager.default.createDirectory(at: childURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: parentURL) }

        let flacURL = childURL.appendingPathComponent("overlap.flac")
        try FileManager.default.copyItem(at: try bundledFLACFixtureURL(), to: flacURL)

        let suite = "AudioMatorOverlapWatched.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = WatchedFolderStore(userDefaults: defaults)
        let parentFolder = try store.makeFolder(from: parentURL)
        let childFolder = try store.makeFolder(from: childURL)
        store.saveFolders([parentFolder, childFolder])

        let pipeline = TagLibAudioMetadataPipeline()
        let viewModel = AudioViewModel(
            watchedFolderStore: store,
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: parentURL.appendingPathComponent("issues.json")),
            conflictPolicyDefaults: defaults
        )
        viewModel.mutationDirectoryAccessRequester = { _ in nil }

        // Ensure both folders complete their initial scan of V1.
        viewModel.setSidebarSelection(.watchedFolder(parentFolder.id))
        let loadedParent = try await waitUntil { viewModel.files.count == 1 }
        XCTAssertTrue(loadedParent)
        let trackID = try XCTUnwrap(viewModel.files.first?.id)

        viewModel.setSidebarSelection(.watchedFolder(childFolder.id))
        let loadedChild = try await waitUntil { viewModel.files.first?.id == trackID }
        XCTAssertTrue(loadedChild)

        // Mutate the FLAC externally and rescan only the child watched folder.
        _ = try pipeline.writeRawMetadataPatch(
            RawMetadataPatch(valuesToSet: ["TITLE": ["Child Rescan V2"]]),
            to: flacURL,
            expectedVersion: nil
        )

        viewModel.scheduleWatchedFolderRescan(for: childFolder.id, debounceMilliseconds: 0)
        let childRescanned = try await waitUntil {
            viewModel.files.first?.title == "Child Rescan V2"
        }
        XCTAssertTrue(childRescanned)

        XCTAssertEqual(viewModel.committedFile(withID: trackID)?.title, "Child Rescan V2")

        // Strict write from the child watched-folder review must not be rejected by an older parent-folder copy.
        viewModel.setSelectedAudioIDs([trackID])
        let capture = try XCTUnwrap(viewModel.captureConfirmedSelectionAction())
        viewModel.executeConfirmedCreateMuseAmpIDs(capture)

        let finishedStrictWrite = try await waitUntil {
            viewModel.metadataSaveProgress == nil
                && (viewModel.committedFile(withID: trackID)?.comment.contains("\"albumID\"") == true)
        }
        XCTAssertTrue(finishedStrictWrite)

        // Sibling parent folder must also reflect the synchronized latest observation.
        viewModel.setSidebarSelection(.watchedFolder(parentFolder.id))
        XCTAssertEqual(viewModel.files.first?.title, "Child Rescan V2")
        XCTAssertTrue(viewModel.files.first?.comment.contains("\"albumID\"") == true)
        XCTAssertTrue(viewModel.files.first?.comment.contains("\"trackID\"") == true)
    }

    private func bundledFLACFixtureURL() throws -> URL {
        let bundle = Bundle(for: WatchedFolderRefreshOrderingTests.self)
        return try XCTUnwrap(
            bundle.url(forResource: "testAudioFile.flac", withExtension: nil, subdirectory: "Fixtures/Audio")
                ?? bundle.url(forResource: "testAudioFile.flac", withExtension: nil)
        )
    }

    @MainActor
    private func waitUntil(
        timeout: Duration = .seconds(3),
        _ condition: @escaping @MainActor () -> Bool
    ) async throws -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while clock.now < deadline {
            if condition() { return true }
            try await Task.sleep(for: .milliseconds(10))
        }
        return condition()
    }

    @MainActor
    func testInitialScanPublishesHealthySiblingDespiteUnreadableChildSubtree() async throws {
        let applicationSupport = try XCTUnwrap(
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        )
        let rootURL = applicationSupport
            .appendingPathComponent("AudioMatorPartialInitial-\(UUID().uuidString)", isDirectory: true)
        let healthyDir = rootURL.appendingPathComponent("Healthy", isDirectory: true)
        let lockedDir = rootURL.appendingPathComponent("Locked", isDirectory: true)
        try FileManager.default.createDirectory(at: healthyDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: lockedDir, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: lockedDir.path)
            try? FileManager.default.removeItem(at: rootURL)
        }

        let healthyFileURL = healthyDir.appendingPathComponent("trackA.mp3")
        let lockedFileURL = lockedDir.appendingPathComponent("trackB.mp3")
        try Data("healthy".utf8).write(to: healthyFileURL)
        try Data("locked".utf8).write(to: lockedFileURL)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: lockedDir.path)

        let suiteName = "AudioMatorPartialInitial.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let folderStore = WatchedFolderStore(userDefaults: defaults)
        let folder = try folderStore.makeFolder(from: rootURL)
        folderStore.saveFolders([folder])

        let pipeline = CountingWatchedFolderPipeline()
        let logURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorPartialInitial-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: logURL) }
        let viewModel = AudioViewModel(
            watchedFolderStore: folderStore,
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: logURL),
            conflictPolicyDefaults: defaults
        )
        viewModel.setSidebarSelection(.watchedFolder(folder.id))

        let didPublish = try await waitUntil {
            viewModel.files.map { $0.url.lastPathComponent } == ["trackA.mp3"]
                && (viewModel.directoryMonitoringStatuses[folder.id]?.scanFailureCount ?? 0) == 1
        }
        XCTAssertTrue(
            didPublish,
            "files=\(viewModel.files.map { $0.url.lastPathComponent }) status=\(String(describing: viewModel.directoryMonitoringStatuses[folder.id]))"
        )
    }

    @MainActor
    func testRepeatRefreshRetainsOnlyUnreadableSubtreeWhileUpdatingHealthySiblings() async throws {
        let applicationSupport = try XCTUnwrap(
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        )
        let rootURL = applicationSupport
            .appendingPathComponent("AudioMatorPartialRefresh-\(UUID().uuidString)", isDirectory: true)
        let healthyDir = rootURL.appendingPathComponent("Healthy", isDirectory: true)
        let lockedDir = rootURL.appendingPathComponent("Locked", isDirectory: true)
        try FileManager.default.createDirectory(at: healthyDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: lockedDir, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: lockedDir.path)
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: rootURL.path)
            try? FileManager.default.removeItem(at: rootURL)
        }

        let removedURL = healthyDir.appendingPathComponent("old.mp3")
        let retainedURL = lockedDir.appendingPathComponent("locked.mp3")
        try Data("old".utf8).write(to: removedURL)
        try Data("locked".utf8).write(to: retainedURL)

        let suiteName = "AudioMatorPartialRefresh.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let folderStore = WatchedFolderStore(userDefaults: defaults)
        let folder = try folderStore.makeFolder(from: rootURL)
        folderStore.saveFolders([folder])

        let pipeline = CountingWatchedFolderPipeline()
        let logURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorPartialRefresh-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: logURL) }
        let viewModel = AudioViewModel(
            watchedFolderStore: folderStore,
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: logURL),
            conflictPolicyDefaults: defaults
        )
        viewModel.setSidebarSelection(.watchedFolder(folder.id))

        let didInitialLoad = try await waitUntil {
            Set(viewModel.files.map { $0.url.lastPathComponent }) == ["locked.mp3", "old.mp3"]
        }
        XCTAssertTrue(didInitialLoad)

        // Lock one child subtree while modifying healthy sibling (delete old, add new).
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: lockedDir.path)
        try FileManager.default.removeItem(at: removedURL)
        let addedURL = healthyDir.appendingPathComponent("new.mp3")
        try Data("new".utf8).write(to: addedURL)

        viewModel.scheduleWatchedFolderRescan(for: folder.id, debounceMilliseconds: 0)
        let didPartialRefresh = try await waitUntil {
            Set(viewModel.files.map { $0.url.lastPathComponent }) == ["locked.mp3", "new.mp3"]
                && (viewModel.directoryMonitoringStatuses[folder.id]?.scanFailureCount ?? 0) == 1
        }
        XCTAssertTrue(
            didPartialRefresh,
            "files=\(viewModel.files.map { $0.url.lastPathComponent }) status=\(String(describing: viewModel.directoryMonitoringStatuses[folder.id]))"
        )

        // Locking the root itself must retain all prior rows.
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: lockedDir.path)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: rootURL.path)
        viewModel.scheduleWatchedFolderRescan(for: folder.id, debounceMilliseconds: 0)
        let didRootFail = try await waitUntil {
            (viewModel.directoryMonitoringStatuses[folder.id]?.scanFailureCount ?? 0) >= 1
        }
        XCTAssertTrue(didRootFail)
        XCTAssertEqual(Set(viewModel.files.map { $0.url.lastPathComponent }), ["locked.mp3", "new.mp3"])
    }

    func testFolderScanErrorClassificationDistinguishesRootChildAndTransientENOENT() {
        let rootURL = URL(fileURLWithPath: "/tmp/watched-root", isDirectory: true)
        let childFileURL = rootURL.appendingPathComponent("disappeared.flac")
        let childDirURL = rootURL.appendingPathComponent("Locked", isDirectory: true)

        let cocoaENOENT = CocoaError(.fileReadNoSuchFile)
        let posixENOENT = POSIXError(.ENOENT)
        let wrappedENOENT = NSError(
            domain: NSCocoaErrorDomain,
            code: NSFileReadUnknownError,
            userInfo: [NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: Int(ENOENT))]
        )
        let permissionError = CocoaError(.fileReadNoPermission)

        XCTAssertTrue(AudioViewModel.isTransientNotFoundError(cocoaENOENT))
        XCTAssertTrue(AudioViewModel.isTransientNotFoundError(posixENOENT))
        XCTAssertTrue(AudioViewModel.isTransientNotFoundError(wrappedENOENT))
        XCTAssertFalse(AudioViewModel.isTransientNotFoundError(permissionError))

        // Child transient ENOENT is a benign disappearance, not a scan failure.
        XCTAssertEqual(
            AudioViewModel.classifyFolderScanError(cocoaENOENT, at: childFileURL, rootURL: rootURL),
            .benignDisappearance
        )
        XCTAssertEqual(
            AudioViewModel.classifyFolderScanError(wrappedENOENT, at: childDirURL, rootURL: rootURL),
            .benignDisappearance
        )

        // Child permission error scopes retention to that failed subtree.
        XCTAssertEqual(
            AudioViewModel.classifyFolderScanError(permissionError, at: childDirURL, rootURL: rootURL),
            .subtreeFailure(childDirURL.standardizedFileURL)
        )

        // Any error at the watched root itself is a root-level failure.
        XCTAssertEqual(
            AudioViewModel.classifyFolderScanError(cocoaENOENT, at: rootURL, rootURL: rootURL),
            .rootFailure
        )
        XCTAssertEqual(
            AudioViewModel.classifyFolderScanError(permissionError, at: rootURL, rootURL: rootURL),
            .rootFailure
        )
    }
}

private nonisolated final class CountingWatchedFolderPipeline: AudioMetadataPipeline, @unchecked Sendable {
    private let lock = NSLock()
    private var recordedLoadCount = 0
    private var shouldFail = false
    func failReads() { lock.withLock { shouldFail = true } }

    var loadCount: Int { lock.withLock { recordedLoadCount } }

    nonisolated func loadAudioFile(at url: URL, id: UUID) async throws -> AudioFile {
        let fail = lock.withLock { recordedLoadCount += 1; return shouldFail }
        if fail { throw CocoaError(.fileReadCorruptFile) }
        let fingerprint = try AudioFileFingerprint.capture(at: url)
        let version = try TagLibMetadataManager.fileVersion(at: url)
        return await MainActor.run {
            AudioFileTestFactory.make(
                id: id,
                url: url,
                title: url.lastPathComponent,
                fileFingerprint: fingerprint,
                metadataFileVersion: version
            )
        }
    }

    nonisolated func metadataFileVersion(at url: URL) throws -> MetadataFileVersion {
        try TagLibMetadataManager.fileVersion(at: url)
    }
    nonisolated func rawMetadataDumpText(for url: URL) -> String? { nil }
    nonisolated func rawMetadataValueMap(for url: URL) throws -> RawMetadataValueMap { [:] }
    nonisolated func writeMetadata(_ edit: MetadataEditPayload, to url: URL, expectedVersion: MetadataFileVersion?) throws -> AudioMetadataWriteResult {
        throw CocoaError(.featureUnsupported)
    }
    nonisolated func writeRawMetadataPatch(_ patch: RawMetadataPatch, to url: URL, expectedVersion: MetadataFileVersion?) throws -> AudioMetadataWriteResult {
        throw CocoaError(.featureUnsupported)
    }
    nonisolated func eraseAllMetadata(at url: URL, expectedVersion: MetadataFileVersion?) throws -> AudioMetadataWriteResult {
        throw CocoaError(.featureUnsupported)
    }
}

private nonisolated final class GatedWatchedFolderPipeline: AudioMetadataPipeline, @unchecked Sendable {
    private let condition = NSCondition()
    private var loadCount = 0
    private var shouldBlockNextLoad = false
    private var isBlocked = false
    private var isReleased = false
    private var returned = false
    private var currentTitle = "Old"

    func prepareToBlockNextLoad() {
        condition.withLock {
            shouldBlockNextLoad = true
            isBlocked = false
            isReleased = false
            returned = false
        }
    }

    func setCurrentTitle(_ title: String) {
        condition.withLock { currentTitle = title }
    }

    func waitUntilBlocked(timeout: Duration = .seconds(3)) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: timeout)
        while ContinuousClock.now < deadline {
            if condition.withLock({ isBlocked }) { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return condition.withLock { isBlocked }
    }

    func release() async {
        condition.withLock {
            isReleased = true
            condition.broadcast()
        }
    }

    func waitUntilReturned(timeout: Duration = .seconds(3)) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: timeout)
        while ContinuousClock.now < deadline {
            if condition.withLock({ returned }) { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return condition.withLock { returned }
    }

    nonisolated func loadAudioFile(at url: URL, id: UUID) async throws -> AudioFile {
        let shouldBlock = condition.withLock { () -> Bool in
            loadCount += 1
            if shouldBlockNextLoad {
                shouldBlockNextLoad = false
                return true
            }
            return false
        }
        if shouldBlock {
            condition.withLock {
                isBlocked = true
                condition.broadcast()
                while !isReleased {
                    condition.wait()
                }
                returned = true
                condition.broadcast()
            }
            return await MainActor.run {
                AudioFileTestFactory.make(id: id, url: url, title: "Old")
            }
        }
        let title = condition.withLock { currentTitle }
        return await MainActor.run {
            AudioFileTestFactory.make(id: id, url: url, title: title)
        }
    }

    nonisolated func rawMetadataDumpText(for url: URL) -> String? { nil }
    nonisolated func rawMetadataValueMap(for url: URL) throws -> RawMetadataValueMap { [:] }
    nonisolated func writeMetadata(_ edit: MetadataEditPayload, to url: URL, expectedVersion: MetadataFileVersion?) throws -> AudioMetadataWriteResult {
        throw CocoaError(.featureUnsupported)
    }
    nonisolated func writeRawMetadataPatch(_ patch: RawMetadataPatch, to url: URL, expectedVersion: MetadataFileVersion?) throws -> AudioMetadataWriteResult {
        throw CocoaError(.featureUnsupported)
    }
    nonisolated func eraseAllMetadata(at url: URL, expectedVersion: MetadataFileVersion?) throws -> AudioMetadataWriteResult {
        throw CocoaError(.featureUnsupported)
    }
}
#endif
