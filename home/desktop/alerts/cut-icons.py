"""Cut named glyphs out of Noctalia's icon font as SVGs: FONT_DIR OUT_DIR NAME..."""

import json
import sys

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont

fonts, out, *wanted = sys.argv[1:]
font = TTFont(f"{fonts}/noctalia-tabler.ttf")
with open(f"{fonts}/tabler.json") as f:
    names = json.load(f)
cmap, glyphs = font.getBestCmap(), font.getGlyphSet()
em, ascent = font["head"].unitsPerEm, font["hhea"].ascent

for name in wanted:
    glyph = glyphs[cmap[int(names[name]["codepoint"][2:], 16)]]
    pen = SVGPathPen(glyphs)
    glyph.draw(pen)
    with open(f"{out}/{name}.svg", "w") as f:
        f.write(
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {em} {em}">'
            f'<path transform="translate({(em - glyph.width) / 2} {ascent}) scale(1 -1)" '
            f'fill="COLOR" d="{pen.getCommands()}"/></svg>'
        )
