#!/bin/bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -f "$tmp/check"; rmdir "$tmp"' EXIT
swiftc -O Strand/Data/HighHRAlertEngine.swift "$(dirname "$0")/main.swift" -o "$tmp/check"
"$tmp/check"
