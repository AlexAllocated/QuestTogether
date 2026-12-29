-- SPDX-License-Identifier: GPL-3.0-only
-- Offline, all directed party views. Use "lua5.1 scripts/benchmark_party.lua 5 100 600".
local count, quests, duration = tonumber(arg[1]) or 5, tonumber(arg[2]) or 100, tonumber(arg[3]) or 600
assert(count >= 2 and count <= 5 and count % 1 == 0)
assert(quests >= 1 and quests <= 100 and quests % 1 == 0)
assert(duration >= 30 and duration % 30 == 0)
arg = { ".", "bootstrap" }
local QT, check = assert(loadfile("scripts/test.lua"))()
local net = QT:CreateTestNetwork({fps=10})
local actors, rows = {}, {}
for id = 1, quests do rows[id] = {questID=id, title="A realistic medium-length title "..id} end
for i = 1, count do
	local actor = net:AddPeer("Secret"..i.."-VeiledRealm", {group="one", distribution="PARTY"})
	actors[i] = actor
	net:SetQuestLog(actor, rows)
	function actor:ReadQuestCompareObjectives(id)
		return {{questId=id, objectiveIndex=1, text="A typical collection objective",
			kind="item", current=1, required=2, finished=false}}
	end
end
for _, actor in ipairs(actors) do net:StartPeer(actor) end
for elapsed = 30, duration, 30 do
	net:Advance(30)
	local lowest, highest, oldest, waiting, stale = quests, 0, 0, 0, 0
	for _, viewer in ipairs(actors) do
		for _, peer in ipairs(actors) do
			if viewer ~= peer then
				local member = viewer:GetPartyQuestSyncMember(peer.name)
				local fresh = 0
				if not member or member.state ~= "ready" then waiting = waiting + 1 end
				for _, record in pairs(member and member.objectiveDetails or {}) do
					if record.stale or member.stale then stale = stale + 1
					elseif record.hasEntry and record.objectives then fresh = fresh + 1 end
				end
				lowest, highest = math.min(lowest, fresh), math.max(highest, fresh)
				if member and member.sampledAt then oldest = math.max(oldest, viewer.now - member.sampledAt) end
			end
		end
	end
	print(("t=%d views=%d waiting=%d oldest=%.1f fresh=%d-%d/%d stale=%d"):format(
		elapsed, count*(count-1), waiting, oldest, lowest, highest, quests, stale))
end
check()
