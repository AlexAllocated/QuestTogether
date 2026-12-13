"""Compile the commercial's original transparent props and printed sets for WoW."""
from contextlib import ExitStack
from hashlib import sha256
from io import BytesIO
from math import ceil, floor
from struct import pack
from unittest.mock import patch

from PIL import Image

LANCZOS = Image.Resampling.LANCZOS
CUTS = (12, 24, 44, 50, 52.54, 54.86, 56.95, 59.3)
TILE_W, TILE_H = 112, 91
COLUMNS, ROWS = 8, 4


def blp(path, image, opaque):
    buffer = BytesIO()
    codec = "DXT1" if opaque else "DXT5"
    image.save(buffer, format="DDS", pixel_format=codec)
    dds = buffer.getvalue()
    pixels = dds[128:]
    assert dds[84:88] == codec.encode() and len(pixels) == image.width * image.height // (2 if opaque else 1)
    header = pack("<4sI4BII", b"BLP2", 1, 2, 0 if opaque else 8, 0 if opaque else 7, 0, *image.size)
    path.write_bytes(header + pack("<16I", 1172, *([0] * 15)) + pack("<16I", len(pixels), *([0] * 15)) + bytes(1024) + pixels)


def array(items):
    return "{" + ",".join(format(i, ".10g") for i in items) + "}"


class Atlas:
    def __init__(self, prefix, opaque=False):
        self.prefix, self.opaque = prefix, opaque
        self.images, self.names, self.hashes = [], {}, {}

    def add(self, image, name=None, gutter=0):
        key = (image.size, sha256(image.tobytes()).digest(), gutter)
        if key not in self.hashes:
            self.images.append((image, gutter))
            self.hashes[key] = len(self.images)
        idx = self.hashes[key]
        if name:
            self.names[name] = idx
        return idx

    def export(self, dest):
        # Keep DXT blocks away from neighboring sprites. Peel tiles also carry two
        # real pixels from their neighbors so magnification doesn't leave seams.
        width = 2048
        coords = [None] * len(self.images)
        sheets = []
        x = y = row_height = 0
        sheet = Image.new("RGB" if self.opaque else "RGBA", (width, width))
        for index in sorted(range(len(coords)), key=lambda i: -self.images[i][0].height):
            im, g = self.images[index]
            cell_w, cell_h = 4 * ceil((im.width + 8) / 4), 4 * ceil((im.height + 8) / 4)
            if x + cell_w > width:
                x, y, row_height = 0, y + row_height, 0
            if y + cell_h > width:
                sheets.append((sheet, y))
                sheet = Image.new(sheet.mode, sheet.size)
                x = y = row_height = 0
            sheet.paste(im, (x + 4, y + 4))
            coords[index] = (len(sheets) + 1, x + 4 + g, x + 4 + im.width - g,
                             y + 4 + g, y + 4 + im.height - g)
            x += cell_w
            row_height = max(row_height, cell_h)
        sheets.append((sheet, y + row_height))
        heights = []
        for i, (im, used) in enumerate(sheets, 1):
            height = 1 << (used - 1).bit_length()
            heights.append(height)
            blp(dest / f"Commercial{self.prefix}{i}.blp", im.crop((0, 0, width, height)), self.opaque)
        for path in dest.glob(f"Commercial{self.prefix}[0-9]*.blp"):
            suffix = path.stem.removeprefix(f"Commercial{self.prefix}")
            if suffix.isdigit() and int(suffix) > len(sheets):
                path.unlink()
        self.sheet_ids = [uv[0] for uv in coords]
        result = []
        for i, l, r, t, b in coords:
            result.append(array((i, l / width, r / width, t / heights[i-1], b / heights[i-1])))
        return "{" + ",\n".join(result) + "}"


def prop_image(source, width, shadow=True):
    # Same offset-printed shadow as the spot, with symmetric space for rotation.
    height = round(width * source.height / source.width)
    obj = source.resize((width, height), LANCZOS)
    plate = Image.new("RGBA", (width + 24, height + 24))
    shade = Image.new("RGBA", obj.size, (60, 30, 31))
    shade.putalpha(obj.getchannel("A").point(lambda v: round(.23 * v)))
    if shadow:
        plate.alpha_composite(shade, (17, 22))
    plate.alpha_composite(obj, (12, 12))
    return plate


