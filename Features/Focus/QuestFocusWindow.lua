-- Compact, QT-owned HUD. The shared objective store owns remote detail; this
-- view owns only interests, local presentation and saved geometry.
local QT = _G.QuestTogether
local L = QT.Translate
local Style = QT.QuestProgressStyle
local STATUS_ICON_SIZE, STATUS_ICON_GAP = 28, 6

function QT:QueueQuestFocusRefresh(localChanged)
	local state = rawget(self, "questFocusState")
	if not state then
		return
	end
	state.dirty = true
	if localChanged then
		state.localDirty = true
	end
	-- Native construction and layout can invoke size callbacks synchronously.
	-- Zero-delay deferred work runs inline; render only after that stack unwinds.
	self:ScheduleRuntimeWork("quest_focus_presentation", "quest_focus_render", function()
		if self.isEnabled and rawget(self, "questFocusState") == state then
			self:UpdateQuestFocusWindow()
		end
	end, { mode = "nextFrame", coalesce = true, reason = "quest focus progress" })
end

function QT:ObserveLocalQuestFocusProgress(event)
	local state = rawget(self, "questFocusState")
	if not self.isEnabled or not state or state.id ~= self:NormalizeQuestID(event.questId) then
		return
	end
	local member = state.members[1]
	if
		event.senderName
		and event.senderName ~= ""
		and self:NormalizeMemberName(event.senderName) ~= (member and member.name)
	then
		return
	end
	local detail = member and member.isLocal and member.objectiveDetails[state.id]
	if detail and self:ApplyPartyQuestProgressEvent(detail, event) then
		member.state = detail.state
		member.entries[state.id] = detail.entry
		self:QueueQuestFocusRefresh()
	end
end

function QT:ResetQuestFocusWindow(keepEditSelection, keepPresentation)
	self:ReleaseExternalQuestFocusTooltip()
	if not keepEditSelection then self:DeselectQuestFocusWindow() end
	local state = rawget(self, "questFocusState")
	self.questFocusState = nil
	for _, member in ipairs(state and state.members or {}) do
		self:ReleasePartyQuestProgress(member)
	end
	local frame = rawget(self, "questFocusWindow")
	if frame then
		frame.offset = 0
		if not keepPresentation then
			self:StopQuestFocusPresentation(frame)
			self:HideOwnedUI(frame)
		end
	end
end

