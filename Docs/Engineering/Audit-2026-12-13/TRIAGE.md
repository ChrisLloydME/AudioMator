# AudioMator Audit Triage and Disposition (AM-001 through AM-077)

**Date:** 2026-12-14 (Asia/Shanghai)
**Baseline:** `8fda90c1f81f243d712352ddfc1d4e6393ff06fe` on `main` (codebase identical to audited baseline `05c9f22a4ea938ef70a139500181b6ac262c52f2`, with only the audit record commit added).
**Source Ledger:** [FINDINGS.md](FINDINGS.md) and [REPORT.md](REPORT.md).
**Status:** Review-only triage; no implementation changes were made. Upstream TagLib 2.3.1 is treated as immutable (cannot be patched or upgraded on this baseline); upstream-only limitations with no stability impact are closed accordingly, and `TagLibAudioMetadata` / AudioMator workaround paths are recorded explicitly.

## Scope and verification boundary

Every finding from `AM-001` through `AM-077` was independently checked against AudioMator's current source files, Xcode build settings, scripts, tests, and canonical documentation under `Docs/` and top-level policy files.

- **Repository boundary:** Strictly read-only inspection inside the AudioMator repository. No local `TagLibAudioMetadata` checkout, SwiftPM cache, or resolved package source was opened or audited; upstream/package claims rely on AudioMator's call sites, public contract documents ([METADATA_MAPPING_SPEC.md](../../Architecture/METADATA_MAPPING_SPEC.md), [DEPENDENCY_LIMITATIONS.md](../../Reference/DEPENDENCY_LIMITATIONS.md)), and the recorded audit evidence.
- **Execution boundary:** No builds, test suites, live network requests, or app launches were run during this triage pass.

## Executive summary

The factual accuracy of [FINDINGS.md](FINDINGS.md) against AudioMator's source code is very high: every cited AudioMator call path and line reference verified accurately, and **no pure code-misreading false positives** were found. However, several entries are already closed, represent documented or unit-tested intentional behavior, require `TagLibAudioMetadata` updates, or depend on maintainer product/contract decisions before code can safely change.

### Disjoint primary disposition across all 77 findings

| Primary disposition | Count | Finding IDs |
| --- | ---: | --- |
| Closed / non-issue (audit-closed + immutable TagLib 2.3.1 limitations) | 6 | `AM-003`, `AM-009`, `AM-010`, `AM-027`, `AM-035`, `AM-071` |
| Open pure `TagLibAudioMetadata` wrapper side (no TagLib 2.3.1 change needed) | 3 | `AM-001`, `AM-062`, `AM-070` |
| Directly fixable in AudioMator (unambiguous expected behavior) | 44 | `AM-005`, `AM-006`, `AM-013`, `AM-016`, `AM-021`, `AM-024`, `AM-025`, `AM-026`, `AM-028`, `AM-029`, `AM-031`, `AM-033`, `AM-036`, `AM-037`, `AM-039`, `AM-041`, `AM-043`, `AM-045`, `AM-046`, `AM-047`, `AM-048`, `AM-049`, `AM-050`, `AM-051`, `AM-053`, `AM-054`, `AM-055`, `AM-056`, `AM-057`, `AM-058`, `AM-059`, `AM-060`, `AM-061`, `AM-064`, `AM-066`, `AM-067`, `AM-068`, `AM-069`, `AM-072`, `AM-073`, `AM-074`, `AM-075`, `AM-076`, `AM-077` |
| Open intentional design / needs maintainer specification / dual-sided hybrid | 24 | `AM-002`, `AM-004`, `AM-007`, `AM-008`, `AM-011`, `AM-012`, `AM-014`, `AM-015`, `AM-017`, `AM-018`, `AM-019`, `AM-020`, `AM-022`, `AM-023`, `AM-030`, `AM-032`, `AM-034`, `AM-038`, `AM-040`, `AM-042`, `AM-044`, `AM-052`, `AM-063`, `AM-065` |
| **Total** | **77** | `AM-001`–`AM-077` |

