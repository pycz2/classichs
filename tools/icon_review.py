#!/usr/bin/env python3
"""The icon review page (local, for the owner): every set icon (on a card as the game draws it, and alone, large),
every card back as the game frames it and every interface icon (ui/icons.gd). A comment box per item and a general
one (kept in the browser); "Export as prompt" copies the comments as Markdown for the agent that redraws them.

Usage: python3 tools/icon_review.py [--out ~/ClassicHS-local/pages/icons] [--no-render]
Renders the pictures with tools/icon_review_shots.gd (a Godot window, Classic's newest version, the built packs in
packs/: tools/build_packs.sh) into <out>/icons_files/, then writes <out>/index.html (registered on the hub:
tools/pages.py). --no-render: the pictures already there.
"""
import argparse
import html
import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

PAGE = """<!doctype html>
<html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Icon review</title>
<style>
:root { --bg: #1b140f; --panel: #2a2118; --text: #efe0bd; --muted: #b8a888; --gold: #f2c94c; --light: #efe0bd; }
* { box-sizing: border-box; }
body { margin: 0; padding: 16px; background: var(--bg); color: var(--text); font: 15px/1.4 system-ui, sans-serif; }
h1 { margin: 0 0 8px; font-size: 24px; } h2 { margin: 28px 0 10px; color: var(--gold); }
p.note { color: var(--muted); margin: 0 0 12px; max-width: 900px; }
.bar { position: sticky; top: 0; z-index: 2; background: var(--bg); padding: 8px 0; display: flex; gap: 10px; flex-wrap: wrap; }
button { background: var(--gold); color: #1b140f; border: 0; border-radius: 6px; padding: 8px 14px; font-weight: 600; cursor: pointer; }
textarea { width: 100%; min-height: 54px; background: #120d09; color: var(--text); border: 1px solid #5a4a36;
  border-radius: 6px; padding: 6px; font: inherit; resize: vertical; }
textarea.has { border-color: var(--gold); }
.grid { display: grid; gap: 12px; grid-template-columns: repeat(auto-fill, minmax(min(260px, 100%), 1fr)); }
.grid.small { grid-template-columns: repeat(auto-fill, minmax(min(190px, 100%), 1fr)); }
.item { background: var(--panel); border-radius: 8px; padding: 10px; display: flex; flex-direction: column; gap: 8px; }
.item .title { font-weight: 600; } .item .sub { color: var(--muted); font-size: 12px; word-break: break-all; }
.pics { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; }
.pics img { display: block; }
.mark { width: 112px; height: 112px; image-rendering: auto; border-radius: 6px; padding: 8px; }
.on-dark { background: #120d09; } .on-light { background: var(--light); border-radius: 6px; }
.on-light img { padding: 8px; filter: brightness(0.3) sepia(1); }  /* the white mark tinted as on a card's parchment */
.card { width: 136px; } .back { width: 136px; }
.icon-big { width: 96px; height: 96px; } .icon-small { width: 32px; height: 32px; } .icon-tiny { width: 20px; height: 20px; }
#general { min-height: 80px; max-width: 900px; }
#export { width: 100%; min-height: 200px; display: none; margin-top: 8px; }
</style></head><body>
<h1>Иконки и рубашки карт</h1>
<p class="note">Под каждой картинкой можно оставить комментарий: что не так и как поправить. Комментарии
сохраняются в этом браузере. Кнопка «Экспорт в промпт» копирует все комментарии в Markdown для агента, который
будет перерисовывать.</p>
<textarea id="general" data-key="general" placeholder="Общий комментарий"></textarea>
<div class="bar"><button id="do-export">Экспорт в промпт</button><button id="do-clear">Очистить комментарии</button>
<span id="status" class="sub"></span></div>
<textarea id="export" readonly></textarea>
<h2>Значки дополнений</h2>
<p class="note">Значок набора за текстом карты (так его рисует игра) и сам значок крупно, на тёмном и светлом фоне.</p>
<div class="grid">__SETS__</div>
<h2>Рубашки карт</h2>
<p class="note">Шесть общих рубашек есть в каждой игре. Рубашка дополнения доступна в версиях его эпохи и во всех
более поздних.</p>
<div class="grid small">__BACKS__</div>
<h2>Значки интерфейса</h2>
<p class="note">Крупно, в размере кнопки (32) и в размере пункта списка (20).</p>
<div class="grid small">__ICONS__</div>
<script>
const KEY = "classichs-icon-review:";
const boxes = [...document.querySelectorAll("textarea[data-key]")];
for (const t of boxes) {
  try { t.value = localStorage.getItem(KEY + t.dataset.key) || ""; } catch (e) {}
  t.classList.toggle("has", t.value.trim() !== "");
  t.addEventListener("input", () => {
    try { localStorage.setItem(KEY + t.dataset.key, t.value); } catch (e) {}
    t.classList.toggle("has", t.value.trim() !== "");
  });
}
function prompt() {
  const out = ["# Icon and card back review (Classic HS 0.78.0)", ""];
  const general = document.getElementById("general").value.trim();
  if (general) out.push("General: " + general, "");
  for (const section of ["set", "back", "icon"]) {
    const items = boxes.filter(t => t.dataset.section === section && t.value.trim() !== "");
    if (!items.length) continue;
    out.push({set: "## Set icons (packs/<pack>/ui/set_*.png)", back: "## Card backs (tools/gen_card_backs.py, ui/card_backs.gd)",
      icon: "## Interface icons (ui/icons.gd, Icons._Pen.i_<kind>)"}[section], "");
    for (const t of items) out.push("- " + t.dataset.label + ": " + t.value.trim().replace(/\\n+/g, " "));
    out.push("");
  }
  return out.join("\\n");
}
document.getElementById("do-export").onclick = async () => {
  const text = prompt();
  const area = document.getElementById("export");
  area.value = text; area.style.display = "block";
  try { await navigator.clipboard.writeText(text); document.getElementById("status").textContent = "Скопировано"; }
  catch (e) { area.select(); document.getElementById("status").textContent = "Скопируйте текст из поля ниже"; }
};
document.getElementById("do-clear").onclick = () => {
  if (!confirm("Удалить все комментарии?")) return;
  for (const t of boxes) { t.value = ""; t.classList.remove("has"); try { localStorage.removeItem(KEY + t.dataset.key); } catch (e) {} }
};
</script></body></html>
"""