function QT:GetQuestFocusMembers()
	local own = self:NormalizeMemberName(self:GetPlayerFullName())
	local names = own and { own } or {}
	for _, name in ipairs(self.partyMemberOrder or {}) do
		if name ~= own and self:IsGroupedSender(name) and not self:IsIgnoredPlayerName(name) then
			names[#names + 1] = name
		end
	end
	return names, own
end

-- Read-only observation of Blizzard's tracker. Never replace its scripts or
-- change supertracking just to preview another quest in our own HUD.
function QT:GetQuestFocusHoverSources()
	local foci = type(GetMouseFoci) == "function" and GetMouseFoci() or {}
	return foci,
		{
			quest = QuestObjectiveTracker,
			campaign = CampaignQuestObjectiveTracker,
			world = WorldQuestObjectiveTracker,
			bonus = BonusObjectiveTracker,
		}, WorldFrame
end

local function Parent(addon, frame)
	if not addon:CanAccessForeignFrame(frame) then return end
	local getter = addon:GetAccessibleFrameMember(frame, "GetParent")
	if type(getter) ~= "function" then return end
	local ok, parent = pcall(getter, frame)
	if ok and addon:CanAccessValue(parent) and parent ~= frame then return parent end
end

local function ContainsFrame(addon, ancestor, frame)
	if not ancestor then return false end
	for _ = 1, 16 do
		if not frame then return false end
		if frame == ancestor then return true end
		frame = Parent(addon, frame)
	end
	return false
end

local function ExcludedControl(addon, block, frame)
	return ContainsFrame(addon, addon:GetAccessibleFrameMember(block, "poiButton"), frame)
		or ContainsFrame(addon, addon:GetAccessibleFrameMember(block, "ItemButton"), frame)
end

function QT:ResolveQuestTrackerHoverFrame(frame, modules)
	local id, block, native, excluded, external = self:ResolveExternalQuestTrackerHover(frame)
	if id or excluded then return id, block, native, excluded, external end
	local source = frame
	for _ = 1, 12 do
		if not self:CanAccessForeignFrame(frame, true) then return end
		local module = self:GetAccessibleFrameMember(frame, "parentModule")
		if module then
			for _, allowed in pairs(modules) do
				if module == allowed and self:CanAccessForeignFrame(module, true) then
					if ExcludedControl(self, frame, source) then return nil, nil, nil, true end
					return self:NormalizeQuestID(self:GetAccessibleFrameMember(frame, "id")), frame,
						module == modules.quest or module == modules.campaign
				end
			end
		end
		frame = Parent(self, frame)
	end
end

-- Objective text need not receive mouse input. Inspect visible native blocks
-- beneath background mouse foci instead of installing an overlay or hooks.
function QT:FindQuestTrackerBlockAtCursor(foci, modules, worldFrame)
	local x, y = self:GetWindowDragCursor()
	if not x or not y or x ~= x or y ~= y or math.abs(x) == math.huge or math.abs(y) == math.huge then return end
	local root = self:GetOwnedUIParent()
	local function UnderPointer(frame)
		local rect = self:GetQuestFocusRect(frame)
		return rect and x >= rect.left and x <= rect.right and y <= rect.top and y >= rect.bottom
	end
	for _, key in ipairs({ "quest", "campaign", "world", "bonus" }) do
		local module = modules[key]
		local exposed = self:CanAccessForeignFrame(module, true)
		for i = 1, math.min(#foci, 8) do
			local focus = foci[i]
			if not self:CanAccessValue(focus) or (focus ~= root and focus ~= worldFrame
				and not ContainsFrame(self, focus, module)) then exposed = false; break end
		end
		local enumerate = exposed and self:GetAccessibleFrameMember(module, "EnumerateActiveBlocks")
		if type(enumerate) == "function" then
			local found
			local ok = pcall(enumerate, module, function(block)
				if found or not self:CanAccessForeignFrame(block, true)
					or self:GetAccessibleFrameMember(block, "parentModule") ~= module
					or self:GetAccessibleFrameMember(block, "used") ~= true or not UnderPointer(block) then return end
				if UnderPointer(self:GetAccessibleFrameMember(block, "poiButton"))
					or UnderPointer(self:GetAccessibleFrameMember(block, "ItemButton")) then return end
				local id = self:NormalizeQuestID(self:GetAccessibleFrameMember(block, "id"))
				if id then found = { id, block, key == "quest" or key == "campaign" } end
			end)
			if ok and found then return unpack(found) end
		end
	end
end

function QT:GetHoveredTrackerQuestID()
	self:EnsureTrackerLayout()
	if self:IsWorkBlocked("foreign_frame_mutation") then
		return nil
	end
	local ok, foci, modules, worldFrame = pcall(self.GetQuestFocusHoverSources, self)
	if not ok or not self:CanAccessTable(foci) or not self:CanAccessTable(modules) then
		return nil
	end
	for _,frame in ipairs(foci) do self:RefreshRecycledTrackerRow(frame) end
	if self.GetGamepadTrackerQuestHover then
		local id, block, native, ownsHover, external = self:GetGamepadTrackerQuestHover(modules)
		if ownsHover then return id, block, native, external end
	end
	local hovered
	for i = 1, math.min(#foci, 8) do
		local id, block, native, excluded, external = self:ResolveQuestTrackerHoverFrame(foci[i], modules)
		if excluded then return end
		if id and not hovered then hovered = { id, block, native, external } end
	end
	if hovered then return unpack(hovered) end
	local id, block, native, external = self:FindExternalQuestTrackerAtCursor(foci, worldFrame)
	if id then return id, block, native, external end
	return self:FindQuestTrackerBlockAtCursor(foci, modules, worldFrame)
end

function QT:IsQuestTrackerHiddenWhileSolo()
	if self:GetOption("questTrackerHideSolo") ~= true then return false end
	local getter = self.API and self.API.IsInGroup
	local ok, grouped = false, nil
	if type(getter) == "function" then ok, grouped = pcall(getter) end
	return not (ok and self:CanAccessValue(grouped) and grouped == true)
end

function QT:UpdateQuestFocusWindow()
	self:RestoreQuestFocusTooltip()
	if not self.isEnabled or self.isLoggingOut then
		self:ResetQuestFocusWindow()
		return
	end
	if self:IsWorkBlocked("foreign_frame_mutation") or self:IsWorkBlocked("quest_snapshot_refresh") then
		local state = rawget(self, "questFocusState")
		if self:GetQuestTrackerMode() == "hidden" or self:IsQuestTrackerHiddenWhileSolo()
			or (state and (state.profile ~= self.db.profile or state.mode ~= self:GetQuestTrackerMode())) then
			self:ResetQuestFocusWindow()
			return
		end
		-- Departures/ignores retire immediately, even while native focus reads
		-- are blocked. A later safe update rebuilds any new roster membership.
		for i = #(state and state.members or {}), 1, -1 do
			local member = state.members[i]
			if
				not member.isLocal and (not self:IsGroupedSender(member.name) or self:IsIgnoredPlayerName(member.name))
			then
				self:ReleasePartyQuestProgress(member)
				table.remove(state.members, i)
				state.roster, state.dirty = nil, true
			end
		end
		if state and state.dirty then
			self:PresentQuestFocusWindow(state, true)
		end
		return
	end
	self:UpdateQuestFocusEditMode()
	self:InstallQuestFocusHoverEvents()
	local editing = self.questFocusEditing == true
	local mode = self:GetQuestTrackerMode()
	if (mode == "hidden" or self:IsQuestTrackerHiddenWhileSolo()) and not editing then
		self:ResetQuestFocusWindow()
		return
	end
	local names, own = self:GetQuestFocusMembers()
	local id, hoverBlock, hoverNative, hoverExternal
	if not editing and (mode == "hover" or mode == "both") then id, hoverBlock, hoverNative, hoverExternal = self:GetHoveredTrackerQuestID() end
	local hoverID = id
	if not id and (mode == "focus" or mode == "both") then
		id = own and self:NormalizeQuestID(self:GetPartyQuestFocusID(own))
	end
	if not id and not editing then
		self:ResetQuestFocusWindow(false, true)
		self:FadeQuestFocusWindow()
		return
	end
	local roster = table.concat(names, "\n")
	local state = rawget(self, "questFocusState")
	if not state or state.id ~= id or state.roster ~= roster or state.own ~= own or state.profile ~= self.db.profile or state.mode ~= mode then
		self:ResetQuestFocusWindow(editing and state and state.profile == self.db.profile,
			state and state.profile == self.db.profile and state.mode == mode or not state)
		state = { id = id, mode = mode, roster = roster, own = own, profile = self.db.profile, members = {}, localDirty = true, dirty = true }
		self.questFocusState = state
		for _, name in ipairs(names) do
			local member = {
				name = name,
				isLocal = name == own,
				entries = {},
				objectiveDetails = {},
				state = "loading",
				supportsObjectives = true,
			}
			member.classFile = member.isLocal and self:GetPlayerClassFile() or self:GetGroupedSenderClassFile(name)
			state.members[#state.members + 1] = member
			if id and not member.isLocal then
				local function Updated(detail)
					if rawget(self, "questFocusState") ~= state then
						return
					end
					member.objectiveDetails[id], member.state = detail, detail.state
					member.entries[id] = detail.entry
					self:QueueQuestFocusRefresh()
				end
				local detail = self:AcquirePartyQuestProgress(name, id, member, Updated, true, function()
					return rawget(self, "questFocusState") == state
						and self:GetQuestTrackerMode() == state.mode and state.mode ~= "hidden"
						and not self:IsQuestTrackerHiddenWhileSolo()
				end)
				if detail then
					Updated(detail)
				end
			end
		end
	end
	local now = self:GetPartyQuestCompareTime()
	if state.localDirty and id and own and now >= (state.retryAt or 0) then
		local member = state.members[1]
		if member and member.isLocal then
			local entries = self:BuildQuestCompareResponseEntries(id)
			if entries then
				local entry = entries[1]
				member.entries[id], member.state = entry, "ready"
				member.objectiveDetails[id] = {
					questId = id, state = "ready", entry = entry, hasEntry = true,
					objectives = entry and entry.objectives,
				}
				state.localDirty, state.retryAt, state.retryDelay = false, nil, nil
			else
				if not member.objectiveDetails[id] then member.state = "unknown" end
				state.retryDelay = math.min(5, (state.retryDelay or 0.25) * 2)
				state.retryAt = now + state.retryDelay
			end
			state.dirty = true
		end
	end
	-- Poll on the existing presentation tick: native party updates need no QT
	-- message and no visible GameTooltip. Never put these partial facts in sync.
	local native = id and self.API.GetNativePartyQuestProgress and self.API.GetNativePartyQuestProgress(id)
	local signature = {}
	for _, block in ipairs(native or {}) do
		signature[#signature + 1] = block.name .. "\n" .. table.concat(block.lines, "\n")
	end
	signature = table.concat(signature, "\001")
	if signature ~= state.nativeSignature then state.dirty = true end
	state.nativeBlocks, state.nativeSignature = native, signature
	if state.editing ~= editing then
		state.editing, state.dirty = editing, true
	end
	if state.hoverID ~= hoverID then state.dirty = true end
	state.hoverID, state.hoverBlock, state.hoverNative, state.hoverExternal = hoverID, hoverBlock, hoverNative, hoverExternal
	self:PresentQuestFocusWindow(state)
end

function QT:GetQuestTrackerAnchorFrame()
	return self:GetExternalQuestTrackerAnchor() or ObjectiveTrackerFrame
end

function QT:ApplyQuestTrackerDefaultAnchor(frame)
	if not frame or frame.dragging or frame.resizing or self:IsWorkBlocked("foreign_frame_mutation")
		or not self:CanMutateOwnedUI(frame) then return end
	if not self:IsQuestTrackerSnapped() then return end
	local tracker, root = self:GetQuestTrackerAnchorFrame(), self:GetOwnedUIParent()
	if not self:CanAccessForeignFrame(tracker) or not self:CanAccessForeignFrame(root) then return end
	local function Read(region, method)
		local getter = self:GetAccessibleFrameMember(region, method)
		if type(getter) ~= "function" then return end
		local ok, value = pcall(getter, region)
		if not ok or not self:CanAccessValue(value) then return end
		local n = self:SafeToNumber(value)
		if n and n == n and math.abs(n) ~= math.huge then return n end
	end
	local left, top, width, ts = Read(tracker, "GetLeft"), Read(tracker, "GetTop"), Read(tracker, "GetWidth"), Read(tracker, "GetEffectiveScale")
	local rl, rb, rw, rs = Read(root, "GetLeft"), Read(root, "GetBottom"), Read(root, "GetWidth"), Read(root, "GetEffectiveScale")
	local fs = Read(frame, "GetEffectiveScale")
	if not left or not top or not width or not ts or not rl or not rb or not rw or not rs or not fs
		or width <= 0 or rw <= 0 or ts <= 0 or rs <= 0 or fs <= 0 then return end
	local edgeLeft, edgeRight, edgeTop = left * ts, (left + width) * ts, top * ts
	-- Blizzard's content/background extends beyond the main frame (including
	-- the objective icons on its left). Use its actual outer geometry rather
	-- than assuming the main frame or a fixed inset describes the visible UI.
	local border = self:GetAccessibleFrameMember(tracker, "NineSlice")
	if self:CanAccessForeignFrame(border) then
		local bl, bt, bw, bs = Read(border, "GetLeft"), Read(border, "GetTop"), Read(border, "GetWidth"), Read(border, "GetEffectiveScale")
		if bl and bt and bw and bs and bw > 0 and bs > 0 then
			edgeLeft = math.min(edgeLeft, bl * bs)
			edgeRight = math.max(edgeRight, (bl + bw) * bs)
			edgeTop = math.max(edgeTop, bt * bs)
		end
	end
	local onRight = (edgeLeft + edgeRight) / 2 / rs - rl >= rw / 2
	local point = onRight and "TOPRIGHT" or "TOPLEFT"
	-- Sit flush against the visible outer edge, regardless of UI scale.
	local x = ((onRight and edgeLeft or edgeRight) - rl * rs) / fs
	local y = (edgeTop - rb * rs) / fs
	local p, relative, relativePoint, oldX, oldY = frame:GetPoint(1)
	if p ~= point or relative ~= root or relativePoint ~= "BOTTOMLEFT" or oldX ~= x or oldY ~= y then
		frame:ClearAllPoints()
		frame:SetPoint(point, root, "BOTTOMLEFT", x, y)
	end
end

function QT:GetQuestFocusStatusSentence(status, member)
	local own = member.isLocal
	if status == "Ready" then
		return own and L("You are ready to turn in this quest.")
			or string.format(L("%s is ready to turn in this quest."), member.name)
	elseif status == "In progress" then
		return own and L("You are still working on this quest.")
			or string.format(L("%s is still working on this quest."), member.name)
	elseif status == "Completed" then
		return own and L("You have completed this quest.")
			or string.format(L("%s has completed this quest."), member.name)
	elseif status == "Missing" or status == "Not in log" then
		return own and L("You do not have this quest in your quest log.")
			or string.format(L("%s does not have this quest in their quest log."), member.name)
	elseif status == "Loading" then
		return own and L("Loading your quest progress…")
			or string.format(L("Loading quest progress for %s…"), member.name)
	elseif status == "Unknown" then
		return own and L("Your quest status is not available yet.")
			or string.format(L("Quest status for %s is not available yet."), member.name)
	end
end

local function AppendNativeRows(rows, block, member, questId)
	rows[#rows + 1] = { kind = "member", title = member and member.name or block.name,
		classFile = member and member.classFile, questId = questId }
	for _, text in ipairs(block.lines) do
		local current, required = text:match("(%d+)%s*/%s*(%d+)")
		current, required = tonumber(current), tonumber(required)
		rows[#rows + 1] = { kind = "objective", title = text, questId = questId,
			classFile = member and member.classFile,
			fraction = current and required and required > 0 and math.min(1, current / required) or nil }
	end
end

function QT:BuildQuestFocusRows(state)
	local rows = {}
	if not state.id then
		rows[1] = { kind = "member", title = L("Focus a quest to show your party's objective progress here.") }
		return rows
	end
	local nativeByName = {}
	for _, block in ipairs(state.nativeBlocks or {}) do
		local name = block.name
		local match
		for _, member in ipairs(state.members) do
			if not member.isLocal and name == member.name then match = member; break end
		end
		-- Blizzard can omit a realm. Resolve a short label only when unique;
		-- otherwise do not assign its facts to a QT peer.
		if not match then
			for _, member in ipairs(state.members) do
				if not member.isLocal and member.name:match("^[^-]+") == block.name then
					if match then match = nil; break end
					match = member
				end
			end
		end
		if match then nativeByName[match.name] = block end
	end
	for _, member in ipairs(state.members) do
		local index = #rows + 1
		local detail = member.objectiveDetails and member.objectiveDetails[state.id]
		local stale = not member.isLocal and (member.stale or (detail and detail.stale))
		-- A departed session cannot certify completion. Keep native evidence
		-- presentation-only and never mix it with rows from the previous session.
		local source = stale and { name = member.name, classFile = member.classFile,
			state = "unknown", entries = {}, objectiveDetails = {} } or member
		self:AppendPartyQuestObjectiveRows(rows, source, state.id)
		local row = rows[index]
		local block = nativeByName[member.name]
		-- Reuse the shared presenter's readiness/conflict rules. Native data
		-- fills missing details, never overrides confirmed QT completion.
		local missing = #rows == index and row.status ~= "Ready" and row.status ~= "Completed"
			and row.questStatus ~= "Ready" and row.questStatus ~= "Completed"
		if not member.isLocal then
			self:ObserveDiagnosticView("pot", member.name, missing and block and #block.lines > 0 and "native"
				or stale and "stale" or missing and row.status or "ready")
		end
		if missing and block and #block.lines > 0 then
			rows[index] = nil
			AppendNativeRows(rows, block, member, state.id)
		else
			local sentence = self:GetQuestFocusStatusSentence(row.status, member)
			if sentence then row.title, row.hint = sentence, nil end
		end
	end
	return rows
end

function QT:GetQuestFocusTitle(state)
	local title = self:NormalizeQuestDisplayTitleText(state.id and self:GetLocalizedQuestTitle(state.id))
	if title ~= "" then
		return title
	end
	for _, member in ipairs(state.members) do
		local entry = state.id and member.entries[state.id]
		title = self:NormalizeQuestDisplayTitleText(entry and entry.questTitle)
		if title ~= "" then
			return title
		end
	end
	return L("Party Objective Tracker")
end

local function LayoutHeadingPaper(frame, top, inset)
	local paper = frame.headingPaper
	local width, height = frame:GetWidth() - 2 * inset, top - 10
	if paper.panelWidth == width and paper.panelHeight == height and paper.inset == inset then return end
	Style.LayoutPanel(paper, frame.panel, "BORDER", 0, inset, 6, width, height, true, true)
	paper.panelWidth, paper.panelHeight, paper.inset = width, height, inset
end

function QT:CreateQuestFocusWindow()
	local frame = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "Frame", self:GetOwnedUIParent())
	frame:Hide()
	frame:SetSize(340, 600)
	-- The saved HUD anchor stays on this frame. Its noninteractive panel can
	-- travel to the pointer without changing the saved position.
	frame:SetFrameStrata("LOW")
	frame:SetFrameLevel(10)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:SetResizable(true)
	frame:SetResizeBounds(240, 120, 720, 800)
	-- The managed frame keeps the configured maximum and stable top anchor.
	-- Only its visible content panel shrinks; content changes never save a new
	-- maximum or move the title. Edit Mode exposes the full placement bounds.
	frame.panel = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "Frame", frame)
	frame.panel:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	frame.panel:EnableMouse(false)
	frame.background = self:CreateRoundedWindowBackground(frame.panel)
	self:CreateWindowThemeBackground(frame.panel)
	frame.headingPaper = frame.panel:CreateTexture(nil, "BORDER")
	LayoutHeadingPaper(frame, 40, 6)
	frame.heading = frame.panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	frame.heading:SetPoint("TOPLEFT", 12, -12)
	frame.heading:SetJustifyH("LEFT")
	frame.heading:SetJustifyV("TOP")
	frame.heading:SetMaxLines(2)
	frame.heading:SetHeight(36)
	frame.heading:SetWordWrap(true)
	frame.viewport = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "ScrollFrame", frame.panel)
	frame.viewport:SetPoint("BOTTOMRIGHT", frame.panel, "BOTTOMRIGHT", -12, 12)
	frame.body = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "Frame", frame.viewport)
	frame.body:SetSize(300, 1)
	frame.viewport:SetScrollChild(frame.body)
	frame.rows, frame.offset = {}, 0
	local function Scroll(value)
		if not self:CanMutateOwnedUI(frame) then
			return
		end
		frame.offset = math.max(0, math.min(frame.maximum or 0, value))
		frame.viewport:SetVerticalScroll(frame.offset)
		self:UpdateOwnedScrollBar(frame.bar, frame.offset, frame.maximum or 0, frame.viewport:GetHeight(), 30)
	end
	frame.bar = self:CreateOwnedScrollBar(self.CreateOwnedWindowFrame, frame.panel, false, Scroll)
	frame.bar:SetPoint("TOPRIGHT", frame.panel, "TOPRIGHT", -6, -40)
	frame.bar:SetPoint("BOTTOMRIGHT", frame.panel, "BOTTOMRIGHT", -6, 12)
	frame.bar:SetWidth(12)
	frame.viewport:SetScript("OnSizeChanged", function()
		self:QueueQuestFocusRefresh()
	end)
	frame.viewport:EnableMouseWheel(false)
	frame.viewport:SetScript("OnMouseWheel", function(_, delta)
		Scroll(frame.offset - delta * 30)
	end)
	frame:SetScript("OnSizeChanged", function()
		self:QueueQuestFocusRefresh()
	end)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnMouseDown", function(_, button)
		if button == "LeftButton" then
			self:SelectQuestFocusWindow()
		end
	end)
	frame:SetScript("OnDragStart", function()
		if self.questFocusEditing and not self:IsWorkBlocked("foreign_frame_mutation") then
			self:SelectQuestFocusWindow()
			self:StartWindowDrag(frame)
			if frame.dragging then
				self:SetOption("questTrackerSnapToBlizzard", false)
			end
		end
	end)
	frame:SetScript("OnDragStop", function()
		self:StopWindowDrag(frame)
		self:QueueQuestFocusRefresh()
	end)
	frame.grip = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "Button", frame)
	frame.grip:SetSize(18, 18)
	frame.grip:SetPoint("BOTTOMRIGHT", -2, 2)
	frame.grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	frame.grip:SetScript("OnMouseDown", function(_, button)
		if button == "LeftButton" and self.questFocusEditing and not self:IsQuestTrackerSnapped() and not self:IsWorkBlocked("foreign_frame_mutation") then
			self:SelectQuestFocusWindow()
			frame.resizing = true
			frame:StartSizing("BOTTOMRIGHT")
		end
	end)
	frame.grip:SetScript("OnMouseUp", function()
		if not frame.resizing then
			return
		end
		frame:StopMovingOrSizing()
		frame.resizing = nil
		self:SaveWindowLayout(frame)
		self:QueueQuestFocusRefresh()
	end)
	frame.LayoutManagedWindow = function()
		self:QueueQuestFocusRefresh()
	end
	self:RegisterManagedWindow(frame, "questFocus", 240, 120, { x = 0.78, y = 0.6 })
	self:ConfigureWindowController(frame, { combat = function()
		-- Keep the passive HUD visible; only its editing interaction ends.
		self.questFocusEditing = false
		local state = rawget(self, "questFocusState")
		if state then state.editing = false end
		self:DeselectQuestFocusWindow()
		self:HideOwnedUI(frame.grip)
		frame:EnableMouse(false)
	end })
	frame:EnableKeyboard(false)
	self.questFocusWindow = frame
	return frame
