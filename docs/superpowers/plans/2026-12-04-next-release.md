# Next release (0.78.2 or later) — the owner's requests (2026-12-04)

(Not started: the owner says when.)

## 1. Deck codes with today's card numbers

Deck codes copied from today's sites (Hearthpwn, HSReplay…) name some old cards by the numbers (dbfId) Blizzard gave
their later reprints (the 2021 Core set, Legacy…), not the numbers of the card's own era. Our import knows only the
era's numbers and refuses the code.

Found with the owner's Paladin deck for Kobolds & Catacombs (version 22611):
`AAEBAZ8FBK8EkbwCucECnOICDUanBdQF9QWrBtmuArjHApXOAvjSAvvTAtblApGgBMmgBAAA` — 16 cards and the hero are found; two are
not: 69649 = `CORE_CS2_188` Abusive Sergeant (our `VAN_CS2_188`: code_id 69761, legacy 242) and 69705 =
`CORE_ICC_038` Righteous Protector (our `ICC_038`: 42467). The same deck with the era's numbers imports fine:
`AAEBAZ8FBK8EkbwCucECnOICDUbyAacF1AX1BasG2a4CuMcC48sClc4C+NIC+9MC1uUCAA==`.

To do:
- **Aliases in the pack:** for every card, the dbfIds of its later reprints (`CORE_<id>`, Legacy/other reprint sets
  whose id ends with the original id or whose `copyOfCardId` names it), taken from the latest HearthstoneJSON
  (`~/ClassicHS-local/prep/patches/work/media/dl_latest/cards.json` or a fresh download) by tools/pack.py into the
  cards' data (e.g. `code_aliases: [69649]`); `CardDb` maps them in `_by_dbf` (game/card_db.gd, next to
  `legacy_code_id`), and the **server's** deck code import (server/src/deck_code.rs) does the same. Export keeps
  writing the era's own number.
- **A clear message** when a card really is not in the version: name the card when it is known by a later number
  ("«Abusive Sergeant» is not in this game version") instead of "not in the Classic set (dbfId …)"; 8 languages.
- Tests: the owner's code above imports in 22611 (client and server); a code with a card from a later expansion is
  refused with the card's name.
- Rebuild the packs (the content hash changes) and the owner's local Blizzard pack only if its base changes.

## 2. The flaky server test

`tournament::sixteen_superhard_bots_beside_another` (server/tests/all/tournament.rs) failed twice on GitHub's
Linux runner (runs on f3f8f467 and 5911894c; it passes on a re-run and locally): 16 Super hard bots in one
tournament beside another bot tournament is too heavy/time-bound for the CI machine. Make it robust: fewer or lighter
bots for the same check (the pool grows on demand, the setting resizes slots at once), wait for states instead of
fixed times, keep it under a few seconds.

## 3. Deck export with the deck list as comments (as the original game does)

Exporting a deck (copy the code) gives, like Hearthstone, a text block: the code line plus comment lines starting with
`#`, in the **client's current language**:

```
### <deck name>
# Class: Paladin
# Format: Wild
#
# 2x (1) Abusive Sergeant
# 1x (5) Leeroy Jenkins
# …  (every card: count, (cost), name; sorted by cost, then name)
#
AAEB…
#
# To use this deck, copy it and import it in Classic HS (deck list → Import).
```

