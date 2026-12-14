import Foundation
import TagLibAudioMetadata
import XCTest
@testable import AudioMator

nonisolated final class MetadataConflictStrategyTests: XCTestCase {
    @MainActor
    func testUnchangedRevisionSavesWithoutReadingConflictSnapshot() async throws {
        for policy in MetadataConflictPolicy.allCases {
            let file = try await loadedFixture(extra: ["ARTIST": ["A", "B"]])
            let reads = ConflictSnapshotReadCounter()
            var draft = SingleFileEditModel(from: file)
            draft.title = "Fast path title"
            _ = try MetadataConflictResolver.writeMetadata(
                MetadataEditPayload(draft, comparedTo: file),
                original: try XCTUnwrap(file.metadataConflictBaseline),
                originalFingerprint: try XCTUnwrap(file.fileFingerprint),
                originalVersion: try XCTUnwrap(file.metadataFileVersion),
                policy: policy, pipeline: FixtureConflictPipeline(reads: reads), url: file.url
            )
            XCTAssertEqual(reads.count, 0)
            let values = try TagLibAudioMetadataPipeline().rawMetadataValueMap(for: file.url)
            XCTAssertEqual(values["TITLE"], [draft.title])
            XCTAssertEqual(values["ARTIST"], ["A", "B"])
        }
    }

    @MainActor
    func testConflictWriteRejectsUnsupportedAdvisoryImportWithoutTouchingTheFile() async throws {
        let file = try await loadedFixture()
        let baseline = try XCTUnwrap(file.metadataConflictBaseline)
        let fingerprint = try XCTUnwrap(file.fileFingerprint)
        let version = try XCTUnwrap(file.metadataFileVersion)

        var draft = SingleFileEditModel(from: file)
        draft.title = "Unsupported advisory must not be written"
        draft.unsupportedAdvisoryImport = "4"
        let payload = MetadataEditPayload(draft, comparedTo: file)
        XCTAssertEqual(
            payload.unsupportedAdvisoryImport, "4",
            "The advisory intent must survive payload construction"
        )
        XCTAssertEqual(
            payload.changedFields, [.title],
            "The draft must also carry a real field change, not only the advisory import"
        )

        let bytesBefore = try Data(contentsOf: file.url)
        XCTAssertThrowsError(
            try MetadataConflictResolver.writeMetadata(
                payload,
                original: baseline,
                originalFingerprint: fingerprint,
                originalVersion: version,
                policy: .mergeNonConflicting,
                pipeline: TagLibAudioMetadataPipeline(),
                url: file.url
            ),
            "The conflict path must reject an unsupported advisory import instead of succeeding without a write"
        ) { error in
            guard let cocoaError = error as? CocoaError else {
                return XCTFail("Expected CocoaError, got \(type(of: error))")
            }
            XCTAssertEqual(cocoaError.code, .featureUnsupported)
            let nsError = error as NSError
            XCTAssertEqual(nsError.domain, NSCocoaErrorDomain)
            XCTAssertEqual(nsError.code, CocoaError.Code.featureUnsupported.rawValue)
            XCTAssertEqual(
                nsError.localizedDescription,
                "This content advisory code can't be assigned. Its existing value will be kept. To change it, choose a supported advisory option."
            )
        }
        XCTAssertEqual(try Data(contentsOf: file.url), bytesBefore, "Rejection must happen before any write")
        XCTAssertEqual(try TagLibMetadataManager.fileVersion(at: file.url), version)
    }

    @MainActor
    func testUnchangedRawRevisionWritesExactDeltaWithoutConflictSnapshot() async throws {
        let file = try await loadedFixture(extra: ["REMOVE-ME": ["old"], "KEEP-ME": ["one", "two"]])
        let reads = ConflictSnapshotReadCounter()
        let writes = ConflictWriteRecorder()
        let baseline = try XCTUnwrap(file.metadataConflictBaseline)
        var draft = baseline.values
        draft["ARTIST"] = ["A; B", "same", "same"]
        draft.removeValue(forKey: "REMOVE-ME")
        _ = try MetadataConflictResolver.writeRawMetadata(
            draft, original: baseline,
            originalFingerprint: try XCTUnwrap(file.fileFingerprint),
            originalVersion: try XCTUnwrap(file.metadataFileVersion),
            policy: .mergeNonConflicting, pipeline: FixtureConflictPipeline(reads: reads, writes: writes), url: file.url
        )
        XCTAssertEqual(reads.count, 0)
        XCTAssertEqual(writes.rawWrites.count, 1)
        XCTAssertEqual(writes.rawWrites.first?.patch.valuesToSet["ARTIST"], ["A; B", "same", "same"])
        XCTAssertEqual(writes.rawWrites.first?.patch.removingKeys, ["REMOVE-ME"])
        XCTAssertEqual(writes.rawWrites.first?.expectedVersion, file.metadataFileVersion)
        let values = try TagLibAudioMetadataPipeline().rawMetadataValueMap(for: file.url)
        XCTAssertEqual(values, draft)
    }

    @MainActor
    func testUnchangedNoOpKeepsFileVersionWithoutConflictSnapshot() async throws {
        let file = try await loadedFixture()
        let reads = ConflictSnapshotReadCounter()
        let baseline = try XCTUnwrap(file.metadataConflictBaseline)
        let fingerprint = try XCTUnwrap(file.fileFingerprint)
        let version = try XCTUnwrap(file.metadataFileVersion)
        let writes = ConflictWriteRecorder()
        let pipeline = FixtureConflictPipeline(reads: reads, writes: writes)
        _ = try MetadataConflictResolver.writeMetadata(
            MetadataEditPayload(SingleFileEditModel(from: file), comparedTo: file),
            original: baseline, originalFingerprint: fingerprint, originalVersion: version,
            policy: .mergeNonConflicting, pipeline: pipeline, url: file.url
        )
        _ = try MetadataConflictResolver.writeRawMetadata(
            baseline.values, original: baseline, originalFingerprint: fingerprint, originalVersion: version,
            policy: .mergeNonConflicting, pipeline: pipeline, url: file.url
        )
        XCTAssertEqual(reads.count, 0)
        XCTAssertEqual(writes.totalWriteCount, 0, "A no-op must not reach the package writer")
        XCTAssertEqual(try pipeline.metadataFileVersion(at: file.url), version)
    }

    @MainActor
    func testChangedRevisionStillReadsConflictSnapshot() async throws {
        let file = try await loadedFixture()
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.url.path)
        let reads = ConflictSnapshotReadCounter()
        var draft = SingleFileEditModel(from: file)
        draft.title = "Rebased title"
        _ = try MetadataConflictResolver.writeMetadata(
            MetadataEditPayload(draft, comparedTo: file),
            original: try XCTUnwrap(file.metadataConflictBaseline),
            originalFingerprint: try XCTUnwrap(file.fileFingerprint),
            originalVersion: try XCTUnwrap(file.metadataFileVersion),
            policy: .mergeNonConflicting, pipeline: FixtureConflictPipeline(reads: reads), url: file.url
        )
        XCTAssertEqual(reads.count, 1)
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: file.url).title, draft.title)
    }

    @MainActor
    func testFastPathFinalGuardRejectsConcurrentChangeForTypedAndRawWrites() async throws {
        for rawWrite in [false, true] {
            let file = try await loadedFixture()
            let bytes = try Data(contentsOf: file.url)
            let reads = ConflictSnapshotReadCounter()
            let baseline = try XCTUnwrap(file.metadataConflictBaseline)
            let fingerprint = try XCTUnwrap(file.fileFingerprint)
            let version = try XCTUnwrap(file.metadataFileVersion)
            let pipeline = FixtureConflictPipeline(raceBeforeWrite: true, reads: reads)
            if rawWrite {
                var draft = baseline.values
                draft["TITLE"] = ["Must not save"]
                XCTAssertThrowsError(try MetadataConflictResolver.writeRawMetadata(
                    draft, original: baseline, originalFingerprint: fingerprint, originalVersion: version,
                    policy: .preferUserChanges, pipeline: pipeline, url: file.url
                ))
            } else {
                var draft = SingleFileEditModel(from: file)
                draft.title = "Must not save"
                XCTAssertThrowsError(try MetadataConflictResolver.writeMetadata(
                    MetadataEditPayload(draft, comparedTo: file),
                    original: baseline, originalFingerprint: fingerprint, originalVersion: version,
                    policy: .preferUserChanges, pipeline: pipeline, url: file.url
                ))
            }
            XCTAssertEqual(reads.count, 0)
            XCTAssertEqual(try Data(contentsOf: file.url), bytes)
        }
    }

    @MainActor
    func testDefaultAndUnknownPreferenceUseSafeMerge() {
        let defaults = isolatedDefaults()
        XCTAssertEqual(MetadataConflictPolicy.load(from: defaults), .mergeNonConflicting)
        defaults.set("obsolete", forKey: MetadataConflictPolicy.defaultsKey)
        XCTAssertEqual(MetadataConflictPolicy.load(from: defaults), .mergeNonConflicting)
        for policy in MetadataConflictPolicy.allCases {
            defaults.set(policy.rawValue, forKey: MetadataConflictPolicy.defaultsKey)
            XCTAssertEqual(MetadataConflictPolicy.load(from: defaults), policy)
        }
    }

    @MainActor
    func testTotalOnlyInspectorEditPersists() async throws {
        let file = try await loadedFixture()
        let viewModel = selectedViewModel(file)
        var edit = SingleFileEditModel(from: file)
        edit.setTrackNumberFieldText("")
        edit.setTrackTotalFieldText("13")
        guard case .success = await viewModel.persistReviewedEditForTest(edit, to: file, comparedTo: file) else {
            return XCTFail("0.6.0 must persist a total-only number pair")
        }
        let result = try TagLibMetadataManager.readMetadataResult(from: file.url)
        XCTAssertEqual(result.track, 0)
        XCTAssertEqual(result.trackTotal, 13)
    }

    @MainActor
    func testResolverAllowsSaveWhenVolumeDoesNotReportDeviceOrInode() async throws {
        let file = try await loadedFixture()
        let baseline = try XCTUnwrap(file.metadataConflictBaseline)
        let fingerprint = try XCTUnwrap(file.fileFingerprint)
        let version = try XCTUnwrap(file.metadataFileVersion)
        let syntheticFingerprint = AudioFileFingerprint(
            normalizedPath: fingerprint.normalizedPath,
            fileSize: fingerprint.fileSize,
            contentModificationDate: fingerprint.contentModificationDate,
            fileSystemNumber: nil,
            fileNumber: nil
        )

        var draft = SingleFileEditModel(from: file)
        draft.title = "No inode title"
        _ = try MetadataConflictResolver.writeMetadata(
            MetadataEditPayload(draft, comparedTo: file),
            original: baseline,
            originalFingerprint: syntheticFingerprint,
            originalVersion: version,
            policy: .mergeNonConflicting,
            pipeline: FixtureConflictPipeline(),
            url: file.url
        )

        XCTAssertEqual(
            try TagLibAudioMetadataPipeline().rawMetadataValueMap(for: file.url)["TITLE"],
            ["No inode title"]
        )
    }

    @MainActor
    func testMissingIdentityRejectsChangedRevisionForEveryPolicyAndWriteKind() async throws {
        for policy in MetadataConflictPolicy.allCases {
            for rawWrite in [false, true] {
                let file = try await loadedFixture()
                let baseline = try XCTUnwrap(file.metadataConflictBaseline)
                let fingerprint = try XCTUnwrap(file.fileFingerprint)
                let version = try XCTUnwrap(file.metadataFileVersion)
                let missingIdentity = AudioFileFingerprint(
                    normalizedPath: fingerprint.normalizedPath,
                    fileSize: fingerprint.fileSize,
                    contentModificationDate: fingerprint.contentModificationDate,
                    fileSystemNumber: nil,
                    fileNumber: nil
                )
                // Even a permission-only version change cannot be safely rebased
                // when the original file's identity is unavailable.
                try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.url.path)
                let bytes = try Data(contentsOf: file.url)
                let writes = ConflictWriteRecorder()
                let pipeline = FixtureConflictPipeline(writes: writes)
                if rawWrite {
                    var draft = baseline.values
                    draft["TITLE"] = ["Do not write"]
                    XCTAssertThrowsError(try MetadataConflictResolver.writeRawMetadata(
                        draft, original: baseline, originalFingerprint: missingIdentity,
                        originalVersion: version, policy: policy, pipeline: pipeline, url: file.url
                    ))
                } else {
                    var draft = SingleFileEditModel(from: file)
                    draft.title = "Do not write"
                    XCTAssertThrowsError(try MetadataConflictResolver.writeMetadata(
                        MetadataEditPayload(draft, comparedTo: file), original: baseline,
                        originalFingerprint: missingIdentity, originalVersion: version,
                        policy: policy, pipeline: pipeline, url: file.url
                    ))
                }
                XCTAssertEqual(writes.totalWriteCount, 0)
                XCTAssertEqual(try Data(contentsOf: file.url), bytes)
            }
        }
    }

    @MainActor
    func testMissingIdentityRejectsSamePathReplacement() async throws {
        let file = try await loadedFixture()
        let fingerprint = try XCTUnwrap(file.fileFingerprint)
        let missingIdentity = AudioFileFingerprint(
            normalizedPath: fingerprint.normalizedPath,
            fileSize: fingerprint.fileSize,
            contentModificationDate: fingerprint.contentModificationDate,
            fileSystemNumber: nil,
            fileNumber: nil
        )
        let copy = file.url.deletingLastPathComponent().appendingPathComponent("replacement.flac")
        try FileManager.default.copyItem(at: file.url, to: copy)
        try FileManager.default.removeItem(at: file.url)
        try FileManager.default.moveItem(at: copy, to: file.url)
        let replacement = try Data(contentsOf: file.url)
        let writes = ConflictWriteRecorder()
        var draft = SingleFileEditModel(from: file)
        draft.title = "Do not relabel a replacement"
        XCTAssertThrowsError(try MetadataConflictResolver.writeMetadata(
            MetadataEditPayload(draft, comparedTo: file),
            original: try XCTUnwrap(file.metadataConflictBaseline), originalFingerprint: missingIdentity,
            originalVersion: try XCTUnwrap(file.metadataFileVersion), policy: .preferUserChanges,
            pipeline: FixtureConflictPipeline(writes: writes), url: file.url
        ))
        XCTAssertEqual(writes.totalWriteCount, 0)
        XCTAssertEqual(try Data(contentsOf: file.url), replacement)
    }

    @MainActor
    func testPermissionOnlyChangeAutomaticallySavesInspectorDraft() async throws {
        let file = try await loadedFixture()
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.url.path)
        let viewModel = selectedViewModel(file)
        var draft = SingleFileEditModel(from: file)
        draft.title = "My title"
        let result = await viewModel.persistReviewedEditForTest(
            draft, to: file, comparedTo: file,
            expectedFileFingerprint: file.fileFingerprint, expectedMetadataVersion: file.metadataFileVersion
        )
        guard case .success = result else { return XCTFail("Expected a safe rebase: \(result)") }
        XCTAssertEqual(viewModel.files.first?.title, "My title")
    }

    @MainActor
    func testDisjointInspectorChangesKeepExternalMultiValues() async throws {
        let file = try await loadedFixture()
        try externalChange(["ARTIST": ["External A", "External B"]], at: file.url)
        var draft = SingleFileEditModel(from: file)
        draft.title = "My title"
        _ = try save(draft, original: file, policy: .mergeNonConflicting)
        let values = try TagLibAudioMetadataPipeline().rawMetadataValueMap(for: file.url)
        XCTAssertEqual(values["TITLE"], ["My title"])
        XCTAssertEqual(values["ARTIST"], ["External A", "External B"])
    }

    @MainActor
    func testOverlapStopsWriteAndRetainsInspectorDraft() async throws {
        let file = try await loadedFixture()
        let viewModel = selectedViewModel(file)
        viewModel.edit?.title = "My title"
        try externalChange(["TITLE": ["Disk title"]], at: file.url)
        let bytes = try Data(contentsOf: file.url)
        let result = await viewModel.persistReviewedEditForTest(
            try XCTUnwrap(viewModel.edit), to: file, comparedTo: file,
            expectedFileFingerprint: file.fileFingerprint, expectedMetadataVersion: file.metadataFileVersion
        )
        guard case .failure(let reason) = result else { return XCTFail("Expected a field conflict") }
        XCTAssertTrue(reason.contains("Title"))
        XCTAssertEqual(viewModel.edit?.title, "My title")
        XCTAssertTrue(viewModel.hasUnsavedInspectorChanges)
        XCTAssertEqual(try Data(contentsOf: file.url), bytes)
    }

    @MainActor
    func testSelectedPriorityPoliciesApplyToConflictingFieldsOnly() async throws {
        for policy in [MetadataConflictPolicy.preferUserChanges, .preferDiskChanges] {
            let file = try await loadedFixture()
            let defaults = isolatedDefaults()
            defaults.set(policy.rawValue, forKey: MetadataConflictPolicy.defaultsKey)
            let viewModel = selectedViewModel(file, defaults: defaults)
            try externalChange(["TITLE": ["Disk title"], "ARTIST": ["Disk artist"]], at: file.url)
            var draft = SingleFileEditModel(from: file)
            draft.title = "My title"
            draft.album = "My album"
            let result = await viewModel.persistReviewedEditForTest(
                draft, to: file, comparedTo: file,
                expectedFileFingerprint: file.fileFingerprint, expectedMetadataVersion: file.metadataFileVersion
            )
            guard case .success(let outcome) = result else { return XCTFail("Expected priority resolution") }
            let saved = try TagLibMetadataManager.readMetadataResult(from: file.url)
            XCTAssertEqual(saved.title, policy == .preferUserChanges ? "My title" : "Disk title")
            XCTAssertEqual(saved.artist, "Disk artist")
            XCTAssertEqual(saved.album, "My album")
            if policy == .preferDiskChanges { XCTAssertTrue(outcome.warnings.contains { $0.contains("Title") }) }
        }
    }

    @MainActor
    func testSameFinalTitleDoesNotConflict() async throws {
        let file = try await loadedFixture()
        try externalChange(["TITLE": ["Same title"]], at: file.url)
        var draft = SingleFileEditModel(from: file)
        draft.title = "Same title"
        draft.album = "My album"
        _ = try save(draft, original: file, policy: .mergeNonConflicting)
        let saved = try TagLibMetadataManager.readMetadataResult(from: file.url)
        XCTAssertEqual(saved.title, "Same title")
        XCTAssertEqual(saved.album, "My album")
    }

    @MainActor
    func testConvergedDraftAvoidsRedundantWrite() async throws {
        let file = try await loadedFixture()
        try externalChange(["TITLE": ["Same title"]], at: file.url)
        let before = try TagLibMetadataManager.fileVersion(at: file.url)
        var draft = SingleFileEditModel(from: file)
        draft.title = "Same title"
        let writes = ConflictWriteRecorder()
        _ = try MetadataConflictResolver.writeMetadata(
            MetadataEditPayload(draft, comparedTo: file),
            original: try XCTUnwrap(file.metadataConflictBaseline),
            originalFingerprint: try XCTUnwrap(file.fileFingerprint),
            originalVersion: try XCTUnwrap(file.metadataFileVersion),
            policy: .mergeNonConflicting,
            pipeline: FixtureConflictPipeline(writes: writes),
            url: file.url
        )
        XCTAssertEqual(writes.totalWriteCount, 0, "A converged draft must not write")
        XCTAssertEqual(try TagLibMetadataManager.fileVersion(at: file.url), before)
    }

    @MainActor
    func testBasicProjectionDoesNotHideExternalExtraArtistValue() async throws {
        let file = try await loadedFixture()
        try externalChange(["ARTIST": ["My artist", "External second artist"]], at: file.url)
        var draft = SingleFileEditModel(from: file)
        draft.artist = "My artist"
        XCTAssertThrowsError(try save(draft, original: file, policy: .mergeNonConflicting))
        XCTAssertEqual(try TagLibAudioMetadataPipeline().rawMetadataValueMap(for: file.url)["ARTIST"], ["My artist", "External second artist"])
    }

    @MainActor
    func testManualReloadRejectsPermissionOnlyRevisionChange() async throws {
        let file = try await loadedFixture()
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.url.path)
        var draft = SingleFileEditModel(from: file)
        draft.title = "My title"
        XCTAssertThrowsError(try save(draft, original: file, policy: .requireReload))
    }

    @MainActor
    func testEveryPolicyRejectsFileReplacement() async throws {
        for policy in MetadataConflictPolicy.allCases {
            let file = try await loadedFixture()
            let replacement = file.url.deletingLastPathComponent().appendingPathComponent("replacement.flac")
            try FileManager.default.copyItem(at: file.url, to: replacement)
            try FileManager.default.removeItem(at: file.url)
            try FileManager.default.moveItem(at: replacement, to: file.url)
            var draft = SingleFileEditModel(from: file)
            draft.title = "Must not save"
            XCTAssertThrowsError(try save(draft, original: file, policy: policy))
        }
    }

    @MainActor
    func testRawDeltaKeepsExternalAddedKeysAndExactValueArrays() async throws {
        let file = try await loadedFixture()
        var draft = try XCTUnwrap(file.metadataConflictBaseline).values
        draft["TITLE"] = ["My title"]
        draft.removeValue(forKey: "ALBUM")
        try externalChange(["CUSTOM-EXTERNAL": ["A; B", "Second", "Second"], "ARTIST": ["A", "B"]], at: file.url)
        let viewModel = selectedViewModel(file)
        let result = await viewModel.applyRawMetadataPropertyMaps(
            [file.id: draft], to: [MetadataEditorTarget(file: file)]
        )
        XCTAssertTrue(result.didApplyAllChanges)
        let saved = try TagLibAudioMetadataPipeline().rawMetadataValueMap(for: file.url)
        XCTAssertEqual(saved["TITLE"], ["My title"])
        XCTAssertNil(saved["ALBUM"])
        XCTAssertEqual(saved["CUSTOM-EXTERNAL"], ["A; B", "Second", "Second"])
        XCTAssertEqual(saved["ARTIST"], ["A", "B"])
    }

    @MainActor
    func testRawNumberAndTotalAreOneConflictGroup() async throws {
        let file = try await loadedFixture(extra: ["TRACKNUMBER": ["1"], "TRACKTOTAL": ["10"]])
        var draft = try XCTUnwrap(file.metadataConflictBaseline).values
        draft["TRACKNUMBER"] = ["2"]
        try externalChange(["TRACKTOTAL": ["20"]], at: file.url)
        XCTAssertThrowsError(try saveRaw(draft, original: file, policy: .mergeNonConflicting))
        _ = try saveRaw(draft, original: file, policy: .preferDiskChanges)
        let saved = try TagLibAudioMetadataPipeline().rawMetadataValueMap(for: file.url)
        XCTAssertEqual(saved["TRACKNUMBER"], ["1"])
        XCTAssertEqual(saved["TRACKTOTAL"], ["20"])
    }

    @MainActor
    func testRawPriorityDeletionAndOverlap() async throws {
        for policy in [MetadataConflictPolicy.preferUserChanges, .preferDiskChanges] {
            let file = try await loadedFixture()
            var draft = try XCTUnwrap(file.metadataConflictBaseline).values
            draft.removeValue(forKey: "ARTIST")
            draft["TITLE"] = ["My title"]
            try externalChange(["ARTIST": ["Disk A", "Disk B"], "EXTERNAL": ["Keep"]], at: file.url)
            _ = try saveRaw(draft, original: file, policy: policy)
            let saved = try TagLibAudioMetadataPipeline().rawMetadataValueMap(for: file.url)
            XCTAssertEqual(saved["ARTIST"], policy == .preferUserChanges ? nil : ["Disk A", "Disk B"])
            XCTAssertEqual(saved["TITLE"], ["My title"])
            XCTAssertEqual(saved["EXTERNAL"], ["Keep"])
        }
    }

    @MainActor
    func testEditorOpensWithCoherentNewBaselineBeforeDrafting() async throws {
        let file = try await loadedFixture()
        try externalChange(["TITLE": ["New before opening"]], at: file.url)
        let store = MetadataEditorStore(metadataPipeline: TagLibAudioMetadataPipeline())
        store.present(targetFiles: [file])
        for _ in 0..<200 where store.isLoading { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(store.isEditable)
        XCTAssertEqual(store.originalPropertyMaps[file.id]?["TITLE"], ["New before opening"])
        XCTAssertNotEqual(store.targets.first?.expectedMetadataVersion, file.metadataFileVersion)
        XCTAssertEqual(store.targets.first?.metadataConflictBaseline?.values, store.originalPropertyMaps[file.id])
    }

    @MainActor
    func testDiscOnlyDraftKeepsExternallyUpdatedTrackPair() async throws {
        let file = try await loadedFixture(extra: ["TRACKNUMBER": ["1"], "TRACKTOTAL": ["10"], "DISCNUMBER": ["1"], "DISCTOTAL": ["2"]])
        try externalChange(["TRACKNUMBER": ["5"], "TRACKTOTAL": ["20"]], at: file.url)
        var draft = SingleFileEditModel(from: file)
        draft.setDiscNumberFieldText("2")
        _ = try save(draft, original: file, policy: .mergeNonConflicting)
        let saved = try TagLibMetadataManager.readMetadataResult(from: file.url)
        XCTAssertEqual(saved.track, 5)
        XCTAssertEqual(saved.trackTotal, 20)
        XCTAssertEqual(saved.disc, 2)
        XCTAssertEqual(saved.discTotal, 2)
    }

    @MainActor
    func testArtworkSnapshotRoleChangeWithIdenticalFirstImageConflictsAsAGroup() async throws {
        let file = try await loadedFixture()
        var original = try TagLibMetadataManager.readSnapshot(from: file.url, includingAudioContent: true)
        let front = StructuredArtwork(pictureTypeCode: 3, mimeType: "image/jpeg", data: Data([1]))
        let back = StructuredArtwork(pictureTypeCode: 4, mimeType: "image/jpeg", description: "Before", data: Data([2]))
        original.structured.artwork = [front, back]
        let changedBack = StructuredArtwork(pictureTypeCode: 4, mimeType: "image/jpeg", description: "After", data: Data([2]))
        let pipeline = FixtureConflictPipeline(artworkOverride: [front, changedBack])
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.url.path)
        let current = try pipeline.conflictSnapshot(for: file.url)
        XCTAssertEqual(original.structured.artwork.first, current.structured.artwork.first)
        XCTAssertNotEqual(original.structured.artwork, current.structured.artwork)
        let bytes = try Data(contentsOf: file.url)
        var draft = SingleFileEditModel(from: file)
        draft.artworkEditAction = .remove
        XCTAssertThrowsError(try MetadataConflictResolver.writeMetadata(
            MetadataEditPayload(draft, comparedTo: file), original: MetadataConflictBaseline(original),
            originalFingerprint: try XCTUnwrap(file.fileFingerprint),
            originalVersion: try XCTUnwrap(file.metadataFileVersion),
            policy: .mergeNonConflicting, pipeline: pipeline, url: file.url
        )) { error in
            XCTAssertTrue(error is MetadataConflictError)
        }
        XCTAssertEqual(try Data(contentsOf: file.url), bytes)
    }

    @MainActor
    func testFinalVersionGuardRejectsChangeAfterConflictRead() async throws {
        let file = try await loadedFixture()
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.url.path)
        let bytes = try Data(contentsOf: file.url)
        var draft = SingleFileEditModel(from: file)
        draft.title = "Must not save"
        XCTAssertThrowsError(try MetadataConflictResolver.writeMetadata(
            MetadataEditPayload(draft, comparedTo: file),
            original: try XCTUnwrap(file.metadataConflictBaseline),
            originalFingerprint: try XCTUnwrap(file.fileFingerprint),
            originalVersion: try XCTUnwrap(file.metadataFileVersion),
            policy: .preferUserChanges, pipeline: FixtureConflictPipeline(raceBeforeWrite: true), url: file.url
        ))
        XCTAssertEqual(try Data(contentsOf: file.url), bytes)
    }

    @MainActor
    func testPartialInspectorBatchRetryDoesNotResaveCompletedFile() async throws {
        let first = try await loadedFixture()
        let second = try await loadedFixture()
        let defaults = isolatedDefaults()
        let viewModel = selectedViewModel(first, defaults: defaults)
        viewModel.mergeQuickImportFiles([second])
        viewModel.setSelectedAudioIDs([first.id, second.id])
        viewModel.multiEdit?.setText("Batch title", for: .title)
        try externalChange(["TITLE": ["Second disk title"]], at: second.url)

        viewModel.saveInspectorEdits()
        try await waitForInspectorSave(viewModel)
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: first.url).title, "Batch title")
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: second.url).title, "Second disk title")
        XCTAssertTrue(viewModel.hasUnsavedInspectorChanges)
        let firstSavedVersion = try TagLibMetadataManager.fileVersion(at: first.url)
        defaults.set(MetadataConflictPolicy.preferUserChanges.rawValue, forKey: MetadataConflictPolicy.defaultsKey)

        viewModel.saveInspectorEdits()
        try await waitForInspectorSave(viewModel)
        XCTAssertEqual(try TagLibMetadataManager.fileVersion(at: first.url), firstSavedVersion)
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: second.url).title, "Batch title")
        XCTAssertFalse(viewModel.hasUnsavedInspectorChanges)
    }

    @MainActor
    func testPartialDiskPriorityRetryDoesNotReapplyDiscardedField() async throws {
        let first = try await loadedFixture()
        let second = try await loadedFixture()
        let defaults = isolatedDefaults()
        defaults.set(MetadataConflictPolicy.preferDiskChanges.rawValue, forKey: MetadataConflictPolicy.defaultsKey)
        let viewModel = selectedViewModel(first, defaults: defaults)
        viewModel.mergeQuickImportFiles([second])
        viewModel.setSelectedAudioIDs([first.id, second.id])
        viewModel.multiEdit?.setText("Batch title", for: .title)
        viewModel.multiEdit?.setText("Batch album", for: .album)
        try externalChange(["TITLE": ["First disk title"]], at: first.url)
        let secondBytes = try Data(contentsOf: second.url)
        try rewriteInPlace(Data("temporarily unreadable".utf8), at: second.url)

        viewModel.saveInspectorEdits()
        try await waitForInspectorSave(viewModel)
        let firstSavedVersion = try TagLibMetadataManager.fileVersion(at: first.url)
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: first.url).title, "First disk title")
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: first.url).album, "Batch album")
        XCTAssertTrue(viewModel.hasUnsavedInspectorChanges)
        try rewriteInPlace(secondBytes, at: second.url)

        viewModel.saveInspectorEdits()
        try await waitForInspectorSave(viewModel)
        XCTAssertEqual(try TagLibMetadataManager.fileVersion(at: first.url), firstSavedVersion)
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: first.url).title, "First disk title")
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: second.url).title, "Batch title")
        XCTAssertFalse(viewModel.hasUnsavedInspectorChanges)
    }

    @MainActor
    func testNewFieldAfterPartialBatchUsesReadbackAndKeepsLaterExternalChanges() async throws {
        let first = try await loadedFixture()
        let second = try await loadedFixture()
        let defaults = isolatedDefaults()
        let viewModel = selectedViewModel(first, defaults: defaults)
        viewModel.mergeQuickImportFiles([second])
        viewModel.setSelectedAudioIDs([first.id, second.id])
        viewModel.multiEdit?.setText("Batch title", for: .title)
        try externalChange(["TITLE": ["Second disk title"]], at: second.url)
        viewModel.saveInspectorEdits()
        try await waitForInspectorSave(viewModel)
        try externalChange(["TITLE": ["Later external title"]], at: first.url)
        viewModel.multiEdit?.setText("New album", for: .album)
        defaults.set(MetadataConflictPolicy.preferUserChanges.rawValue, forKey: MetadataConflictPolicy.defaultsKey)

        viewModel.saveInspectorEdits()
        try await waitForInspectorSave(viewModel)
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: first.url).title, "Later external title")
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: first.url).album, "New album")
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: second.url).title, "Batch title")
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: second.url).album, "New album")
        XCTAssertFalse(viewModel.hasUnsavedInspectorChanges)
    }

    @MainActor
    func testRawMixedCaseCustomKeyNormalizesAndTriggersConflictProtection() async throws {
        let original = try await loadedFixture(extra: ["CUSTOMNOTE": ["old-value"]])
        let store = MetadataEditorStore(metadataPipeline: FixtureConflictPipeline())
        store.present(targetFiles: [original])
        for _ in 0..<200 where store.isLoading {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertFalse(store.isLoading)

        // Staging lowercase variant must update the canonical uppercase row without duplicating it.
        XCTAssertEqual(store.addField(key: "customnote", values: ["user-edit"]), .applied)
        XCTAssertEqual(store.addField(key: "\0©grp", values: ["bad"]), .rejected(.emptyKey))
        XCTAssertEqual(store.rows.filter { $0.key.caseInsensitiveCompare("CUSTOMNOTE") == .orderedSame }.map(\.key), ["CUSTOMNOTE"])
        XCTAssertEqual(store.draftPropertyMaps[original.id]?["CUSTOMNOTE"], ["user-edit"])
        XCTAssertNil(store.draftPropertyMaps[original.id]?["customnote"])

        // Simulate external in-place edit to CUSTOMNOTE while preserving audio identity.
        try externalChange(["CUSTOMNOTE": ["disk-edit"]], at: original.url)

        // 1) Store-staged draft must raise a conflict and preserve the external edit.
        let stagedDraft = try XCTUnwrap(store.draftPropertyMaps[original.id])
        XCTAssertThrowsError(try saveRaw(stagedDraft, original: original, policy: .mergeNonConflicting)) { error in
            guard let conflict = error as? MetadataConflictError else {
                return XCTFail("Expected MetadataConflictError, got \(error)")
            }
            XCTAssertEqual(conflict.fields, ["CUSTOMNOTE"])
        }
        XCTAssertEqual(try TagLibAudioMetadataPipeline().rawMetadataValueMap(for: original.url)["CUSTOMNOTE"], ["disk-edit"])

        // 2) Defensively, even an unnormalized lowercase draft passed directly to the resolver
        //    must still detect the conflict and preserve the external edit.
        var unnormalizedDraft = try XCTUnwrap(original.metadataConflictBaseline?.values)
        unnormalizedDraft["customnote"] = ["user-edit"]
        XCTAssertThrowsError(try saveRaw(unnormalizedDraft, original: original, policy: .mergeNonConflicting)) { error in
            guard let conflict = error as? MetadataConflictError else {
                return XCTFail("Expected MetadataConflictError, got \(error)")
            }
            XCTAssertEqual(conflict.fields, ["CUSTOMNOTE"])
        }
        XCTAssertEqual(try TagLibAudioMetadataPipeline().rawMetadataValueMap(for: original.url)["CUSTOMNOTE"], ["disk-edit"])

        // 3) Same-revision Apply cleanly replaces the existing custom value.
        let fresh = try await TagLibAudioMetadataPipeline().loadAudioFile(at: original.url, id: UUID())
        let freshStore = MetadataEditorStore(metadataPipeline: FixtureConflictPipeline())
        freshStore.present(targetFiles: [fresh])
        for _ in 0..<200 where freshStore.isLoading {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertFalse(freshStore.isLoading)
        XCTAssertEqual(freshStore.addField(key: "customnote", values: ["final-edit"]), .applied)
        _ = try saveRaw(try XCTUnwrap(freshStore.draftPropertyMaps[fresh.id]), original: fresh, policy: .mergeNonConflicting)
        XCTAssertEqual(try TagLibAudioMetadataPipeline().rawMetadataValueMap(for: original.url)["CUSTOMNOTE"], ["final-edit"])
    }

    @MainActor
    private func waitForInspectorSave(_ viewModel: AudioViewModel) async throws {
        for _ in 0..<300 {
            if viewModel.metadataSaveProgress == nil { return }
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("Inspector save did not finish")
    }

    @MainActor
    private func rewriteInPlace(_ bytes: Data, at url: URL) throws {
        let handle = try FileHandle(forUpdating: url)
        defer { try? handle.close() }
        try handle.truncate(atOffset: 0)
        try handle.write(contentsOf: bytes)
        try handle.synchronize()
    }

    @MainActor
    private func save(_ draft: SingleFileEditModel, original file: AudioFile, policy: MetadataConflictPolicy) throws -> AudioMetadataWriteResult {
        try MetadataConflictResolver.writeMetadata(
            MetadataEditPayload(draft, comparedTo: file),
            original: try XCTUnwrap(file.metadataConflictBaseline),
            originalFingerprint: try XCTUnwrap(file.fileFingerprint),
            originalVersion: try XCTUnwrap(file.metadataFileVersion),
            policy: policy, pipeline: TagLibAudioMetadataPipeline(), url: file.url
        )
    }

    @MainActor
    private func saveRaw(_ draft: RawMetadataValueMap, original file: AudioFile, policy: MetadataConflictPolicy) throws -> AudioMetadataWriteResult {
        try MetadataConflictResolver.writeRawMetadata(
            draft, original: try XCTUnwrap(file.metadataConflictBaseline),
            originalFingerprint: try XCTUnwrap(file.fileFingerprint),
            originalVersion: try XCTUnwrap(file.metadataFileVersion),
            policy: policy, pipeline: TagLibAudioMetadataPipeline(), url: file.url
        )
    }

    @MainActor
    private func loadedFixture(extra: RawMetadataValueMap = [:]) async throws -> AudioFile {
        let bundle = Bundle(for: Self.self)
        let fixture = try XCTUnwrap(bundle.url(forResource: "testAudioFile.flac", withExtension: nil, subdirectory: "Fixtures/Audio")
            ?? bundle.url(forResource: "testAudioFile.flac", withExtension: nil))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("AudioMatorConflict-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("test.flac")
        try FileManager.default.copyItem(at: fixture, to: url)
        _ = try TagLibMetadataManager.applyRawMetadataPatch(
            RawMetadataPatch(valuesToSet: ["TITLE": ["Original"], "ARTIST": ["Original artist"], "ALBUM": ["Original album"]].merging(extra) { _, extra in extra }), to: url
        )
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: url.path)
        return try await TagLibAudioMetadataPipeline().loadAudioFile(at: url, id: UUID())
    }

    /// Simulates an external editor writing in place, without replacing identity.
    @MainActor
    private func externalChange(_ values: RawMetadataValueMap, at url: URL) throws {
        let copy = url.deletingLastPathComponent().appendingPathComponent("external.flac")
        try FileManager.default.copyItem(at: url, to: copy)
        defer { try? FileManager.default.removeItem(at: copy) }
        _ = try TagLibMetadataManager.applyRawMetadataPatch(RawMetadataPatch(valuesToSet: values), to: copy)
        let bytes = try Data(contentsOf: copy)
        let handle = try FileHandle(forUpdating: url)
        defer { try? handle.close() }
        try handle.truncate(atOffset: 0)
        try handle.write(contentsOf: bytes)
        try handle.synchronize()
    }

    @MainActor
    private func isolatedDefaults() -> UserDefaults {
        let name = "AudioMatorConflictTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        addTeardownBlock { defaults.removePersistentDomain(forName: name) }
        return defaults
    }

    @MainActor
    private func selectedViewModel(_ file: AudioFile, defaults: UserDefaults? = nil) -> AudioViewModel {
        let defaults = defaults ?? isolatedDefaults()
        let logURL = file.url.deletingLastPathComponent().appendingPathComponent("issues.json")
        let viewModel = AudioViewModel(
            watchedFolderStore: WatchedFolderStore(userDefaults: defaults),
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: FixtureConflictPipeline(), saveIssueLogStore: SaveIssueLogStore(fileURL: logURL),
            conflictPolicyDefaults: defaults
        )
        viewModel.mergeQuickImportFiles([file])
        viewModel.setSelectedAudioIDs([file.id])
        return viewModel
    }
}

nonisolated private final class ConflictWriteRecorder: @unchecked Sendable {
    struct RawWrite {
        let patch: RawMetadataPatch
        let expectedVersion: MetadataFileVersion?
    }

    private let lock = NSLock()
    private var rawWritesStorage: [RawWrite] = []
    private var metadataWriteCountStorage = 0

    var rawWrites: [RawWrite] { lock.withLock { rawWritesStorage } }
    var metadataWriteCount: Int { lock.withLock { metadataWriteCountStorage } }
    var totalWriteCount: Int { rawWrites.count + metadataWriteCount }

    func recordRaw(_ patch: RawMetadataPatch, expectedVersion: MetadataFileVersion?) {
        lock.withLock { rawWritesStorage.append(RawWrite(patch: patch, expectedVersion: expectedVersion)) }
    }

    func recordMetadata(expectedVersion: MetadataFileVersion?) {
        lock.withLock { metadataWriteCountStorage += 1 }
    }
}

// Test-owned temporary files already have access. Skip only the production
// folder permission UI; all reads and commits still use the real adapter.
private struct FixtureConflictPipeline: AudioMetadataPipeline {
    let raceBeforeWrite: Bool
    let artworkOverride: [StructuredArtwork]?
    let reads: ConflictSnapshotReadCounter?
    let writes: ConflictWriteRecorder?
    nonisolated init(
        raceBeforeWrite: Bool = false,
        artworkOverride: [StructuredArtwork]? = nil,
        reads: ConflictSnapshotReadCounter? = nil,
        writes: ConflictWriteRecorder? = nil
    ) {
        self.raceBeforeWrite = raceBeforeWrite
        self.artworkOverride = artworkOverride
        self.reads = reads
        self.writes = writes
    }
    private let base = TagLibAudioMetadataPipeline()
    nonisolated func loadAudioFile(at url: URL, id: UUID) async throws -> AudioFile { try await base.loadAudioFile(at: url, id: id) }
    nonisolated func metadataFileVersion(at url: URL) throws -> MetadataFileVersion { try base.metadataFileVersion(at: url) }
    nonisolated func conflictSnapshot(for url: URL) throws -> MetadataSnapshot {
        reads?.record()
        var snapshot = try base.conflictSnapshot(for: url)
        if let artworkOverride { snapshot.structured.artwork = artworkOverride }
        return snapshot
    }
    nonisolated func rawMetadataDumpText(for url: URL) -> String? { base.rawMetadataDumpText(for: url) }
    nonisolated func rawMetadataValueMap(for url: URL) throws -> RawMetadataValueMap { try base.rawMetadataValueMap(for: url) }
    nonisolated func writeMetadata(_ edit: MetadataEditPayload, to url: URL, expectedVersion: MetadataFileVersion?) throws -> AudioMetadataWriteResult {
        if raceBeforeWrite { try FileManager.default.setAttributes([.posixPermissions: 0o640], ofItemAtPath: url.path) }
        writes?.recordMetadata(expectedVersion: expectedVersion)
        return try base.writeMetadata(edit, to: url, expectedVersion: expectedVersion)
    }
    nonisolated func writeRawMetadataPatch(_ patch: RawMetadataPatch, to url: URL, expectedVersion: MetadataFileVersion?) throws -> AudioMetadataWriteResult {
        if raceBeforeWrite { try FileManager.default.setAttributes([.posixPermissions: 0o640], ofItemAtPath: url.path) }
        writes?.recordRaw(patch, expectedVersion: expectedVersion)
        return try base.writeRawMetadataPatch(patch, to: url, expectedVersion: expectedVersion)
    }
    nonisolated func writeMetadata(_ edit: MetadataEditPayload, to url: URL, expectedVersion: MetadataFileVersion, expectedAudioContent: MetadataAudioContentIdentity) throws -> AudioMetadataWriteResult {
        if raceBeforeWrite { try FileManager.default.setAttributes([.posixPermissions: 0o640], ofItemAtPath: url.path) }
        writes?.recordMetadata(expectedVersion: expectedVersion)
        return try base.writeMetadata(edit, to: url, expectedVersion: expectedVersion, expectedAudioContent: expectedAudioContent)
    }
    nonisolated func writeRawMetadataPatch(_ patch: RawMetadataPatch, to url: URL, expectedVersion: MetadataFileVersion, expectedAudioContent: MetadataAudioContentIdentity) throws -> AudioMetadataWriteResult {
        if raceBeforeWrite { try FileManager.default.setAttributes([.posixPermissions: 0o640], ofItemAtPath: url.path) }
        writes?.recordRaw(patch, expectedVersion: expectedVersion)
        return try base.writeRawMetadataPatch(patch, to: url, expectedVersion: expectedVersion, expectedAudioContent: expectedAudioContent)
    }
    nonisolated func eraseAllMetadata(at url: URL, expectedVersion: MetadataFileVersion?) throws -> AudioMetadataWriteResult { try base.eraseAllMetadata(at: url, expectedVersion: expectedVersion) }
}

private final class ConflictSnapshotReadCounter: @unchecked Sendable {
    private let lock = NSLock()
    nonisolated(unsafe) private var value = 0
    nonisolated var count: Int { lock.withLock { value } }
    nonisolated func record() { lock.withLock { value += 1 } }
}
