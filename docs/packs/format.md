# The `.cardpack` game pack format (format 1)

A game pack is everything that makes a card game a particular game: its rules,
champions, cards and their logic, the names of its mechanics, texts in every
language, art (several sets), sounds, music, voice lines, ranks, timers and
modes. The engine (`rust/engine`) knows only neutral mechanics; a pack names
them and fills them with content. Decisions: `docs/superpowers/plans/2026-10-16-game-packs.md`
(D6–D9, D16–D19).

Related pages: [rules.md](rules.md) (`rules.json`), [cards.md](cards.md)
(`cards.json`, locales, layout), [fx.md](fx.md) (visual effects), [lua.md](lua.md)
(the Lua subset of card scripts), [api.md](api.md) (the engine API and hooks of card scripts);
§11 below: the interface theme (`ui/theme.json`); §12: the tutorial (`tutorial.json`) and scene effects; §13: a pack
with versions; §14: media extension packs (a game's pictures, sounds and music in packs of their own). Machine-readable: [schema/](schema/) (JSON Schemas,
the engine vocabulary `keywords.json`, the effect catalog `fx.json`).
Tool: `tools/pack.py` (build, check, info, hash; see the end of this page).

## 1. Layout

A pack is a zip file with the extension `.cardpack`. Nothing else may be in it.

```
manifest.json            who and what: id, version, names, locales, art/sound/music sets, rules_hash
rules.json               limits, start, bot, fatigue, timers, classes, races, rarities, sets, mechanics, modes, ranked
cards.json               every card: stats, keywords, champion powers, script references, fx
scripts/*.lua            card logic (api.md); any depth below scripts/; scripts/README.md allowed
locales/<lang>.json      every player-facing text in one language (cards, mechanics, classes, ranks, missions, voice…)
layout/<lang>.json       optional: hand-tuned card text layout
art/<set>/<card id>.jpg|png|webp     one folder per art set
art/<set>/framing.json               optional: where each picture sits in its card's window (§7)
sounds/<set>/<name>.opus|ogg|wav|mp3 one folder per sound set (+ .md credits)
music/<set>/<name>.opus|ogg|wav|mp3  one folder per music set (+ .md credits)
voice/<lang>/…                       optional recorded voice lines (.opus|ogg|wav|mp3)
ui/<name>.png|jpg|webp               optional pictures: logo, card back, rank emblems, the theme's crest; by name the
                                     client also shows ui/menu (the game's menu and screen backdrops), ui/board (the
                                     game board), ui/library (collection), ui/result_victory|result_defeat|result_draw
                                     (the result screen), ui/tile (the game's tile in the game library, drawn as it
                                     is: 5:2, 750x300; tools/pack_tile.py draws one); without them the client's own
                                     backdrop, no result picture, a tile of ui/menu with the name over it
ui/theme.json                        optional: the look of the interface (§11)
ui/fonts/<name>.ttf|otf              optional: the theme's fonts, with their licences (.txt|.md)
decks/<name>.json        ready decks
missions/<n>.json        tutorial or story missions (data; their scripts live in scripts/)
tutorial.json            optional: the tutorial (§12): its missions in order, intro pages, unlock rule, hints
README.md, CREDITS.md, LICENSE.txt   optional, at the top
versions/<id>/…          a pack with versions (§13): each version's rules files, texts, layout, decks and tutorial
```

Rules for paths (checked by `tools/pack.py check`, and the client and server must
refuse a pack that breaks them):

- Only the folders above; only the listed extensions in each; `art/`, `sounds/`,
  `music/` hold files one level down (`art/<set>/<file>`), `locales/`, `layout/`,
  `decks/`, `missions/`, `ui/` hold files right in them; the one sub-folder is
  `ui/fonts/` (`.ttf`, `.otf`, `.txt`, `.md`), the one JSON file in `ui/` is `theme.json`, and the one JSON
  file in an art set is `framing.json`.
- Each path segment matches `[A-Za-z0-9_][A-Za-z0-9_.-]*`: no `..`, no absolute
  paths, no `\`, no hidden files (leading dot), at most 200 characters.
- No symbolic links, no encrypted entries, no file twice.
- Godot `.import` files and `.godot/` never go into a pack.
- Art of a card is named by its id: `art/generated/VAN_CS2_029.jpg`.

### Size limits

| What | Limit |
|---|---|
| The `.cardpack` file | 1 GiB |
| All files unpacked | 2 GiB |
| Number of files | 50 000 |
| One file | 16 MiB |
| One picture | 2 MiB |
| Rules part (`rules.json`, `cards.json`, `missions/`, `scripts/`) unpacked | 8 MiB (of each version, §13; all the versions together 256 MiB) |
| Text part (`locales/`, `layout/`) unpacked | 32 MiB (of each version) |
| Unpacked / packed size of one entry | ≤ 200 (zip bombs) |

The Lua limits (steps, depth, table and string size) are in `lua.md` (D5).

## 2. `manifest.json`

| Field | Type | Meaning |
|---|---|---|
| `format` | int, `1` | Format version. An engine refuses a format it does not know. |
| `id` | string `^[a-z0-9][a-z0-9._-]{0,63}$` | Stable id of the pack (`classic-2014`). |
| `version` | `"X.Y.Z"` | For people; the hashes identify the content. |
| `engine` | `"X.Y.Z"` | The lowest game/engine version that can run it. |
| `name`, `description` | `{lang: text}` | Shown in the pack list. |
| `authors` | [string] | |
| `license` | string | Free text: who owns what. |
| `redistributable` | bool | The author allows passing the pack to other players (P2P and server). Without it the pack is only compared by hash. |
| `default_locale` | lang | Fallback language; must be in `locales`. |
| `locales` | [lang] | Languages the pack has; each has `locales/<lang>.json`. Lang: `en`, `ru`, `pt_BR` (Godot style). |
| `art_sets`, `sound_sets`, `music_sets` | [{`id`, `name`?, `default`?, `local`?}] | One entry per folder of `art/`, `sounds/`, `music/`. At most one `default`. `local: true` = added by `--art-set`, `--sound-set` or `--music-set`, never distributed. |
| `card_back`, `logo` | `"ui/<file>"` or null | Optional pictures; null = the client's own. |
| `set_marks` | `{<set>[:<rarity>]: {icon: "ui/<file>"}}` | Optional: each card shows its set's icon faintly behind its text and its set's name beside the big card (the packs after Classic; Classic has none). A key `<set>:<rarity>` wins for that rarity (`VANILLA:FREE` = Basic). The names are `locales/<lang>.json` `sets` under the same keys; the collection filters by them. |
| `colors` | `{classes: {id: "rrggbb"}, rarities: {id: "rrggbb"}}` | Frame and gem colours. |
| `fx` | [name] | Written by the build: every effect name and element the cards use (the client can tell what it lacks). |
| `rules_hash` | 64 hex | Written by the build; `check` recomputes it. A pack with versions: the default version's. |
| `versions`, `default_version` | §13 | A pack with versions: the list of its versions and the one played without a choice. |
| `kind` | `"game"` or `"media"` | Optional: `"media"` is a media extension of the pack `extends` names (§14; its own schema). |

The manifest is not part of `rules_hash`, so names, colours and art sets never
split players.

## 3. Hashes

Both hashes are SHA-256, lowercase hex, computed over the files, not over the zip
bytes (deflate output differs between zlib versions; the file list does not).

**`rules_hash`** — what changes how the game plays. Games, replays, servers and
online matching use it (D8). Two packs with the same `rules_hash` play the same
game even if their art, texts or sounds differ.

1. Files: `rules.json`, `cards.json`, `missions/*.json`, `scripts/**/*.lua`. Nothing else.
2. Each JSON file is parsed strictly (UTF-8, no BOM, duplicate keys and
   `NaN`/`Infinity` are errors; fractions are errors) and re-written canonically:
   object keys sorted by Unicode code point, no whitespace, separators `,` and `:`,
   strings in UTF-8 with only `"` `\` and U+0000–U+001F escaped (`\b \f \n \r \t`,
   others as `\u00xx` lowercase), integers in plain decimal, `true` `false` `null`.
   This is what Python's `json.dumps(v, ensure_ascii=False, sort_keys=True,
   separators=(",", ":"))` and Rust `serde_json::to_string` of a sorted map write.
3. In `cards.json`, before step 2, the presentation fields `fx`, `sounds`, `voice`
   of every card are removed.
4. Each `.lua` file: a leading UTF-8 BOM is dropped, `\r\n` and `\r` become `\n`.
5. `rules_hash = SHA-256("cardpack-rules/1\n" + Σ (path + ":" + hex(SHA-256(normalized bytes)) + "\n"))`
   over the files of step 1 sorted by the UTF-8 bytes of their path.

**`content_hash`** — the identity of the whole pack, for caches, downloads and
P2P transfer (`user://packs/<content_hash>.cardpack`, D9):

