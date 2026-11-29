-- Generated from release_notes.json by scripts/check_release_notes.py --write.
-- Edit the JSON source, then regenerate this file.
local QuestTogether = _G.QuestTogether

QuestTogether.releaseNotes = {
	version = "10.3.0",
	welcome = "Give your questing windows a fresh look with a theme that matches DialogueUI, plus a little more breathing room throughout.",
	sections = {
		{
			title = "Match your DialogueUI theme",
			items = {
				"QT’s familiar themes are now named QT Dark and QT Light. Your existing choice stays selected.",
				"To try the new look, install and enable DialogueUI, reload, then open /qt → Appearance & Accessibility → Theme and choose DialogueUI.",
				"Your Party Quest Log and preview, release notes, dialogs and party tracker use DialogueUI’s installed artwork and text colors. Its settings control light or dark appearance and the size of the parchment details; QT keeps its own controls and layouts.",
				"DialogueUI is optional. If it is unavailable, the dimmed choice offers an installation notice and a copyable CurseForge address without changing your theme. If you disable it later, QT falls back to your last QT theme.",
			},
		},
		{
			title = "More comfortable windows",
			items = {
				"The Party Quest Log title and icon have more space above them.",
				"Patch-note buttons and the preset Apply button now sit inside the content area, above the decorative bottom edge, across all themes.",
				"Opening PQL, a player comparison or a preview now applies the selected theme before showing the window, removing the brief flash of the default appearance.",
			},
		},
	},
}
