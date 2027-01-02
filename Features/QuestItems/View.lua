-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
local L = QT.Translate
local function Label(key)
	if key == "cleanup" then return L("No longer needed") end
	if key == "using" or key == "active" then return L("In use") end
	if key == "starter" then return L("Starts a quest") end
	if key == "useful" then return L("Potentially useful") end
	if key == "removed" then return L("Removed from your quest log") end
	if key == "completed" then return L("Completed") end
	if key == "repeatable" then return L("Repeatable quest") end
	if key == "incomplete" then return L("Not completed") end
	return L("Unknown")
end
local function QuestName(q) return q.title or (L("Quest ") .. q.id) end
local function Describe(row)
	local first = row.quests[1]
	if not first then return row.status == "unknown" and L("No matching quest found") or Label(row.status) end
	local more = #row.quests > 1 and ("  +" .. (#row.quests - 1)) or ""
	return Label(row.status) .. "  ·  " .. QuestName(first) .. more
end
local function Name(stack) return stack.name .. " × " .. stack.count end
local tones = { cleanup = "success", using = "heading", starter = "warning", unknown = "muted" }
function QT:AnnotateQuestItem(tip, row)
	if not self:CanAccessForeignFrame(tip) then return end
	local _, link = tip:GetItem()
	if not self:CanAccessValue(link) or not link or link ~= row.stack.link then return end
	tip:AddLine("QT  ·  " .. Describe(row), .55, .86, 1, true)
	tip:Show()
end

function QT:CloseQuestItemCleanup()
	local s = rawget(self, "questItemState")
	if s then s.open, s.review = nil, nil end
	local pages = rawget(self, "questItemPages")
	local f = pages and pages.window
	if f and f:IsShown() then self:DismissManagedWindow(f, "close") end
end

local function Pages(a)
	local function Close() a:CloseQuestItemCleanup() end
	return a:CreateReviewPages(function()
		local f = a:CreateScrollDialog(804, 598, L("Quest Item Cleanup"))
		if not f then return end
		a:ConfigureWindowController(f, {
			dismiss = function()
				local s = rawget(a, "questItemState")
				if s then s.open, s.review = nil, nil end
			end,
			theme = function() a:ApplyScrollDialogTheme(f); if f:IsShown() then a:DrawQuestItemCleanup() end end,
		})
		return f
	end, Close, function(f, page, reset)
		if not reset then return end
		-- Focus Back on every review, never the destructive action.
		local first = page.id == "list" and page.rows[1] and f.rows[1] or f.actions[1]
		a:PresentStandardGamepadWindow(f, "cleanup", Close, first, f.scroll, "user")
		a:RefreshGamepadNavigation(f, first)
	end)
end
local function List(a, s)
	local body = L("Select an item to review its quests. Only confirmed stacks are deleted.")
	if s.changed then body = L("Could not verify this stack. Check your bags and try again.")
	elseif s.index.building then body = L("Loading quest details...")
	elseif s.metrics.pending > 0 or not s.index.complete then
		body = L("Some bag or quest data is unavailable. Unverified items cannot be deleted.")
	elseif not s.all and s.metrics.candidates == 0 then body = L("No leftover stacks found. Show all to review other quest items.") end
	local title = s.all and string.format(L("Quest item stacks: %d  ·  Leftovers: %d"), s.metrics.stacks, s.metrics.candidates)
		or string.format(L("Stacks to review: %d"), s.metrics.candidates)
	local page = { id = "list", title = title, body = body, rows = {}, actions = {} }
	for _, row in ipairs(s.rows) do
		if s.all or row.status == "cleanup" then
			local loading = s.index.building and #row.quests == 0
			page.rows[#page.rows + 1] = { title = Name(row.stack), icon = row.stack.icon,
				info = loading and L("Loading quest details...") or Describe(row),
				tone = tones[row.status], action = function()
					if s.open and not s.review then
						s.review = { stack = row.stack, status = row.status, quests = row.quests }
						s.changed = nil
						a:DrawQuestItemCleanup()
					end
				end }
		end
	end
	page.actions = {
		{ title = s.all and L("Leftovers only") or L("Show all"), action = function()
			s.all, s.changed = not s.all, nil
			a:DrawQuestItemCleanup()
		end },
		{ title = s.index.saved.quiet and L("Enable notices") or L("Mute notices"), action = function()
			s.index.saved.quiet = not s.index.saved.quiet
			a:DrawQuestItemCleanup()
		end },
		{ title = L("Done"), action = function() a:CloseQuestItemCleanup() end },
	}
	return page
