#!/usr/bin/env python3
"""Paints the card backs with the local Codex CLI, one picture per prompt (as tools/pack_backgrounds.py), in one
minimalist, slightly tactile style (one embossed motif on a calm field: the owner found the first set far too
busy): the common ones into ui/backs/<id>.webp (the client's own, every game), one per expansion era into
packs/eras/ui/back_<era>.webp (a version of that era or a later one offers it: ui/card_backs.gd). 360x510 WebP
(the card's shape); ui/card_backs.gd frames them. The Codex originals stay in ~/ClassicHS-local/0.78/A/backs_raw/ (the busy first set:
backs_raw_v1/).

Usage: python3 tools/gen_card_backs.py [--only hearth naxx …] [--workers 3] [--no-guard]
Existing pictures are kept (delete one to paint it again). tools/codex_guard.sh stops the run at 90 % of the Codex
limit (95 % of the 5-hour one). CODEX overrides the Codex binary.
"""
import argparse
import concurrent.futures as cf
import os
import subprocess
from pathlib import Path

CODEX = os.environ.get("CODEX", "/Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex")
ROOT = Path(__file__).resolve().parent.parent
RAW = Path.home() / "ClassicHS-local" / "0.78" / "A" / "backs_raw"

STYLE = ("The back of a playing card of a fantasy card game, portrait 2:3, full bleed. Minimalist and tactile: one large, "
         "simple emblem in the centre, made of a few bold, clean shapes, gently raised in relief (a soft bevel, soft shadows, "
         "one light from the upper left), like embossed leather, enamel or cast metal. A calm, nearly plain background of one "
         "colour with at most a faint, even texture (leather grain, linen or brushed metal). A plain, narrow raised rim as the "
         "only border, inset about 7 % from every edge, with simple rounded corners and no ornament; outside the rim the same "
         "calm background. A limited palette of two or three colours. Plenty of empty space around the emblem. No small "
         "details: no filigree, no ornament, no patterns, no scenery, no landscape, no figures, no scattered decorations, no "
         "glow effects. It must read clearly as a tiny thumbnail. The design fills the whole picture to every edge: no white "
         "margins, no transparency, no card shown in a scene, only the flat artwork. Absolutely no text, letters, numbers, "
         "logos or watermarks. An original design: do not copy any existing game's card back or logo.")
COMMON = {
    # (0.81: the three first drawn in code, ui/card_backs.gd, painted with their idea and colours kept)
    "arcane": "a single five-pointed star inside a plain thin ring, pale lilac and silver on deep royal purple",
    "gold": "a round sun disc with a ring of short straight rays and a small diamond at its centre, bright polished "
            "gold on darker antique gold",
    "night": "a crescent moon with two or three tiny stars beside it, pale ivory on deep midnight blue",
    "hearth": "a single stylised flame, amber and warm orange on dark brown leather",
    "runes": "a single angular rune inside a plain ring, pale silver on deep indigo",
    "dragon": "a dragon's head in profile, gold on deep crimson",
    "grove": "a single oak leaf, silver on deep forest green",
    "forge": "a hammer resting on an anvil, bright polished steel with a warm orange edge light, on deep rust brown",
    "tide": "a single curling wave, teal and bronze on deep sea blue",
}
ERAS = {
    "naxx": "a skull, bone white with a faint green tint, on black-green",
    "gvg": "a single cog wheel, polished copper on teal",
    "brm": "a dark basalt mountain peak split by one glowing crack of lava, on deep ember red",
    "tgt": "a heraldic shield with two crossed lances behind it, gold on royal blue",
    "loe": "the head of a golden idol, gold on sandy beige with a turquoise accent",
    "og": "a single large eye with a slit pupil, purple and dark crimson",
    "kara": "a masquerade mask, gold on deep purple",
    "msg": "a heavy gold coin stamped with a lotus flower, gold on black",
    "ungoro": "a speckled dinosaur egg, cream and orange on jungle green",
    "icc": "a crown of ice, pale blue and silver on dark frost blue",
    "loot": "a lit candle stub on a small holder, wax and candlelight on dark brown",
    "gil": "a twisted bare tree, dark green on dusky purple",
    "boom": "a round glass flask of bubbling liquid, chrome and neon green on dark grey",
    "trl": "a carved troll tribal mask, teal and red on dark wood brown",
    "dal": "a slender violet mage tower with a pointed roof, violet and gold on deep plum",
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
    # (stretched a little to the card's 360x510, not cropped: the painted rim stays whole)
    subprocess.run(["magick", str(src), "-resize", "360x510!", "-strip",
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
