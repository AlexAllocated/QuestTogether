-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.12.0",
	welcome = "QuestTogether does less work in the background, and quest difficulty is easier to spot in every theme. Your current settings carry over.",
	sections = {
		{
			title = "Less background work",
			items = {
				"QT checks party quest progress and outgoing messages when something changes or an update is due. It also reuses the quest tracker layout and skips repeated checks on minimap pins. CPU savings vary with your setup and what’s happening in game.",
				"If you notice a slowdown, run /qt diagnostics and choose the performance check. The report now includes anonymous measurements for individual features.",
			},
		},
		{
			title = "Quest difficulty at a glance",
			items = {
				"Known quest levels in the Party Quest Log now appear on colored badges. Gray, green, yellow, orange and red follow Blizzard’s difficulty ratings, including on visible quest chain steps. Titles use shades suited to your theme. A plus sign still means a group is recommended.",
				"Quest statuses and progress bars stand out more clearly. The Party Objective Tracker now gives its title a background that follows your opacity setting and disappears at zero opacity.",
			},
		},
	},
}