def compile_swipes(film, dest, sets, snap_insert, pad_insert):
    # Only the band containing the slanted tear needs a new sprite per frame.
    # The scene on its left is live, and the solid region on its right reuses
    # the held outgoing shot. All three are ordinary, opaque WoW textures.
    atlas = Atlas("Swipe", opaque=True)
    frames = []
    for cut, boundary in enumerate(CUTS, 1):
        for index in range(ceil(boundary * 60 * film.FPS / 128) - 1,
                           ceil((boundary + .51) * 60 * film.FPS / 128) + 1):
            beat = index * 128 / (60 * film.FPS)
            if not boundary <= beat < boundary + .51:
                continue
            edge = -170 + 1640 * film.smooth((beat - boundary) / .51)
            # Include the foil stroke and filtering gutter. Four stage pixels
            # correspond to three atlas pixels, so crop boundaries stay exact.
            left = min(1280, max(0, 4 * floor((edge - 122) / 4)))
            right = min(1280, max(0, 4 * ceil((edge + 114) / 4)))
            cell = 0
            if left < right:
                image = film.frame(index).resize((960, 540), LANCZOS)
                band = image.crop((left * 3 // 4 - 2, -2, right * 3 // 4 + 2, 542))
                # Extrude the top and bottom so bilinear sampling at the stage
                # edges doesn't pick up black from outside the master frame.
                for y in (0, 1, 542, 543):
                    src = 2 if y < 2 else 541
                    band.paste(band.crop((0, src, band.width, src + 1)), (0, y))
                for x, outside in ((0, left == 0), (band.width - 2, right == 1280)):
                    if outside:
                        src = 2 if x == 0 else x - 1
                        band.paste(band.crop((src, 0, src + 1, band.height)).resize((2, band.height)), (x, 0))
                cell = atlas.add(band, gutter=2)
            playback = index + (snap_insert if boundary > 24 else 0) + (pad_insert if boundary > 44 else 0)
            frames.append(f"\t\t[{playback}]=" + array((sets.names[f"out{cut}"], left, right, cell)))
    sprites = atlas.export(dest)
    for filename in ("CommercialMask.blp", "CommercialEdge.blp"):
        (dest / filename).unlink(missing_ok=True)
    return ["\tswipeSprites = " + sprites + ",", "\tswipeFrames = {\n" + ",\n".join(frames) + "\n\t},"]


def compile_art(film, dest, snap_insert, pad_insert, pad_members):
    sets, props = Atlas("Set", True), Atlas("Props")
    sizes, headings = {}, {}
    def add_prop(name, image):
        props.add(image, name)
        sizes[name] = image.size

    original_sprite, original_text = film.sprite, film.txt
    for name, beat in (("opening", 2), ("keyboard", 7), ("drop", 16.8), ("shift", 19.8), ("twoHeals", 22.8), ("pad", 44),
                       ("buttercups", 51), ("float", 53.2), ("wired", 55.5), ("campfire", 57.6), ("endcard", 60.8)):
        headline = Image.new("RGBA", film.SIZE)
        def print_text(im, x, y, text, kind, *args, **kwargs):
            separate = kind == "display" and name in ("opening", "keyboard", "drop", "shift", "twoHeals")
            original_text(headline if separate else im, x, y, text, kind, *args, **kwargs)
        def stationary(im, key, x, y, w, angle=0, shadow=False):
            if not shadow and key != "tartarus-sealed":
                original_sprite(im, key, x, y, w, angle, shadow)
        with ExitStack() as ctx:
            ctx.enter_context(patch.object(film, "sprite", stationary))
            ctx.enter_context(patch.object(film, "txt", print_text))
            for func in ("raymarks", "cursor", "glints"):
                ctx.enter_context(patch.object(film, func, lambda *args: None))
            bg = film.scene(beat)
        sets.add(bg.resize((1008, 567), LANCZOS), name)
        if headline.getbbox():
            l, t, r, b = headline.getbbox()
            key = name + "Title"
            size = (round((r-l)/film.SCALE), round((b-t)/film.SCALE))
            add_prop(key, headline.crop((l,t,r,b)).resize(size,LANCZOS))
            headings[key] = ((l+r)/2/film.SCALE, (t+b)/2/film.SCALE)
    for i, at in enumerate(CUTS, 1):
        # The approved edit holds the outgoing shot while a torn edge crosses it.
        sets.add(film.scene(at - .025).resize((1008, 567), LANCZOS), "out" + str(i))
    for name, width in (("base-empty",549), ("base-heal",549), ("shift-heal",549), ("rejuvenation",49),
                        ("tartarus",616), ("peanutbutter-pack",807), ("cherry-pack",807), ("espresso-pack",807),
                        ("smores-pack",807), ("emblem",218)):
        add_prop(name, prop_image(film.art(name), width, shadow=name != "tartarus"))
    for key, im in pad_members.items():
        add_prop(key, im)
    cursor = Image.new("RGBA", (film.px(33),film.px(40)))
    film.cursor(cursor, 2, 2, True)
    add_prop("cursor",cursor.resize((33,40),LANCZOS))
    rays = Image.new("RGBA", (film.px(108),film.px(108)))
    film.raymarks(rays,54,54,0,"#fff4b9",34)
    add_prop("rays",rays.resize((108,108),LANCZOS))
    glint = Image.new("RGBA",(64,64))
    film.star(glint,21.3333,21.3333,20,"#ffffff")
    add_prop("glint",glint)
    pointer = Image.new("RGBA",(film.px(180),film.px(85)))
    film.txt(pointer,115,58,"THUMB PACK","label",20,"#fff1d2","rm")
    add_prop("thumbCaption",pointer.resize((180,85),LANCZOS))

    # Deduplicate the 73 transparent product poses independently of their camera
    # position. Background, typography and transitions are separate WoW regions.
    peel = []
    for i in range(film.M["peel_frames"]):
        im = prop_image(film.art(f"peel-{i:02}"), 783).resize((TILE_W*COLUMNS,TILE_H*ROWS), LANCZOS)
        pose = []
        for row in range(ROWS):
            for col in range(COLUMNS):
                x, y = col*TILE_W, row*TILE_H
                tile = im.crop((x-2,y-2,x+TILE_W+2,y+TILE_H+2))
                pose.append(props.add(tile, gutter=2) if tile.getbbox() else 0)
        peel.append(array(pose))

    def names(table):
        return "{" + ",".join(f'["{key}"]={value}' for key,value in table.items()) + "}"
    return [
        *compile_swipes(film, dest, sets, snap_insert, pad_insert),
        "\tsets = " + sets.export(dest) + ",",
        "\tsetIDs = " + names(sets.names) + ",",
        "\tobjects = " + props.export(dest) + ",",
        "\tobjectIDs = " + names(props.names) + ",",
        "\tsizes = " + names({k:array(v) for k,v in sizes.items()}) + ",",
        "\theadings = " + names({k:array(v) for k,v in headings.items()}) + ",",
        "\tpeel = {\n" + ",\n".join(peel) + "},",
        "\tkeyF = " + array(film.M["base-empty"]) + ",",
    ]
