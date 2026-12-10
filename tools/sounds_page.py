#!/usr/bin/env python3
"""The cards' sounds page (local, for the owner: Blizzard sounds inside): ~/ClassicHS-local/pages/sounds/index.html.
Every card with its picture and every sound tied to it (its own `<id>_<slot>` or `sounds` field, else the fallback the
client plays: the set's event sound, `spell_<element>` / `hit_<element>`, as Sound.sound_for / card_sound do), its
voice lines, every hero (lines, hero power, death) and the action sounds. At the top: the sound set, the voice
language, the version (each version's view with its media extensions: tools/pack.py with_media), a search. A remark
box per item (tools/pages.py's kit), "Export as prompt".

Usage: python3 tools/sounds_page.py [--pack packs/eras.cardpack] [--ext <media .cardpack> …] [--out <folder>]
Defaults: the main checkout's packs/eras.cardpack with packs/eras-media.cardpack and the owner's local
~/ClassicHS-local/classic-blizzard-media.cardpack. The sounds, voice and pictures are copied into <out>/media/ (each
stored file once; a rebuild copies only what changed)."""
import argparse
import json
import sys
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pack as P  # noqa: E402
import pages  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
MAIN = ROOT.parents[2] if ROOT.parent.name == "worktrees" else ROOT  # a worktree's built packs live in the main checkout
LOCAL = Path.home() / "ClassicHS-local"
AUDIO = ("opus", "ogg", "wav", "mp3")  # Sound.AUDIO's order
ART = ("webp", "jpg", "png")
ART_SETS = ("custom", "generated", "photo", "simple", "cartoon")  # the page's picture: the first set that has it
JSON_FILES = ("manifest.json", "cards.json", "rules.json")


def default_packs():
    base = next((p / "packs/eras.cardpack" for p in (ROOT, MAIN) if (p / "packs/eras.cardpack").exists()), None)
    exts = [p for p in (base.parent / "eras-media.cardpack" if base else None,
                        LOCAL / "classic-blizzard-media.cardpack") if p and p.exists()]
    return base, exts


def url_files(path, key):
    """A pack as tools/pack.py's readers take it, but its media as URLs (media/<key>/<stored path>) instead of bytes:
    with_media / version_view then say which stored file a version sees at each path. Also {url: (zip, name)}."""
    z = zipfile.ZipFile(path)
    files, src = {}, {}
    for n in z.namelist():
        if n.endswith("/"):
            continue
        if n.endswith(".json") and (n in JSON_FILES or "/" not in n or n.startswith(("versions/", "locales/"))):
            files[n] = z.read(n)
        elif n.startswith(("sounds/", "voice/", "art/")):
            files[n] = f"media/{key}/{n}"
            src[files[n]] = (z, n)
    return files, src


def by_name(view, folder):
    """{sub: {name: url}} of a view's folder/<sub>/<name>.<ext> (Sound.AUDIO's order of extensions wins)."""
    out = {}
    for p, d in sorted(view.items(), key=lambda x: AUDIO.index(x[0].rsplit(".", 1)[-1]) if x[0].rsplit(".", 1)[-1] in AUDIO else 9):
        parts = p.split("/")
        if len(parts) == 3 and parts[0] == folder and isinstance(d, str) and parts[2].rsplit(".", 1)[-1] in AUDIO:
            out.setdefault(parts[1], {}).setdefault(parts[2].rsplit(".", 1)[0], d)
    return out


def art_of(view, cid):
    for s in ART_SETS:
        for e in ART:
            u = view.get(f"art/{s}/{cid}.{e}")
            if isinstance(u, str):
                return u
    return ""


