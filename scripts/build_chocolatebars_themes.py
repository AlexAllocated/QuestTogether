"""Build QT's window skins from the ChocolateBars palette and original wrapper art."""
import argparse
import json
from pathlib import Path
import subprocess
from string import Template
import sys
import xml.etree.ElementTree as ET

from PIL import Image, ImageDraw
from build_commercial_art import blp

ROOT = Path(__file__).resolve().parents[1]
SIZE = 256


def catalog(source):
    # Accept both the published source and the reorganized theme directory.
    palettes = source / "UI/Themes/Palettes.lua"
    if not palettes.is_file():
        palettes = source / "Palettes.lua"
    script = """
local ns = {}
assert(loadfile(arg[1]))("chocolatebars", ns)
for _, p in ipairs(ns.ui.themeOrder) do
    local function hex(rgb)
        return string.format("%02x%02x%02x", math.floor(rgb[1]*255+.5), math.floor(rgb[2]*255+.5), math.floor(rgb[3]*255+.5))
    end
    print(p.id, p.name, p.artwork, hex(p.chocolateColor), hex(p.wrapperColor), hex(p.accent), hex(p.deep), hex(p.foilColor or p.accent))
end
"""
    rows = subprocess.check_output(["lua5.1", "-", str(palettes)], input=script, text=True)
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


# Keep one 2048-square texture. Reserve the top half for the nine-slices,
# then three rows of 128x32 footer marks and five of 204x102 scenes, both
# supersampled with every edge on a four-texel DXT block boundary.
MARK = (192, 48)
SCENE = (336, 168)
MARK_TOP = 1024
SCENE_TOP = MARK_TOP + 3 * MARK[1]


