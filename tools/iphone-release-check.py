"""Verify the iPhone-only update on the shared GitHub release. Read-only, from the app checkout."""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import subprocess
import tempfile
import zipfile


REPO = "UtkuDenizAltiok/noop"
TAG = "testing-latest"


def require(condition, reason):
    if not condition:
        raise SystemExit(reason)


def api(resource):
    return json.loads(subprocess.check_output(["gh", "api", f"repos/{REPO}/{resource}"]))


def check(source, package, build, key):
    commit = subprocess.check_output(["git", "rev-parse", "--verify", f"{source}^{{commit}}"], text=True).strip()
    require(api("commits/main")["sha"] == commit, "GitHub main differs from expected source")
    release = api(f"releases/tags/{TAG}")
    assets = [a for a in release["assets"] if a["state"] == "uploaded"]
    require(not release["draft"] and len(assets) == 5, "Expected a public release with five uploads")
    phone = [a for a in assets if a["name"].endswith(".ipa")]
    require(len(phone) == 1, "Expected one iPhone package")
    digest = hashlib.sha256(package.read_bytes()).hexdigest()
    require(f"https://github.com/{REPO}/commit/{commit}" in release["body"] and digest in release["body"],
            "Release notes must include the iPhone source URL and SHA-256")
    require(phone[0].get("digest") == "sha256:" + digest, "GitHub package differs from the verified local file")
    url = f"https://github.com/{REPO}/releases/download/{TAG}/{phone[0]['name']}"
    require(url == phone[0]["browser_download_url"], "Unexpected download path")
    with tempfile.TemporaryDirectory() as tmp:
        download = Path(tmp) / "public.ipa"
        subprocess.run(["curl", "--fail", "--silent", "--show-error", "--location", "--retry", "2",
                        "--proto", "=https", "--max-time", "180", "--output", download, url], check=True)
        require(hashlib.sha256(download.read_bytes()).hexdigest() == digest, "Public download differs")
        with zipfile.ZipFile(download) as ipa:
            root = "Payload/NOOP.app/"
            require(ipa.testzip() is None, "Damaged IPA")
            require(not any(n.startswith(root + "Watch/") for n in ipa.namelist()), "Watch app still embedded")
            for folder, suffix in (("", ""), ("PlugIns/NOOPWidgets.appex/", ".widgets")):
                info = plistlib.loads(ipa.read(root + folder + "Info.plist"))
                require(info["CFBundleIdentifier"] == "com.noopapp.noop" + suffix and
                        info["CFBundleVersion"] == build and
                        info["AppGroupIdentifier"] == "group.com.noopapp.noop.staging",
                        "Unexpected bundle, build or app group")
            de = plistlib.loads(ipa.read(root + "de.lproj/Localizable.strings"))
            require(de.get(key) and de[key] != key, "Missing German translation for the chosen key")
        subprocess.run(["ditto", "-x", "-k", download, tmp], check=True)
        subprocess.run(["codesign", "--verify", "--deep", "--strict", Path(tmp) / root], check=True)
    print(f"Verified iPhone {build} at {commit}, shared target {release['target_commitish']}")
    print(digest, url)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source")
    parser.add_argument("package", type=Path)
    parser.add_argument("build")
    parser.add_argument("key", help="English key with a distinct German translation")
    args = parser.parse_args()
    check(args.source, args.package, args.build, args.key)
