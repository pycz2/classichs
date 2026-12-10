#!/usr/bin/env python3
"""The owner's local service pages (~/ClassicHS-local/pages/, never published: Blizzard media inside): the registry
pages/pages.json, the hub pages/index.html and pages/README.md built from it, and the remarks kit the review pages share.

Register (or refresh) a page; the hub and the README are rebuilt at once:
  python3 tools/pages.py register <id> --path <rel>/index.html --title "…" --description "…" \
      [--group review|tools|concepts|reports] [--make "<command that rebuilds it>"] [--storage <localStorage prefix> …]
  python3 tools/pages.py hub            rebuild index.html and README.md only
  python3 tools/pages.py serve          serve the folder at http://127.0.0.1:8743/ (the effects page's web demo)
From Python: `import pages; pages.register("sounds", path="sounds/index.html", title=…, description=…)`.
CLASSICHS_PAGES moves the folder (tests).

pages.json: {"format": "classichs-pages/1", "pages": [{"id", "title", "description", "path" (relative to pages/),
"group", "make", "storage" (localStorage key prefixes holding the page's remarks), "built" (ISO time of the last
register)}]}. The review pages keep their remarks under `classichs-remarks:<id>` (remarks_kit below), so the hub's
"Export all remarks" reads them; older pages list their own keys in "storage" and are exported as raw JSON."""
import argparse
import datetime
import fcntl
import html
import json
import os
from pathlib import Path

FORMAT = "classichs-pages/1"
SERVE_PORT = 8743  # `serve`: the effects page's web demo (a Godot export) needs http, not file://
GROUPS = {"review": "Проверка и замечания", "tools": "Инструменты", "concepts": "Концепты",
          "reports": "Отчёты"}


def root():
    return Path(os.environ.get("CLASSICHS_PAGES") or Path.home() / "ClassicHS-local" / "pages")


def load():
    f = root() / "pages.json"
    return json.loads(f.read_text(encoding="utf-8")) if f.exists() else {"format": FORMAT, "pages": []}


