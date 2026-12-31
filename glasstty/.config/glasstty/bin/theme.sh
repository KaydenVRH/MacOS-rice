#!/bin/sh
# Runs when a glasstty theme is picked (theme-command). Dresses Helium in the same
# colours: its theme is an unpacked extension, and it wears a new one on its next start.
# The folder is the one kshell's Chameleon used, which Helium already has loaded.
P=${XDG_STATE_HOME:-$HOME/.local/state}/glasstty/palette
OUT=${HELIUM_THEME:-$HOME/Library/Application Support/kshell/chameleon-helium}
[ -r "$P" ] && [ -d /Applications/Helium.app ] || exit 0
mkdir -p "$OUT"
SCENE=${HELIUM_SCENE:-cat} # the wallpaper to draw on the new tab page
awk -v scene="$SCENE" -v version="2.$(($(date +%s) / 65536)).$(($(date +%s) % 65536))" '
function hex(s,  i, v) { v = 0; for (i = 1; i <= length(s); i++) v = v * 16 + index("0123456789abcdef", tolower(substr(s, i, 1))) - 1; return v }
function rgb(k,  c) { c = colour[k]; return "[" hex(substr(c, 2, 2)) ", " hex(substr(c, 4, 2)) ", " hex(substr(c, 6, 2)) "]" }
function put(name, key) { out = out (out ? ",\n" : "") "      \"" name "\": " rgb(key) }
{ colour[$1] = $2 }
END {
	put("frame", "background"); put("frame_inactive", "background"); put("frame_incognito", "bar"); put("frame_incognito_inactive", "bar")
	put("background_tab", "background"); put("background_tab_inactive", "background")
	put("toolbar", "bar"); put("toolbar_text", "bar-text"); put("toolbar_button_icon", "accent")
	put("tab_text", "accent"); put("tab_background_text", "muted"); put("tab_background_text_inactive", "muted")
	put("bookmark_text", "bar-text"); put("omnibox_background", "background"); put("omnibox_text", "foreground")
	put("ntp_background", "background"); put("ntp_text", "foreground"); put("ntp_link", "accent"); put("ntp_header", "accent")
	printf "{\n  \"manifest_version\": 3,\n  \"name\": \"glasstty\",\n  \"description\": \"glasstty in %s, with %s.\",\n  \"version\": \"%s\",\n  \"theme\": {\n    \"images\": { \"theme_ntp_background\": \"ntp.png\" },\n    \"properties\": { \"ntp_background_alignment\": \"right bottom\", \"ntp_background_repeat\": \"no-repeat\" },\n    \"colors\": {\n%s\n    }\n  }\n}\n", colour["theme"], scene, version, out
}' "$P" > "$OUT/manifest.new" || exit 1
# Same colours as last time: leave it, or Helium would build the theme again for nothing.
if [ "$(grep -v '"version"' "$OUT/manifest.new")" = "$(grep -v '"version"' "$OUT/manifest.json" 2>/dev/null)" ]; then rm "$OUT/manifest.new"; exit 0; fi

# A hidden glasstty draws the scene behind an empty terminal and takes a picture of it.
draw() {
  G=$HOME/Applications/glasstty.app/Contents/MacOS/glasstty
  T=$(mktemp -d) || return 1
  printf 'set wallpaper %s\nset wallpaper-strength 70\nset status off\nset stats-bar off\nset crt off\n' "$SCENE" > "$T/conf"
  printf "printf '\\033[?25l\\033[2J'; exec sleep 30\n" > "$T/blank"
  env -u GLASSTTY_SOCK -u TMUX XDG_STATE_HOME="$T/state" GLASSTTY_CONF="$T/conf" GLASSTTY_DEBUG=1 "$G" --headless 1940x1100 > "$T/log" 2>&1 & pid=$!
  i=0; while [ $i -lt 50 ] && ! grep -q '^ready' "$T/log"; do sleep .1; i=$((i + 1)); done
  export GLASSTTY_SOCK; GLASSTTY_SOCK=$(sed -n 's/^ready //p' "$T/log")
  "$G" msg theme "$(sed -n 's/^theme //p' "$P")" && "$G" msg new-window "sh $T/blank" > /dev/null && sleep 1 && "$G" msg debug shot "$T/ntp.png"
  kill $pid; wait $pid 2> /dev/null
  sips --cropToHeightWidth 1060 1910 "$T/ntp.png" --out "$OUT/ntp.png" > /dev/null 2>&1; ok=$?
  rm -rf "$T"; return $ok
}
rm -f "$OUT/ntp.png"
draw || sed -i '' '/theme_ntp_background/d;/ntp_background_alignment/d' "$OUT/manifest.new"
mv "$OUT/manifest.new" "$OUT/manifest.json"
rm -f "$OUT/Cached Theme.pak" "$OUT/frame.png"
