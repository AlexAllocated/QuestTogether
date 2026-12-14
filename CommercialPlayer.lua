local Addon = _G.QuestTogether
local L = Addon.Translate
local film = Addon.newsCommercialFilm
local volumeStep = 100 / Addon.newsCommercialAudio.levels
local atlas = "Interface\\AddOns\\QuestTogether\\Media\\LoginAnnouncements\\PlayerChromeWide.blp"
local rim, header, footer, actionRow = 10, 28, 39, 52
local trackLeft, trackRight = 88, 254

local function crop(addon, texture, left, top, right, bottom)
	addon:CallOwnedUI(texture, "SetTexCoord", left / 256, right / 256, top / 256, bottom / 256)
end

local function art(addon, parent, layer, left, top, right, bottom)
	local texture = addon:CallOwnedUI(parent, "CreateTexture", nil, layer)
	addon:CallOwnedUI(texture, "SetTexture", atlas)
	crop(addon, texture, left, top, right, bottom)
	return texture
end

local function solid(addon, parent, layer, r, g, b, a)
	local texture = addon:CallOwnedUI(parent, "CreateTexture", nil, layer)
	addon:CallOwnedUI(texture, "SetColorTexture", r, g, b, a)
	return texture
end

local function glyph(addon, button, cell)
	if button.cell ~= cell then
		button.cell = cell
		crop(addon, button.glyph, cell, 117, cell + 24, 141)
	end
end

local function hint(addon, shell, control, title)
	local function show()
		if not addon:CanMutateOwnedUI(shell) then return end
		local label = title()
		addon:CallOwnedUI(shell.hintText, "SetText", label)
		local width = addon:SafeToNumber(addon:CallOwnedUI(shell.hintText, "GetStringWidth")) or 48
		addon:CallOwnedUI(shell.hint, "SetSize", width + 16, 22)
		addon:CallOwnedUI(shell.hint, "ClearAllPoints")
		if control == shell.close then
			addon:CallOwnedUI(shell.hint, "SetPoint", "TOPRIGHT", control, "BOTTOMRIGHT", 0, -2)
		elseif control == shell.mute or control == shell.volume or control == shell.subtitles then
			addon:CallOwnedUI(shell.hint, "SetPoint", "BOTTOMRIGHT", control, "TOPRIGHT", 0, 3)
		else
			addon:CallOwnedUI(shell.hint, "SetPoint", "BOTTOMLEFT", control, "TOPLEFT", 0, 3)
		end
		shell.hintOwner = control
		addon:CallOwnedUI(shell.hint, "Show")
	end
	addon:CallOwnedUI(control, "SetScript", "OnEnter", show)
	addon:CallOwnedUI(control, "SetScript", "OnLeave", function()
		if shell.hintOwner == control and addon:CanMutateOwnedUI(shell.hint, true) then
			shell.hintOwner = nil
			shell.hint:Hide()
		end
	end)
	control.refreshHint = show
end

local function button(addon, frame, shell, cell, molded, width, height, action, dismiss, parent)
	local control = addon:CreateOwnedUIFrame(addon.CreateReleaseNotesUIFrame, "Button", parent or shell.transport)
	addon:CallOwnedUI(control, "SetSize", width, height)
	local wide = molded == "footer"
	local normalY, pressedY, faceWidth = wide and 40 or 2, wide and 74 or 2, wide and 86 or 33
	if molded then
		for _, face in ipairs({{"SetNormalTexture", 168, normalY}, {"SetPushedTexture", wide and 168 or 208, pressedY}}) do
			local texture = art(addon, control, "BACKGROUND", face[2], face[3], face[2] + faceWidth, face[3] + 30)
			addon:CallOwnedUI(texture, "SetAllPoints", control)
			addon:CallOwnedUI(control, face[1], texture)
		end
	end
	local hover = art(addon, control, "ARTWORK", 168, normalY, 168 + faceWidth, normalY + 30)
	addon:CallOwnedUI(hover, "SetAllPoints", control)
	addon:CallOwnedUI(hover, "SetAlpha", .33)
	addon:CallOwnedUI(control, "SetHighlightTexture", hover, "ADD")
	if cell then
		control.glyph = art(addon, control, "OVERLAY", cell, 117, cell + 24, 141)
		addon:CallOwnedUI(control.glyph, "SetSize", 20, 20)
		addon:CallOwnedUI(control.glyph, "SetPoint", "CENTER", control, "CENTER", 0, 0)
	end
	addon:CallOwnedUI(control, "SetScript", "OnClick", function()
		if addon:CanMutateOwnedUI(frame, dismiss) and addon:CanMutateOwnedUI(control, dismiss) then
			action()
			if shell.hintOwner == control then control.refreshHint() end
		end
	end)
	addon:GuardGamepadWindowActions(frame, {control})
	return control
