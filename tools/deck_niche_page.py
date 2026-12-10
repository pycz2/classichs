#!/usr/bin/env python3
"""The deck niches page (local, for the owner): ~/ClassicHS-local/pages/deck-niche/index.html. The decks standing in
the niches at the board's right edge, shown live by the game's own code (the web demo "Effects showcase",
showcase/showcase.gd in mode=deck, embedded big), and a slider with a number field for every value of their look
(data/deck_pile.json, 0.81: each deck a box in perspective, its full set of values): a tab per deck (mine, the
opponent's, "copy from my deck"), grouped, starting from the values fitted to the original (ORIGINAL; reset per group
or all goes back to them), the presets "Как в оригинале" and "Как сейчас в игре", any card back (or a picture file)
on each deck to tune by, the backs' way up shown on request, the original's picture laid over it to compare
(~/ClassicHS-local/0.80/deck-reference.png), "Выгрузить" copies (and downloads) the values as the file's JSON,
"Загрузить" takes one. How to apply the owner's values: docs/deck-pile.md.

Usage: python3 tools/deck_niche_page.py [--export] [--out <folder>]
--export (or no demo yet): exports the web demo first (as tools/effects_page.py) into <out>/demo/. The demo needs
http: `python3 tools/pages.py serve` (the page says so when it is not running; opened from a server, the page takes
the demo from the same one)."""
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

# Every value of one deck in data/deck_pile.json on the page: (key, label, kind, min, max, step); kind: num, pt [x, y],
# size [w, h], rect [x, y, w, h], v3 [x, y, z], color "#rrggbbaa", bool. Each deck (own, opp) has them all.
GROUPS = [
    ("Камера и перспектива", [
        ("focal", "Сила перспективы: расстояние до глаза, px (меньше — сильнее)", "num", 40, 2000, 1),
        ("eye", "Точка схода от центра рубашки: x (вправо — видна правая грань), y (вниз — видна нижняя, вверх — верхняя)",
         "pt", -500, 500, 1),
    ]),
    ("Поворот", [
        ("yaw", "Вокруг вертикали, ° (+: правый край дальше)", "num", -89, 89, 0.1),
        ("pitch", "Наклон, ° (+: верхний край дальше)", "num", -89, 89, 0.1),
        ("roll", "В своей плоскости по часовой, ° (90: лежит на боку)", "num", -180, 180, 0.5),
    ]),
    ("Положение", [
        ("pos", "Рамка колоды на столе: x, y", "pt", [900, 0], [1280, 720], 1),
        ("size", "Рамка колоды (область наведения)", "size", 20, 300, 1),
        ("at", "Центр рубашки в рамке: x, y", "pt", -100, 300, 0.25),
        ("depth", "Глубина центра рубашки за лицом рамки (меньше 0: выступает вперёд)", "num", -150, 200, 0.25),
    ]),
    ("Колода и толщина", [
        ("card", "Карта", "size", 20, 220, 1),
        ("card_radius", "Скругление углов карты, px (0 — острые)", "num", 0, 30, 0.25),
        ("thick_one", "Толщина при 1 карте, px", "num", 0, 30, 0.05),
        ("thick_per_card", "Прибавка за каждую карту, px", "num", 0, 3, 0.01),
        ("thick_max", "Самая толстая, px", "num", 0, 120, 0.5),
        ("strip", "Цвет под краями карт", "color", 0, 1, 0.01),
        ("edge_light", "Края карт: светлые", "color", 0, 1, 0.01),
        ("edge_dark", "Края карт: тёмные", "color", 0, 1, 0.01),
        ("edge_cards", "Карт на одну линию края", "num", 1, 10, 1),
        ("edge_w", "Ширина линии края (доля шага)", "num", 0, 2, 0.05),
    ]),
    ("Рубашка", [
        ("back_turn", "Поворот картинки рубашки, ° (её верх: 0 — к верху карты, 90 — к правому краю)", "num", 0, 270, 90),
        ("back_mirror", "Рубашка зеркально", "bool", 0, 1, 1),
        ("glint", "Где лежит блик (0 справа, 1 слева)", "num", 0, 1.5, 0.01),
        ("gloss", "Яркость блика", "num", 0, 0.6, 0.005),
        ("bottom_shade", "Затемнение рубашки книзу", "num", -0.3, 0.6, 0.005),
    ]),
    ("Ниша и отверстие", [
        ("opening", "Отверстие в рамке: x, y, ширина, высота (в рамке колоды)", "rect", -60, 300, 1),
        ("opening_radius", "Скругление углов отверстия", "num", 0, 60, 0.5),
        ("pop_out", "Часть колоды ближе рамки рисовать поверх рамки (иначе колода видна только в отверстии)", "bool", 0, 1, 1),
        ("niche_depth", "Глубина ниши, px", "num", 0, 300, 1),
        ("niche_fill", "Задняя стенка ниши", "color", 0, 1, 0.01),
        ("niche_wall", "Стенки ниши", "color", 0, 1, 0.01),
        ("niche_dark", "Насколько темнее стенки в глубине", "num", 0, 1, 0.01),
        ("niche_border", "Обводка отверстия", "color", 0, 1, 0.01),
        ("niche_border_w", "Толщина обводки", "num", 0, 6, 1),
        ("niche_lip", "Светлая нижняя кромка", "color", 0, 1, 0.01),
        ("niche_lip_w", "Толщина кромки", "num", 0, 6, 0.5),
    ]),
    ("Тень и свет", [
        ("light", "Направление на лампу: x, y, z (z меньше 0 — к зрителю)", "v3", -1, 1, 0.01),
        ("light_power", "Насколько грани светлее к лампе и темнее от неё", "num", 0, 2, 0.01),
        ("shadow_alpha", "Тень колоды на задней стенке: темнота слоя", "num", 0, 0.5, 0.005),
        ("shadow_layers", "Слоёв тени", "num", 0, 12, 1),
        ("shadow_step", "Каждый слой шире на, px (мягкий край)", "num", 0, 10, 0.1),
    ]),
    ("Подсказка", [
        ("hint_delay", "Задержка перед показом, с", "num", 0, 3, 0.05),
        ("hint_hold", "Сколько держится, с (0: пока мышь на колоде)", "num", 0, 10, 0.1),
    ]),
]
# The page's own values (it starts from them, "Сбросить" brings them back; the preset "Как в оригинале"), each deck's
# over the game's: fitted to the original's picture by tools/deck_fit.gd (the picture laid at x 1162, y 91, scale 0.9:
# its End Turn on the game's; ~/ClassicHS-local/0.80/deck-fit/best.json). A big deck, half of it behind the frame's
# left edge, one camera far to the right (and below the top deck): the cards' edges on its right, the top deck's on its
# bottom too. The edges' gold and the niche's dark are the picture's mean colours (the top deck's gold for both: the
# bottom deck's pink edges there belong to its pink back).
# The cards' corners: the top deck's fitted radius for both (the bottom deck's marks are too coarse to tell).
_COLOURS = {"strip": "#3c2715ff", "edge_light": "#ffd482ff", "edge_dark": "#c48029ff", "niche_fill": "#261410d9",
            "niche_wall": "#825040d9", "pop_out": False, "roll": 0, "card_radius": 3.84}
