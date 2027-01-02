local Addon = _G.QuestTogether
local L = Addon.Translate
local film = Addon.newsCommercialFilm
local footerHeight = 52

-- QuestTogether's gold trim is shared by the portfolio and release films.
Addon.LibChev.SetVideoSkin({
	frame = {.11, .13, .16}, button = {.26, .28, .32}, text = {.99, .97, .91},
	muted = {.86, .84, .78}, accent = {1, .82, .34}, track = {.39, .37, .32},
})

local dimensions = Addon.LibChev.NewVideoPlayer({width = film.width, height = film.height, footerHeight = footerHeight})

-- Promotion actions and persistence belong to QT. LibChev supplies the shell,
-- button styling, picture geometry, hints and all playback controls.
local function makeFooter(self, frame, shell, button)
	local function dismiss() self:DismissManagedWindow(frame) end
	shell.okay = button(L("Okay"), dismiss, true)
	self:CallOwnedUI(shell.okay, "SetPoint", "BOTTOMRIGHT", shell, "BOTTOMRIGHT", -25, 15)
	shell.projectLink = button("", function()
		local page = frame.notes
		if page and page.commercial and page.url then self:ShowCopyLinkDialog(page.url, page.title) end
	end)
	self:CallOwnedUI(shell.projectLink, "SetPoint", "RIGHT", shell.okay, "LEFT", -10, 0)
	local checkbox = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "CheckButton", shell, "MinimalCheckboxTemplate")
	shell.optOut = checkbox
	self:CallOwnedUI(checkbox, "SetSize", 21, 21)
	self:CallOwnedUI(checkbox, "SetPoint", "BOTTOMLEFT", shell, "BOTTOMLEFT", 16, 19)
	checkbox.Label = self:CallOwnedUI(checkbox, "CreateFontString", nil, "OVERLAY", "GameFontHighlight")
	self:CallOwnedUI(checkbox.Label, "SetPoint", "LEFT", checkbox, "RIGHT", 7, 0)
	self:CallOwnedUI(checkbox.Label, "SetText", L("Do not show self-promotions"))
	self.LibChev.BindVideoColor(checkbox.Label, "text", "SetTextColor", self)
	shell.optOutLabelWidth = self:SafeToNumber(self:CallOwnedUI(checkbox.Label, "GetStringWidth")) or 200
	self:CallOwnedUI(checkbox, "SetScript", "OnClick", function()
		if self:CanMutateOwnedUI(checkbox) then self:SetSelfPromotionsHidden(self:CallOwnedUI(checkbox, "GetChecked")) end
	end)
	self:GuardGamepadWindowActions(frame, {checkbox})
end

local function fitFooter(self, shell, page, width, footerWidth)
	local footerSpace = width - 16 - 21 - 7 - 25 - self:CallOwnedUI(shell.okay, "GetWidth") - 10
	if page and page.url and page.linkLabel then
		self:CallOwnedUI(shell.projectLink.label, "SetText", page.linkLabel)
		local linkWidth = footerWidth(self:CallOwnedUI(shell.projectLink.label, "GetStringWidth"))
		if page.compactLinkLabel and linkWidth + shell.optOutLabelWidth + 12 > footerSpace then
			self:CallOwnedUI(shell.projectLink.label, "SetText", page.compactLinkLabel)
			linkWidth = footerWidth(self:CallOwnedUI(shell.projectLink.label, "GetStringWidth"))
		end
		self:CallOwnedUI(shell.projectLink, "SetWidth", linkWidth)
		self:CallOwnedUI(shell.projectLink, "Show")
		footerSpace = footerSpace - linkWidth - 12
	else
		self:CallOwnedUI(shell.projectLink, "Hide")
	end
	local labelWidth = math.min(shell.optOutLabelWidth + 1, math.max(1, footerSpace))
	self:CallOwnedUI(shell.optOut.Label, "SetWidth", labelWidth)
	self:CallOwnedUI(shell.optOut, "SetHitRectInsets", -2, -labelWidth - 8, -3, -3)
end

function Addon:CreateCommercialPlayer(frame)
	local player = self:NewCommercialPlayback({
		title = L("From the author of QuestTogether"),
		translate = L,
		poster = true,
		footerHeight = footerHeight,
		page = function() return frame.notes end,
		dismiss = function() self:DismissManagedWindow(frame) end,
		guard = function(_, control) self:GuardGamepadWindowActions(frame, {control}) end,
		makeFooter = function(...) makeFooter(self, ...) end,
		fitFooter = function(...) fitFooter(self, ...) end,
		onPoster = function(shell)
			self:CallOwnedUI(shell.optOut, "SetChecked", self:AreSelfPromotionsHidden())
			self:CallOwnedUI(shell.optOut, "SetEnabled", self.db ~= nil and type(self.db.global) == "table")
		end,
		beforeHide = function(hide, focus)
			return not self:IsGamepadWindowRegistered(frame) or self:PrepareGamepadControlHide(hide, focus)
		end,
		onSwitch = function(_, focus)
			if frame.LayoutManagedWindow and not frame.rendering then frame.LayoutManagedWindow() end
			if self:IsGamepadWindowRegistered(frame) then
				self:ConfigureStandardGamepadWindow(frame, "release_notes", nil, focus, nil)
				self:RefreshGamepadNavigation(frame)
			end
		end,
	})
	frame.commercialChrome, frame.commercialStage = player:Build(frame)
end

function Addon:SetCommercialPoster(frame, visible)
	return frame.commercialStage.videoPlayer:Poster(visible)
end

function Addon:FitCommercialPlayer(frame, width, height)
	frame.commercialStage.videoPlayer:Fit(width, height)
end

function Addon:GetCommercialDefaultWidth(...)
	return dimensions:DefaultWidth(...)
end

function Addon:GetCommercialDefaultHeight(...)
	return dimensions:DefaultHeight(...)
end
