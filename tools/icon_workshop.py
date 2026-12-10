#!/usr/bin/env python3
"""The icon workshop (0.79 item 19): pictures for ~/ClassicHS-local/pages/icon-workshop/ (its make.py builds the page).

  ref       the game's current icons (current/<id>.png, from ui/icons.gd and ui/tournament_icons.gd) and the
            reference sheet of 5 of them (ref_sheet.png) — tools/icon_workshop_ref.gd
  styles    5 style sheets with Codex: the same 5 icons in a new style each (sheets/style_<name>.png)
  variants  ~7 ideas per icon with Codex, 3 icons per sheet (sheets/var_<NN>.png: a row per icon, 7 columns)
  cut       cuts every sheet into its icons (styles/<name>/<i>.png, variants/<id>/<i>.png) — tools/icon_workshop_cut.gd

Usage: python3 tools/icon_workshop.py ref|styles|variants|cut [--only names…] [--workers 2] [--no-guard]
A sheet that exists is kept (delete it to make it again). Every Codex run waits under tools/codex_guard.sh (stops at
90 % of the weekly limit). Self-check: python3 tools/test_icon_workshop.py
"""
import argparse
import concurrent.futures as cf
import json
import os
import subprocess
import threading
from pathlib import Path

CODEX = os.environ.get("CODEX", "/Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex")
ROOT = Path(__file__).resolve().parent.parent
OUT = Path(os.environ.get("WORKSHOP_DIR", Path.home() / "ClassicHS-local" / "pages" / "icon-workshop"))
GODOT = os.environ.get("GODOT", "godot")
COLS = 7
PER_SHEET = 3

