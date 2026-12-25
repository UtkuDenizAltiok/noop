#!/bin/bash
# From the app checkout after the night lab has built its release modules.
set -euo pipefail
cache="$HOME/Library/Caches/noop-handbook/night-lab/.build"
r="$cache/release"
swiftc -O -I "$r" -I "$cache/checkouts/GRDB.swift/Sources/CSQLite" \
    Tools/SleepPSG/Sources/sleeppsg/{SleepAccel,Scoring,RecipePort,Waso}.swift \
    "$(dirname "$0")/main.swift" "$r"/{WhoopProtocol,StrandAnalytics,WhoopStore,OuraProtocol,GRDB}.o \
    -lsqlite3 -o "$cache/context-check"
prefix=no
if [[ ${1:-} == --prefix ]]; then prefix=yes; shift; fi
[[ $# -ge 1 ]] || { echo "Usage: run.sh [--prefix] dataset ..." >&2; exit 2; }
for dataset in "$@"; do
    if [[ "$prefix" == yes ]]; then
        "$cache/context-check" "$dataset" --prefix
    else
        "$cache/context-check" "$dataset"
    fi
done
