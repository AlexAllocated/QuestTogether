-- SPDX-License-Identifier: GPL-3.0-only
-- All operations, including cursor reads, are confined to this synthetic bag.
local QT = _G.QuestTogether
local Equal = QT.LibChev.AssertEqual
local function Case(title, fn)
	QT:RegisterTest("quest item cleanup " .. title, fn, { offline = true })
end
local function Fixture()
	local net = QT:CreateTestNetwork({ fps = 20 })
	local a = net:AddPeer("Private-Realm", {})
	local h = { a = a, net = net, notices = {}, deletes = 0, pickups = 0, reads = 0, count = 3,
		guid = "stackA", class = 12, link = "|Hitem:91|h[Hidden Relic]|h", state = "completed",
		related = { 24 }, scans = 0, requests = 0 }
	a.db.questItemsByCharacter, a.activeCharacterKey = {}, "Private-Realm"
	local native = {
		slots = function(b) h.scans = h.scans + 1; return b == 0 and 2 or 0 end,
		id = function(_, i) if i == 1 or h.two then return h.item or 91 end end,
		info = function()
			return { itemID = h.item or 91, iconFileID = 100, hyperlink = h.link, stackCount = h.count, isLocked = h.locked == true }
		end,
		class = function() return h.class end, name = function() if not h.cold then return h.name or "Hidden Relic" end end,
		quest = function()
			if not h.missing then return { questID = h.starter, isActive = h.active == true, isQuestItem = h.marked == true } end
		end,
		guid = function(_, slot) if slot == 2 then return "stackB" end; return h.guid end,
		cursor = function() return h.cursor, h.held, h.heldLink end,
		cursorMatches = function(stack) return not h.foreign and stack.guid == (h.slot == 2 and "stackB" or h.guid) end,
		hasItem = function() return h.cursor ~= nil end,
		pickup = function(_, slot)
			h.pickups = h.pickups + 1
			h.cursor, h.held, h.heldLink, h.slot = "item", h.swap or 91, h.swapLink or h.link, slot
		end,
		request = function() h.requests = h.requests + 1 end,
		delete = function()
			h.deletes = h.deletes + 1
			if h.refuse then return false end
			h.cursor, h.held = nil, nil
		end,
		clear = function() h.cursor, h.held = nil, nil end,
		combat = function() return h.combat == true end,
	}
	local adapter = a:CreateQuestBagAdapter(native)
	adapter.listen = function(fn) h.listener = fn end
	adapter.special = function() return h.special end
	adapter.preview = function() h.preview = true end
	a.API.GetQuestBags = function() return adapter end
	a.API.GetQuestChainClient = function() return h.noDB and "retail" or "forever" end
	a.API.GetCharacterQuestHistoryStatus = function(id) if id == 24 then return h.state end; return h.other or "unknown" end
	a.API.GetQuestChainQuestTitle = function() return "Private Quest" end
	a.API.GetServerTime = function() return 1234 end
	function a:ResolveForeverQuestProvider()
		return { Quest = { GetAllIds = function() return h.ids or {24} end, GetAll = function(id, fields)
			h.reads = h.reads + 1
			if h.noQuest then return end
			local source = { name = h.titles and h.titles[id] or "Private Quest", sourceItemId = h.source, specialFlags = h.flags,
				objectives = { [3] = h.indirect and {} or {{h.item or 91}} } }
			local values = {}
			for i, field in ipairs(fields) do values[i] = source[field] end
			return values
		end }, Item = { GetAll = function()
			if h.noItem then return end
			return { [1] = h.dbStarter, [2] = h.related, [3] = h.teaches, [4] = 12 }
		end } }
	end
	function a:Print(text) h.notices[#h.notices + 1] = text end
	function a:CreateOwnedWindowFrame(kind, _, parent, template)
		return QT:ApplyTestUITemplate(QT:CreateTestUIRegion(self, parent, kind), template)
	end
	local root = QT:CreateTestUIRegion(a)
	root:SetSize(1920,1080)
	function a:GetOwnedUIParent() return root end
	a.LibChev = QT.LibChev
	a.SCROLL_DIALOG_INSET, a.WINDOW_ACTION_BOTTOM = QT.SCROLL_DIALOG_INSET, QT.WINDOW_ACTION_BOTTOM
	function h:Log(isActive)
		net:SetQuestLog(a, isActive and (h.logRows or {{questID = 24, title = "Private Quest"}}) or {})
	end
	function h:Start(active)
		self:Log(active)
		net:StartPeer(a)
		net:Advance(.4)
		self.s = assert(a.questItemState)
		return self.s.rows[1]
	end
	function h:Review()
		self:Start()
		assert(a:HandleSlashCommand("cleanup"))
		local f = a.questItemPages.window
		f.rows[1]:RunScript("OnClick")
		assert(self.s.review and self.s.review.status == "cleanup")
		Equal(f.actions[3]:GetText(), QT.Translate("Delete stack"))
		return f
	end
	return h
end

Case("keeps shared, starter, repeatable and unverified items out of cleanup", function()
	for _, spec in ipairs({
		{ "unknown", active = true }, { "starter", starter = 15 }, { "starter", dbStarter = 15 },
		{ "useful", related = {24, 25}, other = "incomplete" }, { "useful", flags = 1 },
		{ "useful", teaches = 123 }, { "useful", state = "repeatable" }, { "useful", state = "incomplete" },
		{ "unknown", state = "unknown" }, { "unknown", noQuest = true }, { "unknown", indirect = true },
		{ "unknown", noItem = true }, { "unknown", noDB = true }, { "using", log = true },
	}) do
		local h = Fixture()
		for k,v in pairs(spec) do h[k] = v end
		Equal(h:Start(spec.log).status, spec[1])
		Equal(h.a:GetQuestCleanupCount(), 0)
	end
end)
Case("explicit review deletes only the chosen stack once and back cancels", function()
	local h = Fixture()
	h.two = true
	local f = h:Review()
	Equal(h.a:GetQuestCleanupCount(), 2)
	Equal(h.pickups, 0)
	local old = f.actions[3].action
	f.actions[1]:RunScript("OnClick")
	f.rows[2]:RunScript("OnClick")
	old()
	Equal(h.pickups, 0)
	local confirm = f.actions[3].action
	f.actions[3]:RunScript("OnClick")
	confirm()
	Equal(h.deletes, 1)
	Equal(h.slot, 2)
end)
Case("immediate revalidation refuses stale evidence or an occupied cursor", function()
	for _, mutate in ipairs({
		function(h) h.count = 4 end, function(h) h.guid = "stackB" end, function(h) h.guid = nil end,
		function(h) h.locked = true end, function(h) h.starter = 37 end, function(h) h.active = true end,
		function(h) h.marked = true end,
		function(h) h:Log(true) end, function(h) h.a.API.GetQuestLogInfo = function() end; h:Log(true) end,
		function(h) h.noDB = true end, function(h) h.combat = true end,
		function(h) h.cursor = "spell" end, function(h) h.cursor, h.held = "item", 91 end,
		function(h) h.related = {24, 26} end, function(h) h.missing = true end,
		function(h) h.a:QuestItemLifecycle(24, "active") end,
		function(h) h.a.pendingQuestAcceptances = { [24] = true } end,
		function(h) h.a.activeCharacterKey = "Other-Realm" end,
		function(h) h.a:CloseQuestItemCleanup() end, function(h) h.a:QuestItemsWorldChanged(false) end,
	}) do
		local h = Fixture()
		local confirm = h:Review().actions[3].action
		mutate(h)
		confirm()
		Equal(h.pickups, 0)
		Equal(h.deletes, 0)
	end
end)
Case("refuses cursor substitution and does not retry a refused delete", function()
	for _,mode in ipairs({"swap", "swapLink", "foreign", "refuse"}) do
		local h = Fixture()
		h[mode] = 92
		local f = h:Review()
		f.actions[3]:RunScript("OnClick")
		h.net:Advance(1)
		Equal(h.pickups, 1)
		Equal(h.deletes, mode == "refuse" and 1 or 0)
		if mode == "refuse" then Equal(h.cursor, nil) else Equal(h.cursor, "item") end
	end
end)
Case("removal announces retained stacks only and a late turn-in cancels", function()
	for _,mode in ipairs({"removed", "muted", "completed", "active"}) do
		local h = Fixture()
		h.state, h.noDB, h.special = "incomplete", true, 91
		Equal(h:Start(true).status, "using")
		h.notices = {}
		h:Log(false)
		h.a:QuestItemLifecycle(24, "removed")
		if mode == "muted" then h.s.index.saved.quiet = true
		elseif mode ~= "removed" then
			h.a:QuestItemLifecycle(24, mode)
			if mode == "active" then h:Log(true) end
		end
		h.net:Advance(2)
		Equal(#h.notices, mode == "removed" and 1 or 0)
		if mode == "removed" then
			Equal(h.a:GetQuestCleanupCount(), 1)
			h.a.activeCharacterKey = "Other-Realm"
			local other = h.a:NewQuestItemIndex()
			assert(not next(other.history))
		end
	end
end)
Case("bounded missing data retries and dirty bag coalescing", function()
	local h = Fixture()
	h.cold = true
	h:Start()
	h.net:Advance(3)
	Equal(h.requests, 1)
	local scans = h.scans
	h.net:Advance(2)
	Equal(h.scans, scans)
	h.cold = false
	for i = 1, 100 do h.a:BAG_UPDATE("BAG_UPDATE", 0) end
	h.net:Advance(.4)
	Equal(h.scans, scans + 1)
	Equal(h.a:GetQuestCleanupCount(), 1)
	h.a:ResetRuntimeCoordinator()
	Equal(h.listener, nil)
	Equal(h.a:GetQuestCleanupCount(), 0)
end)
Case("unknown and locked stacks have no delete action and profile changes revoke review", function()
	local h = Fixture()
	local f = h:Review()
	h.a:FeatureChanged("Settings", "profile")
	local stale = f.actions[3].action
	h.net:Advance(.5)
	stale()
	Equal(h.pickups, 0)
	h.locked = true
	h.a:BAG_UPDATE("BAG_UPDATE", 0)
	h.net:Advance(.2)
	f.rows[1]:RunScript("OnClick")
	assert(not f.actions[3]:IsShown())
	f.actions[1]:RunScript("OnClick")
	h.state = "unknown"
	h.a:BAG_UPDATE("BAG_UPDATE", 0)
	h.net:Advance(.2)
	Equal(h.a:GetQuestCleanupCount(), 0)
	f.actions[1]:RunScript("OnClick")
	f.rows[1]:RunScript("OnClick")
	assert(not f.actions[3]:IsShown())
	Equal(h.pickups, 0)
end)
Case("settled quest removal learns an item before its bag data arrives", function()
	local h = Fixture()
	h.cold, h.state = true, "incomplete"
	h:Start(true)
	h:Log(false)
	h.notices = {}
	h.a:QuestItemLifecycle(24, "removed", "Private Quest")
	h.cold = false
	h.net:Advance(1.5)
	Equal(h.a:GetQuestCleanupCount(), 1)
	Equal(#h.notices, 1)
	local saved = h.a.db.questItemsByCharacter["Private-Realm"]
	assert(saved.quests[24].items[91])
	h.a:ResetRuntimeCoordinator()
	h.a:InitializeRuntimeCoordinator()
	h.net:Advance(.3)
	Equal(h.a:GetQuestCleanupCount(), 1)
	Equal(#h.notices, 1)
end)
Case("native quest links stay local and tooltip ignores a stale slot", function()
	local h = Fixture()
	h.noDB, h.active = true, true
	h.a.API.GetQuestBags().objectives = function() return { [24]=true, [111]=true } end
	local row = h:Start(true)
	Equal(#row.quests, 1)
	Equal(row.quests[1].id, 24)
	local lines = 0
	local tip = QT:CreateTestUIRegion(h.a)
	function tip:GetItem() return "", h.link end
	function tip:AddLine(text) assert(text:find("Private Quest",1,true)); lines = lines + 1 end
	h.listener("tooltip", 0, 1, tip)
	Equal(lines, 1)
	h.link = "|Hitem:78|h[Moved]|h"
	h.listener("tooltip", 0, 1, tip)
	Equal(lines, 1)
	for _,v in pairs(h.a:GetQuestItemMetrics()) do Equal(type(v), "number") end
end)
Case("indexes missing reverse links once in slices and checks every related quest", function()
	local h = Fixture()
	h.ids, h.related, h.indirect, h.source = {}, {}, true, 91
	for id = 24, 500 do h.ids[#h.ids+1] = id end
	h.other = "incomplete"
	h:Start()
	assert(h.s.index.building and not h.s.index.lookup)
	Equal(h.a:GetQuestCleanupCount(), 0)
	h.net:Advance(2)
	assert(h.s.index.lookup and not h.s.index.building)
	Equal(h.s.rows[1].status, "useful")
	local lookup = h.s.index.lookup
	h.a:BAG_UPDATE("BAG_UPDATE", 0)
	h.net:Advance(.4)
	assert(h.s.index.lookup == lookup)
	local old = Fixture()
	old.related, old.indirect, old.source = {}, true, 91
	local f = old:Review()
	f.actions[3]:RunScript("OnClick")
	Equal(old.deletes, 1)
end)
Case("resolves the tusk via the quest objective despite a generic bag flag and no reverse link", function()
	for _, state in ipairs({"active", "incomplete", "completed"}) do
		local h = Fixture()
		local name = "Consumed by Hatred"
		h.ids, h.related, h.titles, h.other = {899}, {}, {[899] = name}, state
		h.item, h.name, h.marked = 5085, "Bristleback Quilboar Tusk", true
		h.link, h.count = "|Hitem:5085|h[Bristleback Quilboar Tusk]|h", 1
		h.logRows = {{questID = 899, title = name}}
		local row = h:Start(state == "active")
		assert(h.s.index.lookup)
		Equal(row.quests[1].id, 899)
		Equal(row.quests[1].title, name)
		Equal(row.status, state == "active" and "using" or state == "completed" and "cleanup" or "useful")
		assert(h.a:HandleSlashCommand("cleanup"))
		local f = h.a.questItemPages.window
		f.actions[1]:RunScript("OnClick")
		assert(f.rows[1].info:GetText():find(name, 1, true))
		f.rows[1]:RunScript("OnClick")
		Equal(f.rows[1].title:GetText(), name)
		assert(f.rows[1].info:GetText():find("899", 1, true))
		assert(not f.rows[2] or not f.rows[2]:IsShown())
		assert(f.actions[3]:IsShown() == (state == "completed"))
		local opened
		function h.a:OpenQuestDetailsFromChatLog(id) opened = id end
		f.rows[1]:RunScript("OnClick")
		Equal(opened, 899)
		f.actions[2]:RunScript("OnClick")
		assert(h.preview)
		Equal(h.pickups, 0)
	end
end)

Case("unmatched quest markers explain why a stack stays out of cleanup", function()
	for _, mode in ipairs({"unmapped", "noDB", "active"}) do
		local h = Fixture()
		h.marked, h.indirect, h.related, h[mode] = true, true, {}, true
		local row = h:Start()
		Equal(row.status, "unknown")
		Equal(#row.quests, 0)
		Equal(h.a:GetQuestCleanupCount(), 0)
		assert(h.a:OpenQuestItemCleanup())
		local f = h.a.questItemPages.window
		f.actions[1]:RunScript("OnClick")
		Equal(f.head:GetText(), string.format(QT.Translate("Quest item stacks: %d  ·  Leftovers: %d"), 1, 0))
		Equal(f.rows[1].info:GetText(), QT.Translate("No matching quest found"))
		f.rows[1]:RunScript("OnClick")
		assert(not f.rows[1]:IsShown() and not f.actions[3]:IsShown())
		Equal(f.body:GetText(), QT.Translate(mode == "active"
			and "WoW marks this item as active, but QT could not match it to a quest in your log."
			or "QT could not identify the quest. This item stays out of cleanup because you may still need it."))
		Equal(h.pickups, 0)
	end
end)

Case("shows the active quest first even when a lower ID is already complete", function()
	local h = Fixture()
	h.ids, h.related, h.other = {24, 25}, {24}, "active"
	h.titles = { [24] = "Old Quest", [25] = "Current Quest" }
	local row = h:Start()
	Equal(#row.quests, 2)
	Equal(row.quests[1].id, 25)
	Equal(row.quests[2].id, 24)
	Equal(row.status, "using")
	Equal(h.a:GetQuestCleanupCount(), 0)
end)

Case("partial data and active native links prevent removal even with a completed quest", function()
	local h = Fixture()
	h.ids = {24, 25}
	local db = h.a:ResolveForeverQuestProvider()
	local get = db.Quest.GetAll
	db.Quest.GetAll = function(id, ...) if id == 24 then return get(id, ...) end end
	function h.a:ResolveForeverQuestProvider() return db end
	Equal(h:Start().status, "unknown")
	assert(h.s.index.failed)
	Equal(h.a:GetQuestCleanupCount(), 0)
	local other = Fixture()
	other.marked, other.source, other.indirect = true, 91, true
	local db2 = other.a:ResolveForeverQuestProvider()
	local get2 = db2.Quest.GetAll
	db2.Quest.GetAll = function(id, fields)
		if id == 25 then return {} end
		return get2(id, fields)
	end
	function other.a:ResolveForeverQuestProvider() return db2 end
	local f = other:Review()
	other.logRows = {{questID = 25, title = "Other Quest"}}
	other:Log(true)
	other.a.API.GetQuestBags().objectives = function() return {[25] = true} end
	f.actions[3]:RunScript("OnClick")
	Equal(other.pickups, 0)
end)
_G.QuestTogether:RecordTestModule("scripts/regression_quest_items.lua")
