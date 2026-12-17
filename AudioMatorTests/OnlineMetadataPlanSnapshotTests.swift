import Foundation
import XCTest
import TagLibAudioMetadata
@testable import AudioMator

#if os(macOS)
nonisolated final class OnlineMetadataPlanSnapshotTests: XCTestCase {
    @MainActor
    func testMusicBrainzDetailBuildsPresentationOutsideTheSwiftUIBody() throws {
        let repositoryURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let source = try String(
            contentsOf: repositoryURL.appendingPathComponent(
                "AudioMator/Features/MusicBrainzBrowser/Views/MusicBrainzMetadataDetailView.swift"
            ),
            encoding: .utf8
        )

        XCTAssertTrue(source.contains("operationName: String(localized: \"Preparing the MusicBrainz match preview\")"))
        XCTAssertTrue(source.contains("MusicBrainzMetadataComparisonBuilder.presentation("))
        XCTAssertFalse(source.contains("resolvedSelectionPreview"))
        XCTAssertFalse(source.contains("preview.matchedAssignments.map { assignment in"))
        XCTAssertFalse(source.contains("recordingPreloadProgress"))
    }

    @MainActor
    func testMusicBrainzNetworkParsingAndRankingStayOffTheMainActor() throws {
        let repositoryURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let expectedDeclarations = [
            (
                "AudioMator/Infrastructure/MusicBrainz/MusicBrainzClient.swift",
                [
                    "nonisolated protocol MusicBrainzBrowserClient",
                    "nonisolated struct MusicBrainzClient",
                    "private nonisolated struct MusicBrainzRecordingLookupDTO",
                    "private nonisolated struct MusicBrainzReleaseLookupDTO"
                ]
            ),
            (
                "AudioMator/Infrastructure/MusicBrainz/MusicBrainzSearchQuery.swift",
                ["nonisolated struct MusicBrainzSearchQuery"]
            ),
            (
                "AudioMator/Infrastructure/MusicBrainz/MusicBrainzMatching.swift",
                ["nonisolated enum MusicBrainzResultRanker"]
            ),
            (
                "AudioMator/Infrastructure/MusicBrainz/MusicBrainzProviderLuceneQueryBuilder.swift",
                ["nonisolated enum MusicBrainzProviderLuceneQueryBuilder"]
            )
        ]

        for (sourcePath, declarations) in expectedDeclarations {
            let source = try String(
                contentsOf: repositoryURL.appendingPathComponent(sourcePath),
                encoding: .utf8
            )
            for declaration in declarations {
                XCTAssertTrue(source.contains(declaration), "\(sourcePath): \(declaration)")
            }
        }
    }

    @MainActor
    func testWorkbenchViewsApplyTheDisplayedPlanInsteadOfReadingStorePlanAgain() throws {
        let repositoryURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let sourcePaths = [
            "AudioMator/Features/iTunesBrowser/Views/iTunesTaggingWorkbenchView.swift",
            "AudioMator/Features/MusicBrainzBrowser/Views/MusicBrainzTaggingWorkbenchView.swift"
        ]

        for sourcePath in sourcePaths {
            let source = try String(
                contentsOf: repositoryURL.appendingPathComponent(sourcePath),
                encoding: .utf8
            )
            XCTAssertTrue(source.contains("applyTags(plan: plan)"), sourcePath)
            XCTAssertFalse(source.contains("let entries = store.plan.writeEntries"), sourcePath)
        }
    }

    @MainActor
    func testITunesLinkParserAcceptsCanonicalAndLegacyAlbumLinks() throws {
        XCTAssertEqual(
            try iTunesLinkParser.parse("https://music.apple.com/us/album/album-name/1440833098"),
            .album(1440833098)
        )
        XCTAssertEqual(
            try iTunesLinkParser.parse("https://music.apple.com/us/album/album-name/1440833098?i=1440833100"),
            .track(1440833100)
        )
        XCTAssertEqual(
            try iTunesLinkParser.parse("music.apple.com/us/album/album-name/id1440833098"),
            .album(1440833098)
        )
        XCTAssertEqual(try iTunesLinkParser.parse("1440833098"), .album(1440833098))
    }

    @MainActor
    func testiTunesWorkbenchStoreKeepsCapturedPlanIndependentFromLaterSelections() throws {
        let fileID = UUID()
        let fingerprint = syntheticFingerprint(path: "/tmp/itunes-store.mp3")
        let file = AudioFileTestFactory.make(
            id: fileID,
            url: URL(fileURLWithPath: fingerprint.normalizedPath),
            title: "Local",
            fileFingerprint: fingerprint
        )
        let input = makeiTunesInput(id: fileID.uuidString)
        let track = makeiTunesTrack(title: "Remote")
        let detail = makeiTunesDetail(track: track)
        let preview = iTunesAlbumMatchPreview(
            totalSelectedFiles: 1,
            matchedAssignments: [
                iTunesAlbumMatchAssignment(
                    id: "assignment",
                    file: input,
                    track: track,
                    score: 1,
                    reason: "test"
                )
            ],
            unmatchedFiles: [],
            unassignedTracks: [],
            overallScore: 1
        )
        let store = iTunesTaggingWorkbenchStore(
            detail: detail,
            preview: preview,
            loadedFiles: [file]
        )

        let displayedPlan = store.plan
        store.setFieldSelected(false, for: .title)

        XCTAssertEqual(displayedPlan.writeEntries.first?.values[.title], "Remote")
        XCTAssertEqual(displayedPlan.writeEntries.first?.expectedFileFingerprint, fingerprint)
        XCTAssertNil(store.plan.writeEntries.first?.values[.title])
    }

    @MainActor
    func testiTunesMissingExplicitnessDoesNotScheduleAdvisoryClear() throws {
        let fileID = UUID()
        let fingerprint = syntheticFingerprint(path: "/tmp/itunes-explicit.mp3")
        let file = AudioFileTestFactory.make(
            id: fileID,
            url: URL(fileURLWithPath: fingerprint.normalizedPath),
            title: "Local",
            contentAdvisory: .explicit,
            fileFingerprint: fingerprint
        )
        let input = makeiTunesInput(id: fileID.uuidString)
        let track = makeiTunesTrack(
            title: "Remote",
            trackExplicitness: "",
            collectionExplicitness: ""
        )
        let detail = makeiTunesDetail(
            track: track,
            collectionExplicitness: ""
        )
        let preview = iTunesAlbumMatchPreview(
            totalSelectedFiles: 1,
            matchedAssignments: [
                iTunesAlbumMatchAssignment(
                    id: "assignment",
                    file: input,
                    track: track,
                    score: 1,
                    reason: "test"
                )
            ],
            unmatchedFiles: [],
            unassignedTracks: [],
            overallScore: 1
        )
        let store = iTunesTaggingWorkbenchStore(
            detail: detail,
            preview: preview,
            loadedFiles: [file]
        )

        XCTAssertNil(store.plan.writeEntries.first?.values[.isExplicit])
    }

    @MainActor
    func testMusicBrainzWorkbenchStoreKeepsCapturedPlanIndependentFromLaterSelections() throws {
        let fileID = UUID()
        let fingerprint = syntheticFingerprint(path: "/tmp/musicbrainz-store.flac")
        let file = AudioFileTestFactory.make(
            id: fileID,
            url: URL(fileURLWithPath: fingerprint.normalizedPath),
            title: "Local",
            fileFingerprint: fingerprint
        )
        let input = makeMusicBrainzInput(id: fileID.uuidString)
        let matchTrack = MusicBrainzReleaseMatchTrack(
            id: "track-id",
            mediumTitle: "",
            mediumFormat: "Digital Media",
            mediumPosition: 1,
            mediumTrackCount: 1,
            releaseMediumCount: 1,
            number: "1",
            title: "Remote",
            artistCredit: "Artist",
            durationMilliseconds: nil,
            recordingID: "",
            isrcs: []
        )
        let release = makeMusicBrainzRelease()
        let preview = MusicBrainzReleaseMatchPreview(
            totalSelectedFiles: 1,
            matchedAssignments: [
                MusicBrainzReleaseMatchAssignment(
                    id: "assignment",
                    file: input,
                    track: matchTrack,
                    score: 1,
                    reason: "test"
                )
            ],
            unmatchedFiles: [],
            unassignedTracks: [],
            averageTrackScore: 1,
            overallScore: 1,
            selectionLooksMixed: false
        )
        let store = MusicBrainzTaggingWorkbenchStore(
            release: release,
            preview: preview,
            loadedFiles: [file],
            browserStore: MusicBrainzBrowserStore()
        )

        let displayedPlan = store.plan
        store.setFieldSelected(false, for: .title)

        XCTAssertEqual(displayedPlan.writeEntries.first?.values[.title], "Remote")
        XCTAssertEqual(displayedPlan.writeEntries.first?.expectedFileFingerprint, fingerprint)
        XCTAssertNil(store.plan.writeEntries.first?.values[.title])
    }

    @MainActor
    func testMusicBrainzSingleRecordingPreviewCreatesApplyPlanForTrackModeResult() throws {
        let fileID = UUID()
        let fingerprint = syntheticFingerprint(path: "/tmp/musicbrainz-track-mode.flac")
        let file = AudioFileTestFactory.make(
            id: fileID,
            url: URL(fileURLWithPath: fingerprint.normalizedPath),
            title: "Wrong Local Title",
            track: 0,
            fileFingerprint: fingerprint
        )
        let input = makeMusicBrainzInput(id: fileID.uuidString)
        let release = makeMusicBrainzRelease(trackID: "release-track-id", recordingID: "recording-id")
        let preview = try XCTUnwrap(
            MusicBrainzTaggingPreviewBuilder.makeSingleTrackPreview(
                file: input,
                release: release,
                recordingID: "recording-id"
            )
        )
        let store = MusicBrainzTaggingWorkbenchStore(
            release: release,
            preview: preview,
            loadedFiles: [file],
            browserStore: MusicBrainzBrowserStore()
        )

        let entry = try XCTUnwrap(store.plan.writeEntries.first)

        XCTAssertEqual(entry.fileID, fileID)
        XCTAssertEqual(entry.values[.title], "Remote")
        XCTAssertEqual(entry.values[.trackNumber], "1")
        XCTAssertEqual(entry.values[.musicBrainzTrackID], "recording-id")
        XCTAssertEqual(entry.expectedFileFingerprint, fingerprint)
    }

    @MainActor
    func testMusicBrainzWorkbenchWritesRecordingUUIDToNativeTagsAcrossFLACM4AAndMP3() async throws {
        let recordingUUID = "22222222-2222-4222-8222-222222222222"
        let releaseTrackUUID = "33333333-3333-4333-8333-333333333333"
        let releaseUUID = "11111111-1111-4111-8111-111111111111"
        let bundle = Bundle(for: Self.self)
        let pipeline = TagLibAudioMetadataPipeline()
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorMBTrackID-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: directory) }

        for ext in ["flac", "m4a", "mp3"] {
            let source = try XCTUnwrap(
                bundle.url(forResource: "testAudioFile", withExtension: ext, subdirectory: "Fixtures/Audio")
                    ?? bundle.url(forResource: "testAudioFile", withExtension: ext)
            )
            let url = directory.appendingPathComponent("sample.\(ext)")
            try FileManager.default.copyItem(at: source, to: url)

            let file = try await pipeline.loadAudioFile(at: url, id: UUID())
            let input = makeMusicBrainzInput(id: file.id.uuidString)
            let release = makeMusicBrainzRelease(
                id: releaseUUID,
                trackID: releaseTrackUUID,
                trackNumber: "1",
                recordingID: recordingUUID
            )
            let preview = try XCTUnwrap(
                MusicBrainzTaggingPreviewBuilder.makeSingleTrackPreview(
                    file: input,
                    release: release,
                    recordingID: recordingUUID
                )
            )
            let store = MusicBrainzTaggingWorkbenchStore(
                release: release,
                preview: preview,
                loadedFiles: [file],
                browserStore: MusicBrainzBrowserStore()
            )

            let entry = try XCTUnwrap(store.plan.writeEntries.first)
            XCTAssertEqual(entry.values[.musicBrainzTrackID], recordingUUID, "Expected recording UUID for .\(ext)")

            let write = try XCTUnwrap(entry.reviewedWrite)
            guard case .semantic(let payload) = write.intent else {
                return XCTFail("Expected semantic write payload for .\(ext)")
            }
            _ = try pipeline.writeMetadata(payload, to: url, expectedVersion: file.metadataFileVersion)

            let reloaded = try await pipeline.loadAudioFile(at: url, id: file.id)
            XCTAssertEqual(reloaded.musicBrainzTrackID, recordingUUID, "Reloaded recording UUID mismatch for .\(ext)")

            let rawFileData = try Data(contentsOf: url)
            XCTAssertFalse(
                rawFileData.range(of: Data(releaseTrackUUID.utf8)) != nil,
                "Release track UUID must not appear in written .\(ext) bytes"
            )

            let snapshot = try TagLibMetadataManager.readSnapshot(from: url, includingAudioContent: false)
            switch ext {
            case "flac":
                let prop = snapshot.raw.properties.first { $0.key.uppercased() == "MUSICBRAINZ_TRACKID" }
                XCTAssertEqual(prop?.values.isEmpty == false ? prop?.values : prop.map { [$0.value] }, [recordingUUID])
                XCTAssertTrue(rawFileData.range(of: Data("MUSICBRAINZ_TRACKID=\(recordingUUID)".utf8)) != nil)
            case "m4a":
                let atom = snapshot.structured.mp4Atoms.first {
                    $0.key.caseInsensitiveCompare("----:com.apple.iTunes:MusicBrainz Track Id") == .orderedSame
                }
                XCTAssertEqual(atom?.values, [recordingUUID])
                XCTAssertTrue(rawFileData.range(of: Data(recordingUUID.utf8)) != nil)
            case "mp3":
                let ufid = snapshot.structured.id3v2Frames.first {
                    $0.frameID == "UFID" && $0.owner == "http://musicbrainz.org"
                }
                XCTAssertNotNil(ufid)
                let expectedUFIDPayload = Data("http://musicbrainz.org".utf8) + Data([0]) + Data(recordingUUID.utf8)
                XCTAssertTrue(
                    rawFileData.range(of: expectedUFIDPayload) != nil,
                    "Expected ID3v2 UFID payload for http://musicbrainz.org with recording UUID"
                )
            default:
                break
            }
        }
    }

    @MainActor
    func testMusicBrainzSingleRecordingPreviewCanMatchReleaseTrackByRecordingID() throws {
        let input = makeMusicBrainzInput(id: UUID().uuidString)
        let release = makeMusicBrainzRelease(recordingID: "recording-id")
        let preview = try XCTUnwrap(
            MusicBrainzTaggingPreviewBuilder.makeSingleTrackPreview(
                file: input,
                release: release,
                recordingID: "recording-id"
            )
        )

        XCTAssertEqual(preview.matchedAssignments.first?.track.id, "track-id")
        XCTAssertEqual(preview.matchedAssignments.first?.track.recordingID, "recording-id")
        XCTAssertEqual(preview.matchedAssignments.first?.reason, "selected MusicBrainz track")
    }

    @MainActor
    func testMusicBrainzSingleRecordingPreviewCanApplyRecordingOnlyFieldsWithoutReleasePosition() throws {
        let fileID = UUID()
        let fingerprint = syntheticFingerprint(path: "/tmp/musicbrainz-recording-only.flac")
        let file = AudioFileTestFactory.make(
            id: fileID,
            url: URL(fileURLWithPath: fingerprint.normalizedPath),
            title: "Wrong Local Title",
            fileFingerprint: fingerprint
        )
        let input = makeMusicBrainzInput(id: fileID.uuidString)
        let release = makeMusicBrainzRelease(
            id: "",
            title: "",
            date: "2006-10-26",
            trackID: "recording-id",
            trackNumber: "",
            recordingID: "recording-id"
        )
        let preview = try XCTUnwrap(
            MusicBrainzTaggingPreviewBuilder.makeSingleTrackPreview(
                file: input,
                release: release,
                recordingID: "recording-id"
            )
        )
        let store = MusicBrainzTaggingWorkbenchStore(
            release: release,
            preview: preview,
            loadedFiles: [file],
            browserStore: MusicBrainzBrowserStore()
        )

        let entry = try XCTUnwrap(store.plan.writeEntries.first)

        XCTAssertEqual(entry.values[.title], "Remote")
        XCTAssertEqual(entry.values[.releaseDate], "2006-10-26")
        XCTAssertEqual(entry.values[.musicBrainzTrackID], "recording-id")
        XCTAssertNil(entry.values[.trackNumber])
        XCTAssertNil(entry.values[.trackTotal])
        XCTAssertNil(entry.values[.discNumber])
        XCTAssertNil(entry.values[.discTotal])
    }

    @MainActor
    func testMusicBrainzRecordingOnlyWorkbenchNeverFabricatesDiscOrTrackTotalsAndSurvivesPerReleaseFailure() async throws {
        let fileID = UUID()
        let fingerprint = syntheticFingerprint(path: "/tmp/disc2-recording.flac")
        let file = AudioFileTestFactory.make(
            id: fileID,
            url: URL(fileURLWithPath: fingerprint.normalizedPath),
            title: "Wrong Local Title",
            track: 3,
            trackTotal: 10,
            disc: 2,
            discTotal: 2,
            fileFingerprint: fingerprint
        )
        let input = makeMusicBrainzInput(id: fileID.uuidString)
        let failingRelease = MusicBrainzRecordingResult.Release(
            id: "broken-release",
            title: "Broken Release",
            date: "2020",
            country: "US",
            status: "Official"
        )
        let healthyRelease = MusicBrainzRecordingResult.Release(
            id: "healthy-release",
            title: "Healthy Release",
            date: "2021",
            country: "US",
            status: "Official"
        )
        let recording = MusicBrainzRecordingDetail(
            id: "recording-uuid",
            title: "Remote Recording",
            artistCredit: "Artist",
            disambiguation: "",
            firstReleaseDate: "2020-05-01",
            durationMilliseconds: 200_000,
            annotation: "",
            isrcs: [],
            genres: [],
            tags: [],
            rating: nil,
            releases: [failingRelease, healthyRelease],
            relationshipGroups: []
        )

        // 1) Failure on the first release falls through to the second release.
        let recoveredStoreRaw = try await MusicBrainzRecordingWorkbenchPreparation.prepare(
            for: recording,
            selectedFile: input,
            loadedFiles: [file],
            browserStore: MusicBrainzBrowserStore()
        ) { summary in
            if summary.id == "broken-release" {
                throw MusicBrainzClientError.requestFailed(statusCode: 503)
            }
            return makeMusicBrainzRelease(
                id: "healthy-release",
                title: "Healthy Release",
                trackID: "release-track-uuid",
                trackNumber: "4",
                recordingID: "recording-uuid"
            )
        }
        let recoveredStore = try XCTUnwrap(recoveredStoreRaw)
        XCTAssertFalse(recoveredStore.isRecordingOnly)
        XCTAssertEqual(recoveredStore.release.id, "healthy-release")
        XCTAssertEqual(recoveredStore.plan.writeEntries.first?.values[.trackNumber], "4")

        // 2) Failure on all releases falls back to recording-only without inventing Disc 1 or Total Tracks 1.
        let fallbackStoreRaw = try await MusicBrainzRecordingWorkbenchPreparation.prepare(
            for: recording,
            selectedFile: input,
            loadedFiles: [file],
            browserStore: MusicBrainzBrowserStore()
        ) { _ in
            throw MusicBrainzClientError.requestFailed(statusCode: 404)
        }
        let fallbackStore = try XCTUnwrap(fallbackStoreRaw)
        XCTAssertTrue(fallbackStore.isRecordingOnly)
        fallbackStore.setFieldSelected(true, for: .trackTotal)
        fallbackStore.setFieldSelected(true, for: .discNumber)
        fallbackStore.setFieldSelected(true, for: .discTotal)
        let entry = try XCTUnwrap(fallbackStore.plan.writeEntries.first)
        XCTAssertEqual(entry.values[.title], "Remote Recording")
        XCTAssertEqual(entry.values[.musicBrainzTrackID], "recording-uuid")
        XCTAssertNil(entry.values[.trackNumber])
        XCTAssertNil(entry.values[.trackTotal])
        XCTAssertNil(entry.values[.discNumber])
        XCTAssertNil(entry.values[.discTotal])

        // 3) Cancellation still propagates immediately instead of falling back.
        do {
            _ = try await MusicBrainzRecordingWorkbenchPreparation.prepare(
                for: recording,
                selectedFile: input,
                loadedFiles: [file],
                browserStore: MusicBrainzBrowserStore()
            ) { _ in
                throw CancellationError()
            }
            XCTFail("Expected CancellationError to propagate")
        } catch is CancellationError {
            // Expected
        }
    }

    @MainActor
    func testProviderWorkbenchesWriteCaseDiacriticAndSpacingCorrections() throws {
        let fileID = UUID()
        let fingerprint = syntheticFingerprint(path: "/tmp/diacritic.flac")
        let file = AudioFileTestFactory.make(
            id: fileID,
            url: URL(fileURLWithPath: fingerprint.normalizedPath),
            title: "cafe   song",
            artist: "Beyonce",
            album: "Album",
            fileFingerprint: fingerprint
        )

        // 1) MusicBrainz workbench
        let mbInput = makeMusicBrainzInput(id: fileID.uuidString)
        let mbRelease = MusicBrainzReleaseDetail(
            id: "rel-1",
            title: "Album",
            artistCredit: "Beyoncé",
            date: "2024",
            country: "US",
            status: "Official",
            barcode: "",
            packaging: "",
            asin: "",
            quality: "",
            language: "",
            script: "",
            annotation: "",
            genres: [],
            tags: [],
            releaseGroupTitle: "Album",
            releaseGroupID: "rg-1",
            releaseGroupPrimaryType: "Album",
            releaseGroupSecondaryTypes: [],
            labels: [],
            media: [
                MusicBrainzReleaseDetail.Medium(
                    id: "m-1",
                    title: "",
                    format: "Digital Media",
                    trackCount: 1,
                    discIDs: [],
                    tracks: [
                        MusicBrainzReleaseDetail.Medium.Track(
                            id: "t-1",
                            number: "1",
                            title: "Café Song",
                            artistCredit: "Beyoncé",
                            durationMilliseconds: nil,
                            recordingID: "rec-1",
                            isrcs: []
                        )
                    ]
                )
            ],
            selectionMatchPreview: nil
        )
        let mbPreview = try XCTUnwrap(
            MusicBrainzTaggingPreviewBuilder.makeSingleTrackPreview(
                file: mbInput,
                release: mbRelease,
                recordingID: "rec-1"
            )
        )
        let mbStore = MusicBrainzTaggingWorkbenchStore(
            release: mbRelease,
            preview: mbPreview,
            loadedFiles: [file],
            browserStore: MusicBrainzBrowserStore()
        )
        let mbRow = try XCTUnwrap(mbStore.plan.rows.first)
        let mbArtistChange = try XCTUnwrap(mbRow.changes.first { $0.field == .artist })
        let mbTitleChange = try XCTUnwrap(mbRow.changes.first { $0.field == .title })
        XCTAssertEqual(mbArtistChange.status, .different)
        XCTAssertTrue(mbArtistChange.willWrite)
        XCTAssertEqual(mbTitleChange.status, .different)
        XCTAssertTrue(mbTitleChange.willWrite)
        XCTAssertEqual(mbStore.plan.writeEntries.first?.values[.artist], "Beyoncé")
        XCTAssertEqual(mbStore.plan.writeEntries.first?.values[.title], "Café Song")

        // 2) iTunes workbench
        let itunesInput = makeiTunesInput(id: fileID.uuidString)
        let itunesTrack = iTunesTrackResult(
            trackID: 1001,
            collectionID: 2002,
            artistID: 3003,
            collectionArtistID: 3003,
            trackName: "Café Song",
            artistName: "Beyoncé",
            collectionArtistName: "Beyoncé",
            collectionName: "Album",
            trackNumber: 1,
            trackCount: 1,
            discNumber: 1,
            discCount: 1,
            durationMilliseconds: 180_000,
            releaseDate: "2024-01-01",
            primaryGenreName: "Pop",
            country: "USA",
            copyright: "",
            contentAdvisoryRating: "",
            kind: "song",
            wrapperType: "track",
            trackExplicitness: "",
            collectionExplicitness: "",
            trackViewURL: nil,
            collectionViewURL: nil,
            artistViewURL: nil
        )
        let itunesDetail = iTunesAlbumDetail(
            album: iTunesAlbumResult(
                collectionID: 2002,
                artistID: 3003,
                collectionArtistID: 3003,
                collectionName: "Album",
                artistName: "Beyoncé",
                collectionArtistName: "Beyoncé",
                trackCount: 1,
                releaseDate: "2024-01-01",
                primaryGenreName: "Pop",
                country: "USA",
                copyright: "",
                contentAdvisoryRating: "",
                collectionExplicitness: "",
                collectionViewURL: nil,
                artistViewURL: nil,
                selectionMatchPreview: nil,
                selectionMatchScore: nil
            ),
            tracks: [itunesTrack],
            selectionMatchPreview: nil
        )
        let itunesPreview = iTunesAlbumMatchPreview(
            totalSelectedFiles: 1,
            matchedAssignments: [
                iTunesAlbumMatchAssignment(
                    id: "\(itunesInput.id):\(itunesTrack.trackID)",
                    file: itunesInput,
                    track: itunesTrack,
                    score: 1,
                    reason: "matched"
                )
            ],
            unmatchedFiles: [],
            unassignedTracks: [],
            overallScore: 1
        )
        let itunesStore = iTunesTaggingWorkbenchStore(
            detail: itunesDetail,
            preview: itunesPreview,
            loadedFiles: [file]
        )
        let itunesRow = try XCTUnwrap(itunesStore.plan.rows.first)
        let itunesArtistChange = try XCTUnwrap(itunesRow.changes.first { $0.field == .artist })
        let itunesTitleChange = try XCTUnwrap(itunesRow.changes.first { $0.field == .title })
        XCTAssertEqual(itunesArtistChange.status, .different)
        XCTAssertTrue(itunesArtistChange.willWrite)
        XCTAssertEqual(itunesTitleChange.status, .different)
        XCTAssertTrue(itunesTitleChange.willWrite)
        XCTAssertEqual(itunesStore.plan.writeEntries.first?.values[.artist], "Beyoncé")
        XCTAssertEqual(itunesStore.plan.writeEntries.first?.values[.title], "Café Song")
    }

    @MainActor
    func testITunesSingleTrackHandoffPreservesOmittedTrackAndAlbumReviewAllowsManualAssignment() throws {
        let fileID = UUID()
        let fingerprint = syntheticFingerprint(path: "/tmp/late-track.flac")
        let file = AudioFileTestFactory.make(
            id: fileID,
            url: URL(fileURLWithPath: fingerprint.normalizedPath),
            title: "Local Title",
            artist: "Local Artist",
            fileFingerprint: fingerprint
        )
        let fileInput = makeiTunesInput(id: fileID.uuidString)

        let siblingTrack = iTunesTrackResult(
            trackID: 1001,
            collectionID: 2002,
            artistID: 3003,
            collectionArtistID: 3003,
            trackName: "Sibling Track",
            artistName: "Artist",
            collectionArtistName: "Artist",
            collectionName: "Big Box Set",
            trackNumber: 1,
            trackCount: 250,
            discNumber: 1,
            discCount: 10,
            durationMilliseconds: 180_000,
            releaseDate: "2024-01-01",
            primaryGenreName: "Pop",
            country: "USA",
            copyright: "",
            contentAdvisoryRating: "",
            kind: "song",
            wrapperType: "track",
            trackExplicitness: "",
            collectionExplicitness: "",
            trackViewURL: nil,
            collectionViewURL: nil,
            artistViewURL: nil
        )
        let omittedTargetTrack = iTunesTrackResult(
            trackID: 1544494392,
            collectionID: 2002,
            artistID: 3003,
            collectionArtistID: 3003,
            trackName: "Track 220",
            artistName: "Artist",
            collectionArtistName: "Artist",
            collectionName: "Big Box Set",
            trackNumber: 220,
            trackCount: 250,
            discNumber: 9,
            discCount: 10,
            durationMilliseconds: 200_000,
            releaseDate: "2024-01-01",
            primaryGenreName: "Pop",
            country: "USA",
            copyright: "",
            contentAdvisoryRating: "",
            kind: "song",
            wrapperType: "track",
            trackExplicitness: "",
            collectionExplicitness: "",
            trackViewURL: nil,
            collectionViewURL: nil,
            artistViewURL: nil
        )
        let partialAlbumDetail = iTunesAlbumDetail(
            album: iTunesAlbumResult(
                collectionID: 2002,
                artistID: 3003,
                collectionArtistID: 3003,
                collectionName: "Big Box Set",
                artistName: "Artist",
                collectionArtistName: "Artist",
                trackCount: 250,
                releaseDate: "2024-01-01",
                primaryGenreName: "Pop",
                country: "USA",
                copyright: "",
                contentAdvisoryRating: "",
                collectionExplicitness: "",
                collectionViewURL: nil,
                artistViewURL: nil,
                selectionMatchPreview: nil,
                selectionMatchScore: nil
            ),
            tracks: [siblingTrack],
            selectionMatchPreview: nil
        )

        // AM-053: Single-track handoff must merge the verified track into detail.tracks.
        let singleStore = iTunesTaggingWorkbenchStore.makeSingleTrackStore(
            selectedTrack: omittedTargetTrack,
            albumDetail: partialAlbumDetail,
            fileInput: fileInput,
            loadedFiles: [file]
        )
        XCTAssertTrue(singleStore.availableTracks.contains(where: { $0.trackID == omittedTargetTrack.trackID }))
        XCTAssertEqual(singleStore.assignments.first?.selectedTrackID, omittedTargetTrack.trackID)
        XCTAssertEqual(singleStore.plan.writeEntries.first?.values[.title], "Track 220")
        XCTAssertEqual(singleStore.plan.writeEntries.first?.values[.itunesCatalogID], "1544494392")

        // AM-054: Album review button is enabled when tracks exist even with zero auto matches.
        let zeroMatchPreview = iTunesAlbumMatchPreview(
            totalSelectedFiles: 1,
            matchedAssignments: [],
            unmatchedFiles: [fileInput],
            unassignedTracks: partialAlbumDetail.tracks,
            overallScore: 0
        )
        XCTAssertTrue(
            iTunesTaggingWorkbenchStore.canOpenAlbumReviewWorkbench(
                detail: partialAlbumDetail,
                preview: zeroMatchPreview
            )
        )
        let emptyTracksDetail = iTunesAlbumDetail(
            album: partialAlbumDetail.album,
            tracks: [],
            selectionMatchPreview: nil
        )
        XCTAssertFalse(
            iTunesTaggingWorkbenchStore.canOpenAlbumReviewWorkbench(
                detail: emptyTracksDetail,
                preview: zeroMatchPreview
            )
        )

        let manualStore = iTunesTaggingWorkbenchStore(
            detail: partialAlbumDetail,
            preview: zeroMatchPreview,
            loadedFiles: [file]
        )
        XCTAssertEqual(manualStore.assignments.count, 1)
        XCTAssertNil(manualStore.assignments.first?.selectedTrackID)
        manualStore.updateSelectedTrack(siblingTrack.trackID, for: fileInput.id)
        XCTAssertEqual(manualStore.plan.writeEntries.first?.values[.title], "Sibling Track")
    }

    @MainActor
    func testProviderPlansCaptureDisplayedValuesAndFileFingerprint() throws {
        let fixture = try TemporaryFingerprintFixture()
        defer { fixture.remove() }

        let fileID = UUID()
        let file = AudioFileTestFactory.make(
            id: fileID,
            url: fixture.fileURL,
            title: "Local",
            fileFingerprint: fixture.fingerprint
        )

        let iTunesPlan = iTunesTaggingPlan(rows: [
            iTunesTaggingPlanRow(
                fileInput: makeiTunesInput(id: fileID.uuidString),
                file: file,
                track: nil,
                changes: [
                    iTunesTaggingFieldChange(
                        field: .title,
                        localValue: "Local",
                        remoteValue: "Displayed iTunes Value",
                        status: .different,
                        willWrite: true
                    )
                ],
                issueMessage: nil
            )
        ])
        let musicBrainzPlan = MusicBrainzTaggingPlan(rows: [
            MusicBrainzTaggingPlanRow(
                fileInput: makeMusicBrainzInput(id: fileID.uuidString),
                file: file,
                track: nil,
                changes: [
                    MusicBrainzTaggingFieldChange(
                        field: .title,
                        localValue: "Local",
                        remoteValue: "Displayed MusicBrainz Value",
                        status: .different,
                        willWrite: true
                    )
                ],
                issueMessage: nil
            )
        ])

        let displayediTunesEntry = try XCTUnwrap(iTunesPlan.writeEntries.first)
        let displayedMusicBrainzEntry = try XCTUnwrap(musicBrainzPlan.writeEntries.first)

        XCTAssertEqual(displayediTunesEntry.values[.title], "Displayed iTunes Value")
        XCTAssertEqual(displayedMusicBrainzEntry.values[.title], "Displayed MusicBrainz Value")
        XCTAssertEqual(displayediTunesEntry.expectedFileFingerprint, fixture.fingerprint)
        XCTAssertEqual(displayedMusicBrainzEntry.expectedFileFingerprint, fixture.fingerprint)
    }

    @MainActor
    func testProviderApplyRejectsFileChangedAfterDisplayedPlan() async throws {
        let fixture = try TemporaryFingerprintFixture()
        defer { fixture.remove() }

        let fileID = UUID()
        let file = AudioFileTestFactory.make(
            id: fileID,
            url: fixture.fileURL,
            title: "Local",
            fileFingerprint: fixture.fingerprint
        )
        let pipeline = FingerprintRecordingMetadataPipeline(reloadedFile: file)
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: pipeline)
        viewModel.mergeQuickImportFiles([file])

        try Data(repeating: 0x42, count: 32).write(to: fixture.fileURL, options: .atomic)

        await viewModel.applyiTunesTaggingPlan([
            iTunesTaggingWriteEntry(
                file: file,
                values: [.title: "Displayed iTunes Value"]
            )
        ])

        XCTAssertEqual(pipeline.metadataWriteCount, 0)
        XCTAssertEqual(viewModel.files.first?.title, "Local")
    }

    private func makeiTunesInput(id: String) -> iTunesFileSearchInput {
        iTunesFileSearchInput(
            id: id,
            displayTitle: "Local",
            title: "Local",
            artist: "",
            albumArtist: "",
            album: "",
            trackNumber: "",
            discNumber: "",
            trackTotal: 0,
            durationMilliseconds: nil,
            releaseDate: "",
            barcode: "",
            itunesAlbumID: "",
            itunesArtistID: "",
            itunesCatalogID: ""
        )
    }

    private func makeMusicBrainzInput(id: String) -> MusicBrainzFileSearchInput {
        MusicBrainzFileSearchInput(
            id: id,
            displayTitle: "Local",
            title: "Local",
            artist: "",
            albumArtist: "",
            album: "",
            trackNumber: ""
        )
    }

    @MainActor
    private func makeiTunesTrack(
        title: String,
        trackExplicitness: String = "notExplicit",
        collectionExplicitness: String = "notExplicit"
    ) -> iTunesTrackResult {
        iTunesTrackResult(
            trackID: 300,
            collectionID: 100,
            artistID: 200,
            collectionArtistID: 201,
            trackName: title,
            artistName: "Artist",
            collectionArtistName: "Artist",
            collectionName: "Album",
            trackNumber: 1,
            trackCount: 1,
            discNumber: 1,
            discCount: 1,
            durationMilliseconds: nil,
            releaseDate: "2024-01-01",
            primaryGenreName: "Genre",
            country: "USA",
            copyright: "",
            contentAdvisoryRating: "",
            kind: "song",
            wrapperType: "track",
            trackExplicitness: trackExplicitness,
            collectionExplicitness: collectionExplicitness,
            trackViewURL: nil,
            collectionViewURL: nil,
            artistViewURL: nil
        )
    }

    @MainActor
    private func makeiTunesDetail(
        track: iTunesTrackResult,
        collectionExplicitness: String = "notExplicit"
    ) -> iTunesAlbumDetail {
        iTunesAlbumDetail(
            album: iTunesAlbumResult(
                collectionID: 100,
                artistID: 200,
                collectionArtistID: 201,
                collectionName: "Album",
                artistName: "Artist",
                collectionArtistName: "Artist",
                trackCount: 1,
                releaseDate: "2024-01-01",
                primaryGenreName: "Genre",
                country: "USA",
                copyright: "",
                contentAdvisoryRating: "",
                collectionExplicitness: collectionExplicitness,
                collectionViewURL: nil,
                artistViewURL: nil,
                selectionMatchPreview: nil,
                selectionMatchScore: nil
            ),
            tracks: [track],
            selectionMatchPreview: nil
        )
    }

    @MainActor
    private func makeMusicBrainzRelease(
        id: String = "release-id",
        title: String = "Album",
        date: String = "2024-01-01",
        trackID: String = "track-id",
        trackNumber: String = "1",
        recordingID: String = ""
    ) -> MusicBrainzReleaseDetail {
        MusicBrainzReleaseDetail(
            id: id,
            title: title,
            artistCredit: "Artist",
            date: date,
            country: "US",
            status: "Official",
            barcode: "",
            packaging: "",
            asin: "",
            quality: "",
            language: "",
            script: "",
            annotation: "",
            genres: [],
            tags: [],
            releaseGroupTitle: "Album",
            releaseGroupID: "release-group-id",
            releaseGroupPrimaryType: "Album",
            releaseGroupSecondaryTypes: [],
            labels: [],
            media: [
                MusicBrainzReleaseDetail.Medium(
                    id: "medium-id",
                    title: "",
                    format: "Digital Media",
                    trackCount: 1,
                    discIDs: [],
                    tracks: [
                        MusicBrainzReleaseDetail.Medium.Track(
                            id: trackID,
                            number: trackNumber,
                            title: "Remote",
                            artistCredit: "Artist",
                            durationMilliseconds: nil,
                            recordingID: recordingID,
                            isrcs: []
                        )
                    ]
                )
            ],
            selectionMatchPreview: nil
        )
    }

    @MainActor
    private func syntheticFingerprint(path: String) -> AudioFileFingerprint {
        AudioFileFingerprint(
            normalizedPath: path,
            fileSize: 1,
            contentModificationDate: .distantPast,
            fileSystemNumber: 1,
            fileNumber: 1
        )
    }
}

