#!/usr/bin/env python3
"""Builds, checks and hashes .cardpack game packs (docs/packs/format.md). Stdlib only.

  tools/pack.py build packs/classic -o build/packs/classic.cardpack [--art-set id=path ...]
                [--sound-set id=path ...] [--music-set id=path ...] [--voice path]
                (local: the builder's own, never distributed; audio: .opus preferred, .ogg/.wav/.mp3 too)
  tools/pack.py check build/packs/classic.cardpack [--base <its base>.cardpack]   (a media extension, format.md §14)
  tools/pack.py media packs/eras.cardpack -o mine.cardpack --id my.media --name "My pictures" [--art-set id=path ...]
                [--sound-set ...] [--music-set ...] [--voice path]   (a local media extension of a built pack)
                [--era-music era=path ...] [--era-battles N] [--music-kbps K]   (each piece of music once: format.md §14)
  tools/pack.py info  build/packs/classic.cardpack
  tools/pack.py hash  build/packs/classic.cardpack

Unit tests: python3 -m unittest tools/test_pack.py
"""
import argparse
import array
import fnmatch
import hashlib
import io
import json
import math
import os
import re
import stat
import subprocess
import sys
import tempfile
import zipfile
from concurrent.futures import ThreadPoolExecutor
from datetime import date, timedelta
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
SCHEMAS = REPO / "docs/packs/schema"

MiB = 1024 * 1024
LIMITS = {
    "pack": 1024 * MiB,      # the .cardpack file (a local pack with every level's art, sounds and voice)
    "unpacked": 2048 * MiB,  # all files, uncompressed
    "files": 50000,
    "file": 16 * MiB,        # any one file
    "image": 2 * MiB,        # one picture
    "rules": 8 * MiB,        # rules.json + cards.json + missions/ + scripts/, uncompressed (of each version)
    "text": 32 * MiB,        # locales/ + layout/, uncompressed (of each version)
    "ratio": 200,            # uncompressed / compressed size of one entry (zip bombs)
}
PATH_RE = re.compile(r"^[A-Za-z0-9_][A-Za-z0-9_.-]*(/[A-Za-z0-9_][A-Za-z0-9_.-]*)*$")
IMAGES = (".png", ".jpg", ".jpeg", ".webp")
AUDIO = (".opus", ".ogg", ".wav", ".mp3")  # .opus (48 kHz Ogg Opus) preferred
# Top-level files and, per directory, the extensions it may hold and how deep it goes.
TOP_FILES = {"manifest.json", "rules.json", "cards.json", "tutorial.json", "README.md", "CREDITS.md", "LICENSE.txt"}
DIRS = {  # dir -> (extensions, depth below dir: 1 = files right in it, 2 = in a sub-folder (a set / a language))
    "scripts": ((".lua", ".md"), None),
    "locales": ((".json",), 1),
    "layout": ((".json",), 1),
    "decks": ((".json",), 1),
    "missions": ((".json",), 1),
    "ui": (IMAGES + (".json",), 1),  # pictures and theme.json; fonts in ui/fonts/ (FONT_FILES)
    "art": (IMAGES + (".md", ".json"), 2),  # pictures and framing.json
    "sounds": (AUDIO + (".md",), 2),
    "music": (AUDIO + (".md",), 2),
    "voice": (AUDIO + (".md",), None),
}
FONT_FILES = (".ttf", ".otf", ".txt", ".md")  # ui/fonts/: the theme's fonts and their licences
# Card fields that only change how a card looks or sounds: left out of rules_hash.
PRESENTATION = ("fx", "sounds", "voice")
MEDIA = IMAGES + AUDIO + (".ttf", ".otf")
NO_COMPRESS = IMAGES + (".opus", ".ogg", ".mp3")
ZIP_TIME = (1980, 1, 1, 0, 0, 0)


class PackError(Exception):
    pass


# --- JSON: strict reading and the canonical form ------------------------------------------------

def _no_dupes(pairs):
    out = {}
    for k, v in pairs:
        if k in out:
            raise PackError(f"duplicate key {k!r}")
        out[k] = v
    return out


def _no_constant(name):
    raise PackError(f"{name} is not JSON")


def load_json(data, where="?"):
    """JSON from UTF-8 bytes without a BOM; duplicate keys, NaN and Infinity are errors."""
    if data.startswith(b"\xef\xbb\xbf"):
        raise PackError(f"{where}: UTF-8 BOM")
    try:
        return json.loads(data.decode("utf-8"), object_pairs_hook=_no_dupes, parse_constant=_no_constant)
    except (UnicodeDecodeError, ValueError, PackError) as e:
        raise PackError(f"{where}: {e}") from None


def _ints_only(v, where):
    if isinstance(v, float):
        raise PackError(f"{where}: fractions are not allowed ({v})")
    if isinstance(v, dict):
        for x in v.values():
            _ints_only(x, where)
    elif isinstance(v, list):
        for x in v:
            _ints_only(x, where)


def canonical(v, where="?"):
    """The canonical JSON bytes: keys sorted by code point, no spaces, UTF-8, minimal escapes, no fractions."""
    _ints_only(v, where)
    return json.dumps(v, ensure_ascii=False, sort_keys=True, separators=(",", ":"), allow_nan=False).encode("utf-8")


def pretty(v):
    """Readable JSON; a list of objects (cards.json) gets one object per line."""
    if isinstance(v, list) and v and all(isinstance(x, dict) for x in v):
        body = ",\n".join(json.dumps(x, ensure_ascii=False) for x in v)
        return f"[\n{body}\n]\n".encode("utf-8")
    return (json.dumps(v, ensure_ascii=False, indent=1) + "\n").encode("utf-8")


# --- hashes ------------------------------------------------------------------------------------

def is_rules_file(path):
    return path in ("rules.json", "cards.json") or (path.startswith("missions/") and path.endswith(".json")) \
        or (path.startswith("scripts/") and path.endswith(".lua"))


def is_version_file(path):
    """A file each version of a pack with versions has of its own (versions/<id>/…, format.md §13): its rules files,
    texts, text layout, decks and tutorial. Everything else (pictures, sounds, music, voice, ui/) is shared."""
    return path in ("rules.json", "cards.json", "tutorial.json") or path.startswith(VERSION_DIRS)


VERSION_DIRS = ("scripts/", "missions/", "locales/", "layout/", "decks/")


def version_ids(files):
    """The ids of the versions a pack has (manifest `versions`); [] for a one-version pack (or a broken manifest)."""
    try:
        man = load_json(files["manifest.json"], "manifest.json")
    except (KeyError, PackError):
        return []
    vs = man.get("versions") if isinstance(man, dict) else None
    return [str(v.get("id")) for v in vs if isinstance(v, dict)] if isinstance(vs, list) else []


def version_view(files, version_id):
    """The files of one version of a pack (format.md §13): the shared files and versions/<id>/ moved to the top, the
    shared files its `files` names at their places in it (its era's ui/: path in the view -> stored path), the
    manifest's rules_hash that version's. Everything that reads a one-version pack reads a view the same way."""
    files = linked(files)
    man = load_json(files["manifest.json"], "manifest.json")
    v = next((x for x in man.get("versions") or [] if isinstance(x, dict) and x.get("id") == version_id), None)
    if v is None:
        raise PackError(f"the pack has no version {version_id}")
    pre = f"versions/{version_id}/"
    out = {p: d for p, d in files.items() if not p.startswith("versions/") and not is_version_file(p)}
    out.update((p[len(pre):], d) for p, d in files.items() if p.startswith(pre))
    out.update((p, files[src]) for p, src in (v.get("files") or {}).items() if src in files)  # its era's look
    if "rules_hash" in v:
        man["rules_hash"] = v["rules_hash"]
    out["manifest.json"] = pretty(man)
    return out


def linked(files):
    """The files with the manifest's `files` in place (format.md §13: a path -> the stored file with the same bytes,
    each picture, sound and font kept once)."""
    try:
        links = load_json(files["manifest.json"], "manifest.json").get("files")
    except (KeyError, PackError, AttributeError):
        return files
    if not isinstance(links, dict) or not links:
        return files
    return {**files, **{p: files[s] for p, s in links.items() if isinstance(s, str) and s in files}}


def link_duplicates(files, manifest):
    """Keeps each picture, sound and font of a pack with versions once: a path with the same bytes as an earlier one
    goes, the manifest's `files` names the one kept."""
    first, links = {}, {}
    for p in sorted(files):
        if p.lower().endswith(MEDIA):
            kept = first.setdefault(hashlib.sha256(files[p]).digest(), p)
            if kept != p:
                links[p] = kept
    for p in links:
        del files[p]
    if links:
        manifest["files"] = {**manifest.get("files", {}), **links}


def normalized(path, data):
    """The bytes of a rules file that rules_hash covers (format.md, 'Hashes')."""
    if path.endswith(".lua"):
        if data.startswith(b"\xef\xbb\xbf"):
            data = data[3:]
        return data.replace(b"\r\n", b"\n").replace(b"\r", b"\n")
    v = load_json(data, path)
    if path == "cards.json" and isinstance(v, list):
        v = [{k: x for k, x in c.items() if k not in PRESENTATION} if isinstance(c, dict) else c for c in v]
    return canonical(v, path)


def _digest(tag, items):
    h = hashlib.sha256(tag.encode() + b"\n")
    for path, data in sorted(items, key=lambda it: it[0].encode()):
        h.update(f"{path}:{hashlib.sha256(data).hexdigest()}\n".encode())
    return h.hexdigest()


def rules_hash(files):
    return _digest("cardpack-rules/1", [(p, normalized(p, d)) for p, d in files.items() if is_rules_file(p)])


def content_hash(files):
    return _digest("cardpack-content/1", files.items())


# --- a small JSON Schema subset (the schemas in docs/packs/schema use only this) ---------------

_TYPES = {"object": dict, "array": list, "string": str, "boolean": bool, "null": type(None)}


def _is(v, t):
    if t == "integer":
        return isinstance(v, int) and not isinstance(v, bool)
    if t == "number":
        return isinstance(v, (int, float)) and not isinstance(v, bool)
    return isinstance(v, _TYPES[t])


def validate(v, schema, root=None, at="$"):
    """Errors of v against schema: type, enum, const, pattern, min/max(Length|Items|imum), uniqueItems,
    properties, required, additionalProperties, propertyNames, items, anyOf, $ref (#/$defs/...)."""
    root = root or schema
    if "$ref" in schema:
        node = root
        for part in schema["$ref"].lstrip("#/").split("/"):
            node = node[part]
        return validate(v, node, root, at)
    if "anyOf" in schema:
        if any(not validate(v, s, root, at) for s in schema["anyOf"]):
            return []
        return [f"{at}: matches none of the allowed forms"]
    errs = []
    types = schema.get("type")
    if types is not None:
        types = [types] if isinstance(types, str) else types
        if not any(_is(v, t) for t in types):
            return [f"{at}: expected {'/'.join(types)}, got {type(v).__name__}"]
    if "const" in schema and v != schema["const"]:
        errs.append(f"{at}: must be {schema['const']!r}")
    if "enum" in schema and v not in schema["enum"]:
        errs.append(f"{at}: {v!r} is not one of {schema['enum']}")
    if isinstance(v, str):
        if "pattern" in schema and not re.search(schema["pattern"], v):
            errs.append(f"{at}: {v!r} does not match {schema['pattern']}")
        if len(v) > schema.get("maxLength", len(v)) or len(v) < schema.get("minLength", 0):
            errs.append(f"{at}: length {len(v)} out of range")
    if _is(v, "number"):
        if v < schema.get("minimum", v) or v > schema.get("maximum", v):
            errs.append(f"{at}: {v} out of range")
    if isinstance(v, list):
        if len(v) > schema.get("maxItems", len(v)) or len(v) < schema.get("minItems", 0):
            errs.append(f"{at}: {len(v)} items, out of range")
        if schema.get("uniqueItems") and len({json.dumps(x, sort_keys=True) for x in v}) != len(v):
            errs.append(f"{at}: items repeat")
        if "items" in schema:
            for i, x in enumerate(v):
                errs += validate(x, schema["items"], root, f"{at}[{i}]")
    if isinstance(v, dict):
        props = schema.get("properties", {})
        for k in schema.get("required", []):
            if k not in v:
                errs.append(f"{at}: missing {k!r}")
        for k, x in v.items():
            if "propertyNames" in schema:
                errs += validate(k, schema["propertyNames"], root, f"{at}.{k} (key)")
            if k in props:
                errs += validate(x, props[k], root, f"{at}.{k}")
            elif schema.get("additionalProperties") is False:
                errs.append(f"{at}: unknown field {k!r}")
            elif isinstance(schema.get("additionalProperties"), dict):
                errs += validate(x, schema["additionalProperties"], root, f"{at}.{k}")
    return errs


def schema(name):
    return json.loads((SCHEMAS / name).read_text("utf-8"))


def vocabulary():
    return json.loads((SCHEMAS / "keywords.json").read_text("utf-8"))


def fx_catalog():
    return json.loads((SCHEMAS / "fx.json").read_text("utf-8"))


