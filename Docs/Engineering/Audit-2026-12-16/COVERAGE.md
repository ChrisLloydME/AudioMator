# AudioMator re-audit coverage and resumption

**Re-audit closed 17 December 2026 (Asia/Shanghai).** Opened 16 December. Release acceptance is withheld for the confirmed findings in the report.

- Audited branch `fix-and-rework-dec`, exact HEAD `2b9a65dc9dba5e6de67e6eb821a08a8e286fd397`. Original audited baseline `05c9f22a4ea938ef70a139500181b6ac262c52f2`. The checkout was clean before adding this directory.
- The tracked delta has 161 entries. [DELTA.tsv](DELTA.tsv) records file review status. [FINDINGS.md](FINDINGS.md) starts with all 77 original investigation prompts and records the fresh disposition of each.
- Blind review starts from the present implementation and independent controls. The old triage, commit subjects, revised tests and revised guidance are assertion material to read after developing independent evidence for their areas.
- App and dependency sources, prior audit artifacts, existing docs and tests are read-only for this task. All outputs live here or in ignored repository scratch. Run the stable Xcode project tests serially and leave the application out of interactive launch and UI automation.

## Checkpoint 1

- Verified clean baseline, branch, HEAD, public project and local build-tool availability. Current native execution host is macOS 27.3 build 26C62 on arm64, Xcode 27.3 build 27C47. No finding has been adjudicated.
- Next pin the exact lockfile and dependency Git revisions, start the local acceptance gate, then trace the data-integrity paths and prepare controls from disposable inputs.

## Checkpoint 2

- Exact published lock and clean resolved checkouts agree for TagLibAudioMetadata 0.8.6 (`3bda42a922d01c9493b4a870cc88f8168d7e5a9f`) and Sparkle 2.10.1 (`ab7d71291238df6e0492143b120c9b696a35f603`). TagLib 2.3.1-r3 is still the binary dependency. `DEPENDENCY_DELTA.tsv` records 57 changed package paths for review against the old exact package commit. Dependency review uses the normal, already-resolved build checkout.
- Full `scripts/validate-release.sh` started under stable Xcode from the published lock, shell session 26343, with evidence in `.deriveddata-codex/Validation/20261216-212938-40379`. Doc links and the 53-commit message-range check passed. Remaining gate phases are pending.
- Read current MP4 audio-content reader completely and traced initial app continuity capture and Save admission, including package transaction descriptor changes and raw draft key normalizing. New AM-078 records the shared-capture save barrier. Next complete the other identity readers, preservation controls, and reusable independent probe setup.

## Checkpoint 3

- Read the cleanup script and its new policy test in full. Ran the dry-run and deletion controls in a disposable copy and independently verified AM-060 is partial. Its archive coverage omits nested archives under whole-root deletion.
- Read the project pin, lock, entitlement file and the dependency disclosure change. Store-level bookmark behavior and signed Release entitlements still need verification. Policy and core gate phases passed. App-hosted tests in progress.
- Copied the prior CLI harness into ignored scratch, retargeted its build recipe to current objects, and started compilation. Validate each interpreted output against the current APIs and native controls.

## Checkpoint 4

- The first fresh CLI batch linked current objects and ran 41 headless controls with external before/after FFmpeg oracles. Updated first dispositions as they became available. AM-028 protected disk in both spellings. AM-063 and AM-032 still reproduce. More native and counterexample controls required for AM-029, AM-030, AM-034, AM-062, AM-070, and the still-pending file-system, format and lifecycle cases. AM-053's old manual handoff simulation loses the chosen track, but the current view path must be traced before using it as evidence.
- Read the current production bookmark persistence helper and typed-store deltas. Apple documents stale recreation before scope entry. AM-079 tracks the apparent missing replacement lifecycle. Next verify actual entitlement and selection management, and probe with a staged unresolved record.
- Read current MPEG, Ogg and MP4 continuity implementations and nearly all the native FLAC parser. Need FLAC residual and remaining common audio content reader lines, C++ extraction and transaction, current native file mutation probes and expanded identity equality/inequality cases.

## Checkpoint 5

- Full release gate exited zero, including 1,198 exact app tests and universal Release artifact validation. The test count guide is stale (AM-080) and the release compilation emitted a new strict-concurrency warning (AM-081). Started Debug build-for-testing session 98597 for fresh standalone probes and packaging session 13137 with a random disposable seed in ignored scratch.
- Native input generator now builds independent valid AIFF, chained Ogg, MPEG, TTA with APEv2, FLAC with unknown or matched STREAMINFO counts, RIFF INFO controls and representative MP4 shapes. Its initial run intersected the clean Release deletion of Debug frameworks. Rerun after the Debug objects and scratch dependencies exist.
- Read the whole common identity reader and native-FLAC residual logic. Completed the iTunes URL core diff review. Found the album-slug ambiguity (AM-082). Current iTunes detail calls `makeSingleTrackStore`, so the earlier AM-053 reproducer needs to exercise that factory to settle the current path.

