import hashlib
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import zipfile

from tools.apply_update import ARTIFACTS, BASE_COMMIT, apply_bundle, read_bundle


class UpdateToolTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.checkout = self.root / "checkout"
        self.checkout.mkdir()
        self.bundle = self.root / "bundle"
        self.bundle.mkdir()
        (self.checkout / "onboard.py").write_text("# old fixture\n")
        (self.bundle / ARTIFACTS[0]).write_text("# patch fixture\n")
        with zipfile.ZipFile(self.bundle / ARTIFACTS[1], "w") as archive:
            archive.writestr("tactical-mobile-game/onboard.py", "# safe replacement\n")
        self.manifest = {"base_commit": BASE_COMMIT, "sha256": {
            name: hashlib.sha256((self.bundle / name).read_bytes()).hexdigest() for name in ARTIFACTS
        }}
        (self.bundle / "manifest.json").write_text(json.dumps(self.manifest))

    def test_bundle_validation(self):
        self.assertEqual(read_bundle(self.bundle), b"# safe replacement\n")

    def test_tampered_bundle_rejected(self):
        (self.bundle / ARTIFACTS[0]).write_text("tampered")
        with self.assertRaises(ValueError):
            read_bundle(self.bundle)

    @patch("tools.apply_update.git")
    def test_dry_run_never_writes_or_applies(self, mock_git):
        mock_git.side_effect = [str(self.checkout), BASE_COMMIT, "", "fix/example", ""]
        result = apply_bundle(self.checkout, self.bundle)
        self.assertIn("Nothing was changed", result)
        self.assertEqual((self.checkout / "onboard.py").read_text(), "# old fixture\n")
        self.assertEqual(mock_git.call_count, 5)
        self.assertIn("--check", mock_git.call_args.args)

    @patch("tools.apply_update.git")
    def test_explicit_apply_replaces_onboarding(self, mock_git):
        mock_git.side_effect = [str(self.checkout), BASE_COMMIT, "", "fix/example", "", ""]
        result = apply_bundle(self.checkout, self.bundle, apply=True)
        self.assertIn("No commit or push", result)
        self.assertEqual((self.checkout / "onboard.py").read_bytes(), b"# safe replacement\n")
        operations = [call.args[1] for call in mock_git.call_args_list]
        self.assertNotIn("push", operations)
        self.assertNotIn("commit", operations)
        self.assertNotIn("reset", operations)

    @patch("tools.apply_update.git")
    def test_newer_revision_rejected(self, mock_git):
        mock_git.side_effect = [str(self.checkout), "different-commit"]
        with self.assertRaises(ValueError):
            apply_bundle(self.checkout, self.bundle, apply=True)
        self.assertEqual(mock_git.call_count, 2)

    @patch("tools.apply_update.git")
    def test_dirty_checkout_rejected(self, mock_git):
        mock_git.side_effect = [str(self.checkout), BASE_COMMIT, " M README.md"]
        with self.assertRaises(ValueError):
            apply_bundle(self.checkout, self.bundle, apply=True)
        self.assertEqual(mock_git.call_count, 3)

    @patch("tools.apply_update.git")
    def test_main_branch_rejected(self, mock_git):
        mock_git.side_effect = [str(self.checkout), BASE_COMMIT, "", "main"]
        with self.assertRaises(ValueError):
            apply_bundle(self.checkout, self.bundle, apply=True)
        self.assertEqual(mock_git.call_count, 4)