The version name (e.g. "Kobolds & Catacombs") may go into the header too. **Import** ignores every `#` comment line
and empty line and reads the first line that parses as a code (also when the player pastes only the code, or the
original game's export). Check: the current import already tolerates comments? (game/deck_code.gd `decode`) — keep
and test it; the server's import the same. Tests: export → import round trip in ru and en; the original game's
exported block imports.

## 4. A legendary's music when it comes from the deck (Patches the Pirate)

Patches the Pirate jumps out of the deck (when a Pirate is played) **without his music**; it must play, as in the
original. Cause (checked): `Sound.music_for` (game/sound.gd) plays a card's play music (`sounds.music` / the set's
`<card id>_music`) only on the `play` event — a card played from the hand. Patches is summoned from the deck by his
trigger: a `summon` event, so no music. Fix: also play the music when a minion that has play music is **summoned from
the deck or recruited** (Patches; Recruit legendaries — Kobolds & Catacombs, Witchwood…), once per such minion, not for
copies/tokens created by other effects (Faceless Manipulator copies, Echo/Twinspell copies) unless the original does
the same. Check which events carry the origin (`summon` with a `from: deck` / the entity's previous zone) and keep the
ducking. Test: a Pirate played with Patches in the deck → Patches' stinger plays; a token copy of a legendary → none.

## 5. Missing original art: the Nerubian from Nerubian Egg (Naxxramas)

The Nerubian (the 4/4 token that comes out of Nerubian Egg 0/2, Curse of Naxxramas: `FP1_007t`) has no proper original
art in the owner's Blizzard media; find it (the sources tools/fetch_set_assets.py uses: the token's own art id) and
add it to the local media build. While there, check every token / hero / hero power of the eras for missing original
art the same way (a list of what is missing) and add what exists.

## 6. Card backs per account, stored on the server, seen by the opponent

- A player's card back is chosen per account and kept **on the server** (each server its own choice), **one for all
  sub-games** of that server; offline/local play keeps the device's setting. The card backs ship with the game (as now).
- In a match each side's cards show **their owner's** back: my deck and my cards' backs show my back (also on the
  opponent's screen), the opponent's deck and hand show his back on mine. The server sends each player's chosen back
  with the match (and to spectators, replays); code play exchanges it in the hello.
- An expansion back is valid only in versions where it is available (format.md §13): otherwise the default common
  back is shown for it.

## 7. The deck pile turned by 90°

The owner (2026-12-05): "your deck and the opponent's deck are turned horizontally now; turn them 90° so they look
vertical, the back towards the centre, the face towards the screen's edge". Check against 0.78.1 (part Z made it
upright with a slight perspective) — show the owner a mock-up (two or three variants) before changing it, then do it
for both decks.

## 8. Friendly games inside sub-games

- Today a friendly game between friends who are **in the same sub-game** on a server fails ("this game can't be
  played"). It must just work, with the decks each has in that sub-game.
- If the friend is in **another sub-game** of the same game on that server, the invite asks: "<friend> is in <version>:
  switch to it to play?" — accepting switches the invited player's sub-game, then the game starts.
- The challenger chooses the **mode** when inviting: the modes that sub-game supports (Standard, Wild, Classic …),
  with its cards and rules; the invited side picks a deck of that mode.
- Tests: same sub-game invite → a game; another sub-game → the question, switch, a game; mode choice respected.

## 9. Voice lines per version (Patches the Pirate and others)

Patches the Pirate in the old versions (when he had Charge) must say his old line ("I'm in charge now!"), in the
newer ones the newer line; today every version uses the newer voice. Generally: where a card's sounds/voice changed
between patches (a rework), each version uses the voice of its time — find such cards (cards whose text/stats were
reworked with new sounds in the HearthstoneJSON history / the patch research in ~/ClassicHS-local/prep/patches/) and
map per-version sounds in the media packs (`looks`/per-version sound files).

## 10. Problem report with a voice recording freezes on Windows

On the Windows client, sending a problem report with a voice recording attached freezes the game when "Send" is
pressed. Reproduce on the macOS desktop app first (the editor-run desktop build with its own user dir; never the
exported .app), find the cause (e.g. a blocking HTTP upload / file read / Opus encode on the main thread, a path issue
on Windows), fix it (in the background, with progress). Try Windows too if possible (the CI Windows runner: a headless
test of the report upload with a voice file; the exported Windows build via the runner).

## 11. Swipe and Deathrattles: damage at once, deaths after (engine)

Druid's **Swipe** ("Deal 4 damage to an enemy and 1 damage to all other enemies") on a Harvest Golem (2/3, Deathrattle:
summon a 2/1 Damaged Golem): today the Golem dies, its Damaged Golem appears, and then the 1 damage kills the new
Golem. Wrong: Swipe deals all its damage at once (4 to the target and 1 to every other enemy character), and only then
deaths are processed and Deathrattles trigger — the Damaged Golem must survive. Check the engine's death phase after a
spell's damage (all damage of one effect, then one death phase), the same for other multi-target effects (Consecration,
Flamestrike, Hellfire, Explosive Trap…). TDD in rust; parity may change (re-record and report).

