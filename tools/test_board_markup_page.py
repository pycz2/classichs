"""python3 -m unittest tools/test_board_markup_page.py: the board markup page (tools/board_markup_page.py) puts the board
in the page as a data URL, names the screenshots next to it (2x ones when there), and registers itself on the hub."""
import base64
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))
import board_markup_page as P  # noqa: E402

PNG = base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=")


class BoardMarkupPageTest(unittest.TestCase):
    def test_builds_the_page_and_registers_it(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "board-markup"
            out.mkdir()
            for name in ("board.png", "reference.png", "reference@2x.png", "reference-open.png", "board-v1.jpg"):
                (out / name).write_bytes(PNG)
            with mock.patch.dict(os.environ, {"CLASSICHS_PAGES": tmp}), mock.patch.object(P, "capture") as cap:
                P.main(["--out", str(out)])
            cap.assert_not_called()  # (the pictures are there)
            page = (out / "index.html").read_text(encoding="utf-8")
            self.assertNotIn("/*DATA*/", page)
            d = json.loads(page.split("const DATA = ", 1)[1].split(";\n", 1)[0])
            self.assertEqual(d["board"], "data:image/png;base64," + base64.b64encode(PNG).decode())
            self.assertEqual((d["board_id"], d["version"], d["board2x"]), ("gil", "25252", ""))
            self.assertEqual([(r["src"], r["src2x"]) for r in d["refs"]],
                             [("reference.png", "reference@2x.png"), ("reference-open.png", "")])
            self.assertEqual([(b["id"], b["title"]) for b in d["boards"]], [("board-v1", "v1")])
            for text in ("Прямоугольник", "Многоугольник", "Кривая", "PNG на пустом столе", "PNG только разметка",
                         "Загрузить JSON", "localStorage"):
                self.assertIn(text, page)
            reg = json.loads((Path(tmp) / "pages.json").read_text(encoding="utf-8"))
            entry = next(p for p in reg["pages"] if p["id"] == "board-markup")
            self.assertEqual((entry["group"], entry["path"]), ("tools", "board-markup/index.html"))

    def test_takes_the_pictures_when_there_are_none(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "x"
            with mock.patch.object(P, "capture", side_effect=lambda o: (o / "board.png").write_bytes(PNG)) as cap:
                P.main(["--out", str(out)])
            cap.assert_called_once_with(out)
            self.assertIn('"refs": []', (out / "index.html").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
