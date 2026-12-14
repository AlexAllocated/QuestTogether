"""Compile commercial wrapper reveals from the native ChocolateBars HUD."""
from collections import Counter, defaultdict
from dataclasses import dataclass
from math import ceil, floor
from unittest.mock import patch

from PIL import Image

from build_commercial_art import Atlas, array
from commercial_flavors import SNAP_FLAVOR, paint_pieces, scene_rows

START_FRAME = 338
INSERT_FRAMES = 112
TEAR_FRAME = 38
NATIVE_STEP = .034375
SCALE = 2   # Artwork pixels per HUD unit. The largest projection is 1.696.
TILE = 64
PAD_START = 619   # Frame of the original cut, before the snap insert.
PAD_TEAR = 14
PAD_BREAK = 44
PAD_END = 60


@dataclass
class Reveal:
    lines: list
    sealed: list
    break_frame: int
    bare: Image.Image | None = None


def capture_reveal(checkout, dest, device, layer_titles=None):
    import render  # Registered by apply_flavors.
    keypad = device == "tartarus"
    prefix = "PadPeel" if keypad else "Unwrap"
    name = "padUnwrap" if keypad else "unwrap"
    flavor = "pistachio" if keypad else SNAP_FLAVOR
    rows = scene_rows(checkout, "device-tours/scene.lua", device, flavor, "single")
    start = next(i for i, row in enumerate(rows) if row.startswith("frame\t"))
    closed = rows[rows.index("revealing") + 1:start]
    poses, stages = defaultdict(list), {}
    for row in rows[start:]:
        kind, index, *values = row.split("\t")
        if kind == "frame":
            stages[int(index)] = tuple(map(int, values))
        elif kind == "pose":
            poses[int(index)].append(values)
    first = next(i for i, (peel, _) in stages.items() if peel)
    fracture = next(i for i, (_, broken) in stages.items() if broken)
    last = max(stages)
    if keypad:
        timeline = [0] * PAD_TEAR
        for begin, end, duration in ((first, fracture-1, PAD_BREAK-PAD_TEAR), (fracture, last, PAD_END-PAD_BREAK)):
            timeline.extend(round(begin + (end-begin)*i/(duration-1)) for i in range(duration))
    else:
        timeline = [0 if tick < TEAR_FRAME else min(last, first + floor((tick-TEAR_FRAME)/(30*NATIVE_STEP)))
                    for tick in range(INSERT_FRAMES)]
    if timeline[-1] < last-1:
        raise ValueError("Commercial reveal cuts off the breakaway")
    atlas = Atlas(prefix)
    placements, ids = [], {}
    def place(im, origin, alpha=1, gutter=0):
        x, y = origin
        if not gutter:
            bounds = im.getbbox()
            if bounds is None:
                return None
            im = im.crop(bounds)
            x, y = x+bounds[0], y+bounds[1]
        cell = atlas.add(im, gutter=gutter)
        key = (cell, x/SCALE, y/SCALE, (im.width-2*gutter)/SCALE, (im.height-2*gutter)/SCALE, alpha)
        if key not in ids:
            placements.append(key)
            ids[key] = len(placements)
        return ids[key]

    stocks, headers = [], []
    layers = [("Base", render.paint.base)]
    if not keypad:
        layers.append(("Shift", render.paint.shift))
    for layer, glyphs in layers:
        title = (layer_titles or {}).get(layer, layer)
        stock = []
        for row in closed:
            fields = row.split("\t")
            if fields[0] in ("header", "printStyle"):
                fields[1] = title
            stock.append("\t".join(fields))
        if layer == "Shift":
            stock = [row.replace("\t1\t", "\t2\t", 1) if row.startswith("key\t") else row for row in stock]
        header = [row for row in stock if row.split("\t", 1)[0] in {"printStyle", "lockPose", "header", "gear", "lock", "candy"}]
        header.extend(row.rsplit("\t", 1)[0] + "\t0" for row in stock if row.startswith("art\t"))
        board = render.render_plate(stock, device) if keypad else render.paint.render_live("\n".join(stock), SCALE, glyphs=glyphs)
        stocks.append(place(*board))
        headers.append(place(*render.paint.render_live("\n".join(header), SCALE)))

    # Different WoW draw sublevels keep the shell under the print and the
    # moving roll above it, even when the client batches textures by atlas.
    # Above ARTWORK 7, the stamp and the title use OVERLAY 0 and 1.
    frames = {}
    for index in sorted(set(timeline)):
        overlays = []
        strips = []
        for piece in sorted(poses[index], key=lambda p: (int(p[0]), render.order.index(p[1]))):
            kind = piece[1]
            if kind in ("stock", "ink"):
                strips.append(piece)
                continue
            if kind == "foil" and strips:
                # The roll sits in front of the printed paper. Both bars share it.
                overlays.extend((6, cell) for cell in print_tiles(render, strips, place))
                strips = []
            alpha = float(piece[-1])
            if alpha > 0:
                for im, xy in paint_pieces(render, [[*piece[:-1], "1"]], SCALE):
                    placement = place(im, xy, alpha)
                    if placement is not None:
                        if kind == "shell":
                            order = (4 if keypad else 5) if "Header" in piece[2] else (4 if piece[3] == "-" else 3)
                        else:
                            order = {"seal": 5, "foil": 7, "stamp": 8}[kind]
                        overlays.append((order, placement))
        if strips:
            overlays.extend((6, cell) for cell in print_tiles(render, strips, place))
        frames[index] = overlays

    opening = []
    for i in range(len(stocks)):
        sealed = [stocks[i], *(p for _, p in frames[0]), headers[i]]
        parts = [placements[j-1] for j in sealed]
        left = floor(min(x for _, x, y, w, h, alpha in parts)*SCALE)
        top = floor(min(y for _, x, y, w, h, alpha in parts)*SCALE)
        right = ceil(max(x+w for _, x, y, w, h, alpha in parts)*SCALE)
        bottom = ceil(max(y+h for _, x, y, w, h, alpha in parts)*SCALE)
        plate = Image.new("RGBA", (right-left, bottom-top))
        for cell, x, y, w, h, alpha in parts:
            im, gutter = atlas.images[cell-1]
            if gutter:
                im = im.crop((gutter, gutter, im.width-gutter, im.height-gutter))
            if alpha < 1:
                im = im.copy()
                im.putalpha(im.getchannel("A").point(lambda a: round(a*alpha)))
            plate.alpha_composite(im, (round(x*SCALE)-left, round(y*SCALE)-top))
        opening.append((plate, left/SCALE, top/SCALE))

    bare = None
    anchor = None
    if keypad:
        sealed, x, y = opening[0]
        bounds = sealed.getbbox()
        sealed = sealed.crop(bounds)
        x, y = x + bounds[0]/SCALE, y + bounds[1]/SCALE
        opening[0] = sealed, x, y
        resting = rows[1:rows.index("revealing")]
        board, origin = render.render_plate(resting, device)
        bare = Image.new("RGBA", sealed.size)
        bare.alpha_composite(board, (round(origin[0]-x*SCALE), round(origin[1]-y*SCALE)))
        anchor = (x, y, sealed.width/SCALE, sealed.height/SCALE)
    cells = atlas.export(dest)
    # A player region keeps its draw order and atlas file for the whole shot.
    # Across poses only its UV rectangle, position, alpha and visibility vary.
    slots = set()
    by_frame = {}
    for index, overlays in frames.items():
        counts = Counter()
        frame = {}
        for order, placement in overlays:
            cell = placements[placement-1][0]
            group = order, atlas.sheet_ids[cell-1]
            counts[group] += 1
            slot = (*group, counts[group])
            slots.add(slot)
            frame[slot] = placement
        by_frame[index] = frame
    slots = sorted(slots)
    lines = [
        f"\t{name} = {{",
        '\t\tprefix = "' + prefix + '",',
        f"\t\tstart = {PAD_START if keypad else START_FRAME}, duration = {len(timeline)}, fracture = {fracture},",
        "\t\tstock = " + array(stocks) + ", header = " + array(headers) + ",",
        "\t\ttimeline = " + array(timeline) + ",",
        "\t\tcells = " + cells + ",",
        "\t\tslots = {" + ",".join(array((order, sheet)) for order, sheet, _ in slots) + "},",
        "\t\tplacements = {" + ",\n".join(array(p) for p in placements) + "},",
        "\t\tposes = {" + ",\n".join(f"[{i}]=" + array(p.get(slot, 0) for slot in slots) for i, p in by_frame.items()) + "},",
        "\t},",
    ]
    if anchor:
        lines.insert(-1, "\t\tanchor = " + array(anchor) + ",")
    return Reveal(lines, opening, timeline.index(fracture), bare)


