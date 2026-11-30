# Pack storage and the big megapack (0.77.0)

How the client and the server keep and read game packs, and what it costs with the megapack
(`packs/eras.cardpack`: 116 MB, 7904 files, 58 versions). Measured on the owner's Mac (M-series, macOS 26) on
2026-11-30: desktop with `godot --headless --path . --script res://tools/pack_bench.gd`, the web build (Godot 4.7.2
web export, single-threaded, no GDExtension) in headless Chrome with `node tools/web_bench.mjs <export folder>`
(the web build runs the same bench under `?bench`). Both install the pack as a downloaded one, then walk what a
player does: the Versions screen, entering a version, its cards, the ready decks, a new deck's classes and
templates, the first deck check, another version.

## What was slow, and why

**Every file read cost ~35 ms (desktop).** `Pack` read files with Godot's `ZIPReader`, which looks for each file
from the start of the zip's directory (minizip's `unzLocateFile`): with 7904 files every read walked thousands of
entries. Reading the 41 ready decks of a version took 1.4–2.7 s, the rules the engine loads for the first deck check
(hundreds of scripts) 4.9 s, entering another version 6 s.

**The web froze for 37 s the first time Classic was entered.** `Packs.set_active` stored the pack's content hash in
the settings; a built-in pack's hash was not known yet, and the browser has no `PackScan` (the native rules
library), so `Pack.content_hash` hashed every file in GDScript through `ZIPReader`: 7904 reads that each walk the
directory, on the page's only thread. The same happened when a server offered a pack with the megapack's rules
(`Packs.find`).

**Installing in the browser: frames of 0.26–1.1 s.** The check runs in a Web Worker, but the 116 MB file written
into `user://` (IndexedDB) is synced by Godot right after it is closed, and again after it is moved into place; the
page stops while the browser copies it (once or twice a few hundred ms). A run took 6–23 s at 11–40 frames a second.

## What changed

- **The zip's own directory, read once.** `Pack` reads the central directory itself when it opens a pack
  (`Pack.zip_entries`) and each file with one seek (`Pack.zip_read`: a stored file as it is, a deflated one inflated
  by Godot as a gzip stream built from the zip's CRC-32 and size). No `ZIPReader` any more.
- **Unpacked on desktop and Android.** After the check and the store, `PackInstall` unpacks the pack in a
  `WorkerThreadPool` task (stage "Unpacking" with its bar in the install box on every screen) into
  `user://packs/<content hash>/`: the files as they are and `.index.json` (written last; a folder without it is no
  unpacked pack). The files' hashes must give the pack's content hash, else the folder is dropped. `Pack` reads from
  the folder from then on; the `.cardpack` stays (sending it to a server or a friend). A folder that lost a file
  switches that pack back to the zip; at the next start `Packs.unpack_all` unpacks it again. Packs installed before
  0.77 are unpacked at the first start of 0.77 in the background, and a built-in pack in the game's builds too (its
  content hash comes out of that, so it is no longer computed when the game is entered). Folders of packs that are
  gone are deleted at the start.
- **The web keeps one zip.** In the browser `user://` lives in memory (Emscripten's file system, saved to
  IndexedDB): an unpacked copy would double the memory a big pack takes (116 MB more) and write 7904 IndexedDB
  entries; the zip read through its directory costs one seek of memory per file. The browser only learns a built-in
  pack's content hash in the background ("Checking", a few ms a frame).
- **The server** unpacks each stored pack once into a folder next to its store (`--store-dir /data/store` ->
  `/data/store-unpacked/<content hash>/`; with S3 `./pack-cache`) when the pack is added and, for packs stored
  before, at the start; the rules of a version are read from there (the manifest, then only that version's files,
  not all 58 versions'), and stay loaded per rules hash as before. Downloads are still the `.cardpack` file.

## Numbers

Desktop (macOS), ms:

| Step | before | after |
|---|---:|---:|
| install in the background: check + store, now + unpack (the longest frame) | 1 815 (162) | 3 801 (80) |
| content hash of the built-in megapack, waiting (only when asked: the unpack learns it) | 1 572 | 756 |
| Versions screen | 248 | 63 |
| entering a version: its cards (CardDb) | 1 100 | 119 |
| the version's ready decks (Decks.ready) | 2 706 | 13 |
| the first deck check (the engine loads the version's rules) | 4 870 | 278 |
| My Decks + the collection (DeckListView) | 132 | 87 |
| another version: enter, cards, ready decks | 6 007 | 76 |

Web (headless Chrome), ms:

| Step | before | after |
|---|---:|---:|
| content hash of the built-in megapack, the page frozen (now in the background, not on entering) | 37 146 | 1 902 |
| install: check + store in the background | 6 220–22 944 | 5 989 |
| the longest frame meanwhile | 348–1 088 | 393 |
| entering a version: its cards | 187 | 115 |
| the version's ready decks | 312 | 3 |
| the first deck check | 825 | 369 |
| My Decks + the collection | 85 | 87 |
| another version: enter, cards, ready decks | 942 | 69 |

The longest web frame left (0.15–0.4 s, once or twice per install) is the browser saving the 116 MB file to
IndexedDB after Godot closes it in `user://`; a pack the browser keeps has to be saved once, so it stays.

Server (the megapack, one older version's rules, cargo `--release`), ms:

| Step | before | after |
|---|---:|---:|
| the first game of a version: read its rules | 223 (zip, every version's rules) + a 116 MB copy of the stored file | 28 (its folder, that version's files) |
| unpacking a stored pack, once (when added, or at the start) | – | 1 872 |
| the engine loads that version's rules (as before) | 26 | 26 |

**With Classic split (after the merge of the media extension packs):** `eras.cardpack` (41.9 MB, 5616 files, the
rules) and `eras-media.cardpack` (74 MB, pictures and music), each installed and unpacked the same way, ms:

| Step | desktop | web |
|---|---:|---:|
| content hash of the built-in Classic (first time; only when asked) | 552 | 1 294 |
| install Classic in the background (the longest frame) | 2 434 (50) | 3 233 (496) |
| install Classic media in the background (the longest frame) | 717 (28) | 3 037 (135) |
| Versions screen | 53 | 23 |
| entering a version: its cards | 110 | 117 |
| the version's ready decks | 4 | 2 |
| the first deck check | 244 | 370 |
| My Decks + the collection | 53 | 91 |
| another version: enter, cards, ready decks | 59 | 61 |
