# Third-Party Notices

This file summarizes third-party software, services, and project influences used by AudioMator. It is not a substitute for the upstream license texts.

The app bundle includes the full license texts listed below at the top level of `AudioMator.app/Contents/Resources`; this was verified in the current build product on 2026-12-06. The in-app **Acknowledgements** sheet (Settings → About → Acknowledgements…) lists the five bundled software entries — AudioMator, TagLib, TagLibAudioMetadata, utf8-cpp (utfcpp), and Sparkle — and opens the bundled texts. The About panel also identifies TagLib and displays its upstream copyright. Service, interoperability, and inspiration acknowledgements in this file are not bundled license entries.

## AudioMator

- **Project**: AudioMator
- **Source**: https://github.com/ChrisLloydME/AudioMator
- **License**: GNU Affero General Public License v3.0 (AGPL-3.0); see the repository [`LICENSE`](../LICENSE).
- **App bundle resource**: `AudioMator-AGPL-3.0.txt`.

## TagLib

- **Project**: TagLib audio metadata library
- **Version reported by the bundled framework**: 2.3.1
- **Website**: https://taglib.org/
- **Source**: https://github.com/taglib/taglib/tree/v2.3.1 (tag `v2.3.1`, commit `54ae7d8ac45755e286a5c574280f48d5bef93aef`)
- **Copyright**: Copyright (C) 2002–2008 Scott Wheeler and TagLib contributors.
- **Usage in this repository**: AudioMator uses TagLib through the `TagLibAudioMetadata` Swift package for audio metadata reading, metadata writing, format capability discovery, raw property-map inspection, and artwork operations. The build bundles TagLib as `AudioMator.app/Contents/Frameworks/TagLibAudioMetadataTagLib.framework` (verified in the current Debug build product).
- **App bundle resources**: `TagLib-LGPL-2.1.txt` and `TagLib-MPL-1.1.txt`.

### Licensing

TagLib is third-party open-source software and is not public domain.

TagLib is dual-licensed. For compliant use, choose and comply with at least one of these license paths:

- GNU Lesser General Public License v2.1 (LGPL-2.1)
- Mozilla Public License 1.1 (MPL-1.1)

### Distribution Obligations

A release that contains TagLib must:

1. Note that the application uses TagLib.
2. Preserve the upstream copyright and attribution notices.
3. Include the applicable license text; the app bundle already contains both texts.
4. Make the corresponding TagLib source available. Record the TagLib version and the pinned `TagLibAudioMetadata` version in the release notes.
5. If TagLib itself is modified, publish those TagLib modifications as required by the chosen license path.

TagLib is linked as a separate dynamic framework. AudioMator's AGPL-3.0 source is public, so recipients can rebuild the app or relink it with a modified TagLib.

Confirm that the pinned package builds TagLib from the unmodified `v2.3.1` source before treating the upstream tag as the corresponding source. If the package applies patches, publish or link to the exact modified TagLib source instead.

### Local Project Status

- This repository uses TagLib through a package dependency instead of checking a full TagLib source tree into the app repository.
- This repository includes usage and licensing notices for TagLib in `README.md`, `Docs/ACKNOWLEDGEMENTS_AND_PRIVACY.md`, this file, and the in-app Acknowledgements sheet.
- If future changes vendor TagLib source or modify TagLib itself, maintainers must update these notices and publish required TagLib changes according to the selected license path.

## utf8-cpp (utfcpp)

- **Project**: utf8-cpp (utfcpp)
- **Source**: https://github.com/nemtrif/utfcpp
- **Copyright**: Copyright 2006 Nemanja Trifunovic.
- **Usage in this repository**: UTF-8 conversion library bundled inside the TagLib framework supplied by `TagLibAudioMetadata`.
- **License**: Boost Software License 1.0.
- **App bundle resource**: `utfcpp-Boost-1.0.txt`.

The Boost license permits distribution in machine-executable object form without reproducing the notice, but AudioMator includes the notice and license text so the complete dependency attribution stays discoverable.

## TagLibAudioMetadata

