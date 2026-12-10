#!/usr/bin/env python3
"""The board markup page (local, for the owner): ~/ClassicHS-local/pages/board-markup/index.html. The match's empty
board (Classic hs-eras, version 25252 The Witchwood: gil's ui/board) as the background, a screenshot of the match on
it with a slider (tools/board_markup_shots.gd: full hands, empty decks and board, every button), and drawing tools
(rectangle, polygon, Bézier curve, select / move / delete, undo, colours, labels, layers) in the board's 1280x720
pixels; PNG (on the board or alone) and JSON out, JSON in, autosave in the browser. Works from file://: the board is
in the page (a canvas export needs it so), the screenshots are files next to it. Other boards to pick instead:
board-<name>.jpg (or .png) next to the page.

Usage: python3 tools/board_markup_page.py [--capture] [--out <folder>]
--capture (or no pictures yet): takes the pictures first (a Godot window opens and closes, 1x and 2x); CHS_PACKS
names the folder with eras.cardpack and eras-media.cardpack (a worktree has none: the main checkout's packs/)."""
import argparse
import base64
import json
import os
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pages  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
TEMPLATE = Path(__file__).resolve().parent / "board_markup_page.html"
SERVE_DIR = "board-markup"
BOARD = {"board_id": "gil", "board_file": "ui/eras/gil/board.jpg", "version": "25252",
         "title": "Classic, версия 25252 (Ведьмин лес), стол gil"}
REFS = [("reference", "Матч: полные руки, пустые колоды"), ("reference-open", "Матч: меню, эмоции и трекер открыты")]


def capture(out):
    for scale in ("1", "2"):
        subprocess.run(["godot", "--path", str(ROOT), "--script", "res://tools/board_markup_shots.gd", "--",
                        str(out), scale], check=True, env=os.environ)


def data(out):
    """The page's data: the board as a data URL, the screenshots (and 2x ones) as files next to the page."""
    has = lambda name: (out / name).exists()  # noqa: E731
    d = dict(BOARD, board="data:image/png;base64," + base64.b64encode((out / "board.png").read_bytes()).decode())
    d["board2x"] = "board@2x.png" if has("board@2x.png") else ""
    d["refs"] = [{"id": rid, "title": title, "src": rid + ".png", "src2x": rid + "@2x.png" if has(rid + "@2x.png") else ""}
                 for rid, title in REFS if has(rid + ".png")]
    # other boards to try (board-<name>.jpg / .png next to the page, e.g. a new generated one), in the page too
    d["boards"] = [{"id": f.stem, "title": f.stem.removeprefix("board-"), "src2x": "",
                    "src": f"data:image/{'png' if f.suffix == '.png' else 'jpeg'};base64," + base64.b64encode(f.read_bytes()).decode()}
                   for f in sorted(out.glob("board-*")) if f.suffix in (".jpg", ".png") and "@" not in f.name]
    return d


def page(d):
    return TEMPLATE.read_text(encoding="utf-8").replace("/*DATA*/null", json.dumps(d, ensure_ascii=False).replace("</", "<\\/"))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default=str(pages.root() / SERVE_DIR))
    ap.add_argument("--capture", action="store_true", help="take the pictures again (a Godot window)")
    a = ap.parse_args(argv)
    out = Path(a.out).expanduser()
    out.mkdir(parents=True, exist_ok=True)
    if a.capture or not (out / "board.png").exists():
        capture(out)
    d = data(out)
    (out / "index.html").write_text(page(d), encoding="utf-8")
    if out == pages.root() / SERVE_DIR:
        pages.register("board-markup", path=f"{SERVE_DIR}/index.html", group="tools", title="Разметка стола",
                       description="Пустой стол матча (Classic 25252, стол gil) и скриншот матча поверх с ползунком "
                                   "прозрачности: прямоугольники, многоугольники и кривые мышью в пикселях стола "
                                   "1280×720, подписи, слои, выгрузка PNG и JSON",
                       make="python3 tools/board_markup_page.py [--capture]", storage=[])
    print(f"{len(d['refs'])} screenshots -> {out / 'index.html'}")


if __name__ == "__main__":
    main()
