local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Controller", depends = { "Settings", "Focus", "Maps" },
	start = function(f, a)
		f:On("Settings","controller",function()
			a:QueueQuestFocusRefresh()
			a:WakeFeature("Maps","UpdatePlayerLocationHover")
		end)
	end,
})
