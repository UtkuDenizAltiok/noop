"""Generate NOOP 13's rolling AltStore entry from the verified testing IPA in the app checkout."""
import argparse
from datetime import date
import json
from pathlib import Path
import plistlib
import zipfile


REPO = "UtkuDenizAltiok/noop"
SITE = "https://github.com/" + REPO
RAW = "https://raw.githubusercontent.com/" + REPO + "/main/"
ICON = RAW + "Strand/Resources/Assets.xcassets/AppIcon.appiconset/icon_512x512.png"


def generate(ipa, published):
    with zipfile.ZipFile(ipa) as z:
        info = plistlib.loads(z.read("Payload/NOOP.app/Info.plist"))
        widget = plistlib.loads(z.read("Payload/NOOP.app/PlugIns/NOOPWidgets.appex/Info.plist"))
    bundle, build = info["CFBundleIdentifier"], info["CFBundleVersion"]
    if bundle != "com.noopapp.noop" or widget["CFBundleIdentifier"] != bundle + ".widgets":
        raise ValueError("Check app and widget identity before publishing")
    if widget["CFBundleVersion"] != build:
        raise ValueError("Mismatched widget and app builds")
    version = info["CFBundleShortVersionString"]
    url = f"{SITE}/releases/download/testing-latest/NOOP-ios-unsigned-v{version}.ipa"
    description = f"NOOP {version} ({build}). See the public testing release for changes and known issues."
    entry = dict(version=version, buildVersion=build, date=published.isoformat(),
                 localizedDescription=description, downloadURL=url, size=ipa.stat().st_size,
                 minOSVersion=info["MinimumOSVersion"])
    privacy = {k: v for source in (info, widget) for k, v in source.items() if k.endswith("UsageDescription")}
    permissions = dict(entitlements=["com.apple.developer.healthkit", "com.apple.developer.healthkit.access",
                                     "com.apple.security.application-groups"], privacy=privacy)
    app = dict(name="NOOP 13", bundleIdentifier=bundle, developerName="Utku Deniz Altiok",
               subtitle="An independent WHOOP companion",
               localizedDescription="NOOP 13 reads your strap over Bluetooth and computes Charge, Effort and Rest on your phone. "
               "Independent continuation of NOOP by NoopApp. Unaffiliated with WHOOP. " + SITE,
               iconURL=ICON, tintColor="44E2B0", category="healthcare-fitness", screenshotURLs=[],
               versions=[entry], appPermissions=permissions, version=version, buildVersion=build,
               versionDate=entry["date"], versionDescription=description, downloadURL=url,
               size=entry["size"], minOSVersion=entry["minOSVersion"])
    return dict(name="NOOP 13", identifier="com.noopapp.noop.utkudenizaltiok.testing",
                sourceURL=RAW + "altstore-source.json", subtitle="Public testing builds of NOOP 13",
                description="NOOP for iPhone, developed independently from NOOP 12.0.0. "
                "Visit the project for Android and Mac downloads.",
                iconURL=ICON, website=SITE, tintColor="44E2B0", apps=[app], news=[])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ipa", type=Path)
    parser.add_argument("published", type=date.fromisoformat)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    path = Path("altstore-source.json")
    source = generate(args.ipa, args.published)
    if args.check:
        if json.loads(path.read_text()) != source:
            raise SystemExit("AltStore source differs from the package or release date")
    else:
        path.write_text(json.dumps(source, indent=2, ensure_ascii=False) + "\n")
