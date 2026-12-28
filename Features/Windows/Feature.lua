-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Windows", depends = { "Settings" },
	start = function(f, a)
		a:WatchFeature(f,"UpdatePlayerTooltipBadge",.2,nil,.2)
		a:WatchFeature(f,"UpdateChatLogPlayerTooltip",.2,nil,.2)
	end,
	stop = function(a)
		a:HideChatLogPlayerTooltip()
		a:HidePlayerTooltipBadge()
	end,
})
