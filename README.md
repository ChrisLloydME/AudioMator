<p align="center">
  <img src="Docs/Images/AppIcon-1024x1024@1x.png" alt="AudioMator app icon" width="240">
</p>

<h1 align="center">AudioMator</h1>

<p align="center">
  <strong>Your Audio Library’s Best Mate</strong><br> Native macOS Audio Metadata Editor
</p>

<p align="center">
  <img alt="macOS 15.0 or later" src="https://img.shields.io/badge/macOS-15.0%2B-black?style=for-the-badge&logo=apple">
  <img alt="Swift" src="https://img.shields.io/badge/Swift-5%20language%20mode-orange?style=for-the-badge&logo=swift">
  <img alt="License: AGPL-3.0" src="https://img.shields.io/badge/License-AGPL--3.0-blue?style=for-the-badge">
</p>

AudioMator is a local-first audio metadata editor for macOS. It inspects, edits, organizes, and enriches music files through a TagLib-powered pipeline while keeping the audio content on your Mac.

## Features

- **Inspector editing** for common fields, for one file or a multi-file selection.
- **Metadata Editor** for native MP4 fields such as iTunes Store IDs and Explicit, and for TagLib PropertyMap fields with ordered text values.
- **Tag Inspector** for the read-only raw tag/property dump, including compatibility notes.
- **Filename & Metadata** conversion across seven modes: metadata→filename, filename→metadata, metadata→text, text→metadata, metadata→CSV, CSV→metadata, and field copy/cut.
- **Track renumbering** by list or selection order, with direction and a start number. Renumbering submits numeric values and has no zero-padding option.
- **Artwork replacement** from a local image, the photo library, or clipboard data, plus optional iTunes artwork lookup.
- **Metadata Field Guide** — an offline in-app help window explaining every package metadata field, format-specific editing rules, and an embedded iTunes Store genre ID lookup, with optional links to official references.
- **Online metadata** from MusicBrainz, the Apple iTunes Search API, and LRCLIB synced lyrics, always user initiated.
- **Watched folders** with security-scoped bookmarks, expandable on-disk folder hierarchy browsing in the sidebar, debounced rescans, and bounded directory monitoring.
- **Conflict strategies** for Inspector and Metadata Editor drafts when files change on disk.
- **Operation result reporting** with per-item outcomes, cancellation handling, and a local save issue log.
- **MuseAmp compatibility IDs** as an optional integration.

## Screenshot

<p align="center">
  <img src="Docs/Images/Screenshot.png" alt="AudioMator main window">
</p>

More images are available under [`Docs/Images`](Docs/Images).

## Requirements

- macOS 15.0 or later.
- For development: stable Xcode 27 and network access the first time `TagLibAudioMetadata` and `Sparkle` are resolved.

The app is sandboxed, uses Hardened Runtime, and requires user-selected file access for editing.

## Build From Source

```bash
git clone https://github.com/ChrisLloydME/AudioMator.git
cd AudioMator
open AudioMator.xcodeproj
```

Select the `AudioMator` scheme and build. Command-line validation:

```bash
swift test
bash scripts/codex-build.sh --force
```

The full local release gate is:

```bash
bash scripts/validate-release.sh
```

It checks documentation links, runs the policy, core and complete serial app-hosted tests, and validates the artifact from a clean unsigned Release build using the committed package lock. Evidence is stored under `.deriveddata-codex/Validation/`.

The app-hosted test suite must run serially:

```bash
xcodebuild \
  -project AudioMator.xcodeproj \
  -scheme AudioMator \
  -configuration Debug \
  -destination 'platform=macOS' \
  -derivedDataPath .deriveddata-codex \
  -parallel-testing-enabled NO \
  -maximum-parallel-testing-workers 1 \
  test
```

See [Build](Docs/Development/BUILD.md) and [Testing](Docs/Development/TESTING.md) for details, known gaps, and troubleshooting.

## Installation and Distribution

