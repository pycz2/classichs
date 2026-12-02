"""Checks of tools/run_tests.py: python3 -m unittest tools/test_run_tests.py"""
import os
import sys
import tempfile
import time
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import run_tests  # noqa: E402


class Prune(unittest.TestCase):
    def test_keeps_the_newest_failed_runs_and_any_fresh_one(self):
        with tempfile.TemporaryDirectory() as d:
            d = Path(d)
            now = time.time()
            for i in range(6):  # six old runs, an hour or more apart
                p = d / f"classichs-tests-old{i}"
                p.mkdir()
                os.utime(p, (now - 7200 - i * 3600, now - 7200 - i * 3600))
            (d / "classichs-tests-fresh").mkdir()  # a run going on now (or just ended)
            (d / "other-folder").mkdir()  # not a run of this script: never touched
            old = d / "other-folder"
            os.utime(old, (now - 99999, now - 99999))
            run_tests.prune(d, keep=3)
            left = sorted(p.name for p in d.iterdir())
            self.assertEqual(left, ["classichs-tests-fresh", "classichs-tests-old0", "classichs-tests-old1",
                                    "other-folder"])  # the three newest runs, the fresh one among them

    def test_a_fresh_run_stays_even_past_the_newest(self):
        with tempfile.TemporaryDirectory() as d:
            d = Path(d)
            now = time.time()
            for i in range(5):  # five runs going on at once, all fresh
                (d / f"classichs-tests-now{i}").mkdir()
            run_tests.prune(d, keep=3)
            self.assertEqual(len(list(d.iterdir())), 5)


if __name__ == "__main__":
    unittest.main()
