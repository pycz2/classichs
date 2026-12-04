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

## Also noted (smaller, from 0.78.1's reports)

- The Witchwood card back (`gil`) is a bit low in contrast.
- Velen's heal doubling via HEAL_DOUBLE (Crystalsmith Kangor) is not shown in card text yet.
- Cards drawn by "cast when drawn" / `to_hand` don't lower the deck count per step (it catches up at the batch's end).
