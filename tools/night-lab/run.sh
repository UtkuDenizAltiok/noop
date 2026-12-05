#!/usr/bin/env bash
# The night lab (README.md): NOOP's shipped nightly HRV, resting heart rate and breathing beside candidate
# methods, on the wearer's own nights or on synthetic ones. Builds against the app's own StrandAnalytics in the
# handbook cache, with testing enabled so `@testable import` reaches the shipped internal functions.
#   bash dist/tools/night-lab/run.sh <noop-backup.sqlite> [--nights]     (a private copy; see README)
#   bash dist/tools/night-lab/run.sh --demo [--count N] [--nights]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="${NOOP_APP:-$HOME/Developer/noop/app}"
W="$HOME/Library/Caches/noop-handbook/night-lab"
mkdir -p "$W/Sources/nightlab"
cp "$HERE"/*.swift "$W/Sources/nightlab/"
cat > "$W/Package.swift" <<PKG
// swift-tools-version:5.9
import PackageDescription
let package = Package(name: "nightlab", platforms: [.macOS(.v13)],
    dependencies: [.package(path: "$REPO/Packages/StrandAnalytics"), .package(path: "$REPO/Packages/WhoopProtocol")],
    targets: [.executableTarget(name: "nightlab", dependencies: ["StrandAnalytics", "WhoopProtocol"],
                                linkerSettings: [.linkedLibrary("sqlite3")])])
PKG
rm -f "$W/.build/release/nightlab"
(cd "$W" && swift build -c release -Xswiftc -enable-testing 2>&1 | grep -E 'error|Build complete' >&2) || true
[ -x "$W/.build/release/nightlab" ] || { echo "build failed: run (cd $W && swift build -c release -Xswiftc -enable-testing)" >&2; exit 1; }
"$W/.build/release/nightlab" "$@"
