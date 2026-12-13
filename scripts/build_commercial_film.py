"""Bake a 4:3, 60 fps commercial into WoW textures from its approved video master."""
import argparse
from hashlib import sha256
from pathlib import Path
import subprocess

import numpy as np
from PIL import Image
from build_commercial_art import blp

WIDTH, HEIGHT, FPS = 960, 720, 60
TILE, CELL, SHEET = 60, 64, 2048
PER_ROW = SHEET // CELL
ROOT = Path(__file__).resolve().parents[1]


def build(video, root):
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
            if frame_index % 2 and frame_index not in (45, 1823) and not 12.65 <= frame_index/FPS <= 13.60:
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
                    blp(media / f"{prefix}{(cells-1)//(PER_ROW**2):03}.blp", page, True)
                    page = Image.new("RGB", (SHEET, SHEET))
            frame_index += 1
        if decoder.wait():
            raise RuntimeError("Video decoding failed")
    if cells % (PER_ROW**2):
        blp(media / f"{prefix}{cells//(PER_ROW**2):03}.blp", page, True)
    output = root / "NewsCommercialFilm.lua"
    with output.open("w") as f:
        f.write("-- Generated from the approved commercial by scripts/build_commercial_film.py.\n")
        f.write(f'_G.QuestTogether.newsCommercialFilm = {{prefix="{prefix}",width={WIDTH},height={HEIGHT},fps={FPS},frames={frame_index},tile={TILE},cell={CELL},sheet={SHEET},tracks={{\n')
        for track in tracks:
            f.write("  {" + ",".join(map(str, track)) + "},\n")
        f.write("}}\n")
    print(f"{frame_index} frames, {cells} tiles, {(cells+PER_ROW**2-1)//PER_ROW**2} sheets", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("video", type=Path)
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args()
    build(args.video, args.root)
