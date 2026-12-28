-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
function QT:WakeCommunication()
	self:WakeFeature("Network","UpdateCommunicationRuntime")
end

QT:RegisterFeature({
	name = "Network", depends = { "Settings" },
	start = function(f, a)
		a:WatchFeature(f, "UpdateCommunicationRuntime", function(host, now)
			return host:NextCommunicationDeadline(now)
		end)
		f:On("Settings","profile",function() a:WakeCommunication() end)
	end,
})
