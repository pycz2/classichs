# Board concepts (0.81, not in the game yet)

Match boards painted by Codex to the owner's layout markup: every functional thing (heroes, decks, mana, history,
End Turn) has an empty, built-in place at the game's exact coordinates; the decoration stays. The game still uses its
own boards; a picture here can be tried in a match with the environment variable `CHS_BOARD=<file>` (game/packs.gd,
debug only).

- `markup-owner.png`: the owner's hand-drawn layout (black: the play field; blue: the hands; red: the heroes'
  recesses; purple: the history panel (left) and the End Turn plate (right); orange: the deck niches; green: the mana
  rails; white: decoration, cloth red at the top and blue at the bottom).
- `markup-exact.png`: the same with the game's exact places (history x 8-62 y 60-632; End Turn x 1132-1272 y
  296-348; deck openings x 1180-1224, y 162-273 and 399-510; heroes x 580-700, y 41-167 and 467-593; mana x 976-1224,
  y 11-37 and 687-713) and the play field and hands smoothed.
- `board-<v>.jpg`, `board-<v>-vs-markup.jpg` (the markup's outlines over it), `prompt-<v>.txt`: v1 (Witchwood style),
  v2 (Classic tavern), v3 (Naxxramas) from the owner's markup; v2b, v2c, v2d (tavern) from the exact one at Codex's own
  size; v2d is the latest (cloth beside the heroes).

Making one: `python3 tools/board_gen/prep.py WORK STYLE_BOARD prompt-<v>.txt` (the markup and the style reference at
Codex's 1672x941, the prompt's coordinates scaled), then `bash tools/board_gen/gen.sh WORK WORK/prompt.txt` under
`tools/codex_guard.sh 90 gen.sh`, then `bash tools/board_gen/finish.sh DIR` (1280x720 + the check picture; DIR holds
work/out/board.png).
