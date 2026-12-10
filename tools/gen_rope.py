#!/usr/bin/env python3
"""Paints the turn timer's rope (ui/fuse.gd) with the local Codex CLI: one sheet on chroma green with a straight
hemp rope and the same rope charred, then cuts it into ui/sprites/rope.png and rope_char.png (tools/rope_cut.gd:
the green keyed out, a horizontally seamless stretch of each).
Codex runs under tools/codex_guard.sh. The sheet build/rope/sheet.png is kept (delete it to paint again).

Usage: python3 tools/gen_rope.py
"""
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORK = ROOT / "build" / "rope"
CODEX = "/Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex"
PROMPT = (
    "Generate one image with your image tool and save it as out/sheet.png (landscape 3:2, about 1536x1024). "
    "A game interface sprite sheet for a warm, painterly fantasy card game (the style of the reference icon ref1.png: "
    "soft painted volume lit from the upper left, gentle highlights, a clean darker outline, few details). "
    "The background is one flat pure chroma green (#00FF00) everywhere, no shadow, gradient or texture, and the "
    "drawings contain no green at all. Two rows, a wide green gap between them:\n"
    "1) top row: one long, perfectly straight, perfectly horizontal thick twisted hemp rope, three strands twisted "
    "in a regular even spiral, warm golden-tan hemp with a few fine fibres, running across the whole image width "
    "from the left edge to the right edge (cut off by both edges, no ends visible), the same thickness everywhere, "
    "about 1/9 of the image height thick, lit from the upper left, no knots, no frayed ends.\n"
    "2) bottom row: the very same rope, the same size and twist, but completely charred: black and dark grey "
    "burnt fibres with a little light grey ash on top, a few faint glowing orange cracks, also running edge to edge "
    "straight and horizontal.\n"
    "No text, no labels, no frame, no cast shadow on the background."
)


def main():
    sheet = WORK / "sheet.png"
    if not sheet.exists():
        (WORK / "out").mkdir(parents=True, exist_ok=True)
        subprocess.run(["cp", str(ROOT / "ui/icons/arena.webp"), str(WORK / "ref1.webp")])
        guard = subprocess.Popen([str(ROOT / "tools/codex_guard.sh"), "90", "gen_rope.py"])
        try:
            subprocess.run([CODEX, "exec", "--skip-git-repo-check", "--ephemeral", "-s", "workspace-write", "-C",
                            str(WORK), "-i", str(WORK / "ref1.webp"), "--", PROMPT.replace("ref1.png", "ref1.webp")],
                           stdin=subprocess.DEVNULL, timeout=1800)
        finally:
            guard.terminate()
        subprocess.run(["cp", str(WORK / "out" / "sheet.png"), str(sheet)], check=True)
    subprocess.run(["godot", "--headless", "--path", str(ROOT), "--script", "res://tools/rope_cut.gd", "--",
                    str(sheet), str(ROOT / "ui/sprites")], check=True)


if __name__ == "__main__":
    main()
