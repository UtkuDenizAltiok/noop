#!/usr/bin/env python3
"""Compare the complete pre-446 and current SQLite change detectors on synthetic data.

Run from app with python3.12 dist/tools/sync-cost.py. Requires git history, no device or private files.
Numbers are per-process CPU milliseconds per warm read, never a phone energy or accuracy estimate.
"""
from pathlib import Path
import sqlite3
import statistics
import subprocess
import time

PATH = "Packages/WhoopStore/Sources/WhoopStore/Reads.swift"
PRIOR = "41201121a"
old = subprocess.check_output(["git", "show", f"{PRIOR}:{PATH}"], text=True)
before = old.split("public func analysisFingerprint()", 1)[1].split('"""', 2)[1]
after = Path(PATH).read_text().split("static func analysisFingerprintSQL()", 1)[1].split('"""', 2)[1]


def fixture(owners, n, layout):
    db = sqlite3.connect(":memory:")
    db.row_factory = sqlite3.Row
    db.executescript("""
        CREATE TABLE hrSample(deviceId TEXT NOT NULL, ts INTEGER NOT NULL, bpm INTEGER,
                              PRIMARY KEY(deviceId,ts));
        CREATE TABLE rrInterval(deviceId TEXT NOT NULL, ts INTEGER, rrMs INTEGER, srcChannel INTEGER,
                                tsSuspect INTEGER, PRIMARY KEY(deviceId,ts,rrMs));
        CREATE INDEX source_suspect ON rrInterval(srcChannel,tsSuspect);
        CREATE TABLE pairedDevice(id TEXT PRIMARY KEY,brand TEXT,model TEXT,status TEXT);
    """)
    for table in ("ppgHrSample","respSample","gravitySample","sleepStateSample","event",
                  "spo2Sample","skinTempSample","stepSample"):
        db.execute(f"CREATE TABLE {table}(ts INTEGER)")
    check(db)
    db.execute("""WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<?)
                  INSERT INTO hrSample SELECT 's'||(i%?), i*2, 60+i%30 FROM n""", (n, owners))
    channels = {
        "mixed": "CASE (ts/2)%8 WHEN 0 THEN NULL WHEN 1 THEN 8 WHEN 2 THEN 6 WHEN 3 THEN 9 WHEN 4 THEN 7 ELSE 5 END",
        "5/7": "CASE WHEN ts%4=0 THEN 7 ELSE 5 END",
        "6": "6",
    }
    db.execute(f"""INSERT INTO rrInterval SELECT deviceId,ts,800,{channels[layout]},
                  CASE WHEN ts%17=0 THEN 1 WHEN ts%13=0 THEN NULL WHEN ts%11=0 THEN 2 ELSE 0 END
                  FROM hrSample""")
    # Keep one owner unregistered. Later arrival can have a lower timestamp.
    check(db)
    for statement in (
        "INSERT INTO pairedDevice VALUES ('s1','WHOOP','5.0','active')",
        "INSERT INTO pairedDevice VALUES ('s8','WHOOP','4.0','retired')",
        "UPDATE pairedDevice SET model='MG' WHERE id='s1'",
        "INSERT INTO hrSample VALUES ('old',1,58)",
        "INSERT INTO hrSample VALUES ('other',90000000,58)",
        "INSERT INTO rrInterval VALUES ('old',1,792,5,NULL)",
        "UPDATE rrInterval SET tsSuspect=1 WHERE deviceId='old'",
        "INSERT INTO gravitySample VALUES(12)",
        "INSERT INTO stepSample VALUES(14)",
        "INSERT INTO respSample VALUES(10)",
        "INSERT INTO skinTempSample VALUES(12)",
        "INSERT INTO spo2Sample VALUES(11)",
        "INSERT INTO sleepStateSample VALUES(18)",
        "INSERT INTO ppgHrSample VALUES(12)",
        "INSERT INTO event VALUES(15)",
    ):
        db.execute(statement)
        check(db)
    return db


def check(db):
    expected = dict(db.execute(before).fetchone())
    actual = dict(db.execute(after).fetchone())
    if actual != expected:
        raise ValueError((expected, actual))
    return len(actual)


def benchmark(db, repeats=12):
    times = ([], [])
    for i in range(repeats):
        for j in (i % 2, 1 - i % 2):
            start = time.process_time_ns()
            db.execute((before, after)[j]).fetchone()
            times[j].append((time.process_time_ns() - start) / 1e6)
    return tuple(statistics.median(series) for series in times)


if __name__ == "__main__":
    print(f"SQLite {sqlite3.sqlite_version}. Warm median, 12 reads per version, alternating order.")
    for owners, rows, group in [(1, 2000, "mixed"), (1, 600000, "5/7"), (4, 600000, "mixed"), (4, 600000, "6")]:
        db = fixture(owners, rows, group)
        columns = check(db)
        a, b = benchmark(db)
        print(f"{owners} initial owners, {rows} initial rows per stream, RR {group}, {columns} columns match"
              f" | {a:.3f} -> {b:.3f} ms | {(a-b)*100/a:.1f}% less CPU")
        db.close()
