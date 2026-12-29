-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "QuestLog", depends = { "Quests", "Party" },
	start = function(f, a)
		local function visible(host) return host.partyQuestCompareSession end
		local function check(host,now) if visible(host) then return math.max(now+.2, host.partyQuestCompareSession.nextFreshnessUpdate or 0) end end
		a:WatchFeature(f,"UpdatePartyQuestCompareFreshness",check,visible,.2)
		a:WatchFeature(f,"UpdatePartyQuestCompletion",function(host,now)
			if visible(host) then return math.max(now+.2,host.partyQuestCompareSession.nextHistoryUpdate or 0) end
		end,visible,.2)
		local generation=f:Select("Quests","snapshot")
		f:On("QuestLog","open",function()
			a:WakeFeature("QuestLog","UpdatePartyQuestCompareFreshness")
			a:WakeFeature("QuestLog","UpdatePartyQuestCompletion")
		end)
		local function refresh() if a.partyQuestCompareSession then a:QueuePartyQuestCompareRender() end end
		f:On("Quests","snapshot",function() if generation() then refresh() end end)
		f:On("Party","summary",refresh)
	end,
})