private struct TemporaryFingerprintFixture {
    let directoryURL: URL
    let fileURL: URL
    let fingerprint: AudioFileFingerprint

    init() throws {
        directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioMatorPlanSnapshotTests-\(UUID().uuidString)", isDirectory: true)
        fileURL = directoryURL.appendingPathComponent("fixture.mp3")
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        try Data(repeating: 0x41, count: 16).write(to: fileURL)
        fingerprint = try AudioFileFingerprint.capture(at: fileURL)
    }

    @MainActor
    func remove() {
        try? FileManager.default.removeItem(at: directoryURL)
    }
}

private nonisolated final class FingerprintRecordingMetadataPipeline: AudioMetadataPipeline, @unchecked Sendable {
    private let lock = NSLock()
    private let reloadedFile: AudioFile
    private var recordedMetadataWriteCount = 0

    init(reloadedFile: AudioFile) {
        self.reloadedFile = reloadedFile
    }

    var metadataWriteCount: Int {
        lock.withLock { recordedMetadataWriteCount }
    }

    nonisolated func loadAudioFile(at url: URL, id: UUID) async throws -> AudioFile {
        reloadedFile
    }

    nonisolated func rawMetadataDumpText(for url: URL) -> String? { nil }
    nonisolated func rawMetadataValueMap(for url: URL) throws -> RawMetadataValueMap { [:] }

    nonisolated func writeMetadata(
        _ edit: MetadataEditPayload,
        to url: URL,
        expectedVersion: MetadataFileVersion?
    ) throws -> AudioMetadataWriteResult {
        lock.withLock { recordedMetadataWriteCount += 1 }
        return AudioMetadataWriteResult(warnings: [])
    }

    nonisolated func writeRawMetadataPatch(
        _ patch: RawMetadataPatch,
        to url: URL,
        expectedVersion: MetadataFileVersion?
    ) throws -> AudioMetadataWriteResult {
        AudioMetadataWriteResult(warnings: [])
    }

    nonisolated func eraseAllMetadata(
        at url: URL,
        expectedVersion: MetadataFileVersion?
    ) throws -> AudioMetadataWriteResult {
        AudioMetadataWriteResult(warnings: [])
    }
}
#endif
