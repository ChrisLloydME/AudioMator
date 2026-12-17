# AudioMator Audit Triage and Disposition (AM-001 through AM-077)

Updated 2026-12-16 (Asia/Shanghai). The audited code baseline is `05c9f22a4ea938ef70a139500181b6ac262c52f2`; `8fda90c1` recorded the audit. See [Findings](FINDINGS.md), [Report](REPORT.md), [Verification](VERIFICATION.md), and [Coverage](COVERAGE.md) for the original evidence.

| Disposition | Count |
| --- | ---: |
| Completed before the 0.8.6 adoption round | 55 |
| Completed in the 0.8.6 adoption round | 6 |
| Open with documentation aligned | 3 |
| Open or deferred | 6 |
| Ad-hoc signing retained | 1 |
| Closed during audit or initial triage | 6 |
| **Total** | **77** |

The final adoption round uses the published TagLibAudioMetadata 0.8.6 lock at `3bda42a922d01c9493b4a870cc88f8168d7e5a9f` and retains TagLib 2.3.1 revision 3. The commit column records implementation, documentation, or closing evidence as applicable. An em dash marks an item with no landing commit in this audit. This ledger records dispositions and commit history. The repository's [test guide](../../Development/TESTING.md) defines verification commands and coverage limits.

| Finding | Status | Commit | Disposition |
| --- | --- | --- | --- |
| `AM-001` | Completed | `d4133c61` | Published 0.8.6 pins the parent directory for descriptor-relative commit. The final POSIX check-to-rename window remains documented. |
| `AM-002` | Completed | `dd7f1fa7` | Require app-scoped bookmarks in production. Staged on-device migration remains a release acceptance item. |
| `AM-003` | Closed | `8fda90c1` | ASF remains ineligible for automatic audio-continuity rebasing. |
| `AM-004` | Completed | `893992cd` | Verify MP3, M4A and Ogg Vorbis merge and reject changed encoded audio. Document layout eligibility. |
| `AM-005` | Completed | `21c5e539` | Lex CSV syntax by Unicode scalar. |
| `AM-006` | Completed | `17228421` | Resolve blocked rename dependencies in linear time. |
| `AM-007` | Completed | `261aa082` | Reuse the snapshot numbering inventory and defer audio continuity capture to edit review. |
| `AM-008` | Ad-hoc signing retained | — | The maintainer has not joined the Apple Developer Program. Retain the existing ad-hoc release configuration. |
| `AM-009` | Closed | `2b94fceb` | TagLib 2.3.1 AIFF access remains ID3-only. |
| `AM-010` | Closed | `2b94fceb` | TagLib 2.3.1 chained Ogg Vorbis retains first-stream limitations. |
| `AM-011` | Completed | `ba82dfa4`, `b4763920`, `195a2842`, `703c2cf2` | Preserve numbering text intent, handle malformed clears and totals, and reject false no-op success. |
| `AM-012` | Completed | `993e239e` | Use a single main scene and remove the new-window command. |
| `AM-013` | Completed | `e725fb72` | Align rename preview occupancy with execution. |
| `AM-014` | Completed | `b61a095f` | Retain prior rows only under failed watched-folder subtrees. |
| `AM-015` | Open | — | Defer LRCLIB automatic matching behavior. |
| `AM-016` | Completed | `ec6eb873` | Order directory-monitor reconciliation by intent generation. |
| `AM-017` | Completed | `4608de57` | Bound iTunes search and cache album details while keeping partial results. |
| `AM-018` | Open | — | Representative iTunes storefront and language pair behavior still needs live verification. |
| `AM-019` | Open | — | The licensing decision for embedding artwork returned by the iTunes Search API remains pending. |
| `AM-020` | Completed | `24b09604` | Publish healthy Quick Import rows before slow rows finish and time out individual loads. |
| `AM-021` | Completed | `340cf856` | Evict stale Quick Import memberships at rename destinations. |
| `AM-022` | Completed | `e725fb72`, `56626115` | Show the unsupported directory barrier warning and retain the committed manifest pending acknowledgement. |
| `AM-023` | Completed | `86ab9c31` | Keep ordered artwork descriptors and digests. Load selected thumbnails on demand. |
| `AM-024` | Completed | `340cf856` | Maintain Quick Import lease metrics incrementally. |
| `AM-025` | Completed | `d559637d` | Cancel superseded editor reads and guard publication. |
| `AM-026` | Completed | `d559637d` | Linearize Metadata Editor Apply across presentation changes. |
| `AM-027` | Closed | `8fda90c1` | Audit sandbox artifact. Real slow-file scheduling is covered by AM-020. |
| `AM-028` | Completed | `04802c9e` | Normalize custom PropertyMap keys and preserve case-sensitive MP4 keys. |
| `AM-029` | Completed | `a3c5814d`, `ddd1d561` | Use recording IDs for MusicBrainz Track ID and update the save fixture. |
| `AM-030` | Open | — | Defer MusicBrainz vinyl track-label behavior. |
| `AM-031` | Completed | `01ef7dc6` | Carry recording-only provenance into MusicBrainz Apply. |
| `AM-032` | Open | — | Multiple MusicBrainz ISRCs still need an agreed scalar selection or multi-value contract. |
| `AM-033` | Completed | `78637a5d` | Index aligned import records before matching. |
| `AM-034` | Completed | `8d10d5de` | Preserve ordered arrays on Cut and block lossy moves to scalar fields. |
| `AM-035` | Closed | `8fda90c1` | Audit round trip preserved the padded literal removal marker. |
| `AM-036` | Completed | `8c0005cc` | Invalidate converter plans when the source document changes. |
| `AM-037` | Completed | `8c0005cc` | Preserve a literal U+FFFD in valid UTF-8. |
| `AM-038` | Completed | `98ebd17c` | Use Online Metadata and remove obsolete Find in routing. |
| `AM-039` | Completed | `78637a5d` | Cancel and guard superseded Tag Inspector reads. |
| `AM-040` | Completed | `3d2fefad` | Document the source-switch reset of manual sort order. |
| `AM-041` | Completed | `1b1dc435` | Move bounded Finder artwork reads off the main actor. |
| `AM-042` | Open | `69ec445b` | Document the Inspector front-cover scope and existing Clear Artwork behavior. The product finding stays open. |
| `AM-043` | Completed | `f288adf5` | Include all editable fields in Inspector pending-review summaries. |
| `AM-044` | Completed | `03dc491d` | Document the Track Renumber range preview and skipped-row summary. |
| `AM-045` | Completed | `e725fb72`, `d559637d` | Surface the rename journal entry cap during preview and apply. |
| `AM-046` | Completed | `a3c5814d` | Use the MusicBrainz recording ID in lookup queries. |
| `AM-047` | Completed | `ec6eb873` | Move directory monitor filesystem I/O outside the state lock. |
| `AM-048` | Completed | `e1405525` | Virtualize converter preview lists. |
| `AM-049` | Completed | `2ffd4b7a` | Preserve search failures and unmatched files in LRCLIB summaries. |
| `AM-050` | Completed | `711b3706` | Compare trimmed provider values exactly before writing. |
| `AM-051` | Completed | `02d450a2` | Classify iTunes song links and validate result type. |
| `AM-052` | Open | — | Retain the current single-disc total suppression pending product review. |
| `AM-053` | Completed | `3f49cda8` | Keep the selected song in truncated iTunes album results. |
| `AM-054` | Completed | `3f49cda8` | Allow manual iTunes album review when automatic matching finds no assignments. |
| `AM-055` | Completed | `02d450a2` | Unify iTunes URL parsing with production logic. |
| `AM-056` | Completed | `01ef7dc6` | Keep searching releases after a non-cancellation lookup failure. |
| `AM-057` | Completed | `9ccf3be4` | Align current documentation with build 3613. |
| `AM-058` | Completed | `9ccf3be4` | Document Sparkle opt-in background update behavior. |
| `AM-059` | Completed | `9ccf3be4` | Distinguish pre-commit verification from post-commit reload or durability warnings. |
| `AM-060` | Completed | `b57e0e9a` | Limit bundle pruning to disposable outputs. |
| `AM-061` | Completed | `01ee94b7` | Strengthen raw persistence and external-change assertions. |
| `AM-062` | Completed | `ab83020b` | Delete canonical MP4 Grouping with case-distinct and native siblings preserved byte-for-byte. |
| `AM-063` | Open | `69ec445b` | Document semantic MP4 legacy-alias retirement and the Metadata Editor’s exact-storage behavior. The product finding stays open. |
| `AM-064` | Completed | `672dcabf` | Align renumber alias retirement and verify legacy numbering behavior. |
| `AM-065` | Open | `69ec445b` | Document WAV IPRT readback, ID3 writes and retained INFO. Surface provenance remains open. |
| `AM-066` | Completed | `9ccf3be4` | Document supported total-only Metadata Exchange edits. |
| `AM-067` | Completed | `01ee94b7` | Test unsupported format preflight with verified write authority. |
| `AM-068` | Completed | `2890a4cd` | Bound converter test waits and prevent lost release signals. |
| `AM-069` | Completed | `818bcbf7` | Cancel a shared MusicBrainz request when its last subscriber leaves. |
| `AM-070` | Completed | `3c52978f` | Verify native and Ogg FLAC import, AVFoundation duration fallback, exact encoded frames and stale-version rejection. |
| `AM-071` | Closed | `2b94fceb` | Retain the safe rejection of TrueAudio writes with non-encoder APEv2 metadata. |
| `AM-072` | Completed | `2890a4cd` | Require exact MP4 Date atom identity in integration assertions. |
| `AM-073` | Completed | `2576a002` | Persist save issue log clearing before publishing an empty list. |
| `AM-074` | Completed | `f4b20122` | Bound provider test waits and guarantee gate cleanup. |
| `AM-075` | Completed | `89a091aa` | Fail LRCLIB test helpers on drain timeouts. |
| `AM-076` | Completed | `89a091aa` | Assert LRCLIB audio preservation and exact tag deltas. |
| `AM-077` | Completed | `cd29f49c` | Measure uncached online workbench plan generation. |

