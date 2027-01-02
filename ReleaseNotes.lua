-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.14.3",
	welcome = "Check which quests use the items in your bags before you make room.",
	sections = {
		{
			title = "Quest Item Cleanup",
			items = {
				"Open /qt cleanup to see related quests and how many stacks need review. You can mute the notices that appear after a quest leaves your log.",
				"QT keeps active and unverified items out of cleanup. You must confirm each stack before deleting it.",
			},
		},
		{
			title = "Commands and videos",
			items = {
				"If another addon uses /qt, open settings with /questtogether instead.",
				"Browse QuestTogether, ChocolateBars and NoPoizen in one window. Watch both introductory videos without installing another addon.",
			},
		},
	},
}