end

local function CreateDetailRow(addon, parent)
	local row = addon:CreateOwnedWindowFrame("Frame", nil, parent)
	row:EnableMouse(false)
	row.title = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	row.title:SetJustifyH("LEFT")
	row.title:SetWordWrap(true)
	row.statusIcon = row:CreateTexture(nil, "OVERLAY")
	row.statusIcon:SetSize(STATUS_ICON_SIZE, STATUS_ICON_SIZE)
	row.statusSymbol = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	row.statusSymbol:SetSize(STATUS_ICON_SIZE, STATUS_ICON_SIZE)
	row.statusSymbol:SetJustifyH("CENTER")
	row.statusSymbol:SetJustifyV("MIDDLE")
	row.paper = row:CreateTexture(nil, "BACKGROUND", nil, -1)
	row.background = row:CreateTexture(nil, "BACKGROUND")
	row.hover = row:CreateTexture(nil, "BORDER")
	row.accent = row:CreateTexture(nil, "ARTWORK")
	row.panelEdges = {}
	for i = 1, 4 do
		row.panelEdges[i] = row:CreateTexture(nil, "ARTWORK")
	end
	row.progressTrack = row:CreateTexture(nil, "ARTWORK")
	row.progressFill = row:CreateTexture(nil, "OVERLAY")
	row.progressTrack:SetHeight(3)
	row.progressFill:SetHeight(3)
	return row
