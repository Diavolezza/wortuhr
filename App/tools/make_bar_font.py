#!/usr/bin/env python3
"""Fonts "WortuhrBar30" … "WortuhrBar90" for the live minute bar in the widgets.

The widget shows a timer text that counts up from the last five-minute step: "0:00" … "4:59".
In these fonts every character is an empty glyph without width, except a digit that is directly
followed by the colon – the minute digit. It becomes the bar: digit n draws n quarters
(4 and more: full). Only the filled part is drawn; the rail is drawn by the widget behind it.

The bar glyph is 1000 units high (1000 units per em) and NN × 10 units wide: the widget sets the
font size to the cap height of the letter font and picks the font whose width ratio matches
0.65 × width of "E" / cap height (rounded down, so the glyph is never wider than the rail).
No scaling: live text that was stretched with scaleEffect did not show in the widget.
Digits of other digit systems (Arabic-Indic, Persian, Devanagari) are mapped to the same glyphs.

Usage: python3 App/tools/make_bar_font.py   → App/WortuhrWidget/BarFonts/WortuhrBarNN.ttf
"""
import pathlib
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.feaLib.builder import addOpenTypeFeaturesFromString

OUT = pathlib.Path(__file__).resolve().parents[1] / "WortuhrWidget" / "BarFonts"
UPM, CAP = 1000, 1000
RATIOS = range(30, 91)          # bar width in % of the cap height
DIGITS = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
BARS = [f"bar{n}" for n in range(5)]
DIGIT_BASES = (0x30, 0x660, 0x6F0, 0x966)   # ASCII, Arabic-Indic, Persian, Devanagari


def empty():
    return TTGlyphPen(None).glyph()


def bar(quarters, width):
    pen = TTGlyphPen(None)
    if quarters:
        h = CAP * quarters // 4
        pen.moveTo((0, 0)); pen.lineTo((0, h)); pen.lineTo((width, h)); pen.lineTo((width, 0)); pen.closePath()
    return pen.glyph()


def build(ratio):
    width = ratio * 10
    name = f"WortuhrBar{ratio}"
    order = [".notdef", "space", "colon", *DIGITS, *BARS]
    glyphs = {g: empty() for g in order}
    glyphs.update({f"bar{n}": bar(n, width) for n in range(5)})
    metrics = {g: (0, 0) for g in order}
    metrics.update({b: (width, 0) for b in BARS})
    cmap = {0x20: "space", 0x3A: "colon", 0x2236: "colon", 0x2009: "space", 0x202F: "space", 0x00A0: "space"}
    for base in DIGIT_BASES:
        cmap.update({base + i: d for i, d in enumerate(DIGITS)})
    fb = FontBuilder(UPM, isTTF=True)
    fb.setupGlyphOrder(order)
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics(metrics)
    fb.setupHorizontalHeader(ascent=CAP, descent=0)
    fb.setupNameTable({"familyName": name, "styleName": "Regular", "psName": name, "fullName": name})
    fb.setupOS2(sTypoAscender=CAP, sTypoDescender=0, sTypoLineGap=0, usWinAscent=CAP, usWinDescent=0,
                sCapHeight=CAP)
    fb.setupPost()
    fea = f"""
languagesystem DFLT dflt;
languagesystem latn dflt;
languagesystem arab dflt;
languagesystem deva dflt;
@DIG = [{' '.join(DIGITS)}];
@BAR = [bar0 bar1 bar2 bar3 bar4 bar4 bar4 bar4 bar4 bar4];
lookup MINUTE {{ sub @DIG by @BAR; }} MINUTE;
feature calt {{ sub @DIG' lookup MINUTE colon; }} calt;
feature rlig {{ sub @DIG' lookup MINUTE colon; }} rlig;
feature liga {{ sub @DIG' lookup MINUTE colon; }} liga;
"""
    addOpenTypeFeaturesFromString(fb.font, fea)
    fb.save(OUT / f"{name}.ttf")


OUT.mkdir(parents=True, exist_ok=True)
for r in RATIOS:
    build(r)
print(f"✓ {len(RATIOS)} fonts in {OUT}")
