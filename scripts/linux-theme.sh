#!/usr/bin/env bash
# linux-theme.sh — put on a kshell theme under Hyprland, as `kshell theme`
# does on the Mac.
#
#   linux-theme.sh            pick one with fzf (alt-t)
#   linux-theme.sh <name>     put it on (any case: eclipse, "arcane bloodmoon")
#   linux-theme.sh --list     the names
#
# The themes are kshell's own: the [[theme_launcher.themes]] in
# ~/.config/kshell/config.toml and themes-archive.toml beside it. Putting one on writes what kshell does — the
# [theme] section (which yt-tui follows), kitty's and neovim's kshell-theme
# files (the include and glass; the colorscheme and status line), Claude
# Code's theme, tmux through tmux-theme.sh — and, for Hyprland,
# ~/.config/hypr/theme.lua (the border colours and blur) and hyprpaper.conf
# (the wallpaper).
#
# Not yet: live wallpapers (lwp's shaders and videos).

set -euo pipefail

DOTFILES="${DOTFILES:-$HOME/dotfiles}"
KSHELL_CONF="$HOME/.config/kshell/config.toml"
# kshell doesn't run here, so Chameleon (colours read off the desktop by
# kshell) can't either: the archived themes, which kshell itself doesn't read,
# are this side's list too.
KSHELL_ARCHIVE="$HOME/.config/kshell/themes-archive.toml"
KITTY_DIR="$HOME/.config/kitty"
NVIM_DIR="$HOME/.config/nvim"
CLAUDE_SETTINGS="$HOME/.claude/settings.json"
HYPR="$HOME/.config/hypr"

# Every theme, one per line, as tab-separated key=value pairs.
themes() {
  local files=("$KSHELL_CONF")
  [[ -f $KSHELL_ARCHIVE ]] && files+=("$KSHELL_ARCHIVE")
  awk '
    FNR == 1 { if (t != "") print t; t = ""; inside = 0 }
    /^\[\[theme_launcher\.themes\]\]/ { if (t != "") print t; t = ""; inside = 1; next }
    /^\[/ { if (t != "") print t; t = ""; inside = 0; next }
    inside && /^[a-z_]+[ \t]*=/ {
      key = $0; sub(/[ \t]*=.*/, "", key)
      val = $0; sub(/^[^=]*=[ \t]*/, "", val)
      if (val ~ /^"/) { sub(/^"/, "", val); sub(/".*/, "", val) } else { sub(/[ \t#].*/, "", val) }
      t = t (t == "" ? "" : "\t") key "=" val
    }
    END { if (t != "") print t }
  ' "${files[@]}"
}

names() { themes | tr '\t' '\n' | sed -n 's/^name=//p'; }

case "${1:-}" in
  --list) names; exit 0 ;;
  "") name=$(names | fzf --prompt "theme > " --height 100% --reverse) || exit 0 ;;
  *) name=$* ;;
esac

# Reads to the end rather than exiting at the match: exiting early would
# SIGPIPE themes(), which pipefail turns into a silent failure.
line=$(themes | awk -F'\t' -v want="name=$name" '!found { for (i = 1; i <= NF; i++) if (tolower($i) == tolower(want)) { print; found = 1; break } }')
[[ -n $line ]] || { echo "No theme called \"$name\". Themes: $(names | paste -sd, -)" >&2; exit 1; }

