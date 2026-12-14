import XCTest
import TagLibAudioMetadata
@testable import AudioMator

nonisolated final class MetadataEditorDraftRowsTests: XCTestCase {
    @MainActor
    func testMP4EditorRejectsOutOfRangeNativeIDsBeforeStaging() {
        let fields: [String: MetadataFieldKey] = [
            "atID": .itunesArtistID, "geID": .itunesGenreID,
            "cmID": .itunesComposerID, "sfID": .itunesCountryID
        ]
        for (atom, field) in fields {
            let key = MetadataEditorDraftKey.native(atom)
            let valid = MetadataEditorDraftKey.planMP4Write(
                original: [:], submitted: [key: ["2147483647"]],
                mp4EditorFieldKeys: [key: field], reviewedMP4Atoms: [],
                requiresInspectorForPair: { _ in false }
            )
            guard case .mp4Editor(let native, _) = valid else {
                XCTFail("Expected a valid plan for \(atom)")
                continue
            }
            XCTAssertEqual(native[field], .integer(Int(Int32.max)))

            let invalid = MetadataEditorDraftKey.planMP4Write(
                original: [:], submitted: [key: ["2147483648"]],
                mp4EditorFieldKeys: [key: field], reviewedMP4Atoms: [],
                requiresInspectorForPair: { _ in false }
            )
            guard case .rejected(let reason) = invalid else {
                XCTFail("Expected a rejected plan for \(atom)")
                continue
            }
            XCTAssertEqual(reason, .invalidSemanticValue(field))
        }
    }

    @MainActor
    func testMakeRowsSortsKeysAndMarksMixedValues() {
        let first = AudioFileTestFactory.make(id: UUID(), url: URL(fileURLWithPath: "/tmp/01.flac"))
        let second = AudioFileTestFactory.make(id: UUID(), url: URL(fileURLWithPath: "/tmp/02.flac"))
        let targets = [MetadataEditorTarget(file: first), MetadataEditorTarget(file: second)]

        let rows = MetadataEditorDraftRows.makeRows(
            targets: targets,
            draftPropertyMaps: [
                first.id: ["TITLE": ["One"], "ALBUM": ["Shared"]],
                second.id: ["TITLE": ["Two"], "ALBUM": ["Shared"], "ARTIST": ["Only Second"]]
            ]
        )

        XCTAssertEqual(rows.map(\.key), ["ALBUM", "ARTIST", "TITLE"])
        XCTAssertEqual(rows[0].value, "Shared")
        XCTAssertFalse(rows[0].isMixed)
        XCTAssertEqual(rows[1].value, "Only Second")
        XCTAssertTrue(rows[1].isMixed)
        XCTAssertEqual(rows[1].displayValue, "Multiple Values")
        XCTAssertEqual(rows[2].value, "One")
        XCTAssertTrue(rows[2].isMixed)
    }

    @MainActor
    func testFieldLabelsKeepRawKeysAndIndependentDateMeanings() throws {
        for ext in ["m4a", "flac"] {
            let file = AudioFileTestFactory.make(id: UUID(), url: URL(fileURLWithPath: "/tmp/example.\(ext)"))
            let rows = MetadataEditorDraftRows.makeRows(targets: [MetadataEditorTarget(file: file)], draftPropertyMaps: [
                file.id: ["DATE": ["2004"], "STANDALONEDATE": ["2017-06-09"], "ENCODING": ["Encoder"], "RELEASETIME": ["2018"], "CUSTOM": ["Keep"], "TRACKNUMBER": ["3/12"], "DISCNUMBER": ["1/2"], "PERFORMER:GUITAR": ["Artist"]]
            ])
            let byKey = Dictionary(uniqueKeysWithValues: rows.map { ($0.key, $0) })
            XCTAssertEqual(byKey["DATE"]?.displayName, ext == "flac" ? "Date" : "Year")
            XCTAssertEqual(byKey["STANDALONEDATE"]?.displayName, "Date")
            XCTAssertEqual(byKey["ENCODING"]?.displayName, "Encoder Settings")
            XCTAssertEqual(byKey["RELEASETIME"]?.displayName, "Release Date")
            XCTAssertEqual(byKey["CUSTOM"]?.displayName, "CUSTOM")
            XCTAssertEqual(byKey["DATE"]?.value, "2004")
            XCTAssertEqual(byKey["TRACKNUMBER"]?.displayName, "Track Number")
            XCTAssertEqual(byKey["DISCNUMBER"]?.displayName, "Disc Number")
            XCTAssertEqual(byKey["TRACKNUMBER"]?.value, "3/12")
            XCTAssertEqual(byKey["DISCNUMBER"]?.value, "1/2")
            XCTAssertEqual(byKey["PERFORMER:GUITAR"]?.displayName, "Performer")
            XCTAssertEqual(byKey["PERFORMER:GUITAR"]?.storageKey, "PERFORMER:GUITAR")
        }
        XCTAssertEqual(MetadataFieldGuide.displayName(forRawKey: "DATE", fileExtensions: ["flac", "mp3"]), "DATE")
    }

    @MainActor
    func testSuggestionsUseSharedNamesPurposesAndSeparateDisplayFromStorage() throws {
        let suggestions = MetadataFieldSuggestion.allSupported
        let mappingTable = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Docs/Reference/METADATA_FIELD_MAPPING_TABLE.md")
        let mappingLines = try String(contentsOf: mappingTable, encoding: .utf8).split(separator: "\n")
        let fields = Dictionary(uniqueKeysWithValues: MetadataFieldKey.allCases.map { ("`.\($0)`", $0) })
        var documentedFields = Set<MetadataFieldKey>()
        for line in mappingLines where line.hasPrefix("|") {
            let cells = line.split(separator: "|", omittingEmptySubsequences: false)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            guard cells.count > 5, let field = fields[cells[5]] else { continue }
            let name = cells[1]
            documentedFields.insert(field)
            let entry = try XCTUnwrap(MetadataFieldGuide.entries.first { $0.key == field })
            XCTAssertEqual(entry.title, name, "\(field)")
            if let schema = entry.schema, !schema.isArtworkField,
               let preferredKey = schema.propertyMapKeys.first {
                let key = MetadataFieldRegistry.normalizePropertyMapKey(preferredKey)
                let suggestion = try XCTUnwrap(suggestions.first { $0.canonicalKey == key })
                XCTAssertEqual(suggestion.displayName, name, "\(field)")
                XCTAssertTrue(suggestion.matches(query: name), "\(field)")
            }
        }
        XCTAssertEqual(documentedFields, Set(MetadataFieldKey.allCases))

        let total = try XCTUnwrap(suggestions.first { $0.canonicalKey == "TRACKTOTAL" })
        XCTAssertEqual(total.displayName, "Total Tracks")
        XCTAssertEqual(total.detailText, total.purpose)
        XCTAssertFalse(total.detailText.contains(total.canonicalKey))
        XCTAssertTrue(total.detailText.contains("How many tracks"))
        XCTAssertEqual(MetadataFieldSuggestion.resolvedKey(for: "Date"), "STANDALONEDATE")
        XCTAssertEqual(MetadataFieldSuggestion.resolvedKey(for: "DATE"), "DATE")
        XCTAssertEqual(MetadataFieldSuggestion.resolvedKey(for: "Year"), "YEAR")
        XCTAssertEqual(MetadataFieldSuggestion.resolvedKey(for: "ALBUM ARTIST"), "ALBUM ARTIST")
        XCTAssertEqual(MetadataFieldSuggestion.resolvedKey(for: "Album Artist"), "ALBUMARTIST")
        XCTAssertEqual(MetadataFieldSuggestion.resolvedKey(for: "MY_CUSTOM"), "MY_CUSTOM")
        XCTAssertEqual(MetadataFieldSuggestion.resolvedKey(for: "  "), "")
    }

    @MainActor
    func testRealignedSelectionKeepsValidSelectionBeforePreferredOrFirstRow() {
        let album = MetadataEditorRow.ID(key: "ALBUM")
        let title = MetadataEditorRow.ID(key: "TITLE")
        let missing = MetadataEditorRow.ID(key: "MISSING")
        let rows = [
            MetadataEditorRow(id: album, targetIDs: [], value: "Album", isMixed: false, displayName: "Album"),
            MetadataEditorRow(id: title, targetIDs: [], value: "Title", isMixed: false, displayName: "Title")
        ]

        XCTAssertEqual(
            MetadataEditorDraftRows.realignedSelection(currentSelection: [title, missing], preferred: album, rows: rows),
            [title]
        )
        XCTAssertEqual(
            MetadataEditorDraftRows.realignedSelection(currentSelection: [missing], preferred: album, rows: rows),
            [album]
        )
        XCTAssertEqual(
            MetadataEditorDraftRows.realignedSelection(currentSelection: [], preferred: nil, rows: rows),
            [album]
        )
        XCTAssertEqual(
            MetadataEditorDraftRows.realignedSelection(currentSelection: [missing], preferred: nil, rows: []),
            []
        )
    }

    @MainActor
    func testMP4NativeDraftKeysPatchValuesAndDisplayNameFallbacks() {
        XCTAssertEqual(MetadataEditorDraftKey.atomKey(for: MetadataEditorDraftKey.native("plID")), "plID")
        XCTAssertNil(MetadataEditorDraftKey.atomKey(for: "TITLE"))

        XCTAssertEqual(MetadataEditorDraftKey.patchValue(for: .explicitContent, values: nil), .remove)
        XCTAssertEqual(MetadataEditorDraftKey.patchValue(for: .explicitContent, values: ["0"]), .integer(0))
        XCTAssertEqual(MetadataEditorDraftKey.patchValue(for: .explicitContent, values: ["1"]), .integer(1))
        XCTAssertEqual(MetadataEditorDraftKey.patchValue(for: .explicitContent, values: ["2"]), .integer(2))
        XCTAssertNil(MetadataEditorDraftKey.patchValue(for: .explicitContent, values: ["3"]))
        XCTAssertNil(MetadataEditorDraftKey.patchValue(for: .explicitContent, values: ["-1"]))
        XCTAssertNil(MetadataEditorDraftKey.patchValue(for: .explicitContent, values: ["1", "2"]))
        XCTAssertEqual(MetadataEditorDraftKey.patchValue(for: .itunesHDVideo, values: ["true"]), .boolean(true))
        XCTAssertEqual(MetadataEditorDraftKey.patchValue(for: .itunesHDVideo, values: ["0"]), .boolean(false))
        XCTAssertNil(MetadataEditorDraftKey.patchValue(for: .itunesHDVideo, values: ["2"]))
        XCTAssertEqual(MetadataEditorDraftKey.patchValue(for: .conductor, values: ["A", "B"]), .values(["A", "B"]))
        XCTAssertNil(MetadataEditorDraftKey.patchValue(for: .publisher, values: ["A", "B"]))
        XCTAssertNil(MetadataEditorDraftKey.patchValue(for: .publisher, values: ["   "]))

        // Native display fallback never leaks a leading NUL sentinel byte.
        let fallbackName = MetadataEditorDraftRows.displayName(for: MetadataEditorDraftKey.native("plID"), targets: [])
        XCTAssertEqual(fallbackName, "plID")
        XCTAssertFalse(fallbackName.contains("\0"))

        // Raw GROUPING maps to Content Group on MP4 (©grp) and Grouping elsewhere.
        XCTAssertEqual(MetadataFieldGuide.displayName(forRawKey: "GROUPING", fileExtensions: ["m4a"]), "Content Group")
        XCTAssertEqual(MetadataFieldGuide.displayName(forRawKey: "GROUPING", fileExtensions: ["flac"]), "Grouping")
        XCTAssertEqual(MetadataFieldGuide.displayName(forRawKey: "GROUPING", fileExtensions: ["m4a", "flac"]), "GROUPING")
    }

    @MainActor
    func testMP4StorageKeysNumericRulesAndBatchSharingPolicy() {
        let firstM4A = MetadataEditorTarget(file: AudioFileTestFactory.make(id: UUID(), url: URL(fileURLWithPath: "/tmp/01.m4a")))
        let secondM4A = MetadataEditorTarget(file: AudioFileTestFactory.make(id: UUID(), url: URL(fileURLWithPath: "/tmp/02.m4a")))
        let ogg = MetadataEditorTarget(file: AudioFileTestFactory.make(id: UUID(), url: URL(fileURLWithPath: "/tmp/03.ogg")))
        let xm = MetadataEditorTarget(file: AudioFileTestFactory.make(id: UUID(), url: URL(fileURLWithPath: "/tmp/04.xm")))

        let yearKey = MetadataEditorDraftKey.MP4StorageKey.year.draftKey
        let dateKey = MetadataEditorDraftKey.MP4StorageKey.canonicalStandaloneDate.draftKey
        let cgKey = MetadataEditorDraftKey.MP4StorageKey.contentGroup.draftKey
        let groupingKey = MetadataEditorDraftKey.MP4StorageKey.canonicalGrouping.draftKey

        let rows = MetadataEditorDraftRows.makeRows(
            targets: [firstM4A, secondM4A, ogg, xm],
            draftPropertyMaps: [
                firstM4A.id: [
                    "TITLE": ["One"],
                    yearKey: ["2021"],
                    cgKey: ["CG"],
                    "X-LEGACY": ["OnlyFirst"],
                ],
                secondM4A.id: [
                    dateKey: ["2008-03-04"],
                    groupingKey: ["OnlyGrouping"],
                ],
                ogg.id: ["TITLE": ["Ogg"]],
                xm.id: ["TITLE": ["Mod"]],
            ]
        )
        let byID = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0) })

        XCTAssertEqual(byID[.init(key: "TITLE")]?.targetIDs, [firstM4A.id, secondM4A.id, ogg.id])
        XCTAssertEqual(byID[.init(key: "TITLE", format: "xm")]?.targetIDs, [xm.id])
        XCTAssertEqual(byID[.init(key: yearKey, format: "mp4")]?.targetIDs, [firstM4A.id, secondM4A.id])
        XCTAssertEqual(byID[.init(key: yearKey, format: "mp4")]?.displayName, "Year")
        XCTAssertEqual(byID[.init(key: yearKey, format: "mp4")]?.storageKey, "©day")
        XCTAssertEqual(byID[.init(key: yearKey, format: "mp4")]?.supportsTextUtilities, true)

        XCTAssertEqual(byID[.init(key: dateKey, format: "mp4")]?.targetIDs, [secondM4A.id])
        XCTAssertEqual(byID[.init(key: dateKey, format: "mp4")]?.displayName, "Date")
        XCTAssertEqual(byID[.init(key: dateKey, format: "mp4")]?.storageKey, "----:com.apple.iTunes:DATE")
        XCTAssertEqual(byID[.init(key: dateKey, format: "mp4")]?.supportsTextUtilities, true)

        XCTAssertEqual(byID[.init(key: cgKey, format: "mp4")]?.targetIDs, [firstM4A.id, secondM4A.id])
        XCTAssertEqual(byID[.init(key: cgKey, format: "mp4")]?.displayName, "Content Group")
        XCTAssertEqual(byID[.init(key: groupingKey, format: "mp4")]?.targetIDs, [secondM4A.id])
        XCTAssertEqual(byID[.init(key: groupingKey, format: "mp4")]?.displayName, "Grouping")
        XCTAssertEqual(byID[.init(key: "X-LEGACY", format: "mp4")]?.targetIDs, [firstM4A.id])

        // Raw MP4 numeric rules match package applyRawMetadataPatch limits.
        XCTAssertEqual(MetadataEditorDraftKey.mp4RawRule(for: "TRACKNUMBER")?.replacement(["32767/32767"], before: nil), ["32767/32767"])
        XCTAssertNil(MetadataEditorDraftKey.mp4RawRule(for: "TRACKNUMBER")?.replacement(["32768/12"], before: nil))
        XCTAssertNil(MetadataEditorDraftKey.mp4RawRule(for: "TRACKNUMBER")?.replacement(["7/32768"], before: nil))
        XCTAssertEqual(MetadataEditorDraftKey.mp4RawRule(for: "DISCNUMBER")?.replacement(["32767/32767"], before: nil), ["32767/32767"])
        XCTAssertNil(MetadataEditorDraftKey.mp4RawRule(for: "DISCNUMBER")?.replacement(["32768/3"], before: nil))
        XCTAssertNil(MetadataEditorDraftKey.mp4RawRule(for: "DISCNUMBER")?.replacement(["1/32768"], before: nil))
        XCTAssertEqual(MetadataEditorDraftKey.mp4RawRule(for: "TVEPISODE")?.replacement(["2147483647"], before: nil), ["2147483647"])
        XCTAssertNil(MetadataEditorDraftKey.mp4RawRule(for: "TVEPISODE")?.replacement(["2147483648"], before: nil))
        XCTAssertEqual(MetadataEditorDraftKey.mp4RawRule(for: "TVSEASON")?.replacement(["2147483647"], before: nil), ["2147483647"])
        XCTAssertNil(MetadataEditorDraftKey.mp4RawRule(for: "TVSEASON")?.replacement(["2147483648"], before: nil))

        // Competing aliases and mismatched MP4 raw destinations must not batch-fill across files.
        let aliasRows = MetadataEditorDraftRows.makeRows(
            targets: [firstM4A, secondM4A],
            draftPropertyMaps: [
                firstM4A.id: ["MUSICBRAINZ_ARTISTTYPE": ["Person"], "CATALOGNUMBER": ["CAT-1"]],
                secondM4A.id: ["MUSICBRAINZ ARTIST TYPE": ["Group"], "CATALOG": ["CAT-2"]],
            ]
        )
        let aliasByID = Dictionary(uniqueKeysWithValues: aliasRows.map { ($0.id, $0) })
        XCTAssertEqual(aliasByID[.init(key: "MUSICBRAINZ_ARTISTTYPE", format: "mp4")]?.targetIDs, [firstM4A.id])
        XCTAssertEqual(aliasByID[.init(key: "MUSICBRAINZ ARTIST TYPE", format: "mp4")]?.targetIDs, [secondM4A.id])
        XCTAssertEqual(aliasByID[.init(key: "CATALOGNUMBER", format: "mp4")]?.targetIDs, [firstM4A.id])
        XCTAssertEqual(aliasByID[.init(key: "CATALOG", format: "mp4")]?.targetIDs, [secondM4A.id])
    }

    @MainActor
    func testCustomRawKeyNormalizationPreservesMP4NativeKeysAndUpdatesExistingRow() {
        XCTAssertEqual(MetadataFieldSuggestion.resolvedKey(for: "customnote"), "CUSTOMNOTE")
        XCTAssertEqual(MetadataFieldSuggestion.resolvedKey(for: "  mixedCase_Tag  "), "MIXEDCASE_TAG")
        XCTAssertEqual(MetadataFieldSuggestion.resolvedKey(for: "\0©grp"), "\0©grp")
        XCTAssertEqual(
            MetadataFieldSuggestion.resolvedKey(for: "\0----:com.apple.iTunes:Grouping"),
            "\0----:com.apple.iTunes:Grouping"
        )
    }
}
