-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
local L = QT.Translate
local order = { cleanup = 1, using = 2, starter = 3, useful = 4, unknown = 5 }
local function Compare(a, b)
	if a.status ~= b.status then return order[a.status] < order[b.status] end
	local x, y = a.stack, b.stack
	if x.name ~= y.name then return x.name < y.name end
	if x.bag ~= y.bag then return x.bag < y.bag end
	return x.slot < y.slot
end

function QT:GetQuestItemMetrics()
	local s = rawget(self, "questItemState")
	return s and s.metrics or {}
end
function QT:GetQuestCleanupCount()
	return self:GetQuestItemMetrics().candidates or 0
end

local function Matching(adapter, row, fresh)
	if not fresh or fresh.status ~= "cleanup" or row.status ~= "cleanup"
		or not adapter.same(row.stack, fresh.stack) or #row.quests ~= #fresh.quests then return false end
	for i, q in ipairs(row.quests) do
		local other = fresh.quests[i]
		if q.id ~= other.id or q.status ~= other.status or q.title ~= other.title then return false end
	end
	return true
end

-- This is the only path to pickup. A queued scan may revoke a review but
-- can never submit it, even after combat, a profile switch or a reload.
local function Submit(s, row)
	local a, adapter, stack = s.a, s.adapter, row.stack
	if not s.open or not a.isEnabled or a.isLeavingWorld or a.isLoggingOut or a:IsRuntimeRestricted()
		or (adapter.live and (a ~= QT or a.isRunningTests)) then return false end
	if s.index.key ~= a.activeCharacterKey then return false end
	local check = a:NewQuestItemIndex(s.index.saved)
	if not check:readLog() or (s.index.provider and not check.provider) then return false end
	check.lookup = s.index.lookup
	local current = adapter.slot(stack.bag, stack.slot, stack.id)
	if not current or not Matching(adapter, row, check:classify(current)) then return false end
	return adapter.delete(stack)
end

function QT:ConfirmQuestItemCleanup(row)
	local s = rawget(self, "questItemState")
	if not s or not row or s.review ~= row or row.status ~= "cleanup" then return false end
	s.review = nil
	local ok, sent = pcall(Submit, s, row)
	if not ok then self:RecordDiagnosticError("quest_item_cleanup", sent) end
	s.changed = not (ok and sent)
	s.queue()
	return ok and sent
end

-- Several quests can be removed together. Let the log and bags settle,
-- then count only retained candidates tied to those particular removals.
local function Notify(s)
	if s.index.building or s.queued then s.noticeWaiting = true; return end
	s.noticeWaiting = nil
	local pending = s.index.notice
	s.index.notice = {}
	if s.away or s.index.saved.quiet or not next(pending) then return end
	local n = 0
	for _, row in ipairs(s.rows) do
		if row.status == "cleanup" then
			for _, q in ipairs(row.quests) do
				if pending[q.id] and q.status == "removed" then n = n + 1; break end
			end
		end
	end
	if n > 0 then s.a:Print(string.format(L("Quest removed. Leftover stacks to review: %d. Open /qt cleanup."), n)) end