# --- checking a pack (files: path -> bytes) -------------------------------------------------

class Report:
    def __init__(self):
        self.errors = []
        self.warnings = []
        self.extensions = {}  # build: the media extensions taken out of the pack (format.md §14), name -> files
        self.notes = []  # media: what it did to the music (music_once, smaller_music), lines to print

    def error(self, msg):
        self.errors.append(msg)

    def warn(self, msg):
        self.warnings.append(msg)


def check_paths(files, r):
    total = text = rules = 0
    versions = set(version_ids(files))
    for p, data in files.items():
        size = len(data)
        total += size
        if not PATH_RE.match(p) or len(p) > 200 or ".." in p.split("/"):
            r.error(f"{p}: bad path (letters, digits, _ . - and /, no leading dot, at most 200 chars)")
            continue
        if size > LIMITS["file"]:
            r.error(f"{p}: {size} bytes, more than {LIMITS['file']}")
        parts = p.split("/")
        if parts[0] == "versions":  # versions/<id>/<a version's own file>; its sizes count in its view's check
            if len(parts) < 3 or parts[1] not in versions or not is_version_file("/".join(parts[2:])):
                r.error(f"{p}: versions/ holds versions/<id>/ of a version the manifest lists, with its rules files, "
                        f"texts, layout, decks and tutorial")
                continue
            p, parts, size = "/".join(parts[2:]), parts[2:], 0
        if len(parts) == 1:
            if p not in TOP_FILES:
                r.error(f"{p}: not allowed at the top (allowed: {', '.join(sorted(TOP_FILES))})")
            continue
        top = parts[0]
        if top not in DIRS:
            r.error(f"{p}: unknown folder {top}/")
            continue
        exts, depth = DIRS[top]
        if top == "ui" and len(parts) == 3 and parts[1] == "fonts":
            exts, depth = FONT_FILES, 2
        elif top == "ui" and len(parts) == 4 and parts[1] == "eras":  # ui/eras/<era>/: an era's look (format.md §13)
            depth = 3
        if top == "ui" and p.lower().endswith(".json") and parts[-1] != "theme.json":
            r.error(f"{p}: the only JSON file in ui/ is theme.json")
        elif top == "art" and p.lower().endswith(".json") and parts[-1] != "framing.json":
            r.error(f"{p}: the only JSON file in an art set is framing.json")
        if not p.lower().endswith(exts):
            r.error(f"{p}: {top}/ holds only {' '.join(exts)}")
        if depth is not None and len(parts) - 1 != depth:
            r.error(f"{p}: {top}/ files go {'right in it' if depth == 1 else 'in a sub-folder (a set)'}")
        if p.lower().endswith(IMAGES) and size > LIMITS["image"]:
            r.error(f"{p}: picture of {size} bytes, more than {LIMITS['image']}")
        if top in ("locales", "layout"):
            text += size
        if is_rules_file(p):
            rules += size
    if len(files) > LIMITS["files"]:
        r.error(f"{len(files)} files, more than {LIMITS['files']}")
    for what, n in (("unpacked", total), ("rules", rules), ("text", text)):
        if n > LIMITS[what]:
            r.error(f"{what} size {n} is more than {LIMITS[what]}")


def _json(files, p, r, schema_name=None):
    try:
        v = load_json(files[p], p)
    except PackError as e:
        r.error(str(e))
        return None
    if schema_name:
        errs = validate(v, schema(schema_name))
        for e in errs[:20]:
            r.error(f"{p}: {e[2:] if e.startswith('$.') else e}")
        if len(errs) > 20:
            r.error(f"{p}: … and {len(errs) - 20} more schema errors")
        if errs:
            return None
    return v


def deck_error(deck, cards, rules):
    """Why a deck is illegal by the pack's rules ('' = legal). The engine's Deck::validate in data."""
    by_class = {c["id"]: c for c in rules["classes"]}
    champ_class = {c["champion"]: c["id"] for c in rules["classes"] if "champion" in c}
    neutral = {c["id"] for c in rules["classes"] if c.get("neutral")}
    limits = rules["limits"]
    arena = deck.get("arena", False)
    mode = rules["modes"]["arena" if arena else "constructed"]
    cls = champ_class.get(deck["champion"])
    if cls is None or by_class[cls].get("playable", True) is False:
        return f"unknown champion {deck['champion']}"
    counts = {}
    for cid in deck["cards"]:
        c = cards.get(cid)
        # (a collectible CHAMPION of a mode's sets is a hero card: Knights of the Frozen Throne's Death Knights)
        if c is None or not c.get("collectible") or c.get("set") not in mode["sets"]:
            return f"{cid} can't be put in a deck"
        if (cls not in c["classes"]) if c.get("classes") else (c["class"] not in neutral and c["class"] != cls):
            return f"{cid} belongs to another class"
        counts[cid] = counts.get(cid, 0) + 1
        most = mode.get("copies", 0) if arena else limits.get("copies_by_rarity", {}).get(c.get("rarity"), limits["copies"])
        if most and counts[cid] > most:
            return f"more than {most} copies of {cid}"
    if len(deck["cards"]) != limits["deck_size"]:
        return f"a deck needs exactly {limits['deck_size']} cards, it has {len(deck['cards'])}"
    return ""


TILE_RATIO = 2.5  # ui/tile: the game library's tile picture (format.md)


def image_size(data):
    """A PNG's, JPEG's or WebP's (width, height), or None."""
    if data[:8] == b"\x89PNG\r\n\x1a\n":
        return int.from_bytes(data[16:20], "big"), int.from_bytes(data[20:24], "big")
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        kind = data[12:16]
        if kind == b"VP8 ":
            return int.from_bytes(data[26:28], "little") & 0x3FFF, int.from_bytes(data[28:30], "little") & 0x3FFF
        if kind == b"VP8L":
            b = int.from_bytes(data[21:25], "little")
            return (b & 0x3FFF) + 1, ((b >> 14) & 0x3FFF) + 1
        if kind == b"VP8X":
            return int.from_bytes(data[24:27], "little") + 1, int.from_bytes(data[27:30], "little") + 1
        return None
    i = 2 if data[:2] == b"\xff\xd8" else len(data)
    while i + 9 < len(data):  # JPEG: the frame header (SOF0…SOF15 but DHT, JPG, DAC)
        if data[i] != 0xFF:
            return None
        marker, length = data[i + 1], int.from_bytes(data[i + 2:i + 4], "big")
        if 0xC0 <= marker <= 0xCF and marker not in (0xC4, 0xC8, 0xCC):
            return int.from_bytes(data[i + 7:i + 9], "big"), int.from_bytes(data[i + 5:i + 7], "big")
        i += 2 + length
    return None


SET_DIRS = (("art_sets", "art"), ("sound_sets", "sounds"), ("music_sets", "music"))


def _check_sets(files, man, r):
    """The art, sound and music sets of the manifest <-> the folders of art/, sounds/, music/."""
    for kind, top in SET_DIRS:
        listed = {s["id"] for s in man.get(kind, [])}
        present = {p.split("/")[1] for p in files if p.startswith(top + "/")}
        for s in sorted(listed - present):
            r.error(f"manifest.json: {kind} {s} has no files in {top}/{s}/")
        for s in sorted(present - listed):
            r.error(f"{top}/{s}/ is not listed in manifest.json {kind}")
        if len([s for s in man.get(kind, []) if s.get("default")]) > 1:
            r.error(f"manifest.json: more than one default in {kind}")


def _check_stored_once(files, man, r):
    """Every picture, sound and font once (a pack with versions, a media extension): the manifest's `files` names the
    one kept for the other paths."""
    for p, src in man.get("files", {}).items():
        if src not in files or p in files:
            r.error(f"manifest.json: files: {p} -> {src}: {src} is not in the pack" if src not in files
                    else f"manifest.json: files: {p} is in the pack too")
    first = {}
    for p, d in sorted(files.items()):
        if p.lower().endswith(MEDIA):
            other = first.setdefault(hashlib.sha256(d).digest(), p)
            if other != p:
                r.error(f"{p}: the same bytes as {other} (this pack stores each picture, sound and font once)")


def _manifest(files):
    """The manifest as a dict ({} when it is missing or broken)."""
    try:
        m = load_json(files["manifest.json"], "manifest.json")
    except (KeyError, PackError):
        return {}
    return m if isinstance(m, dict) else {}


def is_media(files):
    """Whether the files are a media extension (manifest `kind` "media", format.md §14)."""
    return _manifest(files).get("kind") == "media"


def check_files(files, base=None):
    """Every rule of format.md on the unpacked files. Returns a Report. A pack with versions (format.md §13): its paths,
    its version list, its top = the default version, then every version's view as a one-version pack. A media
    extension (§14): check_media (base: its base pack's files, when known)."""
    if is_media(files):
        return check_media(files, base)
    ids = version_ids(files)
    if not ids:
        return check_version(linked(files))
    r = Report()
    check_paths(files, r)
    man = _json(files, "manifest.json", r, "manifest.schema.json")
    if man is None or r.errors:
        return r
    if len(set(ids)) != len(ids):
        r.error("manifest.json: a version id twice")
    for v in man["versions"]:
        if v.get("dir", f"versions/{v['id']}") != f"versions/{v['id']}":
            r.error(f"manifest.json: version {v['id']}: dir must be versions/{v['id']}")
        for p, src in v.get("files", {}).items():
            if src not in files:
                r.error(f"manifest.json: version {v['id']}: files: {src} (its {p}) is not in the pack")
    _check_stored_once(files, man, r)
    default = man.get("default_version")
    if default not in ids:
        r.error(f"manifest.json: default_version {default!r} is not one of the versions")
    else:
        mine = {p: d for p, d in files.items() if is_version_file(p)}
        pre = f"versions/{default}/"
        if mine != {p[len(pre):]: d for p, d in files.items() if p.startswith(pre)}:
            r.error(f"the top's rules files, texts and decks are not those of the default version {default}")
        if man.get("rules_hash") != next(v for v in man["versions"] if v["id"] == default).get("rules_hash"):
            r.error("manifest.json: rules_hash is not the default version's")
    seen = set()
    for vid in ids:
        if not any(p.startswith(f"versions/{vid}/") for p in files):
            r.error(f"versions/{vid}/ is missing")
            continue
        sub = check_version(version_view(files, vid))
        r.errors += [f"version {vid}: {e}" for e in sub.errors]
        for w in sub.warnings:  # (the shared files' warnings come once)
            if w not in seen:
                seen.add(w)
                r.warn(f"version {vid}: {w}")
    return r


