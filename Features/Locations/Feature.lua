-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
-- A location sample is shared only within one producer transaction.
function QT:UpdatePlayerCommunications()
	local sample
	if rawget(self,"geographicCommsState") then sample=self:UpdateGeographicComms()
	else self:BroadcastPlayerLocation() end
	self:UpdateNearbyStreams(sample)
end

QT:RegisterFeature({
	name = "Locations", depends = { "Network", "Party" },
	start = function(f, a)
		a:WatchFeature(f,"UpdatePlayerCommunications",.2,nil,.2)
		a:WatchFeature(f,"UpdatePlayerDetailsInterests",function(host,now)
			local s=host.playerDetailsState
			if s and next(s.interests) then return now+.2 end
		end,nil,.2)
		a:WatchFeature(f,"UpdatePlayerPhaseObservations",1,nil,.2)
		a:WatchFeature(f,"UpdateQTPlayerPresence",.5,nil,.2)
		a:WatchFeature(f,"PrunePlayerLocations",1,nil,.2)
	end,
	stop = function(a)
		a:ResetNearbyStreams()
		a:ResetPlayerPhases()
	end,
})
