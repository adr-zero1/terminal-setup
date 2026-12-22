import io
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from fontTools.fontBuilder import FontBuilder
from fontTools.ttLib import newTable
from fontTools.ttLib.tables._g_l_y_f import Glyph
from fontTools.ttLib.tables.sbixGlyph import Glyph as BitmapGlyph
from fontTools.ttLib.tables.sbixStrike import Strike

SIZES = (("l", 34, 17), ("m", 26, 13), ("x", 24, 12), ("s", 18, 9))
KITTY_HEIGHTS = (200, 260, 320, 400, 480, 560, 640)
CELL_W, CELL_H = 10, 25
UNITS, ASCENT, DESCENT, ADVANCE = 2048, 2301, -883, 1233
FIRST = 0x100000
LIFT = -5
FAMILY = "Violet Tiles"


def channels(image):
    pixels = np.asarray(image, float)
    pixels[..., :3] *= pixels[..., 3:] / 255
    return [Image.fromarray(pixels[..., k].astype("float32"), "F") for k in range(4)]


def fit(image, planes, width, height):
    scale = min(width / image.width, height / image.height)
    w, h = round(image.width * scale), round(image.height * scale)
    resized = [np.asarray(p.resize((w, h), Image.LANCZOS)) for p in planes]
    alpha = np.clip(resized[3], 0, 255)
    rgb = np.stack(resized[:3], -1) / np.maximum(alpha, 1)[..., None] * 255
    canvas = np.zeros((height, width, 4))
    x, y = (width - w) // 2, height - h
    canvas[y:y + h, x:x + w] = np.dstack([np.clip(rgb, 0, 255), alpha])
    return Image.fromarray(canvas.round().astype("uint8"), "RGBA")


def png(image):
    data = io.BytesIO()
    image.save(data, "PNG", optimize=True)
    return data.getvalue()


def tiles(image, out):
    planes = channels(image)
    found = {}
    code = FIRST
    for name, cols, rows in SIZES:
        big = fit(image, planes, cols * CELL_W * 2, rows * CELL_H * 2)
        small = fit(image, planes, cols * CELL_W, rows * CELL_H)
        lines = []
        for r in range(rows):
            line = ""
            for c in range(cols):
                tile = big.crop((c * CELL_W * 2, r * CELL_H * 2, (c + 1) * CELL_W * 2, (r + 1) * CELL_H * 2))
                if np.asarray(tile)[..., 3].max() < 4:
                    line += " "
                    continue
                found[code] = (small.crop((c * CELL_W, r * CELL_H, (c + 1) * CELL_W, (r + 1) * CELL_H)), tile)
                line += chr(code)
                code += 1
            lines.append(line)
        (out / f"{name}.txt").write_text("\n".join(lines) + "\n")
    return found


def font(found, path):
    names = {code: "tile%04d" % k for k, code in enumerate(found)}
    order = [".notdef", "space"] + list(names.values())
    builder = FontBuilder(UNITS, isTTF=True)
    builder.setupGlyphOrder(order)
    builder.setupCharacterMap({32: "space", **names})
    builder.setupGlyf({n: Glyph() for n in order})
    builder.setupHorizontalMetrics({n: (ADVANCE, 0) for n in order})
    builder.setupHorizontalHeader(ascent=ASCENT, descent=DESCENT, lineGap=0)
    ps = FAMILY.replace(" ", "")
    builder.setupNameTable({"familyName": FAMILY, "styleName": "Regular", "uniqueFontIdentifier": ps + "-Regular",
                            "fullName": FAMILY, "psName": ps + "-Regular", "version": "Version 1.0"})
    builder.setupOS2(sTypoAscender=ASCENT, sTypoDescender=DESCENT, sTypoLineGap=0,
                     usWinAscent=ASCENT, usWinDescent=-DESCENT, achVendID="    ")
    builder.setupPost(isFixedPitch=1, keepGlyphNames=False)
    table = newTable("sbix")
    table.version, table.flags, table.strikes = 1, 1, {}
    for ppem, k in ((16, 0), (32, 1)):
        strike = Strike(ppem=ppem, resolution=72)
        for code, name in names.items():
            strike.glyphs[name] = BitmapGlyph(glyphName=name, graphicType="png ", imageData=png(found[code][k]),
                                              originOffsetX=0, originOffsetY=LIFT * ppem // 16)
        table.strikes[ppem] = strike
    builder.font["sbix"] = table
    builder.font.save(path)


def kitty(image, out):
    planes = channels(image)
    for old in out.glob("*.png"):
        old.unlink()
    for height in [h for h in KITTY_HEIGHTS if h < image.height] + [image.height]:
        width = round(image.width * height / image.height)
        fit(image, planes, width, height).save(out / f"{height}.png", optimize=True)


def main():
    if len(sys.argv) != 2:
        sys.exit("usage: python3 tools/make-picture.py picture.png")
    root = Path(__file__).resolve().parent.parent
    image = Image.open(sys.argv[1]).convert("RGBA")
    (root / "welcome/violet-tiles").mkdir(parents=True, exist_ok=True)
    found = tiles(image, root / "welcome/violet-tiles")
    font(found, root / "fonts/VioletTiles.ttf")
    kitty(image, root / "welcome/violet")
    print(f"{len(found)} tiles made. Run ./install.sh to use the new picture.")


main()
