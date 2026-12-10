#!/usr/bin/env python3
"""The icon workshop (0.79 item 19): pictures for ~/ClassicHS-local/pages/icon-workshop/ (its make.py builds the page).

  ref       the game's current icons (current/<id>.png, from ui/icons.gd and ui/tournament_icons.gd) and the
            reference sheet of 5 of them (ref_sheet.png) — tools/icon_workshop_ref.gd
  styles    5 style sheets with Codex: the same 5 icons in a new style each (sheets/style_<name>.png)
  variants  ~7 ideas per icon with Codex, 3 icons per sheet (sheets/var_<NN>.png: a row per icon, 7 columns)
  cut       cuts every sheet into its icons (styles/<name>/<i>.png, variants/<id>/<i>.png) — tools/icon_workshop_cut.gd
  (0.80, the owner's choices redrawn in the "engraved" style:)
  final     12 sheets with Codex, 2 x 4 icons each (sheets/final_<NN>.png; its ideas: sheets/final_<NN>_ideas.png)
  final-cut cuts them into final/<id>.png
  install   final/<id>.png into the game: ui/icons/<id>.webp (128 px, the DERIVED ones made in code)
  review    the review page final.html: each new icon by its idea, at 24/32/48 px as the game draws it (px/)

Usage: python3 tools/icon_workshop.py ref|styles|variants|cut|final|final-cut|install|review [--only names…] [--workers 2] [--no-guard]
A sheet that exists is kept (delete it to make it again). Every Codex run waits under tools/codex_guard.sh (stops at
90 % of the weekly limit). Self-check: python3 tools/test_icon_workshop.py
"""
import argparse
import concurrent.futures as cf
import json
import os
import subprocess
import sys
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
    ("deck_count", "icons", "Match", "the cards left in a player's deck (the deck's hint)"),
    ("hand_count", "icons", "Match", "the cards in a player's hand (the deck's hint)"),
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


