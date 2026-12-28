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

-- Observe the shared tooltip's Show method, including repeated Show calls while
-- already visible. Tracker frames and their secure hover/click handlers stay untouched.
function QT:BindQuestFocusTooltipShow(tooltip, callback)
	if type(hooksecurefunc) ~= "function" then return false end
	hooksecurefunc(tooltip, "Show", callback)
	return true
end

function QT:InstallExternalQuestFocusTooltipObserver()
	local providers = rawget(self, "questTrackerProviderState")
	if not providers or #providers.order == 0 or self:IsWorkBlocked("foreign_frame_mutation") then return end
	local tooltip = self:GetQuestFocusNativeTooltip()
	local observer = rawget(self, "questFocusTooltipShowObserver")
	if observer and observer.tooltip == tooltip then return end
	if not self:CanAccessForeignFrame(tooltip) or self:IsProtectedFrame(tooltip)
		or type(self:GetAccessibleFrameMember(tooltip, "Show")) ~= "function" then return end
	observer = { tooltip = tooltip }
	local ok, bound = pcall(self.BindQuestFocusTooltipShow, self, tooltip, function()
		if rawget(self, "questFocusTooltipShowObserver") ~= observer or observer.running then return end
		observer.running = true
		local updated, err = pcall(function()
			-- A shared tooltip can be reused for an item or another addon before
			-- the next paced update. Return its alpha before checking the new owner.
			self:ReleaseExternalQuestFocusTooltip()
			if not self.isEnabled or self.isLoggingOut or self.questFocusEditing
				or self:IsWorkBlocked("foreign_frame_mutation") or self:IsWorkBlocked("quest_snapshot_refresh")
				or self:IsQuestTrackerHiddenWhileSolo() then return end
			local mode = self:GetQuestTrackerMode()
			if mode ~= "hover" and mode ~= "both" then return end
			local owner = Read(self, tooltip, "GetOwner")
			if not self:MightOwnTrackerTooltip(owner) then return end
			self:EnsureTrackerLayout()
			self:RefreshRecycledTrackerRow(owner)
			local _, _, _, _, row = self:ResolveExternalQuestTrackerHover(owner)
			if row then
				-- Render through the existing owner before the client paints this
				-- Show call. It suppresses only when a replacement is actually shown.
				self:UpdateQuestFocusWindow()
			end
		end)
		observer.running = nil
		if not updated then
			self:ReleaseExternalQuestFocusTooltip()
			self:RecordDiagnosticError("quest_focus_tooltip", err)
		end
	end)
	if ok and bound then self.questFocusTooltipShowObserver = observer
	elseif not ok then self:RecordDiagnosticError("quest_focus_tooltip", bound) end
end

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
		or not (state.hoverNative or state.hoverExternal) or not state.hoverID or state.hoverID ~= state.id or self:IsWorkBlocked("foreign_frame_mutation") then return end
	local block, tooltip = state.hoverBlock, self:GetQuestFocusNativeTooltip()
	if state.hoverExternal then
		local row = state.hoverExternal
		local owner = Read(self, tooltip, "GetOwner")
		if self:IsExternalQuestTrackerRowCurrent(row) and self:IsExternalQuestTrackerPart(row, block)
			and self:CanAccessForeignFrame(tooltip, true) and Read(self, tooltip, "IsVisible") == true
			and self:IsExternalQuestTrackerPart(row, owner) then return tooltip, owner end
		return
	end
	if self:CanAccessForeignFrame(block, true) and Read(self, block, "IsVisible") == true
		and self:NormalizeQuestID(self:GetAccessibleFrameMember(block, "id")) == state.hoverID
		and self:CanAccessForeignFrame(tooltip, true) and Read(self, tooltip, "IsVisible") == true
		and Read(self, tooltip, "GetOwner") == block then return tooltip end
end

function QT:SuppressQuestFocusTooltip(frame, state)
	if not frame:IsVisible() or not frame.panel:IsVisible() then return end
	local tooltip, owner = self:GetQuestFocusMatchingTooltip(state)
	if not tooltip or self:IsProtectedFrame(tooltip) then return end
	if state.hoverExternal then
		-- FlareUI retains its hovered group and does not rebuild a hidden tooltip
		-- until the pointer leaves. Preserve that lifecycle and current contents;
		-- restore only the alpha we own, never run its protected click/hover code.
		local saved = rawget(self, "questFocusExternalTooltip")
		if saved and (saved.tooltip ~= tooltip or saved.owner ~= owner or saved.questID ~= state.hoverID) then
			self:ReleaseExternalQuestFocusTooltip(); saved = nil
		end
		local alpha = self:SafeToNumber(Read(self, tooltip, "GetAlpha"))
		local setAlpha = self:GetAccessibleFrameMember(tooltip, "SetAlpha")
		if alpha and type(setAlpha) == "function" then
			if not saved then
				saved = { tooltip = tooltip, owner = owner, questID = state.hoverID, alpha = alpha, profile = state.profile }
				self.questFocusExternalTooltip = saved
			end
			if alpha ~= 0 then
				saved.alpha = alpha
				local ok, err = pcall(setAlpha, tooltip, 0)
				if not ok then self:RecordDiagnosticError("quest_focus_tooltip", err) end
			end
		end
		return
	end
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

function QT:ReleaseExternalQuestFocusTooltip()
	local saved = rawget(self, "questFocusExternalTooltip")
	if not saved then return end
	if self:IsWorkBlocked("foreign_frame_mutation") then return end
	local tip = saved.tooltip
	if not self:CanAccessForeignFrame(tip) or self:IsProtectedFrame(tip) then return end
	self.questFocusExternalTooltip = nil
	-- Another addon may have changed alpha since our suppression. Do not undo it.
	if Read(self, tip, "GetAlpha") == 0 then
		local set = self:GetAccessibleFrameMember(tip, "SetAlpha")
		if type(set) == "function" then
			local ok, err = pcall(set, tip, saved.alpha)
			if not ok then self:RecordDiagnosticError("quest_focus_tooltip_restore", err) end
		end
	end
end

-- Rebuild through the native header handler rather than showing stale tooltip
-- contents. Only the exact header still under the pointer can reclaim it.
function QT:RestoreQuestFocusTooltip()
	local external = rawget(self, "questFocusExternalTooltip")
	if external then
		local state = rawget(self, "questFocusState")
		local tip, owner = self:GetQuestFocusMatchingTooltip(state)
		local id, _, _, row = self:GetHoveredTrackerQuestID()
		if not row or id ~= external.questID or tip ~= external.tooltip or owner ~= external.owner
			or not self.db or self.db.profile ~= external.profile then self:ReleaseExternalQuestFocusTooltip() end
	end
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
	local anchor = self:GetExternalQuestTrackerHoverAnchor(state.hoverExternal) or state.hoverBlock
	local rect = self:GetQuestFocusRect(anchor)
	if not rect then return home.left, home.top end
	local width, height = frame.panel:GetWidth() * home.scale, frame.panel:GetHeight() * home.scale
	-- Native quest tooltips align TOPRIGHT to the block's TOPLEFT.
	local x, y = rect.left - width, rect.top
	if x < screen.left then x = rect.right end

	return math.max(screen.left, math.min(screen.right - width, x)),
		math.max(screen.bottom + height, math.min(screen.top, y))
end
