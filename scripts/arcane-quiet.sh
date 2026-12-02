#!/usr/bin/env bash
# arcane-quiet.sh — flip between the current theme and Arcane Moonsteel.
#
# Moonsteel is Arcane with nothing pink or purple in it. Switching to it also
# turns the macOS accent and highlight colours blue; switching back restores
# the theme and the accent that were on before. Bound to alt-shift-t.

set -euo pipefail

KSHELL="${KSHELL:-$HOME/.local/bin/kshell}"
CONFIG="$HOME/.config/kshell/config.toml"
STATE="$HOME/.local/state/arcane-quiet"
QUIET="Arcane Moonsteel"

# The theme kshell is wearing: the name in its [theme] section.
current=$(awk '/^\[theme\]/{t=1; next} /^\[/{t=0} t && /^name *=/{sub(/^name *= *"/, ""); sub(/".*/, ""); print; exit}' "$CONFIG")

# Tell running apps the accent changed, as System Settings does.
announce() {
  osascript -l JavaScript -e '
    ObjC.import("Foundation");
    const c = $.NSDistributedNotificationCenter.defaultCenter;
    for (const n of ["AppleColorPreferencesChangedNotification", "AppleAquaColorVariantChanged"])
      c.postNotificationNameObjectUserInfoDeliverImmediately(n, $(), $(), true);' >/dev/null
}

if [[ $current == "$QUIET" ]]; then
  # Back to what was on before (Arcane if nothing was saved).
  theme="Arcane" accent="" highlight=""
  if [[ -f $STATE ]]; then
    { IFS= read -r theme; IFS= read -r accent; IFS= read -r highlight; } < "$STATE" || true
  fi
  "$KSHELL" theme "${theme:-Arcane}"
  if [[ -n $accent ]]; then defaults write -g AppleAccentColor -int "$accent"; else defaults delete -g AppleAccentColor 2>/dev/null || true; fi
  if [[ -n $highlight ]]; then defaults write -g AppleHighlightColor -string "$highlight"; else defaults delete -g AppleHighlightColor 2>/dev/null || true; fi
  rm -f "$STATE"
else
  mkdir -p "$(dirname "$STATE")"
  {
    echo "$current"
    defaults read -g AppleAccentColor 2>/dev/null || echo ""
    defaults read -g AppleHighlightColor 2>/dev/null || echo ""
  } > "$STATE"
  "$KSHELL" theme "$QUIET"
  defaults write -g AppleAccentColor -int 4
  defaults write -g AppleHighlightColor -string "0.698039 0.843137 1.000000 Blue"
fi
announce