ORIGINAL = {
    "opp": dict(_COLOURS, pos=[1200, 120], size=[80, 165], at=[12.12, 73.12], depth=4, card=[91.81, 132.62], focal=369,
                eye=[360, 243.75], yaw=-9.62, pitch=-0.62, thick_one=3.6, thick_per_card=0.65, thick_max=22.5,
                opening=[11.75, 13.19, 60.81, 145], opening_radius=17),
    "own": dict(_COLOURS, pos=[1204, 388], size=[76, 152], at=[9.75, 77], depth=4, card=[88, 127.11], focal=350.25,
                eye=[384, 120], yaw=-0.5, pitch=0, thick_one=3.33, thick_per_card=0.6, thick_max=20.81,
                opening=[10, 6.38, 64.81, 142.19], opening_radius=15.12),
}
AREA = [1040, 120, 240, 480]  # the niches' part of the 1280x720 table the demo shows (x, y, w, h)
SERVE_DIR = "deck-niche"


def keys():
    return [k for _, fields in GROUPS for k, *_ in fields]


def tool_values(game):
    """The page's own values (where it starts, what "Сбросить" brings back): the game's with ORIGINAL over them."""
    return {s: dict(game.get(s, {}), **ORIGINAL[s]) for s in ("own", "opp")}


def data(values):
    return {"values": tool_values(values), "game": values,
            "groups": [{"title": t, "fields": [dict(zip(("key", "label", "kind", "min", "max", "step"), f))
                                              for f in fields]} for t, fields in GROUPS],
            "presets": {"Как в оригинале": ORIGINAL, "Как сейчас в игре": values},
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
                       description="Колоды в нишах у правого края стола, каждая коробкой в перспективе: живое демо "
                                   "игры, ползунки камеры, поворота, ниши и света для каждой колоды, заготовка «как в "
                                   "оригинале», сравнение с оригиналом, выгрузка JSON для data/deck_pile.json",
                       make="python3 tools/deck_niche_page.py [--export]", storage=[])
    print(f"{len(keys())} values a deck -> {out / 'index.html'}")


if __name__ == "__main__":
    main()
