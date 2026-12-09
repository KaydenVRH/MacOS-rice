#!/usr/bin/env python3
"""Neon Violet fastfetch logo (writes fastfetch/.config/fastfetch/neon-violet.txt:
    python3 scripts/fastfetch-neon-violet.py > fastfetch/.config/fastfetch/neon-violet.txt)

The logo: the wallpaper's rainy street in box-drawing.

Blade signs hang either side, the big screen in the middle plays the
equaliser pyramid, string lights run overhead and the wet street gives it
all back, rippled. 24-bit colour, one file fastfetch prints as is.
"""
import sys

W, H = 46, 22
grid = [[(" ", None) for _ in range(W)] for _ in range(H)]

C = {
    "Y": "ffd23f", "y": "8a7330",          # string lights, a dim gold sign
    "O": "e479ff", "o": "8f4fb0",          # orchid tube, its reflection
    "V": "a83aff", "v": "5e2a8f",          # violet
    "B": "8fa5ff", "b": "4f5c9e",          # blue-violet
    "W": "f1e4ff", "d": "3a2160", "m": "8060a8",
    "R": "2a1648",                          # rain
}

def put(x, y, ch, col):
    if 0 <= x < W and 0 <= y < H:
        grid[y][x] = (ch, col)

def text(x, y, s, col):
    for i, ch in enumerate(s):
        if ch != "\0":
            put(x + i, y, ch, col)

def box(x, y, w, h, col, heavy=False, double=False):
    tl, tr, bl, br, hz, vt = ("╔", "╗", "╚", "╝", "═", "║") if double else \
        ("┏", "┓", "┗", "┛", "━", "┃") if heavy else ("┌", "┐", "└", "┘", "─", "│")
    text(x, y, tl + hz * (w - 2) + tr, col)
    text(x, y + h - 1, bl + hz * (w - 2) + br, col)
    for j in range(1, h - 1):
        put(x, y + j, vt, col)
        put(x + w - 1, y + j, vt, col)

# string lights overhead, sagging between their posts
lights = "·  •  ·   •  ·  •   ·  •  ·   •  ·  •   ·  • "
for i, ch in enumerate(lights[:W]):
    if ch != " ":
        put(i, 0 if (i // 7) % 2 == 0 else 1, ch, "Y" if ch == "•" else "V")

# blade signs: the left in orchid, a dim gold one behind it, the right in
# blue-violet with an orchid one beside it — glyphs drawn in tube strokes
box(0, 1, 5, 11, "O")
for j, row in enumerate(["╶─╴", " │ ", "╶┼╴", " ╵ ", "   ", "╺━╸", " ┃ ", " ╹ ", "╶┬╴"]):
    text(1, 2 + j, row, "O")
box(6, 2, 3, 8, "y")
for j, row in enumerate(["╷", "┤", "╵", " ", "╶", "┼", ]):
    text(7, 3 + j, row, "y")

box(41, 1, 5, 12, "B")
for j, row in enumerate([" ╻ ", "━╋━", " ┃ ", " ┗━", "   ", "╺┓ ", " ┗╸", "   ", "┏━┓", "┗━┛"]):
    text(42, 2 + j, row, "B")
box(37, 3, 3, 9, "O")
for j, row in enumerate(["═", "╷", "│", " ", "╪", "╵", "─"]):
    text(38, 4 + j, row, "O")

# the screen, a double neon tube, the equaliser pyramid playing on it:
# rose at the tip, violet, blue-violet through the middle, orchid at the foot
sx, sy, sw, sh = 10, 2, 26, 13
box(sx - 1, sy - 1, sw + 2, sh + 2, "v")
box(sx, sy, sw, sh, "O", double=True)
bars = ["ffc2e0", "f2a8ff", "d38bff", "b77dff", "9d86ff", "8fa5ff", "a48dff", "c27fff", "e07cff", "f28fe8", "f7a6ff"]
mid = sx + sw // 2
for k, colour in enumerate(bars):
    width = 2 + 2 * k
    y = sy + 1 + k
    for i in range(width):
        put(mid - width // 2 + i, y, "▬", colour)

# the kerb and the crossing
text(0, sy + sh + 1, "▔" * W, "d")
for i in range(9, 37, 4):
    text(i, sy + sh + 1, "▂▂", "m")

# the wet street gives the screen back, rippled and dimmer
ry = sy + sh + 2
refl = ["c27fff", "a48dff", "8fa5ff", "b77dff", "f2a8ff"]
for k in range(5):
    width = 20 - 4 * k
    y = ry + k
    shift = (1, -1, 2, 0, -1)[k]
    for i in range(width):
        ch = "≈" if (i + k) % 5 == 0 else "~" if (i + 2 * k) % 7 == 0 else "▬"
        put(mid - width // 2 + i + shift, y, ch, refl[k] if ch == "▬" else "5e2a8f")
text(sx - 1, ry - 1 + 0, "", "o")
put(sx - 1, ry, "╰", "o"); put(sx + sw, ry, "╯", "o")
text(sx, ry, "~" * 3, "o"); text(sx + sw - 3, ry, "~" * 3, "o")
# the signs' reflections, broken by the ripples
for j, (x, col) in enumerate([(2, "o"), (43, "b"), (38, "o"), (7, "y")]):
    for k in range(3):
        if (j + k) % 2 == 0:
            put(x, ry + 1 + k, "╎", col)

# rain over everything that isn't lit
import random
random.seed(7)
for _ in range(34):
    x, y = random.randrange(W), random.randrange(1, H)
    if grid[y][x][0] == " ":
        put(x, y, "╱" if random.random() < 0.15 else "⁄" if random.random() < 0.1 else "'", "R")

def colour(c):
    h = C.get(c, c)
    return f"\x1b[38;2;{int(h[0:2],16)};{int(h[2:4],16)};{int(h[4:6],16)}m"

out = []
for row in grid:
    line, last = "", None
    for ch, col in row:
        if ch == " ":
            line += ch
            continue
        if col != last:
            line += colour(col)
            last = col
        line += ch
    out.append(line.rstrip() + "\x1b[0m")
sys.stdout.write("\n".join(out) + "\n")
