"""Check all four reusable transformations independently of MAME or ROM files."""
import math
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from formation_model import FLIPS, assembly, transform


class FormationModelTests(unittest.TestCase):
    def test_all_angles_match_cartesian_reflections(self):
        for flip, (x, y) in FLIPS.items():
            for angle in range(256):
                for route in (0, 3, 127, 128, 255):
                    a, r, delay = transform([(angle, route, 17)], flip)[0]
                    old = angle * math.tau / 256
                    new = a * math.tau / 256
                    self.assertAlmostEqual(math.cos(new), math.cos(old) * (-1 if x else 1))
                    self.assertAlmostEqual(math.sin(new), math.sin(old) * (-1 if y else 1))
                    self.assertEqual(r & 127, route & 127)
                    self.assertEqual(bool((r ^ route) & 128), x != y)
                    self.assertEqual(delay, 17)

    def test_composition_replay_and_no_input_mutation(self):
        records = [[a, a, 255 - a] for a in range(256)]
        saved = [r[:] for r in records]
        for flip in FLIPS:
            self.assertEqual(transform(transform(records, flip), flip), transform(records))
            self.assertEqual(transform(records, flip), transform(records, flip))
        self.assertEqual(transform(transform(records, "x"), "y"), transform(records, "xy"))
        self.assertEqual(transform(transform(records, "y"), "x"), transform(records, "xy"))
        self.assertEqual(records, saved)

    def test_invalid_fields_and_native_output(self):
        for record in ([1, 2], [-1, 0, 0], [0, 256, 0], [0, 0, True]):
            with self.assertRaises(ValueError):
                transform([record])
        with self.assertRaises(ValueError):
            transform([], "unknown")
        with self.assertRaises(ValueError):
            assembly([])
        self.assertEqual(assembly(transform([(32, 3, 12)], "xy")),
                         "    DB $01 ; launch record count\n    DB $A0,$03,$0C\n")


if __name__ == "__main__":
    unittest.main()
