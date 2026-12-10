#!/bin/bash
# One Codex board generation. Usage: bash gen.sh WORKDIR PROMPT_FILE
# WORKDIR holds ref1.png (the layout mask) and ref2.png (the style reference); the result lands in WORKDIR/out/board.png.
# Run it under the guard:  bash gen.sh work prompt.txt & ~/ws/like_classic_hs/tools/codex_guard.sh 90 gen.sh
APP=/Applications/ChatGPT.app/Contents/Resources
C=${CODEX:-$APP/codex-cli/bin/codex}
"$C" exec --skip-git-repo-check --ephemeral -s workspace-write -C "$1" -i "$1/ref1.png" -i "$1/ref2.png" -- "$(cat "$2")" </dev/null
