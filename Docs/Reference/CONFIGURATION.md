# Configuration

This document records the configuration that affects builds, runtime behavior, persistence, and network access. Values change; verify them in the project before a release.

## Xcode Project

- Project: `AudioMator.xcodeproj`
- Shared scheme: `AudioMator`
- App target: `AudioMator`
- Test target: `AudioMatorTests` (app-hosted)

Both source roots (`AudioMator/`, `AudioMatorTests/`) use Xcode's file-system synchronized groups (`PBXFileSystemSynchronizedRootGroup`). New files under those roots are included automatically. `Config/` stays outside the synchronized root.

## App Target Settings

| Setting | Debug | Release |
| --- | --- | --- |
| `PRODUCT_BUNDLE_IDENTIFIER` | `com.TheLloydME.AudioMator.Beta` | `com.LloydME.AudioMator` |
| `MARKETING_VERSION` | `3.0.3` | `3.0.3` |
| `CURRENT_PROJECT_VERSION` | `3613` | `3613` |
| `MACOSX_DEPLOYMENT_TARGET` | `15.0` | `15.0` |
| `SDKROOT` / `SUPPORTED_PLATFORMS` | `macosx` | `macosx` |
| `SWIFT_VERSION` | `5.0` | `5.0` |
| `SWIFT_STRICT_CONCURRENCY` | `complete` | `complete` |
| `SWIFT_DEFAULT_ACTOR_ISOLATION` | `MainActor` | `MainActor` |
| `SWIFT_APPROACHABLE_CONCURRENCY` | `YES` | `YES` |
| `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY` | `YES` | `YES` |
| `SWIFT_EMIT_LOC_STRINGS` | `YES` | `YES` |
| `STRING_CATALOG_GENERATE_SYMBOLS` | `YES` | `YES` |
| `ENABLE_APP_SANDBOX` | `YES` | `YES` |
| `ENABLE_HARDENED_RUNTIME` | `YES` | `YES` |
| `ENABLE_INCOMING_NETWORK_CONNECTIONS` | `NO` | `NO` |
| `ENABLE_OUTGOING_NETWORK_CONNECTIONS` | `YES` | `YES` |
| `ENABLE_USER_SELECTED_FILES` | `readwrite` | `readwrite` |
| `CODE_SIGN_STYLE` | `Automatic` | `Automatic` |
| `DEVELOPMENT_TEAM` | `YM5G2M8PV9` | `YM5G2M8PV9` |
| `CODE_SIGN_ENTITLEMENTS` | `Config/AudioMator.entitlements` | same |
| `GENERATE_INFOPLIST_FILE` | `NO` | `NO` |
| `INFOPLIST_FILE` | `Config/Info.plist` | same |
| `ASSETCATALOG_COMPILER_APPICON_NAME` | `AppIcon` | `AppIcon` |

Other notable app-target settings: `ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor`, `DEAD_CODE_STRIPPING = YES`, `ENABLE_PREVIEWS = YES`, `REGISTER_APP_GROUPS = YES`, `EXCLUDED_SOURCE_FILE_NAMES = Info.plist`, and all `ENABLE_RESOURCE_ACCESS_*` settings are `NO`.

Debug and Release otherwise use standard Xcode defaults: Debug uses `dwarf`, `-Onone`, `ENABLE_TESTABILITY=YES`, `ONLY_ACTIVE_ARCH=YES`, and the `DEBUG` compilation condition; Release uses `dwarf-with-dsym`, whole-module Swift compilation, and `ENABLE_NS_ASSERTIONS=NO`.

Debug and Release use different bundle identifiers, so they do not share sandbox containers, preferences, or bookmarks.