def check_version(files):
    """check_files of a one-version pack (or of a version's view)."""
    r = Report()
    check_paths(files, r)
    for need in ("manifest.json", "rules.json", "cards.json"):
        if need not in files:
            r.error(f"{need} is missing")
    if r.errors:
        return r
    man = _json(files, "manifest.json", r, "manifest.schema.json")
    rules = _json(files, "rules.json", r, "rules.schema.json")
    card_list = _json(files, "cards.json", r, "cards.schema.json")
    if man is None or rules is None or card_list is None:
        return r
    try:
        canonical(rules, "rules.json")
        canonical(card_list, "cards.json")
    except PackError as e:
        r.error(str(e))
    voc = vocabulary()
    engine_ids = {k["id"] for k in voc["keywords"]}
    cards = {}
    for c in card_list:
        if c["id"] in cards:
            r.error(f"cards.json: card {c['id']} twice")
        cards[c["id"]] = c

    def card(cid, where, kind=None):
        c = cards.get(cid)
        if c is None:
            r.error(f"{where}: unknown card {cid}")
        elif kind and c["type"] != kind:
            r.error(f"{where}: {cid} is a {c['type']}, not a {kind}")
        return c

    # rules
    for name, m in rules["mechanics"].items():
        if m["engine"] not in engine_ids:
            r.error(f"rules.json: mechanic {name} maps to {m['engine']}, not an engine keyword (docs/packs/schema/keywords.json)")
    classes = {c["id"] for c in rules["classes"]}
    if not any(c.get("neutral") for c in rules["classes"]):
        r.warn("rules.json: no class is neutral")
    for c in rules["classes"]:
        if "champion" in c:
            champ = card(c["champion"], f"rules.json class {c['id']}", "CHAMPION")
            if champ and champ["class"] != c["id"]:
                r.error(f"rules.json: champion {c['champion']} of {c['id']} is of class {champ['class']}")
    rarities = {x["id"] for x in rules["rarities"]}
    for rid in rules["limits"].get("copies_by_rarity", {}):
        if rid not in rarities:
            r.error(f"rules.json: copies_by_rarity names unknown rarity {rid}")
    sets = set(rules.get("sets", []))
    races = set(rules.get("races", []))
    if rules["start"].get("coin"):
        card(rules["start"]["coin"], "rules.json start.coin", "SPELL")
    for cid, decks in rules.get("deck_recipes", {}).items():
        card(cid, "rules.json deck_recipes")
        for i, d in enumerate(decks):
            at = f"rules.json deck_recipes.{cid}[{i}]"
            if not any(c["id"] == d["class"] and c.get("champion") for c in rules["classes"]):
                r.error(f"{at}: class {d['class']} has no champion")
            if len(d["cards"]) != rules["limits"]["deck_size"]:
                r.error(f"{at}: {len(d['cards'])} cards, not {rules['limits']['deck_size']}")
            for x in d["cards"]:
                card(x, at)
    if "default_power" in rules:
        card(rules["default_power"], "rules.json default_power", "POWER")
    elif any(c["type"] == "CHAMPION" for c in card_list):
        r.error("rules.json: default_power is missing (the engine needs it whenever the pack has champions)")
    modes = rules["modes"]
    for mname, mode in modes.items():
        for s in mode["sets"]:
            if s not in sets:
                r.error(f"rules.json: modes.{mname} uses unknown set {s}")
    for rid in modes["constructed"].get("starter_rarities", []):
        if rid not in rarities:
            r.error(f"rules.json: starter_rarities names unknown rarity {rid}")
    for cid in modes["constructed"].get("starter_core", []):
        c = card(cid, "rules.json starter_core")
        if c and not c.get("collectible"):
            r.error(f"rules.json: starter_core card {cid} is not collectible")
    if "arena" in modes:
        a = modes["arena"]
        for cls in a["classes"]:
            if cls not in classes:
                r.error(f"rules.json: arena class {cls} unknown")
        if sum(a["tier_weights"].values()) <= 0:
            r.error("rules.json: arena tier_weights add up to 0")
        for n in a.get("special_picks", []):
            if n > a["picks"]:
                r.error(f"rules.json: arena special pick {n} is after the last pick")
    ranked = rules.get("ranked")
    if ranked:
        nums = [x["rank"] for x in ranked["ranks"]]
        if nums != sorted(nums, reverse=True) or len(set(nums)) != len(nums) or nums[-1] != 1 or nums[0] != len(nums):
            r.error("rules.json: ranked.ranks must run from the lowest rank (N) down to 1, one each")
        for x in ranked["ranks"] + ([ranked["legend"]] if ranked.get("legend") else []):
            em = x.get("emblem")
            if em and "card" in em:
                card(em["card"], f"rules.json rank {x.get('rank', 'legend')} emblem")
            if em and "image" in em and em["image"] not in files:
                r.error(f"rules.json: emblem {em['image']} is not in the pack")

    # cards
    fxc = fx_catalog()
    fx_names = {"element": fxc["elements"]}
    for slot in ("cast", "hit", "play", "death"):
        fx_names[slot] = fxc[slot]
    for c in card_list:
        at = f"cards.json {c['id']}"
        if c["class"] not in classes:
            r.error(f"{at}: unknown class {c['class']}")
        for k in c.get("classes", []):
            if k not in classes:
                r.error(f"{at}: unknown class {k} in classes")
        if "rarity" in c and c["rarity"] not in rarities:
            r.error(f"{at}: unknown rarity {c['rarity']}")
        if "set" in c and sets and c["set"] not in sets:
            r.error(f"{at}: unknown set {c['set']}")
        if "race" in c and c["race"] not in races:
            r.error(f"{at}: unknown race {c['race']}")
        for k in c.get("keywords", []) + c.get("refs", []):
            if k not in rules["mechanics"]:
                r.error(f"{at}: mechanic {k} is not in rules.json mechanics")
        if c["type"] == "CHAMPION":
            if "power" in c:
                card(c["power"], f"{at} power", "POWER")
            elif "default_power" not in rules:
                r.error(f"{at}: a champion needs a power (or rules.json default_power)")
        elif "power" in c:
            r.error(f"{at}: only a CHAMPION has a power")
        if "armor" in c and c["type"] != "CHAMPION":
            r.error(f"{at}: only a CHAMPION (a hero card) has armor")
        if "script" in c and c["script"].split("#")[0] not in files:
            r.error(f"{at}: script {c['script'].split('#')[0]} is not in the pack")
        for slot, name in c.get("fx", {}).items():
            if name not in fx_names[slot]:
                r.warn(f"{at}: fx.{slot} {name!r} is not in the catalog (the client shows its default)")
        for slot, name in c.get("sounds", {}).items():
            if not any(p.startswith("sounds/") and p.rsplit("/", 1)[1].rsplit(".", 1)[0] == name for p in files):
                r.warn(f"{at}: sound {name} is in no sound set")

    # manifest and the files it names
    langs = man["locales"]
    if man["default_locale"] not in langs:
        r.error("manifest.json: default_locale is not in locales")
    if man.get("rules_hash") and man["rules_hash"] != rules_hash(files):
        r.error("manifest.json: rules_hash does not match the pack (rebuild it)")
    for key in ("card_back", "logo"):
        if man.get(key) and man[key] not in files:
            r.error(f"manifest.json: {key} {man[key]} is not in the pack")
    for key, mark in man.get("set_marks", {}).items():
        if mark.get("icon") and mark["icon"] not in files:
            r.error(f"manifest.json: set_marks.{key} icon {mark['icon']} is not in the pack")
    for p in sorted(f for f in files if f.rsplit(".", 1)[0] == "ui/tile"):
        size = image_size(files[p])
        if size and abs(size[0] / size[1] - TILE_RATIO) > 0.25:
            r.warn(f"{p}: {size[0]}x{size[1]}; the game library shows it at 5:2 (750x300): it is cut")
    if "ui/theme.json" in files:
        theme = _json(files, "ui/theme.json", r, "theme.schema.json")
        refs = [] if theme is None else [theme.get(k, {}).get(f) for k, f in
                                         (("fonts", "title"), ("fonts", "body"), ("button", "texture"), ("panel", "texture"),
                                          ("menu", "crest"))]
        for f in refs:
            if f and f not in files:
                r.error(f"ui/theme.json: {f} is not in the pack")
    _check_sets(files, man, r)
    # a card with no picture in any set is drawn on purpose (the cards after Naxxramas): no warning for it
    pictured = {p.split("/")[2].rsplit(".", 1)[0] for p in files if p.startswith("art/") and p.count("/") == 2
                and p.lower().endswith(IMAGES)}
    for s in man.get("art_sets", []):
        stems = {p.split("/")[2].rsplit(".", 1)[0] for p in files if p.startswith(f"art/{s['id']}/") and p.lower().endswith(IMAGES)}
        p = f"art/{s['id']}/framing.json"
        framed = _json(files, p, r, "framing.schema.json") if p in files else None
        lost = sorted(set(framed or {}) - stems)
        if lost:
            r.warn(f"{p}: {len(lost)} cards with no picture in the set ({', '.join(lost[:5])})")
        unknown = sorted(stems - cards.keys())
        if unknown:
            r.warn(f"art/{s['id']}/: {len(unknown)} pictures of no card ({', '.join(unknown[:5])})")
        missing = sorted((cards.keys() & pictured) - stems)
        if missing and s.get("default"):
            r.warn(f"art/{s['id']}/: no picture for {len(missing)} cards ({', '.join(missing[:5])})")

    # locales and layouts
    for p in sorted(x for x in files if x.startswith(("locales/", "layout/"))):
        lang = p.split("/")[1][:-5]
        if lang not in langs:
            r.error(f"{p}: {lang} is not in manifest.json locales")
    for lang in langs:
        p = f"locales/{lang}.json"
        if p not in files:
            r.error(f"{p} is missing (manifest.json lists {lang})")
            continue
        loc = _json(files, p, r, "locale.schema.json")
        if loc is None:
            continue
        names = loc.get("cards", {})
        for cid in names:
            if cid not in cards:
                r.warn(f"{p}: text of unknown card {cid}")
        nameless = [cid for cid in cards if not names.get(cid, {}).get("name")]
        if nameless:
            (r.error if lang == man["default_locale"] else r.warn)(
                f"{p}: {len(nameless)} cards without a name ({', '.join(nameless[:5])})")
        if lang == man["default_locale"]:
            kinds = {k["id"]: k["kind"] for k in voc["keywords"]}
            used = {k for c in card_list for k in c.get("keywords", [])}
            for k in sorted(used):
                engine = rules["mechanics"].get(k, {}).get("engine")
                if kinds.get(engine) in ("keyword", "hook") and k not in loc.get("mechanics", {}):
                    r.warn(f"{p}: mechanic {k} has no name or tip")
    for p in sorted(x for x in files if x.startswith("layout/")):
        lay = _json(files, p, r, "layout.schema.json")
        if lay is not None:
            stray = [cid for cid in lay if cid not in cards]
            if stray:
                r.warn(f"{p}: layout of {len(stray)} unknown cards")

    # decks and missions
    for p in sorted(x for x in files if x.startswith("decks/")):
        d = _json(files, p, r, "deck.schema.json")
        if d is not None:
            why = deck_error(d, cards, rules)
            if why:
                r.error(f"{p}: illegal deck: {why}")
    for p in sorted(x for x in files if x.startswith("missions/")):
        m = _json(files, p, r, "mission.schema.json")
        if m is None:
            continue
        card(m["champion"], f"{p} champion", "CHAMPION")
        card(m["boss"], f"{p} boss", "CHAMPION")
        if "boss_power" in m:
            card(m["boss_power"], f"{p} boss_power", "POWER")
        for cid in m["player"]["hand"] + m["player"]["deck"] + m["boss_deck"] + ([m["reward"]] if "reward" in m else []):
            card(cid, p)
        if m.get("script") and m["script"].split("#")[0] not in files:
            r.error(f"{p}: script {m['script']} is not in the pack")
    check_tutorial(files, r, man, rules, card)
    return r


def check_tutorial(files, r, man, rules, card):
    """tutorial.json (format.md §12): its missions exist, its cards, champions and pictures are in the pack,
    every text it names is in the default locale (other languages: warnings), every hint a mission uses has a rule."""
    has_missions = any(p.startswith("missions/") for p in files)
    if "tutorial.json" not in files:
        if has_missions:
            r.warn("missions/ without tutorial.json: the client shows no tutorial")
        return
    t = _json(files, "tutorial.json", r, "tutorial.schema.json")
    if t is None:
        return
    base = man["default_locale"]
    locs = {}
    for lang in man["locales"]:
        try:
            locs[lang] = load_json(files[f"locales/{lang}.json"])
        except (KeyError, PackError):
            pass  # reported with the locales

    def text(path, where, required=True):
        for lang, loc in locs.items():
            v = loc
            for k in path:
                v = v.get(k) if isinstance(v, dict) else None
            if not isinstance(v, str) or not v.strip():
                (r.error if lang == base and required else r.warn)(
                    f"{where}: no text {'.'.join(path)} in locales/{lang}.json")

    seen = set()
    for i, ms in enumerate(t["missions"]):
        at = f"tutorial.json missions[{i}]"
        n = ms["id"]
        if n in seen:
            r.error(f"{at}: mission {n} twice")
        seen.add(n)
        p = f"missions/{n}.json"
        if p not in files:
            r.error(f"{at}: {p} is not in the pack")
            continue
        try:
            m = load_json(files[p], p)
        except PackError:
            continue  # reported with the missions
        text(["missions", str(n), "intro"], at)
        for k in ("start", "hurt", "defeat"):
            text(["missions", str(n), "lines", k], at, required=False)
        if m.get("reward"):
            text(["missions", str(n), "reward_line"], at, required=False)
        for h in m.get("hints", []):
            if h not in t.get("hints", {}):
                r.error(f"{p}: hint {h} has no rule in tutorial.json hints")
            text(["hints", h], p)
        for j, page in enumerate(ms.get("intro", [])):
            where = f"{at}.intro[{j}]"
            text(["tutorial", page["title"]], where)
            text(["tutorial", page["text"]], where)
            cards = 0
            for it in page.get("items", []):
                if "card" in it:
                    card(it["card"], where)
                    cards += 1
                elif "hero" in it:
                    card(it["hero"], where, "CHAMPION")
                elif "picture" in it and it["picture"] not in files:
                    r.error(f"{where}: picture {it['picture']} is not in the pack")
                elif "note" in it:
                    text(["tutorial", it["note"]], where)
                    if isinstance(it.get("to"), dict) and it["to"]["card"] >= cards:
                        r.error(f"{where}: note {it['note']} points at card {it['to']['card']}, the page has {cards} before it")
    for h, conds in t.get("hints", {}).items():
        for c in conds:
            for cid in c.get("cards", []):
                card(cid, f"tutorial.json hints.{h}")
            if c.get("keyword") and c["keyword"] not in rules.get("mechanics", {}):
                r.warn(f"tutorial.json hints.{h}: keyword {c['keyword']} is not in rules.json mechanics")


# --- zip ---------------------------------------------------------------------------------------

