#!/usr/bin/env bash
# arcane-quiet.sh — flip between the current theme and Arcane Moonsteel.
#
# Moonsteel is Arcane with nothing pink or purple in it. Switching back puts
# on the theme that was on before. The macOS accent and highlight follow the
# theme (macos-accent.sh), so they turn blue and back with it. Bound to
# alt-shift-t.

set -euo pipefail

KSHELL="${KSHELL:-$HOME/.local/bin/kshell}"
CONFIG="$HOME/.config/kshell/config.toml"
STATE="$HOME/.local/state/arcane-quiet"
QUIET="Arcane Moonsteel"

# The theme kshell is wearing: the name in its [theme] section.
current=$(awk '/^\[theme\]/{t=1; next} /^\[/{t=0} t && /^name *=/{sub(/^name *= *"/, ""); sub(/".*/, ""); print; exit}' "$CONFIG")

if [[ $current == "$QUIET" ]]; then
  # Back to what was on before (Arcane if nothing was saved).
  theme=""
  [[ -f $STATE ]] && IFS= read -r theme < "$STATE" || true
  "$KSHELL" theme "${theme:-Arcane}"
  rm -f "$STATE"
else
  mkdir -p "$(dirname "$STATE")"
  echo "$current" > "$STATE"
  "$KSHELL" theme "$QUIET"
fi
