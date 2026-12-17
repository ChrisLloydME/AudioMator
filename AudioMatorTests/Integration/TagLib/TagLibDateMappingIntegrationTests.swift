import Foundation
import TagLibAudioMetadata
import XCTest
@testable import AudioMator

/// Native-oracle coverage for the four independent date identities.
nonisolated final class TagLibDateMappingIntegrationTests: XCTestCase {
    private static let audioFixtureNames = [
        "testAudioFile.mp3",
        "testAudioFile.m4a",
        "testAudioFile.flac",
        "testAudioFile.ogg",
        "testAudioFile.aac",
        "testAudioFile.wav",
    ]

    @MainActor
    func testFullExampleAndIndependentSetClearUseNativeStorage() async throws {
        let expectedYear = "2004"
        let expectedDate = "2008-03-04"
        let expectedRelease = "2017-06-09"
        let expectedOriginal = "1999-11-12"

        for fixtureName in Self.audioFixtureNames {
            let url = try writableFixture(extension: fixtureName)
            defer { removeTemporaryFixtureDirectory(containing: url) }

            _ = try TagLibMetadataManager.applyMetadataPatch(
                MetadataPatch(fields: [
                    .year: .text(expectedYear),
                    .standaloneDate: .text(expectedDate),
                    .releaseDate: .text(expectedRelease),
                    .originalReleaseDate: .text(expectedOriginal),
                ]),
                to: url
            )

            let snapshot = try TagLibMetadataManager.readSnapshot(from: url)
            let ext = url.pathExtension
            XCTAssertEqual(nativeValues(.year, snapshot: snapshot, extension: ext), [expectedYear], fixtureName)
            XCTAssertEqual(nativeValues(.standaloneDate, snapshot: snapshot, extension: ext), [expectedDate], fixtureName)
            XCTAssertEqual(nativeValues(.releaseDate, snapshot: snapshot, extension: ext), [expectedRelease], fixtureName)
            XCTAssertEqual(nativeValues(.originalReleaseDate, snapshot: snapshot, extension: ext), [expectedOriginal], fixtureName)

            let pipeline = TagLibAudioMetadataPipeline()
            var file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let yearObserved1 = file.year
            XCTAssertEqual(yearObserved1, expectedYear, fixtureName)
            let dateObserved2 = file.date
            XCTAssertEqual(dateObserved2, expectedDate, fixtureName)
            let releaseDateObserved3 = file.releaseDate
            XCTAssertEqual(releaseDateObserved3, expectedRelease, fixtureName)
            let originalReleaseDateObserved108 = file.originalReleaseDate
            XCTAssertEqual(originalReleaseDateObserved108, expectedOriginal, fixtureName)
            let yearObserved107 = file.year
            let releaseDateObserved106 = file.releaseDate
            XCTAssertNotEqual(yearObserved107, releaseDateObserved106, fixtureName)

            // Change only YEAR.
            var edit = SingleFileEditModel(from: file)
            edit.year = "2005"
            let payload = MetadataEditPayload(edit, comparedTo: file)
            let changedFieldsObserved4 = payload.changedFields
            XCTAssertEqual(changedFieldsObserved4, [.year], fixtureName)
            let patch = try TagLibAudioMetadataPipeline.metadataPatchForWrite(from: payload)
            XCTAssertEqual(patch.fields, [.year: .text("2005")], fixtureName)
            _ = try pipeline.writeMetadata(payload, to: url, expectedVersion: file.metadataFileVersion)

            file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let yearObserved105 = file.year
            XCTAssertEqual(yearObserved105, "2005", fixtureName)
            let dateObserved5 = file.date
            XCTAssertEqual(dateObserved5, expectedDate, fixtureName)
            let releaseDateObserved6 = file.releaseDate
            XCTAssertEqual(releaseDateObserved6, expectedRelease, fixtureName)
            let originalReleaseDateObserved7 = file.originalReleaseDate
            XCTAssertEqual(originalReleaseDateObserved7, expectedOriginal, fixtureName)

            // Clear only DATE. YEAR and both other date owners must remain
            // independent through the published package's native verification.
            edit = SingleFileEditModel(from: file)
            edit.date = ""
            let clearPayload = MetadataEditPayload(edit, comparedTo: file)
            let changedFieldsObserved8 = clearPayload.changedFields
            XCTAssertEqual(changedFieldsObserved8, [.standaloneDate], fixtureName)
            _ = try pipeline.writeMetadata(clearPayload, to: url, expectedVersion: file.metadataFileVersion)

            file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let dateObserved9 = file.date
            XCTAssertEqual(dateObserved9, "", fixtureName)
            let yearObserved10 = file.year
            XCTAssertEqual(yearObserved10, "2005", fixtureName)
            let releaseDateObserved11 = file.releaseDate
            XCTAssertEqual(releaseDateObserved11, expectedRelease, fixtureName)
            let originalReleaseDateObserved12 = file.originalReleaseDate
            XCTAssertEqual(originalReleaseDateObserved12, expectedOriginal, fixtureName)
        }
    }

    @MainActor
    func testFullYearTextSurvivesCopyUnrelatedEditExportAndReload() async throws {
        let url = try writableFixture(extension: "testAudioFile.flac")
        defer { removeTemporaryFixtureDirectory(containing: url) }

        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(fields: [.year: .text("2004-07-15")]),
            to: url
        )
        let pipeline = TagLibAudioMetadataPipeline()
        var file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let yearObserved13 = file.year
        XCTAssertEqual(yearObserved13, "2004-07-15")
        let dateObserved14 = file.date
        XCTAssertEqual(dateObserved14, "")
        XCTAssertEqual(MetadataExchangeField.year.value(from: file, index: 0, relativeBasePath: nil), "2004-07-15")

        var edit = SingleFileEditModel(from: file)
        XCTAssertEqual(edit.year, "2004-07-15")
        edit.title = "Unrelated Title Edit"
        _ = try pipeline.writeMetadata(
            MetadataEditPayload(edit, comparedTo: file),
            to: url,
            expectedVersion: file.metadataFileVersion
        )

        file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let yearObserved15 = file.year
        XCTAssertEqual(yearObserved15, "2004-07-15")
        let titleObserved16 = file.title
        XCTAssertEqual(titleObserved16, "Unrelated Title Edit")
        XCTAssertEqual(
            try TagLibMetadataManager.readSnapshot(from: url).raw
                .properties.first { $0.key == "YEAR" }?.values,
            ["2004-07-15"]
        )

        // A no-op payload must not mutate the file.
        let bytes = try Data(contentsOf: url)
        let payload = MetadataEditPayload(SingleFileEditModel(from: file), comparedTo: file)
        XCTAssertTrue(try TagLibAudioMetadataPipeline.metadataPatchForWrite(from: payload).isEmpty)
        let result = try MetadataConflictResolver.writeMetadata(
            payload,
            original: try XCTUnwrap(file.metadataConflictBaseline),
            originalFingerprint: try XCTUnwrap(file.fileFingerprint),
            originalVersion: try XCTUnwrap(file.metadataFileVersion),
            policy: .requireReload,
            pipeline: pipeline,
            url: url
        )
        let warningsObserved17 = result.warnings
        XCTAssertTrue(warningsObserved17.isEmpty)
        XCTAssertEqual(try Data(contentsOf: url), bytes)
    }

    @MainActor
    func testMP4YearIsEditableAndDoesNotTouchReleaseDate() async throws {
        let url = try writableFixture(extension: "testAudioFile.m4a")
        defer { removeTemporaryFixtureDirectory(containing: url) }

        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(fields: [
                .year: .text("1990"),
                .standaloneDate: .text("2008-03-04"),
                .releaseDate: .text("2017-06-09"),
                .originalReleaseDate: .text("1999-11-12"),
            ]),
            to: url
        )
        let pipeline = TagLibAudioMetadataPipeline()
        var file = try await pipeline.loadAudioFile(at: url, id: UUID())

        var edit = SingleFileEditModel(from: file)
        edit.year = "2004"
        let payload = MetadataEditPayload(edit, comparedTo: file)
        let changedFieldsObserved18 = payload.changedFields
        XCTAssertEqual(changedFieldsObserved18, [.year])
        _ = try pipeline.writeMetadata(payload, to: url, expectedVersion: file.metadataFileVersion)

        file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let yearObserved104 = file.year
        XCTAssertEqual(yearObserved104, "2004")
        let dateObserved19 = file.date
        XCTAssertEqual(dateObserved19, "2008-03-04")
        let releaseDateObserved20 = file.releaseDate
        XCTAssertEqual(releaseDateObserved20, "2017-06-09")
        let originalReleaseDateObserved21 = file.originalReleaseDate
        XCTAssertEqual(originalReleaseDateObserved21, "1999-11-12")

        let snapshot = try TagLibMetadataManager.readSnapshot(from: url)
        XCTAssertEqual(nativeValues(.year, snapshot: snapshot, extension: "m4a"), ["2004"])
        XCTAssertEqual(nativeValues(.standaloneDate, snapshot: snapshot, extension: "m4a"), ["2008-03-04"])
        XCTAssertEqual(nativeValues(.releaseDate, snapshot: snapshot, extension: "m4a"), ["2017-06-09"])

        edit = SingleFileEditModel(from: file)
        edit.year = ""
        _ = try pipeline.writeMetadata(
            MetadataEditPayload(edit, comparedTo: file),
            to: url,
            expectedVersion: file.metadataFileVersion
        )
        let cleared = try await pipeline.loadAudioFile(at: url, id: UUID())
        let yearObserved103 = cleared.year
        XCTAssertEqual(yearObserved103, "")
        let releaseDateObserved23 = cleared.releaseDate
        XCTAssertEqual(releaseDateObserved23, "2017-06-09")
        let dateObserved24 = cleared.date
        XCTAssertEqual(dateObserved24, "2008-03-04")
    }

    @MainActor
    func testID3v23DateWriteFailsSafelyWithoutChangingBytes() async throws {
        let source = try bundledAudioFixtureURL(named: "testAudioFile.mp3")
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("v23.mp3")
        let v23 = try ID3v23FixtureBuilder.makeID3v23Copy(of: source)
        try v23.write(to: url)

        let pipeline = TagLibAudioMetadataPipeline()
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        // Literal v2.3 owners remain independent even though TagLib's engine
        // synthesizes a TDRC projection internally. The package now reads the
        // native evidence; concrete v2.3 date writes remain read-only.
        let yearObserved102 = file.year
        XCTAssertEqual(yearObserved102, "2004")
        let dateObserved101 = file.date
        XCTAssertEqual(dateObserved101, "0304")

        for candidate in ["2008-03-04", "0403"] {
            let before = try Data(contentsOf: url)
            XCTAssertThrowsError(
                try TagLibMetadataManager.applyMetadataPatch(
                    MetadataPatch(fields: [.standaloneDate: .text(candidate)]),
                    to: url
                ),
                "ID3v2.3 DATE writes must remain safely read-only"
            )
            XCTAssertEqual(try Data(contentsOf: url), before)
        }

        // The old successful YEAR assertion lost independent v2.3 DATE.
        // The concrete layout is now honestly read-only, not silently coerced.
        XCTAssertEqual(file.metadataConflictBaseline?.structured.id3v2MajorVersion, 3)
        XCTAssertNotNil(MetadataExchangePlanner.makeCSVExportPlan(template: "{{year}}", includeHeaderRow: true, targetFiles: [file]).validationMessage)
        XCTAssertNotNil(MetadataExchangePlanner.makeTextExportPlan(template: "{{year}}", targetFiles: [file]).validationMessage)
        XCTAssertFalse(MetadataFieldTransferPlanner.makePlan(source: .year, destination: .title, operation: .copy, targetFiles: [file]).canApply)
        XCTAssertFalse(makeFileRenamePlan(template: "{{year}}", targetFiles: [file]).canApply)
        XCTAssertFalse(AudioViewModel.canWrite(.year, to: file))
        let before = try Data(contentsOf: url)
        var edit = SingleFileEditModel(from: file)
        edit.year = "2005"
        XCTAssertThrowsError(try pipeline.writeMetadata(
            MetadataEditPayload(edit, comparedTo: file), to: url, expectedVersion: file.metadataFileVersion
        ))
        XCTAssertEqual(try Data(contentsOf: url), before)
    }

    // MARK: - Helpers

    private func nativeValues(
        _ field: MetadataFieldKey,
        snapshot: MetadataSnapshot,
        extension ext: String
    ) -> [String] {
        switch ext.lowercased() {
        case "mp3", "aac", "wav":
            let frames = snapshot.structured.id3v2Frames
            switch field {
            case .year:
                return frameValues(frames, identifiers: ["TDRC", "TYER"])
            case .standaloneDate:
                return frameValues(frames, identifiers: ["TDAT"])
                    + frameValues(frames, identifiers: ["TXXX"], descriptions: ["DATE"])
            case .releaseDate:
                return frameValues(frames, identifiers: ["TDRL"])
            case .originalReleaseDate:
                return frameValues(frames, identifiers: ["TDOR", "TORY"])
            default:
                return []
            }
        case "m4a", "mp4", "m4b":
            let atoms = snapshot.structured.mp4Atoms.filter { !$0.remove }
            switch field {
            case .year:
                return atomValues(atoms, key: "©day")
            case .standaloneDate:
                return atomValues(atoms, freeformDescription: "DATE")
            case .releaseDate:
                return atomValues(atoms, freeformDescription: "RELEASEDATE")
            case .originalReleaseDate:
                return atomValues(atoms, freeformDescription: "ORIGINALDATE")
            default:
                return []
            }
        default:
            return propertyValues(snapshot, keys: propertyKeys(for: field))
        }
    }

    private func propertyKeys(for field: MetadataFieldKey) -> [String] {
        switch field {
        case .year:
            return ["YEAR"]
        case .standaloneDate:
            return ["DATE"]
        case .releaseDate:
            return ["RELEASEDATE"]
        case .originalReleaseDate:
            return ["ORIGINALDATE", "ORIGINAL YEAR"]
        default:
            return []
        }
    }

    private func propertyValues(_ snapshot: MetadataSnapshot, keys: [String]) -> [String] {
        keys.compactMap { key in
            snapshot.structured.properties.first { $0.key == key }?.values
        }.flatMap { $0 }
    }

    private func frameValues(
        _ frames: [StructuredID3v2Frame],
        identifiers: [String],
        descriptions: [String] = []
    ) -> [String] {
        frames.filter { frame in
            guard identifiers.contains(frame.frameID) else { return false }
            if descriptions.isEmpty { return true }
            guard let description = frame.description?.uppercased() else { return false }
            return descriptions.contains(description)
        }.flatMap { frame in
            frame.values.isEmpty ? [frame.value] : frame.values
        }
    }

    private func atomValues(_ atoms: [StructuredMP4Atom], key: String) -> [String] {
        atoms.filter { $0.key == key }.flatMap { $0.values.isEmpty ? [$0.value] : $0.values }
    }

    private func atomValues(_ atoms: [StructuredMP4Atom], freeformDescription: String) -> [String] {
        let canonicalKey = "----:com.apple.iTunes:\(freeformDescription)"
        return atoms.filter {
            $0.key == canonicalKey
        }.flatMap { $0.values.isEmpty ? [$0.value] : $0.values }
    }

    func testNativeDateOracleRejectsWrongMP4NamespaceAndNonCanonicalCasing() {
        let atoms: [StructuredMP4Atom] = [
            StructuredMP4Atom(
                key: "----:com.example.other:DATE",
                type: "stringList",
                value: "2001-01-01",
                values: ["2001-01-01"]
            ),
            StructuredMP4Atom(
                key: "----:com.apple.iTunes:date",
                type: "stringList",
                value: "2002-02-02",
                values: ["2002-02-02"]
            ),
            StructuredMP4Atom(
                key: "----:com.apple.iTunes:DATE",
                type: "stringList",
                value: "2008-03-04",
                values: ["2008-03-04"]
            ),
        ]

        XCTAssertEqual(
            atomValues(atoms, freeformDescription: "DATE"),
            ["2008-03-04"],
            "MP4 date oracle must accept only the canonical com.apple.iTunes namespace and uppercase description"
        )
        XCTAssertTrue(
            atomValues(Array(atoms.prefix(2)), freeformDescription: "DATE").isEmpty,
            "Wrong-namespace and lowercase MP4 freeform atoms must never satisfy the canonical date oracle"
        )
    }

    private func writableFixture(extension fixtureName: String) throws -> URL {
        let source = try bundledAudioFixtureURL(named: fixtureName)
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent(fixtureName)
        try FileManager.default.copyItem(at: source, to: url)
        return url
    }

    private func bundledAudioFixtureURL(named name: String) throws -> URL {
        let bundle = Bundle(for: Self.self)
        return try XCTUnwrap(
            bundle.url(forResource: name, withExtension: nil, subdirectory: "Fixtures/Audio")
                ?? bundle.url(forResource: name, withExtension: nil)
        )
    }

    private func removeTemporaryFixtureDirectory(containing url: URL) {
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }
}
