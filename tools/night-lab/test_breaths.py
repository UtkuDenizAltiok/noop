"""Known breathing rates and missing-data controls for the offline benchmark adapter."""
import json
import math
from pathlib import Path
import subprocess
import unittest


BINARY = Path.home() / "Library/Caches/noop-handbook/night-lab/.build/release/nightlab"


class BreathTests(unittest.TestCase):
    def test_rates_move_with_the_input_and_a_blank_stays_blank(self):
        def peaks(rate):
            t = 0
            values = []
            while t < 480000:
                values.append(t)
                t += round(800 + 40 * math.sin(t * rate * math.tau / 60000))
            return values

        result = subprocess.run([BINARY, "--benchmark-breaths"], text=True, capture_output=True,
                                input=json.dumps([peaks(12), peaks(15), [], [100, 800]]))
        self.assertEqual(result.returncode, 0, result.stdout)
        estimates = json.loads(result.stdout)
        self.assertEqual(len(estimates), 4)
        for actual, expected in zip(estimates[:2], [12, 15]):
            self.assertEqual(len(actual), 4)
            for estimate in actual:
                self.assertAlmostEqual(estimate, expected, delta=0.6)
        self.assertEqual(estimates[2:], [[None] * 4] * 2)


if __name__ == "__main__":
    unittest.main()
