#!/bin/bash
# Stops a Codex picture generation (tools/gen_art_styles.py, tools/pack_backgrounds.py, …: PROCESS, a script
# name; default gen_art_styles.py) and its codex exec children when the weekly Codex limit is MAX_USED
# percent used or more (default 90, so less than 10 % is left), or the 5-hour limit FIVE_MAX percent (default 95).
# It reads both through `codex app-server` (account/rateLimits/read, free: the window of 10080 minutes is the
# weekly one, of 300 the 5-hour one) every GUARD_EVERY seconds (default 180), and also stops the generation when
# the limits cannot be read 5 times in a row. Exits when the generation ends. The generation may start it itself
# (subprocess.Popen: it is then this script's parent; macOS's pgrep leaves a process's parents out, so ps finds it).
# The generation is a process that runs the script PROCESS (python3 [options] tools/PROCESS ..., or PROCESS itself),
# not a shell whose command line only names it (an agent's Bash tool: zsh -c '... PROCESS ...').
# Codex: CODEX, else ChatGPT.app's codex-cli/bin/codex, else its older place (CODEX_APP: the app's Resources folder).
# Self-check: python3 tools/test_codex_guard.py (CODEX_GUARD_ANSWER: the app-server's answer, instead of Codex).
# Usage: tools/codex_guard.sh [MAX_USED] [PROCESS]
APP=${CODEX_APP:-/Applications/ChatGPT.app/Contents/Resources}
if [ -x "$APP/codex-cli/bin/codex" ]; then C=${CODEX:-$APP/codex-cli/bin/codex}; else C=${CODEX:-$APP/codex}; fi
MAX=${1:-90}
export P=${2:-gen_art_styles.py}
FIVE_MAX=${FIVE_MAX:-95}
answer() {
  if [ -n "$CODEX_GUARD_ANSWER" ]; then
    printf '%s\n' "$CODEX_GUARD_ANSWER"
  else
    (printf '%s\n' '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"clientInfo":{"name":"ratecheck","version":"0.1"}}}' \
      '{"jsonrpc":"2.0","method":"initialized"}' '{"jsonrpc":"2.0","id":2,"method":"account/rateLimits/read"}'; sleep 8) \
      | "$C" app-server 2>/dev/null
  fi
}
# "<weekly used> <5-hour used>" (percent), or nothing when the answer has no limits
used() {
  answer | python3 -c 'import sys,json
for l in sys.stdin:
    m=json.loads(l)
    if m.get("id")==2:
        w={x.get("windowDurationMins"):x["usedPercent"] for x in m["result"]["rateLimits"].values() if isinstance(x,dict) and "usedPercent" in x}
        print(int(w[10080]), int(w.get(300,0))); break' 2>/dev/null
}
# the generation's processes: the program, or the first word after an interpreter and its options, is the script P
# (not this script or its subshells; not a shell that only names P in its command; P is in awk's environment)
gen() {
  ps -Ao pid=,ppid=,command= | awk -v me=$$ '$1 != me && $2 != me {
    for (i = 3; i <= NF && i <= 6; i++) {
      n = split($i, part, "/")
      if (part[n] == ENVIRON["P"]) { print $1; break }
      if (i > 3 && substr($i, 1, 1) != "-") break
    }
  }'
}
stop() {
  for p in $(gen); do
    kids=$(ps -Ao pid=,ppid= | awk -v p="$p" -v me=$$ '$2 == p && $1 != me {print $1}')
    kill "$p"; [ -n "$kids" ] && kill $kids
  done
  echo "STOPPED: $1"; exit 0
}
fails=0
while [ -n "$(gen)" ]; do
  read -r week five <<< "$(used)"
  echo "$(date '+%m-%d %H:%M') weekly used=${week:-?}%, 5-hour used=${five:-?}%"
  if [ -z "$week" ]; then
    fails=$((fails + 1)); [ $fails -ge 5 ] && stop "the Codex limits could not be read 5 times in a row"
  else
    fails=0
    [ "$week" -ge "$MAX" ] && stop "weekly Codex limit used $week% (>= $MAX%)"
    [ "$five" -ge "$FIVE_MAX" ] && stop "5-hour Codex limit used $five% (>= $FIVE_MAX%)"
  fi
  sleep "${GUARD_EVERY:-180}"
done
echo "generation finished, guard exits"