## 12. A custom game cursor

A stylised cursor for the game (in the tactile "light and depth" look: e.g. a small gauntlet/gold-rimmed pointer with
a soft shadow), with variants for: normal, hover over something clickable, drag/hold a card, targeting (over a valid
target / an invalid one), text fields keep the I-beam. Desktop and web (Input.set_custom_mouse_shape with
hardware-cursor-sized images, ~32–48 px, hotspots set); touch devices unaffected. A setting to use the system cursor.
Subtle and elegant, readable on light and dark screens.

## 13. Shadows of minions, heroes, the hero power and the weapon ~30 % closer

The table shadows under minions, heroes, the hero power and the weapon look like they hang too high: move them about
30 % closer to the piece (smaller offset and spread; `Tactile.token_shadow` and the hero/power/weapon shadows), the
lifted (attacking) piece keeps its larger shadow relative to that.

## 14. Keyword tooltips: the raised edges are cut

The pop-up tips that explain mechanics (Battlecry, Taunt, …, next to an enlarged card) draw their tactile relief wrong
at the sides: small cut-off pieces of the box's picture show at the edges. Fix the box's drawing (the Tactile.Box /
panel under the tips: its margins vs the content, a clip on the bevel/shadow, the 9-slice regions). Close-ups before
and after, ru and en, several tip lengths.

## 15. Sending a problem report fails on the web build

In the browser, sending a problem report doesn't work (it doesn't freeze, but nothing is sent / an error). Reproduce in
the web export in headless Chrome against a local server (never 127.0.0.1:7377), with and without a screenshot and a
voice recording; find the cause (CORS on POST /reports, the multipart/body size, a file read from user:// in the
browser, the microphone recording's format), fix it, and test the whole path (the report arrives in the admin panel
with its picture and voice). Together with item 10 (the Windows freeze).

## 16. The same board for both players in a network game

The board picture of a match is chosen at random from the version's era and every earlier one (0.78 §20, part K:
`Packs.board()`), but each client picks its own, so two players see different boards. In any network game (a server
match — casual, ranked, arena, tournament, friendly; code play; spectators; replays) both must see the **same** board:
the server picks it (or a seed derived from the game's seed/id) and sends it with the match; code play derives it from
the shared game seed; a replay stores it. Local games keep picking at random. Test: two clients of one server game get
the same board; code play the same.

## 17. Tournaments: "you have no decks" although the decks fit

On the owner's server, in the sub-game "Casts when drawn, wording, bug fixes" (Boomsday Project era), the owner
creates a tournament and can't join it: "you have no decks" — but he has fitting decks of that sub-game (made from
templates, by hand, or imported). A tournament belongs to its sub-game (0.78 §7), so exactly that sub-game's decks of
the tournament's mode must be offered. Find why none qualify (the deck's version/pack key vs the tournament's
rules_hash, the format field vs the mode, decks kept on the server vs on the device, the class-count rule of Conquest),
fix it, and test with decks from a template, hand-made and imported in a non-default sub-game.

## 18. Icons look low-resolution (cause found)

Since 0.78.1 the icons are raster textures (`Icons.texture` → `_raster`: drawn once with relief at the base size, e.g.
40 px of the 1280×720 base screen), while the window stretches the 1280×720 canvas (`stretch/mode = canvas_items`) to
the real window and Retina size: vector drawing is re-rendered sharp, but these small textures are scaled up 2–3× and
look blurry. Fix: rasterize every icon (and the rank stars, class crests, set marks drawn as textures) at the real
pixel size: size × the window's stretch factor × the screen scale (recompute on window resize / DPI change, keep the
cache per scale), or with a fixed 4× headroom and mipmaps/linear filtering; check on a Retina Mac, a 1440p and a 4K
window and the web (devicePixelRatio).

## 19. An icon workshop: styles and variants to choose from (an HTML tool)

