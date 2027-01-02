-- SPDX-License-Identifier: GPL-3.0-only
-- The setup window owns only selection and presentation. Applying a selection
-- uses the same settings transaction as individually editing its options.
local QT = _G.QuestTogether
local L = QT.Translate
function QT:ClosePresetWindow(applied)
	local frame = rawget(self, "presetWindow")
	if not frame then return end
	if not applied and not self:GetPresetChooser():Dismiss(frame) then
		if frame.finishDefault then
			self:HideOwnedUI(frame)
			self:InitializePresetWelcome()
		end
		return
	end
	self:DismissManagedWindow(frame, "close")
end
function QT:OpenPresetWindow()
	if self:IsWorkBlocked("foreign_frame_mutation") or not self:CanPresentReleaseNotes() then return false end
	local intro = rawget(self, "accountIntro")
	if intro and intro.player then intro:Close() end
	local chooser = self:GetPresetChooser()
	local frame = rawget(self, "presetWindow")
	if not frame then
		frame = self:CreateScrollDialog(760, 730, L("Welcome to QuestTogether"))
		if not frame then return false end
		self.presetWindow = frame
		local function Label(parent, font, text, role)
			local label = parent:CreateFontString(nil, "OVERLAY", font)
			label:SetJustifyH("LEFT"); label:SetWordWrap(true); label:SetText(text)
			self:AddScrollDialogLabel(frame, label, role)
			return label
		end
		frame.intro = Label(frame, "GameFontHighlight", L("Choose how much QuestTogether you want to see. Every choice is a set of ordinary settings you can change later."))
		frame.intro:SetPoint("TOPLEFT", frame.contentInset, -frame.contentTop)
		frame.intro:SetWidth(frame.contentWidth)
		frame.scroll = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "ScrollFrame", frame)
		frame.scroll:EnableMouseWheel(true)
		frame.content = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "Frame", frame.scroll)
		frame.scroll:SetScrollChild(frame.content)
		local function SyncScroll(value)
			if not self:CanMutateOwnedUI(frame) then return end
			value = self:SafeToNumber(value)
			if not value then return end
			frame.scrollOffset = self:UpdateOwnedScrollBar(frame.scrollBar, value,
				frame.scrollMaximum or 0, frame.scroll:GetHeight(), 36) or 0
			return frame.scrollOffset
		end
		local function Scroll(value)
			value = SyncScroll(value)
			if value then frame.scroll:SetVerticalScroll(value) end
		end
		frame.scrollBar = self:CreateOwnedScrollBar(self.CreateOwnedWindowFrame, frame, false, Scroll)
		frame.scrollBar:SetPoint("TOPLEFT", frame.scroll, "TOPRIGHT", 8, 0)
		frame.scroll:SetScript("OnVerticalScroll", function(_, value) SyncScroll(value) end)
		frame.scroll:SetScript("OnMouseWheel", function(_, delta)
			if chooser.policy.ready(frame) then Scroll((frame.scrollOffset or 0) - (self:SafeToNumber(delta) or 0) * 36) end
		end)
		local function Reveal(card)
			local offset, top = frame.scrollOffset or 0, card.listTop or 0
			if top < offset then Scroll(top)
			elseif top + card:GetHeight() > offset + frame.scroll:GetHeight() then
				Scroll(top + card:GetHeight() - frame.scroll:GetHeight())
			end
		end
		local guarded = {}
		local function CreateCard(preset)
			local card = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "Button", frame.content)
			card.fill = card:CreateTexture(nil, "BACKGROUND"); card.fill:SetAllPoints()
			card.hoverFill = card:CreateTexture(nil, "HIGHLIGHT")
			card.hoverFill:SetAllPoints()
			card.hoverFill:SetColorTexture(1, 1, 1, 0.04)
			card:SetHighlightTexture(card.hoverFill)
			card.title = Label(card, "GameFontNormal", preset.title, "heading")
			card:SetFontString(card.title)
			card.title:SetPoint("TOPLEFT", 16, -12)
			card.description = Label(card, "GameFontHighlight", preset.scenario)
			card.description:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -6)
			card.expand = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "Button", card, "UIPanelButtonTemplate")
			card.expand:SetSize(190, 24)
			card.expand:SetPoint("BOTTOMLEFT", 16, 10)
			self:AttachSettingsTooltip(card, preset.title, preset.scenario .. "\n\n" .. L("Select this preset to prepare it. Your settings change only when you press Apply preset or Start questing."))
			self:AttachSettingsTooltip(card.expand, L("Settings"), L("Inspect every setting this preset applies. Expanding or closing this list does not select or apply the preset."))
			card.details = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "Frame", frame.content)
			card.details.fill = card.details:CreateTexture(nil, "BACKGROUND"); card.details.fill:SetAllPoints()
			card.details.fill:SetColorTexture(0.5, 0.5, 0.5, 0.06)
			card.details:Hide()
			guarded[#guarded + 1], guarded[#guarded + 2] = card, card.expand
			return card
		end
		chooser:BindCards(frame, {
			create = CreateCard, reveal = Reveal,
			layout = function() frame:LayoutManagedWindow() end,
			details = function(card)
				Scroll(card.listTop)
				self:RefreshGamepadNavigation(frame, card.expand)
			end,
		})
		frame.future = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "CheckButton", frame, "UICheckButtonTemplate")
		frame.future:SetSize(26, 26)
		frame.future.label = Label(frame.future, "GameFontHighlight", L("Use this preset for new characters"))
		frame.future.label:SetPoint("LEFT", frame.future, "RIGHT", 4, 0)
		frame.future.label:SetWidth(frame.contentWidth - 40)
		self:AttachSettingsTooltip(frame.future, L("Use this preset for new characters"),
			L("Use the selected preset when a new character profile is created. Existing and copied profiles keep their settings. First-time setup always saves this default."))
		frame.hint = Label(frame, "GameFontHighlightSmall", L("Only feature settings change. Layouts, bindings and personal data stay yours. Open WoW Options > AddOns > QuestTogether to customize or change presets."))
		frame.hint:SetWidth(frame.contentWidth)
		frame.close = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "Button", frame, "UIPanelCloseButton")
		frame.close:SetPoint("TOPRIGHT", -16, -7); frame.close:SetSize(26, 26)
		frame.close:SetScript("OnClick", function() self:ClosePresetWindow() end)
		frame.apply = self:CreateOwnedUIFrame(self.CreateOwnedWindowFrame, "Button", frame, "UIPanelButtonTemplate")
		frame.apply:SetPoint("BOTTOMRIGHT", -frame.contentInset, frame.contentBottom)
		frame.apply:SetSize(240, 28)
		self:AttachSettingsTooltip(frame.apply, L("Apply preset"),
			L("Apply the selected feature settings to your current profile. Layouts, bindings and personal data are kept. The checkbox above controls the default for future characters."))
		frame.apply:SetScript("OnClick", function()
			if chooser:Apply(frame, frame.future:GetChecked() == true) then
				self:ClosePresetWindow(true)
			end
		end)
		local function LayoutDetails(card, width)
			if not card.detailRows then
				card.detailRows = {}
				card.detailSummary = Label(card.details, "GameFontHighlightSmall", card.summary)
				for _, group in ipairs(self:GetPresetSettingDetails(card.id)) do
					card.detailRows[#card.detailRows + 1] = { heading = Label(card.details, "GameFontNormal", group.title, "heading") }
					for _, entry in ipairs(group.entries) do
						local row = { key = entry.key, label = Label(card.details, "GameFontHighlightSmall", entry.label),
							value = Label(card.details, "GameFontHighlightSmall", entry.text, entry.value == false and "muted" or "body") }
						row.value:SetJustifyH("RIGHT")
						card.detailRows[#card.detailRows + 1] = row
					end
				end
			end
			card.detailSummary:ClearAllPoints(); card.detailSummary:SetPoint("TOPLEFT", 16, -12); card.detailSummary:SetWidth(width - 32)
			local y = card.detailSummary:GetStringHeight() + 16
			for _, row in ipairs(card.detailRows) do
				if row.heading then
					y = y + 12
					row.heading:ClearAllPoints(); row.heading:SetPoint("TOPLEFT", 16, -y); row.heading:SetWidth(width - 32)
					y = y + row.heading:GetStringHeight() + 8
				else
					row.label:ClearAllPoints(); row.label:SetPoint("TOPLEFT", 22, -y); row.label:SetWidth(width - 220)
					row.value:ClearAllPoints(); row.value:SetPoint("TOPRIGHT", -16, -y); row.value:SetWidth(166)
					y = y + math.max(row.label:GetStringHeight(), row.value:GetStringHeight()) + 8
				end
			end
			card.details:SetSize(width, y + 12)
			return y + 12
		end
		frame.LayoutManagedWindow = function()
			if not self:CanMutateOwnedUI(frame) then return end
			local hintBottom = frame.contentBottom + frame.apply:GetHeight() + 12
			frame.hint:ClearAllPoints(); frame.hint:SetPoint("BOTTOMLEFT", frame.contentInset, hintBottom)
			local futureBottom = hintBottom + frame.hint:GetStringHeight() + 10
			frame.future:ClearAllPoints(); frame.future:SetPoint("BOTTOMLEFT", frame.contentInset, futureBottom)
			local top = frame.contentTop + frame.intro:GetStringHeight() + 12
			local height = frame:GetHeight() - top - futureBottom - math.max(28, frame.future.label:GetStringHeight()) - 14
			local width = frame.contentWidth - 20
			frame.scroll:ClearAllPoints(); frame.scroll:SetPoint("TOPLEFT", frame.contentInset, -top)
			frame.scroll:SetSize(width, math.max(100, height)); frame.scrollBar:SetHeight(frame.scroll:GetHeight())
			local y = 0
			for _, card in ipairs(frame.cards) do
				local selected = card.id == frame.selected
				card.title:SetText((selected and "|TInterface\\Buttons\\UI-CheckBox-Check:14|t " or "") .. card.baseTitle
					.. (card.id == "full" and " (" .. L("Default") .. ")" or ""))
				card.title:SetWidth(width - 32); card.description:SetWidth(width - 32)
				card.listTop = y
				card:ClearAllPoints(); card:SetPoint("TOPLEFT", 0, -y)
				card:SetSize(width, card.title:GetStringHeight() + card.description:GetStringHeight() + 62)
				card.fill:SetColorTexture(0.72, 0.55, 0.18, selected and 0.16 or 0.04)
				y = y + card:GetHeight()
				local open = frame.expandedPreset == card.id
				card.expand:SetText(open and L("Hide settings") or L("Show settings"))
				card.details:SetShown(open)
				if open then
					card.details:ClearAllPoints(); card.details:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 0, -y)
					y = y + LayoutDetails(card, width)
				end
				y = y + 8
			end
			frame.content:SetSize(width, y)
			frame.scrollMaximum = math.max(0, y - frame.scroll:GetHeight())
			Scroll(frame.scrollOffset or 0)
			self:FitScrollDialog(frame); self:ApplyScrollDialogTheme(frame)
		end
		guarded[#guarded + 1], guarded[#guarded + 2] = frame.apply, frame.future
		self:GuardGamepadWindowActions(frame, guarded)
		local inherited = frame:GetScript("OnKeyDown")
		frame:SetScript("OnKeyDown", function(_, key)
			if not chooser.policy.ready(frame) or (self.API.IsPartyQuestKeyboardInputBlocked and self.API.IsPartyQuestKeyboardInputBlocked(frame)) then return end
			frame:SetPropagateKeyboardInput(true)
			if key == "ESCAPE" then if inherited then inherited(frame, key) end; return end
			if chooser:Navigate(frame, key) then
				frame:SetPropagateKeyboardInput(false)
				return
			elseif key == "PAGEUP" or key == "PAGEDOWN" then
				Scroll((frame.scrollOffset or 0) + (key == "PAGEUP" and -1 or 1) * frame.scroll:GetHeight() * 0.8)
			elseif key == "SPACE" then
				if not self:IsWelcomeSetupPending() then frame.future:SetChecked(not frame.future:GetChecked()) end
			elseif key == "ENTER" or key == "NUMPADENTER" then frame.apply:Click()
			else return end
			frame:SetPropagateKeyboardInput(false)
		end)
		frame:HookScript("OnHide", function()
			if self:IsWelcomeSetupPending() and not self.isLoggingOut then self:InitializePresetWelcome(true) end
		end)
		self:ConfigureWindowController(frame, { theme = frame.LayoutManagedWindow,
			dismiss = function(reason)
				if self:IsWelcomeSetupPending() and reason ~= "hide" and reason ~= "combat" then self:ClosePresetWindow() end
			end,
		})
	end
	local first = chooser:Begin(frame, self.db.profile)
	frame.scrollOffset = 0
	frame.future:SetChecked(first)
	frame.future:SetEnabled(not first)
	frame.apply:SetText(first and L("Start questing") or L("Apply preset"))
	frame:LayoutManagedWindow(); frame:Show(); frame:Raise()
	if self:IsNativeGamepadMode() then self:MarkGamepadContainer(frame.content) end
	self:PresentStandardGamepadWindow(frame, "welcome", function() self:ClosePresetWindow() end,
		frame.cards[1], frame.scroll, self:IsWelcomeSetupPending() and "automatic" or "user")
	return true
end
function QT:InitializePresetWelcome(deferred)
	if not self:IsWelcomeSetupPending() then return false end
	local ticket = rawget(self, "accountIntro")
	if ticket and ticket.player then return true end
	local wake = rawget(self, "presetWakeFrame")
	if not wake then wake = self:CreateReleaseNotesWakeFrame(); self.presetWakeFrame = wake end
	local chooser = self:GetPresetChooser()
	local elapsed = 0
	local function Try()
		if not self:IsWelcomeSetupPending() then
			wake:SetScript("OnUpdate", nil); wake:UnregisterAllEvents(); return
		end
		if self.isLoggingOut or not self.hasLoggedIn then return end
		local intro = rawget(self, "accountIntro")
		if intro and intro.player then return end
		if intro and not intro.attempted then
			if self:IsWorkBlocked("foreign_frame_mutation") or not self:CanPresentReleaseNotes() then return end
			if not rawget(self, "presetWindow") and self:PlayAccountIntro(intro) then
				wake:SetScript("OnUpdate", nil)
				return
			end
		end
		local ok, result = pcall(chooser.Welcome, chooser, rawget(self, "presetWindow"))
		if not ok or result or not self:IsWelcomeSetupPending() then
			wake:SetScript("OnUpdate", nil); wake:UnregisterAllEvents()
			if not ok then self:RecordDiagnosticError("welcome", result) end
		end
	end
	wake:SetScript("OnEvent", function(_, event)
		local intro = rawget(self, "accountIntro")
		if event == "PLAYER_LOGOUT" or (intro and event == "PLAYER_LEAVING_WORLD") then
			if intro then intro:Close() end
			wake:SetScript("OnUpdate", nil)
			wake:UnregisterAllEvents()
		elseif intro and intro.player then
			if event == "PLAYER_REGEN_DISABLED" or self:IsRuntimeRestricted() then intro:Close() end
		elseif event ~= "PLAYER_REGEN_DISABLED" and event ~= "PLAYER_LEAVING_WORLD" then Try() end
	end)
	for _, event in ipairs({"PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED",
		"PLAYER_REGEN_DISABLED", "PLAYER_LEAVING_WORLD", "PLAYER_LOGOUT"}) do pcall(wake.RegisterEvent, wake, event) end
	wake:SetScript("OnUpdate", function(_, dt) elapsed = elapsed + dt; if elapsed >= 0.5 then elapsed = 0; Try() end end)
	if not deferred then Try() end
	return true
end

-- Companion addons can defer their own setup without reading QT's profile
-- or holding a reference to the welcome dialog.
function QT:IsPresetSetupActive()
	if self:IsWelcomeSetupPending() then return true end
	local frame = rawget(self, "presetWindow")
	return frame ~= nil and self.LibChev.CanMutateOwnedRegion(frame) and frame:IsShown()
end
