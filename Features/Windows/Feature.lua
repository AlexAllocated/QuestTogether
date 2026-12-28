-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Windows", depends = { "Settings" },
	start = function(f, a)
		a:WatchFeature(f,"UpdatePlayerTooltipBadge",.2,nil,.2)
		a:WatchFeature(f,"UpdateChatLogPlayerTooltip",function(host,now)
			if host.chatLogPlayerTooltipState and host.chatLogPlayerTooltipState.hovered then return now+.2 end
		end,nil,false)
	end,
	stop = function(a)
		a:HideChatLogPlayerTooltip()
		a:HidePlayerTooltipBadge()
	end,
})
