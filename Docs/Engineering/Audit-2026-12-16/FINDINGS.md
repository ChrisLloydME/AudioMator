# AudioMator independent re-audit findings

Audit opened 16 December 2026 (Asia/Shanghai). HEAD `2b9a65dc9dba5e6de67e6eb821a08a8e286fd397`. Each December 13 item below has a current disposition tied to source inspection, independent behavior, or a stated verification boundary.

## Prior findings

### AM-001 · Package final revision check has an uncoordinated commit window

**Partially resolved, residual window reproduced · TagLibAudioMetadata transaction.** Both mutation routes pin the parent, open the source relative to it, validate staged and destination entries, and commit with `renameat`. The Swift checks at `Sources/TagLibAudioMetadata/Storage/MetadataFileTransaction.swift:334–344` are still a distinct check followed by unconditional replacement. In matched real-file controls using the built package's existing internal seam, a replacement just before the final check survived and the staged operation failed; an external replacement just after that check was overwritten by the staged clone with a successful result. The timing is controlled and production frequency is unmeasured. The process-local coordinator does not cover unrelated writers. The security document now describes that limit. `AudioMator/Features/Settings/Views/ConflictSettingsTab.swift:92` still promises that a file change while saving always stops the save. Align the Settings promise with the guard and use cooperative cross-process coordination where compatible. [Rebase and transaction controls](VERIFICATION.md#rebase-and-final-check-controls).

### AM-002 · Persisted watched-folder access depends on a bookmark fallback

