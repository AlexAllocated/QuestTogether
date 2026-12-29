-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Party", depends = { "Network" },
	start = function(f, a)
		local publish = f:Store("summary", 0)
		local revision = 0
		a.publishPartySummary = function()
			revision = revision + 1
			publish(revision)
		end
		f:Own(function() a.publishPartySummary = nil end)
		a:WatchFeature(f,"CheckGroupReception",function(host)
			return host.groupReception and host.groupReception.retryAt
		end,function(host) return host.groupReception and host.groupReception.retryAt end)
		a:WatchFeature(f,"RecoverPartyRoster",function(host) return host.partyRosterRetryAt end,
			function(host) return host.partyRosterRetryAt end)
		a:WatchFeature(f,"UpdatePartyQuestSync",function(host,now)
			local s=host.partyQuestSyncState
			if not s then return now+1 end
			local due=now+5
			for _,m in pairs(s.members) do
				if m.requestId or m.requesting or m.forceRefresh then return now+.2 end
				due=math.min(due,math.max(now+.2,m.nextRequest or 0))
			end
			return due
		end,nil,.2)
		a:WatchFeature(f,"UpdatePartyQuestProgress",function(host,now)
			if next(rawget(host,"partyQuestProgress") or {}) then return host.partyProgressDue or now+.2 end
		end,nil,.2)
		local function reconcile()
			a:WakeFeature("Party","UpdatePartyQuestSync")
			a:WakeFeature("Party","UpdatePartyQuestProgress")
			a:WakeFeature("Party","RecoverPartyRoster")
		end
		f:On("Party","roster",reconcile)
		f:On("Network","resumed",reconcile)
	end,
	stop = function(a)
		a:ResetPartyQuestSync()
		a:ResetPartyQuestProgress()
	end,
})
