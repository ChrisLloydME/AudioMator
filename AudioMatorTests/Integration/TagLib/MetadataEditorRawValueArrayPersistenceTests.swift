import XCTest
import TagLibAudioMetadata
@testable import AudioMator

#if os(macOS)
/// E2 real-container persistence lane: exact raw value arrays must round-trip, or
/// the write must fail atomically with unchanged bytes. Temporary fixture copies
/// only; no real music library is touched.
nonisolated final class MetadataEditorRawValueArrayPersistenceTests: XCTestCase {
    private let pipeline = TagLibAudioMetadataPipeline()

    @MainActor
    func testMP4EditorEditsProviderAtomsAndRawTextInOneSave() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "m4a")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [file])
        viewModel.mergeQuickImportFiles([file])
        viewModel.setSelectedAudioIDs([file.id])
        await viewModel.applyiTunesTaggingPlan([
            iTunesTaggingWriteEntry(file: file, values: [
                .itunesAlbumID: "6829122413",
                .itunesCatalogID: "6829122414",
                .itunesArtistID: "479756766",
                .isExplicit: ContentAdvisory.notExplicit.displayName,
            ])
        ])

        let reloaded = try XCTUnwrap(viewModel.files.first { $0.id == file.id })
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [reloaded])
        try await waitUntilLoaded(store)

        let albumKey = MetadataEditorDraftKey.native("plID")
        let advisoryKey = MetadataEditorDraftKey.native("rtng")
        let values = try XCTUnwrap(store.draftPropertyMaps[file.id])
        XCTAssertEqual(values[albumKey], ["6829122413"])
        XCTAssertEqual(values[MetadataEditorDraftKey.native("cnID")], ["6829122414"])
        XCTAssertEqual(values[MetadataEditorDraftKey.native("atID")], ["479756766"])
        XCTAssertEqual(values[advisoryKey], ["0"])
        XCTAssertNil(values["ITUNESALBUMID"])

        store.selectedFieldKey = albumKey
        let album = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(album.values, ["6829122413"])
        XCTAssertEqual(store.commitFieldEntry(album, typedKey: "", values: ["6829122415"]), .applied)
        store.deleteField(named: advisoryKey)
        store.upsertField(key: "X-EDITOR-MP4", values: ["A; B", "Second"])
        let request = try XCTUnwrap(store.startApply())
        let outcome = await viewModel.applyRawMetadataApplyRequest(request)
        XCTAssertEqual(outcome.succeededTargetIDs, [file.id])
        XCTAssertEqual(store.completeApply(outcome), .dismiss)

        let saved = try TagLibMetadataManager.readSnapshot(from: url)
        XCTAssertEqual(saved.structured.mp4Atoms.first { $0.key == "plID" }?.value, "6829122415")
        XCTAssertEqual(saved.structured.mp4Atoms.first { $0.key == "cnID" }?.value, "6829122414")
        XCTAssertEqual(saved.structured.mp4Atoms.first { $0.key == "atID" }?.value, "479756766")
        XCTAssertNil(saved.structured.mp4Atoms.first { $0.key == "rtng" })
        XCTAssertFalse(saved.structured.mp4Atoms.contains { $0.key == "----:com.apple.iTunes:ITUNESALBUMID" })
        XCTAssertEqual(try pipeline.rawMetadataValueMap(for: url)["X-EDITOR-MP4"], ["A; B", "Second"])
    }

    @MainActor
    func testMP4AddFieldUsesNativeAtomAndPreservesLegacyTextRow() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "m4a")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }
        try seed(["ITUNESALBUMID": ["42"]], at: url)
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)

        let albumKey = MetadataEditorDraftKey.native("plID")
        XCTAssertNil(store.originalPropertyMaps[file.id]?[albumKey])
        XCTAssertEqual(store.originalPropertyMaps[file.id]?["ITUNESALBUMID"], ["42"])
        let add = try XCTUnwrap(store.makeAddFieldContext())
        let selected = add.resolvedWriteKey(input: "iTunes Album ID", selectedMappingKey: "ITUNESALBUMID")
        XCTAssertEqual(store.commitFieldEntry(add, typedKey: selected, values: ["6829122413"]), .applied)
        XCTAssertEqual(store.selectedFieldKey, albumKey)
        XCTAssertEqual(store.draftPropertyMaps[file.id]?["ITUNESALBUMID"], ["42"])

        let request = try XCTUnwrap(store.startApply())
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [file])
        viewModel.mergeQuickImportFiles([file])
        let outcome = await viewModel.applyRawMetadataApplyRequest(request)
        XCTAssertEqual(outcome.succeededTargetIDs, [file.id])
        let saved = try TagLibMetadataManager.readSnapshot(from: url)
        XCTAssertEqual(saved.structured.mp4Atoms.first { $0.key == "plID" }?.value, "6829122413")
        XCTAssertEqual(try pipeline.rawMetadataValueMap(for: url)["ITUNESALBUMID"], ["42"])
    }

    @MainActor
    func testMP4EditorRejectsChangedRevisionAndRetainsMixedDraftUnderPriorityPolicies() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "m4a")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }
        let version = try MetadataTestTokens.mintedVersion(at: url)
        _ = try TagLibMetadataManager.applyMP4MetadataEditorPatch(
            [.itunesAlbumID: .integer(42)], to: url, expectedVersion: version
        )
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)
        store.upsertField(key: "ITUNESALBUMID", values: ["43"])
        store.upsertField(key: "X-EDITOR-MP4", values: ["Local text"])

        let external = url.deletingLastPathComponent().appendingPathComponent("external.m4a")
        try FileManager.default.copyItem(at: url, to: external)
        _ = try TagLibMetadataManager.applyMP4MetadataEditorPatch(
            [.itunesAlbumID: .integer(44)], to: external,
            expectedVersion: MetadataTestTokens.mintedVersion(at: external)
        )
        let bytes = try Data(contentsOf: external)
        let handle = try FileHandle(forUpdating: url)
        try handle.truncate(atOffset: 0)
        try handle.write(contentsOf: bytes)
        try handle.close()

        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [file])
        viewModel.mergeQuickImportFiles([file])
        for policy in [MetadataConflictPolicy.preferUserChanges, .preferDiskChanges] {
            viewModel.conflictPolicyDefaults.set(policy.rawValue, forKey: MetadataConflictPolicy.defaultsKey)
            let request = try XCTUnwrap(store.startApply())
            let outcome = await viewModel.applyRawMetadataApplyRequest(request)
            XCTAssertEqual(outcome.failedTargetIDs, [file.id])
            XCTAssertEqual(store.completeApply(outcome), .remainReady)
            XCTAssertEqual(try Data(contentsOf: url), bytes)
            XCTAssertEqual(store.draftPropertyMaps[file.id]?[MetadataEditorDraftKey.native("plID")], ["43"])
            XCTAssertEqual(store.draftPropertyMaps[file.id]?["X-EDITOR-MP4"], ["Local text"])
        }
        let saved = try TagLibMetadataManager.readSnapshot(from: url)
        XCTAssertEqual(saved.structured.mp4Atoms.first { $0.key == "plID" }?.value, "44")
        XCTAssertNil(try pipeline.rawMetadataValueMap(for: url)["X-EDITOR-MP4"])
    }

    @MainActor
    func testMP4EditorRoundTripsAllFifteenNativeAtomsIncludingBooleanAndMultiValue() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "m4a")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }
        let initialSnapshot = try TagLibMetadataManager.readSnapshot(from: url)

        let allFifteenSamples: [(atom: String, field: MetadataFieldKey, first: [String], second: [String])] = [
            ("plID", .itunesAlbumID, ["6829122413"], ["6829122415"]),
            ("atID", .itunesArtistID, ["479756766"], ["479756767"]),
            ("cnID", .itunesCatalogID, ["6829122414"], ["6829122416"]),
            ("geID", .itunesGenreID, ["14"], ["20"]),
            ("stik", .itunesMediaType, ["1"], ["2"]),
            ("purd", .itunesPurchaseDate, ["2024-06-01T16:30:00Z"], ["2025-01-02 03:04:05"]),
            ("apID", .itunesAccount, ["user@example.invalid"], ["other@example.invalid"]),
            ("cmID", .itunesComposerID, ["12345"], ["54321"]),
            ("sfID", .itunesCountryID, ["143441"], ["143444"]),
            ("hdvd", .itunesHDVideo, ["1"], ["0"]),
            ("sdes", .storeDescription, ["Store description one"], ["Store description two"]),
            ("rtng", .explicitContent, ["0"], ["2"]),
            ("©dir", .director, ["Director One"], ["Director Two", "Director Three"]),
            ("©pub", .publisher, ["Publisher One"], ["Publisher Two"]),
            ("©con", .conductor, ["Conductor One"], ["Conductor Two", "Conductor Three"]),
        ]
        XCTAssertEqual(Set(initialSnapshot.editableMP4Fields.map(\.atomKey)), Set(allFifteenSamples.map(\.atom)))

        for sample in allFifteenSamples {
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)
            let nativeKey = MetadataEditorDraftKey.native(sample.atom)
            let viewModel = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [file])
            viewModel.mergeQuickImportFiles([file])

            let canonicalKey = try XCTUnwrap(MetadataFieldRegistry.schema(for: sample.field)?.propertyMapKeys.first)
            let add = try XCTUnwrap(store.makeAddFieldContext())
            XCTAssertEqual(store.commitFieldEntry(add, typedKey: canonicalKey, values: sample.first), .applied, sample.atom)
            XCTAssertEqual(store.selectedFieldKey, nativeKey, sample.atom)
            let addReq = try XCTUnwrap(store.startApply(), sample.atom)
            let addOut = await viewModel.applyRawMetadataApplyRequest(addReq)
            XCTAssertTrue(addOut.didApplyAllChanges, "\(sample.atom) add failed")
            XCTAssertEqual(store.completeApply(addOut), .dismiss, sample.atom)

            let afterAdd = try await pipeline.loadAudioFile(at: url, id: file.id)
            let store2 = MetadataEditorStore(metadataPipeline: pipeline)
            store2.present(targetFiles: [afterAdd])
            try await waitUntilLoaded(store2)
            XCTAssertEqual(store2.draftPropertyMaps[afterAdd.id]?[nativeKey], sample.first, "\(sample.atom) readback")
            store2.selectedFieldKey = nativeKey
            let edit = try XCTUnwrap(store2.makeEditFieldContext(), sample.atom)
            XCTAssertEqual(store2.commitFieldEntry(edit, typedKey: "", values: sample.second), .applied, sample.atom)
            let editReq = try XCTUnwrap(store2.startApply(), sample.atom)
            let vm2 = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [afterAdd])
            vm2.mergeQuickImportFiles([afterAdd])
            let editOut = await vm2.applyRawMetadataApplyRequest(editReq)
            XCTAssertTrue(editOut.didApplyAllChanges, "\(sample.atom) replace failed")
            XCTAssertEqual(store2.completeApply(editOut), .dismiss, sample.atom)

            let afterEdit = try await pipeline.loadAudioFile(at: url, id: file.id)
            let store3 = MetadataEditorStore(metadataPipeline: pipeline)
            store3.present(targetFiles: [afterEdit])
            try await waitUntilLoaded(store3)
            XCTAssertEqual(store3.draftPropertyMaps[afterEdit.id]?[nativeKey], sample.second, "\(sample.atom) replace readback")
            store3.deleteField(named: nativeKey)
            let delReq = try XCTUnwrap(store3.startApply(), sample.atom)
            let vm3 = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [afterEdit])
            vm3.mergeQuickImportFiles([afterEdit])
            let delOut = await vm3.applyRawMetadataApplyRequest(delReq)
            XCTAssertTrue(delOut.didApplyAllChanges, "\(sample.atom) delete failed")
            XCTAssertEqual(store3.completeApply(delOut), .dismiss, sample.atom)
            let afterDel = try TagLibMetadataManager.readSnapshot(from: url)
            XCTAssertNil(afterDel.structured.mp4Atoms.first { $0.key == sample.atom }, "\(sample.atom) not removed")
        }

        // Boolean synonym input on hdvd ("true" / "false") and single-value rejection on ©pub.
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)
        let add = try XCTUnwrap(store.makeAddFieldContext())
        XCTAssertEqual(store.commitFieldEntry(add, typedKey: "LABEL", values: ["A", "B"]), .rejected(.invalidNativeValue(.publisher)))
        XCTAssertEqual(store.commitFieldEntry(add, typedKey: "ITUNESHDVIDEO", values: ["not-a-bool"]), .rejected(.invalidNativeValue(.itunesHDVideo)))
        XCTAssertEqual(store.commitFieldEntry(add, typedKey: "ITUNESHDVIDEO", values: ["true"]), .applied)
        let req = try XCTUnwrap(store.startApply())
        let vm = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [file])
        vm.mergeQuickImportFiles([file])
        let out = await vm.applyRawMetadataApplyRequest(req)
        XCTAssertTrue(out.didApplyAllChanges)
        let hdvdSnap = try TagLibMetadataManager.readSnapshot(from: url)
        XCTAssertEqual(hdvdSnap.structured.mp4Atoms.first { $0.key == "hdvd" }?.value, "1")
    }

    @MainActor
    func testMP4EditorCoEditsAndDeletesLegacyFreeformsAlongsideNativeAtoms() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "m4a")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }
        try seed(["ITUNESALBUMID": ["42"], "LABEL": ["Legacy Pub"]], at: url)
        _ = try TagLibMetadataManager.applyMP4MetadataEditorPatch(
            [.itunesAlbumID: .integer(100), .publisher: .text("Native Pub")],
            raw: RawMetadataPatch(),
            to: url,
            expectedVersion: try MetadataTestTokens.mintedVersion(at: url)
        )

        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)

        let nativeAlbumKey = MetadataEditorDraftKey.native("plID")
        let nativePubKey = MetadataEditorDraftKey.native("©pub")
        XCTAssertEqual(store.draftPropertyMaps[file.id]?[nativeAlbumKey], ["100"])
        XCTAssertEqual(store.draftPropertyMaps[file.id]?["ITUNESALBUMID"], ["42"])
        XCTAssertEqual(store.draftPropertyMaps[file.id]?[nativePubKey], ["Native Pub"])
        XCTAssertEqual(store.draftPropertyMaps[file.id]?["LABEL"], ["Legacy Pub"])

        store.selectedFieldKey = nativeAlbumKey
        let nativeEdit = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(store.commitFieldEntry(nativeEdit, typedKey: "", values: ["200"]), .applied)
        store.selectedFieldKey = "ITUNESALBUMID"
        let legacyEdit = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(store.commitFieldEntry(legacyEdit, typedKey: "", values: ["99"]), .applied)
        store.deleteField(named: "LABEL")

        let request = try XCTUnwrap(store.startApply())
        let vm = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [file])
        vm.mergeQuickImportFiles([file])
        let outcome = await vm.applyRawMetadataApplyRequest(request)
        XCTAssertTrue(outcome.didApplyAllChanges)
        XCTAssertEqual(store.completeApply(outcome), .dismiss)

        let saved = try TagLibMetadataManager.readSnapshot(from: url)
        XCTAssertEqual(saved.structured.mp4Atoms.first { $0.key == "plID" }?.value, "200")
        XCTAssertEqual(saved.structured.mp4Atoms.first { $0.key == "©pub" }?.value, "Native Pub")
        let rawMap = try pipeline.rawMetadataValueMap(for: url)
        XCTAssertEqual(rawMap["ITUNESALBUMID"], ["99"])
        XCTAssertNil(rawMap["LABEL"])
    }

    @MainActor
    func testMP4EditorMixedFormatSelectionRoutesNativeAndRawPerTargetAndRejectsInvalidAtomically() async throws {
        let m4aURL = try MetadataTestTokens.makeFixtureCopy(fileExtension: "m4a")
        let flacURL = try MetadataTestTokens.makeFixtureCopy(fileExtension: "flac")
        addTeardownBlock {
            MetadataTestTokens.removeFixtureCopy(at: m4aURL)
            MetadataTestTokens.removeFixtureCopy(at: flacURL)
        }
        let m4a = try await pipeline.loadAudioFile(at: m4aURL, id: UUID())
        let flac = try await pipeline.loadAudioFile(at: flacURL, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [m4a, flac])
        try await waitUntilLoaded(store)

        // Invalid native value must reject before mutating either target.
        let invalidAdd = try XCTUnwrap(store.makeAddFieldContext())
        XCTAssertEqual(
            store.commitFieldEntry(invalidAdd, typedKey: "ITUNESADVISORY", values: ["9"]),
            .rejected(.invalidNativeValue(.explicitContent))
        )
        XCTAssertFalse(store.hasUnsavedChanges)
        XCTAssertNil(store.draftPropertyMaps[flac.id]?["ITUNESADVISORY"])

        // Cross-format standard fields route to native/canonical keys on MP4 and PropertyMap keys on FLAC.
        for (key, value) in [("LABEL", "Shared Label"), ("CONDUCTOR", "Shared Conductor"), ("ITUNESADVISORY", "1"), ("YEAR", "2024")] {
            let add = try XCTUnwrap(store.makeAddFieldContext())
            XCTAssertEqual(store.commitFieldEntry(add, typedKey: key, values: [value]), .applied, key)
        }
        let pubNativeKey = MetadataEditorDraftKey.native("©pub")
        let conNativeKey = MetadataEditorDraftKey.native("©con")
        let rtngNativeKey = MetadataEditorDraftKey.native("rtng")
        XCTAssertEqual(store.draftPropertyMaps[m4a.id]?[pubNativeKey], ["Shared Label"])
        XCTAssertEqual(store.draftPropertyMaps[flac.id]?["LABEL"], ["Shared Label"])
        XCTAssertEqual(store.draftPropertyMaps[m4a.id]?[conNativeKey], ["Shared Conductor"])
        XCTAssertEqual(store.draftPropertyMaps[flac.id]?["CONDUCTOR"], ["Shared Conductor"])
        XCTAssertEqual(store.draftPropertyMaps[m4a.id]?[rtngNativeKey], ["1"])
        XCTAssertEqual(store.draftPropertyMaps[flac.id]?["ITUNESADVISORY"], ["1"])
        XCTAssertEqual(store.draftPropertyMaps[m4a.id]?[MetadataEditorDraftKey.MP4StorageKey.year.draftKey], ["2024"])
        XCTAssertEqual(store.draftPropertyMaps[flac.id]?["YEAR"], ["2024"])

        // Utilities preview excludes native MP4 keys while still covering raw text keys.
        let utilityPreview = try XCTUnwrap(store.makeTextUtilityPreview(
            pipeline: TextEditPipeline(steps: [.transformCase(.uppercase)]),
            fieldKeys: [pubNativeKey, "LABEL"]
        ))
        XCTAssertEqual(Set(utilityPreview.rows.map(\.fieldKey)), ["LABEL"])

        let request = try XCTUnwrap(store.startApply())
        let vm = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [m4a, flac])
        vm.mergeQuickImportFiles([m4a, flac])
        let outcome = await vm.applyRawMetadataApplyRequest(request)
        XCTAssertEqual(outcome.succeededTargetIDs, [m4a.id, flac.id])
        XCTAssertEqual(store.completeApply(outcome), .dismiss)

        let savedM4A = try await pipeline.loadAudioFile(at: m4aURL, id: m4a.id)
        let savedFLAC = try await pipeline.loadAudioFile(at: flacURL, id: flac.id)
        XCTAssertEqual(savedM4A.publisher, "Shared Label")
        XCTAssertEqual(savedFLAC.publisher, "Shared Label")
        XCTAssertEqual(savedM4A.contentAdvisory, .explicit)
        XCTAssertEqual(savedFLAC.contentAdvisory, .explicit)
        XCTAssertEqual(savedM4A.year, "2024")
        XCTAssertEqual(savedFLAC.year, "2024")

        // Editing and deleting an existing native MP4 row in a mixed selection only touches the MP4 file.
        let flacBytesBefore = try Data(contentsOf: flacURL)
        let store2 = MetadataEditorStore(metadataPipeline: pipeline)
        store2.present(targetFiles: [savedM4A, savedFLAC])
        try await waitUntilLoaded(store2)
        store2.selectedFieldKey = pubNativeKey
        let editPub = try XCTUnwrap(store2.makeEditFieldContext())
        XCTAssertEqual(editPub.values, ["Shared Label"])
        XCTAssertEqual(store2.commitFieldEntry(editPub, typedKey: "", values: ["MP4 Only Label"]), .applied)
        store2.deleteField(named: rtngNativeKey)
        let req2 = try XCTUnwrap(store2.startApply())
        XCTAssertEqual(req2.pendingTargets.map(\.id), [savedM4A.id])
        let vm2 = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [savedM4A, savedFLAC])
        vm2.mergeQuickImportFiles([savedM4A, savedFLAC])
        let out2 = await vm2.applyRawMetadataApplyRequest(req2)
        XCTAssertEqual(out2.succeededTargetIDs, [savedM4A.id])
        XCTAssertEqual(try Data(contentsOf: flacURL), flacBytesBefore)
        let reloadedM4A = try await pipeline.loadAudioFile(at: m4aURL, id: m4a.id)
        XCTAssertEqual(reloadedM4A.publisher, "MP4 Only Label")
        XCTAssertNil(reloadedM4A.contentAdvisory)
    }

    @MainActor
    func testMP4EditorCanonicalizesNonFifteenMP4SuggestionsAndRejectsPairedTotals() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "m4a")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)

        // Paired totals must be rejected in Add Field on MP4 with guidance to use TRACKNUMBER/DISCNUMBER.
        for (rawKey, expectedField) in [
            ("TRACKTOTAL", MetadataFieldKey.trackTotal),
            ("TOTALTRACKS", .trackTotal),
            ("DISCTOTAL", .discTotal),
            ("TOTALDISCS", .discTotal),
        ] {
            let add = try XCTUnwrap(store.makeAddFieldContext())
            XCTAssertEqual(
                store.commitFieldEntry(add, typedKey: rawKey, values: ["12"]),
                .rejected(.mp4PairedTotalRequiresCombinedNumber(expectedField)),
                rawKey
            )
        }
        XCTAssertFalse(store.hasUnsavedChanges)

        // Selecting Year suggestion on MP4 resolves to DATE, enabling the date picker.
        let yearAdd = try XCTUnwrap(store.makeAddFieldContext())
        let resolvedYearKey = yearAdd.resolvedWriteKey(input: "Year", selectedMappingKey: "YEAR")
        XCTAssertEqual(resolvedYearKey, "DATE")
        XCTAssertEqual(
            MetadataDatePickerEligibilityResolver.metadataEditorEligibility(rawKey: resolvedYearKey, targets: yearAdd.targets)?.fieldKey,
            .year
        )

        // All eight non-15 aliased suggestions route to canonical MP4 storage/PropertyMap keys and persist to native atoms.
        let aliasedCases: [(suggestionKey: String, expectedDraftKey: String, value: String, expectedAtom: String)] = [
            ("YEAR", MetadataEditorDraftKey.MP4StorageKey.year.draftKey, "2024", "©day"),
            ("CONTENTGROUP", MetadataEditorDraftKey.MP4StorageKey.contentGroup.draftKey, "Baroque", "©grp"),
            ("MOVEMENT", "MOVEMENTNAME", "Allegro", "©mvn"),
            ("ITUNESGAPLESS", "GAPLESSPLAYBACK", "1", "pgap"),
            ("ITUNESOWNER", "OWNER", "Owner Name", "ownr"),
            ("SHOWMOVEMENT", "SHOWWORKMOVEMENT", "1", "shwm"),
            ("TVSHOWSORT", "SHOWSORT", "Sorted Show", "sosn"),
            ("MEDIATYPE", "MEDIA", "CD", "----:com.apple.iTunes:MEDIA"),
        ]
        for item in aliasedCases {
            let add = try XCTUnwrap(store.makeAddFieldContext())
            XCTAssertEqual(store.commitFieldEntry(add, typedKey: item.suggestionKey, values: [item.value]), .applied, item.suggestionKey)
            XCTAssertEqual(store.draftPropertyMaps[file.id]?[item.expectedDraftKey], [item.value], item.suggestionKey)
            XCTAssertNil(store.draftPropertyMaps[file.id]?[item.suggestionKey], item.suggestionKey)
        }

        let request = try XCTUnwrap(store.startApply())
        let vm = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [file])
        vm.mergeQuickImportFiles([file])
        let outcome = await vm.applyRawMetadataApplyRequest(request)
        XCTAssertTrue(outcome.didApplyAllChanges, "HUD: \(String(describing: vm.saveIssueLogStore.entries.first))")
        XCTAssertEqual(store.completeApply(outcome), .dismiss)

        let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
        for item in aliasedCases {
            let atom = try XCTUnwrap(atoms.first { $0.key == item.expectedAtom }, "Missing \(item.expectedAtom)")
            XCTAssertTrue(atom.value == item.value || atom.values.contains(item.value), "\(item.expectedAtom) = \(atom)")
        }
    }

    @MainActor
    func testMP4AddFieldDistinguishesGroupingFromContentGroup() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "m4a")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }
        _ = try TagLibMetadataManager.applyMetadataPatch(
            .init(fields: [.contentGroup: .text("Original content group"), .grouping: .text("Original grouping")]),
            to: url
        )
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)

        let original = try Data(contentsOf: url)
        let addGrouping = try XCTUnwrap(store.makeAddFieldContext())
        let grouping = addGrouping.fieldKeyForSubmission(input: "Grouping", selectedMappingKey: "GROUPING")
        XCTAssertEqual(
            store.commitFieldEntry(addGrouping, typedKey: grouping, values: ["Must not replace content group"]),
            .rejected(.mp4GroupingRequiresInspector)
        )
        XCTAssertFalse(store.hasUnsavedChanges)
        XCTAssertEqual(try Data(contentsOf: url), original)

        let addContentGroup = try XCTUnwrap(store.makeAddFieldContext())
        let contentGroup = addContentGroup.fieldKeyForSubmission(input: "Content Group", selectedMappingKey: "CONTENTGROUP")
        XCTAssertEqual(store.commitFieldEntry(addContentGroup, typedKey: contentGroup, values: ["Updated content group"]), .applied)
        let request = try XCTUnwrap(store.startApply())
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [file])
        viewModel.mergeQuickImportFiles([file])
        let outcome = await viewModel.applyRawMetadataApplyRequest(request)
        XCTAssertEqual(outcome.succeededTargetIDs, [file.id])
        let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
        XCTAssertEqual(atoms.first { $0.key == "©grp" }?.value, "Updated content group")
        XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:GROUPING" }?.value, "Original grouping")
    }

    @MainActor
    func testMixedFormatRawRowEditsDoNotCreateMP4Aliases() async throws {
        let m4aURL = try MetadataTestTokens.makeFixtureCopy(fileExtension: "m4a")
        let flacURL = try MetadataTestTokens.makeFixtureCopy(fileExtension: "flac")
        addTeardownBlock {
            MetadataTestTokens.removeFixtureCopy(at: m4aURL)
            MetadataTestTokens.removeFixtureCopy(at: flacURL)
        }
        _ = try TagLibMetadataManager.applyMetadataPatch(.init(fields: [.publisher: .text("Native label")]), to: m4aURL)
        try seed(["LABEL": ["FLAC label"], "TRACKTOTAL": ["12"], "DATE": ["2008-03-04"], "TITLE": ["FLAC title"]], at: flacURL)
        let m4a = try await pipeline.loadAudioFile(at: m4aURL, id: UUID())
        let flac = try await pipeline.loadAudioFile(at: flacURL, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [m4a, flac])
        try await waitUntilLoaded(store)

        store.selectedFieldKey = "TITLE"
        XCTAssertEqual(try XCTUnwrap(store.makeEditFieldContext()).targets.map(\.id), [m4a.id, flac.id])

        for (key, before, after) in [
            ("LABEL", "FLAC label", "Updated FLAC label"),
            ("TRACKTOTAL", "12", "13"),
            ("DATE", "2008-03-04", "2018-03-04")
        ] {
            store.selectedFieldKey = key
            let edit = try XCTUnwrap(store.makeEditFieldContext(), key)
            XCTAssertEqual(edit.targets.map(\.id), [flac.id], key)
            XCTAssertEqual(edit.values, [before], key)
            XCTAssertEqual(store.commitFieldEntry(edit, typedKey: "", values: [after]), .applied, key)
        }

        let m4aBefore = try Data(contentsOf: m4aURL)
        let request = try XCTUnwrap(store.startApply())
        XCTAssertEqual(request.pendingTargets.map(\.id), [flac.id])
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [m4a, flac])
        viewModel.mergeQuickImportFiles([m4a, flac])
        let outcome = await viewModel.applyRawMetadataApplyRequest(request)
        XCTAssertEqual(outcome.succeededTargetIDs, [flac.id])
        XCTAssertTrue(outcome.failedTargetIDs.isEmpty)
        XCTAssertEqual(try Data(contentsOf: m4aURL), m4aBefore)
        let saved = try pipeline.rawMetadataValueMap(for: flacURL)
        XCTAssertEqual(saved["LABEL"], ["Updated FLAC label"])
        XCTAssertEqual(saved["TRACKTOTAL"], ["13"])
        XCTAssertEqual(saved["DATE"], ["2018-03-04"])
    }

    @MainActor
    func testMixedFormatRowsUseOneScopeForEditDeleteAndTextUtilities() async throws {
        let m4aURL = try makeDisposableFixture("m4a")
        let flacURL = try makeDisposableFixture("flac")
        try seed(["GROUPING": ["MP4 content group"], "DATE": ["2021"]], at: m4aURL)
        try seed(["GROUPING": ["FLAC grouping"], "DATE": ["2008-03-04"]], at: flacURL)

        let m4a = try await pipeline.loadAudioFile(at: m4aURL, id: UUID())
        let flac = try await pipeline.loadAudioFile(at: flacURL, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [flac, m4a])
        try await waitUntilLoaded(store)

        let mp4Date = MetadataEditorRow.ID(key: MetadataEditorDraftKey.MP4StorageKey.year.draftKey, format: "mp4")
        let flacDate = MetadataEditorRow.ID(key: "DATE", format: "flac")
        let mp4Group = MetadataEditorRow.ID(key: MetadataEditorDraftKey.MP4StorageKey.contentGroup.draftKey, format: "mp4")
        let flacGroup = MetadataEditorRow.ID(key: "GROUPING", format: "flac")
        let rows = Dictionary(uniqueKeysWithValues: store.rows.map { ($0.id, $0) })
        XCTAssertEqual(rows[mp4Date]?.displayName, "Year")
        XCTAssertEqual(rows[flacDate]?.displayName, "Date")
        XCTAssertEqual(rows[mp4Group]?.displayName, "Content Group")
        XCTAssertEqual(rows[flacGroup]?.displayName, "Grouping")

        store.selectedRowIDs = [mp4Date]
        let dateEdit = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(dateEdit.values, ["2021"])
        XCTAssertEqual(dateEdit.targets.map(\.id), [m4a.id])
        XCTAssertEqual(store.commitFieldEntry(dateEdit, typedKey: "", values: ["2042"]), .applied)

        let preview = try XCTUnwrap(store.makeTextUtilityPreview(
            pipeline: TextEditPipeline(steps: [.transformCase(.uppercase)]),
            rowIDs: [flacGroup]
        ))
        XCTAssertEqual(preview.changedRows.map(\.targetID), [flac.id])
        XCTAssertEqual(store.applyTextUtilityPreview(preview), .applied(changeCount: 1))
        store.selectedRowIDs = [flacDate]
        store.deleteSelectedField()

        try await save(store, files: [flac, m4a])
        let m4aTags = try pipeline.rawMetadataValueMap(for: m4aURL)
        let flacTags = try pipeline.rawMetadataValueMap(for: flacURL)
        XCTAssertEqual(m4aTags["DATE"], ["2042"])
        XCTAssertEqual(m4aTags["GROUPING"], ["MP4 content group"])
        XCTAssertNil(flacTags["DATE"])
        XCTAssertEqual(flacTags["GROUPING"], ["FLAC GROUPING"])
    }

    @MainActor
    func testMixedFormatBatchFillSharesVerifiedTextAndKeepsAlternateKeysLocal() async throws {
        let m4aURL = try makeDisposableFixture("m4a")
        let firstFLACURL = try makeDisposableFixture("flac")
        let secondFLACURL = try makeDisposableFixture("flac")
        let mp3URL = try makeDisposableFixture("mp3")
        let originalID = "01234567-89ab-cdef-0123-456789abcdef"
        let newID = "76543210-ba98-fedc-3210-fedcba987654"
        try seed(["MUSICBRAINZ_TRACKID": [originalID]], at: m4aURL)
        let sharedValues = [
            "ALBUM": "Shared record", "ALBUMARTIST": "Shared album artist", "ALBUMARTISTSORT": "Album artist, Shared",
            "ALBUMSORT": "Record, Shared", "ARTIST": "Shared artist", "ARTISTSORT": "Artist, Shared",
            "COMMENT": "Shared comment", "COMPOSER": "Shared composer", "COMPOSERSORT": "Composer, Shared",
            "COPYRIGHT": "Shared copyright", "GENRE": "Rock", "ISRC": "USABC2400001", "LYRICS": "Shared lyrics",
            "MEDIA": "Vinyl", "TITLE": "Shared title", "TITLESORT": "Title, Shared"
        ]
        var initialFLAC = sharedValues.mapValues { ["Original \($0)"] }
        initialFLAC["MUSICBRAINZ TRACK ID"] = [originalID]
        initialFLAC["RATE"] = ["0.25"]
        try seed(initialFLAC, at: firstFLACURL)
        for url in [m4aURL, secondFLACURL, mp3URL] {
            _ = try TagLibMetadataManager.applyRawMetadataPatch(.init(removingKeys: Set(sharedValues.keys)), to: url)
        }

        let m4a = try await pipeline.loadAudioFile(at: m4aURL, id: UUID())
        let firstFLAC = try await pipeline.loadAudioFile(at: firstFLACURL, id: UUID())
        let secondFLAC = try await pipeline.loadAudioFile(at: secondFLACURL, id: UUID())
        let mp3 = try await pipeline.loadAudioFile(at: mp3URL, id: UUID())
        let files = [m4a, firstFLAC, secondFLAC, mp3]
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: files)
        try await waitUntilLoaded(store)

        let sharedEdits = sharedValues.map { ($0.key, $0.value, files.map(\.id)) }
        for (key, value, expectedTargets) in sharedEdits + [
            ("MUSICBRAINZ TRACK ID", newID, [firstFLAC.id, secondFLAC.id]),
            ("RATE", "0.75", [firstFLAC.id, secondFLAC.id])
        ] {
            store.selectedFieldKey = key
            let edit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(edit.targets.map(\.id), expectedTargets, key)
            XCTAssertTrue(edit.isMixed, key)
            XCTAssertEqual(store.commitFieldEntry(edit, typedKey: "", values: [value]), .applied, key)
        }

        try await save(store, files: files)
        for file in files {
            let values = try pipeline.rawMetadataValueMap(for: file.url)
            for (key, value) in sharedValues {
                XCTAssertEqual(values[key], [value], "\(file.url.pathExtension): \(key)")
            }
        }
        let atoms = try TagLibMetadataManager.readSnapshot(from: m4aURL).structured.mp4Atoms
        XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:MusicBrainz Track Id" }?.value, originalID)
        XCTAssertFalse(atoms.contains { ["----:com.apple.iTunes:MUSICBRAINZ TRACK ID", "----:com.apple.iTunes:RATE"].contains($0.key) })
    }

    @MainActor
    func testMixedFormatNumberEditsPreserveNativeTotalsAndValidateBeforeStaging() async throws {
        let firstURL = try makeDisposableFixture("m4a")
        let secondURL = try makeDisposableFixture("m4a")
        let flacURL = try makeDisposableFixture("flac")
        try seed(["TRACKNUMBER": ["7/12"], "DISCNUMBER": ["1/3"], "BPM": ["125"]], at: firstURL)
        try seed(["TRACKNUMBER": ["7/17"], "DISCNUMBER": ["1/4"]], at: secondURL)
        try seed(["TRACKNUMBER": ["7"], "TRACKTOTAL": ["20"], "BPM": ["123.5"]], at: flacURL)

        let first = try await pipeline.loadAudioFile(at: firstURL, id: UUID())
        let second = try await pipeline.loadAudioFile(at: secondURL, id: UUID())
        let flac = try await pipeline.loadAudioFile(at: flacURL, id: UUID())
        let files = [first, second, flac]
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: files)
        try await waitUntilLoaded(store)

        store.selectedRowIDs = [.init(key: "BPM", format: "mp4")]
        let mp4BPM = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(
            store.commitFieldEntry(mp4BPM, typedKey: "", values: ["126.5"]),
            .rejected(.invalidMP4RawValue(.integer(maximum: Int(Int16.max))))
        )
        XCTAssertFalse(store.hasUnsavedChanges)

        for (key, format, value, expectedTargets) in [
            ("TRACKNUMBER", "mp4", "8", [first.id, second.id]),
            ("DISCNUMBER", "mp4", "2/0", [first.id, second.id]),
            ("BPM", "flac", "126.5", [flac.id])
        ] {
            store.selectedRowIDs = [.init(key: key, format: format)]
            let edit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(edit.targets.map(\.id), expectedTargets, key)
            XCTAssertEqual(store.commitFieldEntry(edit, typedKey: "", values: [value]), .applied, key)
        }

        try await save(store, files: files)
        for (url, track) in [(firstURL, "8/12"), (secondURL, "8/17")] {
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "trkn" }?.value, track)
            XCTAssertEqual(atoms.first { $0.key == "disk" }?.value, "2/0")
        }
        let flacTags = try pipeline.rawMetadataValueMap(for: flacURL)
        XCTAssertEqual(flacTags["BPM"], ["126.5"])
        XCTAssertEqual(flacTags["TRACKNUMBER"], ["7"])
        XCTAssertEqual(flacTags["TRACKTOTAL"], ["20"])
        XCTAssertEqual(try pipeline.rawMetadataValueMap(for: firstURL)["BPM"], ["125"])

        let refreshed = try await pipeline.loadAudioFile(at: firstURL, id: first.id)
        let nextStore = MetadataEditorStore(metadataPipeline: pipeline)
        nextStore.present(targetFiles: [refreshed])
        try await waitUntilLoaded(nextStore)
        nextStore.selectedRowIDs = [.init(key: "TRACKNUMBER", format: "mp4")]
        let totalOnly = try XCTUnwrap(nextStore.makeEditFieldContext())
        XCTAssertEqual(nextStore.commitFieldEntry(totalOnly, typedKey: "", values: ["/14"]), .applied)
        try await save(nextStore, files: [refreshed])
        let atoms = try TagLibMetadataManager.readSnapshot(from: firstURL).structured.mp4Atoms
        XCTAssertEqual(atoms.first { $0.key == "trkn" }?.value, "0/14")
    }

    @MainActor
    func testMP4PairsWithLegacyNumberingUseInspectorCleanup() async throws {
        let url = try makeDisposableFixture("m4a")
        try seed(["TRACKNUMBER": ["7/12"], "DISCNUMBER": ["1/3"]], at: url)
        try TagLibMetadataManager.writeStructuredMetadataWithVerification(.init(mp4Atoms: [
            .init(key: "----:com.apple.iTunes:TRACKTOTAL", type: "stringList", value: "12", values: ["12"]),
            .init(key: "----:com.apple.iTunes:DISCTOTAL", type: "stringList", value: "3", values: ["3"])
        ]), to: url)

        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)

        for (key, field) in [("TRACKTOTAL", MetadataFieldKey.trackTotal), ("DISCTOTAL", .discTotal)] {
            let rowID = MetadataEditorRow.ID(key: key, format: "mp4")
            store.selectedRowIDs = [rowID]
            let edit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(edit.targets.map(\.id), [file.id])
            XCTAssertEqual(
                store.commitFieldEntry(edit, typedKey: "", values: ["16"]),
                .rejected(.mp4PairedTotalRequiresCombinedNumber(field))
            )
            let preview = try XCTUnwrap(store.makeTextUtilityPreview(
                pipeline: TextEditPipeline(steps: [.transformCase(.uppercase)]), rowIDs: [rowID]
            ))
            XCTAssertTrue(preview.rows.isEmpty)
        }

        for (key, value) in [("TRACKNUMBER", "8"), ("DISCNUMBER", "2/0")] {
            store.selectedRowIDs = [.init(key: key, format: "mp4")]
            let edit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertTrue(edit.requiresInspectorForPair)
            XCTAssertEqual(
                store.commitFieldEntry(edit, typedKey: "", values: [value]),
                .rejected(.mp4LegacyNumberingRequiresInspector)
            )
            store.deleteSelectedField()
        }
        XCTAssertFalse(store.hasUnsavedChanges)

        var inspector = SingleFileEditModel(from: file)
        inspector.setTrackNumberFieldText("8")
        inspector.setDiscTotalFieldText("")
        _ = try pipeline.writeMetadata(
            MetadataEditPayload(inspector, comparedTo: file), to: url, expectedVersion: file.metadataFileVersion
        )
        let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
        XCTAssertEqual(atoms.first { $0.key == "trkn" }?.value, "8/12")
        XCTAssertEqual(atoms.first { $0.key == "disk" }?.value, "1/0")
        XCTAssertFalse(atoms.contains { ["----:com.apple.iTunes:TRACKTOTAL", "----:com.apple.iTunes:DISCTOTAL"].contains($0.key) })
    }

    @MainActor
    func testRetainedMP4DraftHandlesReloadSuccessAndReloadFailureWithoutLeakingSentinelKeys() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "m4a")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }
        _ = try TagLibMetadataManager.applyMP4MetadataEditorPatch(
            [.itunesAlbumID: .integer(100)],
            raw: RawMetadataPatch(),
            to: url,
            expectedVersion: try MetadataTestTokens.mintedVersion(at: url)
        )

        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)
        store.windowDidAppear()

        let albumKey = MetadataEditorDraftKey.native("plID")
        store.selectedFieldKey = albumKey
        let edit1 = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(store.commitFieldEntry(edit1, typedKey: "", values: ["200"]), .applied)
        let firstRequest = try XCTUnwrap(store.startApply())

        // Stage a newer native edit while Apply 1 is in flight.
        store.upsertField(key: "LABEL", values: ["Second Apply Pub"])

        let vm = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [file])
        vm.mergeQuickImportFiles([file])
        let firstOutcome = await vm.applyRawMetadataApplyRequest(firstRequest)
        XCTAssertTrue(firstOutcome.didApplyAllChanges)
        XCTAssertNotNil(firstOutcome.refreshedTargetsByID[file.id])
        XCTAssertEqual(store.completeApply(firstOutcome), .remainReady)

        // Follow-up Apply 2 succeeds cleanly with the rebased MP4 revision.
        let secondRequest = try XCTUnwrap(store.startApply())
        let secondOutcome = await vm.applyRawMetadataApplyRequest(secondRequest)
        XCTAssertTrue(secondOutcome.didApplyAllChanges)
        XCTAssertEqual(store.completeApply(secondOutcome), .dismiss)
        let saved = try TagLibMetadataManager.readSnapshot(from: url)
        XCTAssertEqual(saved.structured.mp4Atoms.first { $0.key == "plID" }?.value, "200")
        XCTAssertEqual(saved.structured.mp4Atoms.first { $0.key == "©pub" }?.value, "Second Apply Pub")

        // Reload-failure path: retained target loses write authority, but rows must keep
        // native display names and draft values without leaking NUL-prefixed sentinel keys.
        let reloaded = try await pipeline.loadAudioFile(at: url, id: file.id)
        let store2 = MetadataEditorStore(metadataPipeline: pipeline)
        store2.present(targetFiles: [reloaded])
        try await waitUntilLoaded(store2)
        store2.windowDidAppear()
        store2.upsertField(key: "TITLE", values: ["Apply One Title"])
        let reqWithFailedReload = try XCTUnwrap(store2.startApply())
        store2.upsertField(key: "ITUNESALBUMID", values: ["300"])

        let unrefreshedOutcome = MetadataEditorApplyOutcome(
            presentationID: reqWithFailedReload.presentationID,
            applyID: reqWithFailedReload.applyID,
            succeededTargetIDs: [reloaded.id],
            failedTargetIDs: [],
            didApplyAllChanges: true,
            refreshedTargetsByID: [:]
        )
        XCTAssertEqual(store2.completeApply(unrefreshedOutcome), .remainReady)

        let retained = try XCTUnwrap(store2.targets.first)
        XCTAssertTrue(retained.requiresMetadataRefresh)
        XCTAssertNil(retained.reviewedTarget)
        XCTAssertNil(retained.metadataConflictBaseline)

        let rows = MetadataEditorDraftRows.makeRows(targets: store2.targets, draftPropertyMaps: store2.draftPropertyMaps)
        let albumRow = try XCTUnwrap(rows.first { $0.key == albumKey })
        XCTAssertEqual(albumRow.displayName, "iTunes Album ID")
        XCTAssertEqual(albumRow.value, "300")
        XCTAssertFalse(albumRow.displayName.contains("\0"))
        XCTAssertEqual(albumRow.storageKey, "plID")
        store2.selectedFieldKey = albumKey
        XCTAssertNotNil(store2.makeEditFieldContext())

        // Follow-up Apply must still fail closed.
        let blockedRequest = try XCTUnwrap(store2.startApply())
        let vm2 = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [reloaded])
        vm2.mergeQuickImportFiles([reloaded])
        let blockedOutcome = await vm2.applyRawMetadataApplyRequest(blockedRequest)
        XCTAssertEqual(blockedOutcome.failedTargetIDs, [reloaded.id])
    }

    @MainActor
    func testNoOpMultilineConfirmationLeavesBytesAndRevisionUnchanged() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "flac")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }

        try seed(["LYRICS": ["line one\nline two"]], at: url)
        let seededMap = try pipeline.rawMetadataValueMap(for: url)
        let seededLyrics = try XCTUnwrap(seededMap["LYRICS"])

        let file = try await MetadataTestTokens.makeVerifiedAudioFile(at: url)
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)
        XCTAssertTrue(store.isEditable)

        store.selectedFieldKey = "LYRICS"
        let context = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertFalse(context.isMixed)
        XCTAssertEqual(context.values, seededLyrics)

        let beforeBytes = try Data(contentsOf: url)
        let beforeVersion = try pipeline.metadataFileVersion(at: url)
        let revisionBefore = try TagLibMetadataManager.fileVersion(at: url)

        XCTAssertEqual(
            store.commitFieldEntry(context, typedKey: "", values: context.values),
            .noChange,
            "Opening and confirming an unchanged multiline value must not create a draft change"
        )
        XCTAssertFalse(store.hasUnsavedChanges)
        XCTAssertNil(store.startApply(), "No unchanged draft may be admitted as an apply request")
        XCTAssertEqual(try Data(contentsOf: url), beforeBytes, "No-op confirmation must not touch the file")
        XCTAssertEqual(try pipeline.metadataFileVersion(at: url), beforeVersion)
        XCTAssertEqual(try TagLibMetadataManager.fileVersion(at: url), revisionBefore)
    }

    @MainActor
    func testUnrelatedEditPreservesMultilineElementAndIndependentExternalKey() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "flac")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }

        try seed(
            [
                "LYRICS": ["line one\nline two"],
                "X-E2-UNRELATED": ["A; B", "Second", "Second"]
            ],
            at: url
        )
        let seededMap = try pipeline.rawMetadataValueMap(for: url)
        let seededLyrics = try XCTUnwrap(seededMap["LYRICS"])

        let file = try await MetadataTestTokens.makeVerifiedAudioFile(at: url)
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)

        store.upsertField(key: "TITLE", values: ["Edited title"])
        let request = try XCTUnwrap(store.startApply())

        // Perform a genuine post-capture in-place external write on an independent
        // key between review capture and Apply (preserving entry identity) so the
        // test proves the writer merges external changes rather than overwriting
        // from a stale whole map.
        try writeExternalChangeInPlace(
            ["X-E2-POST-CAPTURE": ["External After Capture"]],
            at: url
        )

        let mediaPipeline = TagLibAudioMetadataPipeline()
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: mediaPipeline, writableFixtures: [file])
        viewModel.mergeQuickImportFiles([file])
        let outcome = await viewModel.applyRawMetadataApplyRequest(request)
        XCTAssertTrue(outcome.failedTargetIDs.isEmpty, "Unexpected raw apply failure")
        XCTAssertTrue(outcome.didApplyAllChanges)
        XCTAssertEqual(store.completeApply(outcome), .dismiss)

        let saved = try mediaPipeline.rawMetadataValueMap(for: url)
        XCTAssertEqual(saved["TITLE"], ["Edited title"])
        XCTAssertEqual(
            saved["LYRICS"],
            seededLyrics,
            "One value containing an LF must survive as one value"
        )
        XCTAssertEqual(
            saved["X-E2-UNRELATED"],
            ["A; B", "Second", "Second"],
            "Independent external keys and duplicate values must survive"
        )
        XCTAssertEqual(
            saved["X-E2-POST-CAPTURE"],
            ["External After Capture"],
            "An independent external key written after capture must survive Apply"
        )
    }

    @MainActor
    func testExplicitMultilineElementEditRoundTripsOrFailsAtomically() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "flac")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }

        try seed(["LYRICS": ["old line one\nold line two"]], at: url)
        let seededMap = try pipeline.rawMetadataValueMap(for: url)
        XCTAssertNotNil(seededMap["LYRICS"])

        let file = try await MetadataTestTokens.makeVerifiedAudioFile(at: url)
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)

        let editedValue = "new line one\nnew line two\nnew line three"
        store.upsertField(key: "LYRICS", values: [editedValue])
        let request = try XCTUnwrap(store.startApply())
        let beforeBytes = try Data(contentsOf: url)

        let mediaPipeline = TagLibAudioMetadataPipeline()
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: mediaPipeline, writableFixtures: [file])
        viewModel.mergeQuickImportFiles([file])
        let outcome = await viewModel.applyRawMetadataApplyRequest(request)

        XCTAssertTrue(
            outcome.didApplyAllChanges,
            "FLAC supports multiline LYRICS writes; permissive fallback must not hide a persistence regression"
        )
        XCTAssertEqual(store.completeApply(outcome), .dismiss)
        let saved = try mediaPipeline.rawMetadataValueMap(for: url)
        XCTAssertEqual(
            saved["LYRICS"],
            [editedValue],
            "An explicitly edited multiline element must round-trip on the writable FLAC fixture"
        )
        XCTAssertNotEqual(try Data(contentsOf: url), beforeBytes)
    }

    @MainActor
    func testDuplicateAndBlankArrayEditRoundTripsOrFailsAtomically() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "flac")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }

        try seed(["X-E2-ARRAY": ["A", "A"]], at: url)
        let seededMap = try pipeline.rawMetadataValueMap(for: url)
        XCTAssertEqual(seededMap["X-E2-ARRAY"], ["A", "A"], "Duplicate raw values must read back exactly")

        let file = try await MetadataTestTokens.makeVerifiedAudioFile(at: url)
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)

        let editedValues = ["A", "A", ""]
        store.setFieldValues(editedValues, forKey: "X-E2-ARRAY")
        let request = try XCTUnwrap(store.startApply())
        let beforeBytes = try Data(contentsOf: url)

        let mediaPipeline = CountingRawPatchPipeline()
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: mediaPipeline, writableFixtures: [file])
        viewModel.mergeQuickImportFiles([file])
        let outcome = await viewModel.applyRawMetadataApplyRequest(request)

        XCTAssertEqual(
            mediaPipeline.rawWriteCallCount,
            1,
            "Apply must reach the package raw writer rather than failing early on permission or admission"
        )

        if outcome.didApplyAllChanges {
            XCTAssertEqual(store.completeApply(outcome), .dismiss)
            let saved = try mediaPipeline.rawMetadataValueMap(for: url)
            XCTAssertEqual(
                saved["X-E2-ARRAY"],
                editedValues,
                "Duplicate and explicit blank elements must round-trip exactly where the container accepts them"
            )
        } else {
            XCTAssertEqual(outcome.failedTargetIDs, [file.id])
            let writeError = try XCTUnwrap(
                mediaPipeline.lastRawWriteError,
                "A rejected blank-element write must originate from the package writer"
            )
            XCTAssertFalse(
                writeError is CocoaError,
                "A filesystem or permission error must not pass as an expected container rejection: \(writeError)"
            )
            if case .fileChanged = writeError as? TagLibManagerError {
                XCTFail("A revision mismatch must not pass as a blank-element container rejection")
            }
            let issue = try XCTUnwrap(
                viewModel.saveIssueLogStore.entries.first?.issues.first,
                "A rejected write must record a save issue"
            )
            XCTAssertEqual(issue.fileName, request.pendingTargets.first?.fileName)
            XCTAssertFalse(issue.messages.isEmpty)
            XCTAssertEqual(
                try Data(contentsOf: url),
                beforeBytes,
                "A container that rejects a blank array element must fail atomically"
            )
        }
    }

    @MainActor
    func testRetainedRawDraftEditedDuringApplyCanBeSavedAgainOnRealFLAC() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "flac")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }

        try seed(
            [
                "TITLE": ["Initial Title"],
                "ARTIST": ["Initial Artist"]
            ],
            at: url
        )

        let file = try await MetadataTestTokens.makeVerifiedAudioFile(at: url)
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)
        store.windowDidAppear()

        // First edit captured into Apply 1.
        store.upsertField(key: "TITLE", values: ["First Apply Title"])
        let firstRequest = try XCTUnwrap(store.startApply())

        // Newer edit staged while Apply 1 is in flight (retained-draft path).
        store.upsertField(key: "COMMENT", values: ["Second Apply Comment"])

        let mediaPipeline = TagLibAudioMetadataPipeline()
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: mediaPipeline, writableFixtures: [file])
        viewModel.mergeQuickImportFiles([file])

        let firstOutcome = await viewModel.applyRawMetadataApplyRequest(firstRequest)
        XCTAssertTrue(firstOutcome.didApplyAllChanges)
        XCTAssertNotNil(firstOutcome.refreshedTargetsByID[file.id])
        XCTAssertEqual(store.completeApply(firstOutcome), .remainReady)

        let retainedTarget = try XCTUnwrap(store.targets.first)
        XCTAssertEqual(retainedTarget.id, file.id)
        XCTAssertFalse(retainedTarget.requiresMetadataRefresh)
        XCTAssertNotEqual(
            retainedTarget.expectedMetadataVersion,
            file.metadataFileVersion,
            "Retained target must refresh its expected metadata version to the post-write observation"
        )
        XCTAssertEqual(
            store.originalPropertyMaps[file.id],
            retainedTarget.metadataConflictBaseline?.values,
            "Retained original map must match the refreshed target conflict baseline"
        )
        XCTAssertEqual(store.draftPropertyMaps[file.id]?["COMMENT"], ["Second Apply Comment"])

        // Follow-up Apply 2 must succeed cleanly and persist only the new COMMENT delta.
        let secondRequest = try XCTUnwrap(store.startApply())
        XCTAssertEqual(secondRequest.pendingChanges.map(\.key), ["COMMENT"])
        let secondOutcome = await viewModel.applyRawMetadataApplyRequest(secondRequest)
        XCTAssertTrue(
            secondOutcome.failedTargetIDs.isEmpty,
            "Second Apply on a retained draft must not fail baseline/revision verification"
        )
        XCTAssertTrue(secondOutcome.didApplyAllChanges)
        XCTAssertEqual(store.completeApply(secondOutcome), .dismiss)

        let persisted = try mediaPipeline.rawMetadataValueMap(for: url)
        XCTAssertEqual(persisted["TITLE"], ["First Apply Title"])
        XCTAssertEqual(persisted["COMMENT"], ["Second Apply Comment"])
        XCTAssertEqual(persisted["ARTIST"], ["Initial Artist"])
    }

    @MainActor
    func testRetainedRawDraftWithoutPostWriteReloadFailsClosedOnSecondApply() async throws {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: "flac")
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }

        let file = try await MetadataTestTokens.makeVerifiedAudioFile(at: url)
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)
        store.windowDidAppear()

        store.upsertField(key: "TITLE", values: ["First Apply Title"])
        let firstRequest = try XCTUnwrap(store.startApply())
        store.upsertField(key: "COMMENT", values: ["Second Apply Comment"])

        // Simulate a write whose post-write reload failed (no refreshed target returned).
        let unrefreshedOutcome = MetadataEditorApplyOutcome(
            presentationID: firstRequest.presentationID,
            applyID: firstRequest.applyID,
            succeededTargetIDs: [file.id],
            failedTargetIDs: [],
            didApplyAllChanges: true,
            refreshedTargetsByID: [:]
        )
        XCTAssertEqual(store.completeApply(unrefreshedOutcome), .remainReady)
        let retainedTarget = try XCTUnwrap(store.targets.first)
        XCTAssertTrue(retainedTarget.requiresMetadataRefresh)
        XCTAssertNil(retainedTarget.reviewedTarget)

        let secondRequest = try XCTUnwrap(store.startApply())
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [file])
        viewModel.mergeQuickImportFiles([file])
        let secondOutcome = await viewModel.applyRawMetadataApplyRequest(secondRequest)
        XCTAssertEqual(secondOutcome.failedTargetIDs, [file.id])
        XCTAssertFalse(secondOutcome.didApplyAllChanges)
    }

    @MainActor
    func testMP4GroupingOnlyPreservesGroupingAcrossContentGroupAddEditDeleteAndUtilities() async throws {
        let url = try makeDisposableFixture("m4a")
        _ = try TagLibMetadataManager.applyMetadataPatch(
            .init(fields: [.grouping: .text("Only inspector grouping"), .contentGroup: .remove]),
            to: url
        )

        let groupingKey = MetadataEditorDraftKey.MP4StorageKey.canonicalGrouping.draftKey
        let contentGroupKey = MetadataEditorDraftKey.MP4StorageKey.contentGroup.draftKey
        let groupingRowID = MetadataEditorRow.ID(key: groupingKey, format: "mp4")
        let contentGroupRowID = MetadataEditorRow.ID(key: contentGroupKey, format: "mp4")

        // 1. Open Grouping-only M4A: row must be labeled Grouping (not Content Group), and editing/transforming affects only F(GROUPING).
        do {
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let rowsByID = Dictionary(uniqueKeysWithValues: store.rows.map { ($0.id, $0) })
            XCTAssertNil(rowsByID[contentGroupRowID])
            let groupingRow = try XCTUnwrap(rowsByID[groupingRowID])
            XCTAssertEqual(groupingRow.displayName, "Grouping")
            XCTAssertEqual(groupingRow.storageKey, "----:com.apple.iTunes:GROUPING")
            XCTAssertEqual(groupingRow.value, "Only inspector grouping")
            XCTAssertTrue(groupingRow.supportsTextUtilities)

            store.selectedRowIDs = [groupingRowID]
            let edit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(edit.values, ["Only inspector grouping"])
            XCTAssertEqual(store.commitFieldEntry(edit, typedKey: "", values: ["edited inspector grouping"]), .applied)
            let preview = try XCTUnwrap(store.makeTextUtilityPreview(
                pipeline: TextEditPipeline(steps: [.transformCase(.uppercase)]),
                rowIDs: [groupingRowID]
            ))
            XCTAssertEqual(preview.rows.map(\.displayFieldKey), ["----:com.apple.iTunes:GROUPING"])
            XCTAssertEqual(store.applyTextUtilityPreview(preview), .applied(changeCount: 1))

            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertNil(atoms.first { $0.key == "©grp" })
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:GROUPING" }?.value, "EDITED INSPECTOR GROUPING")
        }

        // 2. Add Field -> Content Group on Grouping-only M4A writes ©grp and preserves F(GROUPING).
        do {
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let add = try XCTUnwrap(store.makeAddFieldContext())
            let key = add.fieldKeyForSubmission(input: "Content Group", selectedMappingKey: "CONTENTGROUP")
            XCTAssertEqual(store.commitFieldEntry(add, typedKey: key, values: ["New Content Group"]), .applied)
            XCTAssertEqual(store.draftPropertyMaps[file.id]?[contentGroupKey], ["New Content Group"])
            XCTAssertEqual(store.draftPropertyMaps[file.id]?[groupingKey], ["EDITED INSPECTOR GROUPING"])

            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©grp" }?.value, "New Content Group")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:GROUPING" }?.value, "EDITED INSPECTOR GROUPING")
        }

        // 3. Edit and Text Utility on Content Group affect only ©grp and preserve F(GROUPING).
        do {
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let rowsByID = Dictionary(uniqueKeysWithValues: store.rows.map { ($0.id, $0) })
            XCTAssertEqual(rowsByID[contentGroupRowID]?.displayName, "Content Group")
            XCTAssertEqual(rowsByID[groupingRowID]?.displayName, "Grouping")

            store.selectedRowIDs = [contentGroupRowID]
            let edit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(store.commitFieldEntry(edit, typedKey: "", values: ["updated content group"]), .applied)
            let preview = try XCTUnwrap(store.makeTextUtilityPreview(
                pipeline: TextEditPipeline(steps: [.transformCase(.uppercase)]),
                rowIDs: [contentGroupRowID]
            ))
            XCTAssertEqual(preview.rows.map(\.displayFieldKey), ["©grp"])
            XCTAssertEqual(store.applyTextUtilityPreview(preview), .applied(changeCount: 1))

            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©grp" }?.value, "UPDATED CONTENT GROUP")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:GROUPING" }?.value, "EDITED INSPECTOR GROUPING")
        }

        // 4. Delete Content Group removes only ©grp and preserves F(GROUPING).
        do {
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            store.selectedRowIDs = [contentGroupRowID]
            store.deleteSelectedField()
            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertNil(atoms.first { $0.key == "©grp" })
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:GROUPING" }?.value, "EDITED INSPECTOR GROUPING")
        }

        // 5. Deleting Grouping when both exist removes only F(GROUPING) and preserves ©grp.
        _ = try TagLibMetadataManager.applyMetadataPatch(.init(fields: [.contentGroup: .text("Keep CG")]), to: url)
        do {
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            store.selectedRowIDs = [groupingRowID]
            store.deleteSelectedField()
            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©grp" }?.value, "Keep CG")
            XCTAssertNil(atoms.first { $0.key == "----:com.apple.iTunes:GROUPING" })
        }
    }

    @MainActor
    func testMP4YearAndStandaloneDateStorageIdentityAcrossAllFourStatesAndBatchEdit() async throws {
        let yearKey = MetadataEditorDraftKey.MP4StorageKey.year.draftKey
        let dateKey = MetadataEditorDraftKey.MP4StorageKey.canonicalStandaloneDate.draftKey
        let yearRowID = MetadataEditorRow.ID(key: yearKey, format: "mp4")
        let dateRowID = MetadataEditorRow.ID(key: dateKey, format: "mp4")

        // State 1: Standalone Date alone (no ©day)
        let dateOnlyURL = try makeDisposableFixture("m4a")
        _ = try TagLibMetadataManager.applyMetadataPatch(
            .init(fields: [.year: .remove, .standaloneDate: .text("2008-03-04")]),
            to: dateOnlyURL
        )
        do {
            let file = try await pipeline.loadAudioFile(at: dateOnlyURL, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let rowsByID = Dictionary(uniqueKeysWithValues: store.rows.map { ($0.id, $0) })
            XCTAssertNil(rowsByID[yearRowID])
            let dateRow = try XCTUnwrap(rowsByID[dateRowID])
            XCTAssertEqual(dateRow.displayName, "Date")
            XCTAssertEqual(dateRow.value, "2008-03-04")
            XCTAssertEqual(
                MetadataDatePickerEligibilityResolver.metadataEditorEligibility(rawKey: dateKey, targets: store.targets)?.fieldKey,
                .standaloneDate
            )

            // Add Field -> Year writes ©day and preserves standalone Date.
            let add = try XCTUnwrap(store.makeAddFieldContext())
            let key = add.fieldKeyForSubmission(input: "Year", selectedMappingKey: "YEAR")
            XCTAssertEqual(store.commitFieldEntry(add, typedKey: key, values: ["2042"]), .applied)
            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: dateOnlyURL).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©day" }?.value, "2042")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:DATE" }?.value, "2008-03-04")
        }

        // State 2: Both Year and Standalone Date (dateOnlyURL now has both)
        do {
            let file = try await pipeline.loadAudioFile(at: dateOnlyURL, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let rowsByID = Dictionary(uniqueKeysWithValues: store.rows.map { ($0.id, $0) })
            XCTAssertEqual(rowsByID[yearRowID]?.displayName, "Year")
            XCTAssertEqual(rowsByID[yearRowID]?.value, "2042")
            XCTAssertEqual(rowsByID[dateRowID]?.displayName, "Date")
            XCTAssertEqual(rowsByID[dateRowID]?.value, "2008-03-04")

            // Edit standalone Date preserves Year.
            store.selectedRowIDs = [dateRowID]
            let editDate = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(store.commitFieldEntry(editDate, typedKey: "", values: ["2009-04-05"]), .applied)
            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: dateOnlyURL).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©day" }?.value, "2042")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:DATE" }?.value, "2009-04-05")
        }
        do {
            // Delete Year preserves standalone Date.
            let file = try await pipeline.loadAudioFile(at: dateOnlyURL, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            store.selectedRowIDs = [yearRowID]
            store.deleteSelectedField()
            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: dateOnlyURL).structured.mp4Atoms
            XCTAssertNil(atoms.first { $0.key == "©day" })
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:DATE" }?.value, "2009-04-05")
        }

        // State 3: Year alone
        let yearOnlyURL = try makeDisposableFixture("m4a")
        _ = try TagLibMetadataManager.applyMetadataPatch(
            .init(fields: [.year: .text("2021"), .standaloneDate: .remove]),
            to: yearOnlyURL
        )
        do {
            let file = try await pipeline.loadAudioFile(at: yearOnlyURL, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let rowsByID = Dictionary(uniqueKeysWithValues: store.rows.map { ($0.id, $0) })
            XCTAssertEqual(rowsByID[yearRowID]?.displayName, "Year")
            XCTAssertEqual(rowsByID[yearRowID]?.value, "2021")
            XCTAssertNil(rowsByID[dateRowID])
            XCTAssertEqual(
                MetadataDatePickerEligibilityResolver.metadataEditorEligibility(rawKey: yearKey, targets: store.targets)?.fieldKey,
                .year
            )

            store.selectedRowIDs = [yearRowID]
            let editYear = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(store.commitFieldEntry(editYear, typedKey: "", values: ["2022"]), .applied)
            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: yearOnlyURL).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©day" }?.value, "2022")
            XCTAssertNil(atoms.first { $0.key == "----:com.apple.iTunes:DATE" })
        }

        // State 4: Neither Year nor Standalone Date
        let neitherURL = try makeDisposableFixture("m4a")
        _ = try TagLibMetadataManager.applyMetadataPatch(
            .init(fields: [.year: .remove, .standaloneDate: .remove]),
            to: neitherURL
        )
        do {
            let file = try await pipeline.loadAudioFile(at: neitherURL, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let rowsByID = Dictionary(uniqueKeysWithValues: store.rows.map { ($0.id, $0) })
            XCTAssertNil(rowsByID[yearRowID])
            XCTAssertNil(rowsByID[dateRowID])

            let add = try XCTUnwrap(store.makeAddFieldContext())
            let key = add.fieldKeyForSubmission(input: "Year", selectedMappingKey: "YEAR")
            XCTAssertEqual(store.commitFieldEntry(add, typedKey: key, values: ["1999"]), .applied)
            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: neitherURL).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©day" }?.value, "1999")
            XCTAssertNil(atoms.first { $0.key == "----:com.apple.iTunes:DATE" })
        }

        // Batch edit: filling missing Year on dateOnlyURL (which has standalone Date = 2009-04-05) alongside yearOnlyURL (Year = 2022)
        // plus a shared Title edit in the same save must fill Year on both and preserve standalone Date.
        do {
            let withYear = try await pipeline.loadAudioFile(at: yearOnlyURL, id: UUID())
            let withDateOnly = try await pipeline.loadAudioFile(at: dateOnlyURL, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [withYear, withDateOnly])
            try await waitUntilLoaded(store)

            let rowsByID = Dictionary(uniqueKeysWithValues: store.rows.map { ($0.id, $0) })
            let yearRow = try XCTUnwrap(rowsByID[yearRowID])
            XCTAssertEqual(yearRow.targetIDs, [withYear.id, withDateOnly.id])
            XCTAssertTrue(yearRow.isMixed)
            let dateRow = try XCTUnwrap(rowsByID[dateRowID])
            XCTAssertEqual(dateRow.targetIDs, [withDateOnly.id])
            XCTAssertFalse(dateRow.isMixed)

            store.selectedRowIDs = [yearRowID]
            let yearEdit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(store.commitFieldEntry(yearEdit, typedKey: "", values: ["2042"]), .applied)
            store.selectedRowIDs = [MetadataEditorRow.ID(key: "TITLE")]
            if let titleEdit = store.makeEditFieldContext() {
                XCTAssertEqual(store.commitFieldEntry(titleEdit, typedKey: "", values: ["Batch Title"]), .applied)
            } else {
                store.upsertField(key: "TITLE", value: "Batch Title")
            }

            try await save(store, files: [withYear, withDateOnly])
            let atoms1 = try TagLibMetadataManager.readSnapshot(from: yearOnlyURL).structured.mp4Atoms
            let atoms2 = try TagLibMetadataManager.readSnapshot(from: dateOnlyURL).structured.mp4Atoms
            XCTAssertEqual(atoms1.first { $0.key == "©day" }?.value, "2042")
            XCTAssertEqual(atoms1.first { $0.key == "©nam" }?.value, "Batch Title")
            XCTAssertNil(atoms1.first { $0.key == "----:com.apple.iTunes:DATE" })
            XCTAssertEqual(atoms2.first { $0.key == "©day" }?.value, "2042")
            XCTAssertEqual(atoms2.first { $0.key == "©nam" }?.value, "Batch Title")
            XCTAssertEqual(atoms2.first { $0.key == "----:com.apple.iTunes:DATE" }?.value, "2009-04-05")
        }

        // Reject before Done when combining a colliding Year/Date edit with an arbitrary custom raw key in one save.
        let failClosedURL = try makeDisposableFixture("m4a")
        _ = try TagLibMetadataManager.applyMetadataPatch(
            .init(fields: [.year: .remove, .standaloneDate: .text("2008-03-04")]),
            to: failClosedURL
        )
        do {
            let beforeBytes = try Data(contentsOf: failClosedURL)
            let file = try await pipeline.loadAudioFile(at: failClosedURL, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let addYear = try XCTUnwrap(store.makeAddFieldContext())
            XCTAssertEqual(store.commitFieldEntry(addYear, typedKey: "YEAR", values: ["2042"]), .applied)
            let addCustom = try XCTUnwrap(store.makeAddFieldContext())
            XCTAssertEqual(
                store.commitFieldEntry(addCustom, typedKey: "X-CUSTOM-MP4", values: ["Custom"]),
                .rejected(.mp4CannotCombineCollidingEditWithRawKeys(["X-CUSTOM-MP4"]))
            )
            XCTAssertNil(store.draftPropertyMaps[file.id]?["X-CUSTOM-MP4"])
            XCTAssertEqual(store.draftPropertyMaps[file.id]?[yearKey], ["2042"])
            XCTAssertEqual(try Data(contentsOf: failClosedURL), beforeBytes)
        }
    }

    @MainActor
    func testMP4NumericValidationMatchesPackageRawLimitsForPairsAndTVNumbers() async throws {
        let url = try makeDisposableFixture("m4a")
        try seed(["TRACKNUMBER": ["7/12"], "DISCNUMBER": ["1/3"], "TVEPISODE": ["1"], "TVSEASON": ["1"]], at: url)

        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)

        // Values above package raw limits must be rejected before entering the draft.
        let rejectedCases: [(key: String, value: String, rule: MetadataEditorDraftKey.MP4RawRule)] = [
            ("TRACKNUMBER", "32768/12", .numberPair),
            ("TRACKNUMBER", "7/32768", .numberPair),
            ("DISCNUMBER", "32768/3", .numberPair),
            ("DISCNUMBER", "1/32768", .numberPair),
            ("TVEPISODE", "2147483648", .integer(maximum: Int(Int32.max))),
            ("TVSEASON", "2147483648", .integer(maximum: Int(Int32.max))),
        ]
        for item in rejectedCases {
            store.selectedRowIDs = [.init(key: item.key, format: "mp4")]
            let edit = try XCTUnwrap(store.makeEditFieldContext(), item.key)
            XCTAssertEqual(
                store.commitFieldEntry(edit, typedKey: "", values: [item.value]),
                .rejected(.invalidMP4RawValue(item.rule)),
                "\(item.key)=\(item.value)"
            )
        }
        XCTAssertFalse(store.hasUnsavedChanges)

        // Boundary maxima at 32767 (both components) and 2147483647 must stage and persist cleanly.
        let acceptedPasses: [[(key: String, value: String, atom: String, expectedAtomValue: String)]] = [
            [
                ("TRACKNUMBER", "32767/12", "trkn", "32767/12"),
                ("DISCNUMBER", "32767/3", "disk", "32767/3"),
                ("TVEPISODE", "2147483647", "tves", "2147483647"),
                ("TVSEASON", "2147483647", "tvsn", "2147483647"),
            ],
            [
                ("TRACKNUMBER", "7/32767", "trkn", "7/32767"),
                ("DISCNUMBER", "1/32767", "disk", "1/32767"),
            ],
            [
                ("TRACKNUMBER", "32767/32767", "trkn", "32767/32767"),
                ("DISCNUMBER", "32767/32767", "disk", "32767/32767"),
            ],
        ]
        for pass in acceptedPasses {
            let current = try await pipeline.loadAudioFile(at: url, id: file.id)
            let passStore = MetadataEditorStore(metadataPipeline: pipeline)
            passStore.present(targetFiles: [current])
            try await waitUntilLoaded(passStore)
            for item in pass {
                passStore.selectedRowIDs = [.init(key: item.key, format: "mp4")]
                let edit = try XCTUnwrap(passStore.makeEditFieldContext(), item.key)
                XCTAssertEqual(passStore.commitFieldEntry(edit, typedKey: "", values: [item.value]), .applied, "\(item.key)=\(item.value)")
            }
            try await save(passStore, files: [current])
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            for item in pass {
                XCTAssertEqual(atoms.first { $0.key == item.atom }?.value, item.expectedAtomValue, "\(item.key)=\(item.value)")
            }
        }

        // Control: semantic API still writes full UInt16.max (65535/65535) for trkn and disk.
        _ = try TagLibMetadataManager.applyMetadataPatch(
            .init(fields: [.track: .integer(65535), .trackTotal: .integer(65535), .disc: .integer(65535), .discTotal: .integer(65535)]),
            to: url
        )
        let semanticAtoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
        XCTAssertEqual(semanticAtoms.first { $0.key == "trkn" }?.value, "65535/65535")
        XCTAssertEqual(semanticAtoms.first { $0.key == "disk" }?.value, "65535/65535")
    }

    @MainActor
    func testOrdinaryBatchEditingCoversM4AAndOggVorbisAndFillsMissingM4AYearWithoutLegacyFreeforms() async throws {
        let firstM4AURL = try makeDisposableFixture("m4a")
        let secondM4AURL = try makeDisposableFixture("m4a")
        let oggURL = try makeDisposableFixture("ogg")

        _ = try TagLibMetadataManager.applyMetadataPatch(.init(fields: [.title: .text("M4A One"), .year: .text("2021")]), to: firstM4AURL)
        try seed(["ITUNESALBUMID": ["42"]], at: firstM4AURL)
        _ = try TagLibMetadataManager.applyMetadataPatch(.init(fields: [.title: .text("M4A Two"), .year: .remove]), to: secondM4AURL)
        try seed(["TITLE": ["Ogg Title"]], at: oggURL)

        let firstM4A = try await pipeline.loadAudioFile(at: firstM4AURL, id: UUID())
        let secondM4A = try await pipeline.loadAudioFile(at: secondM4AURL, id: UUID())
        let ogg = try await pipeline.loadAudioFile(at: oggURL, id: UUID())
        let files = [firstM4A, secondM4A, ogg]

        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: files)
        try await waitUntilLoaded(store)

        // 1. Shared Title row spans M4A + Ogg Vorbis.
        let titleRowID = MetadataEditorRow.ID(key: "TITLE")
        let rowsByID = Dictionary(uniqueKeysWithValues: store.rows.map { ($0.id, $0) })
        let titleRow = try XCTUnwrap(rowsByID[titleRowID])
        XCTAssertEqual(titleRow.targetIDs, Set(files.map(\.id)))
        store.selectedRowIDs = [titleRowID]
        let titleEdit = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(store.commitFieldEntry(titleEdit, typedKey: "", values: ["Shared Batch Title"]), .applied)

        // 2. MP4 Year row spans both M4A files (filling missing Year on secondM4A) while excluding Ogg.
        let mp4YearRowID = MetadataEditorRow.ID(key: MetadataEditorDraftKey.MP4StorageKey.year.draftKey, format: "mp4")
        let yearRow = try XCTUnwrap(rowsByID[mp4YearRowID])
        XCTAssertEqual(yearRow.targetIDs, [firstM4A.id, secondM4A.id])
        XCTAssertTrue(yearRow.isMixed)
        store.selectedRowIDs = [mp4YearRowID]
        let yearEdit = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(store.commitFieldEntry(yearEdit, typedKey: "", values: ["2042"]), .applied)

        // 3. Legacy MP4 freeform (ITUNESALBUMID) remains scoped only to firstM4A, preventing unintended freeform creation on secondM4A.
        let legacyAlbumIDRow = try XCTUnwrap(rowsByID[.init(key: "ITUNESALBUMID", format: "mp4")])
        XCTAssertEqual(legacyAlbumIDRow.targetIDs, [firstM4A.id])
        store.selectedRowIDs = [legacyAlbumIDRow.id]
        let legacyEdit = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(store.commitFieldEntry(legacyEdit, typedKey: "", values: ["99"]), .applied)

        try await save(store, files: files)

        let firstAtoms = try TagLibMetadataManager.readSnapshot(from: firstM4AURL).structured.mp4Atoms
        let secondAtoms = try TagLibMetadataManager.readSnapshot(from: secondM4AURL).structured.mp4Atoms
        let oggTags = try pipeline.rawMetadataValueMap(for: oggURL)

        XCTAssertEqual(firstAtoms.first { $0.key == "©nam" }?.value, "Shared Batch Title")
        XCTAssertEqual(firstAtoms.first { $0.key == "©day" }?.value, "2042")
        XCTAssertEqual(firstAtoms.first { $0.key == "----:com.apple.iTunes:ITUNESALBUMID" }?.value, "99")

        XCTAssertEqual(secondAtoms.first { $0.key == "©nam" }?.value, "Shared Batch Title")
        XCTAssertEqual(secondAtoms.first { $0.key == "©day" }?.value, "2042")
        XCTAssertNil(secondAtoms.first { $0.key == "----:com.apple.iTunes:ITUNESALBUMID" })

        XCTAssertEqual(oggTags["TITLE"], ["Shared Batch Title"])
        XCTAssertNil(oggTags["DATE"])
    }

    @MainActor
    func testMP4MixedCaseGroupingAndMultipleSpellingsPreserveExactAtomIdentity() async throws {
        // 1. Sole mixed-case Grouping / grouping (no ©grp): edits and deletes update the exact atom in place.
        for description in ["Grouping", "grouping"] {
            let url = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(.init(fields: [.contentGroup: .remove, .grouping: .remove]), to: url)
            let atomKey = "----:com.apple.iTunes:\(description)"
            try TagLibMetadataManager.writeStructuredMetadataWithVerification(
                .init(mp4Atoms: [.init(key: atomKey, type: "stringList", value: "Keep alias", values: ["Keep alias"])]),
                to: url
            )

            let storageKey = MetadataEditorDraftKey.MP4StorageKey.grouping(atomKey: atomKey).draftKey
            let rowID = MetadataEditorRow.ID(key: storageKey, format: "mp4")

            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let row = try XCTUnwrap(store.rows.first { $0.id == rowID }, description)
            XCTAssertEqual(row.displayName, "Grouping")
            XCTAssertEqual(row.storageKey, atomKey)
            XCTAssertFalse(row.isBlockedMixedCaseMP4Freeform)
            XCTAssertTrue(row.supportsTextUtilities)

            store.selectedRowIDs = [rowID]
            let edit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(store.commitFieldEntry(edit, typedKey: "", values: ["Replace alias"]), .applied)
            try await save(store, files: [file])

            let afterEdit = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(afterEdit.first { $0.key == atomKey }?.value, "Replace alias")
            XCTAssertNil(afterEdit.first { $0.key == "----:com.apple.iTunes:GROUPING" })
            XCTAssertNil(afterEdit.first { $0.key == "©grp" })

            let reloaded = try await pipeline.loadAudioFile(at: url, id: file.id)
            let deleteStore = MetadataEditorStore(metadataPipeline: pipeline)
            deleteStore.present(targetFiles: [reloaded])
            try await waitUntilLoaded(deleteStore)
            deleteStore.selectedRowIDs = [rowID]
            deleteStore.deleteSelectedField()
            try await save(deleteStore, files: [reloaded])

            let afterDelete = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertNil(afterDelete.first { $0.key == atomKey })
            XCTAssertNil(afterDelete.first { $0.key == "----:com.apple.iTunes:GROUPING" })
        }

        // 2. Mixed-case Grouping alongside ©grp: never creates duplicate uppercase GROUPING; fails closed before staging,
        // while ©grp remains independently editable and deletable.
        for description in ["Grouping", "grouping"] {
            let url = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(.init(fields: [.contentGroup: .text("Keep native"), .grouping: .remove]), to: url)
            let atomKey = "----:com.apple.iTunes:\(description)"
            try TagLibMetadataManager.writeStructuredMetadataWithVerification(
                .init(mp4Atoms: [.init(key: atomKey, type: "stringList", value: "Keep alias", values: ["Keep alias"])]),
                to: url
            )

            let beforeBytes = try Data(contentsOf: url)
            let mixedKey = MetadataEditorDraftKey.MP4StorageKey.grouping(atomKey: atomKey).draftKey
            let mixedRowID = MetadataEditorRow.ID(key: mixedKey, format: "mp4")
            let cgRowID = MetadataEditorRow.ID(key: MetadataEditorDraftKey.MP4StorageKey.contentGroup.draftKey, format: "mp4")

            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let mixedRow = try XCTUnwrap(store.rows.first { $0.id == mixedRowID }, description)
            XCTAssertTrue(mixedRow.isBlockedMixedCaseMP4Freeform)
            XCTAssertFalse(mixedRow.supportsTextUtilities)

            store.selectedRowIDs = [mixedRowID]
            let edit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertTrue(edit.isBlockedMixedCaseMP4Freeform)
            XCTAssertEqual(
                store.commitFieldEntry(edit, typedKey: "", values: ["Replace alias"]),
                .rejected(.mp4MixedCaseFreeformBlocked(atomKey: atomKey))
            )
            store.deleteSelectedField()
            XCTAssertFalse(store.hasUnsavedChanges)
            XCTAssertEqual(try Data(contentsOf: url), beforeBytes)

            // Deleting ©grp succeeds and preserves the mixed-case Grouping atom untouched.
            store.selectedRowIDs = [cgRowID]
            store.deleteSelectedField()
            try await save(store, files: [file])
            let afterCGDelete = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertNil(afterCGDelete.first { $0.key == "©grp" })
            XCTAssertEqual(afterCGDelete.first { $0.key == atomKey }?.value, "Keep alias")
            XCTAssertNil(afterCGDelete.first { $0.key == "----:com.apple.iTunes:GROUPING" })
        }

        // 3. Editing and deleting canonical GROUPING preserves both siblings.
        do {
            let url = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(.init(fields: [.contentGroup: .text("Keep native"), .grouping: .remove]), to: url)
            try TagLibMetadataManager.writeStructuredMetadataWithVerification(
                .init(mp4Atoms: [
                    .init(key: "----:com.apple.iTunes:GROUPING", type: "stringList", value: "Upper", values: ["Upper"]),
                    .init(key: "----:com.apple.iTunes:Grouping", type: "stringList", value: "Mixed", values: ["Mixed"]),
                ]),
                to: url
            )

            let upperRowID = MetadataEditorRow.ID(key: MetadataEditorDraftKey.MP4StorageKey.canonicalGrouping.draftKey, format: "mp4")
            let mixedRowID = MetadataEditorRow.ID(key: MetadataEditorDraftKey.MP4StorageKey.grouping(atomKey: "----:com.apple.iTunes:Grouping").draftKey, format: "mp4")
            let cgRowID = MetadataEditorRow.ID(key: MetadataEditorDraftKey.MP4StorageKey.contentGroup.draftKey, format: "mp4")

            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let rowsByID = Dictionary(uniqueKeysWithValues: store.rows.map { ($0.id, $0) })
            XCTAssertEqual(rowsByID[cgRowID]?.value, "Keep native")
            XCTAssertEqual(rowsByID[upperRowID]?.value, "Upper")
            XCTAssertEqual(rowsByID[mixedRowID]?.value, "Mixed")
            XCTAssertEqual(rowsByID[upperRowID]?.isBlockedMixedCaseMP4Freeform, false)
            XCTAssertEqual(rowsByID[mixedRowID]?.isBlockedMixedCaseMP4Freeform, true)

            store.selectedRowIDs = [upperRowID]
            let upperEdit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(store.commitFieldEntry(upperEdit, typedKey: "", values: ["Upper Edited"]), .applied)
            try await save(store, files: [file])
            let afterUpperEdit = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(afterUpperEdit.first { $0.key == "©grp" }?.value, "Keep native")
            XCTAssertEqual(afterUpperEdit.first { $0.key == "----:com.apple.iTunes:GROUPING" }?.value, "Upper Edited")
            XCTAssertEqual(afterUpperEdit.first { $0.key == "----:com.apple.iTunes:Grouping" }?.value, "Mixed")

            let reloaded = try await pipeline.loadAudioFile(at: url, id: file.id)
            let beforeItems = try mp4ItemBytes(at: url)
            let nativeGroup = try XCTUnwrap(beforeItems.first { $0.dropFirst(4).starts(with: [0xA9, 0x67, 0x72, 0x70]) })
            let mixed = try XCTUnwrap(beforeItems.first { $0.range(of: Data("Grouping".utf8)) != nil })
            let canonical = try XCTUnwrap(beforeItems.first { $0.range(of: Data("GROUPING".utf8)) != nil })

            let deleteStore = MetadataEditorStore(metadataPipeline: pipeline)
            deleteStore.present(targetFiles: [reloaded])
            try await waitUntilLoaded(deleteStore)
            deleteStore.selectedRowIDs = [upperRowID]
            XCTAssertEqual(deleteStore.deleteSelectedField(), .applied)
            try await save(deleteStore, files: [reloaded])

            let afterUpperDelete = try TagLibMetadataManager.readSnapshot(from: url)
            XCTAssertEqual(afterUpperDelete.structured.mp4Atoms.first { $0.key == "©grp" }?.value, "Keep native")
            XCTAssertNil(afterUpperDelete.structured.mp4Atoms.first { $0.key == "----:com.apple.iTunes:GROUPING" })
            XCTAssertEqual(afterUpperDelete.structured.mp4Atoms.first { $0.key == "----:com.apple.iTunes:Grouping" }?.value, "Mixed")
            XCTAssertEqual(afterUpperDelete.basic.grouping, "Mixed")
            let afterItems = try mp4ItemBytes(at: url)
            XCTAssertTrue(afterItems.contains(nativeGroup))
            XCTAssertTrue(afterItems.contains(mixed))
            XCTAssertFalse(afterItems.contains(canonical))
        }
    }

    @MainActor
    func testMP4SameFormatBatchFillNeverCreatesCompetingArtistTypeOrAliasTags() async throws {
        let rawURL = try makeDisposableFixture("m4a")
        let typedURL = try makeDisposableFixture("m4a")
        try seed(["MUSICBRAINZ_ARTISTTYPE": ["Person"], "CATALOGNUMBER": ["CAT-1"]], at: rawURL)
        _ = try TagLibMetadataManager.applyMetadataPatch(.init(fields: [.artistType: .text("Group")]), to: typedURL)
        try seed(["CATALOG": ["CAT-ALIAS"]], at: typedURL)

        let rawFile = try await pipeline.loadAudioFile(at: rawURL, id: UUID())
        let typedFile = try await pipeline.loadAudioFile(at: typedURL, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [rawFile, typedFile])
        try await waitUntilLoaded(store)

        let rowsByID = Dictionary(uniqueKeysWithValues: store.rows.map { ($0.id, $0) })
        let underscoreArtistType = try XCTUnwrap(rowsByID[.init(key: "MUSICBRAINZ_ARTISTTYPE", format: "mp4")])
        let spaceArtistType = try XCTUnwrap(rowsByID[.init(key: "MUSICBRAINZ ARTIST TYPE", format: "mp4")])
        XCTAssertEqual(underscoreArtistType.targetIDs, [rawFile.id])
        XCTAssertEqual(spaceArtistType.targetIDs, [typedFile.id])

        // Even for a verified canonical key (CATALOGNUMBER), a sibling holding alias CATALOG is excluded.
        let catalogNumber = try XCTUnwrap(rowsByID[.init(key: "CATALOGNUMBER", format: "mp4")])
        XCTAssertEqual(catalogNumber.targetIDs, [rawFile.id])

        store.selectedRowIDs = [underscoreArtistType.id]
        let editArtistType = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(editArtistType.targets.map(\.id), [rawFile.id])
        XCTAssertEqual(store.commitFieldEntry(editArtistType, typedKey: "", values: ["Other"]), .applied)

        store.selectedRowIDs = [catalogNumber.id]
        let editCatalog = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(editCatalog.targets.map(\.id), [rawFile.id])
        XCTAssertEqual(store.commitFieldEntry(editCatalog, typedKey: "", values: ["CAT-2"]), .applied)

        let typedBytesBefore = try Data(contentsOf: typedURL)
        let request = try XCTUnwrap(store.startApply())
        XCTAssertEqual(request.pendingTargets.map(\.id), [rawFile.id])
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: [rawFile, typedFile])
        viewModel.mergeQuickImportFiles([rawFile, typedFile])
        let outcome = await viewModel.applyRawMetadataApplyRequest(request)
        XCTAssertEqual(outcome.succeededTargetIDs, [rawFile.id])
        XCTAssertTrue(outcome.failedTargetIDs.isEmpty)

        XCTAssertEqual(try Data(contentsOf: typedURL), typedBytesBefore)
        let rawAtoms = try TagLibMetadataManager.readSnapshot(from: rawURL).structured.mp4Atoms
        let typedAtoms = try TagLibMetadataManager.readSnapshot(from: typedURL).structured.mp4Atoms
        XCTAssertEqual(rawAtoms.first { $0.key == "----:com.apple.iTunes:MUSICBRAINZ_ARTISTTYPE" }?.value, "Other")
        XCTAssertEqual(rawAtoms.first { $0.key == "----:com.apple.iTunes:CATALOGNUMBER" }?.value, "CAT-2")
        XCTAssertEqual(typedAtoms.first { $0.key == "----:com.apple.iTunes:MusicBrainz Artist Type" }?.value, "Group")
        XCTAssertNil(typedAtoms.first { $0.key == "----:com.apple.iTunes:MUSICBRAINZ_ARTISTTYPE" })
        XCTAssertEqual(typedAtoms.first { $0.key == "----:com.apple.iTunes:CATALOG" }?.value, "CAT-ALIAS")
        XCTAssertNil(typedAtoms.first { $0.key == "----:com.apple.iTunes:CATALOGNUMBER" })
    }

    @MainActor
    func testMP4ContentGroupWhitespacePreservationIsExplicitAndNeverSilentlyTrimmed() async throws {
        // 1. Without Grouping sibling: raw write path preserves leading/trailing spaces verbatim.
        do {
            let url = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(.init(fields: [.contentGroup: .remove, .grouping: .remove]), to: url)
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            XCTAssertEqual(store.addField(key: "CONTENTGROUP", values: ["  padded group  "]), .applied)
            XCTAssertEqual(
                store.draftPropertyMaps[file.id]?[MetadataEditorDraftKey.MP4StorageKey.contentGroup.draftKey],
                ["  padded group  "]
            )
            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©grp" }?.value, "  padded group  ")
        }

        // 2. With Grouping sibling: semantic path cannot preserve leading/trailing spaces, so staging rejects before saving.
        do {
            let url = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(
                .init(fields: [.grouping: .text("Do not touch"), .contentGroup: .remove]),
                to: url
            )
            let beforeBytes = try Data(contentsOf: url)
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            XCTAssertEqual(
                store.addField(key: "CONTENTGROUP", values: ["  padded group  "]),
                .rejected(.mp4SemanticWriteCannotPreserveWhitespace(.contentGroup))
            )
            XCTAssertFalse(store.hasUnsavedChanges)
            XCTAssertEqual(try Data(contentsOf: url), beforeBytes)

            // Trimmed value stages and saves verbatim while preserving Grouping.
            XCTAssertEqual(store.addField(key: "CONTENTGROUP", values: ["padded group"]), .applied)
            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©grp" }?.value, "padded group")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:GROUPING" }?.value, "Do not touch")

            // Text utility inserting leading spaces on Grouping while ©grp exists is also rejected before mutating draft.
            let reloaded = try await pipeline.loadAudioFile(at: url, id: file.id)
            let utilStore = MetadataEditorStore(metadataPipeline: pipeline)
            utilStore.present(targetFiles: [reloaded])
            try await waitUntilLoaded(utilStore)
            let groupingRowID = MetadataEditorRow.ID(key: MetadataEditorDraftKey.MP4StorageKey.canonicalGrouping.draftKey, format: "mp4")
            let preview = try XCTUnwrap(utilStore.makeTextUtilityPreview(
                pipeline: TextEditPipeline(steps: [.insertText("  ", position: .prefix)]),
                rowIDs: [groupingRowID]
            ))
            if case .rejected = utilStore.applyTextUtilityPreview(preview) {
                XCTAssertFalse(utilStore.hasUnsavedChanges)
            } else {
                XCTFail("Expected text utility whitespace insertion on semantic-routed MP4 Grouping to be rejected")
            }
        }
    }

    @MainActor
    func testMP4YearAndTrackNumberSaveAtomicallyPreservingDateAndTotal() async throws {
        let url = try makeDisposableFixture("m4a")
        _ = try TagLibMetadataManager.applyMetadataPatch(
            .init(fields: [.standaloneDate: .text("2008-03-04"), .year: .remove]),
            to: url
        )
        try seed(["TRACKNUMBER": ["7/12"], "DISCNUMBER": ["1/3"], "BPM": ["120"]], at: url)

        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [file])
        try await waitUntilLoaded(store)

        // Add Year + edit Track Number (7/12 -> 8 preserving total 12) + edit Disc Number (1/3 -> 2/0) + BPM in one draft.
        XCTAssertEqual(store.addField(key: "YEAR", values: ["2042"]), .applied)

        store.selectedRowIDs = [.init(key: "TRACKNUMBER", format: "mp4")]
        let trackEdit = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(trackEdit.values, ["7/12"])
        XCTAssertEqual(store.commitFieldEntry(trackEdit, typedKey: "", values: ["8"]), .applied)

        store.selectedRowIDs = [.init(key: "DISCNUMBER", format: "mp4")]
        let discEdit = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(store.commitFieldEntry(discEdit, typedKey: "", values: ["2/0"]), .applied)

        store.selectedRowIDs = [.init(key: "BPM", format: "mp4")]
        let bpmEdit = try XCTUnwrap(store.makeEditFieldContext())
        XCTAssertEqual(store.commitFieldEntry(bpmEdit, typedKey: "", values: ["128"]), .applied)

        // Attempting to add an arbitrary custom raw key into this same colliding draft is rejected before Done,
        // preserving the staged Year/Track/Disc/BPM edits.
        XCTAssertEqual(
            store.addField(key: "X-CUSTOM-MP4", values: ["Blocked"]),
            .rejected(.mp4CannotCombineCollidingEditWithRawKeys(["X-CUSTOM-MP4"]))
        )
        XCTAssertNil(store.draftPropertyMaps[file.id]?["X-CUSTOM-MP4"])

        try await save(store, files: [file])
        let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
        XCTAssertEqual(atoms.first { $0.key == "©day" }?.value, "2042")
        XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:DATE" }?.value, "2008-03-04")
        XCTAssertEqual(atoms.first { $0.key == "trkn" }?.value, "8/12")
        XCTAssertEqual(atoms.first { $0.key == "disk" }?.value, "2/0")
        XCTAssertEqual(atoms.first { $0.key == "tmpo" }?.value, "128")
    }

    @MainActor
    func testMP4SemanticPromotionBlocksTitleEditWhenTitleFreeformExists() async throws {
        let yearDraftKey = MetadataEditorDraftKey.MP4StorageKey.year.draftKey
        let titleRowID = MetadataEditorRow.ID(key: "TITLE", format: nil)

        // Case 1: Standalone Date (no Year) with both ©nam and ----:com.apple.iTunes:TITLE.
        let url = try makeDisposableFixture("m4a")
        _ = try TagLibMetadataManager.applyMetadataPatch(
            .init(fields: [.year: .remove, .standaloneDate: .text("2008-03-04"), .title: .text("Native Title")]),
            to: url
        )
        try TagLibMetadataManager.writeStructuredMetadataWithVerification(
            .init(mp4Atoms: [.init(key: "----:com.apple.iTunes:TITLE", type: "stringList", value: "Freeform Title", values: ["Freeform Title"])]),
            to: url
        )

        // Editing Title alone updates ©nam and preserves ----:com.apple.iTunes:TITLE.
        do {
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            store.selectedRowIDs = [titleRowID]
            let titleEdit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(titleEdit.values, ["Native Title"])
            XCTAssertEqual(store.commitFieldEntry(titleEdit, typedKey: "", values: ["Updated Native Title"]), .applied)
            try await save(store, files: [file])

            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©nam" }?.value, "Updated Native Title")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:TITLE" }?.value, "Freeform Title")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:DATE" }?.value, "2008-03-04")
            XCTAssertNil(atoms.first { $0.key == "©day" })
        }

        // Adding Year first, then editing Title (or applying Text Utilities) is rejected before Done,
        // preserving the draft and both Title atoms on disk.
        do {
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            XCTAssertEqual(store.addField(key: "YEAR", values: ["2042"]), .applied)
            store.selectedRowIDs = [titleRowID]
            let titleEdit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(
                store.commitFieldEntry(titleEdit, typedKey: "", values: ["Combined Title"]),
                .rejected(.mp4CannotCombineCollidingEditWithRawKeys(["TITLE"]))
            )
            XCTAssertEqual(store.draftPropertyMaps[file.id]?[yearDraftKey], ["2042"])
            XCTAssertEqual(store.draftPropertyMaps[file.id]?["TITLE"], ["Updated Native Title"])

            let preview = try XCTUnwrap(store.makeTextUtilityPreview(
                pipeline: TextEditPipeline(steps: [.transformCase(.uppercase)]),
                rowIDs: [titleRowID]
            ))
            if case .rejected = store.applyTextUtilityPreview(preview) {
                XCTAssertEqual(store.draftPropertyMaps[file.id]?["TITLE"], ["Updated Native Title"])
            } else {
                XCTFail("Expected Text Utilities edit on Title with coexisting F(TITLE) + Year to be rejected")
            }

            // Saving the preceding Year-only draft succeeds and keeps both Title atoms untouched.
            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©day" }?.value, "2042")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:DATE" }?.value, "2008-03-04")
            XCTAssertEqual(atoms.first { $0.key == "©nam" }?.value, "Updated Native Title")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:TITLE" }?.value, "Freeform Title")
        }

        // Reverse order (Title edit first, then Add Year) is also rejected before Done.
        do {
            let reverseURL = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(
                .init(fields: [.year: .remove, .standaloneDate: .text("2008-03-04"), .title: .text("Native Title")]),
                to: reverseURL
            )
            try TagLibMetadataManager.writeStructuredMetadataWithVerification(
                .init(mp4Atoms: [.init(key: "----:com.apple.iTunes:TITLE", type: "stringList", value: "Freeform Title", values: ["Freeform Title"])]),
                to: reverseURL
            )
            let file = try await pipeline.loadAudioFile(at: reverseURL, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            store.selectedRowIDs = [titleRowID]
            let titleEdit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(store.commitFieldEntry(titleEdit, typedKey: "", values: ["First Title Edit"]), .applied)
            XCTAssertEqual(
                store.addField(key: "YEAR", values: ["2042"]),
                .rejected(.mp4CannotCombineCollidingEditWithRawKeys(["TITLE"]))
            )
            XCTAssertNil(store.draftPropertyMaps[file.id]?[yearDraftKey])
            XCTAssertEqual(store.draftPropertyMaps[file.id]?["TITLE"], ["First Title Edit"])

            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: reverseURL).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©nam" }?.value, "First Title Edit")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:TITLE" }?.value, "Freeform Title")
            XCTAssertNil(atoms.first { $0.key == "©day" })
        }

        // Case 2: Freeform-only TITLE (no ©nam) with standalone Date (no Year) must not silently migrate to ©nam.
        do {
            let freeformOnlyURL = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(
                .init(fields: [.year: .remove, .title: .remove, .standaloneDate: .text("2008-03-04")]),
                to: freeformOnlyURL
            )
            try TagLibMetadataManager.writeStructuredMetadataWithVerification(
                .init(mp4Atoms: [.init(key: "----:com.apple.iTunes:TITLE", type: "stringList", value: "Only Freeform Title", values: ["Only Freeform Title"])]),
                to: freeformOnlyURL
            )
            let file = try await pipeline.loadAudioFile(at: freeformOnlyURL, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            XCTAssertEqual(store.addField(key: "YEAR", values: ["2042"]), .applied)
            store.selectedRowIDs = [titleRowID]
            let titleEdit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(
                store.commitFieldEntry(titleEdit, typedKey: "", values: ["Migrated Title"]),
                .rejected(.mp4CannotCombineCollidingEditWithRawKeys(["TITLE"]))
            )
            let atoms = try TagLibMetadataManager.readSnapshot(from: freeformOnlyURL).structured.mp4Atoms
            XCTAssertNil(atoms.first { $0.key == "©nam" })
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:TITLE" }?.value, "Only Freeform Title")
        }
    }

    @MainActor
    func testMP4SemanticPromotionBlocksMixedCaseMediaAndLegacyNativeFreeforms() async throws {
        let yearDraftKey = MetadataEditorDraftKey.MP4StorageKey.year.draftKey
        let mediaRowID = MetadataEditorRow.ID(key: "MEDIA", format: nil)

        // Case 1: Mixed-case ----:com.apple.iTunes:Media with standalone Date (no Year).
        do {
            let url = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(
                .init(fields: [.year: .remove, .standaloneDate: .text("2008-03-04"), .mediaType: .remove]),
                to: url
            )
            try TagLibMetadataManager.writeStructuredMetadataWithVerification(
                .init(mp4Atoms: [.init(key: "----:com.apple.iTunes:Media", type: "stringList", value: "CD", values: ["CD"])]),
                to: url
            )

            // Standalone Media edit updates the exact mixed-case atom in place.
            let standaloneFile = try await pipeline.loadAudioFile(at: url, id: UUID())
            let standaloneStore = MetadataEditorStore(metadataPipeline: pipeline)
            standaloneStore.present(targetFiles: [standaloneFile])
            try await waitUntilLoaded(standaloneStore)

            standaloneStore.selectedRowIDs = [mediaRowID]
            let mediaEdit = try XCTUnwrap(standaloneStore.makeEditFieldContext())
            XCTAssertEqual(mediaEdit.values, ["CD"])
            XCTAssertEqual(standaloneStore.commitFieldEntry(mediaEdit, typedKey: "", values: ["Vinyl"]), .applied)
            try await save(standaloneStore, files: [standaloneFile])

            let afterStandalone = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(afterStandalone.filter { $0.key.lowercased() == "----:com.apple.itunes:media" }.map(\.key), ["----:com.apple.iTunes:Media"])
            XCTAssertEqual(afterStandalone.first { $0.key == "----:com.apple.iTunes:Media" }?.value, "Vinyl")

            // Combined Year + Media edit is rejected before Done, never duplicating uppercase MEDIA.
            let combinedFile = try await pipeline.loadAudioFile(at: url, id: UUID())
            let combinedStore = MetadataEditorStore(metadataPipeline: pipeline)
            combinedStore.present(targetFiles: [combinedFile])
            try await waitUntilLoaded(combinedStore)

            XCTAssertEqual(combinedStore.addField(key: "YEAR", values: ["2042"]), .applied)
            combinedStore.selectedRowIDs = [mediaRowID]
            let combinedEdit = try XCTUnwrap(combinedStore.makeEditFieldContext())
            XCTAssertEqual(
                combinedStore.commitFieldEntry(combinedEdit, typedKey: "", values: ["Tape"]),
                .rejected(.mp4CannotCombineCollidingEditWithRawKeys(["MEDIA"]))
            )
            XCTAssertEqual(combinedStore.draftPropertyMaps[combinedFile.id]?[yearDraftKey], ["2042"])
            XCTAssertEqual(combinedStore.draftPropertyMaps[combinedFile.id]?["MEDIA"], ["Vinyl"])

            // Saving the preceding Year-only draft succeeds and preserves exact mixed-case Media.
            try await save(combinedStore, files: [combinedFile])
            let afterYear = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(afterYear.first { $0.key == "©day" }?.value, "2042")
            XCTAssertEqual(afterYear.first { $0.key == "----:com.apple.iTunes:DATE" }?.value, "2008-03-04")
            XCTAssertEqual(afterYear.filter { $0.key.lowercased() == "----:com.apple.itunes:media" }.map(\.key), ["----:com.apple.iTunes:Media"])
            XCTAssertEqual(afterYear.first { $0.key == "----:com.apple.iTunes:Media" }?.value, "Vinyl")
        }

        // Case 2: Exact canonical uppercase ----:com.apple.iTunes:MEDIA + Year saves atomically.
        do {
            let url = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(
                .init(fields: [.year: .remove, .standaloneDate: .text("2008-03-04"), .mediaType: .text("CD")]),
                to: url
            )
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            XCTAssertEqual(store.addField(key: "YEAR", values: ["2042"]), .applied)
            store.selectedRowIDs = [mediaRowID]
            let mediaEdit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(store.commitFieldEntry(mediaEdit, typedKey: "", values: ["Vinyl"]), .applied)
            try await save(store, files: [file])

            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©day" }?.value, "2042")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:DATE" }?.value, "2008-03-04")
            XCTAssertEqual(atoms.filter { $0.key.lowercased() == "----:com.apple.itunes:media" }.map(\.key), ["----:com.apple.iTunes:MEDIA"])
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:MEDIA" }?.value, "Vinyl")
        }

        // Case 3: Native 15-field ©pub alongside legacy ----:com.apple.iTunes:LABEL cannot promote
        // into applyMetadataPatch because the package cleans up legacy F(LABEL) on semantic writes.
        do {
            let url = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(
                .init(fields: [.year: .remove, .standaloneDate: .text("2008-03-04"), .publisher: .text("Native Pub")]),
                to: url
            )
            try TagLibMetadataManager.writeStructuredMetadataWithVerification(
                .init(mp4Atoms: [.init(key: "----:com.apple.iTunes:LABEL", type: "stringList", value: "Legacy Label", values: ["Legacy Label"])]),
                to: url
            )
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let pubDraftKey = MetadataEditorDraftKey.native("©pub")
            let pubRowID = MetadataEditorRow.ID(key: pubDraftKey, format: "mp4")

            XCTAssertEqual(store.addField(key: "YEAR", values: ["2042"]), .applied)
            store.selectedRowIDs = [pubRowID]
            let pubEdit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(
                store.commitFieldEntry(pubEdit, typedKey: "", values: ["Updated Pub"]),
                .rejected(.mp4CannotCombineCollidingEditWithRawKeys([pubDraftKey]))
            )
            XCTAssertEqual(store.draftPropertyMaps[file.id]?[pubDraftKey], ["Native Pub"])

            // Editing ©pub alone through applyMP4MetadataEditorPatch preserves ----:com.apple.iTunes:LABEL.
            store.discardChanges()
            store.selectedRowIDs = [pubRowID]
            let standalonePubEdit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(store.commitFieldEntry(standalonePubEdit, typedKey: "", values: ["Updated Pub"]), .applied)
            try await save(store, files: [file])

            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©pub" }?.value, "Updated Pub")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:LABEL" }?.value, "Legacy Label")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:DATE" }?.value, "2008-03-04")
        }
    }

    @MainActor
    func testMP4DeleteFieldPreflightsIncompatibleCombinationsAndPreservesDraft() async throws {
        let yearDraftKey = MetadataEditorDraftKey.MP4StorageKey.year.draftKey
        let yearRowID = MetadataEditorRow.ID(key: yearDraftKey, format: "mp4")
        let customRowID = MetadataEditorRow.ID(key: "X-CUSTOM-MP4", format: "mp4")

        // Case 1: Standalone Date (no Year) + X-CUSTOM-MP4. Add Year, then Delete Field on X-CUSTOM-MP4
        // must be rejected at the point of deletion with feedback and the preceding draft preserved.
        let url = try makeDisposableFixture("m4a")
        _ = try TagLibMetadataManager.applyMetadataPatch(
            .init(fields: [.year: .remove, .standaloneDate: .text("2008-03-04")]),
            to: url
        )
        try seed(["X-CUSTOM-MP4": ["Keep Custom"]], at: url)

        do {
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            XCTAssertEqual(store.addField(key: "YEAR", values: ["2042"]), .applied)
            XCTAssertNil(store.draftActionErrorMessage)
            let beforeGeneration = store.draftGeneration

            store.selectedRowIDs = [customRowID]
            let deleteOutcome = store.deleteSelectedField()
            XCTAssertEqual(deleteOutcome, .rejected(.mp4CannotCombineCollidingEditWithRawKeys(["X-CUSTOM-MP4"])))
            XCTAssertEqual(store.draftGeneration, beforeGeneration)
            XCTAssertNotNil(store.draftActionErrorMessage)
            XCTAssertTrue(store.draftActionErrorMessage?.contains("X-CUSTOM-MP4") == true)
            XCTAssertEqual(store.draftPropertyMaps[file.id]?["X-CUSTOM-MP4"], ["Keep Custom"])
            XCTAssertEqual(store.draftPropertyMaps[file.id]?[yearDraftKey], ["2042"])
            XCTAssertTrue(store.rows.contains { $0.id == customRowID })

            // Saving the preceding Year-only draft clears the error and preserves X-CUSTOM-MP4 and Date on disk.
            try await save(store, files: [file])
            XCTAssertNil(store.draftActionErrorMessage)
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©day" }?.value, "2042")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:DATE" }?.value, "2008-03-04")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:X-CUSTOM-MP4" }?.value, "Keep Custom")
        }

        // Case 2: Reverse order on the file now holding both ©day and F(DATE): deleting X-CUSTOM-MP4 succeeds,
        // then deleting Year in the same draft is rejected at the point of deletion with feedback and draft preserved.
        do {
            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            store.selectedRowIDs = [customRowID]
            XCTAssertEqual(store.deleteSelectedField(), .applied)
            XCTAssertNil(store.draftActionErrorMessage)
            XCTAssertNil(store.draftPropertyMaps[file.id]?["X-CUSTOM-MP4"])

            let beforeGeneration = store.draftGeneration
            XCTAssertEqual(
                store.deleteRows([yearRowID]),
                .rejected(.mp4CannotCombineCollidingEditWithRawKeys(["X-CUSTOM-MP4"]))
            )
            XCTAssertEqual(store.draftGeneration, beforeGeneration)
            XCTAssertNotNil(store.draftActionErrorMessage)
            XCTAssertEqual(store.draftPropertyMaps[file.id]?[yearDraftKey], ["2042"])
            XCTAssertNil(store.draftPropertyMaps[file.id]?["X-CUSTOM-MP4"])

            // Saving the preceding X-CUSTOM-MP4 deletion succeeds and preserves both Year and Date.
            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertNil(atoms.first { $0.key == "----:com.apple.iTunes:X-CUSTOM-MP4" })
            XCTAssertEqual(atoms.first { $0.key == "©day" }?.value, "2042")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:DATE" }?.value, "2008-03-04")
        }

        // Case 3: Deleting mixed-case Media or Title (with coexisting F(TITLE)) after adding Year is also
        // rejected at the point of deletion, leaving both the draft and the disk bytes unchanged.
        do {
            let aliasURL = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(
                .init(fields: [.year: .remove, .standaloneDate: .text("2008-03-04"), .title: .text("Native Title"), .mediaType: .remove]),
                to: aliasURL
            )
            try TagLibMetadataManager.writeStructuredMetadataWithVerification(
                .init(mp4Atoms: [
                    .init(key: "----:com.apple.iTunes:TITLE", type: "stringList", value: "Freeform Title", values: ["Freeform Title"]),
                    .init(key: "----:com.apple.iTunes:Media", type: "stringList", value: "CD", values: ["CD"]),
                ]),
                to: aliasURL
            )
            let beforeBytes = try Data(contentsOf: aliasURL)

            let file = try await pipeline.loadAudioFile(at: aliasURL, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            XCTAssertEqual(store.addField(key: "YEAR", values: ["2042"]), .applied)
            XCTAssertEqual(
                store.deleteRows([.init(key: "MEDIA", format: nil)]),
                .rejected(.mp4CannotCombineCollidingEditWithRawKeys(["MEDIA"]))
            )
            XCTAssertNotNil(store.draftActionErrorMessage)
            XCTAssertEqual(store.draftPropertyMaps[file.id]?["MEDIA"], ["CD"])

            XCTAssertEqual(
                store.deleteRows([.init(key: "TITLE", format: nil)]),
                .rejected(.mp4CannotCombineCollidingEditWithRawKeys(["TITLE"]))
            )
            XCTAssertNotNil(store.draftActionErrorMessage)
            XCTAssertEqual(store.draftPropertyMaps[file.id]?["TITLE"], ["Native Title"])
            XCTAssertEqual(try Data(contentsOf: aliasURL), beforeBytes)
        }
    }

    @MainActor
    func testMP4ContentGroupAddAndDeletePreserveLegacyContentGroupFreeform() async throws {
        let cgDraftKey = MetadataEditorDraftKey.MP4StorageKey.contentGroup.draftKey
        let cgRowID = MetadataEditorRow.ID(key: cgDraftKey, format: "mp4")
        let groupingDraftKey = MetadataEditorDraftKey.MP4StorageKey.canonicalGrouping.draftKey

        // Control case: legacy CONTENTGROUP freeform without GROUPING creates ©grp and preserves CONTENTGROUP.
        do {
            let url = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(
                .init(fields: [.contentGroup: .remove, .grouping: .remove]),
                to: url
            )
            try TagLibMetadataManager.writeStructuredMetadataWithVerification(
                .init(mp4Atoms: [
                    .init(key: "----:com.apple.iTunes:CONTENTGROUP", type: "stringList", value: "Keep legacy", values: ["Keep legacy"]),
                ]),
                to: url
            )

            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            XCTAssertEqual(store.addField(key: "CONTENTGROUP", values: ["New value"]), .applied)
            XCTAssertEqual(store.draftPropertyMaps[file.id]?[cgDraftKey], ["New value"])
            XCTAssertEqual(store.draftPropertyMaps[file.id]?["CONTENTGROUP"], ["Keep legacy"])

            try await save(store, files: [file])
            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©grp" }?.value, "New value")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:CONTENTGROUP" }?.value, "Keep legacy")
            XCTAssertNil(atoms.first { $0.key == "----:com.apple.iTunes:GROUPING" })
        }

        // Blocker case: legacy CONTENTGROUP (or ContentGroup) + GROUPING with ©grp absent must reject
        // Add Content Group before mutating the draft or reaching Done, preserving both freeforms.
        for legacyDescription in ["CONTENTGROUP", "ContentGroup"] {
            let legacyAtomKey = "----:com.apple.iTunes:\(legacyDescription)"
            let url = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(
                .init(fields: [.contentGroup: .remove, .grouping: .text("Keep Grouping")]),
                to: url
            )
            try TagLibMetadataManager.writeStructuredMetadataWithVerification(
                .init(mp4Atoms: [
                    .init(key: legacyAtomKey, type: "stringList", value: "Keep legacy", values: ["Keep legacy"]),
                ]),
                to: url
            )
            let beforeBytes = try Data(contentsOf: url)

            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            let beforeGeneration = store.draftGeneration
            XCTAssertEqual(
                store.addField(key: "CONTENTGROUP", values: ["New value"]),
                .rejected(.mp4SemanticWriteWouldModifyExistingAtom(field: .contentGroup, atomKey: legacyAtomKey))
            )
            XCTAssertEqual(store.draftGeneration, beforeGeneration)
            XCTAssertFalse(store.hasUnsavedChanges)
            XCTAssertNil(store.draftPropertyMaps[file.id]?[cgDraftKey])
            XCTAssertEqual(store.draftPropertyMaps[file.id]?[groupingDraftKey], ["Keep Grouping"])
            XCTAssertEqual(try Data(contentsOf: url), beforeBytes)
        }

        // Existing ©grp + GROUPING + legacy CONTENTGROUP: editing ©grp alone uses the raw route and preserves
        // both freeforms, whereas deleting ©grp requires semantic write and is rejected before mutating the draft.
        do {
            let url = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(
                .init(fields: [.contentGroup: .text("Original CG"), .grouping: .text("Keep Grouping")]),
                to: url
            )
            try TagLibMetadataManager.writeStructuredMetadataWithVerification(
                .init(mp4Atoms: [
                    .init(key: "----:com.apple.iTunes:CONTENTGROUP", type: "stringList", value: "Keep legacy", values: ["Keep legacy"]),
                ]),
                to: url
            )

            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            // Deleting ©grp is blocked at the point of deletion with feedback.
            store.selectedRowIDs = [cgRowID]
            let beforeGeneration = store.draftGeneration
            XCTAssertEqual(
                store.deleteSelectedField(),
                .rejected(.mp4SemanticWriteWouldModifyExistingAtom(
                    field: .contentGroup,
                    atomKey: "----:com.apple.iTunes:CONTENTGROUP"
                ))
            )
            XCTAssertEqual(store.draftGeneration, beforeGeneration)
            XCTAssertNotNil(store.draftActionErrorMessage)
            XCTAssertTrue(store.draftActionErrorMessage?.contains("----:com.apple.iTunes:CONTENTGROUP") == true)
            XCTAssertEqual(store.draftPropertyMaps[file.id]?[cgDraftKey], ["Original CG"])

            // Editing ©grp alone still succeeds via the non-colliding raw route and preserves both freeforms.
            let cgEdit = try XCTUnwrap(store.makeEditFieldContext())
            XCTAssertEqual(store.commitFieldEntry(cgEdit, typedKey: "", values: ["Updated CG"]), .applied)
            XCTAssertNil(store.draftActionErrorMessage)
            try await save(store, files: [file])

            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©grp" }?.value, "Updated CG")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:GROUPING" }?.value, "Keep Grouping")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:CONTENTGROUP" }?.value, "Keep legacy")
        }

        // Unrelated space-separated freeform "Content Group" + GROUPING still allows adding ©grp and preserves both.
        do {
            let url = try makeDisposableFixture("m4a")
            _ = try TagLibMetadataManager.applyMetadataPatch(
                .init(fields: [.contentGroup: .remove, .grouping: .text("Keep Grouping")]),
                to: url
            )
            try TagLibMetadataManager.writeStructuredMetadataWithVerification(
                .init(mp4Atoms: [
                    .init(key: "----:com.apple.iTunes:Content Group", type: "stringList", value: "Space alias", values: ["Space alias"]),
                ]),
                to: url
            )

            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let store = MetadataEditorStore(metadataPipeline: pipeline)
            store.present(targetFiles: [file])
            try await waitUntilLoaded(store)

            XCTAssertEqual(store.addField(key: "CONTENTGROUP", values: ["New value"]), .applied)
            try await save(store, files: [file])

            let atoms = try TagLibMetadataManager.readSnapshot(from: url).structured.mp4Atoms
            XCTAssertEqual(atoms.first { $0.key == "©grp" }?.value, "New value")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:GROUPING" }?.value, "Keep Grouping")
            XCTAssertEqual(atoms.first { $0.key == "----:com.apple.iTunes:Content Group" }?.value, "Space alias")
        }
    }

    // MARK: - Helpers

    /// Walks the fixture's small 32-bit ilst boxes independently of TagLib.
    private func mp4ItemBytes(at url: URL) throws -> [Data] {
        let bytes = try Data(contentsOf: url)
        let ilst = try XCTUnwrap(bytes.range(of: Data("ilst".utf8)))
        func size(at start: Int) -> Int {
            bytes[start..<(start + 4)].reduce(0) { ($0 << 8) | Int($1) }
        }
        let start = ilst.lowerBound - 4
        guard start >= 0, size(at: start) >= 8, size(at: start) <= bytes.count - start else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let end = start + size(at: start)
        var offset = ilst.upperBound
        var items: [Data] = []
        while offset < end {
            guard end - offset >= 8 else { throw CocoaError(.fileReadCorruptFile) }
            let count = size(at: offset)
            guard count >= 8, count <= end - offset else { throw CocoaError(.fileReadCorruptFile) }
            items.append(bytes.subdata(in: offset..<(offset + count)))
            offset += count
        }
        return items
    }

    private func makeDisposableFixture(_ fileExtension: String) throws -> URL {
        let url = try MetadataTestTokens.makeFixtureCopy(fileExtension: fileExtension)
        addTeardownBlock { MetadataTestTokens.removeFixtureCopy(at: url) }
        return url
    }

    @MainActor
    private func save(_ store: MetadataEditorStore, files: [AudioFile]) async throws {
        let request = try XCTUnwrap(store.startApply())
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: pipeline, writableFixtures: files)
        viewModel.mergeQuickImportFiles(files)
        let outcome = await viewModel.applyRawMetadataApplyRequest(request)
        XCTAssertTrue(outcome.failedTargetIDs.isEmpty, "Failed file IDs: \(outcome.failedTargetIDs)")
        XCTAssertEqual(outcome.succeededTargetIDs, Set(files.map(\.id)))
    }

    @MainActor
    private func seed(_ values: RawMetadataValueMap, at url: URL) throws {
        _ = try TagLibMetadataManager.applyRawMetadataPatch(
            RawMetadataPatch(valuesToSet: values),
            to: url
        )
    }

    @MainActor
    private func writeExternalChangeInPlace(_ values: RawMetadataValueMap, at url: URL) throws {
        let scratch = url.deletingLastPathComponent()
            .appendingPathComponent("external-\(UUID().uuidString).\(url.pathExtension)")
        try FileManager.default.copyItem(at: url, to: scratch)
        defer { try? FileManager.default.removeItem(at: scratch) }
        _ = try TagLibMetadataManager.applyRawMetadataPatch(
            RawMetadataPatch(valuesToSet: values),
            to: scratch
        )
        let bytes = try Data(contentsOf: scratch)
        let handle = try FileHandle(forUpdating: url)
        defer { try? handle.close() }
        try handle.truncate(atOffset: 0)
        try handle.write(contentsOf: bytes)
        try handle.synchronize()
    }

    @MainActor
    private func waitUntilLoaded(
        _ store: MetadataEditorStore,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async throws {
        let deadline = Date().addingTimeInterval(5)
        while store.isLoading && Date() < deadline {
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        XCTAssertFalse(store.isLoading, "Timed out waiting for Metadata Editor load", file: file, line: line)
        XCTAssertNil(store.loadErrorMessage, file: file, line: line)
    }
}

private nonisolated final class CountingRawPatchPipeline: AudioMetadataPipeline, @unchecked Sendable {
    private let base = TagLibAudioMetadataPipeline()
    private let lock = NSLock()
    private var writeCount = 0
    private var lastError: (any Error)?

    var rawWriteCallCount: Int {
        lock.withLock { writeCount }
    }

    var lastRawWriteError: (any Error)? {
        lock.withLock { lastError }
    }

    nonisolated func loadAudioFile(at url: URL, id: UUID) async throws -> AudioFile {
        try await base.loadAudioFile(at: url, id: id)
    }

    nonisolated func rawMetadataDumpText(for url: URL) -> String? {
        base.rawMetadataDumpText(for: url)
    }

    nonisolated func rawMetadataValueMap(for url: URL) throws -> RawMetadataValueMap {
        try base.rawMetadataValueMap(for: url)
    }

    nonisolated func metadataFileVersion(at url: URL) throws -> MetadataFileVersion {
        try base.metadataFileVersion(at: url)
    }

    nonisolated func conflictSnapshot(for url: URL) throws -> MetadataSnapshot {
        try base.conflictSnapshot(for: url)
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
        lock.withLock {
            writeCount += 1
            lastError = nil
        }
        do {
            return try base.writeRawMetadataPatch(patch, to: url, expectedVersion: expectedVersion)
        } catch {
            lock.withLock { lastError = error }
            throw error
        }
    }

    nonisolated func eraseAllMetadata(
        at url: URL,
        expectedVersion: MetadataFileVersion?
    ) throws -> AudioMetadataWriteResult {
        try base.eraseAllMetadata(at: url, expectedVersion: expectedVersion)
    }
}
#endif
