"""Check QT text against decoded interior artwork and stacked UI tints.

Run with Python, Pillow and Lua 5.1. Pass --dialogue-ui /path/to/DialogueUI to
include the optional addon's two parchment textures. Samples rendered color
values on interior artwork, plus the tracker heading over contrasting scenes.
Does not measure font rasterization or guarantee readability at low opacity.
"""
import argparse
import subprocess
from itertools import combinations
from math import dist
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
MEDIA = ROOT / "Media"
TIERS = ("trivial", "standard", "difficult", "verydifficult", "impossible")
# Ask the addon for the final colors, including its hue-preserving treatment of
# arbitrary difficulty and class colors. No WoW globals or saved data needed.
PALETTES = r"""
local ns, a = {}, {API={}}
QuestTogether = a
assert(loadfile("UI/Themes/ChocolateBarsThemes.lua"))("QuestTogether", ns)
assert(loadfile("UI/Themes/WindowTheme.lua"))("QuestTogether", ns)
assert(loadfile("UI/Components/QuestProgressStyle.lua"))()
function a:GetOption(key) return self[key] end
function a:GetClassColorCode(code) return "|cff" .. code end
local function show(id)
    local t = a:GetScrollWindowTheme()
    local function emit(kind, rgb)
        print(id, t.dark and 1 or 0, t.cell or -1, kind, unpack(rgb))
    end
    for _, k in ipairs({"heading","body","muted","unreached","tint","focusTint","rowTint"}) do emit(k,t[k]) end
    for k,v in pairs(t.status) do emit(k,v) end
    local edge = t.dark and "ffffff" or "000000"
    emit("classFill", {a:GetWindowClassFill(edge, t.dark)})
    for _,code in ipairs({"ffffff","000000","0070de","ff7d0a","fff569","f58cba","00ff98","c41f3b",
                          "a330c9","33937f","abd473","3fc7eb","8788ee","c79c6e"}) do
        emit(code, {a:GetWindowClassTextColor(code)})
    end
    emit("connector", t.connector)
    if t.cell then
        emit("art_scene", t.scene)
        emit("art_mark", t.mark)
    end
    emit("levelInk", t.levelInk)
    for _,pct in ipairs({65,75,90,100}) do
        local color, back, alpha = a:GetQuestTrackerHeadingStyle(t, pct/100)
        emit("hud_ink"..pct, color)
        emit("hud_fill"..pct, {back[1], back[2], back[3], alpha})
    end
    -- Use the client's real QuestDifficultyColors, including its orange and gold.
    for _,v in ipairs({{"trivial",.5,.5,.5},{"standard",.25,.75,.25},{"difficult",1,.82,0},
                      {"verydifficult",1,.5,.25},{"impossible",1,.1,.1}}) do
        local ink, fill = a:GetWindowQuestDifficulty({r=v[2],g=v[3],b=v[4]},t)
        assert(ink == t.difficulty[v[1]] and fill)
        emit("quest_" .. v[1], ink)
        emit("level_" .. v[1], fill)
    end
    local function region()
        local function noop() end
        return {SetWidth=noop, ClearAllPoints=noop, SetPoint=noop, Show=noop,
                SetColorTexture=function(self,...) self.color={...} end}
    end
    local row = {progressTrack=region(), progressFill=region()}
    for _,done in ipairs({false,true}) do
        a.QuestProgressStyle.LayoutProgressBar(row, {complete=done,fraction=.5}, t.dark, 0,0,100)
        emit("bar_track", row.progressTrack.color)
        emit(done and "bar_done" or "bar_active", row.progressFill.color)
    end
    for _,rgb in ipairs({{1,0,0},{1,.5,0},{1,1,0},{0,1,0},{.5,.5,.5}}) do
        emit(table.concat(rgb, ","), {a:GetWindowTextColor(unpack(rgb))})
    end
end
show("QT_Dark")
a.lightMode = true
show("QT_Light")
a.useDialogueUITheme = true
for n=1,2 do
    a.API.GetDialogueUITheme = function() return n end
    show(n==1 and "Theme_Brown" or "Theme_Dark")
end
a.useDialogueUITheme, a.useChocolateBarsTheme = false, true
for id in pairs(ns.chocolateBarsThemes) do
    a.API.GetChocolateBarsFlavor = function() return id end
    show(id)
end
"""


def palettes():
    text = subprocess.check_output(["lua5.1", "-"], cwd=ROOT, text=True, input=PALETTES)
    themes = {}
    for line in text.splitlines():
        key, dark, cell, role, *values = line.split()
        themes.setdefault((key, dark == "1", int(cell)), {})[role] = tuple(map(float, values))
    return themes


def linear(v):
    return v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4


def luminance(rgb):
    return sum(linear(c) * w for c, w in zip(rgb, (.2126, .7152, .0722)))


def colors(image, tint=(1, 1, 1)):
    for _, pixel in image.convert("RGB").getcolors(image.width * image.height):
        yield tuple(c / 255 * scale for c, scale in zip(pixel, tint))


def blend(base, overlay, alpha):
    return tuple(x + (y - x) * alpha for x, y in zip(base, overlay))


