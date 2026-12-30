#!/bin/sh
# Batteries of the iPhone and Watch, from FlickLock's server. Prints nothing, and so shows nothing, without them.
curl -fs -m 1 http://127.0.0.1:8765/devices | /usr/bin/jq -r --argjson now "$(date +%s)" '
  .devices[]? | select($now - .seen < 3600 and .battery != null)
  | (.battery * 100 | round) as $b
  | "\(if $b <= 20 and (.charging | not) then "! " else "" end)\(.name) \($b)%\(if .charging then ", charging" else "" end)"' 2>/dev/null
