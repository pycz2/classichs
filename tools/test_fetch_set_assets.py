"""Tests of tools/fetch_set_assets.py: python3 -m unittest tools/test_fetch_set_assets.py (from the repo root)."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fetch_set_assets as fsa  # noqa: E402


class MissingArt(unittest.TestCase):
    def test_a_card_without_a_picture_goes_to_the_era_of_its_first_version(self):
        versions = [("6024", "naxx", [{"id": "FP1_007", "type": "MINION"}, {"id": "FP1_007t", "type": "MINION"},
                                       {"id": "FP1_007e", "type": "ENCHANTMENT"}]),
                    ("7234", "gvg", [{"id": "FP1_007t", "type": "MINION"}, {"id": "GVG_110t", "type": "MINION"}])]
        self.assertEqual(fsa.missing_art(versions, {"FP1_007"}), {"FP1_007t": "naxx", "GVG_110t": "gvg"},
                         "a token without art, by the era it first appears in; no enchantments")


if __name__ == "__main__":
    unittest.main()
