-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.6.0",
	welcome = "Bring your party’s quest progress into FlareUI, with QT hover details and focus controls alongside its quest tracker. The Party Quest Log also gets a clearer map shortcut.",
	sections = {
		{
			title = "Party progress in FlareUI",
			items = {
				"QT automatically detects FlareUI when its public quest-tracker API is available. In /qt settings, open “Party Tracker & Focus” and set “Display” to “Hovered Quest” or “Focus and Hover”.",
				"Hover a quest title or its objectives to see the Party Objective Tracker instead of FlareUI’s quest tooltip. Partially visible rows work too, and the panel stays aligned with the title as you move over indented objectives.",
				"The handoff avoids a brief flash of FlareUI’s tooltip. Quest-item and focus buttons keep their own behavior; display modes without QT hover retain the original tooltip.",
			},
			tip = {
				label = "Tip:",
				text = "Trying it on your own? Turn off “Hide when not in a party” under “Party Tracker & Focus” to see the panel while solo.",
			},
		},
		{
			title = "Focus controls and clearer navigation",
			items = {
				"Party focus rings and follower markers appear beside FlareUI quests and use QT’s existing follow controls. In HUD edit mode, the focused quest panel can also snap to the active supported tracker.",
				"The Party Quest Log’s book shortcut is now an outlined map icon. It still opens the quest in Blizzard’s quest log and map.",
				"Other tracker authors can integrate through the documented public registration API. Each tracker still needs an adapter; installing an arbitrary tracker does not automatically add support.",
			},
		},
	},
}
