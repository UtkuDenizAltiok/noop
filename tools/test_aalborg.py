"""Synthetic clocks and signals only. No study data required."""
from pathlib import Path
import runpy
import tempfile
import unittest
import zipfile

adapter = runpy.run_path(str(Path(__file__).with_name("aalborg.py")))


class AdapterTests(unittest.TestCase):
    def test_epoch_hole_stays_on_the_clock(self):
        with tempfile.TemporaryDirectory() as folder:
            book = Path(folder) / "labels.xlsx"
            with zipfile.ZipFile(book, "w") as z:
                z.writestr("xl/sharedStrings.xml", "<sst><si><t>REM</t></si></sst>")
                z.writestr("xl/worksheets/sheet1.xml", """<sheetData><row/>
                    <row><c r="B2"><v>25569</v></c><c r="C2" t="s"><v>0</v></c></row>
                    <row><c r="B3"><v>25569.00069444444</v></c>
                    <c r="C3"><is><t>Missing</t></is></c></row></sheetData>""")
            labels = adapter["labels"](book)
            self.assertEqual(labels, [(0, 5), (60, -1)])
            self.assertEqual(adapter["epochs"](labels), (0, 90))
        for bad in ([], [(1, 0), (30, 2)], [(1, 0), (1, 1)]):
            with self.assertRaises(ValueError):
                adapter["epochs"](bad)

    def test_wrist_units_start_and_incomplete_second(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "wrist.csv"
            path.write_text("100\n32\n" + "0,64,-64\n" * 16 + "64,64,0\n" * 17)
            self.assertEqual(list(adapter["wrist_rows"](path, 103, 32)), [(-3, .5, 1, -.5)])
            with self.assertRaises(ValueError):
                list(adapter["wrist_rows"](path, 103, 1))
            path.write_text("100\n1\n80.5\n81\n")
            self.assertEqual(list(adapter["wrist_rows"](path, 101, 1)), [(-1, 80.5), (0, 81)])


if __name__ == "__main__":
    unittest.main()
