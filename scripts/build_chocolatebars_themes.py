"""Build QT's window skins from the ChocolateBars palette and original wrapper art."""
import argparse
import json
from pathlib import Path
import subprocess
import sys

from PIL import Image, ImageDraw
from build_commercial_art import blp

ROOT = Path(__file__).resolve().parents[1]
SIZE = 256


def catalog(source):
    # Ask ChocolateBars for its own palette order and converted swatches.
    script = """
local ns = {}
assert(loadfile(arg[1] .. "/UI/Themes/Palettes.lua"))("chocolatebars", ns)
for _, p in ipairs(ns.ui.themeOrder) do
    local function hex(rgb)
        return string.format("%02x%02x%02x", math.floor(rgb[1]*255+.5), math.floor(rgb[2]*255+.5), math.floor(rgb[3]*255+.5))
    end
    print(p.id, p.name, p.artwork, hex(p.chocolateColor), hex(p.wrapperColor), hex(p.accent), hex(p.deep))
end
"""
    rows = subprocess.check_output(["lua5.1", "-", str(source)], input=script, text=True)
    return [row.split("\t") for row in rows.splitlines()]


def rgb(hex_value):
    return tuple(bytes.fromhex(hex_value))


def mix(a, b, weight):
    return tuple(round(x * (1 - weight) + y * weight) for x, y in zip(a, b))


def lightness(color):
    def linear(v):
        s = v / 255
        return s / 12.92 if s <= .04045 else ((s + .055) / 1.055) ** 2.4
    return sum(linear(c) * w for c, w in zip(color, (.2126, .7152, .0722)))


def legible(color, dark, limit):
    """Keep the printed stock within the contrast budget of QT's live text."""
    target = (12, 8, 14) if dark else (255, 251, 238)
    while (lightness(color) > limit if dark else lightness(color) < limit):
        color = mix(color, target, .06)
    return color


def stock(media, art, wrapper, die):
    with Image.open(media / (art + "WrapperHeaderEnds.tga")) as image:
        # Solid printed paper above the tear, sampled at its authored aspect.
        source = image.convert("RGB").crop((18, 6, 330, 62))
        source = source.resize((256, 72), Image.Resampling.LANCZOS)
    printed = Image.new("RGBA", source.size, wrapper)
    printed = Image.blend(printed, source.convert("RGBA"), .80)
    die = die.resize(printed.size, Image.Resampling.LANCZOS)
    die.putalpha(die.getchannel("A").point(lambda a: round(a*.24)))
    printed.alpha_composite(die)
    return printed


def foil_edge(draw, points, direction):
    # Broken foil catches light in short facets along the torn paper.
    for i, (first, last) in enumerate(zip(points, points[1:])):
        a, b = first, last
        draw.line(((a[0], a[1]+direction*3), (b[0], b[1]+direction*3)),
                  fill=(49, 36, 39), width=3)
        draw.line(((a[0], a[1]+direction), (b[0], b[1]+direction)),
                  fill=((158, 161, 157), (244, 240, 223), (196, 205, 206))[i%3], width=3)
        draw.line((a,b), fill=(255, 236, 201), width=1)


