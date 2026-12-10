#!/usr/bin/env python3
"""Every hero skin (alternate hero) up to our last version (hs-eras 31761) with its portrait, its own hero power
picture and its voice lines, for the owner's LOCAL use (never for git, never for a distributed pack: they belong to
Blizzard Entertainment).

Usage: python3 tools/fetch_hero_skins.py [--out ~/ClassicHS-local/hero-skins] [--no-ru] [--ffmpeg …]

Result in <out> (the layout and manifest.json are described in <out>/README.md; a run rewrites its "## Summary"):
  manifest.json                        the skins: names in 8 languages, release, hero power, files, what is missing
  art/<skin id>.png, .webp             the full-size original and a 256x256 WebP (fetch_set_assets.webp)
  art/<hero power id>.webp             the skin's own hero power (CS2_102_H1 …), when it has one
  voice/<lang>/<skin id>_<kind>.opus   en and ru lines, named as the base heroes' (`--voice` of tools/pack.py)
  cache/                               the downloads (HearthstoneJSON, .wav, .jpg): a later run downloads only what
                                       is missing
  SOURCES.md                           where each file came from

Sources:
- the skins: HearthstoneJSON build 31761 (the collectible heroes of set HERO_SKINS, names of every locale:
  api.hearthstonejson.com/v1/31761/all/cards.json); their own hero powers: the HERO_POWER cards <base power>_H<n>
  of that set, the n-th of a class going to its n-th skin by dbfId (the wiki agrees: Life Tap (Nemsy Necrofizzle)
  is CS2_056_H1). Release: the first cached build of ~/ClassicHS-local/prep/patches/cache/hsjson that has the card,
  its date from prep/patches/versions.json, the version: the first packs/eras/versions id at or after that build.
- art: art.hearthstonejson.com (v1/orig/<id>.png; a hero power: v1/256x/<id>.jpg).
- English voice: hearthstone.wiki.gg, the Cargo table `Sound` (VO; fetch_original_sounds.plan_card names the
  lines) and the skin's page (article_soundsCUSTOM_other: the start lines against one hero, start_vs_<hero id>; a
  hero not in the game by 31761, Illidan or Sylvanas, is left out). Russian: the Google Drive collection of
  fetch_original_sounds (RU_DRIVE, folder "Герои"). No public source for de, fr, es, pt_BR, it, pl.
Downloads: at most 2 requests a second (fetch_original_sounds.get), art 6 at a time. Needs ffmpeg with libopus and
ImageMagick (`magick`).
"""
import argparse
import concurrent.futures as cf
import json
import os
import re
import sys
import urllib.parse
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fetch_original_sounds as snd  # noqa: E402
import fetch_set_assets  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
LAST = 31761
PATCHES = Path("~/ClassicHS-local/prep/patches").expanduser()
LANGS = {"en": "enUS", "ru": "ruRU", "de": "deDE", "fr": "frFR", "es": "esES", "pt_BR": "ptBR", "it": "itIT",
         "pl": "plPL"}
KINDS = ["start", "greetings", "well_played", "thanks", "wow", "oops", "threaten", "sorry", "concede", "attack",
         "death", "time", "thinking1", "thinking2", "thinking3", "low_cards", "no_cards"] + \
        ["error_" + e for e in snd.ERRORS] + ["mirror_start"]


def skins_of(cards):
    """[(skin card, its own hero power card or None)]: the collectible heroes of HERO_SKINS (or named HERO_01a …)."""
    skins = sorted((c for c in cards if c.get("type") == "HERO" and c.get("collectible")
                    and (c.get("set") == "HERO_SKINS" or re.fullmatch(r"HERO_\d\d[a-z]+", c["id"]))),
                   key=lambda c: c["dbfId"])
    powers = sorted((c for c in cards if c.get("type") == "HERO_POWER" and c.get("set") == "HERO_SKINS"
                     and re.fullmatch(r".+_H\d+", c["id"]) and "AT_132" not in c["id"]), key=lambda c: c["dbfId"])
    own = {}
    for cls in {c["cardClass"] for c in skins}:
        s = [c["id"] for c in skins if c["cardClass"] == cls]
        p = [c for c in powers if c["cardClass"] == cls]
        if len(p) == len(s):  # (else the pairs are unknown: none gets one)
            own.update(zip(s, p))
    return [(c, own.get(c["id"])) for c in sorted(skins, key=lambda c: c["id"])]


