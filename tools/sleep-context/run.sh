#!/bin/bash
# From the app checkout after the night lab has built its release modules.
set -euo pipefail
cache="$HOME/Library/Caches/noop-handbook/night-lab/.build"
r="$cache/release"
swiftc -O -I "$r" -I "$cache/checkouts/GRDB.swift/Sources/CSQLite" \
    Tools/SleepPSG/Sources/sleeppsg/{SleepAccel,Scoring,RecipePort,Waso}.swift \
    "$(dirname "$0")/main.swift" "$r"/{WhoopProtocol,StrandAnalytics,WhoopStore,OuraProtocol,GRDB}.o \
    -lsqlite3 -o "$cache/context-check"
for dataset in "$@"; do "$cache/context-check" "$dataset"; done
