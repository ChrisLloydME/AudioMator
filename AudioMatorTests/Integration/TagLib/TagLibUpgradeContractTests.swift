import Foundation
import TagLibAudioMetadata
import XCTest
@testable import AudioMator

nonisolated final class TagLibUpgradeContractTests: XCTestCase {
    @MainActor
    func testExactDependencyPinMatchesProjectAndCurrentDisclosures() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let version = "0.8.6"
        let revision = "3bda42a922d01c9493b4a870cc88f8168d7e5a9f"
        let project = try String(contentsOf: root.appendingPathComponent("AudioMator.xcodeproj/project.pbxproj"), encoding: .utf8)
        XCTAssertTrue(project.contains("kind = exactVersion;\n\t\t\t\tversion = \(version);"))
        XCTAssertTrue(project.contains("repositoryURL = \"https://github.com/ChrisLloydME/TagLibAudioMetadata.git\";"))
        XCTAssertFalse(project.contains("XCLocalSwiftPackageReference"), "A local path override must never be committed")
        XCTAssertEqual(LicenseDisclosure.entry(for: .tagLibAudioMetadata)?.version, version)
        // Published-tag adoption requires a real remote lock. A missing lock
        // or an unrelated 40-character revision must fail this contract.
        let resolvedURL = root.appendingPathComponent("AudioMator.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved")
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: resolvedURL)) as? [String: Any])
        let pins = try XCTUnwrap(object["pins"] as? [[String: Any]])
        let pin = try XCTUnwrap(pins.first { $0["identity"] as? String == "taglibaudiometadata" })
        XCTAssertEqual(pin["kind"] as? String, "remoteSourceControl")
        XCTAssertEqual(pin["location"] as? String, "https://github.com/ChrisLloydME/TagLibAudioMetadata.git")
        let state = try XCTUnwrap(pin["state"] as? [String: String])
        XCTAssertEqual(state["version"], version)
        XCTAssertEqual(state["revision"], revision)
        XCTAssertEqual(MetadataMappingCatalog.contractVersion, "AM-TLAM-MAPPING-2.2")
        XCTAssertEqual(MetadataFieldRegistry.schema(for: .year)?.semanticKey, "YEAR")
        XCTAssertEqual(MetadataFieldRegistry.canonicalSchema(forSemanticKey: "YEAR")?.key, .year)
        XCTAssertEqual(MetadataFieldRegistry.schema(for: .standaloneDate)?.semanticKey, "DATE")
        XCTAssertEqual(MetadataFieldRegistry.schema(for: .releaseDate)?.semanticKey, "RELEASEDATE")
        XCTAssertEqual(MetadataFieldRegistry.schema(for: .originalReleaseDate)?.semanticKey, "ORIGINALDATE")
        XCTAssertNotNil(MetadataFieldRegistry.schema(for: .standaloneDate)?.writeTarget(for: MetadataNativeFamily.mp4))
        XCTAssertEqual(
            MetadataFieldRegistry.schema(for: .rate)?.capability(for: MetadataNativeFamily.mp4),
            .readOnly
        )
        for path in ["AGENTS.md", "Docs/Development/BUILD.md", "Docs/Reference/CONFIGURATION.md", "Docs/THIRD_PARTY_NOTICES.md"] {
            let text = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            XCTAssertTrue(text.contains(version), path)
            XCTAssertTrue(text.contains("https://github.com/ChrisLloydME/TagLibAudioMetadata"), path)
        }
    }

    @MainActor
    func testExistentialRawProjectionAndValueMapDeltaKeepAdapterContract() async throws {
        let url = try fixture()
        let concrete = TagLibAudioMetadataPipeline()
        let pipeline: any AudioMetadataPipeline = concrete
        _ = try pipeline.writeRawMetadataPatch(RawMetadataPatch(valuesToSet: [
            "TRACKNUMBER": ["07/12"], "CUSTOM-KEEP": ["A", "B"]
        ]), to: url, expectedVersion: nil)

        // The raw read requirement dispatches through the existential witness, so
        // the exact ordered value arrays must be identical for
        // `any AudioMetadataPipeline` and the concrete adapter. The removed scalar
        // property-map projection neither belongs to this contract nor is required
        // to prove it.
        let existentialValues = try pipeline.rawMetadataValueMap(for: url)
        XCTAssertEqual(existentialValues, try concrete.rawMetadataValueMap(for: url))
        XCTAssertEqual(existentialValues["TRACKNUMBER"], ["07/12"])
        XCTAssertEqual(existentialValues["CUSTOM-KEEP"], ["A", "B"])

        var values = existentialValues
        values["TITLE"] = ["Via existential"]
        _ = try pipeline.writeRawMetadataValueMap(values, to: url, expectedVersion: pipeline.metadataFileVersion(at: url))
        XCTAssertEqual(try pipeline.rawMetadataValueMap(for: url), values)
    }

    func testFLACSemanticCommentSetReplaceAndClearContract() throws {
        let url = try fixture()
        for text in ["Probe Comment", "Replacement Comment"] {
            let before = try Data(contentsOf: url)
            do {
                _ = try TagLibMetadataManager.applyMetadataPatch(
                    MetadataPatch(fields: [.comment: .text(text)]), to: url
                )
            } catch {
                XCTAssertEqual(try Data(contentsOf: url), before, "A rejected package write must preserve the original")
                throw error // Keep the upstream blocker visible; never substitute a raw patch.
            }
            XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: url).comment, text)
        }
        _ = try TagLibMetadataManager.applyMetadataPatch(MetadataPatch(fields: [.comment: .remove]), to: url)
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: url).comment, "")
    }

    @MainActor
    func testUnavailableAudioIdentityRequiresReloadAfterRevisionChange() async throws {
        let url = try fixture(extension: "aac")
        let pipeline = TagLibAudioMetadataPipeline()
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let baseline = try XCTUnwrap(file.metadataConflictBaseline)
        XCTAssertNil(baseline.audioContentIdentity)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        let bytes = try Data(contentsOf: url)
        var edit = SingleFileEditModel(from: file)
        edit.title = "Stale title"
        var raw = baseline.values
        raw["TITLE"] = [edit.title]
        for policy in MetadataConflictPolicy.allCases {
            XCTAssertThrowsError(try MetadataConflictResolver.writeMetadata(
                MetadataEditPayload(edit, comparedTo: file), original: baseline,
                originalFingerprint: try XCTUnwrap(file.fileFingerprint), originalVersion: try XCTUnwrap(file.metadataFileVersion),
                policy: policy, pipeline: pipeline, url: url
            ))
            XCTAssertThrowsError(try MetadataConflictResolver.writeRawMetadata(
                raw, original: baseline, originalFingerprint: try XCTUnwrap(file.fileFingerprint),
                originalVersion: try XCTUnwrap(file.metadataFileVersion), policy: policy, pipeline: pipeline, url: url
            ))
            XCTAssertEqual(try Data(contentsOf: url), bytes)
        }
    }

    @MainActor
    func testExpandedAudioIdentityMergesSameEntryExternalTagChanges() async throws {
        let pipeline = TagLibAudioMetadataPipeline()
        for ext in ["mp3", "m4a", "ogg"] {
            let url = try fixture(extension: ext)
            let file = try await pipeline.browseAudioFile(at: url, id: UUID())
            let observation = try XCTUnwrap(file.observation)
            let token = try XCTUnwrap(MetadataConflictResolver.captureAudioContent(for: observation, pipeline: pipeline), ext)
            let original = observation.conflictBaseline.bindingAudioContent(token)

            // The other editor saves on a copy. Publish its bytes into the same file entry.
            let copy = url.deletingLastPathComponent().appendingPathComponent("external.\(ext)")
            try FileManager.default.copyItem(at: url, to: copy)
            let externalArtist = "External Artist"
            _ = try TagLibMetadataManager.applyMetadataPatch(
                MetadataPatch(fields: [.artist: .text(externalArtist)]), to: copy
            )
            try Data(contentsOf: copy).write(to: url)
            XCTAssertEqual(try AudioFileFingerprint.capture(at: url).fileNumber, observation.fingerprint.fileNumber, ext)
            let external = try pipeline.conflictSnapshot(for: url)
            XCTAssertNotEqual(external.fileVersion, observation.version, ext)
            XCTAssertEqual(external.audioContentIdentity, token, ext)
            XCTAssertEqual(external.basic.artist, externalArtist, ext)

            var draft = SingleFileEditModel(from: file)
            draft.title = "AudioMator Title"
            _ = try MetadataConflictResolver.writeMetadata(
                MetadataEditPayload(draft, comparedTo: file), original: original,
                originalFingerprint: observation.fingerprint, originalVersion: observation.version,
                policy: .mergeNonConflicting, pipeline: pipeline, url: url
            )
            let saved = try pipeline.conflictSnapshot(for: url)
            XCTAssertEqual(saved.basic.artist, externalArtist, ext)
            XCTAssertEqual(saved.basic.title, draft.title, ext)
            XCTAssertEqual(saved.audioContentIdentity, token, ext)
        }
    }

    @MainActor
    func testExpandedAudioIdentityRejectsChangedEncodedAudioInSameEntry() async throws {
        let pipeline = TagLibAudioMetadataPipeline()
        for ext in ["mp3", "m4a", "ogg"] {
            let url = try fixture(extension: ext)
            let file = try await pipeline.browseAudioFile(at: url, id: UUID())
            let observation = try XCTUnwrap(file.observation)
            let token = try XCTUnwrap(MetadataConflictResolver.captureAudioContent(for: observation, pipeline: pipeline), ext)
            let original = observation.conflictBaseline.bindingAudioContent(token)

            var bytes = try Data(contentsOf: url)
            try Self.changeEncodedAudio(in: &bytes, extension: ext)
            try bytes.write(to: url)
            XCTAssertEqual(try AudioFileFingerprint.capture(at: url).fileNumber, observation.fingerprint.fileNumber, ext)
            let current = try pipeline.conflictSnapshot(for: url)
            XCTAssertNotEqual(current.fileVersion, observation.version, ext)
            XCTAssertNotEqual(try XCTUnwrap(current.audioContentIdentity, ext), token, ext)
            XCTAssertEqual(current.basic.title, file.title, ext)
            XCTAssertEqual(current.basic.artist, file.artist, ext)

            var draft = SingleFileEditModel(from: file)
            draft.title = "Must not save over changed audio"
            for policy in MetadataConflictPolicy.allCases {
                XCTAssertThrowsError(try MetadataConflictResolver.writeMetadata(
                    MetadataEditPayload(draft, comparedTo: file), original: original,
                    originalFingerprint: observation.fingerprint, originalVersion: observation.version,
                    policy: policy, pipeline: pipeline, url: url
                ), ext)
                XCTAssertEqual(try Data(contentsOf: url), bytes, ext)
            }
        }
    }

    /// MP3 and M4A offsets are in the second encoded packet of the committed
    /// fixture (from ffprobe packet positions). They leave container headers intact.
    private static func changeEncodedAudio(in bytes: inout Data, extension ext: String) throws {
        switch ext {
        case "mp3":
            XCTAssertEqual(bytes[25_859], 0x55)
            bytes[25_859] ^= 1
        case "m4a":
            XCTAssertEqual(bytes[56], 0x14)
            bytes[56] ^= 1
        case "ogg":
            // Recompute the final Vorbis audio page checksum so the package can
            // still establish audio continuity evidence for this changed stream.
            let capture = try XCTUnwrap(bytes.range(of: Data("OggS".utf8), options: .backwards))
            let page = capture.lowerBound
            guard bytes.count - page >= 27, bytes[page + 5] & 4 != 0 else {
                throw CocoaError(.fileReadCorruptFile)
            }
            let payload = page + 27 + Int(bytes[page + 26])
            guard payload < bytes.count else { throw CocoaError(.fileReadCorruptFile) }
            bytes[payload + (bytes.count - payload) / 2] ^= 1
            bytes.replaceSubrange((page + 22)..<(page + 26), with: repeatElement(UInt8.zero, count: 4))
            var crc: UInt32 = 0
            for byte in bytes[page...] {
                crc ^= UInt32(byte) << 24
                for _ in 0..<8 {
                    crc = (crc << 1) ^ (crc & 0x8000_0000 == 0 ? 0 : 0x04C1_1DB7)
                }
            }
            for offset in 0..<4 {
                bytes[page + 22 + offset] = UInt8(truncatingIfNeeded: crc >> (8 * offset))
            }
        default:
            throw CocoaError(.featureUnsupported)
        }
    }

    @MainActor
    func testSemanticNumberOnlyEditsPreserveExistingTotals() async throws {
        for ext in ["mp3", "m4a", "flac", "aac", "ogg", "wav"] {
            let url = try fixture(extension: ext)
            _ = try TagLibMetadataManager.applyMetadataPatch(
                MetadataPatch(numberText: MetadataNumberTextPatch(trackNumberText: "07/12", discNumberText: "02/03")), to: url
            )
            let pipeline = TagLibAudioMetadataPipeline()
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            var edit = SingleFileEditModel(from: file)
            edit.setTrackNumberText("08")
            edit.setDiscNumberText("03")
            _ = try pipeline.writeMetadata(MetadataEditPayload(edit, comparedTo: file), to: url, expectedVersion: file.metadataFileVersion)
            let saved = try TagLibMetadataManager.readMetadataResult(from: url)
            XCTAssertEqual(saved.track, 8, ext)
            XCTAssertEqual(saved.trackTotal, 12, ext)
            XCTAssertEqual(saved.disc, 3, ext)
            XCTAssertEqual(saved.discTotal, 3, ext)
            XCTAssertEqual(saved.title, file.title, ext)
        }
    }

    @MainActor
    func testBrowseUsesOneSnapshotAndBindsAudioContentOnlyAtTheLoadedRevision() async throws {
        let url = try fixture()
        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(numberText: MetadataNumberTextPatch(trackNumberText: "07/12")), to: url
        )
        var requests: [Bool] = []
        let file = try await AudioFile(url: url) { url, includingAudioContent in
            requests.append(includingAudioContent)
            return try TagLibMetadataManager.readSnapshot(from: url, includingAudioContent: includingAudioContent)
        }
        XCTAssertEqual(requests, [false])
        XCTAssertEqual(file.trackNumberText, "07/12")
        XCTAssertEqual(file.trackTotal, 12)
        let observation = try XCTUnwrap(file.observation)
        XCTAssertNil(observation.conflictBaseline.audioContentIdentity)

        let pipeline = TagLibAudioMetadataPipeline()
        let browsed = try await pipeline.browseAudioFile(at: url, id: file.id)
        XCTAssertNil(browsed.metadataConflictBaseline?.audioContentIdentity)
        let identity = try XCTUnwrap(MetadataConflictResolver.captureAudioContent(for: observation, pipeline: pipeline))
        let baseline = observation.conflictBaseline.bindingAudioContent(identity)
        XCTAssertEqual(baseline.audioContentIdentity, try pipeline.conflictSnapshot(for: url).audioContentIdentity)
        XCTAssertEqual(baseline.values, observation.conflictBaseline.values)
        XCTAssertEqual(try pipeline.metadataFileVersion(at: url), observation.version)

        // Change the revision in place so entry identity alone cannot reject it.
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1_234_567)],
                                              ofItemAtPath: url.path)
        XCTAssertNotEqual(try pipeline.metadataFileVersion(at: url), observation.version)
        XCTAssertThrowsError(try MetadataConflictResolver.captureAudioContent(for: observation, pipeline: pipeline)) {
            guard case TagLibManagerError.fileChanged = $0 else { return XCTFail("Unexpected error: \($0)") }
        }
        XCTAssertNil(file.metadataConflictBaseline?.audioContentIdentity)
        var edit = SingleFileEditModel(from: file)
        edit.title = "Must reload first"
        let bytes = try Data(contentsOf: url)
        XCTAssertThrowsError(try MetadataConflictResolver.writeMetadata(
            MetadataEditPayload(edit, comparedTo: file), original: observation.conflictBaseline,
            originalFingerprint: observation.fingerprint, originalVersion: observation.version,
            policy: .mergeNonConflicting, pipeline: pipeline, url: url
        ))
        XCTAssertEqual(try Data(contentsOf: url), bytes)
    }

    @MainActor
    func testLongFilenameCanSaveWithAnExactVersion() async throws {
        let original = try fixture()
        let url = original.deletingLastPathComponent()
            .appendingPathComponent(String(repeating: "a", count: 240) + ".flac")
        try FileManager.default.moveItem(at: original, to: url)

        let pipeline = TagLibAudioMetadataPipeline()
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        var edit = SingleFileEditModel(from: file)
        edit.title = "Versioned edit at a long filename"
        _ = try pipeline.writeMetadata(
            MetadataEditPayload(edit, comparedTo: file),
            to: url,
            expectedVersion: XCTUnwrap(file.metadataFileVersion)
        )
        let reloaded = try await pipeline.loadAudioFile(at: url, id: file.id)
        XCTAssertEqual(reloaded.title, edit.title)
        XCTAssertEqual(reloaded.artist, file.artist)
    }

    private func fixture(extension ext: String = "flac") throws -> URL {
        let bundle = Bundle(for: Self.self)
        let name = "testAudioFile.\(ext)"
        let source = try XCTUnwrap(bundle.url(forResource: name, withExtension: nil, subdirectory: "Fixtures/Audio")
            ?? bundle.url(forResource: name, withExtension: nil))
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent(name)
        try FileManager.default.copyItem(at: source, to: url)
        return url
    }
}