end
-- Publish from the slot cache. Completing a lookup needs no new bag reads.
local function Publish(s, reclassify)
	local a, index, adapter = s.a, s.index, s.adapter
	local rows, m = {}, { stacks = 0, candidates = 0, unknown = 0, pending = 0 }
	for bag, slots in pairs(s.slots) do
		m.pending = m.pending + s.pending[bag]
		for slot, row in pairs(slots) do
			if reclassify then
				row = index:classify(row.stack, false)
				slots[slot] = row
			end
			rows[#rows + 1] = row
			if row.status == "cleanup" then m.candidates = m.candidates + 1 end
			if row.status == "unknown" then m.unknown = m.unknown + 1 end
		end
	end
	-- The bag marker and a partial item-side reference must never skip
	-- searching the corresponding quest objectives and source items.
	if #rows > 0 then index:buildLookup(s.scope, s.lookupReady) end
	if index.building or index.failed then m.pending = m.pending + 1 end
	table.sort(rows, Compare)
	m.stacks, s.rows, s.metrics = #rows, rows, m
	if s.review then
		local stack = s.review.stack
		local fresh = s.slots[stack.bag][stack.slot]
		if s.review.status ~= "cleanup" then
			s.review = fresh and fresh.status ~= "cleanup" and fresh.stack.id == stack.id
				and fresh.stack.guid == stack.guid and fresh or nil
		elseif not Matching(adapter, s.review, fresh) then
			s.review, s.changed = nil, true
		end
	end
	if s.noticeWaiting then Notify(s) end
	if s.open then a:DrawQuestItemCleanup() end
end

local function Scan(s)
	local a, adapter, index = s.a, s.adapter, s.index
	s.queued = nil
	if s.away or not a.isEnabled or a.isLeavingWorld or a.isLoggingOut then return end
	if s.full then
		s.full = nil
		index.meta, index.items = {}, {}
		if not index.provider and a.API.GetQuestChainClient() == "forever" then
			index.provider, index.providerReason = a:ResolveForeverQuestProvider({})
		end
		index.complete = index:readLog(true)
		for bag = 0, adapter.last do s.dirty[bag] = true end
	end
	local retry = not index.complete
	for bag in pairs(s.dirty) do
		local items, missing = adapter.bag(bag)
		local slots = {}
		s.slots[bag], s.pending[bag] = slots, not items and 1 or 0
		for id in pairs(missing or {}) do
			s.pending[bag] = s.pending[bag] + 1
			if not s.requested[id] then s.requested[id] = true; adapter.request(id) end
		end
		for slot, stack in pairs(items or {}) do slots[slot] = index:classify(stack, true) end
		if s.pending[bag] > 0 then retry = true else s.dirty[bag] = nil end
	end
	if retry and s.retries < 2 then
		s.retries = s.retries + 1
		s.scope:After("missing", .6, function()
			if not index.complete then s.full = true end
			Scan(s)
		end)
	else
		s.scope:Cancel("missing")
		s.requested = {}
	end
	Publish(s)
end

function QT:QuestItemLifecycle(id, event, title)
	local s = rawget(self, "questItemState")
	if not s or s.away then return end
	if s.review then
		for _, q in ipairs(s.review.quests) do
			if q.id == id then s.review, s.changed = nil, true; break end
		end
	end
	s.index:lifecycle(id, event, title)
	s.queue()
	if next(s.index.notice) then s.scope:After("notice", 1, function() Notify(s) end) end
end
function QT:BAG_UPDATE(_, bag)
	local s = rawget(self, "questItemState")
	if not s or not self:CanAccessValue(bag) or type(bag) ~= "number"
		or bag < 0 or bag > s.adapter.last or bag % 1 ~= 0 then return end
	s.queue(bag)
end
function QT:QuestItemsWorldChanged(entering)
	local s = rawget(self, "questItemState")
	if not s then return end
	s.away, s.review, s.index.notice, s.noticeWaiting = not entering, nil, {}, nil
	if entering then s.queue() else self:CloseQuestItemCleanup() end
end

local function Start(f, a)
	local adapter = a.API.GetQuestBags and a.API.GetQuestBags()
	if not adapter or (adapter.live and (a ~= QT or a.isRunningTests)) then return end
	local s = { a = a, scope = f, index = a:NewQuestItemIndex(), adapter = adapter,
		dirty = {}, slots = {}, pending = {}, requested = {}, rows = {}, metrics = {} }
	a.questItemState = s
	f:Own(function()
		adapter.listen(nil)
		a:CloseQuestItemCleanup()
		a.questItemState = nil
	end)
	function s.lookupReady()
		if not s.away and not s.full then Publish(s, true) end
	end
	function s.queue(bag)
		if bag then s.dirty[bag] = true else s.full = true end
		s.retries = 0
		if s.queued or s.away then return end
		s.queued = true
		f:After("scan", .12, function() Scan(s) end)
	end
	f:On("Quests", "snapshot", function()
		if s.full then return end
		local byID = a:GetQuestSnapshotStateStore().byQuestID
		for id, q in pairs(byID) do
			local old = s.index.active[id]
			if not old or old.questLogIndex ~= q.questLogIndex or old.title ~= q.title then return s.queue() end
		end
		for id in pairs(s.index.active) do if not byID[id] then return s.queue() end end
	end)
	f:On("Settings", "profile", function() s.review = nil; s.queue() end)
	adapter.listen(function(kind, id, item, tip)
		if not a.isEnabled or s.away or (adapter.live and a.isRunningTests) then return end
		if kind == "associated" then
			local q = s.index.active[id]
			s.index:remember(id, item, q and q.title)
			s.queue()
		elseif kind == "tooltip" then
			local row = s.slots[id] and s.slots[id][item]
			if row and not s.dirty[id] and not s.full then a:AnnotateQuestItem(tip, row) end
		end
	end)
	s.queue()
end
QT:RegisterFeature({
	name = "QuestItems", depends = { "Quests", "Settings", "Announcements" },
	start = function(f, a) Start(f, a) end,
})
