# QuestTogether — Changelog

<!-- Generated from canonical release notes; do not edit by hand. -->

[Other languages](changelogs/README.md)

## 10.14.4

New to QuestTogether? See how a party tracks quests together before you choose a preset.

### First time setup

- The QuestTogether introduction plays once on a fresh install. Close it to go straight to presets. If you already use QT, even on another character, it won’t play automatically.

### Watch again

- Open More Addons by Chev in settings and select QuestTogether. The catalog now fills the screen. Reduced Motion skips the gold opening and closing animation.

## 10.14.3

Check which quests use the items in your bags before you make room.

### Quest Item Cleanup

- Open /qt cleanup to see related quests and how many stacks need review. You can mute the notices that appear after a quest leaves your log.
- QT keeps active and unverified items out of cleanup. You must confirm each stack before deleting it.

### Commands and videos

- If another addon uses /qt, open settings with /questtogether instead.
- Browse QuestTogether, ChocolateBars and NoPoizen in one window. Watch both introductory videos without installing another addon.

## 10.14.2

Your quest windows now match Ice Cream Sandwich, and the Party Objective Tracker has more room below the title.

### ChocolateBars themes and tracker spacing

- With the ChocolateBars theme enabled, Ice Cream Sandwich now appears whether you pick it or roll it at random. Peanut Butter Cups gets matching silver trim.
- The tracker now leaves equal space above and below the objectives inside the wrapper. Objective text and progress bars also have even side margins.

## 10.14.1

QuestTogether and ChocolateBars now use the same video controls. Each addon still works on its own.

### Watching videos in game

- Type /qt promo to open the ChocolateBars commercial. Drag the timeline to revisit a scene or click CC to toggle subtitles.
- When a future update includes a video, open /qt notes and click the gold Play button above the latest notes. The video waits for you to press Play.

## 10.14.0

QuestTogether does less work in the background and can recover more reliably when party updates stop arriving.

### Keeping up with your party

- When both players update, QT can check several quests in one request. It still checks quests individually with players on older versions.
- The Party Quest Log and Party Objective Tracker now agree on when progress is out of date. Old counters can no longer override a newer quest status.
- QT spends less time checking messages that are waiting to go out. Saving settings without changing them keeps party sync running.

### Sounds and troubleshooting

- If you have sounds enabled, you can now hear the alert when a party member announces finding an item that starts a quest.
- If progress looks wrong, run /qt diagnostics before reloading. The report distinguishes old counters from missing ones, and QT can retry a lost delivery confirmation.

## 10.13.1

Setting up both addons for the first time? You’ll see one welcome window at a time.

### First-time setup

- With ChocolateBars 1.16.0 or later, choose your QuestTogether preset first. The ChocolateBars style picker opens afterward. Updating keeps your current settings.

## 10.13.0

ChocolateBars themes give your quests more room. Curious about the addon? You can preview it right in QuestTogether.

### A lighter touch for all 25 flavors

- Finer foil borders frame each window. Full-color scenes in Patch Notes and the Party Quest Log now appear only where there’s room, clear of text and buttons.
- With ChocolateBars enabled, choose ChocolateBars under Appearance & Accessibility to match your global flavor.

### Find both addons

- Open More Addons by Chev in settings to watch the ChocolateBars video or copy its CurseForge link. You can preview it without installing ChocolateBars.
- Look for the paired scrolls beside QuestTogether in WoW’s AddOn List. A gold checkmark seal identifies QuestTogether Tests.

## 10.12.0

QuestTogether does less work in the background, and quest difficulty is easier to spot in every theme. Your current settings carry over.

### Less background work

- QT checks party quest progress and outgoing messages when something changes or an update is due. It also reuses the quest tracker layout and skips repeated checks on minimap pins. CPU savings vary with your setup and what’s happening in game.
- If you notice a slowdown, run /qt diagnostics and choose the performance check. The report now includes anonymous measurements for individual features.

### Quest difficulty at a glance

- Known quest levels in the Party Quest Log now appear on colored badges. Gray, green, yellow, orange and red follow Blizzard’s difficulty ratings, including on visible quest chain steps. Titles use shades suited to your theme. A plus sign still means a group is recommended.
- Quest statuses and progress bars stand out more clearly. The Party Objective Tracker now gives its title a background that follows your opacity setting and disappears at zero opacity.

## 10.11.0

QuestTogether can now help you investigate a problem on your own or test a connection with your party.

### When someone stays on Loading

- Choose Troubleshoot from the QT button menu or type /qt diagnostics or /qt diag. Pick a topic or Check everything. For party sync, you can invite players with the updated addon. Anyone who accepts automatically sends anonymous test results back to you.
- If you get no reply, run the checks separately on each computer. Use Copy report to share results without character names or IDs. Nothing goes to the developer automatically.

### Readability and controller support

- Improved contrast in the Party Quest Log, tracker, patch notes and diagnostic wizard across QT, DialogueUI and all 25 ChocolateBars flavors.
- A blocked map pin action no longer switches off QT controller navigation. WoW may still report the blocked action.

## 10.10.8

The Party Quest Log can now recover when player names arrive late or a comparison gets interrupted.

### Party sync

- QT checks incomplete names again and retries interrupted requests automatically. If a reply is slow, you’ll see “Waiting for reply” in the player’s column.
- Hovering a quest can bring its objectives ahead of background requests. If sync stalls, /qt diagnostics now shows where each comparison is waiting.

### Tracker and map

- When a party member’s progress goes stale, the tracker uses Blizzard’s counters if it can match them to that player. QT also retries if it can’t read your own progress.
- Map tooltips show how many members of a cached party are known. On Retail, quest chain icons stop spinning even if the game never sends the data.

## 10.10.7

Three new tips join your rotation without resetting the ones you’ve already seen.

### Chat tips

- One tip introduces ChocolateBars. The other two link to Appearance & Accessibility. With the matching addon enabled, you can set QT to follow your global ChocolateBars flavor or DialogueUI’s light or dark mode.
- Type /qt tip to see another tip in your own chat, even if startup tips are off.

## 10.10.6

The ChocolateBars commercial has a new cut. Your viewing history stays the same.

### ChocolateBars

- Watch the keyboard unwrap and listen for the first bite. All 11 language versions have fresh artwork and a new crunch.
- If you’ve seen the commercial or hidden self-promotions, it won’t play automatically. Type /qt promo to watch it anytime.

## 10.10.5

QT now uses /chicken, /roar, /sexy and /smirk automatically only if you choose them.

### Emote manager

- These four are off by default for all five occasions, including automatic thanks and reactions to nearby players. QT also skips them when choosing a replacement while you move. Your choices for the other 17 stay the same.
- Older profiles saved only the emotes you turned off. If you want any of these four back, open Emotes → Emote manager and check them for one occasion or under All occasions.

## 10.10.4

The ChocolateBars commercial now shows the updated keyboard.

### ChocolateBars commercial

- The full keyboard in all 11 editions now shows four rows of ten keys, matching ChocolateBars 1.9.3.
- Type /qt promo to watch again. Your viewing history and self-promotion preference stay the same.

## 10.10.3

We’ve updated all ten non-English editions of the ChocolateBars commercial.

### ChocolateBars commercial

- The chocolate snap is easier to hear under the voices, and the subtitles now follow the fine print closely enough to keep the punchline a surprise. The German Bear Form demo uses one continuous take.
- Use /qt promo to watch again. The update keeps your viewing history and self-promotion preference.

## 10.10.2

The ChocolateBars theme now has a design for each of the 25 flavors.

### ChocolateBars theme

- Choose Peanut Butter Cups as your global flavor in ChocolateBars and you’ll see the cups instead of Milk Chocolate, even in QuestTogether windows you already have open. Peanut Butter Chocolate has its own artwork.

## 10.10.1

The ChocolateBars commercial in QuestTogether has a new cut.

### ChocolateBars

- Type /qt promo to see all 25 flavors and the action bars for keyboards, keypads and MMO mice. We recorded new dialogue for the regional editions and timed the subtitles to each performance.
- If you’ve already seen the commercial, it won’t pop up again. Your choice about self-promotions stays in place.

## 10.10.0

Choose how your character celebrates and says thanks. You can now leave out any automatic emote that feels out of character.

### Emote manager

- Open Emotes → Emote manager. To stop roaring or clucking entirely, leave All occasions selected and uncheck /roar or /chicken.
- All 21 emotes start selected. Each profile has five lists. Two cover your quest completions and level-ups, two cover reactions to nearby players doing the same, and one covers automatic thanks.
- An asterisk marks emotes that require standing still. If you're moving or a nearby player uses an emote you excluded, QT picks another eligible emote from your list. If none fit, it skips the reaction.

## 10.9.4

You can now watch the ChocolateBars commercial in your WoW language, right inside QuestTogether.

### Watching the commercial

- Type /qt promo to replay it. The voices, wrapper artwork and subtitles follow your game language, and every edition comes with the addon.
- Subtitles start on, including in English. Use the CC button beside the volume controls to hide them. The player remembers your choice next time.

## 10.9.3

QuestTogether and ChocolateBars now use the same patch-notes reader, each with its own look and community link.

### Patch notes

- Looking for questing help? Join our Discord in the patch notes still takes you to the QuestTogether community, even if you also use ChocolateBars.
- Your patch history and the announcements you’ve already seen carry over. Reading notes in one addon keeps your place in the other.

## 10.9.2

There’s a new cut of the ChocolateBars commercial.

### ChocolateBars commercial

- It opens once per account, even if you skip this update or turn off automatic patch notes. If you opted out of self-promotions, that choice still applies.
- Use the volume slider in the player, or type /qt promo to watch it again.

## 10.9.1

The ChocolateBars commercial now shows what you can do with a single key.

### ChocolateBars commercial

- Watch F switch between two spells with Shift, then take on a new ability in Bear Form. Type /qt promo to replay the commercial.

## 10.9.0

Your quest windows can now wear the same wrapper as your ChocolateBars action bars.

### ChocolateBars themes

- Choose ChocolateBars under Appearance & Accessibility → Theme. All 24 flavors have their own wrapper, candy logo, and illustration in the corner of the Party Quest Log and other quest windows.
- Change your global flavor in ChocolateBars and open windows change with it. If you use Random on load, both addons share the flavor picked for that session.
- If ChocolateBars is missing or disabled, click its grayed-out theme to get the CurseForge link.

## 10.8.1

ChocolateBars is back with a commercial straight out of the ’90s.

### ChocolateBars commercial

- Watch the wrappers peel and the bars snap together to the new soundtrack. Type /qt promo to replay the spot.

## 10.8.0

ChocolateBars gets a 37-second spot in QuestTogether. Press Play to see how a keyboard-shaped action bar works.

### Watch it your way

- Pause, scrub or mute the video, or close it and come back later with /qt promo.
- Check “Do not show self-promotions” to skip future promo pop-ups on all your characters. You’ll still get QuestTogether news and patch notes.

## 10.7.1

The ChocolateBars announcement has a new opening shot.

### ChocolateBars in action

- Watch the Milk Chocolate wrapper peel and the chocolate edges break away to reveal the bare keyboard. Scroll past the text to see all 24 flavors.
- Want another look? Type /qt preview news.

## 10.7.0

This time the note you’ll see when you log in is a little different.

### A note from Chev

- I made a new addon called ChocolateBars. The announcement shows how to put two spells on one key, lets you watch all 24 chocolate flavors unwrap, and has a CurseForge link if you want to try it.
- The announcement opens once per account. You can turn off automatic notes and announcements in Settings and still read the patch notes with /qt notes.

## 10.6.2

Better diagnostics for the reported world-map error.

### World-map investigation

- /qt diagnostics now reports ownership information for Blizzard's map and quest-detail state. If WoW blocks a QT-attributed map-pin operation, QT also saves a limited snapshot in its debug log, without adding chat messages.
- This update helps investigate the reported combat error when closing the world map. The underlying cause has not yet been confirmed or fixed.

## 10.6.1

Release notes are readable again in every supported language.

### Release-note text repaired

- Restored apostrophes, accents, and translated text that appeared as question marks in the previous minor release notes. The corrected in-game notes are included in all eleven languages and will remain intact in release history.

## 10.6.0

Bring your party’s quest progress into FlareUI, with QT hover details and focus controls alongside its quest tracker. The Party Quest Log also gets a clearer map shortcut.

### Party progress in FlareUI

- QT automatically detects FlareUI when its public quest-tracker API is available. In /qt settings, open “Party Tracker & Focus” and set “Display” to “Hovered Quest” or “Focus and Hover”.
- Hover a quest title or its objectives to see the Party Objective Tracker instead of FlareUI’s quest tooltip. Partially visible rows work too, and the panel stays aligned with the title as you move over indented objectives.
- The handoff avoids a brief flash of FlareUI’s tooltip. Quest-item and focus buttons keep their own behavior; display modes without QT hover retain the original tooltip.

> <img src="https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v10.6.0/Media/QuestTogetherTipIcon.png" width="20" height="20" alt=""> Tip: Trying it on your own? Turn off “Hide when not in a party” under “Party Tracker & Focus” to see the panel while solo.

### Focus controls and clearer navigation

- Party focus rings and follower markers appear beside FlareUI quests and use QT’s existing follow controls. In HUD edit mode, the focused quest panel can also snap to the active supported tracker.
- The Party Quest Log’s book shortcut is now an outlined map icon. It still opens the quest in Blizzard’s quest log and map.
- Other tracker authors can integrate through the documented public registration API. Each tracker still needs an adapter; installing an arbitrary tracker does not automatically add support.

## 10.5.4

Quest chain support on WoW: Forever stays compatible with the new QuestieDB lookup.

### QuestieDB compatibility

- QuestTogether now uses QuestieDB’s new lookup for quest chains when it’s available.
- Older QuestieDB versions still work. No settings changes needed.

## 10.5.3

Ready quests now look ready throughout your party views.

### Clear turn-in status

- The Party Objective Tracker and expanded Party Quest Log now show ?Ready to turn in? when the quest is confirmed complete, instead of listing its individual objectives.
- This works for your own quests and QT party members, even if objective details are still loading or disagree with the quest status. Quests not confirmed ready keep their objective progress.

## 10.5.2

Smoother background updates during combat and dungeon runs.

### Performance fixes

- QT now spreads heavier background work across frames to help prevent script timeouts. Party synchronization and announcements remain enabled during combat.
- Removed repeated cleanup of hidden minimap markers and unnecessary send-queue scans when no send credit is available.
- Improved recovery across loading screens and added timing diagnostics to help identify slow or interrupted updates.

## 10.5.1

A quick fix for the startup error introduced in 10.5.0.

### Startup fix

- Fixed a protected-action error during login on Forever. QT now checks combat-log access before registering its healing detector.
- Correction to 10.5.0: automatic thanks for healing is unavailable on Forever because the required combat-log access is blocked. Thanks for buffs and resurrection remain available.

## 10.5.0

More useful party progress, and more ways to say thanks!

### Party progress, even without QT

- The Party Objective Tracker can now show the progress Blizzard provides when a party member?s QT details are unavailable?even if that player does not use QuestTogether. This replaces ?Loading? whenever the game has useful information to show.
- Keep using your usual focused-quest or hover display. Native progress updates automatically, while QT?s detailed objectives and confirmed completion still take priority. Available information depends on what the game exposes.

### Thank the players who lend a hand

- Auto-thanks now celebrates effective healing from players outside your group, plus their resurrections once you accept and return to life. Repeated healing is grouped; declined or expired resurrection offers do not trigger thanks.
- Open QT settings ? Emotes ? ?Automatically thank helpful players? to control buffs, heals and resurrection thanks together. Your existing auto-thanks preference is preserved.
- QT uses the shared friendly emote pool, a short random pause and movement-aware choices. All thanks share cooldowns, and detection requires readable game data and available chat.

## 10.4.4

Quieter background communication and smoother player discovery.

### Chat and player discovery

