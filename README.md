# Classic Heroes Showdown (Classic HS)

A fan remake of **Hearthstone Classic** as it was in June 2014, before Naxxramas: all 382 Basic and Classic cards, nine classes, the original tutorial, a bot, and online play with a friend straight from the browser — without a game server.

**▶ Play: https://pycz2.github.io/classichs/** · [Changelog](CHANGELOG.md) · [На русском](#на-русском)

![A match](media/screens/en/match.png)

## Features

- **All 382 cards** with original names, values and mechanics: Secrets, Choose One, Overload, Combo, Enrage, Deathrattle, auras, transformations and more.
- **Training** against a simple bot of any class with a Basic deck, one of ten well-known Classic decks or your own; once loaded, it needs no internet.
- **Online play without a server.** WebRTC connects two players directly — browser, Windows, macOS, Linux or Android, in any mix (the browser's own WebRTC; the [webrtc-native](https://github.com/godotengine/webrtc-native) plugin elsewhere, fetched by `tools/fetch_webrtc.sh`) (public Google STUN; a free public TURN relay when networks block a direct link). One player creates an invite code, the other answers with a code; the codes go through any messenger. Both games run the same deterministic engine in lockstep and check the game state after every move. 75-second turns with a burning fuse.
- **Arena with a friend** (online): the host chooses one deck for the whole Arena or a new deck for every game (optionally players may keep their last deck); each player takes one of three heroes and drafts 30 cards like the 2014 Arena — three cards of one rarity per pick, Rare or better at picks 1, 10, 20 and 30, class cards more often, no limit on copies (normal pick odds 76.5/14/7.5/2 %); both see each other's progress, then play until one has three wins (concede or leave at any stage).
- **Tutorial** like the original: six missions as Jaina against Hogger, Millhouse Manastorm, Lorewalker Cho, King Mukla, Hemet Nesingwary and Illidan Stormrage.
- **Collection and decks:** every card unlocked, unlimited decks saved in the browser, ten well-known Classic decks ready to play, Hearthstone-compatible deck codes (import and export).
- **Deck tracker** (your deck, cards left with the chance to draw each one, what the opponent played) and the **move history** by turns: a tile for every move, hover it to see what it did; the full text history on a click.
- **Debug tools** (a game's Settings): build any position with the mouse (or in JSON) and play it against the bot or for both sides; a test scene for each of the 534 cards and tokens; any card with any effect.
- **8 languages** (English, Русский, Deutsch, Français, Español, Português (Brasil), Italiano, Polski), synthesized sound and music, 6 emotes in the heroes' own words (speech bubbles) and mute, six card backs, animation speed, screen shake toggle, fullscreen.
- **Web app:** the browser version can be installed as an app (PWA); after the first runs the browser keeps the game files, so it starts faster and opens offline; a newly published version loads by itself (no hard reload).
- **Card art:** generated illustrations for every card and hero (see *Card art sets* below); frames, gems and table effects are drawn by code.

| | |
|---|---|
| ![Deck tracker](media/screens/en/tracker.png) | ![History](media/screens/en/history.png) |
| ![Collection](media/screens/en/collection.png) | ![Tutorial](media/screens/en/tutorial.png) |
| ![Online](media/screens/en/online.png) | ![Settings](media/screens/en/settings.png) |
| ![Arena draft](media/screens/en/arena.png) | ![Arena lobby](media/screens/en/lobby.png) |
| ![Mission intro](media/screens/en/intro.png) | ![Debug tools](media/screens/en/debug.png) |

## Game server (experimental)

Besides peer-to-peer play there is an optional game server in Rust (`server/`):
accounts (argon2id passwords), an admin panel at `/admin`, SQLite, casual and ranked
games (the 25 ranks of 2014 and Legend, a hidden MMR, a search window that widens
while you wait), the Arena (12 wins or 3 losses), friends by tag, messages, invites
and blocking. The server keeps the game (the same Rust rules engine): each player gets
only their own view and sends moves, so nobody sees the opponent's hand. Nothing is
hosted: run it yourself.

```sh
cd server
cargo run --release -- admin admin        # once: create the superuser (asks for a password)
cargo run --release                        # listens on 127.0.0.1:7377
```

Then in the game: Play → Server → add a connection (`ws://localhost:7377`) → Open, log in or
register → the server's games; the admin panel is at http://localhost:7377/admin.
Release builds of the server for Windows, Linux and macOS come with every version tag.
Details, security notes and the protocol: [server/README.md](server/README.md) and
[the design](docs/superpowers/specs/2026-10-15-thin-client-design.md).

## Downloads

Every version tag `vX.Y.Z` builds a [GitHub release](https://github.com/pycz2/classichs/releases/latest) with:
Windows (`.zip`: `ClassicHS.exe` with the rules engine `.dll` next to it), Linux (`.AppImage`), macOS (`.zip` with the app, not notarized: right-click → Open the first time),
Android (`.apk`) and the web build (`.zip`). The workflow is `.github/workflows/release.yml`; it runs the tests and
calls `tools/export_all.sh`, which also works locally (`tools/export_all.sh web windows macos linux`).
For a stable Android signature add the secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_USER`,
`ANDROID_KEYSTORE_PASSWORD`; without them each build is signed with a new throwaway key.
To check the three values before you paste them (or to make a new keystore): `python3 tools/android_keystore_check.py`
opens a local page that runs the same checks as the CI and says what to fix.

A whole release, once the version bump is pushed to `main`:

```sh
DEPLOY_HOST=user@host DEPLOY_URL=https://hs.example.com tools/release.sh 0.71.0
tools/release.sh 0.71.0 --dry-run        # only print the steps
tools/release.sh 0.71.0 --from deploy    # resume after a failure (steps: check ci site splash tag release deploy)
```

It waits for the CI run of `HEAD` (and runs failed jobs again when a runner was never acquired), publishes the site,
commits the new splash, tags `vX.Y.Z`, waits for the release build, starts Docker Desktop if needed, deploys the
server (`tools/deploy_server.sh`) and prints a summary with the links. It and the other build scripts print each step
with its time, how it ended and, on a failure, where it stopped and the last lines of the output; the log of each
run is kept in `build/logs/<script>-<UTC time>.log` (`tools/log.sh`). `tools/test_deploy_logs.sh` checks the
deploy's output with stand-ins for ssh, scp, docker, curl and gh.

Only the server, without a release (a fix pushed to `main`):

```sh
DEPLOY_HOST=user@host DEPLOY_URL=https://hs.example.com tools/deploy_server.sh --from-ci            # the head of main
DEPLOY_HOST=user@host DEPLOY_URL=https://hs.example.com tools/deploy_server.sh --from-ci 1a2b3c4    # a given commit on main
```

It waits for the CI run (Release workflow) of that commit on `main`, takes its Linux server and replay viewer (the
artifacts `server-linux-x86_64` and `replay-viewer`) and deploys them as the version `X.Y.Z-<commit>`, e.g.
`0.72.0-1a2b3c4`. The packs on the host stay as they are: packs come only with releases. The rollback is the same
(`classichs-deploy <the other kept version>`). The host's `classichs-deploy` must take such versions: once, run
`tools/deploy_server.sh` with no version and then `sudo bash ~/classichs/setup.sh <domain>` on the host.

## Build and run

You need [Godot 4.7.2](https://godotengine.org/) (standard build, no C#) and its export templates for the web build,
and [Rust](https://rustup.rs/) for the rules engine (built into `rules/bin/`, not committed).

```sh
tools/build_rules.sh           # the rules engine for this machine (+ Android with an NDK, + web)
godot --path .                 # run the game
./run_tests.sh                 # run all tests (headless, in parallel godot processes)
./run_tests.sh -- code_        # only tests whose "file:method" contains the text
./run_tests.sh -j 1            # in one godot process (-j N: N processes; default the cores less 2, or TEST_JOBS)
tools/build_site.sh            # web build + landing page into build/site
tools/build_site.sh --publish  # ... and publish to the gh-pages branch
```

`./run_tests.sh` (`tools/run_tests.py`) first runs `tests/test_smoke.gd` (15 s at most: a hung or broken start
stops the run with a hint), then gives each godot process a share of the tests, balanced by the last full run's
times, and its own `user://` under the OS's data folder (`classichs-tests/<run>/`), so parallel runs never share
files. A process is stopped after `TEST_TIMEOUT` seconds (600) or 200 MB of output (`TEST_MAX_LOG_MB`), naming
the test it was on. The run's folders are removed when all passed, else their paths are printed.
`tools/build_packs.sh` rebuilds only the packs whose sources changed (`tools/pack.py build --if-changed`).

The Rust tests: `cd rust && cargo test --release` and `cd server && cargo test --release` (what the CI runs).
`cargo test` runs the test files one after another; [cargo-nextest](https://nexte.st/) (`brew install cargo-nextest`)
runs every test in its own process, all at once (`server/` on 10 cores: about 12 s instead of 30 s):
`cargo nextest run --release` in `rust/` and in `server/`. It skips doc tests: `cd rust && cargo test --release --doc`.

Other tools: `tools/extract_cards.py` rebuilds `data/cards.json` from HearthstoneJSON; `tools/gen_audio.py` synthesizes `audio/*.wav`.

Audio: every sound and track the game plays is Ogg Opus (`.opus`, 48 kHz, the source's channels), encoded by
`tools/audio_codec.py` (ffmpeg with libopus), the one place for the settings: voice 48 kbit/s, sounds 96, music 128.
The sources stay as they are: the generated WAVs in the repository, the open music's MP3s and the original sounds in
`~/ClassicHS-local` (never in the repository). The `.opus` files have no Godot importer: the client reads them as files.

## Music sets

Play → Direct → a game's details choose its music set (through a server: the server's home, kept
on the server); the sounds are always the generated ones. The client's own screens play one
neutral track, `audio/shell/menu.opus` (from `menu.wav`, `tools/gen_shell_music.py`):

- **Generated** — `audio/*.opus`, encoded from `audio/*.wav`, both made by `tools/gen_audio.py`.
- **Open (CC0)** — `audio/open/*.opus`, tracks by RandomMind from OpenGameArt, public domain (CC0): menu — [Minstrel Dance](https://opengameart.org/content/medieval-minstrel-dance); battle — [The Old Tower Inn](https://opengameart.org/content/medieval-the-old-tower-inn), [King's Feast](https://opengameart.org/content/medieval-kings-feast), [The Bard's Tale](https://opengameart.org/content/medieval-the-bards-tale). `tools/fetch_open_music.py` downloads them (once, into `~/ClassicHS-local/audio-src/open`) and encodes them.

## Card art sets

Every folder in `art/` is a picture set, selectable in Play → Direct → Classic's details → Card art:

- `art/cards/` — illustrations generated with the local Codex CLI (`tools/gen_card_art.py`).
- `art/original/` — the original art from [HearthstoneJSON](https://hearthstonejson.com/docs/images.html) (`tools/fetch_original_art.py`). It belongs to Blizzard, so it stays out of git and out of the published web build: local play only.
- Your own set: create `art/<any name>/` and put pictures named by card id (`CS2_029.jpg`, `VAN_EX1_298.png`, `HERO_08.webp`…). The next build picks the folder up and the set appears in the game's details. Cards without a picture in the set use the drawn art.

## How it is built

| Folder | What is there |
|---|---|
| `rust/engine/` | The rules engine in Rust: every rule and card, the bot, the Arena draft, deck rules, tutorial missions; a JSON API. The same crate runs in the game server, in the game through GDExtension (`rust/godot`, desktop and Android) and in the browser as WebAssembly (`rust/wasm` + `web/rules.js`). See [its README](rust/engine/README.md) and [the design](docs/superpowers/specs/2026-10-15-thin-client-design.md). |
| `game/` | `Rules` (the bridge to the engine), `GameView` (the game as the table draws it), the match controller, decks and deck codes, the active pack's tutorial (`Missions`, `Tutorial`: its missions, intro pages and hints come from the pack's `tutorial.json`, docs/packs/format.md §12), settings, locale, sound, deck tracker. |
| `net/` | Transport (WebRTC data channel), signalling codes, session protocol (hello, start, actions with state hashes, emotes). |
| `ui/` | All screens, built in code; procedural art. |
| `tests/` | GDScript tests of the screens, flows, network protocols and helpers (through the engine). The rules are tested in Rust (`cd rust && cargo test`). |
| `site/` | The GitHub Pages landing page. |
| `docs/superpowers/` | Design specs and implementation plans with the decisions taken. |

## На русском

Фанатский ремейк Hearthstone Classic (июнь 2014): все 382 карты, девять классов, обучение как в оригинале, тренировка с ботом и игра с другом по сети прямо в браузере без игрового сервера — обычная или Арена (драфт как в 2014 году, до трёх побед) — коды подключения передаются через любой мессенджер. Коллекция, колоды и коды колод, дектрекер, история ходов, инструменты отладки, 8 языков, музыка, звуки и эмоции. Играть: **https://pycz2.github.io/classichs/**

![Матч](media/screens/ru/match.png)

## Legal

Classic HS is a non-commercial fan project and is not affiliated with or endorsed by Blizzard Entertainment. Hearthstone and the card names and texts are trademarks and property of Blizzard Entertainment, Inc. Card data comes from [HearthstoneJSON](https://hearthstonejson.com/). The original card art belongs to Blizzard Entertainment. The code is under the [MIT License](LICENSE). The `.opus` decoder in the rules engine library is libopus 1.3.1 (translated to Rust as the `unsafe-libopus` crate) with the `ogg` crate, both under the BSD 3-Clause License: [rules/LICENSE.opus](rules/LICENSE.opus), shipped with every build. The colour emoji in players' messages come from [Twemoji](https://github.com/twitter/twemoji) (Copyright 2019 Twitter, Inc and other contributors, [CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/)) as the font Twemoji Mozilla v0.7.0 by Mozilla, unchanged: [fonts/TwemojiMozilla-LICENSE.md](fonts/TwemojiMozilla-LICENSE.md).
