-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.10.0",
	welcome = "Choose how your character celebrates and says thanks. You can now leave out any automatic emote that feels out of character.",
	sections = {
		{
			title = "Emote manager",
			items = {
				"Open Emotes → Emote manager. To stop roaring or clucking entirely, leave All occasions selected and uncheck /roar or /chicken.",
				"All 21 emotes start selected. Each profile has five lists. Two cover your quest completions and level-ups, two cover reactions to nearby players doing the same, and one covers automatic thanks.",
				"An asterisk marks emotes that require standing still. If you're moving or a nearby player uses an emote you excluded, QT picks another eligible emote from your list. If none fit, it skips the reaction.",
			},
		},
	},
}
