-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.5.0",
	welcome = "More useful party progress, and more ways to say thanks!",
	sections = {
		{
			title = "Party progress, even without QT",
			items = {
				"The Party Objective Tracker can now show the progress Blizzard provides when a party member?s QT details are unavailable?even if that player does not use QuestTogether. This replaces ?Loading? whenever the game has useful information to show.",
				"Keep using your usual focused-quest or hover display. Native progress updates automatically, while QT?s detailed objectives and confirmed completion still take priority. Available information depends on what the game exposes.",
			},
		},
		{
			title = "Thank the players who lend a hand",
			items = {
				"Auto-thanks now celebrates effective healing from players outside your group, plus their resurrections once you accept and return to life. Repeated healing is grouped; declined or expired resurrection offers do not trigger thanks.",
				"Open QT settings ? Emotes ? ?Automatically thank helpful players? to control buffs, heals and resurrection thanks together. Your existing auto-thanks preference is preserved.",
				"QT uses the shared friendly emote pool, a short random pause and movement-aware choices. All thanks share cooldowns, and detection requires readable game data and available chat.",
			},
		},
	},
}
