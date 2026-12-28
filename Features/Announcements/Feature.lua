-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Announcements", depends = { "Network", "Quests" },
	start = function(f, a)
		f:On("Network","channelOrder",function() a:WakeFeature("Announcements","UpdateAnnouncementChannelOrder") end)
		f:On("Quests","starterLoot",function() a:WakeFeature("Announcements","UpdateQuestStarterItems") end)
		a:WatchFeature(f,"UpdateAnnouncementChannelOrder",function(host,now)
			local s=host.chatChannelOrderState
			return math.max(now+.2,s and s.nextAt or 0)
		end,nil,.2)
		a:WatchFeature(f,"UpdateQuestStarterItems",function(host,now)
			local state=host.questStarterItems
			if state and next(state.pending) then return now+.2 end
		end,nil,false)
	end,
})