- Improved protection against repeated player-not-found messages from QT’s background communication, including when another addon changes chat colors or removes a chat filter.
- Background discovery briefly leaves recently whispered players alone while continuing to look for other players. Errors from your own whispers remain visible.

## 10.4.3

More ways to say thanks and celebrate together!

### A shared pool of friendly emotes

- Auto-thanks, quest completion and level-up celebrations now share 21 emotes, including /drink and /chicken (also available as /strut).
- Keep celebrating on the move: if QT picks /bow, /curtsey or /dance while you are moving, it randomly chooses again from 18 movement-friendly emotes. Your existing emote settings and cooldowns stay the same.

## 10.4.2

A little more variety when thanking a helpful passerby—and no more trying to bow while running!

### Auto-thanks on the move

- Auto-thanks now chooses from thank, bow, applaud, cheer, salute, smile and curtsey.
- If you are moving when a bow or curtsey is about to play, QT randomly picks thank, applaud, cheer, salute or smile instead. The natural pause and existing cooldowns stay the same.

## 10.4.1

Clearer quest status and a more readable Party Objective Tracker.

### Consistent ready status

- When a quest is confirmed ready to turn in but its objective details still say unfinished, POT and PQL now show the ready status instead of contradictory counters. This applies to you and other players. Consistent completed details remain visible; QT does not invent completion counts.

### A more readable POT

- Enlarged status icons, normal-sized WoW UI body text and a larger heading make the Party Objective Tracker easier to read. Spacing adjusts to keep icons and text aligned.

## 10.4.0

A smoother party tracker and clearer themes make it easier to follow your next objective.

### A smoother Party Objective Tracker

- Open /qt and choose the Party Objective Tracker display mode: Focused Quest, Hovered Quest, or Focus and Hover. Hover modes now replace Blizzard’s quest tooltip automatically; Hidden and focus-only modes leave the native tooltip available. The separate tooltip-placement and replacement options have been removed.
- Hover anywhere over a quest’s title or objectives in Blizzard’s tracker to see the party tracker beside that quest block. Focus and quest-item buttons keep their own behavior. Snapping beside the objective tracker now applies only to the focused panel’s resting position.
- The panel moves smoothly between hovered quests and its focused position, returning when you finish hovering. Hover-only panels fade away after a short delay; setting, clearing and changing focus also use gentle fades. Enable Reduce motion to skip these transitions.

### Clearer themes

- Text, status labels, class colors and quest difficulty colors are easier to read across QT and DialogueUI’s light and dark themes. Softer selection and class backgrounds and cleaner light-theme text help important details stand out.
- DialogueUI Light gives the party tracker more bottom padding so objectives stay above the parchment curl.

### Better tracker diagnostics

- /qt diagnostics now includes read-only information to help investigate Blizzard objective-tracker errors. The reported aura-related taint error is still under investigation; this release does not claim to fix it.

## 10.3.0

Give your questing windows a fresh look with a theme that matches DialogueUI, plus a little more breathing room throughout.

### Match your DialogueUI theme

- QT’s familiar themes are now named QT Dark and QT Light. Your existing choice stays selected.
- To try the new look, install and enable DialogueUI, reload, then open /qt → Appearance & Accessibility → Theme and choose DialogueUI.
- Your Party Quest Log and preview, release notes, dialogs and party tracker use DialogueUI’s installed artwork and text colors. Its settings control light or dark appearance and the size of the parchment details; QT keeps its own controls and layouts.
- DialogueUI is optional. If it is unavailable, the dimmed choice offers an installation notice and a copyable CurseForge address without changing your theme. If you disable it later, QT falls back to your last QT theme.

### More comfortable windows

- The Party Quest Log title and icon have more space above them.
- Patch-note buttons and the preset Apply button now sit inside the content area, above the decorative bottom edge, across all themes.
- Opening PQL, a player comparison or a preview now applies the selected theme before showing the window, removing the brief flash of the default appearance.

## 10.2.3

A quick fix to keep your chat focused on questing.

### No more warning spam

- Fixed the repeated availability warnings and recovery messages that could flood chat when entering or leaving combat.
- QT warnings and errors now stay in the debug log instead of appearing in chat or being forwarded to error popups. Normal quest announcements and action confirmations continue as usual.
- No settings changes are needed. Use /qt debug whenever you want to inspect the log.

## 10.2.2

Keep quest and party updates flowing, even with the map open or combat underway.

### Quest progress and party comparisons

- Readable quest progress, completion history and comparison replies now keep updating while the map is open or during combat, instead of waiting for the interface to clear.
- Fixed cases where a failed or retired comparison request could leave another player’s PQL column stuck on Loading. Temporarily unreadable quest data also keeps its last valid progress until it can be read again.
- Location, party membership and focus reports can continue during UI restrictions. Actions that change your focus still respect their own restrictions.

### Nameplates and buff thanks

- Quest nameplate detection is no longer disabled simply because you entered a dungeon or opened the map. It uses available unit data while respecting actual frame and data restrictions.
- With auto-thanks enabled, entering combat no longer cancels a pending thank-you. QT can thank a buff caster during combat when their identity and the buff are readable and chat is available; existing cooldowns still apply.

## 10.2.1

Keep your party’s progress in view during combat.

### Party Objective Tracker

- The Party Objective Tracker now stays visible when combat begins and continues showing available progress updates.
- Dragging, resizing and editing controls stop during combat. Other QT windows still close automatically.

## 10.2.0

Find your party’s next adventure more easily with area filters and level sorting in the Party Quest Log. QT can also announce newly looted items that start quests.

### Find the quests that matter

- Open /qt pql and choose “Filters”. Under “Quest area”, select Current area or a known area, then combine it with “Quests I don't have” to find quests your friends have nearby.
- Use “Quest level” to show quests at or below your level, above it, or with an unknown level. Under “Sort quests”, choose Lowest level first, highest level first, or quest title. Unknown levels stay last when sorting by level.
- Your choices are remembered per profile. “Reset” restores the defaults, including missing quests first. Expanded chain steps keep their relationship order.
- Area filtering uses a known quest zone from compatible QuestieDB on Forever, or Blizzard’s next destination. It does not cover every objective location; missing information remains unknown.

### Spot quest-starting loot

- QT can now announce newly looted items that Blizzard identifies as starting an available quest. It does not accept the quest for you.
- “Announce Quest-Starting Items” is on by default under “What to Announce” and respects your existing announcement preferences. Moving items between bags or logging in with old items does not trigger it.

### Small fixes and better diagnostics

- Fixed local developer minimap artwork losing its identity after loading screens or when identity becomes available late.
- Auto-thanks diagnostics now explain more about an attempted emote without recording recipient names. This improves investigation of missed thanks; it does not guarantee emote delivery.

## 10.1.6

A new way to suggest your party’s next quest, a familiar focus click, and smoother following after turn-ins.

### Suggest the next quest

- While following someone’s quest focus, select another quest and choose Suggest focus. Your follow stays active, and they can approve the change if the quest is in their log. Both players need this update.
- Manual following still offers Cancel and Change focus. Automatic party-leader following offers Cancel or Suggest focus while keeping local overrides blocked.
- Allow quest focus suggestions is in Groups & Sharing. Quest Log Only and Little Sidekick turn incoming suggestions off; existing opt-outs from QT share-request prompts are also respected when upgrading.

### A familiar focus sound

- The default automatic focus-change sound now uses WoW’s own quest-selection click. Its loudness follows WoW’s Sound Effects volume; setting either QT volume slider to zero still mutes it. Other selected sounds are unchanged.

### Keep following after turn-ins

- Fixed stale focused quests being shared after leaving the log and outdated break-follow prompts during turn-in transitions. Following stays active, ready for the next shared quest.

## 10.1.5

More reliable party quest syncing, smoother settings changes and cleaner compatibility handling.

### Party quest syncing

- Fixed recovery when a quest-list reply is lost or stops partway through, which could leave a party member showing Loading for several minutes. This covers both parents receiving a child’s quests and children receiving their parents’ quests, including Kid mode.

### Settings and maps

- Changing which players appear on your maps no longer unnecessarily restarts outgoing location subscriptions or rebroadcasts your location and partner status.
- Applying presets or switching profiles now avoids repeated refreshes of map pins, the map button and the Data Broker launcher.

### Compatibility and maintenance

- Native integrations now check the functions and safety support available in the game instead of requiring a particular client version.
- Consolidated internal state handling and removed duplicate and unused code. Your existing settings are preserved.

## 10.1.4

Smoother quest updates in combat and more consistent tooltip placement.

### Quest updates during combat

- Progress and ready-to-turn-in announcements for quests you are already tracking can now appear during ordinary combat, using your existing announcement settings.
- Unreadable quest data and other active restrictions still wait for a safe update. Announcements made during combat are not repeated when combat ends.

### Party Objective Tracker placement

- When QT hides the native quest tooltip, the snapped Party Objective Tracker now keeps that tooltip’s position instead of jumping back beside Blizzard’s tracker. It also follows movement and scale changes of the hovered quest row.

## 10.1.3

A compatibility fix for Recent Companions on Forever.

### Recent Companions

- Fixed Recent Companions not loading or recording players when Forever returns an empty realm name.
- Your existing history is preserved and combined across your characters in the same region, keeping the latest record for each player. It stays private, with the same limits of 100 players and 90 days. Retail and Classic history remains separate by realm.

## 10.1.2

Keep questing with your controller!

### Controller compatibility

- Compatible updates to WoW Forever no longer disable QT controller support just because the build number changed. Required API and security checks remain in place.
- Fixed the build check that prevented new characters from receiving the PQL controller shortcut. After reloading, QT can add it to an empty LT + RT + D-pad Up slot on action page 1 when automatic installation is enabled. Existing macros and custom bindings are preserved.
- QT’s world-map party markers now use the same approach: compatible client builds remain supported without an exact build-number match.

### Ready for combat

- QT windows and their menus now close automatically when combat begins, keeping your view clear and returning controller input to the game.
- This includes the debug log and diagnostic reports, even when QuestTogether is disabled in its settings.

## 10.1.1

Getting started with quest chains on Forever just got easier!

### Easier quest-chain setup

- The CurseForge app now installs QuestieDB alongside QuestTogether on Forever. Retail and Classic downloads have their own file without that dependency.
- If QuestieDB is missing on Forever, Party Quest Log now shows a clear installation notice above the quest list.
- Installing addons manually? Install and enable the Forever version of QuestieDB, then restart WoW. The rest of QuestTogether remains usable without it.

## 10.1.0

Make QuestTogether your kind of adventure! Choose a preset that fits how you play, help a younger companion follow along, and discover more of QT through clearer settings and fresh tips.

### Choose your adventure

- New installations now start with a welcome screen instead of patch notes, once per account. Full Adventure is selected initially. Updating an existing installation does not apply a preset or replace your current choices.
- Try the Presets button in the in-game Patch Notes window, or open /qt and choose Presets anytime. WoW Options also provides access. Opening the chooser lets you browse without changing anything.
- Full Adventure keeps the usual maps, nameplates, party tracker, chat updates, bubbles, sounds and emotes. You choose your own quest focus.
- Quiet Questing keeps maps, location sharing and party tools while switching off automatic chat, bubbles, sounds, emotes and startup or update interruptions.
- Quest Log Only is for checking the party’s quests when you need to. Keep minimap and controller shortcuts while hiding map, nameplate and tracker additions, automatic output and incoming QT share-request prompts.
- Little Sidekick lets a parent handle the planning: no automatic QT windows or launchers, party-only reporting and automatic leader-follow. Friendly thanks and celebration emotes stay on. Settings remain available through WoW Options.
- Each preset explains a typical use and has a Show settings control for its full option list. Choose Apply preset when ready, then customize any individual option. Your layouts, bindings and personal notes are preserved.
- You can also use the selection for future characters without changing existing or copied profiles. Custom simply means your current feature settings do not exactly match a preset.

### Stay with the party leader’s quest

- Automatically follow the party leader’s quest focus is a separate option in Party Tracker & Focus, enabled by Little Sidekick. It follows the actual leader’s compatible QT focus when you have that quest, including after leadership changes.
- While that quest is usable, QT keeps it selected without focus-switch warnings. Turn the option off to stop automatic following. If the leader’s focus is unavailable or you do not have the quest, choose a temporary focus freely; automatic following resumes when it becomes usable.

### Settings that explain themselves

- Settings have been reorganized into clearer categories, including a dedicated Data Broker page for compatible toolbar addons. Expanded tooltips explain effects and limits, and checkboxes now correctly show their saved or default values.
- All sound cues start enabled for new settings, while saved opt-outs stay respected. In Audio, choose which cues you want, pick their sounds, adjust the volume and preview them.
- My chat bubble now includes Show only when in a party, including raids, alongside the solo option. This changes your own bubble’s visibility without changing outgoing quest reporting.

### More ways to discover QT

- We added 58 tips for a total of 225, covering quest chains, sharing, presets, leader-follow, controllers, audio, maps and private notes. Tips are localized across all supported languages, with client-appropriate guidance and links to the relevant controls.

> <img src="https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v10.1.0/Media/QuestTogetherTipIcon.png" width="20" height="20" alt=""> Tip: Want another idea? Type /qt tip or /qt hint for a local tip anytime, even with startup tips disabled.

## 10.0.2

Quest chains are easier to read, smoother to explore, and clearer about which quests you can still pick up.

### Follow the chain more easily

- Earlier steps shown above your current quest now reveal their known names, including lower-level alternatives you never completed. Later unreached names stay hidden by default, with the clearer label "Quest name hidden".
- A loading ring now appears where the chain button belongs while QT checks for related quests. It becomes a chain button when a chain is found and disappears when there is nothing to expand.
- Opening and closing an inline chain now animates around your original quest row. Enable Reduce Motion in QT settings to skip the transition and use a still loading indicator.

### Understand quest requirements at a glance

- Prerequisite tooltips now separate unmet, satisfied and unknown conditions with clearer headings, spacing and colors. Repeated explanations are trimmed, and alternative prerequisites are explained together.
- Quests with a confirmed maximum-level limit you have already exceeded now show "Unavailable". Hover the status to see why that quest is no longer obtainable for your character.
- Quests already in a player's log or confirmed completed no longer show acceptance warnings. When QT lacks fresh information, it keeps the result unknown rather than claiming a requirement is met or blocked.

## 10.0.1

A tidier quest log, steadier chat channels, and a little extra gratitude on your adventures! This patch improves everyday party questing and adds an optional way to thank helpful players.

### Keep your chat channels in order

- QT now waits ten seconds after entering the world before joining missing chat directories, giving the game’s ordinary channels time to settle. Existing QT connections stay usable, and channels that arrive later are checked too.
- Fixed more cases involving channel aliases, inactive chat boxes and interrupted channel moves that could leave QT ahead of your ordinary channels. Reordering preserves the relative order of your non-QT channels.

### See your quest in its chain

- Expanded chains now surround the quest you opened: earlier steps appear above it and later steps below. Your original quest appears once, in the right place, with its usual controls.
- A continuous border, shaded background and stronger highlight on the original quest make the chain easier to distinguish from the rest of PQL. Select the chain-link button again to close it.

### Keep following through new quest pickups

- Fixed additional timing cases where accepting a quest could unexpectedly ask you to stop following a party member’s quest focus. QT keeps following their focus; deliberately choosing another quest still asks for confirmation.

### A little thanks for a helpful buff

- Outside combat, QT can now thank an identifiable nearby player who gives you a new buff lasting at least a minute. After a random 2–4 second pause, it chooses /thank, /bow or /applaud without changing your selected target.
- Buff bursts are combined and repeat thanks are limited. Self-buffs, existing buffs and effects or casters that cannot be identified safely are skipped.
- Automatic thanks starts enabled for each profile. To turn it off, open /qt → Where to Announce and uncheck Automatically thank players for buffs.

## 10.0.0

