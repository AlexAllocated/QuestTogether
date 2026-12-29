-- Party-owned data must outlive the windows that happen to display it. These
-- scenarios use real coordinators, native outcomes and asynchronous delivery.
local QT = _G.QuestTogether
local Equal = QT.LibChev.AssertEqual

local function Await(net, seconds, predicate, message, everyFrame)
	local deadline = net.now + seconds
	while net.now < deadline do
		if predicate() then return end
		if everyFrame then net:Step() else net:Advance(0.5) end
	end
	assert(predicate(), message)
end

local function Party(count, quests, options)
	local net, peers = QT:CreateTestNetwork(options or { fps = 10 }), {}
	for index = 1, count do
		local peer = net:AddPeer("Sync" .. index .. "-Realm", { group = "sync-party" })
		peer.db.profile.questTrackerMode = "hidden"
		peer.db.profile.compareAutoRefresh = false
		peer.progress = index
		local rows = {}
		for id = 1, quests do rows[id] = { questID = id, title = "Shared quest " .. id } end
		net:SetQuestLog(peer, rows)
		function peer:ReadQuestCompareObjectives(id)
			return {
				{ questId = id, objectiveIndex = 1, text = "Supplies collected: " .. self.progress .. "/10",
					kind = "item", current = self.progress, required = 10, finished = false },
				{ questId = id, objectiveIndex = 2, text = "Scouts found: 0/3", kind = "monster",
					current = 0, required = 3, finished = false },
			}
		end
		peers[index] = peer
	end
	for _, peer in ipairs(peers) do net:StartPeer(peer) end
	return net, peers
end

local function Detail(viewer, name, id)
	local member = viewer:GetPartyQuestSyncMember(name)
	return member and member.objectiveDetails and member.objectiveDetails[id], member
end

local function Ready(viewer, name, count)
	local member = viewer:GetPartyQuestSyncMember(name)
	if not member or member.state ~= "ready" then return false end
	for id = 1, count do
		local record = member.objectiveDetails and member.objectiveDetails[id]
		if not member.entries[id] or not record or not record.hasEntry or not record.objectives
			or #record.objectives ~= 2 then return false end
	end
	return true
end

local function Announce(peer, value, stamp, questId)
	peer.progress = value
	assert(peer:Emit("ANN", {
		eventType = "QUEST_PROGRESS", senderName = peer.name, classFile = "MAGE", questId = tostring(questId or 1),
		text = "Supplies collected: " .. value .. "/10", occurredAt = stamp or peer.API.GetServerTime(),
		eventFacts = peer:BuildAnnouncementFacts("QUEST_PROGRESS", 1, "item", false, value, 10),
	}, { { distribution = "PARTY", requiresGroup = true } }))
end