## Checkpoint 6

- Disposable Sparkle packaging, extraction, local signature and entitlement checks completed. The tested signature is ad-hoc and no production credential or live update service was used. Native XCTest, core and Python acceptance are complete.
- Extended headless CLI reproduced AM-078, AM-079 and AM-082. Recorded the bookmark entitlement and retained migration gap, independent native MusicBrainz recording IDs, confirmed vinyl preflight and MP4 Title loss, amended previous dispositions and recorded per-control evidence. Fresh native inputs also reproduce AIFF and WAV native field disagreement, chained Ogg duration, and writable zero-count FLAC with no duration on this system.
- Read the full package Swift transaction implementation and the C++ transaction delta. Both pin the parent and stage descriptor-relative. Next finish the older exact upstream source, exercise the narrow pre/post final-check seam, verify current same-entry audio rebase, and challenge package staging preservation on more layouts.
- A sandboxed CLI bulk load timed out. Fresh isolated outside-sandbox scale controls completed and confirmed healthy Quick Import partial publication. The initial pictured files were non-front controls. Run the positive cover lane to finish AM-023 and trace the non-front artwork removal gate for AM-042. Do not treat either condition as verified by zero retained bytes alone.
- Current changed-file ledger is deliberately conservative. Finish the remaining app areas, package source and tests, all changed app tests and documents, and every still-pending AM entry. Original triage remains unopened. The report remains incomplete.

## Checkpoint 7

- Rebase and transaction seam controls completed. The native metadata and audio oracles distinguish corrected common-layout rebases, safe draft retention on replacement/overlap/audio changes, and the residual final-check window. AM-001, AM-004 and AM-042 updated. The exact public TagLib source is available in ignored scratch under `upstream/`, with the archive digest in the verification record. Targeted upstream AIFF, FLAC, chained Ogg and TrueAudio code has been read.
- Read the full package source deltas for the shared audio readers, transaction descriptor/copy logic, model numbering accessor, C++ MP4 exact freeform preference and semantic atom removal readback. Finish extra context for C++ FLAC credibility and review all package tests and docs in the delta. Nearby package-only source boundaries remain available in the resolved checkout.
- Read source paths for iTunes budgets, provider route and duplicate URL helpers, LRCLIB batch counts, native tag dump generation, raw-editor cancellation/indexed apply, rename result warnings and iTunes manual review. Several entries now have source dispositions with an explicit behavioral challenge outstanding.
- Next run positive cover memory and add short current-behavior controls for iTunes request budget, ambiguous lyrics Auto Apply, stale dump, rename durability and provider recording/version edge cases. Remaining AM entries still explicitly pending in Findings. Complete changed-file reviews, test-oracle review and reporting before interpreting product readiness as an acceptance result.

## Checkpoint 8

- Every original finding now has current evidence or a source disposition with an explicit verification task. AM-015 was reproduced through actual Auto Apply with result order reversed, AM-017's budget bypass with injected request limits and deadline, AM-023 with 24 and 160 genuine Front Cover files, AM-031/056 through actual default recording Apply, and AM-039 via a noncooperative stale loader. Independent on-disk oracles accompany provider writes.
- Read all changed hunks in the exchange domain, raw editor, Quick Import path and lease bookkeeping, converter orchestration and both virtualized list files. AM-084 reproduced a silent retained-destination structure and deleted source through real Cut. AM-085 tracks per-mode loader outcome loss. AM-086 tracks the detached read residence behind the new deadline.
- App test-oracle progress includes raw arrays, date projections, converter gates, LRCLIB expected waits and audio hashes, provider entry gates and cold-plan benchmark boundaries. The test suite accepted everything on this host, including gates with the noted residual weaknesses. Complete the remaining file-level work in both inventories and strengthen controls where coverage marks partial.

## Checkpoint 9

- Confirmed AM-085 with real converter mode switching, AM-086 with 36 deliberately cancellation-ignoring loader operations, and AM-087 with a held old iTunes lookup and actual session reset. Logs and controls are recorded. Native audio/control completion and full build gate are durable. Current remaining work centers on changed-file and test review, evidence cross-checks on source-only decisions, and final assessment.

## Checkpoint 10

- Finished the production app delta hunk review for artwork transfer, metadata dump, MusicBrainz workbench, directory reconciliation and iTunes client. The delta ledger tracks hunk review separately from whole-current-file review. Read the new audio decoding evidence for AM-088 and confirmed AM-089 with the actual import and presentation state across two publications. Next finish changed tests, docs, remaining package ledger entries and source/current-file context as applicable.

## Checkpoint 11