def read_pack(path):
    """path -> bytes of every file in a .cardpack, refusing what a pack may not hold."""
    size = Path(path).stat().st_size
    if size > LIMITS["pack"]:
        raise PackError(f"{path}: {size} bytes, more than {LIMITS['pack']}")
    files = {}
    with zipfile.ZipFile(path) as z:
        infos = z.infolist()
        if len(infos) > LIMITS["files"] + 100:
            raise PackError(f"{len(infos)} entries")
        if sum(i.file_size for i in infos) > LIMITS["unpacked"]:
            raise PackError("too big unpacked")
        for i in infos:
            if i.is_dir():
                continue
            if i.flag_bits & 0x1:
                raise PackError(f"{i.filename}: encrypted")
            if stat.S_ISLNK(i.external_attr >> 16):
                raise PackError(f"{i.filename}: a symbolic link")
            if i.file_size > LIMITS["file"] or (i.compress_size and i.file_size / i.compress_size > LIMITS["ratio"]):
                raise PackError(f"{i.filename}: too big or too compressed")
            if i.filename in files:
                raise PackError(f"{i.filename}: twice in the zip")
            files[i.filename] = z.read(i)
    return files


def write_pack(files, out):
    """A zip with sorted entries, fixed times and attributes: the same files give the same bytes
    (with the same zlib)."""
    out = Path(out)
    out.parent.mkdir(parents=True, exist_ok=True)
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        for p in sorted(files, key=str.encode):
            zi = zipfile.ZipInfo(p, ZIP_TIME)
            zi.create_system = 3
            zi.external_attr = (stat.S_IFREG | 0o644) << 16
            zi.compress_type = zipfile.ZIP_STORED if p.lower().endswith(NO_COMPRESS) else zipfile.ZIP_DEFLATED
            z.writestr(zi, files[p], compresslevel=9)
    tmp = out.with_name(f"{out.name}.{os.getpid()}.tmp")  # (whole or not at all: a reader never sees half a pack)
    tmp.write_bytes(buf.getvalue())
    tmp.replace(out)


# --- building from a source folder -------------------------------------------------------------

class Build:
    def __init__(self, src):
        self.src = Path(src)
        self.files = {}
        self.cards = None
        self.locales = {}  # lang -> dict (starts as the source's locales/<lang>.json)
        self.manifest = None
        self.rules = None

    def loc(self, lang):
        return self.locales.setdefault(lang, {})

    def put(self, lang, value, *keys):
        """Sets locales[lang][k1][k2]... = value unless the source already has it."""
        d = self.loc(lang)
        for k in keys[:-1]:
            d = d.setdefault(k, {})
        d.setdefault(keys[-1], value)


def _match(name, pats):
    return any(fnmatch.fnmatchcase(name, p) for p in pats)


def step_copy(b, root, s):
    src = root / s["from"]
    if not src.is_dir():
        raise PackError(f"copy: {src} is not a folder")
    n = 0
    for f in sorted(src.iterdir()):
        if f.is_file() and _match(f.name, s["files"]) and not _match(f.name, s.get("except", [])) \
                and not f.name.endswith(".import"):
            b.files[f"{s['to']}/{f.name}"] = f.read_bytes()
            n += 1
    if n == 0:
        raise PackError(f"copy: nothing matched in {src}")
    if s["to"].startswith("art/") and (src / "framing.json").is_file():  # the pictures' framing goes with them
        add_framing(b.files, f"{s['to']}/framing.json", (src / "framing.json").read_bytes())


def add_framing(files, path, data, under=False):
    """art/<set>/framing.json from several folders (the pack's own, its copies, its bases', each --art-set folder)
    is one file: each adds its cards, the later one wins for a card both name (under: the earlier one wins)."""
    old = load_json(files[path], path) if path in files else {}
    new = load_json(data, path)
    files[path] = pretty({**new, **old} if under else {**old, **new})


## HearthstoneJSON's card fields -> the pack's (cards.md); the others are the same in both.
HS_FIELDS = {"cardClass": "class", "mechanics": "keywords", "referencedTags": "refs", "spellDamage": "spell_power",
             "overload": "mana_lock", "elite": "unique", "dbfId": "code_id", "legacyDbfId": "legacy_code_id"}
HS_KEPT = ("cardClass", "rarity", "set", "collectible", "cost", "attack", "health", "durability", "race", "mechanics",
           "referencedTags", "spellDamage", "overload", "elite", "dbfId", "legacyDbfId", "classes")
## The packs' languages and HearthstoneJSON's names of them (packs/classic/recipe.json).
HS_LOCALES = {"en": "enUS", "ru": "ruRU", "de": "deDE", "fr": "frFR", "es": "esES", "pt_BR": "ptBR", "it": "itIT",
              "pl": "plPL"}


def hs_card(c, rename):
    """A HearthstoneJSON card as a card of cards.json (without its name and text: those go to the locales)."""
    card = {"id": c["id"], "type": rename.get(c["type"], c["type"])}
    for a in HS_KEPT:
        if c.get(a) is not None and c[a] is not False and c[a] != []:
            card[HS_FIELDS.get(a, a)] = c[a]
    return card


def code_aliases(latest, ids):
    """{card id: [dbfId…]} of the later reprints of each card of ids (`VAN_X` is X's) in a newer HearthstoneJSON
    cards.json (latest): the collectible cards whose id is that id with a prefix (`CORE_X`, `CORE_VAN_X`, `X` itself for
    `VAN_X`), so deck codes from today's sites import (data/code_aliases.json: `pack.py aliases`)."""
    by_id = {}
    for c in latest:
        if c.get("collectible"):
            by_id[c["id"]] = c["dbfId"]
    out = {}
    for cid in sorted(set(ids)):
        base = cid.removeprefix("VAN_")
        nums = sorted(n for y, n in by_id.items() if y != cid and (y == base or y.endswith("_" + base)))
        if nums:
            out[cid] = nums
    return out


def step_hsjson(b, root, s):
    """Cards and their names and texts from HearthstoneJSON (data/cards.json). `from`, `patch` and `texts` may
    be lists (packs/naxx: Classic's cards and patch, then its own; a later patch wins for a field it names).
    `texts` (relative to root): card id -> {name?, text?: {HS locale: text}}, over HearthstoneJSON's.
    `aliases` (data/code_aliases.json): card id -> its reprints' numbers, the card's `code_aliases`."""
    many = lambda v: v if isinstance(v, list) else [v] if v else []  # noqa: E731
    aliases = {}
    for f in many(s.get("aliases")):
        aliases.update(load_json((root / f).read_bytes(), f))
    data = [c for f in many(s["from"]) for c in load_json((root / f).read_bytes(), f)]
    patch = {}
    for f in many(s.get("patch")):
        for cid, fields in load_json((b.src / f).read_bytes(), f).items():
            patch.setdefault(cid, {}).update(fields)
    texts = {}
    for f in many(s.get("texts")):
        texts.update(load_json((root / f).read_bytes(), f))
    data = [{**c, **texts.get(c["id"], {})} for c in data]
    out = []
    for c in sorted(data, key=lambda c: c["id"]):
        card = hs_card(c, s.get("rename", {}))
        if c["id"] in aliases:
            card["code_aliases"] = aliases[c["id"]]
        card.update(patch.get(c["id"], {}))
        card = {k: v for k, v in card.items() if v is not None}  # a patch's null removes a field
        out.append(card)
        for lang, hs in s["locales"].items():
            for field in ("name", "text"):
                t = c.get(field, {}).get(hs)
                if t:
                    b.put(lang, t, "cards", c["id"], field)
    unknown = sorted(set(patch) - {c["id"] for c in out})
    if unknown:
        raise PackError(f"{s["patch"]}: unknown cards {unknown[:5]}")
    b.cards = out


def step_keywords(b, root, s):
    for name, kw in load_json((root / s["from"]).read_bytes(), s["from"]).items():
        for field, to in (("name", "name"), ("text", "tip")):
            for lang, t in kw.get(field, {}).items():
                b.put(lang, t, "mechanics", name, to)


def step_voice(b, root, s):
    for cid, kinds in load_json((root / s["from"]).read_bytes(), s["from"]).items():
        for kind, by_lang in kinds.items():
            if isinstance(by_lang, dict):
                for lang, t in by_lang.items():
                    b.put(lang, t, "voice", cid, kind)


def step_translate(b, root, s):
    """Fills sections of the other languages from the default language's English strings, looked up in
    the game's UI translations (data/i18n/<lang>.json: English -> text)."""
    base = b.manifest["default_locale"]

    def walk(src, keys, table, lang):
        for k, v in src.items():
            if isinstance(v, dict):
                walk(v, keys + [k], table, lang)
            elif isinstance(v, str) and v in table:
                b.put(lang, table[v], *keys, k)

    for lang in b.manifest["locales"]:
        f = root / s["from"] / f"{lang}.json"
        if lang == base or not f.exists():
            continue
        table = load_json(f.read_bytes(), str(f))
        for sec in s["sections"]:
            walk(b.loc(base).get(sec, {}), [sec], table, lang)


def step_locales(b, root, s):
    """Another pack's hand-written texts (`from`: a folder of <lang>.json; only `sections`), under this pack's own:
    packs/naxx takes Classic's classes, races, mechanics… so a fix there reaches both."""
    def fill(dst, src):
        for k, v in src.items():
            if isinstance(v, dict):
                fill(dst.setdefault(k, {}), v)
            else:
                dst.setdefault(k, v)
    for f in sorted((root / s["from"]).glob("*.json")):
        loc = load_json(f.read_bytes(), str(f))
        fill(b.loc(f.stem), {k: v for k, v in loc.items() if k in s["sections"]})


def step_rank_names(b, root, s):
    """A rank whose emblem is a card is named after that card (as the Classic client did)."""
    for x in (b.rules.get("ranked") or {}).get("ranks", []):
        cid = (x.get("emblem") or {}).get("card")
        for lang in b.manifest["locales"]:
            name = b.loc(lang).get("cards", {}).get(cid, {}).get("name")
            if name:
                b.put(lang, name, "ranks", str(x["rank"]))


def step_source(b, root, s):
    """A pack source written in its own shape (packs/neon): drops source-only card fields and files, moves files
    (pictures of the pack into ui/), takes each locale's `pack` {name, description} into the manifest
    and its `terms` into `ui` (keys lowercased)."""
    if s.get("drop_card_fields") and "cards.json" in b.files:
        cards = load_json(b.files["cards.json"], "cards.json")
        b.files["cards.json"] = pretty([{k: v for k, v in c.items() if k not in s["drop_card_fields"]} for c in cards])
    names = b.locales.get(b.manifest.get("default_locale", "en"), {}).get("decks", {})
    for p in [p for p in b.files if p.startswith("decks/") and p.endswith(".json")]:
        d = load_json(b.files[p], p)
        if "id" in d and "name" not in d:  # {id, …} -> {name: the deck's name in the default locale, …}
            d = {"name": names.get(d["id"], d["id"]), **{k: v for k, v in d.items() if k != "id"}}
            b.files[p] = pretty(d)
    for f in s.get("drop_files", []):
        b.files.pop(f, None)
    for frm, to in s.get("move", {}).items():
        if frm not in b.files:
            raise PackError(f"source: {frm} is not in the source")
        b.files[to] = b.files.pop(frm)
    for lang, loc in b.locales.items():
        meta = loc.pop("pack", {})
        for k in ("name", "description"):
            if k in meta:
                b.manifest.setdefault(k, {}).setdefault(lang, meta[k])
        for k, v in loc.pop("terms", {}).items():
            loc.setdefault("ui", {}).setdefault(k.lower(), v)


STEPS = {"source": step_source, "copy": step_copy, "hsjson": step_hsjson, "keywords": step_keywords, "voice": step_voice,
         "locales": step_locales,
         "translate": step_translate, "rank_names": step_rank_names}

# --- packs built on another pack (recipe `base`: classic -> naxx -> gvg -> …) -----------------------

## The sections of a base pack's own texts (locales/<lang>.json) a pack built on it takes, under its own.
INHERITED_SECTIONS = ["classes", "races", "rarities", "mechanics", "ranks", "cards", "sets"]
## The files of a base pack's source folder a pack built on it takes (its own win): card scripts, fonts, the
## pictures of its own cards (packs/naxx/art: a pack stands alone) and its set marks.
INHERITED_FILES = ("scripts/**/*.lua", "ui/fonts/*.ttf", "ui/fonts/*.otf", "ui/fonts/*.txt", "art/*/*.webp", "art/*/*.jpg",
                   "art/*/*.png", "art/*/framing.json", "ui/set_*.png")


def _many(v):
    return v if isinstance(v, list) else [v] if v else []


def _abs_hsjson(s, root, src):
    """An hsjson step with absolute paths (`from`, `texts` from root, `patch` from the pack's folder), so steps of
    several packs' recipes can be merged into one."""
    s = dict(s)
    for k, base in (("from", root), ("texts", root), ("aliases", root), ("patch", src)):
        if k in s:
            s[k] = [str((base / f).resolve()) for f in _many(s[k])]
    return s


