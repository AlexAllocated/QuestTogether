-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Quests", depends = { "Settings", "Party" },
	start = function(f, a)
		a:WatchFeature(f,"UpdateNativeQuestLineWait",function(host,now)
			local s=host.questChainProviderState
			if s and s.nativeDeadline and s.nativeDeadline>now then return s.nativeDeadline end
		end,nil,.2)
		a.commitQuestRevision=f:Store("snapshot",nil)
		f:Own(function() a.commitQuestRevision=nil end)
	end,
})