*(Cross-cutting totals: **10 open findings** involve `TagLibAudioMetadata` — 3 pure wrapper-side plus 7 dual-sided — and **all 10 can be fixed or worked around in `TagLibAudioMetadata` / AudioMator without modifying upstream TagLib 2.3.1**. The remaining **3 upstream TagLib 2.3.1 limitations** — `AM-009`, `AM-010`, `AM-071` — are **closed** as Won't Fix on immutable TagLib 2.3.1. In addition, **3 hybrid items** — `AM-004`, `AM-011`, `AM-022` — have bounded AudioMator sub-fixes that can proceed immediately.)*

---

## 1. `TagLibAudioMetadata`-side issues (10 open, all addressable without modifying upstream TagLib 2.3.1)

Upstream C++ TagLib 2.3.1 is immutable on this baseline. Three upstream-only items with zero stability risk (`AM-009`, `AM-010`, `AM-071`) have been **closed** in Section 2. Every open item below can be fixed or worked around in `TagLibAudioMetadata`'s Swift / ObjC++ layer (and/or AudioMator) without modifying TagLib 2.3.1.

### 1A. Open pure `TagLibAudioMetadata` wrapper side (3 items)

AudioMator must not bypass the metadata pipeline or implement its own container parsers for these cases. All three can be resolved inside `TagLibAudioMetadata` without changing upstream TagLib 2.3.1:

- **AM-001 (P2) — Uncoordinated post-check commit window.** Pure `TagLibAudioMetadata` Swift/ObjC++ transaction layer (`MetadataFileTransaction.swift` / `TLBridgeTransactions.mm`), independent of TagLib 2.3.1. AudioMator already documents the optimistic-check limit in [SECURITY_AND_DATA_INTEGRITY.md](../../Security/SECURITY_AND_DATA_INTEGRITY.md). Narrowing the window (parent directory fd pinning / descriptor-relative commit) belongs in the package.
- **AM-062 (P3) — MP4 Grouping cannot be cleared when `GROUPING` and `Grouping` coexist.** Pure `TagLibAudioMetadata` 0.8.5 Swift read/verification defect (`TagLibMetadataManager+Read.swift:368`, `MetadataSnapshotPatch.swift:1452-1459`), independent of TagLib 2.3.1. AudioMator already implements a narrow Metadata Editor workaround (`AudioMator/Domain/MetadataEditing/MetadataEditorDraftKey.swift:368-378`), documents it in [DEPENDENCY_LIMITATIONS.md](../../Reference/DEPENDENCY_LIMITATIONS.md), and covers both the package error and app guard in `MetadataEditorRawValueArrayPersistenceTests.swift:1631-1700`. Retire the workaround after the package verifies the removed atom independently of display fallback.
- **AM-070 (P2) — Native and Ogg FLAC with unknown STREAMINFO sample count (0) cannot be imported. *(Workaroundable / fixable in `TagLibAudioMetadata` without modifying TagLib 2.3.1.)*** Upstream TagLib 2.3.1 successfully opens and parses these RFC 9639 files and merely reports `duration == 0`. What actually rejects import is `TagLibAudioMetadata`'s own C++ bridge check (`TLUnifiedExtraction.inc:228-240, 414-420`, `TLMetadataCore.inc:1197-1221`) returning error 9204 before AudioMator's existing AVFoundation duration fallback (`AudioMator/Infrastructure/TagLib/AudioFile+TagLibLoading.swift:171-179`) can run. **Workaround / fix path:** Update `TagLibAudioMetadata` to allow unknown duration (`0`) on valid FLAC / Ogg FLAC streams (or derive duration from Ogg final granule / frames in the wrapper), letting AudioMator's AVFoundation fallback supply the duration cleanly without touching TagLib 2.3.1.

### 1B. Open dual-sided issues: `TagLibAudioMetadata` wrapper + AudioMator (7 items)

None of these require modifying upstream TagLib 2.3.1:

- **AM-004 (P2) — Conflict preferences cannot merge external changes on most formats.** Expanding `audioContentIdentity` coverage to MP3, M4A/MP4, AAC, Ogg/Opus, etc. belongs in `TagLibAudioMetadata`'s Swift hashing layer (`MetadataAudioContentIdentity.swift`), independent of TagLib 2.3.1. AudioMator's fail-closed guard (`MetadataConflictResolver.swift:101-104, 170-171, 223-232`) is **intentional design**. AudioMator can **immediately** update `ConflictSettingsTab.swift:88-114` and [USER_GUIDE.md](../../Product/USER_GUIDE.md) to disclose format eligibility.
- **AM-007 (P2) — File load performs two full TagLib projections and reads all encoded audio.** Eliminating the second snapshot parse (`AudioFile+TagLibLoading.swift:81-87` calling `readSnapshot` and then `numberingInventory(at:)`) requires a single-pass `TagLibAudioMetadata` Swift API or snapshot-derived inventory (no TagLib 2.3.1 change). Deciding whether to defer `includingAudioContent: true` past initial browse/import is an **AudioMator policy decision** (browse latency vs. pre-draft auto-rebase capability).
- **AM-023 (P2) — Whole-library loading retains full embedded artwork for every file.** Steady-state RSS growth is primarily owned by **AudioMator** (`AudioFile.artworkData` and `MetadataConflictBaseline.structured` retain full image payloads for every loaded row) and can be solved in AudioMator via role/MIME/description + content digests and on-demand selected-row loading (**needs spec**). A `TagLibAudioMetadata` no-artwork / digest-only snapshot API (Swift/ObjC++ wrapper only) is optional if transient scan-time artwork I/O must also be avoided.
- **AM-032 (P2) — Multiple MusicBrainz ISRCs are flattened into one comma-separated tag.** AudioMator concatenating `[String]` with `", "` into an invalid single ISRC is an AudioMator defect, while shared contract `AM-TLAM-MAPPING-2.2` ([METADATA_MAPPING_SPEC.md](../../Architecture/METADATA_MAPPING_SPEC.md)) and package 0.8.5 currently define `isrc` as scalar `text`. **Needs spec:** single-ISRC selection/omission in AudioMator vs. upgrading the shared contract and `TagLibAudioMetadata` Swift mapping to multi-value `ISRC` arrays (no TagLib 2.3.1 change needed).
- **AM-042 (P2) — Inspector cannot clear a non-front picture when no front cover exists.** Package wrapper `TLContainerExtractors.inc:719-732` selects FrontCover for `basic.artworkData` on FLAC while `structured.artwork` already holds all roles; AudioMator's Inspector preview, dirty detection (`SingleFileEditModel.swift:329-337`), and Clear button (`InspectorPane.swift:209-215`) depend solely on `file.artworkData`, yet Clear lowers to `.removeAll`. **Needs spec** on single-cover vs. non-front artwork UX (addressable in AudioMator and/or package wrapper without TagLib 2.3.1 changes).
- **AM-063 (P2) — Inspector Title edits silently discard a conflicting MP4 freeform title.** Package 0.8.5's Swift alias cleanup (`MetadataNativePlanning.swift`, `MetadataSnapshotPatch.swift`) deletes coexisting freeforms such as `----:com.apple.iTunes:TITLE` when writing `.title` (acknowledged in [DEPENDENCY_LIMITATIONS.md](../../Reference/DEPENDENCY_LIMITATIONS.md)), while normative contract [METADATA_MAPPING_SPEC.md](../../Architecture/METADATA_MAPPING_SPEC.md) requires exposing ambiguity and obtaining an explicit resolution plan when preferred and alias locations disagree. Metadata Editor already guards this in AudioMator (`MetadataEditorDraftKey.swift:524-560`); Inspector does not. **Dual-sided wrapper/app + needs spec** (no TagLib 2.3.1 change needed).
- **AM-065 (P2) — WAV track edits can leave a contradictory native RIFF INFO value. *(Workaroundable without modifying TagLib 2.3.1.)*** Contract docs ([METADATA_MAPPING_SPEC.md](../../Architecture/METADATA_MAPPING_SPEC.md), [METADATA_FIELD_MAPPING_TABLE.md](../../Reference/METADATA_FIELD_MAPPING_TABLE.md)) specify `ITRK`, whereas TagLib 2.3.1's `RIFF::Info::Tag` and package 0.8.5 map Track Number to `IPRT`. Not dual-writing INFO and ID3 is **intentional design**, but silently writing ID3 `TRCK` over an INFO-only WAV without reporting authoritative surface provenance leaves contradictory values. **Workaround / fix path:** Without modifying TagLib 2.3.1, `TagLibAudioMetadata` can read `"ITRK"` via `RIFF::Info::Tag::fieldListMap()` (or raw RIFF INFO chunk inspection) and surface authoritative ID3-vs-INFO provenance; at minimum, AudioMator must align its mapping docs (`IPRT` vs. `ITRK`) and decide INFO-only WAV warning/write behavior (**needs spec**).

---

## 2. False positives and closed items (6 closed + 2 non-code items)

No finding in [FINDINGS.md](FINDINGS.md) was found to misread AudioMator's source code. Six entries are **closed** on the current baseline (three closed during the audit and three closed as immutable upstream TagLib 2.3.1 limitations with zero stability risk):

### 2A. Audit-closed non-issues (3 items)

- **AM-027 (Closed — environment artifact):** Local FLAC batch stall occurred only inside the audit's tool sandbox; outside it, all 24 FLAC files published in 0.56s. Real slow-head scheduling is tracked separately in `AM-020`.
- **AM-035 (Closed — disproved hypothesis):** Padded `<remove>` marker survived actual CSV and text export/import paths literally without destructive removal.
- **AM-003 (Closed on 0.8.5 — latent intentional guard):** Unreachable on `TagLibAudioMetadata` 0.8.5 because ASF has no `audioContentIdentity`, and the conservative whole-attribute comparison in `MetadataConflictResolver.swift:328-332` is an explicit safety guard.

### 2B. Closed as immutable upstream TagLib 2.3.1 limitations (3 items)

Because upstream TagLib 2.3.1 cannot be patched or upgraded on this baseline and none of these defects threaten stability or audio integrity, the following three items are **closed (Won't Fix on TagLib 2.3.1)** and are now documented in [DEPENDENCY_LIMITATIONS.md](../../Reference/DEPENDENCY_LIMITATIONS.md):

- **AM-010 (P3 — Closed, Won't Fix on TagLib 2.3.1) — Chained Ogg Vorbis duration and first-link-only writes.** Upstream TagLib 2.3.1 (`oggfile.cpp`, `vorbisfile.cpp`, `vorbisproperties.cpp`) assumes single-stream Ogg files. Zero stability risk and zero audio corruption (both logical streams retained identical audio packet hashes); chained Ogg Vorbis files are exceedingly rare in normal desktop music libraries (mostly raw Icecast stream dumps). Document as unsupported/limited on TagLib 2.3.1.
- **AM-071 (P2 — Closed, Won't Fix on TagLib 2.3.1; keep fail-closed write guard) — TrueAudio (`.tta`) with APEv2 opens blank and rejects ordinary saves.** Upstream TagLib 2.3.1's `TrueAudio::File` exposes only ID3v2 and ID3v1 (no `APETag()`). `TagLibAudioMetadata`'s existing guard (`TLMetadataCore.inc:426-449`) fails closed cleanly with zero stability risk and zero byte modification; ordinary ID3 `.tta` files and encoder-only APEv2 `.tta` files work normally. Keep the safety guard intact. *(Optional future workaround: if better UX is ever desired without touching TagLib 2.3.1, `TagLibAudioMetadata` could expose a per-file read-only capability flag for APEv2-bearing `.tta` files and AudioMator could show a read-only indicator before Save.)*
- **AM-009 (P2 — Closed, Won't Fix on TagLib 2.3.1) — AIFF native `NAME` chunk invisible and can disagree with ID3 edits.** Upstream TagLib 2.3.1 lacks native AIFF IFF chunk (`NAME`, `AUTH`, `(c) `, `ANNO`) APIs (fixed only in post-2.3.1 upstream issue #1488). Zero stability risk and zero PCM corruption; mainstream ID3-on-AIFF workflows (Apple Music / iTunes / modern ID3-aware readers) work as expected, while legacy IFF-chunk-only AIFF files retain their untouched `NAME` chunk alongside the new `ID3 ` chunk. Document ID3-only AIFF support on TagLib 2.3.1 rather than writing custom IFF mutation outside TagLib. *(Optional future workaround: if legacy FFmpeg/IFF-chunk AIFF visibility ever becomes important without upgrading TagLib, `TagLibAudioMetadata` could parse IFF `NAME`/`AUTH`/`(c) `/`ANNO` chunks read-only in its own chunk scanner to expose shadow-title provenance or warn before Save.)*

Two additional items are **not confirmed code defects** and require external verification or legal/product confirmation rather than blind code changes (listed under Section 5C):

- **AM-018 (Unverified live API behavior):** Compares AudioMator's iTunes `lang`/`l` list against Apple's archived Search API documentation without live endpoint testing.
- **AM-019 (Legal/compliance verification gap):** Questions licensing terms for embedding Apple-returned artwork; not a software defect.

---

## 3. Intentional design

The following behaviors are explicitly documented or unit-tested as deliberate design choices and must not be changed without explicit maintainer approval:

1. **AM-052 (P3) — Suppressing single-disc `Total Discs == 1` in both tagging workbenches.** Deliberately implemented in `iTunesTaggingWorkbenchStore.swift:479`, `iTunesMetadataComparisonBuilder.swift:121`, and `MusicBrainzTaggingWorkbenchStore.swift:1003-1004, 1200-1202`, and explicitly locked in by `AudioMatorTests/Unit/Presentation/iTunesMetadataComparisonBuilderTests.swift:70, 92-95`. *(Reversing this so users can opt-in to repair a wrong `Total Discs = 2` is a policy change; see Section 5A.)*
2. **AM-008 (P2) — Ad-hoc signing (`codesign --sign -`) and unnotarized public packaging with Sparkle Ed25519 update verification.** Explicitly documented as the current open-source release posture in [README.md](../../../README.md), [RELEASE.md](../../Development/RELEASE.md), and [SECURITY_AND_DATA_INTEGRITY.md](../../Security/SECURITY_AND_DATA_INTEGRITY.md). Adopting Developer ID + notarization is a release-operations decision.
3. **AM-003 (Closed) — Conservative ASF attribute comparison.** Documented in `MetadataConflictResolver.swift:328-332` to avoid guessing undocumented ASF native aliases.
4. **Intentional core mechanisms inside otherwise actionable items:**
   - **AM-004:** Fail-closed conflict guard requiring matching non-nil `audioContentIdentity` before auto-merge ([DEPENDENCY_LIMITATIONS.md](../../Reference/DEPENDENCY_LIMITATIONS.md), [FILE_REVISION_AND_RELOAD.md](../../Architecture/FILE_REVISION_AND_RELOAD.md)).
   - **AM-065:** Prohibition against dual-writing RIFF INFO and ID3 in parallel ([METADATA_MAPPING_SPEC.md](../../Architecture/METADATA_MAPPING_SPEC.md)).
   - **AM-069:** Keeping an in-flight coalesced MusicBrainz request alive when *one* of multiple subscribers cancels ([ONLINE_METADATA.md](../../Architecture/ONLINE_METADATA.md)); continuing 503 retries when *zero* subscribers remain is an unintended omission (Direct Fix).
   - **AM-071 (Closed):** Package refusal to overwrite `.tta` files carrying non-encoder APEv2 metadata is intentional data protection and remains in force.

---

## 4. Directly fixable in AudioMator (44 pure items + 3 immediate partial fixes)

All items below have clear, unambiguous expected behavior consistent with existing AudioMator contracts and architecture rules.

### 4A. P1 release blockers (2 items)
- **AM-028:** Normalize non-native PropertyMap keys (uppercase) when staging custom fields in Metadata Editor (`MetadataFieldSuggestion.swift:61-84`, `MetadataEditorWindow.swift:735-773`) and defensively in `MetadataConflictResolver.swift:175-215`, while preserving `\0`-prefixed case-sensitive MP4 native/freeform keys.
- **AM-029:** Map `.musicBrainzTrackID` to `selectedTrack.recordingID` instead of `selectedTrack.id` (`MusicBrainzTaggingWorkbenchStore.swift:1015-1016`) per [METADATA_MAPPING_SPEC.md](../../Architecture/METADATA_MAPPING_SPEC.md), fix `OnlineMetadataPlanSnapshotTests.swift:249-283`, and add a distinct-UUID integration test with independent native readback.

### 4B. P2 functional, data-integrity, and state-safety defects (15 items)
- **AM-005:** Lex CSV delimiters, quotes, and escaping by Unicode scalar / UTF-8 bytes rather than Swift `Character` grapheme clusters (`MetadataExchangeCSV.swift:305-378, 463-500`).
- **AM-016:** Pass a monotonic main-actor `intentGeneration` into `DirectoryMonitor.reconcile` (`AudioViewModel.swift:2282-2318`, `DirectoryMonitor.swift:646-738`) and reject stale passes inside the lock before mutating monitors.
- **AM-021:** Atomically evict stale non-migrating Quick Import memberships occupying a rename destination `fileKey` during `publishMovePlaceholders` (`QuickImportPathIndex.swift:245-269`, `AudioViewModel+QuickImport.swift:1188-1303`), while preserving A↔B swaps.
- **AM-031:** Carry recording-only provenance into `MusicBrainzTaggingWorkbenchStore` (`MusicBrainzMetadataDetailView.swift:584-630`, `MusicBrainzTaggingWorkbenchStore.swift:999-1002, 1160-1198`) so recording-only Apply never synthesizes Disc Number `1` or Total Tracks `1`.
- **AM-036:** Invalidate the previous ready plan and bind Apply eligibility to the newly selected document's load generation on replacement selection and load failure (`MetadataFilenameToolStore.swift:357-423, 548-585`, `MetadataFilenameRenameSheet.swift:356-383`).
- **AM-037:** Remove `scalar.value == 0xFFFD` rejection from `decodedText` (`MetadataFilenameRenameSheet.swift:200-203`) so valid lossless UTF-8 containing literal `U+FFFD` is preserved instead of falling back to Windows-1252 or failing with BOM.
- **AM-041:** Move Finder artwork security-scoped reads off `@MainActor` and enforce regular-file and 50 MiB size bounds before loading into memory (`ArtworkTransfer.swift:285-311`, aligning with `ArtworkImageNormalizer.normalizedPNGData(from: URL)`).
- **AM-046:** Query MusicBrainz Lucene `rid` instead of `tid` for `file.musicBrainzTrackID` (`MusicBrainzProviderLuceneQueryBuilder.swift:179-181`), coordinated with `AM-029` *(minor option: decide whether to keep a secondary fallback for legacy files mis-tagged with `tid` by older AudioMator builds)*.
- **AM-047:** Move `stat`/descriptor open/verification I/O outside `DirectoryMonitor`'s state lock (`DirectoryMonitor.swift:654-738`) so slow volumes do not block main-actor `snapshot()` / `stop()` (pairs cleanly with `AM-016`).
- **AM-049:** Preserve full queue outcomes (lookup failures, unmatched rows, written rows) from `LRCLIBLyricsBrowserStore.runAutoApply` (`LRCLIBLyricsBrowserStore.swift:414-524`) into `AudioViewModel+LRCLIBLyricsWrite.swift:111-151`.
- **AM-050:** Keep diacritic/case/width/whitespace folding for candidate matching only; use exact trimmed string comparison for `willWrite` / `.different` in both `MusicBrainzTaggingWorkbenchStore.swift:939-957` and `iTunesTaggingWorkbenchStore.swift:443-457`.
- **AM-051:** Classify `/song/` Apple Music URLs as `.track(id)` in `iTunesLinkParser` (`iTunesClient.swift:1074-1109`) and validate `wrapperType` in `albumResult(from:)` / `trackResult(from:)`.
- **AM-053:** Include `resolvedTrack` in `detail.tracks` when handing off to `iTunesTaggingWorkbenchStore` (`iTunesBrowserDetailViews.swift:119-140`) so tracks omitted by `limit=200` are not cleared on open.
- **AM-054:** Enable iTunes album `"Review & Apply Tags"` whenever selected files and candidate tracks exist (`detail.tracks.isEmpty` instead of `preview.matchedAssignments.isEmpty` at `iTunesBrowserDetailViews.swift:289-304`), matching MusicBrainz.
- **AM-056:** Scope non-cancellation error handling per release inside `prepareRecordingWorkbench`'s loop (`MusicBrainzMetadataDetailView.swift:501-560`) so one failed release lookup does not block later releases or recording-only fallback (coordinate with `AM-031`).

### 4C. Performance, cancellation, P3 functional fixes, and scripts (13 items)
- **AM-006:** Replace O(N²) wave rescanning in `FileRenamePlanCore.resolveReadyIDs` (`FileRenamePlanCore.swift:83-123`) with a reverse dependency map and queue.
- **AM-013:** Use non-following `lstat` occupancy and canonical parent+entry comparisons in rename preview (`FileRenameTemplate.swift:302-321`) to match execution preflight.
- **AM-024:** Maintain `QuickImportScopeLeases.metrics.liveLeaseCount` incrementally, add an owner reverse index, and skip `orderedIDs.firstIndex(of:)` when membership is absent (`QuickImportScopeLeases.swift:159-244`, `QuickImportPathIndex.swift:200`).
- **AM-025:** Track and cancel Metadata Editor load tasks on close/supersession with per-target cancellation checks (`MetadataEditorWindow.swift:293-312, 1088-1131`), and bridge cancellation into `MetadataExchangeExternalTextFileLoader.load` via `withTaskCancellationHandler` (`MetadataFilenameRenameSheet.swift:89-136`).
- **AM-026:** Group raw `pendingChanges` by `targetID` once and filter surviving targets in one pass (`MetadataEditorSession.swift:139-141`, `MetadataEditorWindow.swift:573-624`).
- **AM-033:** Replace O(N²) `records.first` lookup in aligned positional import with a one-time index map (`MetadataExchangePlanning.swift:818-841, 932-937`).
- **AM-039:** Track active Tag Inspector dump task and request ID, cancelling obsolete reads on close/reopen (`ContentView.swift:789-822`).
- **AM-043:** Drive `changedFieldSummaries` (`AudioViewModel.swift:940-969`) from the complete set of editable Inspector fields so all 8 currently omitted fields appear in Pending Inspector Review.
- **AM-045:** Surface the 4,096-entry `RenameJournalFormat.maximumEntryCount` cap during preview validation and map `.invalidPlan(.tooManyEntries)` to an accurate message (`MetadataFilenameRenameSheet.swift:356-370`, `AudioViewModel+FileRename.swift:418-421`).
- **AM-048:** Replace eager `NSStackView` instantiation of all rows in converter previews (`MetadataExchangePreviewLists.swift:93-110, 150-168`, `MetadataFilenamePreviewLists.swift:95-131, 176-189`) with virtualized `NSTableView` *(or confirm if a bounded row preview like CSV Export is preferred)*.
- **AM-060:** Restrict `scripts/prune-app-bundles.sh` to disposable build roots, preserve `.deriveddata-codex/Build/Products/Release/AudioMator.app` and `.xcarchive` contents, print deletions (or add `--dry-run`), and sync [PROJECT_STRUCTURE.md](../../Reference/PROJECT_STRUCTURE.md).
- **AM-069:** Reference-count active waiters per in-flight URL in `MusicBrainzResponseCache.data` (`MusicBrainzRequestScheduling.swift:140-174`) so removing the last waiter cancels the shared task while ≥1 surviving waiter preserves coalescing.
- **AM-073:** Make `SaveIssueLogStore.clear()` persist/remove on disk before clearing `entries`, and surface clear failures in Settings instead of showing an empty state (`SaveIssueLogStore.swift:127-175`, `SettingsView.swift:637-646`).

### 4D. Documentation corrections (5 items)
- **AM-057:** Update stale build number `3612` → `3613` across [BUILD.md](../../Development/BUILD.md), [RELEASE.md](../../Development/RELEASE.md), [CONFIGURATION.md](../../Reference/CONFIGURATION.md), [ACKNOWLEDGEMENTS_AND_PRIVACY.md](../../ACKNOWLEDGEMENTS_AND_PRIVACY.md), and [THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md).
- **AM-058:** Update [SECURITY.md](../../../SECURITY.md) line 54 to accurately describe default-off plus opt-in background Sparkle checks/downloads and install-on-quit.
- **AM-059:** Split pre-commit staged package verification failures from post-commit outcomes in [METADATA_PIPELINE.md](../../Architecture/METADATA_PIPELINE.md) line 296 after verifying the 0.8.5 contract.
- **AM-064:** Update [RENAME_AND_RENUMBERING.md](../../Architecture/RENAME_AND_RENUMBERING.md) line 162 to match [METADATA_MAPPING_SPEC.md](../../Architecture/METADATA_MAPPING_SPEC.md) (edited track group retires recognized legacy/private numbering aliases; untouched disc group survives) and add a legacy-alias renumber regression test.
- **AM-066:** Fix [METADATA_EXCHANGE.md](../../Architecture/METADATA_EXCHANGE.md) line 135 ("Total-without-number results are blocked") to match line 100, [USER_GUIDE.md](../../Product/USER_GUIDE.md), `MetadataFieldTransfer.swift:149-155`, and passing acceptance tests.

### 4E. Test reliability and oracle hardening (9 items)
- **AM-055:** Unify the unused parallel `iTunesProviderSearchQuery` / `iTunesProviderLinkParser` (`iTunesProviderCore.swift:49-185`) with production `iTunesClient.swift` so fast core-logic tests exercise real production logic (or remove dead parallel types and update [TESTING.md](../../Development/TESTING.md)).
- **AM-061:** Harden `MetadataEditorRawValueArrayPersistenceTests.swift:847-889` (add true post-capture external mutation) and `:930-975` (assert exact persistence or specific expected package rejection + writer call count).
- **AM-067:** Keep missing-authority coverage separate and add a verified-target `.xyz` case in `MetadataEditorRawValueArrayTests.swift:422-460` that actually reaches format preflight.
- **AM-068:** Fix the lost-wakeup race in `ConverterTestPlannerWorker` (`MetadataFilenameConverterPlanTests.swift:46-85`) with lock-protected release permits and bounded wait deadlines.
- **AM-072:** Remove the ID3 PropertyMap fallback and enforce `----:com.apple.iTunes:` namespace + canonical casing in `TagLibDateMappingIntegrationTests.swift:283-348`.
- **AM-074:** Add finite deadlines and guaranteed gate cleanup to unbounded waits in `OnlineMetadataRoutingTests.swift`, `iTunesStorefrontScopingTests.swift`, and `ProviderSearchRestartTests.swift` (and consider `-test-timeouts-enabled YES` in `scripts/validate-release.sh`).
- **AM-075:** Fail/throw on timeout in `LRCLIBLyricsTestSupport.swift:407-426` (`waitUntil` / `waitForOperationToDrain`).
- **AM-076:** Compare pre-write vs. post-write audio identity/hash and full raw metadata delta in `LRCLIBLyricsTests.swift:605-658`.
- **AM-077:** Construct fresh stores or invalidate `cachedPlan` inside `prepare:` and assert build counters in `OnlineMetadataWorkbenchPerformanceTests.swift:39-66, 718-737`.

### 4F. Immediate sub-fixes inside hybrid items (3 items)
- **AM-004 (UI/docs slice):** Add format-eligibility disclosures in `ConflictSettingsTab.swift:88-114` and [USER_GUIDE.md](../../Product/USER_GUIDE.md).
- **AM-011 (malformed zero-value clear + no fake success):** Populate `explicitComponentRemovals` in `SingleFileEditModel+MetadataPipeline.swift:47-50` when clearing a non-empty zero-valued raw component (e.g., `"A1"` → `""`), and stop reporting no-op saves as successful writes.
- **AM-022 (warning slice):** Surface `.directoryBarrierUnsupported` diagnostics as a user-visible warning in `AudioViewModel+FileRename.swift:190-208`.

---

## 5. Maintainer specification decisions and remaining open decisions

### 5A. Decided — AudioMator Groups 1 & 2 (recorded 2026-12-14, 14 items)

The maintainer recorded explicit specifications for all 14 AudioMator-only items in Groups 1 and 2: **11 items approved for implementation** (9 code/test/doc items + 2 documentation-alignment items) and **3 items deferred open** (keep unchanged and do not close).

| ID | Priority | Status | Recorded maintainer specification |
| --- | --- | --- | --- |
| **AM-002** | P1 candidate | **Decided (Implement — Option A)** | Add `com.apple.security.files.bookmarks.app-scope` to `Config/AudioMator.entitlements`. Remove the silent unscoped bookmark fallback in production sandbox builds (fail explicitly and prompt re-authorization when app-scoped bookmark creation/resolution fails), **while preserving non-interactive/injected test paths so automated tests never open manual folder-authorization prompts or hang waiting for user interaction**. Track staged upgrade migration from 3.0.2/3610 as on-device acceptance. |
| **AM-011** | P2 | **Decided (Implement — Option A)** | Preserve and submit user-entered leading-zero number text intent in Inspector (e.g., `7/12` → `07/12`): persist requested spelling in text-capable containers (MP3/FLAC/etc.) and report container normalization in numeric-only containers (MP4), aligning implementation with [README.md](../../../README.md). |
| **AM-012** | P3 candidate | **Decided (Implement — Option A)** | Confirm AudioMator is a **single main window** application: replace the main `WindowGroup` with `Window` (and/or remove `File → New Window` / `⌘N`) so multiple main windows cannot be spawned and menu notifications cannot duplicate across windows. |
| **AM-014** | P2 | **Decided (Implement — Option A)** | Handle partial watched-folder failures at subtree granularity: retain all prior rows on root-level failure; retain prior rows strictly under unreadable child subtrees while refreshing healthy sibling subtrees; treat transient `ENOENT` on files deleted mid-enumeration as benign disappearance rather than a blocking scan failure. |
| **AM-015** | P2 | **Deferred (Keep Open)** | Leave LRCLIB Auto Apply behavior unchanged for now; **do not close** `AM-015`. |
| **AM-017** | P2 | **Decided (Implement — Option A with result-completeness guardrail)** | Bound iTunes multi-file search requests, add session-level album detail caching, and use a soft timeout that returns partial results instead of discarding everything on timeout — **without severely reducing visible search results or degrading search experience**: preserve full discovered candidate listings, prioritize eager detail enrichment (e.g., top 5–6 within budget), and lazily fetch details for remaining candidates on selection/demand. |
| **AM-020** | P2 | **Decided (Implement — Option A)** | Unblock Quick Import progressive publication when an early file is slow: publish completed healthy rows progressively (out-of-order publication or reserved slots) and add a per-file load timeout (e.g., 30s) marking stalled files as failed/retryable rather than blocking indefinitely. |
| **AM-022** | P2 | **Decided (Implement — Option B)** | When directory `fsync` is unsupported (`.directoryBarrierUnsupported`), in addition to the surfaced warning, **retain** the committed rename journal manifest instead of deleting it immediately, and provide an explicit user acknowledgement/cleanup path before removing that unverified durability record. |
| **AM-030** | P2 | **Deferred (Keep Open)** | Leave MusicBrainz vinyl track-label behavior unchanged for now; **do not close** `AM-030`. |
| **AM-034** | P2 | **Decided (Implement — Option A)** | Cut Metadata Fields preserves exact ordered `[String]` arrays for multi-value → multi-value transfers (e.g., `ARTIST` → `ALBUMARTIST`). For **lossy Cut** (multi-value source → scalar destination such as `TITLE`/`COMMENT`), **block Cut by default** (allow Copy only, or require explicit opt-in confirmation acknowledging flattening and deletion of the source array). |
| **AM-038** | P3 | **Decided (Implement — Option B)** | Remove the outdated `"Find in ..."` row context menu concept and standardize on `"Online Metadata"`: delete dead `"Find in MusicBrainz"` menu/callback wiring in `MiddleListTable` / `ContentPane` / `ContentView`, replace the nonexistent `"Find in iTunes"` copy in `iTunesBrowserSearchComponents.swift` with `"Online Metadata"`, and update affected documentation and tests. |
| **AM-040** | P3 candidate | **Decided (Docs Only — Option B)** | Keep current behavior (switching sidebar sources resets manual drag order `customOrder`) and explicitly document this session reset rule in [USER_GUIDE.md](../../Product/USER_GUIDE.md). |
| **AM-044** | P3 | **Decided (Docs Only — Option B)** | Keep the compact sequence/range preview card and skipped-rows summary in `TrackRenumberSheet`, and update [USER_GUIDE.md](../../Product/USER_GUIDE.md) line 226 to describe the sequence/range preview accurately. |
| **AM-052** | P3 | **Deferred (Keep Open)** | Leave single-disc `Total Discs == 1` suppression unchanged for now; **do not close** `AM-052`. |

### 5B. Pending maintainer decisions — Dual-sided (`TagLibAudioMetadata` + AudioMator, 6 items)

| ID | Priority | Decision required before implementation |
| --- | --- | --- |
| **AM-007** | P2 | Beyond a single-pass package API, decide whether AudioMator should defer full-audio `audioContentIdentity` hashing from browse/import time to edit/selection time (trading away auto-rebase for external edits that happen between browse and draft start). |
| **AM-023** | P2 | Confirm memory-reduction UX: store compact artwork digests on `AudioFile` / `MetadataConflictBaseline` for instant multi-select mixed-artwork detection and load display images asynchronously on selection? Also decide whether to request a no-artwork snapshot API from `TagLibAudioMetadata`. |
| **AM-032** | P2 | For multiple MusicBrainz ISRCs: **(A)** AudioMator-only single-ISRC policy (require user selection or omit when >1 ISRC), or **(B)** upgrade `AM-TLAM-MAPPING-2.2` and `TagLibAudioMetadata` to write multi-value `ISRC` arrays (plus single-value container fallback)? |
| **AM-042** | P2 | When a file has only non-front artwork (`structured.artwork` non-empty, `artworkData == nil`): should Inspector display a fallback preview or badge and enable Clear Artwork (`.removeAll`), or keep non-front pictures outside Inspector scope? |
| **AM-063** | P2 | M4A Inspector conflicting freeform Title (addressable without modifying TagLib 2.3.1): tighten `TagLibAudioMetadata` wrapper + add Inspector conflict-resolution UI, preflight-block in Inspector and direct users to Metadata Editor, or amend `AM-TLAM-MAPPING-2.2` to allow native-atom alias cleanup? |
| **AM-065** | P2 | WAV RIFF INFO track edits (workaroundable without modifying TagLib 2.3.1): standardize `IPRT` vs. `ITRK` (workaround `ITRK` read via `fieldListMap()` in `TagLibAudioMetadata`, or align docs to `IPRT`) and define INFO-only WAV edit/warning behavior. |

### 5C. Pending external verification, release operations, and legal decisions (3 items)

- **AM-008 (P2):** Decide whether to adopt Apple Developer ID signing and notarization in CI/release packaging (currently documented intentional ad-hoc signing).
- **AM-018 (P3 candidate):** Empirically test representative storefront + `lang`/`l` pairs against live `itunes.apple.com` endpoints before deciding which language overrides to keep or prune.
- **AM-019 (P2 verification gap):** Confirm legal/licensing terms for embedding Apple iTunes Search API artwork into users' local audio files before relying on it as a production dependency.

---

## 6. Complete 77-item disposition matrix

| ID | Priority | Verified in AudioMator code | Attribution | Primary disposition | Hybrid / secondary notes & key references |
| --- | --- | --- | --- | --- | --- |
| `AM-001` | P2 | Accurate (delegated to package) | TagLibAudioMetadata | TagLibAudioMetadata-side | Optimistic limit already in [SECURITY_AND_DATA_INTEGRITY.md](../../Security/SECURITY_AND_DATA_INTEGRITY.md) |
| `AM-002` | P1 cand. | Accurate (stronger than preliminary) | AudioMator | **Decided (Option A — Implement)** | Add `app-scope` entitlement; remove silent unscoped fallback in prod while keeping non-interactive test paths (`BookmarkCollectionPersistence.swift:157-189`) |
| `AM-003` | Closed | Accurate (unreachable on 0.8.5) | AudioMator (gated by package) | Closed / Intentional Design | `MetadataConflictResolver.swift:328-332` |
| `AM-004` | P2 | Accurate | Both | Hybrid: Intentional + Package + Direct Fix | Guard intentional; format coverage in package; UI/doc copy in `ConflictSettingsTab.swift:88-114` is Direct Fix |
| `AM-005` | P2 | Accurate | AudioMator | Direct Fix | `MetadataExchangeCSV.swift:305-378, 463-500` |
| `AM-006` | P3 | Accurate | AudioMator | Direct Fix | `FileRenamePlanCore.swift:83-123` |
| `AM-007` | P2 | Accurate | Both | Hybrid: Package + Needs Spec | Single-pass API in package; audio-identity timing in `AudioFile+TagLibLoading.swift:81-87` needs spec |
| `AM-008` | P2 | Accurate (documented) | AudioMator (release ops) | Intentional Design / Needs Ops Decision | `.github/workflows/release.yml`, `scripts/package-sparkle-update.py`, [RELEASE.md](../../Development/RELEASE.md) |
| `AM-009` | P2 | Accurate at app boundary | Upstream TagLib 2.3.1 | **Closed (Won't Fix on TagLib 2.3.1)** | Zero stability risk; document ID3-only AIFF support in [DEPENDENCY_LIMITATIONS.md](../../Reference/DEPENDENCY_LIMITATIONS.md). *Optional wrapper workaround:* read-only IFF chunk scan for shadow provenance. |
| `AM-010` | P3 | Accurate at app boundary | Upstream TagLib 2.3.1 | **Closed (Won't Fix on TagLib 2.3.1)** | Zero stability risk; chained Ogg Vorbis is rare. Document in [DEPENDENCY_LIMITATIONS.md](../../Reference/DEPENDENCY_LIMITATIONS.md). |
| `AM-011` | P2 | Accurate (incl. malformed clear) | AudioMator | **Decided (Option A — Implement)** | Malformed zero-clear/no-op fixed; implement Inspector leading-zero text submission per [README.md](../../../README.md) |
| `AM-012` | P3 cand. | Accurate | AudioMator | **Decided (Option A — Implement)** | Single main window (`Window` / no `⌘N`): `AudioMatorApp.swift:79-104`, `ContentView.swift:91-135` |
| `AM-013` | P3 | Accurate | AudioMator | Direct Fix | `FileRenameTemplate.swift:302-321` |
| `AM-014` | P2 | Accurate | AudioMator | **Decided (Option A — Implement)** | Subtree-scoped partial failure retention + benign `ENOENT`: `AudioViewModel.swift:1759-1772, 2416-2446` |
| `AM-015` | P2 | Accurate | AudioMator | **Deferred (Keep Open)** | Leave unchanged for now; do not close (`LRCLIBCandidateRanker.swift:35-93`, `LRCLIBLyricsBrowserStore.swift:465-485`) |
| `AM-016` | P2 | Accurate | AudioMator | Direct Fix | `AudioViewModel.swift:2282-2318`, `DirectoryMonitor.swift:646-738` |
| `AM-017` | P2 | Accurate | AudioMator | **Decided (Option A — Implement)** | Budgeted eager detail fetch + lazy detail on demand + session cache + soft timeout without shrinking visible search results |
| `AM-018` | P3 cand. | Doc mismatch; live unverified | AudioMator | Needs Live Verification / Spec | `iTunesClient.swift:75-145, 976-978` |
| `AM-019` | P2 gap | Compliance gap (not code bug) | AudioMator (legal/product) | Needs Legal / Product Decision | `iTunesArtworkService.swift:147-174`, [ACKNOWLEDGEMENTS_AND_PRIVACY.md](../../ACKNOWLEDGEMENTS_AND_PRIVACY.md) |
| `AM-020` | P2 | Accurate | AudioMator | **Decided (Option A — Implement)** | Progressive publication + per-file load timeout/retryable failure (`AudioViewModel+QuickImport.swift:952-1134`) |
| `AM-021` | P2 | Accurate | AudioMator | Direct Fix | `QuickImportPathIndex.swift:245-269`, `AudioViewModel+QuickImport.swift:1188-1303` |
| `AM-022` | P2 | Accurate | AudioMator | **Decided (Option B — Implement)** | Warning fixed; retain committed manifest on unsupported directory barrier until explicit user acknowledgement |
| `AM-023` | P2 | Accurate | Both (primarily AudioMator) | Hybrid: Needs Spec + Optional Package | Digest/on-demand UX in AudioMator (`MetadataConflictBaseline.swift:9-41`); optional lightweight package snapshot |
| `AM-024` | P2 | Accurate | AudioMator | Direct Fix | `QuickImportScopeLeases.swift:159-244`, `QuickImportPathIndex.swift:200` |
| `AM-025` | P3 | Accurate | AudioMator | Direct Fix | `MetadataEditorWindow.swift:293-312`, `MetadataFilenameRenameSheet.swift:89-136` |
| `AM-026` | P3 cand. | Accurate | AudioMator | Direct Fix | `MetadataEditorSession.swift:139-141`, `MetadataEditorWindow.swift:573-624` |
| `AM-027` | Closed | Already closed (sandbox artifact) | Non-issue | Closed / False Positive | Audit execution sandbox artifact; see `AM-020` for real scheduling issue |
| `AM-028` | **P1** | Accurate | AudioMator | Direct Fix | `MetadataFieldSuggestion.swift:61-84`, `MetadataEditorWindow.swift:735-773`, `MetadataConflictResolver.swift:175-215` |
| `AM-029` | **P1** | Accurate | AudioMator | Direct Fix | `MusicBrainzTaggingWorkbenchStore.swift:1015-1016`, `OnlineMetadataPlanSnapshotTests.swift:249-283` |
| `AM-030` | P2 | Accurate | AudioMator | **Deferred (Keep Open)** | Leave unchanged for now; do not close (`MusicBrainzClient.swift:1653-1679`, `MusicBrainzTaggingWorkbenchStore.swift:997-998`) |
| `AM-031` | P2 | Accurate | AudioMator | Direct Fix | `MusicBrainzMetadataDetailView.swift:576-630`, `MusicBrainzTaggingWorkbenchStore.swift:999-1002` |
| `AM-032` | P2 | Accurate | Both | Hybrid: Needs Spec + Optional Package | `MusicBrainzTaggingWorkbenchStore.swift:1009-1010, 1119-1128`; `AM-TLAM-MAPPING-2.2` defines `isrc` as scalar `text` |
| `AM-033` | P2 | Accurate | AudioMator | Direct Fix | `MetadataExchangePlanning.swift:818-841, 932-937` |
| `AM-034` | P2 | Accurate | AudioMator | **Decided (Option A — Implement)** | Preserve arrays for array→array Cut; block lossy array→scalar Cut by default (Copy only or explicit confirmation) |
| `AM-035` | Closed | Already closed (not reproduced) | Non-issue | Closed / False Positive | Padded `<remove>` remained literal |
| `AM-036` | P2 | Accurate | AudioMator | Direct Fix | `MetadataFilenameToolStore.swift:357-423, 548-585`, `MetadataFilenameRenameSheet.swift:356-383` |
| `AM-037` | P2 | Accurate | AudioMator | Direct Fix | `MetadataFilenameRenameSheet.swift:138-216` |
| `AM-038` | P3 | Accurate | AudioMator | **Decided (Option B — Implement)** | Remove outdated `Find in ...` row menu/wiring; standardize on `"Online Metadata"` in UI, docs, and tests |
| `AM-039` | P3 | Accurate | AudioMator | Direct Fix | `ContentView.swift:789-822` |
| `AM-040` | P3 cand. | Accurate | AudioMator | **Decided (Option B — Docs Only)** | Keep source-switch reset of `customOrder` and document it in [USER_GUIDE.md](../../Product/USER_GUIDE.md) |
| `AM-041` | P2 | Accurate | AudioMator | Direct Fix | `AudioViewModel+Import.swift:30-64`, `ArtworkTransfer.swift:285-311` |
| `AM-042` | P2 | Accurate at app boundary | Both | Hybrid: Package + Needs Spec | `InspectorPane.swift:209-215`, `SingleFileEditModel.swift:329-337`, `TagLibAudioMetadataPipeline.swift:508-515` |
| `AM-043` | P3 | Accurate | AudioMator | Direct Fix | `AudioViewModel.swift:940-969`, `InspectorPane.swift:587-590` |
| `AM-044` | P3 | Accurate (`USER_GUIDE.md:226`) | AudioMator | **Decided (Option B — Docs Only)** | Keep compact sequence/range preview card and update [USER_GUIDE.md](../../Product/USER_GUIDE.md) line 226 |
| `AM-045` | P3 | Accurate | AudioMator | Direct Fix | `RenameJournalManifest.swift:11`, `MetadataFilenameRenameSheet.swift:356-370`, `AudioViewModel+FileRename.swift:418-421` |
| `AM-046` | P2 | Accurate | AudioMator | Direct Fix | `MusicBrainzProviderLuceneQueryBuilder.swift:179-181` (coordinate with `AM-029`) |
| `AM-047` | P2 | Accurate | AudioMator | Direct Fix | `DirectoryMonitor.swift:654-738, 759-790`, `AudioViewModel.swift:2079, 2233-2266` |
| `AM-048` | P2 | Accurate | AudioMator | Direct Fix | `MetadataExchangePreviewLists.swift:93-168`, `MetadataFilenamePreviewLists.swift:95-189` (virtualize; minor UX choice if capping) |
| `AM-049` | P2 | Accurate | AudioMator | Direct Fix | `LRCLIBLyricsBrowserStore.swift:414-524`, `AudioViewModel+LRCLIBLyricsWrite.swift:111-151` |
| `AM-050` | P2 | Accurate | AudioMator | Direct Fix | `MusicBrainzTaggingWorkbenchStore.swift:939-957`, `iTunesTaggingWorkbenchStore.swift:443-457` |
| `AM-051` | P2 | Accurate | AudioMator | Direct Fix | `iTunesClient.swift:901-918, 1025-1046, 1074-1109` |
| `AM-052` | P3 | Accurate (intentionally unit-tested) | AudioMator | **Deferred (Keep Open)** | Keep intentional single-disc suppression unchanged for now; do not close (`iTunesMetadataComparisonBuilderTests.swift:70, 92-95`) |
| `AM-053` | P2 | Accurate | AudioMator | Direct Fix | `iTunesBrowserDetailViews.swift:119-140`, `iTunesTaggingWorkbenchStore.swift:268-286` |
| `AM-054` | P2 | Accurate | AudioMator | Direct Fix | `iTunesBrowserDetailViews.swift:289-304` (inconsistent with MusicBrainz) |
| `AM-055` | P3 | Accurate | AudioMator | Direct Fix | `iTunesProviderCore.swift:49-185` (zero prod callers) vs. `iTunesClient.swift` |
| `AM-056` | P2 | Accurate | AudioMator | Direct Fix | `MusicBrainzMetadataDetailView.swift:501-560` (coordinate with `AM-031`) |
| `AM-057` | P3 | Accurate | AudioMator | Direct Fix | Project build `3613` vs. `3612` in 5 docs |
| `AM-058` | P3 | Accurate | AudioMator | Direct Fix | [SECURITY.md](../../../SECURITY.md) line 54 vs. `SparkleUpdateController.swift:45-51` |
| `AM-059` | P3 | App doc verified | AudioMator | Direct Fix | [METADATA_PIPELINE.md](../../Architecture/METADATA_PIPELINE.md) line 296 (confirm against 0.8.5 contract) |
| `AM-060` | P3 | Accurate | AudioMator | Direct Fix | `scripts/prune-app-bundles.sh:5-23`, [PROJECT_STRUCTURE.md](../../Reference/PROJECT_STRUCTURE.md) |
| `AM-061` | P3 | Accurate | AudioMator | Direct Fix | `MetadataEditorRawValueArrayPersistenceTests.swift:847-889, 930-975` |
| `AM-062` | P3 | Accurate (already guarded) | TagLibAudioMetadata | TagLibAudioMetadata-side | Guarded in `MetadataEditorDraftKey.swift:368-378`; documented in [DEPENDENCY_LIMITATIONS.md](../../Reference/DEPENDENCY_LIMITATIONS.md) |
| `AM-063` | P2 | Accurate | Both | Hybrid: Package + Needs Spec | `TagLibAudioMetadataPipeline.swift:91-103` vs. [METADATA_MAPPING_SPEC.md](../../Architecture/METADATA_MAPPING_SPEC.md) |
| `AM-064` | P3 | Accurate | AudioMator | Direct Fix | [RENAME_AND_RENUMBERING.md](../../Architecture/RENAME_AND_RENUMBERING.md) line 162 |
| `AM-065` | P2 | Accurate | Both (`TagLibAudioMetadata` + AudioMator) | Hybrid: Wrapper Workaround + Needs Spec | No dual-write is intentional; **workaroundable without TagLib 2.3.1 change** via `fieldListMap()` + provenance, or align docs to `IPRT` |
| `AM-066` | P3 | Accurate | AudioMator | Direct Fix | [METADATA_EXCHANGE.md](../../Architecture/METADATA_EXCHANGE.md) line 135 |
| `AM-067` | P3 | Accurate | AudioMator | Direct Fix | `MetadataEditorRawValueArrayTests.swift:422-460, 522-524` |
| `AM-068` | P3 | Accurate | AudioMator | Direct Fix | `MetadataFilenameConverterPlanTests.swift:46-85, 414-420` |
| `AM-069` | P3 | Accurate | AudioMator | Direct Fix | `MusicBrainzRequestScheduling.swift:140-174` (keep multi-waiter coalescing; cancel on 0 waiters) |
| `AM-070` | P2 | Accurate at app boundary | `TagLibAudioMetadata` wrapper | TagLibAudioMetadata-side (**Workaroundable**) | **No TagLib 2.3.1 change needed:** allow `duration == 0` in package bridge so `AudioFile+TagLibLoading.swift:171-179` AVFoundation fallback runs |
| `AM-071` | P2 | Accurate at app boundary | Upstream TagLib 2.3.1 | **Closed (Won't Fix on TagLib 2.3.1)** | Write guard is intentional safety (keep it); zero stability risk. *Optional wrapper/app workaround:* per-file read-only indicator. |
| `AM-072` | P3 | Accurate | AudioMator | Direct Fix | `TagLibDateMappingIntegrationTests.swift:283-348` |
| `AM-073` | P3 | Accurate | AudioMator | Direct Fix | `SaveIssueLogStore.swift:127-175`, `SettingsView.swift:637-646` |
| `AM-074` | P3 | Accurate | AudioMator | Direct Fix | `OnlineMetadataRoutingTests.swift`, `iTunesStorefrontScopingTests.swift`, `ProviderSearchRestartTests.swift` |
| `AM-075` | P3 | Accurate | AudioMator | Direct Fix | `LRCLIBLyricsTestSupport.swift:407-426`, `LRCLIBLyricsSessionTests.swift:21-47` |
| `AM-076` | P3 | Accurate | AudioMator | Direct Fix | `LRCLIBLyricsTests.swift:605-658` |
| `AM-077` | P3 | Accurate | AudioMator | Direct Fix | `OnlineMetadataWorkbenchPerformanceTests.swift:39-66, 718-737` |