def recipe_steps(src, _seen=()):
    """(steps, bases) of the pack source src: the steps to run as [(root, step)] and the source folders of the packs
    it is built on, the nearest first. A recipe with `base` (the base pack's folder, relative to this one) runs the
    base's steps (all of them, recursively), but `skip` (globs) leaves out the base's `copy` steps whose `to` matches
    (`layout`); its own `hsjson` step adds to the base's one (`from`, `patch`, `texts` appended in order:
    a later patch wins) and its other steps come after (a step the base already has is not run twice)."""
    src = Path(src).resolve()
    if src in _seen:
        raise PackError(f"{src}/recipe.json: the bases go round in a circle")
    f = src / "recipe.json"
    r = load_json(f.read_bytes(), str(f)) if f.exists() else {}
    root = (src / r.get("root", ".")).resolve()
    for s in r.get("steps", []):
        if s.get("do") not in STEPS:
            raise PackError(f"{f}: unknown step {s.get('do')}")
    own = [(root, _abs_hsjson(s, root, src) if s["do"] == "hsjson" else s) for s in r.get("steps", [])]
    if not r.get("base"):
        return own, []
    base = (src / r["base"]).resolve()
    if not base.is_dir():
        raise PackError(f"{f}: base {r['base']} is not a folder")
    steps, bases = recipe_steps(base, _seen + (src,))
    steps = [x for x in steps if not (x[1]["do"] == "copy" and _match(x[1]["to"], _many(r.get("skip"))))]
    for root_, s in own:
        hs = next((i for i, (_, y) in enumerate(steps) if y["do"] == "hsjson"), None)
        if s["do"] == "hsjson" and hs is not None:
            was = steps[hs][1]
            merged = {**was, **s, **{k: _many(was.get(k)) + _many(s.get(k)) for k in ("from", "patch", "texts")}}
            steps[hs] = (steps[hs][0], merged)
        elif (root_, s) not in steps:
            steps.append((root_, s))
    return steps, [base] + bases


def inherit(b, base):
    """The base pack's own files (INHERITED_FILES) and texts (INHERITED_SECTIONS) under what the pack has already."""
    for pat in INHERITED_FILES:
        for f in sorted(base.glob(pat)):
            if f.is_file() and f.name == "framing.json":
                add_framing(b.files, f.relative_to(base).as_posix(), f.read_bytes(), under=True)
            elif f.is_file() and not f.name.startswith("."):
                b.files.setdefault(f.relative_to(base).as_posix(), f.read_bytes())
    if (base / "locales").is_dir():
        step_locales(b, base, {"from": "locales", "sections": INHERITED_SECTIONS})


def bundle_in_client(src):
    """Whether the game's builds, its release files and the server carry this pack (recipe `bundle_in_client`, default
    true): Classic (packs/eras) and Neon. The others are the megapack's bases, built for tests (tools/build_packs.sh)."""
    f = Path(src) / "recipe.json"
    return load_json(f.read_bytes(), str(f)).get("bundle_in_client", True) is not False if f.exists() else True


def _recipe(src):
    f = Path(src) / "recipe.json"
    return load_json(f.read_bytes(), str(f)) if f.exists() else {}


def up_to_date(src, out):
    """Whether out is newer than everything a build of src reads: its folder, its bases' folders, the files and
    folders its steps name (data/*.json, art/…), the schemas and this script (build --if-changed); a pack with versions:
    its folder and what each version's base pack is built from."""
    out = Path(out)
    outs = [out] + [out.with_name(f"{m['name']}.cardpack") for m in _recipe(src).get("media", [])]  # (its extensions)
    if not all(o.exists() for o in outs):
        return False
    built = min(o.stat().st_mtime for o in outs)

    def stamped(p):  # a folder's own time changes when a file in it is added or removed
        if p.is_dir():
            for d, _, files in os.walk(p):
                yield Path(d)
                yield from (Path(d, f) for f in files)
        else:
            yield p
    try:
        return all(f.stat().st_mtime < built for p in _inputs(src) for f in stamped(p))
    except (OSError, PackError):  # (a missing input: build, and let the build say what is wrong)
        return False


def _inputs(src):
    """The files and folders a build of the pack source src reads (up_to_date)."""
    src = Path(src)
    paths = [src, SCHEMAS, Path(__file__)]
    if "versions" in _recipe(src):
        for base in sorted({_version_patch(src, v["id"])["base"] for v in _recipe(src)["versions"]}):
            paths += _inputs(src.parent / base)
        return paths
    steps, bases = recipe_steps(src)
    return paths + list(bases) + [root / p for root, s in steps for k in ("from", "texts", "patch", "aliases") for p in _many(s.get(k))]


def build(src, out=None, art_sets=(), sound_sets=(), voice=None, music_sets=()):
    """Builds the pack in folder src; writes it to out if given. Returns (files, report). A recipe's `media` (format.md
    §14) takes media extensions out of it: report.extensions is {name: its files}, written next to out as
    <name>.cardpack; their errors are the report's too."""
    src = Path(src)
    recipe = _recipe(src)
    versions = "versions" in recipe
    files, manifest = build_versions(src) if versions else _build_one(src)
    media = [split_media(files, manifest, src, spec) for spec in recipe.get("media", [])]
    add_local_sets(files, manifest, art_sets, sound_sets, voice, music_sets)
    if versions:
        link_duplicates(files, manifest)
    files["manifest.json"] = pretty(manifest)
    report = check_files(files)
    for name, ext in media:
        sub = check_files(ext, files)
        report.errors += [f"{name}: {e}" for e in sub.errors]
        report.warnings += [f"{name}: {w}" for w in sub.warnings]
        report.extensions[name] = ext
    if out and not report.errors:
        write_pack(files, out)
        for name, ext in media:
            write_pack(ext, Path(out).with_name(f"{name}.cardpack"))
    return files, report


def _build_one(src):
    """(files, manifest) of a one-version pack source: its files, its bases' and its recipe's steps."""
    src = Path(src)
    b = Build(src)
    skip = {"recipe.json"}
    for f in sorted(src.rglob("*")):
        rel = f.relative_to(src).as_posix()
        if not f.is_file() or rel in skip or rel.startswith("media/") or rel.endswith((".patch.json", ".texts.json")) or f.name.startswith(".") \
                or f.name.endswith(".import"):
            continue
        if rel.startswith("locales/") and rel.endswith(".json"):
            b.locales[f.stem] = load_json(f.read_bytes(), rel)
            continue
        b.files[rel] = f.read_bytes()
    b.manifest = load_json(b.files.get("manifest.json", b"{}"), "manifest.json")
    b.rules = load_json(b.files.get("rules.json", b"{}"), "rules.json")
    steps, bases = recipe_steps(src)
    for base in bases:  # the nearest base first: what the pack has wins, then the nearer base
        inherit(b, base)
    for root, s in steps:
        STEPS[s["do"]](b, root, s)
    if b.cards is not None:
        b.files["cards.json"] = pretty(b.cards)
    for lang, loc in b.locales.items():
        b.files[f"locales/{lang}.json"] = pretty(loc)
    cards = load_json(b.files.get("cards.json", b"[]"), "cards.json")
    b.manifest["fx"] = sorted({v for c in cards for v in c.get("fx", {}).values()})
    b.manifest["rules_hash"] = rules_hash(b.files)
    return b.files, b.manifest


def add_local_sets(files, manifest, art_sets=(), sound_sets=(), voice=None, music_sets=()):
    """The builder's own sets (--art-set, --sound-set, --music-set id=folder) and recordings (--voice folder), marked
    local: never distributed."""
    for opt, top, kind, exts, specs in (("--art-set", "art", "art_sets", IMAGES, art_sets),
                                        ("--sound-set", "sounds", "sound_sets", AUDIO, sound_sets),
                                        ("--music-set", "music", "music_sets", AUDIO, music_sets)):
        for spec in specs:
            set_id, _, folder = spec.partition("=")
            folder = Path(folder).expanduser().resolve()
            if not re.match(r"^[a-z0-9_]{1,32}$", set_id) or not folder.is_dir():
                raise PackError(f"{opt} {spec}: want id=folder")
            if folder == (REPO / "art/original").resolve():
                raise PackError("art/original never goes into a pack")
            n = 0
            for f in sorted(folder.iterdir()):
                if f.is_file() and f.suffix.lower() in exts and PATH_RE.match(f.name):
                    files[f"{top}/{set_id}/{f.name}"] = f.read_bytes()
                    n += 1
            if not n:
                raise PackError(f"{opt} {spec}: no files")
            if top == "art" and (folder / "framing.json").is_file():
                add_framing(files, f"art/{set_id}/framing.json", (folder / "framing.json").read_bytes())
            if not any(s["id"] == set_id for s in manifest.get(kind, [])):  # (one set from several folders)
                manifest.setdefault(kind, []).append({"id": set_id, "local": True})
    for v in [voice] if isinstance(voice, (str, Path)) else voice or []:  # voice/<lang>/<card id>_<kind>.opus, marked local
        folder = Path(v).expanduser().resolve()
        langs = [d for d in sorted(folder.iterdir()) if d.is_dir()] if folder.is_dir() else []
        n = 0
        for d in langs:
            for f in sorted(d.iterdir()):
                if f.is_file() and f.suffix.lower() in AUDIO and PATH_RE.match(f.name):
                    files[f"voice/{d.name}/{f.name}"] = f.read_bytes()
                    n += 1
        if not n:
            raise PackError(f"--voice {v}: want a folder of <lang>/<card id>_<kind>.opus")
        files["voice/LOCAL.md"] = (b"Local recordings added by tools/pack.py --voice: the builder's own files, "
                                   b"never to be uploaded or sent.\n")


# --- a pack with versions (format.md §13: packs/eras) ------------------------------------------------

## The fields of a version patch (packs/eras/versions/<id>/patch.json; packs/eras/README.md).
PATCH_KEYS = {"base", "build", "about", "cards", "add", "remove", "behaviour", "sets", "deck_recipes", "sources"}
## The fields of a version in recipe.json; the manifest's entry adds build (the patch's), dir and rules_hash.
RECIPE_VERSION_KEYS = {"id", "patch", "date", "era", "name", "formats"}
RENAME = {"HERO": "CHAMPION", "HERO_POWER": "POWER"}


def _version_patch(src, vid):
    f = Path(src) / "versions" / vid / "patch.json"
    p = load_json(f.read_bytes(), str(f))
    bad = sorted(set(p) - PATCH_KEYS)
    if bad or not isinstance(p.get("base"), str):
        raise PackError(f"{f}: {'unknown fields ' + ', '.join(bad) if bad else 'no base'} (packs/eras/README.md)")
    return p


def apply_version_patch(vf, patch, where):
    """A base pack's rules files, texts, layout and decks (vf: path -> bytes) changed by a version patch: card fields
    (HearthstoneJSON's names or the pack's; null, false or [] takes a field away), names and texts in every language
    of the pack (HearthstoneJSON locales), cards added (HearthstoneJSON objects) and removed, rules.json `behaviour`
    flags, `sets` the version adds (to rules.json `sets` and constructed decks: a card given before its set came out),
    `deck_recipes` (card id -> its decks, null takes them away). A card whose text changes loses its hand-tuned layout."""
    cards = {c["id"]: c for c in load_json(vf["cards.json"], "cards.json")}
    locs = {p[len("locales/"):-5]: load_json(d, p) for p, d in vf.items() if p.startswith("locales/")}
    lays = {p: load_json(d, p) for p, d in vf.items() if p.startswith("layout/")}

    def texts(cid, c):
        for field in ("name", "text"):
            if field not in c:
                continue
            missing = [hs for lang, hs in HS_LOCALES.items() if lang in locs and not (c[field] or {}).get(hs)]
            if missing:
                raise PackError(f"{where}: {cid} {field} has no {', '.join(missing)} (every language of the pack)")
            for lang, loc in locs.items():
                loc.setdefault("cards", {}).setdefault(cid, {})[field] = c[field][HS_LOCALES[lang]]
        if "text" in c:
            for lay in lays.values():
                lay.pop(cid, None)

    for cid in patch.get("remove", []):
        if cards.pop(cid, None) is None:
            raise PackError(f"{where}: remove: no card {cid} in the base")
        for loc in locs.values():
            loc.get("cards", {}).pop(cid, None)
        for lay in lays.values():
            lay.pop(cid, None)
    for c in patch.get("add", []):
        if c["id"] in cards:
            raise PackError(f"{where}: add: {c['id']} is in the base already (change it in cards)")
        cards[c["id"]] = hs_card(c, RENAME)
        texts(c["id"], c)
    for cid, ch in patch.get("cards", {}).items():
        if cid not in cards:
            raise PackError(f"{where}: cards: no card {cid} in the base")
        for k, v in ch.items():
            if k in ("name", "text", "id"):
                continue
            if v is None or v is False or v == []:
                cards[cid].pop(HS_FIELDS.get(k, k), None)
            else:
                cards[cid][HS_FIELDS.get(k, k)] = v
        texts(cid, ch)
    if patch.get("behaviour") or patch.get("sets") or patch.get("deck_recipes"):
        rules = load_json(vf["rules.json"], "rules.json")
        recipes = rules.setdefault("deck_recipes", {})
        for cid, decks in patch.get("deck_recipes", {}).items():
            if decks is None:
                recipes.pop(cid, None)
            else:
                recipes[cid] = decks
        if not recipes:
            del rules["deck_recipes"]
        for s in patch.get("sets", []):
            for have in (rules["sets"], rules["modes"]["constructed"]["sets"]):
                if s not in have:
                    have.append(s)
        beh = rules.setdefault("behaviour", {})
        for k, v in patch.get("behaviour", {}).items():
            if v is None:
                beh.pop(k, None)
            else:
                beh[k] = v
        if not beh:
            del rules["behaviour"]
        vf["rules.json"] = pretty(rules)
    if patch.get("cards") or patch.get("add") or patch.get("remove"):
        vf["cards.json"] = pretty([cards[k] for k in sorted(cards)])
        for lang, loc in locs.items():
            vf[f"locales/{lang}.json"] = pretty(loc)
        for p, lay in lays.items():
            vf[p] = pretty(lay)
    return vf


