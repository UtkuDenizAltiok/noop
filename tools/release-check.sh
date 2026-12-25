#!/usr/bin/env bash
# Verify a rolling release and a distinct German translation in its public IPA.
# Usage: bash dist/tools/release-check.sh <expected-sha> "<english key>"
set -euo pipefail
fork=UtkuDenizAltiok/noop
sha=$(git rev-parse --verify "$1^{commit}")
key=${2:?Missing English translation key}
tmp=$(mktemp -d)
trap 'rm -f "$tmp/release.json" "$tmp/app.ipa"; rmdir "$tmp"' EXIT
gh api "repos/$fork/releases/tags/testing-latest" > "$tmp/release.json"
test "$(gh api "repos/$fork/git/ref/tags/testing-latest" --jq .object.sha)" = "$sha"
ipa=$(python3.12 -I - "$tmp/release.json" "$sha" <<'PY'
import json, re, sys
from pathlib import Path
release = json.loads(Path(sys.argv[1]).read_text())
if release["target_commitish"] != sys.argv[2] or release["draft"] or not release["prerelease"]:
    sys.exit("Wrong release target or visibility")
assets = release["assets"]
if len(assets) != 5 or any(a["state"] != "uploaded" or not a["size"] for a in assets):
    sys.exit("Expected five complete uploads")
phones = [a["name"] for a in assets if a["name"].endswith(".ipa")]
if len(phones) != 1 or not re.fullmatch(r"NOOP-ios-unsigned-v\d+\.\d+\.\d+\.ipa", phones[0]):
    sys.exit("Unexpected iPhone download")
print(phones[0])
PY
)
url="https://github.com/$fork/releases/download/testing-latest/$ipa"
http=$(curl --fail --silent --show-error --location --retry 2 --max-time 180 --proto '=https' \
    --output "$tmp/app.ipa" --write-out '%{http_code}' "$url")
test "$http" = 200
python3.12 -I - "$tmp" "$ipa" "$key" <<'PY'
import hashlib, json, plistlib, sys, zipfile
from pathlib import Path
tmp, name, key = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
release = json.loads((tmp / "release.json").read_text())
asset = next(a for a in release["assets"] if a["name"] == name)
path = tmp / "app.ipa"
with path.open("rb") as stream:
    digest = hashlib.file_digest(stream, "sha256").hexdigest()
if path.stat().st_size != asset["size"] or "sha256:" + digest != asset["digest"]:
    sys.exit("Downloaded IPA differs from the release")
with zipfile.ZipFile(path) as package:
    de = plistlib.loads(package.read("Payload/NOOP.app/de.lproj/Localizable.strings"))
    if not de.get(key, "").strip() or de[key] == key:
        sys.exit("Missing German translation for the chosen key")
print("Five files on", release["target_commitish"], "and public download checked", name, digest[:16])
print("German translation", de[key])
PY
