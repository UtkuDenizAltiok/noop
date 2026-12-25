"""Check all five public NOOP testing assets. Run from app/ with a directory of known local packages."""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import re
import subprocess
import tempfile
import zipfile


REPO = "UtkuDenizAltiok/noop"
TAG = "testing-latest"
URL = f"https://github.com/{REPO}/releases/download/{TAG}/"


def check(ok, message):
    if not ok:
        raise SystemExit(message)


def output(*args):
    return subprocess.check_output(args, text=True).strip()


def api(resource):
    return json.loads(output("gh", "api", f"repos/{REPO}/{resource}"))


def sha(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def download(url, path):
    subprocess.run(["curl", "--fail", "--silent", "--show-error", "--location", "--retry", "2",
                    "--proto", "=https", "--max-time", "180", "--output", path, url], check=True)


def check_permissions(app, info, widget, source):
    entitlements = set()
    for target in [app, app / "PlugIns/NOOPWidgets.appex"]:
        signed = plistlib.loads(subprocess.check_output(
            ["codesign", "-d", "--entitlements", ":-", target], stderr=subprocess.DEVNULL))
        check(signed.get("com.apple.security.application-groups") == [info["AppGroupIdentifier"]],
              "Signed app or widget group differs from metadata")
        entitlements.update(signed)
    permissions = source["appPermissions"]
    check(set(permissions["entitlements"]) == entitlements, "Incorrect AltStore entitlements")
    privacy = {k: v for data in (info, widget) for k, v in data.items() if k.endswith("UsageDescription")}
    check(permissions["privacy"] == privacy, "Incorrect AltStore privacy descriptions")
    check(source["bundleIdentifier"] == info["CFBundleIdentifier"], "Incorrect AltStore bundle identifier")


def inspect(path, version, build):
    with zipfile.ZipFile(path) as z:
        check(z.testzip() is None, f"Bad archive {path.name}")
        for name in z.namelist():
            check(not (name.startswith("/") or ".." in Path(name).parts or re.search(
                r"noop-lab-|\.noopbak|\.sqlite(?:$|-shm$|-wal$)|\.log$|noop-private|/Users/|lab-inbox|\.DS_Store",
                name, re.I)), f"Review unexpected file in {path.name} before publishing")
        if path.suffix == ".apk":
            # Presence only. Cryptographic validation and Android tests belong to Android CI.
            with path.open("rb") as f:
                f.seek(z.start_dir - 16)
                check(f.read(16) == b"APK Sig Block 42", "Missing APK signing block")
            flavor = "debug" if "-debug-" in path.name else "staging"
            manifest = z.read("AndroidManifest.xml").decode("utf-16le", errors="ignore")
            # Sanity-check the compiled string pool, independent of the uploaded filename.
            for field in (f"com.noop.whoop.{flavor}", f"{version}-{flavor}"):
                check(field + "\0" in manifest, f"Missing {field} in {path.name}")
            check("classes.dex" in z.namelist(), "APK lacks executable classes")
        elif path.suffix == ".xlsx":
            check(sha(path) == sha(Path("docs") / path.name), "Lift Log template differs from main")
        else:
            phone = path.suffix == ".ipa"
            root = "Payload/NOOP.app/" if phone else "NOOP Staging.app/Contents/"
            info = plistlib.loads(z.read(root + "Info.plist"))
            bundle = "com.noopapp.noop" if phone else "com.noopapp.noop.staging"
            check(info["CFBundleIdentifier"] == bundle and info["CFBundleShortVersionString"] == version,
                  f"Incorrect app identity in {path.name}")
            if not phone:
                # The Mac version counter advances independently of the global iOS build.
                # A previous universal ZIP can have the same filename, version and valid signature.
                mac_build = plistlib.loads(Path("Strand/Resources/Info.plist").read_bytes())["CFBundleVersion"]
                check(info["CFBundleVersion"] == mac_build, "Incorrect macOS build")
            else:
                widget = plistlib.loads(z.read(root + "PlugIns/NOOPWidgets.appex/Info.plist"))
                check(info["CFBundleVersion"] == widget["CFBundleVersion"] == build, "Incorrect iOS build")
                check(widget["CFBundleIdentifier"] == bundle + ".widgets", "Wrong widget ID")
                check(info["AppGroupIdentifier"] == widget["AppGroupIdentifier"] == "group.com.noopapp.noop.staging",
                      "Wrong widget group")
                check(not any(n.startswith(root + "Watch/") for n in z.namelist()), "Watch app in IPA")
                source = json.loads(Path("altstore-source.json").read_text())["apps"][0]
                for entry in [source, source["versions"][0]]:
                    check(entry["size"] == path.stat().st_size and entry["downloadURL"] == URL + path.name
                          and entry["version"] == version and entry["buildVersion"] == build, "Stale AltStore source")
            with tempfile.TemporaryDirectory() as dest:
                subprocess.run(["ditto", "-x", "-k", path, dest], check=True)
                contents = Path(dest) / root
                app = contents if phone else contents.parent
                subprocess.run(["codesign", "--verify", "--deep", "--strict", app], check=True)
                if phone:
                    check_permissions(app, info, widget, source)
                else:
                    archs = output("lipo", "-archs", contents / "MacOS" / info["CFBundleExecutable"])
                    check({"arm64", "x86_64"} <= set(archs.split()), "Mac binary lacks a required architecture")


def run(directory, local_only):
    project = Path("project.yml").read_text()
    version = re.search(r'MARKETING_VERSION: "([0-9.]+)"', project)[1]
    build = re.search(r'CURRENT_PROJECT_VERSION: "(\d+)"', project)[1]
    names = {f"NOOP-android-v{version}.apk", f"NOOP-android-debug-v{version}.apk",
             f"NOOP-ios-unsigned-v{version}.ipa", f"NOOP-macos-v{version}.zip", "lift-log-program-template.xlsx"}
    if not local_only:
        commit = output("git", "rev-parse", "HEAD")
        check(api("commits/main")["sha"] == commit, "GitHub main differs from checkout")
        check(api(f"git/ref/tags/{TAG}")["object"]["sha"] == commit, "Stale rolling tag")
        release = api(f"releases/tags/{TAG}")
        check(release["target_commitish"] == commit, "Stale release target")
        check(not release["draft"] and release["prerelease"], "Wrong testing release visibility")
        remote = {a["name"]: a for a in release["assets"] if a["state"] == "uploaded"}
        check(set(remote) == names and len(release["assets"]) == len(names), "Unexpected release assets")
    with tempfile.TemporaryDirectory() as tmp:
        if not local_only:
            feed = Path("altstore-source.json")
            public_feed = Path(tmp) / feed.name
            download(f"https://raw.githubusercontent.com/{REPO}/main/{feed.name}", public_feed)
            check(sha(feed) == sha(public_feed), "Public AltStore feed differs from checked source")
        for name in sorted(names):
            local = directory / name
            digest = sha(local)
            path = local
            if not local_only:
                check(remote[name]["browser_download_url"] == URL + name and remote[name]["size"] == local.stat().st_size,
                      f"Wrong public URL or size for {name}")
                check(remote[name]["digest"] == "sha256:" + digest, f"GitHub digest mismatch for {name}")
                path = Path(tmp) / name
                download(URL + name, path)
                check(sha(path) == digest, f"Download mismatch for {name}")
            inspect(path, version, build)
            print(digest, name, flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--local-only", action="store_true")
    args = parser.parse_args()
    run(args.directory, args.local_only)