The owner wants better, more proper icons, chosen by him:
1. **Styles first:** pick 5 representative icons (e.g. play, tournament, collection, settings, arena); make a
   **reference sheet** of our current versions of them; for each of **5 different styles** send Codex the reference
   picture with a prompt for that style — one generation per style giving the same 5 icons in a row/grid (the sheet
   rule). Result: 5 style sheets of the same 5 icons.
2. **Variants per icon:** for **every** interface icon (the contract 1 kinds, class crests, tournament icons, mode
   tabs…) about **7 different variants** of the idea — different metaphors (tournament: a cup, a medal, a podium,
   crossed swords, a bracket…), shapes, thickness, colour (arrows of different forms and weights…). Neutral style for
   this round (or the current one), so the choice is about the idea. Codex sheets (7 per icon in one picture, cut in
   code) or code-drawn where simpler; check the Codex limits before each sheet.
3. **The HTML tool** (`~/ClassicHS-local/review/icon-workshop/index.html`, local, file://): a tab "Styles" with the 5
   style sheets (pick one, comment); a tab "Icons" with every icon's 7 variants side by side (current one shown as the
   reference), click to pick the best (one per icon), a comment per icon and a general comment, the picks kept in the
   browser; "Export choices" gives a JSON/prompt with the chosen style and the chosen variant per icon.
4. Then (a later step, on the owner's word): **redraw every chosen variant in the chosen style** (Codex with the
   chosen variant + the style reference, sheets of uniform icons, cut in code), crisp at every size (item 18), into the
   game, replacing the current icons; the review page and the tests updated.
The owner's rule for visuals applies: subtle, elegant, few details, readable at small sizes.

## 20. Review pages (local HTML tools, file://) — sounds, effects, and one hub

Common to every review page: a comment box per item (a verdict: right / wrong / change + text) and a general
comment, kept in the browser (localStorage, with JSON export/import as a backup), and **"Export as prompt"**: all
remarks grouped by item as a ready Markdown prompt for the next fix round. Local only (they show Blizzard media).
Built by a make.py next to each page (re-run when the packs change).

