#!/usr/bin/env python3
"""The effects page (local, for the owner): ~/ClassicHS-local/pages/effects/index.html. Every effect of the effects
showcase (showcase/effects.json) played live by the game's own code in an embedded web demo (the export "Effects
showcase": showcase/showcase.gd on a real table), on its own card or on one chosen, with Reduced effects on or off;
the links card <-> effects (which effects a card uses, which cards use an effect: by keywords, fx, type, text); a
remark box per effect and per card (tools/pages.py's kit), "Export as prompt".

Usage: python3 tools/effects_page.py [--export] [--pack packs/eras.cardpack] [--ext <media .cardpack> …] [--out <folder>]
--export (or no demo yet): exports the web demo first (godot, the export templates; tools/web_finish.sh's engine files)
into <out>/demo/. The demo needs http: `python3 tools/pages.py serve` (the page says so when it is not running)."""
import argparse
import json
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pack as P  # noqa: E402
import pages  # noqa: E402
import sounds_page as S  # noqa: E402  (the packs as URL views, copying the used pictures)

ROOT = Path(__file__).resolve().parent.parent
CATALOG = ROOT / "showcase" / "effects.json"


def catalog():
    return json.loads(CATALOG.read_text(encoding="utf-8"))["effects"]


def links(card, text, effects):
    """The ids of the effects a card uses: any of its keywords, fx values, its type, a words of its English text, or
    named by id (an effect's `links`)."""
    kw = set(card.get("keywords") or [])
    fx = card.get("fx") or {}
    low = text.lower()
    out = []
    for e in effects:
        ln = e.get("links") or {}
        if kw & set(ln.get("keywords", [])) or card.get("type") in ln.get("types", []) or card["id"] in ln.get("cards", []) \
                or any(fx.get(slot) in vals for slot, vals in (ln.get("fx") or {}).items()) \
                or any(w.lower() in low for w in ln.get("text", [])):
            out.append(e["id"])
    return out


def build(base_path, ext_paths):
    base, src = S.url_files(base_path, "base")
    exts = []
    for i, e in enumerate(ext_paths):
        f, s = S.url_files(e, json.loads(zipfile.ZipFile(e).read("manifest.json")).get("id") or f"ext{i}")
        exts.append(f)
        src.update(s)
    man = P._manifest(base)
    view = P.with_media(base, exts, man.get("default_version"))
    loc = {lang: P.load_json(view[f"locales/{lang}.json"]).get("cards", {}) for lang in ("ru", "en") if f"locales/{lang}.json" in view}
    effects = catalog()
    cards, used = [], set()
    for c in P.load_json(view["cards.json"]):
        cid = c["id"]
        en = re.sub(r"<[^>]+>", "", (loc.get("en", {}).get(cid) or {}).get("text", ""))
        art = S.art_of(view, cid)
        used.add(art)
        cards.append({"id": cid, "t": c.get("type"), "n": {lang: (loc[lang].get(cid) or {}).get("name", "") for lang in loc},
                      "art": art, "fx": links(c, en, effects)})
    cards.sort(key=lambda c: (c["n"].get("ru") or c["n"].get("en") or "").lstrip("«\"'"))
    by = {e["id"]: [c["id"] for c in cards if e["id"] in c["fx"]] for e in effects}
    data = {"effects": [dict(e, cards=by[e["id"]]) for e in effects], "cards": cards, "port": pages.SERVE_PORT}
    return data, {u: src[u] for u in used if u in src}


def export_demo(out):
    """The web demo: the export "Effects showcase" with the rules engine next to it (as tools/export_all.sh's replay)."""
    tmp = ROOT / "build" / "showcase"
    shutil.rmtree(tmp, ignore_errors=True)
    tmp.mkdir(parents=True)
    subprocess.run(["godot", "--headless", "--path", str(ROOT), "--export-release", "Effects showcase", str(tmp / "index.html")],
                   check=True, capture_output=True)
    for f in (ROOT / "web/rules.js", ROOT / "rules/bin/rules.wasm", ROOT / "rules/LICENSE.opus"):
        shutil.copy(f, tmp)
    shutil.rmtree(out, ignore_errors=True)
    shutil.copytree(tmp, out)
    shutil.rmtree(tmp)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    base, exts = S.default_packs()
    ap.add_argument("--pack", default=str(base) if base else None)
    ap.add_argument("--ext", action="append")
    ap.add_argument("--out", default=str(pages.root() / "effects"))
    ap.add_argument("--export", action="store_true", help="export the web demo again")
    a = ap.parse_args()
    if not a.pack:
        sys.exit("no packs/eras.cardpack: build the packs first (tools/build_packs.sh)")
    out = Path(a.out).expanduser()
    if a.export or not (out / "demo" / "index.html").exists():
        export_demo(out / "demo")
    data, need = build(Path(a.pack), [Path(e).expanduser() for e in (a.ext or exts)])
    S.copy_media(out, need)
    blob = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    page = (Path(__file__).resolve().parent / "effects_page.html").read_text(encoding="utf-8")
    (out / "index.html").write_text(page.replace("/*KIT*/", pages.remarks_kit("effects")).replace("/*DATA*/null", blob), encoding="utf-8")
    if out == pages.root() / "effects":
        pages.register("effects", path="effects/index.html", group="review", title="Эффекты и анимации",
                       description="Каждый эффект стола вживую (веб-сборка игры на странице), на своей или выбранной "
                                   "карте, с уменьшенными эффектами и без; какие эффекты у какой карты",
                       make="python3 tools/effects_page.py [--export]", storage=[])
    print(f"{len(data['effects'])} effects, {len(data['cards'])} cards -> {out / 'index.html'}")


if __name__ == "__main__":
    main()