def box(section, key, label):
    return (f'<textarea data-section="{section}" data-key="{section}:{html.escape(key)}" '
            f'data-label="{html.escape(label)}" placeholder="Комментарий"></textarea>')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default=str(Path.home() / "ClassicHS-local" / "pages" / "icons"))
    ap.add_argument("--no-render", action="store_true")
    a = ap.parse_args()
    out = Path(a.out).expanduser()
    files = out / "icons_files"
    if not a.no_render:
        files.mkdir(parents=True, exist_ok=True)
        subprocess.run(["godot", "--path", str(ROOT), "--script", "res://tools/icon_review_shots.gd", "--", str(files)],
                       check=True, capture_output=True)
    lst = json.load(open(files / "list.json"))
    e = html.escape
    sets = "".join(
        f'<div class="item"><div class="title">{e(s["name"] or s["key"])}</div>'
        f'<div class="sub">{e(s["key"])} · {e(s["icon"])}</div><div class="pics">'
        + (f'<img class="card" src="icons_files/sets/{s["file"]}_card.png" alt="">' if s["card"] else "")
        + f'<img class="mark on-dark" src="icons_files/sets/{s["file"]}.png" alt="">'
        f'<span class="on-light"><img class="mark" src="icons_files/sets/{s["file"]}.png" alt=""></span></div>'
        + box("set", s["key"], f'{s["name"]} ({s["key"]}, {s["icon"]})') + "</div>" for s in lst["sets"])
    backs = "".join(
        f'<div class="item"><div class="title">{e(b["name"])}</div><div class="sub">{e(b["id"])}</div>'
        f'<div class="pics"><img class="back" src="icons_files/backs/{b["file"]}.png" alt=""></div>'
        + box("back", b["id"], f'{b["name"]} ({b["id"]})') + "</div>" for b in lst["backs"])
    icons = "".join(
        f'<div class="item"><div class="title">{e(k)}</div><div class="pics">'
        f'<img class="icon-big" src="icons_files/icons/{k}.png" alt="">'
        f'<img class="icon-small" src="icons_files/icons/{k}.png" alt="">'
        f'<img class="icon-tiny" src="icons_files/icons/{k}.png" alt=""></div>'
        + box("icon", k, k) + "</div>" for k in lst["icons"])
    page = out / "index.html"
    page.write_text(PAGE.replace("__SETS__", sets).replace("__BACKS__", backs).replace("__ICONS__", icons), encoding="utf-8")
    if out == Path.home() / "ClassicHS-local" / "pages" / "icons":
        import pages
        pages.register("icons", path="icons/index.html")
    print(page)


if __name__ == "__main__":
    main()
