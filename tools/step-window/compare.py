"""Replay synthetic exported quarters against the iPhone's actual calibration calculation."""
import json
from pathlib import Path
import random
import runpy
import subprocess
import tempfile


def fixture():
    rng = random.Random(442)
    for count in (0, 7, 8, 9, 20, 33, 180, 300):
        for i in range(64):
            base = rng.choice([0.49, 0.5, 0.805, 1, 1.005, 1.25, 2.98, 3.0, 3.01])
            noise = rng.choice([0, 0.03, 0.5, 1.0])
            rows = []
            for j in range(count):
                phone = rng.choice([499, 500, 800, 1000, 1200, 1400]) if i % 2 else 1000
                ticks = max(0, round(phone * (base + rng.uniform(-noise, noise))))
                rows.append([j * 900, phone, ticks])
            yield rows


def replay(cases):
    src = Path("Strand/Data/StepCalibration.swift").read_text()
    swift = src[src.index("enum StepCalibration {"):src.index("    /// Freeze the active strap")] + "}\n"
    driver = r"""
let data = FileHandle.standardInput.readDataToEndOfFile()
let inputs = try JSONDecoder().decode([[[Int]]].self, from: data)
let results = inputs.map { values in
    StepCalibration.calibrate(values.map { .init(start: $0[0], phoneSteps: $0[1], strapTicks: $0[2]) },
                              now: 300 * 900)
}
FileHandle.standardOutput.write(try JSONEncoder().encode(results))
"""
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "main.swift"
        path.write_text("import Foundation\n" + swift + driver)
        return json.loads(subprocess.run(["swift", str(path)], input=json.dumps(cases), text=True,
                                         stdout=subprocess.PIPE, check=True).stdout)


if __name__ == "__main__":
    report = runpy.run_path(str(Path(__file__).parent.parent / "lab.py"))["calibration_summary"]
    cases = list(fixture())
    results = replay(cases)
    accepted = 0
    for i, (windows, result) in enumerate(zip(cases, results, strict=True)):
        description = report(dict(windows=windows, result=result))
        if result is None:
            if "passes fit checks" in description:
                raise ValueError(f"case {i} should have been rejected")
        else:
            accepted += 1
            if "windows consistent with last success" not in description:
                raise ValueError(f"case {i} disagrees with phone: {description}")
    if not 0 < accepted < len(cases):
        raise ValueError("the control must contain both outcomes")
    print(f"{len(cases)} matches, {accepted} fitted, {len(cases)-accepted} rejected")
