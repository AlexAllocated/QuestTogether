-- Party membership owns cached objective data; views only own subscriptions.
-- Incoming events are applied before display filters. Paced snapshots warm the
-- cache and repair missed updates even when neither quest view is open.
local QT = _G.QuestTogether
QT.PARTY_DETAIL_BATCH_LIMIT = 20
local progress = { QUEST_PROGRESS = true, WORLD_QUEST_PROGRESS = true, BONUS_OBJECTIVE_PROGRESS = true }
local completed = { QUEST_COMPLETED = true, WORLD_QUEST_COMPLETED = true, BONUS_OBJECTIVE_COMPLETED = true }
local function Now(a)
	return a:GetPartyQuestCompareTime()
end
local function Store(a)
	local s = rawget(a, "partyQuestProgress")
	if not s then
		s = {}
		a.partyQuestProgress = s
	end
	return s
end
local function Key(name, id)
	return name .. ":" .. id
end
local function Listening(a, r, listener)
	return (not listener.requiresGroup or a:IsGroupedSender(r.name)) and (not listener.current or listener.current())
end
local function PartyOwned(a, r)
	return r.partyOwner and a:GetPartyQuestSyncMember(r.name) == r.partyOwner
end
local function Current(a, r)
	if not a.isEnabled or a.isLoggingOut or Store(a)[r.key] ~= r or a:IsIgnoredPlayerName(r.name) then
		return false
	end
	if r.partyOwner then return PartyOwned(a, r) == true end
	for _, listener in pairs(r.listeners) do
		if Listening(a, r, listener) then
			return true
		end
	end
	return false
end
local function Viewed(a, r)
	for _, listener in pairs(r.listeners) do
		if not listener.background and Listening(a, r, listener) then return true end
	end
	return false
end
local function Interval(a, r)
	if Viewed(a, r) then return 30 end
	-- Leave a longer repair window for a full group's shared transfer budget.
	if r.partyOwner and r.partyOwner.supportsDetailBatch and #(a.partyMemberOrder or {}) >= 4 then return 100 end
	return 120
end
local function Retire(a, r)
	Store(a)[r.key] = nil
	if r.requestId and a.pendingQuestCompareRequests then
		a:ClearPendingQuestCompare(r.requestId, a.pendingQuestCompareRequests[r.requestId])
	end
	r.requestId, r.requesting, r.entry, r.objectives = nil, nil, nil, nil
	r.state, r.events, r.clocks, r.listeners = "unknown", {}, {}, {}
end
local function Notify(a, r)
	r.detailRevision = (r.detailRevision or 0) + 1
	a.partyProgressDue = nil
	a:WakeFeature("Party","UpdatePartyQuestProgress",Now(a)+.2)
	for owner, listener in pairs(r.listeners) do
		if Listening(a, r, listener) then
			listener.callback(r, owner)
		end
	end
