-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Diagnostics", depends = { "Network" },
	start = function(f, a)
		a:WatchFeature(f,"TickDiagnosticSession",function(host,now)
			if rawget(host,"diagnosticSession") then return now+.2 end
		end,function(host) return rawget(host,"diagnosticSession") end,false)
	end,
})
