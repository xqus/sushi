#!/usr/bin/python3 -I
"""Generate sushi branding assets from one pixel-font definition.

Usage: make-logo.py <outdir> [accent-hex, default 9ece6a]
Writes: logo.svg logo.txt icon.txt icon.png logo.png wordmark.path mask.txt
"""
import colorsys, os, subprocess, sys

OUT = sys.argv[1]
ACCENT = (sys.argv[2] if len(sys.argv) > 2 else "9ece6a").lstrip("#")
os.makedirs(OUT, exist_ok=True)

SCALE, CELL = 3, 10  # font pixel -> 3x3 grid cells, 10 units per cell
FONT = {
    "s": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "u": ["#...#", "#...#", "#...#", "#...#", "#...#", "#..##", ".##.#"],
    "h": ["#....", "#....", "#.##.", "##..#", "#...#", "#...#", "#...#"],
    "i": ["#", ".", "#", "#", "#", "#", "#"],
}
WORD = "sushi"

# 15x15 nigiri (fish over rice) used for the shutdown and about icons.
MASK = (
    "...............",
    "...............",
    "....#######....",
    "..###########..",
    ".#############.",
    "###############",
    "###############",
    ".#############.",
    "...............",
    "..###########..",
    ".#############.",
    ".#############.",
    ".#############.",
    "..###########..",
    "...............",
)


def wordmark_grid():
    cols = []
    rows = 7
    for n, ch in enumerate(WORD):
        glyph = FONT[ch]
        for x in range(len(glyph[0])):
            cols.append([glyph[y][x] == "#" for y in range(rows)])
        if n != len(WORD) - 1:
            cols.append([False] * rows)
    grid = [[cols[x][y] for x in range(len(cols))] for y in range(rows)]
    big = []
    for row in grid:
        wide = [c for c in row for _ in range(SCALE)]
        big.extend([wide] * SCALE)
    return big


def runs(grid):
    """Horizontal runs per row -> (x, y, w) in cells."""
    for y, row in enumerate(grid):
        x = 0
        while x < len(row):
            if row[x]:
                x0 = x
                while x < len(row) and row[x]:
                    x += 1
                yield x0, y, x - x0
            else:
                x += 1


def bands(accent):
    r, g, b = (int(accent[i:i + 2], 16) / 255 for i in (0, 2, 4))
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    mid = max(0.45, min(0.72, l))
    ls = (min(0.92, mid + (1 - mid) * 0.62), min(0.84, mid + (1 - mid) * 0.30), mid,
          max(0.28, mid * 0.66), max(0.18, mid * 0.38))
    ss = (s, s, s, s * 0.65, s * 0.50)
    out = []
    for li, si in zip(ls, ss):
        rr, gg, bb = colorsys.hls_to_rgb(h, li, si)
        out.append("#%02x%02x%02x" % (round(rr * 255), round(gg * 255), round(bb * 255)))
    return out


def write(name, text):
    with open(os.path.join(OUT, name), "w") as f:
        f.write(text)


grid = wordmark_grid()
H, W = len(grid), len(grid[0])
U = CELL
path = "".join(f"M{x * U} {y * U}h{w * U}v{U}h-{w * U}z" for x, y, w in runs(grid))
write("wordmark.path", path)
write("logo.svg", f'<svg fill="none" height="{H * U}" viewBox="0 0 {W * U} {H * U}" width="{W * U}" '
      f'xmlns="http://www.w3.org/2000/svg"><g fill="#000"><path d="{path}"/></g></svg>')

# terminal logo: half blocks, two grid rows per line
lines = []
for y in range(0, H, 2):
    top, bot = grid[y], grid[y + 1] if y + 1 < H else [False] * W
    lines.append("".join("█" if t and b else "▀" if t else "▄" if b else " " for t, b in zip(top, bot)))
write("logo.txt", "\n".join(lines) + "\n")

# banded colour logo for Plymouth (same five-band shading as the splash)
cols = bands(ACCENT)
edges = [0, 6, 8, 12, 16, H]  # 21-row grid, proportional to the original 19-row bands
svg = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W * U}" height="{H * U}" viewBox="0 0 {W * U} {H * U}">']
for i, c in enumerate(cols):
    y0, y1 = edges[i] * U, edges[i + 1] * U
    svg.append(f'<clipPath id="b{i}"><rect x="0" y="{y0}" width="{W * U}" height="{y1 - y0}"/></clipPath>')
    svg.append(f'<path clip-path="url(#b{i})" fill="{c}" d="{path}"/>')
svg.append("</svg>")
write("logo-color.svg", "".join(svg))
subprocess.run(["rsvg-convert", "-o", os.path.join(OUT, "logo.png"), os.path.join(OUT, "logo-color.svg")], check=True)

# icon (about screen + pixmap): the nigiri mask, banded by row
band_for_row = (0, 0, 0, 0, 1, 1, 2, 2, 2, 3, 3, 4, 4, 4, 4)
isvg = ['<svg xmlns="http://www.w3.org/2000/svg" width="300" height="300" viewBox="0 0 15 15" shape-rendering="crispEdges">']
for y, row in enumerate(MASK):
    for x, ch in enumerate(row):
        if ch == "#":
            isvg.append(f'<rect x="{x}" y="{y}" width="1" height="1" fill="{cols[band_for_row[y]]}"/>')
isvg.append("</svg>")
write("icon.svg", "".join(isvg))
subprocess.run(["rsvg-convert", "-o", os.path.join(OUT, "icon.png"), os.path.join(OUT, "icon.svg")], check=True)
write("icon.txt", "\n".join("".join("██" if c == "#" else "  " for c in row) for row in MASK) + "\n")
write("mask.txt", "\n".join(MASK) + "\n")
print(f"wordmark {W}x{H} cells -> {W * U}x{H * U}; bands {cols}")