end

local function CanUseDetailRow(addon, row)
	local usable = addon.LibChev.CanMutateOwnedRegion
	for _, region in ipairs({
		row,
		row.title,
		row.statusIcon,
		row.statusSymbol,
		row.paper,
		row.background,
		row.hover,
		row.accent,
		row.progressTrack,
		row.progressFill,
	}) do
		if not usable(region) then
			return false
		end
		for _, part in ipairs(region.panelParts or {}) do
			if not usable(part) then
				return false
			end
		end
	end
	for _, regions in ipairs({ row.panelEdges, row.panelCorners or {} }) do
		for _, region in ipairs(regions) do
			if not usable(region) then
				return false
			end
		end
	end
	return true
end

function QT:RenderQuestFocusWindow(state, restricted)
	if rawget(self, "questFocusState") ~= state then
		return
	end
	local frame = rawget(self, "questFocusWindow")
	if not frame and not restricted then
		frame = self:CreateQuestFocusWindow()
	end
	if not frame then
		return
	end
	-- Updating known text in our unprotected HUD requires no quest/native UI
	-- reads. Keep creation of the window and native scrollbar/edit controls out
	-- of restricted callbacks; forbidden/protected owned descendants still defer.
	local function Usable(region)
		return self.LibChev.CanMutateOwnedRegion(region)
	end
	for _, region in ipairs({ frame, frame.panel, frame.body, frame.viewport, frame.heading, frame.headingPaper, frame.grip }) do
		if not Usable(region) then
			return
		end
	end
	for _, part in ipairs(frame.headingPaper.panelParts) do
		if not Usable(part) then return end
	end
	for _, region in ipairs(frame.rows) do
		if not CanUseDetailRow(self, region) then
			return
		end
	end
	for _, region in ipairs(frame.background) do
		if not Usable(region) then
			return
		end
	end
	state.dirty, state.restrictedPresentation = false, restricted == true
	local theme = self:GetScrollWindowTheme()
	local opacity = self:GetQuestFocusOpacity() / 100
	self:ColorRoundedWindowBackground(
		frame.background,
		theme.dark and theme.tint or { 0.94, 0.88, 0.73 },
		opacity
	)
	self:ApplyWindowThemeBackground(frame.panel, frame.background, theme, opacity)
	-- Leave the foil ends of the ChocolateBars band clear, including when
	-- the quest title wraps. Plain and transparent trackers keep their width.
	local inset = theme.cell and opacity > 0 and 16 or 6
	if frame.headingPaper.inset ~= inset then
		frame.heading:ClearAllPoints()
		frame.heading:SetPoint("TOPLEFT", inset + 6, -12)
	end
	frame.heading:SetWidth(frame:GetWidth() - 2 * (inset + 6))
	if not restricted then
		state.title = self:GetQuestFocusTitle(state)
	end
	frame.heading:SetText(state.title or L("Party Objective Tracker"))
	-- Transparent HUD text sits over the world, even with the light theme.
	local titleColor, backing, alpha, brightText = self:GetQuestTrackerHeadingStyle(theme, opacity)
	frame.heading:SetTextColor(unpack(titleColor))
	local shadow, strength = brightText and 0 or 1, brightText and 1 or (1 - opacity)
	frame.heading:SetShadowColor(shadow, shadow, shadow, strength)
	frame.heading:SetShadowOffset(1, -1)
	local top = math.max(18, math.min(36, frame.heading:GetStringHeight())) + 22
	LayoutHeadingPaper(frame, top, inset)
	Style.ColorPanel(frame.headingPaper, backing[1], backing[2], backing[3], alpha)
	local bottom = theme.artwork and not theme.dark and 28 or 12
	frame.viewport:SetPoint("TOPLEFT", frame.panel, "TOPLEFT", 12, -top)
	if not restricted then
		frame.bar:SetPoint("TOPRIGHT", frame.panel, "TOPRIGHT", -6, -top)
		frame.bar:SetPoint("BOTTOMRIGHT", frame.panel, "BOTTOMRIGHT", -6, bottom)
	end
	local rows = self:BuildQuestFocusRows(state)
	-- Keep native frame construction outside restricted updates. Existing rows
	-- still receive new counts and bars immediately while in combat.
	if restricted and #rows > #frame.rows then
		state.dirty = true
		return
	end
	local style = Style
	local function LayoutRows(width)
		frame.body:SetWidth(width)
		local y = 0
		for i, data in ipairs(rows) do
			local row = frame.rows[i]
			if not row then
				row = CreateDetailRow(self, frame.body)
				frame.rows[i] = row
			end
			local member = data.kind == "member"
			local following = rows[i + 1]
			local last = not following or following.kind == "member"
			if member and i > 1 then
				y = y + 8
			end
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", frame.body, "TOPLEFT", 0, -y)
			row:SetWidth(width)
			local inset, padding = member and 10 or 16, member and 8 or 4
			local questStatus = member and data.questStatus or nil
			style.ApplyQuestStatusIcon(row, questStatus)
			row.statusIcon:ClearAllPoints()
			row.statusIcon:SetPoint("TOPLEFT", row, "TOPLEFT", inset, -padding)
			row.statusSymbol:ClearAllPoints()
			row.statusSymbol:SetPoint("TOPLEFT", row, "TOPLEFT", inset, -padding)
			row.statusSymbol:SetTextColor(unpack(brightText and { 0.93, 0.92, 0.88 } or theme.body))
			row.statusSymbol:SetShadowColor(shadow, shadow, shadow, strength)
			row.statusSymbol:SetShadowOffset(1, -1)
			local textInset = inset + (questStatus and STATUS_ICON_SIZE + STATUS_ICON_GAP or 0)
			row.title:ClearAllPoints()
			row.title:SetWidth(width - textInset - 10)
			local text = data.title or ""
			if data.hint and (member or not text:gsub("%s+", ""):find(data.hint:gsub("%s+", ""), 1, true)) then
				text = text .. "  " .. data.hint
			end
			row.title:SetText(text)
			local measuredTextHeight = row.title:GetStringHeight()
			local textHeight = math.max(questStatus and STATUS_ICON_SIZE or 14, measuredTextHeight)
			local textOffset = questStatus and math.max(0, (STATUS_ICON_SIZE - measuredTextHeight) / 2) or 0
			row.title:SetPoint("TOPLEFT", row, "TOPLEFT", textInset, -padding - textOffset)
			local height = padding + textHeight + (data.fraction and 8 or 4) + (last and 8 or 0)
			row:SetHeight(height)
			style.LayoutDetailsPanel(row, width, true, member, last, false, brightText, true, opacity, true)
			local r, g, b = self:GetWindowClassFill(data.classFile, brightText)
			-- Class fill stays readable independently of the main background slider.
			style.ColorPanel(row.background, r, g, b, 0.08)
			style.ShowPanel(row.hover, false)
			row.accent:Hide()
			style.LayoutProgressBar(row, data, brightText, inset, padding + textHeight + 3, width - inset - 10)
			if member and data.classFile then
				row.title:SetTextColor(self:GetWindowClassTextColor(data.classFile, brightText))
			else
				row.title:SetTextColor(unpack(brightText and { 0.93, 0.92, 0.88 } or theme.body))
			end
			row.title:SetShadowColor(shadow, shadow, shadow, strength)
			row.title:SetShadowOffset(1, -1)
			row:Show()
			y = y + height
		end
		return y
	end
	-- Measure at the full inner width first. Only overflowing content needs a
	-- scrollbar gutter; remeasure wrapped text and bars at that narrower width.
	local width = math.max(100, frame:GetWidth() - 24)
	local extent = math.max(1, frame:GetHeight() - top - bottom)
	local y = LayoutRows(width)
	local gutter = y > extent and 12 or 0
	if gutter > 0 then
		y = LayoutRows(width - gutter)
	end
	local editing = state.editing and not restricted
	local height = editing and frame:GetHeight() or math.min(frame:GetHeight(), top + bottom + math.max(1, y))
	frame.panel:SetSize(frame:GetWidth(), height)
	extent = math.max(1, height - top - bottom)
	frame.viewport:SetPoint("BOTTOMRIGHT", frame.panel, "BOTTOMRIGHT", -12 - gutter, bottom)
	for i = #rows + 1, #frame.rows do
		frame.rows[i]:Hide()
	end
	frame.body:SetHeight(math.max(1, y))
	frame.maximum = math.max(0, y - extent)
	frame.offset = math.min(frame.offset, frame.maximum)
	frame.viewport:SetVerticalScroll(frame.offset)
	if not restricted then
		self:UpdateOwnedScrollBar(frame.bar, frame.offset, frame.maximum, extent, 30)
	end
	if not editing or self:IsQuestTrackerSnapped() then
		self:StopWindowInteraction(frame)
	end
	self:RefreshQuestFocusSelection(frame, editing)
	frame:EnableMouse(editing)
	frame.viewport:EnableMouseWheel(not state.hoverID)
	if state.hoverID then frame.bar:Hide() end
	frame.grip[editing and not self:IsQuestTrackerSnapped() and "Show" or "Hide"](frame.grip)
	if not restricted then
		frame:Show()
		self:RefreshQuestFocusEditControls(frame, editing)
	elseif frame.editControls then
		self:HideOwnedUI(frame.editControls)
	end
	return true
end
