"""Compose the two refill insertions around a single stationary-mapped thumb pack."""
from math import cos, pi
from unittest.mock import patch

from build_commercial_art import array
from commercial_flavors import scene_rows
from commercial_unwrap import PAD_END, PAD_START, SCALE

PAD_EXTRA = 56            # One 128 BPM measure, rounded to video frames.
SHIFT_SEAT, CTRL_SEAT = 84, 110
PAD_POINTER = CTRL_SEAT + 1
PAD_LAST = 704 - PAD_START + PAD_EXTRA - 1


def progress(tick, start, end):
    t = min(1, max(0, (tick-start)/(end-start)))
    return (1-cos(pi*t))/2


def build_docks(checkout, reveal):
    import render
    data = scene_rows(checkout, "device-tours/scene.lua", "tartarus", "pistachio", "single")
    rows = data[1:data.index("revealing")]
    split = next(i for i,row in enumerate(rows) if row.startswith("printStyle\tThumb\t"))
    width = float(rows[split].split("\t")[2])
    surfaces = [r.split("\t") for r in rows if r.startswith("art\t")]
    right = max(float(p[2])+float(p[4]) for p in surfaces)
    bottom = max(float(p[3])+float(p[5]) for p in surfaces)
    top = min(float(r.split("\t")[2]) for r in rows if r.startswith("stock\t"))
    thumb_key = next(r.split("\t") for r in rows if r.startswith("key\tpistachio\t1\t20\t"))
    thumb_x = float(thumb_key[4]) - width
    assets = {}
    def cut(im, origins, l, r):
        x, y = origins
        box = (round(l*SCALE)-x, round(top*SCALE)-y, round(r*SCALE)-x, round(bottom*SCALE)-y)
        return im.crop(box)
    mappings = (render.paint.base, render.paint.shift, {
        "1":render.paint.spell["G"], "3":render.paint.spell["E"], "Q":render.paint.spell["F"],
        "T":render.paint.spell["1"], "D":render.paint.spell["R"], "V":render.paint.spell["Q"]})
    for number, (title, mapping) in enumerate(zip(("Base","Shift","Ctrl"), mappings), 1):
        labelled = [row.replace("\tBase\t", "\t"+title+"\t") for row in rows[:split]]
        labelled = [r.replace("\t1\t", f"\t{number}\t", 1) if r.startswith("key\t") else r for r in labelled]
        with patch.object(render.paint, "base", mapping):
            for suffix in ("End", "Middle"):
                if title == "Ctrl" and suffix == "Middle":
                    continue
                capped = [r for r in labelled if suffix == "End" or r.split("\t",1)[0] not in {"lock","gear","candy"}]
                im, origin = render.render_plate(capped, "tartarus")
                assets["pad"+title+suffix] = cut(im, origin, 0, width)
    thumb, origin = render.render_plate(rows[split:], "tartarus")
    assets["padThumb"] = cut(thumb, origin, width, right)

    closed, x, y = reveal.sealed[0]
    initial_scale = 616 / (closed.width/SCALE)
    start_left = 912 - (x + closed.width/SCALE/2) * initial_scale
    start_top = 365 + (top-y-closed.height/SCALE/2) * initial_scale
    center_y = start_top + (bottom-top)*initial_scale/2
    track = []
    for tick in range(PAD_END, PAD_LAST+1):
        s, c = progress(tick,62,SHIFT_SEAT), progress(tick,88,CTRL_SEAT)
        lift, drop = progress(tick,65,SHIFT_SEAT), progress(tick,92,CTRL_SEAT)
        scale = initial_scale+(1.22-initial_scale)*s+(.98-1.22)*c
        left = start_left+(536-start_left)*s+(449-536)*c
        key_w, thumb_w, h = width*scale, (right-width)*scale, (bottom-top)*scale
        y = center_y-h/2
        thumb_left = left + key_w*(1+s+c)
        end = 3 if tick >= 92 else 2 if tick >= 65 else 1
        track.append((end,left,y,key_w,h,thumb_left,thumb_w,
                      y+110*(1-lift), progress(tick,65,74),
                      y-95*(1-drop), progress(tick,92,100)))
    final=track[-1]
    tip=(final[5]+thumb_x*.98, final[2]+final[4]+2)
    lines = [
        f"\tpadDocks = {{ extra = {PAD_EXTRA}, start = {PAD_END}, pointer = {PAD_POINTER},",
        "\t\ttip = "+array(tip)+",",
        "\t\ttrack = {"+",\n".join(array(row) for row in track)+"},",
        "\t},",
    ]
    return assets, track, tip, lines


def members(pose):
    end,x,y,w,h,tx,tw,sy,sa,cy,ca = pose
    return (
        ("padBaseEnd" if end==1 else "padBaseMiddle", x, y, w, h, 1),
        ("padShiftEnd" if end==2 else "padShiftMiddle", x+w, sy, w, h, sa),
        ("padCtrlEnd", x+2*w, cy, w, h, ca),
        ("padThumb", tx, y, tw, h, 1),
    )


def tartarus_shot(film, reveal, docks):
    assets, track, tip, _ = docks
    # The wipes sample the sealed entrance and the fully exposed outgoing hold.
    # Between those cuts WoW animates the native pieces over the same layout.
    original_art = film.art
    products = {"tartarus": reveal.bare, "tartarus-sealed": reveal.sealed[0][0], **assets}
    film.art = lambda name: products[name] if name in products else original_art(name)
    film.res.cache_clear()

    def pad(beat):
        t = beat - 44
        tick = round(beat * film.FPS * 60/128) - PAD_START
        if beat >= 50 - .03:  # Outgoing held pose sampled by the editorial wipe.
            tick += PAD_EXTRA
        image = film.backdrop(3).copy()
        ink = "#fff1d2"
        film.bug(image, ink)
        for j, line in enumerate(("On a", "Tartarus?")):
            film.txt(image, 61, 236+j*84, line, "display", 83, ink, "lm", 900, 415)
        film.txt(image, 64, 426, "One thumb pack.", "sans", 33, ink, "lm", 700, 410)
        film.txt(image, 64, 468, "The same controls on every layer.", "sans", 23, "#eecbc9", "lm", 550, 420)
        if tick < PAD_END:
            film.sprite(image, "tartarus-sealed", 912+37*(1-film.out(t/.8)),365,616)
        else:
            pose = track[min(tick-PAD_END,len(track)-1)]
            for key, x, y, w, h, alpha in members(pose):
                if alpha > 0:
                    im = assets[key].resize((film.px(w),film.px(h)),film.L)
                    mask = im.getchannel("A").point(lambda p:round(alpha*p))
                    image.paste(im,(film.px(x),film.px(y)),mask)
        q = film.out((tick-PAD_POINTER)/9)
        if q > 0:
            tx, ty = tip
            end = (tx, ty+25*min(1, 2*q))
            film.line(image, [(tx, ty), end], ink, 2)
            if q > .5:
                film.line(image, [end,(tx-31*(q*2-1),ty+25+26*(q*2-1))], ink, 2)
            if q >= .85:
                film.txt(image,tx-41,ty+54,"THUMB PACK","label",20,ink,"rm")
        film.glints(image,t,[(670,180,13),(1190,158,22),(751,570,12)],"#fbd7b7")
        return image
    return pad
