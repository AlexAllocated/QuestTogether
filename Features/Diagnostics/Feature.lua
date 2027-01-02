-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Diagnostics", depends = { "Network", "Party", "QuestItems" },
	start = function(f, a)
		a:WatchFeature(f,"TickDiagnosticSession",function(host,now)
			local s = rawget(host,"diagnosticSession")
			if s and (s.phase == "consent" or s.phase == "running") then return now+.2 end
		end,function(host) return rawget(host,"diagnosticSession") end,false)
	end,
})
