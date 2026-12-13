"""Bake a 4:3, 60 fps commercial into WoW textures from its approved video master."""
import argparse
from hashlib import sha256
from pathlib import Path
import subprocess
import tempfile

import numpy as np
from PIL import Image
from build_commercial_art import blp

WIDTH, HEIGHT, FPS = 960, 720, 60
TILE, CELL, SHEET = 60, 64, 2048
PER_ROW = SHEET // CELL
ROOT = Path(__file__).resolve().parents[1]


def pack_fixed_sheets(tracks, source, destination, prefix):
    """Put every pose of a screen tile on one sheet, without altering a BC1 block."""
    capacity = PER_ROW ** 2
    free = []
    locations = {}
    for index in sorted(range(len(tracks)), key=lambda i: -len(tracks[i])):
        count = len(tracks[index]) // 2
        if count > capacity:
            raise ValueError(f"Screen tile {index} has too many poses for one sheet")
        page = next((i for i, space in enumerate(free) if space >= count), len(free))
        if page == len(free):
            free.append(capacity)
        locations[index] = page * capacity + capacity - free[page]
        free[page] -= count

    header_size = 1172
    sources = [path.read_bytes() for path in sorted(source.glob(f"{prefix}[0-9][0-9][0-9].blp"))]
    header = sources[0][:header_size]
    pages = [bytearray(SHEET * SHEET // 2) for _ in free]
    pitch, row_bytes = SHEET // 4 * 8, CELL // 4 * 8
    def offset(cell):
        return ((cell // PER_ROW) % PER_ROW) * (CELL // 4) * pitch + (cell % PER_ROW) * row_bytes
    for i, track in enumerate(tracks):
        first = locations[i]
        for n in range(1, len(track), 2):
            old, new = track[n], first + n // 2
            src, dst = sources[old // capacity], pages[new // capacity]
            a, b = header_size + offset(old), offset(new)
            for row in range(CELL // 4):
                dst[b:b + row_bytes] = src[a:a + row_bytes]
                a += pitch
                b += pitch
            track[n] = new
    fixed = "Cable" + sha256(("fixed-sheets-v1:" + prefix).encode()).hexdigest()[:10]
    for i, page in enumerate(pages):
        (destination / f"{fixed}{i:03}.blp").write_bytes(header + page)
    return fixed


def write_manifest(root, prefix, frame_count, tracks):
    with (root / "NewsCommercialFilm.lua").open("w") as f:
        f.write("-- Generated from the approved commercial by scripts/build_commercial_film.py.\n")
        f.write(f'_G.QuestTogether.newsCommercialFilm = {{prefix="{prefix}",width={WIDTH},height={HEIGHT},fps={FPS},frames={frame_count},tile={TILE},cell={CELL},sheet={SHEET},tracks={{\n')
        for track in tracks:
            f.write("  {" + ",".join(map(str, track)) + "},\n")
        f.write("}}\n")


def write_scanlines(media):
    # One period every four source rows, with a softened edge to survive UI scaling.
    stripe = np.zeros((1024, 4, 4), dtype=np.uint8)
    stripe[:, :, 3] = np.resize([0, 0, 13, 32], 1024)[:, None]
    blp(media / "CableScanlines.blp", Image.fromarray(stripe), False)


def write_poster(video, media, prefix):
    data = subprocess.check_output(["ffmpeg", "-nostdin", "-v", "error", "-i", str(video), "-frames:v", "1",
                                    "-vf", f"scale={WIDTH}:{HEIGHT}:flags=lanczos", "-pix_fmt", "rgb24", "-f", "rawvideo", "-"])
    pixels = np.frombuffer(data, np.uint8).reshape(HEIGHT, WIDTH, 3)
    padded = np.pad(pixels, ((0, 1024-HEIGHT), (0, 1024-WIDTH), (0, 0)), mode="edge")
    blp(media / f"{prefix}Poster.blp", Image.fromarray(padded), True)


def build(video, root):
    with tempfile.TemporaryDirectory() as temp:
        build_from_frames(video, root, Path(temp))


def build_from_frames(video, root, intermediate):
    prefix = "Cable" + sha256(b"Cable30NativeSnap-v2"+video.read_bytes()).hexdigest()[:10]
    media = root / "Media/LoginAnnouncements"
    tracks = [[] for _ in range((WIDTH // TILE) * (HEIGHT // TILE))]
    previous = None
    cells = 0
    page = Image.new("RGB", (SHEET, SHEET))
    bytes_per_frame = WIDTH * HEIGHT * 3
    cmd = ["ffmpeg", "-nostdin", "-v", "error", "-i", str(video), "-an", "-vf",
           f"fps={FPS},scale={WIDTH}:{HEIGHT}:flags=lanczos", "-pix_fmt", "rgb24", "-f", "rawvideo", "-"]
    frame_index = 0
    with subprocess.Popen(cmd, stdout=subprocess.PIPE) as decoder:
        while data := decoder.stdout.read(bytes_per_frame):
            if len(data) != bytes_per_frame:
                raise ValueError("Incomplete video frame")
            # Preserve the exact 60 Hz impact and author-credit cut. Elsewhere the
            # original product poses run at 30 Hz and the television grain need not animate.
            if frame_index % 2 and frame_index not in (181, 1095, 1719, 2691, 2709) and not 21.35 <= frame_index/FPS <= 22.30:
                frame_index += 1
                continue
            frame = np.frombuffer(data, np.uint8).reshape(HEIGHT, WIDTH, 3)
            tiles = frame.reshape(HEIGHT//TILE, TILE, WIDTH//TILE, TILE, 3).transpose(0, 2, 1, 3, 4).reshape(-1, TILE, TILE, 3)
            # Compare against the last displayed tile, so gradual motion accumulates.
            # Ignore the fine moving tape grain in stationary scenery.
            if previous is None:
                changed = np.arange(len(tracks))
                previous = np.empty_like(tiles)
            else:
                delta = np.abs(tiles.astype(np.int16) - previous)
                changed = np.flatnonzero((delta.mean(axis=(1,2,3)) > 2.8) |
                                         ((delta.max(axis=3) > 14).sum(axis=(1,2)) >= 12))
            for i in changed:
                col, row = cells % PER_ROW, (cells // PER_ROW) % PER_ROW
                padded = np.pad(tiles[i], ((2,2),(2,2),(0,0)), mode="edge")
                page.paste(Image.fromarray(padded), (col*CELL, row*CELL))
                tracks[i].extend((frame_index, cells))
                previous[i] = tiles[i]
                cells += 1
                if cells % (PER_ROW**2) == 0:
                    blp(intermediate / f"{prefix}{(cells-1)//(PER_ROW**2):03}.blp", page, True)
                    page = Image.new("RGB", (SHEET, SHEET))
            frame_index += 1
        if decoder.wait():
            raise RuntimeError("Video decoding failed")
    if cells % (PER_ROW**2):
        blp(intermediate / f"{prefix}{cells//(PER_ROW**2):03}.blp", page, True)
    prefix = pack_fixed_sheets(tracks, intermediate, media, prefix)
    write_manifest(root, prefix, frame_index, tracks)
    write_poster(video, media, prefix)
    write_scanlines(media)
    print(f"{frame_index} frames, {cells} tiles, {(cells+PER_ROW**2-1)//PER_ROW**2} sheets", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("video", type=Path)
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args()
    build(args.video, args.root)