# --- 0.80 item I: the owner's choices (~/ClassicHS-local/0.80/icon-choices.md) redrawn in the chosen "engraved" style.
# Each sheet: 2 rows x 4 icons, its ideas from a reference strip (the chosen variant, or today's icon; "" none) and a
# line each; ONE accent colour per icon besides the bronze. The key colour of the background: magenta, so green and
# red accents stay; green for the sheet with the purple gem. Icons made from another one in code (DERIVED) are not drawn.
FINAL = {
    "play": ("variants/play/5", "two crossed swords", "both grips wrapped in red enamel"),
    "back": ("variants/back/3", "a thick curved U-turn arrow pointing back to the left", "a thin blue enamel stripe inlaid along the arrow"),
    "close": ("variants/close/1", "a bold X", "a thin red enamel stripe inlaid along both bars"),
    "prev": ("variants/prev/1", "a bold chevron pointing left", "a thin blue enamel stripe inlaid along it"),
    "leave": ("variants/leave/1", "an open door with a thick arrow going out of it to the right", "the arrow in red enamel"),
    "logout": ("variants/logout/7", "a key next to a keyhole plate, a small arrow pointing away", "the small arrow in red enamel"),
    "more": ("variants/more/1", "three round beads in a row", "the middle bead a blue gem"),
    "check": ("variants/check/3", "a round wax seal with a raised tick in it", "the wax in green"),
    "cross": ("variants/cross/2", "a round wax seal, exactly like a wax seal for 'accept', with a raised circle-and-slash "
              "'no' sign in it", "the wax in red"),
    "single_player": ("", "a schematic, very simple side view: on the left a plain human figure punching to the right, on "
                      "the right a simple boxy robot punching to the left; their two fists meet in the centre", "the robot's eye a small blue gem"),
    "multiplayer": ("", "a schematic, very simple side view: on the left a plain human figure punching to the right, on "
                    "the right another plain human figure punching to the left; their two fists meet in the centre", "the right figure's belt in green enamel"),
    "training": ("variants/training/3", "an archery target with an arrow in its centre", "the bullseye in red enamel"),
    "tutorial": ("variants/tutorial/3", "a graduate's square cap with a tassel", "the tassel in blue enamel"),
    "code_play": ("variants/code_play/2", "a closed envelope with a round seal with a keyhole", "the seal in red wax"),
    "tournament": ("variants/tournament/1", "a trophy cup with two handles on a stepped base", "a small blue gem on the cup's front"),
    "replays": ("variants/replays/3", "a film reel with a short strip of film", "the reel's hub in red enamel"),
    "settings": ("variants/settings/1", "a gear wheel with a round hole", "a blue enamel ring inside the hole"),
    "collection": ("variants/collection/2", "an open book whose pages show card frames", "a green ribbon bookmark"),
    "new_deck": ("variants/new_deck/1", "a stack of cards with a round plus badge at the lower right", "the plus badge in green enamel"),
    "import": ("variants/import/1", "a thick arrow pointing down into an open tray", "the arrow in blue enamel"),
    "export": ("variants/export/1", "a thick arrow pointing up out of an open tray", "the arrow in green enamel"),
    "cards": ("variants/cards/3", "an eye floating over a low stack of cards", "the eye's iris in blue enamel"),
    "dice": ("variants/dice/4", "a wheel of fortune: a round wheel with six segments and a pointer on top", "the pointer in red enamel"),
    "ranked": ("variants/ranked/6", "a laurel wreath", "a small red gem where the two branches meet at the bottom"),
    "casual": ("", "a stylised sun: a round disc with a ring of short, wide, slightly wavy rays, no face", "the disc's centre in red enamel"),
    "arena": ("variants/arena/1", "the front of a round amphitheatre with arches and three small flags on top", "the flags in red enamel"),
    "standard": ("variants/standard/7", "a lotus flower with three stamens", "the stamens' tips small blue gems"),
    "wild": ("variants/wild/1", "an infinity sign formed by two thick, gnarled vine stems braided around each other (bark "
             "grooves: clearly plant stems, not a smooth tube), with three small leaves", "the leaves in green enamel"),
    "ladder": ("variants/ladder/1", "a ladder leaning slightly to the right", ""),
    "scoreboard": ("variants/scoreboard/1", "a three-step winners' podium with a star on each step", "the star on the top step in blue enamel"),
    "my_place": ("variants/my_place/2", "a map pin with a person's bust inside its round head", "the pin head's inner disc in red enamel behind the bronze bust"),
    "star_full": ("current/star_full", "a bold five-pointed star, raised, each ray split along its ridge into a lit and a shaded facet", ""),
    "star_empty": ("current/star_empty", "an empty five-pointed star socket sunk into the metal: a dark recess with a thin raised lip", ""),
    "compare": ("variants/compare/2", "a balance scale holding a playing card in each pan", "the suit marks on the two cards in blue enamel"),
    "diff": ("variants/diff/1", "a magnifying glass; inside its lens a small balance scale holding a card in each pan", "the lens a pale blue glass"),
    "history": ("variants/history/1", "a round clock with a curved arrow around it going back (anticlockwise)", "the curved arrow in blue enamel"),
    "server_open": ("variants/server_open/2", "a server cabinet of two stacked units seen from the front; in front of it a "
                    "thick arrow in strong perspective: its wide tail at the bottom centre, close to the viewer, narrowing "
                    "as it flies away from the viewer, slightly upwards, into the centre of the server's front (like an "
                    "arrow going into the screen), not from the side and not lying flat", "the arrow in green enamel"),
    "server_add": ("variants/server_add/1", "a server cabinet of stacked units with a round plus badge at the lower right", "the plus badge in green enamel"),
    "server_remove": ("variants/server_remove/1", "a server cabinet of stacked units with a round badge with an X at the "
                      "lower right (an X, not a minus or a stop sign)", "the badge in red enamel"),
    "friends": ("variants/friends/1", "two busts, one in front of the other", "the front figure's collar in blue enamel"),
    "friend_add": ("variants/friend_add/1", "a bust with a plus at the lower right", "the plus in green enamel"),
    "tag_save": ("variants/tag_save/1", "a name tag on a string with a tick on it", "the tick in green enamel"),
    "message": ("variants/message/1", "a closed envelope with a round seal", "the seal in red wax"),
    "chat": ("variants/chat/1", "a round speech bubble with three small dots in it", "the three dots in blue enamel"),
    "report": ("variants/report/4", "a beetle (a bug) seen from above", "its wing cases in red enamel, like a ladybird"),
    "swords": ("variants/swords/6", "two fists bumping together from left and right", "a small red enamel spark between them"),
    "eye": ("variants/eye/5", "a pair of binoculars", "the lenses in blue glass"),
    "filter": ("variants/filter/1", "a funnel", "a small blue enamel drop under its spout"),
    "type_minion": ("variants/type_minion/2", "a paw print", "the big pad in green enamel"),
    "type_spell": ("variants/type_spell/4", "a swirling flame", "the flame's inner core in blue enamel"),
    "type_weapon": ("variants/type_weapon/1", "a sword, pointing up to the right", "a red gem in the cross-guard"),
    "type_hero": ("variants/type_hero/2", "a hooded hero's head and shoulders", "a red gem clasp on the cloak"),
    "rarity_free": ("variants/rarity_common/1", "a rarity gem: a diamond-shaped faceted gem in a thin bronze setting, the "
                    "SAME shape as the next four", "the gem plain grey"),
    "rarity_common": ("variants/rarity_common/1", "the same rarity gem in the same setting", "the gem white"),
    "rarity_rare": ("variants/rarity_common/1", "the same rarity gem in the same setting", "the gem blue"),
    "rarity_epic": ("variants/rarity_common/1", "the same rarity gem in the same setting", "the gem purple"),
    "rarity_legendary": ("variants/rarity_legendary/1", "the same rarity gem in the same setting", "the gem orange"),
    "pause": ("variants/pause/1", "two thick upright bars", "a thin blue enamel stripe inlaid along each bar"),
    "step_back": ("variants/step_back/2", "a triangle pointing left with an upright bar right of it", "a thin blue enamel stripe inlaid along the bar"),
    "turn_back": ("variants/turn_back/2", "an open book with a curved arrow over it going back to the left", "the arrow in blue enamel"),
    "to_start": ("variants/to_start/1", "an upright bar followed by TWO triangles pointing left (to the start)", "a thin blue enamel stripe inlaid along the bar"),
    "DRUID": ("variants/DRUID/2", "a paw print whose big pad holds an oak leaf", "the leaf in green enamel"),
    "HUNTER": ("variants/HUNTER/1", "a drawn bow with an arrow", "the arrow's fletching in green enamel"),
    "MAGE": ("variants/MAGE/3", "a magic wand with a star at its tip", "the star a blue gem"),
    "PALADIN": ("variants/PALADIN/1", "a war hammer", "a small blue gem in the hammer's head"),
    "PRIEST": ("variants/PRIEST/6", "an open book with rays of light rising from it", "a small blue gem at the centre of the rays"),
    "ROGUE": ("variants/ROGUE/1", "a curved dagger pointing down to the left", "a green drop of poison at the blade's tip"),
    "SHAMAN": ("variants/SHAMAN/2", "a winged totem head", "its eyes in blue enamel"),
    "WARLOCK": ("variants/WARLOCK/6", "a clawed hand holding an orb", "the orb green fel fire glass"),
    "WARRIOR": ("variants/WARRIOR/1", "a battle axe", "a red gem in the axe's head"),
    "NEUTRAL": ("variants/NEUTRAL/7", "a four-pointed compass star with a round centre", ""),
    "overview": ("variants/overview/4", "a round amphitheatre seen from above at an angle, three small flags", "the flags in blue enamel"),
    "bracket": ("variants/bracket/3", "a tournament bracket: four round tokens at the bottom joined by lines up to a crown", "a small red gem on the crown"),
    "double_elimination": ("variants/double_elimination/3", "two flights of steps joined by a line, leading to a figure on a pedestal", "the figure in blue enamel"),
    "swiss": ("current/swiss", "a square plaque with a raised cross (the Swiss flag)", "the field around the cross in red enamel"),
    "round_robin": ("variants/round_robin/2", "four round nodes in a diamond, all joined to each other and to a centre node", "the centre node in blue enamel"),
    "teams": ("current/teams", "three round tokens on the left joined by crossing lines to three round tokens on the right", "the left three tokens in blue enamel"),
    "conquest": ("variants/conquest/1", "three cards side by side, each with a medal with a ribbon", "the ribbons in red enamel"),
    "lhs": ("variants/lhs/6", "a knight's helmet with a plume over a cracked shield", "the plume in red enamel"),
    "bo1": ("current/bo1", "ONE round raised stud in the centre (a best-of-one series)", ""),
    "bo3": ("current/bo3", "THREE round raised studs in one row (a best-of-three series)", ""),
    "bo5": ("current/bo5", "FIVE round raised studs: three in a top row, two in a bottom row", ""),
    "bo7": ("current/bo7", "SEVEN round raised studs: four in a top row, three in a bottom row", ""),
    "bans": ("current/bans", "a 'no' sign: a thick ring with a diagonal slash", "the ring and slash in red enamel set in bronze"),
    "bans2": ("current/bans2", "two smaller 'no' signs (ring with a slash), one up left, one down right", "the rings and slashes in red enamel set in bronze"),
    "decks": ("variants/decks/7", "an open treasure chest full of cards", "a blue gem on the lock"),
    "decklists_open": ("current/decklists_open", "an open almond-shaped eye", "the iris in blue enamel"),
    "spectators": ("variants/spectators/2", "a pair of binoculars", "the lenses in green glass"),
    "players": ("variants/players/4", "a person's portrait in a square frame", "the portrait's background in blue enamel"),
    "join": ("current/join", "a round medallion with a raised plus", "the medallion's field in green enamel"),
    "remove": ("current/remove", "a round medallion with a raised X", "the medallion's field in red enamel"),
    "add_bots": ("variants/add_bots/1", "a simple robot head with a plus at the lower right", "the plus in green enamel"),
    "edit": ("variants/edit/7", "an unrolled scroll with a small bracket drawing and a quill pen", "the quill's feather in blue enamel"),
    "reschedule": ("variants/reschedule/2", "a round clock with a curved arrow around it going forward (clockwise)", "the curved arrow in green enamel"),
    "draft": ("variants/draft/2", "a hand picking the middle one of three cards, lifting it up", "a small blue gem on the lifted card"),
    "deck_count": ("", "a neat deck of cards: a squared stack seen a little from the side, its thick edge of many card "
                   "layers clearly visible", "a small blue enamel diamond on the top card's back"),
    "hand_count": ("", "an open hand from below holding a small fan of three cards", "a small red enamel gem on the middle card"),
    "slash": ("", "ONLY a thick diagonal bar from the lower left to the upper right, with rounded ends, nothing else (it is "
              "laid over other icons to cross them out)", "the bar in red enamel with a thin bronze rim"),
}
# Made in code from another picture (tools/icon_workshop.py install): a mirror, a picture crossed out by "slash", or
# the series' studs (bo1's stud n times, one size in all four, laid out as the old drawn ones).
DERIVED = {"next": ("prev", "mirror"), "step_fwd": ("step_back", "mirror"), "turn_fwd": ("turn_back", "mirror"),
           "to_end": ("to_start", "mirror"), "no_spectators": ("spectators", "slash"),
           "decklists_hidden": ("decklists_open", "slash"), "bo1": ("bo1", "studs"), "bo3": ("bo1", "studs"),
           "bo5": ("bo1", "studs"), "bo7": ("bo1", "studs")}
