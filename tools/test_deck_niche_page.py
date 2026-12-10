"""python3 -m unittest tools/test_deck_niche_page.py: the deck niches page (tools/deck_niche_page.py) has a field for
every value of data/deck_pile.json, builds its page and registers it on the hub."""
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))
import deck_niche_page as P  # noqa: E402


class DeckNichePageTest(unittest.TestCase):
    def test_a_field_for_every_value_and_no_other(self):
        values = json.loads(P.VALUES.read_text(encoding="utf-8"))
        want = set(values) - {"opp"} | {"opp." + k for k in values["opp"]} | {"opp.mirror"}
        self.assertEqual(sorted(P.keys()), sorted(want))
        self.assertEqual(len(P.keys()), len(set(P.keys())), "each value once")
        for g in P.data(values)["groups"]:
            self.assertTrue(g["title"])
            for f in g["fields"]:
                self.assertIn(f["kind"], ("num", "pt", "rect", "color", "bool"), f["key"])
                self.assertTrue(f["label"], f["key"])

    def test_builds_the_page_and_registers_it(self):
        with tempfile.TemporaryDirectory() as tmp:
            demo = Path(tmp) / "deck-niche" / "demo"
            demo.mkdir(parents=True)
            (demo / "index.html").write_text("demo")  # (no export: the demo is there)
            with mock.patch.dict(os.environ, {"CLASSICHS_PAGES": tmp}), mock.patch.object(P, "REFERENCE", Path(tmp) / "none.png"):
                P.main(["--out", str(Path(tmp) / "deck-niche")])
            page = (Path(tmp) / "deck-niche" / "index.html").read_text(encoding="utf-8")
            self.assertNotIn("/*DATA*/", page)
            self.assertIn('"thick_max":20', page)
            self.assertIn("python3 tools/pages.py serve", page, "the hint when the server is down")
            self.assertIn("deck-niche/demo/index.html", page)
            reg = json.loads((Path(tmp) / "pages.json").read_text(encoding="utf-8"))
            entry = next(p for p in reg["pages"] if p["id"] == "deck-niche")
            self.assertEqual((entry["group"], entry["path"]), ("tools", "deck-niche/index.html"))
            self.assertIn("deck_niche_page.py", entry["make"])


if __name__ == "__main__":
    unittest.main()
