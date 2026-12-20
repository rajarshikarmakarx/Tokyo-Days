#!/usr/bin/env python3
"""Generates an original SIL OFL 1.1 pixel font (TokyoDaysPixel.ttf) and 9-slice pixel-art UI textures."""

from pathlib import Path
from typing import Dict, List, Tuple
from PIL import Image, ImageDraw
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

ROOT = Path(__file__).resolve().parents[2]
FONT_DIR = ROOT / "assets" / "fonts"
UI_DIR = ROOT / "assets" / "textures" / "ui"

OFL_TEXT = """Copyright (c) 2026 TOKYO DAYS Contributors

This Font Software is licensed under the SIL Open Font License, Version 1.1.
This license is copied below, and is also available with a FAQ at:
https://openfontlicense.org

-----------------------------------------------------------
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
-----------------------------------------------------------

PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership
with others.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining
a copy of the Font Software, to use, study, copy, merge, embed, modify,
redistribute, and sell modified and unmodified copies of the Font
Software, subject to the following conditions:
1) Neither the Font Software nor any of its individual components,
in Original or Modified Versions, may be sold by itself.
2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy
contains the above copyright notice and this license.
3) No Modified Version of the Font Software may use the Reserved Font
Name(s) unless explicit written permission is granted by the Copyright
Holder.
4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
Software shall not be used to endorse or promote products using the
Font Software, except to acknowledge the contributions.
5) The Font Software, modified or unmodified, in part or in whole,
must be distributed entirely under this license.

TERMINATION
This license becomes null and void if any of the above conditions are
not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT OF
COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT.
"""