A new chapter for questing together! Your Party Quest Log now brings connected quests, party progress and catch-up guidance into one place, with a clearer sharing experience to help you plan the next adventure together.

### Start exploring your quest chains

- Open Party Quest Log with /qt pql and look for the chain-link button beside a quest’s journal button, or choose View chain from its actions. Select it to open the related steps right in the list; select it again to close them. Clicking the quest title still expands its objectives separately.
- Playing Forever? Install and enable a compatible QuestieDB build for Forever alongside QuestTogether, then reload. It supplies the chain relationships, requirements and available quest-giver locations. QuestieDB is optional and is not bundled with QT: your ordinary Party Quest Log still works without it. Your party members need compatible QT to share their progress and history, but do not need QuestieDB just to answer those requests.
- On Retail, QT uses native quest-line names and membership where available, with no QuestieDB requirement. These do not establish prerequisites, acceptance eligibility or quest-giver coordinates. Some quests have partial or no native coverage; other client families keep ordinary PQL. Reopen PQL or choose Refresh after changing your quest-data addon.

### See where everyone stands

- Follow the connected steps across the same player columns you already use. Each person can be In progress, Ready, Completed, Not in log, Loading or Unknown, so a branching story shows the quests people actually have instead of reducing everyone to one progress number.
- Want the bigger picture? Open Filters and enable Group by chain. This starts off and remembers your choice per profile. Clear group boundaries keep related quests together and standalone quests separate. Forever calls these groups Related quests; Retail uses the quest-line names the game provides.
- Straight paths stay neatly aligned, while branches are indented. One detailed chain opens at a time; use Show earlier quests and Show later quests to explore more steps. Your existing search and filters still apply to the party’s actual quests, and the extra context does not inflate your quest totals.

### Help your party catch up

- Hover a player’s cell for a quest they do not have to see known prerequisites and class, race or level blockers. Players who already have or completed it skip those acceptance warnings. When information is incomplete, QT says so rather than promising the quest can be accepted.
- On Forever, select a revealed step inside an expanded chain to see its actions. When reliable locations are available, each starter has its own Find quest giver entry to open the map and a separate Set waypoint entry. Enable QT’s world-map markers with the QT button on the map to see the giver marker. Item-started quests and missing locations get an explanation instead of a misleading pin.
- Explore freely: browsing a chain leaves your quest focus, focus-follow and waypoints alone. The familiar details, journal, focus/follow and sharing actions remain available wherever they apply.

### Keep the next chapter a surprise

- Unreached quest names are hidden by default, and future steps are muted to keep the view easy to read. Current party quests, your confirmed completed quests and named prerequisites needed to explain a blocker can still be shown.
- Prefer to plan ahead with every known title visible? Turn off Hide future quest names in Filters. QT remembers the choice per profile; while protection is on, hidden names stay concealed in tooltips, menus and search too.

### Share with less guesswork

- Share and Request Share now show a compact readiness explanation beneath the action. Known completion, current ownership and confirmed class, race, level or prerequisite blockers can stop a pointless attempt before it is sent. QT checks the current facts again when you act and when a request is confirmed, where that evidence is available.
- Checking eligibility means the initial checks are still arriving. Eligibility unknown means QT cannot establish all the facts, so an attempt remains available. No known blockers gives you a clearer starting point without claiming that the game will accept the quest.
- Hover the action for a compact party summary, or a missing player’s cell for the full known requirements. These explanations are also accessible with the controller, and pending requests and their results keep their place in the Share column.
- WoW shares to the whole party, even when you are comparing one person. A useful share for one member can still produce a refusal for someone else, and the game makes the final acceptance decision. Repeatable quests and unavailable history are handled without inventing prerequisite blockers.

### Small touches that make a big difference

- PQL quest titles now show their levels and use the game’s difficulty colors, including the plus sign for quests recommended for a group. Hover tooltips include Quest ID, making separate steps with the same name easier to distinguish. If a level is unknown, it stays clearly marked as unknown.
- Mouse and keyboard controls remain familiar. On supported Forever clients, enable WoW’s Gamepad UI and QT’s General setting Enable native gamepad navigation. Up/Down moves between rows; Left/Right moves between controls. Select expands objectives on ordinary titles and opens actions on chain steps. Back closes a menu first; from the open chain it collapses the section and restores its origin, otherwise it closes PQL. Tooltips follow the mouse pointer or selected controller control.
- Players following your quest focus now use class-colored double chevrons, keeping that marker distinct from the chain-link buttons for quest chains.

> <img src="https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v10.0.0/Media/QuestTogetherTipIcon.png" width="20" height="20" alt=""> Tip: Try /qt pqlpreview chains for a clearly labeled preview using your real quests plus simulated teammates at different stages. It uses the same quest-data coverage and does not send share requests or change your real focus, following or waypoints. Close it or use /qt pql to return to the ordinary log.

### Open source, with GPLv3

- QuestTogether’s own code, documentation and original assets now use GPL-3.0-only, with corresponding source, editable asset inputs and build tools supplied with the release. Earlier MIT releases keep their existing permissions, and bundled third-party licenses and Blizzard artwork exclusions remain unchanged.

## 9.3.3

Smoother quest-focus following and more accurate nameplate previews.

### Keep following through quest pickups

- Fixed another timing case where accepting a quest could ask you to stop following a party member’s quest focus. Automatic changes keep following active; deliberately choosing a different quest still asks.

### Nameplates that match your settings

- In friendly-player name-only mode, every QT icon position now follows the name text. Left and Prefix share the same position.
- Forever previews now center names above the health bar and show the level badge on its right. The player preview follows name-only mode and explains where to change that Blizzard setting.
- Retail previews now reflect native nameplate styles, sizes, fonts and health-display settings.

## 9.3.2

Picking up new quests no longer interrupts quest-focus following. QT icons also line up properly with friendly player names when health bars are hidden.

### Keep following when picking up quests

- Accepting a new quest no longer asks you to stop following when WoW automatically changes quest focus. QT keeps the follow active and returns to your party member's focused quest when allowed.
- Deliberately choosing another quest still asks whether to stop following.

### Name-only friendly player plates

- With Only show names enabled, the QT icon now sits just left of the player's name instead of beside the hidden health bar. Turn the setting off to return the icon to your saved position.

## 9.3.1

Party waypoint sharing and quest-follow updates are working together again, with a clearer follower indicator.

### Waypoints and quest focus

- Fixed normal WoW map pins not reaching your party as class-colored waypoint markers when waypoint sharing is enabled.
- Having a map pin no longer interrupts quest-focus and follow-status updates. Choosing another quest while following once again asks whether to stop following; Cancel keeps the follow active.

### A clearer follower indicator

- On the objective tracker, party members following your quest focus now appear as a class-colored chain link in place of the hollow ring. The extra icon beside the ring is gone.

## 9.3.0

Controller support is now in the stable release! No beta download is needed, and the latest focus shortcuts, rings and VIP fixes are included.

### Get started with a controller

- On WoW Forever 1.60.1 builds 70888 and 70938, enable WoW's Gamepad UI and leave Enable native gamepad navigation checked under QT's General settings. It is on by default. Other clients keep their existing mouse and keyboard controls.

### Open and navigate QuestTogether

- With the default controller layout, QT adds a quest-book PQL macro at LT + RT + D-pad Up on normal action page 1 if the slot is empty. Move or remove its button using WoW's action-bar editor. QT leaves occupied slots alone and won't replace the button while the macro exists; deleting the macro lets QT recreate it and place it in the empty default slot.
- In Party Quest Log, use the D-pad to move between quests and their controls, Select to activate, and Back to close. Selected quests scroll into view as you browse.
- Assign Open QuestTogether menu in WoW Key Bindings for contextual actions and Pending Requests; it has no default key. Navigate QT's native-style menus, dropdowns and confirmations with the controller. Incoming requests wait for you to open them, and confirmations start on Cancel or Decline.
- Patch notes shown after an update take controller focus. Use the right stick to scroll, the D-pad to select controls, and Back to close. The scrollbar follows the text. Text entry and HUD placement keep their existing controls.

### Browse the tracker and world map

- Browsing Blizzard's Objective Tracker with the controller now counts as hovering for Party Objective Tracker, without changing your quest focus or whom you follow.
- Move the world-map crosshair over QT players or clusters to highlight them. A still performs WoW's normal map action; QT menus use your assigned menu binding, and some native map controls can take priority over it. Panning, zooming and waypoints keep their normal behavior.
- QT's world-map party markers preserve verified VIP stars and developer artwork. Turning off QT map overlays restores Blizzard's party markers. The minimap is unchanged.

## 9.2.0

Follow a teammate's quest focus with a command or keybinding, spot who you're following at a glance, and keep VIP stars more reliably.

### Follow quest focus with a shortcut

- Target a party member and type /qt focus, or use /qt focus <name>. Full names work, including Forever surnames and Retail realms. Short names work when they identify only one party member.
- Use /qt unfollow to stop. In WoW Key Bindings, look under QuestTogether for Follow target's quest focus and Stop following quest focus. Both start unassigned, and the commands also work in macros. These follow quest navigation, not your teammate's movement.

### Clearer focus markers

- Party focus markers beside the Objective Tracker now use thick, hollow rings in each player's class color. The ring fills in when you follow that player, replacing the green outline. Chain badges still show who is following you.

### More reliable VIP stars

- Fixed repeated VIP renewals displacing another player's valid status, and restored delivery of verified VIP status when nearby-player connections change. These fixes address causes of stars turning into ordinary dots while keeping the original verification and expiry rules.

## 9.2.0-beta.1

A small controller-beta update makes Patch Notes easier to read and close.

### Patch Notes controller fixes

- Patch Notes opened automatically after an update now take controller focus, so you can use Back to close them immediately.
- Right-stick scrolling now moves the scrollbar with the text and keeps the remembered reading position in sync.
- History navigation now moves selection safely when buttons disappear or become unavailable, and refreshes the controls after changing pages.

## 9.1.0

Play with a controller in WoW Forever? Help us test QuestTogether’s controller beta!

### Try the controller beta

- The optional beta adds native Gamepad UI navigation for Party Quest Log and QT menus, plus crosshair hover over QT markers on the world map. This stable update is an invitation; controller support remains in the beta.
- In the CurseForge app, right-click QuestTogether, choose "Release Type", then select "Beta". Update QuestTogether and type /reload in WoW.
- Keep WoW Forever’s Gamepad UI enabled, give it a try, and let us know what works or needs attention. Your feedback will help us get it ready for a stable release.

## 9.1.0-beta.1

Try QuestTogether with Forever’s native Gamepad UI. This beta brings controller navigation to QT’s windows while we continue testing the remaining interactions.

### Native controller beta

- Supported on Forever 1.60.1 builds 70888 and 70938 with Gamepad UI enabled. Enable native gamepad navigation is on by default in QT’s General settings. Other clients keep their existing mouse and keyboard controls.
- Navigate Party Quest Log with the D-pad, expand quests with Select, and close with Back. Selection scrolls into view. Action menus and dropdowns have familiar styling, and incoming requests wait for you to open them.

### PQL launcher and actions

- With the default layout, a quest-book PQL macro appears at LT + RT + D-pad Up on normal action page 1 if the slot is empty. Move or remove it with WoW’s action-bar editor; QT leaves occupied slots alone.
- Removing just the button keeps it removed. Deleting the macro lets QT recreate it and place it in the empty default slot. Assign Open QuestTogether menu in Key Bindings for contextual actions and Pending Requests; it has no default binding.

### Quest browsing and maps

- Browse Blizzard’s objective tracker to show party progress in POT without changing your quest focus. Your existing display and tooltip preferences still apply.
- The map crosshair shows QT player and cluster tooltips, with QT’s tooltip above overlapping quest tips. Automatic A-button map menus are not included yet: A keeps Blizzard’s map action, and native map bindings can mask a controller binding assigned to QT’s menu.
- On supported builds, world-map party markers use QT’s player details and VIP/developer icons. Turning QT map overlays off restores Blizzard’s markers. The minimap is unchanged.

### Help test the beta

- Basic PQL, launcher, menu and map-hover checks have passed in game. Broader POT, settings, window lifecycle, reconnect, combat and crowded-map testing is still underway. If something goes wrong, include what you did, your client build and /qt diagnostics in your report.

## 9.0.14

QT channels should no longer get in the way of your usual chat channels.

### Chat channels

- Fixed a case where QT’s hidden channels stayed ahead of General and other chat channels.
- The global discovery channel is now named QuestTogether.

## 9.0.13

QuestTogether’s channels stay at the bottom of your channel list while keeping your chat setup intact.

### Chat channels

- QT’s hidden discovery channels move below your other channels without changing their colors, settings, or the channel your chat windows remember.
- Sorting waits while you type, adjust channel settings, or WoW restricts changes. If a reorder produces an unexpected result, further sorting stops until you reload.

## 9.0.12

A fix for chat channels changing unexpectedly.

### Chat channels

- QuestTogether no longer automatically rearranges your chat channels. This prevents its channel sorting from changing chat colors or sending typed messages to the wrong channel.
- If your chat was already affected, select your intended channel again and restore its color in WoW’s chat settings.

## 9.0.11

Party Quest Log fixes and reduced background work.

### Party and map fixes

- Request Share now works for the player you select, including when several party members have the quest or comparison filters hide its row.
- Collapsed player columns stay collapsed when you refresh the Party Quest Log or the party roster changes.
- Quest titles and objective text received from other players are cleaned up before display to prevent embedded formatting from disrupting the Party Quest Log or Party Objective Tracker.
- Improved cleanup of map targeting controls when the UI becomes restricted.

### Performance

- Reduced repeated minimap work and unnecessary allocations while tracking nearby players.
- Party quest requests reuse unchanged quest-log data while explicit refreshes and objective details still read current information.

### In-game tests

- Tests now load only when you run /qt test, reducing memory use during normal play. Keep the bundled QuestTogether Tests addon enabled to use this command.

## 9.0.10

Smoother world-map tooltips.

### World-map performance

- Reduced FPS drops when hovering player markers on the world map, especially clusters and tooltips showing several party members. Player information continues to update while the tooltip is open.

## 9.0.9

More reliable background connections and quieter handling of unavailable players.

### Communication fixes

- Fixed more cases where QuestTogether’s background whispers could leave “No player named…” messages in chat. Errors from whispers you send yourself remain visible.
- Connection retries now remember unavailable players across loading screens and reloads. Old address hints no longer cause endless retries, and working connections stay in place until a replacement responds.
- Background communication waits when chat errors cannot be safely filtered. Improved diagnostics help identify any remaining cases.

## 9.0.8

This patch fixes an error that could interrupt party quest-data updates.

### Fixes

- Fixed an error that could occur after grouping with another QuestTogether user when a background whisper failed. Party quest data can now continue loading normally.

## 9.0.7

This patch improves background communication and fixes several map and profile issues.

### Communication

- Fixed more causes of unwanted "No player named..." messages from QT's background whispers, including delayed errors after zoning or disabling QT. Errors from ordinary whispers remain visible.
- QT stops sending to unavailable players sooner and prevents alternate capitalization of the same name from bypassing retry delays.
- Added details to /qt diagnostics to help identify any remaining whisper-notice problems, without including player names or message contents in those counters.

### Maps and profiles

- The existing layer-detection option now uses WoW's own phase information when available. Player tooltips distinguish a reported phase difference from an estimated layer difference; a player being out of sight alone does not imply another phase.
- Fixed minimap player-targeting controls intercepting clicks meant for windows displayed above them.
- Changing profiles now cancels pending quest comparisons and delayed localized announcements from the previous profile.

## 9.0.6

The map legend now explains VIP and developer icons.

### Map legend

- Hover the QT button on the world map to see the VIP star and developer gear, alongside their matching QT logos.

## 9.0.5

Choose when QuestTogether appears below player tooltips, with further fixes for unwanted whisper failure notices.

### Player tooltip visibility

