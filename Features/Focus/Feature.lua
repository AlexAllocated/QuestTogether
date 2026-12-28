-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Focus", depends = { "Quests", "Party" },
	start = function(f, a)
		a:WatchFeature(f,"UpdatePartyNavigation",.2,nil,.2)
		a:WatchFeature(f,"UpdatePartyQuestFocusIndicators",.2,nil,.2)
		a:WatchFeature(f,"UpdateQuestFocusWindow",.2,nil,.2)
		local function refresh() a:QueueQuestFocusRefresh() end
		f:On("Quests","snapshot",refresh)
		f:On("Party","progress",refresh)
		a:WatchFeature(f,"RefreshPartyQuestFocusIndicatorGeometry",function(host,now)
			local state=host.partyFocusIndicatorState
			if state and #state.rows>0 then return now end
		end)
	end,
	stop = function(a)
		a:ResetPartyNavigation()
		a:ResetPartyQuestFocusIndicators()
		a:ResetQuestFocusWindow()
		a.questFocusEditing,a.questFocusEditBaseline=nil,nil
	end,
})
