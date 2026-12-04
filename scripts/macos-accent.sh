#!/usr/bin/env bash
# macos-accent.sh — give macOS the colours of a kshell theme.
#
#   macos-accent.sh <name> <accent>
#
# macOS only offers eight accent colours, so each theme gets the one that fits
# it best (the table below; a theme it doesn't name gets the nearest by hue).
# The text-selection highlight can be any colour: it gets the theme's own
# accent, softened toward white the way macOS's built-in highlights are.
# tmux-theme.sh runs this on every theme switch, kshell's and theme-switch.sh's.

set -euo pipefail

NAME=${1:-}
ACCENT=${2:-}

# macOS accent numbers
GRAPHITE=-1 RED=0 ORANGE=1 YELLOW=2 GREEN=3 BLUE=4 PURPLE=5 PINK=6

case "$NAME" in
  "Stark")            accent=$BLUE ;;    # arc-reactor cyan
  "Arcane")           accent=$PURPLE ;;  # violet spellglow
  "Arcane Bloodmoon") accent=$RED ;;     # crimson spellfire
  "Arcane Verdant")   accent=$GREEN ;;   # fey jade
  "Arcane Moonsteel") accent=$BLUE ;;    # steel blue
  "Neon")             accent=$PINK ;;    # hot magenta
  "Neon Violet")      accent=$PURPLE ;;  # electric violet
  "Eclipse")          accent=$YELLOW ;;  # the sun's gold
  "Abyss")            accent=$BLUE ;;    # bioluminescent teal, closer to blue than green
  "Forge")            accent=$ORANGE ;;  # molten orange
  "Frost")            accent=$BLUE ;;    # glacier blue
  "Phosphor")         accent=$GREEN ;;   # P1 phosphor
  "Phosphor Ultraviolet") accent=$PINK ;; # hot-pink phosphor
  "Sakura")           accent=$PINK ;;    # petal pink
  "Tempest")          accent=$BLUE ;;    # storm blue
  *)                  accent="" ;;
esac

# "#RRGGBB" or "#RRGGBBAA" → "r g b" (0–255); empty if it isn't a colour.
rgb() {
  local c=${1#\#}
  [[ $c =~ ^[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$ ]] || return 0
  printf '%d %d %d' "0x${c:0:2}" "0x${c:2:2}" "0x${c:4:2}"
}
read -r r g b <<<"$(rgb "$ACCENT")" || true

# Not in the table: the nearest accent by hue, graphite when it's nearly grey.
if [[ -z $accent && -n ${r:-} ]]; then
  accent=$(awk -v r="$r" -v g="$g" -v b="$b" 'BEGIN {
    max = r; if (g > max) max = g; if (b > max) max = b
    min = r; if (g < min) min = g; if (b < min) min = b
    if (max - min < 40) { print -1; exit }
    d = max - min
    if (max == r) h = 60 * (((g - b) / d) % 6)
    else if (max == g) h = 60 * ((b - r) / d + 2)
    else h = 60 * ((r - g) / d + 4)
    if (h < 0) h += 360
    # hue of each of macOS accent colours: red, orange, yellow, green, blue, purple, pink
    split("0 1 2 3 4 5 6", n); split("3 35 50 105 211 282 330", hue)
    best = 0; far = 999
    for (i = 1; i <= 7; i++) {
      dist = h - hue[i]; if (dist < 0) dist = -dist; if (dist > 180) dist = 360 - dist
      if (dist < far) { far = dist; best = n[i] }
    }
    print best
  }')
fi
[[ -n $accent ]] || exit 0

defaults write -g AppleAccentColor -int "$accent"
if [[ -n ${r:-} ]]; then
  # 60% of the way to white, like macOS's own highlight colours
  highlight=$(awk -v r="$r" -v g="$g" -v b="$b" 'BEGIN {
    printf "%.6f %.6f %.6f Other", (r + (255 - r) * 0.6) / 255, (g + (255 - g) * 0.6) / 255, (b + (255 - b) * 0.6) / 255
  }')
  defaults write -g AppleHighlightColor -string "$highlight"
fi

# Tell running apps, as System Settings does.
osascript -l JavaScript -e '
  ObjC.import("Foundation");
  const c = $.NSDistributedNotificationCenter.defaultCenter;
  for (const n of ["AppleColorPreferencesChangedNotification", "AppleAquaColorVariantChanged"])
    c.postNotificationNameObjectUserInfoDeliverImmediately(n, $(), $(), true);' >/dev/null
