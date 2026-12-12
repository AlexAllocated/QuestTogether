"""Bake the full-resolution ChocolateBars flavor reel into WoW BLP2 textures.

Use the 768x408 master, before the 432px CurseForge export. The tour keeps
the original gallery cut and timings for every flavor.
"""

import argparse
from pathlib import Path
import struct
import subprocess
import tempfile

from PIL import Image

SIZE = (768, 408)
FLAVORS, SOURCE_POSES = 24, 49
CROP_LEFT, WIDTH, HEIGHT = 6, 756, 408
TILE_W, TILE_H = 252, 60
GUTTER = 2
CELL_W, CELL_H = TILE_W + GUTTER * 2, TILE_H + GUTTER * 2
SHEET_W, SHEET_H = 2048, 1024
ACROSS = SHEET_W // CELL_W
CAPACITY = ACROSS * (SHEET_H // CELL_H)
GALLERY_POSES = [round(i * (SOURCE_POSES - 1) / 14) for i in range(15)]


def write_blp(image, path, bc3):
    # The opening flavor uses the same BC3 format as the in-game ChocolateBars
    # covers. Both formats store native GPU blocks, including the first flavor.
    codec, fourcc = ("-bc3", b"DXT5") if bc3 else ("-bc1", b"DXT1")
    with tempfile.TemporaryDirectory() as directory:
        source, dds = Path(directory) / "input.tga", Path(directory) / "output.dds"
        image.save(source)
        subprocess.run(["nvcompress", "-color", "-nomips", "-nocuda", codec, str(source), str(dds)],
                       check=True, stdout=subprocess.DEVNULL)
        data = dds.read_bytes()
    pixels = data[128:]
    size = image.width * image.height if bc3 else image.width * image.height // 2
    if data[:4] != b"DDS " or data[84:88] != fourcc or len(pixels) != size:
        raise ValueError(f"Unexpected {fourcc.decode()} texture payload")
    depth, alpha = (8, 7) if bc3 else (0, 0)
    header = struct.pack("<4sI4BII", b"BLP2", 1, 2, depth, alpha, 0, *image.size)
    offsets = struct.pack("<16I", 1172, *([0] * 15))
    sizes = struct.pack("<16I", len(pixels), *([0] * 15))
    path.write_bytes(header + offsets + sizes + bytes(1024) + pixels)


def array(values):
    return "{ " + ", ".join(str(v) for v in values) + " }"


def bake_page(gif, page, output, prefix, first_frame, frame_count, poses, left, width, height):
    cells, sheets, maps, delays = {}, [], [], []
    for pose in range(frame_count):
        gif.seek(first_frame + pose)
        delays.append(gif.info["duration"] / 1000)
        if pose not in poses:
            continue
        frame = gif.convert("RGB")
        row = []
        for y in range(0, height, TILE_H):
            for x in range(left, left + width, TILE_W):
                # Neighboring pixels in the gutter preserve interpolation at a
                # tile boundary. Clamp at the top and bottom of the photograph.
                tile = frame.crop((x - GUTTER, y - GUTTER, x + TILE_W + GUTTER, y + TILE_H + GUTTER))
                if y == 0:
                    tile.paste(tile.crop((0, GUTTER, CELL_W, GUTTER + 1)).resize((CELL_W, GUTTER)), (0, 0))
                if y + TILE_H + GUTTER > height:
                    edge = height - y + GUTTER
                    tile.paste(tile.crop((0, edge - 1, CELL_W, edge)).resize((CELL_W, CELL_H - edge)), (0, edge))
                if x < GUTTER:
                    edge = GUTTER - x
                    tile.paste(tile.crop((edge, 0, edge + 1, CELL_H)).resize((edge, CELL_H)), (0, 0))
                if x + TILE_W + GUTTER > frame.width:
                    edge = frame.width - x + GUTTER
                    tile.paste(tile.crop((edge - 1, 0, edge, CELL_H)).resize((CELL_W - edge, CELL_H)), (edge, 0))
                key = tile.tobytes()
                index = cells.get(key)
                if index is None:
                    index = cells[key] = len(cells)
                    sheet_index, slot = divmod(index, CAPACITY)
                    if sheet_index == len(sheets):
                        sheets.append(Image.new("RGB", (SHEET_W, SHEET_H)))
                    sheets[sheet_index].paste(tile, ((slot % ACROSS) * CELL_W, (slot // ACROSS) * CELL_H))
                row.append(index)
        maps.append(f"\t\t\t[{pose + 1}] = {array(row)},")
    for index, sheet in enumerate(sheets, 1):
        write_blp(sheet, output / f"{prefix}{page:02}_{index}.blp", bc3=(prefix == "FlavorTour" and page == 1))
    return maps, delays


def build(source, root):
    output = root / "Media/LoginAnnouncements"
    output.mkdir(parents=True, exist_ok=True)
    pages = []
    with Image.open(source) as gif:
        if gif.size != SIZE or gif.n_frames != FLAVORS * SOURCE_POSES:
            raise ValueError("Expected the original 768x408, 1176-frame flavor tour")
        original = None
        for flavor in range(1, FLAVORS + 1):
            maps, durations = bake_page(gif, flavor, output, "FlavorTour", (flavor - 1) * SOURCE_POSES,
                                        SOURCE_POSES, GALLERY_POSES, CROP_LEFT, WIDTH, HEIGHT)
            if original is not None and durations != original:
                raise ValueError(f"Unexpected timing in flavor {flavor}")
            original = durations
            pages.extend(["\t\t{", *maps, "\t\t},"])
    gallery_delays = [round(sum(original[a:b]), 2) for a, b in zip(GALLERY_POSES, GALLERY_POSES[1:] + [SOURCE_POSES])]
    write_index(root / "LoginAnnouncementArt.lua", "loginFlavorArt", WIDTH, HEIGHT, pages, GALLERY_POSES, gallery_delays)


def build_hero(source, root):
    output = root / "Media/LoginAnnouncements"
    output.mkdir(parents=True, exist_ok=True)
    with Image.open(source) as gif:
        width, height = gif.size
        poses = range(gif.n_frames)
        maps, delays = bake_page(gif, 1, output, "MilkUnwrap", 0, gif.n_frames, poses, 0, width, height)
    write_index(root / "LoginUnwrapArt.lua", "loginUnwrapArt", width, height, ["\t\t{", *maps, "\t\t},"], poses, delays)


def write_index(path, namespace, width, height, pages, poses, delays):
    with path.open("w") as out:
        print("-- Generated by scripts/build_login_flavor_tour.py from the ChocolateBars promo artwork.", file=out)
        print("local _, namespace = ...", file=out)
        print("namespace." + namespace + " = {", file=out)
        print(f"\twidth = {width}, height = {height}, tileWidth = {TILE_W}, tileHeight = {TILE_H}, gutter = {GUTTER},", file=out)
        print(f"\tsheetWidth = {SHEET_W}, sheetHeight = {SHEET_H}, tilesAcross = {ACROSS}, tilesPerSheet = {CAPACITY},", file=out)
        print(f"\ttourDelays = {array(delays)},", file=out)
        print(f"\ttourPoses = {array(i + 1 for i in poses)},", file=out)
        print("\tflavors = {", *pages, "\t},", "}", sep="\n", file=out)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("master", type=Path)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--milk-unwrap", action="store_true", help="Bake the full Milk Chocolate unwrap instead of the tour")
    args = parser.parse_args()
    if args.milk_unwrap:
        build_hero(args.master, args.root)
    else:
        build(args.master, args.root)
