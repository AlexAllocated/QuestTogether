-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.2.3",
	welcome = "A quick fix to keep your chat focused on questing.",
	sections = {
		{
			title = "No more warning spam",
			items = {
				"Fixed the repeated availability warnings and recovery messages that could flood chat when entering or leaving combat.",
				"QT warnings and errors now stay in the debug log instead of appearing in chat or being forwarded to error popups. Normal quest announcements and action confirmations continue as usual.",
				"No settings changes are needed. Use /qt debug whenever you want to inspect the log.",
			},
		},
	},
}
