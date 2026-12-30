#!/bin/sh
# recall's open reminders as "2026-12-31 14:00 text", for glasstty's calendar and dashboard.
# What is overdue shows up under today.
today=$(date +%Y-%m-%d)
"$HOME/.local/bin/recall" tasks --json 2>/dev/null | /usr/bin/jq -r --arg today "$today" '
  .[] | select(.done | not) | select(.due != null)
  | (.due | sub("T"; " ")) as $d
  | if $d[0:10] < $today then "\($today) late: \(.title)" else "\($d[0:16]) \(.title)" end' | sort
