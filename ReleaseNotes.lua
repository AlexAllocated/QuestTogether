-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.10.7",
	welcome = "The Party Quest Log can now recover when player names arrive late or a comparison gets interrupted.",
	sections = {
		{
			title = "Party sync",
			items = {
				"QT checks incomplete names again and retries interrupted requests automatically. If a reply is slow, you’ll see “Waiting for reply” in the player’s column.",
				"Hovering a quest can bring its objectives ahead of background requests. If sync stalls, /qt diagnostics now shows where each comparison is waiting.",
			},
		},
		{
			title = "Tracker and map",
			items = {
				"When a party member’s progress goes stale, the tracker uses Blizzard’s counters if it can match them to that player. QT also retries if it can’t read your own progress.",
				"Map tooltips show how many members of a cached party are known. On Retail, quest chain icons stop spinning even if the game never sends the data.",
			},
		},
	},
}