def window_skin(media, row, die):
    _, _, art, cocoa, wrapper, accent, deep = row
    cocoa, wrapper, accent, deep = map(rgb, (cocoa, wrapper, accent, deep))
    dark = lightness(cocoa) < .32
    surface = mix(cocoa, deep, .43) if dark else mix(cocoa, (255, 247, 228), .34)
    surface = legible(surface, dark, .06 if dark else .42)
    canvas = Image.new("RGBA", (SIZE, SIZE))
    d = ImageDraw.Draw(canvas)
    d.rounded_rectangle((1, 5, 254, 254), radius=10, fill=(16, 9, 13, 150))
    d.rounded_rectangle((2, 3, 252, 249), radius=9, fill=mix(cocoa, deep, .60))
    d.rounded_rectangle((4, 4, 250, 246), radius=8, fill=mix(cocoa, accent, .40))
    d.rounded_rectangle((6, 8, 248, 243), radius=6, fill=cocoa)
    d.rounded_rectangle((11, 12, 243, 239), radius=4, fill=mix(deep, cocoa, .25))
    # Solid chocolate in the flexible center avoids compression bands on wide logs.
    d.rectangle((13, 14, 241, 238), fill=surface)
    paper = stock(media, art, wrapper, die)
    with Image.open(media / (art + "Keycap.tga")) as original:
        cap = original.convert("RGBA").resize((31,31), Image.Resampling.LANCZOS)
    # A torn upper shoulder exposes the individual shapes without stretching a
    # repeated mold across the nine-slice's flexible center.
    for x in (182, 214):
        for y in (7, 38):
            canvas.alpha_composite(cap, (x,y))
    d = ImageDraw.Draw(canvas)
    # A cross section of the candy runs down the outside of the opened pack.
    filling = mix(cocoa, accent, .52)
    d.rectangle((4, 63, 10, 206), fill=mix(deep, cocoa, .42))
    d.line((5,63,5,206), fill=filling, width=2)
    d.line((8,63,8,206), fill=mix(cocoa, deep, .82), width=2)
    if art == "Neapolitan":
        for y, color in ((63, "#dfa4ad"), (108, "#f2dfc2"), (161, "#96644d")):
            d.rectangle((4,y,10,min(y+54,206)), fill=color)

    # Keep the portion under the title usable even with a long translation.
    # Richer stock and the original die flourish show at the seam and the ends.
    safe = Image.new("RGBA", paper.size)
    pixels = paper.load()
    safe.putdata([(*legible(pixels[x, y][:3], dark, .067 if dark else .42), 255)
                  for y in range(paper.height) for x in range(paper.width)])
    for y in range(paper.height):
        amount = .78 * max(0, (y-49)/22)
        if amount:
            safe.paste(Image.blend(safe.crop((0,y,256,y+1)), paper.crop((0,y,256,y+1)), amount), (0,y))
    tear = [(3,60),(12,58),(22,62),(35,59),(46,62),(60,57),(72,59),(80,58),
            (112,57),(145,58),(176,58),(184,54),(190,56),(199,47),(204,49),
            (211,41),(217,42),(224,30),(230,31),(238,17),(242,18),(249,5)]
    header_mask = Image.new("L", paper.size)
    ImageDraw.Draw(header_mask).polygon([(3,3),(249,3),*reversed(tear)], fill=255)
    safe.putalpha(header_mask)
    canvas.alpha_composite(safe)
    foil_edge(d, tear, 1)
    d.line((5,5,246,5), fill=mix(wrapper, (255,242,213), .48), width=2)
    for x in range(6,18,3):
        d.line((x,10,x,54), fill=mix(safe.getpixel((19,25))[:3],accent,.26), width=1)

    # The stamp fits on the intact left flap. The paper tears away into a
    # narrow foil hem across the flexible middle, then folds up at the right.
    hem = [(3, 186), (13, 188), (23, 185), (36, 189), (48, 186), (58, 190),
           (63, 194), (66, 201), (70, 200), (74, 209), (76, 208), (79, 217),
           (85, 222), (92, 224), (106, 223), (124, 226), (148, 225),
           (165, 224), (178, 225), (188, 222), (203, 224), (213, 218),
           (218, 219), (228, 214), (238, 215), (246, 209), (251, 210)]
    flap = paper.resize((256,65),Image.Resampling.LANCZOS)
    mask = Image.new("L",(256,65))
    ImageDraw.Draw(mask).polygon([(x,y-184) for x,y in hem]+[(251,63),(3,63)],fill=255)
    flap.putalpha(mask)
    canvas.alpha_composite(flap,(0,184))
    foil_edge(d,hem,-1)
    # A turned corner catches the two inks from this flavor's wrapper.
    d.polygon([(231, 241), (248, 219), (248, 241)], fill=mix(wrapper, deep, .24))
    d.line((231, 241, 248, 219), fill=mix(wrapper, accent, .46))

    for y, color in ((242,mix(wrapper, deep,.42)),(244,mix(wrapper,accent,.5)),(247,deep)):
        d.line((7,y,247,y),fill=color)
    with Image.open(media / (art + "WrapperStamp.tga")) as image:
        stamp = image.convert("RGBA")
        stamp = stamp.crop(stamp.getbbox())
        stamp.thumbnail((57,49),Image.Resampling.LANCZOS)
        canvas.alpha_composite(stamp,(12,241-stamp.height))
    return canvas, dark, accent if dark else wrapper, surface


def window_etching(subject, surface, accent, dark):
    # Preserve the original spot colors, including highlights inside the
    # illustration, while bounding their luminance wherever a quest row can land.
    subject = subject.crop(subject.getbbox())
    subject.thumbnail((248,154),Image.Resampling.LANCZOS)
    etching = Image.new("RGBA", subject.size)
    pixels = subject.load()
    colors = []
    for y in range(subject.height):
        for x in range(subject.width):
            red, green, blue, alpha = pixels[x,y]
            ink = mix((red,green,blue), accent, .12)
            # Scale the pigments together. Each window uses its own paper as
            # the underprint, with a wider tonal range than a single watermark.
            ink = (mix((8,7,9), ink, .57) if dark else mix(ink, surface, .28))
            ink = legible(ink, dark, .073 if dark else .39)
            # DXT encodes color even in transparent texels. Supplying the
            # substrate there prevents dark or colored specks around the ink.
            colors.append((*mix(surface, ink, min(1, alpha/64)), alpha))
    etching.putdata(colors)
    sheet = Image.new("RGBA", (256,160), (*surface, 0))
    sheet.paste(etching, ((256-etching.width)//2, (160-etching.height)//2))
    return sheet


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("chocolatebars", type=Path)
    source = parser.parse_args().chocolatebars.resolve()
    # Use the same die plates and named ink separations as the approved covers.
    sys.path.insert(0, str(source / "scripts"))
    from compact_prints import ART, DESIGNS, backing, vector_source
    from cover_prints import SOURCE, separation

    rows = catalog(source)
    if not 0 < len(rows) <= 32:
        raise ValueError("The chocolate window atlas is full")
    atlas = Image.new("RGBA", (2048,2048))
    entries=[]
    for i, row in enumerate(rows):
        art = row[2]
        die = backing(vector_source(ART),art,DESIGNS[art],256,72,"refill")
        skin, dark, ink, surface = window_skin(source / "Media", row, die)
        original = vector_source(SOURCE / (art+".svg"))
        subject = separation(original, {"scene"})
        etching = window_etching(subject, surface, rgb(row[5]), dark)
        x, y = (i%8)*SIZE, (i//8)*SIZE
        atlas.paste(skin,(x,y))
        atlas.paste(etching,(x,y+1024))
        tint = ", ".join(f"{c/255:.5f}" for c in ink)
        entries.append(f'\t{row[0]} = {{name = {json.dumps(row[1])}, cell = {i}, dark = {str(dark).lower()}, heading = {{{tint}}}}},')
    blp(ROOT / "Media/ChocolateBarsWindows.blp", atlas, False)
    (ROOT / "UI/Themes/ChocolateBarsThemes.lua").write_text("-- Generated from ChocolateBars by scripts/build_chocolatebars_themes.py.\nlocal _, namespace = ...\nnamespace.chocolateBarsThemes = {\n"+"\n".join(entries)+"\n}\n")


if __name__ == "__main__":
    main()
