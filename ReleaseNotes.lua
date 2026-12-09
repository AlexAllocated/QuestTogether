-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.5.4",
	welcome = "Quest chain support on WoW: Forever stays compatible with the new QuestieDB lookup.",
	sections = {
		{
			title = "QuestieDB compatibility",
			items = {
				"QuestTogether now uses QuestieDB’s new lookup for quest chains when it’s available.",
				"Older QuestieDB versions still work. No settings changes needed.",
			},
		},
	},
}
