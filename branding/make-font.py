#!/usr/bin/python3 -I
"""Build the one-glyph 'sushi' icon font (U+E900 = nigiri) from branding mask.txt.
Usage: make-font.py <mask.txt> <out.ttf>"""
import sys
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

mask = open(sys.argv[1]).read().split()
CELL, UPM, ASC, DESC = 56, 1000, 850, -150
fb = FontBuilder(UPM, isTTF=True)
fb.setupGlyphOrder([".notdef", "nigiri"])
fb.setupCharacterMap({0xE900: "nigiri"})
pen = TTGlyphPen(None)
n = len(mask)
for y, row in enumerate(mask):
    x = 0
    while x < len(row):
        if row[x] == "#":
            x0 = x
            while x < len(row) and row[x] == "#":
                x += 1
            top = ASC - 10 - y * CELL
            l, r, t, b = x0 * CELL, x * CELL, top, top - CELL
            pen.moveTo((l, b)); pen.lineTo((l, t)); pen.lineTo((r, t)); pen.lineTo((r, b)); pen.closePath()
        else:
            x += 1
nigiri = pen.glyph()
empty = TTGlyphPen(None).glyph()
fb.setupGlyf({".notdef": empty, "nigiri": nigiri})
w = len(mask[0]) * CELL
fb.setupHorizontalMetrics({".notdef": (500, 0), "nigiri": (w + 40, 0)})
fb.setupHorizontalHeader(ascent=ASC, descent=DESC)
fb.setupNameTable({"familyName": "sushi", "styleName": "Regular"})
fb.setupOS2(sTypoAscender=ASC, sTypoDescender=DESC, usWinAscent=ASC, usWinDescent=-DESC)
fb.setupPost()
fb.save(sys.argv[2])
print("wrote", sys.argv[2])
