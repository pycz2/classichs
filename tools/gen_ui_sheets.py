#!/usr/bin/env python3
"""0.81: the match's mana crystals and the bot levels' marks as pictures in the icons' engraved-bronze style
(tools/icon_workshop.py: its Codex run, its style picture, its cutter), one Codex sheet each, cut in code into
ui/icons/<id>.webp (128 px; Icons.texture draws them at the screen's real pixels).

  gen      the sheets with Codex (<dir>/sheets/<sheet>.png), under tools/codex_guard.sh (stops at 90 % of the week)
  cut      each sheet into its items (<dir>/cut/<id>.png) — tools/icon_workshop_cut.gd
  install  <dir>/cut/<id>.png into ui/icons/<id>.webp

<dir>: ~/ClassicHS-local/0.81/backs-mana (UI_SHEETS_DIR). A sheet that exists is kept (delete it to paint it again).
Usage: python3 tools/gen_ui_sheets.py gen|cut|install [--only sheet…] [--no-guard]
"""
import argparse
import os
import subprocess
from pathlib import Path

import icon_workshop as w

w.OUT = Path(os.environ.get("UI_SHEETS_DIR", Path.home() / "ClassicHS-local" / "0.81" / "backs-mana"))
STYLE_PIC = Path.home() / "ClassicHS-local" / "pages" / "icon-workshop" / "sheets" / "style_engraved.png"

GEM = ("a small faceted crystal gem shaped like a regular HEXAGON with a pointed top and bottom (six equal sides, like the "
       "cost gem on a card), its facets meeting in a soft point in the middle, set in a thin bronze hexagonal rim")
ARROW = ("a classic computer mouse arrow pointer (its sharp tip at the upper left, pointing up and to the left, a straight "
         "left edge, a short tail at the lower right), raised like a cast bronze relief, with a polished light bronze "
         "rim around it, crisp and readable at 32 pixels")
# sheet -> (rows, columns, [(id, what the cell shows)])
SHEETS = {
    "mana": (2, 4, [
        ("mana_full", f"{GEM}; the gem a clear deep sapphire blue, gently lit, one soft highlight at its upper left"),
        ("mana_spent", "the SAME gem in the same rim, spent: the gem dark slate blue-grey, dull, no highlight"),
        ("mana_slot", "the SAME bronze rim, empty: a dark sunken socket where the gem would be"),
        ("mana_locked", "the SAME gem in the same rim, locked: the gem dark oxblood red, a small bronze padlock over "
                        "its middle"),
        ("mana_preview", "the SAME gem in the same rim, the gem a warm pale gold, softly bright (about to be spent)"),
        ("mana_temp", "the SAME gem in the same rim, the gem a pale icy aqua blue, lighter than sapphire"),
        ("mana_owed", "a small bronze padlock alone, its body in deep amber orange enamel"),
        ("mana_full2", "the SAME as row 1, column 1 (a second try): the sapphire blue gem in its bronze rim"),
    ]),
    # the game's mouse cursor (ui/game_cursor.gd STATES): the pointer's tip is its hotspot, the crosshair's middle
    "cursor": (2, 3, [
        ("cursor_normal", f"{ARROW}; its body dark near-black enamel"),
        ("cursor_click", "the SAME arrow pointer, its body a dark warm amber enamel instead (over something to click)"),
        ("cursor_drag", "the SAME arrow pointer with dark body, holding a small upright playing card seen from the back "
                        "(dark brown with a bronze edge) tucked under it at its lower right"),
        ("cursor_target", "a round aiming crosshair: a bronze ring with a thin dark outline, four short bronze ticks "
                          "outside it pointing to its centre, and a small round deep green enamel dot in the middle"),
        ("cursor_no_target", "a round 'not allowed' sign of the same size: a deep red enamel ring with a thin bronze "
                             "edge, struck through by one diagonal bar from its lower left to its upper right"),
        ("cursor_normal2", "the SAME as row 1, column 1 (a second try): the dark arrow pointer in its bronze rim"),
    ]),
    # a bot's level (easy … super hard): as many swords and lit gems as the level, in its colour (green to red)
    "levels": (2, 2, [
        (f"level_{lvl}", f"a round bronze medallion with a field of {col} enamel; on it {swords} small bronze "
                         f"sword{'s' if n > 1 else ''} pointing up{' fanned out evenly' if n > 1 else ''}; under the "
                         f"medallion a short bronze bar with exactly 4 round gem sockets in a row, the first {n} of them "
                         f"holding round {gem} gems, the other {4 - n} empty dark sockets" if n < 4 else
                         f"a round bronze medallion with a field of {col} enamel; on it {swords} small bronze swords "
                         f"pointing up, fanned out evenly; under the medallion a short bronze bar with exactly 4 round "
                         f"{gem} gems in a row, all 4 sockets filled")
        for n, (lvl, col, gem, swords) in enumerate([("easy", "deep green", "green", "one"),
                                                     ("medium", "deep amber yellow", "amber yellow", "two"),
                                                     ("hard", "deep orange", "orange", "three"),
                                                     ("superhard", "deep oxblood red", "red", "four")], 1)
    ]),
}


