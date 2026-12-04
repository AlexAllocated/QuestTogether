-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.5.1",
	welcome = "A quick fix for the startup error introduced in 10.5.0.",
	sections = {
		{
			title = "Startup fix",
			items = {
				"Fixed a protected-action error during login on Forever. QT now checks combat-log access before registering its healing detector.",
				"Correction to 10.5.0: automatic thanks for healing is unavailable on Forever because the required combat-log access is blocked. Thanks for buffs and resurrection remain available.",
			},
		},
	},
}
