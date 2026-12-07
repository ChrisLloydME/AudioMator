# FAQ

## General

### Is AudioMator free and open source?

The source is licensed under the GNU Affero General Public License v3.0; see [`LICENSE`](../../LICENSE). Distribution and modification are governed by that license. The repository does not state any separate commercial licensing terms. The app also ships third-party code under LGPL-2.1/MPL-1.1, MIT, Boost 1.0, BSD 2-Clause, and zlib terms; see [Third-Party Notices](../THIRD_PARTY_NOTICES.md) and Settings → About → Acknowledgements.

### Does AudioMator upload my audio files?

No. Ordinary reading, writing, artwork replacement, renaming, renumbering, and conversion happen locally. Network requests occur only for explicitly started online features and contain metadata-derived search terms, not audio file bytes. See [Security and Data Integrity](../Security/SECURITY_AND_DATA_INTEGRITY.md).

### Does AudioMator modify files in place?

Yes. Metadata writes and renames operate on the selected files. AudioMator does not keep an automatic backup or an undo history. Keep backups when working with valuable files.

### Is there undo?

No document-level undo is implemented. Inspector **Cancel** discards an unsaved draft, **Cancel Edits** does the same from the Edit menu, and Metadata Editor **Cancel** or closing discards its draft. Once a write commits, the previous bytes are not retained by the app.

### Does AudioMator support video files?

AudioMator edits audio-file metadata for the formats TagLibAudioMetadata reports as readable. Video containers and video metadata are outside the documented scope.

### Can AudioMator convert between formats (for example FLAC to MP3)?

No. AudioMator edits metadata in existing files; it does not transcode audio.

## Formats and Metadata

### Which formats are supported?

