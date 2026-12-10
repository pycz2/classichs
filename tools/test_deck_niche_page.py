"""python3 -m unittest tools/test_deck_niche_page.py: the deck niches page (tools/deck_niche_page.py) has a field for
every value of a deck in data/deck_pile.json (each deck has them all), its presets use only those, it builds its page
and registers it on the hub."""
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
        self.assertEqual(sorted(values), ["opp", "own"])
        self.assertEqual(sorted(values["own"]), sorted(values["opp"]), "each deck its full set")
        self.assertEqual(sorted(P.keys()), sorted(values["own"]))
        self.assertEqual(len(P.keys()), len(set(P.keys())), "each value once")
        for g in P.data(values)["groups"]:
            self.assertTrue(g["title"])
            for f in g["fields"]:
                self.assertIn(f["kind"], ("num", "pt", "size", "rect", "v3", "color", "bool"), f["key"])
                self.assertTrue(f["label"], f["key"])
                n = {"pt": 2, "size": 2, "rect": 4, "v3": 3}.get(f["kind"])
                if n:
                    self.assertEqual(len(values["own"][f["key"]]), n, f["key"])
        self.assertEqual([g["title"] for g in P.data(values)["groups"]],
                         ["Камера и перспектива", "Поворот", "Положение", "Колода и толщина", "Рубашка",
                          "Ниша и отверстие", "Тень и свет", "Подсказка"])

    def test_the_presets_know_their_keys(self):
        values = json.loads(P.VALUES.read_text(encoding="utf-8"))
        d = P.data(values)
        self.assertEqual(sorted(d["presets"]), ["Как в оригинале", "Как сейчас в игре"])
        self.assertEqual(d["presets"]["Как сейчас в игре"], values, "the game's values as they are")
        self.assertEqual(d["game"], values)
        for s in ("own", "opp"):
            self.assertEqual(sorted(d["values"][s]), sorted(values[s]), "the page starts from a full set")
            self.assertEqual({k: d["values"][s][k] for k in P.ORIGINAL[s]}, P.ORIGINAL[s], "fitted to the original")
            self.assertEqual(d["values"][s]["hint_delay"], values[s]["hint_delay"], "what was not fitted: the game's")
        for name, preset in d["presets"].items():
            self.assertEqual(sorted(preset), ["opp", "own"], name)
            for side in preset.values():
                self.assertEqual(set(side) - set(P.keys()), set(), name)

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
            self.assertIn("Как в оригинале", page)
            self.assertIn("показать ориентацию рубашки", page)
            self.assertIn("Скопировать с моей колоды", page)
            self.assertIn("Как сейчас в игре", page)
            self.assertIn("Загрузить картинку…", page)
            self.assertIn("deck_back", page, "the backs picked go to the demo")
            self.assertIn("python3 tools/pages.py serve", page, "the hint when the server is down")
            self.assertIn("deck-niche/demo/index.html", page)
            reg = json.loads((Path(tmp) / "pages.json").read_text(encoding="utf-8"))
            entry = next(p for p in reg["pages"] if p["id"] == "deck-niche")
            self.assertEqual((entry["group"], entry["path"]), ("tools", "deck-niche/index.html"))
            self.assertIn("deck_niche_page.py", entry["make"])


if __name__ == "__main__":
    unittest.main()
