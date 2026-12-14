# Audit verification and reproduction record

Baseline and scope are in the [coverage record](COVERAGE.md). All writable audio inputs were copies or generated fixtures. Scratch builds, result bundles and probe outputs use ignored repository-local paths. No production publishing, interactive AudioMator launch or changes to the inspected implementation occurred.

## Environment and checks

macOS 27.2.1 (26B131), stable Xcode 27.2 (27B52) in `/Applications/Xcode.app`, and FFmpeg/ffprobe 9.1. The host test run was serial under the prescribed project and derived-data root. Initial sandboxed SwiftPM and Xcode invocations could not write the user Library caches. The same invocations passed after obtaining execution access.

| Verification | Observed result |
| --- | --- |
| `swift test --filter AudioMatorCoreLogicTests` | 130 tests, zero failures. |
| `PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s scripts/tests` | 44 tests, zero failures. |
| `python3 scripts/check-doc-links.py` | Initial and closing checks passed across 56 tracked current Markdown files. A direct pass using the same checker also passed all four audit Markdown files. |
| Serial Debug XCTest command below | 1,148 tests, zero failures. XCTest execution summary 294.7 seconds. |
| `PYTHONDONTWRITEBYTECODE=1 bash scripts/validate-release.sh` | Full gate passed with the committed published lock. Zero missing/unexpected identities in 130 core and 1,148 app-hosted cases. Clean universal Release build and artifact validation succeeded. |
| Generic macOS Release build below | Build succeeded. |
| `bash scripts/validate-macos-artifact.sh` against the Release app | Verified arm64 and x86_64, macOS 15.0 deployment, and the six required license resources. |
| Sparkle packaging with a disposable key and example.com URLs | Produced ZIP and signed appcast without using a production key or publishing. Extracted app passed `codesign --verify --deep --strict --all-architectures`. |

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcodebuild -project AudioMator.xcodeproj -scheme AudioMator -configuration Debug \
  -destination 'platform=macOS' -derivedDataPath .deriveddata-codex \
  -disableAutomaticPackageResolution -parallel-testing-enabled NO \
  -maximum-parallel-testing-workers 1 test

xcodebuild -project AudioMator.xcodeproj -scheme AudioMator -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath .deriveddata-codex \
  -disableAutomaticPackageResolution CODE_SIGNING_ALLOWED=NO \
  CLANG_COVERAGE_MAPPING=NO build
