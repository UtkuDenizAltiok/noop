"""Run after run.sh. A synthetic backup exercises the actual read-only night-lab binary."""
import hashlib
import runpy
from pathlib import Path
import sqlite3
import subprocess
import tempfile
import unittest


BINARY = Path.home() / "Library/Caches/noop-handbook/night-lab/.build/release/nightlab"


class ReplayTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.path = Path(folder.name) / "fixture.sqlite"
        self.db = sqlite3.connect(self.path)
        self.addCleanup(self.db.close)
        self.db.executescript("""
            CREATE TABLE sleepSession(deviceId, startTs, endTs, stagesJSON, avgHrv, restingHr, startTsAdjusted, userEdited);
            INSERT INTO sleepSession VALUES('band-noop', 100, 10900, NULL, 40.0, NULL, NULL, 0);
            CREATE TABLE journal(day, question, numericValue);
            CREATE TABLE pairedDevice(id, brand, model);
            INSERT INTO pairedDevice VALUES('band', 'WHOOP', '5.0');
            CREATE TABLE rrInterval(deviceId, ts, rrMs, srcChannel, tsSuspect, ord, seq);
            CREATE TABLE hrSample(deviceId, ts, bpm);
        """)

    def beats(self, channel, variation, suspect=None):
        self.db.executemany("INSERT INTO rrInterval VALUES('band', ?, ?, ?, ?, 0, 0)",
                            ((ts, 1000 + (variation if ts % 2 else -variation), channel, suspect)
                             for ts in range(100, 10900)))

    def replay(self):
        self.db.commit()
        before = hashlib.sha256(self.path.read_bytes()).digest()
        result = subprocess.run([BINARY, self.path], check=True, capture_output=True, text=True)
        self.assertEqual(before, hashlib.sha256(self.path.read_bytes()).digest())
        return result.stdout

    def test_history_wins_even_with_overlapping_standard_and_live_beats(self):
        self.beats(5, 20)
        expected = self.replay()
        self.assertIn("median 100 %", expected)
        self.assertIn("1/1", expected)
        self.beats(7, 40)
        self.beats(6, 55)
        self.assertEqual(expected, self.replay())

    def test_suspect_or_out_of_window_history_cannot_displace_standard_beats(self):
        self.beats(7, 20)
        expected = self.replay()
        self.beats(5, 30, 1)
        self.db.execute("INSERT INTO rrInterval VALUES('band', 99, 900, 5, NULL, 0, 0)")
        self.db.execute("INSERT INTO rrInterval VALUES('other', 100, 900, 5, NULL, 0, 0)")
        self.assertEqual(expected, self.replay())

    def test_the_stream_report_selects_the_same_channel_and_device(self):
        self.beats(5, 20)
        self.beats(7, 40)
        self.beats(6, 55)
        self.db.execute("INSERT INTO rrInterval VALUES('other', 100, 550, 5, NULL, 0, 0)")
        lab = runpy.run_path(str(Path(__file__).resolve().parents[1] / "lab.py"))
        read = lab["night_intervals"]
        self.assertEqual(read(self.db, "band", 100, 101), [980, 1020])
        self.db.execute("UPDATE rrInterval SET tsSuspect = 1 WHERE srcChannel = 5")
        self.assertEqual(read(self.db, "band", 100, 101), [960, 1040])
        self.db.execute("DELETE FROM rrInterval WHERE srcChannel IS NOT 6")
        self.assertEqual(read(self.db, "band", 100, 101), [])

    def test_a_shortened_session_uses_the_edited_start_for_the_three_hour_cutoff(self):
        self.db.execute("UPDATE sleepSession SET startTsAdjusted = 200, userEdited = 1")
        self.assertIn("No nights to analyse.", self.replay())

    def test_an_edit_is_flagged_even_when_the_estimate_matches(self):
        self.beats(5, 20)
        self.db.execute("UPDATE sleepSession SET userEdited = 1")
        self.assertIn("Edited sessions: 1", self.replay())

    def test_a_mismatch_on_an_edited_night_is_separate_from_untouched_nights(self):
        self.beats(5, 20)
        self.db.execute("INSERT INTO sleepSession VALUES('band-noop', 11000, 21800, NULL, 40.0, NULL, NULL, 1)")
        report = self.replay()
        self.assertIn("Unedited: HRV 1/1", report)
        self.assertIn("Edited: HRV 0/1", report)

    def test_only_one_check_in_per_wake_day(self):
        self.db.execute("INSERT INTO sleepSession VALUES('band-noop', 12000, 23600, NULL, NULL, NULL, NULL, 0)")
        self.db.execute("INSERT INTO journal VALUES(date(10900,'unixepoch','localtime'), 'Check-in: rested (1-5)', 3)")
        self.assertIn("morning check-ins (rested) on 1.", self.replay())

    def test_missing_replay_is_counted_against_stored_nights(self):
        self.beats(6, 20)
        self.assertIn("0/1", self.replay())


if __name__ == "__main__":
    unittest.main()