- Under Player Plates > Player tooltips, use QuestTogether tooltip to show the section for everyone or hide it for friends, party members, both, or everyone. Hide for friends is the default.
- The choice covers the entire section: logo, quest-partner status, and private notes. The section is always hidden on your own character. Your saved notes and sharing preferences are unchanged.

### Whisper notices

- Fixed several cases where hidden addon whispers could still produce “No player named…” messages, including delayed failures after a reply. Errors that could belong to your ordinary whispers remain visible.

## 9.0.4

This patch improves player discovery and update delivery, and fixes missing addon versions in map tooltips.

### Player discovery and communication

- QT looks for more connections sooner when your network is sparse and bandwidth is available. Connection attempts also handle simultaneous logins more reliably.
- QT avoids sending duplicate public updates along the same connections. New connections can receive recent verified updates, and interrupted update requests recover more reliably.
- Party and private messages keep priority within the same overall sending limits. Sharing preferences and source verification remain in place.
- Earlier 9.0 clients remain compatible. Coverage builds over time, with further improvements as more players update; it does not guarantee every player will appear.

### Map tooltip versions

- Addon versions now arrive with public location updates and confirmed connections, so map tooltips no longer need to wait for a full player-details request to show them.
- Recent version information stays with cached map locations across reloads. Delayed updates cannot make an old version appear current again.

## 9.0.3

This patch improves player discovery, fixes lost party-chat reminder choices, and improves map compatibility.

### Finding other players

- QT now uses online friends, compatible Battle.net characters, in-game chat and visible friendly players as additional ways to discover other QT users. Your sharing preferences still apply.
- Busy clients can remember incoming connection requests and give them a turn when space becomes available. Previously tried contacts also get a fairer turn in crowded areas. Both players should update for the connection fix.
- Connection diagnostics now distinguish a busy client from a failed send or an unanswered request.

### Party chat reminders

- Checking “Don’t remind me again” and choosing “Keep enabled” now saves your choice even if QT recognizes a party member at that moment. Inviting another member afterward will not reopen the reminder.
- The checkbox also stays checked when QT refreshes the member list inside the same open dialog.

### Map navigation

- Adjusted QT’s map and quest-log navigation to reduce blocked-action errors when opening the map in combat afterward.

## 9.0.2

This patch fixes replies to broadcast /qt ping requests while preserving your diagnostics choices.

### Ping diagnostics

- Fixed missing replies to broadcast /qt ping requests from players who allow diagnostics sharing.
- Players with diagnostics sharing off can still pass these verified requests along without replying themselves. Turning sharing off while a request is being checked cancels your reply, even if you turn it back on.
- Players sending replies also need version 9.0.2. Updating QT only on the developer’s client is not enough.

## 9.0.1

This patch reduces background chat errors and fixes quest tooltips and sharing feedback.

### Background communication

- QuestTogether hides “player not found” notices caused by its background whispers, cancels queued messages to that player and briefly pauses further attempts. Last-known quest information is kept, and failures remain in diagnostics.
- Errors from your own whispers remain visible when their source is uncertain.

### Quest tooltips

- “Hide Blizzard quest tooltip” is now on by default for new profiles and after resetting the tracker layout. Existing choices are preserved.
- Blizzard’s quest tooltip is hidden only while the Party Objective Tracker is visible and showing that same hovered quest. Hidden trackers, Edit Mode and unrelated tooltips are left alone.

### Quest sharing

- Fixed how QuestTogether handles Blizzard’s quest-sharing feedback.

## 9.0.0

QuestTogether has a new communication system. Everyone you use QT with needs to update for your addons to exchange information.

### Update together

- This version cannot communicate with older versions of QuestTogether. Your settings, profiles, VIP credentials and quest-focus following preferences are preserved.

### A new way to connect

- QT uses channel member lists to discover players, then exchanges addon data through whispers and party channels. It no longer sends addon messages into custom chat channels.
- Public updates can reach you through other QT players, with their source verified before use. Your current zone and the zone you are viewing take priority. Coverage builds gradually; some players may remain unreachable.

### Sharing and reliability

- Party quest logs, objectives, focus, waypoints and private replies still travel directly. Diagnostic data is shared only with the verified developer when you allow it. Your sharing settings still apply.
- Background traffic is limited to leave room for party updates. Recovery and peer validation have been strengthened, but slow or unavailable delivery is still possible.

### Party Objective Tracker

- Character and bag windows, along with item tooltips, now appear in front of POT. It still docks to Blizzard's quest tooltip using your chosen placement.

## 8.4.0

Custom QuestTogether sounds, more flexible bubbles and tooltips, and clearer quest focus indicators.

### Your own chat bubble

- Where to Announce now has a My chat bubble dropdown: Show always, Show only when solo, or Hide always. Solo means outside a party or raid. The dropdown stays visible but disabled when Show Chat Bubbles is off.
- Your existing show or hide preference is preserved. Show only when solo hides an active personal bubble when you join a group and allows new bubbles after you leave. Your chat logs, shared announcements, and other players' bubbles are unaffected.

### QuestTogether sounds

- Six original QT sounds add quiet cues for requests, confirmations, and automatic quest focus changes while following another player. Only those cues are enabled by default.
- Open Audio in settings to choose sounds, preview them, and adjust the master volume and each event's volume. You can mute cues in combat, adjust the spacing between sounds, or turn them off. WoW's Sound Effects settings still apply.
- Optional cues are available for party waypoints, quests ready to turn in, quest turn-ins, objective progress, incoming QT chat, and quest sharing results.

### Party Objective Tracker and quest tooltips

- When Snap to Blizzard Objective Tracker is enabled, POT can sit together with Blizzard's quest tooltip during a hover. Choose Top, Bottom, or Side under Groups & Sharing or in POT's Edit Mode options. Top is the default; POT uses another edge if there is not enough room.
- POT returns to its normal position when the hover ends. Hide Blizzard quest tooltip is also available, off by default, if you prefer POT alone. It only hides the matching quest tooltip while POT is visible.

### Quest focus indicators

- A lime-green ring marks the party member whose quest focus you follow. A chain-link badge marks someone following your quest focus; hover their dot for details.
- Focus dots, rings, and badges now stay behind Party Quest Log and other windows instead of showing through them.

### Toolbar support

- Compatible Data Broker toolbars such as Bazooka can now display a QuestTogether launcher, even when your minimap button is hidden. This integration is optional and adds no required library to QT.
- Under General, choose the Data Broker left- and right-click actions. They open PQL and the QT menu by default; you can also choose Settings, toggle Looking for Questing Partners, or assign no action.

### Communication retries

- When a QT custom channel rejects communication, QT pauses before trying again. Repeated refusals lengthen the pause from about 5 seconds up to 120 seconds, without holding back party messages, whispers, or healthy channels.
- This avoids repeatedly sending into a blocked channel or building up old messages to replay later. It does not bypass server restrictions or guarantee delivery.

## 8.3.1

More reliable party quest refreshes after sharing quests.

### Party quest updates

- Refresh now requests a fresh party quest list even if an older update is stalled. Your existing data stays visible while the new list loads.
- QuestTogether also refreshes a party member's quest list when WoW confirms that they accepted a shared quest or already have it.
- Late objective replies can no longer overwrite newer quest ownership or progress and make an accepted quest appear missing.

## 8.3.0

Party focus dots are now clickable, with clearer follow controls and fixes for quest windows and nameplate icons.

### Follow from the Objective Tracker

- Party members' class-colored focus dots are larger and sit to the left of Blizzard's quest-focus button. Hover a dot to see who has that quest focused, or left-click it to follow them.
- Dots appear side by side when several party members focus the same quest. A white outline marks the player you are following.
- Clicking a dot asks for confirmation before following. Select Do not ask again to skip future dot-click confirmations in your current QT profile.
- Selecting a different quest while following now keeps your choice visible while you decide whether to stop following. Confirm to keep your selection and stop following, or cancel to return to your friend's current quest focus.

### Quest windows and nameplates

- Fixed Party Quest Log rows repeatedly jumping around when a scrollbar is visible.
- Blizzard's quest-hover tooltips no longer cover the Party Objective Tracker.
- Improved nameplate icon placement: Right clears Forever's level box, Top leaves more room above the name, and Prefix sits beside the visible text when names are centered or right-aligned.

## 8.2.1

Party quest data now refreshes in the background, with clearer focus and status indicators.

### Party quest data

- In parties of up to five, QT refreshes quest lists and objectives even while Party Quest Log is closed and Party Objective Tracker is hidden. Information fills in as it arrives; game communication delays can still affect updates.
- Moving the pointer away from a quest no longer interrupts the party data request. Progress already received remains available when you return.

### Focus and status indicators

- Class-colored dots beside quest titles in Blizzard’s Objective Tracker show which quests your party members have focused, whether or not you are following anyone.
- Each player’s Party Objective Tracker section now has status icons for active, ready-to-turn-in and completed quests, plus loading and unknown indicators. Fetching objective details does not erase known turn-in readiness.
- Fixed Focus and Hover losing the focused quest when unrelated waypoint information could not be read.

## 8.2.0

Follow your questing partner once, even when you're waiting for them to catch up.

### Stay ready for the next shared quest

- Follow quest focus now stays active when your friend selects a quest you don't have. Your current navigation stays in place, and Party Quest Log shows Waiting for a shared quest instead of interrupting you with a popup.
- QT automatically resumes syncing when your friend focuses a quest in your log, or when you pick up the quest they already have focused. You don't need to follow them again.
- Quest pickups and turn-ins won't cancel following while you're waiting. Your chosen player is still remembered across reloads; syncing resumes after fresh party information arrives.

> <img src="https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v8.2.0/Media/QuestTogetherTipIcon.png" width="20" height="20" alt=""> Tip: Open /qt pql, open your friend's player menu, and choose Follow quest focus. You can do this before you share any quests. Use Stop following to end it.

## 8.1.2

Communication failures are now recorded quietly within QuestTogether.

### Quieter error reporting

- Server channel refusals and addon-message send failures no longer trigger BugSack or WoW’s global error handler.
- These failures remain available in QT’s debug log and /qt diagnostics, with the existing counters and limits on repeated entries.

## 8.1.1

Channel communication failures are now easier to diagnose.

### Communication errors

- Server refusals on QuestTogether channels now appear in the QT debug log and error-catching addons such as BugSack, even when the send initially reports success.
- Repeated error reports are limited to avoid flooding. The report from /qt diagnostics keeps a count of all detected refusals.
- This patch improves error reporting; it does not restore communication that the server is blocking.

## 8.1.0

Party communication fixes, plus an important notice about current WoW Forever messaging problems.

### Important: WoW Forever messaging issues

- We're aware that addon messages in WoW Forever are being delayed and sometimes failing to arrive. This can leave party data loading or make map markers and announcements unavailable.
- We suspect heavy load on Blizzard's servers is contributing, but the cause has not been confirmed. This update fixes several QuestTogether communication problems; it cannot guarantee delivery when the game's messaging service is disrupted.

### More reliable party quest data

- Party Quest Log and Party Objective Tracker now exchange party quest data through the party, raid or instance channel. Update together so both sides use this route; older versions remain compatible but may still reply by whisper. Comparisons with players outside your group still use whispers.
- Requests that WoW definitively rejects now stop waiting instead of leaving party data loading for minutes.
- Moving away from or switching between hovered quests no longer leaves unfinished transfers occupying response slots and blocking later requests. Old response copies are also cleared when space is needed.

### Clearer communication diagnostics

- Definitive send failures now reach WoW's Lua error handler for bug-catching addons and are recorded in QT's diagnostics and debug log. Repeated identical errors are limited; normal throttling and uncertain send results are not treated as hard failures.
- If party data remains stuck, /qt diagnostics now includes more detail about message routes, send outcomes and pending requests to help us investigate.

## 8.0.6

The Party Objective Tracker now defaults to Hovered Quest.

### Party Objective Tracker

- When no display choice is saved, Hovered Quest shows only the quest under your mouse in Blizzard’s objective tracker. Your hide-while-solo setting still applies.
- Resetting the tracker to defaults also selects Hovered Quest.
- Your saved display choice is preserved, and all four display modes remain available.

## 8.0.5

Smoother minimap markers and clearer player tooltips.

### Maps and player tooltips

- Player dots on the minimap move more smoothly as you walk or turn, reducing the wobble of stationary players.
- Player and cluster tooltips stay open while your mouse is still, even when the markers move away. Move the mouse away to dismiss them.
- Individual player tooltips now group party members inside the same white outline, with a party icon and total count, used in cluster tooltips. Solo players have no party decoration.
- For groups larger than five, player tooltips show both the leader and the player you are hovering. Hovering the leader shows them only once.

## 8.0.4

Smoother player markers and shared waypoints on the world map.

### World map

- Player markers and shared party waypoints now follow the map smoothly as you zoom with the mouse wheel or drag to pan.
- Changing map levels, including right-clicking back to a broader view, updates QT markers immediately. Markers from the previous map no longer linger during the transition.

## 8.0.3

This update improves localized release notes and restores a missing release history entry.

### Release notes and history

- Current and historical release notes have been rewritten in all ten supported non-English languages for clearer, more natural wording while preserving their original meaning.
- The missing 7.4.4 entry has been restored to the browsable release history and changelogs.

## 8.0.2

More reliable map markers and VIP identification.

### Reliability fixes

- VIP stars now remain visible through your loading screens, and simultaneous VIP updates no longer block each other.
- Fixed a case where map markers could disappear when a location update temporarily had no coordinates.
- Improved reliability of shared updates during channel throttling.

## 8.0.1

Keyboard navigation without an extra button.

### Party Quest Log

- Opening Party Quest Log or clicking a quest now focuses the list automatically. The Keyboard button has been removed. Use arrow keys to navigate and Enter to expand or collapse objectives.
- Tab switches between the list and Search. Escape closes the window from the list; clicking outside releases keyboard focus. Quest updates do not steal focus back.

## 8.0.0

Introducing QuestTogether VIP.

### VIP cosmetics

- VIP players have a class-colored star map marker, a gold-star QT chat prefix and minimap button, and a QuestTogether VIP label in their individual player tooltip. These rewards are cosmetic; they do not grant developer access.

**Forever**

![VIP cosmetics — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v8.0.0/Media/ReleaseNotes/VIPCosmetics.png)

### Become a VIP

- Share the QuestTogether download link with friends, your guild, a relevant Discord, or on social media. Screenshot your sent message or published post, showing the QT link and where you shared it. Send that screenshot in a Discord DM to @chevcast for review. Join the QT Discord server or send @chevcast a friend request first so your DM can get through. The VIP window includes the link to copy and the activation steps to follow after approval.

### Activate your reward

- Open the VIP window from the minimap menu, Settings, or /qt vip. Wait for @chevcast to confirm that VIP has been granted to your Discord account. The /qt claim command in Discord only works after that grant.

Then copy your claim code with Ctrl+C and send it to @chevcast, or use /qt claim in the QT Discord server. Paste the private activation code you receive in the VIP window and choose Activate VIP. Repeat on Retail or Forever to use the same reward there.

### Permanent and optional

- Your reward is linked to your Discord account and shared across characters in each installation. Claim it separately on Retail and Forever. Turn off Show my VIP cosmetics to keep the reward without displaying it. Normal, VIP, and developer minimap buttons now have gold borders that follow the icon shape. Developer appearance takes priority over VIP.

## 7.4.4

Read each feature update and its patches together.

### Grouped update history

- The notes window now groups each minor release and its patches on one page, starting with the minor release and appending patches in order under dated version headings. History navigation moves between these grouped pages.
- Cleaned up older patch notes to show their own changes without repeating the earlier feature guides, tips, or screenshots. Patch-only updates still do not open the window automatically; use /qt notes anytime.

## 7.4.3

Clearer names and controls for party questing.

### Party questing

