#!/usr/bin/env bash
# Compile the wallpaper shaders for Qt's ShaderEffect, which only takes
# compiled .qsb files: every *.frag here becomes *.frag.qsb beside it.
# Needs qt6-shadertools (qsb).
set -euo pipefail
cd "$(dirname "$0")"
QSB=$(command -v qsb || echo /usr/lib/qt6/bin/qsb)
for frag in *.frag; do
  "$QSB" --qt6 -o "$frag.qsb" "$frag"
  echo "  $frag.qsb"
done
