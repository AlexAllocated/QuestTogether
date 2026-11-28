-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.2.2",
	welcome = "Keep quest and party updates flowing, even with the map open or combat underway.",
	sections = {
		{
			title = "Quest progress and party comparisons",
			items = {
				"Readable quest progress, completion history and comparison replies now keep updating while the map is open or during combat, instead of waiting for the interface to clear.",
				"Fixed cases where a failed or retired comparison request could leave another player’s PQL column stuck on Loading. Temporarily unreadable quest data also keeps its last valid progress until it can be read again.",
				"Location, party membership and focus reports can continue during UI restrictions. Actions that change your focus still respect their own restrictions.",
			},
		},
		{
			title = "Nameplates and buff thanks",
			items = {
				"Quest nameplate detection is no longer disabled simply because you entered a dungeon or opened the map. It uses available unit data while respecting actual frame and data restrictions.",
				"With auto-thanks enabled, entering combat no longer cancels a pending thank-you. QT can thank a buff caster during combat when their identity and the buff are readable and chat is available; existing cooldowns still apply.",
			},
		},
	},
}
