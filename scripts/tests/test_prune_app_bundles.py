import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parents[2]
PRUNE_SCRIPT = REPO_ROOT / "scripts" / "prune-app-bundles.sh"


class PruneAppBundlesTests(unittest.TestCase):
    def _make_staging_repo(self) -> Path:
        root = Path(tempfile.mkdtemp(prefix="audiomator-prune-test-"))
        self.addCleanup(lambda: shutil.rmtree(root, ignore_errors=True))
        scripts_dir = root / "scripts"
        scripts_dir.mkdir(parents=True, exist_ok=True)
        shutil.copy2(PRUNE_SCRIPT, scripts_dir / "prune-app-bundles.sh")
        return root

    def _make_bundle(self, path: Path) -> Path:
        (path / "Contents").mkdir(parents=True, exist_ok=True)
        (path / "Contents" / "Info.plist").write_text("plist", encoding="utf-8")
        return path

    def test_preserves_canonical_debug_release_archives_and_non_build_apps(self) -> None:
        root = self._make_staging_repo()

        keep_debug = self._make_bundle(
            root / ".deriveddata-codex/Build/Products/Debug/AudioMator.app"
        )
        keep_release = self._make_bundle(
            root / ".deriveddata-codex/Build/Products/Release/AudioMator.app"
        )
        keep_archive_root = self._make_bundle(
            root / "Release.xcarchive/Products/Applications/AudioMator.app"
        )
        keep_archive_in_build = self._make_bundle(
            root / "build/Staged.xcarchive/Products/Applications/AudioMator.app"
        )
        keep_archive_in_products = self._make_bundle(
            root / ".deriveddata-codex/Build/Products/Archived.xcarchive/Products/Applications/AudioMator.app"
        )
        keep_non_build_app = self._make_bundle(
            root / "AudioMatorTests/Fixtures/Sample.app"
        )

        stale_derived = root / ".deriveddata-extra"
        self._make_bundle(stale_derived / "Build/Products/Debug/AudioMator.app")
        stale_products_app = self._make_bundle(
            root / ".deriveddata-codex/Build/Products/Debug-old/AudioMator.app"
        )
        stale_build_app = self._make_bundle(root / "build/Old.app")
        stale_tmp_app = self._make_bundle(root / ".tmp/Scratch.app")

        script = root / "scripts" / "prune-app-bundles.sh"

        # 1. Dry run reports planned targets without deleting anything.
        dry_run = subprocess.run(
            ["bash", str(script), "--dry-run"],
            check=True,
            capture_output=True,
            text=True,
        )
        self.assertIn("Dry run", dry_run.stdout)
        self.assertIn(str(stale_derived), dry_run.stdout)
        self.assertIn(str(stale_products_app), dry_run.stdout)
        self.assertIn(str(stale_build_app), dry_run.stdout)
        self.assertIn(str(stale_tmp_app), dry_run.stdout)
        self.assertNotIn(str(keep_debug), dry_run.stdout)
        self.assertNotIn(str(keep_release), dry_run.stdout)
        self.assertNotIn("xcarchive", dry_run.stdout)
        self.assertNotIn(str(keep_non_build_app), dry_run.stdout)
        self.assertTrue(stale_derived.exists())
        self.assertTrue(stale_products_app.exists())
        self.assertTrue(stale_build_app.exists())
        self.assertTrue(stale_tmp_app.exists())

        # 2. Real run prints and removes only the stale disposable targets.
        real_run = subprocess.run(
            ["bash", str(script)],
            check=True,
            capture_output=True,
            text=True,
        )
        self.assertIn("Removing:", real_run.stdout)
        self.assertIn(str(stale_derived), real_run.stdout)
        self.assertIn(str(stale_products_app), real_run.stdout)
        self.assertIn(str(stale_build_app), real_run.stdout)
        self.assertIn(str(stale_tmp_app), real_run.stdout)

        self.assertFalse(stale_derived.exists())
        self.assertFalse(stale_products_app.exists())
        self.assertFalse(stale_build_app.exists())
        self.assertFalse(stale_tmp_app.exists())

        self.assertTrue(keep_debug.exists())
        self.assertTrue(keep_release.exists())
        self.assertTrue(keep_archive_root.exists())
        self.assertTrue(keep_archive_in_build.exists())
        self.assertTrue(keep_archive_in_products.exists())
        self.assertTrue(keep_non_build_app.exists())

        # 3. Second run reports nothing left to prune.
        second_run = subprocess.run(
            ["bash", str(script)],
            check=True,
            capture_output=True,
            text=True,
        )
        self.assertIn("Nothing to prune.", second_run.stdout)


    def test_preserves_alternate_derived_data_containing_an_archive(self) -> None:
        root = self._make_staging_repo()
        derived = root / ".deriveddata-old"
        archive = derived / "Archives/Keep.xcarchive"
        archived_app = self._make_bundle(archive / "Products/Applications/AudioMator.app")
        marker = archived_app / "Contents/Info.plist"
        expected_bytes = marker.read_bytes()
        script = root / "scripts/prune-app-bundles.sh"

        for flags in (["--dry-run"], []):
            with self.subTest(flags=flags):
                run = subprocess.run(
                    ["bash", str(script), *flags], check=True, capture_output=True, text=True
                )
                self.assertIn(f"Preserving {derived}: contains archive {archive}", run.stdout)
                self.assertEqual(marker.read_bytes(), expected_bytes)


if __name__ == "__main__":
    unittest.main()