def print_tiles(render, strips, place):
    pieces = list(paint_pieces(render, strips, SCALE))
    if not pieces:
        return []
    # Use a fixed grid so all untouched print reuses the same atlas cell as the
    # paper recedes. Draw one real neighbor pixel across the joint and keep
    # the other for bilinear sampling at fractional WoW window scales.
    left = min(x//TILE for _, (x, _) in pieces)*TILE
    top = min(y//TILE for _, (_, y) in pieces)*TILE
    right = ceil(max(x+im.width for im, (x, _) in pieces)/TILE)*TILE
    bottom = ceil(max(y+im.height for im, (_, y) in pieces)/TILE)*TILE
    paper = Image.new("RGBA", (right-left, bottom-top))
    for im, (x, y) in pieces:
        paper.alpha_composite(im, (x-left, y-top))
    cells = []
    for y in range(0, paper.height, TILE):
        for x in range(0, paper.width, TILE):
            if paper.crop((x, y, x+TILE, y+TILE)).getbbox():
                tile = paper.crop((x-2, y-2, x+TILE+2, y+TILE+2))
                cells.append(place(tile, (left+x-1, top+y-1), gutter=1))
    return cells


def sealed_entrance(film, snap, opening):
    """Print the actual sealed pair into the incoming diagonal transition."""
    original = film.snap
    def draw(beat):
        if not 24 <= beat < 24.51:
            return snap(beat)
        unit, stops, _, _ = film.dock_layout(0)
        sprite = film.sprite
        def sealed(canvas, name, *args, **kwargs):
            if name.startswith("dock-"):
                index = 0 if "-Base-" in name else 1
                im, left, top = opening[index]
                factor = 4 * unit
                width, height = (film.px(v*factor/SCALE) for v in im.size)
                obj = im.resize((width, height), film.L)
                x, y = stops[index]
                canvas.paste(obj, (film.px(x+left*factor), film.px(y+top*factor)), obj)
            elif name != "foil-tab":
                sprite(canvas, name, *args, **kwargs)
        # Use the original snap shot; the glow patch also paints in the tab call.
        with patch.object(film, "sprite", sealed):
            canvas = original(24)
        # Modifier badges enter with the first dock, after the falling foil clears.
        lower = (0, film.px(640), canvas.width, canvas.height)
        canvas.paste(film.backdrop(2).crop(lower), lower[:2])
        return canvas
    return draw