# (id, where the game draws it: "icons" / "tournament", group, what it means). Every interface icon.
ICONS = [
    ("play", "icons", "Navigation", "play / start a game"),
    ("back", "icons", "Navigation", "go back to the previous screen"),
    ("close", "icons", "Navigation", "close a window"),
    ("next", "icons", "Navigation", "next page"),
    ("prev", "icons", "Navigation", "previous page"),
    ("leave", "icons", "Navigation", "leave a game or a lobby"),
    ("logout", "icons", "Navigation", "log out of a server"),
    ("more", "icons", "Navigation", "more actions (a menu)"),
    ("check", "icons", "Navigation", "accept / confirm"),
    ("cross", "icons", "Navigation", "decline / cancel"),
    ("single_player", "icons", "Menu", "single player (play against the computer)"),
    ("multiplayer", "icons", "Menu", "multiplayer (play online)"),
    ("training", "icons", "Menu", "training / practice against a bot"),
    ("tutorial", "icons", "Menu", "tutorial / learn to play"),
    ("code_play", "icons", "Menu", "play with a friend by a secret code"),
    ("tournament", "icons", "Menu", "tournaments"),
    ("replays", "icons", "Menu", "saved replays of games"),
    ("settings", "icons", "Menu", "settings"),
    ("collection", "icons", "Menu", "card collection"),
    ("new_deck", "icons", "Menu", "make a new deck of cards"),
    ("import", "icons", "Menu", "import (bring something in)"),
    ("export", "icons", "Menu", "export (send something out)"),
    ("cards", "icons", "Menu", "the deck tracker (the cards left in a deck)"),
    ("dice", "icons", "Menu", "random (pick a random name)"),
    ("ranked", "icons", "Modes", "ranked games"),
    ("casual", "icons", "Modes", "casual games (relaxed, in a tavern)"),
    ("arena", "icons", "Modes", "the arena (draft a deck and fight)"),
    ("standard", "icons", "Modes", "the Standard format (only recent card sets)"),
    ("wild", "icons", "Modes", "the Wild format (every card set ever)"),
    ("ladder", "icons", "Ranks", "the ranked ladder"),
    ("scoreboard", "icons", "Ranks", "the scoreboard / leaderboard"),
    ("my_place", "icons", "Ranks", "jump to my place in a list"),
    ("star_full", "icons", "Ranks", "a won rank star"),
    ("star_empty", "icons", "Ranks", "an empty rank star (not won yet)"),
    ("compare", "icons", "Versions", "compare two game versions"),
    ("diff", "icons", "Versions", "show the differences (changes)"),
    ("history", "icons", "Versions", "history (going back in time)"),
    ("server_open", "icons", "Servers", "open a game server"),
    ("server_add", "icons", "Servers", "add a game server"),
    ("server_remove", "icons", "Servers", "remove a game server"),
    ("friends", "icons", "Social", "friends"),
    ("friend_add", "icons", "Social", "add a friend"),
    ("tag_save", "icons", "Social", "save a player's name tag"),
    ("message", "icons", "Social", "a private message"),
    ("chat", "icons", "Social", "chat"),
    ("report", "icons", "Social", "report a problem"),
    ("swords", "icons", "Social", "challenge a friend to a duel"),
    ("eye", "icons", "Social", "watch a game as a spectator"),
    ("filter", "icons", "Collection", "filter a list"),
    ("type_minion", "icons", "Collection", "card type: minion (a creature)"),
    ("type_spell", "icons", "Collection", "card type: spell (magic)"),
    ("type_weapon", "icons", "Collection", "card type: weapon"),
    ("type_hero", "icons", "Collection", "card type: hero"),
    ("rarity_free", "icons", "Collection", "card rarity: free / basic (no gem)"),
    ("rarity_common", "icons", "Collection", "card rarity: common (a white gem)"),
    ("rarity_rare", "icons", "Collection", "card rarity: rare (a blue gem)"),
    ("rarity_epic", "icons", "Collection", "card rarity: epic (a purple gem)"),
    ("rarity_legendary", "icons", "Collection", "card rarity: legendary (an orange gem)"),
    ("pause", "icons", "Replays", "pause"),
    ("step_back", "icons", "Replays", "one action back"),
    ("step_fwd", "icons", "Replays", "one action forward"),
    ("turn_back", "icons", "Replays", "one turn back"),
    ("turn_fwd", "icons", "Replays", "one turn forward"),
    ("to_start", "icons", "Replays", "to the start"),
    ("to_end", "icons", "Replays", "to the end"),
    ("DRUID", "icons", "Classes", "the Druid class crest (nature, shapeshifting, claws, leaves)"),
    ("HUNTER", "icons", "Classes", "the Hunter class crest (bow, beasts, the wild)"),
    ("MAGE", "icons", "Classes", "the Mage class crest (arcane magic, fire and frost)"),
    ("PALADIN", "icons", "Classes", "the Paladin class crest (holy light, hammer, justice)"),
    ("PRIEST", "icons", "Classes", "the Priest class crest (holy light and shadow, healing)"),
    ("ROGUE", "icons", "Classes", "the Rogue class crest (daggers, stealth, poison)"),
    ("SHAMAN", "icons", "Classes", "the Shaman class crest (the elements, totems, lightning)"),
    ("WARLOCK", "icons", "Classes", "the Warlock class crest (demons, fel fire, curses)"),
    ("WARRIOR", "icons", "Classes", "the Warrior class crest (axes, shields, battle)"),
    ("NEUTRAL", "icons", "Classes", "neutral cards (no class)"),
    ("overview", "tournament", "Tournament", "a tournament's overview"),
    ("bracket", "tournament", "Tournament", "an elimination bracket"),
    ("double_elimination", "tournament", "Tournament", "double elimination (a winners' and a losers' bracket)"),
    ("swiss", "tournament", "Tournament", "the Swiss system (players with equal scores meet)"),
    ("round_robin", "tournament", "Tournament", "round robin (everyone plays everyone)"),
    ("teams", "tournament", "Tournament", "team against team (Scheveningen system)"),
    ("conquest", "tournament", "Tournament", "conquest (win once with each of your decks)"),
    ("lhs", "tournament", "Tournament", "last hero standing (a deck that loses is out)"),
    ("bo3", "tournament", "Tournament", "a series: best of several games"),
    ("bans", "tournament", "Tournament", "ban one of the opponent's decks"),
    ("bans2", "tournament", "Tournament", "ban two of the opponent's decks"),
    ("decks", "tournament", "Tournament", "the decks a player brings"),
    ("decklists_open", "tournament", "Tournament", "deck lists are open (everyone can see them)"),
    ("decklists_hidden", "tournament", "Tournament", "deck lists are hidden"),
    ("spectators", "tournament", "Tournament", "spectators allowed"),
    ("no_spectators", "tournament", "Tournament", "no spectators"),
    ("players", "tournament", "Tournament", "the players"),
    ("join", "tournament", "Tournament", "join a tournament"),
    ("remove", "tournament", "Tournament", "remove a player"),
    ("add_bots", "tournament", "Tournament", "add computer players (bots)"),
    ("edit", "tournament", "Tournament", "edit the tournament"),
    ("reschedule", "tournament", "Tournament", "move to another time"),
    ("draft", "tournament", "Tournament", "draft cards (pick one of three)"),
]
REF = ["play", "tournament", "collection", "settings", "arena"]  # the 5 icons of the style sheets

