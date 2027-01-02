-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Windows", depends = { "Settings", "QuestItems" },
	start = function(f, a)
		-- Mouseover wakes immediately. A slower fallback covers unit frames
		-- that show a tooltip without a native mouseover transition.
		a:WatchFeature(f,"UpdatePlayerTooltipBadge",function(host, now)
			local badge = host.playerTooltipBadge
			return now + (badge and badge.name and .2 or 1)
		end,nil,.2)
		a:WatchFeature(f,"UpdateChatLogPlayerTooltip",function(host,now)
			if host.chatLogPlayerTooltipState and host.chatLogPlayerTooltipState.hovered then return now+.2 end
		end,nil,false)
	end,
	stop = function(a)
		a:HideChatLogPlayerTooltip()
		a:HidePlayerTooltipBadge()
	end,
})
