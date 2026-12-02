#!/usr/bin/env python3
"""Self-check of tools/codex_guard.sh with a fake app-server answer (CODEX_GUARD_ANSWER): a fake generation starts
the guard itself (as tools/gen_card_backs.py does), the guard watches the weekly window and the 5-hour one.

  python3 tools/test_codex_guard.py
"""
import json
import os
import subprocess
import sys
import tempfile
import time
import unittest
import uuid
from pathlib import Path

GUARD = Path(__file__).resolve().parent / "codex_guard.sh"
# the generation: starts the guard as its child, then works (sleeps) a while
GEN = """import subprocess, sys, time
subprocess.Popen([sys.argv[1], "90", sys.argv[2]], stdout=open(sys.argv[3], "w"), stderr=subprocess.STDOUT)
time.sleep(30)
"""


def answer(five, week):
    return json.dumps({"id": 2, "result": {"rateLimits": {"limitId": "codex",
        "primary": {"usedPercent": five, "windowDurationMins": 300}, "secondary": {"usedPercent": week, "windowDurationMins": 10080},
        "credits": {"hasCredits": False}}}})


class Guard(unittest.TestCase):
    def run_gen(self, five, week):
        log = Path(tempfile.mkdtemp()) / "guard.log"
        marker = f"fakegen_{uuid.uuid4().hex[:8]}.py"
        env = dict(os.environ, CODEX_GUARD_ANSWER=answer(five, week), GUARD_EVERY="1")
        gen = subprocess.Popen([sys.executable, "-c", GEN, str(GUARD), marker, str(log)], env=env)
        self.addCleanup(lambda: gen.poll() is None and gen.kill())
        return gen, log

    def wait_for(self, log, text, secs=10):
        end = time.time() + secs
        while time.time() < end:
            if log.exists() and text in log.read_text():
                return log.read_text()
            time.sleep(0.2)
        self.fail(f"{text!r} not in the guard's output: {log.read_text() if log.exists() else ''!r}")

    def test_watches_its_parent_and_exits_after_it(self):
        gen, log = self.run_gen(five=20, week=18)
        out = self.wait_for(log, "weekly used=18%, 5-hour used=20%")
        time.sleep(2)
        self.assertIsNone(gen.poll(), "the generation runs on")
        self.assertNotIn("finished", log.read_text(), "the guard did not leave at once: " + out)
        gen.terminate()
        self.wait_for(log, "generation finished")

    def test_stops_at_the_weekly_limit(self):
        gen, log = self.run_gen(five=20, week=91)
        self.wait_for(log, "STOPPED: weekly Codex limit used 91% (>= 90%)")
        self.assertIsNotNone(gen.wait(5), "the generation is stopped")

    def test_stops_at_95_percent_of_the_5_hour_window(self):
        gen, log = self.run_gen(five=96, week=10)
        self.wait_for(log, "STOPPED: 5-hour Codex limit used 96% (>= 95%)")
        self.assertIsNotNone(gen.wait(5), "the generation is stopped")


if __name__ == "__main__":
    unittest.main()