end
-- A complete log supersedes overlapping detail requests without relying on
-- an ANN (for example when acceptance was dropped). Unchanged summary fields
-- retain accepted objective progress, but cannot certify an older pending reply.
function QT:ReconcilePartyQuestProgress(member, entries, recovered)
	self:WakeFeature("Party","UpdatePartyQuestProgress",Now(self)+.2)
	self.partyProgressDue = nil
	for _, r in pairs(rawget(self, "partyQuestProgress") or {}) do
		if r.partyOwner == member then
			local entry = entries[r.questId]
			local previous = r.entry
			if r.hasSummary then previous = r.summaryEntry end
			local changed = (r.hasSummary or r.hasEntry) and not self:SamePartyQuestSummary(previous, entry)
			local first = not r.hasSummary
			local reset = (r.stale and not r.hasSummary) or changed or (first and (not entry or entry.isComplete == true))
			local pending = r.requestId or r.requesting
			if reset or pending then
				r.generation = (r.generation or 0) + 1
				if r.requestId and self.pendingQuestCompareRequests then
					self:ClearPendingQuestCompare(r.requestId, self.pendingQuestCompareRequests[r.requestId], "superseded")
				end
				r.requestId, r.requesting, r.events, r.lastRequest = nil, nil, {}, nil
				r.nextRequest = entry and 0 or Now(self) + 120
			end
			if reset then
				r.stale, r.refreshError, r.updatedAt = nil, nil, Now(self)
				r.pendingMilestone = nil
				r.entry, r.objectives, r.hasEntry = entry, nil, entry == nil
				r.state = entry and "loading" or "ready"
				r.notice = not entry and "Not in log" or entry.isComplete and "Ready" or nil
			end
			if first and entry and not r.entry then r.entry = entry end
			r.summaryEntry, r.hasSummary = entry, true
			if reset or first or pending or (recovered and Viewed(self, r)) then Notify(self, r) end
			if not entry then
				r.updatedAt, r.stale = Now(self), nil
				-- An event may have created background interest before the first
				-- log snapshot. Confirmed absence retires that interest as well.
				r.listeners[member] = nil
				member.objectiveDetails[r.questId], member.detailTokens[r.questId] = nil, nil
				if not next(r.listeners) and not r.detachedAt then r.detachedAt = Now(self) end
			end
		end
	end
