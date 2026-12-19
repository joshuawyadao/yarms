"""Check the preview against real temporary Git revisions and the CI classifier."""

import importlib.util
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest import mock


SCRIPT = Path(__file__).resolve().parents[1] / "preview-checks.py"
SPEC = importlib.util.spec_from_file_location("yarms_preview", SCRIPT)
PREVIEW = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PREVIEW)


class PreviewTests(unittest.TestCase):
    def setUp(self):
        env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        env.update(GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1", PYTHONDONTWRITEBYTECODE="1")
        env_patch = mock.patch.dict(os.environ, env, clear=True)
        env_patch.start()
        self.addCleanup(env_patch.stop)
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        (self.root / "scripts").mkdir()
        (self.root / "docs").mkdir()
        (self.root / ".github/workflows").mkdir(parents=True)
        (self.root / ".github/workflows/ci.yml").write_text("name: test\n")
        (self.root / "scripts/ci-scope.py").write_bytes((SCRIPT.parent / "ci-scope.py").read_bytes())
        self.git("init", "-q", "-b", "main")
        self.git("config", "user.name", "Preview Test")
        self.git("config", "user.email", "preview@example.invalid")
        self.git("config", "commit.gpgsign", "false")
        (self.root / "docs/Guide.md").write_text("Initial\n")
        self.base = self.commit("initial")
        self.patch = mock.patch.object(PREVIEW, "ROOT", self.root)
        self.patch.start()
        self.addCleanup(self.patch.stop)

    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.root, stderr=subprocess.DEVNULL).decode().strip()

    def commit(self, message):
        self.git("add", "-A")
        self.git("commit", "-qm", message)
        return self.git("rev-parse", "HEAD")

    def test_docs_preview_runs_required_gates_and_skips_expensive_jobs(self):
        (self.root / "docs/Guide.md").write_text("Revised\n")
        head = self.commit("documentation")
        result = PREVIEW.preview(self.base, head)
        self.assertEqual(result["scope"], "docs")
        self.assertEqual(result["required_checks"], ["CI Verify", "Release Verify"])
        self.assertEqual(result["expected_jobs"], {"Repository Verify": "run", "iOS tests": "skip", "Release build": "skip"})
        self.assertEqual((result["base"], result["head"], result["result"]), (self.base, head, "preview"))
        self.assertTrue(result["committed_only"])
        self.assertFalse(result["working_copy_excluded"])

    def test_code_and_mixed_changes_require_full_jobs(self):
        (self.root / "Player.swift").write_text("struct Player {}\n")
        head = self.commit("code")
        self.assertEqual(PREVIEW.preview(self.base, head)["expected_jobs"]["iOS tests"], "run")
        (self.root / "docs/Guide.md").write_text("Changed again\n")
        later = self.commit("mixed")
        self.assertEqual(PREVIEW.preview(self.base, later)["scope"], "full")
        self.assertEqual(PREVIEW.preview(head, later)["scope"], "docs")

    def test_invalid_missing_and_unrelated_revisions_never_skip(self):
        with self.assertRaises(ValueError):
            PREVIEW.preview("bad")
        with self.assertRaises(ValueError):
            PREVIEW.preview("f" * 40)
        with self.assertRaises(ValueError):
            PREVIEW.preview(self.base, "a" * 40)
        (self.root / "docs/Guide.md").write_text("New\n")
        first = self.commit("one")
        self.git("checkout", "-q", "-b", "unrelated", self.base)
        (self.root / "docs/Guide.md").write_text("Different\n")
        other = self.commit("other")
        with self.assertRaises(ValueError):
            PREVIEW.preview(first, other)

    def test_default_head_dirty_working_copy_and_empty_change(self):
        result = PREVIEW.preview(self.base)
        self.assertEqual(result["head"], self.base)
        self.assertEqual(result["scope"], "full")
        (self.root / "docs/New.md").write_text("Uncommitted\n")
        result = PREVIEW.preview(self.base)
        self.assertTrue(result["working_copy_excluded"])
        self.assertEqual(result["scope"], "full")
        self.assertNotIn("New.md", json.dumps(result))

    def test_local_policy_edit_cannot_force_skip(self):
        (self.root / "scripts/ci-scope.py").write_text("raise RuntimeError('unexpected import')\n")
        with self.assertRaisesRegex(ValueError, "policy differs"):
            PREVIEW.preview(self.base)

    def test_changed_workflow_cannot_be_applied_to_an_old_head(self):
        (self.root / ".github/workflows/ci.yml").write_text("name: different\n")
        self.commit("workflow")
        with self.assertRaisesRegex(ValueError, "policy differs"):
            PREVIEW.preview(self.base, self.base)

    def test_unrecognized_markdown_and_renamed_source_require_full_checks(self):
        (self.root / "AGENTS.md").write_text("Maintenance guide\n")
        first = self.commit("unrecognized")
        self.assertEqual(PREVIEW.preview(self.base, first)["scope"], "full")
        (self.root / "AGENTS.md").rename(self.root / "docs/Review.md")
        later = self.commit("move")
        self.assertEqual(PREVIEW.preview(first, later)["scope"], "full")


if __name__ == "__main__":
    unittest.main()
