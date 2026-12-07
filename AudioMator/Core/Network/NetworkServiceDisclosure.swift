import Foundation

enum NetworkServiceDisclosure {
    struct Entry: Identifiable, Equatable {
        enum ID: String, CaseIterable {
            case iTunesArtwork
            case musicBrainz
            case lrclib
            case releaseNotes
            case softwareUpdates
            case metadataHelpReferences
            case providerWebPages
        }

        let id: ID
        let title: String
        let domains: [String]
        let sentDataSummary: String
        let purpose: String
        var hostLabel: String {
            "Target host\(domains.count == 1 ? "" : "s"): \(domains.joined(separator: ", "))"
        }
    }

    enum iTunesArtwork {
        static let searchHost = "itunes.apple.com"
        static let highResolutionArtworkHost = "is5-ssl.mzstatic.com"
        static let uncompressedArtworkHost = "a5.mzstatic.com"

        static let domains = [
            searchHost,
            highResolutionArtworkHost,
            uncompressedArtworkHost
        ]

        static let sentDataSummary = String(localized: "iTunes search requests send a search term, the selected storefront country, and the media, entity, and limit parameters, or a lookup by Apple album/track ID or UPC. Apple Music and iTunes links supply an ID for lookup. iTunes metadata requests include a language code when you choose a language other than the storefront default. The search term can be derived from tags, file names, and parent or grandparent folder names (title, artist, album, album artist) or typed manually. Track number, disc number, duration, iTunes artist ID, and catalog ID are not URL parameters; they are used locally for matching. No full file path, file contents, or audio bytes are sent. Artwork downloads request an Apple-returned artwork URL, so Apple may direct the app to an Apple artwork host beyond the hosts listed here.")
    }

    enum MusicBrainz {
        nonisolated static let host = "musicbrainz.org"
        nonisolated static let webHost = "www.musicbrainz.org"
        nonisolated static let webBaseURLString = "https://\(host)"

        static let domains = [
            host
        ]

        nonisolated static let acceptedLinkDomains = [
            host,
            webHost
        ]

        static let sentDataSummary = "MusicBrainz requests send a search query or a MusicBrainz ID. Query terms can be derived from the selected files’ tags, file names, and parent or grandparent folder names, and may include title, artist, album, album artist, track number, track total, duration, release date/year, release country, release status, media format, release MBID, recording MBID, ISRC, and barcode, plus any search text, release filters, or MusicBrainz link you enter. Lookups send a recording or release MBID with a fixed request-option list. No full file path, file contents, or audio bytes are sent."

        nonisolated static func webURL(path: String) -> URL? {
            URL(string: "\(webBaseURLString)\(path)")
        }
    }

    enum LRCLIB {
        static let host = "lrclib.net"

        static let domains = [
            host
        ]

        static let sentDataSummary = "LRCLIB search sends the track name, artist name, album name, and, when known, duration as the track_name, artist_name, album_name, and duration query parameters. Values come from the selected file’s tags when present; missing values can be derived from the file name (title) and from parent or grandparent (or higher ancestor) folder names (artist and album, including an “Artist - Album” folder split and skipping disc folders such as “CD1”). No full file path, file contents, or audio bytes are sent."
    }

    enum ProviderWebPages {
        nonisolated static let allowedHostSuffixes = ["apple.com", "musicbrainz.org"]
        static let sentDataSummary = String(localized: "Opening a provider page sends its URL and standard browser requests to Apple or MusicBrainz, including their subdomains. Embedded pages use non-persistent browser storage. Their images, scripts, and other subresources may contact additional hosts; the page navigation allow-list does not filter subresources.")
    }

    enum ReleaseNotes {
        static let host = "api.github.com"
        static let sentDataSummary = "Standalone release-note requests use the GitHub Releases API with standard request headers to load the published release list. No audio file content or credentials are sent."
    }

    enum SoftwareUpdates {
        static let releasesHost = "github.com"

        static let domains = [
            releasesHost
        ]

        static let sentDataSummary = "By default, update checks are started manually by you; automatic background checks and automatic update downloads are disabled unless you enable them during setup or in Settings → General. In packaged releases, Sparkle fetches the signed appcast and update ZIP from GitHub Releases (which may redirect to GitHub download hosts) and verifies both Ed25519 signatures before extraction. Unconfigured local builds open GitHub Releases in your default browser instead. No audio file content or credentials are sent."
    }

    static let allDisclosures: [Entry] = [
        Entry(
            id: .iTunesArtwork,
            title: "iTunes Search API and artwork lookup",
            domains: iTunesArtwork.domains,
            sentDataSummary: iTunesArtwork.sentDataSummary,
            purpose: "Searching Apple catalog metadata, reviewing album and track results, preparing selected metadata writes, previewing artwork, downloading selected artwork, and applying chosen values locally."
        ),
        Entry(
            id: .musicBrainz,
            title: "MusicBrainz browser and search",
            domains: MusicBrainz.domains,
            sentDataSummary: MusicBrainz.sentDataSummary,
            purpose: "Searching, reviewing, and applying MusicBrainz metadata."
        ),
        Entry(
            id: .lrclib,
            title: "LRCLIB lyrics search",
            domains: LRCLIB.domains,
            sentDataSummary: LRCLIB.sentDataSummary,
            purpose: "Searching for synced lyrics, reviewing matches, and applying selected lyrics locally."
        ),
        Entry(
            id: .metadataHelpReferences,
            title: String(localized: "Metadata help references"),
            domains: ["id3.org", "www.xiph.org", "wiki.xiph.org", "picard-docs.musicbrainz.org", "musicbrainz.org", "developer.apple.com", "acoustid.org", "taglib.org", "learn.microsoft.com", "www.rfc-editor.org"],
            sentDataSummary: String(localized: "Only an explicitly selected reference URL is opened in your default browser. AudioMator does not send file paths or metadata. The browser handles the website request."),
            purpose: String(localized: "Reading official field documentation. The built-in guide is available offline.")
        ),
        Entry(
            id: .providerWebPages,
            title: String(localized: "Embedded provider pages"),
            domains: ProviderWebPages.allowedHostSuffixes,
            sentDataSummary: ProviderWebPages.sentDataSummary,
            purpose: String(localized: "Viewing selected Apple Music, iTunes, and MusicBrainz pages. HTTPS page navigation is limited to these domains and their subdomains.")
        ),
        Entry(
            id: .releaseNotes,
            title: "Release notes",
            domains: [ReleaseNotes.host],
            sentDataSummary: ReleaseNotes.sentDataSummary,
            purpose: "Loading standalone published AudioMator release notes via the GitHub API."
        ),
        Entry(
            id: .softwareUpdates,
            title: "Software update checks",
            domains: SoftwareUpdates.domains,
            sentDataSummary: SoftwareUpdates.sentDataSummary,
            purpose: "Checking for newer AudioMator releases manually or on Sparkle’s schedule when enabled during setup or in Settings → General, and downloading and installing signed updates after confirmation or on quit when automatic downloads are enabled."
        ),
    ]
}
