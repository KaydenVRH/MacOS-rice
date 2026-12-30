#!/bin/sh
# Git repositories with something left to commit or push. "! " makes a line stand out.
for d in "$HOME"/programs/*/ "$HOME/dotfiles/"; do
  [ -e "$d/.git" ] || continue
  n=$(git -C "$d" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
  a=$(git -C "$d" rev-list --count '@{u}..' 2>/dev/null || echo 0)
  [ "$n" = 0 ] && [ "$a" = 0 ] && continue
  s=
  [ "$n" != 0 ] && s="$n changed"
  [ "$a" != 0 ] && s="${s:+$s, }$a to push"
  echo "! $(basename "$d"): $s"
done | head -8 | grep . || echo "All committed and pushed"
