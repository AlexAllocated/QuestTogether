-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.11.0",
	welcome = "QuestTogether can now help you investigate a problem on your own or test a connection with your party.",
	sections = {
		{
			title = "When someone stays on Loading",
			items = {
				"Choose Troubleshoot from the QT button menu or type /qt diagnostics or /qt diag. Pick a topic or Check everything. For party sync, you can invite players with the updated addon. Anyone who accepts automatically sends anonymous test results back to you.",
				"If you get no reply, run the checks separately on each computer. Use Copy report to share results without character names or IDs. Nothing goes to the developer automatically.",
			},
		},
		{
			title = "Readability and controller support",
			items = {
				"Improved contrast in the Party Quest Log, tracker, patch notes and diagnostic wizard across QT, DialogueUI and all 25 ChocolateBars flavors.",
				"A blocked map pin action no longer switches off QT controller navigation. WoW may still report the blocked action.",
			},
		},
	},
}