def released(ids):
    """id -> {build, date, version}: the first cached HearthstoneJSON build that has it."""
    builds = sorted(int(p.stem) for p in (PATCHES / "cache/hsjson").glob("*.json") if p.stem.isdigit())
    dates = {v["build"]: v["date"] for v in json.loads((PATCHES / "versions.json").read_text())["versions"]}
    versions = sorted(int(p.name) for p in (ROOT / "packs/eras/versions").iterdir() if p.name.isdigit())
    out, left = {}, set(ids)
    for b in builds:
        if not left:
            break
        have = {c["id"] for c in json.loads((PATCHES / f"cache/hsjson/{b}.json").read_text())} & left
        for i in have:
            out[i] = {"build": b, "date": dates.get(b), "version": str(next((v for v in versions if v >= b), ""))}
        left -= have
    return out


def vs_lines(card, base_heroes):
    """[(kind start_vs_<hero id>, wiki file)] of the skin's page, and the lines against heroes not in the game."""
    for title in (card["name"]["enUS"] + " (hero)", card["name"]["enUS"]):
        q = urllib.parse.urlencode({"action": "parse", "page": title, "prop": "wikitext", "format": "json",
                                    "redirects": 1})
        text = json.loads(snd.get(snd.API + "?" + q)).get("parse", {}).get("wikitext", {}).get("*", "")
        if re.search(r"\|dbfId=%d\b" % card["dbfId"], text):
            break
    else:
        return [], []
    files = re.search(r"\|article_soundsCUSTOM_other=(.*)", text)
    refs = re.search(r"\|article_soundsCUSTOM_otherReferences=(.*)", text)
    out, other = [], []
    for f, ref in zip(*(m.group(1).split(sep) if m else [] for m, sep in ((files, ","), (refs, "&&")))):
        m = re.match(r"Start\W*(\w+)", ref.strip())
        if not m:
            continue
        hero = next((i for i, n in base_heroes.items() if n.split()[0] == m.group(1)), None)
        (out if hero else other).append((f"start_vs_{hero or m.group(1)}", f.strip().replace(" ", "_")))
    return out, other


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default="~/ClassicHS-local/hero-skins")
    ap.add_argument("--no-ru", action="store_true", help="English voice only")
    ap.add_argument("--ffmpeg", default="/opt/homebrew/bin/ffmpeg" if Path("/opt/homebrew/bin/ffmpeg").exists() else "ffmpeg")
    a = ap.parse_args()
    out = Path(a.out).expanduser().resolve()
    if ROOT in out.parents or out == ROOT:
        raise SystemExit("--out must be outside the repository (these files never go into git)")
    snd.pick_encoder(a.ffmpeg)
    cache = out / "cache"
    cache.mkdir(parents=True, exist_ok=True)
    p = cache / f"hsjson_{LAST}_all.json"
    if not p.exists():
        p.write_bytes(snd.get(f"https://api.hearthstonejson.com/v1/{LAST}/all/cards.json"))
    cards = json.loads(p.read_text())
    skins = skins_of(cards)
    base_heroes = {c["id"]: c["name"]["enUS"] for c in cards if re.fullmatch(r"HERO_0\d", c["id"])}
    rel = released([c["id"] for c, _ in skins])
    rows = snd.wiki_sounds([c["id"] for c, _ in skins])
    ru = {} if a.no_ru else snd.ru_for("classic", Path("~/ClassicHS-local/sounds/cache").expanduser())
    flat = lambda name: name.lower().replace("_", "")  # noqa: E731
    ru_flat = {flat(k): v for k, v in ru.items()}

    def art(job):
        url, raw, dst, trim = job
        if not raw.exists():
            try:
                raw.parent.mkdir(parents=True, exist_ok=True)
                raw.write_bytes(snd.get(url))
            except Exception:
                return False
        return dst.exists() or fetch_set_assets.webp(raw, dst, trim)

    arts, voice, skipped = [], [], {}
    for c, hp in skins:
        cid = c["id"]
        arts.append((f"https://art.hearthstonejson.com/v1/orig/{cid}.png", out / f"art/{cid}.png", out / f"art/{cid}.webp", False))
        if hp:
            arts.append((f"https://art.hearthstonejson.com/v1/256x/{hp['id']}.jpg", cache / f"{hp['id']}.jpg",
                         out / f"art/{hp['id']}.webp", True))
        vs, skipped[cid] = vs_lines(c, base_heroes)
        lines = [(n.removeprefix(cid + "_"), f) for k, n, f in snd.plan_card(cid, rows[cid], "HERO") if k == "voice"] + vs
        for kind, f in lines:
            name = re.sub("_+", "_", f)  # (the wiki's file of VO__Male_Mogu_… is VO_Male_Mogu_…)
            voice.append((snd.FILES + urllib.parse.quote(name), cache / "wiki" / name,
                          out / f"voice/en/{cid}_{kind}.opus", "voice", cid, "en", kind))
            # (the Drive's names differ in underscores, VO__Female_Night Elf_…, and Lazul's error_generic has no number)
            rid = ru.get(f.lower()) or next((ru_flat[k] for k in (flat(f), flat(re.sub(r"_\d+\.wav$", ".wav", f)))
                                             if k in ru_flat), None)
            if rid:
                voice.append(("https://drive.google.com/uc?export=download&id=" + rid, cache / "ru" / f,
                              out / f"voice/ru/{cid}_{kind}.opus", "voice", cid, "ru", kind))
    with cf.ThreadPoolExecutor(6) as pool:  # (art.hearthstonejson.com: 6 at a time)
        art_ok = dict(zip((j[2] for j in arts), pool.map(art, arts)))
    with cf.ThreadPoolExecutor(os.cpu_count() or 4) as pool:  # (get() keeps the downloads at 2 a second)
        voice_ok = list(pool.map(lambda j: snd.fetch(*j[:4]), voice))

    manifest = {"format": 1, "last_build": LAST, "skins": []}
    src_lines = ["# Hero skins: sources", "", "Local only: Blizzard Entertainment's pictures and sounds. Never commit or "
                 "distribute.", "", "| File | Source |", "|---|---|"]
    for c, hp in skins:
        cid = c["id"]
        got = {}
        for j, ok in zip(voice, voice_ok):
            if j[4] == cid and ok:
                got.setdefault(j[5], {})[j[6]] = str(j[2].relative_to(out))
                src_lines.append(f"| {j[2].relative_to(out)} | {j[0]} |")
        wanted = KINDS + sorted({k for j in voice if j[4] == cid for k in [j[6]] if k.startswith("start_vs_")})
        missing = [f"voice/{lang}/{k}" for lang in ("en", "ru") for k in wanted if k not in got.get(lang, {})]
        a_ok, hp_ok = art_ok[out / f"art/{cid}.webp"], bool(hp) and art_ok[out / f"art/{hp['id']}.webp"]
        missing = (["art"] if not a_ok else []) + (["hero_power_art"] if hp and not hp_ok else []) + missing
        srcs = [f"https://art.hearthstonejson.com/v1/orig/{cid}.png"] + \
               ([f"https://art.hearthstonejson.com/v1/256x/{hp['id']}.jpg"] if hp else []) + \
               [f"hearthstone.wiki.gg Cargo Sound: {cid}", f"hearthstone.wiki.gg page of {c['name']['enUS']}"] + \
               ([f"Google Drive {snd.RU_DRIVE} (Russian voice)"] if got.get("ru") else [])
        src_lines += [f"| art/{cid}.png, art/{cid}.webp | {srcs[0]} |"] + \
                     ([f"| art/{hp['id']}.webp | {srcs[1]} |"] if hp else [])
        manifest["skins"].append({
            "id": cid, "dbf_id": c["dbfId"], "base": cid[:7], "class": c["cardClass"],
            "name": {k: c["name"].get(v, "") for k, v in LANGS.items()},
            "released": rel.get(cid), "hero_power": hp["id"] if hp else None,
            "files": {"art": f"art/{cid}.webp" if a_ok else None, "art_full": f"art/{cid}.png" if a_ok else None,
                      "hero_power_art": f"art/{hp['id']}.webp" if hp_ok else None, "voice": got},
            "missing": missing, "sources": srcs})
    (out / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=1) + "\n")
    src_lines += ["", "Also: HearthstoneJSON api.hearthstonejson.com/v1/%d/all/cards.json (cache/hsjson_%d_all.json), "
                  "~/ClassicHS-local/prep/patches (release builds and dates)." % (LAST, LAST)]
    (out / "SOURCES.md").write_text("\n".join(src_lines) + "\n")
    summary(out, manifest, skipped)


def summary(out, manifest, skipped):
    """Rewrites the "## Summary" of <out>/README.md: one row a skin."""
    readme = out / "README.md"
    text = readme.read_text().split("\n## Summary")[0].rstrip() if readme.exists() else "# Hero skins"
    rows = ["| id | name | class | released (build, date, version) | art | own hero power | en lines | ru lines | "
            "missing |", "|---|---|---|---|---|---|---|---|---|"]
    for s in manifest["skins"]:
        r = s["released"] or {}
        rows.append(f"| {s['id']} | {s['name']['en']} | {s['class']} | {r.get('build')}, {r.get('date')}, "
                    f"{r.get('version')} | {'yes' if s['files']['art'] else 'no'} | "
                    f"{s['hero_power'] or 'no'} | {len(s['files']['voice'].get('en', {}))} | "
                    f"{len(s['files']['voice'].get('ru', {}))} | "
                    f"{', '.join(s['missing'] + [k + ' (hero not in the game)' for k, _ in skipped[s['id']]]) or '-'} |")
    readme.write_text(text + "\n\n## Summary\n\n" + "\n".join(rows) + "\n")
    print("\n".join(rows))


if __name__ == "__main__":
    main()
