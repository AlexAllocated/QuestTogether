-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.4.0",
	welcome = "A smoother party tracker and clearer themes make it easier to follow your next objective.",
	sections = {
		{
			title = "A smoother Party Objective Tracker",
			items = {
				"Open /qt and choose the Party Objective Tracker display mode: Focused Quest, Hovered Quest, or Focus and Hover. Hover modes now replace Blizzard’s quest tooltip automatically; Hidden and focus-only modes leave the native tooltip available. The separate tooltip-placement and replacement options have been removed.",
				"Hover anywhere over a quest’s title or objectives in Blizzard’s tracker to see the party tracker beside that quest block. Focus and quest-item buttons keep their own behavior. Snapping beside the objective tracker now applies only to the focused panel’s resting position.",
				"The panel moves smoothly between hovered quests and its focused position, returning when you finish hovering. Hover-only panels fade away after a short delay; setting, clearing and changing focus also use gentle fades. Enable Reduce motion to skip these transitions.",
			},
		},
		{
			title = "Clearer themes",
			items = {
				"Text, status labels, class colors and quest difficulty colors are easier to read across QT and DialogueUI’s light and dark themes. Softer selection and class backgrounds and cleaner light-theme text help important details stand out.",
				"DialogueUI Light gives the party tracker more bottom padding so objectives stay above the parchment curl.",
			},
		},
		{
			title = "Better tracker diagnostics",
			items = {
				"/qt diagnostics now includes read-only information to help investigate Blizzard objective-tracker errors. The reported aura-related taint error is still under investigation; this release does not claim to fix it.",
			},
		},
	},
}