end
local function Apply(a, r, event)
	local kind = event.eventType
	if kind == "QUEST_REMOVED" or completed[kind] then
		r.entry, r.objectives, r.state, r.hasEntry = nil, nil, "ready", true
		r.notice = completed[kind] and "Completed" or "Missing"
		return true
	end
	if kind == "QUEST_READY_TO_TURN_IN" then
		r.notice, r.state, r.pendingMilestone = "Ready", "ready", true
		r.nextRequest = 0
		if r.entry then
			r.entry = a:DeepCopy(r.entry)
			r.entry.isComplete = true
		end
		return true
	end
	if kind == "QUEST_ACCEPTED" then
		r.objectives, r.entry, r.notice, r.state, r.hasEntry = nil, nil, nil, "loading", false
		r.pendingMilestone = nil
		r.nextRequest = 0
		return true
	end
	if not progress[kind] then
		return false
	end
	local facts = a:DecodeAnnouncementFacts(event.eventFacts)
	if
		not facts
		or not facts.index
		or facts.index > 20
		or (facts.kind ~= "c" and facts.kind ~= "p" and facts.kind ~= "o")
	then
		return false
	end
	local text = a:CleanQuestCompareObjectiveText(event.text)
	if text == "" then
		return false
	end
	-- Use the sender's wording and index, never another player's quest stage or locale.
	local objective = {
		questId = r.questId,
		objectiveIndex = facts.index,
		text = text,
		kind = facts.kind == "p" and "progressbar" or "event",
		current = facts.kind ~= "o" and facts.current or nil,
		required = facts.kind == "p" and 100 or facts.required,
		finished = facts.kind == "o" and facts.current == 1
			or facts.kind == "p" and facts.current == 100
			or facts.required ~= nil and facts.current >= facts.required,
	}
	local rows, replaced = {}, false
	for _, row in ipairs(r.objectives or {}) do
		if row.objectiveIndex == facts.index then
			-- A changed target can mean a new stage. Retire unverified siblings
			-- until a new full detail snapshot establishes the current stage.
			if a:GetObjectiveProgressIdentity(row.text) ~= a:GetObjectiveProgressIdentity(text) then
				r.objectives = {}
				r.nextRequest = 0
				break
			end
		end
	end
	for _, row in ipairs(r.objectives or {}) do
		if row.objectiveIndex == facts.index then
			rows[#rows + 1] = objective
			replaced = true
		else
			rows[#rows + 1] = row
		end
	end
	if not replaced then
		rows[#rows + 1] = objective
	end
	table.sort(rows, function(x, y)
		return x.objectiveIndex < y.objectiveIndex
	end)
	r.objectives, r.state, r.notice, r.pendingMilestone = rows, "ready", nil, nil
	return true
end
function QT:ApplyPartyQuestProgressEvent(record, event)
	return Apply(self, record, event)
end

local function Interrupt(a, r, reason)
	r.generation = (r.generation or 0) + 1
	if r.requestId then a:ClearPendingQuestCompare(r.requestId, a:GetPendingQuestCompare(r.requestId), "cancelled") end
	r.requestId, r.requesting, r.events = nil, nil, {}
	r.nextRequest, r.refreshError = Now(a) + (Viewed(a, r) and 5 or 30), reason
	if not r.hasEntry and not r.objectives and not r.notice then r.state = "unknown" end
	Notify(a, r)
end

-- Summary expiry changes the meaning of still-current counters. Inform only
-- active views, without invalidating or replaying the underlying observations.
function QT:NotifyPartyQuestExpiry(member)
	for _, r in pairs(member.objectiveDetails) do
		if Viewed(self, r) then Notify(self, r) end
	end
end

function QT:InvalidatePartyQuestProgress(member)
	for _, r in pairs(rawget(self, "partyQuestProgress") or {}) do
		if r.partyOwner == member then
			r.stale, r.clocks, r.hasSummary = true, {}, nil
			Interrupt(self, r, "departure")
		end
	end
end

local function Install(self, r, entry, start)
	r.stale = nil
	r.requestId, r.requesting, r.state, r.hasEntry = nil, nil, "ready", true
	r.nextRequest, r.pendingMilestone = Now(self) + Interval(self, r), nil
	r.refreshError = nil
	r.entry, r.objectives = entry, entry and entry.objectives
	r.notice = not entry and (r.notice == "Completed" and "Completed" or "Not in log")
		or entry.isComplete and "Ready"
		or nil
	-- Events observed while this snapshot was in flight take precedence.
	for _, item in ipairs(r.events) do
		if item.serial > start then
			Apply(self, r, item.event)
		end
	end
	r.events, r.updatedAt = {}, Now(self)
	r.snapshotAt = r.updatedAt
	Notify(self, r)
end

local function Urgent(r, now)
	return now - (r.updatedAt or r.createdAt or now) >= (r.hasEntry and 135 or 60)
end
local function Prefer(a, own, now, x, y, background)
	local xv, yv = not background and Viewed(a, x), not background and Viewed(a, y)
	if xv ~= yv then return xv end
	if not xv and x.partyOwner ~= y.partyOwner then
		local xs = x.partyOwner and x.partyOwner.lastBackgroundStart or 0
		local ys = y.partyOwner and y.partyOwner.lastBackgroundStart or 0
		if xs ~= ys then return xs < ys end
	end
	-- Aging crosses the shared/speculative boundary before expiry.
	local xu, yu = Urgent(x, now), Urgent(y, now)
	if xu ~= yu then return xu end
	if xu then
		local xt, yt = x.updatedAt or x.createdAt or 0, y.updatedAt or y.createdAt or 0
		if xt ~= yt then return xt < yt end
	else
		local xs, ys = own[x.questId] ~= nil, own[y.questId] ~= nil
		if xs ~= ys then return xs end
		if (x.hasEntry == true) ~= (y.hasEntry == true) then return not x.hasEntry end
	end
	local xn, yn = x.nextRequest or 0, y.nextRequest or 0
	if xn ~= yn then return xn < yn end
	return x.key < y.key
end

local function ExtraInterests(a, r, now)
	local owner = r.partyOwner
	if not owner.supportsDetailBatch or not owner.revision or not owner.entries[r.questId] or r.refreshError then return end
	local due = {}
	for _, other in pairs(owner.objectiveDetails) do
		if other ~= r and owner.entries[other.questId] and other.listeners[owner] and not other.requestId and not other.requesting
			and now + 5 >= (other.nextRequest or 0) and (not other.lastRequest or now >= other.lastRequest + 5)
			and not Viewed(a, other) then
			due[#due + 1] = other
		end
	end
	if #due == 0 then return end
	local own = a:GetQuestSnapshotByQuestID()
	table.sort(due, function(x, y) return Prefer(a, own, now, x, y, true) end)
	local batch, ids = {}, { r.questId }
	local bytes = #owner.revision + 1 + #tostring(r.questId)
	for i = 1, math.min(QT.PARTY_DETAIL_BATCH_LIMIT - 1, #due) do
		local other = due[i]
		bytes = bytes + 1 + #tostring(other.questId)
		if bytes > 240 then break end
		ids[i+1] = other.questId
		batch[i] = { record = other, generation = other.generation, serial = other.serial, sampledAt = owner.sampledAt }
	end
	-- A conditional read is safe only for a complete set of certified rows.
	-- Keep the immutable inputs until delivery, even if live events arrive.
	local prior, version = {}, nil
	for _, id in ipairs(ids) do
		local detail = owner.objectiveDetails[id]
		local entry = detail and detail.entry
		if not entry or entry.counterRevision ~= owner.revision or not entry.counterVersion
			or entry.objectives ~= detail.objectives then
			prior, version = nil, nil
			break
		end
		prior[id] = entry
		version = math.min(version or entry.counterVersion, entry.counterVersion)
	end
	return batch, { ids = ids, entries = owner.entries, revision = owner.revision, prior = prior, version = version,
		wire = owner.revision .. ":" .. table.concat(ids, ",") }
end

function QT:RequestPartyQuestProgress(r)
	if r.requestId then
		local pending, requestProgress = self:GetLiveQuestCompare(r.requestId)
		if not pending then
			Interrupt(self, r, "interrupted")
		elseif pending.requiresGroup and next(r.listeners) and self:IsPartyQuestResponseStalled(requestProgress, Now(self)) then
			Interrupt(self, r, "timeout")
		end
	elseif r.requesting and Now(self) - r.lastRequest >= 2 then
		Interrupt(self, r, "interrupted")
	end
	if
		not Current(self, r)
		or r.requestId
		or r.requesting
		or Now(self) < (r.nextRequest or 0)
		or (r.lastRequest and Now(self) < r.lastRequest + 5)
		or (PartyOwned(self, r) and not Viewed(self, r) and Now(self) < (self.partyQuestProgressNextRequest or 0))
	then
		return
	end
	-- Detached views retain their accepted data and in-flight request, but only
	-- the party's background interests or an active view schedule further reads.
	if not next(r.listeners) then return end
	local background = PartyOwned(self, r) and not Viewed(self, r)
	if background then
		if r.partyOwner.stale or not r.partyOwner.sampledAt then return end
		-- A newly freed peer lane belongs to a due summary before speculative
		-- counters, even when both jobs woke in the opposite order.
		if r.partyOwner.nextRequest and r.partyOwner.nextRequest <= Now(self) then
			self:WakeFeature("Party", "UpdatePartyQuestSync")
			return
		end
		for _, pending in pairs(rawget(self, "pendingQuestCompareRequests") or {}) do
			if pending.targetName == r.name then return end
		end
	end
	-- One interactive lane per peer may pass a speculative cache fill.
	for _, other in pairs(Store(self)) do
		if other ~= r and other.name == r.name and (other.requestId or other.requesting)
			and (background or not other.backgroundRequest) then return end
	end
	r.backgroundRequest = background
	r.lastRequest, r.nextRequest, r.requesting = Now(self), Now(self) + Interval(self, r), true
	if PartyOwned(self, r) then self.partyQuestProgressNextRequest = Now(self) + 0.5 end
	local start, entry, done = r.serial, nil, false
	local generation = (r.generation or 0) + 1
	r.generation = generation
	local function Valid()
		return Current(self, r) and r.generation == generation
	end
	local grouped = true
	for _, listener in pairs(r.listeners) do
		if Listening(self, r, listener) and not listener.requiresGroup then
			grouped = false
		end
	end
	local batch, request
	if background and grouped then
		r.partyOwner.lastBackgroundStart = r.lastRequest
		batch, request = ExtraInterests(self, r, r.lastRequest)
	end
	local sent, id = self:StartQuestComparison(r.name, grouped, {
		batch = request,
		background = background or nil,
		objectiveQuestId = r.questId,
		isCurrent = Valid,
		onEntry = function(value)
			if not Valid() then return end
			local questId = self:NormalizeQuestID(value.questId)
			if questId == r.questId then entry = value; return end
			for _, slot in ipairs(batch or {}) do
				if slot.record.questId == questId then slot.entry = value; return end
			end
		end,
		onDone = function()
			done = true
			if not Valid() then
				if r.generation == generation then Interrupt(self, r, "cancelled") end
				return
			end
			Install(self, r, entry, start)
			for _, slot in ipairs(batch or {}) do
				local other = slot.record
				if slot.entry and Current(self, other) and other.partyOwner == r.partyOwner
					and other.generation == slot.generation and other.serial == slot.serial
					and other.partyOwner and other.partyOwner.sampledAt == slot.sampledAt and other.listeners[other.partyOwner]
					and not (other.requestId or other.requesting or Viewed(self, other)) then
					Install(self, other, slot.entry, slot.serial)
				end
			end
		end,
		onTimeout = function(reason)
			done = true
			if r.generation == generation then Interrupt(self, r, reason or "timeout") end
		end,
	})
	if done or r.generation ~= generation then return end
	r.requesting = nil
	if sent and id then
		r.requestId = id
	else
		Interrupt(self, r, "unavailable")
	end
end
function QT:AcquirePartyQuestProgress(name, id, owner, callback, requiresGroup, isCurrent, options)
	name, id = self:NormalizeMemberName(name), self:NormalizeQuestID(id)
	if not name or not id or self:IsIgnoredPlayerName(name) then
		return
	end
	local partyOwner = requiresGroup and self:GetPartyQuestSyncMember(name)
	if requiresGroup and not partyOwner then
		-- A hover can run before the first periodic tick after joining. Establish
		-- membership ownership now so even that first fetch survives unhover.
		self:UpdatePartyQuestSync()
		partyOwner = self:GetPartyQuestSyncMember(name)
	end
	local store, key = Store(self), Key(name, id)
	local r = store[key]
	if r and r.partyOwner and not PartyOwned(self, r) then Retire(self, r); r = nil end
	if not r then
		local count, oldest = 0, nil
		for _, cached in pairs(store) do
			if cached.name == name then
				count = count + 1
				if not next(cached.listeners) and not cached.requestId
					and (not oldest or (cached.updatedAt or 0) < (oldest.updatedAt or 0)) then oldest = cached end
			end
		end
		-- A full party log is at most 100 quests. Leave a little room for absent
		-- quests hovered in POT, without allowing arbitrary incoming IDs to grow memory.
		if count >= 128 then
			if not oldest then return end
			Retire(self, oldest)
		end
		r = {
			key = key,
			createdAt = Now(self),
			name = name,
			questId = id,
			state = "loading",
			listeners = {},
			events = {},
			clocks = {},
			serial = 0,
		}
		local member = partyOwner
		if member and member.state == "ready" then
			r.summaryEntry, r.hasSummary = member.entries[id], true
			r.entry = member.entries[id]
			if r.entry and r.entry.isComplete then
				r.state, r.notice, r.pendingMilestone = "ready", "Ready", true
			end
		end
		if member and member.state == "ready" and not member.entries[id] then
			r.state, r.hasEntry, r.notice = "ready", true, "Not in log"
			r.updatedAt, r.nextRequest = Now(self), Now(self) + 120
		end
		store[key] = r
	end
	r.partyOwner, r.detachedAt = r.partyOwner or partyOwner, nil
	self:WakeFeature("Party","UpdatePartyQuestProgress",Now(self)+.2)
	if r.partyOwner and r.partyOwner.entries[id] and r.hasEntry and not r.entry then
		r.hasEntry, r.state, r.notice, r.nextRequest = false, "loading", nil, 0
	end
	self.partyProgressDue = nil
	r.listeners[owner] = { callback = callback, requiresGroup = requiresGroup == true, current = isCurrent,
		background = options and options.background == true }
	if not (options and options.background) then
		r.lastViewed = Now(self)
		-- A newly visible record gets the faster repair cadence without replacing
		-- a pending request or throwing away its last successful snapshot.
		local lastRead = math.max(r.snapshotAt or 0, r.lastRequest or 0)
		if lastRead > 0 then r.nextRequest = math.min(r.nextRequest or 0, lastRead + 30) end
		-- A caller testing a fresh read can join an outstanding request or
		-- bring the next one forward. Retain the visible value, normal
		-- per-peer pacing, and the five-second minimum between requests.
		if options and options.freshSince and (not r.snapshotAt or r.snapshotAt < options.freshSince)
			and not r.requestId and not r.requesting then
			r.nextRequest = 0
		end
		self:RequestPartyQuestProgress(r)
	end
	return r
end
function QT:HasPendingPartyQuestProgress(owner)
	for _, r in pairs(rawget(self, "partyQuestProgress") or {}) do
		if r.listeners[owner] and (r.requestId or r.requesting or r.state == "loading") then
			return true
		end
	end
	return false
end

function QT:ReleasePartyQuestProgress(owner, questId)
	self:WakeFeature("Party","UpdatePartyQuestProgress",Now(self)+.2)
	self.partyProgressDue = nil
	for key, r in pairs(rawget(self, "partyQuestProgress") or {}) do
		if r.listeners[owner] and (not questId or r.questId == questId) then
			r.listeners[owner] = nil
			if not next(r.listeners) then
				if PartyOwned(self, r) then r.detachedAt = Now(self) else Retire(self, r) end
			end
		end
	end
end
function QT:ObservePartyQuestProgress(event, sender, context)
	local kind = event.eventType
	if not progress[kind] and not completed[kind] and kind ~= "QUEST_REMOVED"
		and kind ~= "QUEST_READY_TO_TURN_IN" and kind ~= "QUEST_ACCEPTED" then return end
	local id = self:NormalizeQuestID(event.questId)
	sender = self:NormalizeMemberName(sender)
	local r = sender and id and (rawget(self, "partyQuestProgress") or {})[Key(sender, id)]
	local member = sender and id and self:GetPartyQuestSyncMember(sender)
	if not r and member then
		-- Even an unviewed quest can receive a useful event before its full log
		-- arrives. Retain it and let the summary/background scan establish detail.
		r = self:AcquirePartyQuestProgress(sender, id, member, function(detail)
			if self:AcceptPartyQuestDetail(member, id, detail) and self.publishPartySummary then
				self.publishPartySummary()
			end
		end, true, function() return self:GetPartyQuestSyncMember(sender) == member end, { background = true })
	end
	if not r or not Current(self, r) then
		return
	end
	local facts = self:DecodeAnnouncementFacts(event.eventFacts)
	local index = progress[event.eventType] and facts and facts.index or 0
	local stamp = self:SafeToNumber(event.occurredAt) or 0
	local sequence, epoch = self:SafeToNumber(context and context.sequence) or 0, context and context.session
	-- Order each objective separately: out-of-order updates to different rows
	-- are still useful. A lifecycle event establishes a barrier for all rows.
	local clock = r.clocks[index]
	local barrier = r.clocks[0]
	local function Older(c)
		return c
			and (stamp < c.stamp or (stamp == c.stamp and epoch == c.epoch and sequence > 0 and sequence <= c.sequence))
	end
	if index == 0 then
		for _, previous in pairs(r.clocks) do
			if Older(previous) then
				return
			end
		end
	end
	if Older(clock) or (index ~= 0 and Older(barrier)) then
		return
	end
	if not Apply(self, r, event) then
		return
	end
	r.clocks[index] = { stamp = stamp, sequence = sequence, epoch = epoch }
	r.serial = r.serial + 1
	if r.requestId or r.requesting then
		for i = #r.events, 1, -1 do
			if index == 0 or r.events[i].index == index then
				table.remove(r.events, i)
			end
		end
		if #r.events < 21 then
			r.events[#r.events + 1] = { index = index, serial = r.serial, event = self:DeepCopy(event) }
		end
	end
	r.updatedAt, r.stale, r.refreshError = Now(self), nil, nil
	Notify(self, r)
	return true
end
function QT:UpdatePartyQuestProgress()
	local now = Now(self)
	if self.partyProgressDue and now < self.partyProgressDue and now >= self.partyProgressCheck then return end
	local records, candidates, valid = {}, {}, {}
	local own = self:GetQuestSnapshotByQuestID()
	local function HigherPriority(a, b)
		return Prefer(self, own, now, a, b)
	end
	self.partyProgressDue, self.partyProgressCheck = now + 150, now
	for _, r in pairs(rawget(self, "partyQuestProgress") or {}) do
		-- Group ownership is stable between roster changes. Check each member once.
		local owner = r.partyOwner
		if owner and valid[owner] == nil then valid[owner] = PartyOwned(self, r) == true end
		local viewed = Viewed(self, r)
		local due = math.max(r.nextRequest or 0, r.lastRequest and r.lastRequest + 5 or 0)
		if not next(r.listeners) then due = (r.detachedAt or now) + 120.01 end
		if r.updatedAt and not r.stale then due = math.min(due, r.updatedAt + 150) end
		if not owner or not valid[owner] or r.requestId or r.requesting or (viewed and now >= due) then
			records[#records+1] = r
		elseif now >= due then
			-- Only the highest-priority due background interest per member
			-- can claim its lane. Expirations still run for every due record.
			local prev = candidates[owner]
			if not next(r.listeners) or (r.updatedAt and not r.stale and now-r.updatedAt>=150) then
				records[#records+1] = r
			elseif not prev or HigherPriority(r,prev) then
				candidates[owner] = r
			end
		elseif self.partyProgressDue then
			self.partyProgressDue = math.min(self.partyProgressDue,due)
		end
	end
	for _,r in pairs(candidates) do records[#records+1] = r end
	if #records == 0 then return end
	-- Request completions, interest changes and roster events wake directly.
	-- A parked lane only needs its next pace boundary or a stall watchdog.
	local pace = self.partyQuestProgressNextRequest or 0
	self.partyProgressDue = math.min(self.partyProgressDue or now, now + 1, pace > now and pace or now + .5)
	table.sort(records, HigherPriority)
	for _, r in ipairs(records) do
		if not Current(self, r) or (not next(r.listeners) and not r.requestId and not r.requesting
			and Now(self) - (r.detachedAt or Now(self)) > 120) then
			Retire(self, r)
		else
			if r.updatedAt and not r.stale and Now(self) - r.updatedAt >= 150 then
				r.stale = true
				Notify(self, r)
			end
			for owner, listener in pairs(r.listeners) do
				if not Listening(self, r, listener) then self:ReleasePartyQuestProgress(owner, r.questId) end
			end
			self:RequestPartyQuestProgress(r)
			if self.partyProgressDue and Viewed(self, r) then
				self.partyProgressDue = math.min(self.partyProgressDue, now + .2)
			end
		end
	end
end
function QT:ResetPartyQuestProgress()
	self.partyProgressDue = nil
	for _, r in pairs(rawget(self, "partyQuestProgress") or {}) do
		Retire(self, r)
	end
	self.partyQuestProgress, self.partyQuestProgressNextRequest = nil, nil
end
