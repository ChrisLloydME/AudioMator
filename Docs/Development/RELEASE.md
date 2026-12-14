# Release Engineering

This document describes the repository's release gate and the maintainer steps for distribution.

## What Is Implemented

| Capability | Status |
| --- | --- |
| Version/build values in the Xcode project | Implemented as static build settings |
| Unsigned Debug/Release build | Implemented; `scripts/validate-release.sh` builds unsigned Release |
| Unsigned Xcode Archive | Not part of the current gate; last recorded with published 0.8.0 ([historical evidence](../Engineering/HISTORY/TAGLIB_080_RELEASE_READINESS_2026-11-16.md#unsigned-archive)) |
| Unsigned app-hosted test run in CI | Implemented |
| Release artifact validation | Checks bundle ID, deployment versions, Mach-O platforms, key universal binaries, absence of LLVM coverage/profile sections, and bundled licenses |
| Sparkle ZIP and appcast | `scripts/package-sparkle-update.py` checks the matching dSYM, strips the app executable, and creates and verifies the ad-hoc signed app, EdDSA-signed ZIP and signed feed |
| Developer ID signing, notarization, DMG/PKG packaging | **Not automated** |
| GitHub Release draft and asset upload | The manual `Draft macOS Release` workflow uploads the verified ZIP and appcast |
| Git tag creation | GitHub creates the new tag for the draft's target commit when the draft is published. The local packaging path uses a maintainer-created tag |
| In-app update installation | Sparkle checks and installs on user request in a packaged release, with opt-in automatic checks and downloads in Settings → General (disabled by default) |
| Changelog generation | No `CHANGELOG.md`; `Draft macOS Release` passes `--generate-notes` to seed GitHub Release draft notes for maintainer review |
| Version bump automation | **Not implemented** |

The `Validation` workflow runs `bash scripts/validate-release.sh --tests-only` on pull requests and the full `bash scripts/validate-release.sh` gate on `main` pushes, uploading test logs and `.xcresult` evidence. The separate `Draft macOS Release` workflow prepares a draft on manual request and runs the full `bash scripts/validate-release.sh` gate before signing. A failing mapping regression blocks release even when unrelated tests pass. See [the metadata test contract](METADATA_TEST_STRATEGY.md).

## Versioning

| Value | Location | Current value |
| --- | --- | --- |
| Marketing version | `MARKETING_VERSION` in `project.pbxproj` | `3.0.3` |
| Build number | `CURRENT_PROJECT_VERSION` in `project.pbxproj` | `3613` |
| Release tag | GitHub Releases, in the form `V<version>B<build>` | `V3.0.3B3613` |

Increase the numeric build number for every update. Sparkle compares the appcast build with the installed `CFBundleVersion`. Keep the GitHub tag format for users on 3.0.2 and earlier, which still use it to find the first Sparkle release.

Both Debug and Release currently share the same marketing/build values but use different bundle identifiers. A release build must use the Release bundle ID (`com.LloydME.AudioMator`); Debug is `com.TheLloydME.AudioMator.Beta`.

## Draft macOS Release in GitHub Actions

1. Prepare the release commit on the default branch with the intended version and build. Leave the version tag available for the workflow's draft.
2. In GitHub Settings, configure the `release` Environment to allow only the `main` branch. Set its `SPARKLE_PRIVATE_KEY` secret from the Base64 export of the existing production signing key, and set its `SPARKLE_PUBLIC_KEY` Environment variable to the matching 32-byte Base64 `SUPublicEDKey` verified from the trusted production build (for example, the shipped build `3610` bundle's `Info.plist`). Remove any repository-level copy of the private key after verifying the Environment secret is configured. Keep a secure backup and reuse the original key across releases. [GitHub Environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments)
3. Open **Actions → Draft macOS Release → Run workflow**, choose `main`, and enter the intended tag (for example, `V3.0.3B3613`). The tag must be unused and its build number must exceed the latest stable release. Before building, the workflow checks both tag conditions and validates that `SPARKLE_PUBLIC_KEY` is configured as a valid 32-byte Base64 Ed25519 public key. After the release gate passes, it verifies the tag matches the validated app, stages packaged files and any optional dSYM archive in a per-run-attempt directory under `RUNNER_TEMP`, passes `--expected-public-key "$SPARKLE_PUBLIC_KEY"` to `scripts/package-sparkle-update.py` so packaging fails closed before signing if `SPARKLE_PRIVATE_KEY` does not derive to the pinned production public key, uploads the signed files directly to the draft for the run's commit, and cleans up its staging directory with `always()` after verifying the path scope.
4. Complete the [staged update checks](#staged-update-checks), review the draft and its notes, then publish it as the latest stable release. The packaged app's feed is `/releases/latest/download/appcast.xml`, and the appcast points to the versioned ZIP on the same release. Confirm both URLs return the generated files after publishing. [GitHub release asset links](https://docs.github.com/en/repositories/releasing-projects-on-github/linking-to-releases)

Enable `upload_dsym` when starting the workflow to keep the matching debug symbols as a separate `AudioMator-<build>-dSYM` Actions artifact for seven days. Download and retain it for crash symbolication. The option is off by default because anyone signed in to GitHub with read access to this public repository can download the artifact. The release draft contains the app ZIP and appcast. [Downloading workflow artifacts](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/download-workflow-artifacts)

If an upload fails after GitHub creates the draft, inspect the draft for missing assets. The workflow refuses to overwrite it on retry.

## Local Release Procedure

1. Set the version and build number and confirm the Release bundle ID.
2. Run `bash scripts/validate-release.sh`. This checks docs, runs the core and serial app-hosted tests, then validates a clean unsigned Release build. See [Testing](TESTING.md#release-gate-evidence) for the required evidence.
3. Smoke-test the release workflows on temporary audio copies, including import, edits, saves, rename, renumber, and error reporting. Complete the staged update checks below.
4. Create the signed ZIP and appcast. Publish the matching stable GitHub Release with its ZIP and release notes. Publish the signed appcast at the URL embedded in the ZIP after its download URL is available. Confirm both URLs serve the generated bytes.

### Sparkle release package

Decide the permanent HTTPS appcast URL before distributing the first Sparkle build. Create a production signing key once in the release maintainer's login Keychain and back it up securely offline. Use a separate account and feed for staging. Keep using the same production key and URL across releases so installed versions can find and verify future updates.

```bash
sparkle_tools=.deriveddata-codex/SourcePackages/artifacts/sparkle/Sparkle/bin
"$sparkle_tools/generate_keys" --account AudioMator-release

python3 scripts/package-sparkle-update.py \
  .deriveddata-codex/Build/Products/Release/AudioMator.app \
  .deriveddata-codex/AudioMator-3613 \
  --keychain-account AudioMator-release \
  --expected-public-key '<32-byte-base64-SUPublicEDKey>' \
  --appcast-url 'https://updates.example.com/audiomator/appcast.xml' \
  --download-url 'https://github.com/ChrisLloydME/AudioMator/releases/download/V3.0.3B3613/AudioMator.3613.zip'
```

Replace the example feed URL and `--expected-public-key` placeholder with the real endpoint and production `SUPublicEDKey`. Pass the unsigned Release app with its sibling `AudioMator.app.dSYM` and a new output directory whose parent already exists. The packager checks the arm64 and x86_64 UUIDs against the dSYM, then uses `xcrun strip -S -x` on the main executable in a temporary app copy. When `--expected-public-key` is supplied, it fails closed before modifying `Info.plist` or signing if the signing key does not derive to that exact 32-byte Base64 Ed25519 public key. It embeds the feed URL and public key, checks the bundled Sparkle license against the signing tools' distribution, and signs embedded code before the app. It verifies the signed executable still matches the dSYM. Store the original dSYM with the build number before cleaning the Xcode build products. [Apple's guide to debug symbols](https://developer.apple.com/documentation/xcode/building-your-app-to-include-debugging-information)

Use `--keychain-account` for Keychain or `--key-file` for an export path. With `--key-file -`, the script reads the private key from stdin once before starting any external command, isolates non-signing child processes with `DEVNULL` stdin, and passes key bytes only to 32-byte seed public-key derivation and Sparkle signing/verification. It emits `AudioMator.<build>.zip` and `appcast.xml` after verifying both signatures. Optional `--release-notes` accepts HTML to embed in the signed feed. Publish the appcast byte for byte. Editing it invalidates the signature.

The app is ad-hoc signed with App Sandbox and Hardened Runtime. The packager signs Sparkle's `Installer.xpc`, `Downloader.xpc` (preserving entitlements), `Autoupdate`, `Updater.app`, and embedded frameworks before signing the app, expands `$(PRODUCT_BUNDLE_IDENTIFIER)` in Sparkle's Mach lookup entitlements from `Config/AudioMator.entitlements`, and adds `com.apple.security.cs.disable-library-validation` only to the ad-hoc app whose embedded frameworks lack a Team ID. Sparkle requires valid signatures for both the feed and the archive. GitHub publication and Apple notarization are separate maintainer operations. macOS may ask the user to authorize opening a first installation of the ad-hoc release.

### Staged update checks

Use two increasing Release builds, signed with the same staging key and configured for the same staging appcast. Package the older build as the initial install. Publish only the newer build to that feed.

- **Clean install and `Autoupdate` relaunch:** On a clean test account or Mac, install the older candidate from a downloaded ZIP and verify first launch. Verify **Settings → General → Updates** defaults to both automatic-update switches off, test enabling **Automatically Check for Updates** and **Automatically Download Updates**, exercise both **Check for Updates…** buttons, accept the update, and verify Sparkle's `Autoupdate` replaces the bundle and relaunches the new version.
- **Manual upgrade from 3.0.2 and build 3610 bookmark migration (on-device acceptance):** On a test account with 3.0.2 or build `3610` settings, watched folders, and saved file-access grants to temporary audio files, install the candidate over the prior release and relaunch. Verify preferences, watched folders, and file-access grants across a clean quit and relaunch under the `com.apple.security.files.bookmarks.app-scope` entitlement; confirm that any legacy unscoped bookmarks that cannot resolve fail explicitly with the Settings → File Access re-authorization warning rather than silently breaking, and verify re-authorizing them persists across subsequent launches and Sparkle `Autoupdate` restarts.
- **Continuing upgrade for build 3610 users:** Build `3610` was previously published and withdrawn; do not reuse `V3.0.3B3610`, and publish the next release with a higher build number and unused tag. Verify that an installed build `3610` candidate discovers, verifies, installs, and relaunches cleanly via `Autoupdate` onto a higher-build staging release signed with the same key, and repeat the bookmark restoration and re-authorization check above.
- **Quit and restart protection:** Exercise normal Quit, Dock Quit, background Quit, and Sparkle's install-on-quit / `Autoupdate` restart path. Request an update restart during a save or rename and verify the app stays open until the operation completes and the user retries. With a dirty Inspector or Metadata Editor draft, verify **Keep Editing** preserves the draft and **Discard and Quit** completes the restart. Also stage an automatic update until prepared, turn off **Automatically Download Updates**, and quit to confirm quit protection runs normally and verify Sparkle's staged install-on-quit behavior on device. When AudioMator is inactive and a quit confirmation or busy notice is needed, verify the app activates to show the alert, while clean idle quits do not prompt.
- **Tampered feed or archive rejection:** Verify that a modified feed or archive is rejected. Keep the public update channel on the last known-good release until installation, relaunch, and file access have been verified.

## CI

`.github/workflows/core-logic.yml` (`Validation`):

- cancels superseded `pull_request` runs via workflow concurrency while allowing `main` pushes to run to completion,
- runs a single `xcode-test` job (45-minute timeout): `bash scripts/validate-release.sh --tests-only` on `pull_request` (docs, policy, core tests, and the complete serial Debug app-hosted suite), and the full `bash scripts/validate-release.sh` gate on `push` to `main` (adding the clean unsigned Release build and `scripts/validate-macos-artifact.sh`),
- uploads `.deriveddata-codex/Validation/` evidence with `actions/upload-artifact` (14-day retention), including on failure.

Validation has read-only repository permissions, pinned action commits without persisted checkout credentials, and no signing secrets. The [manual draft workflow](#draft-macos-release-in-github-actions) runs the full release gate in a single `draft` job protected by the `release` Environment. That job uses `contents: write` to upload the signed ZIP and appcast directly to the draft, validates the pinned `SPARKLE_PUBLIC_KEY` Environment variable before building and passes `--expected-public-key` to the packager, stages outputs in a per-run-attempt directory under `RUNNER_TEMP`, and cleans up that directory with `always()` after verifying the path scope. Checkout is pinned to a commit and does not persist credentials. Only the signing step receives the private key, and the workflow streams it to the packager without writing an export to disk.

## Compatibility Checks

- Deployment target: macOS 15.0. The validation script enforces that the bundle's `LSMinimumSystemVersion` equals 15.0 and that no Mach-O in the bundle declares a higher minimum.
- Architecture: the validator requires `arm64` and `x86_64` in the app, TagLib, Sparkle, Installer XPC, Autoupdate and Updater.app. Every embedded Mach-O must target macOS, and every Mach-O slice under `Contents` must be free of LLVM coverage/profile instrumentation sections (`__llvm_cov*`, `__llvm_prf_*`).
- Package: exact `TagLibAudioMetadata` 0.8.5 pin (revision `4abb29d4ba73db6abb14079e5a1382b4bdeb9b76`) and `Sparkle` 2.10.1 pin (revision `ab7d71291238df6e0492143b120c9b696a35f603`). A dependency update requires a full test pass, format smoke tests, and privacy/notice review.
- Swift: Xcode 27.2 stable toolchain; Swift 5 language mode with complete strict concurrency.

There is no automated compatibility matrix for older macOS versions or prerelease toolchains.

## Release Notes and Changelog

There is no `CHANGELOG.md`. The `Draft macOS Release` workflow seeds the GitHub Release draft with `gh release create --generate-notes` (it does not generate `<description>` HTML inside `appcast.xml`, though `scripts/package-sparkle-update.py` accepts optional `--release-notes` HTML for local packaging). Review and edit the draft notes before publishing; the app displays GitHub release notes fetched from the Releases API (drafts filtered, prereleases included, first 50 releases requested).

For each release, write notes that state:

- user-visible changes,
- behavior changes or removed features,
- known limitations and regressions,
- dependency updates,
- privacy/network changes,
- minimum macOS version.

## Dependency Updates

Both `TagLibAudioMetadata` and `Sparkle` are pinned to exact versions in `project.pbxproj` and `AudioMator.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`.

`TagLibAudioMetadata` update procedure:

1. Change the exact version requirement in the Xcode project.
2. Resolve packages and confirm the `Package.resolved` version and revision.
3. Build and run the full app-hosted suite, especially `TagLibReadWriteIntegrationTests`, `MappingPackageConformanceTests`, and conflict tests; then run `bash scripts/validate-release.sh`.
4. Smoke-test every committed fixture format on temporary copies.
5. Review the package's release notes for behavior changes.
6. Update [Dependency Limitations](../Reference/DEPENDENCY_LIMITATIONS.md), [Acknowledgements and Privacy](../ACKNOWLEDGEMENTS_AND_PRIVACY.md), and [Third-Party Notices](../THIRD_PARTY_NOTICES.md).
7. Confirm the TagLib version reported by the embedded `TagLibAudioMetadataTagLib.framework` and update `AudioMator/Core/Legal/LicenseDisclosure.swift` if it changed.
8. Replace the bundled TagLib, utfcpp, or TagLibAudioMetadata license texts if the new package ships different upstream texts.
9. Record the dependency change in release notes.

`Sparkle` update procedure:

1. Change the exact version requirement in `project.pbxproj` and confirm `Package.resolved`.
2. Sync `AudioMator/Resources/Licenses/Sparkle-LICENSE.txt` with the new Sparkle distribution's `LICENSE`, and update `AudioMator/Core/Legal/LicenseDisclosure.swift` (and `LicenseDisclosureTests.swift` if notices or version markers changed).
3. Review `scripts/validate-macos-artifact.sh`, `scripts/package-sparkle-update.py`, `Config/Info.plist`, and `Config/AudioMator.entitlements` for changed helper binaries, XPC services, plist keys, or `UserDefaults`/`Caches` persistence behavior.
4. Update [Configuration](../Reference/CONFIGURATION.md), [Build](BUILD.md), [Acknowledgements and Privacy](../ACKNOWLEDGEMENTS_AND_PRIVACY.md), [Third-Party Notices](../THIRD_PARTY_NOTICES.md), [Security and Data Integrity](../Security/SECURITY_AND_DATA_INTEGRITY.md), `AGENTS.md`, `README.md`, and this page.
5. Run `bash scripts/validate-release.sh` (including `LicenseDisclosureTests` and `scripts/tests/test_package_sparkle_update.py`) and complete [staged update checks](#staged-update-checks).
6. Record the dependency change in release notes.

There is no Dependabot/Renovate configuration and no automated dependency update.

## License and Notice Review

Before distribution, verify the legal paperwork that ships inside the app:

- `validate-macos-artifact.sh` checks that the six [bundled license files](../THIRD_PARTY_NOTICES.md) are present and non-empty in the Release app's `Contents/Resources` directory.
- Settings → About → Acknowledgements lists AudioMator, TagLib, TagLibAudioMetadata, utf8-cpp (utfcpp), and Sparkle, and every license button opens a non-empty text.
- The TagLib entry names both the LGPL-2.1 and MPL-1.1 paths.
- The acknowledged `TagLibAudioMetadata` and `Sparkle` versions match `Package.resolved`, and the acknowledged TagLib version matches the bundled framework's reported version.
- `Docs/THIRD_PARTY_NOTICES.md` and `Docs/ACKNOWLEDGEMENTS_AND_PRIVACY.md` match the shipped resources.
- The corresponding TagLib source for the bundled version is reachable, and the release notes identify the TagLib and `TagLibAudioMetadata` versions. If the package applies patches, link to the exact modified source rather than only the upstream tag.
- `AudioMatorTests/Unit/Core/LicenseDisclosureTests.swift` passes.

The app's own AGPL-3.0 source is public at <https://github.com/ChrisLloydME/AudioMator>; the release notes should link to the repository and to the upstream TagLib source.

## Rollback and Recovery

- If a bad build is listed in the update feed, update or remove its `appcast.xml` (on GitHub Releases using `/releases/latest/download/appcast.xml`, revert `latest` only to a previous release that still ships a valid signed `appcast.xml`, or publish a higher-build fix). Reverting `latest` to a pre-Sparkle release (such as `V3.0.2B3609` or earlier) causes `/releases/latest/download/appcast.xml` to return HTTP 404 and breaks update checks for installed Sparkle clients; if no earlier Sparkle release is safe to mark `latest`, publish a higher-build fix or keep a valid signed feed at the configured URL. For custom feeds, remove the bad entry, re-sign the appcast, and publish it. Prepare a corrected build with a higher build number and unused tag for users who already installed it.
- Keep the previous release artifact available for users who need to reinstall.
- Users confirm each installation.

## Release Checklist

- [ ] Version/build updated in both configurations and tag not previously published.
- [ ] Release bundle ID confirmed.
- [ ] `swift test` passes.
- [ ] `bash scripts/validate-release.sh` passes (docs, policy, core, serial app-hosted, clean Release build, artifact).
- [ ] Temporary-fixture smoke tests pass.
- [ ] License and notice review above passes, including the six bundled license texts in the Release bundle.
- [ ] In-app Acknowledgements lists every bundled component and opens every license text.
- [ ] Privacy/third-party docs reviewed for dependency or network changes.
- [ ] Signed ZIP and appcast generated and verified.
- [ ] Staged manual migration and Sparkle update checks passed.
- [ ] GitHub Release tag is `V<version>B<build>`.
- [ ] Public appcast and ZIP match the verified artifacts.
- [ ] Release notes published.

## Related Documents

- [Build](BUILD.md)
- [Testing](TESTING.md)
- [Configuration](../Reference/CONFIGURATION.md)
- [Dependency Limitations](../Reference/DEPENDENCY_LIMITATIONS.md)

Local package candidates may be validated with the explicit `--local-package` option documented in [Build](BUILD.md#local-package-candidate-gate). Candidate acceptance does not authorize publication or establish that the current published dependency is repaired. Source-declared core/app test inventories and critical save journeys are mandatory evidence; missing named tests or skipped/expected-failure results block the gate. See the [published 0.8.3 adoption](../Engineering/TAGLIB_083_ADOPTION_2026-11-25.md) for the earlier Store ID validation, the [0.8.1 Debug adoption](../Engineering/TAGLIB_081_DEBUG_ADOPTION_2026-11-17.md) for an earlier pin, and the [2026-11-18 cleanup acceptance](../Engineering/AUDIOMATOR_LEGACY_CLEANUP_ACCEPTANCE_2026-11-18.md); the earlier [state-coverage evidence](../Engineering/HISTORY/METADATA_STATE_COVERAGE_2026-11-11.md) describes a local candidate and remains historical.
