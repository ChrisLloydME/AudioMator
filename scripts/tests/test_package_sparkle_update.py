import base64
import io
import os
from pathlib import Path
import plistlib
import runpy
import subprocess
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
            self.assertEqual(list(work.iterdir()), [])

    def test_expiration_setting_requires_integer_zero(self):
        info = plistlib.loads((ROOT / "Config/Info.plist").read_bytes())
        info["CFBundleVersion"] = "3610"
        PACKAGER["validate_update_settings"](info)
        for value in (False, "0", 1, None):
            with self.subTest(value=value):
                info["SUSignedFeedFailureExpirationInterval"] = value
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
