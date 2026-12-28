-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Focus", depends = { "Quests", "Party" },
	start = function(f, a)
		local function cadence(host,now)
			return now+(#(host.partyMemberOrder or {})>1 and .2 or 1)
		end
		f:On("Party","roster",function()
			a:WakeFeature("Focus","UpdatePartyNavigation")
			a:WakeFeature("Focus","UpdatePartyQuestFocusIndicators")
		end)
		a:WatchFeature(f,"UpdatePartyNavigation",cadence,nil,.2)
		a:WatchFeature(f,"UpdatePartyQuestFocusIndicators",cadence,nil,.2)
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