`content_hash = SHA-256("cardpack-content/1\n" + Σ (path + ":" + hex(SHA-256(raw bytes)) + "\n"))`
over every file in the zip (directory entries ignored), sorted the same way.

(Deviation from D8, which said "SHA-256 of the whole zip": the per-file form gives
the same value for the same files whatever zip writer made them, and a receiver
can check it after unpacking.)

A deterministic build (`tools/pack.py build`) also writes byte-identical zips for
the same input: entries sorted by path, time 1980-01-01 00:00, mode 0644,
pictures and `.opus`/`.ogg`/`.mp3` stored, everything else deflated at level 9.

## 4. Mechanics: the engine vocabulary and pack names

The engine has its own neutral names ([schema/keywords.json](schema/keywords.json)).
A pack names each mechanic its cards use and maps it to an engine id in
`rules.json`:

```json
"mechanics": {"TAUNT": {"engine": "GUARD"}, "CHARGE": {"engine": "HASTE"}}
```

Players see the pack's words, from `locales/<lang>.json`:

```json
"mechanics": {"TAUNT": {"name": "Провокация", "tip": "Враги обязаны атаковать существ с «Провокацией»."}}
```

A card lists pack names in `keywords` (`["TAUNT"]`). The engine works with engine
ids and writes **pack names** into snapshots, events and the state hash (D7), so
the Classic pack, which keeps today's names, keeps today's state hashes and the
7833 recorded games stay its parity test. The zone that holds traps is named
after the pack's `TRAP` mechanic (`SECRET` in Classic). An engine id the pack
does not map is written as the engine id.

