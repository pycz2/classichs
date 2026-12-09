"""python3 -m unittest tools/test_pages.py: the service pages' registry and hub (tools/pages.py)."""
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pages  # noqa: E402


class PagesTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.env = mock.patch.dict(os.environ, {"CLASSICHS_PAGES": self.tmp.name})
        self.env.start()
        self.root = Path(self.tmp.name)

    def tearDown(self):
        self.env.stop()
        self.tmp.cleanup()

    def test_register_adds_then_updates_and_rebuilds_the_hub(self):
        (self.root / "sounds").mkdir()
        (self.root / "sounds" / "index.html").write_text("<html></html>")
        pages.register("sounds", path="sounds/index.html", title="Звуки", description="Каждый звук", group="review",
                       make="python3 tools/sounds_page.py")
        pages.register("sounds", description="Каждый звук карты")  # an update keeps the other fields
        pages.register("brawls", title="Потасовки", group="review", storage=["old:"])
        reg = json.loads((self.root / "pages.json").read_text())
        self.assertEqual(reg["format"], "classichs-pages/1")
        self.assertEqual([p["id"] for p in reg["pages"]], ["sounds", "brawls"])
        s = reg["pages"][0]
        self.assertEqual((s["title"], s["description"], s["make"]), ("Звуки", "Каждый звук карты", "python3 tools/sounds_page.py"))
        self.assertTrue(s["built"])
        self.assertEqual(reg["pages"][1]["path"], "brawls/index.html")
        hub = (self.root / "index.html").read_text()
        data = json.loads(hub.split("const PAGES = ", 1)[1].split(";\n", 1)[0])
        self.assertEqual({p["id"]: p["exists"] for p in data}, {"sounds": True, "brawls": False})
        self.assertIn("Экспорт всех замечаний", hub)
        readme = (self.root / "README.md").read_text()
        self.assertIn("**Звуки** (`sounds/index.html`). Каждый звук карты. Пересобрать: `python3 tools/sounds_page.py`.", readme)

    def test_remarks_kit_names_the_page_key(self):
        kit = pages.remarks_kit("effects")
        self.assertIn('const RM_PAGE = "effects"', kit)
        self.assertIn("'classichs-remarks:' + RM_PAGE", kit)


if __name__ == "__main__":
    unittest.main()