def check_prints(atlas, themes):
    """Check the actual Lua UVs against the compressed file WoW will load."""
    if atlas.size != (2048, 2048):
        raise ValueError("Unexpected ChocolateBars atlas dimensions")
    # Check intersections, including the final frame row. A newly added
    # flavor must never overwrite a neighbor's footer or illustration.
    occupied = {}

    def reserve(label, box):
        x, y, right, bottom = box
        if min(box) < 0 or max(box) > atlas.width or any(edge % 4 for edge in box):
            raise ValueError(f"{label} outside atlas or not DXT-aligned: {box}")
        for other, (ox, oy, r, b) in occupied.items():
            if x < r and y < b and ox < right and oy < bottom:
                raise ValueError(f"{label} overlaps {other}")
        occupied[label] = box

    for (key, _, cell), theme in themes.items():
        if cell < 0:
            continue
        x, y = cell % 8 * 256, cell // 8 * 256
        reserve(key, (x, y, x + 256, y + 256))
        for role, size in (("art_scene", (336, 168)), ("art_mark", (192, 48))):
            left, right, top, bottom = (int(v * 2048) for v in theme[role])
            box = (left, top, right + 1, bottom + 1)
            reserve(f"{key} {role}", box)
            alpha = atlas.crop(box).getchannel("A")
            # Ignore tiny antialiasing values when checking for bleed at edges.
            edges = alpha.point(lambda v: 255 if v > 24 else 0).getbbox()
            if alpha.size != size or not edges or min(edges[:2]) < 1 or any(
                edge >= limit for edge, limit in zip(edges[2:], size)
            ):
                raise ValueError(f"{key} {role} is missing, clipped or the wrong size")


def artwork(key, cell, theme, atlas, dialogue_ui):
    if cell >= 0:
        x, y = cell % 8 * 256, cell // 8 * 256
        # Illustrations now have a reserved area. Sample the entire usable
        # width, including the header gradient, body shading and side folds.
        return (colors(atlas.crop((x+48, y+27, x+208, y+74))),
                colors(atlas.crop((x+33, y+96, x+223, y+205))))
    if key.startswith("QT_"):
        paper = Image.open(MEDIA / "QuestCompareScroll.tga").crop((43, 39, 980, 468))
        return colors(paper, theme["tint"]), colors(paper, theme["tint"])
    paper = Image.open(dialogue_ui / "Art" / key / "Parchment.png")
    return colors(paper.crop((232, 180, 776, 220))), colors(paper.crop((227, 225, 797, 944)))


def tracker_heading(key, cell, theme, atlas, dialogue_ui, dark):
    # The compact two-line heading can span the right flourish and bottom
    # seam, well outside the flat area used for a large window's title.
    if cell >= 0:
        x, y = cell % 8 * 256, cell // 8 * 256
        pixels = colors(atlas.crop((x+33, y+36, x+223, y+101)))
    elif key.startswith("QT_"):
        pixels = [theme["tint"] if dark else (.94, .88, .73)]
    else:
        image = Image.open(dialogue_ui / "Art" / key / "Parchment.png")
        pixels = colors(image.crop((160, 160, 864, 228)))
    # The worst scene is white behind dark art, black behind light art.
    world = (1, 1, 1) if dark else (0, 0, 0)
    result = float("inf")
    stock = list(pixels)
    for pct in (65, 75, 90, 100):
        ink = luminance(theme[f"hud_ink{pct}"])
        backing = theme[f"hud_fill{pct}"]
        for rgb in stock:
            surface = blend(blend(world, rgb, pct/100), backing, backing[3])
            result = min(result, ratio(ink, luminance(surface)))
    return result


def oklab(rgb):
    """Perceptual separation, independent of contrast against the background."""
    r, g, b = map(linear, rgb)
    l = (.4122214708*r + .5363325363*g + .0514459929*b) ** (1/3)
    m = (.2119034982*r + .6806995451*g + .1073969566*b) ** (1/3)
    s = (.0883024619*r + .2817188376*g + .6299787005*b) ** (1/3)
    return (.2104542553*l + .793617785*m - .0040720468*s,
            1.9779984951*l - 2.428592205*m + .4505937099*s,
            .0259040371*l + .7827717662*m - .808675766*s)


def separation(theme, prefix, roles=TIERS):
    colors = [oklab(theme[prefix + tier]) for tier in roles]
    return min(dist(a, b) for a, b in combinations(colors, 2))


def ratio(a, b):
    return (max(a, b) + .05) / (min(a, b) + .05)


