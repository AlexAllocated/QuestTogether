-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.4.4",
	welcome = "Quieter background communication and smoother player discovery.",
	sections = {
		{
			title = "Chat and player discovery",
			items = {
				"Improved protection against repeated player-not-found messages from QT’s background communication, including when another addon changes chat colors or removes a chat filter.",
				"Background discovery briefly leaves recently whispered players alone while continuing to look for other players. Errors from your own whispers remain visible.",
			},
		},
	},
}
