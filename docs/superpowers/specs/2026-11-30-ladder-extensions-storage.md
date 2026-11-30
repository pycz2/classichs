# 0.77.0: public ladder and tags, media extension packs, unpacked storage, the report button — the owner's request (2026-11-30)

## 1. Public ladder, tags instead of names
- A public ladder per game version and mode (rank, stars, place; Legend with its number), in the game and in the admin
  panel; a Top 100 Legend list; everyone sees it.
- The account name (login) is private: other players never see it (lobby, matches, chats, tournaments, friends,
  replays, ladders, spectating). What others see is the player's **tag**, which he sets himself (any text within the
  limits; unique per sub-server if needed for search; a player without a tag gets one generated, he can change it).
  The admin panel shows both.
- An **Arena ladder** for every version too (the owner, 2026-11-30): players ranked by average wins per finished run (at
  least 5 runs), then the best run, 12-win runs and runs played; a Top 100; tags only; in the game and the admin panel.

## 2. Media extension packs
- A **base pack** carries the rules and a default look that is ours and small: procedural/vector pictures (the client's
  drawn art), default sounds and music. Classic = the megapack's rules (all versions) + this default look.
- A **media extension pack** is made for one base pack (manifest `extends: <base pack id>`, optional version range): it
  carries only media — art sets, sound sets, music sets, voice, backgrounds/ui looks — and no rules. Several can be
  installed for one base.
- The player installs a base and any extensions for it; when entering a game (locally or on a server) he picks the
  look: which art set, sounds, music (the existing art/sound/music set choice, now fed by the installed extensions).
- A server can host a base and its extensions; clients see and download them from the server and choose them there.
- Media stays stored once per pack; an extension never copies the base's files. The owner's local Blizzard media
  (~/ClassicHS-local, eras-custom-art today) becomes a local extension pack for Classic (no copy of the rules).
- The public release ships Classic (base) + our generated media extension(s) + Neon.

## 3. Unpacked storage, no hangs
- Installing a pack (client): download/import, check and **unpack** in a worker thread (web: a Web Worker or chunked
  per frame), with the stages and a progress bar on every screen; the pack file is kept, and its unpacked files are
  stored in a fast form for the client (Godot reads files directly; pictures/sounds ready to load) — the game never
  reads the zip at play time.
- The server unpacks a stored pack once into a cache (disk and/or memory: rules per version parsed once, files served
  fast) instead of reading the zip on every request.
- Find and fix the web client's hang on the big megapack and the long pause when opening the decks to add (decks of a
  version) — measure first.

## 4. The report button
- "Report a problem" becomes an icon button next to the Friends button (our own drawn icon for a complaint), visible on
  every screen, in and out of the match; the unread badge stays on it.
