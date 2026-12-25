#!/bin/bash
# Build the night lab first to supply the app's libraries with test access.
set -euo pipefail
cache="$HOME/Library/Caches/noop-handbook/night-lab/.build"
r="$cache/release"
python3.12 -I "$(dirname "$0")/extract.py" > "$cache/EngineProbe.swift"
entry=main.swift
if [[ ${1:-} == --scenarios ]]; then entry=scenarios.swift; shift; fi
swiftc -parse-as-library -O -I "$r" -I "$cache/checkouts/GRDB.swift/Sources/CSQLite" \
    "$cache/EngineProbe.swift" "$(dirname "$0")/$entry" "$r"/{WhoopProtocol,StrandAnalytics,WhoopStore,OuraProtocol,GRDB}.o \
    -lsqlite3 -o "$cache/edit-check"
TZ=UTC "$cache/edit-check" "$@"