- **Project**: TagLibAudioMetadata
- **Source**: https://github.com/ChrisLloydME/TagLibAudioMetadata.git
- **Pinned version**: exact published `0.8.5`, revision `4abb29d4ba73db6abb14079e5a1382b4bdeb9b76`; [release source](https://github.com/ChrisLloydME/TagLibAudioMetadata/tree/0.8.5).
- **Copyright**: Copyright (c) 2026 Christopher Lloyd.
- **License**: MIT License.
- **Usage in this repository**: Swift Package Manager dependency that exposes the TagLib-backed APIs consumed by AudioMator's metadata pipeline.
- **App bundle resource**: `TagLibAudioMetadata-MIT.txt`.
- **Not vendored**: AudioMator does not include a local copy of this package or of TagLib source in this repository.

The MIT License requires the copyright and permission notice to accompany copies or substantial portions of the Software. Keep the MIT notice in the app bundle even though the package author also maintains AudioMator.

## Sparkle

- **Project**: Sparkle
- **Website**: https://sparkle-project.org/
- **Source**: https://github.com/sparkle-project/Sparkle/tree/2.10.1
- **Pinned version**: `2.10.1`, revision `ab7d71291238df6e0492143b120c9b696a35f603`.
- **Copyright**: Copyright (c) 2006–2017 Andy Matuschak and Sparkle contributors.
- **License**: MIT License, plus upstream external notices included in Sparkle's `LICENSE`:
  - `bspatch.c` and `bsdiff.c` (bsdiff 4.3, Copyright 2003–2005 Colin Percival) — BSD 2-Clause License,
  - `sais.c` and `sais.h` (sais-lite, Copyright (c) 2008–2010 Yuta Mori) — MIT License,
  - portable C implementation of Ed25519 (Copyright (c) 2015 Orson Peters) — zlib License,
  - `SUSignatureVerifier.m` (Copyright (c) 2011 Mark Hamlin) — BSD 2-Clause License.
- **Usage in this repository**: Swift Package Manager dependency bundled as `AudioMator.app/Contents/Frameworks/Sparkle.framework` for manual and opt-in automatic software update checks, signed appcast/archive verification, download, and installation.
- **App bundle resource**: `Sparkle-LICENSE.txt` (copied from `AudioMator/Resources/Licenses/Sparkle-LICENSE.txt` in normal Xcode builds and verified byte-for-byte against the Sparkle distribution's `LICENSE` by `scripts/package-sparkle-update.py`).

Retain the complete upstream Sparkle `LICENSE` file (both the MIT notice and the external notices section) in every distributed app bundle.

## iTunes Artwork Finder

- **Project**: iTunes Artwork Finder
- **Source**: https://github.com/bendodson/itunes-artwork-finder
- **Usage in this repository**: inspiration for the original album artwork lookup workflow and result transformation approach. AudioMator's current iTunes metadata and artwork implementation is written in Swift in this repository.
- **Upstream license**: Unlicense (public-domain dedication).

No source code from this project is copied into AudioMator. The acknowledgement is retained even though the Unlicense does not require attribution.

## Apple iTunes Search API

- **Service documentation**: https://developer.apple.com/library/archive/documentation/AudioVideo/Conceptual/iTuneSearchAPI/
- **Usage in this repository**: optional web-service lookup for Apple catalog album and track metadata, UPC/link/store-ID lookup, metadata comparison, selected local tag writing, and artwork candidate discovery.

### Service Notice

The iTunes Search API is an Apple web service. See [Acknowledgements and Privacy](ACKNOWLEDGEMENTS_AND_PRIVACY.md#itunes-search-api-and-artwork-lookup) for the data sent by metadata and artwork requests.

## MusicBrainz

- **Service**: MusicBrainz
- **Website**: https://musicbrainz.org/
- **Usage in this repository**: optional web-service lookup for metadata search, release/recording lookup, relationship lookup, and tag-assist workflows. AudioMator's MusicBrainz client, query builder, and result mapping are written in Swift in this repository.

### Service Notice

MusicBrainz is a public web service, not third-party source code bundled into AudioMator. Keep privacy disclosures current when changing the MusicBrainz lookup flow, because queries may include metadata-derived search terms or identifiers. The app sends a descriptive `User-Agent` and spaces requests at roughly one per 1.1 seconds.

## LRCLIB

- **Project / service**: LRCLIB
- **Source**: https://github.com/tranxuanthang/lrclib
- **Usage in this repository**: optional web-service lookup for synced lyrics candidates. AudioMator's LRCLIB client implementation is written in Swift in this repository.

### Service Notice

LRCLIB is a public lyrics service, not third-party source code bundled into AudioMator. Keep privacy disclosures current when changing the LRCLIB lookup flow, because queries may include metadata-derived title, artist, album, and duration values.

## MuseAmp

- **Project**: MuseAmp
- **Source**: https://github.com/Lakr233/MuseAmp
- **Upstream license**: MIT License, copyright (c) 2026 @Lakr233.
- **Usage in this repository**: optional compatibility feature that writes MuseAmp album/track IDs into the Comment field. AudioMator is an independent project and is not affiliated with, endorsed by, or sponsored by MuseAmp or its developers.
- **Status**: opt-in; the feature runs only when the user enables MuseAmp Compatibility.

No MuseAmp source code is copied into AudioMator. The acknowledgement and license record are retained for completeness because the feature interoperates with MuseAmp data.

## GitHub Releases

- **Service**: GitHub Releases
- **Repository**: https://github.com/ChrisLloydME/AudioMator/releases
- **Usage in this repository**: source of truth for AudioMator published releases, standalone release notes via the GitHub API (`api.github.com`), and hosted signed Sparkle appcast and update ZIP archives (`github.com` and GitHub's release download hosts) in packaged releases. Unconfigured local builds open `github.com` release pages in the default browser.

### Service Notice

GitHub Releases is a web service, not third-party source code bundled into AudioMator. Standalone release notes read the published release list from `api.github.com`. Packaged releases use Sparkle to fetch the signed `appcast.xml` and `AudioMator.<build>.zip` from GitHub Releases on user request (or on Sparkle's schedule when automatic updates are enabled in Settings → General), and verify both Ed25519 signatures before extraction. AudioMator release tags use the form `V<version>B<build>`, for example `V3.0.3B3612` for the current project values.

## Bundled License Resources

| Component | App bundle resource | License |
| --- | --- | --- |
| AudioMator | `AudioMator-AGPL-3.0.txt` | AGPL-3.0 |
| TagLib | `TagLib-LGPL-2.1.txt`, `TagLib-MPL-1.1.txt` | LGPL-2.1 or MPL-1.1 |
| TagLibAudioMetadata | `TagLibAudioMetadata-MIT.txt` | MIT |
| utf8-cpp (utfcpp) | `utfcpp-Boost-1.0.txt` | Boost Software License 1.0 |
| Sparkle | `Sparkle-LICENSE.txt` | MIT + external notices (BSD 2-Clause, MIT, zlib) |

The release artifact gate checks that all six files are present and non-empty in `Contents/Resources`. The in-app Acknowledgements sheet loads the texts by resource name and shows a fallback when a text is missing. Verify that the shipped app opens each license during manual acceptance.

The published 0.8.5 package manifest pins the TagLib 2.3.1 revision 3 XCFramework asset with SHA-256 `91412f2b444baee4069a37eb38250d195e45e8a0ee629b50d437aa9fc2864aa5`. The bundled license terms match the published package. AudioMator retains the utfcpp attribution and trims a trailing blank line from the MPL copy. Normal-project dependency resolution uses the committed `Package.resolved`; the ignored `.tmp/MappingIntegration.xcworkspace` is used only by the explicit local-candidate gate, not for current validation.

## Metadata help references

The built-in [Metadata Field Guide](Product/METADATA_FIELD_GUIDE.md) contains original paraphrases, links to their sources (including Apple Developer documentation), and an embedded offline lookup table of numeric iTunes Store genre IDs. [Metadata help privacy disclosure](ACKNOWLEDGEMENTS_AND_PRIVACY.md#metadata-help-references)