def version_periods(fm, vlist):
    """{version id: (formats, arena)} by packs/eras/formats.json: each version gets the formats ({"standard": …, "wild":
    … or None}) and the Arena of the period in force for most of its life (its date to the day before the next
    version's: of the recipe or of the game's versions, formats.json `versions`; the last one's to `until`), counting
    the days of the periods that hold the same."""
    return most_of_life(fm["periods"], fm["until"], fm.get("versions", {}), vlist, "formats.json",
                        lambda p: {"standard": p["standard"], "wild": p["wild"]}, lambda p: p["arena"])


def most_of_life(ps, until, game_versions, vlist, where, *vals):
    """{version id: (val(period) for each of vals)}: the value of the periods (each {from, …}, to the next one's; the
    last to `until`) that holds for most of the version's life (its date to the day before the next version's: of
    vlist or of the game's versions {id: date}), counting the days of the periods that give the same."""
    day = date.fromisoformat
    ends = [day(p["from"]) for p in ps[1:]] + [day(until) + timedelta(days=1)]
    starts = sorted({day(v["date"]) for v in vlist} | {day(d) for d in game_versions.values()})
    out = {}
    for v in vlist:
        start = day(v["date"])
        end = next((d for d in starts if d > start), ends[-1])
        days = tuple({} for _ in vals)
        for p, p_end in zip(ps, ends):
            n = (min(end, p_end) - max(start, day(p["from"]))).days
            for d, val in zip(days, vals):
                if n > 0:
                    key = json.dumps(val(p), sort_keys=True)
                    d[key] = d.get(key, 0) + n
        if not days[0]:
            raise PackError(f"{where}: no period in the life of version {v['id']} ({v['date']})")
        out[v["id"]] = tuple(json.loads(max(d.items(), key=lambda x: x[1])[0]) for d in days)
    return out


def apply_formats(vf, formats, arena, v, where):
    """A version's rules.json with its formats (rules.json `formats`) and Arena (`modes.arena` `sets`, `banned`,
    `extra`: the cards of them the version has) by version_periods; its recipe `formats` must be those."""
    rules = load_json(vf["rules.json"], "rules.json")
    cards = {c["id"] for c in load_json(vf["cards.json"], "cards.json")}
    have = ["standard"] + (["wild"] if formats["wild"] else [])
    if v.get("formats", have) != have:
        raise PackError(f"{where}: recipe formats {v['formats']}, formats.json gives {have} for most of its life")
    rules["formats"] = {k: {x: y for x, y in formats[k].items() if y} for k in have}
    missing = [c for c in arena["extra"] if c not in cards]
    if missing:
        print(f"{where}: Arena cards not in the version, left out: {', '.join(missing)}", file=sys.stderr)
    if "arena" in rules["modes"]:
        rules["modes"]["arena"].update(sets=arena["sets"], banned=[c for c in arena["banned"] if c in cards],
                                       extra=[c for c in arena["extra"] if c in cards])
    vf["rules.json"] = pretty(rules)


def ranked_periods(rk, game_versions, vlist):
    """{version id: (ranked, arena)} by packs/eras/ranked.json: the ladder (rules.json `ranked`) and the Arena run
    limits ({wins, losses}) of the periods in force for most of the version's life (most_of_life; the two
    lists of periods each by its own dates)."""
    ranked = most_of_life(rk["periods"], rk["until"], game_versions, vlist, "ranked.json", lambda p: p["ranked"])
    arena = most_of_life(rk["arena"], rk["until"], game_versions, vlist, "ranked.json",
                         lambda p: {"wins": p["wins"], "losses": p["losses"]})
    return {vid: ranked[vid] + arena[vid] for vid in ranked}


def apply_ranked(vf, ranked, arena, names, vid):
    """A version's rules.json with its ladder (`ranked`, each rank keeping its base pack's emblem) and Arena run
    limits (`modes.arena` wins, losses), and its locales with the names of its ranks (ranked.json `names`: a name
    or [[from build, name]…], the version id being its build; languages without names keep the base's)."""
    rules = load_json(vf["rules.json"], "rules.json")
    emblems = {s["rank"]: s.get("emblem") for s in (rules.get("ranked") or {}).get("ranks", [])}
    rules["ranked"] = {**ranked, "ranks": [{**s, "emblem": emblems.get(s["rank"])} for s in ranked["ranks"]]}
    if "arena" in rules["modes"]:
        rules["modes"]["arena"].update(wins=arena["wins"], losses=arena["losses"])
    vf["rules.json"] = pretty(rules)
    have = {str(s["rank"]) for s in ranked["ranks"]} | {"0"}
    for lang, ns in names.items():
        p = f"locales/{lang}.json"
        if p not in vf:
            continue
        loc = load_json(vf[p], p)
        loc["ranks"] = {k: n if isinstance(n, str) else [t for b, t in n if b <= int(vid)][-1]
                        for k, n in ns.items() if k in have}
        vf[p] = pretty(loc)


def add_version_decks(vf, folder, where):
    """A version's own decks (versions/<id>/decks/*.json) with its base pack's: one deck per champion and card list;
    a deck the version's rules don't allow is left out (printed)."""
    rules = load_json(vf["rules.json"], "rules.json")
    cards = {c["id"]: c for c in load_json(vf["cards.json"], "cards.json")}
    key = lambda d: (d["champion"], tuple(sorted(d["cards"])))  # noqa: E731
    seen = {key(load_json(d, p)) for p, d in vf.items() if p.startswith("decks/") and p.endswith(".json")}
    for f in sorted(Path(folder).glob("*.json")):
        d = load_json(f.read_bytes(), str(f))
        why = deck_error(d, cards, rules)
        if why:
            print(f"{where}/{f.name}: left out: {why}", file=sys.stderr)
        elif key(d) not in seen:
            seen.add(key(d))
            vf[f"decks/{f.name}"] = f.read_bytes()


def build_versions(src):
    """(files, manifest) of a pack with versions (format.md §13) from its recipe (packs/eras/recipe.json): each
    version is its base pack's rules files, texts, layout and decks (packs/<base>, built as that pack is) changed by its
    patch (versions/<id>/patch.json), with its own scripts (versions/<id>/scripts/*.lua -> scripts/version/: they load
    after the others and replace what they define again); the shared files are every base pack's pictures, sounds,
    music, voice and ui/ (the default version's base first, then in the recipe's order: a file of an earlier one
    wins), the source's own files over them; the top has the default version's files too."""
    src = Path(src).resolve()
    recipe = _recipe(src)
    default = recipe.get("default_version")
    vlist = recipe["versions"]
    for v in vlist:
        bad = sorted(set(v) - RECIPE_VERSION_KEYS)
        if bad or not isinstance(v.get("id"), str):
            raise PackError(f"{src}/recipe.json: version {v.get('id')}: "
                            f"{'unknown fields ' + ', '.join(bad) if bad else 'no id'}")
    if default not in [v["id"] for v in vlist]:
        raise PackError(f"{src}/recipe.json: default_version {default!r} is not one of its versions")
    patches = {v["id"]: _version_patch(src, v["id"]) for v in vlist}
    files = {}
    for f in sorted(src.rglob("*")):  # the source's own files: manifest.json, ui/ …
        rel = f.relative_to(src).as_posix()
        if f.is_file() and not f.name.startswith(".") and rel not in ("recipe.json", "formats.json", "ranked.json", "README.md") \
                and not rel.startswith(("versions/", "media/")):
            files[rel] = f.read_bytes()
    man = load_json(files.pop("manifest.json"), "manifest.json")
    bases, looks = {}, {}
    for name in dict.fromkeys([patches[default]["base"]] + [patches[v["id"]]["base"] for v in vlist]):
        bf, bm = _build_one(src.parent / name)
        bases[name] = {p: d for p, d in bf.items() if is_version_file(p)}
        looks[name] = {p: d for p, d in bf.items() if p.startswith("ui/") and not p.startswith("ui/fonts/")}
        for p, d in bf.items():
            if p != "manifest.json" and not is_version_file(p):
                files.setdefault(p, d)
        for k, val in bm.items():  # what the source's manifest leaves out: its default base's (locales, colors…)
            man.setdefault(k, val)
        for kind in ("art_sets", "sound_sets", "music_sets"):
            have = {s["id"] for s in man.get(kind, [])}
            man[kind] = man.get(kind, []) + [s for s in bm.get(kind, []) if s["id"] not in have]
        for k, mark in bm.get("set_marks", {}).items():
            man.setdefault("set_marks", {}).setdefault(k, mark)
    looks = era_looks(files, looks)
    entries, fx = [], set()
    fm = src / "formats.json"
    fmj = load_json(fm.read_bytes(), str(fm)) if fm.exists() else {}
    periods = version_periods(fmj, vlist) if fmj else {}
    rk = src / "ranked.json"
    rkj = load_json(rk.read_bytes(), str(rk)) if rk.exists() else {}
    ladders = ranked_periods(rkj, fmj.get("versions", {}), vlist) if rkj else {}
    for v in vlist:
        vid, patch = v["id"], patches[v["id"]]
        vf = apply_version_patch(dict(bases[patch["base"]]), patch, f"versions/{vid}/patch.json")
        if periods:
            apply_formats(vf, *periods[vid], v, f"{src.name}/recipe.json: version {vid}")
        if ladders:
            apply_ranked(vf, *ladders[vid], rkj["names"], vid)
        add_version_decks(vf, src / "versions" / vid / "decks", f"versions/{vid}/decks")
        for f in sorted((src / "versions" / vid / "scripts").glob("*.lua")):
            vf[f"scripts/version/{f.name}"] = f.read_bytes()
        fx |= {x for c in load_json(vf["cards.json"], "cards.json") for x in c.get("fx", {}).values()}
        entries.append({**v, "build": patch.get("build"), "dir": f"versions/{vid}", "rules_hash": rules_hash(vf)}
                       | ({"files": looks[patch["base"]]} if looks[patch["base"]] else {}))
        files.update((f"versions/{vid}/{p}", d) for p, d in vf.items())
        if vid == default:
            files.update(vf)
    man.update(versions=entries, default_version=default, fx=sorted(fx),
               rules_hash=next(e["rules_hash"] for e in entries if e["id"] == default))
    return files, man


def era_looks(files, looks):
    """{base pack: {path in a version's view: stored path}}: the base packs' ui/ pictures and theme.json (`looks`: base
    -> its ui/ files) where they differ from the shared top's, each picture stored once (ui/eras/<base>/…, or the top's
    file with the same bytes). Adds the stored files to `files`."""
    stored = {hashlib.sha256(d).digest(): p for p, d in sorted(files.items()) if p.startswith("ui/")}
    out = {}
    for base, ui in looks.items():
        out[base] = {}
        for p, d in sorted(ui.items()):
            if files.get(p) != d:
                h = hashlib.sha256(d).digest()
                if h not in stored:
                    stored[h] = f"ui/eras/{base}/{p[3:]}"
                    files[stored[h]] = d
                out[base][p] = stored[h]
    return out


# --- media extensions (format.md §14) ------------------------------------------------------------

MEDIA_DIRS = ("art", "sounds", "music", "voice", "ui")
MEDIA_TOP = ("manifest.json", "README.md", "CREDITS.md", "LICENSE.txt")


def check_media(files, base=None):
    """check_files of a media extension: only pictures, sounds, music, voice and ui/ looks (no rules, texts or decks),
    the base pack it extends named, its sets <-> folders, its looks present, each picture, sound and font once. With its
    base's files (base): made for that pack, its set ids not the base's, its versions and eras the base's, no file the
    base has."""
    r = Report()
    for p in sorted(files):
        if p not in MEDIA_TOP and ("/" not in p or p.split("/")[0] not in MEDIA_DIRS):
            r.error(f"{p}: a media extension carries only pictures, sounds, music, voice and ui/ (no rules, texts or decks)")
    if r.errors:
        return r
    check_paths(files, r)
    man = _json(files, "manifest.json", r, "media.schema.json")
    if man is None or r.errors:
        return r
    if man["extends"] == man["id"]:
        r.error("manifest.json: extends names the pack itself")
    _check_stored_once(files, man, r)
    _check_sets(files, man, r)
    every = linked(files)
    for era, look in man.get("looks", {}).items():
        for p, src in look.items():
            if src != "" and src not in every:
                r.error(f"manifest.json: looks.{era}: {src} (its {p}) is not in the pack")
    for p in sorted(x for x in every if x.split("/")[-1] == "theme.json"):
        theme = _json(every, p, r, "theme.schema.json")
        refs = [] if theme is None else [theme.get(k, {}).get(f) for k, f in (("fonts", "title"), ("fonts", "body"),
                                                                           ("button", "texture"), ("panel", "texture"), ("menu", "crest"))]
        for f in refs:
            if f and f not in every and (base is None or f not in linked(base)):
                r.error(f"{p}: {f} is not in the pack{'' if base is None else ' or its base'}")
    if base is not None:
        check_media_base(files, man, base, r)
    return r


