"""Build the featured products using the ChocolateBars HUD and gallery artwork."""
import sys
from unittest.mock import patch
from subprocess import check_output

from PIL import Image, ImageChops

SNAP_FLAVOR = "peanutbutter"


def scene_rows(checkout, script, *args):
    return check_output(["lua5.1", str(checkout / ".local" / script), *map(str, args)],
                        cwd=checkout, text=True).splitlines()


def paint_pieces(render, poses, scale):
    for level, kind, name, mask, *coords in sorted(poses, key=lambda p: (int(p[0]), render.order.index(p[1]))):
        x, y, w, h, u, r, t, b, alpha = map(float, coords)
        origin = round(x * scale), round(y * scale)
        size = round((x+w)*scale) - origin[0], round((y+h)*scale) - origin[1]
        if alpha <= 0 or min(size) <= 0:
            continue
        piece = render.slice_art(name, (u, r, t, b), size)
        if mask not in ("-", "WHITE8X8") or alpha < 1:
            piece = piece.copy()
            coverage = piece.getchannel("A")
            if mask not in ("-", "WHITE8X8"):
                shape = render.texture(mask).getchannel("A").resize(size, Image.Resampling.LANCZOS)
                coverage = ImageChops.multiply(coverage, shape)
            if alpha < 1:
                coverage = coverage.point(lambda a: round(a*alpha))
            piece.putalpha(coverage)
        yield piece, origin


def closed_pack(checkout, render, flavor):
    rows = scene_rows(checkout, "flavor-tours/scene.lua", "ansi", flavor, "single")
    start = rows.index("revealing") + 1
    end = next(i for i in range(start, len(rows)) if rows[i].startswith("frame\t"))
    stock = rows[start:end]
    scale = 3
    parts = [render.paint.render_live("\n".join(stock), scale)]
    poses = [row.split("\t")[2:] for row in rows[end:] if row.startswith("pose\t0\t")]
    parts.extend(paint_pieces(render, poses, scale))
    # Reprint the title and controls over the sealed paper as in the HUD.
    headers = [row for row in stock if row.split("\t", 1)[0] in {"printStyle", "lockPose", "header", "gear", "lock", "candy"}]
    headers.extend(row.rsplit("\t", 1)[0] + "\t0" for row in stock if row.startswith("art\t"))
    parts.append(render.paint.render_live("\n".join(headers), scale))
    left, top = (min(origin[i] for _, origin in parts) for i in (0, 1))
    right = max(x + im.width for im, (x, y) in parts)
    bottom = max(y + im.height for im, (x, y) in parts)
    board = Image.new("RGBA", (right-left, bottom-top))
    for im, (x, y) in parts:
        board.alpha_composite(im, (x-left, y-top))
    return board.crop(board.getbbox())


def apply_flavors(film, checkout):
    sys.path.insert(0, str(checkout / ".local/device-tours"))
    import render  # The same gallery painter that built the editable commercial.
    paint = render.paint
    products = {}
    glyphs = {
        "Base": paint.base, "Shift": paint.shift,
        "Ctrl": {"1": paint.spell["G"], "2": paint.spell["Q"], "4": paint.spell["E"], "Q": paint.spell["T"],
                 "E": paint.spell["F"], "T": paint.spell["1"], "F": paint.spell["Q"]},
        "Alt": {"2": paint.spell["T"], "3": paint.spell["F"], "5": paint.spell["G"], "R": paint.spell["E"],
                "A": paint.spell["Q"], "D": paint.spell["1"], "G": paint.spell["E"]},
    }
    for dock in range(1, 5):
        for mod, layer in zip((0, 1, 2, 4), film.LAYERS):
            rows = scene_rows(checkout, "tv-spot-v2/capture.lua", SNAP_FLAVOR, 4, dock, mod, "unwrapped", "left")
            start = next(i for i, row in enumerate(rows) if row.startswith("panel\t") and row.endswith("\t" + layer)) + 1
            end = next((i for i in range(start, len(rows)) if rows[i].startswith("panel\t")), len(rows))
            active, matte, foil, x, y, w, h, pitch = map(float, rows[start].split("\t")[1:])
            assert active and foil and not matte
            board, origin = paint.render_live("\n".join(rows[start:end]), 4, glyphs=glyphs[layer])
            registration = {"origin": origin, "tab": (4*x, 4*y, 4*w, 4*h), "pitch": 4*pitch}
            for state in (0, 1):
                key = f"dock-{dock}-{layer}-{state}"
                products[key], film.DOCK[key] = board, registration

    rows = scene_rows(checkout, "staggered-tours/wrapped.lua", "tartarus", "pistachio", "single")
    with patch.object(render, "S", 4):
        keypad, _ = render.render_plate(rows, "tartarus")
    products["tartarus"] = keypad
    products["smores-pack"] = closed_pack(checkout, render, "smores")
    original_art = film.art
    film.art = lambda name: products[name] if name in products else original_art(name)
    film.res.cache_clear()
    film.FL[-1] = ("smores", "S'mores", "campfire")
    film.colors[3] = ("#343e31", "#58634a", "#798367", "#ffe7c2")
    film.colors[7] = ("#f3dfc0", "#bd8150", "#dcb07a", "#53342b")
    film.backdrop.cache_clear()