- Quest Tracker is now Party Objective Tracker (POT). Existing display settings and window placement are preserved.
- Use /qt pql to open Party Quest Log. /qt compare still works as an alias; help and tips now use /qt pql.
- Hide when not in a party is available in both HUD Edit Mode and Settings > Groups & Sharing > Party Objective Tracker. Both checkboxes control the same setting. It defaults on for new profiles and Reset to Default; existing saved choices are preserved.

## 7.4.2

Patch-note text fix.

### Patch-note text fix

- Replaced unsupported separator characters in patch notes with plain text so they no longer appear as empty boxes.

## 7.4.1

Party Objective Tracker fixes and layout options.

### Party Objective Tracker

- Fixed unfinished one-step objectives incorrectly showing 1/1 progress in Forever, including Use Walk on Air. The correction applies to the Party Objective Tracker and Party Quest Log.

### Choose what to track

- Enable Hide when not in a party in HUD Edit Mode to hide the tracker while solo. This option is off by default, and the placement preview remains available in Edit Mode.

### Make it fit your UI

- Snap to Blizzard's Objective Tracker is enabled by default, placing QT flush against its outer edge. Dragging QT away disables snapping and enables corner resizing. Turn snapping back on to reset its position; the width and maximum-height sliders work in either mode.
- The tracker shrinks to fit its content up to your configured maximum height, then scrolls. The default maximum height is now 600; existing saved sizes are preserved.
- Class-colored player sections now retain a constant 25% fill opacity, independent of the window background slider.

## 7.4.0

Keep your party's quest progress in view with the new Party Objective Tracker.

### Party Objective Tracker

- See your party's objective counts and progress bars in a compact, class-colored window. Party members need QuestTogether to share their progress.
- Progress updates as party announcements arrive, independently of chat and bubble display settings. Quests without objective counters show their status, such as ready to turn in.

**Forever**

![Party Objective Tracker — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v7.4.0/Media/ReleaseNotes/QuestTracker.png)

### Choose what to track

- Choose Hidden, Focused Quest, Hovered Quest, or Focus and Hover. The default, Focus and Hover, previews quests under the mouse in Blizzard's objective tracker, then returns to your focused quest.
- With no eligible quest, the window stays hidden. Change the display mode in HUD Edit Mode or Settings > Groups & Sharing > Party Objective Tracker.

**Forever**

![Choose what to track — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v7.4.0/Media/ReleaseNotes/QuestTrackerDisplay.png)

### Make it fit your UI

- Open HUD Edit Mode and select Party Objective Tracker to move or resize it and adjust background opacity. Save, Revert, and Reset to Default include its display mode and layout.
- Player sections fill the available width and scroll when needed. Light and dark themes are supported, with readable text and faint player backgrounds even at zero opacity.

**Forever**

![Make it fit your UI — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v7.4.0/Media/ReleaseNotes/QuestTrackerEditMode.png)

## 7.3.5

Clearer map markers, easier player navigation, and fresher party information.

### Maps and player information

- Hover the QT map button for a visual legend of map icons and states.
- Left-click a world-map player dot to highlight it and open the most detailed map available for that location. At the final map level, left-click opens the player menu; right-click always opens it.
- Find on Map also opens the most detailed available map. Its green highlight follows map changes and clears after one minute, when the map closes, or when another player is selected.
- Hovering a player, cluster, or shared waypoint dims the map and unrelated markers while keeping the focused markers bright. The QT map button no longer dims the map on hover.
- Player glows now use one consistent effect, and party tooltips and clusters share fresher membership information with better recovery from delayed requests.
- Improved developer diagnostics while preserving diagnostic-sharing preferences and public location privacy.

## 7.3.4

Clearer player tooltips and more consistent QuestTogether indicators.

### Player tooltips and chat

- Party rosters now show QT icons as soon as valid player location data is available, including after a reload.
- Party and cluster member lists keep status indicators compact. Developer and hidden-location explanations appear only when hovering that player directly; hidden-location indicators remain visible only to the developer.
- Verified developer announcements now use a scroll-and-gear icon, with a gold glow while looking for questing partners.

## 7.3.3

Cleaner cluster tooltips.

### Player Maps

- Cluster tooltips identify the QuestTogether developer with the class-colored gear, without an extra text label. The developer label remains in individual player tooltips.

## 7.3.2

More consistent party information and smarter map navigation.

### Player Maps

- Player tooltips, cluster tooltips, and party highlighting now share known party information, reducing repeated loading and inconsistent grouping.
- Cluster tooltips show the total party size beside the white party icon.
- Clicking a cluster from the full-world map now opens the most detailed map containing all its players, then expands the cluster if needed.

## 7.3.1

Clearer party information and map controls.

### Player Maps

- Cluster tooltips group players from the same known party inside a rounded white border, with a party icon. A player whose teammates are outside the cluster still shows the party indicator.
- The world-map QT button stays fully visible and shows a red X when QT markers are hidden.
- Hovering the QT button no longer dims the map while QT markers are hidden.

## 7.3.0

Find players on busy maps, reconnect with recent companions, and follow quest progress with fewer repeated announcements.

### Player Maps

- World-map dots cluster when they overlap. Clustering is on by default and can be disabled in Player Locations.
- Click a cluster to open the most detailed map containing all its players. Any remaining cluster expands into individual dots for normal hovers and menus; scroll over the cluster to browse larger groups.
- The QT button at the top right of the world map toggles QT player and shared-waypoint markers. Hover it to dim the map behind them. Minimap markers and location sharing stay unchanged.
- Find on Map opens a player's recent shared location and highlights their dot.

### Recent Companions

- Use /qt companions or the minimap menu to open a private history of people you grouped with, with player menus for whispers, invitations, and private notes.
- History is shared across your characters on the same client and realm. It stores up to 100 companions for 90 days; remove entries or clear the list whenever you like.

### Quest Updates and Player Details

- Rapid updates to the same objective combine into one announcement showing the latest progress. Completed objectives still announce promptly.
- Signature-verified QuestTogether developers have class-colored gear markers and a developer label in tooltips. Cluster hover lists show the same class colors, QT icons, and questing-partner status as party rosters.

## 7.2.1

Fixes for private notes and collapsed Party Quest Log columns.

### Fixes and Polish

- Fixed the missing text cursor in private player notes and made the focus border more subtle.
- Improved scrolling while editing longer player notes.
- Collapsed Party Quest Log columns now use reliable icons for ready and completed quests instead of characters that could appear as empty boxes.

## 7.2.0

Private player notes and a more useful Party Quest Log.

### Private Player Notes

- Add, edit, or delete a private note from a player’s QuestTogether menu. Notes appear when you hover over that player.
- Notes are shared across your characters and stay on your computer. They are never sent to other players or included in diagnostics.

### Party Quest Log Improvements

- Collapse individual player columns to make more room, then expand them whenever you need the details.
- Use the Keyboard button to navigate quests with the arrow keys, expand objectives with Enter, and open quest actions with Space. Escape returns to normal controls.
- Completed quests are now distinguished from missing quests when the other player’s updated addon can confirm their quest history. Unknown history stays labeled as not in the quest log.
- Clearer quest-sharing explanations help you understand why a request could not proceed. Player tooltips also show recent sharing results reported by WoW.

### Tips and Player Tooltips

- Many chat tips now include clickable shortcuts to the relevant window or setting.
- Hovering a distant player now requests fresh metadata and the full small-party roster, with retries while you keep hovering.

> <img src="https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v7.2.0/Media/QuestTogetherTipIcon.png" width="20" height="20" alt=""> Tip: Type /qt tip or /qt hint to see a tip, then use its clickable shortcuts to explore QuestTogether.

## 7.1.3

More reliable quest text in your client’s language.

### Quest Text Fixes

- Quest announcements, Party Quest Log, and quest-following notices now pick up locally available quest names more reliably.
- Quest updates stay in order while names are loading. Quest Details also recovers correctly when tooltip text arrives late.
- Improved handling of quest names received from other players.

## 7.1.2

Startup tip controls and simpler settings.

### QuestTogether Tips

- You can disable automatic tips under General on the main QuestTogether settings page. /qt tip and /qt hint remain available.
- Simplified the main settings page and changed the light/dark theme control to a dropdown.

## 7.1.1

Clearer tip icons and colors.

### QuestTogether Tips

- Tips now use a QT lightbulb icon instead of an unsupported emoji, with a gold label and cream-colored text.

## 7.1.0

Discover more of QuestTogether with helpful tips.

### QuestTogether Tips

- QT now shows a tip when you log in or reload, drawing from a shuffled pool without repeats until it runs out.

> 💡 Tip: Type /qt tip or /qt hint to see another QuestTogether tip whenever you like.

## 7.0.2

A few improvements to quest information and optional diagnostics.

### Improvements

- Added a Quest Details window for reading available quest text.
- Improved optional developer diagnostics and communication reliability. Your diagnostic sharing setting is respected.

## 7.0.1

QuestTogether's controls now match Blizzard's current interface more closely.

### Blizzard-style controls

- Settings sliders now have arrow buttons for fine adjustments and show their value beside the track.
- Checkboxes, color swatches, scrollbars, and standard buttons now follow Blizzard's current appearance.
- Party Quest Log and debug searches now include a search icon and a clear button.

### Scrolling improvements

- Updated scrolling in settings, Party Quest Log, patch notes, and the debug window, including resizing and quest-row alignment.
- Native scrollbar arrows and dragging stop cleanly when a window closes.

## 7.0.0

QuestTogether's communication system has been rebuilt in preparation for WoW Forever's release. This major protocol change requires everyone to update together.

### Important: older versions cannot communicate

- This release introduces a new communication protocol. QuestTogether 7.x cannot exchange player locations, quest progress, Party Quest Log data, or other addon messages with 6.x and earlier. Ask your questing partners to update too.

### Preparing for WoW Forever

- We're making these larger, breaking changes now, ahead of WoW Forever's release, to put QuestTogether's communication system on a stronger foundation.
- After WoW Forever launches, we'll take greater care to preserve backward compatibility between addon versions and avoid disruptive update requirements. If another protocol break becomes necessary, we'll communicate it clearly.

### Find players where you're looking

- Player updates prioritize your current zone and a zone you keep open on the map, while more distant locations refresh in the background.
- Nearby movement uses short, focused updates. Discovery requests are shared and staggered to reduce traffic in crowded areas.

### More reliable sharing

- Quest updates, Party Quest Log transfers, player details, and diagnostics share paced delivery so large replies leave room for other activity.
- Large replies can recover missing pieces without restarting the whole transfer. Delayed location updates retain their original age and cannot overwrite newer positions or withdrawals.
- Location-sharing changes cancel queued public coordinates. On logout or a loading screen, QuestTogether attempts a final departure message; expiry remains the fallback.

## 6.5.11

New keybindings make it easier to open QuestTogether tools and manage questing partners.

### Keybindings

- QuestTogether now appears correctly in Settings > Key Bindings, replacing the broken HEADER_QUESTTOGETHER entry.
- Assign keys to open the QuestTogether menu, toggle the Party Quest Log, toggle Looking for Questing Partners, stop following quest focus, open QuestTogether chat, or open QuestTogether settings.
- Your existing Party Quest Log binding is preserved. New actions start unassigned, and the menu binding works even when the minimap icon is hidden.

## 6.5.10

Smoother Party Quest Log updates, more reliable requests and map refreshes, and fixes for profiles and progress bubbles.

### Party Quest Log

- With automatic refresh enabled, unchanged quest lists use less addon traffic. Manual Refresh still requests a full update.
- Quest lists recover correctly after objective changes or ignoring and unignoring a player, instead of keeping stale progress or getting stuck loading.

### Windows and profiles

- Switching, copying, or resetting a profile restores its saved window layouts or the defaults. Changing display size still keeps windows on-screen without discarding your preferred size and position.
- Closing a party-join or quest-share confirmation now correctly shows the next waiting request.
- Opening settings during Blizzard Edit Mode no longer prevents Revert from restoring your personal progress bubble's original layout.
- Open support windows continue adapting to theme and display changes while QuestTogether is disabled.

### Tracking and communication

- Expired or no-longer-needed party-join and quest-share requests are cancelled before they are sent.
- Bonus objective and world quest completions keep their correct announcement type even when the quest disappears from the log before the completion event arrives.
- Manual location refreshes now use public replies from older QuestTogether versions to update normal map dots, while preserving newer positions and location-sharing choices.

## 6.5.9

More reliable party updates, cleaner player maps, and fixes for hiding the UI with Alt+Z.

### Party Quest Log and windows

- Hiding and restoring the UI with Alt+Z now preserves pending quest-focus confirmations and the class-colored backgrounds behind player names.
- Party Quest Log requests recover more reliably after reloads, loading screens, or missing message pages, instead of leaving players stuck on Loading.
- Window layouts and personal progress bubbles fit smaller displays more reliably. Resetting layouts preserves pending dialog choices.

### Maps and party updates

- Location, party, and quest-focus updates reject outdated messages so delayed replies cannot revive departed players or overwrite newer data.
- QT sends a departure notice when leaving the world so other players can clear your dot sooner when the notice arrives. Normal expiration still handles missed notices, and party join availability recovers after loading screens.
- Party members now use Blizzard's own map and minimap markers without duplicate QT dots. Players shown on maps offers All QuestTogether players, Players looking for questing partners, or None; sharing your own location remains separate.

### Tracking and communication

- Quest tracking recovers when the quest log is incomplete at login, and busy quest events no longer keep postponing pending refreshes.
- Outgoing messages share a paced queue, and developer-request verification runs in small steps to reduce frame stalls. Turning off diagnostic sharing cancels queued diagnostic work.
- Large diagnostic replies have more time to finish. Older requesters receive an explicit size-limit response when a report cannot fit, instead of silently timing out.

## 6.5.8

Native WoW dropdowns, clearer map controls, and developer diagnostics.

### Settings and player maps

- All nine settings dropdowns now use native WoW controls with gold selected text, black menus, and previous/next buttons.
- Players shown on maps replaces the separate visibility and party-override checkboxes. Choose all QT players, players looking for questing partners with or without your party, party only, or None. Existing preferences are retained; sharing your own location stays separate.
- The new Developer settings category contains Open Debug Window, Rescan Quest Log, and the diagnostic-sharing option.

### Diagnostic replies

- Share diagnostic data with the developer is enabled by default. It allows authenticated developer requests for QT diagnostics, addon settings, and in-game character, party, and location data, even when public location sharing is off. Disable it under Developer to stop sharing this data.
- Diagnostic replies use private addon whispers, split into paced pages so larger replies retain their fields. Remote diagnostics requires both players to use 6.5.8 or newer; published 6.5.7 clients cannot answer these requests.

## 6.5.7

Minimap targeting and clearer party icons.

### Player dots and party icons

- Outside combat, left-click a minimap player dot to target that player when the game can target them. Right-click still opens the menu, with Target first. World-map dot menus keep their existing behavior.
- Looking-for-partners icons now have a much bolder gold outline. Party rosters in tooltips also show the glowing QT logo for members with an active looking-for-partners status.
- Quest focus symbols in Party Quest Log now render on their own foreground layer so the button backgrounds cannot cover them.

## 6.5.6

See who is looking for questing partners in your logs.

### Looking for questing partners

- The LFQP icon has a brighter gold outline and stronger glow, making it easier to spot at small sizes in the log.
- The QT icon prefix in log lines now glows when the player is looking for questing partners. Quest-specific icons and chat-bubble icons keep their usual appearance.

## 6.5.5

A fix for missing quest icons in Party Quest Log.

### Party Quest Log icons

- Fixed quest focus buttons sometimes appearing as empty circles after scrolling or updating the list. Reused buttons now reset their artwork correctly, with a fallback icon if the requested artwork cannot be applied.

## 6.5.3

Added three illustrated Party Quest Log guide sections. Gameplay is unchanged; screenshots use simulated Forever teammates.

### Your party at a glance

- Added a Party Quest Log overview screenshot to the guide.

**Forever**

