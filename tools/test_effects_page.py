"""python3 -m unittest tools/test_effects_page.py: the effects page's links card <-> effects (tools/effects_page.py)."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import effects_page  # noqa: E402


class EffectsPageTest(unittest.TestCase):
    def test_links_by_keyword_fx_type_text_and_id(self):
        effects = [{"id": "shield", "links": {"keywords": ["DIVINE_SHIELD"]}}, {"id": "fire", "links": {"fx": {"element": ["fire"]}}},
                   {"id": "weapon", "links": {"types": ["WEAPON"]}}, {"id": "shuffle", "links": {"text": ["shuffle"]}},
                   {"id": "ice_block", "links": {"cards": ["X9"]}}, {"id": "none", "links": {}}]
        card = {"id": "X1", "type": "MINION", "keywords": ["DIVINE_SHIELD"], "fx": {"element": "fire"}}
        self.assertEqual(effects_page.links(card, "Battlecry: Shuffle a Bomb into your deck.", effects), ["shield", "fire", "shuffle"])
        self.assertEqual(effects_page.links({"id": "X9", "type": "WEAPON"}, "", effects), ["weapon", "ice_block"])

    def test_the_catalog_names_what_the_showcase_needs(self):
        ids = set()
        for e in effects_page.catalog():
            self.assertNotIn(e["id"], ids)
            ids.add(e["id"])
            self.assertTrue(e["title"] and e["group"] and e["about"], e["id"])
            self.assertTrue(e.get("node") or e.get("subject"), e["id"])
            for st in e.get("steps", []):
                self.assertIn(st["do"], ("play", "attack", "power", "end_turn"), e["id"])


if __name__ == "__main__":
    unittest.main()
