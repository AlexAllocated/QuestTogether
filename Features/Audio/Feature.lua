-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Audio", depends = { "Settings" },
	start = function(f, a)
		f:On("Settings","profile",function() a:UpdateQTAudio() end)
		a:WatchFeature(f,"UpdateAutoThanks",function(host,now)
			local s=host.autoThanksState
			if s and (s.dirty or not s.baseline or next(s.pending)) then return now+.2 end
		end,nil,.2)
	end,
	stop = function(a)
		a:ResetAutoThanks()
	end,
})