end

-- The wide mold has a 72-pixel face inside the 86-pixel texture.
local function footerWidth(textWidth)
	return math.max(90, math.ceil((textWidth + 10) * 86 / 72))
end

local function footerButton(addon, frame, shell, text, action, dismiss)
	local control = button(addon, frame, shell, nil, "footer", 90, 30, action, dismiss, shell)
	control.label = addon:CallOwnedUI(control, "CreateFontString", nil, "OVERLAY", "GameFontHighlight")
	addon:CallOwnedUI(control.label, "SetPoint", "CENTER", control, "CENTER", 0, 1)
	addon:CallOwnedUI(control.label, "SetTextColor", 1, .92, .77)
	addon:CallOwnedUI(control.label, "SetWordWrap", false)
	addon:CallOwnedUI(control.label, "SetText", text)
	local textWidth = addon:SafeToNumber(addon:CallOwnedUI(control.label, "GetStringWidth")) or 60
	addon:CallOwnedUI(control, "SetWidth", footerWidth(textWidth))
	return control
end

function Addon:CreateCommercialPlayer(frame)
	local shell = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Frame", frame)
	self:CallOwnedUI(shell, "SetAllPoints", frame)
	shell.slices, shell.scores = {}, {}
	local x, y = {0, 10, 150, 160}, {0, 28, 65, 104}
	for row = 1, 3 do
		for col = 1, 3 do
			shell.slices[#shell.slices + 1] = art(self, shell, "BACKGROUND", x[col], y[row], x[col+1], y[row+1])
		end
	end
	local cuff = art(self, shell, "BORDER", 0, 158, 60, 183)
	self:CallOwnedUI(cuff, "SetSize", 60, 25)
	self:CallOwnedUI(cuff, "SetPoint", "TOPLEFT", shell, "TOPLEFT", 2, -2)
	shell.caption = self:CallOwnedUI(shell, "CreateFontString", nil, "OVERLAY", "GameFontNormal")
	self:CallOwnedUI(shell.caption, "SetText", L("From the author of QuestTogether"))
	self:CallOwnedUI(shell.caption, "SetTextColor", 1, .89, .73)
	self:CallOwnedUI(shell.caption, "SetWordWrap", false)
	self:CallOwnedUI(shell.caption, "SetPoint", "TOP", shell, "TOP", 0, -7)
	shell.captionWidth = self:SafeToNumber(self:CallOwnedUI(shell.caption, "GetStringWidth")) or 220
	local grip = art(self, shell, "OVERLAY", 150, 117, 174, 141)
	shell.gripArt = grip
	self:CallOwnedUI(grip, "SetSize", 20, 20)
	self:CallOwnedUI(grip, "SetPoint", "BOTTOMRIGHT", shell, "BOTTOMRIGHT", -4, 4)

	local stage = self:CreateNewsCommercial(shell)
	self:CallOwnedUI(stage, "SetPoint", "CENTER", shell, "CENTER", 0, (footer - header) / 2)
	frame.commercialChrome, frame.commercialStage = shell, stage
	shell.transport = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Frame", shell)
	self:CallOwnedUI(shell.transport, "SetAllPoints", shell)
	self:CallOwnedUI(shell.transport, "Hide")
	shell.poster = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Frame", shell)
	self:CallOwnedUI(shell.poster, "SetAllPoints", stage)
	self:CallOwnedUI(shell.poster, "SetFrameLevel", stage.pictureTop + 2)
	local shade = solid(self, shell.poster, "BACKGROUND", .095, .044, .044, .08)
	self:CallOwnedUI(shade, "SetAllPoints", shell.poster)
	shell.launch = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Button", shell.poster)
	self:CallOwnedUI(shell.launch, "SetPoint", "CENTER", shell.poster, "CENTER", 0, 0)
	for _, face in ipairs({{"SetNormalTexture", 0}, {"SetPushedTexture", 72}, {"SetHighlightTexture", 0}}) do
		local texture = art(self, shell.launch, "ARTWORK", face[2], 186, face[2] + 68, 254)
		self:CallOwnedUI(texture, "SetAllPoints", shell.launch)
		if face[1] == "SetHighlightTexture" then
			self:CallOwnedUI(texture, "SetAlpha", .23)
			self:CallOwnedUI(shell.launch, face[1], texture, "ADD")
		else
			self:CallOwnedUI(shell.launch, face[1], texture)
		end
	end
	self:CallOwnedUI(shell.launch, "SetScript", "OnClick", function()
		if self:CanMutateOwnedUI(shell.launch) and shell.showPoster and self:SetCommercialPoster(frame, false) then
			self:PlayNewsCommercial(stage)
		end
	end)
	self:GuardGamepadWindowActions(frame, {shell.launch})
	local function dismiss() self:DismissManagedWindow(frame) end
	shell.close = button(self, frame, shell, 125, true, 29, 25, dismiss, true, shell)
	self:CallOwnedUI(shell.close, "SetPoint", "TOPRIGHT", shell, "TOPRIGHT", -6, -2)
	shell.okay = footerButton(self, frame, shell, L("Okay"), dismiss, true)
	self:CallOwnedUI(shell.okay, "SetPoint", "BOTTOMRIGHT", shell, "BOTTOMRIGHT", -25, 15)
	shell.projectLink = footerButton(self, frame, shell, "", function()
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
	self:CallOwnedUI(checkbox.Label, "SetTextColor", .98, .88, .74)
	shell.optOutLabelWidth = self:SafeToNumber(self:CallOwnedUI(checkbox.Label, "GetStringWidth")) or 200
	self:CallOwnedUI(checkbox, "SetScript", "OnClick", function()
		if self:CanMutateOwnedUI(checkbox) then self:SetSelfPromotionsHidden(self:CallOwnedUI(checkbox, "GetChecked")) end
	end)
	self:GuardGamepadWindowActions(frame, {checkbox})
	local rule = solid(self, shell.transport, "BORDER", .70, .45, .27, .48)
	self:CallOwnedUI(rule, "SetPoint", "BOTTOMLEFT", shell, "BOTTOMLEFT", 13, actionRow + 2)
	self:CallOwnedUI(rule, "SetPoint", "BOTTOMRIGHT", shell, "BOTTOMRIGHT", -13, actionRow + 2)
	self:CallOwnedUI(rule, "SetHeight", 1)
	shell.play = button(self, frame, shell, 0, true, 35, 30, function() self:ToggleNewsCommercialPlayback(stage) end)
	self:CallOwnedUI(shell.play, "SetPoint", "BOTTOMLEFT", shell, "BOTTOMLEFT", 12, actionRow + 5)
	shell.replay = button(self, frame, shell, 50, false, 30, 28, function() self:PlayNewsCommercial(stage) end)
	self:CallOwnedUI(shell.replay, "SetPoint", "BOTTOMLEFT", shell, "BOTTOMLEFT", 51, actionRow + 6)
	shell.mute = button(self, frame, shell, 75, false, 30, 28, function() self:ToggleNewsCommercialMute(stage) end)
	local subtitles = button(self, frame, shell, nil, true, 32, 26, function()
		self:SetNewsCommercialSubtitles(stage, not stage.subtitlesEnabled)
	end)
	shell.subtitles = subtitles
	self:CallOwnedUI(subtitles, "SetPoint", "RIGHT", shell.mute, "LEFT", -3, 0)
	local cc = self:CallOwnedUI(subtitles, "CreateFontString", nil, "OVERLAY", "GameFontHighlightSmall")
	self:CallOwnedUI(cc, "SetPoint", "CENTER", subtitles, "CENTER", 0, 1)
	self:CallOwnedUI(cc, "SetText", "CC")
	local ccUnderline = solid(self, subtitles, "OVERLAY", 1, .82, .48, 1)
	self:CallOwnedUI(ccUnderline, "SetSize", 16, 2)
	self:CallOwnedUI(ccUnderline, "SetPoint", "BOTTOM", subtitles, "BOTTOM", 0, 5)
	shell.time = self:CallOwnedUI(shell.transport, "CreateFontString", nil, "OVERLAY", "GameFontHighlightSmall")
	self:CallOwnedUI(shell.time, "SetPoint", "RIGHT", subtitles, "LEFT", -8, 0)
	self:CallOwnedUI(shell.time, "SetTextColor", .99, .88, .70)

	local function audioSlider(maximum, step)
		local control = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Slider", shell.transport)
		self:CallOwnedUI(control, "EnableMouse", true)
		self:CallOwnedUI(control, "SetOrientation", "HORIZONTAL")
		self:CallOwnedUI(control, "SetHeight", 24)
		self:CallOwnedUI(control, "SetMinMaxValues", 0, maximum)
		self:CallOwnedUI(control, "SetValueStep", step)
		local track = solid(self, control, "BACKGROUND", .12, .06, .047, 1)
		self:CallOwnedUI(track, "SetPoint", "LEFT", control, "LEFT", 7, 0)
		self:CallOwnedUI(track, "SetPoint", "RIGHT", control, "RIGHT", -7, 0)
		self:CallOwnedUI(track, "SetHeight", 5)
		local thumb = art(self, control, "OVERLAY", 98, 157, 114, 173)
		self:CallOwnedUI(thumb, "SetSize", 16, 16)
		self:CallOwnedUI(control, "SetThumbTexture", thumb)
		return control, track
	end
	local volume = audioSlider(100, volumeStep)
	shell.volume = volume
	self:CallOwnedUI(volume, "SetObeyStepOnDrag", true)
	self:CallOwnedUI(volume, "SetWidth", 70)
	self:CallOwnedUI(volume, "SetPoint", "BOTTOMRIGHT", shell, "BOTTOMRIGHT", -18, actionRow + 8)
	self:CallOwnedUI(shell.mute, "SetPoint", "RIGHT", volume, "LEFT", -2, 0)
	self:CallOwnedUI(volume, "SetScript", "OnValueChanged", function(_, value, userInput)
		if userInput == false or shell.syncing or not self:CanMutateOwnedUI(stage) then return end
		self:SetNewsCommercialVolume(stage, value)
		if shell.hintOwner == volume then volume.refreshHint() end
	end)
	local slider, track = audioSlider(stage.duration, .05)
	shell.slider = slider
	self:CallOwnedUI(slider, "SetPoint", "BOTTOMLEFT", shell, "BOTTOMLEFT", trackLeft, actionRow + 8)
	shell.progress = solid(self, slider, "BORDER", .88, .61, .32, 1)
	self:CallOwnedUI(shell.progress, "SetPoint", "LEFT", track, "LEFT", 0, 0)
	self:CallOwnedUI(shell.progress, "SetHeight", 3)
	self:CallOwnedUI(slider, "SetScript", "OnValueChanged", function(_, value, userInput)
		if userInput == false or shell.syncing or not self:CanMutateOwnedUI(stage) then return end
		local seconds = self:SafeToNumber(value)
		if seconds then self:SeekNewsCommercial(stage, seconds) end
	end)
	for event, active in pairs({OnMouseDown = true, OnMouseUp = false}) do
		self:CallOwnedUI(slider, "SetScript", event, function(_, mouse)
			if mouse == "LeftButton" and self:CanMutateOwnedUI(stage) then
				self:SetNewsCommercialScrubbing(stage, active)
			end
		end)
	end
	shell.hint = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Frame", shell)
	self:CallOwnedUI(shell.hint, "SetFrameLevel", stage.pictureTop + 4)
	local paper = solid(self, shell.hint, "BACKGROUND", .17, .09, .075, .98)
	self:CallOwnedUI(paper, "SetAllPoints", shell.hint)
	shell.hintText = self:CallOwnedUI(shell.hint, "CreateFontString", nil, "OVERLAY", "GameFontHighlightSmall")
	self:CallOwnedUI(shell.hintText, "SetPoint", "CENTER", shell.hint)
	self:CallOwnedUI(shell.hint, "Hide")
	hint(self, shell, shell.play, function() return stage.playing and L("Pause") or L("Play") end)
	hint(self, shell, shell.replay, function() return L("Replay") end)
	hint(self, shell, shell.mute, function() return stage.muted and L("Unmute") or L("Mute") end)
	hint(self, shell, subtitles, function() return stage.subtitlesEnabled and L("Hide subtitles") or L("Show subtitles") end)
	hint(self, shell, shell.close, function() return L("Close") end)
	hint(self, shell, slider, function() return L("Seek") end)
	hint(self, shell, volume, function() return L("Volume") .. "  " .. stage.volume .. "%" end)
	self:CallOwnedUI(shell, "SetScript", "OnHide", function()
		shell.hintOwner = nil
		if self:CanMutateOwnedUI(shell.hint, true) then shell.hint:Hide() end
	end)
	stage.syncControls = function()
		glyph(self, shell.play, stage.playing and 25 or 0)
		glyph(self, shell.mute, stage.muted and 100 or 75)
		if shell.lastSubtitles ~= stage.subtitlesEnabled then
			shell.lastSubtitles = stage.subtitlesEnabled
			self:CallOwnedUI(ccUnderline, stage.subtitlesEnabled and "Show" or "Hide")
		end
		if shell.lastVolume ~= stage.volume then
			shell.lastVolume, shell.syncing = stage.volume, true
			self:CallOwnedUI(volume, "SetValue", stage.volume)
			shell.syncing = false
		end
		if shell.lastPosition == stage.position then return end
		shell.lastPosition = stage.position
		shell.syncing = true
		self:CallOwnedUI(slider, "SetValue", stage.position)
		shell.syncing = false
		local fraction = stage.position / stage.duration
		self:CallOwnedUI(shell.progress, "SetWidth", math.max(.01, (shell.trackWidth or 1) * fraction))
		local second = math.floor(stage.position)
		if shell.lastSecond ~= second then
			shell.lastSecond = second
			self:CallOwnedUI(shell.time, "SetText", string.format("0:%02d  /  0:%02d", second, math.floor(stage.duration)))
		end
	end
end

function Addon:SetCommercialPoster(frame, visible)
	local shell = frame.commercialChrome
	if visible then
		self:CallOwnedUI(shell.optOut, "SetChecked", self:AreSelfPromotionsHidden())
		self:CallOwnedUI(shell.optOut, "SetEnabled", self.db ~= nil and type(self.db.global) == "table")
	end
	if shell.showPoster == visible then return true end
	local show = visible and shell.poster or shell.transport
	local hide = visible and shell.transport or shell.poster
	self:CallOwnedUI(show, "Show")
	if self:IsGamepadWindowRegistered(frame) and not self:PrepareGamepadControlHide(hide, visible and shell.launch or shell.play) then
		self:CallOwnedUI(show, "Hide")
		return false
	end
	shell.showPoster, shell.hintOwner = visible, nil
	self:CallOwnedUI(shell.hint, "Hide")
	self:CallOwnedUI(hide, "Hide")
	if frame.LayoutManagedWindow and not frame.rendering then
		frame.LayoutManagedWindow()
	elseif shell.widthFit and shell.heightFit then
		self:FitCommercialPlayer(frame, shell.widthFit, shell.heightFit)
	end
	if self:IsGamepadWindowRegistered(frame) then
		self:ConfigureStandardGamepadWindow(frame, "release_notes", nil, visible and shell.launch or shell.play, nil)
		self:RefreshGamepadNavigation(frame)
	end
	return true
end

function Addon:FitCommercialPlayer(frame, width, height)
	local shell, stage = frame.commercialChrome, frame.commercialStage
	if shell.widthFit == width and shell.heightFit == height and shell.fittedPoster == shell.showPoster and shell.fittedPage == frame.notes then return end
	shell.widthFit, shell.heightFit, shell.fittedPoster = width, height, shell.showPoster
	shell.fittedPage = frame.notes
	local page = frame.notes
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
	local lowerRim = actionRow + (shell.showPoster and rim or footer)
	local x = {0, rim, width - rim, width}
	local y = {0, header, height - lowerRim, height}
	for row = 1, 3 do
		for col = 1, 3 do
			local texture = shell.slices[(row - 1) * 3 + col]
			self:CallOwnedUI(texture, "SetPoint", "TOPLEFT", shell, "TOPLEFT", x[col], -y[row])
			self:CallOwnedUI(texture, "SetSize", math.max(1, x[col+1] - x[col]), math.max(1, y[row+1] - y[row]))
		end
	end
	local scores = math.max(0, math.floor((width - 105) / 56))
	for i = 1, scores do
		local score = shell.scores[i]
		if not score then
			score = art(self, shell, "BORDER", 75, 158, 83, 182)
			shell.scores[i] = score
			self:CallOwnedUI(score, "SetSize", 8, 24)
		end
		local seamX = 51 + i * (width - 94) / (scores + 1)
		self:CallOwnedUI(score, "SetPoint", "TOPLEFT", shell, "TOPLEFT", seamX, -2)
		local clearsTitle = math.abs(seamX + 4 - width / 2) > shell.captionWidth / 2 + 12
		self:CallOwnedUI(score, clearsTitle and "Show" or "Hide")
	end
	for i = scores + 1, #shell.scores do self:CallOwnedUI(shell.scores[i], "Hide") end
	local sliderWidth = math.max(16, width - trackLeft - trackRight)
	self:CallOwnedUI(shell.slider, "SetWidth", sliderWidth)
	shell.trackWidth, shell.lastPosition = sliderWidth - 14, nil
	stage.syncControls()
	local scale = math.min((width - rim * 2) / film.width, (height - header - lowerRim) / film.height)
	local gripSize = shell.showPoster and 11 or 20
	local gripInset = shell.showPoster and 2 or 4
	self:CallOwnedUI(shell.gripArt, "SetSize", gripSize, gripSize)
	self:CallOwnedUI(shell.gripArt, "SetPoint", "BOTTOMRIGHT", shell, "BOTTOMRIGHT", -gripInset, gripInset)
	self:CallOwnedUI(stage, "SetPoint", "CENTER", shell, "CENTER", 0, (lowerRim - header) / 2)
	local medallion = math.min(118, math.max(72, film.height * scale * .21))
	self:CallOwnedUI(shell.launch, "SetSize", medallion, medallion)
	if scale > 0 then
		self:CallOwnedUI(stage, "SetSize", film.width * scale, film.height * scale)
		self:CallOwnedUI(stage.canvas, "SetScale", scale)
	end
end

function Addon:GetCommercialDefaultWidth(maxHeight, poster, preferredWidth)
	local trim = header + (poster and rim or footer) + actionRow
	return math.min(preferredWidth or 960, (maxHeight - trim) * film.width / film.height + 2 * rim)
end

function Addon:GetCommercialDefaultHeight(width, poster)
	return (width - 2 * rim) * film.height / film.width + header + (poster and rim or footer) + actionRow
end
