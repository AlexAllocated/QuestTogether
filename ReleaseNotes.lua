-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.6.1",
	welcome = "Better diagnostics for the reported world-map error.",
	sections = {
		{
			title = "World-map investigation",
			items = {
				"/qt diagnostics now reports ownership information for Blizzard's map and quest-detail state. If WoW blocks a QT-attributed map-pin operation, QT also saves a limited snapshot in its debug log, without adding chat messages.",
				"This update helps investigate the reported combat error when closing the world map. The underlying cause has not yet been confirmed or fixed.",
			},
		},
	},
}