![Your party at a glance — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v6.5.3/Media/ReleaseNotes/PartyQuestOverviewForever.png)

### Choose your quest or follow a teammate

- Added a screenshot of the quest-following controls.

**Forever**

![Choose your quest or follow a teammate — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v6.5.3/Media/ReleaseNotes/PartyQuestFollowingForever.png)

### Change focus with confidence

- Added a screenshot of the focus-change confirmation.

**Forever**

![Change focus with confidence — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v6.5.3/Media/ReleaseNotes/PartyQuestFocusWarningForever.png)

## 6.5.2

Quest-following preview fix.

### Test with your own quests

- Closing the Party Quest Log preview now resumes your existing real-party follow.

## 6.5.1

Clearer quest focus buttons, safer changes while following, and icons that match the native quest tracker.

### Clear focus controls

- While following, only the followed player’s active quest button stays colored. Without a follow, your buttons and teammates’ active quests stay colored. All other buttons are gray, with no fading. Teammates’ active quests remain clickable to start or switch following.

### Confirm before changing focus

- Choosing your own quest or switching teammates asks before ending the current follow. Changing or clearing quest focus through Blizzard’s tracker now asks too: QT restores the followed focus while you decide. Cancel keeps following; Change focus applies your choice. Preview the dialog with /qt preview unfollow.

### Matching quest icons

- Quest readiness now uses the same completion query as Blizzard’s tracker, fixing delivery quests that showed an in-progress icon instead of a question mark. The corrected Ready status is also included in shared Party Quest Log snapshots.

### Test with your own quests

- The compare preview now uses your real quest log with four simulated teammates and extra missing quests. Focus controls change your real Blizzard navigation; sharing stays simulated. Use a teammate’s name menu to advance their focused quest. Quests that cannot be shared now show a centered Not shareable or Shareability unknown label instead of a blank action column.

## 6.5.0

Control quest focus directly in Party Quest Log, and keep following your party through reloads.

### Quest focus buttons

- Blizzard-style quest buttons now appear in each player’s quest column, replacing focused quest titles in the headers. Click a button in your column to change your super-tracked quest. Selected buttons show each teammate’s focus; click theirs to follow them.

### Following that lasts

- Your follow choice is saved per character across reloads and waits through temporary data gaps. Fresh party updates keep your focus matched when you own the quest. Choosing your own navigation stops following, as do a departed teammate, a disbanded party, or conversion to a raid.

### When you are missing the quest

- If the player you follow focuses a quest you do not have, following stops without changing your navigation. A themed dialog explains and opens Party Quest Log so you can request the quest and follow again. Try /qt preview focus for the dialog, or /qt preview compare to test the buttons and simulated focus changes.

## 6.4.3

Fixes for quest focus and party tooltips, plus simpler map display settings.

### Your quest focus

- Your Party Quest Log header now reads your own focused quest directly, including while solo or with quest-focus sharing off. Changing your super-tracked quest updates the header without needing Refresh.

### Party tooltip rosters

- Small-party tooltips immediately list the hovered player alongside the leader while the full roster loads. The loading message appears only when other members are still missing; groups larger than five still show only the leader.

### Simpler map settings

- One Show other players on the map and minimap checkbox now controls both displays. Sharing your own location stays independent. Existing settings keep display enabled if either map was enabled, or disabled if both were off.

## 6.4.2

Thanks for using QuestTogether! This update adds more control over quest progress snapshots, player location displays, and window accessibility. Settings are easier to tune, and Discord is still the best place for feedback and support.

### Party Quest Log updates

- Player headers now show how fresh each quest snapshot is. Open a player header menu to refresh just that player without refreshing everyone.
- Filters now includes an optional auto-refresh setting. When enabled, the Party Quest Log refreshes about every 30 seconds while the real window is open.
- Refreshing keeps your search, expanded quests, horizontal position, and visible quest position when possible while new snapshot data arrives.
- Quest focus labels now explain waiting, expired and unsupported data, or say "not shared or unavailable" when QT cannot distinguish those cases. The menu also warns when following would create a loop.

### Accessibility and window layout

- Settings now includes Accessibility options for window scale from 80% to 150% and reduced motion for instant scrolling and objective expansion.
- Window scale enlarges text and controls together, but may be capped when needed to keep the full window on screen.
- The Party Quest Log and welcome window now save their size and screen-relative position per profile, and QuestTogether windows are refit after display size or UI scale changes.
- Use Reset window layout in Accessibility, or /qt resetlayout, to clear saved QuestTogether window layouts and recenter them.

### Player location controls

- World map and minimap display can now be toggled separately from location sharing, so you can hide local pins without changing what you share.
- The player location filter now offers all QuestTogether players, questing partners, or party only.
- Always show my party is on by default, so party members still appear when using the questing-partner filter if their location permissions allow it.

### Fixes and polish

- Experimental layer detection keeps the same settings and UI, with smoother request handling when local evidence changes or nearby candidates are cooling down.
- QuestTogether dialogs now handle Escape through their normal close actions, and the Party Quest Log can be assigned a key in the native Key Bindings menu with no default key set.
- Hover quest and objective rows to read their full text. The window-scale and nearby-range sliders now have brighter tracks with dark outlines for better visibility.

## 6.4.1

Experimental layer detection for nearby QT players.

### Experimental layer detection

- Enabled by default under Settings > QuestTogether > Experimental. Turn off Detect different layers to stop comparisons and hide inferred phase indicators.
- In Forever's open world, nearby compatible QT clients compare NPC observations and visible players. A phased icon marks a likely different layer; hover for details. Location sharing is required.
- Estimates can be wrong. Missing players alone are inconclusive; seeing each other or a shared player overrides the NPC estimate. Stale evidence clears automatically. Older QT clients cannot participate.

### Release screenshots

- Screenshots in release notes now upload directly to Discord so images remain visible in changelog posts.

## 6.4.0

Refined QT windows and quicker access to party quests.

### Party Quest Log

- Take a closer look at the Party Quest Log introduced in 6.3: compare up to five players in class-colored columns, see who has each quest, and spot missing quests or a party ready to turn in. Search and combine ownership, progress, and action filters; Share and Request Share are available where supported.
- Each player’s header shows their focused quest. Click a teammate’s name to follow their quest focus; following is opt-in and leaves your navigation alone when you lack their quest. Use Refresh for a fresh snapshot of remote progress. Screenshots show fictional preview data.
- Quests you own now have a small book button that opens their details in Blizzard’s Quest Log. Clicking the row still expands objectives.
- A crown marks the party leader and updates when leadership changes. Your own column stays first.

**Retail**

![Party Quest Log — Retail](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v6.4.0/Media/ReleaseNotes/PartyQuestLogRetail.png)

**Forever**

![Party Quest Log — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v6.4.0/Media/ReleaseNotes/PartyQuestLogForever.png)

### Expand everyone’s objectives

- Click a quest to expand each member’s objective counts, progress bars, and completed steps. Keep several quests expanded at once. This release makes these sections more compact, with matching class-colored headings and bodies; a typical five-player quest with two objectives each fits at the default window size. Longer quests may still need scrolling.

**Forever**

![Expand everyone’s objectives — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v6.4.0/Media/ReleaseNotes/PartyQuestObjectivesForever.png)

### Windows and minimap

- Left-click the minimap icon to open or close the Party Quest Log; right-click opens the menu. Settings is back in the menu, and the tooltip explains the shortcuts.
- Party-chat reminders, share and join requests, bubble settings, and the Discord link dialog now use QT’s scroll frame and light/dark themes, with more padding and room for slider values.
- Window dragging preserves the cursor offset, including in the compare preview. Menus and tooltips now consistently call Blizzard’s window the Quest Log.

### Preview commands

- Use /qt preview to list the window and announcement previews. The older preview commands still work; mock actions do not invite players, share quests, or send messages.
- The compare preview now shows a full five-player party, including a Hunter and Rogue, with varied objectives, focused quests, and a leader crown.

## 6.3.1

More comfortable spacing in the Party Quest Log.

### Objective panel spacing

- Expanded objective panels now have extra bottom padding so progress bars do not touch the border. Scrolling and expansion animations include the added space.
- Messages such as “No objective details available” are vertically centered beside the player’s name instead of crowding the top border.

## 6.3.0

A new Party Quest Log, shared destinations, and optional quest following make it easier to quest together.

### Party Quest Log

- Party Quest Compare is now Party Quest Log. Expand several quests at once to see each member's objectives and progress, with an overall party readiness summary.
- Search quests and combine ownership, progress, and sharing filters. Refresh updates remote snapshots; older clients can still compare quest lists but cannot provide objective details.
- Resize the parchment window and scroll smoothly. Class-colored columns, clickable padded player headers, and rounded objective panels make progress easier to read.

### Party focus and shared waypoints

- See each member's active quest beneath their name. Choose Follow quest focus from their header or QT menu to follow quests you own. Missing or cleared quests preserve your navigation; manual navigation, leaving the party, or reloading ends following.
- Other members' Blizzard waypoints appear as class-colored world-map and nearby minimap pins. Overlapping pins list every owner; Navigate here uses TomTom or native navigation. Receiving a pin never redirects you, and pins do not imply a shared phase.
- Share my focused quest, Share my waypoint, and Show party waypoints default on in Groups & Sharing, independently of public location sharing and partner status. Following is opt-in. These features require updated peers in parties of up to five, including dungeons; raids are excluded.

### Window and menu polish

- Patch notes now share the dark parchment theme, with optional Light mode. Drag or resize the window, browse cleaner history rows, and use arrows to move between releases or jump to either end. Join our Discord and Settings are in the footer.
- Player tooltips fit their content more closely. The minimap menu now separates questing tools from patch notes, log placement, and icon visibility. Settings and Send QT chat message are removed from that menu; settings remain available through /qt options.

## 6.2.3

Fewer repeated ready-to-turn-in announcements.

### Quest readiness fixes

- Quests already ready or complete when tracking starts are recorded quietly. Missing readiness data and later refreshes no longer replay already-observed ready-to-turn-in announcements.
- New completions still announce, and accepting a quest again resets its notification history. The sending player needs this update; older versions can still send bursts.

## 6.2.2

Readable quest progress in every language.

### Keep the objective details

- Quest, world quest, and bonus objective progress now keeps the sender's original wording and counts in chat and bubbles instead of replacing them with generic text such as "Objective 1: 5/5".
- Quest accepted and completed announcements still use translated labels and locally available quest titles.

## 6.2.1

Clearer control over party-chat announcements.

### Know when QT posts to party chat

- The setting under Where to Announce now clearly says that QT also posts to party chat when a member is not recognized as a QT user. It remains on by default.
- A new dialog with the QT logo appears after a short discovery delay. Choose Keep enabled or Turn off announcements before forwarding starts. Don't remind me again saves your acknowledgement for the current profile.
- The localized reminder names the affected members and can return when new unidentified members join. It disappears if they are recognized as QT users. Events held back while waiting are not replayed.

## 6.2.0

Smoother nearby dots, faster player details, and more reliable communication.

### Smoother minimap movement

- Nearby players can exchange positions through paced addon whispers. Smooth movement favors up to four closest eligible peers and respects sharing preferences, filters, ignores, and traffic limits.
- Both players need this update for nearby streams and direct hover replies. Older versions keep normal broadcasts; server delays and restrictions can still affect delivery.

### Faster discovery and party details

- Hovering a player name or dot can request fresh details directly. Requests are rate-limited, and unchanged party member lists no longer expire after two minutes.
- Recent locations, partner status, and known party details survive /reload for up to three minutes from their original samples. Entering a zone also requests a paced discovery refresh.
- Tooltips use known solo or grouped status while waiting for an exact party size. Party member rows now identify QT users with a small logo, keeping names aligned.

### Clearer localization and presentation

- Race names, ping details, quest data, and more interface text use local translations when available. Unavailable quest translations retain readable sender text; progress avoids borrowing unrelated local objective descriptions.
- Generic announcements now use the QT logo. Looking for Questing Partners is the first option in the minimap menu.

### Communication and reliability

- Comparisons, party rosters, join and share requests, and ping replies prefer direct whispers with compatible peers. Consolidated heartbeats and fewer unchanged location updates reduce redundant public traffic.
- Fixed repeated quest scans, excessive nameplate retries, dialogs that could not close during restrictions, and /qt set accepting non-toggle settings. Disabling location sharing no longer drops unrelated queued requests.

## 6.1.2

More responsive nearby player dots and clearer translated announcements.

### Minimap player dots

- Fixed missing QT player dots when the minimap does not provide a map ID. QT now uses your current map when needed.

### Faster local location updates

- Location updates now target once per second with fewer than 10 known QT users in your zone, 5–10 seconds with 10–19, and 15–20 seconds at 100. Intervals lengthen gradually between these levels; timings at 500 or more are unchanged.
- Fast updates send compact, freshly sampled locations while other player details keep their slower heartbeat. Existing traffic limits still apply, so congestion may delay delivery. Other players need this update to send faster positions.

### Clearer translated announcements

- Quest event labels such as Quest Accepted now use your language even when a local quest title or optional translation metadata is unavailable.
- When WoW cannot provide a local quest title, QT keeps the sender’s readable title. Progress messages still retain their original text when they cannot be safely reconstructed.

## 6.1.1

Cleaner context menus for players and quests.

### Context menu cleanup

- Player-name and quest-name menus no longer include the log-window shortcut. Move QuestTogether logs between the main chat window and a separate window using the minimap menu or settings.

## 6.1.0

Find parties on the map, see who is questing together, and request to join through any party member. Player tooltips now put party details front and center.

### See who is questing together

- Grouped players now have a small two-person badge on their map and minimap dots. Hover a party member to give their companions a white outline, dim unrelated dots, and show a crown on the leader. Gold Looking for Questing Partners glows remain visible.
- Player tooltips list party members with class-colored dots and names, with the crowned leader first. Parties of up to five list all members; larger groups show only the leader. These details also appear when hovering player names in the QuestTogether log.
- Your own party uses the game’s roster. Remote party details load from updated QuestTogether peers when needed, with cached results and paced requests to keep channel traffic small. Older clients retain their normal dots and basic party-size information; full remote party details require an updated peer.

### Join requests can reach the party leader

- You can request to join through a party member who cannot invite you. If their leader is running QuestTogether and available to invite, the request is redirected to the leader using the usual confirmation and automatic-approval settings.
- If the leader is not known to be using QuestTogether, the member can announce “[QT] PlayerName is requesting to join the party.” in party chat when party-chat announcements are enabled. Someone with invite permission must then invite you manually.
- The requester and forwarding member need this update for redirected requests. Existing full-party, restriction, ignore, expiry, and request-rate checks still apply.

### Cleaner player tooltips

- Party information now sits immediately below the level, race, and class line, with compact member rows and space between sections. Alliance and Horde badges are twice as large.
- The addon version appears last in the shorter vX.Y.Z format. When a location’s age is shown, Last update sits directly above the version.
- Tracked quest counts have been removed from player and minimap-button tooltips. The active quest title for players looking for questing partners is still shown.

## 6.0.2

Browse QuestTogether’s past updates in your language, with better quest-name recovery for completion announcements.

### Browse past patch notes

- The welcome window now has Older and Newer buttons, a Latest shortcut, and a History picker showing release versions and dates. Opening patch notes starts at the latest release.
- The history includes every previous published release, including the early betas. All historical notes are translated into every supported WoW locale and included in the matching repository changelogs.
- Navigation buttons disable when there is nowhere to go. Browsing older notes does not change which upgrade you have acknowledged; automatic popups still appear only for major and minor upgrades. Open the window anytime with /qt notes.

### Quest completion titles

- When a quest leaves your log before QuestTogether has a usable title, completion announcements now try the game’s available quest-title lookup before falling back to a quest ID. A recovered title is preserved regardless of turn-in and removal event order.
- Announcements still use the sender’s text when your client cannot resolve a local title. If neither client has a name available, the quest ID remains the fallback. The improved sender-side recovery applies when the sender updates.

