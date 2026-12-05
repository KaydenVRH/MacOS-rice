#!/bin/sh
# ktab.sh — let Claude Code label its kitty tab (mini herdr).
# Pairs with tab_title_template in kitty/.config/kitty/kitty.conf.
#   ktab name "<task>"     set the task label (keeps current state icon)
#   ktab state working|done|attention   set the state icon (used by hooks)
#   ktab reset             give the tab back to kitty's tab_title_template
# Works without listen_on: writes kitty's remote-control escape straight to
# the tty of the nearest ancestor that has one (the claude process).
# Wraps in tmux passthrough when inside tmux.

[ -n "${KITTY_WINDOW_ID:-}" ] || exit 0

# find a tty by walking up the process tree
p=$$; tty=""
while [ -n "$p" ] && [ "$p" != 1 ] && [ "$p" != 0 ]; do
  t=$(ps -o tty= -p "$p" 2>/dev/null | tr -d ' ')
  case "$t" in ""|"??"|"?") ;; *) tty="/dev/$t"; break ;; esac
  p=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')
done
[ -n "$tty" ] && [ -w "$tty" ] || exit 0

state_dir="${TMPDIR:-/tmp}/ktab"; mkdir -p "$state_dir"
key="$state_dir/$(basename "$tty")"

cmd="${1:-}"; shift 2>/dev/null
case "$cmd" in
  name)  printf '%s' "$*" > "$key.name" ;;
  state) printf '%s' "${1:-}" > "$key.state" ;;
  reset) rm -f "$key.name" "$key.state" ;;
  *) echo "usage: ktab name <task> | state working|done|attention | reset" >&2; exit 2 ;;
esac

if [ "$cmd" = reset ]; then
  title=""
else
  name=$(cat "$key.name" 2>/dev/null)
  [ -n "$name" ] || name=$(basename "$PWD")
  case "$(cat "$key.state" 2>/dev/null)" in
    working)   icon="● " ;;
    done)      icon="✓ " ;;
    attention) icon="! " ;;
    *)         icon="" ;;
  esac
  title="$(printf '\342\201\243')$icon$name"   # U+2063 marker for tab_title_template
fi

# JSON-escape the title
esc=$(printf '%s' "$title" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | tr -d '\000-\037')
seq=$(printf '\033P@kitty-cmd{"cmd":"set-tab-title","version":[0,49,2],"no_response":true,"payload":{"title":"%s"}}\033\\' "$esc")
if [ -n "${TMUX:-}" ]; then
  E=$(printf '\033'); seq=$(printf '%s' "$seq" | sed "s/$E/$E$E/g")
  seq=$(printf '\033Ptmux;%s\033\\' "$seq")
fi
printf '%s' "$seq" > "$tty"
exit 0
