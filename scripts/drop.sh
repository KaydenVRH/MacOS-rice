#!/bin/bash
# The drop-down terminal, one tmux session ("drop") with a window per tool.
#
#   drop.sh term               a shell
#   drop.sh music kmus         kmus, started if it isn't there
#
# Brings the terminal down on that window; pressed again there, puts it away.
# With another window of it showing, it only changes window.
export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"
name=${1:?usage: drop.sh NAME [COMMAND…]}
shift
kitten=/Applications/kitty.app/Contents/MacOS/kitten
export COLORTERM=truecolor
cd "$HOME" || exit 1

window() { tmux list-windows -t =drop -F '#{window_name}' 2>/dev/null | grep -qxF -- "$name"; }

if ! tmux has-session -t =drop 2>/dev/null; then
  tmux new-session -d -s drop -n "$name" "$@"
elif ! window; then
  tmux new-window -d -t =drop: -n "$name" "$@"
fi
tmux set-option -w -t "=drop:=$name" automatic-rename off \; \
     set-option -w -t "=drop:=$name" allow-rename off \; \
     set-option -w -t "=drop:=$name" window-status-format " $name " \; \
     set-option -w -t "=drop:=$name" window-status-current-format " $name " 2>/dev/null

# It hides when it loses the keyboard, so having it is being on screen.
if tmux list-clients -t =drop -F '#{client_flags}' 2>/dev/null | grep -q focused; then
  if [ "$(tmux display-message -p -t =drop: '#{window_name}')" != "$name" ]; then
    exec tmux select-window -t "=drop:=$name"
  fi
else
  tmux select-window -t "=drop:=$name"
fi
# Not kitten's own --detach: started from AeroSpace (no terminal) that exits 0
# and opens nothing.
nohup "$kitten" quick-access-terminal tmux attach-session -t =drop \
  </dev/null >"${TMPDIR:-/tmp}/drop.log" 2>&1 &