The readable, writable, and artwork-writable extension lists are discovered from `TagLibAudioMetadata` at runtime. A readable format is not necessarily writable, and writable fields differ by container. See [Supported Formats](OVERVIEW.md#supported-formats) and the coverage gaps in [Testing](../Development/TESTING.md).

### Why did my track number change from `02/09` to something else?

Containers store number and total differently. AudioMator submits numeric values and text intent separately; a container may normalize the combined text while preserving the numbers. This is reported as formatting normalization, not a failed write. Use Tag Inspector to see the stored representation.

### Why is a field reported as unsupported?

Before writing, AudioMator asks the dependency which fields a format can write. If any requested semantic field is unsupported, the file is not written. This is a format-capability limitation, not a UI bug.

### Why can't I edit container-specific frames or atoms?

The Metadata Editor exposes TagLib's PropertyMap projection and the 15 native MP4 fields supported by TagLibAudioMetadata's editor API. Use Tag Inspector to view other native structures. See [Editing Raw Metadata](USER_GUIDE.md#editing-raw-metadata-metadata-editor).

### Why are Year and Release Date separate?

They are separate edit intents. MP4 stores Year in `©day` and keeps Date, Release Date and Original Release Date in distinct registered freeform locations, so editing Year does not overwrite Release Date. See [Date and time editing](USER_GUIDE.md#date-and-time-editing) and the [mapping table](../Reference/METADATA_FIELD_MAPPING_TABLE.md).

### Why does an exported CSV or text file start with an AudioMator comment?

Text and CSV exports begin with `# AudioMator-Metadata-Profile: 2`, which identifies the exchange profile. Version 2 carries Year, Date, Release Date and Original Release Date as independent columns. Files without the marker are read with the legacy v1 meanings, and unknown newer profile versions are rejected. An unquoted `<remove>` in a v2 cell means "remove this field"; a quoted `"<remove>"` is literal text. See [Metadata Exchange](../Architecture/METADATA_EXCHANGE.md#exchange-profile-versioning).

### Why does Erase All Tags not remove everything?

Erase-all is best effort because supported tag surfaces differ by container. Some formats retain structures the package cannot remove or that are not represented in PropertyMap. The command is **Erase All Tags…** in the file list context menu.

### What is the Metadata Field Guide?

It is a bundled offline Help window (Help → **Metadata Field Guide**) that explains every package metadata field plus Credits and the technical display values, and shows registered storage locations without reading or changing files. Search the sidebar by field name, explanation, or storage key. [Metadata Field Guide](METADATA_FIELD_GUIDE.md)

## Saving and Conflicts

### Why was my save refused?

Common reasons:

- the file changed on disk after the draft baseline,
- the file was replaced, moved, deleted, or became unreadable,
- the requested field is unsupported for the format,
- the draft conflicts with disk changes under the current conflict strategy,
- directory access could not be authorized.

The save issue log (Settings → Logs) records non-success outcomes.

### Does "Merge non-conflicting changes" overwrite external edits?

It merges changes to fields you did not edit. If the same field changed both in your draft and on disk, it preserves your draft and stops with a conflict report; an exact single-field convergence is accepted. The priority strategies make a different choice. See [File Revision and Reload](../Architecture/FILE_REVISION_AND_RELOAD.md).

### Why did a permission change cause a conflict if the tags did not change?

The revision guards use filesystem metadata (including status change time) and an opaque package version, not a content hash. Permission and timestamp changes can therefore invalidate a revision even when bytes are unchanged. This is conservative by design.

### A batch save partially succeeded. What now?

Retry the failed files. Files that already committed retain their new baseline and retrying does not reapply the completed fields. Review the result HUD and Settings → Logs.

## Files and Folders

### Where did my Quick Import files go?

Current Session is not persisted. Removing files or quitting clears the session list. The files remain on disk.

### Does removing a watched folder delete it?

No. It removes AudioMator's bookmark and list entry.

### Why is automatic refresh degraded?

AudioMator monitors at most 128 directories per watched folder, and macOS may refuse to monitor some directories. The sidebar and Settings → Folders report omitted or failed directories and scans. A manual **Reload from Disk** or returning to the app still checks selected files.

### Can I edit files on a network volume or file provider?

The code does not prohibit it, but verification and atomic write behavior depend on the volume and the dependency. No throughput or reliability claim is made for network volumes, file providers, or external disks.

## Online Features

### When does AudioMator use the network?

Only when you explicitly start MusicBrainz, iTunes, LRCLIB, release-note, or manual update-check operations, or if you opt in to automatic update checks and downloads during the Welcome screen or in **Settings → General → Updates** (disabled by default). There is no background metadata synchronization.

### Why did a lookup fail or return nothing?

The service may be unavailable or rate-limited, the query may be too ambiguous, or the network may be blocked. Provider clients have timeouts, cancellation, and error reporting; they do not retry indefinitely. For online album artwork, check the **Storefront** selected in the artwork sheet; the search uses that region. See [Artwork](USER_GUIDE.md#artwork).

### Does AudioMator install updates?

Packaged releases can install updates manually through **Check for Updates…** after you confirm, or download and install updates on quit if you enable **Automatically Check for Updates** and **Automatically Download Updates** in **Settings → General → Updates** (both off by default). If you use 3.0.2 or earlier, install the first Sparkle-enabled release manually. See [Checking for Updates](USER_GUIDE.md#checking-for-updates).

## MuseAmp

### What does MuseAmp compatibility do?

When enabled, the track list context menu shows **Create MuseAmp IDs…**, which generates MuseAmp album/track IDs and writes them as a JSON Comment value. This replaces the existing Comment on the selected files. AudioMator is not affiliated with MuseAmp.

## Development

### Which Xcode version is required?

The repository targets stable Xcode 27 using `/Applications/Xcode.app`; beta toolchains are not supported by repository policy. See [Build](../Development/BUILD.md) and [Configuration](../Reference/CONFIGURATION.md).

### Why does `swift test` not cover UI or TagLib behavior?

The SwiftPM target intentionally compiles a selected set of Foundation-only production files as a fast sensor. TagLib, AppKit, SwiftUI, network clients, and app-hosted behavior are tested through the Xcode test target; there is no UI automation. See [Testing](../Development/TESTING.md).
