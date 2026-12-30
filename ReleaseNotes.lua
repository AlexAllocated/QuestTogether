-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.14.0",
	welcome = "QuestTogether does less work in the background and can recover more reliably when party updates stop arriving.",
	sections = {
		{
			title = "Keeping up with your party",
			items = {
				"When both players update, QT can check several quests in one request. It still checks quests individually with players on older versions.",
				"The Party Quest Log and Party Objective Tracker now agree on when progress is out of date. Old counters can no longer override a newer quest status.",
				"QT spends less time checking messages that are waiting to go out. Saving settings without changing them keeps party sync running.",
			},
		},
		{
			title = "Sounds and troubleshooting",
			items = {
				"If you have sounds enabled, you can now hear the alert when a party member announces finding an item that starts a quest.",
				"If progress looks wrong, run /qt diagnostics before reloading. The report distinguishes old counters from missing ones, and QT can retry a lost delivery confirmation.",
			},
		},
	},
}
