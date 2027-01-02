-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
local Index = {}
Index.__index = Index
local function ID(id)
	return type(id) == "number" and id > 0 and id <= 1e9 and id % 1 == 0
end
local function Title(text)
	if type(text) == "string" and #text > 0 and #text <= 512 and not text:find("[|%c]") then return text end
end

-- A small character-local journal. Never store a bag slot, item GUID or link.
-- Forgetting an association cannot turn a missing quest into a completed one.
local function History(a)
	local all = a.db and a.db.questItemsByCharacter
	local key = a.activeCharacterKey
	if type(all) ~= "table" or not key or key == "Unknown" or key:match("^Unknown%-") then return {} end
	local history = all[key]
	if type(history) ~= "table" then history = {}; all[key] = history end
	if type(history.quests) ~= "table" then history.quests = {} end
	for id, record in pairs(history.quests) do
		if not ID(id) or type(record) ~= "table" or type(record.items) ~= "table"
			or type(record.time) ~= "number" then history.quests[id] = nil end
	end
	return history
end
function QT:NewQuestItemIndex(journal)
	local saved = journal or History(self)
	local provider, providerReason
	if self.API.GetQuestChainClient and self.API.GetQuestChainClient() == "forever" then
		provider, providerReason = self:ResolveForeverQuestProvider({})
	end
	return setmetatable({ a = self, key = self.activeCharacterKey, saved = saved, history = saved.quests or {}, provider = provider,
		providerReason = providerReason, meta = {}, items = {}, active = {}, native = {}, notice = {} }, Index)
end

function Index:remember(id, item, title)
	if not ID(id) or not ID(item) then return end
	local r = self.history[id]
	if not r then
		local count, oldest = 0, nil
		for k, v in pairs(self.history) do
			count = count + 1
			if not self.active[k] and (not oldest or v.time < self.history[oldest].time) then oldest = k end
		end
		if count >= 256 then
			if not oldest then return end
			self.history[oldest] = nil
		end
		r = { items = {}, time = self.a.API.GetServerTime() or 0 }
		self.history[id] = r
	end
	if not r.items[item] then
		local count = 0
		for _ in pairs(r.items) do count = count + 1 end
		if count >= 32 then return end
		r.items[item] = true
	end
	r.title = Title(title) or Title(r.title)
end

function Index:lifecycle(id, event, title)
	if not ID(id) then return end
	local r = self.history[id]
	if event == "removed" then
		if r and r.state == "completed" then return end
		-- The item may still be loading when the quest leaves the log.
		local meta = self:quest(id)
		if meta then
			for item in pairs(meta.refs) do self:remember(id, item, meta.title) end
			r = self.history[id]
		end
	end
	if r then
		r.state, r.time = event, self.a.API.GetServerTime() or 0
		r.title = Title(title) or Title(r.title)
	end
	self.notice[id] = event == "removed" and r and true or nil
end

