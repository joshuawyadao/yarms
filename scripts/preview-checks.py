#!/usr/bin/env python3
"""Preview yarms pull request checks for two committed revisions."""

import argparse
import importlib.util
import json
from pathlib import Path
import re
import subprocess


ROOT = Path(__file__).resolve().parents[1]
SHA = re.compile(r"[0-9a-fA-F]{40}\Z")


def git(*args):
    return subprocess.check_output(["git", "--no-optional-locks", "--no-replace-objects", *args], cwd=ROOT, stderr=subprocess.DEVNULL, timeout=30).decode().strip()


def resolve(value):
    if not SHA.fullmatch(value):
        raise ValueError("Supply a full commit ID.")
    try:
        commit = git("rev-parse", "--verify", f"{value}^{{commit}}")
    except (OSError, subprocess.SubprocessError):
        raise ValueError("Commit is unavailable in this checkout.") from None
    if commit.lower() != value.lower():
        raise ValueError("Commit ID did not resolve exactly.")
    return commit


def preview(base, head=None):
    base = resolve(base)
    head = resolve(git("rev-parse", "HEAD") if head is None else head)
    try:
        if git("merge-base", base, head) != base:
            raise ValueError("Base must be an ancestor of head.")
        # Use only the checkout's trusted policy and refuse to project it onto another version.
        for path in ("scripts/ci-scope.py", ".github/workflows/ci.yml"):
            if git("rev-parse", "--verify", f"{head}:{path}") != git("hash-object", "--no-filters", "--", path):
                raise ValueError("Checked-out CI policy differs from the requested head.")
        diff = subprocess.check_output(["git", "--no-replace-objects", "diff", "--no-renames", "--name-only", "-z", f"{base}...{head}"],
                                       cwd=ROOT, stderr=subprocess.DEVNULL, timeout=30)
        dirty = bool(git("status", "--porcelain", "--untracked-files=all"))
    except (OSError, subprocess.SubprocessError):
        raise ValueError("Could not inspect the committed comparison.") from None
    module_path = ROOT / "scripts/ci-scope.py"
    spec = importlib.util.spec_from_file_location("yarms_ci_scope", module_path)
    scope = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(scope)
    full = scope.classify("pull_request", base, head, diff)
    expectation = "run" if full else "skip"
    return {"version": 1, "base": base, "head": head,
            "scope": "full" if full else "docs",
            "required_checks": ["CI Verify", "Release Verify"],
            "expected_jobs": {"Repository Verify": "run", "iOS tests": expectation,
                              "Release build": expectation},
            "committed_only": True, "working_copy_excluded": dirty,
            "result": "preview"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base_sha")
    parser.add_argument("head_sha", nargs="?")
    args = parser.parse_args()
    try:
        print(json.dumps(preview(args.base_sha, args.head_sha), sort_keys=True))
    except (ValueError, OSError, subprocess.SubprocessError) as exc:
        parser.exit(2, f"Check preview unavailable. {exc}\n")


if __name__ == "__main__":
    main()
