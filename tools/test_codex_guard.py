#!/usr/bin/env python3
"""Self-check of tools/codex_guard.sh with a fake app-server answer (CODEX_GUARD_ANSWER): a fake generation starts
the guard itself (as tools/gen_card_backs.py does), the guard watches the weekly window and the 5-hour one. Started from
a shell whose command line names the generation (an agent's Bash tool), it watches only a real generation; the codex
binary is ChatGPT.app's codex-cli/bin/codex when there is one, else its old place (CODEX overrides both).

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
    def script(self, body):
        """A generation script of a name of its own (the guard finds it by it): its path."""
        path = Path(tempfile.mkdtemp()) / f"fakegen_{uuid.uuid4().hex[:8]}.py"
        path.write_text(body)
        return path

    def run_gen(self, five, week):
        log = Path(tempfile.mkdtemp()) / "guard.log"
        script = self.script(GEN)
        env = dict(os.environ, CODEX_GUARD_ANSWER=answer(five, week), GUARD_EVERY="1")
        gen = subprocess.Popen([sys.executable, str(script), str(GUARD), script.name, str(log)], env=env)
        self.addCleanup(lambda: gen.poll() is None and gen.kill())
        return gen, log

    def shell(self, name, log, env, then=""):
        """The guard started from a shell whose command line names the generation (as an agent's Bash tool does)."""
        cmd = f"{GUARD} 90 {name} > {log} 2>&1; echo {name} done{then}"
        sh = subprocess.Popen(["/bin/bash", "-c", cmd], env=env)
        self.addCleanup(lambda: sh.poll() is None and sh.kill())
        return sh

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

    def test_a_shell_naming_the_generation_is_not_it(self):
        log = Path(tempfile.mkdtemp()) / "guard.log"
        sh = self.shell("fakegen_nothere.py", log, dict(os.environ, CODEX_GUARD_ANSWER=answer(10, 10), GUARD_EVERY="1"))
        self.wait_for(log, "generation finished")
        self.assertEqual(sh.wait(5), 0, "no generation runs: the guard leaves at once")

    def test_from_a_shell_it_watches_the_real_generation_and_leaves_after_it(self):
        log = Path(tempfile.mkdtemp()) / "guard.log"
        script = self.script("import time\ntime.sleep(4)\n")
        gen = subprocess.Popen([sys.executable, "-u", str(script)])
        self.addCleanup(lambda: gen.poll() is None and gen.kill())
        sh = self.shell(script.name, log, dict(os.environ, CODEX_GUARD_ANSWER=answer(10, 10), GUARD_EVERY="1"))
        self.wait_for(log, "weekly used=10%")
        self.assertIsNone(gen.poll(), "the generation runs")
        gen.wait(10)
        self.wait_for(log, "generation finished")
        self.assertEqual(sh.wait(5), 0)

    def codex_in(self, app, where, week):
        """A fake codex at app/where that answers as `codex app-server` does."""
        path = app / where
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(f"#!/bin/sh\necho '{answer(20, week)}'\n")
        path.chmod(0o755)

    def guard_with(self, env):
        log = Path(tempfile.mkdtemp()) / "guard.log"
        script = self.script("import time\ntime.sleep(30)\n")
        gen = subprocess.Popen([sys.executable, str(script)])
        self.addCleanup(lambda: gen.poll() is None and gen.kill())
        g = subprocess.Popen([str(GUARD), "90", script.name], stdout=open(log, "w"), stderr=subprocess.STDOUT,
                             env=dict({k: v for k, v in os.environ.items() if k not in ("CODEX", "CODEX_GUARD_ANSWER")}, GUARD_EVERY="1", **env))
        self.addCleanup(lambda: g.poll() is None and g.kill())
        return log

    def test_the_codex_binary(self):
        app = Path(tempfile.mkdtemp())
        self.codex_in(app, "codex", 31)
        self.wait_for(self.guard_with({"CODEX_APP": str(app)}), "weekly used=31%", 20)  # only the old place: it
        self.codex_in(app, "codex-cli/bin/codex", 42)
        self.wait_for(self.guard_with({"CODEX_APP": str(app)}), "weekly used=42%", 20)  # the new one first
        other = Path(tempfile.mkdtemp())
        self.codex_in(other, "codex", 53)
        self.wait_for(self.guard_with({"CODEX_APP": str(app), "CODEX": str(other / "codex")}), "weekly used=53%", 20)


if __name__ == "__main__":
    unittest.main()