# 5 styles that all keep the owner's rule: subtle, elegant, few details, gentle volume, readable small.
STYLES = {
    "enamel": "Gold cloisonné enamel: each icon is a small gold-rimmed badge-less symbol with flat enamel fills in deep "
              "warm colours (wine red, navy, ivory) inside thin raised gold walls, a soft even sheen, a faint drop shadow.",
    "engraved": "Engraved metal: each symbol is cut into or raised from brushed antique bronze, monochrome bronze with "
                "darker recessed lines and a gentle bevel lit from the upper left, like a coin or a medal relief.",
    "line": "Elegant line icons: one even, medium-thin stroke in warm gold with rounded ends, no fills except a tiny "
            "accent, a very soft inner glow, plenty of air; refined like a luxury hotel's signage.",
    "soft3d": "Soft 3D: chunky but simple rounded forms modelled like smooth glazed ceramic in ivory and warm gold, one "
              "soft light from the upper left, a gentle contact shadow, no outlines, few parts.",
    "painted": "Painted parchment emblems: flat silhouettes in dark sepia ink with a touch of gold leaf and a subtle "
               "hand-painted texture, like marks in an old atlas, crisp at small sizes, minimal shading.",
}

COMMON = ("Every icon is simple and elegant with few details, readable at 24 pixels, gently raised (soft volume, one "
          "light from the upper left). Absolutely no text, letters, numbers, labels, captions or watermarks. Original "
          "designs: do not copy any existing game's icons. The icons themselves use no green at all. The background is "
          "one flat, pure chroma-key green (#00FF00) everywhere, with no shadows, gradients or texture on it, so it can "
          "be keyed out.")


def var_sheets():
    """[[ids of one sheet] …]: the icons in order, PER_SHEET per sheet."""
    ids = [i[0] for i in ICONS]
    return [ids[i:i + PER_SHEET] for i in range(0, len(ids), PER_SHEET)]


def style_prompt(name):
    return ("Use your built-in image generation tool (not code, not other tools) to create exactly one image, "
            "landscape 3:1 (or the widest you can).\n"
            "The attached picture shows five icons of a fantasy card game's interface, in this order from left to right: "
            "play (start a game), tournaments, card collection, settings, the arena. Redraw the SAME five ideas (keep each "
            "one's meaning and roughly its shape) in a new style, as one row of five icons, each centred in its own "
            "equal square cell, all at the same size and scale, with wide clear gaps of background between them.\n"
            f"The style: {STYLES[name]}\n{COMMON}\n"
            f"After generating it, copy the generated PNG file to ./out/style_{name}.png. Do not create any other files.")


def var_prompt(n, ids):
    meaning = dict((i[0], i[3]) for i in ICONS)
    rows = "\n".join(f"Row {r + 1}: {COLS} different icons for \"{meaning[i]}\"." for r, i in enumerate(ids))
    return ("Use your built-in image generation tool (not code, not other tools) to create exactly one image, "
            "landscape 3:2.\n"
            f"A design sheet of interface icons for a fantasy card game: a strict grid of {len(ids)} rows and {COLS} "
            f"columns ({len(ids) * COLS} icons), every icon centred in its own equal cell at the same size, with wide clear "
            "gaps of background between all cells. Each row is one icon's meaning drawn as "
            f"{COLS} DIFFERENT ideas: different metaphors or symbols, different shapes, line weights and proportions "
            "(e.g. for 'tournaments': a cup, a medal, a podium, crossed swords, a bracket, a laurel, a banner). The "
            "rows:\n" + rows + "\n"
            "A neutral style for every icon, the same for all: warm ivory and gold shapes with a thin dark brown "
            "outline, gentle volume, so only the ideas differ.\n" + COMMON + "\n"
            f"After generating it, copy the generated PNG file to ./out/var_{n:02d}.png. Do not create any other files.")


