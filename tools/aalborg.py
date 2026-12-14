"""Convert AAUWSS v1.1 wrist HR + acceleration and manual PSG to SleepPSG's sleep-accel text layout.

Use python3.12 -I dist/tools/aalborg.py <extracted AAUWSS> <fresh output directory>.
Source and licence: Djanian et al., https://zenodo.org/records/16919071 (CC BY 4.0).
Clock offsets follow the authors' sf_sleep/preprocessing/aauwss_sleep_dataset_alignment.py.
Use subjects 1–11 for continuous-night comparisons. Subjects 12 and 13 had PSG restarts.
No pickled data or external links are loaded. The times in the output are relative to the first label.
"""
import csv
from itertools import islice
from pathlib import Path
import sys
import xml.etree.ElementTree as ET
import zipfile


CODES = {"Wake": 0, "N1": 1, "N2": 2, "N3": 3, "REM": 5, "Missing": -1}


def labels(path):
    with zipfile.ZipFile(path) as book:
        def xml(name):
            if book.getinfo(name).file_size > 4_000_000:
                raise ValueError("unexpected annotation size")
            return ET.fromstring(book.read(name))

        strings = [el.text for el in xml("xl/sharedStrings.xml").findall(".//{*}t")] \
            if "xl/sharedStrings.xml" in book.namelist() else []
        rows = xml("xl/worksheets/sheet1.xml").findall(".//{*}row")
        values = []
        for row in rows[1:]:
            cells = {}
            for cell in row.findall("{*}c"):
                key = cell.get("r")[0]
                value = cell.findtext("{*}v") or cell.findtext(".//{*}t")
                cells[key] = strings[int(value)] if cell.get("t") == "s" else value
            # Excel's 1900 system with its historical leap-year adjustment.
            wall = round((float(cells["B"]) - 25569) * 86400)
            values.append((wall, CODES[cells["C"]]))
        return values


def epochs(records):
    if not records or any(t <= prev or (t-prev) % 30 for (prev, _), (t, _) in zip(records, records[1:])):
        raise ValueError("off-grid PSG")
    # Keep wall-clock gaps. SleepPSG excludes unlabelled epochs rather than compressing time.
    return records[0][0], records[-1][0] + 30 - records[0][0]


def wrist_rows(path, reference, hz):
    with open(path) as stream:
        rows = csv.reader(stream)
        first = float(next(rows)[0]) - reference
        if not first.is_integer() or float(next(rows)[0]) != hz:
            raise ValueError("unexpected clock or sampling rate")
        t = int(first)
        while True:
            batch = list(islice(rows, hz))
            if len(batch) < hz:
                break
            if hz == 1:
                yield t, float(batch[0][0])
            else:
                # The E4 file reports units of 1/64 g. SleepPSG uses whole-second axis means.
                x, y, z = (sum(map(int, col)) / (64 * hz) for col in zip(*batch, strict=True))
                yield t, x, y, z
            t += 1


def convert(root, out):
    out.mkdir(parents=True, exist_ok=False)
    for name in ("motion", "heart_rate", "labels"):
        (out / name).mkdir()
    for i in range(1, 12):
        subject = f"subject_{i:02d}"
        records = labels(root / f"annotations/{subject}_manual_annotation.xlsx")
        start, duration = epochs(records)
        reference = start - (3600 if i <= 3 else 7200)
        for file, dest, hz in [("HR", f"heart_rate/{i}_heartrate.txt", 1),
                               ("ACC", f"motion/{i}_acceleration.txt", 32)]:
            data = list(wrist_rows(root / f"empatica/{subject}/{file}.csv", reference, hz))
            before, after = -data[0][0], data[-1][0] + 1 - duration
            print(f"{subject} {file} seconds before/after PSG {before} {after}", flush=True)
            if min(before, after) < 0:
                raise ValueError("incomplete wrist coverage")
            with open(out / dest, "w") as stream:
                for row in data:
                    print(*row, file=stream)
        with open(out / f"labels/{i}_labeled_sleep.txt", "w") as stream:
            for t, stage in records:
                print(t-start, stage, file=stream)


if __name__ == "__main__":
    convert(Path(sys.argv[1]), Path(sys.argv[2]))
