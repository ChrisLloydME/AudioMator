# Security and Data Integrity

This document describes the security-relevant behavior that exists in AudioMator, separates protections from recommended improvements, and states what has not been verified. It does not claim that AudioMator is secure against any particular threat. Baseline values were verified by source inspection on 2026-11-18, with release workflow, Sparkle 2.10.1 persistence, artifact validation scope, and termination-alert activation re-verified on 2026-12-06; malformed-file robustness, signed-build bookmark behavior, and WebKit runtime behavior were not tested.

## Scope and Trust Model

AudioMator is a sandboxed macOS app that edits files the user selects. Its main trust boundaries are:

1. **User-selected files** — untrusted input parsed by TagLib; modified in place after explicit user action.
2. **External packages** (`TagLibAudioMetadata` and `Sparkle`) — trusted to parse/write containers and verify/install signed updates, but not audited by this repository.
3. **Online services** — untrusted HTTP responses consumed by provider clients.
4. **Embedded web content** — Apple/MusicBrainz pages loaded in WebKit.
5. **Local persisted state** — preferences, bookmarks, save issue log, rename recovery journal, and Sparkle update caches.

There is no server component, account system, or telemetry. External web pages can load their own scripts inside WebKit; that content is bounded by the embedded-page policy described below.

## Sandbox and Entitlements

`Config/AudioMator.entitlements` enables:

- App Sandbox,
- user-selected file read/write,
- app-scoped security bookmarks (`com.apple.security.files.bookmarks.app-scope`),
- outgoing network client,
- Mach lookup for the two Sparkle installer services named for the app's bundle ID.

The app does not request:

- incoming network connections,
- camera/microphone/contacts/etc.,
- Keychain access.

Both Debug and Release builds enable App Sandbox and Hardened Runtime. Debug and Release use different bundle identifiers, so their sandbox containers are separate.