## December 17 re-audit follow-up

The [December 16 re-audit](../Audit-2026-12-16/REPORT.md) reopened specific residual behavior and identified the additional items below. The rows above record the original remediation round. This follow-up uses the published TagLibAudioMetadata [0.8.7 tag](https://github.com/ChrisLloydME/TagLibAudioMetadata/releases/tag/0.8.7), revision `9742de24c62700ae92de69dbdba7eb06b4cea856`, with TagLib 2.3.1 revision 3. GitHub marks the release as a prerelease.

| Finding | Landing commit | Disposition |
| --- | --- | --- |
| `AM-001` | `625d8e25` | Align Settings with the final revision check and the remaining POSIX check-to-replacement window. |
| `AM-011` | `625d8e25` | Credit the app pipeline for the MP4 number-text normalization warning. |
| `AM-017` | `93067b3a` | Enforce one request budget and deadline across hints, discovery and enrichment. |
| `AM-024` | `86589dc9` | Mutate individual owner-key memberships in place and measure release scaling. |
| `AM-060` | `d08d4e82` | Preserve alternate derived-data roots containing an archive. |
| `AM-061` | `09cf7c17` | Assert the exact FLAC staged verification error for a blank array entry, with a successful nonblank control. |
| `AM-070` | `6bd1710f` | Verify one-second native and Ogg FLAC duration and encoded-audio preservation after Inspector save. |
| `AM-078` | `8369fbfe` | Await continuity for the drifting Inspector target only when the conflict policy allows rebasing. |
| `AM-079` | `44aff9e8` | Retire matching unresolved bookmarks on reauthorization and offer Forget for individual unresolved records. |
| `AM-080` | `625d8e25` | Use the release gate's source-derived test inventory in place of hand-maintained totals. |
| `AM-081` | `6167a81c` | Declare pure provider selection values and test helper isolation explicitly. |
| `AM-082` | `68d8afc5` | Determine Apple Music resource type from the route and preserve the explicit track-ID override. |
| `AM-083` | `09cf7c17` | Bound converter loader gate entry waits and release on test exit. |
| `AM-084` | `7b1f90c6`, `f8c0316e` | Compare exact ordered values, including literal singletons, and reject a transfer that would flatten or normalize a source array. |
| `AM-085` | `5e3e5951` | Preserve each Converter import mode's file-load error. |
| `AM-086` | `96193ce5` | Keep timed-out reads inside the active read budget until they exit and discard late outcomes. |
| `AM-087` | `93067b3a` | Reject client cache writes from retired iTunes sessions. |
| `AM-088` | `6bd1710f` | Reject imports and writes for zero-count native FLAC files with only a partial first frame. |
| `AM-089` | `a62197c8` | Keep progressive default presentation in model order until a completed manual reorder. |
| `AM-090` | `d64a7c2c` | Schedule a bounded watcher follow-up when an open fails while a descriptor is being retired. |
