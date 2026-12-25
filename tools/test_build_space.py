"""Synthetic directories only. Run python3.12 -I dist/tools/test_build_space.py from app/."""

import contextlib
import importlib.util
import io
import plistlib
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch


spec = importlib.util.spec_from_file_location("build_space", Path(__file__).with_name("build-space.py"))
space = importlib.util.module_from_spec(spec)
sys.dont_write_bytecode = True
spec.loader.exec_module(space)


class BuildSpaceTests(unittest.TestCase):
    def setUp(self):
        tree = tempfile.TemporaryDirectory()
        self.addCleanup(tree.cleanup)
        base = Path(tree.name).resolve()
        self.app, self.cache = base / "app", base / "cache"
        self.dd = self.cache / "verify/derived/mac"
        self.output = self.dd / "Build"
        self.output.mkdir(parents=True)
        (self.output / "generated").write_text("product")
        (self.dd / "info.plist").write_bytes(plistlib.dumps({"WorkspacePath": str(self.app / "Strand.xcodeproj")}))
        self.swift = self.app / "Packages/WhoopStore/.build"
        (self.swift / "out/Intermediates.noindex").mkdir(parents=True)
        (self.swift / "CACHEDIR.TAG").write_text("Signature: 8a477f597d28d172789f06886806bc55\n")

    def test_preview_and_apply_keep_checkouts_archives_logs_and_other_work(self):
        keep = [self.cache / "build/release/Build", self.cache / "other/Build", self.dd / "Logs",
                self.dd / "SourcePackages", self.swift / "checkouts", self.cache / "ready", self.cache / "prior"]
        for path in keep:
            path.mkdir(parents=True)
            (path / "keep").write_text("preserved")
        with contextlib.redirect_stdout(io.StringIO()), patch.object(space, "ensure_idle"):
            preview = space.clean(self.app, self.cache, False)
            self.assertTrue(self.output.is_dir())
            self.assertTrue((self.swift / "out").is_dir())
            self.assertGreater(preview, 0)
            self.assertEqual(preview, space.clean(self.app, self.cache, True))
            self.assertEqual(0, space.clean(self.app, self.cache, True))
        self.assertFalse(self.output.exists())
        self.assertFalse((self.swift / "out").exists())
        for path in keep:
            self.assertEqual("preserved", (path / "keep").read_text())

    def test_wrong_project_and_wrong_package_marker(self):
        (self.dd / "info.plist").write_bytes(plistlib.dumps({"WorkspacePath": "other.xcodeproj"}))
        (self.swift / "CACHEDIR.TAG").write_text("unknown")
        self.assertEqual([], list(space.folders(self.app, self.cache)))

    def test_linked_parents_and_products_are_excluded(self):
        original = self.cache / "other"
        self.dd.rename(original)
        self.dd.symlink_to(original)
        moved = self.cache / "saved"
        (self.swift / "out").rename(moved)
        (self.swift / "out").symlink_to(moved)
        self.assertEqual([], list(space.folders(self.app, self.cache)))

    def test_busy_or_unavailable_runner_check_fails_closed(self):
        for result in (0, 2):
            with patch.object(space.subprocess, "run", return_value=subprocess.CompletedProcess([], result)):
                with self.assertRaises(SystemExit):
                    space.clean(self.app, self.cache, True)
            self.assertTrue(self.output.is_dir())


if __name__ == "__main__":
    unittest.main()