# 5x7 crisp bitmap glyphs (each row is 5 chars wide; optional 8th row descends 1px below baseline)
GLYPHS: Dict[str, List[str]] = {
    " ": [".....", ".....", ".....", ".....", ".....", ".....", "....."],
    "!": ["..#..", "..#..", "..#..", "..#..", "..#..", ".....", "..#.."],
    '"': [".#.#.", ".#.#.", ".....", ".....", ".....", ".....", "....."],
    "#": [".#.#.", "#####", ".#.#.", ".#.#.", "#####", ".#.#.", "....."],
    "$": ["..#..", ".####", "#.#..", ".###.", "..#.#", "####.", "..#.."],
    "%": ["##..#", "##.#.", "..#..", "..#..", ".#.##", "#..##", "....."],
    "&": [".##..", "#..#.", "#.#..", ".#...", "#.#.#", "#..#.", ".##.#"],
    "'": ["..#..", "..#..", ".#...", ".....", ".....", ".....", "....."],
    "(": ["...#.", "..#..", ".#...", ".#...", ".#...", "..#..", "...#."],
    ")": [".#...", "..#..", "...#.", "...#.", "...#.", "..#..", ".#..."],
    "*": [".....", "#.#.#", ".###.", "#####", ".###.", "#.#.#", "....."],
    "+": [".....", "..#..", "..#..", "#####", "..#..", "..#..", "....."],
    ",": [".....", ".....", ".....", ".....", ".....", "..#..", ".#..."],
    "-": [".....", ".....", ".....", "#####", ".....", ".....", "....."],
    ".": [".....", ".....", ".....", ".....", ".....", ".##..", ".##.."],
    "/": ["....#", "...#.", "...#.", "..#..", ".#...", ".#...", "#...."],
    "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
    "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "2": [".###.", "#...#", "....#", "..##.", ".#...", "#....", "#####"],
    "3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
    "4": ["#...#", "#...#", "#...#", "#####", "....#", "....#", "....#"],
    "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
    "6": [".###.", "#....", "####.", "#...#", "#...#", "#...#", ".###."],
    "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
    "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
    "9": [".###.", "#...#", "#...#", ".####", "....#", "...#.", ".##.."],
    ":": [".....", "..#..", ".....", ".....", ".....", "..#..", "....."],
    ";": [".....", "..#..", ".....", ".....", ".....", "..#..", ".#..."],
    "<": ["...#.", "..#..", ".#...", "#....", ".#...", "..#..", "...#."],
    "=": [".....", ".....", "#####", ".....", "#####", ".....", "....."],
    ">": [".#...", "..#..", "...#.", "....#", "...#.", "..#..", ".#..."],
    "?": [".###.", "#...#", "....#", "..##.", "..#..", ".....", "..#.."],
    "@": [".###.", "#...#", "#.###", "#.#.#", "#.###", "#....", ".###."],
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
    "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
    "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
    "G": [".###.", "#...#", "#....", "#..##", "#...#", "#...#", ".###."],
    "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "J": ["..###", "...#.", "...#.", "...#.", "#..#.", "#..#.", ".##.."],
    "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    "M": ["#...#", "##.##", "#.#.#", "#...#", "#...#", "#...#", "#...#"],
    "N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
    "Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "V": ["#...#", "#...#", "#...#", "#...#", ".#.#.", ".#.#.", "..#.."],
    "W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#"],
    "X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
    "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
    "Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
    "[": [".###.", ".#...", ".#...", ".#...", ".#...", ".#...", ".###."],
    "\\": ["#....", ".#...", ".#...", "..#..", "...#.", "...#.", "....#"],
    "]": [".###.", "...#.", "...#.", "...#.", "...#.", "...#.", ".###."],
    "^": ["..#..", ".#.#.", "#...#", ".....", ".....", ".....", "....."],
    "_": [".....", ".....", ".....", ".....", ".....", ".....", "#####"],
    "`": [".#...", "..#..", ".....", ".....", ".....", ".....", "....."],
    "a": [".....", ".....", ".###.", "....#", ".####", "#...#", ".####"],
    "b": ["#....", "#....", "####.", "#...#", "#...#", "#...#", "####."],
    "c": [".....", ".....", ".###.", "#...#", "#....", "#...#", ".###."],
    "d": ["....#", "....#", ".####", "#...#", "#...#", "#...#", ".####"],
    "e": [".....", ".....", ".###.", "#...#", "#####", "#....", ".###."],
    "f": ["..##.", ".#...", "####.", ".#...", ".#...", ".#...", ".#..."],
    "g": [".....", ".....", ".####", "#...#", ".####", "....#", "####."],
    "h": ["#....", "#....", "####.", "#...#", "#...#", "#...#", "#...#"],
    "i": ["..#..", ".....", ".##..", "..#..", "..#..", "..#..", ".###."],
    "j": ["...#.", ".....", "..##.", "...#.", "...#.", "#..#.", ".##.."],
    "k": ["#....", "#....", "#..#.", "#.#..", "##...", "#.#..", "#..#."],
    "l": [".##..", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "m": [".....", ".....", "##.#.", "#.#.#", "#.#.#", "#...#", "#...#"],
    "n": [".....", ".....", "####.", "#...#", "#...#", "#...#", "#...#"],
    "o": [".....", ".....", ".###.", "#...#", "#...#", "#...#", ".###."],
    "p": [".....", ".....", "####.", "#...#", "####.", "#....", "#...."],
    "q": [".....", ".....", ".####", "#...#", ".####", "....#", "....#"],
    "r": [".....", ".....", "#.##.", "##..#", "#....", "#....", "#...."],
    "s": [".....", ".....", ".####", "#....", ".###.", "....#", "####."],
    "t": [".#...", ".#...", "####.", ".#...", ".#...", ".#...", "..##."],
    "u": [".....", ".....", "#...#", "#...#", "#...#", "#..##", ".##.#"],
    "v": [".....", ".....", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
    "w": [".....", ".....", "#...#", "#...#", "#.#.#", "##.##", "#...#"],
    "x": [".....", ".....", "#...#", ".#.#.", "..#..", ".#.#.", "#...#"],
    "y": [".....", ".....", "#...#", "#...#", ".####", "....#", "####."],
    "z": [".....", ".....", "#####", "...#.", "..#..", ".#...", "#####"],
    "{": ["..##.", ".#...", ".#...", "#....", ".#...", ".#...", "..##."],
    "|": ["..#..", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "}": [".##..", "...#.", "...#.", "....#", "...#.", "...#.", ".##.."],
    "~": [".....", ".#.#.", "#.#.#", ".....", ".....", ".....", "....."],
    "\u00b7": [".....", ".....", ".....", "..#..", ".....", ".....", "....."],
    "\u00a5": ["#...#", ".#.#.", "..#..", "#####", "..#..", "#####", "..#.."],
}


def draw_pixel_glyph(bitmap: List[str], px: int = 128) -> Tuple[dict, int]:
    """Convert a 5x7 bitmap into a crisp rectangular TrueType glyph."""
    pen = TTGlyphPen(None)
    for row_idx, row_str in enumerate(bitmap):
        y1 = (7 - row_idx) * px
        y0 = y1 - px
        col = 0
        while col < len(row_str):
            if row_str[col] == "#":
                start = col
                while col < len(row_str) and row_str[col] == "#":
                    col += 1
                x0 = start * px
                x1 = col * px
                pen.moveTo((x0, y0))
                pen.lineTo((x0, y1))
                pen.lineTo((x1, y1))
                pen.lineTo((x1, y0))
                pen.closePath()
            else:
                col += 1
    return pen.glyph(), px * 6


def build_font() -> None:
    FONT_DIR.mkdir(parents=True, exist_ok=True)
    (FONT_DIR / "OFL.txt").write_text(OFL_TEXT, encoding="utf-8")

    upm = 1024
    px = 128
    glyph_order = [".notdef"]
    cmap: Dict[int, str] = {}
    glyf_map = {}
    metrics = {}

    notdef_pen = TTGlyphPen(None)
    notdef_pen.moveTo((64, 0))
    notdef_pen.lineTo((64, 896))
    notdef_pen.lineTo((576, 896))
    notdef_pen.lineTo((576, 0))
    notdef_pen.closePath()
    glyf_map[".notdef"] = notdef_pen.glyph()
    metrics[".notdef"] = (px * 6, 64)

    for idx, (ch, bmp) in enumerate(GLYPHS.items()):
        gname = f"u{ord(ch):04X}"
        glyph_order.append(gname)
        cmap[ord(ch)] = gname
        glyph, adv = draw_pixel_glyph(bmp, px)
        glyf_map[gname] = glyph
        metrics[gname] = (adv, 0 if ch == " " else 0)

    fb = FontBuilder(upm, isTTF=True)
    fb.setupGlyphOrder(glyph_order)
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyf_map)
    fb.setupHorizontalMetrics(metrics)
    fb.setupHorizontalHeader(ascent=960, descent=-128)
    fb.setupNameTable({
        "familyName": "Tokyo Days Pixel",
        "styleName": "Regular",
        "copyright": "Copyright (c) 2026 TOKYO DAYS Contributors (SIL OFL 1.1)",
        "licenseDescription": "SIL Open Font License 1.1",
    })
    fb.setupOS2(sTypoAscender=896, sTypoDescender=-128, sCapHeight=896, sxHeight=640)
    fb.setupPost()
    fb.save(str(FONT_DIR / "TokyoDaysPixel.ttf"))


def make_nine_slice(
    out_path: Path,
    bg: Tuple[int, int, int, int],
    outer: Tuple[int, int, int, int],
    hi: Tuple[int, int, int, int],
    lo: Tuple[int, int, int, int],
) -> None:
    w, h = 24, 24
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y in range(h):
        for x in range(w):
            # Notch the 4 single-pixel corners for an authentic beveled pixel-RPG panel frame
            if (x in (0, w - 1)) and (y in (0, h - 1)):
                continue
            if x == 0 or y == 0 or x == w - 1 or y == h - 1:
                px[x, y] = outer
            elif x == 1 or y == 1 or x == w - 2 or y == h - 2:
                px[x, y] = outer
            elif x == 2 or y == 2:
                px[x, y] = hi
            elif x == w - 3 or y == h - 3:
                px[x, y] = lo
            elif x == 3 or y == 3:
                px[x, y] = (
                    min(255, bg[0] + 10),
                    min(255, bg[1] + 10),
                    min(255, bg[2] + 14),
                    bg[3],
                )
            else:
                px[x, y] = bg
    img.save(out_path)


def make_clock_icons() -> None:
    # 16x16 pixel sun (day), orange sunset sun (dusk), crescent moon + stars (night)
    day = Image.new("RGBA", (16, 16), (48, 128, 214, 255))
    d = ImageDraw.Draw(day)
    d.rectangle([0, 0, 15, 15], outline=(18, 28, 46, 255))
    d.rectangle([5, 5, 10, 10], fill=(255, 224, 96, 255))
    for rx, ry in [(7, 2), (8, 2), (7, 13), (8, 13), (2, 7), (2, 8), (13, 7), (13, 8)]:
        day.putpixel((rx, ry), (255, 236, 130, 255))
    day.save(UI_DIR / "clock_day.png")

    sunset = Image.new("RGBA", (16, 16), (176, 78, 86, 255))
    ds = ImageDraw.Draw(sunset)
    ds.rectangle([0, 9, 15, 15], fill=(64, 42, 74, 255))
    ds.rectangle([5, 5, 10, 10], fill=(255, 168, 66, 255))
    ds.rectangle([0, 0, 15, 15], outline=(24, 18, 32, 255))
    sunset.save(UI_DIR / "clock_sunset.png")

    night = Image.new("RGBA", (16, 16), (16, 24, 52, 255))
    dn = ImageDraw.Draw(night)
    dn.rectangle([0, 0, 15, 15], outline=(10, 14, 28, 255))
    for sx, sy in [(3, 3), (12, 4), (4, 12), (11, 11)]:
        night.putpixel((sx, sy), (240, 244, 255, 255))
    dn.rectangle([6, 4, 10, 11], fill=(255, 236, 156, 255))
    dn.rectangle([8, 5, 11, 10], fill=(16, 24, 52, 255))
    night.save(UI_DIR / "clock_night.png")

    ret = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
    dr = ImageDraw.Draw(ret)
    dr.rectangle([2, 2, 5, 5], outline=(255, 255, 255, 210), fill=(255, 255, 255, 90))
    ret.save(UI_DIR / "reticle_pixel.png")


def build_textures() -> None:
    UI_DIR.mkdir(parents=True, exist_ok=True)
    make_nine_slice(
        UI_DIR / "panel_dark.png",
        bg=(18, 22, 32, 224),
        outer=(8, 10, 16, 255),
        hi=(84, 104, 138, 255),
        lo=(28, 34, 48, 255),
    )
    make_nine_slice(
        UI_DIR / "panel_warm.png",
        bg=(24, 28, 40, 235),
        outer=(10, 12, 18, 255),
        hi=(232, 184, 92, 255),
        lo=(116, 86, 40, 255),
    )
    make_nine_slice(
        UI_DIR / "btn_normal.png",
        bg=(44, 54, 74, 255),
        outer=(10, 12, 18, 255),
        hi=(96, 116, 152, 255),
        lo=(26, 32, 46, 255),
    )
    make_nine_slice(
        UI_DIR / "btn_hover.png",
        bg=(64, 86, 118, 255),
        outer=(12, 16, 24, 255),
        hi=(152, 204, 255, 255),
        lo=(36, 52, 76, 255),
    )
    make_nine_slice(
        UI_DIR / "btn_pressed.png",
        bg=(28, 36, 50, 255),
        outer=(8, 10, 16, 255),
        hi=(22, 26, 38, 255),
        lo=(82, 104, 140, 255),
    )
    make_clock_icons()


if __name__ == "__main__":
    build_font()
    build_textures()
    print("Generated TokyoDaysPixel.ttf, OFL.txt, and pixel-art UI textures.")