| Engine id | Kind | What it does | Classic name |
|---|---|---|---|
| `GUARD` | keyword | Enemies must attack it first | `TAUNT` |
| `HASTE` | keyword | Can attack at once | `CHARGE` |
| `BARRIER` | keyword | Prevents the first damage, then breaks | `DIVINE_SHIELD` |
| `DOUBLE_ATTACK` | keyword | Two attacks a turn | `WINDFURY` |
| `STEALTH` | keyword | Can't be attacked or targeted until it attacks | `STEALTH` |
| `SPELLPROOF` | keyword | Can't be targeted by spells and powers | `ELUSIVE` |
| `FOE_SPELLPROOF` | keyword | Can't be targeted by the opponent's spells and powers (its own player's can). Silence takes it. Only in a pack that names it | — (Kobolds & Catacombs: `CANT_BE_TARGETED_BY_OPPONENTS`, Shimmering Courser) |
| `CANT_ATTACK` | keyword | Can't attack | `CANT_ATTACK` |
| `QUICK` | keyword | Can attack minions (not champions) the turn it comes into play or under a new player's control (with `HASTE`: anything); Silence takes it. Only in a pack that names it | — (The Witchwood: `RUSH`) |
| `CANT_ATTACK_HEROES` | keyword | Can attack only minions (a forced redirect still may hit a champion) | — (The Grand Tournament: `CANNOT_ATTACK_HEROES`, Icehowl); a weapon's keeps its champion off champions too |
| `UNLIMITED_ATTACKS` | keyword | Any number of attacks a turn; a weapon's: its champion's (One Night in Karazhan: Fool's Bane) | — (One Night in Karazhan: `UNLIMITED_ATTACKS`) |
| `IMMUNE` | keyword | Takes no damage | `IMMUNE` |
| `POISON` | keyword | Destroys any minion it damages | — (Naxxramas: `POISONOUS`, Maexxna) |
| `SPELL_POWER` | keyword | +N spell damage (card field `spell_power`) | `SPELLPOWER` |
| `MANA_LOCK` | keyword | Locks N mana next turn (card field `mana_lock`) | `OVERLOAD` |
| `TRAP` | keyword | Hidden spell that fires on an event | `SECRET` |
| `TASK` | keyword | A spell that, played, waits in its player's trap zone in sight of both players while its hooks count toward a goal, then gives its reward (its scripts); one at a time, within `limits.secrets`; a deck's task cards start in the opening hand; not a trap (`g.traps` leaves it out, `g.tasks` lists it), never made at random (`g.collectible` leaves it out) | — (Journey to Un'Goro: `QUEST`) |
| `LIFESTEAL` | keyword | The damage it deals also restores that much Health to its owner's champion, Armor's share and a hit on several targets (one heal each; with `behaviour.lifesteal_one_heal` one heal for all a hook dealt, rules.md) too; a champion's weapon's when it attacks; healing that is damage (HEAL_IS_DAMAGE) hurts the champion once, without Lifesteal again. Silence takes it. Only in a pack that names it | — (Knights of the Frozen Throne: `LIFESTEAL`; Mistress of Pain, Wickerflame Burnbristle) |
| `FUSE` | keyword | A minion played from the hand directly left of a friendly minion of its own race (or of the pack's `every_race`; not DORMANT) fuses into it instead of coming into play: it is played (the `play` event, with `fused`: that minion; no `summon`), that minion gets an enchantment with its Attack and Health, its hooks (a Deathrattle, a trigger) and its `fuse` id, its hook enchantments and its keywords but FUSE; it goes to the graveyard (logs `fuse`; `g.fused`, `g.fuse`). Silence and a transform take it all. A full board: it can't be played. Only in a pack that names it | — (The Boomsday Project: `MODULAR`, Magnetic) |
| `TWINSPELL` | keyword | A spell that, cast, gives its player its card `<id>ts` (the copy without the keyword, at its printed cost; nothing if the pack has no such card, or the hand is full): played from the hand, at the place it was played from, before the `play` event's hooks ("whenever you cast a spell": Gadgetzan Auctioneer then draws onto a full hand) and even when countered; cast by an effect (`g.cast`, `g.cast_random`), at the right end (an `add_to_hand` event). Only in a pack that names it | — (Rise of Shadows: `TWINSPELL`, eight spells with their `ts` cards) |
| `DORMANT` | keyword | A minion that only holds its place on the board: no target, attacker or defender, takes no damage, can't be destroyed, in no list of minions or characters (`g.minions`, `g.all_chars`, …); its own hooks still run, `g.transform` wakes it | — (Journey to Un'Goro: `UNTOUCHABLE`, Sherazin's seed, Nether Portal) |
| `ON_PLAY` | hook | Effect when played from hand | `BATTLECRY` |
| `ON_DEATH` | hook | Effect when it dies | `DEATHRATTLE` |
| `COMBO` | hook | Bonus if a card was played before it this turn | `COMBO` |
| `CHOICE` | hook | Pick one of two effects | `CHOOSE_ONE` |
| `WOUNDED` | hook | Bonus while damaged | `ENRAGED` |
| `ON_POWER` | hook | Effect after its owner uses the champion's power (an `on` hook on `hero_power`) | — (The Grand Tournament: `INSPIRE`) |
| `FREEZE`, `SILENCE`, `COUNTER` | marker | The card freezes / silences / counters (the effect is its hook) | same |
| `GROWING_SUMMON` | marker | The card summons a token that grows each time its player summons one (its hook; the count `g.add_count`) | — (Mean Streets of Gadgetzan: `JADE_GOLEM`) |
| `ADAPT` | marker | The card offers its player three of a list of upgrades for minions (its hook; only that player sees them) | — (Journey to Un'Goro: `ADAPT`) |
| `SUMMON_FROM_DECK` | marker | The card summons a random matching minion of its player's deck at the right end (its hook: `g.summon_entity`; no Battlecry) | — (Kobolds & Catacombs: `RECRUIT`) |
| `REPEATABLE` | marker | Played from the hand, the card gives its player a new copy of itself that goes away at the end of the turn (the pack's player hooks; the copy is `GHOSTLY`) | — (The Witchwood: `ECHO`) |
| `AT_GAME_START` | marker | The card does something from its player's deck when the game starts (the pack's player hooks: `game_start`) | — (The Witchwood: `START_OF_GAME`; Prince Malchezaar since patch 11.0) |
| `CAST_WHEN_DRAWN` | marker | The card casts itself when its player draws it (its `hand.draw` hook), then that player draws another | — (Kobolds & Catacombs: `TOPDECK`) |
| `OFFER` | marker | The card offers its player a choice of cards (`g.create`, `g.request_choice`: only that player sees them) | — (The League of Explorers: `DISCOVER`) |
| `AURA`, `TRIGGER`, `ADJACENT` | marker | Client hints | `AURA`, `TRIGGER_VISUAL`, `ADJACENT_BUFF` |
| `SPELL_SCALED`, `NO_SPELL_POWER` | marker | Spell power changes / does not change its numbers | `AFFECTED_BY_SPELL_POWER`, `ImmuneToSpellpower` |
| `FROZEN`, `FROZEN_THIS_TURN`, `EXHAUSTED`, `ATTACKS`, `ARMOR`, `DURABILITY`, `USED`, `LOCKED`, `GUARDED`, `TO_DESTROY`, `DIED_POS`, `HEAL_IS_DAMAGE` | state | Tags the engine sets during a game | same |
| `POWER_MULTIPLIER` | state | Doubles spell and power damage and healing (aura tag) | `DOUBLE_HEAL_DAMAGE` |
| `POWER_DOUBLE` | state | Doubles its owner's power damage and healing (not spells'), once per count (aura tag on the champion; `g.hp_dmg`, `g.heal_amt`). Only in a pack that names it | — (The Witchwood: `HERO_POWER_DOUBLE`, Clockwork Automaton) |
| `HEAL_DOUBLE` | state | Doubles every heal its owner's cards and powers do, Lifesteal too (healing turned into damage by HEAL_IS_DAMAGE too), once per count (aura tag on the champion). Only in a pack that names it | — (The Boomsday Project: `HEALING_DOUBLE`, Crystalsmith Kangor) |
| `DOUBLE_TRAP` | state | Its owner's traps run their `secret.effect` twice when they trigger (aura tag on the champion, read as the trap triggers; two sources: still twice; not a trap's `now` hook) | — (Rise of Shadows: `DOUBLE_SECRET`, Commander Rhyssa) |
| `DOUBLE_SUMMON` | state | Each minion a card's effect summons onto its owner's side (`g.summon`, `g.summon_right`, `g.summon_entity`: a Battlecry, a spell, a Deathrattle, a trigger, a Recruit, the opponent's card too; not a minion played from the hand, not the champion's power) comes with a copy of it as it is when the hook ends, right of it; twice as many again per count, two sources: four (aura tag on the champion) | — (Rise of Shadows: Khadgar) |
| `DOUBLE_ON_DEATH` | state | Its owner's minions run their death hooks twice (aura tag on the champion; not while its source dies with them) | — (Naxxramas: `DOUBLE_DEATHRATTLE`, Baron Rivendare) |
| `DOUBLE_ON_PLAY` | state | Its owner's Battlecries (`ON_PLAY` hooks; not a Combo or a Choose One) run twice, on the same target, with no death phase between (aura tag on the champion, or the champion's own tag a script gives, read as the Battlecry starts) | — (The League of Explorers: `DOUBLE_BATTLECRY`, Brann Bronzebeard; Kobolds & Catacombs: Murmuring Elemental's own tag for its player's next Battlecry this turn) |
| `BOTH_CHOICES` | state | Its owner's CHOICE cards have both effects: one play with `choice` 2, the first option's target (else the second's), then the card's `both` hook or the two options' effects in card order (aura tag on the champion) | — (Whispers of the Old Gods: `CHOOSE_BOTH`, Fandral Staghelm) |
| `RANDOM_TARGETS` | state | Its owner's chosen targets become random ones: a card played, the power used and an attack go to a random one of their valid targets (an attack: any enemy character, past Taunt and Stealth; the chosen one may come again; logs `retarget`). An aura tag on the champion; only in a pack that names it | — (Mean Streets of Gadgetzan: `RANDOM_TARGETS`, Mayor Noggenfogger) |
| `DOUBLE_TURN_END` | state | The `turn_end` hooks of its owner's entities (cards and enchantments; not the player hooks) run once more, at the end of either player's turn (an aura count on the champion). Only in a pack that names it | — (Knights of the Frozen Throne: `EXTRA_END_TURN_EFFECT`, Drakkari Enchanter) |
| `PLAYED_COST` | state | The mana a card cost when it was played from the hand (Sorcerer's Apprentice, Preparation, Loatheb counted); written only by a pack that names it | — (Goblins vs Gnomes: `PLAYED_COST`, Gazlowe) |
| `TASK_PROGRESS`, `TASK_GOAL` | state | A task's count and goal: its scripts keep them, clients show them ("2/4") and the bots weigh them | — (Journey to Un'Goro: `QUEST_PROGRESS`, `QUEST_PROGRESS_TOTAL`) |
| `DIED_TURN` | state | The turn a minion died; written only by a pack that names it (a new tag would change Classic's recorded states) | — (Naxxramas: `DIED_TURN`, Kel'Thuzad) |
| `POWER_DAMAGE` | state | Added to its owner's power damage before `POWER_MULTIPLIER` (aura tag on the champion, a count: `g.hp_dmg`) | — (The Grand Tournament: `HEROPOWER_DAMAGE`, Fallen Hero) |
| `DOUBLE_COMBO` | state | Its owner's minions' Combos run twice, on the same target, with no death phase between, as `DOUBLE_ON_PLAY`'s Battlecries (aura tag on the champion); only in a pack that names it | — (Rastakhan's Rumble: Spirit of the Shark) |
| `POWER_ADJACENT` | state | Its owner's power also hits the minions left and right of a minion target, taken before the effect, one after the other, each as the power's target (aura tag on the champion); only in a pack that names it | — (Rastakhan's Rumble: Spirit of the Dragonhawk) |
| `POWER_USES`, `POWERS_USED` | state | Uses of the power this turn (on the power) and of any power this game (on the champion, kept by a new one); written only by a pack that names them | — (The Grand Tournament: `HEROPOWER_ACTIVATIONS_THIS_TURN`, Garrison Commander; `NUM_TIMES_HERO_POWER_USED_THIS_GAME`, Frost Giant) |

Kinds: *keyword* — a tag a card carries from its data and the engine reads;
*hook* — the card has a hook of that kind (shown to players, no tag); *marker* —
for the client only; *state* — set by the engine, not by card data. Silence
removes the keywords marked `silenced` in `keywords.json` (and the card's
hooks). Card types: `MINION`, `SPELL`, `WEAPON`, `CHAMPION` (a hero), `POWER`
(a champion's power). Zones: `DECK`, `HAND`, `PLAY`, `TRAP`, `GRAVEYARD`, `SETASIDE`.

`check` refuses a mechanic whose `engine` is not in the vocabulary and a card
keyword the pack does not map. It warns when a keyword or hook a card uses has no
name or tip in the default language.

## 5. Classes, races, rarities, sets, champions

All in `rules.json` ([rules.md](rules.md)); their player names in
`locales/<lang>.json` (`classes`, `races`, `rarities`, `sets`).

- `classes`: `{id, champion?, neutral?, playable?}`. A class with a `champion`
  can be played; its champion is a `CHAMPION` card of that class. One or more
  classes are `neutral` (their cards go into every deck). `playable: false` marks
  classes of special cards only (Classic: `DREAM`, `DEMONHUNTER`).
- A **champion** is a card of type `CHAMPION` with `health` and a `power`: the id
  of a `POWER` card (its cost and hook are the power's). `default_power` in
  `rules.json` serves champions without one.
- A **hero card** is a collectible `CHAMPION` of a mode's sets (Knights of the Frozen Throne's Death Knights): it goes
  into decks and the Arena, and it is played from the hand for its `cost`. Played, its `play` event (kind `champion`)
  comes first; then it becomes its player's champion in the old one's place: the Health and maximum Health stay, the
  old champion's Armor, buffs, "this turn" tags and attacks made this turn stay (a new champion does not get its weapon
  swing back), Frozen goes; it gains its `armor` (card field) and its `power` replaces the power (a fresh one, usable
  this turn); then its Battlecry (`battlecry` hook, a Choose One's options, Brann Bronzebeard twice). The weapon, the
  Secrets and the hand stay. The client shows its portrait, name and power on the table and the Armor on the card.
- `races`: the tribe ids a minion may have (`race` in a card).
- `rarities`: `{id, tier}`; `tier` is one of `common`, `rare`, `epic`,
  `legendary` (arena offers, frames). Cards without rarity count as
  `no_rarity_tier`.
- `sets`: every `set` a card may name. Which sets are playable is per mode.

## 6. Locales and layout

`locales/<lang>.json` holds every text a player sees ([cards.md](cards.md) §2):
`cards` (`name`, `text`), `mechanics` (`name`, `tip`), `classes`, `races`,
`rarities`, `sets` (a set's name, or `<set>:<rarity>`'s: Classic's `VANILLA:FREE` is "Basic"), `ranks` (`"25"` … `"1"`, `"0"` = Legend), `decks`,
`missions` (`name`, `intro`, `lines`, `reward_line`), `hints`, `tutorial` (the texts of
`tutorial.json`, §12), `voice`
(card id → `{greetings, attack, play, death, …}`), `ui` (the pack's own UI
strings). Lookup: the player's language → `default_locale` → the id.
Every card must have a name in the default locale.

`layout/<lang>.json` (optional) is the hand-tuned text layout the Classic client
already has: card id → `{name: font size, text: font size, lines: [rich lines],
valign: "top", dy}`. Without it the client lays text out itself.

## 7. Art, sounds, music, voice

Audio files are `.opus` (preferred: Ogg Opus at 48 kHz), `.ogg` (Ogg Vorbis), `.wav` or `.mp3`.

- `art/<set>/<card id>.<jpg|png|webp>`, 512 px recommended, ≤ 2 MiB. A card
  without a picture in the chosen set takes the one of the pack's default set, else the client
  draws its procedural art. A pack stands alone: it never takes pictures (or anything else) from
  another installed pack. The packs after Naxxramas carry their base's pictures (Classic's sets,
  by reference through `base`) and none of their own new cards: those get the procedural art.
- `art/<set>/framing.json` (optional, `schema/framing.schema.json`): where a picture sits in every window it is
  drawn in (the card in the hand, the minion's oval on the board, the hero's portrait, the hero power's circle,
  the history, the icons, the replays). `{"<card id>": {"x": 0.1, "y": -0.05, "zoom": 1.35}}`: without it the
  square picture covers the window, its side the window's longer side (`side`), centred; `zoom` (0.5–3, default
  1) multiplies that side, `x` and `y` (−1…1, default 0) move the picture's centre by that part of `side`, right
  and down (of the side before the zoom, so the same numbers fit every window's shape). Where the picture does not
  reach the window's edge, its edge pixels are stretched. These windows may have a framing of their own, an
  object of the same `x`, `y`, `zoom` in the card's entry: `deck_row` (the card's row in a deck list: the deck
  editor, the deck tracker, the arena draft), `hero` (the hero's portrait on the board, in the lobby, the tutorial
  and the replays), `history` (the card's tile in the match's history and in its pop-up), `list` (a hero's band in
  the rows and tiles of decks: the list of decks, the deck choice, the hero choice of training, the tournaments'
  and the server's deck tiles), `avatar` (a player's round picture: chats, friends, the match's name plates,
  brackets) and `ladder` (a player's picture in the Scoreboard's rows): `{"HERO_08": {"zoom": 1.2, "list":
  {"y": 0.15}, "hero": {"y": -0.1, "zoom": 1.4}}}`. A window without its entry takes the card's general values;
  `list` without one takes `deck_row`'s (a hero's band was framed as a deck row before 0.79), `ladder` takes
  `avatar`'s; a card's row or a hero's band framed by neither shows the band it always showed (the whole width of
  the picture at 45 % of its height, a hero's at 30 %).
  It lives in the pack that carries the pictures (a media extension's `art/<set>/framing.json` for its own
  pictures), and the client reads it from the pack the picture comes from. Only the cards whose picture is moved
  are in it; it is not a rules file (`rules_hash` stays). A player's own folder (`art/<folder>/`, the client's picture sets) may
  have one too. `tools/pack.py` takes a folder's `framing.json` along with its pictures (a `copy` step to `art/`,
  a base pack's own `art/<set>/`, an `--art-set`), several folders of one set add up (a later one wins for a
  card). The owner frames the pictures in a local page (`~/ClassicHS-local/pages/art-framing/`), and
  `tools/apply_framing.py art-framing.json` writes its export into each set's folders (the repo's, and the
  local `~/ClassicHS-local/<pack>/art` of the `-custom-art` packs).