```

Full release-gate evidence is under `.deriveddata-codex/Validation/20261213-160738-76755`. It contains both acceptance JSONs, the named test tree, the core and app logs, the clean Release log and artifact report. The separate Debug xcresult is `.deriveddata-codex/Logs/Test/Test-AudioMator-2026.12.13_15-16-32-+0800.xcresult`. The extracted Release signature was ad-hoc and had no Team ID. It carried App Sandbox but lacked an explicit app-scope bookmark entitlement. The Debug test host carried an extra absolute-path read-only entitlement. Local `spctl` returned an internal Code Signing subsystem error. A separate `syspolicy_check distribution` process remained unresponsive and was stopped. Neither result establishes whether a quarantined installation opens on a clean Mac.

The Release build reported skipped AppIntents metadata extraction for the absent framework. The app-hosted log at lines 4126–4144 reports an uninstalled SwiftUI `State<Bool>` warning during `testPageAndAssignmentUpdateBoundariesPreventLazyLayoutCycles`. That structural test reads `body` outside a mounted view. The warning belongs to that test execution, with separate native hosting evidence elsewhere in the suite.

Tracked JSON and XML project files parsed successfully. The two icon-layer paths resolve and contain PNG images, and the test cover is a 3,024 × 3,024 JPEG. The string catalogs decoded with 1,249 and three entries, respectively, with en-US as the only explicit locale. `plutil -lint` accepted the project, Info.plist and entitlements. These checks establish structure and asset references. Current catalog keys, locale declarations and representative source-to-display routes were also reviewed. Translation quality and localized UI execution remain unverified. All 16 tracked audio fixtures produced format/stream information in ffprobe and passed `ffmpeg -nostdin -v error -xerror -i INPUT -map 0:a -f null -` decoding. The six general fixtures cover AAC, FLAC, M4A AAC, MP3, Vorbis and 24-bit PCM WAV, all 44.1 kHz stereo and 2.15–2.81 seconds long. The other ten are short exchange FLACs. The JPEG and icon PNG checks establish headers and references.

## Headless probes

Run [build-probe.zsh](build-probe.zsh) from the repository root after the normal app-hosted test build, then use the resulting `.tmp/audit-2026-12-13/probe`. The CLI uses the actual app object files other than the SwiftUI entry point, the resolved dependency framework and the system SDK. Set `LLVM_PROFILE_FILE` to an ignored scratch path when using coverage-instrumented objects.

| CLI mode | Setup and outcome |
| --- | --- |
| `replacement-import PATH` | Use a copied FLAC. A pending replacement CSV and the missing-document error both allow the store to capture the earlier Title write. No commit follows. |
| `csv-position-scale` | Generate 1,000 to 16,000 distinct simulated targets and same-count aligned single-column CSV through the real planner. Validate row counts and endpoint association and time the planning call. The targets are display-only and no write follows. |
| `text-encoding` | The actual CSV codec and import decoder reinterpret one valid BOM-less UTF-8 value as Windows-1252 and reject it with the BOM. |
| `csv` | Serializes and parses ordinary Unicode and delimiter-adjacent combining forms. Two cases merge fields or reject valid export. |
| `rename` | Models a dependency chain terminating in a held destination. 250–4,000 rows and correct terminal classifications establish quadratic planner scaling. |
| `leases` | Uses real lease bookkeeping with a fake access adapter. 250–8,000 unique keys establish quadratic lease work without OS access. |
| `rename-symlink PATH` | Uses one copied audio file in an otherwise clean scratch directory. The CLI creates and removes only its destination link, first to the source and then to an absent path. Native destination occupancy differs from preview. |
| `rename-stale DIRECTORY` | Copy two FLAC fixtures to `source.flac` and `retired.flac`. The CLI imports both and deletes only `retired.flac` before the app rename. It prints the two visible membership IDs and the index inconsistency. |
| `monitor-order DIRECTORY` | Use an empty disposable directory. The CLI creates old/new subdirectories, exercises genuine native descriptor bindings, and gates an older detached reconciliation until after cancellation and new publication. It then delays the first pathname read in a separate controller and measures the contended main-actor snapshot. |
| `watched DIRECTORY` | Put a copied FLAC and a mode-000 child directory in a disposable folder. Compare independent Foundation enumeration with the app's watched-folder scan. Restore the child's mode after the experiment. |
| `number-text PATH` | Use a copied MP3. The app path projects a zero-field change for `7/12` → `07/12`. Direct package write preserves the requested spelling. |
| `lrclib` | Supplies same-title/artist alternatives with dissimilar albums and no duration; both versions are rated high-confidence. Runs only the local ranker. |
| `raw-key PATHS…` | Use three fresh FLAC copies named `lower-only.flac`, `lower-external.flac` and `uppercase-external.flac`. The CLI seeds the tag, stages the chosen key, and for the last two rewrites the tag bytes in place before Apply. The case-variant path overwrites the external edit while uppercase rejects it. |
| `cut-field PATH` | Use a disposable FLAC. The probe seeds two native ARTIST values and applies a real field Cut. ALBUMARTIST has one joined value and ARTIST is clear. |
| `text-token PATHS…` | Use disposable FLAC with one base name beginning `control`. Compares a padded literal removal marker to the unpadded control through actual text and CSV exports, imports and on-disk readback. |
| `musicbrainz PATHS…` | Use copied FLAC, M4A, and MP3. The URLProtocol fixture supplies a release-specific UUID, separate recording UUID, display label A2 and numeric position 2. Basenames starting with `id-only` isolate the wrong-ID write. Basenames starting with `isrc-only` isolate the default ISRC projection. Both supplied codes became one tag value in FLAC, M4A and MP3, corroborated by ffprobe. A `recording-only` basename constructs the same synthetic model shape as the private SwiftUI fallback and tests real workbench Apply, confirming the disc change in FLAC. Other basenames exercise the vinyl preflight failure. Independently parsed MP3 ID3v2.4 frame lengths also establish the wrong UFID value, with owner `http://musicbrainz.org`. No live HTTP call occurs. |
| `musicbrainz-query` | Use a file-search seed containing only an existing recording ID. Capture the actual request with URLProtocol. The client queries `tid`, which indexes a release-track ID, and the fixture returns zero records. |
| `itunes-link` | Send Apple Music's published song URL and a conventional album URL with the same `?i=` track ID through the live client code with an in-memory URLProtocol response. The first returns album 1544491232 and the second returns track 1544494392. No live API call occurs. |
| `provider-spelling PATH` | Use a disposable FLAC. Both actual provider clients decode Artist “Beyoncé” and both workbenches compare it against “Beyonce”. Explicitly selected Artist shows both strings, `willWrite: false`, and zero planned edits. No remote request or metadata commit follows the comparison. |
| `mp4-grouping PATHS…` | Use two copied M4As named `mixed.m4a` and `canonical.m4a`. The first carries distinct values at `GROUPING` and `Grouping`, and the second carries the uppercase key only. The editor blocks staging the first delete and the semantic edit fails before replacement. The canonical-only control clears successfully. The probe prints exact surviving atoms and checks original bytes on both paths. |
| `mp4-title PATHS…` | Use copied M4As named `changed.m4a` and `unrelated.m4a`. Both are seeded with distinct native and freeform titles. The actual Inspector saves the new title in the first, removing the freeform, and saves a comment in the second, preserving both titles. Independent ffprobe and a byte search separately observed the loss and intact control. |
| `mapping-registry` | Emits each field, canonical semantic identity, ordered PropertyMap keys and all native targets from the linked package. A structural comparison found all 100 supplied registry fields and all 499 native registrations. The only unmatched native identity in the current cross-layer table was RIFF INFO Track Number, documented `ITRK` versus registry `IPRT`. This compares storage identities, without asserting that every registered target is writable. |
| `wav-track PATHS…` | Generate two valid 44.1 kHz mono PCM WAVs with no ID3 and one RIFF LIST/INFO field, `IPRT` or `ITRK`, containing NUL-terminated `7`. The actual loader sees 7 on the first and zero on the second. Send a Track Number 8 Inspector payload through the app adapter. Both return no warnings and reload 8. A RIFF chunk walk and independent ffprobe show both the original INFO value 7 and the new ID3 value 8. |
| `snapshot-scale PATHS…` | Generate 30-second and 600-second 96 kHz/24-bit stereo PCM WAV files. The CLI compares the snapshot with and without content identity, numbering inventory and complete app read three times. All identity-bearing reads returned a token. The large WAV path takes approximately 0.57–0.65 seconds through the app loader. |
| `load-library DIRECTORY COUNT` | Use separate sets of copies of the same short FLAC, one set with an embedded 600 × 600 PNG. Use new processes for 24 and 160 items. The tool sandbox's 24-file control stalled, so the valid comparison was outside the tool sandbox. The CLI measures peak RSS with `getrusage`. Its in-memory defaults and disposable journal paths keep it independent of the user's library. |
| `slow-head DIRECTORY` | Use 64 copies of the short tracked FLAC and the production load policy outside the tool sandbox. Hold completion of the first file behind a gate and read all other files through the actual AudioFile initializer. At 63 healthy completions, zero rows were published. Opening the gate produced 64 successful loads and 64 rows. |
| `metadata PATHS…` | Writes Title to copied or generated audio files through the exact pinned package, checking app-readable results and whether the package emits an audio identity. Compare independent ffprobe metadata and FFmpeg's encoded audio packet hashes before and after the write. |

