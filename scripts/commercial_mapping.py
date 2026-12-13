"""Bake the Mint Chocolate peel into the F demo's existing left-wrapped keyboard."""
from collections import defaultdict
from pathlib import Path
from subprocess import check_output
from unittest.mock import patch

from PIL import Image
from build_commercial_art import Atlas, array, prop_image
from commercial_flavors import paint_pieces, scene_rows

MAP_START = 169
MAP_TEAR = 8     # Let the entrance swipe finish before pulling down the paper.
MAP_PEEL_FRAMES = 30
# Leave six frames of the resting keyboard, then land F on the next musical accent.
MAP_DRAG_START = MAP_START + MAP_TEAR + MAP_PEEL_FRAMES + 6
MAP_DROP = MAP_DRAG_START + 26
MAP_CURSOR_END = MAP_DROP + 12


def build_mapping_peel(checkout, dest, film):
    import render
    capture = Path(__file__).with_name("capture_commercial_mapping.lua").resolve()
    tracks = defaultdict(list)
    for line in check_output(["lua5.1", str(capture)], cwd=checkout, text=True).splitlines():
        tag, index, *piece = line.split("\t")
        if tag == "pose":
            tracks[int(index)].append(piece)
    last = max(tracks)
    rows = scene_rows(checkout, "tv-spot/board.lua", "left", "mint", "single", 0)
    glyphs = dict(render.paint.base)
    glyphs.pop("F", None)
    scale = 4
    resting, origin = render.paint.render_live("\n".join(rows), scale, glyphs=glyphs)
    if resting.size != film.art("base-empty").size:
        raise ValueError("The peel and F demonstration use different keyboard geometry")
    # The moving foil becomes the resting roll. The header type and flavor
    # stamp are printed on the part of the wrapper that stays on the keyboard.
    stock_rows, ink_rows = [], []
    for row in rows:
        fields = row.split("\t")
        if fields[0] == "art":
            stamp = fields[1].endswith("WrapperStamp")
            if not stamp and not fields[1].startswith("PeelRest"):
                stock_rows.append(row)
            ink_rows.append(row if stamp else row.rsplit("\t", 1)[0]+"\t0")
        elif fields[0] == "key":
            stock_rows.append(row)
        else:
            ink_rows.append(row)
    shell, shell_origin = render.paint.render_live("\n".join(stock_rows), scale, glyphs=glyphs)
    ink, ink_origin = render.paint.render_live("\n".join(ink_rows), scale)
    def composite(image, piece, point):
        image.alpha_composite(piece, (point[0]-origin[0], point[1]-origin[1]))

    atlas = Atlas("MapPeel")
    frames, rects, sealed = [], [], None
    for step in range(MAP_PEEL_FRAMES + 1):
        index = round(last * step / MAP_PEEL_FRAMES)
        board = Image.new("RGBA", resting.size)
        composite(board, shell, shell_origin)
        for piece, xy in paint_pieces(render, tracks[index], scale):
            composite(board, piece, xy)
        composite(board, ink, ink_origin)
        if step == 0:
            sealed = board
        plate = prop_image(board, 549)
        if not rects:
            for y in range(0, plate.height, 96):
                for x in range(0, plate.width, 96):
                    rects.append((x, y, min(96, plate.width-x), min(96, plate.height-y)))
        cells = []
        for x, y, w, h in rects:
            tile = plate.crop((x-2, y-2, x+w+2, y+h+2))
            cells.append(atlas.add(tile, gutter=2) if tile.getbbox() else 0)
        frames.append(array(cells))
    return sealed, [
        f"\tmapPeel = {{ start = {MAP_START}, tear = {MAP_TEAR},",
        f"\t\tdragStart = {MAP_DRAG_START}, drop = {MAP_DROP}, cursorEnd = {MAP_CURSOR_END},",
        "\t\trects = {" + ",".join(array(rect) for rect in rects) + "},",
        "\t\tframes = {" + ",\n".join(frames) + "},",
        "\t\tcells = " + atlas.export(dest) + ",",
        "\t},",
    ]


def sealed_mapping_entrance(film, mapping, sealed):
    # The incoming diagonal wipe samples its strip from the editorial master.
    # Give it the same closed product as the live WoW regions underneath.
    art = film.art
    def draw(beat):
        if not 12 <= beat < 12.51:
            return mapping(beat)
        with patch.object(film, "art", lambda name: sealed if name == "base-empty" else art(name)):
            film.res.cache_clear()
            try:
                return mapping(beat)
            finally:
                film.res.cache_clear()
    return draw