def check_media_base(files, man, base, r):
    """The checks of a media extension against its base pack's files (check_media)."""
    bm = _manifest(base)
    if bm.get("kind") == "media":
        r.error(f"the base {bm.get('id')} is a media extension itself")
        return
    if bm.get("id") != man["extends"]:
        r.error(f"manifest.json: extends {man['extends']}, but the base is {bm.get('id')}")
    for kind, _ in SET_DIRS:
        same = {s["id"] for s in man.get(kind, [])} & {s.get("id") for s in bm.get(kind, [])}
        for s in sorted(same):
            r.error(f"manifest.json: {kind} {s} is a set of the base too")
    vids = [str(v.get("id")) for v in bm.get("versions") or [] if isinstance(v, dict)]
    for k, vid in man.get("versions", {}).items():
        if vid not in vids:
            r.error(f"manifest.json: versions.{k} {vid} is not a version of {bm.get('id')}")
    eras = {v.get("era") for v in bm.get("versions") or [] if isinstance(v, dict)}
    for era in sorted(set(man.get("looks", {})) - eras - set(vids)):  # (an era's look or a version's)
        r.warn(f"manifest.json: looks.{era}: no version of {bm.get('id')} is of that era")
    have = {hashlib.sha256(d).digest(): p for p, d in base.items() if p.lower().endswith(MEDIA)}
    for p, d in sorted(files.items()):
        if p.lower().endswith(MEDIA) and hashlib.sha256(d).digest() in have:
            r.error(f"{p}: the same bytes as the base's {have[hashlib.sha256(d).digest()]} (an extension never copies "
                    f"its base's files)")
    cards = set()
    for p, d in base.items():
        if p.split("/")[-1] == "cards.json":
            cards |= {c.get("id") for c in load_json(d, p) if isinstance(c, dict)}
    for s in man.get("art_sets", []):
        stems = {p.split("/")[2].split(".")[0] for p in files if p.startswith(f"art/{s['id']}/") and p.lower().endswith(IMAGES)}
        unknown = sorted(stems - cards)
        if unknown:
            r.warn(f"art/{s['id']}/: {len(unknown)} pictures of no card of {bm.get('id')} ({', '.join(unknown[:5])})")


def in_range(base_manifest, ext_manifest, version_id):
    """Whether a media extension fits a version of its base (its `versions` {from, to}, by the base's order of versions;
    no range or no version: yes)."""
    rng = ext_manifest.get("versions")
    ids = [str(v.get("id")) for v in base_manifest.get("versions") or [] if isinstance(v, dict)]
    if not isinstance(rng, dict) or not version_id or version_id not in ids:
        return True
    at = ids.index(version_id)
    lo = ids.index(rng["from"]) if rng.get("from") in ids else 0
    hi = ids.index(rng["to"]) if rng.get("to") in ids else len(ids) - 1
    return lo <= at <= hi


def with_media(files, extensions=(), version_id=None):
    """The files a game sees with its media extensions (format.md §14; the client's Pack does the same): the pack's own
    (the view of version_id), then each extension's (the first that has a path wins), and over both the era look of
    that version from the first extension whose `looks` has its era. The extensions whose `versions` leave the version
    out are not used."""
    man = _manifest(files)
    out = version_view(files, version_id) if version_id else dict(linked(files))
    era = next((v.get("era") for v in man.get("versions") or [] if isinstance(v, dict) and v.get("id") == version_id), None)
    exts = [(linked(e), _manifest(e)) for e in extensions]
    exts = [(e, m) for e, m in exts if in_range(man, m, version_id)]
    for e, _ in exts:
        for p, d in e.items():
            if p != "manifest.json":
                out.setdefault(p, d)
    for e, m in reversed(exts):
        for key in (era, version_id):  # the era's look, the version's own over it ("": the version has none)
            for p, src in (m.get("looks", {}).get(key) or {}).items():
                if src in e:
                    out[p] = e[src]
                elif src == "":
                    out.pop(p, None)
    return out


def split_media(files, manifest, src, spec):
    """Takes a media extension out of a built pack (recipe `media`, format.md §14): the files matching spec `take` (globs
    of pictures, sounds, music, voice and ui/) leave `files`, with their sets (`art_sets`…: a set goes whole) and the
    versions' looks that name them (a version's `files` -> the extension's `looks` of its era). Its manifest is the
    file spec `manifest` (in src) with `kind` and `extends`. Returns (spec `name`, its files)."""
    taken = {p for p in files if _match(p, spec["take"])}
    wrong = sorted(p for p in taken if p.split("/")[0] not in MEDIA_DIRS)
    if wrong:
        raise PackError(f"{src}/recipe.json: media {spec['name']} takes {wrong[0]}: only pictures, sounds, music, voice, ui/")
    em = load_json((Path(src) / spec["manifest"]).read_bytes(), spec["manifest"])
    em.update(kind="media", extends=manifest["id"])
    for kind, top in SET_DIRS:
        moved = []
        for s in manifest.get(kind, []):
            mine = {p for p in files if p.startswith(f"{top}/{s['id']}/")}
            if mine and mine <= taken:
                moved.append(s)
            elif mine & taken:
                raise PackError(f"{src}/recipe.json: media {spec['name']} takes a part of {top}/{s['id']}/ (a set goes whole)")
        if moved:
            em[kind] = moved
            manifest[kind] = [s for s in manifest[kind] if s not in moved]
            if not manifest[kind]:
                del manifest[kind]
    looks = {}
    for v in manifest.get("versions", []):
        look = v.get("files", {})
        if any(s in taken for s in look.values()):
            looks.setdefault(v.get("era", v["id"]), {}).update((p, s) for p, s in look.items() if s in taken)
            v["files"] = {p: s for p, s in look.items() if s not in taken}
            if not v["files"]:
                del v["files"]
    if looks:
        em["looks"] = looks
    ext = {p: files.pop(p) for p in sorted(taken)}
    link_duplicates(ext, em)
    ext["manifest.json"] = pretty(em)
    return spec["name"], ext


def build_media(base, ext_id, name, art_sets=(), sound_sets=(), voice=None, music_sets=(), era_music=(), era_battles=None,
                music_kbps=None, media=()):
    """A local media extension of a built pack (base: its files) made of the builder's own sets and recordings
    (tools/pack.py media: the owner's own pictures, sounds, voice and music, never distributed): each piece of music
    once (music_once; era_battles: each era's own battle tracks), music_kbps: its music encoded again at that bit rate
    (smaller_music). Returns (files, report)."""
    bm = _manifest(base)
    man = {"format": 1, "kind": "media", "id": ext_id, "version": bm.get("version", "1.0.0"), "extends": bm.get("id", ""),
           "name": {"en": name}, "redistributable": False,
           "license": "Local: the builder's own pictures, sounds and music (tools/pack.py media), never to be uploaded or sent."}
    files = {}
    add_local_sets(files, man, art_sets, sound_sets, voice, music_sets)
    add_era_music(files, man, era_music)
    add_media(files, man, bm, media)
    notes = []
    groups = music_once(files, man, era_battles)
    if groups:
        notes.append(f"the same music in {len(groups)} groups (the first kept, the others link to it):")
        notes += [f"  {len(g):>2}  {g[0]}  <-  {', '.join(p.rsplit('/', 1)[-1] for p in g[1:])}" for g in groups]
    if era_battles is not None:
        notes.append(f"each era's own battle tracks (at most {era_battles}):")
        notes += [f"  {era}: {', '.join(s for k, s in sorted(look.items()) if re.search(r'/battle_[0-9]+[.]', k)) or '-'}"
                  for era, look in man.get("looks", {}).items()]
    if music_kbps:
        before, after = smaller_music(files, music_kbps)
        notes.append(f"the music at {music_kbps} kbit/s: {before / MiB:.1f} MiB -> {after / MiB:.1f} MiB")
    link_duplicates(files, man)
    files["manifest.json"] = pretty(man)
    r = check_files(files, base)
    r.notes = notes
    return files, r


def add_media(files, manifest, base_manifest, media=()):
    """--media [FROM..TO=]FOLDER: the files of a folder laid out as the pack's media paths (voice/en/…, sounds/<set>/…,
    art/<set>/…, ui/…). Without a range they are the extension's own files; with one (the base's version ids, an end
    left out: open) each is stored as <name>.v<FROM>-<TO>.<ext> next to its path and the looks of those versions name it
    for its path (format.md §14: a version's look, over its era's); an empty file: those versions have none."""
    ids = [str(v.get("id")) for v in base_manifest.get("versions") or [] if isinstance(v, dict)]
    for spec in media:
        rng, _, folder = spec.rpartition("=")
        folder = Path(folder).expanduser().resolve()
        lo, dots, hi = rng.partition("..")
        if not folder.is_dir() or (rng and (not dots or ".." in hi or any(x and x not in ids for x in (lo, hi)))):
            raise PackError(f"--media {spec}: want [FROM..TO=]FOLDER, FROM and TO versions of the base")
        span = ids[ids.index(lo) if lo else 0:ids.index(hi) + 1 if hi else len(ids)] if rng else []
        if rng and not span:
            raise PackError(f"--media {spec}: no version from {lo} to {hi}")
        n = 0
        for f in sorted(folder.rglob("*")):
            p = f.relative_to(folder).as_posix()
            if not f.is_file() or p.split("/")[0] not in MEDIA_DIRS or not all(PATH_RE.match(x) for x in p.split("/")):
                continue
            n += 1
            if not rng:
                files[p] = f.read_bytes()
                continue
            stored = f"{p[:-len(f.suffix)]}.v{lo}-{hi}{f.suffix}" if f.stat().st_size else ""
            if stored:
                files[stored] = f.read_bytes()
            for vid in span:
                manifest.setdefault("looks", {}).setdefault(vid, {})[p] = stored
        if not n:
            raise PackError(f"--media {spec}: no files")


def add_era_music(files, manifest, era_music=()):
    """--era-music era=folder: an era's own tracks (format.md §14 `looks`) for the base's versions of that era, in place
    of the first music set's: stored in it as <era>_<track>, the era's look names them for the set's tracks."""
    if not era_music:
        return
    if not manifest.get("music_sets"):
        raise PackError("--era-music: an era's tracks stand in for a music set's (give a --music-set)")
    set_id = manifest["music_sets"][0]["id"]
    for spec in era_music:
        era, _, folder = spec.partition("=")
        folder = Path(folder).expanduser().resolve()
        if not re.match(r"^[a-z0-9_]{1,32}$", era) or not folder.is_dir():
            raise PackError(f"--era-music {spec}: want era=folder")
        look = manifest.setdefault("looks", {}).setdefault(era, {})
        for f in sorted(folder.iterdir()):
            if f.is_file() and f.suffix.lower() in AUDIO and PATH_RE.match(f.name):
                files[f"music/{set_id}/{era}_{f.name}"] = f.read_bytes()
                look[f"music/{set_id}/{f.name}"] = f"music/{set_id}/{era}_{f.name}"
        if not look:
            raise PackError(f"--era-music {spec}: no tracks")


# --- the music of a local media extension: each piece once, an era's own battle tracks, smaller ----------------

FFMPEG = "ffmpeg"
PRINT_RATE, PRINT_FRAME = 2000, 200  # a track's fingerprint: mono at 2 kHz, its loudness every 0.1 s


