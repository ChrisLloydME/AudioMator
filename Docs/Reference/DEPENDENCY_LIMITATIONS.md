# Dependency Limitations

AudioMator pins published **TagLibAudioMetadata 0.8.7**, revision `9742de24c62700ae92de69dbdba7eb06b4cea856`, through the normal Xcode project and committed remote lock. The mapping contract is `AM-TLAM-MAPPING-2.2`. The ignored local workspace is used only for explicit candidate validation. Historical records under [Docs/Engineering/HISTORY](../Engineering/HISTORY/README.md) describe superseded versions and are not current capability claims.

## Current Published Boundary

The package recovers and retires legacy numbering for an edited group. With 0.8.7, MPEG reads select the first nonempty tag in ID3v2, APEv2, ID3v1 order, and TrueAudio selects ID3v2 before ID3v1. Missing fields in the selected tag can appear blank even when a secondary tag contains a value. Canonical ID3 frames and native MP4 atoms take precedence over their corresponding aliases. `MappingPackageConformanceTests` exercises the MP4 absent-Year/present-Date regression for Comment and Lyrics through the public package boundary and the app adapter. AudioMator owns field-selection intent, Inspector and Editor state, and expected-version safety. The package owns native codec behavior.

## Explicit Capability Restrictions

- Existing ID3v2.3 independent-date edits remain read-only unless the package supplies verified writable evidence for the concrete layout. `TagLibDateMappingIntegrationTests` asserts that ID3v2.3 DATE writes remain safely read-only. The app preflights actual-file evidence; an extension-level capability does not authorize an unsafe write.
- Ordinary writes reject primary ID3v2.2 tags and existing ID3v2.3 TrueAudio tags. The package also rejects unsafe clears, including those that would expose a retained secondary tag or a WAV RIFF INFO value. Some MPEG and FLAC text edits migrate legacy fields into the primary tag while retaining the original secondary tag bytes.
- The Metadata Editor preserves the raw key it writes. ID3v2.4 raw `DATE` displays as Year and stays text-only. For the named Date suggestion, verified Vorbis Comment and WavPack targets use raw `DATE`. Other targets use the text-only `STANDALONEDATE` key, separate from the Inspector's semantic Date slot. See the [Metadata Field Guide](../Product/METADATA_FIELD_GUIDE.md#shared-field-names-in-metadata-editor).
- MP4 RATE is read-only for typed writes. Native media-kind integer codes are preserved; the app does not invent label/code bindings.
- Matroska registrations do not establish a supported native codec; the field guide labels them as planned mappings, and the app does not advertise Matroska as writable.
- Number formatting can normalize in containers such as MP4. Numeric pair values are authoritative, and AudioMator does not manufacture private text atoms.
- **AIFF native IFF chunks (upstream TagLib 2.3.1):** On the pinned TagLib 2.3.1 engine, AIFF reads and writes operate on the `ID3 ` chunk only. Pre-existing legacy native IFF text chunks (`NAME`, `AUTH`, `(c) `, `ANNO`) are not surfaced in AudioMator and are left untouched when saving an `ID3 ` edit, so external tools that inspect native IFF chunks alongside ID3 may observe both the legacy value and the updated ID3 value while encoded PCM audio stays unchanged.
- **WAV track number:** RIFF INFO Track Number is read from `IPRT`. Inspector track edits use ID3 `TRCK` without dual-writing INFO. The original `IPRT` remains on disk and tools reading both surfaces may show the previous INFO value alongside the new ID3 value.
- **Unknown FLAC sample count:** The package validates the encoded stream and recovers duration for valid native and Ogg FLAC with zero STREAMINFO samples. Files cut within the first native frame fail import and metadata-write verification. If the package reports zero duration for a loadable FLAC, AudioMator still tries AVFoundation asset duration and bounded PCM decoding where supported.
- **Chained Ogg Vorbis streams (upstream TagLib 2.3.1):** Multi-link (chained) Ogg Vorbis files are not supported as multi-stream timelines on pinned TagLib 2.3.1. TagLib reads and writes metadata only for the first logical stream and derives duration from physical first/last page granule positions (which can misreport total duration across links while leaving encoded audio packets unchanged).
- **TrueAudio (`.tta`) with APEv2 metadata (upstream TagLib 2.3.1):** Upstream TagLib 2.3.1 exposes only ID3v2 and ID3v1 on TrueAudio. Non-ID3 APEv2 tags are not displayed, and `TagLibAudioMetadata` intentionally rejects writes to `.tta` files carrying non-encoder APEv2 metadata so existing tags and audio bytes remain unchanged. Ordinary ID3v2 `.tta` files and encoder-only APEv2 `.tta` files remain writable.
- Fixture coverage is finite. Passing MP3/MP4/FLAC/AAC/Vorbis/WAV integration and generated AIFF Store ID/provider cases does not certify every codec, tag version or native structure. See [Testing](../Development/TESTING.md#known-coverage-gaps).

## MP4 Editor

The package exposes 15 native MP4 fields through `MetadataSnapshot.editableMP4Fields`: `plID`, `atID`, `cnID`, `geID`, `stik`, `purd`, `apID`, `cmID`, `sfID`, `hdvd`, `sdes`, `rtng`, `©dir`, `©pub` and `©con`. Its version-guarded `applyMP4MetadataEditorPatch` saves changes to those 15 native fields and an exact PropertyMap delta together. On MP4 writes, the package preserves untouched `ilst` atoms byte-for-byte or rejects the save.

Known `TagLibAudioMetadata` 0.8.7 / upstream TagLib 2.3.1 PropertyMap limitations and AudioMator's narrow workarounds:

- **Shared PropertyMap names (`GROUPING` and `DATE`).** Upstream TagLib's MP4 PropertyMap projects both `©grp` (Content Group) and `----:com.apple.iTunes:*GROUPING*` (Grouping) under `GROUPING`, and both `©day` (Year) and `----:com.apple.iTunes:*DATE*` (standalone Date) under `DATE`. Calling `applyRawMetadataPatch` on `GROUPING` or `DATE` when only the iTunes freeform exists overwrites or deletes the freeform and leaves the native atom absent; removing `GROUPING` or `DATE` when both atoms exist fails post-write verification; and `applyRawMetadataPatch` rejects keys matching multiple case-variant freeforms. In addition, `applyMP4MetadataEditorPatch` accepts only the 15 `editableMP4Fields` and rejects `.contentGroup`, `.grouping`, `.year`, and `.standaloneDate`, while `applyMetadataPatch` addresses only exact canonical freeform casing (leaving mixed-case spellings such as `----:com.apple.iTunes:Grouping` or `----:com.apple.iTunes:Media` untouched or duplicated), performs semantic alias cleanup on native atoms (deleting coexisting freeforms such as `----:com.apple.iTunes:CONTENTGROUP` when writing `.contentGroup`, `----:com.apple.iTunes:TITLE` when writing `.title`, or `----:com.apple.iTunes:LABEL` when writing `.publisher`, or migrating freeform-only `TITLE` to `©nam`), and trims leading/trailing whitespace on text values. As an AudioMator-side workaround, Metadata Editor derives exact case-preserving storage identities from `structured.mp4Atoms` (`©grp`, `©day`, and each exact `----:com.apple.iTunes:` `GROUPING`/`DATE` atom key). Sole mixed-case freeforms edit and delete in place through `applyRawMetadataPatch`; when a mixed-case freeform coexists with `©grp`/`©day` or another spelling, Metadata Editor keeps it visible as its own row and blocks editing/deleting before staging so no duplicate uppercase freeform is created. Colliding edits to `©grp`, `©day`, or uppercase `GROUPING`/`DATE` route atomically through version-guarded `applyMetadataPatch` only after verifying `reviewedMP4Atoms` for both the triggering storage-backed field (so writing `©grp` alongside `F(GROUPING)` does not silently delete a coexisting `F(CONTENTGROUP)`) and any companion 15-field native or canonical MP4 edits (so promotion never deletes a freeform alias for a native-atom field or duplicates a non-canonical freeform casing). Before staging (Add, Edit, Delete Field, or Utilities) or Done, Metadata Editor rejects leading/trailing whitespace that the semantic write path would trim, rejects semantic storage edits that would delete an untouched legacy freeform alias, and rejects incompatible combinations (such as editing a field with a coexisting/mixed-case freeform or a custom raw key in the same save as a colliding Year/Date edit) while preserving the draft and file. Adding new MP4 **Grouping** still directs the user to the Inspector.
- **MP4 raw destination mismatches.** Upstream TagLib 2.3.1 writes literal uppercase freeforms rather than the package's canonical MP4 `writeTarget` for `ACOUSTID_ID`, `ACOUSTID_FINGERPRINT`, `MUSICIP_PUID`, `ITUNNORM`, `ITUNSMPB`, and `MUSICBRAINZ_ARTISTTYPE`. Metadata Editor excludes those keys from same-format MP4 batch filling and also skips batch-filling any raw key onto a file that already carries a competing alias for the same semantic field.
- **Raw MP4 numeric limits.** Metadata Editor caps raw `TRACKNUMBER`/`DISCNUMBER` components at `32767` because of the upstream PropertyMap readback limit. The Inspector uses the semantic API and accepts MP4 track/disc components through `65535`. For raw `TVEPISODE`/`TVSEASON`, the editor preflights the same `Int32.max` limit that 0.8.7 enforces before writing.

Semantic removal verifies the exact MP4 target and registered removal aliases. Deleting canonical `GROUPING` preserves both `Grouping` and native `©grp`; a retained freeform can still supply the Basic display value. The Metadata Editor continues to require an exact write route for ambiguous raw edits and case-distinct freeform rows. The Inspector uses the package’s semantic numbering transaction when an MP4 pair has legacy copies. See the [Metadata Editor rules](../Product/USER_GUIDE.md#editing-raw-metadata-metadata-editor). See the [package migration notes](https://github.com/ChrisLloydME/TagLibAudioMetadata/blob/0.8.7/docs/operations/MIGRATION.md#migrating-from-0-8-5-to-0-8-6).

## Store ID Ranges

Typed Album, Artist, Catalog and Genre Store IDs accept nonnegative Swift `Int` values. The package writes their decimal representation in text-backed tags such as FLAC and AIFF. MP4 uses 64-bit integers for Album (`plID`) and Catalog (`cnID`) IDs and signed 32-bit atoms with a nonnegative range for Artist (`atID`), Genre (`geID`), Composer (`cmID`) and Country (`sfID`) IDs. Metadata Editor enforces the MP4 native range when staging edits. The package validates the destination again when saving. See the [metadata pipeline](../Architecture/METADATA_PIPELINE.md#store-identifier-encoding).

## Audio Continuity

Quick Import and watched-folder loading obtain numbering inventory from the same metadata snapshot and skip the package's optional `audioContentIdentity`. Inspector selection and Metadata Editor read it when establishing an edit baseline and can bind it only to the same loaded revision. A change between import and that capture requires reload. Explicit reload and write readback may collect the token with the new observation. Automatic conflict rebases require equal, non-nil baseline and current tokens and commit with both the baseline token and exact current version. An unchanged exact version may still save normally; two absent tokens never establish continuity. The 0.8.7 token covers native or ID3v2-prefixed FLAC, MPEG audio, MP4/M4A with AAC or ALAC, Ogg Vorbis and Opus, and supported RIFF WAVE and AIFF/AIFF-C layouts. Raw AAC, ASF, and layouts whose encoded-audio boundaries cannot be verified yield no token. The token is package-owned and opaque to the app; its derivation, cost and layout coverage are package responsibilities.

Reviewed write authorization requires a nonoptional `MetadataFileVersion`; a
load that cannot supply one produces no writable target. The app no longer has
any nil-revision write path: the removed mixed helper and its optional expected
version forwarding are gone. Such a file stays readable and must be reviewed
again after a coherent reread.

`MetadataFileVersion` remains an opaque revision token. Package support is limited by format and layout, so automatic rebases are unavailable whenever either snapshot lacks a token. Whole-file hashes are not used as a fallback. App integration tests cover same-entry non-conflicting tag edits and encoded audio mutations on MP3, AAC/M4A, and Ogg Vorbis. Continuity remains optional for each file.

## Number Text and Normalization

The semantic adapter rejects non-numeric track/disc number text. The accepted semantic components are unsigned decimal values at most 2147483647; an empty number can accompany a positive total. Thus `A1/12`, `A1` plus an edited total, and `B2` plus an edited disc total are not supported semantic number-text edits. The app distinguishes this limitation from a missing number, refuses before mutation with a clear message, and directs the user to Metadata Editor. Unrelated title edits preserve the raw non-numeric text and totals.

Individual components preserve a positive total when the number is cleared, serialized as `/total`; whole-pair clearing still removes both components. The package owner should document the accepted grammar or add non-numeric number-text round trips. AudioMator does not bypass the package with a speculative semantic-to-raw mapping.

## Raw Value Arrays

`RawMetadataValueMap` is `[String: [String]]`; the app treats each list as ordered data and preserves duplicates, empty elements and line breaks embedded inside one element. The published package exposes no per-key raw capability API, so a raw patch is accepted by the deterministic projection and the container then either round-trips the exact array or fails its own post-write verification. AudioMator reports that failure and does not retry with a semantic or different raw write. Blank, duplicate and multiline element acceptance is format- and container-dependent; fixture coverage is limited to the committed MP3/M4A/FLAC files (see [Testing](../Development/TESTING.md#fixtures)). The app preserves an existing empty array but does not emit `valuesToSet[key] = []` from normal editing; changing it requires an explicit value or the Delete Field command.

## Artwork

The Inspector writes a single cover. The app retains summaries for browsing and conflict checks and loads the preview on selection. The package still reads picture bytes while producing snapshots. The M4A fixture verifies that unrelated semantic and raw edits preserve an existing JPEG/PNG cover pair. The test seeds both covers using the package API, and broader multi-cover layouts and role editing remain outside this coverage.

A 0.5.3-era probe attempted to set two `StructuredArtwork` entries with identical JPEG payloads, picture type codes 3 and 4, and a description of `"Before"` on the second entry through the public `applyMetadataPatch` API. It failed with `verificationFailed(["Patched artwork differs after save."])`. That probe is a dated historical observation, is not part of current acceptance evidence, and does not establish a current package defect. Expected package behavior: accepted artwork input round-trips under documented normalization, or validation fails before mutation with a clear unsupported-role diagnosis.

## Unknown Advisory Codes

A present MP4 native `rtng` code takes precedence over legacy freeforms, including native zero and unknown codes. Unknown advisory codes are preserved during unrelated saves and same-file exchange round trips. Assigning one to a different value or file is explicitly unsupported by the current typed package API and is rejected in preview and execution; it is never converted to unset. Exchange profile v2 exports the exact native code and accepts a native integer code from 0 through 255 on import.

## Package Behaviors AudioMator Relies On

These package contracts still require fixture validation:

- `readSnapshot` and `fileVersion` describe a coherent revision.
- `applyMetadataPatch` verifies its own write and enforces the expected version.
- `applyRawMetadataPatch` preserves unrelated keys and value arrays.
- `eraseAllMetadataWithVerification` is best effort across tag surfaces.
- Typed `.track`/`.trackTotal`/`.disc`/`.discTotal` patches preserve the untouched sibling and reject unsupported layouts.
- Format capability data accurately reflects writable fields and artwork.
- A post-commit durability failure is reported distinctly from a failed commit.

If any assumption is false, the app may report a failure after a commit or claim a capability the container does not support. Report such cases with a minimal reproduction.

## Reporting Package Defects

Provide the package maintainer with:

1. The public API and exact arguments.
2. Input file format and a minimal temporary fixture.
3. Expected and observed readback (numeric values, text, raw keys, artwork).
4. Whether the original file bytes changed.
5. The AudioMator commit and package revision.
6. A proposed package test.

Do not modify the package checkout from the AudioMator repository. Keep any AudioMator-side mitigation narrow and documented here.

## Historical Audits

The [2026-11-10 audit](../Engineering/HISTORY/MAPPING_CONFORMANCE_2026-11-10.md) reproduced failures on 0.7.0. Those reports describe superseded behavior. The current published-tag acceptance exercises the retained independent-date regressions through the real app adapter, with no `TagLibDateCompanion` or raw-write substitution. The [0.7.2 adoption record](../Engineering/HISTORY/TAGLIB_072_ADOPTION_2026-11-11.md) documents the MP4 absent-Year/present-Date failure that later releases fixed.

## Related Documents

- [Metadata Pipeline](../Architecture/METADATA_PIPELINE.md)
- [Mapping Specification](../Architecture/METADATA_MAPPING_SPEC.md)
- [Complete Metadata Field Mapping Table](METADATA_FIELD_MAPPING_TABLE.md)
- [File Revision and Reload](../Architecture/FILE_REVISION_AND_RELOAD.md)
- [Testing](../Development/TESTING.md)
- [Published 0.8.4 MP4 editor verification](../Engineering/TAGLIB_084_MP4_EDITOR_2026-11-30.md)
- [Published 0.8.3 adoption](../Engineering/TAGLIB_083_ADOPTION_2026-11-25.md)
- [Earlier 0.8.1 Debug adoption](../Engineering/TAGLIB_081_DEBUG_ADOPTION_2026-11-17.md)