Release artifacts are published at GitHub Releases. The manual GitHub Actions workflow strips and ad-hoc signs the Release app, then uploads its ZIP and the signed Sparkle feed to a release draft. [GitHub Releases](https://github.com/ChrisLloydME/AudioMator/releases) · [Release procedure](Docs/Development/RELEASE.md#draft-macos-release-in-github-actions)

Install the first Sparkle-enabled release manually when upgrading from 3.0.2 or earlier. In a packaged release, **Check for Updates…** checks the signed feed and offers to download and install an available update, and the Welcome screen or **Settings → General → Updates** lets you opt in to automatic update checks and automatic background downloads (both off by default). An unconfigured development build opens GitHub Releases.

## Supported Formats

Readable, writable, and artwork-writable extensions are discovered from `TagLibAudioMetadata` at runtime, and writable fields are preflighted per format. A readable format is not automatically writable, and container behavior differs by format.

The current expected format set, field-capability model, and limitations are documented in [Product Overview → Supported Formats](Docs/Product/OVERVIEW.md#supported-formats), [Metadata Pipeline](Docs/Architecture/METADATA_PIPELINE.md), and [Dependency Limitations](Docs/Reference/DEPENDENCY_LIMITATIONS.md).

## Track and Disc Numbers

Track and disc data is stored as structured fields:

- `Track Number`
- `Total Tracks`
- `Disc Number`
- `Total Discs`

AudioMator submits numeric values and user-facing text intent separately. Containers may normalize combined text such as `02/09` while preserving the numbers; write verification distinguishes normalization from a real mismatch.

Year and Release Date are separate edit intents. MP4 stores Year in `©day` and keeps Date, Release Date, and Original Release Date in distinct registered freeform locations, so a Year edit does not overwrite Release Date.

## Privacy and Network Use

AudioMator is local-first. Ordinary editing, raw inspection, filename tools, renumbering, and local artwork replacement are on-device. The app does not upload audio content and has no telemetry.

Network requests happen only when you explicitly start:

- MusicBrainz lookup (`musicbrainz.org`),
- iTunes metadata/artwork lookup (`itunes.apple.com` and Apple artwork hosts),
- LRCLIB lyrics lookup (`lrclib.net`),
- standalone release notes (`api.github.com`),
- manual or opt-in automatic Sparkle update checks and downloads (`github.com` and GitHub release download hosts in packaged releases, or the configured HTTPS appcast and download hosts; automatic updates are disabled by default and configurable during the Welcome screen or in Settings → General).

Requests can include metadata-, filename-, or parent-folder-derived search terms. Embedded MusicBrainz/Apple pages can load additional web content. Opening a reference link from the Metadata Field Guide opens it in your default browser; AudioMator does not fetch the page itself. See [Acknowledgements and Privacy](Docs/ACKNOWLEDGEMENTS_AND_PRIVACY.md) and [Online Metadata](Docs/Architecture/ONLINE_METADATA.md) for the exact data sent.

## Documentation

The authoritative documentation set starts at [`Docs/README.md`](Docs/README.md).

- [Product Overview](Docs/Product/OVERVIEW.md)
- [User Guide](Docs/Product/USER_GUIDE.md)
- [Architecture Overview](Docs/Architecture/OVERVIEW.md)
- [Metadata Pipeline](Docs/Architecture/METADATA_PIPELINE.md)
- [Metadata Mapping Specification](Docs/Architecture/METADATA_MAPPING_SPEC.md)
- [File Revision and Reload](Docs/Architecture/FILE_REVISION_AND_RELOAD.md)
- [Build](Docs/Development/BUILD.md)
- [Testing](Docs/Development/TESTING.md)
- [Release Engineering](Docs/Development/RELEASE.md)
- [Documentation Maintenance](Docs/Development/DOCUMENTATION.md)
- [Security and Data Integrity](Docs/Security/SECURITY_AND_DATA_INTEGRITY.md)
- [Engineering Evidence](Docs/Engineering/README.md) — dated acceptance and dependency records, not current behavior
- [Contributing](CONTRIBUTING.md)
- [Security Policy](SECURITY.md)
- [Agent Guide](AGENTS.md)

## Repository Layout

```text
AudioMator/            App source
  App/                 Entry points, commands, notifications
  Core/                Shared Foundation/system support
  Domain/              Metadata, rename, exchange, renumber rules
  Features/            Native UI, feature view models, update controller
  Infrastructure/      TagLib adapter, file system, providers, release notes
AudioMatorTests/       App-hosted tests and fixtures
Config/                Info.plist and entitlements
Docs/                  Documentation and images
Tests/                 SwiftPM fast tests
scripts/               Build and validation helpers
```

`AudioMator/` is attached to the app target through Xcode's file-system synchronized root, so app source under that folder compiles into the app. `Package.swift` separately compiles a selected Foundation-only subset of those files for fast tests; it is not the app module. See [Project Structure](Docs/Reference/PROJECT_STRUCTURE.md) and [Configuration](Docs/Reference/CONFIGURATION.md).

## Dependencies

- [`TagLibAudioMetadata`](https://github.com/ChrisLloydME/TagLibAudioMetadata) 0.8.5 — TagLib-backed container metadata operations, verification, and atomic commit. Licensed under the MIT License.
- TagLib 2.3.1 — used through that package and bundled as a dynamic framework; not vendored in this repository. Licensed under LGPL-2.1 or MPL-1.1.
- utf8-cpp (utfcpp) — UTF-8 conversion library bundled with TagLib. Licensed under the Boost Software License 1.0.
- [`Sparkle`](https://github.com/sparkle-project/Sparkle/tree/2.10.1) 2.10.1 — software update framework bundled as a dynamic framework (manual by default, with opt-in automatic checks and downloads). Licensed under the MIT License with upstream external notices (BSD 2-Clause, MIT, zlib).
- Apple frameworks — SwiftUI, AppKit, AVFoundation, CoreMedia, UniformTypeIdentifiers.

The app bundle contains the full license texts for AudioMator and these dependencies, and the in-app Acknowledgements sheet (Settings → About) opens them. See [Third-Party Notices](Docs/THIRD_PARTY_NOTICES.md) for licensing and service obligations.

## License

AudioMator is licensed under the GNU Affero General Public License v3.0. See [`LICENSE`](LICENSE). The complete source code is available at <https://github.com/ChrisLloydME/AudioMator>.

## Contact

E-mail: AudioMator@lloydME.com

In the app, [Help → AudioMator Help](Docs/Product/USER_GUIDE.md#contacting-audiomator-support) lets you copy the email address.

Project: <https://github.com/ChrisLloydME/AudioMator>