def audio_print(data):
    """A coarse fingerprint of a track: its loudness (dB) every 0.1 s, the silence at both ends cut; None when ffmpeg
    cannot read it."""
    try:
        r = subprocess.run([FFMPEG, "-v", "error", "-i", "pipe:0", "-ac", "1", "-ar", str(PRINT_RATE), "-f", "s16le",
                            "pipe:1"], input=data, capture_output=True)
    except OSError:
        return None
    pcm = array.array("h", r.stdout[:len(r.stdout) // 2 * 2])
    if r.returncode or not pcm:
        return None
    if sys.byteorder == "big":
        pcm.byteswap()
    env = [10 * math.log10(sum(x * x for x in pcm[i:i + PRINT_FRAME]) / PRINT_FRAME + 1)
           for i in range(0, len(pcm), PRINT_FRAME)]
    loud = [i for i, e in enumerate(env) if e > max(env) - 45]
    return env[loud[0]:loud[-1] + 1]


def same_piece(a, b, shift=30):
    """Whether two fingerprints are the same piece: about as long (3 %, at least 1.5 s) and their loudness going the
    same way (a correlation of 0.95, either shifted by up to 3 s)."""
    if abs(len(a) - len(b)) > max(15, 0.03 * max(len(a), len(b))):
        return False

    def corr(x, y):
        n = min(len(x), len(y))
        if n < 10:
            return 0
        x, y = x[:n], y[:n]
        mx, my = sum(x) / n, sum(y) / n
        sxy = sum((p - mx) * (q - my) for p, q in zip(x, y))
        sxx, syy = sum((p - mx) ** 2 for p in x), sum((q - my) ** 2 for q in y)
        return sxy / math.sqrt(sxx * syy) if sxx and syy else float(x == y)
    return max(max(corr(a[s:], b), corr(a, b[s:])) for s in range(shift + 1)) >= 0.95


def same_music(files, paths):
    """{path: the first of paths with the same music}: the same bytes, else the same fingerprint (audio_print)."""
    with ThreadPoolExecutor(os.cpu_count() or 4) as pool:
        prints = dict(zip(paths, pool.map(lambda p: audio_print(files[p]), paths)))
    head, by_bytes, heads = {}, {}, []
    for p in paths:
        k = by_bytes.setdefault(hashlib.sha256(files[p]).digest(), p)
        if k == p:
            k = next((q for q in heads if prints[p] and prints[q] and same_piece(prints[p], prints[q])), p)
            heads += [p] if k == p else []
        head[p] = p if k == p else head[k]
    return head


def music_once(files, manifest, era_battles=None):
    """Each piece of music stored once (format.md §14): of the tracks with the same music (same_music: the music sets'
    own first, then the eras' in their order) the first is kept, the others' paths link to it (`files`). era_battles=n:
    an era's look keeps n battle tracks of its own (battle_1 … n: <era>_battle_<i>), the first that neither the music
    sets' own battle tracks nor another era's have (else one that none before it took; none: the set's play on).
    Returns the groups of the same music: [[the kept path, the others…], …]."""
    music = [p for p in files if p.startswith("music/") and p.lower().endswith(AUDIO)]
    if not music:
        return []
    head = same_music(files, music)
    groups = {}
    for p in music:
        groups.setdefault(head[p], []).append(p)
    looks = manifest.get("looks", {})
    own = [p for p in music if p not in {s for look in looks.values() for s in look.values()}]
    if era_battles is not None:
        def battle(p):
            m = re.match(r"^battle_(\d+)\.", p.rsplit("/", 1)[-1])
            return int(m.group(1)) if m else None
        sets = {head[p] for p in own if battle(p)}
        eras = {era: {k: s for k, s in look.items() if k.startswith("music/") and battle(k) and s in files}
                for era, look in looks.items()}
        taken = set(sets)
        for era, tracks in eras.items():
            others = {head[s] for e, t in eras.items() if e != era for s in t.values()}
            keep = []
            for strict in (True, False):
                for k in sorted(tracks, key=battle):
                    if len(keep) < era_battles and head[tracks[k]] not in taken | (others if strict else set()):
                        keep.append(k)
                        taken.add(head[tracks[k]])
            data = {s: files.pop(s) for s in tracks.values()}
            for k in tracks:
                del looks[era][k]
            for i, k in enumerate(keep, 1):
                old, folder = tracks[k], k.rsplit("/", 1)[0]
                new = f"{folder}/{era}_battle_{i}{Path(k).suffix}"
                files[new] = data[old]
                looks[era][f"{folder}/battle_{i}{Path(k).suffix}"] = new
                first = new if head[old] == old else head[old]
                head = {p: new if h == old else h for p, h in head.items()}
                head[new] = first
                taken = {new if h == old else h for h in taken}
            if not looks[era]:
                del looks[era]
    stored, links = {}, {}
    for p in [p for p in files if p.startswith("music/") and p.lower().endswith(AUDIO)]:
        s = stored.setdefault(head[p], p)
        if s != p:
            del files[p]
            links[p] = s
    if links:
        manifest["files"] = {**manifest.get("files", {}), **links}
    return [g for g in groups.values() if len(g) > 1]


def smaller_music(files, kbps):
    """Encodes the music again at kbps (Opus, as tools/audio_codec.py: the channels kept), a track already at most a
    fifth above it as it is. Returns (bytes before, bytes after)."""
    import audio_codec  # noqa: E402 (tools/, next to this file)
    paths = [p for p in files if p.startswith("music/") and p.lower().endswith(".opus")]
    before = sum(len(files[p]) for p in paths)

    def one(p):
        with tempfile.TemporaryDirectory() as t:
            src, dst = Path(t) / ("in" + Path(p).suffix), Path(t) / "out.opus"
            src.write_bytes(files[p])
            r = subprocess.run([FFMPEG.replace("ffmpeg", "ffprobe"), "-v", "error", "-show_entries", "format=duration",
                                "-of", "csv=p=0", str(src)], capture_output=True, text=True)
            try:
                rate = len(files[p]) * 8 / float(r.stdout.strip()) / 1000
            except (ValueError, ZeroDivisionError):
                raise PackError(f"{p}: ffprobe cannot read it")
            if rate <= kbps * 1.2:
                return files[p]
            if not audio_codec.encode_opus(src, dst, "music", FFMPEG, kbps):
                raise PackError(f"{p}: ffmpeg could not encode it (it needs libopus)")
            return dst.read_bytes()
    with ThreadPoolExecutor(os.cpu_count() or 4) as pool:
        for p, d in zip(paths, pool.map(one, paths)):
            files[p] = d
    return before, sum(len(files[p]) for p in paths)


# --- info --------------------------------------------------------------------------------------

def info(files, packed_size=None):
    man = load_json(files["manifest.json"], "manifest.json")
    cards = load_json(files["cards.json"], "cards.json") if "cards.json" in files else []
    sizes = {}
    for p, d in files.items():
        top = p.split("/")[0] if "/" in p else "(top)"
        if top in ("art", "sounds", "music", "voice"):
            top = "/".join(p.split("/")[:2])
        n, s = sizes.get(top, (0, 0))
        sizes[top] = (n + 1, s + len(d))
    types = {}
    for c in cards:
        types[c["type"]] = types.get(c["type"], 0) + 1
    lines = [f"{man['id']} {man['version']} ({man['name'].get(man.get('default_locale', 'en'), '')})"
             + (f", a media extension of {man['extends']}" if man.get("kind") == "media" else "")]
    if packed_size is not None:
        lines.append(f"file: {packed_size} bytes ({packed_size / MiB:.1f} MiB)")
    lines.append(f"files: {len(files)}, unpacked {sum(len(d) for d in files.values()) / MiB:.1f} MiB")
    lines += [f"  {k:<20} {n:>5} files {s / MiB:8.2f} MiB" for k, (n, s) in sorted(sizes.items())]
    lines.append(f"cards: {len(cards)} ({', '.join(f'{k} {v}' for k, v in sorted(types.items()))}), "
                 f"collectible {sum(1 for c in cards if c.get('collectible'))}")
    lines.append(f"locales: {', '.join(man.get('locales', []))}")
    for kind in ("art_sets", "sound_sets", "music_sets"):
        lines.append(f"{kind}: {', '.join(s['id'] + (' (local)' if s.get('local') else '') for s in man.get(kind, []))}")
    lines.append(f"decks: {sum(1 for p in files if p.startswith('decks/'))}, "
                 f"missions: {sum(1 for p in files if p.startswith('missions/'))}, "
                 f"scripts: {sum(1 for p in files if p.startswith('scripts/') and p.endswith('.lua'))}")
    lines.append(f"rules_hash:   {rules_hash(files)}")
    lines.append(f"content_hash: {content_hash(files)}")
    for vid in version_ids(files):
        lines.append(f"version {vid:<8} rules_hash {rules_hash(version_view(files, vid))}"
                     f"{' (default)' if vid == man.get('default_version') else ''}")
    return "\n".join(lines)


# --- command line ------------------------------------------------------------------------------

def _print_report(r, what):
    for e in r.errors:
        print(f"ERROR: {e}")
    for w in r.warnings:
        print(f"warning: {w}")
    print(f"{what}: {len(r.errors)} errors, {len(r.warnings)} warnings")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    pb = sub.add_parser("build", help="build a pack from a source folder")
    pb.add_argument("src")
    pb.add_argument("-o", "--out", required=True)
    pb.add_argument("--if-changed", action="store_true", help="do nothing if the pack is newer than all it is built from")
    pb.add_argument("--art-set", action="append", default=[], metavar="ID=FOLDER",
                    help="add a local art set (never for distribution; art/original is refused)")
    pb.add_argument("--sound-set", action="append", default=[], metavar="ID=FOLDER",
                    help="add a local sound set (never for distribution)")
    pb.add_argument("--music-set", action="append", default=[], metavar="ID=FOLDER",
                    help="add a local music set (never for distribution)")
    pb.add_argument("--voice", metavar="FOLDER", action="append", default=[],
                    help="add local voice recordings: FOLDER/<lang>/<card id>_<kind>.opus (never for distribution; "
                         "several folders: a later one wins); an --art-set, --sound-set or --music-set id given twice takes both folders")
    for name, text in (("check", "validate a pack"), ("info", "sizes, counts, hashes"), ("hash", "rules_hash and content_hash")):
        sub.add_parser(name, help=text).add_argument("pack")
    sub.choices["check"].add_argument("--base", metavar="PACK", help="a media extension: check it against its base pack too")
    pm = sub.add_parser("media", help="a local media extension of a built pack from your own folders (never distributed)")
    pm.add_argument("base", help="the built pack it extends (.cardpack)")
    pm.add_argument("-o", "--out", required=True)
    pm.add_argument("--id", required=True, help="the extension's pack id")
    pm.add_argument("--name", required=True, help="its name (English)")
    for opt in ("--art-set", "--sound-set", "--music-set"):
        pm.add_argument(opt, action="append", default=[], metavar="ID=FOLDER")
    pm.add_argument("--voice", metavar="FOLDER", action="append", default=[])
    pm.add_argument("--era-music", action="append", default=[], metavar="ERA=FOLDER",
                    help="an era's own tracks for the base's versions of that era, in place of the --music-set's")
    pm.add_argument("--era-battles", type=int, metavar="N", help="each era keeps N battle tracks of its own (none "
                    "that the --music-set's or another era's battle tracks have)")
    pm.add_argument("--music-kbps", type=int, metavar="KBPS", help="encode the music again at this bit rate (Opus)")
    pm.add_argument("--media", action="append", default=[], metavar="[FROM..TO=]FOLDER",
                    help="a folder laid out as the pack's media paths; with a range of the base's version ids (an end "
                         "may be left out) its files stand in for the same paths in those versions only (an empty "
                         "file: those versions have none)")
    sub.add_parser("bundled", help="yes/no: the game's builds carry this pack source (recipe bundle_in_client)").add_argument("src")
    pa = sub.add_parser("aliases", help="data/code_aliases.json from a newer HearthstoneJSON cards.json (deck codes)")
    pa.add_argument("latest", help="e.g. ~/ClassicHS-local/prep/patches/work/media/dl_latest/cards.json")
    a = ap.parse_args(argv)
    if a.cmd == "bundled":
        print("yes" if bundle_in_client(a.src) else "no")
        return 0
    if a.cmd == "aliases":
        ids = [c["id"] for f in sorted((REPO / "data").glob("*cards.json")) for c in load_json(f.read_bytes(), f.name)
               if c.get("collectible")]
        out = REPO / "data/code_aliases.json"
        aliases = code_aliases(load_json(Path(a.latest).read_bytes(), a.latest), ids)
        out.write_text("{\n" + ",\n".join(f"{json.dumps(k)}: {json.dumps(v)}" for k, v in aliases.items()) + "\n}\n")
        print(f"{out}: {len(json.loads(out.read_bytes()))} cards")
        return 0
    try:
        if a.cmd == "build":
            if a.if_changed and not (a.art_set or a.sound_set or a.music_set or a.voice) and up_to_date(a.src, a.out):
                print(f"{a.out}: up to date")
                return 0
            files, r = build(a.src, a.out, a.art_set, a.sound_set, a.voice, a.music_set)
            _print_report(r, "build")
            if r.errors:
                return 1
            print(info(files, Path(a.out).stat().st_size))
            for name, ext in r.extensions.items():
                print(info(ext, Path(a.out).with_name(f"{name}.cardpack").stat().st_size))
            return 0
        if a.cmd == "media":
            files, r = build_media(read_pack(a.base), a.id, a.name, a.art_set, a.sound_set, a.voice, a.music_set, a.era_music,
                                   a.era_battles, a.music_kbps, a.media)
            for line in r.notes:
                print(line)
            _print_report(r, "media")
            if r.errors:
                return 1
            write_pack(files, a.out)
            print(info(files, Path(a.out).stat().st_size))
            return 0
        files = read_pack(a.pack)
        if a.cmd == "check":
            r = check_files(files, read_pack(a.base) if a.base else None)
            _print_report(r, a.pack)
            return 1 if r.errors else 0
        if a.cmd == "info":
            print(info(files, Path(a.pack).stat().st_size))
        else:
            print(f"rules_hash   {rules_hash(files)}\ncontent_hash {content_hash(files)}")
        return 0
    except (PackError, zipfile.BadZipFile, OSError, KeyError) as e:
        print(f"ERROR: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
