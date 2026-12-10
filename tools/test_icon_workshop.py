#!/usr/bin/env python3
"""Self-check of the icon workshop tools: every interface icon is listed once, the sheets split the list, and the
cutter finds the icons of a sheet (a synthetic one: a green sheet of 2 rows x 3 squares). python3 tools/test_icon_workshop.py"""
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import icon_workshop as w  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent


class IconWorkshop(unittest.TestCase):
    def test_every_icon_once(self):
        ids = [i[0] for i in w.ICONS]
        self.assertEqual(len(ids), len(set(ids)))
        kinds = re.search(r"const KINDS := \[(.*?)\]", (ROOT / "tests/test_icons.gd").read_text(), re.S).group(1)
        classes = re.search(r"const CLASSES := \[(.*?)\]", (ROOT / "ui/icons.gd").read_text()).group(1)
        for k in re.findall(r'"(\w+)"', kinds + classes):
            self.assertIn(k, ids)
        self.assertTrue(set(w.REF) <= set(ids))

    def test_sheets_split_the_list(self):
        sheets = w.var_sheets()
        self.assertEqual(sum(sheets, []), [i[0] for i in w.ICONS])
        self.assertTrue(all(1 <= len(s) <= w.PER_SHEET for s in sheets))
        p = w.var_prompt(3, ["bracket", "swiss"])
        self.assertIn('Row 2: 7 different icons for "the Swiss system', p)
        self.assertIn("./out/var_03.png", p)

    def test_final_sheets_draw_every_icon(self):
        drawn = sum([ids for ids, _key in w.FINAL_SHEETS], [])
        for i, *_ in w.ICONS:
            self.assertTrue(i in drawn or i in w.DERIVED, i)
        for base, _how in w.DERIVED.values():
            self.assertIn(base, drawn)
        self.assertTrue(all(len(ids) % w.FINAL_COLS == 0 and set(ids) <= set(w.FINAL) for ids, _k in w.FINAL_SHEETS))
        p = w.final_prompt(0, w.FINAL_SHEETS[0][0], "magenta")
        self.assertIn("Row 2, column 4: a round wax seal", p)
        self.assertIn("#FF00FF", p)
        self.assertEqual(len(w.studs(7)), 7)
        self.assertTrue(all(0.1 <= c <= 0.9 for xy in w.studs(7) for c in xy))

    def test_cutter_keys_magenta_and_names_cells(self):
        with tempfile.TemporaryDirectory() as d:
            sheet = Path(d) / "sheet.png"
            draw = []
            for k in range(4):
                x, y = 30 + (k % 2) * 150, 30 + (k // 2) * 120
                draw += ["-draw", f"rectangle {x},{y} {x + 60},{y + 60}"]
            subprocess.run(["magick", "-size", "320x260", "xc:#ff00ff", "-fill", "#2f8f3a", *draw, str(sheet)], check=True)
            subprocess.run([w.GODOT, "--headless", "--path", str(ROOT), "--script", "res://tools/icon_workshop_cut.gd", "--",
                            str(sheet), d, "2", "2", "a,b,c,d", "magenta"], check=True, capture_output=True)
            self.assertEqual(sorted(p.name for p in Path(d).glob("?.png")), ["a.png", "b.png", "c.png", "d.png"])
            px = subprocess.run(["magick", str(Path(d) / "a.png"), "-format", "%[pixel:p{80,80}] %[pixel:p{0,0}]", "info:"],
                                capture_output=True, text=True).stdout
            self.assertIn("srgba(47,143,58", px.replace(" ", "")[:20])  # a green icon stays (the key is magenta)
            self.assertIn(",0)", px.split()[-1])  # the background is see-through

    def test_cutter_finds_each_icon(self):
        with tempfile.TemporaryDirectory() as d:
            sheet = Path(d) / "sheet.png"
            draw = []
            for r in range(2):
                for c in range(3):
                    x, y = 40 + c * 120, 30 + r * 110
                    draw += ["-draw", f"rectangle {x},{y} {x + 50 + c * 10},{y + 60}"]
            subprocess.run(["magick", "-size", "420x260", "xc:#00ff00", "-fill", "#d0a040", *draw, str(sheet)], check=True)
            subprocess.run([w.GODOT, "--headless", "--path", str(ROOT), "--script", "res://tools/icon_workshop_cut.gd", "--",
                            str(sheet), d, "2", "3", "a,b"], check=True, capture_output=True)
            got = sorted(str(p.relative_to(d)) for p in Path(d).glob("*/*.png"))
            self.assertEqual(got, ["a/1.png", "a/2.png", "a/3.png", "b/1.png", "b/2.png", "b/3.png"])


if __name__ == "__main__":
    unittest.main()