- Checked changed app tests for Inspector save and summary fields, native numbering, raw draft cancellation/complexity, rename journal and index, DirectoryMonitor latest intent and blocked I/O, bookmark error paths, progressive import and provider gates. Neither the progressive Quick Import order test nor the timeout test measures the failing user-facing boundary in AM-089 and AM-086. The first only checks the model and the second gives one stalled load with no direct count of abandoned calls. The newer rename durability test uses real filesystem operations and injects only the unsupported sync response.
- Checked current version/reload, exchange, mapping and pipeline text against edited paths. The broad exchange exact-array claim does not hold for singleton Cut (AM-084). Mapping now documents deliberate Inspector Title alias cleanup, including distinct stored values (AM-063).
- Began native monitor descriptor pressure control for AM-090. Reviewed result-to-status and follow-up publication. The live app schedules an automatic retry only when `needsFollowUpScan` is true.

## Checkpoint 12

- Both delta inventories now have a review state per path. `reviewed delta` means the changed behavior and immediate unchanged context were inspected, with deeper tracing and independent controls where the risk warranted. `reviewed` identifies whole-file or whole-implementation inspection. Historical records were reviewed as assertion or harness material. The re-audit follows unchanged surrounding code where it controls affected behavior. The ledger does not claim a fresh token-for-token reread of every unchanged line in all 533 tracked files.
- Opened the old TRIAGE only after the independent original dispositions and native acceptance controls were written. Its completed labels overstate closure for AM-001, AM-017, AM-024, AM-034, AM-060, AM-061 and the broader runtime interpretation of AM-070. AM-020 fixes model publication but does not close the new worker and displayed-order defects. The report records those distinctions.
- Confirmed AM-090 with native process-local descriptor exhaustion. Verified AM-022, AM-049, AM-050 and AM-054 through standalone current app workflows. Confirmed AM-088 through the actual versioned Inspector Save. Package docs explicitly leave current package Release, sanitizer and platform campaigns open. Its present missing-or-corrupt audio claim conflicts with the truncated native FLAC control.
- Remaining final review includes expanded native identity controls for ALAC, Opus and ID3-prefixed FLAC, proof of the package and app fixture provenance where claimed, and exact final link and workspace checks.

## Checkpoint 13 · Resumed 17 December

- Branch, HEAD and tracked file state still match the audited checkout. Only the new re-audit directory is untracked. Expanded continuity probes and fixture provenance completed before interruption, as did the independent 4,096/4,097 rename-preview capacity check. Their evidence is in Verification. The report is drafted. Recheck path counts, all finding IDs, report claims, test oracles and documentation links before closing the record.

## Coverage at close

| Scope | Reviewed or executed | Evidence boundary |
| --- | --- | --- |
| Application checkout | Matched all 161 baseline delta entries with the current Git name-status inventory. Each path has a recorded review disposition. Followed unchanged selection, edit authority, format projection, refresh, mutation, recovery and packaging code across affected boundaries. | The earlier audit inventory covers the unchanged baseline. The current ledger records the extent of renewed review. It does not claim a new line-by-line reading or runtime execution of all 533 tracked files. |
| Findings | Re-adjudicated AM-001 through AM-077 and recorded AM-078 through AM-090. Challenged high-risk results using matched native data or deterministic controls. | Source-only determinations, retained behavior and runtime limits are explicitly marked per item in Findings. |
| Package and TagLib | Matched all 57 package delta paths. Verified the normal exact checkout and unchanged engine pin. Traced bridge, continuity readers, transaction, native mappings and targeted upstream paths. Ran current-object application and package probes with independent FFmpeg and native-file oracles. | Untouched upstream code outside the AudioMator interactions and the independent package-only Release, sanitizer, consumer, corpus and platform campaigns were outside the executed lane. The package Debug and calibration record was checked for source provenance and retained as reported evidence. |
| Test and release | Full repository release gate, exact native and SwiftPM identities, Python tests, documentation and commit checks, universal artifact, disposable signed Sparkle ZIP and feed. | arm64 macOS 27.3 runtime. macOS 15 and 26, Intel runtime, mounted UI and accessibility use, clean installed updater behavior, actual signed bookmark migration and production signing/notarization remain unverified. |
| Files, network and providers | Local files, native filesystem pressure, a sync fault seam, synthetic provider transport, competing real tag writes, encoded audio hashes and external decoding. | Real network/removable/iCloud filesystem behavior, physical power loss, live provider storefront behavior and returned-artwork rights remain open. The tested file and tag dimensions are representative rather than exhaustive. |

- Final checks verified findings 1 through 90 each occur once and that both ledgers have zero queued or partial path dispositions. The documentation checker passed for 61 tracked documents and its same per-file check passed for all four new audit documents. The commit-message checker accepted all 53 subjects in `origin/main..HEAD`.
- Final `git diff HEAD --exit-code` and `git diff --check HEAD` succeeded. Both resolved dependency checkouts were clean. Only the six December 16 audit artifacts are new. Dec 13 records are already committed and remained unchanged in this re-audit.
- No further probe is required to establish the negative release verdict. Follow-up criteria for the open findings and owner environments are recorded in the report and findings.