-- Public QuestieDB contract 4. Keep full records only for relevant quests.
-- A reverse relation alone is useful context, but cannot authorize deletion.
local linkFields = { "sourceItemId", "requiredSourceItems", "objectives", "extraObjectives", "startedBy" }
local questFields = { unpack(linkFields) }
for _, field in ipairs({ "name", "specialFlags", "questFlags" }) do questFields[#questFields + 1] = field end
local itemFields = { "startQuest", "relatedQuests", "teachesSpell", "class" }
local function ReadLinks(data, Add)
	Add(data[1])
	for _, item in ipairs(data[2] or {}) do Add(item) end
	local objectives = data[3] or {}
	for _, row in ipairs(objectives[3] or {}) do Add(row[1]) end
	for _, row in ipairs(objectives[6] or {}) do Add(row[3]) end
	for _, row in ipairs(data[4] or {}) do
		for _, ref in ipairs(row[5] or {}) do if ref[1] == "item" then Add(ref[2]) end end
	end
	for _, item in ipairs(data[5] and data[5][3] or {}) do Add(item, true) end
end
local function QuestMeta(db, id)
	local data = db.Quest.GetAll(id, questFields)
	if not data then return end
	local refs, starts = {}, {}
	ReadLinks(data, function(item, starter)
		if ID(item) then
			if starter then starts[item] = true else refs[item] = true end
		end
	end)
	local flags = data[8] or 0
	return { refs = refs, starts = starts, title = Title(data[6]),
		repeatable = (data[7] or 0) % 2 == 1 or math.floor(flags / 4096) % 2 == 1
			or math.floor(flags / 32768) % 2 == 1 }
end
-- Item.relatedQuests omits many source items and objectives. Build the
-- inverse once per session with quest items. Even a known link may be
-- missing a second quest. A partial index must never authorize deletion.
function Index:buildLookup(scope, ready)
	if not self.provider or self.lookup or self.building or self.failed then return end
	local quests, profile = self.provider.Quest, self.a.API.ProfileMilliseconds
	local cursor, ids, lookup, current = 1, nil, {}, nil
	local function Add(item)
		if not ID(item) then return end
		local list = lookup[item]
		if not list then list = {}; lookup[item] = list end
		if list[#list] ~= current then list[#list + 1] = current end
	end
	local function Slice()
		ids = ids or quests.GetAllIds()
		assert(type(ids) == "table" and #ids > 0 and #ids <= 100000)
		local started = profile and profile()
		for i = 1, 40 do
			current = ids[cursor]
			assert(ID(current))
			local data = quests.GetAll(current, linkFields)
			assert(type(data) == "table")
			ReadLinks(data, Add)
			cursor = cursor + 1
			if cursor > #ids then return true end
			if started and i % 4 == 0 and profile() - started >= .65 then break end
		end
	end
	local function Advance()
		local ok, done = pcall(Slice)
		if ok and not done then scope:At("lookup", 0, Advance); return end
		self.building = nil
		if ok then self.lookup = lookup else self.failed = true end
		ready()
	end
	self.building = true
	scope:At("lookup", 0, Advance)
end
function Index:quest(id)
	if not self.provider then return end
	if self.meta[id] == nil then
		local ok, meta = pcall(QuestMeta, self.provider, id)
		if not ok or not meta then self.meta[id] = false; return end
		self.meta[id] = meta
	end
	return self.meta[id] or nil
end
function Index:item(id)
	if not self.provider or type(self.provider.Item) ~= "table" then return end
	if not self.items[id] then
		local ok, data = pcall(self.provider.Item.GetAll, id, itemFields)
		if not ok or type(data) ~= "table" or type(data[2] or {}) ~= "table" then return end
		self.items[id] = data
	end
	return self.items[id]
end

function Index:setLog(active, complete, observe)
	self.active, self.complete, self.native = active, complete, {}
	local bags = self.a.API.GetQuestBags()
	for id, entry in pairs(active) do
		if observe and self.history[id] and not self.notice[id] then self.history[id].state = "active" end
		local item = bags.special(entry.questLogIndex)
		if item then
			self.native[id] = item
			if observe then self:remember(id, item, entry.title) end
		end
	end
end

-- Re-read the complete log on confirmation. A partially unreadable log,
-- even with a previously healthy snapshot, cannot clear a stack for removal.
function Index:readLog(observe)
	local api = self.a.API
	local size = api.GetNumQuestLogEntries()
	if not size then return false end
	local active = {}
	for i = 1, size do
		local row = api.GetQuestLogInfo(i)
		if not row then return false end
		if not row.isHeader then
			if not ID(row.questID) or active[row.questID] then return false end
			active[row.questID] = { title = row.title, questLogIndex = i }
		end
	end
	if size ~= api.GetNumQuestLogEntries() then return false end
	for id in pairs(self.a.pendingQuestAcceptances or {}) do
		if not active[id] then return false end
	end
	self:setLog(active, true, observe)
	return true
end

local priority = { active = 1, repeatable = 2, incomplete = 3, unknown = 4, removed = 5, completed = 6 }
local function ByRelevance(a, b)
	local x, y = priority[a.status] or priority.unknown, priority[b.status] or priority.unknown
	if x ~= y then return x < y end
	return a.id < b.id
end

function Index:classify(stack, observe)
	local api, item = self.a.API, stack.id
	local db = self:item(item)
	local unknown = not self.complete or not stack.identified or stack.active or (self.provider and (not db or not self.lookup))
	local using, starter, useful, proof = false, stack.starter, stack.class ~= 12
	local ids, relations = {}, {}
	local bags = api.GetQuestBags()
	-- Read typed tooltip links once per fresh slot, including at confirmation.
	-- Reclassifying a cached slot after the lookup finishes needs no bag reads.
	if stack.objectives == nil and bags.objectives and (stack.marked or stack.active or not self.provider) then
		local ok, objectives = pcall(bags.objectives, stack.bag, stack.slot)
		stack.objectives = ok and objectives or false
	end
	if stack.objectives then
		for id in pairs(stack.objectives) do
			if self.active[id] then ids[id] = true end
		end
	end
	if starter then ids[starter] = true end
	if self.lookup and self.lookup[item] then
		for _, id in ipairs(self.lookup[item]) do ids[id] = true end
	end
	if db then
		if ID(db[1]) then starter = db[1]; ids[starter] = true
		elseif db[1] ~= nil and db[1] ~= 0 then unknown = true end
		if ID(db[3]) or db[4] ~= 12 then useful = true end
		for _, id in ipairs(db[2] or {}) do
			if ID(id) then ids[id] = true else unknown = true end
		end
	end
	for id, record in pairs(self.history) do
		if record.items[item] == true then ids[id] = true end
	end
	for id in pairs(self.active) do
		local meta = self:quest(id)
		if meta and meta.starts[item] then starter = id; ids[id] = true end
		if self.native[id] == item or (meta and meta.refs[item]) then ids[id] = true end
	end
	for id in pairs(ids) do
		local active, meta, record = self.active[id], self:quest(id), self.history[id]
		local status = active and "active" or api.GetCharacterQuestHistoryStatus(id)
		local name = Title(active and active.title) or (meta and meta.title) or Title(record and record.title)
			or Title(api.GetQuestChainQuestTitle(id))
		local direct = self.native[id] == item or (meta and meta.refs[item]) or (record and record.items[item] == true)
			or (active and stack.objectives and stack.objectives[id])
		if meta and meta.starts[item] then starter = id end
		if status == "active" then
			using = true
			if observe and direct then self:remember(id, item, name) end
		elseif status == "repeatable" or (meta and meta.repeatable) then
			useful = true
			status = "repeatable"
		elseif status == "completed" or (status == "incomplete" and record and record.state == "removed") then
			if not direct or not name or (self.provider and not meta) then unknown = true end
			if status == "incomplete" then status = "removed" end
			proof = true
		elseif status == "incomplete" then
			useful = true
		else unknown = true end
		relations[#relations + 1] = { id = id, title = name, status = status }
	end
	if #relations > 1 then table.sort(relations, ByRelevance) end
	local status = using and "using" or starter and "starter" or useful and "useful"
		or (proof and not unknown and "cleanup" or "unknown")
	return { stack = stack, status = status, quests = relations }
end