FINAL_SHEETS = [  # (ids, key colour)
    (["play", "back", "close", "prev", "leave", "logout", "more", "check"], "magenta"),
    (["cross", "single_player", "multiplayer", "training", "tutorial", "code_play", "tournament", "replays"], "magenta"),
    (["settings", "collection", "new_deck", "import", "export", "cards", "dice", "ranked"], "magenta"),
    (["casual", "arena", "standard", "wild", "scoreboard", "my_place", "star_full", "star_empty"], "magenta"),
    (["compare", "diff", "history", "server_open", "server_add", "server_remove", "friends", "friend_add"], "magenta"),
    (["tag_save", "message", "chat", "report", "swords", "eye", "filter", "type_minion"], "magenta"),
    (["type_spell", "type_weapon", "type_hero", "pause", "step_back", "turn_back", "to_start", "lhs"], "magenta"),
    (["DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK"], "magenta"),
    (["WARRIOR", "overview", "bracket", "double_elimination", "swiss", "round_robin", "teams", "conquest"], "magenta"),
    (["bo1", "bo3", "bo5", "bo7", "bans", "bans2", "decks", "decklists_open"], "magenta"),
    (["spectators", "players", "join", "remove", "add_bots", "edit", "reschedule", "draft"], "magenta"),
    (["rarity_free", "rarity_common", "rarity_rare", "rarity_epic", "rarity_legendary", "NEUTRAL", "ladder", "slash"], "green"),
    (["wild", "server_open", "wild", "server_open"], "magenta"),  # (redrawn: the vines, the arrow from the viewer; the
]                                                                  # last cell of a kind wins, later sheets win)
FINAL_SHEETS.append((["deck_count", "hand_count", "deck_count", "hand_count"], "magenta"))  # 0.81: the deck's hint (2 tries each)
FINAL_COLS = 4
ICON_PX = 128  # the game's pictures (ui/icons/<id>.webp)
KEYS = {"magenta": ("flat pure magenta (#FF00FF)", "magenta, pink or purple"), "green": ("flat pure chroma-key green (#00FF00)", "green")}
ENGRAVED = ("Engraved metal: each symbol is cut into or raised from brushed antique bronze (warm yellow-brown with a soft brown patina, as in image 1, not shiny yellow gold), with "
            "darker recessed lines and a gentle bevel lit from the upper left, like a coin or a medal relief. Simple and "
            "elegant: few details, bold thick shapes (no thin lines), a silhouette that reads at 24 pixels, gentle volume.")