## 6.0.1

Celebrations now stay with players you can actually see nearby.

### Nearby celebration fixes

- Reactions to another player finishing a quest or leveling up now require a matching, visible player unit. Map coordinates or a name alone no longer trigger an emote, including when devlogall is enabled.
- Incoming emotes must match QuestTogether's own celebration list. Unlisted emotes, including mountspecial and faction cheers, are ignored without choosing a substitute.
- Your own quest-completion and level-up celebrations keep their existing behavior and settings.

## 6.0.0

QuestTogether 6.0 prepares for Forever launch with a communication system designed to reduce background traffic as the community grows.

### Local activity, worldwide discovery

- Quest announcements and frequent player updates now use zone channels. Party announcements still reach your group across zone boundaries.
- Player dots remain available across the world, with slower background updates. Opening another zone on the world map temporarily subscribes to its updates.
- QT text chat stays on the global QuestTogether channel. Your Global or Zone Only chat setting still controls which messages you see.

### Less background traffic

- Presence, version, quest counts, partner status and location are bundled into compact updates. Crowded zones update less often to reduce traffic.
- Announcements are paced and take priority over background updates. Ping replies are spread out to avoid a reply burst. WoW can still delay channel delivery; this update does not guarantee instant messages.
- Player tooltips show the age of older locations. Diagnostics now report message counts, throttling and sender-reported announcement delays.

### A major update during beta

- We are making this larger communication change now in anticipation of Forever launch. Beta is the best time to make these foundational decisions, before more players depend on the old behavior.
- Version 6.0 leaves QuestTogetherAnnounce1 and no longer sends or receives on that legacy channel. It uses QuestTogether for global chat and discovery, plus zone channels for local activity.
- QuestTogether keeps its channels after your other chat channels, with the main chat channel before its zone channels. Your location-sharing, ignore-list and announcement preferences are preserved.

### Compatibility with older versions

- Please update together. Older versions cannot read the new bundled player updates or listen to the new zone channels, so mixed-version players may miss map dots, partner status and nearby quest announcements.
- Players using only the legacy channel are no longer discoverable through that channel in 6.0. Some exchanges with newer 5.x versions can still work through the shared global channel or a group, but this is partial compatibility, not the full experience.
- Manual /qt ping still uses the global channel. It can hear compatible older clients there, but it is a best-effort discovery tool, not a complete count of everyone using QuestTogether.

## 5.17.2

QT chat is easier to distinguish from quest announcements.

### White QT chat text

- Messages from players in QT chat now use white text in the chat log and overhead bubbles.
- Player names keep their class colors, and quest announcements keep their yellow text.

## 5.17.1

See more about your questing companions and check quest status directly from chat tooltips.

### More useful player tooltips

- Player-name and map-dot tooltips now show how many quests QuestTogether is monitoring, plus Solo or Party of N. Your own tooltip uses your current local state.
- The minimap tooltip now counts quests monitored by QuestTogether, matching the startup announcement instead of counting only quests watched in WoW’s tracker.
- Remote quest counts and party sizes require an updated peer. They refresh about every 80 seconds through existing heartbeat messages, with no extra messages; missing or stale reports show as unknown. Older versions continue receiving compatible version announcements.

### Quest status on hover

- Hover a quest name in QT logs to see your quest status, shareability, quest ID, and locally tracked objective progress in a tooltip beside the cursor.
- The Status menu item has been removed. Clicking a quest name still opens Share, Open in Quest Journal, Compare Party Quests, and the log-window destination action.
- The new tooltip labels are translated into every supported locale. Quest details reflect your own progress, not the sender’s quest stage.

## 5.17.0

Say hello in QT chat, find questing partners across your zone, and discover clearer player details and settings.

### Chat with other QuestTogether players

- Type /qt <text>, or choose Send QT chat message from the minimap menu. Conversations appear in QT logs and nearby overhead bubbles with a speech-bubble icon; existing slash commands still work.
- Choose Global chat (the default), Zone Only, or hide QT chat entirely. Zone Only requires a recent shared location from the sender; Global does not.
- The new QuestTogether channel works alongside QuestTogetherAnnounce1 during the transition. QT places both after your other channels when supported, with QuestTogether first; typed chat uses only the new channel.

### Find questing partners

- Turning on Looking for Questing Partners announces your search throughout your zone with a gold-glow QT icon and a smiley. Zone-wide delivery requires location sharing and respects announcement preferences; turning it off stays silent.
- Control these messages in What to Announce. A 30-second cooldown limits repeated announcements while your status and glow still update immediately. You can also choose to stop looking automatically when joining a group; this starts off.
- Shift-click the minimap button to toggle your partner search. A brighter, pulsing gold ring highlights your active search without clipping the logo.

### Choose your range and see more player details

- Nearby Range now runs from 5% to Entire Zone, with a default of 25%. It scales distance across your current zone; party members and directly visible players retain their existing behavior.
- Hover names in QT logs for the same improved tooltip as map dots: a class-colored name, level, race, class, faction emblem, partner status, tracked quest when available, and QT version. Name tooltips now appear beside your cursor.
- Your own name tooltip now shows your current super-tracked quest while looking for partners. Updated clients advertise versions about every 40 seconds using existing heartbeat messages; older clients keep their previous schedule.

### Clearer controls and announcements

- The minimap tooltip now shows your QT version, partner status, chat scope, watched quest count, nearby range, and location-sharing status.
- Settings controls now have translated explanations on hover, including dropdowns, sliders, profile actions, and color controls.
- When your client cannot resolve a localized quest title, announcements preserve the sender’s original text in both logs and bubbles instead of showing a generic quest number. Localized rendering resumes for later announcements once the title is available.

## 5.16.7

Read the same QuestTogether release notes in-game, on Discord, and in your preferred language in the changelog files.

### Consistent, multilingual changelogs

- The English changelog now shares the same release summaries and bullet points as the welcome window and Discord announcements.
- Changelog files are available for all supported locales, with existing translated release history and a preserved copy of the older handwritten English notes.
- Release checks keep the changelog files synchronized with the canonical notes and translations.

## 5.16.6

See at a glance when you are looking for questing partners.

### A glowing minimap reminder

- Your QuestTogether minimap button now pulses with the same gold logo glow as player nameplates while Looking for Questing Partners is on.
- The glow follows your partner status and stops when QT is disabled or the minimap button is hidden. Your button and logo keep their existing size.

## 5.16.5

A shorter prefix keeps party announcements compact.

### Compact party announcements

- Quest progress posted to party members without QuestTogether now starts with [QT] instead of [QuestTogether].
- Announcements still respect the chat message limit and preserve complete characters in every language.

## 5.16.4

Keep your bubble settings when leaving Edit Mode and find nearby questing companions on crowded maps.

### Bubble settings stay saved

- Closing HUD Edit Mode now preserves your QT bubble font size, display duration, and position instead of reverting them.
- The QT bubble panel now has its own Save Changes button and saved-state message. Settings apply automatically; Save Changes sets the point that Revert Changes returns to.
- After saving and making further adjustments, Revert Changes restores your last saved QT settings.

### Nearby players get priority

- When more than 128 eligible dots compete for space on the map or minimap, the closest players get priority based on distance from your character.
- When the 512-location cache fills, closer players are retained ahead of more distant arrivals. Map panning and zooming do not change proximity priority.
- These changes keep the existing dot and cache limits without sending additional communication messages.

## 5.16.3

Find the settings you need more easily and see your QuestTogether preferences at a glance.

### Settings organized around how you play

- Groups & Sharing replaces Miscellaneous, bringing partner availability, join requests, and quest-sharing approvals together.
- Celebration emotes now live under Where to Announce. Minimap visibility is under General on the main page, with debug tools and quest-log rescanning together under Troubleshooting.
- Compare Party Quests and Find Questing Partners are now the first Quick Actions. Your existing preferences are preserved.

### A more useful Quick Status

- See your partner status, location sharing and display preferences, request approvals, announcement output, and quest and player nameplate settings in linked sections.
- Check your active profile, installed version, and any detected newer version. When QT is disabled, the summary clearly identifies the settings as saved preferences.
- Click a section heading to open its settings. The summary grows to fit its text and stays current while the page is open.

## 5.16.2

Recognize QuestTogether players from their tooltips and spot questing partners more easily.

### QuestTogether player tooltips

- Hover a QT player’s character, nameplate, or unit frame to see “This player is using QuestTogether.” Players looking for questing partners also show that status and a glowing QT logo.
- The QT section matches the tooltip’s width and scale, sits clear of its health bar, and moves above the tooltip when space below is limited.

### A more visible partner glow

- The gold nameplate glow now reaches twice as far around the logo while keeping the logo itself the same size.
- Icons and glows reflect real QT users and their current partner-seeking status.

## 5.16.1

Find questing partners more easily and see which quest they are focusing on.

### A brighter partner glow

- Players looking for questing partners now have a brighter gold glow around their QT nameplate logo, with a gentle breathing pulse. The logo itself stays steady.

### See their current quest

- Hover the map or minimap dot of a player looking for questing partners to see their super-tracked quest—the single quest selected for navigation. Both players need this update.
- Quest information refreshes about every 20 seconds. It is shared only while Looking for Questing Partners and location sharing are enabled.
- Quest names use your client language when available, with the sender’s title or quest ID as a fallback. Older QT versions keep their existing dots and partner indicators.

## 5.16.0

QuestTogether now supports every WoW language and can display other players’ quest updates in your client’s language.

### Play in more languages

- Menus, settings, and patch notes now support all WoW language locales: English, German, French, European Spanish, Latin American Spanish, Brazilian Portuguese, Russian, Italian, Korean, Simplified Chinese, and Traditional Chinese.
- Latin American Spanish now has its own text instead of sharing European Spanish.

### Localized quest progress

- Supported quest events from updated QT players can appear in your client language in QT chat logs and bubbles, using local quest titles when available and the sender’s actual progress numbers.
- When a translated objective description cannot be chosen safely, QT uses a localized objective number with counts, percentages, completion, or progress status instead.
- Older QT versions and public party chat retain the sender’s wording. When WoW cannot supply a local quest title, QT keeps the source title or shows the quest ID. Same-language events keep their detailed native wording.

### Quest title polish

- Quest comparison now prefers your local quest title when available.
- Localized quest titles with non-ASCII punctuation stay clickable more reliably.

## 5.15.0

Ask to join a questing party directly from a QuestTogether player menu.

### Join a questing party

- Grouped QT players now show Request to Join instead of Invite when recent party information is available. Both players need this update; the requester must be solo.
- The recipient can send a normal WoW invitation or decline. They must have invitation permission and room in an ordinary party. You still accept the normal invitation to join.

### Optional automatic invitations

- Two new options automatically approve requests from character friends, or from other players while you are Looking for Questing Partners. Both start off and appear in the prompt and Miscellaneous settings. Battle.net account friends are not included.
- Requests expire and respect ignores, party changes, and game restrictions. QT never leaves your current group or accepts invitations for you.

## 5.14.1

Party announcements now show the full QuestTogether name.

### Party chat

- Expanded the party-chat announcement prefix from [QT] to [QuestTogether], making it easier for other players to find the addon.

## 5.14.0

QuestTogether now speaks five more languages and helps you keep party members without QT informed.

### Play in your language

- The interface is now available in German, French, Spanish, Brazilian Portuguese, and Russian. QuestTogether follows your game language, with English as the fallback.
- Settings, menus, tooltips, quest comparisons, and patch notes are translated. Quest names and progress text received from other players stay in their original language.
- Find translated release announcements in the five language-specific changelog channels on our Discord.

### Keep your whole party informed

- A new Where to Announce option sends your enabled event announcements to party chat when someone in your party has not been recognized as a QT user. It starts enabled and can be turned off in settings.
- This also works in matched instance parties. Solo play and raids are excluded, and other players’ announcements are never relayed.

## 5.13.1

This maintenance update improves quest-plate recovery, clears stale bubbles and player logos, and keeps settings and the debug window behaving consistently.

### Quest plates and player indicators

- Quest icons and health tints recover correctly after restricted views close. Delayed quest scans retain their settling time, and temporarily missing tooltip data keeps its retry budget.
- Announcement bubbles are cleaned up when a player plate disappears or is reused during combat. Protected or forbidden frames wait for safe cleanup.
- Map locations and player presence recover after disabling QuestTogether, changing zones, and enabling it again. Departed players no longer regain a QT logo from late location or partner-status withdrawals.

### Settings and window fixes

- The Looking for Questing Partners checkbox stays synchronized when status changes through commands, menus, or profile settings.
- The debug window safely finishes interrupted drag and resize gestures when restrictions lift, even after it has been hidden.

### Reliability improvements

- Strengthened tests detect forbidden frame access even when an error is caught internally.
- Release checks now refuse to publish while implementation changes remain uncommitted, helping ensure fixes actually reach the download.

## 5.13.0

Find questing partners at a glance with highlighted map dots and player logos, simpler location settings, and reminders when another player has a newer stable QuestTogether release.

### Spot questing partners

- Players looking for questing partners have a soft gold glow around their class-colored map and minimap dots.
- Their QuestTogether nameplate logo gets a soft gold glow. Highlights disappear when the status is turned off or expires.
- Player Locations settings includes Only show players looking for questing partners. It starts off and filters both maps when enabled.
- The in-game What's New window shows regular and glowing logos and map dots side by side. Gold glow means looking for questing partners.

### Simpler location settings

- Share my location and Show other players each apply to both the world map and minimap.
- Both options start enabled for new profiles. Existing location-sharing opt-outs are preserved when upgrading.

### New-version reminders

- QuestTogether notices when another player reports a newer stable addon version and prints an update reminder in your chosen QuestTogether chat window.
- The reminder is saved across characters and appears once each reload until you install the detected release or a newer one. Alpha and beta versions do not trigger reminders.
- Version announcements are small and infrequent. QuestTogether also recognizes version information in existing ping replies.

## 5.12.0

Find people to quest with using the new Looking for Questing Partners status. This update also improves minimap tooltip visibility and separates Retail War Mode and realm behavior from Forever.

### Looking for Questing Partners

- Let other QuestTogether users know you want company. Your status appears in your player menu and on map-dot tooltips; it does not enable location sharing or send invitations.
- Toggle the status from the minimap menu, Settings > Miscellaneous, or /qt lfg. Use /qt lfg on, off, or status to set or check it. It starts off and is saved per profile.
- Partner status expires when updates stop. Ignored players are excluded, and disabling QuestTogether pauses your advertisement.

### Retail and Forever

- Forever no longer shows War Mode in player-dot tooltips, quest location details, or ping output. Forever pings also omit realm labels while preserving complete player names.
- Nearby quest updates on Forever no longer require Retail War Mode information. Map dots remain visible across phases so you can find people to group with.
- Retail uses the active War Mode state when available. Unknown or unsupported War Mode is no longer reported as Off.

### More stable player dots

- Briefly missing coordinates no longer remove your dot immediately. Last reported positions remain for up to two minutes, and older reports show their age in the tooltip. Sharing opt-outs still withdraw immediately when communication is available.
- Movement broadcasts are limited to once every ten seconds, reducing location traffic. Stationary heartbeats remain every twenty seconds so older clients stay compatible.
- The location cache now retains up to 512 players. Each map still draws at most 128 visible dots, and players outside the displayed map no longer use up that drawing limit.

### Reliable player logos

- Fix missing logos on friendly player nameplates in current Forever and Retail clients by reading the current friendly-player visibility setting.
- Left-positioned logos move outward to make room for visible buffs, then return to their usual position when the buffs disappear.
- All supported QuestTogether messages now identify their sender. A bounded cache remembers players for the current UI session, so missed heartbeats no longer remove their logos. Explicit departures and ignored players are still cleared; no extra messages are sent.

### Minimap polish

- The QuestTogether minimap tooltip now uses an independent tooltip layer so it can appear over action bar UI. It hides when the button becomes unavailable or restrictions begin.

