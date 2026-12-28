"""Check QT text against decoded interior artwork and stacked UI tints.

Run with Python, Pillow and Lua 5.1. Pass --dialogue-ui /path/to/DialogueUI to
include the optional addon's two parchment textures. This measures opaque text
surfaces, not decorative trim, font rasterization or the world behind a HUD.
"""
import argparse
import subprocess
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
MEDIA = ROOT / "Media"
# Ask the addon for the final colors, including its hue-preserving treatment of
# arbitrary difficulty and class colors. No WoW globals or saved data needed.
PALETTES = r"""
local ns, a = {}, {API={}}
QuestTogether = a
assert(loadfile("UI/Themes/ChocolateBarsThemes.lua"))("QuestTogether", ns)
assert(loadfile("UI/Themes/WindowTheme.lua"))("QuestTogether", ns)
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
    for _,code in ipairs({"ffffff","000000","0070de","ff7d0a","fff569","f58cba","00ff98","c41f3b"}) do
        emit(code, {a:GetWindowClassTextColor(code)})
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


def luminance(rgb):
    def linear(v):
        return v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4
    return sum(linear(c) * w for c, w in zip(rgb, (.2126, .7152, .0722)))


def colors(image, tint=(1, 1, 1)):
    for _, pixel in image.convert("RGB").getcolors(image.width * image.height):
        yield tuple(c / 255 * scale for c, scale in zip(pixel, tint))


def blend(base, overlay, alpha):
    return tuple(x + (y - x) * alpha for x, y in zip(base, overlay))


def artwork(key, cell, theme, atlas, dialogue_ui):
    if cell >= 0:
        x, y = cell % 8 * 256, cell // 8 * 256
        # The print in the lower half of the sheet overlays the center stock.
        stock = Image.new("RGBA", (256, 160), atlas.getpixel((x + 128, y + 125)))
        stock.alpha_composite(atlas.crop((x, y + 1024, x + 256, y + 1184)))
        return colors(atlas.crop((x+45, y+21, x+174, y+49))), colors(stock)
    if key.startswith("QT_"):
        paper = Image.open(MEDIA / "QuestCompareScroll.tga").crop((43, 39, 980, 468))
        return colors(paper, theme["tint"]), colors(paper, theme["tint"])
    paper = Image.open(dialogue_ui / "Art" / key / "Parchment.png")
    return colors(paper.crop((232, 180, 776, 220))), colors(paper.crop((227, 225, 797, 944)))


def check(dialogue_ui):
    atlas = Image.open(MEDIA / "ChocolateBarsWindows.blp").convert("RGBA")
    themes = palettes()
    checked = []
    for (key, dark, cell), theme in sorted(themes.items()):
        if key.startswith("Theme_") and not dialogue_ui:
            print(f"{key} skipped (supply --dialogue-ui)")
            continue
        title, body = artwork(key, cell, theme, atlas, dialogue_ui)
        low_ink = min if dark else max
        ink = low_ink(luminance(v) for k, v in theme.items()
                      if k not in {"rowTint", "focusTint", "classFill", "tint"})
        def contrast(rgb):
            light = luminance(rgb)
            return (ink + .05) / (light + .05) if dark else (light + .05) / (ink + .05)
        worst = min((contrast(rgb), "title") for rgb in title)
        for bg in body:
            # The wizard, history and dialog cards shade toward black on dark
            # stock and white on light stock. Check both resting and selected.
            base = (0, 0, 0) if dark else (1, 1, 1)
            fill = theme["classFill"]
            row = blend(blend(bg, theme["rowTint"], .02), fill, .24)
            selected = blend(blend(row, theme["focusTint"], .22), theme["focusTint"], .24)
            header = blend(blend(bg, fill, .30), fill, .46)
            for state, rgb in (("body", bg), ("hover", selected), ("column", header),
                               ("wizard", blend(bg, base, .20)), ("history", blend(bg, base, .16)),
                               ("notice", blend(bg, theme["focusTint"], .32))):
                worst = min(worst, (contrast(rgb), state))
        checked.append((worst[0], key, worst[1]))
        print(f"{key:<24} {worst[0]:.2f}:1  {worst[1]}")
    if len(checked) < 27 or min(checked)[0] < 4.5:
        raise SystemExit("Missing themes or contrast below 4.5:1")
    print(f"{len(checked)} themes passed. Lowest sampled ratio {min(checked)[0]:.2f}:1")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dialogue-ui", type=Path)
    check(parser.parse_args().dialogue_ui)