def final_prompt(n, ids, key):
    rows = []
    for k, i in enumerate(ids):
        ref, idea, accent = FINAL[i]
        where = f"Row {k // FINAL_COLS + 1}, column {k % FINAL_COLS + 1}"
        rows.append(f"{where}: {idea}" + (" (its idea is in the same cell of image 2)" if ref else "") + ". "
                    + (f"Accent: {accent}." if accent else "No accent colour: bronze only."))
    bg, avoid = KEYS[key]
    return ("Use your built-in image generation tool (not code, not other tools) to create exactly one image, "
            "landscape 3:2.\n"
            f"A sheet of {len(ids)} interface icons for a fantasy card game: a strict grid of {len(ids) // FINAL_COLS} rows "
            f"and {FINAL_COLS} columns, every icon centred in its own equal cell at the same size and scale, filling most "
            "of its cell, with wide clear gaps of background between all cells.\n"
            "Image 1 shows the STYLE to use (copy its material, colour, bevel and light exactly). Image 2 shows rough ideas "
            "in a neutral style in the same grid (an empty cell: no idea given); redraw each idea in the style of image 1, "
            "simplified, keeping its meaning and roughly its shape. The cells:\n" + "\n".join(rows) + "\n"
            f"The style: {ENGRAVED}\n"
            "Besides the bronze, an icon may have only its ONE named accent colour, on that one small part (an enamel "
            "inlay, a gem, wax, glass), in a deep, muted, antique tone (oxblood red, deep sapphire blue, deep emerald green, as old enamel), restrained and not glowing; everything else is bronze. Absolutely no text, "
            "letters, numbers, labels, captions or watermarks. Original designs: do not copy any existing game's icons. "
            f"The background is one {bg} everywhere, with no shadows, gradients or texture on it, so it can be keyed "
            f"out; the icons use no {avoid} at all.\n"
            f"After generating it, copy the generated PNG file to ./out/final_{n:02d}.png. Do not create any other files.")