The application in the ad-hoc release ZIP uses the Library Validation exception because its frameworks lack a Team ID. In this signing mode, Sparkle 2.10.1 also skips the Team ID requirement on its helper XPC connections. Sparkle still verifies the update feed and archive signatures. The release signing key is restricted to the `main`-only `release` GitHub Environment and is supplied to the packager over stdin; the packager reads stdin once before starting external commands and isolates non-signing child processes with `DEVNULL` stdin. See [Release Engineering](../Development/RELEASE.md#draft-macos-release-in-github-actions).

### Security-scoped file access

- Watched folders and authorized save folders are stored as app-scoped security bookmark data (`[.withSecurityScope]`) in `UserDefaults`.
- Production builds enforce `.securityScopedOnly` in `BookmarkCollectionPersistence`: they do not silently fall back to unscoped bookmarks on creation or resolution failure. Failed bookmark creation rejects adding the folder/grant and surfaces an error; failed resolution retains the stored record and surfaces a warning in Settings → File Access. A successful reauthorization retires records matching the saved local path or an unambiguous legacy name. Users can also forget individual unresolved records. Automated tests running under `AudioMatorTestHost` (or injecting `.allowUnscopedFallbackForTesting`) keep a non-interactive fallback so test suites never block on folder-authorization prompts.
- The app starts access when a folder is restored or added, and stops it when the folder is removed or the view model is deinitialized.
- Quick Import keeps security scope for loaded files and their parent directories until the files are removed.
- A mutation outside authorized roots computes the missing parent directories, asks the user to authorize the exact directory, and persists a grant.
- `SecurityScopedResourceAccess.withAccess` starts and stops a one-shot scope only if starting succeeded.

### Unverified on-device bookmark migration

Cross-launch restoration with `com.apple.security.files.bookmarks.app-scope` and upgrade migration from builds `3.0.2` / `3610` (which lacked that entitlement and could have stored unscoped bookmarks that now require explicit re-authorization) remain on-device release acceptance checks; see [Release Engineering](../Development/RELEASE.md#staged-update-checks).

### Corruption handling

- Watched-folder and file-access records are JSON blobs in `UserDefaults`.
- A top-level decode failure marks the store corrupt, quarantines the original bytes once under a `.corruptBackup` key, returns an empty list, and refuses further saves while corrupt.
- A single unresolvable record is retained in memory and re-appended on save, but is not shown in the list.
- The UI warns about corrupt bookmark data and preserves it rather than overwriting.
- There is no restore/export UI for quarantined bookmark data.

## Data at Rest

| Data | Location | Notes |
| --- | --- | --- |
| Audio files | User-selected locations | Modified in place; no app backup |
| Bookmarks | `UserDefaults` (`watchedFolderRecords`, `fileAccessGrantRecords`, plus `.corruptBackup` keys) | Security-scoped data; separate per bundle ID |
| Preferences | `UserDefaults` | Includes conflict policy, UI state, and (in packaged releases) Sparkle 2.10.1 keys (`SUHasLaunchedBefore`, `SULastCheckTime`, optional `SUEnableAutomaticChecks` and `SUAutomaticallyUpdate` when changed during the Welcome screen or in Settings → General, optional skipped-version keys, and `SUUpdateGroupIdentifier` when phased rollouts are used) |
| Sparkle update caches | `<Caches>/<bundleID>/org.sparkle-project.Sparkle/` (`PersistentDownloads/`, `Installation/`) | Exact root depends on the calling process's sandbox: `PersistentDownloads/` is written inside the app sandbox container (no downloader XPC service enabled), while `Installation/` is written by `Autoupdate` outside the app sandbox; Sparkle prunes entries older than 10 days |
| Save issue log | `<Application Support>/AudioMator/SaveIssueLog.json` inside the sandbox container | 200 entries; file names + messages; `.corrupt` quarantine copies |
| Rename recovery journal | `<Application Support>/AudioMator/RenameJournal/` inside the sandbox container | One versioned JSON manifest per rename operation plus a stable lock file. Records absolute original/temporary/intended paths and local file-entry identity evidence only; retained until restored, acknowledged, or confirmed complete. Never contains metadata, drafts, tag values, or scope bookmarks. |
| Raw metadata dump | In memory / pasteboard | Includes full path and tag values; not logged |

There is no database, cache of audio content, Keychain item, or credential.

The raw metadata dump intentionally contains the full file path and tag values. It is displayed only on user request and can be copied to the pasteboard. Treat it as sensitive when sharing diagnostics.

## Logging and Telemetry

- App source contains no `print`, `debugPrint`, `NSLog`, `os_log`, or `Logger` calls. `SensitiveLoggingPolicyTests` scans every Swift file under `AudioMator/` and its detector self-test confirms it recognizes all five APIs and fails closed if the regex breaks.
- The policy test covers app source only; it does not scan the external package or audit runtime log output.
- There is no telemetry, analytics, crash-reporting SDK, or remote logging.
- The save issue log stores file names and warning/error strings. It is local and user-visible. The app does not intentionally store full paths there, but backend error strings are not formally guaranteed to be value-free.

## Network Activity

All app requests are HTTP GETs. There is no upload path, multipart body, or request authentication. Opening the Online Metadata window or choosing a provider only prepares local query fields; provider clients are invoked only by an explicit provider Search/Return action or LRCLIB Auto Apply. No full file path or audio bytes are sent.

| Service | Hosts contacted by the app | Data sent |
| --- | --- | --- |
| MusicBrainz | `musicbrainz.org` | Lucene query terms and identifiers derived from tags, file names, or parent/grandparent folder names (title, artist, album, album artist, track number/total, duration, release date/year, country, status, format, release/recording MBIDs, ISRC, barcode, filters), or a lookup MBID with fixed options |
| iTunes | `itunes.apple.com` | search term (tags/file/folder-derived or typed), selected storefront country, optional language for metadata lookups (artwork lookups send the storefront country and omit language), media/entity/limit, album/track ID (including from a pasted link), or UPC |
| Apple artwork | Apple-returned `artworkUrl100` host, `is5-ssl.mzstatic.com`, `a5.mzstatic.com` | image GET only |
| LRCLIB | `lrclib.net` | `track_name`, `artist_name`, `album_name`, `duration`; artist/album may be derived from parent/grandparent folder names |
| GitHub | `api.github.com` | standalone release-notes request (`GET /repos/ChrisLloydME/AudioMator/releases`); no auth token |
| Sparkle | `github.com` (and GitHub release download redirects) in packaged releases, or configured HTTPS appcast/download hosts | User-initiated (or opt-in scheduled, when enabled during the Welcome screen or in Settings → General) signed appcast and update ZIP requests |
| GitHub Releases page | `github.com` | Opened in the default browser from builds without Sparkle release configuration |

### Accuracy caveats

The in-app disclosure registry includes API lookups, artwork downloads, embedded provider pages, release notes, and software updates (manual by default, plus opt-in automatic checks and downloads). Remaining network considerations:

1. **Apple artwork hosts are not allow-listed.** `thumbnailURL` and `standardURL` keep whatever host Apple returned; only hires/uncompressed URLs are rewritten. The disclosure mentions additional Apple-returned hosts.
2. **Embedded page navigation is restricted; subresources are not.** Initial URLs and navigation require HTTPS on `apple.com` or `musicbrainz.org` (including subdomains). WebKit uses non-persistent storage, but a page can load subresources from other hosts and use session cookies. This is disclosed in-app.
3. **Filename/folder-derived text can be sent** by MusicBrainz, iTunes, and LRCLIB when tags are missing; LRCLIB derives artist and album from parent/grandparent folder names. The disclosure summaries state the derived terms; a full file path and audio bytes are never request fields.
4. **Sparkle updates use a signed feed and archive.** Sparkle verifies the archive signature before extraction. The bundled public key comes from the release packaging step.
5. **Release notes include prereleases.** The client filters drafts only and requests the first 50 releases.

### Transport

- All app request URLs use HTTPS.
- No App Transport Security exceptions.
- No certificate pinning or custom trust evaluation.
- Default `URLSession.shared` behavior; no custom proxy/cookie/cache policy.

## Additional File Access Notes

- Directory monitoring holds one `O_EVTONLY` descriptor per monitored directory, capped at 128 per watched folder, with the root always monitored. Each descriptor records the device/inode and directory kind obtained by `fstat` on the opened descriptor.
- A directory is active only while that captured identity matches the current authorized path. Reconciliation compares retained descriptors against current path identities even when the path string is unchanged, replaces a mismatched or terminal instance only with a verified descriptor, and otherwise reports open/identity-degraded state instead of counting it as active. A `.rename`, `.delete` or `.revoke` event makes an instance terminal and closes its descriptor once; late events from a superseded instance are dropped by instance token.
- Removed folders stop monitors and release security scopes.
- Rename recovery classification reads only recorded paths; a missing or unauthorized folder is reported as unavailable, and restore requests access to the exact recorded folder before taking the journal lock.
- The monitoring status separates cap omissions, open failures (missing/inaccessible/revoked), identity mismatches (the path now refers to a different directory), scan failures and metadata read failures. It states that directory monitoring covers added/removed/renamed entries rather than in-place file edits.
- File access prompts validate that the chosen folder matches the requested directory exactly.

## Malformed and Untrusted Audio Files

- Container parsing is delegated to TagLib through `TagLibAudioMetadata`. The app does not implement a defensive parser of its own.
- Audio loads have no app-level file-size or complexity limit. Large or adversarial files are bounded only by the platform and the dependency.
- The app reads a fingerprint and a full snapshot before editing. Fingerprint capture requires a regular file with size and modification evidence and rejects a final-component symlink before capturing a snapshot. Unreadable or changed files fail closed.
- Integration tests use only small, valid committed fixtures. There is no fuzzing, malformed-file corpus, or memory-safety testing in this repository.
- The external package's robustness is not verified here.

Do not treat "the app did not crash on a valid fixture" as evidence of parser hardening.

## Metadata Write Safety

The app applies the same termination guard to normal Quit and Sparkle's graceful quit request. A busy operation blocks exit, and a dirty Inspector or Metadata Editor draft requires explicit discard confirmation. When an alert must be shown while the app is inactive, `AppDelegate` requests activation via `NSApplication.activate()`. Once quit is approved, the mutation coordinator rejects new reservations.

Existing protections:

- All writes go through the package's expected-version and atomic-commit path. TagLibAudioMetadata 0.8.6 pins the destination parent directory with an open descriptor, checks that the path still identifies that directory, and rechecks both directory entries immediately before descriptor-relative `renameat`. POSIX provides no atomic compare-and-replace for the destination revision. An uncoordinated external writer can still change an entry between the last check and the rename.
- Semantic writes preflight exact field capabilities.
- File identity (path/device/inode) and revision are revalidated inside the mutation reservation.
- Write authority is a single coherent observation from a validated full read. A rename publishes an authority-free display projection while reserved; only a same-entry bounded full readback restores editing. A failed full readback is fail closed even if stat/version probes succeed, so a changed destination cannot be written from an old preview.
- Conflict policies never clear the expected version; filesystem-identity-changing replacements are refused. Changed revisions also require verified package audio continuity before automatic rebasing.
- A failed write leaves the snapshot and draft unchanged.
- A successful write with a failed reload is reported as committed-with-warning.
- Rename is two-phase and reports incomplete rollback locations. A durable rename journal is written and flushed before any file move, reports `prepared`/`committed` state after process termination, and is removed only after verified completion, verified rollback/restore, or explicit user acknowledgement. Rename moves use same-directory `renameatx_np(RENAME_EXCL)` on held directory descriptors, verify the destination entry identity after every move, and reject volumes that cannot provide exclusive renames before staging.
- A blocked rename-recovery path rejects metadata writes and rename planning until the recorded operation is restored or acknowledged; automatic reads never clear that state.
- Erase-all requires an unchanged revision and reports best-effort warnings.
- Batch writes are per-file and report partial success.

Data-loss characteristics:

- Writes are in place; there is no automatic backup or undo.
- A partial batch can leave some files changed and others not.
- An incomplete rename rollback can leave files at temporary or destination paths. The app retains a prepared recovery record and reports the observed locations; it does not repair them automatically. An explicit Restore Original Names action verifies each entry and never overwrites an occupied name.
- Rename recovery is proven for process termination on supported host filesystems. Power-loss durability is limited to the barriers the host filesystem actually supports and is reported honestly; no stronger durability is claimed.
- A second AudioMator instance in the same bundle container is serialized by the journal lock. Other programs remain external writers: a source-name change between verification and the rename syscall and an external destination change are outside the app transaction.
- A durability-uncertain commit may have reached disk; the app tells the user not to retry as a failure.
- A malicious or buggy external parser could corrupt a file; the package owns that risk.

Recommended user practice: keep backups, test unfamiliar formats on copies, and review previews before applying batch operations.

## Dependency and Supply-Chain Risk

- `TagLibAudioMetadata` (0.8.6) and `Sparkle` (2.10.1) are pinned to exact versions and revisions in `Package.resolved`.
- `TagLibAudioMetadata` brings TagLib 2.3.1 (LGPL-2.1/MPL-1.1) and utf8-cpp (Boost 1.0); `Sparkle` brings its MIT license and upstream external notices; see [Third-Party Notices](../THIRD_PARTY_NOTICES.md). The app bundle includes the corresponding license texts.
- External package sources are not vendored and were not audited for this documentation.
- No SCA, SBOM, dependency signature verification, or automated vulnerability scanning is configured.
- The `Validation` CI workflow has read-only permissions and no secrets; the manual `Draft macOS Release` workflow runs a single `draft` job in the protected `release` Environment with `contents: write`, validates the pinned `SPARKLE_PUBLIC_KEY` Environment variable before building, supplies `SPARKLE_PRIVATE_KEY` only to its packaging step over stdin with `--expected-public-key "$SPARKLE_PUBLIC_KEY"`, stages outputs in a per-run-attempt directory under `RUNNER_TEMP`, and cleans up that directory with `always()` after verifying the path scope.
- There is no notarization automation; a distributed build's signature status must be verified separately.

## Existing Protections vs Recommended Improvements

### Existing

- App Sandbox, Hardened Runtime, user-selected file access.
- No audio upload or telemetry.
- Security-scoped bookmarks, corruption quarantine.
- Version checks, atomic package commit, conflict policies.
- No diagnostic logging of metadata.
- Serialized file mutations and bounded reload timeouts.
- Quit/restart termination guard (`AppTerminationGuard`) blocking exit during active mutations and confirming unsaved drafts.
- Ed25519-signed Sparkle feed and update ZIP verification with opt-in automatic update checks/downloads (disabled by default) and `release`-Environment secret isolation.
- Serial CI with signing disabled.

### Recommended, not implemented

1. Verify cross-launch app-scoped bookmark restoration and `3.0.2`/`3610` upgrade migration on a signed sandboxed build.
2. Consider a host policy for artwork downloads and WebKit subresources; page navigation is already restricted.
3. Keep network disclosures aligned with provider queries, fallback data, and embedded browsing behavior.
4. Add a privacy manifest if required by distribution policy.
5. Add malformed-file/fuzz coverage and file-size limits for untrusted imports.
6. Add dependency scanning or an SBOM.
7. Add Developer ID signing and Apple notarization automation for distributed releases (the current `Draft macOS Release` workflow produces ad-hoc signed, Ed25519-verified artifacts).
8. Replace source-only logging policy tests with runtime log checks where possible.
9. Add automated rollback or kill-switch tooling beyond the manual release/appcast rollback procedure.

## Responsible Disclosure

Report vulnerabilities privately to `AudioMator@lloydME.com`. See [`SECURITY.md`](../../SECURITY.md) for the reporting policy. Do not open a public issue with an exploit or a user's media file before coordination.

Include:

- affected version/build and macOS version,
- a description and impact,
- minimal reproduction steps,
- whether the issue is in AudioMator, the external package, or a service,
- any suggested fix.

## Verification Status

Verified by source inspection on 2026-11-18:

- entitlements and sandbox/hardened-runtime settings in `Config/` and `project.pbxproj`,
- no upload code, no `httpMethod`/body/auth headers, no telemetry, no Keychain usage,
- no diagnostic logging in app source; `SensitiveLoggingPolicyTests` detector covers `print`, `debugPrint`, `NSLog`, `os_log`, and `Logger`,
- bookmark corruption quarantine and persistence keys,
- identity-verified capped directory monitoring (128 per watched folder),
- request hosts, query parameters, embedded-page allowlist, and non-persistent WebKit storage,
- absence of Developer ID signing and notarization automation.

Verified by source inspection on 2026-12-06:

- release signing and packaging run separately from the unsigned release gate; see [Release Engineering](../Development/RELEASE.md#sparkle-release-package) for signature verification and the ad-hoc signing exception,
- single-job `Draft macOS Release` workflow (`release` Environment, `contents: write` on `draft`, `SPARKLE_PUBLIC_KEY` preflight and `--expected-public-key` pinning, `SPARKLE_PRIVATE_KEY` limited to the packaging step, per-run-attempt `RUNNER_TEMP` staging and scope-validated `always()` cleanup),
- `scripts/package-sparkle-update.py` stdin isolation (`--key-file -` read once before starting external commands; non-signing child processes use `DEVNULL` stdin) and `--expected-public-key` mismatch rejection before signing,
- `scripts/validate-macos-artifact.sh` check scope (Release bundle identifier, macOS platform and deployment versions, `arm64` and `x86_64` in the main executable, TagLib, Sparkle, Installer XPC, `Autoupdate`, and `Updater.app`, plus the six non-empty project license texts),
- `AppDelegate` inactive-only activation before termination alerts and `AppTerminationGuard` draft/write protection,
- Sparkle 2.10.1 (revision `ab7d71291238df6e0492143b120c9b696a35f603`) `UserDefaults` keys and calling-process sandbox-dependent `NSCachesDirectory` layout.

The unsigned [release gate](../Development/BUILD.md#unified-release-validation-gate) checks documentation links before tests. Its artifact phase verifies the Release bundle identifier, macOS platform and deployment versions, both required architectures in the main executable, TagLib, Sparkle, Installer XPC, `Autoupdate`, and `Updater.app`, and the six non-empty project license texts.

Not verified:

- cross-launch bookmark restoration on a signed sandboxed build,
- live Dock, background, and Sparkle `Autoupdate` quit/relaunch flows on a staged release,
- runtime network behavior of WebKit and Apple-supplied hosts,
- robustness against malformed files,
- external package security,
- signed/notarized distribution,
- CI runner provisioning.

## Save Issue-Log Recovery

Issue-log persistence is best effort and never traps on an I/O failure. Each unreadable history is copied to its own quarantine file before replacement. If that copy fails, persistence is disabled for that store instance so the unreadable original is retained; new issues remain visible in memory. This log is diagnostic history, not a backup of audio metadata.

## Audio-Content Identity Limits

Session recovery decisions are sticky named reasons across automatic reads and are rechecked by the shared executor after reservation acquisition, including writes submitted with stale editor targets. Explicit Reload from Disk is the recovery path after resolving pending drafts: it clears a pending move decision for the same URL and a resolved-path failure only when the full read observed the same device/inode; a successor entry requires explicit acceptance of the reviewed fingerprint and metadata revision. Each folder-authorization prompt for reviewed metadata writes checks that the folder still contains an eligible target. Automatic activation, watched-folder reads, and quick reimport clear nothing, and the F2 journal decision survives normal reload.

Path/device/inode continuity does not establish unchanged audio content. Inspector selection, Metadata Editor and explicit reloads request the package's optional audio-content identity. Browse and import skip that scan. Binding a token to a browsed observation requires the exact loaded version. When a revision changes, automatic typed/raw conflict resolution and Metadata Editor baseline refresh require matching non-nil audio identities; the final write retains the original audio token and exact current revision. Different PCM at the same inode is rejected under every policy. Formats or layouts without package audio-identity support require explicit reload after a revision change. Unchanged exact revisions remain writable. Tokens are session-only and hashing adds streaming I/O; optimistic checks do not eliminate the filesystem check/rename race.

## Related Documents

- [Online Metadata](../Architecture/ONLINE_METADATA.md)
- [Metadata Pipeline](../Architecture/METADATA_PIPELINE.md)
- [File Revision and Reload](../Architecture/FILE_REVISION_AND_RELOAD.md)
- [Acknowledgements and Privacy](../ACKNOWLEDGEMENTS_AND_PRIVACY.md)
- [Third-Party Notices](../THIRD_PARTY_NOTICES.md)
- [Configuration](../Reference/CONFIGURATION.md)
