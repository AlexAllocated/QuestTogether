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
		-- Active streams need 200 ms samples. A solo peer without leases
		-- needs only the next candidate scan. Native roster changes and
		-- newly accepted subscriptions wake the producer immediately.
		a:WatchFeature(f, "UpdatePlayerCommunications", function(host, now)
			local streams = host.nearbyStreamState
			if not streams or next(streams.wanted) or next(streams.subscribers)
				or #(host.partyMemberOrder or {}) > 1 then return now + .2 end
			return now + .5
		end, nil, .2)
		f:On("Party", "roster", function() a:WakeFeature("Locations", "UpdatePlayerCommunications") end)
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
