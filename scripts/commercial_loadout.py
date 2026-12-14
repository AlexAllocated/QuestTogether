"""The druid's keyboard in the ChocolateBars commercial, across every product shot."""
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

from PIL import Image


# Slots on the right of Base appear only when the whole keyboard is on screen.
# Key F remains available for the on-camera drop, then inherits everywhere until
# the Bear Form demonstration overrides it. A repeated physical key on another
# layer is intentional, while each distinct action has just one home.
SPELLS = {
    "Base": {
        "1": (5176, "Wrath"), "2": (8921, "Moonfire"), "3": (2912, "Starfire"),
        "4": (770, "Faerie Fire"), "Q": (339, "Entangling Roots"),
        "E": (16914, "Hurricane"), "R": (5211, "Bash"), "F": (774, "Rejuvenation"),
        "G": (6795, "Growl"), "C": (779, "Swipe"), "V": (99, "Demoralizing Roar"),
        "6": (2908, "Soothe Animal"), "Y": (2637, "Hibernate"), "I": (1066, "Aquatic Form"),
        "J": (5225, "Track Humanoids"),
    },
    "Shift": {
        "1": (8936, "Regrowth"), "2": (740, "Tranquility"), "4": (20484, "Rebirth"),
        "Q": (1126, "Mark of the Wild"), "E": (467, "Thorns"), "F": (5185, "Healing Touch"),
        "T": (29166, "Innervate"), "A": (2782, "Remove Curse"), "D": (2893, "Abolish Poison"),
        "X": (22812, "Barkskin"),
    },
    "Ctrl": {
        "1": (768, "Cat Form"), "3": (5487, "Bear Form"), "5": (783, "Travel Form"),
        "W": (1850, "Dash"), "R": (5215, "Prowl"), "S": (5221, "Shred"),
        "F": (1822, "Rake"), "G": (1079, "Rip"), "Z": (22568, "Ferocious Bite"),
    },
}
ITEMS = {"Alt": {
    "1": (13446, "Major Healing Potion"), "2": (13444, "Major Mana Potion"),
    "4": (14530, "Heavy Runecloth Bandage"), "Q": (6948, "Hearthstone"),
    "E": (159, "Refreshing Spring Water"), "T": (13931, "Nightfin Soup"),
    "F": (5634, "Free Action Potion"), "X": (12662, "Demonic Rune"),
    "B": (17026, "Wild Thornroot"),
}}
BEAR_F = (6807, "Maul")
MOVEMENT = {"W": ("Directions", 0), "A": ("Directions", 6),
            "S": ("Directions", 4), "D": ("Directions", 2)}


def retrieve(url):
    with urlopen(Request(url, headers={"User-Agent": "QuestTogether commercial art"}), timeout=15) as reply:
        return reply.read()


def load_icons(cache):
    """Cache original game icons in the art workspace, away from the addon package."""
    cache = Path(cache)
    cache.mkdir(parents=True, exist_ok=True)
    entries = [(kind, layer, key, ident, name)
               for kind, table in (("spell", SPELLS), ("item", ITEMS), ("spell", {"Bear": {"F": BEAR_F}}))
               for layer, slots in table.items() for key, (ident, name) in slots.items()]
    if len({(kind, ident) for kind, _, _, ident, _ in entries}) != len(entries):
        raise ValueError("Two bindings reference the same action")

    def fetch(entry):
        kind, layer, key, ident, name = entry
        path = cache / f"{kind}-{ident}.json"
        if not path.exists():
            reply = json.loads(retrieve(f"https://nether.wowhead.com/classic/tooltip/{kind}/{ident}"))
            path.write_text(json.dumps({k: reply[k] for k in ("name", "icon")}))
        info = json.loads(path.read_text())
        if info["name"].casefold() != name.casefold():
            raise ValueError((ident, name, info["name"]))
        icon = cache / (info["icon"] + ".jpg")
        if not icon.exists():
            try:
                blob = retrieve(f"https://render.worldofwarcraft.com/us/icons/56/{info['icon']}.jpg")
            except HTTPError as error:
                if error.code not in (403, 404):
                    raise
                blob = retrieve(f"https://wow.zamimg.com/images/wow/icons/large/{info['icon']}.jpg")
            with Image.open(BytesIO(blob)) as check:
                if check.size != (56, 56):
                    raise ValueError((name, check.size))
            icon.write_bytes(blob)
        with Image.open(icon) as source:
            return layer, key, name, source.convert("RGBA")

    result, seen = {}, {}
    with ThreadPoolExecutor(max_workers=6) as pool:
        for layer, key, name, image in pool.map(fetch, entries):
            stamp = sha256(image.tobytes()).digest()
            if stamp in seen:
                raise ValueError(f"{name} shares its artwork with {seen[stamp]}")
            seen[stamp] = name
            result.setdefault(layer, {})[key] = image
    result["Base"].update(MOVEMENT, B=("Bindings", 11), M=("Bindings", 8))
    return result
