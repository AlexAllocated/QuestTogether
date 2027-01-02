-- SPDX-License-Identifier: GPL-3.0-only
-- Only carried bags. Scan, hover and confirmation all use the same slot identity.
local QT = _G.QuestTogether
local function ID(n)
	return QT:CanAccessValue(n) and type(n) == "number" and n > 0 and n <= 1e9 and n % 1 == 0 and n or nil
end
local function Read(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, value = pcall(fn, ...)
	if ok and QT:CanAccessValue(value) then return value end
	return nil
end

function QT:CreateQuestBagAdapter(n)
	local last = math.min(ID(n.lastBag) or 4, 5)
	local function Slot(bag, slot, wantID)
		if type(bag) ~= "number" or bag < 0 or bag > last or bag % 1 ~= 0 or not ID(slot) then return end
		local id = ID(Read(n.id, bag, slot))
		if not id or (wantID and id ~= wantID) then return end
		local info = Read(n.info, bag, slot)
		local quest = Read(n.quest, bag, slot)
		if type(info) ~= "table" or not QT:CanAccessTable(info) or ID(info.itemID) ~= id
			or type(quest) ~= "table" or not QT:CanAccessTable(quest) then return nil, id end
		local class = Read(n.class, id)
		local starter = ID(quest.questID)
		-- WoW can mark a bag item without naming a quest or reporting it active.
		local active, marked
		if QT:CanAccessValue(quest.isActive) and type(quest.isActive) == "boolean" then active = quest.isActive end
		if QT:CanAccessValue(quest.isQuestItem) and type(quest.isQuestItem) == "boolean" then marked = quest.isQuestItem end
		if class ~= 12 and not starter and not active and not marked then
			if not class then return nil, id end
			return
		end
		local count = ID(info.stackCount)
		local name = Read(n.name, id)
		if not count or type(name) ~= "string" or name == "" or #name > 512 or name:find("[|%c]") then return nil, id end
		local link = QT:CanAccessValue(info.hyperlink) and info.hyperlink
		local guid = Read(n.guid, bag, slot)
		local known = QT:CanAccessValue(quest.questID) and (quest.questID == nil or starter ~= nil)
		return { bag = bag, slot = slot, id = id, count = count, name = name, icon = ID(info.iconFileID),
			link = type(link) == "string" and link or nil, class = class, starter = starter,
			guid = type(guid) == "string" and guid ~= "" and guid or nil,
			active = active, marked = marked, identified = known and active ~= nil and marked ~= nil,
			locked = not QT:CanAccessValue(info.isLocked) or info.isLocked ~= false }
	end
	local function Bag(bag)
		local slots = Read(n.slots, bag)
		if type(slots) ~= "number" or slots % 1 ~= 0 or slots < 0 or slots > 160 then return end
		local rows, missing = {}, {}
		for i = 1, slots do
			local row, id = Slot(bag, i)
			if row then rows[i] = row elseif id then missing[id] = true end
		end
		return rows, missing
	end
	local function Same(a, b)
		return a and b and a.guid and a.guid == b.guid and a.bag == b.bag and a.slot == b.slot
			and a.id == b.id and a.count == b.count and a.link and a.link == b.link
			and tonumber((a.link:match("|Hitem:(%d+)"))) == a.id
			and a.name == b.name and a.class == 12 and b.class == 12 and a.marked == b.marked
			and not a.locked and not a.starter and not a.active and a.identified and b.identified and not b.starter and not b.active and not b.locked
	end
	local available = type(n.pickup) == "function" and type(n.delete) == "function"
		and type(n.cursor) == "function" and type(n.clear) == "function" and type(n.combat) == "function"
	local function CursorEmpty()
		local ok, kind = pcall(n.cursor)
		if not ok or not QT:CanAccessValue(kind) or kind ~= nil then return false end
		if type(n.hasItem) ~= "function" then return true end
		local read, held = pcall(n.hasItem)
		return read and QT:CanAccessValue(held) and (held == nil or held == false)
	end
	local function Holding(stack)
		local read, kind, id, link = pcall(n.cursor)
		if not read or not QT:CanAccessValue(kind) or kind ~= "item" or ID(id) ~= stack.id
			or not QT:CanAccessValue(link) or (link ~= nil and link ~= stack.link) then return false end
		-- Where available, confirm the cursor's actual ItemLocation too.
		return not n.cursorMatches or Read(n.cursorMatches, stack) == true
	end
	-- Called synchronously from one explicit confirmation. Never dispatch a
	-- second delete, auto-accept a Blizzard popup or retry on a later frame.
	local function Delete(stack)
		if not available or Read(n.combat) ~= false or not Same(stack, Slot(stack.bag, stack.slot, stack.id)) then
			return false
		end
		if not CursorEmpty() or not pcall(n.pickup, stack.bag, stack.slot) or not Holding(stack) then return false end
		local sent, result = pcall(n.delete)
		if sent and QT:CanAccessValue(result) and result ~= false then return true end
		if Holding(stack) then pcall(n.clear) end
		return false
	end
	return { last = last, bag = Bag, slot = Slot, same = Same, delete = Delete, available = available,
		request = function(id) Read(n.request, id) end }
end

local bags, items = C_Container or {}, C_Item or {}
local adapter = QT:CreateQuestBagAdapter({
	lastBag = NUM_TOTAL_EQUIPPED_BAG_SLOTS, slots = bags.GetContainerNumSlots, id = bags.GetContainerItemID,
	info = bags.GetContainerItemInfo, quest = bags.GetContainerItemQuestInfo, name = items.GetItemNameByID,
	request = items.RequestLoadItemDataByID, pickup = bags.PickupContainerItem, cursor = GetCursorInfo,
	delete = DeleteCursorItem, hasItem = CursorHasItem, clear = ClearCursor,
	combat = function()
		local locked = InCombatLockdown()
		return not QT:CanAccessValue(locked) or not not locked
	end,
	cursorMatches = C_Cursor and C_Cursor.GetCursorItem and function(stack)
		local location = C_Cursor.GetCursorItem()
		if not QT:CanAccessTable(location) or Read(items.GetItemGUID, location) ~= stack.guid then return false end
		return not items.GetStackCount or Read(items.GetStackCount, location) == stack.count
	end,
	class = function(id)
		local ok, _, _, _, _, _, class = pcall(items.GetItemInfoInstant or GetItemInfoInstant, id)
		if ok and QT:CanAccessValue(class) and type(class) == "number" then return class end
	end,
	guid = function(bag, slot)
		return items.GetItemGUID(ItemLocation:CreateFromBagAndSlot(bag, slot))
	end,
})
adapter.live = true
QT:RegisterNativeAPI("questItems", { GetQuestBags = function() return adapter end })

function adapter.special(index)
	local link = Read(GetQuestLogSpecialItemInfo, index)
	if type(link) == "string" then return ID(tonumber((link:match("|Hitem:(%d+)")))) end
end

-- Only use typed quest lines, never localized descriptions or name matches.
function adapter.objectives(bag, slot)
	local kinds = Enum and Enum.TooltipDataLineType
	if not kinds or not C_TooltipInfo then return end
	local data = Read(C_TooltipInfo.GetBagItem, bag, slot)
	if not QT:CanAccessTable(data) or not QT:CanAccessTable(data.lines) then return end
	local ids
	for _, line in ipairs(data.lines) do
		if QT:CanAccessTable(line) and QT:CanAccessValue(line.type) and line.type
			and (line.type == kinds.QuestTitle or line.type == kinds.QuestObjective) and ID(line.questID) then
			ids = ids or {}
			ids[line.questID] = true
		end
	end
	return ids
end

-- Secure post-hooks are permanent, so retain only the current session's
-- listener. Never select a quest or touch Blizzard's abandonment state.
local listener, hooked
function adapter.listen(callback)
	listener = callback
	if hooked or not callback or not hooksecurefunc then return end
	hooked = true
	if GameTooltip and GameTooltip.SetBagItem then
		pcall(hooksecurefunc, GameTooltip, "SetBagItem", function(tip, bag, slot)
			if listener and QT:CanAccessValue(bag) and QT:CanAccessValue(slot) and tip == GameTooltip then
				pcall(listener, "tooltip", bag, slot, tip)
			end
		end)
	end
	if C_QuestLog and C_QuestLog.SetAbandonQuest then
		pcall(hooksecurefunc, C_QuestLog, "SetAbandonQuest", function()
			if not listener then return end
			local quest = ID(Read(C_QuestLog.GetAbandonQuest))
			local ids = Read(C_QuestLog.GetAbandonQuestItems)
			if quest and type(ids) == "table" and QT:CanAccessTable(ids) then
				for _, id in ipairs(ids) do
					if ID(id) then pcall(listener, "associated", quest, id) end
				end
			end
		end)
	end
end
function adapter.preview(link)
	if type(link) == "string" and type(SetItemRef) == "function" then
		local target = link:match("|H(item:[^|]+)|h")
		if target then pcall(SetItemRef, target, link, "LeftButton") end
	end
end
