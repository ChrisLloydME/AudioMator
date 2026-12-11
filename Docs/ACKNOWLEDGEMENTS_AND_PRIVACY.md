# Acknowledgements & Privacy

AudioMator is a local-first metadata editor. It reads and writes the audio files you choose on your Mac and uses the network only when you explicitly start an online feature or opt in to automatic software updates in Settings → General.

This disclosure describes the current implementation, verified by source inspection on 2026-12-07. The in-app Privacy sheet (Settings → About → Privacy…) is generated from `NetworkServiceDisclosure`; both should be updated together when network behavior changes.

## Third-Party Foundations

The in-app Acknowledgements sheet (Settings → About → Acknowledgements…) lists the five bundled software entries — AudioMator, TagLib, TagLibAudioMetadata, utf8-cpp (utfcpp), and Sparkle — and opens their full license texts. The service, interoperability, and inspiration acknowledgements below are documented here; they are not bundled license entries in that sheet. The current build product also contains the six license files at the top level of `AudioMator.app/Contents/Resources`. The About panel identifies TagLib and displays its upstream copyright.

### AudioMator

- Project: <https://github.com/ChrisLloydME/AudioMator>
- License: GNU Affero General Public License v3.0 (AGPL-3.0).
- Copyright: Copyright © 2025–2026 Christopher Lloyd.
- Bundle resource: `AudioMator-AGPL-3.0.txt`.

### TagLib

- Project: <https://github.com/taglib/taglib/tree/v2.3.1>
- Website: <https://taglib.org/>
- Role: low-level audio metadata parsing, writing, raw property-map inspection, format capability discovery, and artwork operations, used through the `TagLibAudioMetadata` Swift package.
- Bundled version reported by the framework: TagLib 2.3.1.
- Copyright: Copyright (C) 2002–2008 Scott Wheeler and TagLib contributors.
- Licenses: GNU Lesser General Public License v2.1 (LGPL-2.1) or Mozilla Public License 1.1 (MPL-1.1).
- Bundle resources: `TagLib-LGPL-2.1.txt`, `TagLib-MPL-1.1.txt`.

TagLib is linked as a separate dynamic framework inside the app. Releases must keep the copyright and license notices, include the applicable license text, and identify the corresponding TagLib source. If the pinned package applies patches to TagLib, identify the modified source rather than only the upstream tag. AudioMator's AGPL-3.0 source is public, so recipients can rebuild or relink the app.

### TagLibAudioMetadata

