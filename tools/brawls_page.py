#!/usr/bin/env python3
"""The Tavern Brawls page (local, for the owner: Blizzard posters, art and sounds): ~/ClassicHS-local/pages/brawls/
index.html from the research in ~/ClassicHS-local/brawls/ (brawls.json, cards/cards.json; item 32 of the 0.79 plan:
collected, not built). Every weekly and Fireside Brawl with its runs, rules, how it worked, pitfalls, gaps, cards
(pictures, sounds), premade decks and the source of each fact; filters; a remark box per brawl, "Export as prompt".
The page points at the research folder's files (file:// links): it stays small and needs no copy.

Usage: python3 tools/brawls_page.py [--data ~/ClassicHS-local/brawls] [--out <folder>]"""
import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import pages  # noqa: E402

KEEP = ("id", "name", "type", "kind", "subkind", "runs", "later_runs", "repeat_of", "variant_of", "same_as_weekly", "patch",
        "description", "rules", "changes_between_runs", "how_it_worked", "pitfalls", "missing", "cards", "heroes",
        "unresolved_cards", "premade_decks", "poster", "documented", "fact_sources")


def build(data_dir):
    """The page's data: the brawls (weekly, then Fireside) with their files as file:// URIs, the cards they name."""
    d = json.loads((data_dir / "brawls.json").read_text(encoding="utf-8"))
    cards = json.loads((data_dir / "cards" / "cards.json").read_text(encoding="utf-8"))
    uri = lambda p: (data_dir / p).resolve().as_uri() if p and (data_dir / p).exists() else ""  # noqa: E731
    out, named = [], set()
    for kind, key in (("weekly", "brawls"), ("fireside", "fireside_brawls")):
        for b in d.get(key, []):
            e = {k: b[k] for k in KEEP if k in b}
            e["kind"] = kind
            e["poster"] = uri(b.get("poster"))
            named.update(b.get("cards", []) + b.get("heroes", []))
            for deck in b.get("premade_decks") or []:
                named.update(deck.get("cards", []))
            out.append(e)
    used = {}
    for cid in sorted(named):
        c = cards.get(cid)
        if c:
            used[cid] = {"n": {"ru": (c.get("name") or {}).get("ruRU", ""), "en": (c.get("name") or {}).get("enUS", "")},
                         "x": {"ru": ((c.get("text") or {}) if isinstance(c.get("text"), dict) else {}).get("ruRU", ""),
                               "en": ((c.get("text") or {}) if isinstance(c.get("text"), dict) else {}).get("enUS", "")},
                         "t": c.get("type", ""), "art": uri(c.get("art")),
                         "snd": [u for u in map(uri, (c.get("sounds") or []) + (c.get("sounds_ru") or [])) if u]}
    return {"brawls": out, "cards": used, "sources": d.get("sources", {}), "last_patch": d.get("last_patch", {}),
            "generated": d.get("generated", "")}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--data", default=str(Path.home() / "ClassicHS-local" / "brawls"))
    ap.add_argument("--out", default=str(pages.root() / "brawls"))
    a = ap.parse_args()
    out = Path(a.out).expanduser()
    out.mkdir(parents=True, exist_ok=True)
    data = build(Path(a.data).expanduser())
    blob = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    page = (Path(__file__).resolve().parent / "brawls_page.html").read_text(encoding="utf-8")
    (out / "index.html").write_text(page.replace("/*KIT*/", pages.remarks_kit("brawls")).replace("/*DATA*/null", blob), encoding="utf-8")
    if out == pages.root() / "brawls":
        pages.register("brawls", path="brawls/index.html", group="review", title="Потасовки",
                       description="Все потасовки до нашего последнего патча: запуски, правила, карты, плакаты, звуки, "
                                   "подводные камни и источник каждого факта (только сбор, не реализация)",
                       make="python3 tools/brawls_page.py", storage=[])
    print(f"{len(data['brawls'])} brawls, {len(data['cards'])} cards -> {out / 'index.html'}")


if __name__ == "__main__":
    main()
