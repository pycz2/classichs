"""python3 -m unittest tools/test_brawls_page.py: the Tavern Brawls page data (tools/brawls_page.py)."""
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import brawls_page  # noqa: E402


class BrawlsPageTest(unittest.TestCase):
    def test_brawls_cards_and_files(self):
        with tempfile.TemporaryDirectory() as tmp:
            d = Path(tmp)
            (d / "cards" / "art").mkdir(parents=True)
            (d / "posters").mkdir()
            (d / "posters" / "a.jpg").write_bytes(b"p")
            (d / "cards" / "art" / "TB_1.jpg").write_bytes(b"i")
            (d / "brawls.json").write_text(json.dumps({
                "last_patch": {"build": 31761}, "sources": {"w": {"title": "Wiki", "url": "https://x"}},
                "brawls": [{"id": "a", "name": {"en": "A"}, "runs": [], "cards": ["TB_1"], "heroes": [], "poster": "posters/a.jpg",
                            "premade_decks": [{"name": "D", "cards": ["CS2_029"]}], "documented": "full", "private": 1}],
                "fireside_brawls": [{"id": "f", "name": {"en": "F"}, "runs": [], "cards": [], "heroes": [], "poster": None}]}))
            (d / "cards" / "cards.json").write_text(json.dumps({"TB_1": {"name": {"ruRU": "Бум", "enUS": "Boom"}, "text": None, "type": "SPELL",
                                                                      "art": "cards/art/TB_1.jpg", "sounds": ["sounds/none.wav"]}}))
            data = brawls_page.build(d)
            a, f = data["brawls"]
            self.assertEqual((a["kind"], f["kind"]), ("weekly", "fireside"))
            self.assertTrue(a["poster"].startswith("file://") and a["poster"].endswith("/posters/a.jpg"))
            self.assertEqual(f["poster"], "")
            self.assertNotIn("private", a)
            self.assertEqual(list(data["cards"]), ["TB_1"])  # (CS2_029 is no brawl card: its id shows)
            tb = data["cards"]["TB_1"]
            self.assertEqual((tb["n"]["ru"], tb["snd"]), ("Бум", []))  # a missing file is left out
            self.assertTrue(tb["art"].endswith("/cards/art/TB_1.jpg"))


if __name__ == "__main__":
    unittest.main()
