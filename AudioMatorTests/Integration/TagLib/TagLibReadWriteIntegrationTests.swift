import AVFoundation
import XCTest
import TagLibAudioMetadata
@testable import AudioMator

nonisolated final class TagLibReadWriteIntegrationTests: XCTestCase {
    @MainActor
    func testCreditsOptimizationPreservesAVFoundationValuesAcrossFixtures() async throws {
        for fixtureName in Self.audioFixtureNames {
            let workingURL = try makeWritableCopy(of: bundledAudioFixtureURL(named: fixtureName))
            defer { removeTemporaryFixtureDirectory(containing: workingURL) }
            for lyricist in [nil, "Credits writer"] as [String?] {
                if let lyricist {
                    _ = try TagLibMetadataManager.applyMetadataPatch(
                        MetadataPatch(fields: [.lyricist: .text(lyricist)]), to: workingURL
                    )
                }
                let metadata = (try? await AVURLAsset(url: workingURL).load(.metadata)) ?? []
                let creditsItems = AVMetadataItem.metadataItems(
                    from: metadata, withKey: "TEXT" as (NSCopying & NSSecureCoding), keySpace: .id3
                )
                var expectedCredits = ""
                for item in creditsItems {
                    if let value = try? await item.load(.stringValue), !value.isEmpty {
                        expectedCredits = value
                        break
                    }
                }
                let snapshot = try TagLibMetadataManager.readSnapshot(from: workingURL)
                let file = try await TagLibAudioMetadataPipeline().loadAudioFile(at: workingURL, id: UUID())
                XCTAssertEqual(file.credits, expectedCredits, "\(fixtureName), lyricist=\(String(describing: lyricist))")
                if workingURL.pathExtension == "mp3" || workingURL.pathExtension == "wav" {
                    XCTAssertEqual(
                        AudioFile.needsAVFoundationCreditsRead(fileExtension: workingURL.pathExtension, rawMetadata: snapshot.raw),
                        snapshot.raw.id3v2Frames.contains { $0.frameID == "TEXT" }
                    )
                }
                if ["m4a", "ogg"].contains(workingURL.pathExtension) {
                    XCTAssertFalse(AudioFile.needsAVFoundationCreditsRead(
                        fileExtension: workingURL.pathExtension, rawMetadata: snapshot.raw
                    ))
                }
                if ["flac", "aac"].contains(workingURL.pathExtension) {
                    XCTAssertTrue(AudioFile.needsAVFoundationCreditsRead(
                        fileExtension: workingURL.pathExtension, rawMetadata: snapshot.raw
                    ))
                }
            }
        }
    }

    private static let audioFixtureNames = [
        "testAudioFile.mp3",
        "testAudioFile.m4a",
        "testAudioFile.flac",
        "testAudioFile.aac",
        "testAudioFile.ogg",
        "testAudioFile.wav"
    ]

    private static let artworkFixtureNames = [
        "testAudioFile.mp3",
        "testAudioFile.m4a",
        "testAudioFile.flac"
    ]

    @MainActor
    func testTotalOnlyTrackAndDiscPairsRoundTripAcrossFixtures() async throws {
        for fixtureName in Self.audioFixtureNames {
            let url = try makeWritableCopy(of: bundledAudioFixtureURL(named: fixtureName))
            defer { removeTemporaryFixtureDirectory(containing: url) }
            let pipeline = TagLibAudioMetadataPipeline()
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            var edit = SingleFileEditModel(from: file)
            edit.setTrackNumberFieldText("")
            edit.setTrackTotalFieldText("12")
            edit.setDiscNumberFieldText("")
            edit.setDiscTotalFieldText("3")
            let payload = MetadataEditPayload(edit, comparedTo: file)
            XCTAssertNil(payload.numberPairValidationMessage)
            _ = try pipeline.writeMetadata(payload, to: url, expectedVersion: file.metadataFileVersion)
            let result = try await pipeline.loadAudioFile(at: url, id: file.id)
            XCTAssertEqual(result.track, 0, fixtureName)
            XCTAssertEqual(result.trackTotal, 12, fixtureName)
            XCTAssertEqual(result.disc, 0, fixtureName)
            XCTAssertEqual(result.discTotal, 3, fixtureName)
            XCTAssertEqual(result.title, file.title, fixtureName)
            XCTAssertEqual(result.artist, file.artist, fixtureName)
        }
    }

    @MainActor
    func testFieldTransferTextMatchesPreviewOnDisk() async throws {
        for fixtureName in Self.audioFixtureNames {
            let workingURL = try makeWritableCopy(of: bundledAudioFixtureURL(named: fixtureName))
            defer { removeTemporaryFixtureDirectory(containing: workingURL) }
            let pipeline = TagLibAudioMetadataPipeline()
            for sourceValue in ["曲名\nFirst", "Artist; Another Artist"] {
                for operation in MetadataFieldTransferOperation.allCases {
                    var seedFields: [MetadataFieldKey: MetadataPatchValue] = [.title: .text(sourceValue)]
                    if fixtureName != "testAudioFile.flac" {
                        seedFields[.comment] = .text("Old destination")
                    }
                    _ = try TagLibMetadataManager.applyMetadataPatch(
                        MetadataPatch(fields: seedFields),
                        to: workingURL
                    )
                    let baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
                    XCTAssertEqual(baseline.title, sourceValue, fixtureName)
                    let payload = try fieldTransferPayload(from: baseline, source: .title, destination: .comment, operation: operation)
                    _ = try pipeline.writeMetadata(payload, to: workingURL, expectedVersion: baseline.metadataFileVersion)
                    let readBack = try await pipeline.loadAudioFile(at: workingURL, id: baseline.id)
                    XCTAssertEqual(readBack.comment, sourceValue, fixtureName)
                    XCTAssertEqual(readBack.title, operation == .copy ? sourceValue : "", fixtureName)
                }
            }
        }
    }

    @MainActor
    func testFieldTransferCutNumberWithoutTotalRoundTripsOrPreservesFileOnFailure() async throws {
        for fixtureName in Self.audioFixtureNames {
            let workingURL = try makeWritableCopy(of: bundledAudioFixtureURL(named: fixtureName))
            defer { removeTemporaryFixtureDirectory(containing: workingURL) }
            let pipeline = TagLibAudioMetadataPipeline()
            for source in [MetadataExchangeField.trackNumber, .discNumber] {
                _ = try TagLibMetadataManager.applyMetadataPatch(
                    MetadataPatch(fields: [.track: .integer(7), .disc: .integer(2)]),
                    to: workingURL
                )
                let baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
                let sourceValue = source.value(from: baseline, index: 0, relativeBasePath: nil)
                let payload = try fieldTransferPayload(from: baseline, source: source, destination: .comment, operation: .cut)
                _ = try pipeline.writeMetadata(payload, to: workingURL, expectedVersion: baseline.metadataFileVersion)
                let readBack = try await pipeline.loadAudioFile(at: workingURL, id: baseline.id)
                XCTAssertEqual(readBack.comment, sourceValue, fixtureName)
                XCTAssertEqual(source.value(from: readBack, index: 0, relativeBasePath: nil), "", fixtureName)
                XCTAssertEqual(readBack.track, source == .trackNumber ? 0 : 7, fixtureName)
                XCTAssertEqual(readBack.disc, source == .discNumber ? 0 : 2, fixtureName)
                XCTAssertEqual(readBack.trackTotal, 0, fixtureName)
                XCTAssertEqual(readBack.discTotal, 0, fixtureName)
            }
        }
    }

    @MainActor
    func testFieldTransferPaddedTextAndWhitespaceOnlySourceOnDisk() async throws {
        let workingURL = try makeWritableCopy(of: bundledAudioFixtureURL(named: "testAudioFile.flac"))
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }
        let pipeline = TagLibAudioMetadataPipeline()
        for sourceValue in ["  曲名\nFirst  ", " \n "] {
            for operation in MetadataFieldTransferOperation.allCases {
                _ = try TagLibMetadataManager.applyRawMetadataPatch(
                    RawMetadataPatch(valuesToSet: ["TITLE": [sourceValue], "COMMENT": ["Keep destination"]]),
                    to: workingURL
                )
                let baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
                let before = try Data(contentsOf: workingURL)
                let plan = MetadataFieldTransferPlanner.makePlan(
                    source: .title, destination: .comment, operation: operation, targetFiles: [baseline]
                )
                if sourceValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    XCTAssertFalse(plan.canApply)
                    XCTAssertTrue(plan.writeEntries.isEmpty)
                    XCTAssertEqual(try Data(contentsOf: workingURL), before)
                    continue
                }
                XCTAssertEqual(plan.rows.first?.changes.first?.importedValue, "曲名\nFirst")
                let payload = try fieldTransferPayload(from: baseline, source: .title, destination: .comment, operation: operation)
                _ = try pipeline.writeMetadata(payload, to: workingURL, expectedVersion: baseline.metadataFileVersion)
                let after = try await pipeline.loadAudioFile(at: workingURL, id: baseline.id)
                XCTAssertEqual(after.comment, "曲名\nFirst")
                XCTAssertEqual(after.title, operation == .cut ? "" : baseline.title)
            }
        }
    }

    @MainActor
    func testFieldTransferNumberCombinationsRoundTripOrFailWithoutChangingFile() async throws {
        let fields: [MetadataExchangeField] = [.trackNumber, .trackTotal, .discNumber, .discTotal]
        for fixtureName in Self.audioFixtureNames {
            let workingURL = try makeWritableCopy(of: bundledAudioFixtureURL(named: fixtureName))
            defer { removeTemporaryFixtureDirectory(containing: workingURL) }
            let pipeline = TagLibAudioMetadataPipeline()
            for source in fields {
                for destination in fields where source != destination {
                    for operation in MetadataFieldTransferOperation.allCases {
                        let context = "\(fixtureName): \(operation) \(source) → \(destination)"
                        _ = try TagLibMetadataManager.applyMetadataPatch(
                            MetadataPatch(numberText: MetadataNumberTextPatch(trackNumberText: "07/12", discNumberText: "02/03")),
                            to: workingURL
                        )
                        let baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
                        var expected: [MetadataExchangeField: Int] = [.trackNumber: 7, .trackTotal: 12, .discNumber: 2, .discTotal: 3]
                        expected[destination] = expected[source]
                        if operation == .cut { expected[source] = 0 }
                        let payload = try fieldTransferPayload(from: baseline, source: source, destination: destination, operation: operation)
                        // 0.6.0 supports total-only pairs, disc-only MP3 edits,
                        // and explicit AAC total clearing through number-text patches.
                        _ = try pipeline.writeMetadata(payload, to: workingURL, expectedVersion: baseline.metadataFileVersion)
                        let readBack = try await pipeline.loadAudioFile(at: workingURL, id: baseline.id)
                        XCTAssertEqual(readBack.track, expected[.trackNumber], context)
                        XCTAssertEqual(readBack.trackTotal, expected[.trackTotal], context)
                        XCTAssertEqual(readBack.disc, expected[.discNumber], context)
                        XCTAssertEqual(readBack.discTotal, expected[.discTotal], context)
                    }
                }
            }
        }
    }

    @MainActor
    private func fieldTransferPayload(
        from file: AudioFile,
        source: MetadataExchangeField,
        destination: MetadataExchangeField,
        operation: MetadataFieldTransferOperation
    ) throws -> MetadataEditPayload {
        let plan = MetadataFieldTransferPlanner.makePlan(
            source: source, destination: destination, operation: operation, targetFiles: [file]
        )
        let entry = try XCTUnwrap(plan.writeEntries.first)
        return try XCTUnwrap(entry.frozenPayload)
    }

    @MainActor
    func testFieldTransferRejectedWritesLeaveSourceAndFileIntact() async throws {
        let workingURL = try makeWritableCopy(of: bundledAudioFixtureURL(named: "testAudioFile.m4a"))
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }
        let pipeline = TagLibAudioMetadataPipeline()
        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(fields: [.title: .text("2026"), .comment: .text("Original comment")]), to: workingURL
        )
        let baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
        let stalePayload = try fieldTransferPayload(from: baseline, source: .title, destination: .comment, operation: .cut)
        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(fields: [.comment: .text("External change")]), to: workingURL
        )
        let beforeStaleWrite = try Data(contentsOf: workingURL)
        XCTAssertThrowsError(try pipeline.writeMetadata(stalePayload, to: workingURL, expectedVersion: baseline.metadataFileVersion))
        XCTAssertEqual(try Data(contentsOf: workingURL), beforeStaleWrite)
        let readBack = try await pipeline.loadAudioFile(at: workingURL, id: baseline.id)
        XCTAssertEqual(readBack.title, "2026")
        XCTAssertEqual(readBack.comment, "External change")
    }

    @MainActor
    func testFieldTransferCutPreservesFLACMultiValueArraysBetweenMultiValueFields() async throws {
        let workingURL = try makeWritableCopy(of: bundledAudioFixtureURL(named: "testAudioFile.flac"))
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }
        let pipeline = TagLibAudioMetadataPipeline()
        let originalValues = ["First Artist", "Second Artist", "Second Artist"]
        _ = try TagLibMetadataManager.applyRawMetadataPatch(
            RawMetadataPatch(
                valuesToSet: ["ARTIST": originalValues],
                removingKeys: ["ALBUMARTIST"]
            ),
            to: workingURL
        )

        let baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
        let plan = MetadataFieldTransferPlanner.makePlan(
            source: .artist,
            destination: .albumArtist,
            operation: .cut,
            targetFiles: [baseline],
            projector: pipeline
        )
        let row = try XCTUnwrap(plan.rows.first)
        XCTAssertEqual(row.status, .ready)
        XCTAssertTrue(
            row.changes.first?.importedValue.contains("3 values") == true,
            "Preview should indicate multi-value array transfer, got \(row.changes)"
        )
        let entry = try XCTUnwrap(plan.writeEntries.first)
        let payload = try XCTUnwrap(entry.frozenPayload)
        XCTAssertEqual(payload.multiValueFields[.albumArtist], originalValues)

        _ = try pipeline.writeReviewedMetadata(
            payload,
            to: workingURL,
            expectedVersion: try XCTUnwrap(baseline.metadataFileVersion)
        )
        let afterMap = try pipeline.rawMetadataValueMap(for: workingURL)
        XCTAssertNil(afterMap["ARTIST"], "Cut must remove the source ARTIST array")
        XCTAssertEqual(
            afterMap["ALBUMARTIST"],
            originalValues,
            "Cut between multi-value fields must preserve exact ordered array entries"
        )
    }

    @MainActor
    func testFieldTransferRejectsSourceArrayWhenEncoderWouldTrimEntries() async throws {
        let url = try makeWritableCopy(of: bundledAudioFixtureURL(named: "testAudioFile.flac"))
        defer { removeTemporaryFixtureDirectory(containing: url) }
        _ = try TagLibMetadataManager.applyRawMetadataPatch(
            RawMetadataPatch(valuesToSet: ["ARTIST": [" Padded Artist "], "ALBUMARTIST": ["Keep"]]),
            to: url
        )
        let pipeline = TagLibAudioMetadataPipeline()
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        for operation in MetadataFieldTransferOperation.allCases {
            let plan = MetadataFieldTransferPlanner.makePlan(
                source: .artist, destination: .albumArtist, operation: operation, targetFiles: [file], projector: pipeline
            )
            XCTAssertEqual(plan.rows.first?.status, .parseError)
            XCTAssertTrue(plan.writeEntries.isEmpty)
        }
        let raw = try pipeline.rawMetadataValueMap(for: url)
        XCTAssertEqual(raw["ARTIST"], [" Padded Artist "])
        XCTAssertEqual(raw["ALBUMARTIST"], ["Keep"])
    }

    @MainActor
    func testFieldTransferBlocksLossyMultiValueCutByDefaultAndAllowsExplicitOptInOrCopy() async throws {
        let workingURL = try makeWritableCopy(of: bundledAudioFixtureURL(named: "testAudioFile.flac"))
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }
        let pipeline = TagLibAudioMetadataPipeline()
        _ = try TagLibMetadataManager.applyRawMetadataPatch(
            RawMetadataPatch(
                valuesToSet: ["ARTIST": ["First Artist", "Second Artist"]],
                removingKeys: ["COMMENT"]
            ),
            to: workingURL
        )

        let baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())

        // Default Cut to scalar destination must be blocked with a clear reason.
        let blockedPlan = MetadataFieldTransferPlanner.makePlan(
            source: .artist,
            destination: .comment,
            operation: .cut,
            targetFiles: [baseline],
            projector: pipeline
        )
        XCTAssertEqual(blockedPlan.readyCount, 0)
        XCTAssertTrue(blockedPlan.writeEntries.isEmpty)
        let blockedRow = try XCTUnwrap(blockedPlan.rows.first)
        XCTAssertEqual(blockedRow.status, .parseError)
        XCTAssertTrue(blockedRow.issueMessage?.contains("2 separate values") == true)
        XCTAssertTrue(blockedRow.issueMessage?.contains("Copy") == true)
        XCTAssertTrue(blockedRow.changes.allSatisfy { !$0.willWrite })

        // Copy to scalar destination stays allowed without deleting the source array.
        let copyPlan = MetadataFieldTransferPlanner.makePlan(
            source: .artist,
            destination: .comment,
            operation: .copy,
            targetFiles: [baseline],
            projector: pipeline
        )
        XCTAssertEqual(copyPlan.readyCount, 1)

        // Explicit opt-in allows flattening and clearing the source array.
        let confirmedCutPlan = MetadataFieldTransferPlanner.makePlan(
            source: .artist,
            destination: .comment,
            operation: .cut,
            targetFiles: [baseline],
            allowLossyMultiValueCut: true,
            projector: pipeline
        )
        XCTAssertEqual(confirmedCutPlan.readyCount, 1)
        let cutPayload = try XCTUnwrap(confirmedCutPlan.writeEntries.first?.frozenPayload)
        _ = try pipeline.writeReviewedMetadata(
            cutPayload,
            to: workingURL,
            expectedVersion: try XCTUnwrap(baseline.metadataFileVersion)
        )
        let afterMap = try pipeline.rawMetadataValueMap(for: workingURL)
        XCTAssertNil(afterMap["ARTIST"])
        XCTAssertEqual(afterMap["COMMENT"], ["First Artist; Second Artist"])
    }

    @MainActor
    func testMetadataPatchConstructionContainsOnlyChangedIntent() throws {
        let file = AudioFileTestFactory.make(
            title: "Old Title",
            artist: "A; B",
            album: "Untouched Album",
            trackNumberText: "07/12",
            discNumberText: "2/3",
            contentAdvisory: .clean
        )
        var edit = SingleFileEditModel(from: file)
        edit.title = "New Title"
        let payload = MetadataEditPayload(edit, comparedTo: file)
        let patch = try TagLibAudioMetadataPipeline.metadataPatchForWrite(from: payload)

        XCTAssertEqual(patch.fields, [.title: .text("New Title")])
        XCTAssertNil(patch.explicitAdvisory)
        XCTAssertNil(patch.numberText)
        XCTAssertEqual(patch.artwork, .unchanged)
    }

    @MainActor
    func testDiscOnlyInspectorPatchLeavesTrackPairUnspecified() throws {
        let file = AudioFileTestFactory.make(trackNumberText: "07/12", discNumberText: "1/3")
        var edit = SingleFileEditModel(from: file)
        edit.setDiscNumberFieldText("2")
        let patch = try TagLibAudioMetadataPipeline.metadataPatchForWrite(from: MetadataEditPayload(edit, comparedTo: file))
        XCTAssertNil(patch.fields[.track])
        XCTAssertNil(patch.fields[.trackTotal])
        XCTAssertEqual(patch.fields[.disc], .integer(2))
        XCTAssertEqual(patch.fields[.discTotal], .integer(3))
        XCTAssertNil(patch.numberText)
    }

    @MainActor
    func testTitleOnlyInspectorWritePreservesUntouchedRawValueStructure() async throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.flac")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let exactUntouchedValues: RawMetadataValueMap = [
            "ARTIST": ["A", "B"],
            "GENRE": ["Rock", "Alternative"],
            "X-AUDIOMATOR-PRESERVATION": ["duplicate", "duplicate", "  padded  ", "literal;semicolon"],
        ]
        _ = try TagLibMetadataManager.applyRawMetadataPatch(
            RawMetadataPatch(valuesToSet: exactUntouchedValues),
            to: workingURL
        )

        let pipeline = TagLibAudioMetadataPipeline()
        let baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
        let before = try pipeline.rawMetadataValueMap(for: workingURL)
        var edit = SingleFileEditModel(from: baseline)
        edit.title = "Intent Delta Title"
        let payload = MetadataEditPayload(edit, comparedTo: baseline)
        let patch = try TagLibAudioMetadataPipeline.metadataPatchForWrite(from: payload)

        XCTAssertEqual(patch.fields, [.title: .text("Intent Delta Title")])
        XCTAssertNil(patch.explicitAdvisory)
        XCTAssertNil(patch.numberText)
        XCTAssertEqual(patch.artwork, .unchanged)

        _ = try pipeline.writeMetadata(
            payload,
            to: workingURL,
            expectedVersion: baseline.metadataFileVersion
        )
        let after = try pipeline.rawMetadataValueMap(for: workingURL)

        var expectedMap = before
        expectedMap["TITLE"] = ["Intent Delta Title"]
        XCTAssertEqual(after, expectedMap, "The title must be the only raw metadata change")
        for (key, values) in exactUntouchedValues {
            XCTAssertEqual(before[key], values, "Fixture setup should preserve exact values for \(key)")
            XCTAssertEqual(after[key], before[key], "Title-only save changed untouched raw values for \(key)")
        }
    }

    @MainActor
    func testInspectorYearSetAndClearRoundTripsAcrossIndependentDateFixtures() async throws {
        for fixtureName in Self.audioFixtureNames where fixtureName != "testAudioFile.m4a" {
            let url = try makeWritableCopy(of: bundledAudioFixtureURL(named: fixtureName))
            defer { removeTemporaryFixtureDirectory(containing: url) }
            let pipeline = TagLibAudioMetadataPipeline()
            _ = try TagLibMetadataManager.applyMetadataPatch(
                MetadataPatch(fields: [.year: .text("2020"), .releaseDate: .text("2019-05-31")]),
                to: url
            )
            for year in ["2021", ""] {
                let baseline = try await pipeline.loadAudioFile(at: url, id: UUID())
                var edit = SingleFileEditModel(from: baseline)
                edit.year = year
                let payload = MetadataEditPayload(edit, comparedTo: baseline)
                XCTAssertEqual(payload.changedFields, [.year], fixtureName)
                _ = try pipeline.writeMetadata(payload, to: url, expectedVersion: baseline.metadataFileVersion)
                let reloaded = try await pipeline.loadAudioFile(at: url, id: baseline.id)
                XCTAssertEqual(reloaded.year, year, fixtureName)
                XCTAssertEqual(reloaded.releaseDate, "2019-05-31", fixtureName)
                XCTAssertEqual(reloaded.title, baseline.title, fixtureName)
            }
        }
    }

    @MainActor
    func testInspectorYearAndReleaseDateEditsRemainIndependentOnFLAC() async throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.flac")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(fields: [
                .year: .text("2020"),
                .releaseDate: .text("2020-05-31"),
            ]),
            to: workingURL
        )

        let pipeline = TagLibAudioMetadataPipeline()
        var baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
        var edit = SingleFileEditModel(from: baseline)
        edit.year = "2021"
        var payload = MetadataEditPayload(edit, comparedTo: baseline)
        var patch = try TagLibAudioMetadataPipeline.metadataPatchForWrite(from: payload)
        XCTAssertEqual(patch.fields, [.year: .text("2021")])

        _ = try pipeline.writeMetadata(payload, to: workingURL, expectedVersion: baseline.metadataFileVersion)
        var snapshot = try TagLibMetadataManager.readSnapshot(from: workingURL)
        XCTAssertEqual(snapshot.raw.properties.first { $0.key == "YEAR" }?.values, ["2021"])
        XCTAssertEqual(snapshot.raw.properties.first { $0.key == "RELEASEDATE" }?.values, ["2020-05-31"])

        baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
        edit = SingleFileEditModel(from: baseline)
        edit.releaseDate = ""
        payload = MetadataEditPayload(edit, comparedTo: baseline)
        patch = try TagLibAudioMetadataPipeline.metadataPatchForWrite(from: payload)
        XCTAssertEqual(patch.fields, [.releaseDate: .remove])

        _ = try pipeline.writeMetadata(payload, to: workingURL, expectedVersion: baseline.metadataFileVersion)
        snapshot = try TagLibMetadataManager.readSnapshot(from: workingURL)
        XCTAssertEqual(snapshot.raw.properties.first { $0.key == "YEAR" }?.values, ["2021"])
        XCTAssertNil(snapshot.raw.properties.first { $0.key == "RELEASEDATE" })
    }

    @MainActor
    func testInspectorYearEditIsEditableOnMP4AndIndependentOfReleaseDate() async throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.m4a")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(fields: [
                .year: .text("1990"),
                .standaloneDate: .text("2008-03-04"),
                .releaseDate: .text("2020-05-31"),
            ]),
            to: workingURL
        )
        let pipeline = TagLibAudioMetadataPipeline()
        let baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
        var edit = SingleFileEditModel(from: baseline)
        edit.year = "2021"
        let payload = MetadataEditPayload(edit, comparedTo: baseline)
        XCTAssertEqual(payload.changedFields, [.year])

        _ = try pipeline.writeMetadata(
            payload,
            to: workingURL,
            expectedVersion: baseline.metadataFileVersion
        )
        let reloaded = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
        XCTAssertEqual(reloaded.year, "2021")
        XCTAssertEqual(reloaded.date, "2008-03-04")
        XCTAssertEqual(reloaded.releaseDate, "2020-05-31")
    }

    @MainActor
    func testAudioFileLoadingRejectsMissingSourceFile() async {
        let missingURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMator-Missing-Load-\(UUID().uuidString).mp3")

        do {
            _ = try await TagLibAudioMetadataPipeline().loadAudioFile(
                at: missingURL,
                id: UUID()
            )
            XCTFail("A missing source must be reported as a load failure instead of an empty metadata snapshot.")
        } catch {
            XCTAssertFalse(FileManager.default.fileExists(atPath: missingURL.path))
        }
    }

    @MainActor
    func testAudioFixturesAreReadableByTagLib() throws {
        for fixtureName in Self.audioFixtureNames {
            let fixtureURL = try bundledAudioFixtureURL(named: fixtureName)
            let workingURL = try makeWritableCopy(of: fixtureURL)
            defer { removeTemporaryFixtureDirectory(containing: workingURL) }

            XCTAssertTrue(
                TagLibMetadataManager.isReadableExtension(fixtureURL.pathExtension),
                "\(fixtureName) should be reported as readable."
            )

            // Published package version 0.5.1 treats status-only changes as read
            // conflicts. A private copy prevents test-bundle metadata activity
            // from making this fixture-readability assertion intermittent.
            let metadata = try TagLibMetadataManager.readMetadataResult(from: workingURL)
            XCTAssertGreaterThan(metadata.duration, 0, "\(fixtureName) should expose duration.")
            XCTAssertGreaterThan(metadata.sampleRate, 0, "\(fixtureName) should expose sample rate.")
            XCTAssertGreaterThan(metadata.channels, 0, "\(fixtureName) should expose channel count.")
        }
    }

    @MainActor
    func testConcurrentM4AReadsRemainStable() async throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.m4a")
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMator-Concurrent-M4A-Reads-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: temporaryDirectory)
        }

        let fixtureURLs = try (0..<12).map { index in
            let copyURL = temporaryDirectory.appendingPathComponent("fixture-\(index).m4a")
            try FileManager.default.copyItem(at: fixtureURL, to: copyURL)
            return copyURL
        }

        try await withThrowingTaskGroup(of: Void.self) { group in
            for fixtureURL in fixtureURLs {
                group.addTask {
                    for _ in 0..<25 {
                        let metadata = try TagLibMetadataManager.readMetadataResult(from: fixtureURL)
                        guard metadata.duration > 0 else {
                            throw ConcurrentM4AReadTestError.missingDuration(fixtureURL)
                        }
                    }
                }
            }
            try await group.waitForAll()
        }
    }

    @MainActor
    func testRawMetadataInspectionLoadsAcrossAudioFixtures() throws {
        let pipeline = TagLibAudioMetadataPipeline()

        for fixtureName in Self.audioFixtureNames {
            let fixtureURL = try bundledAudioFixtureURL(named: fixtureName)
            let rawText = try XCTUnwrap(
                pipeline.rawMetadataDumpText(for: fixtureURL),
                "\(fixtureName) should expose a raw metadata dump."
            )

            XCTAssertTrue(rawText.contains("File: \(fixtureName)"), fixtureName)
            XCTAssertTrue(rawText.contains("[TagLib Properties]"), fixtureName)

            let bridgeText = try XCTUnwrap(TagLibMetadataManager.bestEffortRawMetadataText(from: fixtureURL))
            for sectionHeader in Self.sectionHeaders(after: "TagLib Properties", in: bridgeText) {
                XCTAssertTrue(
                    rawText.contains("[\(sectionHeader)]"),
                    "\(fixtureName) dump should preserve bridge section [\(sectionHeader)]."
                )
            }

            let rawDump = try TagLibMetadataManager.rawMetadataResult(from: fixtureURL)
            for property in rawDump.properties {
                let values = property.values.isEmpty ? [property.value] : property.values
                let value = values
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                    .joined(separator: "; ")

                guard !value.isEmpty else { continue }
                XCTAssertTrue(
                    rawText.contains("\(property.key) = \(value)"),
                    "\(fixtureName) dump should include TagLib property \(property.key)."
                )
            }

            var expectedValueMap: RawMetadataValueMap = [:]
            for property in rawDump.properties {
                let key = property.key.uppercased()
                guard !key.isEmpty else { continue }
                let values = property.values.isEmpty ? [property.value] : property.values
                expectedValueMap[key, default: []].append(contentsOf: values)
            }
            XCTAssertEqual(
                try pipeline.rawMetadataValueMap(for: fixtureURL),
                expectedValueMap,
                "\(fixtureName) should expose every raw property as exact ordered value arrays."
            )
        }
    }

    @MainActor
    func testRawMetadataDumpDoesNotRepeatPropertiesAfterBareLyricTimestamp() throws {
        let workingURL = try makeWritableCopy(of: bundledAudioFixtureURL(named: "testAudioFile.mp3"))
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let lyrics = "[00:01.00] first line\n[00:02.00]\n[00:03.00] last line"
        let title = "Multiline dump regression"
        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(fields: [.lyrics: .text(lyrics), .title: .text(title)]),
            to: workingURL
        )

        let pipeline = TagLibAudioMetadataPipeline()
        let bridgeText = try XCTUnwrap(TagLibMetadataManager.bestEffortRawMetadataText(from: workingURL))
        let dumpText = try XCTUnwrap(pipeline.rawMetadataDumpText(for: workingURL))
        XCTAssertEqual(try pipeline.rawMetadataValueMap(for: workingURL)["LYRICS"], [lyrics])
        XCTAssertEqual(bridgeText.components(separatedBy: "TITLE = \(title)").count, 2)
        XCTAssertEqual(dumpText.components(separatedBy: "TITLE = \(title)").count, 2)
        XCTAssertTrue(dumpText.contains("LYRICS = \(lyrics)"))
        XCTAssertTrue(dumpText.contains("[ID3v2 Frames]"))
        XCTAssertEqual(dumpText.components(separatedBy: "[00:02.00]").count, 3)
    }

    @MainActor
    func testMP4RawMetadataDumpReportsEmbeddedCoverSize() async throws {
        let workingURL = try makeWritableCopy(of: bundledAudioFixtureURL(named: "testAudioFile.m4a"))
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }
        let pipeline = TagLibAudioMetadataPipeline()

        func coverLines() throws -> [String] {
            let text = try XCTUnwrap(pipeline.rawMetadataDumpText(for: workingURL))
            let lines = text.components(separatedBy: .newlines)
            guard let header = lines.firstIndex(of: "[MP4 ItemMap]") else { return [] }
            return lines.dropFirst(header + 1)
                .prefix { !$0.isEmpty }
                .filter { $0.hasPrefix("covr =") }
        }

        let untouched = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
        XCTAssertNil(untouched.artworkSummary)
        XCTAssertTrue(try coverLines().isEmpty)

        let jpeg = try Data(contentsOf: bundledArtworkFixtureURL(named: "testCover.jpg"))
        let png = try ArtworkImageNormalizer.normalizedPNGData(from: jpeg, maximumPixelDimension: 32)
        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(artwork: .replace([StructuredArtwork(mimeType: "image/jpeg", data: jpeg)])),
            to: workingURL
        )
        XCTAssertEqual(try coverLines(), ["covr = <CoverArt: 1 image, \(jpeg.count) bytes>"])

        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(artwork: .replace([
                StructuredArtwork(mimeType: "image/jpeg", data: jpeg),
                StructuredArtwork(mimeType: "image/png", data: png),
            ])),
            to: workingURL
        )
        let expectedLines = ["covr = <CoverArt: 2 images, \(jpeg.count) bytes, \(png.count) bytes>"]

        func checkCovers() async throws -> AudioFile {
            XCTAssertEqual(try coverLines(), expectedLines)
            let file = try await pipeline.loadAudioFile(at: workingURL, id: untouched.id)
            XCTAssertEqual(try TagLibAudioMetadataPipeline.readArtwork(for: file), jpeg)
            let artwork = try pipeline.conflictSnapshot(for: workingURL).structured.artwork
            XCTAssertEqual(artwork.map(\.data), [jpeg, png])
            return file
        }

        let withCovers = try await checkCovers()
        var edit = SingleFileEditModel(from: withCovers)
        edit.title = "Unrelated semantic title"
        _ = try pipeline.writeMetadata(
            MetadataEditPayload(edit, comparedTo: withCovers),
            to: workingURL,
            expectedVersion: withCovers.metadataFileVersion
        )
        let afterSemantic = try await checkCovers()
        XCTAssertEqual(afterSemantic.title, edit.title)

        _ = try pipeline.writeRawMetadataPatch(
            RawMetadataPatch(valuesToSet: ["ARTIST": ["Unrelated raw artist"]]),
            to: workingURL,
            expectedVersion: afterSemantic.metadataFileVersion
        )
        let afterRaw = try await checkCovers()
        XCTAssertEqual(afterRaw.artist, "Unrelated raw artist")

        _ = try TagLibMetadataManager.applyMetadataPatch(MetadataPatch(artwork: .removeAll), to: workingURL)
        XCTAssertTrue(try coverLines().isEmpty)
        let cleared = try await pipeline.loadAudioFile(at: workingURL, id: untouched.id)
        XCTAssertNil(cleared.artworkSummary)
    }

    @MainActor
    private static func sectionHeaders(after precedingHeader: String, in text: String) -> [String] {
        var hasSeenPrecedingHeader = false
        var headers: [String] = []

        for line in text.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.hasPrefix("["), trimmed.hasSuffix("]") else { continue }

            let header = String(trimmed.dropFirst().dropLast())
            if hasSeenPrecedingHeader {
                headers.append(header)
            } else if header == precedingHeader {
                hasSeenPrecedingHeader = true
            }
        }

        return headers
    }

    @MainActor
    func testCoreMetadataRoundTripsForWritableAudioFixtures() throws {
        var executedFixtureCount = 0
        for fixtureName in Self.audioFixtureNames {
            let fixtureURL = try bundledAudioFixtureURL(named: fixtureName)
            guard TagLibMetadataManager.isWritableExtension(fixtureURL.pathExtension) else {
                continue
            }
            executedFixtureCount += 1

            let workingURL = try makeWritableCopy(of: fixtureURL)
            defer { removeTemporaryFixtureDirectory(containing: workingURL) }

            var fields: [MetadataFieldKey: MetadataPatchValue] = [
                .title: .text("AudioMator Integration Title"),
                .artist: .text("AudioMator Integration Artist"),
                .album: .text("AudioMator Integration Album"),
                .albumArtist: .text("AudioMator Integration Album Artist"),
                .genre: .text("Integration Test"),
                .track: .integer(7),
                .trackTotal: .integer(12),
                .disc: .integer(2),
                .discTotal: .integer(3),
                .year: .text("2026"),
                .releaseDate: .text("2026-05-13"),
            ]
            if fixtureName != "testAudioFile.flac" {
                fields[.comment] = .text("Written by AudioMator XCTest")
            }
            _ = try TagLibMetadataManager.applyMetadataPatch(
                MetadataPatch(fields: fields),
                to: workingURL
            )

            let readBack = try TagLibMetadataManager.readMetadataResult(from: workingURL)
            XCTAssertEqual(readBack.title, "AudioMator Integration Title", fixtureName)
            XCTAssertEqual(readBack.artist, "AudioMator Integration Artist", fixtureName)
            XCTAssertEqual(readBack.album, "AudioMator Integration Album", fixtureName)
            XCTAssertEqual(readBack.track, 7, fixtureName)
            XCTAssertEqual(readBack.trackTotal, 12, fixtureName)
            XCTAssertEqual(readBack.disc, 2, fixtureName)
            XCTAssertEqual(readBack.discTotal, 3, fixtureName)
        }
        XCTAssertEqual(executedFixtureCount, Self.audioFixtureNames.count, "Every pinned writable audio fixture must execute")
    }

    @MainActor
    func testTrackAndDiscNumberIntentWritesRoundTripNumericValuesAcrossWritableAudioFixtures() async throws {
        let pipeline = TagLibAudioMetadataPipeline()
        var executedFixtureCount = 0

        for fixtureName in Self.audioFixtureNames {
            let fixtureURL = try bundledAudioFixtureURL(named: fixtureName)
            guard TagLibMetadataManager.isWritableExtension(fixtureURL.pathExtension) else {
                continue
            }
            executedFixtureCount += 1

            let workingURL = try makeWritableCopy(of: fixtureURL)
            defer { removeTemporaryFixtureDirectory(containing: workingURL) }

            let file = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
            var edit = SingleFileEditModel(from: file)
            // The same pair-text intent the removed legacy route accepted. The
            // retained semantic write submits only its typed component intents.
            edit.setTrackNumberFieldText("07/12")
            edit.setDiscNumberFieldText("2/3")
            XCTAssertEqual(edit.trackNumberText, "07/12", fixtureName)
            XCTAssertEqual(edit.discNumberText, "2/3", fixtureName)

            let payload = MetadataEditPayload(edit, comparedTo: file)
            XCTAssertNil(payload.numberPairValidationMessage, fixtureName)
            XCTAssertEqual(
                payload.requestedFields,
                Set([.track, .trackTotal, .disc, .discTotal]),
                "\(fixtureName) should request exactly the typed number components"
            )

            let writeResult = try pipeline.writeMetadata(payload, to: workingURL, expectedVersion: file.metadataFileVersion)

            let readBack = try TagLibMetadataManager.readMetadataResult(from: workingURL)
            XCTAssertEqual(readBack.track, 7, fixtureName)
            XCTAssertEqual(readBack.trackTotal, 12, fixtureName)
            XCTAssertEqual(readBack.disc, 2, fixtureName)
            XCTAssertEqual(readBack.discTotal, 3, fixtureName)

            // Containers may expose combined (TRCK/TPOS, trkn/disk) or separate
            // (Xiph) number text. The parsed text must still carry the typed
            // numbers rather than dropping them during serialization.
            let trackComponents = AudioTagNumberText.components(from: readBack.trackNumberText)
            XCTAssertEqual(AudioTagNumberText.clampedInteger(fromComponent: trackComponents.number), 7, fixtureName)
            let discComponents = AudioTagNumberText.components(from: readBack.discNumberText)
            XCTAssertEqual(AudioTagNumberText.clampedInteger(fromComponent: discComponents.number), 2, fixtureName)

            XCTAssertEqual(
                AudioTagNumberPair(
                    rawText: readBack.trackNumberText,
                    number: readBack.track,
                    total: readBack.trackTotal
                ).displayedTotalText,
                "12",
                "\(fixtureName) should preserve the user-facing track total even when container text is normalized."
            )
            XCTAssertEqual(
                AudioTagNumberPair(
                    rawText: readBack.discNumberText,
                    number: readBack.disc,
                    total: readBack.discTotal
                ).displayedTotalText,
                "3",
                "\(fixtureName) should preserve the user-facing disc total even when container text is normalized."
            )

            // Reloading through the app projection preserves requested leading-zero
            // spelling on text-capable containers and reports normalization on
            // numeric-only containers such as MP4.
            let reloaded = try await pipeline.loadAudioFile(at: workingURL, id: file.id)
            let isMP4 = workingURL.pathExtension.lowercased() == "m4a"
            XCTAssertEqual(reloaded.trackNumberText, isMP4 ? "7/12" : "07/12", fixtureName)
            XCTAssertEqual(reloaded.discNumberText, "2/3", fixtureName)
            if isMP4 {
                XCTAssertFalse(writeResult.warnings.isEmpty, fixtureName)
            } else {
                XCTAssertTrue(writeResult.warnings.isEmpty, "\(fixtureName) unexpected warnings: \(writeResult.warnings)")
            }
        }
        XCTAssertEqual(executedFixtureCount, Self.audioFixtureNames.count, "Every pinned writable audio fixture must execute")
    }

    @MainActor
    func testEraseAllMetadataClearsCommonFieldsAcrossWritableAudioFixtures() async throws {
        var executedFixtureCount = 0

        for fixtureName in Self.audioFixtureNames {
            let fixtureURL = try bundledAudioFixtureURL(named: fixtureName)
            guard TagLibMetadataManager.isWritableExtension(fixtureURL.pathExtension) else {
                continue
            }
            executedFixtureCount += 1

            let workingURL = try makeWritableCopy(of: fixtureURL)
            defer { removeTemporaryFixtureDirectory(containing: workingURL) }

            let pipeline = TagLibAudioMetadataPipeline()
            let baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
            var edit = SingleFileEditModel(from: baseline)
            edit.title = "Title To Erase"
            edit.artist = "Artist To Erase"
            edit.album = "Album To Erase"
            edit.albumArtist = "Album Artist To Erase"
            edit.composer = "Composer To Erase"
            edit.genre = "Genre To Erase"
            if fixtureName != "testAudioFile.flac" {
                edit.comment = "Comment To Erase"
            }
            edit.releaseDate = "2026-06-19"
            edit.publisher = "Label To Erase"
            edit.isrc = "USRC17607839"
            edit.barcode = "123456789012"
            edit.setTrackNumberFieldText("7")
            edit.setTrackTotalFieldText("12")
            edit.setDiscNumberFieldText("2")
            edit.setDiscTotalFieldText("3")

            _ = try pipeline.writeMetadata(MetadataEditPayload(edit, comparedTo: baseline), to: workingURL, expectedVersion: nil)
            let written = try TagLibMetadataManager.readMetadataResult(from: workingURL)
            XCTAssertEqual(written.title, "Title To Erase", fixtureName)
            XCTAssertEqual(written.artist, "Artist To Erase", fixtureName)
            XCTAssertEqual(written.album, "Album To Erase", fixtureName)
            XCTAssertEqual(written.albumArtist, "Album Artist To Erase", fixtureName)
            XCTAssertEqual(written.composer, "Composer To Erase", fixtureName)
            XCTAssertEqual(written.genre, "Genre To Erase", fixtureName)
            if fixtureName != "testAudioFile.flac" {
                XCTAssertEqual(written.comment, "Comment To Erase", fixtureName)
            }
            XCTAssertEqual(written.releaseDate, "2026-06-19", fixtureName)
            XCTAssertEqual(written.publisher, "Label To Erase", fixtureName)
            XCTAssertEqual(written.isrc, "USRC17607839", fixtureName)
            XCTAssertEqual(written.barcode, "123456789012", fixtureName)
            XCTAssertEqual(written.track, 7, fixtureName)
            XCTAssertEqual(written.trackTotal, 12, fixtureName)
            XCTAssertEqual(written.disc, 2, fixtureName)
            XCTAssertEqual(written.discTotal, 3, fixtureName)

            let eraseWarnings = try pipeline.eraseAllMetadata(at: workingURL, expectedVersion: nil).warnings
            XCTAssertFalse(
                eraseWarnings.contains { $0.contains("Title To Erase") || $0.contains("Track") },
                "\(fixtureName) should not report common-field erase mismatches: \(eraseWarnings.joined(separator: "\n"))"
            )

            let erased = try TagLibMetadataManager.readMetadataResult(from: workingURL)
            XCTAssertTrue(erased.title.isEmpty, fixtureName)
            XCTAssertTrue(erased.artist.isEmpty, fixtureName)
            XCTAssertTrue(erased.album.isEmpty, fixtureName)
            XCTAssertTrue(erased.albumArtist.isEmpty, fixtureName)
            XCTAssertTrue(erased.genre.isEmpty, fixtureName)
            XCTAssertTrue(erased.comment.isEmpty, fixtureName)
            XCTAssertEqual(erased.composer, "", fixtureName)
            XCTAssertEqual(erased.releaseDate, "", fixtureName)
            XCTAssertEqual(erased.publisher, "", fixtureName)
            XCTAssertEqual(erased.isrc, "", fixtureName)
            XCTAssertEqual(erased.barcode, "", fixtureName)
            XCTAssertEqual(erased.track, 0, fixtureName)
            XCTAssertEqual(erased.trackTotal, 0, fixtureName)
            XCTAssertEqual(erased.disc, 0, fixtureName)
            XCTAssertEqual(erased.discTotal, 0, fixtureName)

            let rawMap = try pipeline.rawMetadataValueMap(for: workingURL)
            for key in [
                "TITLE", "ARTIST", "ALBUM", "ALBUMARTIST", "COMPOSER", "GENRE", "COMMENT",
                "RELEASEDATE", "LABEL", "PUBLISHER", "ISRC", "BARCODE", "UPC", "EAN",
                "TRACKNUMBER", "TRACKTOTAL", "DISCNUMBER", "DISCTOTAL"
            ] {
                XCTAssertNil(rawMap[key], "\(fixtureName) should clear \(key)")
            }
        }
        XCTAssertEqual(executedFixtureCount, Self.audioFixtureNames.count, "Every pinned writable audio fixture must execute")
    }

    @MainActor
    func testInspectorArtworkIntentRoundTripsOnDisk() async throws {
        let artworkData = try Data(contentsOf: bundledArtworkFixtureURL(named: "testCover.jpg"))
        for fixtureName in Self.artworkFixtureNames {
            let workingURL = try makeWritableCopy(of: bundledAudioFixtureURL(named: fixtureName))
            defer { removeTemporaryFixtureDirectory(containing: workingURL) }

            let pipeline = TagLibAudioMetadataPipeline()
            let baseline = try await pipeline.loadAudioFile(at: workingURL, id: UUID())
            var edit = SingleFileEditModel(from: baseline)
            edit.artworkEditAction = .replace(
                PendingArtwork(data: artworkData, mimeType: "image/jpeg")
            )
            _ = try pipeline.writeMetadata(
                MetadataEditPayload(edit, comparedTo: baseline),
                to: workingURL,
                expectedVersion: baseline.metadataFileVersion
            )

            let withArtwork = try await pipeline.loadAudioFile(at: workingURL, id: baseline.id)
            XCTAssertNotNil(withArtwork.artworkSummary, fixtureName)
            XCTAssertEqual(try TagLibAudioMetadataPipeline.readArtwork(for: withArtwork), artworkData, "Artwork bytes should round-trip for \(fixtureName)")

            edit = SingleFileEditModel(from: withArtwork)
            edit.artworkEditAction = .remove
            _ = try pipeline.writeMetadata(
                MetadataEditPayload(edit, comparedTo: withArtwork),
                to: workingURL,
                expectedVersion: withArtwork.metadataFileVersion
            )
            let withoutArtwork = try await pipeline.loadAudioFile(at: workingURL, id: baseline.id)
            XCTAssertNil(withoutArtwork.artworkSummary, fixtureName)
        }
    }

    @MainActor
    func testArtworkCanBeWrittenAndClearedForPrimaryFormats() throws {
        let artworkData = try Data(contentsOf: bundledArtworkFixtureURL(named: "testCover.jpg"))
        XCTAssertGreaterThan(artworkData.count, 0)

        var executedFixtureCount = 0
        for fixtureName in Self.artworkFixtureNames {
            let fixtureURL = try bundledAudioFixtureURL(named: fixtureName)
            guard TagLibMetadataManager.isWritableExtension(fixtureURL.pathExtension) else {
                continue
            }
            executedFixtureCount += 1

            let workingURL = try makeWritableCopy(of: fixtureURL)
            defer { removeTemporaryFixtureDirectory(containing: workingURL) }

            _ = try TagLibMetadataManager.applyMetadataPatch(
                MetadataPatch(
                    fields: [.title: .text("Artwork Round Trip")],
                    artwork: .replace([StructuredArtwork(mimeType: "image/jpeg", data: artworkData)])
                ),
                to: workingURL
            )

            let withArtwork = try TagLibMetadataManager.readMetadataResult(from: workingURL)
            XCTAssertNotNil(withArtwork.artworkData, "\(fixtureName) should contain artwork after write.")

            _ = try TagLibMetadataManager.applyMetadataPatch(
                MetadataPatch(artwork: .removeAll),
                to: workingURL
            )

            let withoutArtwork = try TagLibMetadataManager.readMetadataResult(from: workingURL)
            XCTAssertNil(withoutArtwork.artworkData, "\(fixtureName) should not contain artwork after removal.")
        }
        XCTAssertEqual(executedFixtureCount, Self.artworkFixtureNames.count, "Every pinned artwork fixture must execute")
    }

    @MainActor
    func testRawPropertyMapWriteRemovesDeletedMP4FreeformFields() throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.m4a")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let pipeline = TagLibAudioMetadataPipeline()
        let opaqueSMPBValue = "00000000 00000840 00000210 00000000003F5AB0 00000000 0003A5E0 00000000 00000000 00000000 00000000 00000000 00000000"
        var valueMap = try pipeline.rawMetadataValueMap(for: workingURL)
        valueMap["TITLE"] = ["Raw Delete Regression"]
        valueMap["ITUNSMPB"] = [opaqueSMPBValue]

        let writeWarnings = try pipeline.writeRawMetadataValueMap(
            valueMap,
            to: workingURL,
            expectedVersion: pipeline.metadataFileVersion(at: workingURL)
        ).warnings
        XCTAssertFalse(writeWarnings.contains { $0.contains("ITUNSMPB") }, writeWarnings.joined(separator: "\n"))
        XCTAssertEqual(
            try pipeline.rawMetadataValueMap(for: workingURL)["ITUNSMPB"],
            [opaqueSMPBValue],
            "Opaque MP4 freeform values must round-trip as one exact array element."
        )

        valueMap.removeValue(forKey: "ITUNSMPB")

        let removalWarnings = try pipeline.writeRawMetadataValueMap(
            valueMap,
            to: workingURL,
            expectedVersion: pipeline.metadataFileVersion(at: workingURL)
        ).warnings
        XCTAssertFalse(removalWarnings.contains { $0.contains("ITUNSMPB") }, removalWarnings.joined(separator: "\n"))
        let readBack = try pipeline.rawMetadataValueMap(for: workingURL)
        XCTAssertNil(readBack["ITUNSMPB"], "Deleting the freeform key from the exact value map must remove it from the file.")
        XCTAssertEqual(readBack["TITLE"], ["Raw Delete Regression"], "Removing one freeform key must keep the unrelated edited value.")
    }

    @MainActor
    func testLosslessRawValueMapPreservesArraysDuplicatesWhitespaceAndLiteralSemicolons() throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.flac")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let exactValues = ["A; B", "duplicate", "duplicate", "  spaced  "]
        _ = try TagLibMetadataManager.applyRawMetadataPatch(
            RawMetadataPatch(valuesToSet: ["X-AUDIOMATOR-ROUNDTRIP": exactValues]),
            to: workingURL
        )

        let artworkData = try Data(contentsOf: bundledArtworkFixtureURL(named: "testCover.jpg"))
        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(artwork: .replace([StructuredArtwork(mimeType: "image/jpeg", data: artworkData)])),
            to: workingURL)
        let pipeline = TagLibAudioMetadataPipeline()
        let artwork = try pipeline.conflictSnapshot(for: workingURL).structured.artwork
        XCTAssertEqual(artwork.count, 1)
        XCTAssertEqual(artwork.first?.data, artworkData)
        var valueMap = try pipeline.rawMetadataValueMap(for: workingURL)
        XCTAssertEqual(valueMap["X-AUDIOMATOR-ROUNDTRIP"], exactValues)

        let expectedVersion = try TagLibMetadataManager.readSnapshot(from: workingURL).fileVersion
        valueMap["LYRICS"] = ["[00:01.00] one; two"]
        _ = try pipeline.writeRawMetadataValueMap(
            valueMap,
            to: workingURL,
            expectedVersion: expectedVersion
        )

        let readBack = try pipeline.rawMetadataValueMap(for: workingURL)
        XCTAssertEqual(readBack, valueMap, "The concrete whole-map adapter must preserve the complete requested map")
        XCTAssertEqual(try pipeline.conflictSnapshot(for: workingURL).structured.artwork, artwork)
        valueMap.removeValue(forKey: "LYRICS")
        valueMap["TITLE"] = ["Whole-map title"]
        _ = try pipeline.writeRawMetadataValueMap(valueMap, to: workingURL,
            expectedVersion: pipeline.metadataFileVersion(at: workingURL))
        XCTAssertEqual(try pipeline.rawMetadataValueMap(for: workingURL), valueMap)
        XCTAssertEqual(try pipeline.conflictSnapshot(for: workingURL).structured.artwork, artwork)
    }

    @MainActor
    func testInspectorSaveRejectsSnapshotVersionThatPredatesExternalMetadataEdit() throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.flac")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let staleSnapshot = try TagLibMetadataManager.readSnapshot(from: workingURL)
        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(fields: [.title: .text("External Edit")]),
            to: workingURL
        )

        var edit = SingleFileEditModel()
        edit.title = "Stale Inspector Edit"
        XCTAssertThrowsError(
            try TagLibAudioMetadataPipeline().writeMetadata(
                MetadataEditPayload(edit),
                to: workingURL,
                expectedVersion: staleSnapshot.fileVersion
            )
        ) { error in
            guard case TagLibManagerError.fileChanged = error else {
                return XCTFail("Expected a package version conflict, got \(error)")
            }
        }
        XCTAssertEqual(try TagLibMetadataManager.readMetadataResult(from: workingURL).title, "External Edit")
    }

    @MainActor
    func testRawPropertyMapWriteRemovesTrackTotalWithoutDroppingTrackNumber() throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.m4a")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let pipeline = TagLibAudioMetadataPipeline()
        var valueMap = try pipeline.rawMetadataValueMap(for: workingURL)
        let original = try Data(contentsOf: workingURL)
        XCTAssertThrowsError(try pipeline.writeRawMetadataPatch(
            RawMetadataPatch(valuesToSet: ["TRACKTOTAL": ["12"]]),
            to: workingURL,
            expectedVersion: pipeline.metadataFileVersion(at: workingURL)
        )) { error in
            guard case TagLibManagerError.unsupportedWritePolicy(let detail) = error else {
                return XCTFail("Unexpected TRACKTOTAL error: \(error)")
            }
            XCTAssertTrue(detail.contains("TRACKNUMBER"))
        }
        XCTAssertEqual(try Data(contentsOf: workingURL), original)

        valueMap["TRACKNUMBER"] = ["7/12"]
        _ = try pipeline.writeRawMetadataValueMap(
            valueMap,
            to: workingURL,
            expectedVersion: pipeline.metadataFileVersion(at: workingURL)
        )
        let writtenMap = try pipeline.rawMetadataValueMap(for: workingURL)
        XCTAssertEqual(writtenMap["TRACKNUMBER"], ["7/12"])
        XCTAssertNil(writtenMap["TRACKTOTAL"])

        valueMap["TRACKNUMBER"] = ["7"]
        _ = try pipeline.writeRawMetadataValueMap(
            valueMap,
            to: workingURL,
            expectedVersion: pipeline.metadataFileVersion(at: workingURL)
        )
        let readBack = try pipeline.rawMetadataValueMap(for: workingURL)
        XCTAssertEqual(readBack["TRACKNUMBER"], ["7"], "Removing the total must keep the track number as an exact value array.")
        XCTAssertNil(readBack["TRACKTOTAL"])
        XCTAssertNil(readBack["TOTALTRACKS"])
        let reloaded = try TagLibMetadataManager.readMetadataResult(from: workingURL)
        XCTAssertEqual(reloaded.track, 7)
        XCTAssertEqual(reloaded.trackTotal, 0)
    }

    @MainActor
    func testInspectorStyleMetadataWriteClearsTrackTotalWithoutDroppingTrackNumber() throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.m4a")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let pipeline = TagLibAudioMetadataPipeline()
        var edit = SingleFileEditModel()
        edit.setTrackNumberFieldText("7")
        edit.setTrackTotalFieldText("12")

        _ = try pipeline.writeMetadata(MetadataEditPayload(edit), to: workingURL, expectedVersion: nil)
        var readBack = try TagLibMetadataManager.readMetadataResult(from: workingURL)
        XCTAssertEqual(readBack.track, 7)
        XCTAssertEqual(readBack.trackTotal, 12)

        edit.setTrackTotalFieldText("")

        _ = try pipeline.writeMetadata(MetadataEditPayload(edit), to: workingURL, expectedVersion: nil)
        readBack = try TagLibMetadataManager.readMetadataResult(from: workingURL)
        XCTAssertEqual(readBack.track, 7)
        XCTAssertEqual(readBack.trackTotal, 0)
        XCTAssertEqual(readBack.trackNumberText, "7")
    }

    @MainActor
    func testInspectorStyleAdvisoryWriteDoesNotReplaceTheWholePropertyMap() throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.m4a")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let pipeline = TagLibAudioMetadataPipeline()
        var edit = SingleFileEditModel()
        edit.title = "Advisory Regression Title"
        edit.artist = "Advisory Regression Artist"
        edit.album = "Advisory Regression Album"
        edit.albumArtist = "Advisory Regression Album Artist"
        edit.genre = "Regression"
        edit.comment = "Advisory should not erase sibling metadata"
        edit.contentAdvisory = .clean

        let warnings = try pipeline.writeMetadata(MetadataEditPayload(edit), to: workingURL, expectedVersion: nil).warnings
        XCTAssertFalse(warnings.contains { $0.contains("Could not write iTunes advisory") }, warnings.joined(separator: "\n"))

        let readBack = try TagLibMetadataManager.readMetadataResult(from: workingURL)
        XCTAssertEqual(readBack.title, edit.title)
        XCTAssertEqual(readBack.artist, edit.artist)
        XCTAssertEqual(readBack.album, edit.album)
        XCTAssertEqual(readBack.albumArtist, edit.albumArtist)
        XCTAssertEqual(readBack.genre, edit.genre)
        XCTAssertEqual(readBack.comment, edit.comment)

        let snapshot = try TagLibMetadataManager.readSnapshot(from: workingURL)
        XCTAssertEqual(snapshot.basic.explicitAdvisory, .clean)
        let rawMap = try pipeline.rawMetadataValueMap(for: workingURL)
        XCTAssertEqual(rawMap["TITLE"], [edit.title])
        XCTAssertEqual(rawMap["ARTIST"], [edit.artist])
        XCTAssertEqual(rawMap["ALBUM"], [edit.album])
    }

    @MainActor
    func testInspectorStyleExplicitAdvisoryWritesiTunesExplicitValue() throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.m4a")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let pipeline = TagLibAudioMetadataPipeline()
        var edit = SingleFileEditModel()
        edit.title = "Explicit Advisory Value"
        edit.contentAdvisory = .explicit

        _ = try pipeline.writeMetadata(MetadataEditPayload(edit), to: workingURL, expectedVersion: nil)

        let snapshot = try TagLibMetadataManager.readSnapshot(from: workingURL)
        XCTAssertEqual(snapshot.basic.explicitAdvisory, .explicit)
    }

    @MainActor
    func testInspectorStyleNotExplicitAdvisoryDoesNotBecomeExplicitAfterSave() async throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.m4a")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let pipeline = TagLibAudioMetadataPipeline()
        var edit = SingleFileEditModel()
        edit.title = "Not Explicit Advisory Value"
        edit.contentAdvisory = .notExplicit

        _ = try pipeline.writeMetadata(MetadataEditPayload(edit), to: workingURL, expectedVersion: nil)

        let snapshot = try TagLibMetadataManager.readSnapshot(from: workingURL)
        XCTAssertEqual(snapshot.basic.explicitAdvisory, .notExplicit)

        let reloaded = try await AudioFile(url: workingURL)
        XCTAssertEqual(reloaded.contentAdvisory, .notExplicit)
        XCTAssertEqual(reloaded.contentAdvisory?.isExplicit ?? false, false)
    }

    @MainActor
    func testInspectorStyleUnsetAdvisoryClearsAnExistingAdvisory() async throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.m4a")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let pipeline = TagLibAudioMetadataPipeline()
        var edit = SingleFileEditModel()
        edit.title = "Advisory Clear Value"
        edit.contentAdvisory = .explicit

        _ = try pipeline.writeMetadata(MetadataEditPayload(edit), to: workingURL, expectedVersion: nil)
        XCTAssertEqual(
            try TagLibMetadataManager.readSnapshot(from: workingURL).basic.explicitAdvisory,
            .explicit
        )

        edit.contentAdvisory = nil
        _ = try pipeline.writeMetadata(MetadataEditPayload(edit), to: workingURL, expectedVersion: nil)

        let snapshot = try TagLibMetadataManager.readSnapshot(from: workingURL)
        XCTAssertEqual(snapshot.basic.explicitAdvisory, .unspecified)
        let rawMap = try pipeline.rawMetadataValueMap(for: workingURL)
        XCTAssertNil(rawMap["ITUNESADVISORY"], "Clearing the advisory must remove the stored value")

        let reloaded = try await AudioFile(url: workingURL)
        XCTAssertNil(reloaded.contentAdvisory)
        XCTAssertEqual(reloaded.contentAdvisory?.isExplicit ?? false, false)
    }

    @MainActor
    func testAudioFileReadsiTunesExplicitAdvisoryValue() async throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.m4a")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let pipeline = TagLibAudioMetadataPipeline()
        _ = try TagLibMetadataManager.applyRawMetadataPatch(
            RawMetadataPatch(valuesToSet: ["ITUNESADVISORY": ["1"]]),
            to: workingURL
        )

        let file = try await AudioFile(url: workingURL)
        XCTAssertEqual(file.contentAdvisory, .explicit)
        XCTAssertEqual(file.contentAdvisory?.isExplicit ?? false, true)

        let model = SingleFileEditModel(from: file)
        XCTAssertEqual(model.contentAdvisory, .explicit)
        XCTAssertEqual(model.contentAdvisory?.isExplicit ?? false, true)

        XCTAssertEqual(try pipeline.rawMetadataValueMap(for: workingURL)["ITUNESADVISORY"], ["1"])
    }

    @MainActor
    func testAudioFileIgnoresNonAdvisoryRawValuesWhenReadingContentAdvisory() async throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.m4a")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let pipeline = TagLibAudioMetadataPipeline()
        _ = try TagLibMetadataManager.applyRawMetadataPatch(
            RawMetadataPatch(valuesToSet: [
                "COMPILATION": ["1"],
                "DISCNUMBER": ["1"],
                "TRACKNUMBER": ["4"]
            ]),
            to: workingURL
        )

        let rawMap = try pipeline.rawMetadataValueMap(for: workingURL)
        XCTAssertEqual(rawMap["COMPILATION"], ["1"])
        XCTAssertNil(rawMap["ITUNESADVISORY"])

        let file = try await AudioFile(url: workingURL)
        XCTAssertNil(file.contentAdvisory)
        XCTAssertEqual(file.contentAdvisory?.isExplicit ?? false, false)
    }

    @MainActor
    func testInspectorStyleMetadataWriteClearsEditableTextFields() throws {
        let fixtureURL = try bundledAudioFixtureURL(named: "testAudioFile.m4a")
        let workingURL = try makeWritableCopy(of: fixtureURL)
        defer { removeTemporaryFixtureDirectory(containing: workingURL) }

        let pipeline = TagLibAudioMetadataPipeline()
        var edit = SingleFileEditModel()
        edit.title = "Title To Clear"
        edit.artist = "Artist To Clear"
        edit.album = "Album To Clear"
        edit.composer = "Composer To Clear"
        edit.genre = "Genre To Clear"
        edit.comment = "Comment To Clear"
        edit.albumArtist = "Album Artist To Clear"
        edit.releaseDate = "2026-05-31"
        edit.publisher = "Label To Clear"
        edit.copyright = "Copyright To Clear"
        edit.isrc = "USRC17607839"
        edit.barcode = "123456789012"

        _ = try pipeline.writeMetadata(MetadataEditPayload(edit), to: workingURL, expectedVersion: nil)
        let written = try TagLibMetadataManager.readMetadataResult(from: workingURL)
        XCTAssertEqual(written.title, "Title To Clear")
        XCTAssertEqual(written.artist, "Artist To Clear")
        XCTAssertEqual(written.album, "Album To Clear")
        XCTAssertEqual(written.composer, "Composer To Clear")
        XCTAssertEqual(written.genre, "Genre To Clear")
        XCTAssertEqual(written.comment, "Comment To Clear")
        XCTAssertEqual(written.albumArtist, "Album Artist To Clear")
        XCTAssertEqual(written.releaseDate, "2026-05-31")
        XCTAssertEqual(written.publisher, "Label To Clear")
        XCTAssertEqual(written.copyright, "Copyright To Clear")
        XCTAssertEqual(written.isrc, "USRC17607839")
        XCTAssertEqual(written.barcode, "123456789012")
        var rawMap = try pipeline.rawMetadataValueMap(for: workingURL)
        XCTAssertEqual(rawMap["TITLE"], ["Title To Clear"])
        XCTAssertEqual(rawMap["ARTIST"], ["Artist To Clear"])
        XCTAssertEqual(rawMap["ALBUM"], ["Album To Clear"])

        edit.title = ""
        edit.artist = ""
        edit.album = ""
        edit.composer = ""
        edit.genre = ""
        edit.comment = ""
        edit.albumArtist = ""
        edit.releaseDate = ""
        edit.publisher = ""
        edit.copyright = ""
        edit.isrc = ""
        edit.barcode = ""

        let warnings = try pipeline.writeMetadata(MetadataEditPayload(edit), to: workingURL, expectedVersion: nil).warnings
        XCTAssertFalse(warnings.contains { $0.contains("expected to be removed") }, warnings.joined(separator: "\n"))

        rawMap = try pipeline.rawMetadataValueMap(for: workingURL)
        for key in [
            "TITLE", "ARTIST", "ARTISTS", "ALBUM", "COMPOSER", "GENRE", "COMMENT",
            "ALBUMARTIST", "ALBUM ARTIST", "RELEASEDATE", "DATE", "LABEL", "PUBLISHER",
            "COPYRIGHT", "ISRC", "BARCODE", "UPC", "EAN"
        ] {
            XCTAssertNil(rawMap[key], "\(key) should be cleared")
        }
    }

    private func bundledAudioFixtureURL(named fileName: String) throws -> URL {
        try bundledFixtureURL(named: fileName, preferredSubdirectory: "Fixtures/Audio")
    }

    private func bundledArtworkFixtureURL(named fileName: String) throws -> URL {
        try bundledFixtureURL(named: fileName, preferredSubdirectory: "Fixtures/Artwork")
    }

    private func bundledFixtureURL(named fileName: String, preferredSubdirectory: String) throws -> URL {
        let bundle = Bundle(for: Self.self)
        if let nestedURL = bundle.url(
            forResource: fileName,
            withExtension: nil,
            subdirectory: preferredSubdirectory
        ) {
            return nestedURL
        }

        return try XCTUnwrap(
            bundle.url(forResource: fileName, withExtension: nil),
            "Missing bundled fixture: \(fileName)"
        )
    }

    private func makeWritableCopy(of fixtureURL: URL) throws -> URL {
        let directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorTagLibIntegration-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)

        let workingURL = directoryURL.appendingPathComponent(fixtureURL.lastPathComponent, isDirectory: false)
        try FileManager.default.copyItem(at: fixtureURL, to: workingURL)
        return workingURL
    }

    private func removeTemporaryFixtureDirectory(containing workingURL: URL) {
        try? FileManager.default.removeItem(at: workingURL.deletingLastPathComponent())
    }
}

private enum ConcurrentM4AReadTestError: Error {
    case missingDuration(URL)
}
