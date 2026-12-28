-- Settings commits one revision per validated transaction. Revocations run synchronously first.
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Settings", depends = {},
	start = function(f, a)
		local publish=f:Store("profile",0)
		local revision=0
		function a:CommitFeatureSettings(changed,all)
			if all then revision=revision+1; publish(revision) end
			if all or changed.nativeGamepadNavigation then f:Changed("controller") end
			if all or changed.showPlayerLocations or changed.showWorldMapData or changed.sharingAudience then
				f:Changed("visibility")
			end
		end
		f:Own(function() a.CommitFeatureSettings=nil end)
	end,
})
