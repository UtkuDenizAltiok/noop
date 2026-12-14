"""Offline stress test on PhysioNet BIDMC v1.0.0. See README for attribution and limits."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys

import numpy as np
from scipy.io import loadmat
from scipy.signal import butter, find_peaks, sosfiltfilt
from wfdb.processing import xqrs_detect


BINARY = Path.home() / "Library/Caches/noop-handbook/night-lab/.build/release/nightlab"
DIGEST = "91865c2fffff70868875545f897542003d376a53262c7c0ead5b6e9109e884db"
METHODS = ("shipped", "fine", "gaps", "both")


def peaks(channel, optical):
    signal = np.asarray(channel["v"], dtype=float)
    fs = int(channel["fs"])
    if fs != 125 or not 480 * fs <= len(signal) <= 480 * fs + 1:
        raise ValueError("Unexpected BIDMC sampling rate or duration")
    if not np.all(np.isfinite(signal)):
        return []
    if optical:
        # Fixed, deliberately simple pulse detector. Neither peak detector sees breath labels.
        sos = butter(3, [0.5, 5], btype="bandpass", fs=fs, output="sos")
        pulse = sosfiltfilt(sos, signal)
        amplitude = np.percentile(pulse, 95) - np.percentile(pulse, 5)
        indices, _ = find_peaks(pulse, distance=round(0.30 * fs), prominence=0.25 * amplitude)
    else:
        indices = xqrs_detect(sig=signal, fs=fs, verbose=False)
    return np.rint(indices * (1000.0 / fs)).astype(int).tolist()


def estimates(rows, kind):
    sequences = [peaks(row[kind], kind == "ppg") for row in rows]
    result = subprocess.run([BINARY, "--benchmark-breaths"], input=json.dumps(sequences),
                            capture_output=True, check=True, text=True)
    matrix = np.asarray(json.loads(result.stdout), dtype=float)
    if matrix.shape != (len(rows), len(METHODS)):
        raise ValueError("Unexpected number of estimates")
    return matrix


def report(labels, predictions, group):
    valid = np.isfinite(predictions)
    shared = valid.all(axis=1)
    print(f"{group}: {len(labels)} recordings, {shared.sum()} common estimates")
    if not shared.any():
        return
    y = labels[shared]
    errors = predictions[shared] - y[:, None]
    absolute = np.abs(errors)
    for i, method in enumerate(METHODS):
        print(f"  {method:8s} returned {valid[:, i].sum():2d}, paired MAE {absolute[:, i].mean():.3f}, "
              f"bias {errors[:, i].mean():+.3f}, within 2/min {(absolute[:, i] <= 2).sum()}/{len(y)}")
    # Paired record bootstrap. Overlapping windows would overstate the sample size.
    rng = np.random.default_rng(42)
    delta = absolute[:, -1] - absolute[:, 0]
    boot = rng.choice(delta, (10000, len(delta)), replace=True).mean(axis=1)
    low, high = np.quantile(boot, [0.025, 0.975])
    print(f"  both minus shipped MAE {delta.mean():+.3f}, 95% bootstrap interval [{low:+.3f}, {high:+.3f}]")


def main(path):
    if hashlib.sha256(path.read_bytes()).hexdigest() != DIGEST:
        raise SystemExit("Expected the complete PhysioNet BIDMC v1.0.0 bidmc_data.mat")
    rows = loadmat(path, simplify_cells=True)["data"]
    if len(rows) != 53:
        raise ValueError("Expected 53 recordings")
    # Two independent annotators. Counts per eight-minute recording avoid treating the clinical
    # monitor's own respiratory-rate estimate as the reference.
    labels = np.array([[len(row["ref"]["breaths"][key]) / 8 for key in ("ann1", "ann2")] for row in rows])
    reference = labels.mean(axis=1)
    print(f"Mean absolute difference between annotators {np.abs(labels[:, 0] - labels[:, 1]).mean():.3f}/min")
    inside = (reference >= 8) & (reference <= 25)
    for kind in ("ekg", "ppg"):
        predicted = estimates(rows, kind)
        report(reference, predicted, kind)
        report(reference[inside], predicted[inside], kind + " (reference within 8–25)")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
