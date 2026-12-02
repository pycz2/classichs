#!/bin/bash
# Stops a Codex picture generation (tools/gen_art_styles.py, tools/pack_backgrounds.py, …: PROCESS, a script
# name; default gen_art_styles.py) and its codex exec children when the weekly Codex limit (`secondary`) is
# MAX_USED percent used or more (default 90, so less than 10 % is left) or the 5-hour one (`primary`) 95 % or
# more. It reads the limits through `codex app-server` (account/rateLimits/read, free) every 3 minutes, and
# also stops the generation when they cannot be read 5 times in a row. Exits when the generation ends.
# Usage: tools/codex_guard.sh [MAX_USED] [PROCESS]
C=${CODEX:-/Applications/ChatGPT.app/Contents/Resources/codex}
MAX=${1:-90}
P=${2:-gen_art_styles.py}
PAT="[${P:0:1}]${P:1}"  # (a pattern that does not match this script's own command line)
used() {
  (printf '%s\n' '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"clientInfo":{"name":"ratecheck","version":"0.1"}}}' \
    '{"jsonrpc":"2.0","method":"initialized"}' '{"jsonrpc":"2.0","id":2,"method":"account/rateLimits/read"}'; sleep 8) \
  | "$C" app-server 2>/dev/null | python3 -c 'import sys,json
for l in sys.stdin:
    m=json.loads(l)
    if m.get("id")==2:
        r=m["result"]["rateLimits"]; print(int(r["secondary"]["usedPercent"]), int(r["primary"]["usedPercent"])); break' 2>/dev/null
}
stop() {
  for p in $(pgrep -f "$PAT"); do kids=$(pgrep -P "$p"); kill "$p"; [ -n "$kids" ] && kill $kids; done
  echo "STOPPED: $1"; exit 0
}
fails=0
while pgrep -f "$PAT" >/dev/null; do
  read -r u h <<< "$(used)"; echo "$(date '+%m-%d %H:%M') weekly=${u:-?}% 5h=${h:-?}%"
  if [ -z "$u" ] || [ -z "$h" ]; then
    fails=$((fails + 1)); [ $fails -ge 5 ] && stop "the Codex limits could not be read 5 times in a row"
  else
    fails=0; [ "$u" -ge "$MAX" ] && stop "weekly Codex limit used $u% (>= $MAX%)"
    [ "$h" -ge 95 ] && stop "5-hour Codex limit used $h% (>= 95%)"
  fi
  sleep 180
done
echo "generation finished, guard exits"
