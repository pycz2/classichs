#!/usr/bin/env python3
"""The deck niches page (local, for the owner): ~/ClassicHS-local/pages/deck-niche/index.html. The decks standing in
the niches at the board's right edge, shown live by the game's own code (the web demo "Effects showcase",
showcase/showcase.gd in mode=deck, embedded big), and a slider with a number field for every value of their look
(data/deck_pile.json): grouped, reset per group or all to the game's values, the original's picture laid over it to
compare (~/ClassicHS-local/0.80/deck-reference.png), "Выгрузить" copies (and downloads) the values as the file's JSON,
"Загрузить" takes one. How to apply the owner's values: docs/deck-pile.md.

Usage: python3 tools/deck_niche_page.py [--export] [--out <folder>]
--export (or no demo yet): exports the web demo first (as tools/effects_page.py) into <out>/demo/. The demo needs
http: `python3 tools/pages.py serve` (the page says so when it is not running)."""
import argparse
import json
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import effects_page  # noqa: E402  (the demo's export)
import pages  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
VALUES = ROOT / "data" / "deck_pile.json"
REFERENCE = Path.home() / "ClassicHS-local" / "0.80" / "deck-reference.png"
TEMPLATE = Path(__file__).resolve().parent / "deck_niche_page.html"

# Every value of data/deck_pile.json on the page: (key, label, kind, min, max, step); kind: num, pt [x, y],
# rect [x, y, w, h], color "#rrggbbaa", bool. "opp.pos" / "opp.mirror" are the opponent's deck's own.
GROUPS = [
    ("Место", [
        ("pos", "Моя колода: место на столе", "pt", [1000, 0], [1280, 720], 1),
        ("opp.pos", "Колода соперника: место на столе", "pt", [1000, 0], [1280, 720], 1),
        ("size", "Рамка колоды: область наведения и блика", "pt", 20, 200, 1),
        ("mirror", "Моя колода зеркально (торец слева)", "bool", 0, 1, 1),
        ("opp.mirror", "Колода соперника зеркально", "bool", 0, 1, 1),
    ]),
    ("Ниша", [
        ("niche", "Ниша: x, y, ширина, высота (от места)", "rect", -40, 200, 1),
        ("niche_radius", "Скругление углов", "num", 0, 30, 1),
        ("niche_fill", "Заливка (тёмная выемка)", "color", 0, 1, 0.01),
        ("niche_border", "Обводка", "color", 0, 1, 0.01),
        ("niche_border_w", "Толщина обводки", "num", 0, 6, 1),
        ("niche_shade", "Глубина тени под верхним краем", "num", 0, 60, 0.5),
        ("niche_shade_alpha", "Темнота этой тени", "num", 0, 1, 0.01),
        ("niche_lip", "Светлая нижняя кромка", "color", 0, 1, 0.01),
        ("niche_lip_w", "Толщина кромки", "num", 0, 6, 0.5),
    ]),
    ("Колода", [
        ("card", "Карта стоя: ширина, высота", "pt", 20, 200, 1),
        ("front", "Левый нижний угол рубашки (в рамке)", "pt", -40, 200, 1),
        ("back_w", "Видимая ширина рубашки", "num", 10, 200, 1),
        ("lean", "Перспектива: насколько короче правый край", "num", -20, 30, 0.5),
        ("turn_dim", "Затемнение справа (рубашка отвёрнута)", "num", 0, 1, 0.01),
    ]),
    ("Толщина", [
        ("thick_one", "Толщина при 1 карте, px", "num", 0, 30, 0.05),
        ("thick_per_card", "Прибавка за каждую карту, px", "num", 0, 3, 0.01),
        ("thick_max", "Самая толстая (30 карт), px", "num", 0, 80, 0.5),
        ("side_w", "Ширина торца: доля толщины", "num", 0, 2, 0.01),
        ("side_slope", "Наклон торца вглубь", "num", -1, 2, 0.01),
    ]),
    ("Торец", [
        ("strip", "Цвет полоски под краями карт", "color", 0, 1, 0.01),
        ("edge_light", "Края карт: светлые", "color", 0, 1, 0.01),
        ("edge_dark", "Края карт: тёмные", "color", 0, 1, 0.01),
        ("edge_cards", "Карт на одну линию края", "num", 1, 10, 1),
        ("edge_w", "Ширина линии края (доля шага)", "num", 0, 2, 0.05),
        ("edge_top", "Верхняя кромка торца (на свету)", "color", 0, 1, 0.01),
        ("edge_right", "Правый край рубашки", "color", 0, 1, 0.01),
        ("edge_foot", "Низ торца на полу ниши", "color", 0, 1, 0.01),
    ]),
    ("Тень колоды", [
        ("shadow_alpha", "Темнота одного слоя", "num", 0, 0.5, 0.005),
        ("shadow_layers", "Слоёв", "num", 0, 12, 1),
        ("shadow_start", "Первый слой: отступ, px", "num", 0, 20, 0.5),
        ("shadow_step", "Шаг между слоями, px", "num", 0, 10, 0.1),
        ("shadow_top_x", "Верх тени: сдвиг вправо (доля)", "num", -1, 2, 0.05),
        ("shadow_top_y", "Верх и правый край: сдвиг вниз (доля)", "num", -1, 2, 0.05),
        ("shadow_bottom_y", "Низ тени: сдвиг вниз (доля)", "num", -1, 2, 0.05),
    ]),
    ("Блик и свет", [
        ("glint", "Где лежит блик (0 справа, 1 слева)", "num", 0, 1.5, 0.01),
        ("gloss", "Яркость блика", "num", 0, 0.6, 0.005),
        ("bottom_shade", "Затемнение рубашки книзу", "num", -0.3, 0.6, 0.005),
    ]),
]
AREA = [1040, 120, 240, 480]  # the niches' part of the 1280x720 table the demo shows (x, y, w, h)
SERVE_DIR = "deck-niche"


def keys():
    return [k for _, fields in GROUPS for k, *_ in fields]


def data(values):
    return {"values": values, "groups": [{"title": t, "fields": [dict(zip(("key", "label", "kind", "min", "max", "step"), f))
                                                                for f in fields]} for t, fields in GROUPS],
            "area": AREA, "port": pages.SERVE_PORT, "demo": f"{SERVE_DIR}/demo/index.html"}


def page(values, reference):
    blob = json.dumps(dict(data(values), reference=reference), ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    return TEMPLATE.read_text(encoding="utf-8").replace("/*DATA*/null", blob)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default=str(pages.root() / SERVE_DIR))
    ap.add_argument("--export", action="store_true", help="export the web demo again")
    a = ap.parse_args(argv)
    out = Path(a.out).expanduser()
    out.mkdir(parents=True, exist_ok=True)
    if a.export or not (out / "demo" / "index.html").exists():
        effects_page.export_demo(out / "demo")
    ref = ""
    if REFERENCE.exists():
        shutil.copy(REFERENCE, out / "reference.png")
        ref = "reference.png"
    (out / "index.html").write_text(page(json.loads(VALUES.read_text(encoding="utf-8")), ref), encoding="utf-8")
    if out == pages.root() / SERVE_DIR:
        pages.register("deck-niche", path=f"{SERVE_DIR}/index.html", group="tools", title="Колоды в нишах",
                       description="Как стоят колоды в нишах у правого края стола: живое демо игры и ползунок на "
                                   "каждое значение, сравнение с оригиналом, выгрузка JSON для data/deck_pile.json",
                       make="python3 tools/deck_niche_page.py [--export]", storage=[])
    print(f"{len(keys())} values -> {out / 'index.html'}")


if __name__ == "__main__":
    main()