QT:RegisterTest("party sync prepares all five clients before either quest view opens", function()
	local net, peers = Party(5, 3, { fps = 5, seed = 37 })
	local started = net.now
	local backgroundPackets = { QCMP = 0, QCRS = 0 }
	-- The party path must work even while the launch-era custom-channel problem
	-- also affects unrelated background traffic.
	net.sendRule = function(packet, _, sender)
		local operation = sender:DecodeCommFrame(packet.wire).operation
		if backgroundPackets[operation] then
			backgroundPackets[operation] = backgroundPackets[operation] + 1
			Equal(sender:GetTransportState().inFlight.priority, "background",
				"unviewed party requests and replies must yield to interactive traffic")
		end
		return (packet.route == "CHANNEL" or packet.route == "WHISPER") and 7 or 0
	end
	Await(net, 100, function()
		for _, viewer in ipairs(peers) do
			for _, remote in ipairs(peers) do
				if remote ~= viewer and not Ready(viewer, remote.name, 3) then return false end
			end
		end
		return true
	end, "every party member must warm its cache without a PQL session or POT hover")
	assert(backgroundPackets.QCMP > 0 and backgroundPackets.QCRS > 0)
	for _, viewer in ipairs(peers) do
		Equal(viewer.partyQuestCompareSession, nil)
		Equal(viewer.questFocusState, nil)
		local records = 0
		for _ in pairs(viewer.partyQuestProgress) do records = records + 1 end
		Equal(records, 12, "retain one detail record per remote quest")
		for _, remote in ipairs(peers) do
			if remote ~= viewer then
				local record = Detail(viewer, remote.name, 1)
				Equal(record.objectives[1].current, remote.progress)
				local owner = {}
				Equal(viewer:AcquirePartyQuestProgress(remote.name, 1, owner, function() end, true), record)
				assert(record.hasEntry and not record.requestId, "a fresh cached hover must not start another fetch")
				viewer:ReleasePartyQuestProgress(owner)
				Equal(Detail(viewer, remote.name, 1), record, "closing the last view must retain the party cache")
			end
		end
		local bytes = 0
		for _, packet in ipairs(viewer.sent) do bytes = bytes + #packet.wire + #packet.prefix + 40 end
		assert(bytes <= 800 * (net.now - started) + 1600, "party prefetch must conserve transport byte budget")
		assert(#viewer.sent <= 4 * (net.now - started) + 4, "party prefetch must conserve transport packet budget")
	end
	local viewer, remote, owner = peers[1], peers[2], {}
	local retained = Detail(viewer, remote.name, 1)
	for id = 1000, 1255 do
		viewer:AcquirePartyQuestProgress(remote.name, id, owner, function() end, true)
		viewer:ReleasePartyQuestProgress(owner)
	end
	local count = 0
	for _, record in pairs(viewer.partyQuestProgress) do
		if record.name == remote.name then count = count + 1 end
	end
	assert(count <= 128, "temporary absent-quest hovers must have a fixed cache bound")
	Equal(Detail(viewer, remote.name, 1), retained, "hover churn cannot evict party-owned quest details")
	assert(viewer:RefreshPartyQuestCompare(nil, nil, true))
	Equal(viewer.partyQuestCompareSession.byName[remote.name], viewer:GetPartyQuestSyncMember(remote.name),
		"PQL must subscribe to the party's existing member record")
	viewer:TogglePartyQuestObjectives(1)
	Equal(viewer.partyQuestCompareSession.byName[remote.name].objectiveDetails[1], retained)
	viewer:CancelPartyQuestCompare()
	Equal(Detail(viewer, remote.name, 1), retained, "closing PQL cannot discard the shared data")
end, { offline = true })

QT:RegisterTest("family party sync recovers interrupted replies on parent and child clients", function()
	for _, viewerIndex in ipairs({ 1, 3 }) do
		for _, failedPart in ipairs({ 1, 2 }) do
			local net, peers = Party(3, 12, { fps = 5, seed = 73 })
			local child, viewer = peers[3], peers[viewerIndex]
			local remote = peers[viewerIndex == 1 and 3 or 1]
			for key, value in pairs(child:GetPresetValues("kid")) do child.db.profile[key] = value end
			local rejected, requestID, retries = false, nil, 0
			net.sendRule = function(packet, _, sender)
				local frame = sender:DecodeCommFrame(packet.wire)
				if sender == remote and frame.operation == "QCRS" and viewer:GetPendingQuestCompare(frame.requestId)
					and not rejected and frame.part == failedPart then
					assert(frame.total > 1)
					rejected, requestID = true, frame.requestId
					return 7
				end
				if sender == viewer and frame.operation == "QCMP" and frame.requestId == requestID then
					retries = retries + 1
				end
				return 0
			end
			if viewer == child then
				-- Kid mode hides automatic presentation, but manually opening PQL
				-- must still receive the parents' data and recover interrupted reads.
				assert(child:RefreshPartyQuestCompare(nil, nil, true))
			end
			Await(net, 70, function()
				for _, observer in ipairs(peers) do
					for _, source in ipairs(peers) do
						if observer ~= source then
							local member = observer:GetPartyQuestSyncMember(source.name)
							if not member or member.state ~= "ready" then return false end
						end
					end
				end
				return rejected
			end, "all three clients must receive party logs after a transient reply failure")
			assert(retries > 0 and retries <= 2, "recovery must retain the bounded request retry budget")
			assert(not viewer:GetPendingQuestCompare(requestID))
			local member = viewer:GetPartyQuestSyncMember(remote.name)
			assert(member.entries[12])
			assert(child:GetOption("sharingAudience") == "party")
			if viewer == child then
				assert(child.partyQuestCompareSession.byName[remote.name] == member and member.state == "ready")
			else
				assert(not child.partyQuestCompareSession)
			end
		end
	end
end, { offline = true })

QT:RegisterTest("silent party peers leave loading and automatically recover when replies resume", function()
	local net, peers = Party(2, 1, { fps = 5, seed = 91 })
	local viewer, remote = peers[1], peers[2]
	local silent = true
	net.deliveryRule = function(packet, receiver)
		if silent and receiver == viewer and viewer:DecodeCommFrame(packet.wire).operation == "QCRS" then
			return { drop = true }
		end
	end
	Await(net, 190, function()
		local member = viewer:GetPartyQuestSyncMember(remote.name)
		return member and member.state == "timeout"
	end, "a peer sending no reply must not leave the viewer in loading forever")
	local member = viewer:GetPartyQuestSyncMember(remote.name)
	assert(not member.requestId and not member.requesting)
	Equal(viewer:GetPartyQuestSnapshotLabel(member), QT.Translate("No response"))
	silent = false
	Await(net, 45, function() return member.state == "ready" end, "restored communication must recover without reopening PQL")
end, { offline = true })

QT:RegisterTest("hidden party data accepts announcements and repairs a lost update periodically", function()
	local net, peers = Party(2, 1)
	local viewer, remote = peers[1], peers[2]
	Await(net, 40, function() return Ready(viewer, remote.name, 1) end, "initial hidden party cache did not load")
	local record = Detail(viewer, remote.name, 1)
	Announce(remote, 4)
	Await(net, 10, function() return record.objectives[1].current == 4 end, "hidden cache ignored a live announcement")
	local dropped = 0
	net.deliveryRule = function(packet, receiver)
		if receiver == viewer and viewer:DecodeCommFrame(packet.wire).operation == "ANN" then
			dropped = dropped + 1
			return { drop = true }
		end
	end
	Announce(remote, 7)
	net:Advance(5)
	assert(dropped > 0)
	Equal(record.objectives[1].current, 4, "the repair scenario must really miss the announcement")
	Await(net, 150, function() return record.objectives[1].current == 7 end, "periodic sync must repair lost progress without opening UI")
	Equal(Detail(viewer, remote.name, 1), record)
	Equal(viewer.partyQuestCompareSession, nil)
	Equal(viewer.questFocusState, nil)
	-- Reordering must not retire the log entry in one store while the newer
	-- objective survives in the other.
	net.deliveryRule = nil
	local stamp = remote.API.GetServerTime()
	Announce(remote, 8, stamp + 10)
	Await(net, 10, function() return record.objectives[1].current == 8 end, "new progress did not arrive")
	assert(remote:Emit("ANN", { eventType = "QUEST_REMOVED", senderName = remote.name,
		classFile = "MAGE", questId = "1", text = "", occurredAt = stamp + 5 },
		{ { distribution = "PARTY", requiresGroup = true } }))
	net:Advance(3)
	Equal(Detail(viewer, remote.name, 1), record, "an older lifecycle event cannot replace newer progress")
	assert(viewer:GetPartyQuestSyncMember(remote.name).entries[1], "summary ordering must agree with objective ordering")
	Equal(record.objectives[1].current, 8)
end, { offline = true })

QT:RegisterTest("the first party summary invalidates an earlier detail snapshot before PQL subscribes", function()
	local net, peers = Party(2, 1)
	local viewer, remote = peers[1], peers[2]
	viewer:UpdatePartyQuestSync()
	local member = viewer:GetPartyQuestSyncMember(remote.name)
	member.nextRequest = net.now + 60
	local record = viewer:AcquirePartyQuestProgress(remote.name, 1, {}, function() end, true)
	Await(net, 20, function() return record.hasEntry end, "foreground detail must finish before the first summary")
	Equal(member.sampledAt, nil)
	Equal(record.entry.isComplete, false)
	remote.questLog[1].isComplete = true
	assert(viewer:RefreshPartyQuestSyncMember(remote.name, true))
	Await(net, 20, function() return member.sampledAt ~= nil end, "new ready summary did not arrive")
	assert(member.entries[1].isComplete)
	assert(viewer:RefreshPartyQuestCompare(nil, nil, true))
	viewer:TogglePartyQuestObjectives(1)
	assert(member.entries[1].isComplete, "PQL cannot reinstall an obsolete cached detail over the first summary")
	assert(record.entry == nil or record.entry.isComplete, "old detail readiness must be invalidated")
end, { offline = true })

QT:RegisterTest("explicit party refresh replaces stale summaries without cancelling useful peer work", function()
	for _, outcome in ipairs({ "delayed", "fragmented", "failed" }) do
		local net, peers = Party(2, 1)
		local viewer, remote = peers[1], peers[2]
		Await(net, 40, function()
			return Ready(viewer, remote.name, 1) and not next(viewer.pendingQuestCompareRequests or {})
		end, "initial party data must finish before the refresh race")
		local member = viewer:GetPartyQuestSyncMember(remote.name)
		local requestID, sampled, partial, failed
		local unrelated, summaries = {}, {}
		remote.questLog[1].title = string.rep("An unusually descriptive quest title ", 5)
		net.deliveryRule = function(packet, receiver)
			local frame = viewer:DecodeCommFrame(packet.wire)
			if receiver ~= viewer or frame.operation ~= "QCRS" then return end
			if unrelated[frame.requestId] then return { delay = 30 } end
			if frame.requestId == requestID then
				sampled = true
				if outcome == "fragmented" then
					partial = frame.total > 1
					if frame.part > 1 then return { drop = true } end
				else
					return { delay = 8 }
				end
			end
		end
		net.sendRule = function(packet, _, sender)
			local frame = sender:DecodeCommFrame(packet.wire)
			local pending = frame.requestId and viewer:GetPendingQuestCompare(frame.requestId)
			if sender == viewer and frame.operation == "QCMP" and pending
				and not pending.objectiveQuestId and not pending.historyQuestIds then
				summaries[frame.requestId] = true
			end
			if outcome == "failed" and sender == viewer and frame.operation == "QCMP"
				and frame.requestId == requestID then failed = true; return 7 end
			return 0
		end
		local began = net.now
		assert(viewer:RefreshPartyQuestSyncMember(remote.name, true))
		requestID = assert(member.requestId)
		local retired = assert(viewer:GetPendingQuestCompare(requestID))
		if outcome ~= "failed" then
			Await(net, 10, function() return sampled end, "remote must sample the old log before acceptance")
		end
		-- Native acceptance may arrive even when the ANN is lost. The accepted
		-- message identifies the player, not the quest: only a new snapshot can
		-- establish which quest was acquired.
		net:SetQuestLog(remote, {
			{ questID = 1, title = remote.questLog[1].title },
			{ questID = 2, title = "Newly accepted quest" },
		})
		viewer.API.GetQuestShareResultFormats = function()
			return { ERR_QUEST_PUSH_ACCEPTED_S = "%s has accepted your quest." }
		end
		assert(viewer:HandleQuestShareSystemMessage(remote.name .. " has accepted your quest."))
		assert(member.forceRefresh and not member.entries[2], "a native message cannot invent ownership")
		Equal(viewer:GetPartyQuestSnapshotLabel(member), "Loading", "queued explicit refresh must be visible")
		if outcome == "fragmented" then
			-- Force a simultaneous detail and history request. A user refresh may
			-- pass this background serialization without retiring either consumer.
			for _, kind in ipairs({ "detail", "history" }) do
				local receiver = { routes = viewer:GetQuestCompareRoutes(remote.name, true),
					onEntry = function() end, onDone = function() end,
					onHistory = function() end, onTimeout = function() end }
				if kind == "detail" then receiver.objectiveQuestId = 1
				else receiver.historyQuestIds = { { questId = 3 } } end
				local sent, id = viewer:RequestQuestCompare(remote.name, receiver)
				assert(sent)
				unrelated[id] = assert(viewer:GetPendingQuestCompare(id))
			end
		end
		-- Repeated clicks within the coalescing interval cannot keep postponing
		-- its deadline or flood the peer with new full-log requests.
		for _ = 1, 3 do
			assert(viewer:RefreshPartyQuestCompare())
			net:Advance(0.5)
		end
		Equal(member.nextForcedRefresh, began + 5)
		Await(net, 10, function() return member.entries[2] ~= nil end,
			"forced refresh must repair " .. outcome .. " data without waiting for the old deadline")
		assert(net.now - began < 12, "coalesced clicks must trigger a prompt fresh snapshot")
		local summaryCount = 0
		for _ in pairs(summaries) do summaryCount = summaryCount + 1 end
		Equal(summaryCount, 2, "repeated clicks must coalesce into one replacement summary")
		Equal(member.refreshStatus, "ready")
		assert(viewer:GetPartyQuestSnapshotLabel(member) ~= "Loading", "completed refresh must show snapshot freshness")
		Equal(viewer:GetPendingQuestCompare(requestID), nil)
		if outcome == "fragmented" then
			assert(partial, "the stalled response must actually contain multiple fragments")
			for id, pending in pairs(unrelated) do
				Equal(viewer:GetPendingQuestCompare(id), pending, "summary replacement must preserve unrelated consumers")
			end
		elseif outcome == "failed" then
			assert(failed, "the failure branch must exercise real native rejection and onTimeout")
		end
		Equal(viewer.partyQuestCompareSession.byName[remote.name], member)
		retired.receiver.onEntry({ questId = 999, questTitle = "Retired response" })
		retired.receiver.onDone(true, true, "MAGE", "retired-revision", true)
		net:Advance(10)
		assert(member.entries[2] and not member.entries[999], "retired callbacks and delayed packets cannot restore the old log")
	end
end, { offline = true })

QT:RegisterTest("fresh party summaries fence pending details while preserving accepted progress", function()
	local net, peers = Party(2, 0)
	local viewer, remote = peers[1], peers[2]
	viewer:UpdatePartyQuestSync()
	local member = viewer:GetPartyQuestSyncMember(remote.name)
	member.nextRequest = net.now + 60
	local requestID, sampled
	net.deliveryRule = function(packet, receiver)
		local frame = viewer:DecodeCommFrame(packet.wire)
		if receiver == viewer and frame.operation == "QCRS" and frame.requestId == requestID then
			sampled = true
			return { delay = 8 }
		end
	end
	local record = viewer:AcquirePartyQuestProgress(remote.name, 2, {}, function() end, true)
	requestID = assert(record.requestId)
	local retired = assert(viewer:GetPendingQuestCompare(requestID))
	Await(net, 10, function() return sampled end, "old detail must sample absence before acceptance")
	net:SetQuestLog(remote, { { questID = 2, title = "Newly accepted quest" } })
	assert(viewer:RefreshPartyQuestSyncMember(remote.name, true))
	Await(net, 5, function() return member.entries[2] ~= nil end, "new summary must bypass the pending detail")
	assert(member.entries[2].isComplete ~= true, "first active baseline must fence old details too")
	Equal(viewer:GetPendingQuestCompare(requestID), nil, "new baseline must retire an older detail request")
	retired.receiver.onDone()
	net:Advance(10)
	assert(member.entries[2], "late empty detail must not remove freshly confirmed quest ownership")
	Await(net, 10, function() return record.hasEntry and record.objectives ~= nil end, "new detail baseline must load")
	-- An unchanged summary is also newer than any detail already in flight,
	-- but fencing that response must preserve accepted live objective progress.
	requestID, sampled = nil, nil
	record.nextRequest, record.lastRequest = 0, nil
	viewer:RequestPartyQuestProgress(record)
	requestID = assert(record.requestId)
	retired = assert(viewer:GetPendingQuestCompare(requestID))
	Await(net, 10, function() return sampled end, "detail must be sampled before newer live progress")
	Announce(remote, 8, nil, 2)
	Await(net, 5, function() return record.objectives[1].current == 8 end, "live progress must precede the summary")
	local sampledAt = member.sampledAt
	assert(viewer:RefreshPartyQuestSyncMember(remote.name, true))
	Await(net, 5, function() return member.sampledAt > sampledAt end, "unchanged summary must finish")
	Equal(record.objectives[1].current, 8, "a summary barrier must preserve accepted progress")
	retired.receiver.onDone()
	retired.receiver.onTimeout()
	net:Advance(10)
	Equal(record.objectives[1].current, 8, "retired detail callbacks and packets cannot roll back live progress")
end, { offline = true })

QT:RegisterTest("confirmed party absence retires background interests created by unseen announcements", function()
	local net, peers = Party(2, 1)
	local viewer, remote = peers[1], peers[2]
	Await(net, 40, function() return Ready(viewer, remote.name, 1) end, "initial party cache did not load")
	Announce(remote, 4, nil, 99)
	Await(net, 10, function() return Detail(viewer, remote.name, 99) ~= nil end, "unseen announcement did not populate cache")
	local record, member = Detail(viewer, remote.name, 99)
	assert(record.listeners[member])
	local sampled = member.sampledAt
	assert(viewer:RefreshPartyQuestSyncMember(remote.name, true))
	Await(net, 20, function() return member.sampledAt > sampled end, "absence confirmation did not arrive")
	Equal(member.objectiveDetails[99], nil)
	Equal(next(record.listeners), nil, "confirmed absent quests cannot retain immortal background interests")
	local owner = {}
	for id = 1000, 1255 do
		viewer:AcquirePartyQuestProgress(remote.name, id, owner, function() end, true)
		viewer:ReleasePartyQuestProgress(owner)
	end
	local fresh = viewer:AcquirePartyQuestProgress(remote.name, 2000, owner, function() end, true)
	assert(fresh, "absence entries must stay evictable when new quests need a cache slot")
	assert(not fresh.requestId, "confirmed absence does not require another detail fetch")
end, { offline = true })

QT:RegisterTest("detached party requests survive the cache retention interval until their own completion", function()
	local net, peers = Party(2, 0, { fps = 5 })
	local viewer, remote = peers[1], peers[2]
	viewer:UpdatePartyQuestSync()
	-- Isolate eviction from a newer summary, which correctly supersedes
	-- in-flight details when it confirms this quest is absent.
	viewer:GetPartyQuestSyncMember(remote.name).nextRequest = net.now + 180
	local owner, requestId, calls, completed = {}, nil, 0, 0
	net.deliveryRule = function(packet, receiver)
		local frame = viewer:DecodeCommFrame(packet.wire)
		if receiver == viewer and frame.operation == "QCRS" and frame.requestId == requestId then
			return { delay = 130 }
		end
	end
	local record = viewer:AcquirePartyQuestProgress(remote.name, 99, owner, function() calls = calls + 1 end, true)
	requestId = assert(record.requestId)
	local pending = assert(viewer:GetPendingQuestCompare(requestId))
	local onDone = pending.receiver.onDone
	pending.receiver.onDone = function(...)
		completed = completed + 1
		return onDone(...)
	end
	viewer:ReleasePartyQuestProgress(owner)
	net:Advance(121)
	Equal(viewer:GetPendingQuestCompare(requestId), pending, "cache eviction must not cancel an active initial fetch")
	Await(net, 30, function() return completed == 1 end, "late data must finish after unhover without a new request")
	Equal(calls, 0, "detached views must not receive the eventual completion")
end, { offline = true })

QT:RegisterTest("abandoned party hovers finish their shared transfers and later views reuse the result", function()
	local net, peers = Party(2, 3)
	local viewer, remote = peers[1], peers[2]
	function remote:ReadQuestCompareObjectives(id)
		local rows = {}
		for index = 1, 5 do
			rows[index] = { questId = id, objectiveIndex = index,
				text = "Collect expedition supplies " .. string.rep("along the coast ", 5) .. index,
				kind = "item", current = 1, required = 5, finished = false }
		end
		return rows
	end
	net.deliveryRule = function(packet, receiver)
		local frame = viewer:DecodeCommFrame(packet.wire)
		if receiver == viewer and frame.operation == "QCRS" and frame.part > 1 then return { delay = 5 } end
	end
	Await(net, 30, function() return viewer:GetPartyQuestSyncMember(remote.name) ~= nil end, "party member not discovered")
	local owner, active, callbacks = {}, true, 0
	local record = viewer:AcquirePartyQuestProgress(remote.name, 1, owner, function() callbacks = callbacks + 1 end,
		true, function() return active end)
	Await(net, 40, function()
		local progress = record.requestId and viewer:GetCommunicationRequestProgress(record.requestId)
		return progress and progress.firstResponseAt and not record.hasEntry
	end, "slow response must be in flight before the hover ends")
	local id, before = record.requestId, callbacks
	active = false
	viewer:ReleasePartyQuestProgress(owner)
	assert(viewer:GetPendingQuestCompare(id), "unhover must not cancel party-owned data transfer")
	-- Moving to another quest subscribes a new view while the earlier transfer
	-- remains useful; neither view owns the lifetime of the party cache.
	local nextOwner = {}
	local nextRecord = viewer:AcquirePartyQuestProgress(remote.name, 2, nextOwner, function() end, true)
	viewer:ReleasePartyQuestProgress(nextOwner)
	Await(net, 60, function() return record.hasEntry and nextRecord.hasEntry end, "detached views must not prevent background completion")
	Equal(callbacks, before, "retired UI callbacks must stay retired")
	Equal(#record.objectives, 5)
	Equal(#nextRecord.objectives, 5)
	local reopened = viewer:AcquirePartyQuestProgress(remote.name, 1, {}, function() end, true)
	Equal(reopened, record)
	assert(reopened.hasEntry and not reopened.requestId, "rehover should display the completed cached snapshot immediately")
	local records = 0
	for _ in pairs(viewer.partyQuestProgress) do records = records + 1 end
	assert(records <= 3, "hover churn cannot create duplicate cached quests")
end, { offline = true })

QT:RegisterTest("party sync lifetime changes reject callbacks from retired summary requests", function()
	for _, change in ipairs({ "depart", "ignore", "disable", "profile", "world" }) do
		local net, peers = Party(2, 1)
		local viewer, remote = peers[1], peers[2]
		local member, pending
		Await(net, 10, function()
			member = viewer:GetPartyQuestSyncMember(remote.name)
			pending = member and member.requestId and viewer:GetPendingQuestCompare(member.requestId)
			return pending ~= nil
		end, "initial summary request must exist before lifetime changes", true)
		assert(viewer:RefreshPartyQuestSyncMember(remote.name, true))
		pending = assert(viewer:GetPendingQuestCompare(member.requestId))
		assert(not viewer:RefreshPartyQuestSyncMember(remote.name, true))
		assert(member.forceRefresh, "lifetime changes must retire coalesced forced intent too")
		if change == "depart" then
			net:SetGroup(remote, nil)
			viewer:OnPartyQuestRosterChanged()
			viewer:UpdatePartyQuestSync()
		elseif change == "ignore" then
			viewer.ignored[remote.name] = true
			viewer:CancelIgnoredPlayerQuestCompare()
			viewer:UpdatePartyQuestSync()
		elseif change == "disable" then
			viewer.isEnabled = false
			viewer:ResetRuntimeCoordinator()
		elseif change == "profile" then
			viewer.db.profile = viewer:DeepCopy(viewer.db.profile)
			viewer:ResetPartyQuestSync()
		else
			viewer:EndCommsWorldSession()
		end
		Equal(viewer:GetPartyQuestSyncMember(remote.name), nil, change .. " must retire old party data")
		pending.receiver.onEntry({ questId = 999, questTitle = "Retired response", isComplete = true })
		pending.receiver.onDone(true, true, "MAGE", "retired-revision", true)
		assert(not member.entries[999], "a delayed callback cannot mutate retired party data after " .. change)
		Equal(viewer:GetPartyQuestSyncMember(remote.name), nil)
		if change == "world" then
			net:Advance(2)
			Equal(viewer:GetPartyQuestSyncMember(remote.name), nil, "runtime ticks must not restart sync outside the world")
			viewer:ResumeCommsWorldSession()
		end
		if change == "profile" or change == "world" then
			Await(net, 10, function() return viewer:GetPartyQuestSyncMember(remote.name) ~= nil end,
				"a new party lifetime must restart synchronization")
			local replacement = viewer:GetPartyQuestSyncMember(remote.name)
			assert(replacement ~= member)
			pending.receiver.onEntry({ questId = 999, questTitle = "Retired response", isComplete = true })
			pending.receiver.onDone(true, true, "MAGE", "retired-revision", true)
			assert(not replacement.entries[999], "old callbacks cannot contaminate the replacement lifetime")
		end
	end
end, { offline = true })

QT:RegisterTest("unchanged party names still rebind PQL when converting to and from a raid", function()
	local net, peers = Party(2, 1)
	local viewer, remote = peers[1], peers[2]
	Await(net, 40, function() return Ready(viewer, remote.name, 1) end, "initial party cache did not load")
	assert(viewer:RefreshPartyQuestCompare(nil, nil, true))
	local shared, roster = viewer:GetPartyQuestSyncMember(remote.name), viewer.partyRosterFingerprint
	for _, peer in ipairs(peers) do net:SetGroup(peer, "sync-party", "RAID") end
	Equal(viewer.partyRosterFingerprint, roster, "this scenario must not rely on a changed roster fingerprint")
	net:Advance(0.5)
	local raidMember = viewer.partyQuestCompareSession.byName[remote.name]
	assert(raidMember ~= shared and not raidMember.syncOwned, "PQL must leave retired small-party data after raid conversion")
	Await(net, 20, function() return raidMember.state == "ready" end, "raid PQL must retain its existing on-demand data path")
	for _, peer in ipairs(peers) do net:SetGroup(peer, "sync-party", "PARTY") end
	net:Advance(0.5)
	local partyMember = viewer.partyQuestCompareSession.byName[remote.name]
	assert(partyMember ~= raidMember and partyMember == viewer:GetPartyQuestSyncMember(remote.name),
		"returning to a party must reattach PQL to the new shared cache")
end, { offline = true })

QT:RegisterTest("party recovery resolves both regional rosters without a second group event", function()
	for _, route in ipairs({ "PARTY", "INSTANCE_CHAT" }) do
		local net = QT:CreateTestNetwork({ fps = 5, seed = 73 })
		local names, peers, cold = { "Alex North", "Alex South" }, {}, true
		for index, name in ipairs(names) do
			local peer = net:AddPeer(name, { regional = true, group = "family", distribution = route })
			peers[index] = peer
			local remote = names[3 - index]
			peer.API.IsInInstanceGroup = function() return route == "INSTANCE_CHAT" end
			peer.API.UnitExists = function(unit) return unit == "player" or unit == "party1" end
			peer.API.UnitName = function() return "Alex" end
			peer.API.UnitFullName = function(unit)
				if unit == "party1" and cold then
					if index == 1 then return "Alex", nil end
					return nil
				end
				return (unit == "player" and name or remote):match("^(%S+) (%S+)$")
			end
			peer.GetPlayerFullName = QT.GetPlayerFullName
			if index == 2 then
				for key, value in pairs(peer:GetPresetValues("kid")) do peer.db.profile[key] = value end
			end
			net:SetQuestLog(peer, { { questID = 11, title = "Shared" } })
			net:StartPeer(peer)
		end
		for _, peer in ipairs(peers) do
			peer:RefreshPartyRoster()
			assert(peer.partyRosterIncomplete and not peer:IsGroupedSender("Alex"))
			assert(peer:RefreshPartyQuestCompare(nil, nil, true))
		end
		cold = false
		Await(net, 15, function()
			for index, peer in ipairs(peers) do
				local member = peer.partyQuestCompareSession.byName[names[3 - index]]
				if peer.partyRosterIncomplete or not member or not member.entries[11] then return false end
			end
			return true
		end, "both identities and logs must recover on " .. route)
	end
end, { offline = true })

QT:RegisterTest("party recovery relinquishes interrupted owners and ignores late replies", function()
	for _, fault in ipairs({ "eligibility", "coordinator", "pending", "admission" }) do
		local net, peers = Party(2, 3, { fps = 5, seed = 73 })
		local a, b = peers[1], peers[2]
		assert(a:RefreshPartyQuestCompare(nil, nil, true))
		local member = a.partyQuestCompareSession.byName[b.name]
		local old
		if fault == "admission" then
			local original = a.API.IsInInstanceGroup
			a.API.IsInInstanceGroup = function() error("interrupted route") end
			assert(not a:RefreshPartyQuestSyncMember(b.name, true))
			a.API.IsInInstanceGroup = original
		else
			Await(net, 2, function() return member.requestId end, "missing initial request")
			local id = member.requestId
			old = assert(a:GetPendingQuestCompare(id)).receiver
			if fault == "eligibility" then
				local saved = a.API.IsInRaid
				a.API.IsInRaid = function() return nil end
				a:UpdateCommunicationRuntime()
				a.API.IsInRaid = saved
			else
				if fault == "coordinator" then a:CancelCommRequest(id, "cancelled")
				else a.pendingQuestCompareRequests[id] = nil end
				Equal(a:GetQuestCompareCommunicationDiagnostics().viewOrphanedLoads, 1)
				Equal(a:GetPartyQuestSyncDiagnostics().pendingSummaries, 0)
				a:UpdatePartyQuestSync()
			end
		end
		assert(not member.requesting and not member.requestId)
		Await(net, 12, function() return member.state == "ready" end, fault)
		if old then
			assert(a:RefreshPartyQuestSyncMember(b.name, true))
			local id = assert(member.requestId)
			old.onTimeout()
			old.onDone(true, true)
			Equal(member.requestId, id)
			Equal(a:GetQuestCompareCommunicationDiagnostics().viewRemoteLoading, 1)
			Equal(a:GetPartyQuestSyncDiagnostics()["slot1.display"], "loading")
		end
	end
end, { offline = true })

QT:RegisterTest("party recovery brings both logs back after the final retry with active hovers", function()
	local net, peers = Party(2, 12, { fps = 5, seed = 73 })
	local start = net.now
	net.deliveryRule = function(packet, receiver)
		if net.now - start < 23 and receiver:DecodeCommFrame(packet.wire).operation == "QCRS" then return { drop = true } end
	end
	for index, peer in ipairs(peers) do
		assert(peer:RefreshPartyQuestCompare(nil, nil, true))
		peer:AcquirePartyQuestProgress(peers[3 - index].name, 3, {}, function() end, true)
	end
	net:Advance(11)
	for index, peer in ipairs(peers) do
		local member = peer:GetPartyQuestSyncMember(peers[3 - index].name)
		Equal(peer:GetPartyQuestSnapshotLabel(member), QT.Translate("Waiting for reply"))
		local stats = peer:GetPartyQuestSyncDiagnostics()
		Equal(stats["slot1.phase"], "waiting")
		Equal(stats["slot1.route"], "PARTY")
		assert(stats["slot1.retries"] >= 1)
		assert(peer:BuildDiagnosticReport():find("comms.questCompare.viewActive=true", 1, true))
	end
	Await(net, 35, function()
		return peers[1]:GetPartyQuestSyncMember(peers[2].name).entries[12]
			and peers[2]:GetPartyQuestSyncMember(peers[1].name).entries[12]
	end, "summary delayed by lost detail request")
end, { offline = true })

QT:RegisterTest("party recovery uses native objectives after departure without certifying them", function()
	local net, peers = Party(2, 2, { fps = 5 })
	local a, b = peers[1], peers[2]
	Await(net, 15, function() return Ready(a, b.name, 2) end, "no progress")
	local detail, member = Detail(a, b.name, 1)
	local state = { id = 1, members = { member }, nativeBlocks = { { name = b.name, lines = { "Native 8/10" } } } }
	assert(a:BuildQuestFocusRows(state)[2].title ~= "Native 8/10")
	-- Let both initial transfers settle. Departure cannot borrow send credit.
	Await(net, 5, function() return Ready(b, a.name, 2) end, "other peer not ready")
	net:Advance(1)
	assert(b:FlushCommunicationDeparture())
	net:Advance(1)
	local rows = a:BuildQuestFocusRows(state)
	Equal(#rows, 2)
	Equal(rows[2].title, "Native 8/10")
	assert(detail.stale and member.stale and not member.revision)
	Equal(detail.objectives[1].current, 2)
	Equal(a:GetPartyQuestMemberShareReadiness(member, 1).state, "unknown")
end, { offline = true })

QT:RegisterTest("party recovery bounds local reads and retries after a transient failure", function()
	local net, peers = Party(2, 1, { fps = 20 })
	local a = peers[1]
	assert(a:RefreshPartyQuestCompare(nil, nil, true))
	local member = a.partyQuestCompareSession.byName[a.name]
	local first = member.sampledAt
	for _ = 1, 15 do a:OnPartyQuestLogChanged(); net:Advance(0.1) end
	assert(member.sampledAt > first and member.state == "ready")
	local read = a.BuildQuestCompareEntries
	a.BuildQuestCompareEntries = function() return nil end
	a:RefreshLocalPartyQuestCompare()
	net:Advance(0.3)
	assert(member.entries[1] and member.stale)
	a.BuildQuestCompareEntries = read
	Await(net, 3, function() return member.state == "ready" and not member.stale end, "local retry")
end, { offline = true })

QT:RegisterTest("party recovery lets visible objectives pass a silent background request", function()
	local net, peers = Party(2, 8, { fps = 5, seed = 73 })
	local a, b = peers[1], peers[2]
	local blocked
	net.deliveryRule = function(packet, receiver)
		local frame = receiver:DecodeCommFrame(packet.wire)
		if receiver == a and frame.operation == "QCRS" and frame.requestId == blocked then return { drop = true } end
	end
	Await(net, 6, function()
		local record = Detail(a, b.name, 1)
		blocked = record and record.requestId
		return blocked
	end, "no background request")
	local detail = a:AcquirePartyQuestProgress(b.name, 8, {}, function() end, true)
	Await(net, 6, function() return detail.hasEntry end, "visible progress queued behind silent background work")
	assert(a:GetPendingQuestCompare(blocked))
end, { offline = true })

QT:RegisterTest("party recovery keeps a progressing summary through repeated refreshes", function()
	local net, peers = Party(2, 40, { fps = 5, seed = 73 })
	local a, b = peers[1], peers[2]
	assert(a:RefreshPartyQuestCompare(nil, nil, true))
	local m = a:GetPartyQuestSyncMember(b.name)
	Await(net, 5, function()
		local _, progress = a:GetLiveQuestCompare(m.requestId)
		return progress and progress.lastProgressAt
	end, "expected a fragmented summary")
	local id = m.requestId
	for _ = 1, 3 do
		a:RefreshPartyQuestSyncMember(b.name, true)
		Equal(m.requestId, id)
	end
	Await(net, 20, function() return m.entries[40] end, "first summary was starved")
end, { offline = true })


local function AuditCase(name, fn)
	QT:RegisterTest("party cache " .. name, fn, {offline=true})
end

AuditCase("effective settings and unrelated globals cannot reset a healthy lifetime", function()
	local saved = _G.policy
	local ok, failure = pcall(function()
		_G.policy = {canSend=function() return false end}
		local net, peers = Party(2, 2)
		local a, b = unpack(peers)
		Await(net, 15, function() return Ready(a, b.name, 2) end, "unrelated global vetoed delivery")
		local m = a:GetPartyQuestSyncMember(b.name)
		local g, rev = a.commsWorldGeneration, a.locationPolicyRevision
		local policy = a.db.profile.sharingAudience
		assert(a:SetOption("sharingAudience", policy))
		assert(a:SetOptions({sharingAudience=policy,showChatLogs=not a:GetOption("showChatLogs")}))
		assert(m == a:GetPartyQuestSyncMember(b.name) and not m.retired and m.state == "ready")
		assert(a.commsWorldGeneration == g and a.locationPolicyRevision == rev)
		local entries = m.entries
		assert(not a:UpdatePartyQuestMemberEntry(m,1,m.entries[1]) and m.entries == entries)
	end)
	_G.policy = saved
	assert(ok, failure)
end)

AuditCase("expired snapshots agree in both views and recover", function()
	local net, peers = Party(2, 1)
	local a,b = unpack(peers)
	net:Advance(8)
	local detail, member = Detail(a,b.name,1)
	assert(detail.hasEntry)
	net.deliveryRule = function(packet, receiver)
		if receiver == a and a:DecodeCommFrame(packet.wire).operation == "QCRS" then return {drop=true} end
	end
	net:Advance(200)
	local pql = {}
	a:AppendPartyQuestObjectiveRows(pql,member,1)
	local pot = a:BuildQuestFocusRows({members={member}, id=1})
	assert(member.stale and member.state == "unavailable" and detail.stale)
	assert(#pot == 1 and #pql == 1 and pql[1].status == "Unknown" and pot[1].status == "Unknown")
	local d = a:GetPartyQuestSyncDiagnostics()
	assert(d.freshDetails == 0 and d.staleDetails == 1)
	net.deliveryRule = nil
	a:RefreshPartyQuestSyncMember(b.name,true)
	Await(net, 45, function() return not member.stale and not detail.stale and Ready(a,b.name,1) end, "did not recover")
end)

AuditCase("reception loss recovers without replacing party membership", function()
	local net, peers = Party(2, 1)
	local a,b = unpack(peers)
	local registered, attempts = true, 0
	a.API.RegisterAddonPrefix = function() attempts=attempts+1; registered=true; return true end
	a.API.IsAddonPrefixRegistered = function() return registered end
	a:CheckGroupReception(true)
	net:Advance(8)
	local member = a:GetPartyQuestSyncMember(b.name)
	local before = attempts
	registered = false
	net.deliveryRule = function(_,receiver)
		if receiver == a and not registered then return {drop=true} end
	end
	net:Advance(144)
	assert(registered and attempts == before+1 and member == a:GetPartyQuestSyncMember(b.name))
	assert(member.state == "ready" and member.failures == 0)
end)

AuditCase("retention starts once and each resource is released once", function()
	local net, peers = Party(2,1)
	local a,b = unpack(peers)
	net:Advance(8)
	local owner = {}
	local r = a:AcquirePartyQuestProgress(b.name,777,owner,function() end,true)
	a:ReleasePartyQuestProgress(owner)
	local first = r.detachedAt
	net:Advance(150)
	assert(first and r.detachedAt == first and not a.partyQuestProgress[r.key])
	local calls = {}
	for _,key in ipairs({"ResetRuntimeCoordinator","ResetPartyNavigation","ResetAutoThanks"}) do
		local fn = a[key]
		calls[key] = 0
		a[key] = function(...) calls[key] = calls[key]+1; return fn(...) end
	end
	a:Disable()
	a:Disable()
	for name, n in pairs(calls) do assert(n == 1, name) end
end)

AuditCase("quest items play once without creating a progress entry", function()
	local net, peers = Party(2,1)
	local a,b = unpack(peers)
	local played = 0
	function a:PlayAudioCue(key) if key == "questStarter" then played = played+1 end end
	function a:HandleAnnouncementEvent() end
	local event = {eventType="QUEST_STARTER_FOUND",senderName=b.name,classFile="MAGE",questId="888",text="Example",
		occurredAt=b.API.GetServerTime(),eventFacts=b:BuildAnnouncementFacts("QUEST_STARTER_FOUND",123)}
	assert(b:Emit("ANN",event,{{distribution="PARTY",requiresGroup=true}}))
	net:Advance(4)
	assert(played == 1 and not a.partyQuestProgress[b.name..":888"])
	for _,op in ipairs({"FXACK","FXMISS","FXSTAT"}) do
		net:Advance(1)
		a.API.SendAddonMessage = function() return 0 end
		local key = "questWire."..op..".PARTY.nativeResult0"
		local before = a:GetTransportMetrics()[key] or 0
		assert(a:SendTransportNow("wire",op,{distribution="PARTY"}))
		assert(a:GetTransportMetrics()[key] == before + 1)
	end
end)

AuditCase("negotiates batches and preserves the single-detail lane for legacy clients", function()
	for _, modern in ipairs({true,false}) do
		local net, peers = Party(2, 16)
		local a,b = unpack(peers)
		local advertised, requests, batches = b.Respond, 0, 0
		function b:Respond(op, data, ...)
			if op == "QCRS" and not modern then data.supportsDetailBatch = nil end
			return advertised(self,op,data,...)
		end
		local send = a.Request
		function a:Request(op, data, ...)
			if op == "QCMP" and data.objectiveQuestId then
				requests = requests+1
				if data.detailBatch then batches = batches+1; assert(data.background and data.partyOnly) end
			end
			return send(self,op,data,...)
		end
		Await(net, 65, function() return Ready(a,b.name,16) end, "incomplete background pass")
		if modern then assert(batches > 0 and requests < 16)
		else assert(batches == 0 and requests >= 16) end
		local detail = Detail(a,b.name,16)
		assert(detail.objectives[1].current == 2 and detail.objectives[2].finished == false)
	end
end)

AuditCase("conditional renewal rereads changed counters and reuses identical rows", function()
	local net, peers = Party(2, 4)
	local a,b = unpack(peers)
	local original, reused, changed = b.Respond, false, false
	local read = b.ReadQuestCompareObjectives
	function b:ReadQuestCompareObjectives(id)
		local values = read(self, id)
		if changed and id == 2 then values[1].current = 9 end
		return values
	end
	function b:Respond(op, data, ...)
		if op == "QCRS" and data.packedObjectives == "====" then reused = true end
		return original(self,op,data,...)
	end
	Await(net, 25, function() return Ready(a,b.name,4) end, "baseline missing")
	local r = Detail(a,b.name,2)
	local initial = r.snapshotAt
	Await(net, 150, function() return reused and r.snapshotAt > initial end, "missed conditional read")
	changed = true
	Await(net, 150, function() return r.objectives[1].current == 9 end, "missed changed row")
	assert(Detail(a,b.name,1).objectives[1].current == 2)
end)

AuditCase("in-flight batch respects newer events, active readers and retired membership", function()
	for _, retire in ipairs({false,true}) do
		local net, peers = Party(2, 6)
		local a,b = unpack(peers)
		local receive, owner, checked = a.HandleQuestCompareResponse, {}, false
		function a:HandleQuestCompareResponse(data, sender)
			if checked or not data.packedObjectives then return receive(self,data,sender) end
			local request = self:GetPendingQuestCompare(data.requestId).batch
			local eventId, activeId = request.ids[2], request.ids[3]
			local observed = Detail(self,sender,eventId)
			if retire then
				self:ResetPartyQuestSync()
				local accepted = receive(self,data,sender)
				assert(not accepted and not observed.objectives)
				checked = true
				return accepted
			end
			assert(self:ObservePartyQuestProgress({
				questId=eventId, eventType="QUEST_PROGRESS", occurredAt=b.API.GetServerTime(),
				eventFacts=b:BuildAnnouncementFacts("QUEST_PROGRESS",1,"item",false,7,10),
				text="Supplies collected: 7/10",
			},sender,{session="newer",sequence=5}))
			local active = self:AcquirePartyQuestProgress(sender,activeId,owner,function() end,true)
			local accepted = receive(self,data,sender)
			assert(accepted and observed.objectives[1].current == 7 and not active.snapshotAt)
			checked = true
			return accepted
		end
		Await(net, 20, function() return checked end, "batch not checked")
		a:ReleasePartyQuestProgress(owner)
	end
end)

AuditCase("stable objective patch leaves unrelated rows intact and falls back on layout changes", function()
	local net, peers = Party(2,2)
	local a,b = unpack(peers)
	Await(net, 20, function() return Ready(a,b.name,2) end, "missing details")
	local detail, member = Detail(a,b.name,1)
	local session = {byName={[b.name]=member}}
	local rows = {}
	a:AppendPartyQuestObjectiveRows(rows,member,1)
	a:AppendPartyQuestObjectiveRows(rows,member,2)
	local other, previous = rows[4], rows[2]
	local frame = {displayRows=rows,visibleRows={},displaySession=session}
	a.partyQuestCompareWindow = frame
	local dirty = {[1]={[b.name]=member}}
	detail.objectives[1].current = 8
	assert(a:PatchPartyQuestDetails(session,dirty))
	assert(rows[4] == other and rows[2] ~= previous and rows[2].fraction == .8)
	detail.stale = true
	assert(not a:PatchPartyQuestDetails(session,dirty) and rows[2].fraction == .8)
	local projected = {entries={},objectiveDetails={[1]={stale=true,summaryEntry={isComplete=true},
		partyOwner={sampledAt=1,entries={}}}}}
	local _,_,stale,status = a:GetPartyQuestEvidence(projected,1)
	assert(stale and status == "Unknown")
	a.partyQuestCompareWindow = nil
end)

AuditCase("optional batch rejects mismatched revisions, scope and malformed rows", function()
	local net, peers = Party(2, 1)
	local a = peers[1]
	local data = {partyOnly=true,background=true,objectiveQuestId=1,detailBatch="abc:1,2"}
	local ids,revision = a:ParseObjectiveBatch(data)
	assert(revision == "abc" and ids[2] == 2)
	data.knownCounterVersion = -1
	assert(not a:ParseObjectiveBatch(data))
	data.knownCounterVersion = nil
	data.background = nil
	assert(not a:ParseObjectiveBatch(data))
	data.background = true
	for _, wire in ipairs({"abc:2,1","abc:1,1","abc:1,","abc:1,0","abc:1,2,3a","abc:1,2,,3"}) do
		data.detailBatch = wire
		assert(not a:ParseObjectiveBatch(data))
	end
	local pending = {background=true,requiresGroup=true,batch={ids=ids,revision=revision,entries={{questTitle="a"},{questTitle="b"}}}}
	local reply = {revision=revision,count=2,packedObjectives="1;item,0,0,1,4:a:;b-;"}
	local rows = assert(a:UnpackObjectiveBatch(reply,pending))
	assert(rows[1].objectives[1].text == "a:;b" and not rows[2].objectives)
	reply.revision = "old"
	assert(not a:UnpackObjectiveBatch(reply,pending))
	reply.revision = revision
	for _, text in ipairs({"1;item,0,0,1,4:a","-;0;extra","21;","0;","0;-1;","99;0;"}) do
		reply.packedObjectives = text
		assert(not a:UnpackObjectiveBatch(reply,pending))
	end
end)

_G.QuestTogether:RecordTestModule("scripts/regression_party_sync.lua")