def prompt(name):
    rows, cols, items = SHEETS[name]
    cells = "\n".join(f"Row {k // cols + 1}, column {k % cols + 1}: {what}." for k, (_, what) in enumerate(items))
    return ("Use your built-in image generation tool (not code, not other tools) to create exactly one image, "
            "landscape 3:2.\n"
            f"A sheet of {len(items)} small interface items for a fantasy card game: a strict grid of {rows} rows and "
            f"{cols} columns, every item centred in its own equal cell at the same size and scale, filling most of its "
            "cell, with wide clear gaps of background between all cells.\n"
            "Image 1 shows the STYLE to use (copy its material, colour, bevel and light exactly). The cells:\n"
            f"{cells}\n"
            f"The style: {w.ENGRAVED}\n"
            "Colours in a deep, muted, antique tone, as old enamel or gems, restrained and not glowing. Each item reads "
            "clearly at 16 pixels: bold simple shapes, no fine detail. Absolutely no text, letters, numbers, labels, "
            "captions or watermarks. Original designs: do not copy any existing game's art. The background is one flat "
            "pure magenta (#FF00FF) everywhere, with no shadows, gradients or texture on it, so it can be keyed out; the "
            "items use no magenta, pink or purple at all.\n"
            f"After generating it, copy the generated PNG file to ./out/{name}.png. Do not create any other files.")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("step", choices=["gen", "cut", "install"])
    ap.add_argument("--only", nargs="*", choices=list(SHEETS))
    ap.add_argument("--no-guard", action="store_true")
    a = ap.parse_args()
    names = a.only or list(SHEETS)
    if a.step == "gen":
        guard = None if a.no_guard else subprocess.Popen([str(w.ROOT / "tools/codex_guard.sh"), "90", "gen_ui_sheets.py"])
        try:
            for n in names:
                print(*w.codex(n, prompt(n), [STYLE_PIC]), flush=True)
        finally:
            if guard:
                guard.terminate()
    elif a.step == "cut":
        for n in names:
            rows, cols, items = SHEETS[n]
            w.godot("icon_workshop_cut.gd", str(w.OUT / "sheets" / f"{n}.png"), str(w.OUT / "cut"), str(rows), str(cols),
                    ",".join(i for i, _ in items), "magenta")
    else:
        for n in names:
            for i, _ in SHEETS[n][2]:
                src, dst = w.OUT / "cut" / f"{i}.png", w.ROOT / "ui" / "icons" / f"{i}.webp"
                if not src.exists() or i.endswith("2"):  # (a second try: copied over its first by hand when better)
                    continue
                subprocess.run(["magick", str(src), "-filter", "Lanczos", "-resize", f"{w.ICON_PX}x{w.ICON_PX}", "-strip",
                                "-quality", "92", "-define", "webp:alpha-quality=100", str(dst)], check=True)
                imp = dst.with_suffix(".webp.import")
                if not imp.exists():  # (an Image: Icons resizes it to the screen's pixels)
                    imp.write_text('[remap]\n\nimporter="image"\ntype="Image"\n')
                print("installed", dst.name)


if __name__ == "__main__":
    main()
