-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.5.2",
	welcome = "Smoother background updates during combat and dungeon runs.",
	sections = {
		{
			title = "Performance fixes",
			items = {
				"QT now spreads heavier background work across frames to help prevent script timeouts. Party synchronization and announcements remain enabled during combat.",
				"Removed repeated cleanup of hidden minimap markers and unnecessary send-queue scans when no send credit is available.",
				"Improved recovery across loading screens and added timing diagnostics to help identify slow or interrupted updates.",
			},
		},
	},
}