def register(pid, **fields):
    """Adds or updates the page `pid` (fields given as None keep the old values), stamps its build time, rebuilds
    the hub. Safe when several generators run at once (a lock file)."""
    r = root()
    r.mkdir(parents=True, exist_ok=True)
    with open(r / ".pages.lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        reg = load()
        entry = next((p for p in reg["pages"] if p["id"] == pid), None)
        if entry is None:
            entry = {"id": pid, "title": pid, "description": "", "path": f"{pid}/index.html", "group": "tools",
                     "make": "", "storage": []}
            reg["pages"].append(entry)
        entry.update({k: v for k, v in fields.items() if v is not None})
        entry["built"] = datetime.datetime.now().isoformat(timespec="seconds")
        tmp = r / "pages.json.tmp"
        tmp.write_text(json.dumps(reg, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        tmp.replace(r / "pages.json")
        build_hub(reg)
    return entry


def build_hub(reg=None):
    reg = reg or load()
    r = root()
    pages = []
    for p in reg["pages"]:
        f = r / p["path"]
        p = dict(p, exists=f.exists())
        if f.exists():  # the page file's own time: right even when it was rebuilt without registering
            p["built"] = datetime.datetime.fromtimestamp(f.stat().st_mtime).isoformat(timespec="seconds")
        pages.append(p)
    data = json.dumps(pages, ensure_ascii=False).replace("</", "<\\/")
    (r / "index.html").write_text(HUB.replace("/*DATA*/[]", data), encoding="utf-8")
    (r / "README.md").write_text(readme(pages), encoding="utf-8")


def readme(pages):
    out = [README_HEAD]
    for g, title in GROUPS.items():
        rows = [p for p in pages if p.get("group") == g]
        if rows:
            out.append(f"\n## {title}\n")
            for p in sorted(rows, key=lambda p: p["title"].lower()):
                desc = (p.get("description") or "").rstrip(". ")
                make = f" Пересобрать: `{p['make']}`." if p.get("make") else ""
                out.append(f"- **{p['title']}** (`{p['path']}`). {desc + '.' if desc else ''}{make}")
    return "\n".join(out) + "\n"


README_HEAD = """# Служебные страницы Classic HS

Локальная папка, её никуда не публикуем: внутри картинки и звуки Blizzard. Открывать `index.html` в браузере
(file://). Список страниц (этот файл и `index.html`) собирается из реестра `pages.json`.

**Как добавить страницу.** Положите её в свою папку здесь (`pages/<имя>/index.html`, рядом её make.py) и
зарегистрируйте одной командой из репозитория:

    python3 tools/pages.py register <id> --path <имя>/index.html --title "Название" \\
        --description "Одна строка: что на странице" --group review|tools|concepts|reports \\
        --make "команда, которая её пересобирает" [--storage <префикс ключей localStorage>]

Повторная регистрация обновляет запись и время сборки, хаб и этот README пересобираются сами. Из Python:
`sys.path.insert(0, "<repo>/tools"); import pages; pages.register("id", path=..., title=..., description=...)`.
Если в вашей копии репозитория ещё нет tools/pages.py, допишите запись в `pages.json` руками (поля как у соседних:
`id`, `title`, `description`, `path` от этой папки, `group`, `make`, `storage`); хаб подхватит её при следующей сборке.

**Замечания.** Страницы проверки хранят замечания в localStorage под ключом `classichs-remarks:<id>` (общий набор
`pages.remarks_kit` в tools/pages.py: поле на каждый пункт с оценкой «верно / неверно / изменить», общее поле,
выгрузка и загрузка JSON, «Экспорт как промпт»). Кнопка «Экспорт всех замечаний» на хабе собирает замечания всех
страниц в один промпт. В Chrome все file://-страницы делят одно хранилище, поэтому хаб их видит; в другом браузере
выгружайте замечания на каждой странице.

**Демо на странице эффектов** (веб-сборка игры) открывается только через http: запустите
`python3 tools/pages.py serve` (адрес http://127.0.0.1:8743/), сама страница остаётся file://.

**Старые пути** (`~/ClassicHS-local/art-framing`, `music-review`, `concepts`, `review/icons.html`, `ui-audit`,
отчёты…) оставлены ссылками (symlink) на новые папки, на время.
"""

# The remarks kit of the review pages: a box per item (a verdict + text), a general box, kept in localStorage under
# `classichs-remarks:<page id>`, JSON export/import, "Export as prompt" (Markdown grouped by item).
REMARKS_CSS = """
.rm{display:flex;flex-direction:column;gap:4px;margin-top:6px}
.rm .v{display:flex;gap:4px;flex-wrap:wrap}
.rm .v button{font:inherit;font-size:12px;padding:2px 8px;border-radius:10px;border:1px solid var(--line);
 background:transparent;color:inherit;cursor:pointer}
.rm .v button.on[data-v=right]{background:#2f7d4f;color:#fff;border-color:#2f7d4f}
.rm .v button.on[data-v=wrong]{background:#a63d3d;color:#fff;border-color:#a63d3d}
.rm .v button.on[data-v=change]{background:#9a6b1f;color:#fff;border-color:#9a6b1f}
.rm textarea{font:inherit;font-size:13px;min-height:34px;resize:vertical;border-radius:6px;padding:4px 6px;
 border:1px solid var(--line);background:var(--bg);color:inherit}
.rm.has textarea{border-color:var(--accent)}
.rmbar{display:flex;gap:8px;flex-wrap:wrap;align-items:center}
.rmbar button,.rmbar label{font:inherit;font-size:13px;padding:5px 12px;border-radius:6px;border:1px solid var(--line);
 background:var(--card);color:inherit;cursor:pointer}
.rmbar .note{font-size:12px;opacity:.7}
"""

REMARKS_JS = r"""
const RM_KEY = 'classichs-remarks:' + RM_PAGE;
function rmLoad(){ try { return JSON.parse(localStorage.getItem(RM_KEY) || '{}'); } catch(e) { return {}; } }
let RM = Object.assign({general: '', items: {}}, rmLoad());
function rmSave(){ try { localStorage.setItem(RM_KEY, JSON.stringify(RM)); } catch(e) {} rmCount(); }
function rmCount(){ const n = Object.values(RM.items).filter(r => r.verdict || r.text).length;
  document.querySelectorAll('.rmn').forEach(e => e.textContent = n ? 'замечаний: ' + n : ''); }
// a remark box: rmBox(key, label) returns an element; boxes can be made lazily (long lists)
function rmBox(key, label){
  const r = RM.items[key] || {}, d = document.createElement('div');
  d.className = 'rm' + (r.verdict || r.text ? ' has' : '');
  d.innerHTML = '<div class="v"><button data-v="right">верно</button><button data-v="wrong">неверно</button>' +
    '<button data-v="change">изменить</button></div><textarea placeholder="Комментарий"></textarea>';
  const ta = d.querySelector('textarea'); ta.value = r.text || '';
  d.querySelectorAll('button').forEach(b => { b.classList.toggle('on', b.dataset.v === r.verdict);
    b.onclick = () => { const e = RM.items[key] || (RM.items[key] = {label});
      e.verdict = e.verdict === b.dataset.v ? '' : b.dataset.v; e.label = label;
      d.querySelectorAll('button').forEach(x => x.classList.toggle('on', x.dataset.v === e.verdict));
      rmTidy(key, d); }; });
  ta.oninput = () => { const e = RM.items[key] || (RM.items[key] = {label}); e.text = ta.value; e.label = label; rmTidy(key, d); };
  return d;
}
function rmTidy(key, d){ const e = RM.items[key]; if (e && !e.verdict && !(e.text || '').trim()) delete RM.items[key];
  d.classList.toggle('has', !!RM.items[key]); rmSave(); }
const RM_VERDICT = {right: 'верно', wrong: 'неверно', change: 'изменить'};
function rmPrompt(title, rm){
  rm = rm || RM; const out = ['# Замечания: ' + title, ''];
  if ((rm.general || '').trim()) out.push('## Общее', '', rm.general.trim(), '');
  for (const [k, r] of Object.entries(rm.items || {}).sort((a, b) => a[0].localeCompare(b[0]))) {
    if (!r.verdict && !(r.text || '').trim()) continue;
    out.push('## ' + (r.label || k) + ' (`' + k + '`)' + (r.verdict ? ': ' + RM_VERDICT[r.verdict] : ''), '');
    if ((r.text || '').trim()) out.push(r.text.trim(), '');
  }
  return out.join('\n');
}
function rmCopy(text, btn){
  const done = () => { if (btn) { const t = btn.textContent; btn.textContent = 'Скопировано'; setTimeout(() => btn.textContent = t, 1500); } };
  if (navigator.clipboard) navigator.clipboard.writeText(text).then(done, () => rmDownload(text, 'remarks.md'));
  else rmDownload(text, 'remarks.md');
}
function rmDownload(text, name){ const a = document.createElement('a');
  a.href = URL.createObjectURL(new Blob([text], {type: 'text/plain'})); a.download = name; a.click(); }
function rmBar(el, title){
  el.classList.add('rmbar');
  el.innerHTML = '<button class="p">Экспорт как промпт</button><button class="j">Выгрузить JSON</button>' +
    '<label>Загрузить JSON<input type="file" accept=".json" hidden></label><span class="rmn note"></span>';
  el.querySelector('.p').onclick = e => rmCopy(rmPrompt(title), e.target);
  el.querySelector('.j').onclick = () => rmDownload(JSON.stringify(RM, null, 1), RM_PAGE + '-remarks.json');
  el.querySelector('input').onchange = e => { const f = e.target.files[0]; if (!f) return;
    f.text().then(t => { const x = JSON.parse(t); RM = {general: x.general || '', items: Object.assign(RM.items, x.items || {})};
      rmSave(); location.reload(); }); };
  rmCount();
}
function rmGeneral(ta){ ta.value = RM.general || ''; ta.oninput = () => { RM.general = ta.value; rmSave(); }; }
"""


def remarks_kit(page_id):
    """<style> + <script> of the remarks kit for a page; the page then calls rmBox / rmBar / rmGeneral."""
    return (f"<style>{REMARKS_CSS}</style><script>const RM_PAGE = {json.dumps(page_id)};{REMARKS_JS}</script>")


BASE_CSS = """
:root{--bg:#f6f4ef;--card:#fffdf8;--ink:#2b2a27;--mute:#6f6a60;--line:#ddd6c8;--accent:#8a6a2e}
@media (prefers-color-scheme: dark){:root{--bg:#1c1b19;--card:#262421;--ink:#ece7dc;--mute:#a39c8e;--line:#3d3a34;--accent:#d2ad62}}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--ink);font:15px/1.45 -apple-system,"Segoe UI",Roboto,sans-serif}
a{color:var(--accent)}
code{font-size:12px;color:var(--mute)}
"""

HUB = """<!doctype html>
<html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Служебные страницы</title>
<style>""" + BASE_CSS + REMARKS_CSS + """
main{max-width:980px;margin:0 auto;padding:24px 16px 60px}
h1{font-size:24px;font-weight:600;margin:0 0 4px}
h2{font-size:15px;font-weight:600;color:var(--mute);margin:28px 0 10px;text-transform:uppercase;letter-spacing:.05em}
.lead{color:var(--mute);margin:0 0 16px}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(280px,1fr));gap:10px}
.pg{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:12px 14px}
.pg a.t{font-weight:600;text-decoration:none;font-size:16px}
.pg p{margin:4px 0;font-size:14px}
.pg .m{font-size:12px;color:var(--mute)}
.pg.miss{opacity:.55}
.n{font-size:12px;color:var(--accent);margin-left:6px}
</style></head><body><main>
<h1>Служебные страницы</h1>
<p class="lead">Локальные страницы Classic HS. Список берётся из <code>pages.json</code>; новая страница появляется
здесь после <code>python3 tools/pages.py register …</code> (см. README.md рядом).</p>
<div class="rmbar" id="bar"><button id="all">Экспорт всех замечаний</button><span class="note" id="sum"></span></div>
<div id="list"></div>
</main><script>
const PAGES = /*DATA*/[];
const GROUPS = """ + json.dumps(GROUPS, ensure_ascii=False) + """;
const VERD = {right: 'верно', wrong: 'неверно', change: 'изменить'};
function esc(s){ return String(s == null ? '' : s).replace(/[&<>"]/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'})[c]); }
function keysOf(p){ const pre = ['classichs-remarks:' + p.id].concat(p.storage || []), out = [];
  try { for (let i = 0; i < localStorage.length; i++) { const k = localStorage.key(i);
    if (pre.some(x => k.startsWith(x))) out.push(k); } } catch(e) {}
  return out.sort(); }
function remarksOf(p){  // Markdown of one page's remarks, '' when none
  const out = [];
  for (const k of keysOf(p)) {
    const raw = localStorage.getItem(k);
    if (k === 'classichs-remarks:' + p.id) {
      let rm = {}; try { rm = JSON.parse(raw); } catch(e) {}
      if ((rm.general || '').trim()) out.push('### Общее', '', rm.general.trim(), '');
      for (const [ik, r] of Object.entries(rm.items || {})) {
        if (!r.verdict && !(r.text || '').trim()) continue;
        out.push('### ' + (r.label || ik) + ' (`' + ik + '`)' + (r.verdict ? ': ' + VERD[r.verdict] : ''), '');
        if ((r.text || '').trim()) out.push(r.text.trim(), '');
      }
    } else if (raw && raw !== '{}' && raw !== '""') out.push('`' + k + '`:', '```', raw, '```', '');
  }
  return out.join('\\n');
}
function fmt(t){ if (!t) return 'ещё не собрана'; const d = new Date(t);
  return 'собрана ' + d.toLocaleString('ru-RU', {day: 'numeric', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit'}); }
const list = document.getElementById('list');
for (const [g, title] of Object.entries(GROUPS).concat([['', 'Прочее']])) {
  const ps = PAGES.filter(p => (p.group || '') === g || (g === '' && !GROUPS[p.group])).sort((a, b) => a.title.localeCompare(b.title, 'ru'));
  if (!ps.length) continue;
  const h = document.createElement('h2'); h.textContent = title; list.append(h);
  const grid = document.createElement('div'); grid.className = 'grid'; list.append(grid);
  for (const p of ps) {
    const n = remarksOf(p) ? '<span class="n">есть замечания</span>' : '';
    grid.insertAdjacentHTML('beforeend', '<div class="pg' + (p.exists ? '' : ' miss') + '"><a class="t" href="' + esc(encodeURI(p.path)) + '">' +
      esc(p.title) + '</a>' + n + '<p>' + esc(p.description) + '</p><div class="m">' + esc(fmt(p.exists && p.built)) +
      ' · <code>' + esc(p.path) + '</code>' + (p.make ? '<br>пересобрать: <code>' + esc(p.make) + '</code>' : '') + '</div></div>');
  }
}
document.getElementById('all').onclick = e => {
  const parts = ['# Замечания со всех служебных страниц Classic HS', ''];
  for (const p of PAGES) { const r = remarksOf(p); if (r) parts.push('## ' + p.title + ' (' + p.path + ')', '', r); }
  const text = parts.length > 2 ? parts.join('\\n') : 'Замечаний пока нет.';
  const btn = e.target, t = btn.textContent;
  const done = () => { btn.textContent = 'Скопировано'; setTimeout(() => btn.textContent = t, 1500); };
  const dl = () => { const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob([text], {type: 'text/plain'}));
    a.download = 'all-remarks.md'; a.click(); };
  navigator.clipboard ? navigator.clipboard.writeText(text).then(done, dl) : dl();
};
const withRm = PAGES.filter(p => remarksOf(p)).length;
document.getElementById('sum').textContent = PAGES.length + ' страниц' + (withRm ? ', с замечаниями: ' + withRm : '');
</script></body></html>
"""


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    r = sub.add_parser("register")
    r.add_argument("id")
    for f in ("path", "title", "description", "make"):
        r.add_argument("--" + f)
    r.add_argument("--group", choices=list(GROUPS))
    r.add_argument("--storage", nargs="*")
    sub.add_parser("hub")
    s = sub.add_parser("serve", help="serve the folder on 127.0.0.1 (the effects page's web demo needs http)")
    s.add_argument("--port", type=int, default=SERVE_PORT)
    a = ap.parse_args()
    if a.cmd == "serve":
        import functools
        import http.server
        class Fresh(http.server.SimpleHTTPRequestHandler):  # a demo exported again must never mix with the browser's old copy
            extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm",
                              ".pck": "application/octet-stream"}

            def end_headers(self):
                self.send_header("Cache-Control", "no-cache")  # (asks each time; an unchanged file: 304)
                super().end_headers()
        handler = functools.partial(Fresh, directory=str(root()))
        print(f"http://127.0.0.1:{a.port}/  (Ctrl+C stops it)")
        http.server.ThreadingHTTPServer(("127.0.0.1", a.port), handler).serve_forever()
    if a.cmd == "register":
        e = register(a.id, path=a.path, title=a.title, description=a.description, make=a.make, group=a.group,
                     storage=a.storage)
        print(root() / e["path"])
    else:
        build_hub()
    print(root() / "index.html")


if __name__ == "__main__":
    main()
