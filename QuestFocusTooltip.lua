-- Replace only the native tooltip owned by the currently hovered tracker quest.
-- The focus window keeps its saved anchor; only its visible panel follows hover.
local QT = _G.QuestTogether

local function Read(a, frame, method)
	local getter = a:GetAccessibleFrameMember(frame, method)
	if type(getter) ~= "function" then return end
	local ok, value = pcall(getter, frame)
	if ok and a:CanAccessValue(value) then return value, true end
end

function QT:GetQuestFocusRect(frame)
	if not self:CanAccessForeignFrame(frame, true) or Read(self, frame, "IsVisible") ~= true then return end
	local values = {}
	for _, method in ipairs({ "GetLeft", "GetTop", "GetWidth", "GetHeight", "GetEffectiveScale" }) do
		local n = self:SafeToNumber(Read(self, frame, method))
		if not n or n ~= n or math.abs(n) == math.huge then return end
		values[#values + 1] = n
	end
	local l, t, w, h, s = unpack(values)
	if w <= 0 or h <= 0 or s <= 0 then return end
	return { left = l * s, right = (l + w) * s, top = t * s, bottom = (t - h) * s, scale = s }
end

function QT:GetQuestFocusNativeTooltip() return GameTooltip end
function QT:GetQuestFocusHoverEventRegistry() return EventRegistry end

function QT:InstallQuestFocusHoverEvents()
	if rawget(self, "questFocusHoverEvents") or self:IsWorkBlocked("foreign_frame_mutation") then return end
	local registry = self:GetQuestFocusHoverEventRegistry()
	local register = self:GetAccessibleFrameMember(registry, "RegisterCallback")
	if type(register) ~= "function" then return end
	local function Changed()
		if not self.isEnabled or self.isLoggingOut then return end
		self:ScheduleRuntimeWork("quest_focus_presentation", "quest_focus_render", function()
			if self.isEnabled and not self.isLoggingOut then self:UpdateQuestFocusWindow() end
		end, { mode = "nextFrame", coalesce = true, reason = "quest tooltip hover" })
	end
	self.questFocusHoverEvents = true
	register(registry, "OnQuestBlockHeader.OnEnter", Changed, self)
end

function QT:GetQuestFocusMatchingTooltip(state)
	if not self.isEnabled or self.isLoggingOut or not state or state ~= rawget(self, "questFocusState")
		or not self.db or state.profile ~= self.db.profile or state.mode ~= self:GetQuestTrackerMode()
		or (state.mode ~= "hover" and state.mode ~= "both") or self:IsQuestTrackerHiddenWhileSolo() or state.editing
		or not state.hoverNative or not state.hoverID or state.hoverID ~= state.id or self:IsWorkBlocked("foreign_frame_mutation") then return end
	local block, tooltip = state.hoverBlock, self:GetQuestFocusNativeTooltip()
	if self:CanAccessForeignFrame(block, true) and Read(self, block, "IsVisible") == true
		and self:NormalizeQuestID(self:GetAccessibleFrameMember(block, "id")) == state.hoverID
		and self:CanAccessForeignFrame(tooltip, true) and Read(self, tooltip, "IsVisible") == true
		and Read(self, tooltip, "GetOwner") == block then return tooltip end
end

function QT:SuppressQuestFocusTooltip(frame, state)
	if not frame:IsVisible() or not frame.panel:IsVisible() then return end
	local tooltip = self:GetQuestFocusMatchingTooltip(state)
	if not tooltip or self:IsProtectedFrame(tooltip) then return end
	local hide = self:GetAccessibleFrameMember(tooltip, "Hide")
	if type(hide) == "function" then
		local ok, err = pcall(hide, tooltip)
		if ok then
			self.questFocusSuppressedTooltip = { tooltip = tooltip, block = state.hoverBlock,
				questID = state.hoverID, module = self:GetAccessibleFrameMember(state.hoverBlock, "parentModule") }
		else
			self:RecordDiagnosticError("quest_focus_tooltip", err)
		end
	end
end

-- Rebuild through the native header handler rather than showing stale tooltip
-- contents. Only the exact header still under the pointer can reclaim it.
function QT:RestoreQuestFocusTooltip()
	local saved = rawget(self, "questFocusSuppressedTooltip")
	if not saved then return end
	if self.isLoggingOut then self.questFocusSuppressedTooltip = nil; return end
	if self:IsWorkBlocked("foreign_frame_mutation") then return end
	local id, block, native = self:GetHoveredTrackerQuestID()
	if id ~= saved.questID or block ~= saved.block or not native then
		self.questFocusSuppressedTooltip = nil
		return
	end
	local mode = self:GetQuestTrackerMode()
	if self.isEnabled and (mode == "hover" or mode == "both")
		and not self:IsQuestTrackerHiddenWhileSolo() and not self.questFocusEditing then return end
	self.questFocusSuppressedTooltip = nil
	local tooltip = self:GetQuestFocusNativeTooltip()
	if tooltip ~= saved.tooltip or not self:CanAccessForeignFrame(tooltip)
		or self:IsProtectedFrame(tooltip) or Read(self, tooltip, "IsShown") ~= false
		or not self:CanAccessForeignFrame(block, true) or Read(self, block, "IsVisible") ~= true
		or self:NormalizeQuestID(self:GetAccessibleFrameMember(block, "id")) ~= id then return end
	local owner, readable = Read(self, tooltip, "GetOwner")
	if not readable or (owner and owner ~= block) then return end
	local module = self:GetAccessibleFrameMember(block, "parentModule")
	if not module or module ~= saved.module or not self:CanAccessForeignFrame(module, true) then return end
	local enter = self:GetAccessibleFrameMember(module, "OnBlockHeaderEnter")
	if type(enter) == "function" then
		local ok, err = pcall(enter, module, block)
		if not ok then self:RecordDiagnosticError("quest_focus_tooltip_restore", err) end
	end
end

function QT:GetQuestFocusPanelPosition(frame, state)
	local screen = self:GetQuestFocusRect(self:GetOwnedUIParent())
	local home = self:GetQuestFocusRect(frame)
	if not screen or not home then return end
	if not state or not state.hoverID or state.editing then return home.left, home.top end
	local rect = self:GetQuestFocusRect(state.hoverBlock)
	if not rect then return home.left, home.top end
	local width, height = frame.panel:GetWidth() * home.scale, frame.panel:GetHeight() * home.scale
	-- Native quest tooltips align TOPRIGHT to the block's TOPLEFT.
	local x, y = rect.left - width, rect.top
	if x < screen.left then x = rect.right end

	return math.max(screen.left, math.min(screen.right - width, x)),
		math.max(screen.bottom + height, math.min(screen.top, y))
end