def limits():
    """(weekly used %, 5-hour used %) or None: tools/codex_guard.sh's way (the app-server's rate limits)."""
    msgs = [{"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"clientInfo": {"name": "ratecheck", "version": "0.1"}}},
            {"jsonrpc": "2.0", "method": "initialized"}, {"jsonrpc": "2.0", "id": 2, "method": "account/rateLimits/read"}]
    p = subprocess.Popen([CODEX, "app-server"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    p.stdin.write("".join(json.dumps(m) + "\n" for m in msgs))
    p.stdin.flush()
    threading.Timer(60, p.kill).start()  # (no answer: the loop ends with None)
    for line in p.stdout:
        m = json.loads(line)
        if m.get("id") == 2:
            p.kill()
            w = {x.get("windowDurationMins"): x["usedPercent"] for x in m.get("result", {}).get("rateLimits", {}).values()
                 if isinstance(x, dict) and "usedPercent" in x}
            return (int(w[10080]), int(w.get(300, 0))) if 10080 in w else None
    return None


def codex(name, prompt, image=None):
    """Runs one Codex generation into sheets/<name>.png (unless it is there, or the limits are near)."""
    dst = OUT / "sheets" / f"{name}.png"
    if dst.exists():
        return name, "kept"
    lim = limits()
    if not lim or lim[0] >= 90 or lim[1] >= 90:
        return name, f"skipped: Codex limits {lim}"
    work = ROOT / "build" / "icon_workshop" / name
    (work / "out").mkdir(parents=True, exist_ok=True)
    cmd = [CODEX, "exec", "--skip-git-repo-check", "--ephemeral", "-s", "workspace-write", "-C", str(work)]
    if image:
        subprocess.run(["cp", str(image), str(work / "ref.png")])
        cmd += ["-i", str(work / "ref.png")]
    r = subprocess.run(cmd + ["--", prompt], stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=1800)
    src = work / "out" / f"{name}.png"
    if not src.exists():
        return name, "failed: " + (r.stdout + r.stderr)[-300:]
    dst.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["cp", str(src), str(dst)])
    return name, f"ok (Codex {lim[0]} % weekly before)"


def godot(script, *args):
    subprocess.run([GODOT, "--headless", "--path", str(ROOT), "--script", f"res://tools/{script}", "--", *args], check=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("step", choices=["ref", "styles", "variants", "cut"])
    ap.add_argument("--only", nargs="*")
    ap.add_argument("--workers", type=int, default=2)
    ap.add_argument("--no-guard", action="store_true")
    a = ap.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "icons.json").write_text(json.dumps([{"id": i, "from": f, "group": g, "meaning": m} for i, f, g, m in ICONS],
                                               indent=1))
    (OUT / "styles.json").write_text(json.dumps({"icons": REF, "styles": STYLES}, indent=1))
    if a.step == "ref":
        godot("icon_workshop_ref.gd", str(OUT), ",".join(REF))
        return
    if a.step == "cut":
        for f in sorted((OUT / "sheets").glob("*.png")):
            if a.only and f.stem not in a.only:
                continue
            if f.stem.startswith("style_"):
                godot("icon_workshop_cut.gd", str(f), str(OUT / "styles" / f.stem[6:]), "1", str(len(REF)), ",".join(REF))
            else:
                ids = var_sheets()[int(f.stem[4:])]
                godot("icon_workshop_cut.gd", str(f), str(OUT / "variants"), str(len(ids)), str(COLS), ",".join(ids))
        return
    if a.step == "styles":
        jobs = [(f"style_{s}", style_prompt(s), OUT / "ref_sheet.png") for s in STYLES if not a.only or s in a.only]
    else:
        jobs = [(f"var_{n:02d}", var_prompt(n, ids), None) for n, ids in enumerate(var_sheets())
                if not a.only or f"var_{n:02d}" in a.only or set(ids) & set(a.only)]
    guard = None if a.no_guard else subprocess.Popen([str(ROOT / "tools/codex_guard.sh"), "90", "icon_workshop.py"])
    try:
        with cf.ThreadPoolExecutor(a.workers) as ex:
            for name, res in ex.map(lambda j: codex(*j), jobs):
                print(name, res, flush=True)
    finally:
        if guard:
            guard.terminate()


if __name__ == "__main__":
    main()