- `sounds/<set>/<name>`: event sounds by name (Classic: `play_card`, `attack`,
  `damage`, `death`, `hero_power`, `turn_start`, `heal`, `armor`, `equip`,
  `secret`, `freeze`, `shield`, `spell`, `trigger`, `hit_big`, `victory`,
  `defeat`, `click`; the client also plays `draw`, `summon` (a minion lands), `spell_<element>` and
  `hit_<element>` (a spell's cast and impact by its `fx.element`) when the set has them). A card's own
  sounds: what its `sounds` field names for a slot, else the set's file `<card id>_<slot>`, all optional:
  `play` when a minion or weapon comes into play, a spell, Secret, Quest or hero card is played, a hero
  power is used; `attack` as the attacker leaps (the set's `attack` is the blow when it lands); `death` at
  its death step (a weapon's: when it breaks or is destroyed); `aim` loops while the player aims with it
  (a targeted spell, a hero power, a Battlecry; only one's own aiming); `missile` as its bolt flies to the
  target (once a step); `hit`, `hit_2`, `hit_3` … the impact of its effect (a spell's, a hero power's, a
  minion's, a weapon's): its hits one after another (Arcane Missiles) take them in turn; `trigger` when its
  effect goes off (a trigger, a Deathrattle, a Battlecry; not a spell's or a hero power's); `reveal` a Secret
  revealed (else its `trigger`); `complete` a Quest done; `progress` a Quest's progress goes up; `choose` a
  Choose One or Discover it opens (one's own); `music` (a legendary's play music, Hearthstone's stinger)
  when it is played from the hand: at the sound effects volume (heard with the music off), the music ducks
  under it, its voice line plays as well.
  A card without its own sound for a moment gets the event's sound as before.
  A sound the chosen set lacks comes from the pack's default set.
- `music/<set>/<name>`: `menu`, `battle_1` … `battle_N` (a shuffled playlist). Optional, taken only from the
  chosen set (without one, the music that plays goes on): `mulligan` (loops during the mulligan, then the
  battle playlist starts), `victory` and `defeat` (played once when the result shows, in place of the battle
  music; the event sounds `victory`/`defeat` play as well), `arena` (loops on the Arena's screens).
- `voice/<lang>/<card id>_<kind>.<opus|ogg|wav|mp3>`: optional recordings of the voice
  lines whose words are in `locales/<lang>.json` `voice` (the player's language, else the
  default one). Minions and weapons: `play` (as it lands), `attack` (as it leaps), `death`, `trigger`
  (with its `trigger` sound, as its effect goes off).
  Heroes: `start` (the game begins), the emotes `greetings`, `well_played`, `thanks`, `wow`, `oops`,
  `threaten`, `time` (the rope starts burning), `error_need_mana`, `error_play`,
  `error_minion_attacked`, `error_i_attacked`, `error_summon_sickness`, `error_need_weapon`,
  `error_generic` (what the player tried can't be done), and `sorry`, `concede`, `thinking1`–`3`,
  `low_cards`, `no_cards`, `error_hand_full`, `error_full_minions`, `error_stealth`,
  `error_target`, `error_taunt` (kept for later). A card's `voice` field names whose lines it speaks.
- Local sets (`tools/pack.py build … --art-set mine=path`, `--sound-set mine=path`, `--music-set mine=path`) are marked
  `local: true`, local recordings (`--voice path`, a folder of `<lang>/<card id>_<kind>.opus`) come
  with `voice/LOCAL.md`; they must never be uploaded or sent; the original Blizzard art
  (`art/original`) is refused by the tool. An `--art-set`/`--sound-set`/`--music-set` id given twice takes both folders (a later
  one wins), `--voice` may come several times. The owner's local packs take them from
  `tools/fetch_set_assets.py --set <classic|naxx|gvg|…>` (pictures as 256 px WebP, sounds and voice mono at a low bit
  rate, a legendary's play music) into `~/ClassicHS-local/<set>/`, and `--build` makes
  `~/ClassicHS-local/<set>-custom-art.cardpack` with the pictures, sounds and voice of every level of its chain
  (`--art-set custom=` once per level; the files stay outside git), and the music set `original`
  (`tools/fetch_original_music.py`: the game's own tracks, `<set>/music/`) of the nearest level that has one.

## 8. Decks and missions

`decks/<name>.json`: `{name, champion, cards: [ids], code?, arena?, description?}`. `check`
validates every deck by the pack's rules (size, class, copies by rarity, the
mode's sets, collectible). File names sort the list (`01_…`). They are the game's deck
templates: a player's list starts empty, and a new deck (a class, then "From a template")
may start as a copy of one; the client shows its name (the locales' `decks.<file name>`
term, else `name`), its mana curve and `description` (a short text, at most 300
characters: one string or `{lang: text}`). The server's trial game plays the first two.

`missions/<n>.json`: a scripted game against a boss:

| Field | Meaning |
|---|---|
| `id` | Mission number (1-based). |
| `champion`, `boss`, `boss_power` | The player's champion, the boss (a `CHAMPION`) and its power. |
| `powers_locked` | Both powers can't be used. |
| `boss_guarded` | The boss can't be attacked while it has minions. |
| `end_turn_block` | `{while_can_play, while_can_attack}`: the player can't end the turn while a card can be played / a minion can attack. |
| `player` | `{mana, hand, deck}`: starting mana crystals, hand, deck **top card first**. |
| `boss_deck` | Top card first. |
| `mulligan` | false: no mulligan. |
| `reward` | A card shown after a win. |
| `hints` | Hint keys, in order; texts in `locales/<lang>.json` `hints`. |
| `script` | `scripts/<file>.lua#<name>`: a named hook set the player's champion gets at the start (an enchantment), or null. Classic missions 1–2: `ench:tutorial_guard`, the champion can't drop below 1 health. |

Missions are in `rules_hash` (they define decks and rules); their texts are not. Which missions
form the tutorial, in what order, and what the player is shown around them is `tutorial.json` (§12).

## 9. Card scripts

`cards.json` points a card at its logic: `"script": "scripts/mage.lua#VAN_CS2_029"`.
A script file returns a table of cards with hooks; `scripts/lib.lua` (optional)
holds shared helpers, visible to the other files as the global `lib`. A version's own scripts
(`scripts/version/*.lua`, §13) load after all the others, and a key one of them defines replaces the others' hook
set of that name: a card's hooks (whatever its `script` names) or an `ench:` set (elsewhere a key defined twice is an
error). The
language subset is in [lua.md](lua.md); the engine API (`g`), the hooks and the
events in [api.md](api.md). A card without a script has no hooks (vanilla
minion, weapon, …). Keys of a script table that are not card ids name hook sets
for enchantments (`"ench:nightmare"`).

The engine (`rust/engine`) loads a pack with the API op `load_pack` (the
`.cardpack` bytes as base64, or a path on native hosts) and plays it with
`new {pack: <rules_hash>, …}`; without `pack` it plays its built-in Classic
ruleset, made at build time from `packs/classic` (rust/engine/README.md).

## 10. Build recipes and `tools/pack.py`

A pack source is a folder with the pack's own files (`manifest.json`,
`rules.json`, `decks/`, `missions/`, `scripts/`, …). Optional extras:

- `locales/<lang>.json` in the source: hand-written texts; they win over
  generated ones (a deep merge where the source fills first).
- `recipe.json`: `{root, steps}` — data gathered from elsewhere at build time.
  `root` is relative to the source folder. Steps:

| `do` | Fields | What it adds |
|---|---|---|
| `copy` | `from`, `to`, `files` (globs), `except` | Files of one folder (not recursive; `.import` skipped). |
| `hsjson` | `from`, `patch`, `texts`, `locales` (lang → HS locale), `rename` (type map) | `cards.json` from HearthstoneJSON data and card names/texts; `patch` (`<name>.patch.json`, card id → fields, relative to the source folder) adds or overrides fields such as `power` and `fx` (`null` removes one). `from`, `patch` and `texts` may be lists: the cards of every file; patches in order, a later one wins for a field it names (Naxxramas: Classic's patch, then its own); `texts` (card id → `{name?, text?}` in HS locales) replace HearthstoneJSON's. |
| `locales` | `from` (a folder of `<lang>.json`), `sections` | Another pack's hand-written texts of these sections, under this pack's own (Naxxramas takes Classic's `classes`, `races`, `mechanics`, …). |
| `keywords` | `from` | Mechanic names and tips (`{NAME: {name: {lang}, text: {lang}}}`). |
| `voice` | `from` | Voice line texts (`{card: {kind: {lang: text}}}`). |
| `translate` | `from` (folder of `<lang>.json`: English → text), `sections` | Fills those sections of other languages from the default language's strings. |
| `rank_names` | | A rank whose emblem is a card is named after that card. |

`recipe.json`, `*.patch.json` and `*.texts.json` are not copied into the pack.

**A pack built on another** (Naxxramas on Classic, GvG on Naxxramas, … to any depth): `recipe.json` names its
`base`, the base pack's source folder relative to this one. The build then runs every step of the base's recipe
(and of its base, recursively), except the base's `copy` steps whose `to` matches a glob of `skip`
(Naxxramas skips Classic's `layout`; the pictures stay: a pack stands alone). The pack's own `hsjson` step adds to the
base's one: its `from` data, its `patch` and its `texts` come after the base's, in order (a later patch wins for a
field it names); its other steps follow the base's. The base's own files `scripts/**/*.lua`, `ui/fonts/*`, the
pictures of its own cards (`art/<set>/*`: Naxxramas's) and its set marks (`ui/set_*.png`) and
its own texts (the sections `classes`, `races`, `rarities`, `mechanics`, `ranks`, `cards`, `sets` of its
`locales/<lang>.json`) come along under the pack's own (the pack's file or text wins, then the nearer base's). So a
new set needs only its folder: `recipe.json` (`base`, `skip`, one `hsjson` step with its data from
`tools/extract_cards.py --set <name>` and its `*.texts.json` of the release day), `cards.patch.json`, `scripts/`,
`decks/`, `locales/` (its sets' names, its texts), `manifest.json`, `rules.json`, `ui/` (its backgrounds:
`tools/pack_backgrounds.py`). Example: packs/naxx/recipe.json.

`"bundle_in_client": false` in `recipe.json`: the game's builds (web, desktop, Android) do not carry the pack.
`tools/build_packs.sh` writes it to `build/packs/` instead of `packs/`; the release has it as a file
(`ClassicHS-<version>-<pack>.cardpack`) and the server bundles it (`server/Dockerfile`, `tools/deploy_server.sh`):
players download it from a server or install the file. The expansions after Naxxramas are such packs
(`tools/pack.py bundled <src>` says yes or no). `tools/build_packs.sh` builds the packs at once and leaves a pack as
it is when it is newer than all it is built from (`build --if-changed`: its folder, its bases' folders, the files and
folders its recipe's steps name, the schemas, `tools/pack.py`).

```sh
tools/pack.py build packs/classic -o build/packs/classic.cardpack [--art-set mine=art/custom]
    [--sound-set original=~/ClassicHS-local/sounds/classic/set] [--music-set mine=~/music] [--voice ~/ClassicHS-local/sounds/classic/voice]
tools/pack.py check build/packs/classic.cardpack     # exit 1 on any error
tools/pack.py info  build/packs/classic.cardpack     # sizes, counts, hashes
tools/pack.py hash  build/packs/classic.cardpack     # rules_hash, content_hash
python3 -m unittest tools/test_pack.py
```

`build` writes `fx` and `rules_hash` into the manifest, runs every check and
writes the zip only when there are no errors. `check` validates the files against
the schemas in `schema/` (a small subset of JSON Schema: `type`, `enum`, `const`,
`pattern`, `minimum`/`maximum`, `minLength`/`maxLength`, `minItems`/`maxItems`,
`uniqueItems`, `properties`, `required`, `additionalProperties`,
`propertyNames`, `items`, `anyOf`, local `$ref`) and the cross references:
classes, rarities, races, sets and mechanics of every card; mechanics → engine
vocabulary; champions → `POWER` cards; `default_power` (a `POWER` card; the engine needs it whenever the pack has champions); scripts exist; art/sound/music folders ↔
manifest; every locale file present and every card named in the default one;
decks legal; mission cards exist; emblems exist; `rules_hash` current; `ui/theme.json`
against `schema/theme.schema.json` and the fonts and pictures it names present; `tutorial.json`
against `schema/tutorial.schema.json` and its cross references (§12).

The game has the same build and check inside (*Games → Pack tools*, `game/pack_check.gd`, `ui/pack_tools.gd`):
a source folder (or a `.zip` of it, or a `.cardpack`) is built without its `recipe.json` steps, checked as
`check` does, loaded into the engine and played by bots with its ready decks (as `tools/pack_try.gd`); what it
cannot check is listed in `site/dev/en/testing.md` §3. It reads the schemas from `res://packs/schema/`
(`tools/build_packs.sh` copies `schema/` there).

## 11. UI theme (`ui/theme.json`)

An optional file that styles the interface inside the game (its menu, collection, table…):
buttons, panels, headings, text, fields, popups, the End Turn button, mana crystals, rarity
gems and the menu's title. The client's own screens (the main menu, Play, the settings, the game
library, the connections, a server's home) never take a pack's look: they have the client's
neutral one (dark slate, flat buttons, Alegreya, a backdrop made in code), and so does a pack
without this file. Every key is optional; a missing one keeps the client's value. The client
reads it when the game is entered and restyles every open screen at once (no restart).
Classic's (`packs/classic/ui/theme.json`) is its tavern look. Presentation only: not in `rules_hash`. Schema:
[schema/theme.schema.json](schema/theme.schema.json). Colours are `"rrggbb"` or
`"rrggbbaa"` (lowercase hex).

| Key | Meaning |
|---|---|
| `about` | Free text for people. |
| `colors.text`, `colors.muted` | Interface text, secondary text. |
| `colors.accent` | Headings, titles, highlights, focused fields, slider fill (Classic's gold). |
| `colors.table` | Behind the screens' pictures. |
| `colors.panel`, `colors.panel_border` | Fill (alpha for translucent glass) and rim of panels, popups, fields and menus. |
| `colors.backdrop` | Tint of the screen backdrops (`ui/menu`, `ui/library`). |
| `colors.button`, `button_hover`, `button_pressed`, `button_disabled` | Button fills (styles `flat`, `neon`). |
| `colors.button_border` | Button rim (lighter under the mouse). |
| `colors.button_text`, `button_text_hover`, `button_text_pressed`, `button_text_disabled` | Button labels. |
| `colors.outline`, `outline_size` | The dark edge around interface text (0–8 px). |
| `colors.danger`, `colors.ok` | Errors and confirmations. |
| `button.style` | `wood` (Classic's tavern: wooden planks, dark wood panels in gold rims, Classic's own colours where the screens draw them, headings in the body font), `flat` (flat boxes), `neon` (flat boxes that glow). |
| `button.radius`, `button.border` | Corner radius and rim width in px. |
| `button.glow`, `glow_size`, `glow_hover`, `glow_hover_size` | `neon`: the soft light around a button, and under the mouse. |
| `button.texture`, `button.texture_margin` | A 9-slice picture in `ui/` for every button (tinted for hover, pressed, disabled); wins over `style`. |
| `panel.radius`, `panel.border`, `panel.glow`, `panel.glow_size` | Panels: corners, rim width, the glow around them. |
| `panel.texture`, `panel.texture_margin` | A 9-slice picture in `ui/` for popups, tooltips and plain panels (the frames screens draw stay flat). |
| `fonts.title`, `fonts.body` | `ui/fonts/<file>.ttf|otf`: headings and the game's name (its menu's title; its tile in the library without `ui/tile`); all other interface text (default: the client's Alegreya, bold for titles). A variable font with a `wght` axis gets the weights the interface asks for. It must cover every language of the pack (Latin with diacritics, Cyrillic…). Card texts keep the client's own font (the card layout is measured with it). |
| `end_turn.button`, `border`, `text`, `ready`, `ready_border` | End Turn while moves are left and when none are (default: the button colours and `ok`). |
| `mana` | The mana crystals of the game screen. |
| `rarities` | `{rarity id: colour}`: the rarity gems; wins over `manifest.json` `colors.rarities`. |
| `menu.shade`, `menu.particles` | The game's menu: a tint over its picture, and a scene effect by name (§12): `embers` (Classic), `rain` (streaks in the accent colours), `snow` or `none`. |
| `menu.crest` | A picture in `ui/` drawn above the game's name in the menu, the name in embossed gold letters with a sweeping shine (Classic: `ui/crest.png`, its gold dragon). A `logo` in the manifest wins over it; without either the name is plain, in the title font and the accent colour. |

Fonts must allow redistribution (SIL OFL, Apache…); put their licence next to them
(`ui/fonts/<Name>-OFL.txt`). Classic (`packs/classic/ui/`): the tavern's colours, `wood`
buttons, embers, Alegreya SC for its name under `ui/crest.png`, and its pictures
`ui/menu`, `ui/library`, `ui/board`, `ui/result_*`. Neonfall (`packs/neon/ui/`): dark glass
panels with thin cyan rims, glowing magenta-rimmed buttons, Tektur for titles and
Exo 2 for text (both OFL, subset to Latin, Latin Extended-A and Cyrillic).

In the client: `ui/palette.gd` loads the theme over the client's own (`Palette.SHELL_THEME`;
`Palette.UI`, `TEXT`, `ATTACK`, `MUTED`, `DANGER`, `OK`, `Palette.ui()` maps Classic's interface
colours to the theme's roles, so screens that pass Classic's colours restyle by themselves; `wood`
keeps them), `ui/fonts.gd` builds the one Godot `Theme` from it and refills it in place when the
look changes; `Packs.look()` is the styling pack (none in the client's own screens).

## 12. Tutorial (`tutorial.json`) and scene effects

An optional file at the top of the pack. With it the game shows a Tutorial (only for this pack);
without it there is none, even if the pack has `missions/`. Presentation only: not in
`rules_hash` (the missions it names are). Schema: [schema/tutorial.schema.json](schema/tutorial.schema.json).
Two full examples: Classic's (`packs/classic/tutorial.json`: six missions, fourteen hints) and
Neonfall's (`packs/neon/tutorial.json`: six missions, twenty hints; its bosses are `CHAMPION` cards of
the pack in the `token` set, the last one plays a starter deck, and every page and line is in eight languages).

| Key | Meaning |
|---|---|
| `about` | Free text for people. |
| `unlock` | `in_order` (default): the first mission is open, each next one after the previous is won. `all`: every mission is open. |
| `effect` | A scene effect behind the mission list (below). |
| `missions` | `[{id, intro?, effect?}]` in the order the tutorial plays them. `id` names `missions/<id>.json` (its boss, decks, rules, `reward`, `hints`). `intro`: the pages shown before the mission (none: it starts at once). `effect`: a scene effect over the mission's board. |
| `hints` | `{hint key: [condition, …]}`: when a hint a mission lists may show (any condition holds). Each hint shows once, on the player's turn, after the mission's intro line, in the order of the mission's `hints`. |

**Texts.** Every text in the file is a key into `locales/<lang>.json` `tutorial` (keys
`[a-z0-9_.]`, e.g. `"minion_card.title"`). A mission's words are in `missions."<id>"`: `intro` (the
first line on the board), `lines.start` / `lines.hurt` (the boss at half health) / `lines.defeat`, and
`reward_line` (under the reward card after a win). Hint words are in `hints."<key>"`. The client
looks a text up in the player's language, then the pack's default language. `check`: a text missing
in the default language is an error (`lines`, `reward_line`: a warning); missing in another
language, a warning.

**A page** `{title, text, effect?, items}`: a title on top, the text at the bottom, the items on a
1280×720 stage. Items (points are `[x, y]` in stage pixels):

| Item | Draws |
|---|---|
| `{"card": id, "at": [x, y], "scale": 2}` | A card (`CardView`, 120×170 at scale 1). |
| `{"hero": id, "at": [x, y], "health": 30}` | A `CHAMPION`'s portrait in an oval centred on `at`, with its health. |
| `{"mana": n, "at": [x, y]}` | A mana bar with n crystals. |
| `{"picture": "ui/<file>", "at": [x, y], "size": [w, h]}` | A picture of the pack (any image file in it). |
| `{"note": key, "box": [x, y, w, h], "to": …}` | A note in a box; with `to`, an arrow from the box's side to a point `[x, y]` or to a part of a card of the page, `{"card": i, "part": p}`: the i-th `card` item before the note (from 0), part `cost`, `attack`, `health` (the arrow stops at the gem's edge), `text`, `text_l`, `text_r` (the text box's middle, left and right edges) or `top`. |
| `{"attack": [[x1, y1], [x2, y2]], "blocked": false}` | A red attack arrow; `blocked` crosses it out. |
| `{"big": "-2", "at": [x, y], "color": "ff6b6b"}` | A big outlined word or number (not translated: numbers, `Zzz`). |

**Hint conditions** `{"if": …}`: `always`; `can_play`, `can_attack`, `can_use_power` (the player has
such a legal move); `only_end_turn` (on the player's turn, nothing but End Turn is left); `mana`
with `at_least` (the player's mana crystals); `in_hand` with `cards` and/or `keyword` (a card in the
player's hand that is one of `cards` and has the mechanic `keyword`, a pack name); `on_board` (the
same for a minion on either side; `keyword` is a tag it has); `enemy_minions`; `enemy_weapon`.

**Scene effects.** The client has a few effects it plays over a whole screen by name; the pack
says which and where: `effect` of `tutorial.json` (the mission list), of a page (an intro page), of
a mission (its board), and `ui/theme.json` `menu.particles` (the menu, a name only). A value is a
name or an object:

| Effect | Looks |
|---|---|
| `embers` | Sparks drifting up from the bottom (Classic's menu). |
| `rain` | Thin fast streaks falling at a slant, in the theme's accent colours (Neonfall's menu). |
| `snow` | Soft flakes drifting down and sideways. |
| `none` (or null) | Nothing. |

`{"effect": name, "intensity": 0.1–3 (1 = normal: how many particles), "colors": ["rrggbb", …] (1–4,
replace the effect's own colours)}`. `check` refuses an unknown name. Effects run only while
animations are on.

```json
{
  "unlock": "in_order",
  "effect": "embers",
  "missions": [
    {"id": 1, "effect": {"effect": "rain", "intensity": 0.6, "colors": ["9ec5ff"]}, "intro": [
      {"title": "minion_card.title", "text": "minion_card.text", "items": [
        {"card": "VAN_CS2_172", "at": [520, 150], "scale": 2},
        {"note": "minion_card.cost", "box": [130, 136, 320, 100], "to": {"card": 0, "part": "cost"}},
        {"hero": "HERO_08", "at": [1050, 300], "health": 30}
      ]}
    ]}
  ],
  "hints": {"play": [{"if": "can_play"}], "taunt": [{"if": "in_hand", "keyword": "TAUNT"}, {"if": "on_board", "keyword": "TAUNT"}]}
}
```

with `locales/en.json`:

```json
{
  "tutorial": {"minion_card.title": "A minion card", "minion_card.text": "Every card costs Mana to play.",
    "minion_card.cost": "Mana cost: what it takes to play the card"},
  "missions": {"1": {"intro": "Play minions and attack Hogger!",
    "lines": {"start": "Grrr!", "hurt": "Rrraaagh!", "defeat": "Nooo..."}, "reward_line": "Oh yeah!"}},
  "hints": {"play": "Click a card in your hand to play it.", "taunt": "Minions with Taunt must be attacked first."}
}
```

`check` also verifies: every mission of the list has its `missions/<id>.json` and comes once; the
cards and champions of the pages exist (`hero` is a `CHAMPION`); pictures are in the pack; a note's
`{"card": i}` names a card before it; every hint a mission lists has a rule here and a text; the
cards of the conditions exist (an unknown `keyword`: a warning). A pack with `missions/` but no
`tutorial.json` gets a warning (no tutorial shows).

In the client: `Pack.has_tutorial()`, `Pack.tutorial()`, `Pack.text(path)` (game/pack.gd);
`Missions` (game/missions.gd: the active pack's mission ids, order, texts), `Progress` (won missions per
pack in `user://tutorial.json`), `Tutorial` (game/tutorial.gd: hints and boss lines in a game),
`TutorialView` / `TutorialIntro` (ui/: the list and the intro pages), `SceneFx` (ui/scene_fx.gd: the effects).

## 13. A pack with versions

One pack may hold several versions of its game: Classic (Hearthstone 2014–2019: `packs/eras`, id `hs-eras`) has one per game
version, from the launch to Rise of Shadows. Design: `docs/superpowers/specs/2026-11-26-megapack-design.md`.

- `manifest.json` lists them, oldest first, and names the default one (a client without a version choice plays it):

  ```json
  "versions": [{"id": "6485", "build": 6485, "patch": "1.2.0.6485", "date": "2014-09-22", "era": "naxx",
                "name": {"en": "Leeroy Jenkins and Starving Buzzard nerfed", "ru": "…"}, "dir": "versions/6485",
                "formats": ["standard"], "rules_hash": "<this version's rules_hash>"}],
  "default_version": "6485"
  ```

  `id`, `dir` (`versions/<id>`) and `rules_hash` are required; `era` is the era's pack folder (`classic`, `naxx`, …);
  `formats` is `["standard"]` or `["standard", "wild"]`.
- `versions/<id>/` holds that version's own files as a one-version pack has them at its top: `rules.json`,
  `cards.json`, `scripts/`, `missions/`, `locales/`, `layout/`, `decks/`, `tutorial.json`. Everything outside
  `versions/` is shared: pictures, sounds, music, voice, `ui/`.
- A version's look: its optional `files` maps a path in its view to a shared file stored once, e.g.
  `{"ui/board.jpg": "ui/eras/naxx/board.jpg"}` (its era's menu, library and board pictures, result screens,
  `theme.json`). `ui/eras/<era>/` holds the pictures and `theme.json` of an era that differ from the top's. Every
  picture, sound and font is in a pack with versions once (`check` refuses the same bytes at two paths): the builder
  keeps the first path and the manifest's top-level `files` names it for the others (`{"art/custom/AT_036t.webp":
  "art/custom/AT_035t.webp"}`); every reader (`linked` in tools/pack.py, `version_view` in pack.rs, `Pack.open`) sees
  the file at both paths.
- An era's card back: `ui/back_<era>.webp` (a shared file, the card's shape, 360x510). A version offers the backs
  of its own era and of every era before it in `versions` (the client's settings; ui/card_backs.gd).
- **The view** of a version: the shared files and the files of `versions/<id>/` moved to the top, the shared files of
  its `files` at their places, with the manifest's `rules_hash` set to that version's. The engine, the client and the server read a view as a one-version pack. A
  version's `rules_hash` is §3's over its view; the manifest's `rules_hash` is the default version's; `content_hash`
  is over the whole zip's files.
- The top holds the default version's files too, so a client or server that knows no versions opens the pack as its
  default version.
- `check` checks the paths (a file in `versions/` is a version's own file, of a version the manifest lists), that the
  top is the default version, then every version's view as a one-version pack (its errors and warnings start with
  `version <id>:`). The rules and text limits apply to each version.

In the tools: `tools/pack.py` `version_ids(files)`, `version_view(files, id)` (`info` prints each version's rules
hash); `rust/engine/src/pack.rs` `versions(files)`, `version_view(files, id)`. The client: `Pack.versions()`,
`Pack.default_version()`, `Pack.version_view(id)` (a Pack whose `version_id` is the id; `whole()` is its pack),
`Packs.active()` (the view of the chosen version), `Packs.version(p)`, `Packs.set_version(p, id)` (kept per pack id
in the settings' `pack_versions`), `Packs.is_active(p)`.

**Building one** (`packs/eras/recipe.json`; how to add a version: `packs/eras/README.md`): the recipe lists the
versions (`id`, `patch`, `date`, `era`, `name`, `formats`) and `default_version`. Each version is an existing pack's
build (its patch's `base`) changed by `versions/<id>/patch.json`: card fields (`cards`), new cards (`add`,
HearthstoneJSON objects), cards taken out (`remove`), `rules.json` `behaviour` flags, new `sets` (a card given before its set came out), names and texts in every
language of the pack; `versions/<id>/scripts/*.lua` become the version's `scripts/version/`, `versions/<id>/decks/*.json` join its decks, and
`packs/eras/formats.json` gives each version the Standard/Wild sets (`rules.json` `formats`, docs/packs/rules.md) and
the Arena pool of its time. The shared files are
every base pack's (the default version's base first), with the pack source's own files (`manifest.json`, `ui/`) over
them; the manifest takes what the source leaves out (languages, colours…) from the default version's base pack, and
the art, sound and music sets and set marks of all of them.


## 14. Media extension packs

A game's pictures, sounds, music and looks may come in packs of their own: a **base pack** carries the rules and a
small default look (Classic: the rules of every version, our generated sounds and music, its theme, set marks and tile;
the client draws the cards and its own backdrops), and **media extensions** made for it carry the rest. A player
installs a base and any extensions for it (a file, a server, another player); the game's art, sound and music choice
(the library, a server's game list, the settings) offers the sets of the base and of every installed extension.
Deleting an extension takes its sets away; a base alone plays with its own look. Design:
`docs/superpowers/specs/2026-11-30-ladder-extensions-storage.md` §2.

- An extension is a `.cardpack` whose `manifest.json` has `"kind": "media"` and `"extends": "<the base pack's id>"`
  (schema: [schema/media.schema.json](schema/media.schema.json)). A game's manifest has no `kind` (or `"game"`).
- It holds only media: `art/<set>/`, `sounds/<set>/`, `music/<set>/`, `voice/`, `ui/` (pictures, `ui/eras/<era>/`,
  fonts) and `README.md`, `CREDITS.md`, `LICENSE.txt`; no `rules.json`, `cards.json`, `scripts/`, `missions/`,
  `locales/`, `layout/`, `decks/`, `tutorial.json` or `versions/`. It has no `rules_hash`: it never changes how the
  game plays, so it never splits players (each plays with the looks he has).
- `art_sets`, `sound_sets`, `music_sets` as a game's (§2), for its folders; a set id must not be one of its base's.
  `files` as §13 (each picture, sound and font stored once). `redistributable` as a game's.
- `versions` (optional): `{"from": "<version id>", "to": "<version id>"}` of its base (format §13; either end may be
  left out): the versions it is made for. A version outside it does not see it.
- `looks` (optional): `{"<era>": {"ui/board.jpg": "ui/eras/naxx/board.jpg", …}}`: the look of the base's versions of
  that era (their manifest `era`): a path in the version's view -> the extension's file: `ui/` pictures and
  `theme.json`, and music tracks (`"music/original/battle_1.opus": "music/original/naxx_battle_1.opus"`: the era's
  own music in place of a music set's). A key may also be a version id of the base: that version's own look, over its
  era's (the voice, sounds and pictures of its time: `{"22611": {"voice/en/CFM_637_play.opus":
  "voice/en/CFM_637_play.v-22611.opus"}}`; any media path; the empty path `""`: that version has none of that file).
- A rank's emblem: `ui/rank_<n>.webp` (`n` 1 … 50, 0 = Legend), when a pack or an extension has it, is drawn whole in
  place of the rules' `emblem` (docs/packs/rules.md); the client draws the number on ranks 1–25.
- **A match** of a version draws its board at random from the boards of the version's era and every earlier era (a new
  one each match), and goes round the battle tracks of those eras in a shuffled circle, never the same track twice in
  a row (the client's `Packs.board`, `Sound.playlist`); the menu, mulligan, Arena and result tracks are its own era's.
- **What a game sees** (the client's `Pack`, `tools/pack.py` `with_media`): of a version, the first extension's file
  its `looks` of the version's era names; else the base's own file (a version's view, §13); else the file of the first
  extension that has it (built-in extensions first, then by when they came). So Classic's versions look like their
  expansions with `hs-eras-media`, and like Classic's own default without it.
- A base never needs an extension, and an extension never copies its base's files.

**Building one.** A pack source's `recipe.json` may take extensions out of the pack it builds:

```json
"media": [{"name": "eras-media", "manifest": "media/eras-media.json",
           "take": ["art/*", "music/open/*", "ui/eras/*.jpg", "ui/menu.jpg", "ui/board.jpg", "ui/library.jpg", "ui/result_*.jpg"]}]
```

`take` are globs of the built pack's media paths (a set goes whole, never a rules file); those files leave the pack
with their sets and the versions' looks that name them (a version's `files` -> the extension's `looks` of its era);
`manifest` is the extension's own manifest (id, names, licence; the builder adds `kind` and `extends`). `tools/pack.py
build packs/eras -o packs/eras.cardpack` writes `packs/eras-media.cardpack` next to it and checks it against the
base. A local one from the builder's own folders (never distributed: its sets are `local`, `redistributable` false):

```sh
tools/pack.py media packs/eras.cardpack -o ~/mine.cardpack --id my.classic.media --name "My pictures" \
    [--art-set custom=~/pics] [--sound-set original=~/sounds] [--music-set original=~/music] [--voice ~/voice] \
    [--era-music naxx=~/naxx-music …]   # an era's own tracks: <set>/<era>_<track>, named in looks.<era>
    [--era-battles 1] [--music-kbps 88]
    [--media ~/extra …]               # a folder laid out as the pack's media paths (ui/rank_30.webp, voice/en/…)
    [--media ..22611=~/old …]         # the same, for those versions only (FROM..TO, an end may be left out):
                                      # stored as <name>.v-22611.<ext>, named in looks.<version id>; an empty file: none
tools/pack.py check ~/mine.cardpack --base packs/eras.cardpack    # an extension against its base
```

Its music is stored once per piece: tracks with the same bytes, or the same audio in another encode (a coarse
fingerprint: ffmpeg decodes them to mono 2 kHz, their loudness every 0.1 s and their length are compared), keep the
first (the music set's own, then the eras' in their order) and the others' paths link to it (`files`). `--era-battles
N`: an era's look keeps N battle tracks of its own (`battle_1` … `N` -> `<era>_battle_<i>`): the first that neither the
music set's battle tracks nor another era's have (else one no era before it took); an era without one plays the set's.
`--music-kbps K` encodes the music again at K kbit/s (Opus; a track already near it stays as it is).

(`tools/fetch_set_assets.py --set eras --build` makes the owner's `~/ClassicHS-local/classic-blizzard-media.cardpack`
this way.) `check` refuses a rule, text or deck file, a missing or wrong `extends`, a look that is not in it, a picture,
sound or font twice; with `--base`: a base that is an extension, a set id of the base, a version the base does not
have, a file with the same bytes as the base's (a picture of no card of the base: a warning).

**Servers** host extensions as packs (a player's upload and the admin's): one is taken only when the server has its
base game; the `packs` list gives it with `"extends": "<base id>"` and no `rules_hash`; clients download it as a pack
(`GET /packs/<content_hash>.cardpack`) and list it under its game. The engine: `pack::media_base(files)`.
