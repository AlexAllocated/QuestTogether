-- One animation owner for the visible POT panel. Saved geometry stays on its
-- parent window, and retiring model interests never depends on a fade ending.
local QT = _G.QuestTogether
local FADE_IN, FADE_OUT, MOVE_TIME, LEAVE_DELAY = 0.16, 0.12, 0.18, 0.25
local function Ease(t) return 1 - (1 - t) ^ 3 end

function QT:StopQuestFocusPresentation(frame)
	self:ReleaseExternalQuestFocusTooltip()
	if not frame then return end
	frame.presentation = nil
	if not self.LibChev.CanMutateOwnedRegion(frame) then return end
	frame:SetScript("OnUpdate", nil)
	frame:SetAlpha(1)
	if self.LibChev.CanMutateOwnedRegion(frame.panel) then
		frame.panel:ClearAllPoints()
		frame.panel:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	end
end

local function Alpha(frame, p, target, duration)
	if p.alphaTarget == target or not p.alphaTarget and frame:GetAlpha() == target then return end
	p.alphaFrom, p.alphaTarget, p.alphaTime, p.alphaDuration = frame:GetAlpha(), target, 0, duration
end

function QT:PositionQuestFocusPanel(frame, p, state, elapsed, immediate)
	if frame.dragging or frame.resizing or self:IsWorkBlocked("foreign_frame_mutation") then return end
	self:ApplyQuestTrackerDefaultAnchor(frame)
	local x, y = self:GetQuestFocusPanelPosition(frame, state)
	if not x then return end
	if immediate or not p.x then p.x, p.y = x, y end
	if p.targetX ~= x or p.targetY ~= y then
		p.fromX, p.fromY, p.targetX, p.targetY, p.moveTime = p.x, p.y, x, y, 0
	end
	p.moveTime = math.min(MOVE_TIME, (p.moveTime or 0) + elapsed)
	local t = immediate and 1 or Ease(p.moveTime / MOVE_TIME)
	p.x, p.y = p.fromX + (x - p.fromX) * t, p.fromY + (y - p.fromY) * t
	local screen = self:GetQuestFocusRect(self:GetOwnedUIParent())
	local scale = frame.panel:GetEffectiveScale()
	if not screen or scale <= 0 then return end
	frame.panel:ClearAllPoints()
	if t == 1 and (not state or not state.hoverID or state.editing) then
		frame.panel:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	else
		frame.panel:SetPoint("TOPLEFT", self:GetOwnedUIParent(), "BOTTOMLEFT",
			(p.x - screen.left) / scale, (p.y - screen.bottom) / scale)
	end
	p.moving = t < 1
end

function QT:StepQuestFocusPresentation(frame, elapsed)
	local p = frame.presentation
	if not p or not self.LibChev.CanMutateOwnedRegion(frame) or not self.LibChev.CanMutateOwnedRegion(frame.panel) then return end
	if not self.isEnabled or self.isLoggingOut or not self.db or p.profile ~= self.db.profile then
		self:StopQuestFocusPresentation(frame); self:HideOwnedUI(frame); return
	end
	local state = rawget(self, "questFocusState")
	if state and not state.editing and (state.mode ~= self:GetQuestTrackerMode() or self:IsQuestTrackerHiddenWhileSolo()) then
		self:StopQuestFocusPresentation(frame); self:HideOwnedUI(frame); return
	end
	local immediate = self:GetOption("reduceMotion") == true or state and state.editing
	if p.pending and p.pending ~= state then p.pending = nil end
	local alphaElapsed = elapsed
	if p.hideDelay then
		p.hideDelay = p.hideDelay - elapsed
		if immediate or p.hideDelay <= 0 then
			alphaElapsed = math.max(0, -p.hideDelay)
			p.hideDelay = nil
			Alpha(frame, p, 0, FADE_OUT)
		end
	end
	if p.alphaTarget then
		p.alphaTime = math.min(p.alphaDuration, p.alphaTime + alphaElapsed)
		local t = immediate and 1 or Ease(p.alphaTime / p.alphaDuration)
		frame:SetAlpha(p.alphaFrom + (p.alphaTarget - p.alphaFrom) * t)
		if t == 1 then
			local target = p.alphaTarget
			if target == 0 and p.pending and self:IsWorkBlocked("foreign_frame_mutation") then return end
			if target == 0 and p.pending == state and state and not self:RenderQuestFocusWindow(state) then return end
			p.alphaTarget = nil
			if target == 0 then
				if p.pending and p.pending == state then
					p.pending = nil
					p.id, p.hover = state.id, state.hoverID ~= nil
					Alpha(frame, p, 1, FADE_IN)
				else
					self:StopQuestFocusPresentation(frame); self:HideOwnedUI(frame); return
				end
			end
		end
	end
	if state and not p.pending and p.id == state.id then
		self:SuppressQuestFocusTooltip(frame, state)
		self:PositionQuestFocusPanel(frame, p, state, elapsed, immediate)
	end
	if not p.alphaTarget and not p.hideDelay and not p.moving and not (state and state.hoverID) then
		frame:SetScript("OnUpdate", nil)
	end
end

function QT:PresentQuestFocusWindow(state, restricted)
	local frame = rawget(self, "questFocusWindow")
	if not frame and not restricted then frame = self:CreateQuestFocusWindow() end
	if not frame or not self.LibChev.CanMutateOwnedRegion(frame)
		or not self.LibChev.CanMutateOwnedRegion(frame.panel) then return end
	local fresh = not frame:IsShown() or not frame.presentation
	local p = frame.presentation
	if not p then p = { profile = state.profile }; frame.presentation = p end
	frame.panel:SetFrameStrata(state.hoverID and "TOOLTIP" or "LOW")
	local immediate = self:GetOption("reduceMotion") == true or state.editing
	p.hideDelay = nil
	local swap = not immediate and not fresh and p.id ~= state.id and not p.hover and not state.hoverID
	if swap then
		p.pending = state
		Alpha(frame, p, 0, FADE_OUT)
	else
		p.pending = nil
		if fresh then frame:SetAlpha(immediate and 1 or 0) end
		if state.dirty or state.restrictedPresentation or fresh or p.id ~= state.id then
			if not self:RenderQuestFocusWindow(state, restricted) then return end
		end
		p.id, p.hover = state.id, state.hoverID ~= nil
		Alpha(frame, p, 1, FADE_IN)
		self:PositionQuestFocusPanel(frame, p, state, 0, fresh or immediate)
		self:SuppressQuestFocusTooltip(frame, state)
	end
	frame:SetScript("OnUpdate", function(_, elapsed) self:StepQuestFocusPresentation(frame, elapsed) end)
	if immediate then self:StepQuestFocusPresentation(frame, 0) end
end

function QT:FadeQuestFocusWindow()
	local frame = rawget(self, "questFocusWindow")
	local p = frame and frame.presentation
	if not p or not frame:IsShown() then return end
	p.pending = nil
	if not p.hideDelay and p.alphaTarget ~= 0 then
		if not self:GetOption("reduceMotion") then p.hideDelay = LEAVE_DELAY
		else Alpha(frame, p, 0, FADE_OUT) end
	end
	frame:SetScript("OnUpdate", function(_, elapsed) self:StepQuestFocusPresentation(frame, elapsed) end)
	if self:GetOption("reduceMotion") then self:StepQuestFocusPresentation(frame, 0) end
end