**Configuration and fallback corrected. Signed on-device restoration remains unverified.** `Config/AudioMator.entitlements:6–12` adds app-scoped bookmarks. The extracted disposable Sparkle build contains this entitlement and App Sandbox. `AudioMator/Infrastructure/FileSystem/BookmarkCollectionPersistence.swift:23–29,239–258` requires scoped creation and resolution in ordinary builds. A named warning reaches startup for records that fail resolution. Actual cross-process grants, pre-existing bookmark migration and Sparkle relaunch need signed on-device acceptance. See AM-079 for the application-side unresolved-record lifecycle. [Apple App Sandbox documentation](https://developer.apple.com/documentation/Security/accessing-files-from-the-macos-app-sandbox).

### AM-003 · ASF group comparison is latent

**Latent app behavior, unavailable in the current ASF layout.** `AudioMator/Infrastructure/TagLib/MetadataConflictResolver.swift:351–374` still makes any ASF attribute or ASF picture change invalidate all ordinary field groups. The current package's content dispatcher at `Sources/TagLibAudioMetadata/MetadataAudioContentIdentity.swift:124–144` recognizes FLAC, RIFF/AIFF, Ogg, MPEG and supported MP4, leaving ASF without a token. On a changed version the current required-token guard runs before group comparison. No normal ASF workflow exercised the latent overbroad comparison. Future ASF tokens should be paired with field-specific comparison and an unrelated-attribute control.

### AM-004 · Conflict preferences cannot merge external tag changes for most supported formats

**Partially resolved · Package layout coverage and deliberate fail-closed app policy.** Fresh same-entry external Comment writes rebased with a real Inspector Title Save on MP3, native and ID3v2-prefixed FLAC, M4A AAC and ALAC, WAV, AIFF, Vorbis, Opus and MP2, preserving both edits. Raw AAC and Ogg FLAC required reload and kept the draft. On FLAC, M4A and MP3, an overlapping Title edit, a same-audio inode replacement and a same-inode waveform change were each rejected for their distinct conditions. Generated ALAC, Opus and ID3-prefixed FLAC also rejected same-inode waveform changes. More complex valid layouts, including chained Vorbis and dual-audio-track M4A, also produced no token. The current Settings copy discloses the supported layout requirement. The reviewed MP4 Metadata Editor still uses the strict storage-aware route for an identified MP4 editor snapshot, including raw changes composed into that route. This is an app policy even when the package can provide a continuity token (`AudioMator/Features/Main/ViewModels/AudioViewModel+RawMetadataWrite.swift:280–331`). Keep the token and revision guards and document concrete format limitations at the point of editing. [Rebase and transaction controls](VERIFICATION.md#rebase-and-final-check-controls).

### AM-005 · CSV syntax is parsed as grapheme clusters rather than scalar delimiters

**Verified resolved for the reported CSV syntax defect.** `AudioMator/Domain/MetadataExchange/MetadataExchangeCSV.swift:240–375,482–509` lexes and escapes delimiter syntax at Unicode scalar boundaries. The linked app serializer and parser round-tripped the standalone combining acute after a delimiter, comma with variation selector, combining acute at a generated quoted field, and the ordinary control. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-006 · Rename preview repeatedly rescans a blocked dependency chain

**Verified resolved for the reported blocked chain.** `AudioMator/Domain/Rename/FileRenamePlanCore.swift:85–147` indexes destinations and propagates each terminal block through a queue. The current planner blocked every expected row in 250 through 4,000 row chains, with elapsed times 1.1, 1.4, 3.0, 5.5 and 11.6 ms. Alternate occupied-entry classification and actual moves are separate checks. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-007 · A file load performs multiple full TagLib projections and may read all encoded audio

**Improved browse path, identity and edit costs remain.** `AudioMator/Infrastructure/TagLib/AudioFile+TagLibLoading.swift:101–115` uses one snapshot, including same-result numbering inventory. Quick Import and normal browse request no continuity. In independent generated 30- and 120-second controls the app browse returned the same revision with no token in roughly 1–2 ms after cold start, while a token-bearing Debug snapshot cost roughly 0.45/1.78 s for FLAC and 0.023/0.096 s for WAV. Full metadata load, selection, and postcommit readback still request identity in places. AM-078 confirms a scheduling impact even on unchanged revisions. Need quantify optimized build cost and test new identity parsing tradeoffs on representative long media. [Scale controls](VERIFICATION.md#scale-and-file-access-controls).

### AM-008 · Current public packaging is ad-hoc signed and unnotarized

**Intentionally retained distribution limitation, independently verified.** The release workflow uses `scripts/package-sparkle-update.py:129–151` to sign the app and embedded components ad-hoc with hardened runtime and a library-validation exception for ad-hoc bundling. The independently extracted current-build ZIP passed strict verification and reported an ad-hoc signature with no Team ID. Current release guidance identifies Developer ID signing and notarization as separate. Sparkle signatures verified with a disposable key. Clean installation from a quarantined download and production Developer ID or notarization remain unverified. [Packaging control](VERIFICATION.md#disposable-sparkle-package).

### AM-009 · Native AIFF title is invisible and can disagree with the successful edit

**Intentionally retained upstream limitation, reproduced.** Independently generated AIFF and AIFC carried only IFF NAME and displayed an empty app title. The Title write committed without warnings. Raw chunks held the old NAME and new ID3 TIT2, with matching independent encoded and PCM hashes. `Docs/Reference/DEPENDENCY_LIMITATIONS.md:17` accurately describes the ID3-only edit boundary. Exact upstream `taglib/riff/aiff/aifffile.cpp:88–141,149–169` exposes and saves ID3, with no NAME projection in that reader. [TagLib 2.3.1 AIFF source](https://github.com/taglib/taglib/blob/v2.3.1/taglib/riff/aiff/aifffile.cpp).

### AM-010 · Chained Vorbis duration is wrong and metadata edits cover the first link

**Intentionally retained upstream limitation, reproduced.** Two independently encoded 1- and 3-second Vorbis links yielded an app duration of 3 seconds. A successful Title edit changed the first link, with the distinct second-link title and its audio retained. Exact TagLib `taglib/ogg/vorbis/vorbisproperties.cpp:151–168` subtracts the first physical page granule from the last. `taglib/ogg/vorbis/vorbisfile.cpp` reads and edits the original stream's comment packet. Current limitation documentation covers this behavior. Both encoded and decoded aggregate hashes stayed unchanged. [TagLib 2.3.1 Vorbis properties](https://github.com/taglib/taglib/blob/v2.3.1/taglib/ogg/vorbis/vorbisproperties.cpp).

### AM-011 · Inspector reports a successful save for discarded number spelling edits

**Verified resolved for spelling on text-capable MP3.** A seeded 7/12 draft became dirty after typing 07, projected one Track field and saved 07/12 through the actual Inspector. An independent ID3 frame parser read TRCK 07/12. `AudioMator/Domain/MetadataEditing/AudioMetadataPipeline.swift:109–145` treats spelling intent separately from numeric component changes and the Inspector rejects a dirty encoder no-op. Verify paired MP4 normalization separately. [Extended probes](VERIFICATION.md#extended-current-probes).

The source of the MP4 normalization warning is the app pipeline (`AudioMator/Infrastructure/TagLib/TagLibAudioMetadataPipeline.swift:363–411`). `Docs/Architecture/METADATA_PIPELINE.md:121` accurately describes it and line 313 still incorrectly says the app no longer renders a warning itself.

### AM-012 · Application menu events may run in every open main window

**Source fix verified, native scene behavior untested.** `AudioMator/App/AudioMatorApp.swift:79–104` replaces the main WindowGroup with one identified SwiftUI Window and removes the New Item command group. The app-wide listeners in `AudioMator/Features/Main/Views/ContentView.swift:109–138` still receive broadcasts, but ordinary main scene creation now has one owner. Confirm macOS 15, 26 and 27 reopen/restoration with the regular window manager, which this audit cannot launch interactively.

### AM-013 · Rename preview misclassifies a pre-existing destination symlink

**Verified resolved for occupied destination symlinks.** Preview against both a link pointing to the source and a dangling link returned existing-file and zero operations. The filesystem occupancy check found both links. `AudioMator/Domain/Rename/FileRenameTemplate.swift` now uses entry identity. [Extended probes](VERIFICATION.md#extended-current-probes).

### AM-014 · An inaccessible subtree stops refresh for the entire watched root

**Verified for healthy sibling publication.** A genuine mode-000 subtree produced one Foundation enumeration error and one app scan failure. The app still loaded the readable sibling. `AudioMator/Features/Main/ViewModels/AudioViewModel.swift:1784–1799,1864–1880` distinguishes root failure from a failed subtree and retains previous rows only inside failed subtrees. Test refresh of a previously populated root and check the degraded message against partial scans. [Extended probes](VERIFICATION.md#extended-current-probes).

### AM-015 · LRCLIB Auto Apply can overwrite lyrics with an ambiguous recording match

**Still reproducing, confirmed P2 · AudioMator lyrics selection.** The real Auto Apply flow started from a one-second native FLAC with existing lyrics, exact local title/artist and known studio album, with zero observed duration. The local provider fixture returned two synced matches with nonmatching Live Album or Radio Edit and no duration. Both scored 90 and passed the high-confidence gate. Reversing only provider order changed which version replaced the existing lyrics. Independent ffprobe read both different saved lyrics. `AudioMator/Features/LRCLIBLyricsBrowser/ViewModels/LRCLIBLyricsBrowserStore.swift:471–488` takes the first qualifying result. Require disambiguating evidence or skip automatic overwrite when plausible versions are tied. [Provider controls](VERIFICATION.md#offline-provider-and-cover-controls).

### AM-016 · Superseded reconciliation can change active directory watches after the newer scan

**Verified resolved for delayed old reconciliation.** Intent 2 committed a genuine native directory descriptor. A cancelled parent released intent 1 afterwards. The controller reported it superseded and preserved the new bindings. Current app ordering and checked publication are at `AudioMator/Features/Main/ViewModels/AudioViewModel.swift:1753–1758,2347–2371` and controller admission and commit guards are at `AudioMator/Infrastructure/FileSystem/DirectoryMonitor.swift:718–743,816–840`. [Extended probes](VERIFICATION.md#extended-current-probes).

### AM-017 · One iTunes file search can overrun its request and time budgets

**Partially resolved, confirmed budget bypass · AudioMator iTunes orchestration.** The app adds 12 requests, 6 eager enrichments and a 20-second soft budget in `AudioMator/Infrastructure/iTunes/iTunesClient.swift:708–722,826–933`. Stored-ID and UPC hints can consume the full per-request timeout, and the first album query at lines 996–1001 is then unconditional. Independent URLProtocol injected a cap of one and a failed stored-ID lookup: the real client issued both the lookup and a search. With an 80 ms soft deadline and a 350 ms delayed hint, the primary search started anyway and the call finished around 375 ms. Eager and secondary guards alone do not enforce the total deadline. Make every request spend a shared budget with the remaining timeout, and explicitly model any discovery phase that is allowed a separate budget. [Provider controls](VERIFICATION.md#offline-provider-and-cover-controls).

### AM-018 · iTunes language choices extend past the documented API

**Retained provider-verification gap.** Apple's current public Search API guide documents `lang` with en_us and ja_jp. The app still exposes additional storefront languages and sends `lang` or `l` (`AudioMator/Infrastructure/iTunes/iTunesClient.swift:96–144`). Product guidance describes the catalog choice and possible field-level differences. Mocked URL routing cannot verify actual localization support. Document the proven subset or verify each offered behavior against the relevant provider contract. [Apple Search API parameter table](https://performance-partners.apple.com/search-api).

### AM-019 · Rights for embedding Apple-returned artwork need confirmation

**Retained product acceptance gap.** The application's iTunes artwork integration still downloads an image selected by the user and permits embedding it in a local audio file. Apple’s archived Search API terms describe album artwork supplied there as promotional content under placement and store-link conditions. No permission for the app's embedding workflow was established by this audit. Verify the applicable grant with the service owner before broad release. This finding concerns an unverified release dependency. It does not establish a legal conclusion. [Apple iTunes Search API overview](https://developer.apple.com/library/archive/documentation/AudioVideo/Conceptual/iTuneSearchAPI/index.html).

### AM-020 · One slow file can block the entire progressive Quick Import publication

**Verified resolved at the production loader publication boundary.** Outside the tool sandbox, held the first FLAC read while all 63 other real reads completed. The current loader had already published 48 healthy rows by the held checkpoint, and all 64 after release. `AudioMator/Features/Main/ViewModels/AudioViewModel+QuickImport.swift:308–326,981–1080` sends completion batches progressively and sorts within each batch. Check membership ordering under interleaved batches separately. [Scale controls](VERIFICATION.md#scale-and-file-access-controls).

### AM-021 · Rename can leave two Quick Import rows for the same destination

**Verified resolved for the stale destination membership.** Imported two disposable FLACs, removed one externally, renamed the source to the retired path through the app, and examined both the visible array and index. The action moved one file, left one row for the destination and reported no index inconsistency. [Extended probes](VERIFICATION.md#extended-current-probes).

### AM-022 · Rename success hides an unsupported directory durability barrier

**Verified resolved for the unsupported sync outcome.** `AudioMator/Infrastructure/FileSystem/RenameTransactionService.swift:175–205,221–245` retains the committed manifest and `AudioMator/Features/Main/ViewModels/AudioViewModel+FileRename.swift:190–208` presents a warning. The standalone current app objects renamed an independently generated MP3 using native filesystem operations with only the sync result substituted. The committed record remained after reconstructing the view model, offered acknowledgement without rollback, and did not block the new path. Acknowledgement removed the record and left the file. A physical volume returning this error was outside the run. [Final workflow controls](VERIFICATION.md#final-workflow-controls).

### AM-023 · Whole-library loading retains full embedded artwork for every file

**Verified resolved for front-artwork payload retention.** Reviewed `AudioMator/Domain/MetadataEditing/MetadataConflictBaseline.swift:48–75` and `AudioMator/Infrastructure/TagLib/AudioFile+TagLibLoading.swift:265`: loaded models retain SHA-256 summaries and length, and release structured image data. In two fresh Quick Import runs every row had a real 1,436,906-byte front image. At 24 and 160 files, the conflict baselines retained zero structured image bytes and peak RSS was 104.7/106.1 MB, consistent with brief extraction overhead plus small summaries. Plain peak RSS was 41.6/45.2 MB in the prior same-build lane. Selected preview reads on demand. This result tests retained payload growth, as distinct from peak allocations during concurrent parsing, and the non-front removal issue remains AM-042. [Cover controls](VERIFICATION.md#offline-provider-and-cover-controls).

### AM-024 · Quick Import lease instrumentation adds quadratic main-thread work

**Partially resolved, release cost confirmed · AudioMator.** The owner index and live counter make acquisition approximately linear. `AudioMator/Core/FileSystem/QuickImportScopeLeases.swift:389–409,499–511` individually extracts and mutates the owning Set while its original is retained by the dictionary, potentially copying the remaining keys. Independently isolated 1,000/2,000/4,000/8,000 individual releases took 5.1/16.8/69.6/215.9 ms, versus acquisitions 1.9/4.1/6.7/16.6 ms. The normal main-actor publication loop releases a `.job(requestID)` key for each processed item at `AudioMator/Features/Main/ViewModels/AudioViewModel+QuickImport.swift:482,504,550,592,595`; one job can own the large remaining set. Review current ordered membership and job capacity separately. Mutate the indexed Set in place or release a batch at once. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-025 · Superseded metadata documents can continue reading in the background

**Source fix verified.** `AudioMator/Features/MetadataEditor/Views/MetadataEditorWindow.swift:276–324,369–375,1118–1147` owns and cancels the load worker on new presentation or close, checks cancellation between entries and before a current snapshot is published, and protects session generation. A synchronous package call already in flight may run until it returns. Confirm close and reopen during a held actual read, especially whether another presentation retries superseded work.

### AM-026 · Raw multi-file apply planning rescans all staged changes for each file

**Source fix verified for the reported filter.** `AudioMator/Features/MetadataEditor/Views/MetadataEditorSession.swift:110–143` builds a single dictionary grouped by target and uses the target key in `changes(for:)`. `AudioMator/Features/Main/ViewModels/AudioViewModel+RawMetadataWrite.swift:226–242` consumes that lookup. The old per-target full-array rescan is absent. The new 1,500-row test checks exact indexed entries, cleanup and a loose two-second bound. A single input size does not establish a complexity class. Other per-target snapshot and draft-copy costs require separate scale observations.

### AM-027 · Local FLAC batch stall traced to the audit execution environment

**Closed as product evidence.** The current bulk headless test timed out at the tool sandbox boundary on 64 FLACs. With the same CLI outside that boundary, every FLAC completed, and separate 24- and 160-input jobs also finished. No app product stall is established from the sandboxed result. [Scale controls](VERIFICATION.md#scale-and-file-access-controls).

### AM-028 · Raw Add Field bypasses conflict protection for a case variant of an existing custom key

**Verified resolved for the reported FLAC overwrite, P1 baseline.** The built Raw Editor staged both spelling variants in one canonical CUSTOMNOTE draft entry. With an external same-entry CUSTOMNOTE edit already applied, both writes were rejected as overlapping and reported the user draft was kept. An unchanged-revision control saved. Independent ffprobe read disk-edit for both conflicts and user-edit for the control. Encoded and decoded audio hashes stayed unchanged. `AudioMator/Infrastructure/TagLib/MetadataConflictResolver.swift:177–207,238–253` resolves canonical keys before calculating the delta. Add Field trace and additional controls remain in coverage. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-029 · Default MusicBrainz Apply writes a release-track UUID into the recording ID tag

**Verified resolved in the three tested containers.** `AudioMator/Features/MusicBrainzBrowser/ViewModels/MusicBrainzTaggingWorkbenchStore.swift:1020–1021` now supplies the recording UUID. Both default and ID-only saves with a third seeded ID independently wrote recording UUID 2222… while provider release-track UUID was 3333…. Native FLAC comments, MP4 `com.apple.iTunes` freeform `MusicBrainz Track Id` and MP3 ID3 UFID owner `http://musicbrainz.org` confirmed the right value. Correct-ID controls also stayed unchanged. [Extended probes](VERIFICATION.md#extended-current-probes).

### AM-030 · Default MusicBrainz Apply rejects all changes on files matched to ordinary vinyl track labels

**Still reproducing, confirmed · AudioMator provider projection.** The workbench supplied the A2 display label to the numeric field and included a different actionable recording ID. Actual Apply failed in FLAC, MP3 and M4A, left track 7 and the earlier ID untouched, and asked for a numeric value that originated at the provider. The ID-only control saved in all three and numeric CD default Apply passed. `AudioMator/Features/MusicBrainzBrowser/ViewModels/MusicBrainzTaggingWorkbenchStore.swift:989–1008` supplies the display label and `AudioMator/Domain/MetadataEditing/AudioMetadataPipeline.swift:81–86` rejects the edit. Use a validated provider numeric position when suitable, or mark the field unavailable before Apply so other selected edits can proceed. [Extended probes](VERIFICATION.md#extended-current-probes).

### AM-031 · Recording-only MusicBrainz Apply invents Disc Number 1

**Verified resolved for the recording-only fallback.** The production preparation was invoked with two throwing release lookups, then actual default Apply saved the fallback Title while preserving Track 4/10 and Disc 2/2. Independent ffprobe read Track 4, Track Total 10, Disc 2 and Disc Total 2. `AudioMator/Features/MusicBrainzBrowser/ViewModels/MusicBrainzTaggingWorkbenchStore.swift:1003–1009,1257–1271` excludes recording-only numbering from the workbench. A positive release-specific lane still mapped valid position fields. [Provider controls](VERIFICATION.md#offline-provider-and-cover-controls).

### AM-032 · Multiple MusicBrainz ISRCs are flattened into one comma-separated tag value

**Still reproducing, confirmed · AudioMator provider projection.** `AudioMator/Features/MusicBrainzBrowser/ViewModels/MusicBrainzTaggingWorkbenchStore.swift:283–284,1014–1015,1124–1128` joins two independent ISRCs as display text and supplies that same string to the edit. The actual versioned write produced one value “USAAA2400001, GBZZZ2400012” in FLAC, M4A and MP3, with no warning and unchanged encoded and decoded audio. Use structured values where the mapping supports them and expose a clear selection policy where the native field is single-valued. Inspect each native field to confirm format-specific representation and any documented policy. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-033 · Positional import repeatedly searches records already aligned by index

**Verified resolved for matching positional CSV rows.** `AudioMator/Domain/MetadataExchange/MetadataExchangePlanning.swift:825–860` now indexes matching rows by target. With 1,000 through 16,000 targets and matching rows, the linked planner kept row count and endpoint identity correct and took 0.050/0.099/0.172/0.333/0.649 seconds. Exact CSV content and import cancellation still have separate checks. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-034 · Cut Metadata Fields clears the source array and writes one flattened value

**Verified resolved for the prior repeatable FLAC Cut.** The actual Cut removed the original ARTIST values and stored both independently in ALBUMARTIST. Native FLAC comment bytes contained two separate entries, the preview identified two values, and both encoded and decoded audio hashes matched. The remaining scalar-destination loss confirmation is a distinct design lane. [Generated media controls](VERIFICATION.md#generated-media-and-native-byte-controls).

### AM-035 · A padded removal marker remained literal through the actual export path

**Retained literal marker behavior, reverified.** Actual text export escaped the displayed `<remove>` and actual CSV export quoted it; reimport classified both as literal. In native FLAC a whitespace-padded original remained padded and an unpadded original remained unpadded. A control distinguishing a manually entered bare unquoted removal token is separate from this export case. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-036 · A replacement import document leaves the preceding write plan executable

**Verified resolved for the stale source path.** In the real converter store a ready earlier CSV could no longer dispatch during pending replacement or after replacement failed with a nonexistent path. No earlier row was captured for writing. Confirm the revised tests actually inject the pending state and trace other data-source replacements. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-037 · Valid UTF-8 documents can be reinterpreted as Windows-1252

**Verified resolved for the valid UTF-8 counterexample.** Both exact exports containing a literal U+FFFD decoded as unchanged UTF-8, with and without BOM. The ordinary-data controls also round-tripped. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-038 · Documented Find in MusicBrainz command is absent from the native row menu

**Earlier documentation inconsistency retired with the command.** The diff removes the unused provider-specific native row callback in `AudioMator/Features/Main/Views/ContentPane.swift` and `MiddleListTable.swift`, the activation path, and tests that expected automatic MusicBrainz submissions. The current User Guide directs flows through Online Metadata followed by picking and searching a provider. The action is absent from native menu construction and its revised routing tests check for zero provider requests until explicit search. Mounted menu verification remains outside the permitted lane.

### AM-039 · A previous Tag Inspector read can replace a newly opened dump

**Verified resolved for delayed old dump publication.** The current published `MetadataDumpSession` was started with a deliberately noncooperative loader, dismissed, and reopened with a second load. Releasing the old loader after the new text published left the presentation active with only the new text. `AudioMator/Features/Main/Views/ContentView.swift:782–816` guards cancellation and request UUID. The actual disk load checks cancellation between files, with an already-running synchronous projection allowed to finish.

### AM-040 · Switching sidebar sources can discard the previous manually ordered list

**Still source-confirmed · AudioMator list-order state.** `AudioMator/Features/Main/Views/ContentPane.swift:475–491` still filters one global `SharedState.customOrder` to only the current visible file IDs, then appends newly visible IDs. Switching to a disjoint sidebar source discards the previous source's manual ordering. Returning can change later order-sensitive renumber or positional export plans. Preserve manual ordering per source or update order only for durable removal. The current User Guide accurately discloses the reset. On-device switch-and-return timing remains outside the permitted lane. See AM-089 for a separately reproduced ordering failure without a source switch.

### AM-041 · Finder artwork import reads an unbounded file on the main actor before validation

**Verified resolved for the oversized Finder file path.** Actual scoped Finder handoff rejected a 60,032,218-byte TIFF before passing any `Data` to the normalization hook and left the draft untouched. A valid JPEG delivered 1,436,906 bytes to normalization and staged an image. `AudioMator/Features/Main/ViewModels/ArtworkTransfer.swift:295–346` bounds the background file read and checks subsequent bytes. Remote I/O timing and file growth controls remain separate. [Scale controls](VERIFICATION.md#scale-and-file-access-controls).

### AM-042 · Inspector cannot clear an existing non-front picture when there is no front cover

**Still reproducing, confirmed P2 · AudioMator gated by package front-cover projection.** Used matched FLAC containers with similar artwork bytes, one Front Cover and one Other. The front image produced a display summary and a saved removal. The Other image existed in the structured snapshot; `clearArtwork` staged remove, but the app draft remained clean and Save left the exact picture intact. Package `Sources/CTagLibBridge/Internal/TLContainerExtractors.inc:689–702` projects only FrontCover in the basic view. `AudioMator/Domain/AudioFiles/SingleFileEditModel.swift:337–343,408–416,942–948` still uses display-artwork presence to decide removal eligibility. Use structured presence to govern safe removal and reserve front-only summaries for preview. [Rebase and transaction controls](VERIFICATION.md#rebase-and-final-check-controls).

### AM-043 · Pending Inspector review omits several supported dirty fields

**Source fix verified for the previously missing labels.** Pending review delegates to the edit model at `AudioMator/Features/Main/ViewModels/AudioViewModel.swift:931–970`. `AudioMator/Domain/AudioFiles/SingleFileEditModel.swift:346–410` enumerates shared text descriptors, number parts, advisory, container values and artwork against the captured source. The added test covers representative previously missing labels and does not enumerate every field despite its name. Post-save generation changes remain covered only by the broader Inspector tests and source trace.

### AM-044 · Renumber preview shows the sequence but omits the reviewed file assignments

**Still source-confirmed.** `AudioMator/Features/Main/Views/TrackRenumberSheet.swift:300–327,344–366` displays a number sequence/range and at most eight skipped files. It does not show each executable file with its assigned number, even though execution captures that exact plan at lines 608–634. This limits review when manual order or skipped rows change the visible association. Render file-to-number rows or retain the current guide’s accurately narrower range-and-summary description. Interactive presentation remains unverified.

### AM-045 · A rename preview can approve a batch the transaction always rejects for size

**Verified resolved at the rename-preview limit.** `AudioMator/Domain/Rename/FileRenameTemplate.swift:370–379` puts the 4,096-operation guard in the planning result and `:146–148` refuses execution when a validation message exists. With 4,097 uniquely named real disposable files and observed filesystem entries, the linked planner accepted exactly 4,096 operations. The 4,097-file preview reported its size, exposed zero executable operations and disallowed Apply. The journal service retains its own validation. No files were renamed in this limit check. [Final workflow controls](VERIFICATION.md#final-workflow-controls).

### AM-046 · MusicBrainz file search queries the release-track index with a recording ID

**Verified resolved for the recording-only search seed.** The actual client emitted an escaped `rid:` clause for the stored recording UUID and its local transport returned the matching recording. No live provider call was made. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-047 · Slow watched-volume I/O can block main-actor monitor operations

**Verified resolved for controller snapshot during blocked path I/O.** A native-backed injected identity read held its worker for 400 ms. The main-actor controller snapshot returned in about 1.75 µs before the release. `AudioMator/Infrastructure/FileSystem/DirectoryMonitor.swift:746–785` releases the controller lock before pathname reads and descriptor opens. Other main-actor filesystem work requires separate review. [Extended probes](VERIFICATION.md#extended-current-probes).

### AM-048 · Converter previews build all native rows eagerly on the main actor

**Source fix verified for text and import native previews.** `AudioMator/Features/MetadataFilenameTool/Views/MetadataExchangePreviewLists.swift:108–124,199–214,251` supplies row factories to the virtualized preview container rather than creating all row views on each refresh. The CSV preview remains capped at 24 rendered rows. Check remaining filename/transfer views, structural test oracle and actual native view row allocation on a large plan.

### AM-049 · LRCLIB bulk results omit search failures and unmatched files

**Verified resolved for outage and mixed bulk outcomes.** `AudioMator/Features/LRCLIBLyricsBrowser/ViewModels/LRCLIBLyricsBrowserStore.swift:417–534` captures failures and unmatched filenames. `AudioMator/Features/Main/ViewModels/AudioViewModel+LRCLIBLyricsWrite.swift:112–156` accounts for them in the queue denominator, log and warnings. The real writer reported failure for a single timed-out lookup. With one match, one timeout and one unmatched live fixture it reported one of three writes and explicitly listed the timeout and unmatched file. Only the matched file gained lyrics. [Final workflow controls](VERIFICATION.md#final-workflow-controls).

### AM-050 · Provider Apply suppresses case- and diacritic-only corrections

**Verified resolved for the accent-only case.** With actual transport decoding, `MusicBrainzTaggingWorkbenchStore.swift:1139–1156` and `iTunesTaggingWorkbenchStore.swift:549–566` generate an executable Artist update when “Beyonce” changes to “Beyoncé”. The current app applied both plans to separate versioned FLACs. Native raw tag inspection read the corrected name from both. The serial plan tests also cover case and whitespace corrections. [Final workflow controls](VERIFICATION.md#final-workflow-controls).

### AM-051 · iTunes song-only share links are classified as album lookups

**Verified resolved for the two Apple link shapes.** The actual client parsed an Apple Music `/song/` path and an album URL with `?i=` as track 1544494392, requested that ID with the URL's storefront and published a track result. The in-process response is derived from the requested ID, independently distinguishing the old album lookup. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-052 · Both tag workbenches treat a known single-disc total as missing

**Still source-confirmed · AudioMator provider projection.** iTunes `discCount > 1` and MusicBrainz `totalMediumCount > 1` still suppress a known single-disc total (`AudioMator/Features/iTunesBrowser/ViewModels/iTunesTaggingWorkbenchStore.swift:534`, `AudioMator/Features/MusicBrainzBrowser/ViewModels/MusicBrainzTaggingWorkbenchStore.swift:1201–1202`). Users cannot opt into writing a supported Total Discs value of 1 from these previews. An omitted total is legitimate on a recording-only candidate. Keep that case separate from verified one-disc release data.

### AM-053 · iTunes track Apply can lose the selected track when album detail omits it

**Verified resolved for the partial album response.** The current Track Detail calls `makeSingleTrackStore` at `AudioMator/Features/iTunesBrowser/Views/iTunesBrowserDetailViews.swift:119–124`. The factory appends the selected track when album detail omits it (`AudioMator/Features/iTunesBrowser/ViewModels/iTunesTaggingWorkbenchStore.swift:292–331`). With local client responses, both the omitted-track and complete-album cases kept the assignment, exposed six choices and produced one write entry. The earlier manual constructor omitted the current factory. [Extended probes](VERIFICATION.md#extended-current-probes).

### AM-054 · iTunes album review prevents manual assignment when automation finds zero matches

**Verified resolved at the workbench boundary.** `AudioMator/Features/iTunesBrowser/Views/iTunesBrowserDetailViews.swift:274–286` delegates enablement to the actual `canOpenAlbumReviewWorkbench`. With a real client-decoded album and a zero-match preview, this gate permitted opening, produced zero writes before manual assignment, and exposed the row for manual assignment. Selecting a track yielded one executable Artist write which the app committed to a disposable FLAC. No window was mounted. [Final workflow controls](VERIFICATION.md#final-workflow-controls).

### AM-055 · The iTunes fast tests exercise a parallel URL implementation

**Verified shared production request builder.** Current `iTunesClient` uses `iTunesProviderURLBuilder.searchQueryItems`, `lookupQueryItems` and the shared URL assembly in `AudioMator/Infrastructure/iTunes/iTunesClient.swift:1248–1301`. The fast suite calls the same underlying helpers through `iTunesProviderSearchQuery`. `iTunesLinkParser` delegates to the shared parser. This fixes the earlier duplicate request-builder assurance gap, while the new album slug bug shows that shared code still needs distinct route test cases.

### AM-056 · One failed MusicBrainz release lookup can block recording Apply

**Verified resolved for per-release lookup failure.** Current preparation was invoked with two release options and one injected failure. It tried both and delivered the actual workbench for the healthy release; real Apply saved the release's fields. With both lookups failing, the real recording-only workbench saved its Title and preserved the original number pairs. Independent ffprobe observed both outputs. `AudioMator/Features/MusicBrainzBrowser/ViewModels/MusicBrainzTaggingWorkbenchStore.swift:1217–1272` scopes recoverable faults inside the loop and protects cancellation separately. [Provider controls](VERIFICATION.md#offline-provider-and-cover-controls).

### AM-057 · Current release instructions disagree with the project build number

**Verified resolved.** Both app configurations declare 3.0.3 build 3613 at `AudioMator.xcodeproj/project.pbxproj:417,445,471,499`. Artifact validation and disposable packaging used that build. Build, Release and Configuration use its matching version.

### AM-058 · Security policy omits the opt-in background update behavior

**Verified documentation correction.** `SECURITY.md` now describes explicit manual checks and background checks, downloads and install-on-quit when the user opts in. It matches the Settings preferences and `AudioMator/Features/Updates/SparkleUpdateController.swift:45–50,131–145`. Actual Sparkle relaunch remains on-device verification.

### AM-059 · The pipeline guide conflates staged verification failure with post-commit outcomes

**Verified documentation correction.** `Docs/Architecture/METADATA_PIPELINE.md:296–307` separates a staged readback error before replacement from committed durability or later app readback uncertainty. In package `Sources/TagLibAudioMetadata/Storage/MetadataFileTransaction.swift:300–338,344–366`, staged mutation/validation and sync must pass before replacement. Postcommit directory sync returns an uncertain committed result. This is a documentation finding; runtime transaction ordering was also challenged separately.

### AM-060 · Maintainer bundle cleanup removes current release and archive products

**Partially resolved, confirmed, P3 · AudioMator tooling.** Current default Debug and Release bundles survive. Archives under the main build products or `build/` also survive. However, `scripts/prune-app-bundles.sh:32–37,75–78` adds each noncanonical top-level `.deriveddata*` directory to the unconditional recursive delete list. The per-archive protection at lines 55–59 applies only to the other search pass. The script removed `.deriveddata-old/Archives/Keep.xcarchive` and its marker in a disposable root, despite help text promising to preserve all archive contents. Its dry run named the parent without naming the archive, and `scripts/tests/test_prune_app_bundles.py:48–50` uses an alternate derived-data directory containing only a Debug app. The consequence is loss of an archive kept beneath an alternate derived-data root when a maintainer runs cleanup. Refuse wholesale deletion of roots containing archives or preserve those roots explicitly. Add that fixture and check archive bytes. [Control](VERIFICATION.md#cleanup-filesystem-control).

### AM-061 · Two raw-editor persistence assertions allow unrelated failures or edits to pass

**Partially resolved test assurance.** The changed test in `AudioMatorTests/Integration/TagLib/MetadataEditorRawValueArrayPersistenceTests.swift:867–904` really writes an independent post-capture key in place and checks survival. At lines 961–1000, the blank-array test now verifies a call reached the package and rules out bare Cocoa errors and revision mismatches. Yet its accept-or-reject branch accepts nearly any other package exception with unchanged bytes, including a wrapper operation failure unrelated to the blank value. Assert the exact supported result and rejection reason for the known fixture and add an otherwise identical supported control.

### AM-062 · MP4 Grouping cannot be cleared when two case variants coexist

**Partially resolved, confirmed native representation · TagLibAudioMetadata and app integration.** On a dual-atom M4A the current raw editor allowed staging exact uppercase GROUPING deletion and the semantic Inspector write committed. The latter removed uppercase GROUPING but left mixed-case Grouping carrying the old alternate value. ffprobe confirmed the retained value, while the canonical-only file cleared entirely. Both audio hashes matched. Verify whether the revised contract explicitly promises per-atom clear, whether the app presents the remaining alias on reload and whether an exact Raw Apply removes both variants independently. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-063 · Inspector Title edits silently discard a conflicting MP4 freeform title

**Still reproducing, confirmed, P2 · TagLibAudioMetadata behavior reached by the Inspector.** On an M4A seeded with native ©nam and distinct iTunes freeform TITLE, the real Inspector Title edit committed and erased freeform TITLE. An identical file with a Comment edit kept both Title values. Independent ffprobe observed the loss versus the control (combined title on the intact file), and before/after encoded and decoded audio hashes matched. Trace the current package mutation and validate exact atom bytes to establish the final attribution and remediation. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-064 · Renumbering documentation promises preservation of aliases that the writer retires

**Verified documentation correction.** `Docs/Architecture/RENAME_AND_RENUMBERING.md:162` now states that a semantic edit may retire recognized track-group aliases after persistence, preserving the untouched disc group and unrelated values. That matches the current typed write boundary and package numbering verification. The metadata remains subject to exact container capability and legacy alias shape.

### AM-065 · WAV track edits can leave a contradictory native INFO value

**Partially resolved, preserved conflicting native values are documented · upstream projection plus package write policy.** Current mapping docs correctly identify RIFF INFO IPRT and describe the separate ID3 write. In matched independently generated WAVs, IPRT was read as 7 and ITRK was not projected. Inspector Track 8 writes succeeded in both. Raw RIFF walks found original INFO 7 and new ID3 TRCK 8 with unchanged encoded and decoded audio. This leaves a practical disagreement for readers preferring the native INFO field. Clarify the consequence in the edit workflow or offer a verified, explicit native reconciliation. [Generated media controls](VERIFICATION.md#generated-media-and-native-byte-controls).

### AM-066 · The exchange architecture guide incorrectly says a field transfer blocks total-only results

**Verified documentation correction.** `Docs/Architecture/METADATA_EXCHANGE.md:137` now describes retaining a standalone total when supported and rejecting unsupported representation. The production field-transfer write path still lowers a cut of Track Number to an individual removal, retaining the other component rather than requiring its deletion.

### AM-067 · Unsupported raw-format test fails before reaching the format decision

**Verified corrected test path for the reported assurance issue.** The original display-only test remains a generic no-write lane, but the added `AudioMatorTests/Application/MetadataEditing/MetadataEditorRawValueArrayTests.swift:463–513` supplies observed revision and fingerprint, checks no load failure, and requires the unsupported-format issue message and zero writes. Authority is purposefully simulated with a template snapshot while filesystem bytes are real. It proves preflight branch selection and does not imply the app can load that extension.

### AM-068 · A converter regression test can lose its worker-release signal

**Original lost-wakeup race resolved in test source.** A release now stores a permit when no continuation has registered. The worker consumes that permit under the same lock, and tests have teardown release and bounded invocation waits (`AudioMatorTests/Application/MetadataExchange/MetadataFilenameConverterPlanTests.swift:45–113`). See AM-083 for a distinct external-file loader gate in the same suite.

### AM-069 · MusicBrainz can retry a request after its only search was cancelled

**Verified resolved for the isolated orphan-retry case.** One search started a production-client attempt. Cancelling the browser search cleared loading. The local transport then returned 503, with no later attempts, stale result, or published error. Verify surviving coalesced consumer independently and check cancellation timing before first transmission. [Probe batch](VERIFICATION.md#current-built-object-probes).

### AM-070 · Native and Ogg FLAC with an unknown STREAMINFO sample count cannot be imported

**Import failure resolved, duration remains limited · TagLibAudioMetadata bridge, upstream properties and AVFoundation support.** Both newly generated 44.1 kHz one-second zero-count FLACs now load and accept a guarded Title save. Changed only the 36-bit count on two byte-matched controls and recomputed the Ogg CRC. They both display one second, whereas both zero-count inputs display zero despite exactly matching decoded one-second audio. Current loader tries AVFoundation asset duration and decoded-frame fallback at `AudioMator/Infrastructure/TagLib/AudioFile+TagLibLoading.swift:74–96,200–213`, but it did not recover these inputs on macOS 27.3. The wrapper accepts credible frame headers while retaining TagLib's zero duration. [Generated media controls](VERIFICATION.md#generated-media-and-native-byte-controls).

### AM-071 · TrueAudio with APEv2 opens without its tags and rejects an ordinary save

**Intentionally retained upstream limitation, confirmed for ordinary encoder-generated APEv2.** A directly generated FFmpeg TrueAudio with an APEv2 Title loaded with a blank app title and its versioned Title edit failed with the documented APE preservation guard. Plain encoder-only TrueAudio accepted its title write. The upstream TrueAudio file surface exposes ID3 and the wrapper's `Sources/CTagLibBridge/Internal/TLMetadataCore.inc:417–449` rejects unmodeled APE fields in the ordinary footer layout. A separate synthetic stacked-footer experiment behaved differently and needs analysis before drawing wider conclusions. [Generated media controls](VERIFICATION.md#generated-media-and-native-byte-controls).

### AM-072 · Date mapping's native oracle can accept a projected alias or different MP4 namespace

**Verified narrower test oracle.** `AudioMatorTests/Integration/TagLib/TagLibDateMappingIntegrationTests.swift:266–291` requires ID3 frame values without PropertyMap fallback. At lines 341–375 the MP4 oracle matches an exact namespace and spelling, with two wrong-atom negative samples. These checks are stronger while still reading native projections through the same dependency. Independent raw byte/date coverage remains format-dependent.

### AM-073 · Clear Logs can appear to succeed while leaving the saved history intact

**Verified resolved.** Clear Logs in a mode-0500 directory kept the published entry and original file. Reopening again showed one entry. Restoring mode 0700 and clearing yielded zero after reopening. `AudioMator/Features/Main/ViewModels/SaveIssueLogStore.swift:129–143` persists before changing the visible entries and publishes a failure. `AudioMator/Features/Settings/Views/SettingsView.swift:637–651` displays it beside the control. [Extended probes](VERIFICATION.md#extended-current-probes).

### AM-074 · Provider regression tests can wait without bounds before reaching their assertions

**Source bounds verified for named provider test gates.** `AudioMatorTests/Integration/Network/OnlineMetadataRoutingTests.swift:409–422`, `iTunesStorefrontScopingTests.swift:522–535` and `ProviderSearchRestartTests.swift:425–554` replace indefinite request-entry polls with monotonic deadlines and assertions. The serial suite completed. Other waiters outside these locations require separate review.

### AM-075 · LRCLIB test drain checks return successfully even if their deadline expires

**Verified corrected timeout oracle.** `AudioMatorTests/TestSupport/LRCLIBLyricsTestSupport.swift:424–458` throws on deadline after a test failure and explicitly asserts both active and draining state have cleared. The app-hosted LRCLIB suite completed. This evidence does not assert every unrelated test gate is bounded.

### AM-076 · LRCLIB real-file write test checks for a post-write identity without comparing the original audio

**Verified corrected before/after oracle.** `AudioMatorTests/Integration/Network/LRCLIBLyricsTests.swift:636–734` now captures both native audio payload hashes and full raw tag maps before and after the real write. It compares FLAC package identity as an additional check and independently walks MP4 mdat for the tested fixture. Our independent manual lyrics run with FFmpeg encoded and PCM hashes found matching audio and one changed raw key. More complex MP4 sample semantics are beyond that fixture.

### AM-077 · Workbench plan generation benchmark measures previously cached reads

**Verified corrected benchmark boundary.** `AudioMatorTests/Performance/OnlineMetadataWorkbenchPerformanceTests.swift:40–119,777–796` creates a fresh workbench for every warmup and timed iteration, times only the requested plan access, and asserts plan and per-row rebuild counts. The serial gate executed the benchmark. Native window work and live provider latency remain outside that counter.

## New findings

### AM-078 · Confirmed P2 · Inspector save waits for continuity capture across the whole selection

**Confirmed P2 · AudioMator Inspector scheduling.** `AudioMator/Features/Main/ViewModels/AudioViewModel.swift:546–562` captures all selected browsed observations serially in one detached task. `AudioMator/Features/Main/ViewModels/AudioViewModel+MetadataWrite.swift:385–413` awaits that entire result for every target before submission, even under Require Reload at unchanged metadata revisions. With two native FLACs, the probe held only the second conflict snapshot, delegating other loads and writes to the production adapter. During a 600 ms hold the first disk title remained unchanged with progress active. Releasing the gate saved both expected titles and cleared the progress. Let unchanged-revision and Require Reload writes proceed with their ordinary guards and await needed continuity work per target without adopting a newer revision. [Extended probes](VERIFICATION.md#extended-current-probes).

### AM-079 · Confirmed P3 · Reauthorizing a folder cannot retire its stale bookmark record

**Confirmed P3 · AudioMator bookmark persistence.** Startup warns about unresolved names and suggests reauthorization (`AudioMator/Features/Main/ViewModels/AudioViewModel.swift:307–329,1179–1194`). `AudioMator/Infrastructure/FileSystem/BookmarkCollectionPersistence.swift:134–184,192–198` excludes them from the live registry but copies them into every later save unless the caller reuses the UUID. Both typed store create paths generate a new UUID. Injected only bookmark encode/resolution into the actual stores. Each accepted a replacement for a real disposable folder while retaining its unsatisfiable predecessor. The stale name remained after a fresh load even after the visible entry was removed. Provide explicit Forget or Replace for unresolved records. This control establishes app persistence semantics; the signed system grant remains an acceptance gap. [Extended probes](VERIFICATION.md#extended-current-probes).

### AM-080 · Confirmed P3 · Current testing reference understates actual suite coverage

`Docs/Development/TESTING.md:7,11–16` describes 1,148 app tests, 130 core tests, and 44 Python tests as current. This checkout's full gate executed 1,198 app tests, 138 core tests and 46 Python tests. The native result and machine-readable gates matched all expected identities with zero app skips. The documentation silently retains the prior baseline counts despite the newer tests, so reviewers using the guide to assess coverage have stale inventory. Derive counts from the current declaration/gate inventory or remove the hand-maintained totals. This is documentation drift, with no indication from this comparison that the gate skipped tests.

### AM-081 · Confirmed P3 · iTunes URL core introduces a strict-concurrency diagnostic

The current change marks `iTunesProviderSearchQuery` nonisolated at `AudioMator/Infrastructure/iTunes/iTunesProviderCore.swift:106`. Its file-search projection still accesses main-actor-inferred `ProviderFileSelectionSummary.isMultiFile` at line 152. Stable Xcode 27.3 emitted the actor-isolation warning in both app architectures during the clean Release build. Swift 5 mode lets this build succeed. The test build also emits strict-concurrency diagnostics from new raw-editor and metadata dump test helpers. The production call weakens the project's complete strict-concurrency assurance, and moving it to a stricter language mode requires resolving the isolation contract. Inspect the shared value type and make a consistent isolation declaration for its pure properties.

### AM-082 · Confirmed P3 · Apple Music album slug can redirect lookup to the track route

**Confirmed P3 · New AudioMator link-routing regression.** `AudioMator/Infrastructure/iTunes/iTunesProviderCore.swift:221–244` treats any `song` path component as a song route. In the linked parser and client, `/us/album/song/1544491232` omitted the album lookup's entity and limit and switched to track results. `/us/album/25/1544491232` used the album route and `/us/song/1544494392` used the track route. The test uses a synthetic slug and local transport. Read the resource kind from the URL's route position and preserve the explicit `?i=` override. [Extended probes](VERIFICATION.md#extended-current-probes).

### AM-083 · Confirmed P3 · Converter replacement regression test can wait forever before its assertions

`AudioMatorTests/Application/MetadataExchange/MetadataFilenameConverterPlanTests.swift:203–244,596–607` uses an unchecked-time `waitForEntry()` continuation. The new replacement test reaches it before checking any invalidation behavior. A regression that prevents the loader from starting can stall this test before the bounds added to other worker gates are reached. Add a deadline that fails with observed gate state and ensures any later invocation can release during teardown. The current serial gate completed, so this is a concrete test control-flow gap without an observed suite hang.

### AM-084 · Confirmed P2 · Cut mistakes equal display text for equal ordered values

**AudioMator Field Transfer.** In a real FLAC, ARTIST held one literal `First Artist; Second Artist` value, and ALBUMARTIST held two separate entries `First Artist` and `Second Artist`. The preview distinguished the destination's two values, but omitted its update and treated only source removal as executable. Actual Cut committed, removed the sole ARTIST value and left the original ALBUMARTIST array. Copy skipped the same difference. With a differently displayed destination value, the reference Cut created the desired single entry before removing ARTIST. An independent Vorbis-comment walk confirmed exact array cardinality in all three outputs, with identical FFmpeg encoded audio hashes.

`AudioMator/Domain/MetadataExchange/MetadataFieldTransfer.swift:169–196` emits the exact array path only for sources containing more than one entry. `AudioMator/Domain/MetadataExchange/MetadataExchangeIntent.swift:445–463` compares exact ordered values only for that path. The scalar edit model treats the literal source and the destination's joined label as equal. The baseline already compared scalar display values, and the current array fix leaves this case reachable. Use ordered-value comparison when transferring any number of entries into an array-capable native target, or fail closed before deleting the source if its exact identity cannot be verified. [Transfer controls](VERIFICATION.md#transfer-cardinality-control).

### AM-085 · Confirmed P3 · Converter loses the import error after mode switching

`AudioMator/Features/MetadataFilenameTool/ViewModels/MetadataFilenameToolStore.swift:256–265,443–477,514–525` retains the failed-mode flag while suppressing the error for a background completion and clearing it on mode switch. The same delayed CSV permission failure displayed an actionable message when CSV stayed selected. Switching to Text Export before failure and returning left no error, source or plan. The old plan remains safely blocked. Retain the error per import mode alongside its readiness. [Lifecycle controls](VERIFICATION.md#async-lifecycle-controls).

### AM-086 · Confirmed P2 · Timed out Quick Import operations can outlive the concurrency cap

`AudioMator/Features/Main/ViewModels/AudioViewModel+QuickImport.swift:998–1036,1099–1140` limits active wrappers, but `AudioMator/Core/Concurrency/AsyncOperationDeadline.swift:17–43` cancels detached reads without waiting for exit. A deterministic 130 ms deadline on 36 noncooperative loader operations returned 36 timeouts while all 36 underlying calls remained active, despite the nominal cap of 12. They drained after gate release. A stalled local, network or removable volume can accumulate reads. Actual filesystem thread residence is unmeasured. Bound live operation admission after timeouts while rejecting late results. The unchanged-revision and post-load filesystem checks also sit outside the timed body. [Lifecycle controls](VERIFICATION.md#async-lifecycle-controls).

### AM-087 · Confirmed P3 · An iTunes detail response can revive the cache after a session reset

`AudioMator/Features/iTunesBrowser/ViewModels/iTunesBrowserStore.swift:216–226,367–403` clears both caches and rejects a completed detail result from an earlier session. `AudioMator/Infrastructure/iTunes/iTunesClient.swift:727–754,797–821,1214–1227` can still insert that response into its cache without validating a cache epoch. In an independent test of the real store and client, the held old request returned after replacement and the old store call correctly threw cancellation. The next session made no new HTTP lookup and displayed the earlier response. A second reset after the operation drained caused a fresh request to return the updated title. The probe keeps a live caller across the session reset. It isolates the cache invalidation error without asserting frequency under view-driven cancellation. Version cache writes by session and reject publication from a retired epoch. [Lifecycle controls](VERIFICATION.md#async-lifecycle-controls).

### AM-088 · Confirmed P2 · Zero-count native FLAC can be writable with no decodable frames

**TagLibAudioMetadata 0.8.6 credibility gate.** The new exception in `Sources/CTagLibBridge/Internal/TLUnifiedExtraction.inc:34–103,292,519` requires credible STREAMINFO dimensions and the first frame's header CRC-8, without locating the end of that frame. A one-second FFmpeg native FLAC generated with zero STREAMINFO samples imported and saved normally. The same file cut immediately before the first frame was rejected. Copies retaining only 19 or 100 bytes of the first frame passed AudioMator's loader and the package's versioned Title write with durable status and zero warnings. FFmpeg failed to decode either truncated file before and after the save and emitted zero PCM bytes. ffprobe independently read the new committed Title. Audio continuity correctly supplied no token for these copies. An independent 165-byte partial-frame reproduction through actual Inspector Save displayed “Saved to Disk”, cleared the draft and committed the requested Title. FFmpeg still decoded no audio.

An interrupted copy can therefore appear as a writable library entry and have its tags changed while carrying no decodable audio. Check at least one complete FLAC frame for zero-count acceptance or give unverified/incomplete audio a distinct nonwritable state. Add a partial-first-frame fixture alongside the existing no-audio and header-CRC negatives. [Truncation controls](VERIFICATION.md#zero-count-flac-truncation).

### AM-089 · Confirmed P2 · Progressive Quick Import completion order overrides lexical order in the default list

`AudioMator/Features/Main/ViewModels/AudioViewModel+QuickImport.swift:514–540` inserts a late earlier file before its next imported successor. `AudioMator/Features/Main/Views/ContentPane.swift:269–274,475–491` initializes custom order from the first visible batch even without a user drag, then keeps existing order and appends newly seen IDs. `AudioMator/Features/Main/State/SharedState.swift:139–153,172–190` uses that ordering whenever there is no explicit sort. A controlled 64-file import put `000.flac` at index 0 of the final model and at index 48 of the default presentation. The center list and its converter and renumber workflows consume that order. The User Guide advertises lexical order. The new regression test checks `viewModel.files` and can pass while this still fails. Keep default presentation order derived from the model until the user explicitly reorders, and test the presentation consumer across progressive publications. [Presentation control](VERIFICATION.md#progressive-default-presentation-order).

### AM-090 · Confirmed P3 · Watched-folder replacement opens new descriptors before releasing obsolete ones

`AudioMator/Infrastructure/FileSystem/DirectoryMonitor.swift:762–786,852–861,893–924` moved all replacement opens ahead of discarding the old plan. In a process at its open-file limit, a real reconciliation from root plus `old` to root plus `new` failed to open `new`, released `old`, and requested no follow-up despite the newly available descriptor. An explicit repeat installed `new`. The app publishes degraded status and only schedules its automatic follow-up when the result requests one (`AudioMator/Features/Main/ViewModels/AudioViewModel.swift:2348–2381`). Under descriptor pressure an already discovered subtree can therefore remain unmonitored until manual refresh or another watched event. The control deliberately imposed a low process-only limit and filled available descriptors. It establishes behavior at exhaustion, without measuring field frequency. Release obsolete bindings earlier where safe or schedule a bounded retry after descriptor teardown on a failed replacement. [Descriptor control](VERIFICATION.md#watcher-descriptor-pressure).
