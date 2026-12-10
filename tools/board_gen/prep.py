#!/usr/bin/env python3
"""Prepares one Codex board run at Codex's own size (1672x941, the size it paints 16:9 at), so nothing is stretched:
  WORK/ref1.png  the owner's markup on white, resized to 1672x941
  WORK/ref2.png  the style reference board, resized to 1672x941
  WORK/prompt.txt  the prompt with every coordinate (1280x720 frame) scaled to the 1672x941 frame
Usage: python3 prep.py WORK STYLE_BOARD PROMPT_1280.txt
Then: bash gen.sh WORK WORK/prompt.txt (under tools/codex_guard.sh) and bash finish.sh DIR (finish.sh scales back to 1280x720).
"""
import re
import subprocess
import sys
from pathlib import Path

W, H = 1672, 941
K = (W / 1280 + H / 720) / 2  # 1.3066: the two axes differ by 0.05 %
MARKUP = Path(__import__("os").environ.get("MARKUP", Path(__file__).resolve().parents[2] / "art/concepts/boards/markup-exact.png"))


def scale_text(t: str) -> str:
    t = t.replace("1280x720", f"{W}x{H}")
    out = []
    coords = False
    for line in t.split("\n"):
        if line.startswith("IMAGE 1"):
            coords = True
        elif line.startswith("IMAGE 2"):
            coords = False
        if coords and line.startswith("- "):  # the colour lines: their numbers are coordinates or pixel sizes
            line = re.sub(r"(?<![\w.#])(\d{1,4})(?![\w.%])", lambda m: str(round(int(m.group(1)) * K)), line)
        out.append(line)
    return "\n".join(out)


def main():
    work, style, prompt = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])
    work.mkdir(parents=True, exist_ok=True)
    (work / "out").mkdir(exist_ok=True)
    subprocess.run(["magick", str(MARKUP), "-background", "white", "-flatten", "-alpha", "off", "-filter", "point",
                    "-resize", f"{W}x{H}!", str(work / "ref1.png")], check=True)
    subprocess.run(["magick", style, "-resize", f"{W}x{H}!", str(work / "ref2.png")], check=True)
    (work / "prompt.txt").write_text(scale_text(prompt.read_text()))
    print(work / "prompt.txt")


if __name__ == "__main__":
    main()