A working independent audio-byte comparison is `ffmpeg -v error -i AUDIO -map 0:a -c copy -f hash -hash sha256 -`. For chained Vorbis, parse Ogg page serials independently because one aggregate audio hash cannot establish which link's metadata changed. For AIFF, inspect the IFF chunk structure independently because metadata readers choose precedence between `NAME` and `ID3 ` differently.

## Environments still to verify

- Product-signed App Sandbox, including security-scope grant start, cross-launch bookmark restoration, file-provider and removable-volume behavior.
- Interactive AppKit and SwiftUI workflows and running on supported macOS 15 and macOS 26 versions.
- Gatekeeper on a clean installation, release update relaunch, and any shell/toolchain verification only performed with a disposable signing key.
- Live provider behavior and production terms specific to returned artwork.
- Adversarial or destructive corruption testing is outside the requested realistic workflow scope. Fault-injection checks still outstanding are listed in [Coverage](COVERAGE.md).

## Supplemental Release test-target compilation

`DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project AudioMator.xcodeproj -scheme AudioMator -configuration Release -destination 'generic/platform=macOS' -derivedDataPath .deriveddata-codex -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO ENABLE_TESTABILITY=YES CLANG_COVERAGE_MAPPING=NO build-for-testing` exited zero. The log contains `** TEST BUILD SUCCEEDED **` at line 882 and both arm64 and x86_64 `AudioMatorTests` Swift driver phases. No lines matched the conventional `warning:` or `error:` diagnostic search. The invocation reused the normal derived-data path, did not execute the test bundle, and did not require signing. The complete two-architecture production build and test execution are separate evidence above. Log `.tmp/audit-2026-12-13/release-test-compile.log`.

