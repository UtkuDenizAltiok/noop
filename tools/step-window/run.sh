#!/bin/bash
# Synthetic only. Run tools/night-lab/run.sh --demo first to build the public app libraries.
set -euo pipefail
cache="$HOME/Library/Caches/noop-handbook/night-lab/.build"
r="$cache/release"
work=$(mktemp -d "$cache/step-window.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
if [[ "${1:-}" == --boundaries ]]; then
    sources=("$(dirname "$0")/boundaries.swift")
    shift
elif [[ "${1:-}" == --coverage && $# == 1 ]]; then
    sources=("$work/Pair.swift" "$(dirname "$0")/coverage.swift" StrandiOSShared/{WidgetSnapshot,HrTrace,StressTrace}.swift)
    shift
    python3.12 -I - "$work/Pair.swift" <<'PYPAIR'
from pathlib import Path
import sys

source = Path("Strand/Data/StepCalibration.swift").read_text()
start = source.index("enum StepCalibration {")
end = source.index("    /// The last stored result", start)
Path(sys.argv[1]).write_text("import Foundation\nimport StrandAnalytics\nimport WhoopProtocol\n" +
                            source[start:end] + "}\n")
PYPAIR
else
    sources=("$work/Current.swift" "$(dirname "$0")/main.swift")
    python3.12 -I - "$work/Current.swift" <<'PY'
from pathlib import Path
import re, sys

app = Path("Strand")
cal = (app / "Data/StepCalibration.swift").read_text()
engine = (app / "Data/IntelligenceEngine.swift").read_text()
workout = (app / "Screens/WorkoutDetailView.swift").read_text()
# Fail if the window or the workout calculation needs a new review. No access to preferences.
if "await intelligence.analyzeRecent()" not in cal or "for offset in 0..<maxDays {" not in engine:
    raise SystemExit("Check calibration and rescore call sites")
start = cal.index("enum StepCalibration {")
end = cal.index("    /// Freeze the active strap", start)
days, = re.findall(r"func analyzeRecent\(maxDays: Int = (\d+),", engine)
line, = re.findall(r"^ +let scaled = Int\(.*profile\.stepTicksPerStep.*$", workout, re.M)
Path(sys.argv[1]).write_text("import Foundation\nimport StrandAnalytics\n" + cal[start:end] + "}\n" +
    f"let window = {days}\nfunc workoutCount(ticks: Int, profile: UserProfile) -> Int " +
    "{\n" + line + "\n    return scaled\n}\n")
PY
fi
swiftc -parse-as-library -O -I "$r" -I "$cache/checkouts/GRDB.swift/Sources/CSQLite" \
    "${sources[@]}" "$r"/{WhoopProtocol,StrandAnalytics,WhoopStore,OuraProtocol,GRDB}.o \
    -lsqlite3 -o "$work/check"
TZ=UTC "$work/check" "$@"
