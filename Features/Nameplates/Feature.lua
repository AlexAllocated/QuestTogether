local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Nameplates", depends = { "Settings", "Quests", "Announcements" },
	start = function(f, a)
		f:On("Settings","nameplates",function() a:RefreshNameplateAugmentation() end)
	end,
})
