#!/usr/bin/env python3
"""Check the staged packages and generate the rolling release header consumed by each app."""
import hashlib
from pathlib import Path
import plistlib
import re
import sys
import zipfile


def required(pattern, source):
    match = re.search(pattern, source, flags=re.MULTILINE)
    if not match:
        raise ValueError(f"Missing release setting {pattern}")
    return match.group(1)


def release_notes(folder, repository, commit):
    project = Path("project.yml").read_text()
    version = required(r'^\s*MARKETING_VERSION: "(\d+\.\d+\.\d+)"', project)
    phone = required(r'^\s*CURRENT_PROJECT_VERSION: "(\d+)"', project)
    mac = plistlib.loads(Path("Strand/Resources/Info.plist").read_bytes())["CFBundleVersion"]
    android = required(r'^\s*versionCode = (\d+)$', Path("android/app/build.gradle.kts").read_text())
    ipa = f"NOOP-ios-unsigned-v{version}.ipa"
    desktop = f"NOOP-macos-v{version}.zip"
    release = f"NOOP-android-v{version}.apk"
    debug = f"NOOP-android-debug-v{version}.apk"
    sheet = "lift-log-program-template.xlsx"
    names = {ipa, desktop, release, debug, sheet}
    if {p.name for p in folder.iterdir()} != names:
        raise ValueError("Expected both APKs, the Mac ZIP, the iPhone IPA and the Lift Log template")
    if (folder / sheet).read_bytes() != Path("docs", sheet).read_bytes():
        raise ValueError("Unexpected Lift Log file")
    for name in sorted(names):
        with zipfile.ZipFile(folder / name) as package:
            if package.testzip() is not None:
                raise ValueError(f"Damaged archive {name}")
            if name in (release, debug):
                flavor = "staging" if name == release else "debug"
                manifest = package.read("AndroidManifest.xml")
                for field in [f"com.noop.whoop.{flavor}", f"{version}-{flavor}"]:
                    if all(field.encode(enc) not in manifest for enc in ("utf-16le", "utf-8")):
                        raise ValueError(f"{name} missing {field}")
            elif name == ipa:
                root = "Payload/NOOP.app/"
                if any(p.startswith(root + "Watch/") for p in package.namelist()):
                    raise ValueError("Unexpected Watch bundle")
                for path, bundle in [(root + "Info.plist", "com.noopapp.noop"),
                                     (root + "PlugIns/NOOPWidgets.appex/Info.plist", "com.noopapp.noop.widgets")]:
                    info = plistlib.loads(package.read(path))
                    if info["CFBundleIdentifier"] != bundle or info["AppGroupIdentifier"] != "group.com.noopapp.noop.staging":
                        raise ValueError("iPhone identifier or group mismatch")
                    if (info["CFBundleShortVersionString"], info["CFBundleVersion"]) != (version, phone):
                        raise ValueError("iPhone build mismatch")
            elif name == desktop:
                paths = [p for p in package.namelist() if re.fullmatch(r"[^/]+\.app/Contents/Info.plist", p)]
                if paths != ["NOOP Staging.app/Contents/Info.plist"]:
                    raise ValueError("Missing Mac application")
                info = plistlib.loads(package.read(paths[0]))
                if info["CFBundleIdentifier"] != "com.noopapp.noop.staging":
                    raise ValueError("Mac identifier mismatch")
                if (info["CFBundleShortVersionString"], info["CFBundleVersion"]) != (version, mac):
                    raise ValueError("Mac build mismatch")
    # Keep the first line stable. Settings and the optional update notice read platform builds here.
    notes = [
        f"NOOP {version} · iPhone {phone} · macOS {mac} · Android {android}",
        "",
        Path("docs/releases/testing.md").read_text().strip(),
        "",
        "Install over your existing app. Keep your Apple ID and your Android variant. Open NOOP once after updating.",
        "",
        "### Downloads",
        "",
        f"- **iPhone** — Open `{ipa}` in AltStore or SideStore. Keep the widget.",
        f"- **Android** — Use `{release}` for everyday use or `{debug}` for development.",
        f"- **Mac** — Unzip `{desktop}` and drag NOOP Staging to Applications. Universal, ad hoc signed, without notarization.",
        f"- **Lift Log** — Import a filled copy of `{sheet}`.",
        "",
        f"[Build source](https://github.com/{repository}/commit/{commit})",
        "",
        "### SHA-256",
        "",
    ]
    for name in sorted(names):
        with (folder / name).open("rb") as f:
            digest = hashlib.file_digest(f, "sha256").hexdigest()
        notes.append(f"- `{digest}`  `{name}`")
    return "\n".join(notes)


if __name__ == "__main__":
    print(release_notes(Path(sys.argv[1]), sys.argv[2], sys.argv[3]))
