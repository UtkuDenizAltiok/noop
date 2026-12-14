#!/bin/bash
# Build the night lab first to supply the app's libraries with test access.
set -euo pipefail
cache="$HOME/Library/Caches/noop-handbook/night-lab/.build"
r="$cache/release"
swiftc -parse-as-library -O -I "$r" -I "$cache/checkouts/GRDB.swift/Sources/CSQLite" \
    "$(dirname "$0")/main.swift" "$r"/{WhoopProtocol,StrandAnalytics,WhoopStore,OuraProtocol,GRDB}.o \
    -lsqlite3 -o "$cache/edit-check"
"$cache/edit-check"
