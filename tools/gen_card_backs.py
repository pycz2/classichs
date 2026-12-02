#!/usr/bin/env python3
"""Paints the card backs with the local Codex CLI, one picture per prompt (as tools/pack_backgrounds.py), in one
style: the common ones into ui/backs/<id>.webp (the client's own, every game), one per expansion era into
packs/eras/ui/back_<era>.webp (a version of that era or a later one offers it: ui/card_backs.gd). 360x510 WebP
(the card's shape); ui/card_backs.gd frames them. The Codex originals stay in ~/ClassicHS-local/0.78/A/backs_raw/.

Usage: python3 tools/gen_card_backs.py [--only hearth naxx …] [--workers 3] [--no-guard]
Existing pictures are kept (delete one to paint it again). tools/codex_guard.sh stops the run at 90 % of the Codex
limit. CODEX overrides the Codex binary.
"""
import argparse
import concurrent.futures as cf
import os
import subprocess
from pathlib import Path

CODEX = os.environ.get("CODEX", "/Applications/ChatGPT.app/Contents/Resources/codex")
ROOT = Path(__file__).resolve().parent.parent
RAW = Path.home() / "ClassicHS-local" / "0.78" / "A" / "backs_raw"

STYLE = ("The back of a playing card of a fantasy collectible card game, portrait 2:3, full bleed: one rich, symmetrical "
         "ornamental design with a single central emblem, in a painterly hand-painted fantasy style with warm light, chunky "
         "readable shapes and fine gold filigree, a decorative border band all around close to the edges. The design fills "
         "the whole picture to every edge, no white or empty margins, no transparency, no card shown in a scene: only the "
         "flat artwork itself. Absolutely no text, letters, numbers, logos or watermarks. An original design: do not copy "
         "any existing game's card back, logo or characters.")
COMMON = {
    "hearth": "a warm tavern hearth: a crackling fire in a stone fireplace between two crossed tankards, amber and brown",
    "runes": "arcane runes: a glowing rune circle with floating crystals on deep indigo, blue and silver",
    "dragon": "a golden dragon coiled around a ruby, on deep crimson",
    "grove": "a moonlit grove: a silver owl on an oak branch before a full moon, deep green and silver",
    "forge": "a dwarven forge: a hammer on an anvil throwing sparks, dark iron and glowing orange",
    "tide": "the sea: a compass rose among a kraken's tentacles and curling waves, teal and bronze",
}
ERAS = {
    "naxx": "a haunted necropolis floating in a stormy sky: a green-glowing skull over spider webs, black and sickly green",
    "gvg": "goblin and gnome tinkering: interlocking brass cogs around a big gear and a little mechanical chicken, copper and teal",
    "brm": "a volcanic mountain fortress: a black dragon's head over rivers of lava, black and molten orange",
    "tgt": "a grand jousting tournament: two crossed lances over a heraldic shield with pennants, royal blue and gold",
    "loe": "an explorers' expedition: an old treasure map, a golden idol and a compass, sand and turquoise",
    "og": "ancient tentacled horrors: one giant eye surrounded by writhing tentacles, purple and dark crimson",
    "kara": "a haunted magic tower's masquerade party: a masquerade mask and a raven under a moonlit spire, purple and gold",
    "msg": "a smugglers' boomtown at night: three crime-family emblems (a lotus, a dagger, a fist) around a gold coin, black and gold",
    "ungoro": "a primordial jungle crater: a glowing crystal in a dinosaur egg nest under a smoking volcano, green and orange",
    "icc": "a frozen citadel: an icy crown on a frost-covered throne, pale blue and silver",
    "loot": "a kobold treasure cave: a candle on a heap of gold coins and a dungeon chest, dark brown and candlelight",
    "gil": "a cursed witchwood: a twisted tree under a crescent moon with crows, purple and dark green",
    "boom": "a mad scientists' laboratory: bubbling flasks around a tesla coil throwing lightning, chrome and neon green",
    "trl": "a jungle troll arena: a carved animal-spirit mask between two crossed spears, teal and red",
    "dal": "a floating violet city of mages: purple spires behind a sinister villains' crest, violet and gold",
}


def target(name):
    return ROOT / (f"ui/backs/{name}.webp" if name in COMMON else f"packs/eras/ui/back_{name}.webp")


def paint(name):
    work = ROOT / "build" / "card_backs" / name
    (work / "out").mkdir(parents=True, exist_ok=True)
    prompt = ("Use your built-in image generation tool (not code, not other tools) to create exactly one image, portrait "
              f"2:3.\n{STYLE}\nThe theme: {(COMMON | ERAS)[name]}.\n"
              f"After generating it, copy the generated PNG file to ./out/{name}.png. Do not create any other files.")
    r = subprocess.run([CODEX, "exec", "--skip-git-repo-check", "--ephemeral", "-s", "workspace-write", "-C", str(work), prompt],
                       stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=1800)
    src = work / "out" / f"{name}.png"
    if not src.exists():
        return name, (r.stdout + r.stderr)[-300:]
    RAW.mkdir(parents=True, exist_ok=True)
    subprocess.run(["cp", str(src), str(RAW / f"{name}.png")])
    dst = target(name)
    dst.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["magick", str(src), "-resize", "360x510^", "-gravity", "center", "-extent", "360x510", "-strip",
                    "-quality", "82", str(dst)], capture_output=True)
    return name, "ok" if dst.exists() else "convert failed"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", nargs="*", choices=list(COMMON | ERAS))
    ap.add_argument("--workers", type=int, default=3)
    ap.add_argument("--no-guard", action="store_true")
    a = ap.parse_args()
    names = [n for n in (a.only or list(COMMON | ERAS)) if not target(n).exists()]
    print(f"{len(names)} backs to paint", flush=True)
    guard = None if a.no_guard else subprocess.Popen([str(ROOT / "tools/codex_guard.sh"), "90", "gen_card_backs.py"])
    try:
        with cf.ThreadPoolExecutor(a.workers) as ex:
            for name, res in ex.map(paint, names):
                print(name, res, flush=True)
    finally:
        if guard:
            guard.terminate()


if __name__ == "__main__":
    main()
