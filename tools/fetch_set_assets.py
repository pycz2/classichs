#!/usr/bin/env python3
"""A set's Blizzard art and sounds for the owner's LOCAL packs, and those packs (never for git, never for a
distributed pack: they belong to Blizzard Entertainment).

Usage: python3 tools/fetch_set_assets.py --set gvg [--out ~/ClassicHS-local] [--only art|sounds|music] [--no-ru]
       python3 tools/fetch_set_assets.py --set gvg --build      the local pack ~/ClassicHS-local/<set>-custom-art.cardpack
       python3 tools/fetch_set_assets.py --set eras --build     Classic's (packs/eras): a local media extension
                                                                 ~/ClassicHS-local/classic-blizzard-media.cardpack

Sets: classic, naxx and the later ones of tools/extract_cards.py SETS (gvg, brm, tgt, loe, og, kara, msg, ungoro,
icc, loot, gil, boom). Result in <out>/<set>/:
  art/<card id>.webp     256x256 like art/custom, WebP: the set's cards and tokens from HearthstoneJSON
                         (art.hearthstonejson.com/v1/256x/<id>.jpg); classic: art/custom converted, naxx:
                         ~/ClassicHS-local/art-naxx converted (tools/fetch_2014_art.py made both)
  art/framing.json       where each picture sits in its window (tools/apply_framing.py); --build takes it
  set/<name>.opus        card sounds and a legendary's play music (<card id>_music), Ogg Opus (tools/audio_codec.py)
  voice/<lang>/…         English and Russian lines, heroes' too (tools/fetch_original_sounds.py does the work)
  music/<slot>.opus      the original music: menu, mulligan, battle_1 … N, victory, defeat, arena
                         (tools/fetch_original_music.py does the work; its notes: <out>/audio-src/music/SOURCES.md)
  SOURCES.md
Downloads stay in <out>/sounds/cache (shared with tools/fetch_original_sounds.py) and <out>/sounds/cache/art.

--build makes <out>/<set>-custom-art.cardpack from packs/<set> (tools/pack.py build) with the art set `custom`,
the sound set `original` and the voice of every pack it is built on and its own (classic, naxx, …, <set>), and the
music set `original` of the nearest level that has one (a whole playlist, never merged): a pack
stands alone, it never takes pictures or sounds from another installed pack. An existing file is kept as
<set>-custom-art.before-<date>.cardpack. Needs ImageMagick (`magick`) and ffmpeg.
--set eras --build makes no copy of Classic: <out>/classic-blizzard-media.cardpack is a media extension of it
(docs/packs/format.md §14: `tools/pack.py media` on the built packs/eras.cardpack) with only these pictures, sounds,
voice and music of every level its versions use; install it next to Classic. Its music set `original` is the first
level's (Classic's); each later level's music is its era's (`--era-music`: the versions of that era play it). Each
piece of music is stored once (the same audio in several eras or slots: one file, the others link to it), each later
era keeps one battle track of its own (one no other era and not Classic has; a match goes round Classic's and one
per era up to its version's), and the music is encoded again at MUSIC_KBPS (`--era-battles`, `--music-kbps`).
"""
import argparse
import concurrent.futures as cf
import datetime
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import extract_cards  # noqa: E402
import fetch_card_sounds  # noqa: E402
import fetch_original_music  # noqa: E402
import fetch_original_sounds as snd  # noqa: E402
import pack  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
HSJSON_ART = "https://art.hearthstonejson.com/v1/256x/%s.jpg"