### 20.1 Cards and their sounds
`~/ClassicHS-local/review/sounds/index.html`: every card with its picture and **every sound tied to it** — play,
Battlecry/attack/death/trigger/reveal/complete…, the card's own voice lines (`<id>_play`, `_attack`, `_death`, …, its
`sounds` field), and the fallback the client would use when a slot has no own sound (the set's event sound, the
element's `spell_<element>` / `hit_<element>`) — the same resolution as `Sound.sound_for`/`card_sound`. Also every
**hero** (emotes, hero power, death, the start/end lines) and **actions** (draw, summon, attack, damage, heal, armor,
freeze, shield, secret, turn start, victory, defeat…). At the top: choose the **sound set** (every set the packs and
the owner's local media offer, at least Classic's), the **voice language** (en, ru…), the **version** (sounds/voice per
version, item 9), and a search (name, id, tribe, set). Each sound plays in the page.

### 20.2 Effects and animations
`~/ClassicHS-local/review/effects/index.html`: every visual effect isolated and **animated** — shader and non-shader
(Divine Shield idle/pop, Immune, Enrage, aura, Dormant amber, Shadowform, frost, the shifting cards' sway and sheen,
Echo/Twinspell ghosts, spell projectiles and impacts by element, deaths/burns, shuffles into the deck, the deck slot,
the hand pulse, attack lunges, the search portal, the ranked result, card backs…), each with its sound. Best: a small
**WebAssembly demo embedded in the page** — a dedicated Godot web export (a subset scene: a showcase board that plays
one chosen effect on a chosen card/minion/hero, loop/replay, normal and Reduced effects) — so the effects are the real
game code, not videos; where that is not feasible, short recorded clips. Plus the **links card ↔ effects**: for every
card, which effects/shaders it uses (and for every effect, the cards that use it). A comment box per effect and per card.

### 20.3 One hub for all service pages
`~/ClassicHS-local/review/index.html`: links to every service page we have (today: the icon & card back review
`review/icons.html`, the icon workshop (item 19), sounds (20.1), effects (20.2), the art framing page
`art-framing/index.html`, the music page `music-review/index.html`, the concept pages `concepts/skeuo`, `concepts/vines`,
the repo's `docs/report/*.html`…), each with a one-line description and its last build time. **New pages register
themselves**: every page's make.py adds/updates its entry in a small registry (`review/pages.json`) that the hub reads,
so a new tool appears on the hub without editing it. The hub also offers "Export all remarks as one prompt" (the remarks
of every page together).

## 21. Framing: more windows

The framing page (`~/ClassicHS-local/art-framing/`) and framing.json (0.78 §16: the card's general framing plus
`deck_row` and `hero`) get their own windows for every place a card's picture shows:
- **history** — the history strip at the side of the match;
- **deck_row** — exists (deck lists);
- **list** — other list rows that show a card's picture (e.g. the Collection's list view, search results, the arena
  pick list, the tournament deck tiles — find them; one `list` window unless they differ in shape);
- **avatar** — the round player picture (0.78 §17, a card's art in a circle);
- **ladder** — the small picture/emblem used in the Scoreboard rows (the player's picture at that size, if it needs
  its own crop);
(plus the existing card, minion oval, hero, hero power circle). Each new window: the page's tab with a preview at the
game's size and enlarged; `Art.paint_in(…, window)` in those views; schema, format.md §7, apply_framing.py, the
Studio's picker; a window without its own entry falls back to the general framing. Tests as in part I.

## 22. The real rank emblems for ranks 50–26

The new-player ranks 50–26 (added by Blizzard in a 2019 patch — find the exact version; our versions that have them)
show placeholder emblems today. Find the original emblems (each rank's own art and name, e.g. from the Hearthstone
wikis / the game's UI art dumps the project already uses), download them to the owner's **local** media (Blizzard art:
never in git, never in the public builds; our own drawn fallback stays for the public packs), and use them in the
rank badge, the Scoreboard, the ranked result screen and the match's rank plate in the versions that have these ranks.
Also check ranks 25–1 and Legend emblems are the originals in the local media.

## 23. All service pages in one folder

Every service page made for this project so far lives in one place with its own folder, next to the hub (20.3):
`~/ClassicHS-local/pages/` (local; Blizzard media inside) —
`pages/index.html` (the hub), `pages/icons/` (today `review/icons.html` + `icons_files/`), `pages/icon-workshop/`
(item 19), `pages/sounds/`, `pages/effects/` (item 20), `pages/art-framing/` (today `art-framing/`),
`pages/music/` (today `music-review/`), `pages/concepts/skeuo/`, `pages/concepts/vines/` (today `concepts/…`),
`pages/reports/` (copies/links of the repo's `docs/report/*.html` and the CI report pages), and any other HTML tool
found on the disk for this project (search ~/ClassicHS-local, the repo, the job folders). Each page keeps its make.py
inside its folder; the repo's generators (tools/icon_review.py, tools/apply_framing.py's page path, the music page,
the concept page builders, tools/pack.py hints…) write to the new paths; the old paths stay as symlinks for a while so
nothing breaks; the page registry (`pages/pages.json`) lists them all. README.md in `pages/` says what each is and how
to rebuild it.

## 24. Hero skins: download them (task A), then use them in the game (task B)

### 24A. Download every hero skin of the time, with its voice lines
Find and download every alternate hero (hero skins) that existed up to our last version (Rise of Shadows / Saviors of
Uldum era — check the exact last patch of `hs-eras`, 31761): Magni Bronzebeard, Alleria Windrunner, Medivh, Lady
Liadrin, Khadgar, Maiev Shadowsong, Morgl the Oracle, Tyrande Whisperwind, Prince Arthas, Sir Annoy-O, Lunara, Elise,
Nemsy Necrofizzle, Kel'Thuzad (Wild?), Mecha-Jaraxxus, Aranna Starseeker, Deathwing Mage? … (the full list from
HearthstoneJSON: the HERO cards of set HERO_SKINS and their release dates/patches; only those released by that patch,
and note for each the version it appeared in). For each: the portrait art, the hero power art if it has its own, and
**all voice lines** (emotes: greetings, thanks, well played, wow, oops, threaten, sorry…; start, low time, death,
victory, concede, the hero power line…) in every language the game had then (at least en and ru, as the other voice
sets). Save under the owner's local media (`~/ClassicHS-local/hero-skins/` + a manifest JSON: id, name, class,
release version, files), Blizzard media: never in git or public builds. A summary of what was found / missing.

### 24B. Choose a hero skin and a card back — globally, per hero, per deck
- **Per hero (class):** the player chooses the default hero art for each class (the base hero or any skin they have in
  the local media / that the server's media offer), in the Collection's hero screen / Settings.
- **Per deck:** a deck may set its own **hero art** and its own **card back**; when a deck sets none, it uses the
  player's per-class hero default and the player's global card back (item 6: per account, per server).
- Priority: the deck's choice → the player's per-class (hero) / global (back) choice → the base hero / default back.
- The **opponent and spectators see it**: the server sends each player's hero art id and card back with the match
  (replays keep them; code play exchanges them in the hello). A side without that skin's media (e.g. no local Blizzard
  pack) falls back to the base hero art of that class; voice lines follow the skin when its voice exists.
- Server: the per-class defaults and the per-deck choices stored with the account / the deck (migrations,
  server/README.md); local decks keep theirs on the device.
- Tests: priority rules; the opponent sees my skin and back; a missing skin falls back.

## 25. Deck list on small (phone) screens: big actions under a tapped deck

On a small screen (the game's phone layout / a narrow window; the same switch the client uses for its phone layout),
the Collection's list of my decks drops the small per-row icons (copy, export the code, delete). Instead, **tapping a
deck expands it**: under the deck's name three **large buttons** appear — Copy, Export code, Delete (icons + short
labels, touch-sized ≥ 44 px, Delete still asking to confirm) — and tapping the deck again or another deck folds it;
opening the deck for editing stays one clear action (e.g. an "Edit" button in the same row of buttons, or a tap on the
name when expanded). On a large screen everything stays as it is. Check at phone width (portrait and landscape) and
on the real phone layout, ru and en; tests for the expand/fold and each button.

## 26. Two Collection bugs

1. **The attack gem and its badge move apart.** When the pointer moves over a card (it tilts/moves slightly — the
   tactile card), the minion's attack gem (the yellow circle with the number) and the sword/shield badge behind it move
   **independently**. They must be one picture that moves as one (also the health and cost gems with their badges):
   draw the gem, its badge and its number into one piece that the card's tilt/offset moves together (the same transform
   and the same layer), in the Collection, the hand, previews and the deck editor. The owner reported a similar split
   before (part S fixed the shadow circles); find what still draws the badge on another node/layer or with its own
   offset. Close-ups of a tilting card frame by frame.