def final_refs(n, ids):
    """The reference strip of a sheet (sheets/final_<n>_ideas.png): the chosen ideas in the sheet's grid."""
    dst = OUT / "sheets" / f"final_{n:02d}_ideas.png"
    if dst.exists():
        return dst
    blank = ROOT / "build" / "icon_workshop" / "blank.png"
    blank.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["magick", "-size", "160x160", "xc:#2a2018", str(blank)], check=True)
    files = []
    for i in ids:
        ref = FINAL[i][0]
        f = OUT / f"{ref}.png" if ref else blank
        files.append(str(f if f.exists() else blank))  # (current/bo1 … are drawn by `ref` only for the kinds listed)
    subprocess.run(["magick", "montage", *files, "-tile", f"{FINAL_COLS}x", "-geometry", "160x160+40+40",
                    "-background", "#2a2018", str(dst)], check=True)
    return dst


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
    for k, im in enumerate([image] if isinstance(image, (str, Path)) else image or []):
        subprocess.run(["cp", str(im), str(work / f"ref{k + 1}.png")])
        cmd += ["-i", str(work / f"ref{k + 1}.png")]
    r = subprocess.run(cmd + ["--", prompt], stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=1800)
    src = work / "out" / f"{name}.png"
    if not src.exists():
        return name, "failed: " + (r.stdout + r.stderr)[-300:]
    dst.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["cp", str(src), str(dst)])
    return name, f"ok (Codex {lim[0]} % weekly before)"