- Project: <https://github.com/ChrisLloydME/TagLibAudioMetadata>
- Role: Swift Package Manager dependency that exposes the TagLib-backed metadata manager used by AudioMator.
- Version: exact published `0.8.5`, revision `4abb29d4ba73db6abb14079e5a1382b4bdeb9b76`; [release source](https://github.com/ChrisLloydME/TagLibAudioMetadata/tree/0.8.5).
- License: MIT License.
- Copyright: Copyright (c) 2026 Christopher Lloyd.
- Bundle resource: `TagLibAudioMetadata-MIT.txt`.

The app resolves this package as an external dependency. It does **not** vendor, trim, or bundle a local copy of TagLib source in this repository. The MIT notice remains in the app bundle because the MIT License requires the notice to accompany copies of the Software.

### utf8-cpp (utfcpp)

- Project: <https://github.com/nemtrif/utfcpp>
- Role: UTF-8 conversion library bundled inside the TagLib framework.
- License: Boost Software License 1.0.
- Copyright: Copyright 2006 Nemanja Trifunovic.
- Bundle resource: `utfcpp-Boost-1.0.txt`.

### Sparkle

- Project: <https://github.com/sparkle-project/Sparkle/tree/2.10.1>
- Website: <https://sparkle-project.org/>
- Role: macOS software update framework bundled as `Sparkle.framework` for manual and opt-in automatic update checks, signed appcast and update ZIP verification, download, and installation.
- Version: pinned `2.10.1`, revision `ab7d71291238df6e0492143b120c9b696a35f603`.
- Copyright: Copyright (c) 2006–2017 Andy Matuschak and Sparkle contributors.
- License: MIT License, plus upstream external notices (`bsdiff`/`bspatch` BSD 2-Clause, `sais-lite` MIT, `ed25519` zlib, and `SUSignatureVerifier` BSD 2-Clause).
- Bundle resource: `Sparkle-LICENSE.txt`.

### MusicBrainz

- Service: <https://musicbrainz.org/>
- Role: optional metadata search, release/recording lookup, relationship lookup, and tag-assist workflows.

MusicBrainz is a web service, not source code bundled with AudioMator. The app sends a descriptive `User-Agent` and spaces requests at roughly one per 1.1 seconds.

### Apple iTunes Search API

- Documentation: <https://developer.apple.com/library/archive/documentation/AudioVideo/Conceptual/iTuneSearchAPI/>
- Role: optional Apple catalog search, link/UPC/store-ID lookup, metadata comparison, selected tag writing, and artwork candidate discovery.

The iTunes Search API is an Apple web service, not source code bundled with AudioMator.

### LRCLIB

- Service: <https://lrclib.net/>
- Role: optional synced-lyrics search and preview.

LRCLIB is a public lyrics service, not source code bundled with AudioMator.

### MuseAmp compatibility

- Project: <https://github.com/Lakr233/MuseAmp>
- License: MIT License, copyright (c) 2026 @Lakr233.
- Role: optional compatibility feature that writes MuseAmp album/track IDs into the Comment field.

AudioMator is an independent project and is not affiliated with, endorsed by, or sponsored by MuseAmp or its developers. No MuseAmp source code is copied into AudioMator; the acknowledgement is retained for completeness.

### iTunes Artwork Finder inspiration

- Project: <https://github.com/bendodson/itunes-artwork-finder>
- License: Unlicense (public-domain dedication).
- Role: inspiration for the album artwork lookup approach.

AudioMator's current artwork implementation is written in Swift in this repository. No source code from the project is copied into AudioMator.

### GitHub Releases

- Releases: <https://github.com/ChrisLloydME/AudioMator/releases>
- Role: published release metadata, standalone release notes (via the GitHub API), and hosted signed Sparkle appcast and update ZIP archives for packaged releases.

AudioMator release tags use the form `V<version>B<build>`, for example `V3.0.3B3612` for the current project values.

## Local-First Behavior

- Metadata reading and writing happen on device.
- Artwork replacement from local images or clipboard data happens on device.
- Track renumbering, filename metadata extraction, metadata-to-filename conversion, raw property-map editing, and metadata dump inspection run locally.
- The app does not upload audio file contents.
- The app does not upload embedded artwork from your files as part of editing.
- The app does not include telemetry, analytics, or crash reporting.

## File Access

- Current Session imports are session-only.
- Watched folders are persisted with security-scoped bookmarks.
- AudioMator explains sandbox file access during onboarding and can request the exact folder needed for a transactional save.
- It does not scan an authorized save folder unless you add it as a watched folder or import from it.
- It can reveal files in Finder, open them with the default app, and copy paths.
- Folder bookmarks and preferences are stored locally in app preferences. The save issue log and rename recovery journal are stored locally in Application Support. In packaged releases, Sparkle stores its update-check preferences locally and caches downloaded or staged update packages under `Caches` (pruned after 10 days); see [Configuration](Reference/CONFIGURATION.md#local-persistence) and [Security and Data Integrity](Security/SECURITY_AND_DATA_INTEGRITY.md#data-at-rest).

## Network Activity

Network requests occur only for features you explicitly invoke or opt into. Opening the Online Metadata window or choosing a source only seeds local query fields and shows the provider picker; MusicBrainz, iTunes, and LRCLIB each start requests only from their own explicit Search/Return action, LRCLIB Auto Apply, or the explicit Find in MusicBrainz command. Sparkle automatic update checks and automatic update downloads are disabled by default and run in the background only if you enable them during the Welcome screen or in **Settings → General → Updates**. All requests are HTTP GETs with no request body, authentication header, or credential; no audio file bytes or full file paths are uploaded.

### MusicBrainz

- Host: `musicbrainz.org`
- Purpose: search, metadata reference, release/recording lookup, relationship lookup, and tag-assist workflows.
- Data sent: a search query or MusicBrainz ID. Query terms can be derived from tags, file names, parent or grandparent directory names, or typed input, and may include title, artist, album, album artist, track number, track total, duration, release date/year, release country, release status, media format, release MBID, recording MBID, ISRC, barcode, or user-entered search text/filters. Lookups send a recording or release MBID with a fixed request-option list. No full file path or audio bytes are sent.
- Data received: recordings, releases, release groups, media/track listings, credits, identifiers, dates, labels, catalog numbers, countries, genres, tags, ratings, and relationship metadata.
- The app sends a descriptive `User-Agent` and spaces requests at roughly one per 1.1 seconds.

### iTunes Search API and artwork lookup

- Hosts requested by the app:
  - `itunes.apple.com` for search/lookup,
  - `is5-ssl.mzstatic.com` and `a5.mzstatic.com` for rewritten artwork URLs,
  - the host in Apple's returned `artworkUrl100` for thumbnail/standard artwork.
- Purpose: Apple catalog metadata search, UPC/link/store-ID lookup, selected tag writing, and artwork candidate discovery/download.
- Data sent includes the selected storefront country. iTunes metadata requests also include a language code when you choose a storefront alternative; artwork lookups omit language because artwork is language-independent. Requests send a search term (derived from tags, file names, or parent/grandparent folder names, or typed manually) and the media/entity/limit parameters, or an iTunes album/track ID or UPC for lookup. An Apple Music or iTunes link supplies an ID for lookup. Track number, disc number, duration, iTunes artist ID, and catalog ID are used locally. No full file path or audio bytes are sent.
- Data received: album and track metadata, dates, genres, explicit flags, copyright, Apple IDs, artwork URLs, and image files selected for preview.
- The app does not restrict artwork downloads to a fixed host list; Apple-returned URLs can reference other Apple artwork hosts.

### LRCLIB

- Host: `lrclib.net`
- Purpose: search and preview synced lyrics for a selected track.
- Data sent: the `track_name`, `artist_name`, `album_name`, and, when known, `duration` query parameters. Values come from tags when present; missing values can be derived from the file name (title) and from parent or grandparent (or higher ancestor) folder names (artist and album, including an “Artist - Album” folder split and skipping disc folders such as “CD1”). No full file path or audio bytes are sent.
- Data received: candidate track/artist/album/duration, synced/plain lyrics availability, and lyrics text selected for preview or application.

### Release notes and software updates

- **Standalone release notes** (`api.github.com`):
  - Purpose: load the published AudioMator release list for Settings → About → Release Notes….
  - Data sent: standard GitHub API `GET` request (`https://api.github.com/repos/ChrisLloydME/AudioMator/releases?per_page=50`) with standard request headers; no audio files and no credentials.
- **Software update checks** (`github.com`, plus GitHub release download redirect hosts):
  - Purpose: check for a newer AudioMator release on user request (or on Sparkle's schedule when enabled during the Welcome screen or in Settings → General) and download and install a signed update via Sparkle after confirmation or on quit when automatic downloads are enabled.
  - Data sent: HTTPS requests from Sparkle (user-initiated by default, or scheduled when opted in) for the configured signed appcast (in releases packaged by the GitHub Actions workflow, `https://github.com/ChrisLloydME/AudioMator/releases/latest/download/appcast.xml`) and, when you choose to install an update or enable automatic update downloads, the signed update ZIP (`https://github.com/ChrisLloydME/AudioMator/releases/download/<tag>/AudioMator.<build>.zip`, which GitHub redirects to its download host). No audio files and no credentials are sent.
  - Builds packaged locally with `scripts/package-sparkle-update.py` contact the HTTPS appcast and download URLs supplied to that script. Unconfigured local builds do not start Sparkle and instead open `https://github.com/ChrisLloydME/AudioMator/releases` in your default browser.

### Embedded web pages

MusicBrainz release/recording pages and Apple-provided track/collection pages can be displayed in an embedded `WKWebView`. Initial page URLs and subsequent page navigation are restricted to HTTPS on `apple.com` and `musicbrainz.org`, including subdomains. Browser storage is non-persistent. Pages may load images, scripts, and other subresources from additional hosts and use session cookies; the navigation allow-list does not filter those subresources.

## What AudioMator Does Not Send

- Local audio file contents.
- Embedded artwork from your files as part of routine reading/writing.
- Telemetry, analytics, or crash reports.
- Credentials or API tokens (the app stores none).
- Automatic background metadata queries. Opening Online Metadata, choosing a source tile, returning to Sources, or reopening the window does not start a provider request; an explicit Search/Return, Auto Apply, or Find in MusicBrainz action is required. Automatic software update checks are also disabled by default unless you turn them on during the Welcome screen or in **Settings → General → Updates**.

## Update Checks

By default, update checks are started manually by the user (**AudioMator → Check for Updates…** or **Settings → About → Check for Updates…**). Automatic background checks (`SUEnableAutomaticChecks`) and automatic update downloads (`SUAutomaticallyUpdate`) default to `false` in `Config/Info.plist`, and `SUAllowsAutomaticUpdates` is omitted so automatic downloads can only be enabled when automatic checks are turned on.

In a packaged release, you can opt in to **Automatically Check for Updates** and **Automatically Download Updates** during the Welcome screen's **Automatic Software Updates** page or in **Settings → General → Updates**. Sparkle fetches the signed appcast from GitHub Releases, verifies its Ed25519 signature against the bundled public key (`SURequireSignedFeed`), and shows the update prompt if a newer build is available (or downloads and stages it for install on quit when automatic downloads are enabled). Sparkle always verifies the update ZIP's Ed25519 signature before extraction (`SUVerifyUpdateBeforeExtraction`), and `AppTerminationGuard` still protects active file operations and unsaved edits before quit. In an unconfigured local build without `SUFeedURL` and `SUPublicEDKey`, the automatic update switches stay disabled and **Check for Updates…** opens GitHub Releases in your default browser instead.

Standalone release notes in **Settings → About → Release Notes…** remain separate from Sparkle and continue to load from the GitHub Releases API (`api.github.com`).

## Practical Privacy Summary

If you stay inside local editing features and leave automatic updates disabled, AudioMator stays offline. If you use MusicBrainz, iTunes metadata/artwork lookup, LRCLIB lyrics lookup, release notes, manual update checks, or opt-in automatic updates, only the request information needed for that feature is sent. The audio file contents remain local.

## Contact

E-mail: AudioMator@lloydME.com

See [Security and Data Integrity](Security/SECURITY_AND_DATA_INTEGRITY.md) for security limitations and vulnerability reporting.

## Metadata help references

The built-in [Metadata Field Guide](Product/METADATA_FIELD_GUIDE.md) is bundled and works offline. Selecting a reference explicitly opens an HTTPS page in the default browser on ID3.org, Xiph.Org (including XiphWiki), Apple Developer, Microsoft Learn, TagLib, MusicBrainz/Picard, AcoustID, or RFC Editor. AudioMator sends no file path or track metadata with these fixed URLs. Browser privacy settings and the selected website govern that visit. No background help download or embedded web page is added. Explanations are original paraphrases with attribution links; no external documentation is bundled verbatim.

The built-in iTunes Store genre ID lookup is embedded in the app and works offline without making network requests. [iTunes Genre ID lookup](Product/METADATA_FIELD_GUIDE.md#itunes-genre-id-lookup)
