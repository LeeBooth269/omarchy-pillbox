#!/bin/sh
# Claude Code hook: leave a file saying what this session is doing, for the pill to show.
#   hook.sh working             a prompt was sent
#   hook.sh working-if-waiting  a tool ran: if it was waiting for you, it is working again
#   hook.sh waiting             it needs your permission
#   hook.sh end                 it has stopped or the session is over
# One file per session in ~/.local/state/omarchy-pillbox/agents: <session>.working or <session>.waiting.
# It reads the hook's JSON on stdin, writes nothing else, and always succeeds.
dir="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy-pillbox/agents"
sid=$(jq -r '.session_id // empty' 2>/dev/null)
case "$sid" in '' | *[!A-Za-z0-9_-]*) exit 0 ;; esac
mkdir -p "$dir" 2>/dev/null
case "$1" in
  working-if-waiting) [ -e "$dir/$sid.waiting" ] || exit 0; rm -f "$dir/$sid.waiting"; : > "$dir/$sid.working" ;;
  working) rm -f "$dir/$sid.working" "$dir/$sid.waiting"; : > "$dir/$sid.working" ;;
  waiting) rm -f "$dir/$sid.working" "$dir/$sid.waiting"; : > "$dir/$sid.waiting" ;;
  end) rm -f "$dir/$sid.working" "$dir/$sid.waiting" ;;
esac
exit 0
