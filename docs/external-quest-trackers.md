# External quest trackers

QuestTogether includes FlareUI support through `FlareUI_QuestTrackerAPI.GetRows`
and `IsActive`. Capability detection handles either addon load order and late
tracker activation; it does not compare client or addon version numbers.
Reference reviewed: [FlareUI's public API](https://github.com/malkkav/FlareUI/blob/555a5b87dd218ebb0ab48940ca4e033130e061df/API.md)
and its `Modules/ObjectiveTracker.lua` at the same commit.

Users keep the existing Party Objective Tracker display setting: hover replaces
the tracker's quest tooltip, focus shows the focused quest, and both combines
them. Hidden/focus-only modes leave the original tooltip visible. The focused
panel can snap to the active supported tracker. Party-focus rings and follower
chevrons use FlareUI's public button positions, beyond its quest item buttons.
Focus/item/voice buttons retain their own behavior. Clicking a QT party marker
still uses QT's existing follow confirmations and automatic-leader rules.

The adapter uses published rows for marker placement and reads the visible scroll
child for title/objective hover, including partially clipped rows and objectives
whose title has scrolled offscreen. It also recognizes FlareUI's secure click
proxy. Objective hover anchors POT to its quest title, not the indented text. It never hooks, replaces scripts, reparents, or
changes protected attributes on tracker frames. Native Blizzard tracking stays
available when the custom tracker is inactive. This does not automatically add
support for every tracker: other authors can register the contract below.

## Registration contract

The public entry points are:

- `QuestTogether_RegisterTracker(config)` returns a boolean.
- `QuestTogether_RefreshTracker(name)` requests a coalesced refresh; `name` is optional.
- `QuestTogether_UnregisterTracker(name)` removes the provider and its presentation.

These globals exist after QT loads. Register when **both** QT and your tracker
are ready: attempt registration at your initialization and again on QT's
`ADDON_LOADED`. A global function cannot exist before its defining addon loads.
Do not create or replace the `QuestTogether` table yourself. No hard dependency
is needed. Re-registering the same name replaces its configuration; stale row
references stop being eligible immediately.

```lua
QuestTogether_RegisterTracker({
    name = "MyTracker",
    isActive = function() return MyTracker:IsVisible() end, -- optional
    getQuestID = function(frame) return frame.questID end,
    getAnchor = function() return MyTracker end, -- optional focus-panel snapping
    getRows = function()
        return {
            {
                questID = 123,
                frame = MyTitleRow,
                frames = { MyObjectiveRow }, -- optional additional hover regions
                anchorFrame = MyTitleRow, -- optional shared tooltip anchor
                excludedFrames = { MyFocusButton, MyQuestItemButton },
                clipFrame = MyScrollFrame, -- optional visible viewport
                marker = { point = "TOPRIGHT", x = 900, y = 650, size = 22 },
            },
        }
    end,
})
-- After layout, scrolling, pool reuse, collapse or visibility changes:
QuestTogether_RefreshTracker("MyTracker")
```

`getRows` returns a dense array of visible, real quest rows. QT snapshots the
fields it uses; it never writes to your tables. Each `frame` and additional
`frames` entry must return the current quest ID from `getQuestID`. Resolve IDs
from current data because pooled frames can be reused before a refresh. The
callback must return nil for a released or unrelated frame. Only accessible,
visible frames with the matching current quest ID qualify. An optional
`getHoverFrame(mouseFrame)` can map a separate input proxy to its row; the result
must belong to a registered current row. Do not return the selected quest for
arbitrary mouse foci.

`anchorFrame` is optional and supplies a shared tooltip anchor, such as the
quest title for indented objectives. It must remain visible through its parents
and return the same current quest ID; stale/recycled anchors are ignored.

`marker` is optional. Its `x`, `y` describe a corner relative to UIParent's
BOTTOMLEFT, in UIParent coordinates. `point` is TOPRIGHT (grow left) or TOPLEFT
(grow right). `size` is the title/button height used for vertical alignment.
Leave room for your own controls before publishing that edge. QT draws its own
12-pixel markers outside it. Without `marker`, a provider gets hover support but
no party markers. Without `getAnchor`, it does not replace the native focused
panel's snap anchor.

Callbacks must be synchronous, quick, and observational. QT bounds providers
(16), rows per provider (256), and additional hover/exclusion frames per row
(64). It isolates callback failures in the debug log. Normal presentation ticks
also refresh rows, so missing a notification does not leave an indefinite cache.
Notifications are deferred to the next frame rather than laying out QT inside
your layout callback. Disable, profile, accessibility and focus-follow behavior
remain governed by ordinary QT settings, not provider-specific policies.

## Tooltip ownership

For automatic tooltip replacement, the visible `GameTooltip` must be owned by
a current row or one of its registered objective regions. Item tooltips and
unrelated owners are never suppressed. QT temporarily sets that tooltip's alpha
to zero while presenting POT, preserving the tracker's tooltip lifecycle and
contents. It restores the original alpha when leaving, disabling hover, changing
profiles, disabling QT, or losing the row. A later alpha change by another addon
is not overwritten. A secure post-hook on the shared tooltip's `Show` method updates POT before that
call is painted, including when the tooltip was already visible. The paced
update remains a fallback. Hidden/focus-only modes and solo hiding still apply;
unrelated tooltip owners immediately regain their alpha. QT does not run the tracker's hover/click handlers to rebuild
its tooltip, which could invoke secure click setup.

Trackers using a separate tooltip should keep it alongside POT until an explicit
ownership contract for that tooltip is added. Do not pass reward/item frames as
quest hover regions.

## Verification

Offline fixtures cover late loading, callbacks, pooled title/objective reuse,
secure proxies, button exclusion, occlusion, tooltip alpha restoration, provider
errors, visibility changes and both marker sides. They do not simulate the full
FlareUI layout engine or prove live taint behavior. In a client with FlareUI:

1. Hover a quest title and its objectives; confirm POT replaces only that quest's
   tooltip. Item and focus buttons must retain their actions and tooltips.
2. Scroll, collapse a zone, sort, resize and minimize the tracker; no old quest
   should retain a hover or party marker. Check controller selection if used.
3. Try Hidden, Focused Quest, Hovered Quest and Focus and Hover, then toggle QT
   off/on. FlareUI's tooltip must return whenever hover replacement is off.
4. Group with a QT player: check ring/chevron placement on either side of the
   screen, including quests with item buttons, and click a marker to follow.
5. Enter/leave combat and disable FlareUI's tracker; verify native fallback and
   existing focus-follow behavior.
