#!/usr/bin/env python3
"""Exercise the actual SELECT clauses in the Swift store against a synthetic in-memory SQLite fixture."""
import datetime as dt
from pathlib import Path
import random
import re
import sqlite3

store = Path("Packages/WhoopStore/Sources/WhoopStore")
source = "\n".join((store/name).read_text() for name in ["MetricSeriesStore.swift", "Reads.swift"])
parts = dict(re.findall(r'static let (\w+SQL) = "([^"\n]+)"', source))
dashboard = "".join(parts[f"dashboard{k}SQL"] for k in ("Sources", "Metrics", "Join", "Latest", "Stress"))
stress = "".join(parts[f"stress{s}{k}SQL"] for s in ("Hr", "Rr", "Motion") for k in ("Count", "Last"))
battery = parts["recentBatterySQL"]


def plan(db, query, args):
    return [r[3] for r in db.execute("EXPLAIN QUERY PLAN " + query, args)]


def check_dashboard(db):
    db.executescript("""
        CREATE TABLE metricSeries(deviceId TEXT NOT NULL,day TEXT NOT NULL,key TEXT NOT NULL,value REAL,
                                  PRIMARY KEY(deviceId, day, key));
        CREATE INDEX seriesScope ON metricSeries(deviceId,key,day);
    """)
    day = dt.date(2026, 8, 20)
    dates = [(day + dt.timedelta(days=i)).isoformat() for i in range(-3999, 4)]
    keys = ["stress", "fitness_age", "vitality", "vo2max_est"]
    devices = ["my-whoop", "a", "b", "c"]
    rnd = random.Random(446)
    owners = devices + [d+"-noop" for d in devices]
    data = {}
    for owner in owners:
        for key in keys:
            for d in dates:
                if rnd.random() < 0.6:
                    data[owner, d, key] = rnd.randint(0, 300) / 100
    db.executemany("INSERT INTO metricSeries VALUES(?,?,?,?)", [(*k, v) for k,v in data.items()])
    checks = 0
    for target in devices:
        allowed = list(dict.fromkeys((target, "my-whoop")))
        weekly = allowed + [x+"-noop" for x in allowed]
        for end in (-4, -10, -400, -3000):
            for horizon in (1, 7, 120, 4000):
                start, stop = dates[max(0, len(dates)+end-horizon+1)], dates[end]
                args = dict(active=target, through=stop, firstDay=start, lastDay=dates[-1])
                actual = list(db.execute(dashboard, args))
                expected = []
                for owner in allowed:
                    for date in dates:
                        pair = owner, date, "stress"
                        if start <= date <= stop and pair in data:
                            expected.append((*pair, data[pair]))
                for owner in weekly:
                    for key in keys[1:]:
                        for date in reversed(dates):
                            pair = owner, date, key
                            if date <= stop and pair in data:
                                expected.append((*pair, data[pair]))
                                break
                assert sorted(actual) == sorted(expected)
                checks += 1
    print(f"{checks} dashboard windows matched independent enumeration on {len(data)} rows")
    explain = plan(db, dashboard, args)
    assert not any(re.search(r"^SCAN (m|d|metricSeries)\b", s) for s in explain), explain
    print("weekly plans", [r for r in explain if r.startswith("SEARCH")])
    # Dense two-import case. The view requires only one latest weekly point per source.
    db.execute("DELETE FROM metricSeries")
    db.executemany("INSERT INTO metricSeries VALUES(?,?,?,1)",
                   ((s,d,k) for s in weekly for d in dates[:4000] for k in keys))
    previous = len(allowed)*4000 + len(weekly)*4000*3
    for horizon in [120,4000]:
        rows = list(db.execute(dashboard, dict(active=target, through=dates[3999],
                                              firstDay=dates[4000-horizon], lastDay=dates[3999])))
        assert len(rows) == len(allowed)*horizon + len(weekly)*3
        print(f"{horizon} daily rows, {previous} previous matching rows, {len(rows)} bounded matching rows")


def check_streams(db):
    for table in ("hrSample", "rrInterval", "gravitySample"):
        db.execute(f"CREATE TABLE {table}(deviceId TEXT NOT NULL,ts INTEGER NOT NULL,value INTEGER)")
        db.execute(f"CREATE INDEX {table}Range ON {table}(deviceId,ts)")
    args = dict(deviceId="day", **{"from": 1, "to": 86400})
    p = plan(db, stress, args)
    assert sum("USING COVERING INDEX" in r for r in p) == 6, p
    print("stress, 6 covering-index searches")
    db.execute("CREATE TABLE battery(deviceId TEXT NOT NULL,ts INTEGER NOT NULL,soc REAL,PRIMARY KEY(deviceId,ts))")
    # 14 days of eight-minute readings. Recharge just after the old truncation point.
    db.executemany("INSERT INTO battery VALUES('day',?,?)",
                   ((n*480,16 if n <= 2000 else 91.5) for n in range(1,2521)))
    args.update(to=14*86400,limit=2000)
    old = list(db.execute("SELECT * FROM battery WHERE deviceId=:deviceId AND ts BETWEEN :from AND :to ORDER BY ts LIMIT :limit",args))
    new = list(db.execute(battery,args))
    print("last percentage",old[-1][2],new[0][2],"missing hours",(new[0][1]-old[-1][1])/3600)
    assert old[-1][2] == 16 and new[0][2] == 91.5
    assert len(new)==2000 and new[0][1]==14*86400


if __name__ == "__main__":
    db = sqlite3.connect(":memory:")
    check_dashboard(db)
    check_streams(db)
    db.close()
