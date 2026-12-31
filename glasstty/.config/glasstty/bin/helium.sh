#!/bin/sh
# Dresses Helium for glasstty: `sh ~/.config/glasstty/bin/helium.sh`
# Restarts it with its tabs, turns off the rounded frame around pages, gives code the
# console font, and opens the page style for Stylus to install (one click).
APP=/Applications/Helium.app/Contents/MacOS/Helium
DIR=${HELIUM_PROFILE:-$HOME/Library/Application Support/net.imput.helium}
STYLE=https://raw.githubusercontent.com/KaydenVRH/MacOS-rice/main/glasstty/.config/glasstty/helium/glasstty.user.css
PREFS=$DIR/Default/Preferences

if [ -z "$HELIUM_PROFILE" ]; then
  sh "$(dirname "$0")/theme.sh"
  pid=$(pgrep -x -f "$APP.*" | head -1)
  if [ -n "$pid" ]; then
    echo "Closing Helium..."
    kill "$pid"
    i=0; while kill -0 "$pid" 2> /dev/null; do
      sleep .25; i=$((i + 1))
      [ $i -gt 80 ] && { echo "Helium is still open (a download, or a page that asks to stay?). Close it and run this again."; exit 1; }
    done
  fi
fi

python3 - "$PREFS" <<'PY' || exit 1
import json, os, shutil, sys
path = sys.argv[1]
prefs = json.load(open(path))
def put(key, value):
    at = prefs
    *folders, last = key.split("|")
    for f in folders: at = at.setdefault(f, {})
    at[last] = value
put("helium|browser|rounded_frame", False)
put("webkit|webprefs|fonts|fixed|Zyyy", "glasstty")
shutil.copy2(path, path + ".before-glasstty")
with open(path + ".new", "w") as f: json.dump(prefs, f, separators=(",", ":"))
os.chmod(path + ".new", os.stat(path).st_mode & 0o777)
os.replace(path + ".new", path)
PY
[ -n "$HELIUM_PROFILE" ] && exit 0
open -a Helium --args --restore-last-session "$STYLE"
echo "Helium is back. Click \"Install style\" on the page that opened."
