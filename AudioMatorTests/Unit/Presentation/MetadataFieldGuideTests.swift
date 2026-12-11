import XCTest
import TagLibAudioMetadata
@testable import AudioMator

nonisolated final class MetadataFieldGuideTests: XCTestCase {
    func testEveryPackageFieldHasOneExplanationAndAnOfficialSource() {
        let entries = MetadataFieldGuide.entries
        XCTAssertEqual(entries.count, MetadataFieldKey.allCases.count + 6)
        XCTAssertEqual(Set(entries.compactMap(\.key)), Set(MetadataFieldKey.allCases))
        XCTAssertEqual(Set(entries.map(\.id)).count, entries.count)
        XCTAssertEqual(Set(entries.filter { $0.key == nil }.map(\.id)), ["credits", "duration", "bitrate", "sampleRate", "channels", "format"])
        XCTAssertEqual(Set(entries.filter { $0.key == nil }.map(\.title)).count, 6)
        let sources = Dictionary(uniqueKeysWithValues: MetadataFieldGuide.sources.map { ($0.id, $0) })
        let officialHosts: Set<String> = [
            "id3.org",
            "www.xiph.org",
            "wiki.xiph.org",
            "picard-docs.musicbrainz.org",
            "musicbrainz.org",
            "developer.apple.com",
            "acoustid.org",
            "taglib.org",
            "learn.microsoft.com",
            "www.rfc-editor.org",
        ]
        for entry in entries {
            XCTAssertFalse(entry.purpose.isEmpty, entry.id)
            if entry.key != nil { XCTAssertNotNil(entry.schema, entry.id) }
            XCTAssertEqual(Set(entry.sourceIDs).count, entry.sourceIDs.count, entry.id)
            XCTAssertEqual(entry.resolvedSources.count, entry.sourceIDs.count, entry.id)
            for sourceID in entry.sourceIDs {
                let source = sources[sourceID]
                XCTAssertNotNil(source, "\(entry.id): \(sourceID)")
                XCTAssertEqual(source?.url.scheme, "https", "\(entry.id): \(sourceID)")
                XCTAssertTrue(officialHosts.contains(source?.url.host ?? ""), "\(entry.id): \(sourceID)")
            }
        }
    }

    func testSourceURLPathsContainNoWhitespaceOrControlCharacters() throws {
        let forbidden = CharacterSet.whitespacesAndNewlines.union(.controlCharacters)
        for source in MetadataFieldGuide.sources {
            let encodedPath = source.url.path(percentEncoded: true)
            let path = try XCTUnwrap(encodedPath.removingPercentEncoding, source.id)
            XCTAssertNil(path.rangeOfCharacter(from: forbidden), source.id)
            XCTAssertFalse(encodedPath.localizedCaseInsensitiveContains("%C2%A0"), source.id)
        }
        XCTAssertEqual(MetadataFieldGuide.sources.first { $0.id == "id3" }?.url.path, "/id3v2.4.0-frames")
    }

    @MainActor
    func testReferenceLinksMatchThePrivacyDisclosure() {
        let domains = Set(MetadataFieldGuide.sources.compactMap(\.url.host))
        let disclosure = NetworkServiceDisclosure.allDisclosures.first { $0.id == .metadataHelpReferences }
        XCTAssertEqual(domains, Set(disclosure?.domains ?? []))
    }

    func testBuiltInGenreCatalogContainsUniqueIDsAndSearchRespectsMediaScope() {
        XCTAssertNil(Bundle.main.url(forResource: "iTunesStoreGenres", withExtension: "json"))

        let catalog = iTunesStoreGenreCatalog.builtIn
        let mediaIDs = Set(catalog.mediaCategories.map(\.id))
        XCTAssertEqual(catalog.mediaCategories.count, 14)
        XCTAssertEqual(catalog.rows.count, 2922)
        XCTAssertEqual(Set(catalog.rows.map(\.mediaID)), mediaIDs)
        XCTAssertEqual(Set(catalog.rows.map(\.id)).count, catalog.rows.count)
        XCTAssertEqual(catalog.rowCount(mediaID: nil), catalog.rows.count)
        XCTAssertEqual(
            catalog.mediaCategories.reduce(0) { $0 + catalog.rowCount(mediaID: $1.id) },
            catalog.rows.count
        )

        let music = iTunesStoreGenreCatalog.musicID
        XCTAssertEqual(catalog.matching(" 21 ", mediaID: music).map(\.name), ["Rock"])
        XCTAssertEqual(catalog.matching("rock metal", mediaID: music).first { $0.id == 1153 }?.category, "Music › Rock")
        XCTAssertEqual(catalog.matching("50000024", mediaID: music).map(\.id), [])
        XCTAssertEqual(catalog.matching("50000024", mediaID: nil).map(\.name), ["Audiobooks"])
    }

    func testSyntheticGenreCatalogParsesAndSearchRespectsMediaScope() {
        let videoTable = """
        800300\tExample Video
        800301\tOrbit\tExample Video
        """
        let audioTable = """
        800100\tExample Audio
        800101\tLunar\tExample Audio
        800102\tOrbit\tExample Audio › Lunar
        """
        let rows = iTunesStoreGenreCatalog.parseTable(videoTable, mediaID: 800300)
            + iTunesStoreGenreCatalog.parseTable(audioTable, mediaID: 800100)
        let catalog = iTunesStoreGenreCatalog(snapshotDate: "2000-01-01", rows: rows)

        XCTAssertEqual(catalog.mediaCategories.map(\.id), [800100, 800300])
        XCTAssertEqual(catalog.rowCount(mediaID: nil), 5)
        XCTAssertEqual(catalog.rowCount(mediaID: 800100), 3)
        XCTAssertEqual(catalog.rowCount(mediaID: 800300), 2)
        XCTAssertEqual(catalog.matching(" 800102 ", mediaID: 800100).map(\.name), ["Orbit"])
        XCTAssertTrue(catalog.matching("80010", mediaID: 800100).isEmpty)
        XCTAssertEqual(catalog.matching("lunar orbit", mediaID: 800100).map(\.id), [800102])
        XCTAssertTrue(catalog.matching("800301", mediaID: 800100).isEmpty)
        XCTAssertEqual(catalog.matching("orbit", mediaID: nil).map(\.id), [800301, 800102])
    }

    @MainActor
    func testSearchFindsDisplayNamesNativeKeysAndIndependentDates() throws {
        func matches(_ query: String) -> Set<MetadataFieldKey> {
            Set(MetadataFieldGuide.entries.filter { $0.matches(query) }.compactMap(\.key))
        }
        XCTAssertTrue(matches("©day").contains(.year))
        XCTAssertTrue(matches("STANDALONEDATE").contains(.standaloneDate))
        XCTAssertTrue(matches("TDRL").contains(.releaseDate))
        XCTAssertTrue(matches(" Total   Tracks ").contains(.trackTotal))
        XCTAssertTrue(matches("MusicBrainz recording").contains(.musicBrainzTrackID))
        XCTAssertTrue(matches("Choose Date").isSuperset(of: [.year, .standaloneDate, .releaseDate, .originalReleaseDate, .itunesPurchaseDate]))
        XCTAssertTrue(matches("Tag Value Preview").isSuperset(of: [.year, .standaloneDate, .releaseDate, .originalReleaseDate, .itunesPurchaseDate]))
        XCTAssertTrue(matches("RFC 3339").isSuperset(of: [.year, .standaloneDate, .releaseDate, .originalReleaseDate, .itunesPurchaseDate]))
        XCTAssertTrue(matches("purd").contains(.itunesPurchaseDate))
        XCTAssertTrue(matches("WM/Year").contains(.year))
        XCTAssertEqual(matches("an-impossible-field-query"), [])
        XCTAssertEqual(matches(" ").count, MetadataFieldKey.allCases.count)
        let date = try XCTUnwrap(MetadataFieldGuide.entries.first { $0.key == .standaloneDate })
        XCTAssertTrue(date.purpose.contains("never fills"))
        let trackID = try XCTUnwrap(MetadataFieldGuide.entries.first { $0.key == .musicBrainzTrackID })
        XCTAssertTrue(trackID.purpose.contains("recording"))
    }

    func testSavingNotesReflectFormatSpecificLimitsAndReadOnlyFields() throws {
        func entry(_ key: MetadataFieldKey) throws -> MetadataFieldGuide.Entry {
            try XCTUnwrap(MetadataFieldGuide.entries.first { $0.key == key })
        }

        for guideEntry in MetadataFieldGuide.entries {
            guard let schema = guideEntry.schema else { continue }
            for family in MetadataNativeFamily.allCases where !schema.targets(for: family).isEmpty {
                XCTAssertNotNil(guideEntry.savingNote(for: family), "\(guideEntry.id) in \(family)")
            }
        }

        let artistID = try entry(.itunesArtistID)
        let albumID = try entry(.itunesAlbumID)
        for field in [MetadataFieldKey.itunesArtistID, .itunesGenreID, .itunesComposerID, .itunesCountryID] {
            let note = try XCTUnwrap(try entry(field).savingNote(for: .mp4))
            XCTAssertTrue(note.contains(Int32.max.formatted()), field.rawValue)
        }
        XCTAssertTrue(try XCTUnwrap(artistID.savingNote(for: .vorbisComment)).contains(Int.max.formatted()))
        XCTAssertEqual(albumID.savingNote(for: .mp4), albumID.savingNote(for: .vorbisComment))

        let track = try entry(.track)
        for field in [MetadataFieldKey.track, .trackTotal, .disc, .discTotal] {
            let numberingEntry = try entry(field)
            let mp4Note = try XCTUnwrap(numberingEntry.savingNote(for: .mp4), field.rawValue)
            XCTAssertTrue(mp4Note.contains(65_535.formatted()), field.rawValue)
            XCTAssertTrue(mp4Note.contains(32_767.formatted()), field.rawValue)
            XCTAssertTrue(mp4Note.contains("Inspector"), field.rawValue)
            XCTAssertTrue(mp4Note.contains("Metadata Editor"), field.rawValue)
            XCTAssertTrue(mp4Note.contains("legacy numbering tags"), field.rawValue)
            XCTAssertTrue(numberingEntry.matches("legacy numbering tags Inspector"), field.rawValue)
        }
        XCTAssertTrue(try XCTUnwrap(track.savingNote(for: .asf)).contains("need a number"))
        XCTAssertTrue(track.matches("A1 Metadata Editor"))
        XCTAssertTrue(try XCTUnwrap(try entry(.year).savingNote(for: .id3v23)).contains("read-only"))
        XCTAssertTrue(try XCTUnwrap(try entry(.title).savingNote(for: .riffInfo)).contains("RIFF INFO"))
        XCTAssertTrue(try XCTUnwrap(try entry(.rate).savingNote(for: .mp4)).contains("read-only"))
        XCTAssertNil(albumID.savingNote(for: .asf))

        for field in [MetadataFieldKey.tvEpisode, .tvSeason] {
            let note = try XCTUnwrap(try entry(field).savingNote(for: .mp4))
            XCTAssertTrue(note.contains(Int32.max.formatted()), field.rawValue)
            XCTAssertTrue(try XCTUnwrap(try entry(field).savingNote(for: .matroska)).contains("Matroska"), field.rawValue)
        }

        let mp4GroupingNote = try XCTUnwrap(try entry(.grouping).savingNote(for: .mp4))
        XCTAssertTrue(mp4GroupingNote.contains("Settings → Interface"))
        XCTAssertTrue(mp4GroupingNote.contains("Inspector"))
        let mp4ContentGroupNote = try XCTUnwrap(try entry(.contentGroup).savingNote(for: .mp4))
        XCTAssertTrue(mp4ContentGroupNote.contains("©grp"))

        for field in [MetadataFieldKey.compilation, .itunesGapless, .itunesHDVideo, .showMovement] {
            let note = try XCTUnwrap(try entry(field).savingNote(for: .mp4))
            XCTAssertTrue(note.contains("Metadata Editor"), field.rawValue)
            XCTAssertFalse(note.contains("Choose Yes or No"), field.rawValue)
        }

        let purchaseID3v23Note = try XCTUnwrap(try entry(.itunesPurchaseDate).savingNote(for: .id3v23))
        XCTAssertFalse(purchaseID3v23Note.contains("Choose Date"))

        let tracker = try entry(.trackerName)
        XCTAssertTrue(try XCTUnwrap(tracker.trackerSavingNote).contains("XM"))
        XCTAssertTrue(tracker.matches("S3M read-only"))
    }

    @MainActor
    func testDateTimeEntriesProvideDetailedGuidanceWhileKeepingAddFieldPurposesConcise() throws {
        let dateKeys: Set<MetadataFieldKey> = [
            .year,
            .standaloneDate,
            .releaseDate,
            .originalReleaseDate,
            .itunesPurchaseDate,
        ]

        let guidedKeys = Set(MetadataFieldGuide.entries.filter { $0.valueGuidance != nil }.compactMap(\.key))
        XCTAssertEqual(guidedKeys, dateKeys)

        for key in dateKeys {
            let entry = try XCTUnwrap(MetadataFieldGuide.entries.first { $0.key == key })
            let guidance = try XCTUnwrap(entry.valueGuidance, key.rawValue)
            XCTAssertFalse(guidance.examples.isEmpty, key.rawValue)
            XCTAssertFalse(guidance.formatNote.isEmpty, key.rawValue)
            XCTAssertFalse(guidance.editingSummary.isEmpty, key.rawValue)
            XCTAssertFalse(guidance.pickerAvailabilityNote.isEmpty, key.rawValue)
            XCTAssertTrue(guidance.sharedEditingNote.contains("Tag Value Preview"), key.rawValue)
            XCTAssertTrue(guidance.sharedEditingNote.contains("Year & Month"), key.rawValue)
            XCTAssertTrue(guidance.sharedEditingNote.contains("Full Date"), key.rawValue)
            XCTAssertTrue(guidance.sharedEditingNote.contains("Apply"), key.rawValue)

            // Reused Add Field suggestions stay concise and separate from detail guidance.
            let suggestion = try XCTUnwrap(MetadataFieldSuggestion.allSupported.first {
                $0.displayName == entry.title
            })
            XCTAssertEqual(suggestion.detailText, entry.purpose)
            XCTAssertFalse(suggestion.detailText.contains("Tag Value Preview"), key.rawValue)
            XCTAssertFalse(suggestion.detailText.contains("Choose Date"), key.rawValue)
        }

        // iTunes Purchase Date must not imply an Inspector row or an MP4 purd picker.
        let purchaseEntry = try XCTUnwrap(MetadataFieldGuide.entries.first { $0.key == .itunesPurchaseDate })
        let purchaseGuidance = try XCTUnwrap(purchaseEntry.valueGuidance)
        XCTAssertTrue(purchaseGuidance.editingSummary.contains("not an Inspector row"))
        XCTAssertTrue(purchaseGuidance.pickerAvailabilityNote.contains("native iTunes Purchase Date (purd) row"))
        XCTAssertTrue(purchaseGuidance.pickerAvailabilityNote.contains("enter the value directly"))
        XCTAssertFalse(purchaseGuidance.pickerAvailabilityNote.contains("calendar button"))

        // Release Date explicitly lists eligible RELEASEDATE families and keeps RELEASETIME text-only.
        let releaseGuidance = try XCTUnwrap(MetadataFieldGuide.entries.first { $0.key == .releaseDate }?.valueGuidance)
        for token in ["ID3v2.4", "MP4", "Vorbis Comment", "APEv2", "RELEASEDATE", "RELEASETIME"] {
            XCTAssertTrue(releaseGuidance.pickerAvailabilityNote.contains(token), token)
        }

        // Standalone Date documents existing MP4 Date rows alongside Vorbis Comment and WavPack.
        let dateGuidance = try XCTUnwrap(MetadataFieldGuide.entries.first { $0.key == .standaloneDate }?.valueGuidance)
        XCTAssertTrue(dateGuidance.pickerAvailabilityNote.contains("----:com.apple.iTunes:DATE"))

        // Year keeps RIFF INFO ICRD scoped to YYYY-MM-DD and distinguishes ID3v2.4 TDRC from Year across all formats.
        let yearGuidance = try XCTUnwrap(MetadataFieldGuide.entries.first { $0.key == .year }?.valueGuidance)
        let yearDateExample = try XCTUnwrap(yearGuidance.examples.first { $0.id == "year-date" })
        XCTAssertTrue(yearDateExample.note.contains("ICRD"))
        XCTAssertTrue(yearDateExample.note.contains("YYYY-MM-DD"))
        XCTAssertTrue(yearGuidance.formatNote.contains("TDRC"))

        // MusicBrainz Track ID (recording) and Release Track ID (release track entry) stay distinct.
        let releaseTrackID = try XCTUnwrap(MetadataFieldGuide.entries.first { $0.key == .musicBrainzReleaseTrackID })
        XCTAssertTrue(releaseTrackID.purpose.contains("track entry"))
    }
}