def studs(n):
    """The centres of n series studs in the unit square: one row up to 3, else two (the top one longer)."""
    rows = [n] if n <= 3 else [(n + 1) // 2, n // 2]
    return [(0.5 + (i - (k - 1) / 2) * 0.25, 0.5 + (r - (len(rows) - 1) / 2) * 0.27)
            for r, k in enumerate(rows) for i in range(k)]


def install(only=None):
    """The cut final icons (final/<id>.png) into the game: ui/icons/<id>.webp, ICON_PX square (lossy WebP, the alpha
    lossless: ~8 KB each, a quarter of a PNG); DERIVED ones made in code (mirrored, crossed out, the studs)."""
    dst = ROOT / "ui" / "icons"
    dst.mkdir(exist_ok=True)
    src = OUT / "final"
    for i in [x[0] for x in ICONS] + ["bo1", "bo5", "bo7"]:
        if only and i not in only:
            continue
        f = dst / f"{i}.webp"
        base, how = DERIVED.get(i, (i, ""))
        extra = {"mirror": ["-flop"], "slash": ["(", str(src / "slash.png"), "-resize", "80%", ")", "-gravity", "center",
                                                "-composite"]}.get(how, [])  # (smaller: the icon under it still reads)
        if not (src / f"{base}.png").exists() or (how == "slash" and not (src / "slash.png").exists()):
            print("missing", i)
            continue
        if how == "studs":
            d = 0.22 * ICON_PX
            extra = ["-size", f"{ICON_PX}x{ICON_PX}", "xc:none"]
            for x, y in studs(int(i[2:])):
                extra += ["-draw", f"image over {x * ICON_PX - d / 2:.1f},{y * ICON_PX - d / 2:.1f} {d:.1f},{d:.1f} "
                                   f"'{src / 'bo1.png'}'"]
        subprocess.run(["magick", *([] if how == "studs" else [str(src / f"{base}.png")]), *extra, "-filter", "Lanczos",
                        "-resize", f"{ICON_PX}x{ICON_PX}", "-strip", "-quality", "92", "-define", "webp:alpha-quality=100", str(f)],
                       check=True)
        imp = f.with_suffix(".webp.import")
        if not imp.exists():  # (loaded as an Image: Icons resizes it to the screen's pixels, no GPU read-back)
            imp.write_text('[remap]\n\nimporter="image"\ntype="Image"\n')


REVIEW = r"""<!doctype html>
<html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Новые иконки</title>
<style>
:root{--bg:#1d1813;--card:#2a221b;--line:#4a3c2e;--text:#efe4d2;--dim:#a8977f;--accent:#f2c94c}
*{box-sizing:border-box} body{margin:0;background:var(--bg);color:var(--text);font:15px/1.45 system-ui,sans-serif}
header{position:sticky;top:0;z-index:5;background:#16120e;border-bottom:1px solid var(--line);padding:10px 16px;
 display:flex;flex-wrap:wrap;gap:8px 16px;align-items:center} h1{font-size:18px;margin:0;color:var(--accent)}
main{padding:16px;max-width:1500px;margin:0 auto} .hint{color:var(--dim);margin:0 0 12px}
.group{margin:22px 0 8px;color:var(--accent);text-transform:uppercase;letter-spacing:.06em;font-size:15px}
.icons{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,460px),1fr));gap:12px}
.icon{background:var(--card);border-radius:10px;padding:10px 12px} .icon h3{margin:0;font-size:15px}
.icon .m{color:var(--dim);font-size:12px;margin:0 0 6px}
.row{display:flex;gap:8px;align-items:center;flex-wrap:wrap}
.pair{display:flex;flex-direction:column;align-items:center;gap:2px;font-size:11px;color:var(--dim)}
.pair img{width:72px;height:72px;background:#120e0b;border-radius:8px}
.panels{display:flex;flex-direction:column;gap:3px}
.panel{display:flex;gap:10px;align-items:center;padding:5px 8px;border-radius:6px}
.p0{background:#141821}.p1{background:#2a1d10}.p2{background:#7a5530}.p3{background:#e9e2d3}
.panel img{display:block} .i24{width:24px;height:24px}.i32{width:32px;height:32px}.i48{width:48px;height:48px}
.note{font-size:12px;color:var(--dim)} .rmwrap{margin-top:4px}
</style>/*KIT*/</head><body>
<header><h1>Новые иконки 0.80</h1><span class="note">Слева: выбранная идея и новая картинка (128 px). Справа: как её
 рисует игра, 24, 32 и 48 px, на тёмной панели, панели таверны, деревянной кнопке и светлом фоне.</span>
 <span style="flex:1"></span><div id="bar"></div></header>
<main><p class="hint">Картинки в игре уменьшаются до настоящих пикселей экрана; здесь они сняты для экрана Retina
 (вдвое плотнее), поэтому на нём выглядят ровно как в игре. Замечание можно оставить у каждой иконки.</p>
<div id="list"></div><h3>Общий комментарий</h3><textarea id="general" style="width:100%;min-height:60px"></textarea></main>
<script>
const DATA = /*DATA*/null;
const list = document.getElementById('list'); let group = '', grid;
for (const it of DATA) {
  if (it.group !== group) { group = it.group; const h = document.createElement('div'); h.className = 'group';
    h.textContent = group; list.appendChild(h); grid = document.createElement('div'); grid.className = 'icons';
    list.appendChild(grid); }
  const d = document.createElement('div'); d.className = 'icon';
  const px = s => `<img class="i${s}" src="px/${it.id}_${s}.png" alt="">`;
  const panels = [0, 1, 2, 3].map(p => `<div class="panel p${p}">${px(24)}${px(32)}${px(48)}</div>`).join('');
  d.innerHTML = `<h3>${it.id}</h3><p class="m">${it.meaning}</p><div class="row">
    <div class="pair">${it.ref ? `<img src="${it.ref}.png" alt="">` : '<img alt="">'}идея</div>
    <div class="pair"><img src="${it.pic}" alt="">новая</div><div class="panels">${panels}</div></div>
    <p class="note">${it.how}</p>`;
  const w = document.createElement('div'); w.className = 'rmwrap'; w.appendChild(rmBox(it.id, it.id)); d.appendChild(w);
  grid.appendChild(d);
}
rmBar(document.getElementById('bar'), 'Новые иконки 0.80'); rmGeneral(document.getElementById('general'));
</script></body></html>"""


def review():
    """The review page of the new icons: OUT/final.html (registered on the hub as icons-0.80)."""
    godot("icon_workshop_px.gd", str(OUT))
    sys.path.insert(0, str(ROOT / "tools"))
    import pages
    data = []
    for i, _f, g, m in ICONS + [(b, "tournament", "Tournament", f"a series: best of {b[2]}") for b in ["bo1", "bo5", "bo7"]]:
        if i in DERIVED:
            base, how = DERIVED[i]
            ref = FINAL[base][0]
            how = f"сделана в коде из {base}: " + {"mirror": "зеркально", "slash": "перечёркнута",
                                                   "studs": "заклёпки одного размера"}[how]
            pic = f"px/{i}_48.png"
        else:
            ref, idea, accent = FINAL[i]
            how = f"Задание для Codex: {idea}; {accent or 'only bronze'}"
            pic = f"final/{i}.png"
        ref = ref if (OUT / f"{ref}.png").exists() else ""
        data.append({"id": i, "group": g, "meaning": m, "ref": ref, "how": how, "pic": pic})
    html = REVIEW.replace("/*DATA*/null", json.dumps(data)).replace("/*KIT*/", pages.remarks_kit("icons-0.80"))
    (OUT / "final.html").write_text(html)
    pages.register("icons-0.80", path=f"{OUT.name}/final.html", title="Новые иконки 0.80",
                   description="Все иконки в новом стиле (бронза с одним цветом) рядом с выбранной идеей, 24–48 px на "
                               "тёмных и светлой панели", group="review",
                   make="python3 tools/icon_workshop.py review")


def godot(script, *args):
    subprocess.run([GODOT, "--headless", "--path", str(ROOT), "--script", f"res://tools/{script}", "--", *args], check=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("step", choices=["ref", "styles", "variants", "cut", "final", "final-cut", "install", "review"])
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
    if a.step == "install":
        install(a.only)
        return
    if a.step == "review":
        review()
        return
    if a.step == "final-cut":
        for n, (ids, key) in enumerate(FINAL_SHEETS):
            f = OUT / "sheets" / f"final_{n:02d}.png"
            if f.exists() and (not a.only or f.stem in a.only or set(ids) & set(a.only)):
                godot("icon_workshop_cut.gd", str(f), str(OUT / "final"), str(len(ids) // FINAL_COLS), str(FINAL_COLS),
                      ",".join(ids), key)
        return
    if a.step == "cut":
        for f in sorted((OUT / "sheets").glob("*.png")):
            if a.only and f.stem not in a.only:
                continue
            if f.stem.startswith("final_"):
                continue  # (final-cut)
            if f.stem.startswith("style_"):
                godot("icon_workshop_cut.gd", str(f), str(OUT / "styles" / f.stem[6:]), "1", str(len(REF)), ",".join(REF))
            else:
                ids = var_sheets()[int(f.stem[4:])]
                godot("icon_workshop_cut.gd", str(f), str(OUT / "variants"), str(len(ids)), str(COLS), ",".join(ids))
        return
    if a.step == "styles":
        jobs = [(f"style_{s}", style_prompt(s), OUT / "ref_sheet.png") for s in STYLES if not a.only or s in a.only]
    elif a.step == "final":
        jobs = [(f"final_{n:02d}", final_prompt(n, ids, key), [OUT / "sheets" / "style_engraved.png", final_refs(n, ids)])
                for n, (ids, key) in enumerate(FINAL_SHEETS)
                if not a.only or f"final_{n:02d}" in a.only or set(ids) & set(a.only)]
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
