"""Apply the QuestTogether promo choreography to its source artwork and swipe frames."""
from math import cos, pi, sin
from subprocess import check_output
from unittest.mock import patch

from PIL import Image

from commercial_mapping import MAP_CURSOR_END, MAP_DRAG_START, MAP_DROP


def capture_glow(checkout, spot, flavor):
    # The commercial's plates are four pixels per HUD unit. Capture the actual
    # themed perimeter, tint and pulse from the ChocolateBars fixture.
    capture = check_output(["lua5.1", str(spot / "glow-capture.lua"), flavor, "4", "4", "0", "unwrapped", "left"],
                           cwd=checkout, text=True)
    with Image.open(checkout / "Media/BarGlow.tga") as texture:
        falloff = texture.convert("RGBA").getchannel("A")
    pieces = []
    peak, low, half_period = None, None, None
    for line in capture.splitlines():
        kind, *values = line.split("\t")
        if kind == "pulse":
            peak, low, half_period = map(float, values)
        if kind != "glow":
            continue
        x, y, w, h, u1, u2, v1, v2, red, green, blue = map(float, values)
        box = (round(4*x), round(4*y), round(4*(x+w)), round(4*(y+h)))
        size = (box[2]-box[0], box[3]-box[1])
        uv = (u1*falloff.width, v1*falloff.height, u2*falloff.width, v2*falloff.height)
        light = Image.new("RGBA", size, tuple(round(255*c) for c in (red, green, blue)))
        light.putalpha(falloff.transform(size, Image.Transform.EXTENT, uv, Image.Resampling.BILINEAR))
        pieces.append((box, light))
    if not pieces or peak is None:
        raise ValueError("Missing ChocolateBars glow geometry or pulse")
    left = min(box[0] for box, _ in pieces)
    top = min(box[1] for box, _ in pieces)
    width = max(box[2] for box, _ in pieces) - left
    height = max(box[3] for box, _ in pieces) - top
    image = Image.new("RGBA", (width, height))
    for (x, y, _, _), light in pieces:
        image.alpha_composite(light, (x-left, y-top))
    return image, (left, top, width, height, peak, low, half_period)


def snap_with_glow(film, image, geometry):
    # The transition bands are sampled from the editorial master. Apply the
    # same cue there, including the outgoing hold at the Tartarus cut.
    original_snap = film.snap
    left, top, width, height, peak, low, half_period = geometry

    def snap(beat):
        t = beat - 24
        active, prior, remaining = film.focus(t)
        unit, origins, _, _ = film.dock_layout(t)
        sprite = film.sprite

        def draw(canvas, name, x, y, w, angle=0, shadow=False):
            if name.startswith("dock-"):
                name = name[:-1] + "1"  # Full-color plate, with focus drawn separately.
            elif name == "foil-tab":
                ox, oy = (film.mix(origins[active][axis], origins[prior][axis], remaining) for axis in (0, 1))
                glow = image.resize((film.px(width*unit), film.px(height*unit)), film.L)
                strength = low + (peak-low) * (.5 + .5*cos(t*60/128*pi/half_period))
                mask = glow.getchannel("A").point(lambda a: round(a*strength))
                canvas.paste(glow, (film.px(ox+left*unit), film.px(oy+top*unit)), mask)
            sprite(canvas, name, x, y, w, angle, shadow)

        with patch.object(film, "sprite", draw):
            return original_snap(beat)
    return snap


def mapping_focus(film):
    # Start after the F drop, then quote the first two Shift presses in the
    # snap choreography exactly. Both scenes are on the same 128 bpm clock.
    first_press = film.FOCUS[1][0]
    return [(0, 0)] + [(6 + at - first_press, layer) for at, layer in film.FOCUS[1:5]]


def mapping_with_handoffs(film, cues):
    def mapping(beat):
        t = beat - 12
        frame = round(beat * film.FPS * 60/128)
        cue = max(i for i, (at, _) in enumerate(cues) if t >= at)
        at, shifted = cues[cue]
        image = film.backdrop(1).copy()
        ink = "#173f3c"
        film.bug(image, ink)
        title = (("Drop it", "on F."), ("Hold Shift.", "Press F."), ("One key.", "Two heals."))[min(cue, 2)]
        title_at = cues[min(cue, 2)][0]
        bump = 8 * (1 - film.out((t-title_at) / .55)) if cue else 0
        for row, text in enumerate(title):
            film.txt(image, 62, 241+85*row+bump, text, "display", 82, ink, "lm", 900, 437)
        key, spell, icon = ("SHIFT + F", "Healing Touch", "healing-touch") if shifted else ("F", "Rejuvenation", "rejuvenation")
        film.txt(image, 65, 408, key, "label", 25, "#326f62", "lm")
        film.line(image, [(65,432), (398,432)], "#8ab8a0", 2)
        film.sprite(image, icon, 89, 471, 44)
        film.txt(image, 128, 470, spell, "sans", 32, ink, "lm", 720, 303)
        board = "base-empty" if frame < MAP_DROP else "shift-heal" if shifted else "base-heal"
        film.sprite(image, board, 899, 380, 549, 0, True)
        rel_x, rel_y = film.M[board]
        width, height = film.art(board).size
        tx, ty = 899 + 549*(rel_x-.5), 380 + 549*height/width*(rel_y-.5)
        if MAP_DRAG_START <= frame < MAP_DROP:
            q = film.smooth((frame-MAP_DRAG_START)/(MAP_DROP-MAP_DRAG_START))
            x, y = film.mix(95, tx, q), film.mix(471, ty, q)-94*sin(pi*q)
            film.sprite(image, "rejuvenation", x, y, 49, 0, True)
            film.cursor(image, x+12, y+10, True)
        elif MAP_DROP <= frame < MAP_CURSOR_END:
            q = film.smooth((frame-MAP_DROP)/(MAP_CURSOR_END-MAP_DROP))
            film.cursor(image, tx+15+20*q, ty+13+24*q, True)
        age = t-at if cue else (frame-MAP_DROP)/(film.FPS * 60/128)
        film.raymarks(image, tx, ty, age/.78, "#fff4b9", 34)
        film.glints(image, t, [(1202,151,13), (625,564,11), (1109,647,10)], "#effbd9")
        return image
    return mapping
