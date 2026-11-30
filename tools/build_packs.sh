#!/bin/sh
# Builds every pack source packs/<name>/ (docs/packs/format.md; the .cardpack files are not in git):
# - the two games the game ships, Classic (packs/eras, the megapack) and Neon, into packs/<name>.cardpack (res://packs,
#   read by game/packs.gd; the exports, the release files and the server's image take them); a recipe's `media`
#   (docs/packs/format.md §14) writes its media extensions next to it: Classic's base packs/eras.cardpack (rules, our
#   generated sounds and music) and packs/eras-media.cardpack (the card art, the eras' backgrounds, the open music);
# - the packs whose recipe says "bundle_in_client": false (Classic 2014, Naxxramas and the later expansions: the
#   megapack's bases, for tests and tools) into build/packs/<name>.cardpack: not in the game's builds, not released.
set -e
cd "$(dirname "$0")/.."
. tools/log.sh
log_init build_packs "$PWD" nofile
log_step "Building the packs (packs/*/)"
mkdir -p build/packs
touch build/.gdignore
# A pack newer than everything it is built from is left as it is (pack.py build --if-changed); the packs build at once.
pids=""
for src in packs/*/; do
	name=$(basename "$src")
	[ -f "packs/$name/manifest.json" ] || continue
	out=packs other=build/packs
	[ "$(python3 tools/pack.py bundled "packs/$name")" = yes ] || { out=build/packs other=packs; }
	rm -f "$other/$name.cardpack"  # (built into the other folder before)
	(log=$(python3 tools/pack.py build --if-changed "packs/$name" -o "$out/$name.cardpack" 2>&1) \
		|| { printf '%s\n' "$log" >&2; echo "tools/build_packs.sh: packs/$name does not build" >&2; exit 1; }
		case $log in *"up to date"*) log_info "$name: up to date" ;; *) log_info "$name: built, $(log_fsize "$out/$name.cardpack")" ;; esac) &
	pids="$pids $!"
done
fail=0
for p in $pids; do wait "$p" || fail=1; done
[ $fail = 0 ] || log_fail "a pack does not build (its errors are above)"
# The schemas and vocabularies the client's pack tools check with (game/pack_check.gd; docs/ is not in the game).
mkdir -p packs/schema
cp docs/packs/schema/*.json packs/schema/