declare -A T
IFS=$'\t' read -ra pairs <<<"$line"
for pair in "${pairs[@]}"; do T[${pair%%=*}]=${pair#*=}; done
get() { echo "${T[$1]:-}"; }
done_() { printf '  \033[36m✓\033[0m %s\n' "$1"; }
skip() { printf '  \033[33m-\033[0m %s\n' "$1"; }

echo "$(get name)"

# kshell's [theme]: name, the palette, and the family's effects for a variant.
if [[ -f $KSHELL_CONF ]]; then
  block="[theme]"$'\n'"name = \"$(get name)\""
  for key in accent highlight foreground dim mid background; do
    [[ -n $(get $key) ]] && block+=$'\n'"$key = \"$(get $key)\""
  done
  effects=$(get effects)
  [[ -z $effects && -n $(get variant_of) ]] && effects=$(get variant_of)
  [[ -n $effects ]] && block+=$'\n'"effects = \"${effects,,}\""
  # Replace the section up to the blank line or header that ends it.
  awk -v block="$block" '
    $0 == "[theme]" { print block; skipping = 1; next }
    skipping && ($0 ~ /^[ \t]*$/ || $0 ~ /^\[/) { skipping = 0 }
    !skipping
  ' "$KSHELL_CONF" > "$KSHELL_CONF.tmp" && cat "$KSHELL_CONF.tmp" > "$KSHELL_CONF" && rm "$KSHELL_CONF.tmp"
  done_ "kshell [theme] (yt-tui follows it)"
fi

# kitty: the theme's include and glass, in the file kitty.conf includes
# (kshell writes the same one, [theme_launcher] kitty_theme).
if [[ -d $KITTY_DIR && -n $(get kitty) ]]; then
  {
    echo "# Written by scripts/linux-theme.sh for $(get name); not tracked."
    echo "include $(get kitty)"
    [[ -n $(get opacity) ]] && echo "background_opacity $(get opacity)"
    [[ -n $(get blur) ]] && echo "background_blur $(get blur)"
  } > "$KITTY_DIR/kshell-theme.conf"
  pkill -USR1 -x kitty 2>/dev/null || true
  done_ "kitty"
fi

# neovim: the colorscheme and the status line's palette, in the module
# init.lua reads and open editors follow ([theme_launcher] nvim_theme).
if [[ -d $NVIM_DIR && -n $(get nvim) ]]; then
  {
    echo "-- Written by scripts/linux-theme.sh for $(get name); not tracked."
    echo "return {"
    echo "  colorscheme = \"$(get nvim)\","
    echo "  palette = {"
    for pair in fg:foreground dim:dim accent:accent mid:mid; do
      [[ -n $(get ${pair#*:}) ]] && echo "    ${pair%%:*} = \"$(get ${pair#*:})\","
    done
    echo "  },"
    echo "}"
  } > "$NVIM_DIR/kshell-theme.lua"
  done_ "neovim"
fi

# Claude Code: the theme's own custom theme, or auto.
if [[ -f $CLAUDE_SETTINGS ]] && command -v jq >/dev/null; then
  value=auto
  [[ -n $(get claude) ]] && value="custom:$(get claude)"
  jq --arg t "$value" '.theme = $t' "$CLAUDE_SETTINGS" > "$CLAUDE_SETTINGS.tmp" \
    && cat "$CLAUDE_SETTINGS.tmp" > "$CLAUDE_SETTINGS" && rm "$CLAUDE_SETTINGS.tmp"
  done_ "Claude Code"
fi

# tmux
"$DOTFILES/scripts/tmux-theme.sh" "$(get name)" "$(get accent)" "$(get highlight)" \
  "$(get foreground)" "$(get dim)" "$(get mid)" "$(get background)" >/dev/null 2>&1 || true
done_ "tmux"

# Hyprland: theme.lua, read fresh on every reload.
mkdir -p "$HYPR"
cat > "$HYPR/theme.lua" <<EOF
-- Written by scripts/linux-theme.sh for $(get name); not tracked.
return {
    name      = "$(get name)",
    accent    = "$(get accent)",
    highlight = "$(get highlight)",
    dim       = "$(get dim)",
    blur      = ${T[blur]:-0},
}
EOF

# The wallpaper: hyprpaper on every display.
wallpaper=$(get wallpaper)
wallpaper=${wallpaper/#\~/$HOME}
if [[ -f $wallpaper ]]; then
  cat > "$HYPR/hyprpaper.conf" <<EOF
# Written by scripts/linux-theme.sh for $(get name); not tracked.
splash = false

wallpaper {
    monitor =
    path = $wallpaper
    fit_mode = cover
}
EOF
fi

if hyprctl version >/dev/null 2>&1; then
  hyprctl reload >/dev/null
  pkill -x hyprpaper 2>/dev/null || true
  [[ -f $HYPR/hyprpaper.conf ]] && { setsid hyprpaper >/dev/null 2>&1 & }
  done_ "Hyprland, wallpaper"
else
  done_ "Hyprland, wallpaper (from its next start)"
fi
[[ -n $(get shader)$(get live_wallpaper) ]] && skip "live wallpaper: not on Linux yet"

# Picked from the alt-t window: let the ticks show for a moment.
[[ -z ${1:-} ]] && sleep 0.8
exit 0