## MusicBrainz cancellation and the shared request lifetime

`.tmp/audit-2026-12-13/probe musicbrainz-cancel` runs one actual browser store and client with the production rate and retry settings. The transport holds its first response until the probe cancels the search, then returns HTTP 503 for each attempt. There was exactly one request at cancellation, loading cleared immediately, and attempts 2 and 3 started after release. The store published neither stale results nor an error. All three requests were serviced by a local URLProtocol and did not leave the host. The existing app-hosted coalescing test separately demonstrates that a genuinely surviving subscriber can complete and cache its response.

## Additional format controls

Generated 1-second fixtures using FFmpeg 9.1 in `.tmp/audit-2026-12-13/extra-formats.B1IH35`. The `metadata` probe uses the app loader and the shipped package's versioned semantic Title write. MP2, WavPack, Opus in `.ogg`, AIFC signed little-endian PCM, the ordinary Ogg FLAC remux and TrueAudio with only encoder metadata all saved with no warnings and identical independent FFmpeg packet hashes. ffprobe saw both the original native Title and new ID3 title for AIFC, extending the AIFF result in AM-009. The TrueAudio variant with a named APEv2 Title rejected the write and retained the original value and audio. It displayed no title in the app. This is evidence about the tested layout, without certifying other fields, encoders or codec families.

For AM-070, encode a one-second 44.1 kHz mono sine using `-c:a flac -f ogg OUTPUT.oga` and `-c:a flac -f flac pipe:1 > OUTPUT.flac`. FFmpeg decoded both and both stored STREAMINFO count 0. The ordinary seekable native FLAC and stream-copy Ogg wrappers are preliminary positive controls. For exact matched controls, copy each initially rejected file and change only the 36-bit sample count to 44,100. On native FLAC the packed 64-bit rate/channel/bits/sample-count word starts at byte 18. For `.oga` find `fLaC` in the first mapping packet, add 18, and update the first page CRC in bytes 22–25 using the Ogg polynomial `0x04c11db7` and zeroed CRC bytes. Both controls loaded the original title, reported one second and saved with durable status. Encoded packet hashes matched across all files (`cd1970192af5431528c8f714df3fad2bede40b61f2ba7397a2b3a01b42df97df`). Independently decoded PCM hashes also matched (`8efff4173241359fa164beaab94d93473ba9be2b848d53e88781056ea3536d5a`). The CLI reports the unhandled read error and exits for an unsupported probe input. Import and rescan in AudioMator handle the thrown load failure at their normal error boundary.

## Diagnostic log explicit-clear control

Run `probe clear-diagnostic-log NEW_SCRATCH_DIRECTORY` with a previously nonexistent disposable path. The probe seeded one warning through the actual store, removed write permission from its folder (mode 0500), called the same `clear()` as Settings, and created a fresh store on the path. The existing store reported zero entries and the disk bytes were unchanged. The new store loaded one issue again. After restoring permission (0700), a second clear survived reopening with zero entries. The synthetic diagnostic and folder are isolated under repository scratch.

## Current full-gate orchestration measurements

The actual app-hosted log from `.deriveddata-codex/Validation/20261213-160738-76755/app.log` reports the following from the forced-48 Quick Import sensor. The test controls path-key preprocessing counts and uses an injected scope adapter even in the real-MP3 lane. Each cumulative figure sums the main-actor publication time reported by the app diagnostic.

| Input | Decode | Total elapsed | Cumulative publication | Max publication |
| --- | --- | ---: | ---: | ---: |
| 480 | Synthetic | 282 ms | 134 ms | 14 ms |
| 960 | Synthetic | 837 ms | 478 ms | 26 ms |
| 4,000 | Synthetic | 13,155 ms | 8,727 ms | 183 ms |
| 480 | Real MP3 fixture | 857 ms | 172 ms | 19 ms |
| 960 | Real MP3 fixture | 2,009 ms | 648 ms | 41 ms |

