"""Synthetic archives for the shared rolling release. No network or local build tools."""
import contextlib
import hashlib
from pathlib import Path
import plistlib
import runpy
import tempfile
import unittest
import zipfile


release_notes = runpy.run_path(str(Path(__file__).with_name("testing-release.py")))["release_notes"]


class TestingReleaseTests(unittest.TestCase):
    def setUp(self):
        folder = self.enterContext(tempfile.TemporaryDirectory())
        self.enterContext(contextlib.chdir(folder))
        self.packages = Path("packages")
        for path in [self.packages, Path("docs/releases"), Path("android/app"), Path("Strand/Resources")]:
            path.mkdir(parents=True)
        Path("project.yml").write_text('MARKETING_VERSION: "13.0.0"\nCURRENT_PROJECT_VERSION: "10"\n')
        Path("android/app/build.gradle.kts").write_text("    versionCode = 20\n")
        Path("Strand/Resources/Info.plist").write_bytes(plistlib.dumps({"CFBundleVersion": "7"}))
        Path("docs/releases/testing.md").write_text("Example notes.")
        self.sheet = self.packages / "lift-log-program-template.xlsx"
        self.archive(self.sheet, {"xl/workbook.xml": b"data"})
        Path("docs", self.sheet.name).write_bytes(self.sheet.read_bytes())
        for suffix, variant in [("", "staging"), ("-debug", "debug")]:
            apk = self.packages / f"NOOP-android{suffix}-v13.0.0.apk"
            self.archive(apk, {"AndroidManifest.xml": f"com.noop.whoop.{variant}\0v13.0.0-{variant}".encode("utf-16le")})
        self.mac = self.packages / "NOOP-macos-v13.0.0.zip"
        self.archive(self.mac, {"NOOP Staging.app/Contents/Info.plist": self.info(".staging", "7")})
        self.ipa = self.packages / "NOOP-ios-unsigned-v13.0.0.ipa"
        self.phone = {"Payload/NOOP.app/Info.plist": self.info("", "10"),
                      "Payload/NOOP.app/PlugIns/NOOPWidgets.appex/Info.plist": self.info(".widgets", "10")}
        self.archive(self.ipa, self.phone)

    @staticmethod
    def archive(path, files):
        with zipfile.ZipFile(path, "w") as archive:
            for name, contents in files.items():
                archive.writestr(name, contents)

    @staticmethod
    def info(suffix, build):
        return plistlib.dumps(dict(CFBundleIdentifier="com.noopapp.noop" + suffix,
                                   CFBundleShortVersionString="13.0.0", CFBundleVersion=build,
                                   AppGroupIdentifier="group.com.noopapp.noop.staging"))

    def notes(self):
        return release_notes(self.packages, "example/noop", "abcdef")

    def test_consumable_header_and_five_current_digests(self):
        notes = self.notes()
        self.assertEqual(notes.splitlines()[0], "NOOP 13.0.0 · iPhone 10 · macOS 7 · Android 20")
        for path in self.packages.iterdir():
            self.assertIn(f"- `{hashlib.sha256(path.read_bytes()).hexdigest()}`  `{path.name}`", notes)

    def test_no_missing_or_extra_files(self):
        extra = self.packages / "extra"
        extra.touch()
        with self.assertRaises(ValueError):
            self.notes()
        extra.unlink()
        self.mac.unlink()
        with self.assertRaises(ValueError):
            self.notes()

    def test_reject_stale_mac_with_same_filename(self):
        Path("Strand/Resources/Info.plist").write_bytes(plistlib.dumps({"CFBundleVersion": "8"}))
        with self.assertRaisesRegex(ValueError, "Mac build"):
            self.notes()

    def test_reject_wrong_widget_build(self):
        self.phone["Payload/NOOP.app/PlugIns/NOOPWidgets.appex/Info.plist"] = self.info(".widgets", "9")
        self.archive(self.ipa, self.phone)
        with self.assertRaisesRegex(ValueError, "iPhone build"):
            self.notes()

    def test_reject_android_debug_as_release(self):
        dest = self.packages / "NOOP-android-v13.0.0.apk"
        dest.write_bytes((self.packages / "NOOP-android-debug-v13.0.0.apk").read_bytes())
        with self.assertRaisesRegex(ValueError, "staging"):
            self.notes()

    def test_reject_foreign_spreadsheet(self):
        self.archive(self.sheet, {"xl/workbook.xml": b"other"})
        with self.assertRaisesRegex(ValueError, "Lift Log"):
            self.notes()