end

local function Explanation(s, row)
	if row.status == "using" then
		return L("An active quest needs this item. Select a quest below to see its details.")
	end
	if row.status == "starter" then return L("This item starts a quest. QT keeps quest starters.") end
	if s.index.building then return L("Loading quest details...") end
	if row.stack.active then
		return L("WoW marks this item as active, but QT could not match it to a quest in your log.")
	end
	if s.index.failed or not s.index.complete or not row.stack.identified then
		return L("Some bag or quest data is unavailable. Unverified items cannot be deleted.")
	end
	if #row.quests == 0 then
		local reason = L("QT could not identify the quest. This item stays out of cleanup because you may still need it.")
		if s.index.providerReason == "provider_missing" then
			return reason .. " " .. L("Install QuestieDB to view related quests on this client.")
		elseif s.index.providerReason == "provider_contract" then
			return reason .. " " .. L("QuestieDB needs a compatible public API contract.")
		elseif s.index.providerReason == "provider_flavor" then
			return reason .. " " .. L("QuestieDB is not configured for this client.")
		end
		return reason
	end
	if row.quests[1].status == "incomplete" then
		return L("You have not completed this quest, and QT has no record of you abandoning it.")
	end
	if row.quests[1].status == "repeatable" then return L("Keep this item if you plan to repeat the quest.") end
	return L("QT cannot verify that this item is safe to delete.")
end

local function Details(a, s, row)
	local stack = row.stack
	local canDelete = row.status == "cleanup" and s.adapter.available and s.adapter.same(stack, stack)
	local icon = stack.icon and ("|T" .. stack.icon .. ":24|t  ") or ""
	local page = { id = "review", title = icon .. Name(stack), rows = {}, actions = {} }
	if canDelete then
		page.body = string.format(L("Permanently delete %s? This removes the entire stack. QT cannot undo it."), Name(stack))
	elseif row.status == "cleanup" then
		page.body = L("QT cannot safely delete this stack right now.")
	else
		page.body = Explanation(s, row)
	end
	for _, q in ipairs(row.quests) do
		-- Distinguish same-title variants and items named after their quest.
		local info = Label(q.status)
		if q.title then info = info .. "  ·  " .. L("Quest ID") .. " " .. q.id end
		page.rows[#page.rows + 1] = { title = QuestName(q), info = info,
			tone = q.status == "active" and "heading" or nil,
			action = function() a:OpenQuestDetailsFromChatLog(q.id, q.title) end }
	end
	page.actions[1] = { title = L("Back"), action = function()
		s.review = nil
		a:DrawQuestItemCleanup()
	end }
	if stack.link then
		page.actions[#page.actions + 1] = { title = L("View item"), action = function() s.adapter.preview(stack.link) end }
	end
	if canDelete then
		page.actions[#page.actions + 1] = { title = L("Delete stack"), action = function()
			if s.review == row then
				a:ConfirmQuestItemCleanup(row)
				a:DrawQuestItemCleanup()
			end
		end }
	end
	return page
end
function QT:DrawQuestItemCleanup()
	local s = rawget(self, "questItemState")
	if not s or not s.open or self:IsRuntimeRestricted() then return false end
	if not rawget(self, "questItemPages") then self.questItemPages = Pages(self) end
	return self.questItemPages:Show(s.review and Details(self, s, s.review) or List(self, s))
end
function QT:OpenQuestItemCleanup()
	local s = rawget(self, "questItemState")
	if not s or not self.isEnabled or self:IsRuntimeRestricted() or s.away then return false end
	s.open, s.review, s.changed, s.all = true, nil, nil, false
	s.queue()
	if s.metrics.stacks then return self:DrawQuestItemCleanup() end
	return true
end
