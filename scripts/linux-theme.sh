#!/usr/bin/env bash
# linux-theme.sh — put on a kshell theme under Hyprland, as `kshell theme`
# does on the Mac.
#
#   linux-theme.sh            pick one with fzf (alt-t)
#   linux-theme.sh <name>     put it on (any case: eclipse, "arcane bloodmoon")
#   linux-theme.sh --list     the names
#
# The themes are kshell's own: the [[theme_launcher.themes]] in
# ~/.config/kshell/config.toml. Putting one on rewrites the same lines kshell
# does — the [theme] section (which yt-tui follows), kitty's theme include and
# opacity, neovim's colorscheme and lualine palette, Claude Code's theme, tmux
# through tmux-theme.sh — and, for Hyprland, writes ~/.config/hypr/theme.lua
# (the border colours and blur) and hyprpaper.conf (the wallpaper).
#
# Not yet: live wallpapers (lwp's shaders and videos).

set -euo pipefail

DOTFILES="${DOTFILES:-$HOME/dotfiles}"
KSHELL_CONF="$HOME/.config/kshell/config.toml"
KITTY_CONF="$HOME/.config/kitty/kitty.conf"
NVIM_INIT="$HOME/.config/nvim/init.lua"
CLAUDE_SETTINGS="$HOME/.claude/settings.json"
HYPR="$HOME/.config/hypr"

# Every theme, one per line, as tab-separated key=value pairs.
themes() {
  awk '
    /^\[\[theme_launcher\.themes\]\]/ { if (t != "") print t; t = ""; inside = 1; next }
    /^\[/ { if (t != "") print t; t = ""; inside = 0; next }
    inside && /^[a-z_]+[ \t]*=/ {
      key = $0; sub(/[ \t]*=.*/, "", key)
      val = $0; sub(/^[^=]*=[ \t]*/, "", val)
      if (val ~ /^"/) { sub(/^"/, "", val); sub(/".*/, "", val) } else { sub(/[ \t#].*/, "", val) }
      t = t (t == "" ? "" : "\t") key "=" val
    }
    END { if (t != "") print t }
  ' "$KSHELL_CONF"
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

# kitty: the include inside the theme block, and the theme's opacity.
if [[ -f $KITTY_CONF && -n $(get kitty) ]]; then
  awk -v inc="include $(get kitty)" -v opacity="$(get opacity)" '
    /BEGIN_KITTY_THEME/ { inblock = 1 }
    /END_KITTY_THEME/ { inblock = 0 }
    inblock && /^[ \t]*include / { print inc; next }
    opacity != "" && /^background_opacity / { print "background_opacity " opacity; next }
    { print }
  ' "$KITTY_CONF" > "$KITTY_CONF.tmp" && cat "$KITTY_CONF.tmp" > "$KITTY_CONF" && rm "$KITTY_CONF.tmp"
  pkill -USR1 -x kitty 2>/dev/null || true
  done_ "kitty"
fi

# neovim: the colorscheme line and the lualine palette's fg/dim/accent/mid.
if [[ -f $NVIM_INIT && -n $(get nvim) ]]; then
  sed -i -E \
    -e "s/^vim\.cmd\.colorscheme\(.*\)$/vim.cmd.colorscheme(\"$(get nvim)\")/" \
    -e "s/^([[:space:]]*fg[[:space:]]*=[[:space:]]*)\"#[0-9A-Fa-f]+\"/\1\"$(get foreground)\"/" \
    -e "s/^([[:space:]]*dim[[:space:]]*=[[:space:]]*)\"#[0-9A-Fa-f]+\"/\1\"$(get dim)\"/" \
    -e "s/^([[:space:]]*accent[[:space:]]*=[[:space:]]*)\"#[0-9A-Fa-f]+\"/\1\"$(get accent)\"/" \
    -e "s/^([[:space:]]*mid[[:space:]]*=[[:space:]]*)\"#[0-9A-Fa-f]+\"/\1\"$(get mid)\"/" \
    "$NVIM_INIT"
  done_ "neovim (new sessions)"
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
