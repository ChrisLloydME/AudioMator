import base64
import io
import os
from pathlib import Path
import plistlib
import runpy
import subprocess
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import Mock, patch
import xml.etree.ElementTree as ET


ROOT = Path(__file__).resolve().parents[2]
PACKAGER = runpy.run_path(ROOT / "scripts/package-sparkle-update.py")


class SparklePackagingTests(unittest.TestCase):
    def test_stdin_key_is_reused_without_passing_it_in_arguments(self):
        public = bytes(range(32))
        exported = base64.b64encode(bytes(64) + public) + b"\n"
        with tempfile.TemporaryDirectory() as directory:
            work = Path(directory)
            with patch("sys.stdin", io.TextIOWrapper(io.BytesIO(exported))):
                sign, embedded = PACKAGER["update_signer"](work, None, "-", work)
            self.assertEqual(base64.b64decode(embedded), public)
            with patch("subprocess.run", return_value=subprocess.CompletedProcess([], 0, b"signature\n")) as run:
                self.assertEqual(sign("-p", work / "release.zip"), "signature")
                sign("--verify", work / "release.zip", "signature")
            for call in run.call_args_list:
                self.assertEqual(call.args[0][:3], (work / "sign_update", "--ed-key-file", "-"))
                self.assertEqual(call.kwargs["input"], exported)
                self.assertEqual(call.kwargs["cwd"], work)
                self.assertNotIn("stdin", call.kwargs)
            self.assertEqual(list(work.iterdir()), [])

    def test_key_file_and_keychain_modes_use_expected_stdin_policy(self):
        seed = bytes(range(1, 33))
        exported_seed = base64.b64encode(seed) + b"\n"
        derived_public = base64.b64encode(bytes(range(32, 64))).decode("ascii")
        with tempfile.TemporaryDirectory() as directory:
            work = Path(directory)
            key_path = work / "sparkle.key"
            key_path.write_bytes(exported_seed)

            with patch("subprocess.check_output", return_value=(derived_public + "\n").encode()) as derive:
                sign, embedded = PACKAGER["update_signer"](work, None, str(key_path), work)
            self.assertEqual(embedded, derived_public)
            derive.assert_called_once()
            self.assertEqual(derive.call_args.args[0][:3], ("xcrun", "swift", "-e"))
            self.assertEqual(derive.call_args.kwargs["input"], seed)
            with patch("subprocess.run", return_value=subprocess.CompletedProcess([], 0, b"sig\n")) as run:
                self.assertEqual(sign("-p", work / "release.zip"), "sig")
            self.assertEqual(run.call_args.args[0][:3], (work / "sign_update", "--ed-key-file", "-"))
            self.assertEqual(run.call_args.kwargs["input"], exported_seed)
            self.assertNotIn("stdin", run.call_args.kwargs)

            with patch("subprocess.check_output", return_value=derived_public + "\n") as gen:
                sign_keychain, keychain_public = PACKAGER["update_signer"](work, "AudioMator-test", None, work)
            self.assertEqual(keychain_public, derived_public)
            gen.assert_called_once_with(
                (work / "generate_keys", "--account", "AudioMator-test", "-p"),
                stdin=subprocess.DEVNULL,
                text=True,
            )
            with patch("subprocess.run", return_value=subprocess.CompletedProcess([], 0, b"sig\n")) as run:
                self.assertEqual(sign_keychain("-p", work / "release.zip"), "sig")
            self.assertEqual(run.call_args.args[0][:3], (work / "sign_update", "--account", "AudioMator-test"))
            self.assertEqual(run.call_args.kwargs["stdin"], subprocess.DEVNULL)
            self.assertNotIn("input", run.call_args.kwargs)

    def test_stdin_packaging_isolates_non_signing_subprocesses_and_covers_32_byte_seed(self):
        seed = bytes(range(1, 33))
        exported_seed = base64.b64encode(seed) + b"\n"
        derived_public = base64.b64encode(bytes(range(100, 132))).decode("ascii")
        x86_uuid = "B982D243-DB8D-3802-B259-0250DFB0CAB1"
        arm_uuid = "725F3AFA-533A-37EB-BB9F-B442E7FFC92E"

        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            app = root / "AudioMator.app"
            executable = app / "Contents/MacOS/AudioMator"
            dwarf = root / "AudioMator.app.dSYM/Contents/Resources/DWARF/AudioMator"
            executable.parent.mkdir(parents=True)
            executable.write_bytes(b"fake-mach-o")
            dwarf.parent.mkdir(parents=True)
            dwarf.write_bytes(b"fake-dwarf")

            info = plistlib.loads((ROOT / "Config/Info.plist").read_bytes())
            info.update(
                CFBundleExecutable="AudioMator",
                CFBundleIdentifier="com.LloydME.AudioMator",
                CFBundleShortVersionString="3.0.3",
                CFBundleVersion="3610",
                LSMinimumSystemVersion="15.0",
            )
            (app / "Contents/Info.plist").write_bytes(plistlib.dumps(info))

            license_bytes = b"Sparkle test license\n"
            bundled_license = app / "Contents/Resources/Sparkle-LICENSE.txt"
            bundled_license.parent.mkdir(parents=True)
            bundled_license.write_bytes(license_bytes)

            sparkle_current = app / "Contents/Frameworks/Sparkle.framework/Versions/Current"
            for rel in ("XPCServices/Installer.xpc", "XPCServices/Downloader.xpc", "Updater.app"):
                (sparkle_current / rel).mkdir(parents=True)
            (sparkle_current / "Autoupdate").write_bytes(b"fake-autoupdate")

            sparkle_dist = root / "sparkle-dist"
            tools = sparkle_dist / "bin"
            tools.mkdir(parents=True)
            (sparkle_dist / "LICENSE").write_bytes(license_bytes)

            logs = root / "logs"
            logs.mkdir()
            fake_bin = root / "fake-bin"
            fake_bin.mkdir()

            def write_tool(path, script):
                path.write_text(script)
                path.chmod(0o700)

            write_tool(fake_bin / "bash", f"""#!{sys.executable}
import pathlib, sys
logs = pathlib.Path({str(logs)!r})
(logs / "validator-stdin.bin").write_bytes(sys.stdin.buffer.read())
(logs / "validator-args.txt").write_text("\\n".join(sys.argv[1:]))
""")
            write_tool(fake_bin / "xcrun", f"""#!{sys.executable}
import pathlib, sys
logs = pathlib.Path({str(logs)!r})
subcommand = sys.argv[1]
data = sys.stdin.buffer.read()
if subcommand == "swift":
    (logs / "swift-stdin.bin").write_bytes(data)
    print({derived_public!r})
elif subcommand == "dwarfdump":
    with (logs / "other-stdin.bin").open("ab") as fh:
        fh.write(data)
    target = sys.argv[-1]
    print(f"UUID: {x86_uuid} (x86_64) {{target}}")
    print(f"UUID: {arm_uuid} (arm64) {{target}}")
elif subcommand == "strip":
    with (logs / "other-stdin.bin").open("ab") as fh:
        fh.write(data)
else:
    sys.exit(f"Unexpected xcrun subcommand: {{subcommand}}")
""")
            write_tool(fake_bin / "ditto", f"""#!{sys.executable}
import pathlib, shutil, sys
logs = pathlib.Path({str(logs)!r})
with (logs / "other-stdin.bin").open("ab") as fh:
    fh.write(sys.stdin.buffer.read())
args = sys.argv[1:]
if args[:1] == ["-c"]:
    src, dst = pathlib.Path(args[-2]), pathlib.Path(args[-1])
    shutil.copyfile(src / "Contents/Info.plist", logs / "packaged-info.plist")
    dst.write_bytes(b"fake-zip-archive")
else:
    shutil.copytree(args[0], args[1])
""")
            write_tool(fake_bin / "codesign", f"""#!{sys.executable}
import pathlib, sys
logs = pathlib.Path({str(logs)!r})
with (logs / "other-stdin.bin").open("ab") as fh:
    fh.write(sys.stdin.buffer.read())
""")
            write_tool(tools / "sign_update", f"""#!{sys.executable}
import pathlib, sys
logs = pathlib.Path({str(logs)!r})
data = sys.stdin.buffer.read()
calls = logs / "sign-calls.txt"
index = len(calls.read_text().splitlines()) if calls.exists() else 0
(logs / f"sign-stdin-{{index}}.bin").write_bytes(data)
with calls.open("a") as fh:
    fh.write(" ".join(sys.argv[1:]) + "\\n")
if "-p" in sys.argv[1:]:
    print("fake-ed25519-signature")
""")

            output_dir = root / "packaged-output"
            result = subprocess.run(
                [
                    sys.executable,
                    str(ROOT / "scripts/package-sparkle-update.py"),
                    str(app),
                    str(output_dir),
                    "--key-file", "-",
                    "--expected-public-key", derived_public,
                    "--sparkle-tools", str(tools),
                    "--appcast-url", "https://example.test/appcast.xml",
                    "--download-url", "https://example.test/AudioMator.3610.zip",
                ],
                input=exported_seed,
                env=os.environ | {"PATH": f"{fake_bin}:{os.environ['PATH']}"},
                capture_output=True,
                check=False,
            )
            self.assertEqual(result.returncode, 0, result.stderr.decode())

            self.assertEqual((logs / "validator-stdin.bin").read_bytes(), b"")
            self.assertEqual(
                (logs / "validator-args.txt").read_text().splitlines(),
                [str(ROOT / "scripts/validate-macos-artifact.sh"), str(app)],
            )
            self.assertEqual((logs / "other-stdin.bin").read_bytes(), b"")
            self.assertEqual((logs / "swift-stdin.bin").read_bytes(), seed)

            sign_calls = (logs / "sign-calls.txt").read_text().splitlines()
            self.assertEqual(len(sign_calls), 4)
            for index in range(4):
                self.assertEqual((logs / f"sign-stdin-{index}.bin").read_bytes(), exported_seed)

            packaged_info = plistlib.loads((logs / "packaged-info.plist").read_bytes())
            self.assertEqual(packaged_info["SUPublicEDKey"], derived_public)
            self.assertEqual(packaged_info["SUFeedURL"], "https://example.test/appcast.xml")
            self.assertTrue((output_dir / "AudioMator.3610.zip").is_file())
            self.assertTrue((output_dir / "appcast.xml").is_file())

            wrong_public = base64.b64encode(bytes(range(200, 232))).decode("ascii")
            rejected_output = root / "rejected-output"
            (logs / "sign-calls.txt").unlink()
            mismatch = subprocess.run(
                [
                    sys.executable,
                    str(ROOT / "scripts/package-sparkle-update.py"),
                    str(app),
                    str(rejected_output),
                    "--key-file", "-",
                    "--expected-public-key", wrong_public,
                    "--sparkle-tools", str(tools),
                    "--appcast-url", "https://example.test/appcast.xml",
                    "--download-url", "https://example.test/AudioMator.3610.zip",
                ],
                input=exported_seed,
                env=os.environ | {"PATH": f"{fake_bin}:{os.environ['PATH']}"},
                capture_output=True,
                check=False,
            )
            self.assertNotEqual(mismatch.returncode, 0)
            self.assertIn("does not match --expected-public-key", mismatch.stderr.decode())
            self.assertFalse(rejected_output.exists())
            self.assertFalse((logs / "sign-calls.txt").exists())

    def test_expected_public_key_validation_rejects_malformed_and_mismatched_keys(self):
        normalize = PACKAGER["normalize_ed25519_public_key"]
        valid = base64.b64encode(bytes(range(32))).decode("ascii")
        self.assertEqual(normalize(f"  {valid}\n"), valid)
        for bad in ("", "not-base64!", base64.b64encode(b"short").decode("ascii"), valid[:-1] + "B"):
            with self.subTest(bad=bad):
                with self.assertRaisesRegex(ValueError, "32-byte Base64 Ed25519 public key"):
                    normalize(bad)

        package = PACKAGER["package"]
        info = plistlib.loads((ROOT / "Config/Info.plist").read_bytes())
        info.update(
            CFBundleExecutable="AudioMator",
            CFBundleIdentifier="com.LloydME.AudioMator",
            CFBundleShortVersionString="3.0.3",
            CFBundleVersion="3612",
            LSMinimumSystemVersion="15.0",
        )
        other_public = base64.b64encode(bytes(range(32, 64))).decode("ascii")
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            app = root / "AudioMator.app"
            executable = app / "Contents/MacOS/AudioMator"
            dwarf = root / "AudioMator.app.dSYM/Contents/Resources/DWARF/AudioMator"
            for binary in (executable, dwarf):
                binary.parent.mkdir(parents=True)
                binary.write_bytes(b"fake-mach-o")
            output_dir = root / "out"
            sign_app = Mock()
            sign_update = Mock()
            with patch.dict(package.__globals__, {
                "run": Mock(),
                "read_plist": Mock(return_value=dict(info)),
                "write_plist": Mock(),
                "binary_uuids": Mock(return_value={("UUID-1", "arm64"), ("UUID-2", "x86_64")}),
                "update_signer": Mock(return_value=(sign_update, valid)),
                "sign_app": sign_app,
            }), patch.object(Path, "stat", return_value=SimpleNamespace(st_size=128)):
                args = SimpleNamespace(
                    app=app,
                    output=output_dir,
                    appcast_url="https://example.test/appcast.xml",
                    download_url="https://example.test/AudioMator.3612.zip",
                    keychain_account="AudioMator-test",
                    key_file=None,
                    expected_public_key=other_public,
                    release_notes=None,
                    sparkle_tools=root / "tools",
                )
                with self.assertRaisesRegex(ValueError, "does not match --expected-public-key"):
                    package(args)
            sign_app.assert_not_called()
            sign_update.assert_not_called()
            self.assertFalse(output_dir.exists())

    def test_release_workflow_pins_expected_sparkle_public_key(self):
        workflow = (ROOT / ".github/workflows/release.yml").read_text(encoding="utf-8")
        self.assertIn("SPARKLE_PUBLIC_KEY: ${{ vars.SPARKLE_PUBLIC_KEY }}", workflow)
        self.assertIn('--expected-public-key "$SPARKLE_PUBLIC_KEY"', workflow)
        self.assertEqual(workflow.count("secrets.SPARKLE_PRIVATE_KEY"), 1)

    def test_sign_app_preserves_app_scope_bookmark_entitlement(self):
        sign_app = PACKAGER["sign_app"]
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            app = root / "AudioMator.app"
            (app / "Contents/Frameworks/Sparkle.framework/Versions/Current/XPCServices").mkdir(parents=True)
            work_dir = root / "work"
            work_dir.mkdir()

            with patch.dict(sign_app.__globals__, {"run": Mock()}):
                sign_app(app, work_dir, "com.LloydME.AudioMator")

            signed_entitlements = plistlib.loads((work_dir / "AudioMator.entitlements").read_bytes())
            self.assertIs(signed_entitlements.get("com.apple.security.app-sandbox"), True)
            self.assertIs(signed_entitlements.get("com.apple.security.files.user-selected.read-write"), True)
            self.assertIs(signed_entitlements.get("com.apple.security.files.bookmarks.app-scope"), True)
            self.assertIs(signed_entitlements.get("com.apple.security.cs.disable-library-validation"), True)
            self.assertEqual(
                signed_entitlements.get("com.apple.security.temporary-exception.mach-lookup.global-name"),
                ["com.LloydME.AudioMator-spks", "com.LloydME.AudioMator-spki"],
            )

    def test_expiration_setting_requires_integer_zero(self):
        info = plistlib.loads((ROOT / "Config/Info.plist").read_bytes())
        info["CFBundleVersion"] = "3610"
        PACKAGER["validate_update_settings"](info)
        for value in (False, "0", 1, None):
            with self.subTest(value=value):
                info["SUSignedFeedFailureExpirationInterval"] = value
                with self.assertRaisesRegex(ValueError, "required Sparkle update settings"):
                    PACKAGER["validate_update_settings"](info)

    def test_automatic_update_defaults_stay_opt_in_and_dynamic(self):
        base = plistlib.loads((ROOT / "Config/Info.plist").read_bytes())
        base["CFBundleVersion"] = "3610"
        PACKAGER["validate_update_settings"](base)
        for override in (
            {"SUAllowsAutomaticUpdates": False},
            {"SUAllowsAutomaticUpdates": True},
            {"SUAutomaticallyUpdate": True},
            {"SUAutomaticallyUpdate": None},
            {"SUEnableAutomaticChecks": True},
        ):
            with self.subTest(override=override):
                info = dict(base)
                for key, value in override.items():
                    if value is None:
                        info.pop(key, None)
                    else:
                        info[key] = value
                with self.assertRaisesRegex(ValueError, "required Sparkle update settings"):
                    PACKAGER["validate_update_settings"](info)

    def test_package_rejects_mismatched_dsym_before_signing(self):
        package = PACKAGER["package"]
        info = plistlib.loads((ROOT / "Config/Info.plist").read_bytes())
        info.update(CFBundleVersion="3610", CFBundleExecutable="AudioMator")
        with tempfile.TemporaryDirectory() as directory:
            app = Path(directory) / "AudioMator.app"
            executable = app / "Contents/MacOS/AudioMator"
            dwarf = app.with_suffix(".app.dSYM") / "Contents/Resources/DWARF/AudioMator"
            for binary in (executable, dwarf):
                binary.parent.mkdir(parents=True)
                binary.touch()

            x86_uuid = "B982D243-DB8D-3802-B259-0250DFB0CAB1"
            matching_arm_uuid = "725F3AFA-533A-37EB-BB9F-B442E7FFC92E"
            other_arm_uuid = "4A176F20-8187-32A8-86E2-B02B87781CCD"
            run = Mock()
            signer = Mock()
            with patch.dict(package.__globals__, {
                "run": run,
                "read_plist": Mock(return_value=info),
                "update_signer": signer,
            }), patch("subprocess.check_output", side_effect=[
                f"UUID: {x86_uuid} (x86_64) {executable}\nUUID: {matching_arm_uuid} (arm64) {executable}\n",
                f"UUID: {other_arm_uuid} (arm64) {dwarf}\nUUID: {x86_uuid} (x86_64) {dwarf}\n",
            ]):
                with self.assertRaisesRegex(ValueError, "have different UUIDs"):
                    package(SimpleNamespace(app=app))
            run.assert_called_once_with("bash", ROOT / "scripts/validate-macos-artifact.sh", app)
            signer.assert_not_called()

    def test_feed_contains_archive_size_signature_and_build(self):
        with tempfile.TemporaryDirectory() as directory:
            work = Path(directory)
            archive = work / "release.zip"
            archive.write_bytes(b"test bytes")
            feed = work / "appcast.xml"
            download = "https://example.test/AudioMator.3610.zip"
            PACKAGER["write_feed"](feed, archive, "test-signature", {
                "CFBundleShortVersionString": "3.0.3",
                "CFBundleVersion": "3610",
                "LSMinimumSystemVersion": "15.0",
            }, download, None)
            item = ET.parse(feed).find("./channel/item")
            namespace = PACKAGER["SPARKLE"]
            self.assertEqual(item.findtext(namespace + "version"), "3610")
            self.assertEqual(item.find("enclosure").attrib, {
                "url": download,
                namespace + "edSignature": "test-signature",
                "length": "10",
                "type": "application/octet-stream",
            })

    def test_release_preflight_fails_closed(self):
        with tempfile.TemporaryDirectory() as directory:
            fake_gh = Path(directory) / "gh"
            fake_gh.write_text("""#!/bin/bash
case "$*" in
    *matching-refs*) printf '%s\\n' "${EXISTING_TAG:-}" ;;
    *per_page*) printf '%s\\n' "${EXISTING_RELEASE:-}" ;;
    *releases/latest*) printf '%s\\n' "${LATEST_RELEASE:?}" ;;
    *) exit 1 ;;
esac
""")
            fake_gh.chmod(0o700)
            environment = os.environ | {
                "PATH": f"{directory}:{os.environ['PATH']}",
                "GITHUB_REPOSITORY": "ChrisLloydME/AudioMator",
                "LATEST_RELEASE": "V3.0.2B3609",
            }
            scenarios = [
                ({}, "V3.0.3B3610", True),
                ({}, "V3.0.3B3609", False),
                ({}, "V3.0.3B3608", False),
                ({}, "3610", False),
                ({"EXISTING_TAG": "refs/tags/V3.0.3B3610"}, "V3.0.3B3610", False),
                ({"EXISTING_RELEASE": "V3.0.3B3610"}, "V3.0.3B3610", False),
                ({"LATEST_RELEASE": ""}, "V3.0.3B3610", False),
            ]
            for overrides, tag, allowed in scenarios:
                with self.subTest(tag=tag, overrides=overrides):
                    result = subprocess.run(
                        ["bash", ROOT / "scripts/check-release-tag.sh", tag],
                        env=environment | overrides, capture_output=True,
                    )
                    self.assertEqual(result.returncode == 0, allowed, result.stderr.decode())

    def test_artifact_validator_rejects_llvm_coverage_sections(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            app = root / "AudioMator.app"
            info = plistlib.loads((ROOT / "Config/Info.plist").read_bytes())
            info.update(
                CFBundleExecutable="AudioMator",
                CFBundleIdentifier="com.LloydME.AudioMator",
                LSMinimumSystemVersion="15.0",
            )
            (app / "Contents").mkdir(parents=True)
            (app / "Contents/Info.plist").write_bytes(plistlib.dumps(info))

            binaries = (
                "Contents/MacOS/AudioMator",
                "Contents/Frameworks/TagLibAudioMetadataTagLib.framework/TagLibAudioMetadataTagLib",
                "Contents/Frameworks/Sparkle.framework/Sparkle",
                "Contents/Frameworks/Sparkle.framework/Versions/Current/Autoupdate",
                "Contents/Frameworks/Sparkle.framework/Versions/Current/Updater.app/Contents/MacOS/Updater",
                "Contents/Frameworks/Sparkle.framework/Versions/Current/XPCServices/Installer.xpc/Contents/MacOS/Installer",
            )
            for rel in binaries:
                path = app / rel
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(b"fake-mach-o")

            licenses = (
                "AudioMator-AGPL-3.0.txt",
                "TagLib-LGPL-2.1.txt",
                "TagLib-MPL-1.1.txt",
                "TagLibAudioMetadata-MIT.txt",
                "utfcpp-Boost-1.0.txt",
                "Sparkle-LICENSE.txt",
            )
            for name in licenses:
                path = app / "Contents/Resources" / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text("license\n", encoding="utf-8")

            fake_bin = root / "fake-bin"
            fake_bin.mkdir()

            def write_tool(name, body):
                tool = fake_bin / name
                tool.write_text(body, encoding="utf-8")
                tool.chmod(0o700)

            write_tool("file", f"""#!{sys.executable}
import pathlib, sys
p = pathlib.Path(sys.argv[-1])
print("Mach-O universal binary with 2 architectures" if p.read_bytes() == b"fake-mach-o" else "ASCII text")
""")
            write_tool("lipo", "#!/bin/bash\necho 'x86_64 arm64'\n")
            write_tool("vtool", "#!/bin/bash\nprintf 'platform MACOS\\nminos 15.0\\n'\n")
            write_tool("otool", f"""#!{sys.executable}
import os, sys
if sys.argv[1:4] != ["-arch", "all", "-l"]:
    sys.exit("expected otool -arch all -l")
section = os.environ.get("FAKE_COVERAGE_SECTION", "")
if section and sys.argv[-1].endswith("/Contents/MacOS/AudioMator"):
    print(f"  sectname {{section}}")
else:
    print("  sectname __text")
""")

            env = os.environ | {"PATH": f"{fake_bin}:{os.environ['PATH']}"}
            clean = subprocess.run(
                ["bash", str(ROOT / "scripts/validate-macos-artifact.sh"), str(app), "15.0"],
                env=env, capture_output=True, text=True,
            )
            self.assertEqual(clean.returncode, 0, clean.stderr)

            for section in ("__llvm_covmap", "__llvm_covfun", "__llvm_prf_data", "__llvm_prf_cnts"):
                with self.subTest(section=section):
                    bad = subprocess.run(
                        ["bash", str(ROOT / "scripts/validate-macos-artifact.sh"), str(app), "15.0"],
                        env=env | {"FAKE_COVERAGE_SECTION": section}, capture_output=True, text=True,
                    )
                    self.assertNotEqual(bad.returncode, 0)
                    self.assertIn(section, bad.stderr)