def grid(name, size, top, bottom, count):
    width, height = size
    columns = 2048 // width
    capacity = columns * ((bottom - top) // height)
    if not 0 < count <= capacity:
        raise ValueError(f"ChocolateBars {name} grid holds {capacity} flavors, got {count}")
    return f"\t{name} = {{top = {top}, columns = {columns}, width = {width}, height = {height}}},"


def origin(index, size, top):
    width, height = size
    row, column = divmod(index, 2048 // width)
    return column * width, top + row * height


FRAME = Template((ROOT / "scripts/art/ChocolateWindow.svg").read_text())
NS = "{http://www.w3.org/2000/svg}"
SECOND_VARIANT = {"CookiesCream", "MintChocolate", "ChocolateOrange", "PeppermintBark"}


def inks(row):
    art = row[2]
    cocoa, wrapper, accent, deep, metal = map(rgb, row[3:])
    dark = lightness(cocoa) < .32
    cream, brass = (255, 245, 221), (174, 114, 52)
    # Different fillings share wrapper swatches. Tint the band toward the
    # original cover on those editions so the pairs still read differently.
    dye = {"PeanutButter": (108, 54, 83), "RedVelvet": (158, 48, 70),
           "Ube": (128, 97, 168), "Neapolitan": (201, 113, 128)}.get(art, wrapper)
    if dark:
        surface = mix(mix(deep, cocoa, .26), dye, .06)
        silk = legible(mix(dye, deep, .40), True, .051)
        foil = metal if art == "IceCream" else mix(accent, (228, 182, 105), .43)
        satin = legible(mix(silk, accent, .12), True, .064)
        fold, mark = mix(silk, deep, .55), foil
    else:
        surface = mix(cocoa, cream, .60)
        silk = legible(mix(dye, cream, .52), False, .46)
        satin = mix(silk, cream, .30)
        foil = mix(brass, accent, .26)
        fold, mark = mix(silk, dye, .23), mix(dye, deep, .38)
    if art == "PeanutCups":
        # Keep the orange band and peanut stock. Use silver on the edges
        # and its darker steel ink for the small impressions on light paper.
        foil, mark = metal, mix(metal, (22, 35, 55), .69)
    heading = accent if dark or art == "PeanutCups" else dye
    return dark, heading, dict(
        silk=silk, satin=satin, fold=fold, glint=mix(satin, cream, .20),
        foil=foil, tip=mix(foil, cream, .62), bronze=mix(foil, deep, .47),
        rim=mix(deep, (7, 4, 12), .28), mark=mark,
        surface=surface, shade=mix(surface, deep, .065),
        depth=mix(surface, deep, .18 if not dark else .66),
    )


def hex_color(color):
    return "#" + bytes(color).hex()


def window_skin(palette, raster):
    svg = FRAME.substitute({k: hex_color(v) for k, v in palette.items()})
    # Preserve 1.5x the detail at all four corners. Drop only the uniform
    # middle 128px of each axis before packing the nine-slice at 256 square.
    frame = raster(ET.fromstring(svg)).resize((384, 384), Image.Resampling.LANCZOS)
    skin = Image.new("RGBA", (SIZE, SIZE))
    for x in (0, 128):
        for y in (0, 128):
            skin.paste(frame.crop((2*x, 2*y, 2*x+128, 2*y+128)), (x, y))
    return skin


def compact_mark(art, source, palette, raster):
    # A single silhouette from the small controller wrappers, printed in
    # two inks. Side rules and diamonds are part of this fixed-aspect mark.
    variant = "b" if art in SECOND_VARIANT else "a"
    symbol = source.find(f"{NS}g[@id='{art}']/{NS}g[@data-side='{variant}']")
    if symbol is None:
        raise ValueError(f"Missing compact artwork for {art}")
    mark = hex_color(palette["mark"])
    spot = hex_color(mix(palette["surface"], palette["mark"], .37))
    root = ET.fromstring(f"""<svg xmlns="http://www.w3.org/2000/svg" width="256" height="64"
        viewBox="0 0 256 64" fill="{mark}">
        <path d="M4 32L68 30.5V33.5Z M252 32L188 30.5V33.5Z"/>
        <path d="M71 32l5-5 5 5-5 5z M175 32l5-5 5 5-5 5z"/>
        <circle cx="86" cy="32" r="1.6"/><circle cx="170" cy="32" r="1.6"/>
        <g transform="translate(90.8 4.1) scale(.62)" fill="none" stroke="{mark}"
           stroke-width="4.2" stroke-linejoin="round" stroke-linecap="round"/>
    </svg>""")
    for shape in symbol.iter():
        if shape.get("class") == "spot":
            shape.set("fill", spot)
    root[-1].append(symbol)
    return raster(root).resize(MARK, Image.Resampling.LANCZOS)


# Milk Chocolate, Dark Chocolate and Pistachio already have a burst, moon
# and sun behind the subject. Espresso fills its own rectangular bezel.
SELF_FRAMED = {"Chocolate", "DarkChocolate", "Pistachio", "Espresso"}


def illustration(art, original, separation, palette):
    # Speech bubbles and even incidental lettering on props are illegible
    # at UI scale. Keep the wrapper's original compact illustration layers.
    for parent in original.iter():
        for node in list(parent):
            if node.tag == NS + "text":
                parent.remove(node)
                # Replace tiny maker's marks with embossed diamonds instead
                # of leaving an empty sign on the vault and the dairy.
                if (art, node.text) in (("Honeycomb", "ROYAL RESERVE"),
                                        ("PeanutCups", "THUNDER BLUFF CREAMERY")):
                    x, y = float(node.get("x")), float(node.get("y")) - 5
                    ET.SubElement(parent, NS+"path", transform=f"translate({x} {y})",
                                  d="M-40 0l24-1v2z M40 0l-24 1v-2z M-8 0L0-6 8 0 0 6z",
                                  fill=node.get("fill"))
            # The mesas run off the bottom of both peanut wrappers. Clip the
            # landscape with the sky, leaving the rocket and saucer free.
            if node.get("data-bridge-to-field") or node.get("mask") == "url(#mesa-ink)" or (
                art == "PeanutButter" and node.get("data-ink") == "scene" and node.tag != NS+"g"
            ):
                node.set("data-ink", "field")
    subject = separation(original, {"scene"}, compact=True)
    if not subject.getbbox():
        raise ValueError(f"Empty scene for {art}")
    left, top, right, bottom = subject.getbbox()
    width, height = right - left, bottom - top
    scale = min(382 / width, 186 / height)
    cx, cy = (left + right) // 2, (top + bottom) // 2
    rx, ry = round(204 / scale), round(102 / scale)
    crop = (cx-rx, cy-ry, cx+rx, cy+ry)
    # Use the same transform for both layers. Only the scenery is clipped
    # to the oval, so foreground details can break the edge of the gilt rim.
    panel = Image.new("RGBA", (816, 408))
    ink = palette["mark"]
    span = max(200, min(352, round(width * scale)))
    if art not in SELF_FRAMED:
        field = separation(original, {"field"}, compact=True)
        # The short caramel tug-of-war uses a landscape plate.
        rh = 136 if art == "Caramel" else 163
        edge = (408-span, 204-rh, 408+span, 204+rh)
        ImageDraw.Draw(panel).ellipse(edge, fill=palette["fold"])
        mask = panel.getchannel("A")
        panel.alpha_composite(field.crop(crop).resize(panel.size, Image.Resampling.LANCZOS))
        panel.putalpha(mask)
        pen = ImageDraw.Draw(panel)
        pen.ellipse(edge, outline=ink, width=4)
        pen.ellipse((418-span, 214-rh, 398+span, 194+rh), outline=ink, width=2)
    if span <= 272:
        pen = ImageDraw.Draw(panel)
        for side in (-1, 1):
            x = 408 + side * (span + 25)
            pen.polygon([(x-9, 204), (x, 195), (x+9, 204), (x, 213)], fill=ink)
            pen.polygon([(x+side*20, 201), (x+side*20, 207), (408+side*380, 204)], fill=ink)
    panel.alpha_composite(subject.crop(crop).resize(panel.size, Image.Resampling.LANCZOS))
    return panel.resize(SCENE, Image.Resampling.LANCZOS)


def place(atlas, art, origin, surface):
    # DXT5 shares two color endpoints per 4x4 block, even across transparent
    # texels. Give the underprint the color of the window to avoid black halos.
    underprint = Image.new("RGB", art.size, surface)
    alpha = art.getchannel("A")
    underprint.paste(art, mask=alpha.point(lambda a: min(255, a * 4)))
    underprint.putalpha(alpha)
    atlas.paste(underprint, origin)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("chocolatebars", type=Path)
    source = parser.parse_args().chocolatebars.resolve()
    sys.path.insert(0, str(source / "scripts"))
    from cover_prints import SOURCE, raster, separation

    rows = catalog(source)
    grids = [
        grid("mark", MARK, MARK_TOP, SCENE_TOP, len(rows)),
        grid("scene", SCENE, SCENE_TOP, 2048, len(rows)),
    ]
    symbols = ET.parse(SOURCE.parent / "wrapper_vignettes.svg")
    atlas = Image.new("RGBA", (2048, 2048))
    entries = []
    for i, row in enumerate(rows):
        art = row[2]
        dark, ink, palette = inks(row)
        skin = window_skin(palette, raster)
        scene = illustration(art, ET.parse(SOURCE / (art + ".svg")).getroot(), separation, palette)
        mark = compact_mark(art, symbols, palette, raster)
        atlas.paste(skin, ((i % 8) * SIZE, (i // 8) * SIZE))
        place(atlas, mark, origin(i, MARK, MARK_TOP), palette["surface"])
        place(atlas, scene, origin(i, SCENE, SCENE_TOP), palette["surface"])
        tint = ", ".join(f"{c/255:.5f}" for c in ink)
        entries.append(f'\t{row[0]} = {{name = {json.dumps(row[1])}, cell = {i}, dark = {str(dark).lower()}, heading = {{{tint}}}}},')
    blp(ROOT / "Media/ChocolateBarsWindows.blp", atlas, False)
    (ROOT / "UI/Themes/ChocolateBarsThemes.lua").write_text("\n".join([
        "-- Generated from ChocolateBars by scripts/build_chocolatebars_themes.py.",
        "local _, namespace = ...",
        "namespace.chocolateBarsPrints = {", *grids, "}",
        "namespace.chocolateBarsThemes = {", *entries, "}", "",
    ]))


if __name__ == "__main__":
    main()