2. **Hero pictures vanish from the deck list after much paging.** Paging forward through the Collection for a long
   time makes the hero pictures in the deck list at the side disappear; they come back when the pointer passes over
   them. They must never disappear. Likely cause: the picture cache (`Art._textures`, an Lru capped at TEXTURES_KEPT)
   drops the heroes' textures while the Collection loads many cards, and the deck rows (DeckTiles.strip) don't keep
   their own reference or don't redraw when a picture loads again. Fix: the deck list keeps its pictures (a view keeps
   its own, as the cache's comment says) and redraws when one arrives; test: page through 300+ cards, the rows still
   draw their heroes.

## 27. Settings: the card back as a picture and a grid to choose from

In Settings the card back is no longer a dropdown: it shows **the chosen back as a picture** (the size of today's
hover preview, ~120×170); hovering it shows its **name** (a tooltip). **Clicking the picture opens a separate window
with all available card backs in a scrollable grid** (the 6 common + the expansion backs available in this version +
any others), each with its name on hover; the current one marked; clicking one selects it, closes the window and
updates the picture (and, with item 6, saves it to the server). Same grid reused for a deck's own back (item 24B).
Touch: long press shows the name. Esc / outside click closes. ru/en, desktop and phone.

## 28. Damage splats, and armor + health in one blow

- **A damage splat on every character that takes damage** (from attacks, spells, effects, fatigue): a yellow/orange
  **splat (blot)** pops up on the damaged minion or hero with the number on it ("−4"), appears suddenly and fades
  quickly (≈0.6–0.8 s) — like the original — instead of a plain floating number. Healing keeps its own green version
  (a soft green burst with "+N").