These measurements are a single passing Debug gate on the audited machine. The growth corroborates the lease/index investigation in AM-024 without attributing the whole measured time to those two operations. Separately, the real guarded metadata write-and-reload benchmark's median for 48 files was 738/489/355/295 ms with 1/2/4/8 concurrent tasks respectively for ordinary tags and 1,555/947/736/698 ms for the metadata-heavy fixture set. That is a local throughput measurement across the six committed families and cannot establish network-volume or large-uncompressed-file performance.

## Supplemental manual lyrics write

Run `probe lrclib-write COPY.flac COPY.m4a` on writable copies of `AudioMatorTests/Fixtures/Audio/testAudioFile.{flac,m4a}` in an isolated folder. `AuditLyricsClient` supplies one synced-lyrics candidate in process. The production browser store, reviewed write executor and TagLib package reported the applied candidate and an exact before/after raw-map delta of `LYRICS` only on both files. The directory permission prompt is substituted in this headless lane. Independently, FFmpeg 9.1 `-map 0:a:0 -c:a copy -f hash -hash sha256 -` gave identical before and after encoded audio hashes. Converting the selected audio to `pcm_s32le` before hashing also gave identical decoded hashes.

| Format | Encoded SHA-256 | Decoded PCM SHA-256 |
| --- | --- | --- |
| FLAC | `9ecdfcbeaf2b82500c71cb49b442f348b0022274b52501ed846d5fea33f86222` | `6a585d421dadf6a6cf15e5de1017b5eea879af7d9051ec4c4d3030d57e512a4d` |
| M4A | `16b8311cee5d55bdfaeb8b445c934d57d0011312a00acbf941faaa5cca930892` | `9b1c5037ac5fa32317158037657d13bca4b2b4a6c1f751c5b50d126f744fffe9` |

The result covers manual lyrics Apply on these two fixtures. The existing regression oracle gap in AM-076 is separate from the successful independent control.

## Closing challenge controls

On fresh disposable inputs, reran `raw-key` for all three FLAC conditions and `musicbrainz` for the isolated ID choice in FLAC, M4A and MP3. The case-variant external-overwrite, uppercase conflict and native-ID substitution reproduced again. This rerun repeated the readback through the app and package. The independent native checks for these findings remain as documented above.

`probe itunes-incomplete-album COPY.flac` uses the real iTunes client against an in-process URLProtocol. It fetches known track `1544494392`, then album `1544491232` in two contexts. One successful lookup supplies only another track from the album. Passing the private view's documented fallback shape into the real workbench loses the selection and creates no writable fields or entries. The control returns the chosen track and creates six available fields and one write entry. A hosted or interactive press through the private SwiftUI callback and actual storefront omission frequency were outside this check.

`probe finder-artwork-size COPY.flac IMAGE` selects the audio in the production view model, begins the explicit Finder intent, reads the image through the real scoped URL completion, prints the `Data` size at the normalization boundary and delegates to the real normalizer. Generate the large control with FFmpeg 9.1 `-f lavfi -i color=c=gray:s=5000x4000:d=0.04 -frames:v 1 -pix_fmt rgb24 -compression_algo raw OUTPUT.tiff`. The handoff delivered all 60,032,218 bytes before the 52,428,800-byte cap rejected them, with the draft unchanged. The tracked JPEG fixture supplied 1,436,906 bytes and staged normalized PNG successfully. The scoped URL path ran without an interactive panel. This establishes the ordering and final state while leaving actual remote I/O latency and resident allocation unmeasured.

The additional `musicbrainz` control uses fresh copies named `default-apply.flac`, `default-apply.m4a`, and `default-apply.mp3`. The provider fixture returns a CD with numeric track position 2, retaining distinct release-track and recording UUIDs. The probe leaves the workbench's default field selection intact. All three plans carried ten executable field updates. All three saves reported success. FFprobe independently read `MUSICBRAINZ_TRACKID` from FLAC and `MusicBrainz Track Id` from M4A. A native MP4 byte walk verified the `com.apple.iTunes` freeform identity, and a synchsafe ID3v2.4 frame walk verified the MP3 `http://musicbrainz.org` UFID owner. Each contained release-track UUID `33333333-3333-4333-8333-333333333333`, replacing recording UUID `22222222-2222-4222-8222-222222222222`. The FLAC and M4A tag labels differ, so the independent checks match each format's exact field name.
