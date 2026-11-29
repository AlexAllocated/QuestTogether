-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.4.1",
	welcome = "Clearer quest status and a more readable Party Objective Tracker.",
	sections = {
		{
			title = "Consistent ready status",
			items = {
				"When a quest is confirmed ready to turn in but its objective details still say unfinished, POT and PQL now show the ready status instead of contradictory counters. This applies to you and other players. Consistent completed details remain visible; QT does not invent completion counts.",
			},
		},
		{
			title = "A more readable POT",
			items = {
				"Enlarged status icons, normal-sized WoW UI body text and a larger heading make the Party Objective Tracker easier to read. Spacing adjusts to keep icons and text aligned.",
			},
		},
	},
}