## 5.11.0

QuestTogether now adds player locations, player plate logos, focused quest comparisons, and easier Discord feedback and support. Settings let you choose what you share and what you see while quest progress stays coordinated with other QuestTogether users.

### Find QuestTogether players nearby

- Show the scroll logo beside friendly QuestTogether players when WoW's friendly nameplates are on. Player Plates are enabled by default, with a padded Left position; choose Left, Right, Top, or Prefix without changing health-bar colors.
- Class-colored player dots can appear on the world map and minimap for players sharing their location. Hover a dot for name, faction, race, class, and level; click it for the QuestTogether player menu.
- Player Locations has separate sharing and viewing switches for the world map and minimap, and all four start enabled. Presence for player plate logos can continue even when both location sharing switches are off.
- Locations refresh periodically and disappear when they expire. Both players need the updated addon; a dot does not guarantee that you share the same phase or layer.

### Compare one player or the whole party

- The player menu Compare Quests action now compares only you and the selected player, including reachable nonparty QuestTogether peers. Whole-party comparison stays available from the minimap menu, quest-name menus, and /qt compare.
- Quest sharing and share requests remain party-only. Targeted comparisons explain when a party is needed for sharing and when the selected player needs QuestTogether to respond.
- If a share request is already waiting on another player, the comparison now shows who it is waiting for after you switch targets.

### Feedback and support

- The welcome window and main settings page now include Discord — Feedback & Support. It opens a copyable invite when available, or prints the invite in chat if the link window cannot open.

### Fixes and polish

- Ignored players are now filtered more completely. New logs, bubbles, dots, comparisons, and share work are suppressed, while existing bubbles and locations are cleared when the ignore list changes.
- Fixed false quest plates caused by unavailable tooltip boundaries matching another quest's objective text.
- Turning off map or minimap sharing now retries the update after temporary communication failures. Turning off both sharing options also removes location details from other addon updates.
- Player logos clear correctly when a player's presence expires just before they leave. Whisper from map dots opens your chat window, and changing the log destination from Settings is unavailable during restrictions.

## 5.10.0

QuestTogether shares quest progress with your party and nearby players. Use the minimap button for settings, party quest comparisons, your quest journal, and these latest notes.

### Compare and share party quests

- Open Compare Party Quests from the minimap or quest and player menus, or type /qt compare. See who has each quest and how far everyone has progressed.
- All party quests appear by default. Check Hide quests I don't have to focus on quests in your own journal.
- Request shareable quests from party members using the updated addon. Requests ask permission by default; automatic sharing is an optional setting.
- Comparisons recover after map or combat restrictions. Refreshes replace older replies, and request cooldowns and failures explain when you can try again.

### Shortcuts and quest menus

- Drag the scroll-shaped minimap button to reposition it. Its menu opens settings, comparisons, the quest journal, patch notes, and the log-window destination control. Hide it from the menu and restore it in Miscellaneous settings.
- Quest-name menus offer Status, Share, Open in Quest Journal, and Compare Party Quests. Sharing and journal actions recheck the current quest and restrictions when clicked.
- Quest status links keep their titles intact after a quest leaves your log. The automatic-sharing checkbox now follows saved settings and profile changes.

### Help and latest notes

- Read the welcome and latest patch notes in their own window instead of repeated chat messages. Choose Patch Notes from the minimap menu or main Settings page, or use /qt notes, /qt changelog, or /qt patchnotes.
- The notes window opens automatically for major and minor upgrades. Patch updates still include fresh notes without opening the window automatically.
- Use /qt help for normal commands and /qt help debug for previews, diagnostics, and developer commands.

## 5.9.2

Left- or right-click a quest name in the QuestTogether log to open its menu, with Status first and Share second. Share uses the current quest-log entry without changing Blizzard's selected quest, and is unavailable when solo, restricted, or the quest cannot be shared. After a separator, the final option moves QuestTogether logs between the main and separate windows, matching QT's player-name menu.

### Changes in this release

- Make quest names in status messages clickable, including fallback titles from other players' logs. Preserve existing quest links when formatting completed quest comparisons so status details do not become part of a second, broken link.
- Validation: 521 tests pass in normal and reverse order on Lua 5.1 and 5.2. All six client API profiles, Lua and shell syntax checks, exact libchev verification, and diff checks pass. Live-client menu behavior, quest-share delivery, and engine-level taint validation remain separate.

## 5.9.1

Fixes quest tracking, quest plate visibility, task-area announcements, communication reliability, and user actions identified in the comprehensive audit.

### Changes in this release

- Prevent unrelated tooltip quest blocks from borrowing shared objective text. Preserve valid party progress and recover plates after map, instance, roster, and quest changes.
- Keep newly accepted quests and initial scans pending until readable data arrives. Preserve objective milestones, task classification, and unknown location state without false exits or duplicate entries.
- Improve localized announcements and quest comparisons, including payload limits, pacing, retries, cancellation, and shareability reporting.
- Honor native waypoint failures without tracking an old pin. Decline restricted clicks while disabled instead of losing queued work.
- Make bubble tests local previews and accept full Forever names or quoted names, while preserving exact player identity.
- Correct enable/disable and profile handling, HUD Edit Mode opening, approved celebration emotes, and diagnostics.
- Strengthen live-safe test isolation and regression coverage, correct faulty test assumptions, and make CI propagate Lua syntax failures.
- Validation: 516 tests pass in normal and reverse order on Lua 5.1 and 5.2. All six client API profiles, syntax checks, exact libchev verification, and diff checks pass. Live-client rendering, two-client delivery, and engine-level taint validation remain separate.

## 5.9.0

Celebrate your own and nearby QuestTogether players' level-ups with synchronized emotes. Add separate, enabled-by-default level-up emote toggles beside the quest completion emote settings in Miscellaneous. Nearby reactions respect the existing player scope and proximity rules.

### Changes in this release

- Remember confirmed quest-objective completion by creature type as well as individual spawn. Mobs that appear during combat stay unmarked when tooltip data is unavailable, even if an older spawn was cached as needed. Fresh unfinished objectives can restore highlighting; quest-state changes clear completion memory. Partial or inaccessible tooltip data is never treated as proof that everyone is done.
- Clear quest nameplate icons and health tint immediately when a mob's tap is denied, including during combat. Listen for ownership changes and recheck taps on health and threat updates.
- Detect newly encountered quest mobs during ordinary open-world combat using readable unit tooltip data. Refresh plates when they return from behind the camera, become your target, or are moused over. Retry delayed frames, GUIDs and tooltip quest lines with a bounded per-unit budget, cancel stale work when units are removed, and restore tint and icon together. Preserve map, instance, inaccessible-data and protected-frame guards; combat discovery does not invoke Questie or hidden tooltip UI.
- Validation: 374 offline tests pass in normal and reverse order on Lua 5.1 and 5.2. Six client API profiles, Lua syntax checks, exact library verification and diff checks pass. Completion-cache regressions reproduced the bug before the fix. Live gameplay and engine-level taint validation remain separate.

## 5.8.6

Harden character names, class names, quest titles and custom class colors against inaccessible or malformed API values. Validate optional TomTom and Questie integration data before using it, and stop reading Questie tooltip lines at inaccessible data. Normalize bubble visibility and edit-mode state to booleans before passing them to UI controls.

### Changes in this release

- Consolidate the loading-screen event handler, remove unused private arguments and an unused restriction-enum branch, and clarify callback and return-value handling. Keep modern/legacy client fallbacks and the exact private library revision intact.
- Validation: 336 tests pass in normal and reverse order on Lua 5.1 and 5.2, with expanded adapter checks across six client profiles. New regressions fail against the previous implementation. Lua parsing, exact library verification and diff checks pass. Reviewed the remaining Ketho WoW API/LuaLS diagnostics, including a separate pass without offline client mocks; retained findings have specific compatibility, guard, callback, library or fixture reasons. Live Retail and Forever gameplay validation remains separate.

## 5.8.5

Fix task/world-quest map discovery on modern clients by reading questID from C_TaskQuest.GetQuestsOnMap, while retaining the legacy API and questId field for older clients. Prefer C_ChatInfo.PerformEmote so completion emotes work when deprecated globals are disabled; safely handle missing or failing emote APIs.

### Changes in this release

- Remove an unused party-roster fingerprint calculation and unused local variables. Extend offline client checks to cover modern and legacy task/emote APIs, API precedence, inaccessible quest data, and missing/failing APIs. Validation: 334 tests pass in normal and reverse order on Lua 5.1 and 5.2, plus the expanded API checks on six client profiles, Lua parsing and exact library verification. Gameplay validation in Retail and Forever remains separate from offline checks.

## 5.8.4

Repository housekeeping: keep local development notes outside the tracked source and release packages. Gameplay behavior is unchanged.

### Changes in this release

- Repository housekeeping: keep local development notes outside the tracked source and release packages. Gameplay behavior is unchanged.

## 5.8.3

Announce the installed version, supported clients and settings command once per login or UI reload. Include addon-specific CurseForge and GitHub feedback links; clicking a link opens a native-style copy window. Share message behavior and safe copy UI through private libchev 1.2.0. If link registration or the copy window is unavailable, show the full URL in chat. An unavailable welcome helper cannot interrupt normal addon startup.

### Changes in this release

- Validation: 334 tests pass in both orders on Lua 5.1 and 5.2, with client API checks, Lua parsing and exact library vendor verification. NoPoizen smoke simulations exercise both feedback links on all seven client/ruleset profiles. Live rendering remains a separate check.

## 5.8.2

Isolate test fixture GUID lookups from nearby players. Fix two false failures in /qt test when a real unit occupies the nameplate token used by the tooltip and cached-icon checks. Gameplay nameplate behavior is unchanged.

### Changes in this release

- The offline environment now includes that token collision and reproduces both failures without the fixture fix. All 333 tests pass in both orders on Lua 5.1 and 5.2 after the fix; six client API profiles also pass. In-game confirmation remains separate.

## 5.8.1

Show Blizzard's quest marker beside QuestTogether in the AddOns list instead of the default question mark.

### Changes in this release

- Show Blizzard's quest marker beside QuestTogether in the AddOns list instead of the default question mark.

## 5.8.0

Support current Classic clients with correct quest-acceptance payloads, guarded objective API fallbacks, honest unknown shareability, flavor metadata and six-client API regression checks. Preserve Retail/Forever behavior and shared debug utilities.

### Changes in this release

- Validation: 333 tests pass in both orders on Lua 5.1 and 5.2, with six client profiles, Lua parsing and exact private-library vendor checks. NoPoizen client smoke checks and package verification also pass. Live validation of the new adapters remains pending.
- See CLIENT_COMPATIBILITY.md for source evidence, scope and validation limits.

## 5.7.7

Keep overlapping debug consoles and their controls in one native stacking group through private libchev 1.1.3. Category menus stay with their owning console.

### Changes in this release

- Default quest objective icons to the left of the nameplate. Existing saved icon positions remain unchanged.
- Respect Forever's “My Last Name” setting when displaying your character's name. Keep other players' surnames visible, matching the native setting's scope. Use full names consistently for communications, group membership, nameplate matching, and social actions while preserving existing profile and personal bubble position keys.
- Fix duplicate local quest announcements caused by receiving your own channel message under a different full-name format. Regression coverage exercises the local announcement followed by its channel and party echoes, including another character with the same first name.
- Validation: 331 tests pass in both orders under Lua 5.1/5.2. Live confirmation of the new icon default and multi-window interaction remains separate.

## 5.7.6

Use the same private libchev 1.1.2 debug console across all three addons, including category/search filters, copy controls, test results, diagnostic reports, timestamps when available, and a single final test summary. Fix stretched native frame artwork with explicit texture bounds.

### Changes in this release

- QuestTogether supplies its own quest diagnostics and isolated tests while the shared library owns the console and generic debug behavior. Run /qt test, /qt debug, or /qt diagnostics.
- Validation: 324 tests pass in both orders on Lua 5.1/5.2. The user confirmed the corrected frame appearance in-game. Other live restriction and gameplay validation remains separate.

## 5.7.6-beta.3

QuestTogether 5.7.6-beta.3 updates the embedded shared debug console to libchev 1.1.1.

### Changes in this release

- Restores the native WoW-style window appearance across the addons' shared console.
- Removes the duplicate test-summary line while retaining the final summary in bounded history.
- Keeps the common search, category, copy, scrolling, test, and diagnostic behavior and existing restriction guards.
- The user reported all 324 QT tests passing in Forever 1.60.1 build 70009 on beta.2. QT's seven live-loaded test files were also audited for invalid arithmetic; no NaN-generation or division-by-zero fixtures were found. That earlier live test result does not validate this new appearance change.
- After /reload, open /qtd, run /qt test, and check the window appearance and single summary. Live rendering and restriction/taint behavior for this revision still need client verification.
- Validation: all 324 cases pass forward/reverse on actual Lua 5.1.5 and 5.2.4, each CLI run emits one summary, and the extracted 26-file installable ZIP passes on both versions. All 23 Lua files parse; all 22 TOC entries and the vendor manifest verify. Formatting and diff checks pass. Library pin: 2feea04bab60ba1c1b91bd01ab8a58ce02e091a9. No QT GitHub CI is configured; upstream library CI passed.

## 5.7.6-beta.2

QuestTogether 5.7.6-beta.2 replaces its separate debug window with the shared libchev v1.1 console used across the addons. The embedded library is included; no separate installation is required.

### Changes in this release

- Shared category filtering, fuzzy/quoted search, copy/select, clear, reload, tests, diagnostics, and scroll-following behavior.
- /qt test opens the current results; repeated runs replace old TEST history and clear stale search filters.
- /qt diagnostics [questID] and /qt diag [questID] rebuild the current cached report in the same console, retaining recent events within the shared export budget.
- Shared restriction and owned-frame guards replace QT's old console callbacks and dropdown implementation.
- Quest state, announcements, nameplates, comms, and QT-specific test isolation remain owned by QuestTogether.
- This is a beta release. Live Retail/Forever rendering and taint behavior still need verification. After /reload, run /qt test and /qt diagnostics, then exercise category/search, copy, clear, resize, scrolling, repeated test runs, and switching between reports and logs. Include combat/restriction transitions and your usual addon set.
- Validation: 324/324 tests pass in both orders under Lua 5.1.5 and 5.2.4. All 23 Lua files parse, all 22 TOC entries validate, and the pinned library manifest verifies. The installable ZIP was extracted and passed all 324 cases using the separate offline harness. Library pin: 1f2cd0eaabb692fd0befd51dbdadeb7e07beb3c6.

## 5.7.6-beta.1

QuestTogether 5.7.6-beta.1 embeds libchev v1.0.0 to share logging, diagnostics, callback guards, deferred-work mechanics, and test execution with the other Together addons. The library is included; no separate addon installation is needed.

### Changes in this release

- Diagnostic reports include common client/addon/library information and retain the newest events when the copy window fills.
- Quest, party, nameplate, and restriction behavior remains owned by QuestTogether, with isolated per-addon runtime stores.
- Coordinate links remain usable while QT is disabled when restrictions allow them; queued background work stays paused and stale timers are discarded.
- /qt test now includes 315 cases: the existing 300, ten shared library checks, and five integration regressions.
- Validation: all 315 tests pass in both orders under Lua 5.1.5 and 5.2.4; Lua syntax, TOC load order, and the embedded revision/hash manifest pass. Embedded libchev source: 09ac76eb6fe8e9589b809188652950c3cd9e444c.
- This is a beta release. Live Retail/Forever UI rendering and taint behavior after this extraction still need verification. After reloading, run /qt test and /qt diagnostics, then exercise quests, progress bubbles, nameplates, and coordinate links across combat, zoning, disable/re-enable, and reload with your usual addons. The earlier Retail 300-test confirmation applied to v5.7.5.

[Earlier handwritten changelog](changelogs/legacy-enUS.md)