def build(base_path, ext_paths):
    """The page's data and the URLs it uses -> (data, {url: (zip, name)})."""
    base, src = url_files(base_path, "base")
    exts = []
    for i, e in enumerate(ext_paths):
        f, s = url_files(e, json.loads(zipfile.ZipFile(e).read("manifest.json")).get("id") or f"ext{i}")
        exts.append(f)
        src.update(s)
    man = P._manifest(base)
    versions = [v for v in man.get("versions") or [] if isinstance(v, dict)] or [{"id": ""}]
    sets = list({s["id"]: s for m in [man] + [P._manifest(e) for e in exts] for s in m.get("sound_sets") or []}.values())
    smaps, vmaps, vsm, vvm, cards = [], [], [], [], {}
    used = set()
    tables = {}
    for vi, v in enumerate(versions):
        view = P.with_media(base, exts, v["id"] or None)
        for maps, idx, m in ((smaps, vsm, by_name(view, "sounds")), (vmaps, vvm, by_name(view, "voice"))):
            if m not in maps:
                maps.append(m)
            idx.append(maps.index(m))
        loc = {lang: P.load_json(view[f"locales/{lang}.json"]) for lang in ("ru", "en") if f"locales/{lang}.json" in view}
        names = {lang: l.get("cards", {}) for lang, l in loc.items()}
        lines = {lang: l.get("voice", {}) for lang, l in loc.items()}
        if v["id"] == man.get("default_version") or not tables:  # the default version's names of sets, races…
            tables = {k: loc.get("ru", {}).get(k, {}) for k in ("sets", "races", "classes")}
        for c in P.load_json(view["cards.json"]):
            cid = c["id"]
            who = c.get("voice", cid)
            var = {"t": c.get("type"), "c": c.get("class"), "s": c.get("set"), "r": c.get("race", ""),
                   "y": c.get("rarity", ""), "el": (c.get("fx") or {}).get("element", ""), "pw": c.get("power", ""),
                   "kw": [k for k in c.get("keywords") or [] if k in ("SECRET", "QUEST")],
                   "n": {lang: (names[lang].get(cid) or {}).get("name", "") for lang in names},
                   "snd": c.get("sounds") or {}, "vo": who, "ln": {lang: lines[lang].get(who, {}) for lang in lines},
                   "art": art_of(view, cid)}
            used.add(var["art"])
            vs = cards.setdefault(cid, [])
            same = next((x for x in vs if x[1] == var), None)
            if same:
                same[0].append(vi)
            else:
                vs.append([[vi], var])
    for m in smaps + vmaps:
        for sub in m.values():
            used.update(sub.values())
    every = list(range(len(versions)))
    out_cards = [{"id": cid, "v": [dict(var, vs=None if vis == every else vis) for vis, var in vs]}
                 for cid, vs in sorted(cards.items())]
    data = {
        "versions": [{"id": v["id"], "date": v.get("date", ""), "era": v.get("era", ""),
                      "name": (v.get("name") or {}).get("ru") or (v.get("name") or {}).get("en", "")} for v in versions],
        "default_version": next((i for i, v in enumerate(versions) if v["id"] == man.get("default_version")), len(versions) - 1),
        "sets": [{"id": s["id"], "name": ((s.get("name") or {}).get("ru") or s["id"]) + (" (локальный)" if s.get("local") else ""),
                  "default": bool(s.get("default"))}
                 for s in sets],
        "default_locale": man.get("default_locale", "en"),
        "smaps": smaps, "vsm": vsm, "vmaps": vmaps, "vvm": vvm, "cards": out_cards,
        "names": tables, "elements": P.fx_catalog()["elements"],
    }
    return data, {u: src[u] for u in used if u in src}


def copy_media(out, need):
    """Writes each used file under out/ (skips one already there with the same size)."""
    n = 0
    for url, (z, name) in need.items():
        f = out / url
        if f.exists() and f.stat().st_size == z.getinfo(name).file_size:
            continue
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_bytes(z.read(name))
        n += 1
    return n


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    base, exts = default_packs()
    ap.add_argument("--pack", default=str(base) if base else None)
    ap.add_argument("--ext", action="append", help="a media extension (default: the repo's and the owner's local one)")
    ap.add_argument("--out", default=str(pages.root() / "sounds"))
    a = ap.parse_args()
    if not a.pack:
        sys.exit("no packs/eras.cardpack: build the packs first (tools/build_packs.sh)")
    out = Path(a.out).expanduser()
    data, need = build(Path(a.pack), [Path(e).expanduser() for e in (a.ext or exts)])
    n = copy_media(out, need)
    blob = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    page = PAGE.replace("/*KIT*/", pages.remarks_kit("sounds")).replace("/*DATA*/null", blob)
    (out / "index.html").write_text(page, encoding="utf-8")
    if out == pages.root() / "sounds":
        pages.register("sounds", path="sounds/index.html", group="review", title="Звуки карт",
                       description="Каждая карта, герой и действие со всеми своими звуками и репликами и с тем, что "
                                   "клиент играет вместо недостающих; набор звуков, язык, версия",
                       make="python3 tools/sounds_page.py", storage=[])
    print(f"{len(data['cards'])} cards, {len(data['versions'])} versions, {len(need)} files ({n} copied) -> {out / 'index.html'}")


PAGE = (Path(__file__).resolve().parent / "sounds_page.html").read_text(encoding="utf-8")

if __name__ == "__main__":
    main()
