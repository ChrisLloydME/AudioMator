import Foundation
import TagLibAudioMetadata

/// Offline editorial explanations. Native targets come from the installed package,
/// never from this copy or from a live web page.
nonisolated enum MetadataFieldGuide {
    struct Source: Identifiable, Sendable {
        let id: String
        let title: String
        let url: URL
    }

    struct Example: Identifiable, Sendable {
        let id: String
        let value: String
        let note: String
    }

    struct ValueGuidance: Sendable {
        enum PickerTimeFormat: Sendable {
            case id3OrUTCText
            case utcTextOnly
        }

        let examples: [Example]
        let formatNote: String
        let editingSummary: String
        let pickerAvailabilityNote: String
        let pickerTimeFormat: PickerTimeFormat

        var sharedEditingNote: String {
            switch pickerTimeFormat {
            case .id3OrUTCText:
                String(localized: "Typing or pasting text applies no format checks, date completion, or time-zone conversion; the file’s tag format still determines what saves. Where the picker is available, choose Year, Year & Month, or Full Date (with optional Add Time and Time Zone). Pure dates keep the calendar date you choose; values with a time convert to UTC in Tag Value Preview (without Z if any selected file uses ID3v2.4). Apply updates your draft only—changes write to disk when you save.")
            case .utcTextOnly:
                String(localized: "Typing or pasting text applies no format checks, date completion, or time-zone conversion; the file’s tag format still determines what saves. Where the picker is available, choose Year, Year & Month, or Full Date (with optional Add Time and Time Zone). Pure dates keep the calendar date you choose; values with a time convert to UTC with Z in Tag Value Preview. Apply updates your draft only—changes write to disk when you save.")
            }
        }

        var searchableText: [String] {
            examples.flatMap { [$0.value, $0.note] } + [
                formatNote,
                editingSummary,
                pickerAvailabilityNote,
                sharedEditingNote,
            ]
        }
    }

    struct Entry: Identifiable, Sendable {
        let key: MetadataFieldKey?
        private let displayID: String?
        private let displayTitle: String?
        let purpose: String
        let sourceID: String
        let additionalSourceIDs: [String]
        let valueGuidance: ValueGuidance?

        init(
            key: MetadataFieldKey,
            purpose: String,
            sourceID: String,
            additionalSourceIDs: [String] = [],
            valueGuidance: ValueGuidance? = nil
        ) {
            self.key = key
            self.purpose = purpose
            self.sourceID = sourceID
            self.additionalSourceIDs = additionalSourceIDs
            self.valueGuidance = valueGuidance
            displayID = nil
            displayTitle = nil
        }

        init(displayID: String, title: String, purpose: String) {
            key = nil
            self.displayID = displayID
            displayTitle = title
            self.purpose = purpose
            sourceID = "apple"
            additionalSourceIDs = []
            valueGuidance = nil
        }

        var id: String { key?.rawValue ?? displayID ?? "" }
        var schema: MetadataFieldSchema? { key.flatMap { MetadataFieldRegistry.schema(for: $0) } }
        var sourceIDs: [String] { [sourceID] + additionalSourceIDs }
        var resolvedSources: [Source] {
            sourceIDs.compactMap { id in
                MetadataFieldGuide.sources.first { $0.id == id }
            }
        }
        var title: String {
            guard let key else { return displayTitle ?? id }
            return MetadataFieldGuide.displayName(for: key)
        }
        func matches(_ query: String) -> Bool {
            let terms = query.split(whereSeparator: \.isWhitespace).map(String.init)
            guard !terms.isEmpty else { return true }
            var details = [title, purpose, id, schema?.semanticKey ?? ""]
            details += valueGuidance?.searchableText ?? []
            details += MetadataNativeFamily.allCases.compactMap { savingNote(for: $0) }
            if let numberingSavingNote { details.append(numberingSavingNote) }
            if let trackerSavingNote { details.append(trackerSavingNote) }
            details += schema?.propertyMapKeys ?? []
            details += schema?.nativeTargets.map(\.nativeIdentity) ?? []
            let text = details.joined(separator: " ")
            return terms.allSatisfy { text.localizedStandardContains($0) }
        }
    }

    static func displayName(forReadOnlyField id: String) -> String {
        entries.first { $0.key == nil && $0.id == id }?.title ?? id
    }

    static func displayName(for key: MetadataFieldKey) -> String {
        switch key {
        case .trackTotal: return L10n.string("Total Tracks")
        case .discTotal: return L10n.string("Total Discs")
        case .explicitContent: return L10n.string("Explicit")
        default: return L10n.string(MetadataFieldRegistry.schema(for: key)?.displayName ?? key.rawValue)
        }
    }

    /// Raw keys remain identities. Only presentation is translated here.
    static func displayName(forRawKey key: String, fileExtensions: [String] = []) -> String {
        let normalized = MetadataFieldRegistry.normalizePropertyMapKey(key)
        if normalized == "RELEASETIME" { return displayName(for: .releaseDate) }
        if normalized == "DATE", !fileExtensions.isEmpty {
            let literalDateFamilies: Set<String> = ["flac", "ogg", "oga", "opus", "spx", "ape", "wv", "mpc"]
            let owners = Set(fileExtensions.map { literalDateFamilies.contains($0.lowercased()) ? MetadataFieldKey.standaloneDate : .year })
            guard owners.count == 1, let field = owners.first else { return key }
            return displayName(for: field)
        }
        if normalized == "GROUPING", !fileExtensions.isEmpty {
            let mp4Extensions: Set<String> = ["m4a", "mp4", "m4b", "m4r", "m4p", "m4v", "3g2"]
            let owners = Set(fileExtensions.map { mp4Extensions.contains($0.lowercased()) ? MetadataFieldKey.contentGroup : .grouping })
            guard owners.count == 1, let field = owners.first else { return key }
            return displayName(for: field)
        }
        guard let schema = MetadataFieldRegistry.schema(forPropertyMapKey: normalized) else { return key }
        return displayName(for: schema.key)
    }

    static let sources: [Source] = [
        Source(id: "mapping", title: "MusicBrainz Picard — Tag reference", url: URL(string: "https://picard-docs.musicbrainz.org/en/v2.13/appendices/tag_mapping.html")!),
        Source(id: "artist", title: "MusicBrainz — Artist", url: URL(string: "https://musicbrainz.org/doc/Artist")!),
        Source(id: "id3", title: "ID3.org — ID3v2 frames", url: URL(string: "https://id3.org/id3v2.4.0-frames")!),
        Source(id: "id3Structure", title: "ID3.org — ID3v2.4 main structure (timestamps)", url: URL(string: "https://id3.org/id3v2.4.0-structure")!),
        Source(id: "xiph", title: "Xiph.Org — Vorbis comments", url: URL(string: "https://www.xiph.org/vorbis/doc/Vorbis_I_spec.html")!),
        Source(id: "xiphWiki", title: "XiphWiki — VorbisComment guidance", url: URL(string: "https://wiki.xiph.org/VorbisComment")!),
        Source(id: "basic", title: "MusicBrainz Picard — Basic tags", url: URL(string: "https://picard-docs.musicbrainz.org/en/v2.13/variables/tags_basic.html")!),
        Source(id: "advanced", title: "MusicBrainz Picard — Credits and advanced tags", url: URL(string: "https://picard-docs.musicbrainz.org/en/v2.13/variables/tags_advanced.html")!),
        Source(id: "apple", title: "Apple Developer — Media metadata identifiers", url: URL(string: "https://developer.apple.com/documentation/avfoundation/avmetadataidentifier")!),
        Source(id: "microsoftWMYear", title: "Microsoft Learn — Windows Media WM/Year", url: URL(string: "https://learn.microsoft.com/en-us/windows/win32/wmformat/wm-year")!),
        Source(id: "microsoftWMAttributes", title: "Microsoft Learn — Windows Media metadata attributes", url: URL(string: "https://learn.microsoft.com/en-us/windows/win32/wmformat/attribute-list")!),
        Source(id: "rfc3339", title: "RFC Editor — RFC 3339 timestamps", url: URL(string: "https://www.rfc-editor.org/info/rfc3339")!),
        Source(id: "release", title: "MusicBrainz — Release", url: URL(string: "https://musicbrainz.org/doc/Release")!),
        Source(id: "recording", title: "MusicBrainz — Recording", url: URL(string: "https://musicbrainz.org/doc/Recording")!),
        Source(id: "work", title: "MusicBrainz — Work", url: URL(string: "https://musicbrainz.org/doc/Work")!),
        Source(id: "acoustid", title: "AcoustID — Chromaprint", url: URL(string: "https://acoustid.org/chromaprint")!),
        Source(id: "taglib", title: "TagLib — Property mapping", url: URL(string: "https://taglib.org/api/p_propertymapping.html")!),
    ]

    static let entries: [Entry] = [
        Entry(key: .title, purpose: String(localized: "The track’s title."), sourceID: "xiph"),
        Entry(key: .artist, purpose: String(localized: "The primary performer or group for this track."), sourceID: "xiph"),
        Entry(key: .album, purpose: String(localized: "The album or release this track belongs to."), sourceID: "xiph"),
        Entry(key: .albumArtist, purpose: String(localized: "The main artist credited for the whole release."), sourceID: "basic"),
        Entry(
            key: .year,
            purpose: String(localized: "The year or date stored in the file’s Year field. Kept separate from Date, Release Date, and Original Release Date."),
            sourceID: "id3",
            additionalSourceIDs: ["id3Structure", "microsoftWMYear", "apple", "rfc3339"],
            valueGuidance: yearGuidance
        ),
        Entry(
            key: .standaloneDate,
            purpose: String(localized: "A standalone date stored separately from Year, Release Date, and Original Release Date. AudioMator never fills it automatically."),
            sourceID: "xiph",
            additionalSourceIDs: ["xiphWiki", "mapping", "rfc3339"],
            valueGuidance: standaloneDateGuidance
        ),
        Entry(
            key: .releaseDate,
            purpose: String(localized: "The date this edition was released. Kept separate from Year, Date, and Original Release Date."),
            sourceID: "release",
            additionalSourceIDs: ["id3", "id3Structure", "mapping", "rfc3339"],
            valueGuidance: releaseDateGuidance
        ),
        Entry(
            key: .originalReleaseDate,
            purpose: String(localized: "The earliest release date for this release, such as the first edition before a reissue."),
            sourceID: "basic",
            additionalSourceIDs: ["id3", "id3Structure", "mapping", "microsoftWMAttributes", "rfc3339"],
            valueGuidance: originalReleaseDateGuidance
        ),
        Entry(key: .track, purpose: String(localized: "This track’s number on its disc."), sourceID: "basic"),
        Entry(key: .trackTotal, purpose: String(localized: "How many tracks are on this disc."), sourceID: "basic"),
        Entry(key: .disc, purpose: String(localized: "This disc’s number in a multi-disc release."), sourceID: "basic"),
        Entry(key: .discTotal, purpose: String(localized: "How many discs are in the release."), sourceID: "basic"),
        Entry(key: .artwork, purpose: String(localized: "Cover images embedded in the audio file."), sourceID: "id3"),
        Entry(key: .lyrics, purpose: String(localized: "The song’s lyrics stored as text."), sourceID: "id3"),
        Entry(key: .comment, purpose: String(localized: "Freeform notes about the track."), sourceID: "xiph"),
        Entry(key: .genre, purpose: String(localized: "The musical style used for browsing, stored as text."), sourceID: "xiph"),
        Entry(key: .composer, purpose: String(localized: "The person who wrote the music."), sourceID: "advanced"),
        Entry(key: .conductor, purpose: String(localized: "The person who led the orchestra or ensemble."), sourceID: "advanced"),
        Entry(key: .remixer, purpose: String(localized: "The person or group who created the remix."), sourceID: "id3"),
        Entry(key: .performer, purpose: String(localized: "Performers paired with their instruments or roles."), sourceID: "advanced"),
        Entry(key: .producer, purpose: String(localized: "The person who oversaw the production."), sourceID: "advanced"),
        Entry(key: .engineer, purpose: String(localized: "The person who handled recording, mixing, or mastering."), sourceID: "advanced"),
        Entry(key: .lyricist, purpose: String(localized: "The person who wrote the lyrics."), sourceID: "advanced"),
        Entry(key: .involvedPeople, purpose: String(localized: "Production staff paired with their roles."), sourceID: "id3"),
        Entry(key: .musicianCredits, purpose: String(localized: "Musicians paired with their instruments or roles."), sourceID: "id3"),
        Entry(key: .publisher, purpose: String(localized: "The record label or publisher credited for the release."), sourceID: "basic"),
        Entry(key: .copyright, purpose: String(localized: "The copyright notice, typically including the year and owner."), sourceID: "id3"),
        Entry(key: .encodedBy, purpose: String(localized: "The person or organization that encoded the audio."), sourceID: "id3"),
        Entry(key: .encoderSettings, purpose: String(localized: "The software or settings used to encode the audio."), sourceID: "id3"),
        Entry(key: .isrc, purpose: String(localized: "The International Standard Recording Code identifying this recording."), sourceID: "basic"),
        Entry(key: .barcode, purpose: String(localized: "The release’s retail barcode, such as UPC or EAN."), sourceID: "release"),
        Entry(key: .catalogNumber, purpose: String(localized: "The record label’s catalog reference for this release."), sourceID: "release"),
        Entry(key: .asin, purpose: String(localized: "The Amazon Standard Identification Number for the release."), sourceID: "basic"),
        Entry(key: .releaseType, purpose: String(localized: "The kind of release, such as album, single, or EP."), sourceID: "release"),
        Entry(key: .releaseStatus, purpose: String(localized: "The edition’s status, such as official, promotional, or bootleg."), sourceID: "release"),
        Entry(key: .releaseCountry, purpose: String(localized: "The country or market where this edition was released."), sourceID: "release"),
        Entry(key: .mediaType, purpose: String(localized: "The physical or digital medium, such as CD, vinyl, or digital media."), sourceID: "release"),
        Entry(key: .work, purpose: String(localized: "The musical composition performed, such as a symphony. Stored separately from Content Group and Grouping."), sourceID: "work"),
        Entry(key: .movement, purpose: String(localized: "The title of a movement or section within a larger work."), sourceID: "mapping"),
        Entry(key: .movementNumber, purpose: String(localized: "This movement’s number within the work."), sourceID: "mapping"),
        Entry(key: .movementCount, purpose: String(localized: "How many movements are in the work."), sourceID: "mapping"),
        Entry(key: .discSubtitle, purpose: String(localized: "The title for this disc within a multi-disc set."), sourceID: "id3"),
        Entry(key: .subtitle, purpose: String(localized: "Additional title text, such as a version or mix name."), sourceID: "id3"),
        Entry(key: .grouping, purpose: String(localized: "A label for organizing related tracks. Stored separately from Content Group and Work."), sourceID: "taglib"),
        Entry(key: .contentGroup, purpose: String(localized: "A content-group label for related tracks. Stored separately from Grouping and Work."), sourceID: "id3"),
        Entry(key: .artists, purpose: String(localized: "Individual artist names stored as separate entries instead of one combined credit."), sourceID: "basic"),
        Entry(key: .mood, purpose: String(localized: "Words describing the track’s mood for browsing."), sourceID: "id3"),
        Entry(key: .language, purpose: String(localized: "The language of the lyrics or spoken audio."), sourceID: "advanced"),
        Entry(key: .musicalKey, purpose: String(localized: "The musical key of the track, such as C minor or Am."), sourceID: "id3"),
        Entry(key: .bpm, purpose: String(localized: "The track’s tempo in beats per minute."), sourceID: "id3"),
        Entry(key: .compilation, purpose: String(localized: "Marks the track as part of a compilation album."), sourceID: "basic"),
        Entry(key: .explicitContent, purpose: String(localized: "The content advisory: Not Explicit (0), Explicit (1), Clean (2), or Unset. Describes content, not audio quality."), sourceID: "apple"),
        Entry(key: .sortTitle, purpose: String(localized: "An alternate title used for alphabetical sorting."), sourceID: "id3"),
        Entry(key: .sortArtist, purpose: String(localized: "An alternate artist name used for alphabetical sorting."), sourceID: "id3"),
        Entry(key: .sortAlbum, purpose: String(localized: "An alternate album name used for alphabetical sorting."), sourceID: "id3"),
        Entry(key: .sortAlbumArtist, purpose: String(localized: "An alternate album artist name used for alphabetical sorting."), sourceID: "basic"),
        Entry(key: .sortComposer, purpose: String(localized: "An alternate composer name used for alphabetical sorting."), sourceID: "advanced"),
        Entry(key: .musicBrainzArtistID, purpose: String(localized: "The MusicBrainz ID for a track artist."), sourceID: "basic"),
        Entry(key: .musicBrainzAlbumID, purpose: String(localized: "The MusicBrainz ID for this specific release edition."), sourceID: "release"),
        Entry(key: .musicBrainzAlbumArtistID, purpose: String(localized: "The MusicBrainz ID for an album artist."), sourceID: "basic"),
        Entry(key: .musicBrainzTrackID, purpose: String(localized: "The MusicBrainz ID for the recording, not a track slot on a specific release."), sourceID: "recording"),
        Entry(key: .musicBrainzReleaseGroupID, purpose: String(localized: "The MusicBrainz ID for the release group shared by related editions."), sourceID: "basic"),
        Entry(key: .musicBrainzReleaseTrackID, purpose: String(localized: "The MusicBrainz ID for this track entry on a specific release."), sourceID: "basic"),
        Entry(key: .musicBrainzWorkID, purpose: String(localized: "The MusicBrainz ID for the underlying musical work."), sourceID: "work"),
        Entry(key: .acoustID, purpose: String(localized: "The AcoustID identifier matched to this recording’s audio."), sourceID: "acoustid"),
        Entry(key: .acoustIDFingerprint, purpose: String(localized: "The Chromaprint audio fingerprint used to identify this recording."), sourceID: "acoustid"),
        Entry(key: .musicIPPUID, purpose: String(localized: "A legacy MusicIP audio-matching identifier. Keep existing values unless you want to remove them."), sourceID: "basic"),
        Entry(key: .replayGainTrackGain, purpose: String(localized: "The volume adjustment that normalizes playback loudness for this track."), sourceID: "mapping"),
        Entry(key: .replayGainAlbumGain, purpose: String(localized: "The volume adjustment that normalizes an album’s loudness while keeping track levels relative."), sourceID: "mapping"),
        Entry(key: .replayGainTrackPeak, purpose: String(localized: "The measured peak amplitude of this track."), sourceID: "mapping"),
        Entry(key: .replayGainAlbumPeak, purpose: String(localized: "The highest measured peak amplitude across the album."), sourceID: "mapping"),
        Entry(key: .itunesAlbumID, purpose: String(localized: "The numeric iTunes Store ID for the album."), sourceID: "apple"),
        Entry(key: .itunesArtistID, purpose: String(localized: "The numeric iTunes Store ID for the artist."), sourceID: "apple"),
        Entry(key: .itunesCatalogID, purpose: String(localized: "The numeric iTunes Store ID for this item, separate from a label’s Catalog Number."), sourceID: "apple"),
        Entry(key: .itunesGenreID, purpose: String(localized: "The numeric iTunes Store ID for the genre, separate from the text Genre field."), sourceID: "apple"),
        Entry(key: .itunesMediaType, purpose: String(localized: "The numeric iTunes Store code for the media kind, such as Music or Audiobook."), sourceID: "apple"),
        Entry(
            key: .itunesPurchaseDate,
            purpose: String(localized: "The date and time the item was purchased from the iTunes Store."),
            sourceID: "apple",
            additionalSourceIDs: ["rfc3339"],
            valueGuidance: itunesPurchaseDateGuidance
        ),
        Entry(key: .itunesNorm, purpose: String(localized: "Opaque Sound Check volume data created by iTunes or Apple Music. Leave it unchanged unless you know its format."), sourceID: "apple"),
        Entry(key: .itunesSMPB, purpose: String(localized: "Opaque encoder-delay and padding data used for gapless playback. Leave it unchanged."), sourceID: "taglib"),
        Entry(key: .originalAlbum, purpose: String(localized: "The title of the original release this recording comes from."), sourceID: "id3"),
        Entry(key: .originalArtist, purpose: String(localized: "The artist credited on the original version of the song."), sourceID: "id3"),
        Entry(key: .artistType, purpose: String(localized: "Whether a MusicBrainz artist is a person, group, or another entity type."), sourceID: "artist"),
        Entry(key: .trackerName, purpose: String(localized: "The tracker software recorded in a module file’s header."), sourceID: "taglib"),
        Entry(key: .director, purpose: String(localized: "The credited audio or video director."), sourceID: "advanced"),
        Entry(key: .itunesAccount, purpose: String(localized: "The Apple Account or iTunes Store account text stored in the file."), sourceID: "apple"),
        Entry(key: .itunesComposerID, purpose: String(localized: "The numeric iTunes Store ID for the composer."), sourceID: "apple"),
        Entry(key: .itunesCountryID, purpose: String(localized: "The numeric iTunes Store storefront code, separate from Release Country."), sourceID: "apple"),
        Entry(key: .itunesGapless, purpose: String(localized: "Flags the track as part of a gapless album; it does not trim silence from the audio."), sourceID: "apple"),
        Entry(key: .itunesHDVideo, purpose: String(localized: "Flags an MP4 file as high-definition video."), sourceID: "apple"),
        Entry(key: .itunesOwner, purpose: String(localized: "The owner name stored in an iTunes MP4 file."), sourceID: "apple"),
        Entry(key: .rate, purpose: String(localized: "An existing rating value stored in the file. Read-only in AudioMator because rating scales vary across apps."), sourceID: "taglib"),
        Entry(key: .showMovement, purpose: String(localized: "Tells compatible players to show Work and Movement instead of Title."), sourceID: "apple"),
        Entry(key: .storeDescription, purpose: String(localized: "A catalog description supplied for an iTunes Store item."), sourceID: "apple"),
        Entry(key: .tvEpisode, purpose: String(localized: "The episode number within a season."), sourceID: "apple"),
        Entry(key: .tvEpisodeID, purpose: String(localized: "A text identifier for an episode, such as a production code, separate from TV Episode."), sourceID: "apple"),
        Entry(key: .tvNetwork, purpose: String(localized: "The television network that aired the series."), sourceID: "apple"),
        Entry(key: .tvSeason, purpose: String(localized: "The season number of the series."), sourceID: "apple"),
        Entry(key: .tvShow, purpose: String(localized: "The name of the television series."), sourceID: "apple"),
        Entry(key: .tvShowSort, purpose: String(localized: "An alternate series name used for alphabetical sorting."), sourceID: "taglib"),
        Entry(key: .custom, purpose: String(localized: "A tag with a name you define. Use it only when no standard field fits."), sourceID: "id3"),
    ] + [
        Entry(displayID: "credits", title: String(localized: "Credits"), purpose: String(localized: "Read-only credits reported by macOS system metadata. To edit credits, use specific fields such as Composer or Lyricist.")),
        Entry(displayID: "duration", title: String(localized: "Duration"), purpose: String(localized: "The audio’s playback length. Read-only; editing tags never changes duration.")),
        Entry(displayID: "bitrate", title: String(localized: "Bitrate"), purpose: String(localized: "The amount of encoded audio data per second. Read-only audio stream property.")),
        Entry(displayID: "sampleRate", title: String(localized: "Sample Rate"), purpose: String(localized: "The number of audio samples per second. Read-only; changing it requires converting the audio.")),
        Entry(displayID: "channels", title: String(localized: "Channels"), purpose: String(localized: "The number of audio channels, such as 2 for stereo. Read-only audio stream property.")),
        Entry(displayID: "format", title: String(localized: "Format"), purpose: String(localized: "The audio container or codec reported for the file. Read-only; renaming the file does not convert its audio.")),
    ]

    private static let yearGuidance = ValueGuidance(
        examples: [
            Example(
                id: "year-yyyy",
                value: "2024",
                note: String(localized: "Four-digit year. Standard in ID3v2.3 (TYER, read-only here) and ASF/WMA (WM/Year); accepted in ID3v2.4, MP4, Vorbis Comment, and APEv2.")
            ),
            Example(
                id: "year-date",
                value: "2024-06-02",
                note: String(localized: "Calendar date. Defined by ID3v2.4 (TDRC, which also allows 2024-06) and RIFF INFO (ICRD, YYYY-MM-DD only, read-only here); common convention for MP4 (©day), Vorbis Comment, and APEv2.")
            ),
            Example(
                id: "year-id3-utc",
                value: "2024-06-01T16:30:00",
                note: String(localized: "ID3v2.4 UTC timestamp (spec format, no Z). For timed text tags in MP4, Vorbis Comment, APEv2, or ASF/WMA, 2024-06-01T16:30:00Z (RFC 3339) is a practical convention.")
            ),
        ],
        formatNote: String(localized: "ID3v2.4 defines TDRC as recording time; AudioMator maps it to Year without assigning that meaning to Year in other formats. MP4, Vorbis Comment, APEv2, and ASF/WMA do not require one date syntax—treat these examples as references, not input rules."),
        editingSummary: String(localized: "Edit in the Inspector (shown by default) or Metadata Editor. Year stays separate from Date, Release Date, and Original Release Date, and formats that support full dates or timestamps keep their full text."),
        pickerAvailabilityNote: String(localized: "Inspector: the calendar button requires a writable non-ID3v2.3 route on every selected file, and WAV files need a known ID3v2.4 tag. Metadata Editor: Choose Date… appears for MP4 Year (©day), raw DATE on MP4 and ASF/WMA, and raw YEAR on Vorbis Comment and APEv2. ID3v2.4 raw DATE (shown as Year), ID3v2.4 raw YEAR, and mixed MP4/ASF plus Vorbis/WavPack raw DATE selections stay text-only."),
        pickerTimeFormat: .id3OrUTCText
    )

    private static let standaloneDateGuidance = ValueGuidance(
        examples: [
            Example(
                id: "date-iso",
                value: "2024-06-02",
                note: String(localized: "Calendar date (or 2024 / 2024-06). Practical ISO 8601 convention for Vorbis Comment, APEv2, MP4, ID3v2.4, and ASF/WMA.")
            ),
            Example(
                id: "date-rfc3339",
                value: "2024-06-01T16:30:00Z",
                note: String(localized: "UTC timestamp (RFC 3339). Practical convention for text tags when you need a time of day.")
            ),
        ],
        formatNote: String(localized: "Vorbis Comment, APEv2, MP4 (----:com.apple.iTunes:DATE), ID3v2.4 (TXXX(DATE)), and ASF/WMA leave syntax unspecified. ID3v2.3 uses DDMM in TDAT and is read-only here."),
        editingSummary: String(localized: "Enable Date in Settings → Interface to edit it in the Inspector, or edit it in Metadata Editor. Date stays separate from Year, Release Date, and Original Release Date."),
        pickerAvailabilityNote: String(localized: "Inspector: the calendar button requires a writable non-ID3v2.3 route on every selected file. Metadata Editor: Choose Date… appears for existing MP4 Date (----:com.apple.iTunes:DATE) rows and for raw DATE on Vorbis Comment and WavPack. Adding Date uses raw DATE on Vorbis Comment and WavPack; elsewhere it uses STANDALONEDATE, a text-only key separate from the Inspector’s Date field. Mixed MP4/ASF and Vorbis/WavPack raw DATE selections stay text-only."),
        pickerTimeFormat: .utcTextOnly
    )

    private static let releaseDateGuidance = ValueGuidance(
        examples: [
            Example(
                id: "release-date-iso",
                value: "2024-06-02",
                note: String(localized: "Calendar date (or 2024 / 2024-06). Defined by ID3v2.4 (TDRL); practical convention for MP4, Vorbis Comment, and APEv2.")
            ),
            Example(
                id: "release-date-id3-utc",
                value: "2024-06-01T16:30:00",
                note: String(localized: "ID3v2.4 UTC timestamp (spec format, no Z). For timed text tags in MP4, Vorbis Comment, or APEv2, 2024-06-01T16:30:00Z (RFC 3339) is a practical convention.")
            ),
        ],
        formatNote: String(localized: "MP4, Vorbis Comment, and APEv2 store Release Date as freeform text with no required syntax. Other tools, such as MusicBrainz Picard, often store an edition’s release date in Year or Date instead."),
        editingSummary: String(localized: "Edit in the Inspector (shown by default) or Metadata Editor. Release Date stays separate from Year, Date, and Original Release Date."),
        pickerAvailabilityNote: String(localized: "Inspector: the calendar button requires a writable non-ID3v2.3 route on every selected file (ID3v2.4, MP4, Vorbis Comment, or APEv2). Metadata Editor: Choose Date… appears for raw RELEASEDATE on ID3v2.4, MP4, Vorbis Comment, and APEv2. Existing RELEASETIME rows display as Release Date without renaming their key and stay text-only."),
        pickerTimeFormat: .id3OrUTCText
    )

    private static let originalReleaseDateGuidance = ValueGuidance(
        examples: [
            Example(
                id: "orig-date-iso",
                value: "1973-03-01",
                note: String(localized: "Calendar date (or 1973 / 1973-03). Defined by ID3v2.4 (TDOR) and used by MusicBrainz Picard for MP4, Vorbis Comment, and APEv2.")
            ),
            Example(
                id: "orig-date-year",
                value: "1973",
                note: String(localized: "Four-digit year. Defined by ID3v2.3 (TORY, read-only here) and conventional for ASF/WMA (WM/OriginalReleaseYear).")
            ),
            Example(
                id: "orig-date-id3-utc",
                value: "1973-03-01T00:00:00",
                note: String(localized: "ID3v2.4 UTC timestamp (spec format, no Z). For timed text tags in MP4, Vorbis Comment, APEv2, or ASF/WMA, 1973-03-01T00:00:00Z (RFC 3339) is a practical convention.")
            ),
        ],
        formatNote: String(localized: "ASF/WMA defines WM/OriginalReleaseYear as text traditionally holding a four-digit year. MP4, Vorbis Comment, and APEv2 leave syntax unspecified."),
        editingSummary: String(localized: "Enable Original Release Date in Settings → Interface to edit it in the Inspector, or edit it in Metadata Editor. It stays separate from Year, Date, and Release Date."),
        pickerAvailabilityNote: String(localized: "Inspector: the calendar button requires a writable non-ID3v2.3 route on every selected file. Metadata Editor: Choose Date… appears for raw ORIGINALDATE on ID3v2.4, MP4, Vorbis Comment, and APEv2. ASF/WMA raw keys and ORIGINAL YEAR stay text-only."),
        pickerTimeFormat: .id3OrUTCText
    )

    private static let itunesPurchaseDateGuidance = ValueGuidance(
        examples: [
            Example(
                id: "purchase-rfc3339",
                value: "2024-06-01T16:30:00Z",
                note: String(localized: "UTC timestamp (RFC 3339). Practical convention for text tags in ID3v2.4, Vorbis Comment, and APEv2.")
            ),
            Example(
                id: "purchase-date",
                value: "2024-06-02",
                note: String(localized: "Calendar date. Practical convention for text tags when only the date is known.")
            ),
        ],
        formatNote: String(localized: "Apple’s documentation does not specify a single syntax for native MP4 purd; store files and tools vary (for example, space-separated date-time strings or ISO 8601 UTC). Text-tag conventions do not govern MP4 purd."),
        editingSummary: String(localized: "Edit in Metadata Editor only—this field is not an Inspector row and stays separate from Year, Date, Release Date, and Original Release Date."),
        pickerAvailabilityNote: String(localized: "Metadata Editor: Choose Date… appears for raw ITUNESPURCHASEDATE on ID3v2.4, Vorbis Comment, and APEv2. For MP4/M4A, use the native iTunes Purchase Date (purd) row and enter the value directly. Any pre-existing legacy text row stays separate."),
        pickerTimeFormat: .utcTextOnly
    )
}