def webp(src, dst, trim=False):
    """A picture as the custom art is: a 256x256 square (centre crop), WebP. trim: first cut away white bars
    (HearthstoneJSON pads some later artworks, Dr. Boom's, with white at the sides)."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    cut = ["-bordercolor", "white", "-border", "1", "-fuzz", "6%", "-trim", "+repage"] if trim else []
    r = subprocess.run(["magick", str(src)] + cut + ["-resize", "256x256^", "-gravity", "center", "-extent", "256x256",
                        "-strip", "-quality", "82", str(dst)], capture_output=True)
    return r.returncode == 0


def art(name, out, custom):
    dest = out / name / "art"
    if name in ("classic", "naxx"):  # the pictures tools/fetch_2014_art.py put there
        src = custom if name == "classic" else out / "art-naxx"
        files = [f for f in sorted(src.iterdir()) if f.suffix.lower() in (".jpg", ".jpeg", ".png", ".webp")]
        ok = sum(webp(f, dest / (f.stem + ".webp")) for f in files if not (dest / (f.stem + ".webp")).exists())
        print(f"{name}: {ok} pictures converted from {src} into {dest}")
        return
    cache = out / "sounds/cache/art"
    cache.mkdir(parents=True, exist_ok=True)
    ids = [c["id"] for c in extract_cards.pack_cards(snd.hsjson(), name)]

    def one(cid):
        dst, raw = dest / f"{cid}.webp", cache / f"{cid}.jpg"
        if dst.exists():
            return True
        if not raw.exists():
            try:
                raw.write_bytes(snd.get(HSJSON_ART % cid))
            except Exception:
                return False
        return webp(raw, dst, trim=True)
    with cf.ThreadPoolExecutor(6) as pool:
        got = list(pool.map(one, ids))
    missing = [i for i, ok in zip(ids, got) if not ok]
    print(f"{name}: {sum(got)} of {len(ids)} pictures in {dest}" + (f", none for {missing}" if missing else ""))


def missing_art(versions, have):
    """{card id: the era of the first version that has it} of the cards (not enchantments) of versions ([(version id,
    era, cards)], oldest first) whose id is not in have (the ids with a picture)."""
    out = {}
    for _, era, cards in versions:
        for c in cards:
            if c.get("type") != "ENCHANTMENT" and c["id"] not in have:
                out.setdefault(c["id"], era)
    return out


def fetch_missing_art(out):
    """--set eras --missing-art: every card of the built packs/eras.cardpack's versions (tokens, heroes, hero powers…)
    that no level's art/ folder has a picture of: from HearthstoneJSON (its id, else without VAN_) into the art/ of the
    era it first comes in. Prints what is still missing."""
    files = pack.read_pack(ROOT / "packs/eras.cardpack")
    man = json.loads(files["manifest.json"])
    versions = [(v["id"], v["era"], json.loads(pack.version_view(files, v["id"])["cards.json"])) for v in man["versions"]]
    have = {f.stem for level in chain("eras") if (out / level / "art").is_dir() for f in (out / level / "art").iterdir()}
    want = missing_art(versions, have)
    cache = out / "sounds/cache/art"
    cache.mkdir(parents=True, exist_ok=True)

    def one(cid):
        raw = cache / f"{cid}.jpg"
        for src in dict.fromkeys([cid, cid.removeprefix("VAN_")]):
            if not raw.exists():
                try:
                    raw.write_bytes(snd.get(HSJSON_ART % src))
                except Exception:
                    continue
            return webp(raw, out / want[cid] / "art" / f"{cid}.webp", trim=True)
        return False
    with cf.ThreadPoolExecutor(4) as pool:
        got = dict(zip(want, pool.map(one, want)))
    print(f"{len(want)} cards had no picture: {sum(got.values())} fetched into <era>/art/")
    for cid, ok in got.items():
        print(f"  {cid:<14} {want[cid]:<7} {'fetched' if ok else 'none on HearthstoneJSON'}")


def sounds(name, out, ru):
    ru = snd.ru_for(name, out / "sounds/cache") if ru else {}
    snd.run(name, out, ru, cache=out / "sounds/cache", dest=out / name)
    fetch_card_sounds.run(name, out, ru)  # each card's other moments: aim, missile, impacts, trigger, …


def chain(name):
    """The packs a pack is built on and itself, the first first (classic, naxx, gvg, …); a pack with versions
    (packs/eras): every level of its versions' base packs."""
    src = ROOT / "packs" / name
    recipe = pack._recipe(src)
    if "versions" in recipe:
        chains = sorted((chain(b) for b in {pack._version_patch(src, v["id"])["base"] for v in recipe["versions"]}), key=len)
        return list(dict.fromkeys(level for c in chains for level in c))
    _, bases = pack.recipe_steps(src)
    return [b.name for b in reversed(bases)] + [name]


MEDIA = {"eras": ("classic-blizzard-media", "hs-eras-blizzard", "Classic: Blizzard pictures and sounds (local)")}
ERA_BATTLES = 1  # the media extension: each later era's own battle tracks (the owner, 2026-12-03: one per era)
MUSIC_KBPS = 88  # and its music's bit rate (the levels' tracks are 128 kbit/s: about 30 % smaller)


