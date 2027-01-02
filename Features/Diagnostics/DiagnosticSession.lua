-- SPDX-License-Identifier: GPL-3.0-only
-- One opt-in exchange per client. All test packets use the normal transport.
local QT = _G.QuestTogether
local D = QT.Support
local Now = D.now
local function Token()
	return string.format("%04x%04x%04x%04x", math.random(65535), math.random(65535), math.random(65535), math.random(65535))
end
local function New(a, phase)
	local s = { phase = phase, started = Now(a), token = Token(), label = "A", peers = {}, byName = {},
		profile = a.db and a.db.profile, generation = a.commsWorldGeneration, roster = a:GetPartyRosterFingerprint(),
		answers = {}, checks = {}, events = D.history(a), before = D.snapshot(a) }
	a.diagnosticSession = s
	if phase == "consent" then a:WakeFeature("Diagnostics","TickDiagnosticSession") end
	return s
end
local function AddPeer(a, s, name, slot)
	local presence = rawget(a, "qtPlayerPresenceState") or {}
	local last = presence.peers and presence.peers[name]
	local seen = last and Now(a) >= last and Now(a) - last <= 65
	local p = { name = name, slot = slot, label = s.helper and "A" or string.char(64 + slot), selected = true,
		state = "idle", facts = {}, seen = seen and "recent" or (last or (presence.peerVersions or {})[name]) and "past" or "unknown" }
	s.byName[name], s.peers[#s.peers + 1] = p, p
	local h = rawget(a, "supportHistory")
	local views = h and h.views[name] or {}
	p.facts.pql, p.facts.pot = D.scalar(views.pql), D.scalar(views.pot)
	p.facts.pqlDetail = D.scalar(views.pqlDetail)
	p.facts.presence = p.seen
	local m = a:GetPartyQuestSyncMember(name)
	p.facts.baseline = m and D.scalar(a:GetPartyQuestDisplayState(m)) or "missing"
	p.facts.slot = D.scalar(m and m.slot)
	return p
end
local function Allowed(a, name)
	local route = a:GetGroupAnnouncementDistribution()
	return a.isEnabled and not a.isLoggingOut and not a.isLeavingWorld and not a:IsWelcomeSetupPending()
		and name and a:IsGroupedSender(name) and not a:IsSelfSender(name) and not a:IsIgnoredPlayerName(name)
		and #(a.partyMemberOrder or {}) <= 5 and (route == "PARTY" or route == "INSTANCE_CHAT")
end
local function Current(a, s)
	return rawget(a, "diagnosticSession") == s and s.profile == (a.db and a.db.profile)
		and s.generation == a.commsWorldGeneration and s.roster == a:GetPartyRosterFingerprint()
end
function QT:BeginDiagnosticSession()
	if rawget(self, "diagnosticSession") then return self.diagnosticSession end
	local s = New(self, "choose")
	for i, name in ipairs(self.partyMemberOrder or {}) do
		if Allowed(self, name) then AddPeer(self, s, name, #s.peers + 2) end
	end
	local b = s.before
	if b.incomplete == "true" or (tonumber(b["view.viewRemoteLoading"]) or 0) > 0
		or (tonumber(b["sync.refreshFailures"]) or 0) > 0 then s.suggest = "party"
	elseif b.errors ~= "0" then s.suggest = "errors" end
	for _, p in ipairs(s.peers) do if p.facts.baseline == "loading" then s.suggest = "party" end end
	return s
end

-- Fixed result vector. Both encoding and decoding are restricted to small integers.
-- The companion never serializes its report, free text, or any identity.
local fields = {
	"prefix", "listener", "witness", "handler", "party", "whisper", "bulk", "summary", "objective", "installed",
	"partyMS", "whisperMS", "bulkMS", "questCount", "loaded", "syncFailures", "rosterIncomplete",
	"ingress", "policy", "roster", "decode", "unexpected", "invalid_entry", "revision_mismatch", "conflict",
	"row_unreadable", "row_flags", "row_id", "row_duplicate", "log_changed", "response_capacity", "target_mismatch",
	"queueHigh", "expired", "failed", "chatLocked", "combat", "errors", "beforeLoading", "afterLoading",
	"fragments", "repairs", "installedCount", "beforeOrphans", "afterOrphans", "major", "minor", "patch",
	"project", "build", "interface", "protocol", "homeMS", "worldMS", "nativePackets", "unreadablePackets", "partyOnly",
	"partyReceived", "whisperReceived", "bulkReceived", "detailCached", "detailMS", "objectiveCount", "summaryMS",
	"invalid", "request_mismatch", "objective_mismatch", "count_mismatch", "invalid_objective", "missing_objectives",
	"retry", "stalled", "interrupted", "incomplete", "capacity", "blankRealm", "regional", "duplicateIdentity",
}
D.remoteFields = fields
local function Number(v)
	if v == "skipped" then return "2" end
	local n = tonumber(v)
	if n and n >= 0 and n <= 999999 and n == math.floor(n) then return tostring(n) end
	return v == "true" and "1" or v == "false" and "0" or "-"
end
local function Pack(a, s, p)
	local b, d, f = s.before, D.snapshot(a), p.facts
	local v = { prefix = d.prefixCheck, listener = d.listener, witness = s.witness, handler = s.handler,
		rosterIncomplete = d.incomplete, queueHigh = d["queue.highWater"], expired = d["queue.expired"],
		failed = d["messages.failedRoutes"], chatLocked = d["chat.InChatMessagingLockdown"], combat = d["restricted.combat"],
		syncFailures = d["sync.refreshFailures"], loaded = d["sync.quests"], errors = d.errors,
		beforeLoading = b["view.viewRemoteLoading"], afterLoading = d["view.viewRemoteLoading"],
		beforeOrphans = b["view.viewOrphanedLoads"], afterOrphans = d["view.viewOrphanedLoads"],
		project = d.project, build = d["version.build"], interface = d["version.interface"], protocol = d.protocol,
		homeMS = d.homeMS, worldMS = d.worldMS, nativePackets = s.nativePackets, unreadablePackets = s.unreadable,
		partyOnly = D.scalar(d["option.sharingAudience"] == "party"), regional = d.regional,
		blankRealm = d.blankRealm, duplicateIdentity = d.duplicateIdentity,
		fragments = d["count.part"], repairs = d["count.repair"], installedCount = d["count.installed"] }
	v.major, v.minor, v.patch = (d["version.addon"] or ""):match("^(%d+)%.(%d+)%.(%d+)$")
	local values = {}
	for i, key in ipairs(fields) do values[i] = Number(v[key] or f[key] or d["count." .. key]) end
	return table.concat(values, ",")
end
local function Unpack(text)
	if type(text) ~= "string" or #text > 768 then return end
	local out, n = {}, 0
	for v in (text .. ","):gmatch("([^,]*),") do
		n = n + 1
		if not fields[n] or Number(v) ~= v then return end
		out[fields[n]] = v
	end
	if n == #fields then return out end
end
local function Send(a, s, p, step, whisper, sample, final)
	local dist = whisper and "WHISPER" or a:GetGroupAnnouncementDistribution()
	if not Allowed(a, p.name) or (dist ~= "PARTY" and dist ~= "INSTANCE_CHAT" and dist ~= "WHISPER") then return false end
	local route = { distribution = dist, requiresGroup = true }
	if whisper then route.target = p.name else route.recipient = p.name end
	local sent, rejection = a:Emit("QDIA", { step = step, targetName = p.name, slot = p.slot, token = s.token, sample = sample },
		{route}, { owner = final and p or s, expires = Now(a) + (final and 8 or 36),
			isCurrent = function()
				return (final or (Current(a, s) and s.phase == "running" and not p.done))
					and s.profile == (a.db and a.db.profile) and s.generation == a.commsWorldGeneration
					and s.roster == a:GetPartyRosterFingerprint() and Allowed(a, p.name)
			end,
			onComplete = function(ok, status, code)
				p.facts[step .. (whisper and "W" or "G")] = ok and "accepted" or "failed"
				if not ok then p.facts[step .. "Cause"] = D.scalar(status) end
				if type(code) == "number" then p.facts[step .. "Code"] = D.scalar(code) end
			end })
	if not sent then
		p.facts[step .. (whisper and "W" or "G")] = "rejected"
		p.facts[step .. "Cause"] = D.scalar(rejection)
	end
	return sent
end
local pattern = string.rep("QT0123456789", 18)
local tests = {party = true, whisper = true, bulk = true}
local function Activate(a, s, p)
	if p.active then return end
	p.active, p.state, p.replied = Now(a), "testing", {}
	p.deadline = p.active + 60
	local m = a:GetPartyQuestSyncMember(p.name)
	p.sampled = m and m.sampledAt
	Send(a, s, p, "party", false)
end
local function QuestCheck(a, s, p)
	-- Observe an existing transfer first. Never replace a party member's live request.
	local m = a:GetPartyQuestSyncMember(p.name)
	if not m then p.facts.owner = "missing"; return end
	local f = p.facts
	if not p.refresh then
		p.refresh = true
		f.reused = D.scalar(m.requesting == true or m.requestId ~= nil)
		f.revisionKnown = D.scalar(m.revision ~= nil)
		f.stale = D.scalar(m.stale == true)
		if not m.requesting and not m.requestId then f.refresh = D.scalar(a:RefreshPartyQuestSyncMember(p.name, true)) end
	end
	if not m.sampledAt or m.sampledAt == p.sampled or m.stale then return end
	if not f.summary then
		f.summaryMS = tostring(math.floor((Now(a) - p.active) * 1000))
		f.newRevision = D.scalar(m.revision ~= nil)
	end
	f.summary, f.installed = "1", "1"
	if f.objective then return end
	if p.detail then
		if not p.noCounters then return end
		a:ReleasePartyQuestProgress(p, p.detail)
		p.tried, p.detail, p.noCounters = p.detail, nil, nil
		f.alternateSample = "1"
	end
	local count, id, best = 0
	for key, entry in pairs(m.entries) do
		count = count + 1
		if key ~= p.tried then
			local cached = m.objectiveDetails and m.objectiveDetails[key]
			local rank = cached and cached.objectives and #cached.objectives > 0 and 1
				or (entry.isComplete and 3 or 2)
			if not id or rank < best or (rank == best and key < id) then id, best = key, rank end
		end
	end
	f.questCount = tostring(count)
	if not id or not m.supportsObjectives then f.objective = "skipped"; return end
	p.detail = id
	local function Valid() return Current(a, s) and p.detail == id and not p.done and s.phase == "running" end
	local function Updated(r)
		if Valid() then
			f.detailState, f.detailStale = D.scalar(r.state), D.scalar(r.stale == true)
			if r.hasEntry and not r.stale and r.snapshotAt and r.snapshotAt >= p.active then
				if r.objectives and #r.objectives > 0 then
					f.objective, f.objectiveCount = "1", tostring(#r.objectives)
					f.detailMS = tostring(math.floor((Now(a) - p.active) * 1000))
				elseif r.entry then
					-- A valid counterless reply proves delivery, not completion.
					f.noCounters = "1"
					if p.tried then f.objective = "skipped" else p.noCounters = true end
				end
			end
		end
	end
	local r = a:AcquirePartyQuestProgress(p.name, id, p, Updated, true, Valid, { freshSince = p.active })
	if r then
		f.detailCached = D.scalar(r.hasEntry and r.objectives and (not r.snapshotAt or r.snapshotAt < p.active) or false)
		Updated(r)
	else f.objective = "0" end
end
function QT:ReceiveDiagnosticProbe(data, sender, context)
	local token, slot, step = data.token, data.slot, data.step
	local target = self:NormalizeMemberName(data.targetName)
	if not target or not Allowed(self, sender) or target ~= self:GetPlayerFullName()
		or type(step) ~= "string" or type(token) ~= "string" or #token ~= 16 or not token:match("^[0-9a-f]+$")
		or type(slot) ~= "number" or slot < 2 or slot > 5 or slot % 1 ~= 0 then return false end
	local now, s = Now(self), rawget(self, "diagnosticSession")
	local whisper = context.distribution == "WHISPER"
	if not whisper and context.distribution ~= self:GetGroupAnnouncementDistribution() then return false end
	if step == "invite" then
		if s and s.helper and s.token == token and s.byName[sender] then return true end
		if s or data.sample or now < (rawget(self, "diagnosticInviteAfter") or 0) then return false end
		self.diagnosticInviteAfter = now + 65
		s = New(self, "consent")
		s.helper, s.token, s.label, s.deadline = true, token, string.char(64 + slot), now + 60
		AddPeer(self, s, sender, slot)
		return true
	end
	-- A repeat can arrive after the initiator has already closed the
	-- wizard. Only acknowledge the exact accepted payload, once, during
	-- its original consent window. Never reopen a completed session.
	if step == "result" and whisper then
		local prior = s or rawget(self, "lastDiagnosticReport")
		local peer = prior and prior.byName[sender]
		if peer and peer.remote and not prior.helper and prior.token == token and peer.slot == slot
			and peer.selected and peer.invited and not peer.reacked and peer.resultSample == data.sample
			and (prior.phase == "running" or prior.outcome == "complete")
			and now >= peer.active and now < peer.deadline and prior.profile == (self.db and self.db.profile)
			and prior.generation == self.commsWorldGeneration and prior.roster == self:GetPartyRosterFingerprint() then
			peer.reacked = true
			return Send(self, prior, peer, "ack", true, nil, true)
		end
	end
	local p = s and s.byName[sender]
	if step == "stop" and p and s.helper and s.phase == "consent" and s.token == token and p.slot == slot then
		self:InterruptDiagnosticSession("cancelled")
		return true
	end
	if not p or s.phase ~= "running" or s.token ~= token or p.slot ~= slot or not Current(self, s)
		or not p.selected or p.done or not p.deadline or now >= p.deadline then return false end
	if step == "stop" or (step == "decline" and not s.helper and not p.active) then
		p.done, p.state = true, step
		return true
	end
	if not s.helper and not p.invited then return false end
	if step == "join" and not s.helper then Activate(self, s, p); return true end
	if not p.active then return false end
	if tests[step] and not p.replied[step] and whisper == (step == "whisper") then
		if step == "bulk" and data.sample ~= pattern then return false end
		p.replied[step], p.facts[step .. "Received"] = true, "1"
		Send(self, s, p, step .. "OK", whisper)
		return true
	end
	local echo = step:match("^(%a+)OK$")
	if tests[echo] and (echo ~= "bulk" or p.bulkAt) and (echo ~= "whisper" or p.directAt) and not p.facts[echo] and whisper == (echo == "whisper") then
		p.facts[echo] = "1"
		p.facts[echo .. "MS"] = tostring(math.floor((now - (echo == "bulk" and p.bulkAt or echo == "whisper" and p.directAt or p.active)) * 1000 + .5))
		return true
	end
	if step == "result" and not s.helper and whisper and not p.remote then
		p.remote = Unpack(data.sample)
		if not p.remote then return false end
		p.resultSample = data.sample
		Send(self, s, p, "ack", true, nil, true)
		return true
	end
	if step == "ack" and s.helper and p.resultSent and whisper then
		p.delivered = true
		return true
	end
	return false
end
-- Independent from the coordinator, with no decoding or unguarded packet access.
function QT:WitnessDiagnosticPacket(prefix, wire, distribution, sender)
	local s = rawget(self, "diagnosticSession")
	if not s or s.phase ~= "running" or not self:CanAccessValue(prefix) or prefix ~= self.commPrefix then return end
	s.nativePackets = (s.nativePackets or 0) + 1
	if not self:CanAccessValue(sender) or not self:CanAccessValue(wire) or not self:CanAccessValue(distribution) then
		s.unreadable = (s.unreadable or 0) + 1
		return
	end
	local name = self:NormalizeMemberName(sender)
	local p = s.byName[name]
	if p and p.selected then
		s.witness = (s.witness or 0) + 1
		p.facts.witness = tostring((tonumber(p.facts.witness) or 0) + 1)
	end
	if type(wire) == "string" and #wire <= 255 then
		local op, seq, part, count = wire:match("^3|(%w+)|[^|]+|(%d+)|[^|]*|(%d+)|(%d+)|")
		if op == "QDIA" or op == "QCMP" or op == "QCRS" then
			self:TraceDiagnostic("witness", name, op, distribution, tonumber(part), seq, nil, tonumber(count))
		end
	end
end
local function Observe(a, s, start)
	if a ~= QT or a.isRunningTests then return end
	if not start then
		if a.supportObserver then a.supportObserver:UnregisterEvent("CHAT_MSG_ADDON") end
		return
	end
	if not a.supportObserver then
		local observer = CreateFrame("Frame")
		a.supportObserver = observer
		observer:SetScript("OnEvent", function(_, _, ...)
			if not pcall(a.WitnessDiagnosticPacket, a, ...) then a.supportTraceFault = true end
		end)
	end
	a.supportObserver:RegisterEvent("CHAT_MSG_ADDON")
	if a.supportObserver:IsEventRegistered("CHAT_MSG_ADDON") then s.witness = 0 end
end

local function Positive(v) return (tonumber(v) or 0) > 0 end
-- Check definitions also drive compact, expandable details in the UI.
D.groups = {
	installation = "enabled setupPending version.addon version.library version.build version.interface version.version locale",
	network = "sendAPI registerAPI registration.prefix registration.event registration.native registration.attempts prefixCheck listener chat.InChatMessagingLockdown restricted.chat homeMS worldMS",
	party = "route rosterSize incomplete sync.members sync.refreshFailures sync.pendingSummaries view.viewOrphanedLoads view.viewRemoteLoading",
	quests = "quests tracked unreadableRow differentFlags bags.stacks bags.candidates bags.unknown bags.pending chain.state chain.reason chainView.loading focus hover following flare externalRows providers providerFailures",
	chat = "option.sharingAudience option.announceProgress option.showProgressFor messages.acceptedAnnouncements messages.suppressedAnnouncements messages.byScope messages.byOption whisper.filterErrors",
	maps = "option.showPlayerLocations map.mapEligibleRecords pins.failed pins.hoverFailed pinNative.supported mapBlocks",
	windows = "theme scale uiWidth uiHeight transparent offscreen option.reduceMotion questFocusWindow.IsVisible partyQuestCompareWindow.IsVisible",
	plates = "option.nameplateQuestIconEnabled option.showChatBubbles plates.questStateByUnitToken plates.bubbleStateByFrame plates.tooltipResolveRetryCountByUnitToken pendingVisualCleanup",
	audio = "option.audioEnabled option.audioVolume option.autoThankBuffs audio.played audio.failed audio.suppressed autoThankBuffs.pool autoThankBuffs.moving thanksCooldown",
	controller = "pad.enabled pad.available pad.failed pad.registered pad.reloadRequired macro.status",
	performance = "client.GetFramerate client.GetAddOnMemoryUsage runtime.slowestStep runtime.maxStepMilliseconds runtime.budgetYields runtime.interruptions frames slowFrames worstFrameMS",
	errors = "errors mapBlocks restricted.combat restricted.encounter restricted.map restricted.chat dropped",
}
local function Evaluate(key, b)
	if b["fault." .. key] or (key == "party" and b["fault.identity"]) or (key == "installation" and b["fault.settings"]) then return "unknown" end
	local function Flag(condition) if condition then return "warning" end return "pass" end
	if key == "installation" then
		if b.enabled ~= "true" then return "failed" end
		return Flag(b.setupPending == "true")
	elseif key == "network" then
		if b.sendAPI == "false" or b.prefixCheck == "false" or b.listener == "false" or b["registration.prefix"] == "failed"
			or b["registration.event"] == "failed" then return "failed" end
		if b["fault.native"] or b["registration.prefix"] ~= "registered" or b["registration.event"] ~= "registered" then return "unknown" end
		return Flag(b["chat.InChatMessagingLockdown"] == "true" or b["restricted.chat"] == "true")
	elseif key == "party" then
		if b.route == "none" or b.raid == "true" then return "skipped" end
		return Flag(b.incomplete == "true" or b.duplicateIdentity == "true" or Positive(b["sync.refreshFailures"])
			or Positive(b["view.viewOrphanedLoads"]) or Positive(b["view.viewRemoteLoading"]))
	elseif key == "quests" then return Flag(Positive(b.unreadableRow) or b["chain.reason"] == "provider_missing" or Positive(b.providerFailures) or Positive(b.differentFlags))
	elseif key == "chat" then return Flag(b["option.announceProgress"] == "false" or Positive(b["whisper.filterErrors"]))
	elseif key == "maps" then return Flag(b["option.showPlayerLocations"] == "false" or b["pins.failed"] == "true" or b["pins.hoverFailed"] == "true" or Positive(b.mapBlocks))
	elseif key == "windows" then return Flag(b.offscreen == "true" or b.transparent == "true")
	elseif key == "plates" then return Flag(b.pendingVisualCleanup == "true" or Positive(b["plates.tooltipResolveRetryCountByUnitToken"]))
	elseif key == "audio" then return Flag(Positive(b["audio.failed"]) or b["option.audioEnabled"] == "false"
		or b["option.audioVolume"] == "0" or b["autoThankBuffs.pool"] == "0")
	elseif key == "controller" then
		if not b["pad.enabled"] then return "unknown" end
		if b["pad.enabled"] == "false" then return "skipped" end
		return Flag(b["pad.failed"] == "true" or b["pad.reloadRequired"] == "true" or b["pad.available"] ~= "true")
	elseif key == "performance" then
		if not Positive(b.frames) then return "unknown" end
		return Flag(Positive(b.slowFrames) or Positive(b["runtime.interruptions"]) or (tonumber(b["runtime.maxStepMilliseconds"]) or 0) > 50)
	elseif key == "errors" then return Flag(Positive(b.errors) or Positive(b.mapBlocks)) end
	return "unknown"
end
D.multiplayer = {party = true, quests = true, maps = true, chat = true, all = true}
function QT:StartDiagnosticChecks(category, invite)
	local s = rawget(self, "diagnosticSession")
	if not D.groups[category] and category ~= "all" then return false end
	if not s or (s.phase ~= "choose" and s.phase ~= "options" and s.phase ~= "consent") then return false end
	if s.deadline and Now(self) >= s.deadline then self:InterruptDiagnosticSession("expired"); return false end
	if not Current(self, s) then self:InterruptDiagnosticSession("changed"); return false end
	s.category, s.phase, s.handler, s.runAt = category, "running", 0, Now(self)
	self:WakeFeature("Diagnostics","TickDiagnosticSession")
	local function Check(key, p)
		local c = { key = key, status = "pending", peer = p }
		s.checks[#s.checks + 1] = c
	end
	Check("installation")
	if D.multiplayer[category] then Check("network") end
	for _, key in ipairs(D.categories) do
		if key ~= "all" and (category == "all" or category == key or (category == "party" and (key == "quests" or key == "chat"))) then
			Check(key)
		end
	end
	if category == "performance" or category == "all" then
		s.sample = { frames = 0, slow = 0, max = 0, steps = {} }
	end
	if D.multiplayer[category] and not pcall(Observe, self, s, true) then s.observerFailed = true end
	if invite or s.helper then
		local previous
		for _, p in ipairs(s.peers) do
			if p.selected and Allowed(self, p.name) then
				Check("link" .. p.label, p)
				if s.helper then
					Send(self, s, p, "join", false)
					Send(self, s, p, "join", true)
					Activate(self, s, p)
				else
					p.deadline, p.state, p.previous = s.runAt + 60, "waiting", previous
					previous = p
				end
			end
		end
	end
	Check("report")
	self:RefreshDiagnosticWizard()
	return true
end
local function Progress(a, s, p, now)
	if p.done then return end
	if not Allowed(a, p.name) then p.state, p.done = "changed", true; return end
	if not p.active then
		if now >= p.deadline then p.state, p.done = "unreachable", true
		elseif not p.invited then
			-- Overlapping full-party snapshots can saturate the same receiver.
			-- Start the next link when its predecessor settles, or after one retry interval.
			local prev = p.previous
			if not prev or prev.done or (prev.invited and now >= prev.invited + 6) then
				p.invited, p.state = now, "invited"
				Send(a, s, p, "invite", false)
			end
		elseif now >= p.invited + 6 and not p.fallback then
			p.fallback = true
			Send(a, s, p, "invite", true)
		end
		return
	end
	-- Keep the normal four-packet budget available to real sync traffic.
	-- Progress as soon as replies arrive, even if one route stays silent.
	local f = p.facts
	if not p.directAt and (f.party or now >= p.active + 2) then
		p.directAt = now
		Send(a, s, p, "whisper", true)
	elseif p.directAt and not p.bulkAt and (f.whisper or now >= p.directAt + 2) then
		p.bulkAt = now
		Send(a, s, p, "bulk", false, pattern)
	end
	QuestCheck(a, s, p)
	local ready = f.party and f.whisper and f.bulk and f.summary and f.objective
		and f.partyReceived and f.whisperReceived and f.bulkReceived
	if s.helper and not p.resultSent and (ready or now >= p.deadline - 10) then
		p.resultSent, p.resultSample = now, Pack(a, s, p)
		Send(a, s, p, "result", true, p.resultSample)
	elseif s.helper and p.resultSent and not p.delivered and not p.resultRetried
		and now >= p.resultSent + 6 and now < p.deadline and f.resultW then
		-- A locally accepted fragment can still hit the receiver's assembly cap.
		-- Allow one repeat within the original consent window.
		p.resultRetried = true
		Send(a, s, p, "result", true, p.resultSample)
	end
	local confirmed = s.helper and p.delivered or p.remote
	if now >= p.deadline or (confirmed and (ready or s.helper)) then
		p.done = true
		local r = p.remote
		local both = not r or (r.party == "1" and r.whisper == "1" and r.bulk == "1" and r.summary == "1"
			and (r.objective == "1" or r.objective == "2"))
		p.state = confirmed and (ready and f.objective ~= "0" and both and "complete" or "partial") or "unconfirmed"
		for key in pairs(tests) do if not f[key] then f[key] = "unknown" end end
	end
end
local function FillPerformance(a, s, target)
	local m = s.sample
	if not m then return end
	target.frames, target.slowFrames = D.scalar(m.frames), D.scalar(m.slow)
	target.worstFrameMS = D.scalar(m.max * 1000)
	target.seconds = D.scalar(Now(a) - s.runAt)
	local runtime = a.runtimeCoordinatorState and a.runtimeCoordinatorState.runtime
	if runtime then runtime:Metrics(target,"feature.",D.scalar) end
	for key, v in pairs(m.steps) do target["peak." .. key] = D.scalar(v) end
end
function QT:FinishDiagnosticChecks(reason)
	local s = rawget(self, "diagnosticSession")
	if not s or s.phase ~= "running" then return end
	s.phase, s.outcome = "results", reason or "complete"
	pcall(Observe, self, s, false)
	for _, p in ipairs(s.peers) do
		if p.detail then self:ReleasePartyQuestProgress(p) end
		if not p.done and p.state ~= "idle" then
			if Current(self, s) and reason == "early" and (p.invited or p.active) then Send(self, s, p, "stop", true, nil, true) end
			p.done, p.state = true, "interrupted"
		end
	end
	self:CancelCommunicationOwner(s, "cancelled")
	s.after = D.snapshot(self)
	if reason == "leaving" then s.after.leaving = "true" end
	s.after.witness, s.after.handler = D.scalar(s.witness), D.scalar(s.handler)
	s.after.nativePackets, s.after.unreadablePackets = D.scalar(s.nativePackets), D.scalar(s.unreadable)
	s.after.observerFailed = D.scalar(s.observerFailed == true)
	s.after.runSeconds = D.scalar(Now(self) - s.runAt)
	for _, p in ipairs(s.peers) do
		local h = rawget(self, "supportHistory")
		local views = h and h.views[p.name] or {}
		p.facts.finalPql, p.facts.finalPot = D.scalar(views.pql), D.scalar(views.pot)
		p.facts.finalPqlDetail = D.scalar(views.pqlDetail)
	end
	FillPerformance(self, s, s.after)
	s.concerns = 0
	for _, c in ipairs(s.checks) do
		if c.key == "report" then c.status = "pass"
		elseif c.key == "performance" and s.sample and (s.sample.slow > 0 or Now(self) >= s.runAt + 4) then
			c.status = Evaluate(c.key, s.after)
		elseif c.status == "running" or c.status == "pending" then c.status = "skipped" end
		if c.status ~= "pass" and c.status ~= "skipped" then s.concerns = s.concerns + 1 end
	end
	s.report = D.report(self, s)
	self.diagnosticSession = nil
	self.lastDiagnosticReport = s
	if not reason or reason == "early" then self:RefreshDiagnosticWizard(s) end
end
function QT:InterruptDiagnosticSession(reason)
	local s = rawget(self, "diagnosticSession")
	if not s then return end
	if s.phase == "consent" and reason == "early" and Current(self, s) then
		Send(self, s, s.peers[1], "decline", true, nil, true)
	end
	if s.phase == "running" then self:FinishDiagnosticChecks(reason) else self.diagnosticSession = nil end
	self:HideDiagnosticWizard()
end
local function Tick(a, s)
	local now = Now(a)
	s.lastTick = now
	if not Current(a, s) then a:InterruptDiagnosticSession("changed"); return end
	if s.phase == "consent" then
		if now >= s.deadline then a:InterruptDiagnosticSession("expired")
		elseif not s.presented and not a:IsWorkBlocked("foreign_frame_mutation") then a:RefreshDiagnosticWizard() end
		return
	end
	if s.phase ~= "running" then return end
	local complete, advanced = true, false
	for _, c in ipairs(s.checks) do
		if c.peer then
			local p = c.peer
			Progress(a, s, p, now)
			c.status = not p.done and "running" or p.state == "complete" and "pass"
				or p.state == "decline" and "skipped" or "unknown"
		elseif c.key == "report" then break
		elseif c.key == "performance" then
			if now < s.runAt + 4 then c.status = "running"
			elseif c.status == "running" or c.status == "pending" then
				local stats = D.snapshot(a)
				FillPerformance(a, s, stats)
				c.status = Evaluate(c.key, stats)
			end
		elseif c.status == "pending" and not advanced then
			c.status, advanced = Evaluate(c.key, s.before), true
		end
		if c.status == "pending" or c.status == "running" then complete = false end
	end
	if not s.liveSnapshot then
		for _, p in ipairs(s.peers) do if p.active then s.liveSnapshot = true; break end end
		if s.liveSnapshot then s.during = nil end
	end
	if not s.during then
		s.during = D.snapshot(a)
		s.during.runSeconds = D.scalar(now - s.runAt)
	end
	if complete then a:FinishDiagnosticChecks()
	elseif s.lastPaint ~= math.floor(now) or advanced then
		s.lastPaint = math.floor(now)
		a:RefreshDiagnosticWizard()
	end
end
function QT:TickDiagnosticSession()
	local s = rawget(self, "diagnosticSession")
	if not s then return end
	local ok, err = pcall(Tick, self, s)
	if not ok then
		self:RecordDiagnosticError("diagnostics", err)
		self:InterruptDiagnosticSession("interrupted")
	end
end
