"""python3 -m unittest tools/test_sounds_page.py: the cards' sounds page data (tools/sounds_page.py)."""
import json
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sounds_page  # noqa: E402


def zip_pack(path, files):
    with zipfile.ZipFile(path, "w") as z:
        for p, d in files.items():
            z.writestr(p, d if isinstance(d, (bytes, str)) else json.dumps(d))


class SoundsPageTest(unittest.TestCase):
    def test_versions_extensions_and_variants(self):
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            card = {"id": "A1", "type": "MINION", "class": "NEUTRAL", "set": "CORE", "fx": {"element": "fire"}}
            loc = {"cards": {"A1": {"name": "Огр"}}, "voice": {"A1": {"play": "Ага!"}}, "sets": {"CORE": "Основной"}}
            zip_pack(tmp / "base.cardpack", {
                "manifest.json": {"id": "g", "default_locale": "en", "default_version": "2",
                                  "sound_sets": [{"id": "generated", "default": True}],
                                  "versions": [{"id": "1", "era": "a"}, {"id": "2", "era": "b"}]},
                "cards.json": [dict(card, sounds={"play": "boom"})], "locales/ru.json": loc,
                "versions/1/cards.json": [card], "versions/1/locales/ru.json": loc,
                "versions/2/cards.json": [dict(card, sounds={"play": "boom"})], "versions/2/locales/ru.json": loc,
                "sounds/generated/summon.opus": b"s", "sounds/generated/death.ogg": b"d1", "sounds/generated/death.opus": b"d2",
            })
            zip_pack(tmp / "ext.cardpack", {
                "manifest.json": {"id": "g-local", "kind": "media", "extends": "g",
                                  "sound_sets": [{"id": "original", "local": True}]},
                "sounds/original/A1_play.opus": b"p", "voice/ru/A1_play.opus": b"v", "art/custom/A1.webp": b"i",
            })
            data, need = sounds_page.build(tmp / "base.cardpack", [tmp / "ext.cardpack"])
            self.assertEqual([s["id"] for s in data["sets"]], ["generated", "original"])
            self.assertEqual(data["sets"][1]["name"], "original (локальный)")
            self.assertEqual(data["default_version"], 1)
            self.assertEqual(data["vsm"], [0, 0])  # the same sounds in both versions: stored once
            sm = data["smaps"][0]
            self.assertEqual(sm["generated"]["death"], "media/base/sounds/generated/death.opus")  # opus before ogg
            self.assertEqual(sm["original"]["A1_play"], "media/g-local/sounds/original/A1_play.opus")
            self.assertEqual(data["vmaps"][0]["ru"]["A1_play"], "media/g-local/voice/ru/A1_play.opus")
            (a1,) = data["cards"]
            self.assertEqual([(v["vs"], v["snd"]) for v in a1["v"]], [([0], {}), ([1], {"play": "boom"})])
            v = a1["v"][0]
            self.assertEqual((v["n"]["ru"], v["el"], v["vo"], v["ln"]["ru"], v["art"]),
                             ("Огр", "fire", "A1", {"play": "Ага!"}, "media/g-local/art/custom/A1.webp"))
            self.assertEqual(data["names"]["sets"], {"CORE": "Основной"})
            self.assertIn("media/g-local/voice/ru/A1_play.opus", need)
            self.assertEqual(sounds_page.copy_media(tmp / "out", need), len(need))
            self.assertEqual(sounds_page.copy_media(tmp / "out", need), 0)  # a rebuild copies nothing new
            self.assertEqual((tmp / "out/media/g-local/voice/ru/A1_play.opus").read_bytes(), b"v")


if __name__ == "__main__":
    unittest.main()