The app target pins Sparkle 2.10.1 for software updates. `Config/Info.plist` enables the installer XPC service and signature verification, including verification before extraction. It sets automatic checks (`SUEnableAutomaticChecks`) and automatic downloads (`SUAutomaticallyUpdate`) to `false` by default and omits `SUAllowsAutomaticUpdates` so users can opt in to both during the Welcome screen or under **Settings → General → Updates** in packaged releases. The release packager supplies the HTTPS feed and Ed25519 public key. See [Release Engineering](../Development/RELEASE.md#sparkle-release-package).

## Test Target

- Bundle identifier: `com.TheLloydME.AudioMatorTests`
- Generated Info.plist (`GENERATE_INFOPLIST_FILE = YES`)
- Marketing version `1.0`, build `1`
- Deployment target `15.0`
- Swift language mode `5.0`, strict concurrency `complete`
- `TEST_HOST` points at the built `AudioMator.app`; `BUNDLE_LOADER = $(TEST_HOST)`
- No test-target entitlements

The scheme marks the testable non-parallel (`parallelizable = "NO"`) and runs it in Debug with `AUDIOMATOR_TEST_HOST=1`.

## Localization

The Xcode project's development region and only known region are `en-US`. The `Localizable.xcstrings` and `InfoPlist.xcstrings` catalogs both use `en-US` as their source language and compile to `en-US.lproj`. macOS discovers the localization from that directory. US English is also the bundle's fallback language.

## Info.plist

`Config/Info.plist` contains:

- `CFBundleDevelopmentRegion = en-US`
- `CFBundleDisplayName = AudioMator`
- `CFBundleExecutable = $(EXECUTABLE_NAME)`
- `CFBundleIdentifier = $(PRODUCT_BUNDLE_IDENTIFIER)`
- `CFBundleName = $(PRODUCT_NAME)`
- `CFBundlePackageType = APPL`
- `CFBundleShortVersionString = $(MARKETING_VERSION)`
- `CFBundleVersion = $(CURRENT_PROJECT_VERSION)`
- `LSApplicationCategoryType = public.app-category.utilities`
- `NSHumanReadableCopyright = Copyright © 2025-2026 Christopher Lloyd`
- `SUAutomaticallyUpdate = false`
- `SUEnableAutomaticChecks = false`
- `SUEnableInstallerLauncherService = true`
- `SURequireSignedFeed = true`
- `SUSignedFeedFailureExpirationInterval = 0`
- `SUVerifyUpdateBeforeExtraction = true`

`LSMinimumSystemVersion` is injected by Xcode from the deployment target. There are no usage-description keys and no App Transport Security exceptions.

## Entitlements

`Config/AudioMator.entitlements`:

| Entitlement | Value | Purpose |
| --- | --- | --- |
| `com.apple.security.app-sandbox` | `true` | Sandboxed app |
| `com.apple.security.files.user-selected.read-write` | `true` | Read/write files the user selects or authorizes |
| `com.apple.security.files.bookmarks.app-scope` | `true` | Persist and resolve app-scoped security bookmarks across launches |
| `com.apple.security.network.client` | `true` | Outgoing network for explicit online features |
| `com.apple.security.temporary-exception.mach-lookup.global-name` | Bundle identifier with `-spks` and `-spki` suffixes | Access to Sparkle's installer services |

The [ad-hoc packager](../Development/RELEASE.md#sparkle-release-package) preserves `Config/AudioMator.entitlements` and adds `com.apple.security.cs.disable-library-validation` to the signed release app so that it can load frameworks without a Team ID.

Not present:

- incoming network connections,
- Keychain or other capability entitlements.

Production sandbox builds require app-scoped security bookmarks and fail explicitly when creation or resolution fails; see [Security and Data Integrity](../Security/SECURITY_AND_DATA_INTEGRITY.md).

## Swift Package

- Manifest: `Package.swift`
- Package name: `AudioMatorCoreLogic`
- Tools version: 6.0
- Platform: macOS 15
- Library target: `AudioMatorCoreLogic`, compiling a selected Foundation-only subset of `AudioMator/`; the exact source list is maintained in [Testing](../Development/TESTING.md#swiftpm-fast-target)
- Test target: `AudioMatorCoreLogicTests` at `Tests/AudioMatorCoreLogicTests`
- No external package dependencies

This package is a test harness, not the app dependency graph. The exclusions and source list in `Package.swift` must stay Foundation-only.

## External Packages

`AudioMator.xcodeproj/project.pbxproj` and `Package.resolved` pin two external Swift packages:

### `TagLibAudioMetadata`

```text
repositoryURL = "https://github.com/ChrisLloydME/TagLibAudioMetadata.git"
kind = exactVersion
version = 0.8.6
```

`Package.resolved`:

- identity: `taglibaudiometadata`
- version: `0.8.6`
- revision: `3bda42a922d01c9493b4a870cc88f8168d7e5a9f`
- source: [published 0.8.6 tag](https://github.com/ChrisLloydME/TagLibAudioMetadata/tree/0.8.6); generated by normal Xcode package resolution.

Normal-project builds resolve this remote pin. The ignored `.tmp/MappingIntegration.xcworkspace` is generated only by `scripts/validate-release.sh --local-package` for an explicitly requested local candidate and is not part of current dependency resolution. The TagLib binary is the checksum-pinned 2.3.1 revision 3 asset.

### `Sparkle`

```text
repositoryURL = "https://github.com/sparkle-project/Sparkle.git"
kind = exactVersion
version = 2.10.1
```

`Package.resolved`:

- identity: `sparkle`
- version: `2.10.1`
- revision: `ab7d71291238df6e0492143b120c9b696a35f603`
- source: [published 2.10.1 tag](https://github.com/sparkle-project/Sparkle/tree/2.10.1); generated by normal Xcode package resolution.

## Scheme

`AudioMator.xcscheme`:

- Build action includes the app for running, testing, profiling, archiving, and analyzing.
- Test action uses Debug, includes `AudioMatorTests`, sets `parallelizable = "NO"`, and sets `shouldAutocreateTestPlan = "YES"`. In Xcode 27, the autocreated test plan enables code coverage for scheme `build` and `test` actions (while `archive` omits it); Release `xcodebuild ... build` invocations (`scripts/validate-release.sh` and [Build](../Development/BUILD.md#release-build-unsigned)) pass `CLANG_COVERAGE_MAPPING=NO` on the command line so Release artifacts exclude coverage instrumentation across the app and SwiftPM package targets while test builds retain coverage.
- Launch action uses Debug.
- Profile action uses Release.
- Analyze action uses Debug.
- Archive action uses Release and reveals the archive in Organizer.

## Workspace

`project.xcworkspace/xcshareddata/WorkspaceSettings.xcsettings` is an empty dictionary. There are no custom shared workspace-level build locations. Per-user workspace settings can select a different Derived Data style; CLI builds must explicitly pass `-derivedDataPath .deriveddata-codex`, which is authoritative for this repository. Do not edit or commit personal IDE settings.

## CI Environment

`.github/workflows/core-logic.yml` (`Validation`):

```yaml
env:
  DEVELOPER_DIR: /Applications/Xcode.app/Contents/Developer
```

- Triggers: pull requests and pushes to `main`.
- Concurrency: grouped by workflow and pull-request number or ref; `cancel-in-progress` is enabled only for `pull_request` runs.
- Runner label: `xcode-27`.
- Single `xcode-test` job (45-minute timeout): checks out with pinned `actions/checkout` and `persist-credentials: false`, runs `xcodebuild -version` and `swift --version`, then runs `bash scripts/validate-release.sh --tests-only` on `pull_request` or full `bash scripts/validate-release.sh` on `push` to `main`.
- The gate disables signing, records evidence under `.deriveddata-codex/Validation/`, and uploads that directory with pinned `actions/upload-artifact` (14-day retention) on success or failure.
- The workflow has read-only repository permissions and no release job.

`.github/workflows/release.yml` (`Draft macOS Release`) uses `workflow_dispatch` on the default branch and takes the expected release tag and an optional `upload_dsym` flag (default `false`). It runs a single `draft` job in the protected `release` Environment on `xcode-27` with `contents: write`, validates the `SPARKLE_PUBLIC_KEY` Environment variable before building, stages packaged outputs and any optional dSYM archive in a per-run-attempt directory under `RUNNER_TEMP` (passing a non-existent subdirectory to the packager), streams the `SPARKLE_PRIVATE_KEY` Environment secret only into the packaging step with `--expected-public-key "$SPARKLE_PUBLIC_KEY"`, uploads the signed ZIP and appcast directly to the draft, and cleans up its staging directory with `always()` after verifying the path scope. See [Release Engineering](../Development/RELEASE.md#draft-macos-release-in-github-actions).

The runner and toolchain path are external provisioning details. The repository expects stable `/Applications/Xcode.app`, not an older versioned Xcode directory.

## Local Persistence

### UserDefaults keys

All app preferences use `UserDefaults.standard` except when running as the test host, which uses an isolated suite (`AudioMatorTestHost.preferences`).

| Key | Content |
| --- | --- |
| `watchedFolderRecords` | JSON `[WatchedFolderRecord]` with security-scoped bookmark data and optional last known path |
| `watchedFolderRecords.corruptBackup` | Quarantined corrupt bookmark payload |
| `fileAccessGrantRecords` | JSON `[FileAccessGrantRecord]` with bookmark data and optional last known path |
| `fileAccessGrantRecords.corruptBackup` | Quarantined corrupt grant payload |
| `metadata.conflictPolicy` | `MetadataConflictPolicy` raw value; default `mergeNonConflicting` |
| `middleList.visibleColumns` | Ordered visible column raw values |
| `middleList.sort.column` | Sort column raw value |
| `middleList.sort.ascending` | Sort direction |
| `toolbar.visibleButtons` | Visible toolbar button raw values |
| `inspector.metadata.visibleFields` | Visible Inspector field raw values |
| `settings.selectedTab` | Last selected settings tab; legacy `toolbar`, `columns` and `inspector` values map to Interface |
| `museAmpSupportEnabled` | MuseAmp compatibility toggle |
| `hasCompletedWelcomeSplash` | Welcome completion flag |
| `completedWelcomeSplashVersion` | Last completed welcome version (currently 4) |
| `suppressesUnsavedInspectorDiscardWarning` | Discard-warning suppression |
| `hasLaunchedBefore` | First-launch window centering flag |
| `SUHasLaunchedBefore` | Sparkle 2.10.1 first-launch marker (written in packaged releases) |
| `SUEnableAutomaticChecks` | Sparkle 2.10.1 opt-in automatic update check preference (written when changed during the Welcome screen or in Settings → General) |
| `SUAutomaticallyUpdate` | Sparkle 2.10.1 opt-in automatic update download/install-on-quit preference (written when changed during the Welcome screen, in Settings → General, or in Sparkle's update prompt) |
| `SULastCheckTime` | Sparkle 2.10.1 timestamp of the last update check |
| `SUSkippedVersion`, `SUSkippedMajorVersion`, `SUSkippedMajorSubreleaseVersion` | Sparkle 2.10.1 skipped-update identifiers, written only if the user skips an update and cleared when reset |
| `SUUpdateGroupIdentifier` | Sparkle 2.10.1 phased-rollout group ID, written only if an appcast item uses phased rollouts |

Verified against pinned Sparkle 2.10.1 (`ab7d71291238df6e0492143b120c9b696a35f603`) on 2026-12-07: `Config/Info.plist` sets `SUEnableAutomaticChecks = false`, `SUAutomaticallyUpdate = false`, and `SUSignedFeedFailureExpirationInterval = 0`, and omits `SUAllowsAutomaticUpdates` so `allowsAutomaticUpdates` tracks `automaticallyChecksForUpdates`. AudioMator exposes only `automaticallyChecksForUpdates` and `automaticallyDownloadsUpdates` on the Welcome screen's Automatic Software Updates page and in **Settings → General → Updates** and does not enable system profiling or feed overrides; Sparkle therefore writes `SUEnableAutomaticChecks` and `SUAutomaticallyUpdate` only when the user changes those settings, and does not write `SUInitialFailedFeedSigningValidationDate` (clearing it on a verified signed feed) or profiling/feed-override defaults keys in normal operation. Disabling `automaticallyDownloadsUpdates` updates Sparkle's future download preference only; by Sparkle 2.10.1 design (`SPUUpdaterDelegate.h` / `SPUAutomaticUpdateDriver`), if an update has already finished preparing for install-on-quit, Sparkle's installer handoff still attempts to install it when the app terminates.

### Files

| Path | Content | Limit |
| --- | --- | --- |
| `Application Support/AudioMator/SaveIssueLog.json` | Save issue entries (file names + messages, ISO-8601 dates) | 200 entries |
| `Application Support/AudioMator/RenameJournal/` | Versioned rename-recovery manifests (`prepared`/`committed`) and the stable `rename-journal.lock`; recorded paths and file-entry identity evidence only, no metadata or drafts | Removed after verified restore, acknowledgement, or verified completion |
| `<Caches>/<bundleID>/org.sparkle-project.Sparkle/PersistentDownloads/` | Sparkle 2.10.1 downloaded update archives (`SPUDownloader`) | Resolved via `NSCachesDirectory` in the calling process; because AudioMator does not enable `SUEnableDownloaderService`, downloads run inside the app's sandbox container; entries older than 10 days are pruned |
| `<Caches>/<bundleID>/org.sparkle-project.Sparkle/Installation/` | Sparkle 2.10.1 extracted update staging (`Autoupdate`) | Resolved via `NSCachesDirectory` in the calling process (`Autoupdate`, launched outside the app sandbox by `Installer.xpc`), so the exact cache root depends on that process's sandbox state (for example, `~/Library/Caches/<bundleID>/org.sparkle-project.Sparkle/Installation/` for user-domain installs); entries older than 10 days are pruned |

Audio files themselves are not copied into app storage.

## Network Configuration

- All app requests use `URLSession.shared`; there is no custom session configuration, proxy, cookie, cache, or certificate pinning.
- MusicBrainz, iTunes, and LRCLIB requests use a 15-second timeout.
- GitHub release-note requests set no explicit timeout. Sparkle handles its own feed and download requests.
- No API keys, tokens, or Keychain usage by app network requests (release packaging uses the maintainer's login Keychain or stdin signing key).
- No ATS exceptions.
- No privacy manifest (`PrivacyInfo.xcprivacy`).

Endpoints and request data are documented in [Online Metadata](../Architecture/ONLINE_METADATA.md).

## Related Documents

- [Build](../Development/BUILD.md)
- [Release Engineering](../Development/RELEASE.md)
- [Security and Data Integrity](../Security/SECURITY_AND_DATA_INTEGRITY.md)