- **Divine Shield:** a hit into a shield shows a splat **with 0** on it, and the shield pops **at the same moment**.
  Two shielded minions fighting: two "0" splats and both shields pop together. A shielded minion and an unshielded
  one (either attacking): the "0" splat + pop on the shielded one and the real damage splat on the other, all at once.
  Nothing in turn: every splat, every number change and every shield pop of one blow happen in the same instant.
- **Simultaneous:** two minions fighting → two splats at the same moment, one on each; a hero attacking a minion →
  splats on both at once; every damage of one step (Swipe, Flamestrike…) shows its splats together.
- **A hero with armor:** the damage shows as **one number** in one splat (the full damage dealt), and in the same
  instant the armor goes down — or the armor to 0 and the health down by the rest — as one action, not armor first
  and health after.
- The splat is drawn in the tactile look (gentle relief, soft shadow), subtle and readable; with Reduced effects a
  simple static splat. Test: the splat appears per damage event at its step, both sides of a fight at once, the armor
  hero's single number and simultaneous armor/health change.

## 29. A played minion lands first, then its Battlecry

When the player drops a minion high on the board (e.g. over the opponent's half), especially one with a Battlecry, the
minion today flies somewhere **below the player's board**, its Battlecry happens there, and only then it moves to its
place. Wrong: the minion must go **straight to its slot on the board** and stand there; then the Battlecry happens
**from that place** (its aim arrow, its projectile/effect start from the minion standing in its slot); then the rest
of the batch. Same for any play-from-hand minion (Battlecry, Combo, Overload…) wherever it was dropped, locally, on a
server and in replays/observing. **The owner's precise meaning (2026-12-07):** the minion appears on the board **visually** first, but for the game's
rules it is not yet fully "on the board": its Battlecry happens (visually and in the rules) while it stands there, and
only **after** the Battlecry does it count as having entered the board, so that the following effects can act on it
(e.g. "after you summon a minion" triggers such as Knife Juggler, effects that act on all minions, auras' first
application) — the original's order: play → Battlecry → after-play / after-summon. Check that the engine (rust)
resolves in that order (and that the events it sends reflect it: the Battlecry's events before the summon triggers),
fix the engine if not (TDD, parity), and make the client show it that way: the minion stands in its slot from the
start, the Battlecry's effect starts from it, then the summon triggers and the rest.
Find where the play step parks the minion (part B's "play" / "summon" steps, the
"aims once it stands on the board" logic in `MatchView.steps()`, `_placed` slots) and make the landing precede the
Battlecry step. Test: a targeted Battlecry minion dropped over the enemy half → its view is at its board slot before
the aim step; a clip.

## 30. The bot never gives up

When the bot sees that the opponent has **lethal** next turn (it is going to lose anyway), it stops fighting: it plays
nothing and just ends its turn. Wrong: it must **never concede and never give up** — it always plays on to the end,
making its best move even when the game is lost: still trading, healing, playing Taunts, removing threats, going for
its own damage / any out (a top-deck, a misplay of the opponent, a random effect). Find the place in the bot's search
/ evaluation (rust/brain, the levels; the server's auto-bots and tournament bots use the same brain; game/bot_brain.gd
if the client has its own logic) where a "lost" evaluation makes every line equal so the bot passes (e.g. all scores
−∞ / clamped, an early "no move improves" exit): when every line loses, it must still pick the line that loses least
(maximise its survival chance / the opponent's needed resources: the most health+armor, the most Taunt, the fewest
enemy attackers, its own lethal chances), and never pass while a useful move exists. All bot levels. Tests (rust):
a position where the opponent has lethal on board → the bot still plays its Taunt / heal / removal; and no concede.

## 31. Training: the bot's deck — the basic one or any of the sub-game's ready decks

In training (local and wherever training exists), the player chooses the bot's deck source on the training screen:
- **"Basic deck"** — today's behaviour (the class's basic deck);
- **"Any ready deck"** — the bot picks one of the sub-game's **ready (template) decks** available in that version and
  mode (Standard/Wild as chosen), at random (optionally of a chosen class, or any class), so it plays real archetypes;
- optionally a specific template from a list.
The choice is remembered (Settings). The bot plays that deck at the chosen level; the opponent's class/hero follows
the deck. Tests: each option gives the expected deck source; Standard training never gives a Wild template. ru/en.

## 32. Research only: every Tavern Brawl up to our last patch (collect, don't implement)

A separate research task — **collect everything, implement nothing**: every Tavern Brawl from the mode's start
(June 2015, patch 3.0) up to our last version (`hs-eras` 31761's patch), so a later release can build them without
going to the internet again.
For each brawl:
- name, dates it ran (every run: first and **repeats** — note which brawls are repeats/variants of another), the
  patch/version it belongs to;
- the **rules**: the full description, deck rules (premade / constructed with restrictions / random decks / a special
  hero), starting conditions, special effects each turn, win/lose conditions, rewards (for reference);
- the **brawl-only cards and heroes** (HearthstoneJSON: set TB / BRAWL, `TB_*` ids — card data, texts in every
  language we use, mechanics) and the premade decks if any;
- **art**: card art of the brawl-only cards and heroes, the brawl's banner/poster picture where available;
  **sounds/voice** of those cards/heroes (the original files where available);
- **how it worked** in detail and **pitfalls**: what is unclear/unknown (hidden mechanics, server-side randomness,
  undocumented rules, cards with scripts we can't infer), what would be hard to implement in our engine, and what
  information is missing.
Store it under the owner's **local** folder `~/ClassicHS-local/brawls/` (Blizzard media: never in git or public
builds): `brawls.json` (one entry per brawl with all fields + the file paths), `cards/` (the TB_* card data +
art), `sounds/`, `posters/`, and a readable report `README.md` (+ an HTML page in the service pages folder, item 23,
with a comment box per brawl). Sources: HearthstoneJSON (all TB cards with their dbfIds), the Hearthstone wikis
(hearthstone.wiki.gg / fandom: "Tavern Brawl" list and each brawl's page), patch notes, the art/sound dumps the
project already uses; record each source per fact. At the end: a summary (how many brawls, repeats, which are fully
documented, which have gaps).

## 33. Every card's text fits, in every language and version, at the largest size that fits

Check **every card of every pack, in every version (texts changed between patches), in all 8 languages**: the name
(on the new ribbon of 0.78.1), the text box, the tribe/type line, the numbers — nothing crosses any border, nothing is
cut, covered or overlapped, everything is readable. And each text uses the **largest size that still fits**: one step
bigger would overflow.

**The owner's decision (2026-12-07):** the client may compute the text sizes **itself at run time**, if it looks right —
the hand-set per-card sizes (`data/card_layout/<lang>.json`, Classic's 534 cards) may be removed; what matters is that
it looks good and is as large as possible for the card's current size. (This replaces the 0.10 rule "no universal
layout algorithm".)
To do:
- One fitting in the client (CardView / CardLayout): for each card it finds the largest name size (on the ribbon) and
  text size with good line breaks that fit the 0.78.1 frame at the card's **current** size (hand, collection, preview,
  board tooltip…), using the real fonts and measuring; cached per card × language × size so it costs nothing per frame.
  Good typography rules: balanced line breaks (no single word alone on the last line where avoidable), keywords kept
  bold, no hyphenation in the middle of short words, minimum readable size.
- Compare it with today's hand-set Classic layouts on review sheets (tools/card_sheets.gd, a service page, item 23):
  if the automatic one looks as good or better, drop the hand-set data and the Card Lab's per-card size editing (or keep
  a per-card override only where the owner marks it on the page).
- A test over **all cards × versions × 8 languages**: nothing overflows any border, nothing is covered, sizes not
  below a readable minimum, and each is the largest that fits (one step bigger would overflow).

## Also noted (smaller, from 0.78.1's reports)

- The Witchwood card back (`gil`) is a bit low in contrast.
- Velen's heal doubling via HEAL_DOUBLE (Crystalsmith Kangor) is not shown in card text yet.
- Cards drawn by "cast when drawn" / `to_hand` don't lower the deck count per step (it catches up at the batch's end).