def build(name, out):
    dst = out / (f"{MEDIA[name][0]}.cardpack" if name in MEDIA else f"{name}-custom-art.cardpack")
    local = []
    for level in chain(name):  # every level's pictures, sounds and voice (a later level wins)
        if (out / level / "art").is_dir():
            local += ["--art-set", f"custom={out / level / 'art'}"]
        if (out / level / "set").is_dir():
            local += ["--sound-set", f"original={out / level / 'set'}"]
        if (out / level / "voice").is_dir():
            local += ["--voice", str(out / level / "voice")]
    music = [out / level / "music" for level in chain(name) if (out / level / "music").is_dir()]
    if music and name in MEDIA:  # the first level's, each later one its era's (an era is a level: format.md §13)
        local += ["--music-set", f"original={music[0]}"]
        for m in music[1:]:
            local += ["--era-music", f"{m.parent.name}={m}"]
        local += ["--era-battles", str(ERA_BATTLES), "--music-kbps", str(MUSIC_KBPS)]
    if name in MEDIA:  # every version's extra files (the rank emblems), and the media of some versions' time
        local += ["--media", str(out / "eras-extra")] if (out / "eras-extra").is_dir() else []
        local += [x for f in sorted((out / "version-media").glob("*..*")) if f.is_dir() for x in ("--media", f"{f.name}={f}")]
    elif music:  # the nearest level's: each folder is a set's whole playlist
        local += ["--music-set", f"original={music[-1]}"]
    before = dst.stat().st_size if dst.exists() else 0
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t) / dst.name
        if name in MEDIA:  # a media extension of the built pack (tools/build_packs.sh), never a copy of it
            base = ROOT / "packs" / f"{name}.cardpack"
            if not base.exists():
                raise SystemExit(f"{base} is missing: run tools/build_packs.sh first")
            cmd = ["media", str(base), "-o", str(tmp), "--id", MEDIA[name][1], "--name", MEDIA[name][2]]
        else:
            cmd = ["build", str(ROOT / "packs" / name), "-o", str(tmp)]
        if pack.main(cmd + local) != 0:
            raise SystemExit(f"{name}: the build failed, {dst} is as it was")
        if dst.exists():
            keep = dst.with_name(f"{dst.stem}.before-{datetime.date.today():%Y%m%d}.cardpack")
            if not keep.exists():
                shutil.copy2(dst, keep)
            print(f"the old pack is kept as {keep}")
        shutil.move(str(tmp), dst)
    print(f"{dst}: {before / 2**20:.1f} MiB before, {dst.stat().st_size / 2**20:.1f} MiB now")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--set", required=True, choices=["classic"] + list(extract_cards.SETS) + ["eras"])
    ap.add_argument("--out", default="~/ClassicHS-local")
    ap.add_argument("--only", choices=["art", "sounds", "music"])
    ap.add_argument("--no-ru", action="store_true", help="English voice only")
    ap.add_argument("--ffmpeg", default="/opt/homebrew/bin/ffmpeg" if Path("/opt/homebrew/bin/ffmpeg").exists() else "ffmpeg")
    ap.add_argument("--build", action="store_true", help="build the local pack from what is there (no downloads)")
    ap.add_argument("--missing-art", action="store_true", help="--set eras: fetch the pictures of the cards no level "
                    "has one of (tokens, heroes, hero powers; needs packs/eras.cardpack)")
    ap.add_argument("--custom", default=str(ROOT / "art/custom"), help="Classic's custom pictures (untracked, in the "
                    "owner's checkout)")
    a = ap.parse_args()
    out = Path(a.out).expanduser().resolve()
    if ROOT in out.parents or out == ROOT:
        raise SystemExit("--out must be outside the repository (these files never go into git)")
    if a.build:
        return build(a.set, out)
    if a.missing_art:
        return fetch_missing_art(out)
    if a.set == "eras":
        raise SystemExit("eras has no files of its own to fetch: fetch its levels' (classic, naxx, …), then --build")
    snd.pick_encoder(a.ffmpeg)
    if a.only in (None, "art"):
        art(a.set, out, Path(a.custom).expanduser())
    if a.only in (None, "sounds"):
        sounds(a.set, out, not a.no_ru)
    if a.only in (None, "music"):
        fetch_original_music.run([a.set], out, a.ffmpeg)


if __name__ == "__main__":
    main()
