"""Picture poses and foley hits on the new score's quarter-note clock."""
from bisect import bisect_right
from math import ceil, floor

BPM = 120
BEAT = 60 / BPM
INTRO = .750
# Source pose indices are the artwork coordinates used by NewsCommercial.draw.
# They never determine how long a musical phrase lasts.
def old_beat(value):
    return ceil(value * 30 * 60 / 128)

def snap(value):
    return 112 + old_beat(24 + value)

def flavor(value):
    return 168 + old_beat(value)

CUES = (
    (0, 0, "milk"), (2, 43, "tear"), (5, 91, "break"),
    (8, 169, "mapping"), (8.75, 177, "tear"), (10.75, 207, "peeled"),
    (11.5, 213, "drag"), (13, 239, "drop"),
    (14.5, old_beat(18), "shift"), (16.5, old_beat(20.4), "base"),
    (17.75, old_beat(22.19), "shift"), (18.75, old_beat(23.19), "base"),
    (20, 338, "buttercups"), (21, 376, "tear"), (24, 425, "break"),
    (25, 450, "peeled"), (26.5, snap(2.58), "join"),
    (27.5, snap(3.77), "shift"), (29.5, snap(6.17), "base"),
    (30.75, snap(7.96), "shift"), (31.75, snap(8.96), "base"),
    (34, snap(11.62), "join"), (35.5, snap(13.82), "join"),
    (36.5, snap(15.18), "shift"), (37.75, snap(16.99), "ctrl"),
    (38.5, snap(18.22), "alt"), (39.25, snap(19.03), "base"),
    (40, 731, "pistachio"), (41, 745, "tear"), (43, 775, "break"),
    (44.25, 791, "peeled"), (46, 815, "join"), (48, 841, "join"),
    (52, flavor(50), "swipe"), (54, flavor(52.54), "swipe"),
    (56, flavor(54.86), "swipe"), (58, flavor(56.95), "swipe"),
    (60, flavor(59.3), "swipe"), (68, 1104, "end"),
)
DURATION = INTRO + CUES[-1][0] * BEAT
TIMES = tuple(INTRO + beat * BEAT for beat, _, _ in CUES)
assert all(a[0] < b[0] and a[1] < b[1] for a,b in zip(CUES, CUES[1:]))

def picture_frame(seconds):
    if seconds < INTRO:
        return -1
    i = min(len(CUES)-2, bisect_right(TIMES, seconds)-1)
    q = (seconds-TIMES[i])/(TIMES[i+1]-TIMES[i])
    return min(1103, floor(CUES[i][1] + q*(CUES[i+1][1]-CUES[i][1])))