def measure(theme, dark, title, body, *, plain=False):
    # The level is solid and only the title column uses quest colors. Other
    # text also appears in class-tinted columns and on the title artwork.
    extreme = min if dark else max
    ink = extreme(luminance(v) for k, v in theme.items()
                  if k not in {"rowTint", "focusTint", "classFill", "tint", "levelInk", "connector"}
                  and not k.startswith(("bar_", "quest_", "level_", "hud_", "art_")))
    quest = extreme(luminance(theme["quest_" + k]) for k in TIERS)
    connector = luminance(theme["connector"])
    edge = luminance(theme["levelInk"])
    digits = min(ratio(edge, luminance(theme["level_" + k])) for k in TIERS)
    text = min(ratio(ink, luminance(rgb)) for rgb in title)
    titles = accents = progress = float("inf")
    fill, focus = theme["classFill"], theme["focusTint"]
    base = (0, 0, 0) if dark else (1, 1, 1)
    paper = (.10, .12, .15) if dark else (1, .94, .79)
    opposed = (1, 1, 1) if dark else (0, 0, 0)
    hud_tint = theme["tint"] if dark else (.94, .88, .73)
    bar_ink = [luminance(theme[k]) for k in ("bar_active", "bar_done") if theme[k][3] == 1]
    assert len(bar_ink) == 2, "expected opaque progress fills"

    def selected(rgb):
        return blend(blend(rgb, focus, .22), focus, .24)

    for bg in body:
        row = blend(bg, theme["rowTint"], .02)
        cell = blend(row, fill, .24)
        header = blend(blend(bg, fill, .30), fill, .46)
        for rgb in (bg, cell, selected(cell), header, blend(bg, base, .075),  # wizard
                    blend(bg, base, .16), blend(bg, focus, .32)):  # history, notice
            text = min(text, ratio(ink, luminance(rgb)))
        expanded = blend(bg, paper, .60 if dark else .35)
        for surface in (row, blend(bg, theme["rowTint"], .14),
                        blend(bg, theme["rowTint"], .32), blend(expanded, theme["rowTint"], .26)):
            for rgb in (surface, selected(surface)):
                y = luminance(rgb)
                titles = min(titles, ratio(quest, y))
                accents = min(accents, ratio(connector, y), ratio(luminance(blend(rgb, theme["connector"], .85)), y))
        # PQL details rest on solid stock. The tracker also needs to work
        # over bright skies and dark caves at its default and nearby opacities.
        alpha = .98 if dark else .85
        detail = blend(blend(bg, paper, alpha), fill, .08)
        surfaces = [detail, selected(detail)]
        for opacity in (.65, .75, .90, 1):
            stock = blend(opposed, hud_tint if plain else bg, opacity)
            surfaces.append(blend(blend(stock, paper, alpha * opacity), fill, .08))
        for surface in surfaces:
            track = luminance(blend(surface, theme["bar_track"], theme["bar_track"][3]))
            progress = min(progress, ratio(bar_ink[0], track), ratio(bar_ink[1], track))
            text = min(text, ratio(ink, luminance(surface)))
    return dict(text=text, titles=titles, digits=digits, accents=accents, bars=progress,
                titleGap=separation(theme, "quest_"), levelGap=separation(theme, "level_"),
                statusGap=separation(theme, "", ("Have", "Missing", "Ready", "Unavailable", "Unknown")))


# OKLab distances are QT regression thresholds, not accessibility standards.
LIMITS = dict(text=4.5, titles=4.5, digits=4.5, accents=3, bars=3, tracker=4.5,
              titleGap=.06, levelGap=.13, statusGap=.06)


def check(dialogue_ui, chocolatebars=None):
    atlas = Image.open(MEDIA / "ChocolateBarsWindows.blp").convert("RGBA")
    themes = palettes()
    if chocolatebars:
        from build_chocolatebars_themes import catalog
        expected = {row[0]: i for i, row in enumerate(catalog(chocolatebars))}
        actual = {key: cell for key, _, cell in themes if cell >= 0}
        if actual != expected:
            changed = sorted(k for k in expected.keys() | actual.keys() if expected.get(k) != actual.get(k))
            raise SystemExit(f"Rebuild ChocolateBars themes for: {', '.join(changed)}")
    check_prints(atlas, themes)
    checked, failures = [], []
    print(f"{'theme':<22}" + "".join(f"{k:>10}" for k in LIMITS))
    for (key, dark, cell), theme in sorted(themes.items()):
        if key.startswith("Theme_") and not dialogue_ui:
            print(f"{key} skipped (supply --dialogue-ui)")
            continue
        scores = measure(theme, dark, *artwork(key, cell, theme, atlas, dialogue_ui), plain=key.startswith("QT_"))
        scores["tracker"] = tracker_heading(key, cell, theme, atlas, dialogue_ui, dark)
        checked.append(scores)
        print(f"{key:<22}" + "".join(f"{scores[k]:10.3f}" for k in LIMITS))
        for k, floor in LIMITS.items():
            if scores[k] < floor:
                failures.append(f"{key} {k} {scores[k]:.3f} < {floor}")
    if len(checked) < (30 if dialogue_ui else 28):
        raise SystemExit("Missing themes")
    if failures:
        raise SystemExit("\n".join(failures))
    print(f"{len(checked)} themes passed. Lowest sampled text ratio "
          f"{min(min(row[k] for k in ('text', 'titles', 'digits', 'tracker')) for row in checked):.2f}:1")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dialogue-ui", type=Path)
    parser.add_argument("--chocolatebars", type=Path, help="Compare packed flavors with a ChocolateBars checkout")
    args = parser.parse_args()
    check(args.dialogue_ui, args.chocolatebars)
