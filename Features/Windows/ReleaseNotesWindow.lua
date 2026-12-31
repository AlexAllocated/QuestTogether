local L = _G.QuestTogether.Translate
local QuestTogether = _G.QuestTogether
local LibChev = QuestTogether.LibChev
local LOGO = "Interface\\AddOns\\QuestTogether\\Media\\QuestTogetherIcon"
local HEADER_HEIGHT, FOOTER_HEIGHT = 48, 40
local ACTION_BOTTOM = QuestTogether.WINDOW_ACTION_BOTTOM
local CONTENT_TOP, CONTENT_BOTTOM = 108, ACTION_BOTTOM + 24 + 16

-- These factories are addon-owned seams. Tests supply private frames instead
-- of replacing CreateFrame, UIParent, or any shared Blizzard state.
function QuestTogether:GetReleaseNotesUIParent()
	return UIParent
end

function QuestTogether:CreateReleaseNotesUIFrame(...)
	return CreateFrame(...)
end

local function Guard(addon, region)
	return addon:CanMutateOwnedUI(region)
end
local function Call(addon, region, method, ...)
	return addon:CallOwnedUI(region, method, ...)
end

local function ParentDimension(addon, parent, methodName)
	local method = addon:GetAccessibleFrameMember(parent, methodName)
	if type(method) ~= "function" then
		return nil
	end
	local ok, value = pcall(method, parent)
	value = ok and addon:SafeToNumber(value) or nil
	return value and value > 0 and value or nil
end

local function New(addon, kind, parent, template)
	return addon:CreateOwnedUIFrame(addon.CreateReleaseNotesUIFrame, kind, parent, template)
end

local function Texture(addon, parent, template, layer, width, height)
	local texture = Call(addon, parent, "CreateTexture", nil, layer or "BORDER", template)
	Call(addon, texture, "ClearAllPoints")
	if width then
		Call(addon, texture, "SetSize", width, height)
	end
	return texture
end

local function Label(addon, parent, font)
	local label = Call(addon, parent, "CreateFontString", nil, "OVERLAY", font or "GameFontHighlight")
	Call(addon, label, "SetJustifyH", "LEFT")
	Call(addon, label, "SetJustifyV", "TOP")
	Call(addon, label, "SetWordWrap", true)
	return label
end

local function Script(addon, frame, region, event, callback)
	Call(addon, region, "SetScript", event, function(_, ...)
		-- Ignore the callback's self; only captured addon-owned objects are used.
		if Guard(addon, frame) and Guard(addon, region) then
			pcall(callback, ...)
		end
	end)
	if event == "OnClick" and addon.GuardGamepadWindowActions then
		addon:GuardGamepadWindowActions(frame, { region })
	end
end

local function PrepareControlChange(addon, frame, control, fallback)
	if not addon.IsGamepadWindowRegistered or not addon:IsGamepadWindowRegistered(frame) then return end
	if not fallback and frame.notes and frame.notes.announcement then
		fallback = frame.notes.commercial and frame.commercialChrome.close or frame.close
	end
	if not addon:PrepareGamepadControlHide(control, fallback or frame.navigation[3] or frame.close) then
		error("release_notes_control_change_unavailable", 0)
	end
end

local function Button(addon, frame, parent, text, callback, arrow, jump)
	local button = New(addon, "Button", parent, not arrow and "UIPanelButtonTemplate" or nil)
	if arrow then
		-- These four history arrows include first/last jump markers. There is no
		-- matching native template; retain aligned Blizzard spellbook artwork.
		for _, method in ipairs({ "SetNormalTexture", "SetPushedTexture", "SetHighlightTexture", "SetDisabledTexture" }) do
			local texture = Texture(addon, button, nil, "ARTWORK")
			Call(addon, texture, "SetTexture", "Interface\\Buttons\\UI-SpellbookIcon-" .. arrow .. "-Up")
			if method == "SetPushedTexture" then
				Call(addon, texture, "SetVertexColor", 0.7, 0.7, 0.7, 1)
			elseif method == "SetHighlightTexture" then
				Call(addon, texture, "SetBlendMode", "ADD")
				Call(addon, texture, "SetAlpha", 0.3)
			end
			Call(addon, texture, "SetAllPoints")
			Call(addon, button, method, texture)
		end
	end
	if jump then
		local bar = Texture(addon, button, nil, "OVERLAY", 2, 12)
		Call(addon, bar, "SetPoint", arrow == "PrevPage" and "LEFT" or "RIGHT", arrow == "PrevPage" and 9 or -9, 0)
		Call(addon, bar, "SetColorTexture", 1, 0.85, 0.55, 1)
	end
	if arrow then
		button.label = Label(addon, button, "GameFontNormalSmall")
		Call(addon, button.label, "SetPoint", "CENTER")
		Call(addon, button.label, "SetJustifyH", "CENTER")
		Call(addon, button.label, "SetText", "")
	else
		Call(addon, button, "SetText", text)
		button.label = Call(addon, button, "GetFontString")
	end
	if arrow then
		local tip = New(addon, "Frame", button)
		Call(addon, tip, "Hide")
		Call(addon, tip, "SetFrameStrata", "TOOLTIP")
		Call(addon, tip, "SetClampedToScreen", true)
		Call(addon, tip, "SetPoint", "TOP", button, "BOTTOM", 0, -4)
		local background = Texture(addon, tip, nil, "BACKGROUND")
		Call(addon, background, "SetAllPoints")
		Call(addon, background, "SetColorTexture", 0.04, 0.04, 0.04, 0.96)
		local label = Label(addon, tip, "GameFontHighlightSmall")
		Call(addon, label, "SetPoint", "CENTER")
		Call(addon, label, "SetText", text)
		local width = addon:SafeToNumber(Call(addon, label, "GetStringWidth")) or 100
		Call(addon, tip, "SetSize", math.ceil(width) + 20, 28)
		Script(addon, frame, button, "OnEnter", function()
			Call(addon, tip, "Show")
		end)
		local function HideTip()
			if LibChev.CanMutateOwnedRegion(tip) then
				tip:Hide()
			end
		end
		Call(addon, button, "SetScript", "OnLeave", HideTip)
		Call(addon, button, "SetScript", "OnHide", HideTip)
	end
	Script(addon, frame, button, "OnClick", callback)
	return button
end

local function UpdateAnimationPlayback(addon, frame, tour)
	if not tour or not tour.advance then return end
	local top, height = frame.scrollOffset or 0, frame.viewportHeight or 0
	local visibleHeight = math.min(top + height, tour.contentTop + tour.contentHeight) - math.max(top, tour.contentTop)
	local playing = height > 0 and visibleHeight >= math.min(height, tour.contentHeight) / 2
	if playing ~= tour.playing then
		tour.playing = playing
		if playing then
			Script(addon, frame, tour, "OnUpdate", tour.advance)
		else
			Call(addon, tour, "SetScript", "OnUpdate", nil)
		end
	end
end

local function SyncScroll(addon, frame, value)
	value = addon:SafeToNumber(value)
	if not value then
		return
	end
	value = math.max(0, math.min(frame.maximumScroll or 0, value))
	frame.scrollOffset = value
	UpdateAnimationPlayback(addon, frame, frame.announcementHero)
	UpdateAnimationPlayback(addon, frame, frame.announcementTour)
	addon:UpdateOwnedScrollBar(frame.scrollBar, value, frame.maximumScroll, frame.viewportHeight, 36)
	return value
end

local function SetScroll(addon, frame, value)
	value = SyncScroll(addon, frame, value)
	if value then
		Call(addon, frame.scroll, "SetVerticalScroll", value)
	end
end

local function CreateTipExample(addon, parent)
	local card = New(addon, "Frame", parent)
	Call(addon, card, "Hide")
	card.background = Texture(addon, card, nil, "BACKGROUND")
	Call(addon, card.background, "SetAllPoints")
	Call(addon, card.background, "SetColorTexture", 0.025, 0.025, 0.025, 0.94)
	local rule = Texture(addon, card, nil, "BORDER")
	Call(addon, rule, "SetPoint", "TOPLEFT")
	Call(addon, rule, "SetPoint", "BOTTOMLEFT")
	Call(addon, rule, "SetWidth", 3)
	Call(addon, rule, "SetColorTexture", 0.85, 0.65, 0.25, 1)
	card.label = Label(addon, card, "GameFontHighlight")
	Call(addon, card.label, "SetPoint", "TOPLEFT", 14, -14)
	-- The shared hint formatter supplies the text colors; retain a neutral base color
	-- and dark background in both parchment themes.
	Call(addon, card.label, "SetTextColor", 1, 1, 1, 1)
	return card
end

local function CreatePartnerExamples(addon, parent)
	local gallery = New(addon, "Frame", parent)
	Call(addon, gallery, "Hide")
	gallery.columns, gallery.themeLabels = {}, {}
	for index = 1, 2 do
		local column = New(addon, "Frame", gallery)
		gallery.columns[index] = column
		local heading = Label(addon, column, "GameFontNormalSmall")
		heading.themeRole = "heading"
		gallery.themeLabels[#gallery.themeLabels + 1] = heading
		Call(addon, heading, "SetPoint", "TOPLEFT")
		Call(addon, heading, "SetPoint", "TOPRIGHT")
		Call(addon, heading, "SetHeight", 32)
		Call(addon, heading, "SetJustifyH", "CENTER")
		Call(addon, heading, "SetText", index == 1 and L("QT player") or L("Looking for questing partners"))
		local logo = Texture(addon, column, nil, "ARTWORK", 32, 32)
		Call(addon, logo, "SetPoint", "TOP", column, "TOP", -28, -38)
		Call(addon, logo, "SetTexture", LOGO)
		if index == 2 then
			for layer = 1, 8 do
				local angle = (layer - 1) * math.pi / 4
				local glow = Texture(addon, column, nil, "BACKGROUND", 32, 32)
				Call(addon, glow, "SetPoint", "CENTER", logo, "CENTER", 4 * math.cos(angle), 4 * math.sin(angle))
				Call(addon, glow, "SetTexture", LOGO)
				Call(addon, glow, "SetVertexColor", 1, 0.78, 0.12, 0.9)
				Call(addon, glow, "SetBlendMode", "ADD")
			end
		end
		local function Circle(size, layer, r, g, b, alpha, additive)
			local circle = Texture(addon, column, nil, layer, size, size)
			Call(addon, circle, "SetPoint", "TOP", column, "TOP", 28, -54 + size / 2)
			Call(addon, circle, "SetColorTexture", r, g, b, alpha)
			if additive then
				Call(addon, circle, "SetBlendMode", "ADD")
			end
			local mask = Call(addon, column, "CreateMaskTexture")
			Call(addon, mask, "SetAllPoints", circle)
			Call(
				addon,
				mask,
				"SetTexture",
				"Interface\\CharacterFrame\\TempPortraitAlphaMask",
				"CLAMPTOBLACKADDITIVE",
				"CLAMPTOBLACKADDITIVE"
			)
			Call(addon, circle, "AddMaskTexture", mask)
		end
		if index == 1 then
			Circle(12, "BACKGROUND", 0, 0, 0, 1)
		else
			for layer = 1, 4 do
				Circle(16 - (layer - 1) * 2, "BACKGROUND", 1, 0.8, 0.15, 0.06 + layer * 0.07, true)
			end
		end
		Circle(9, "ARTWORK", 0.25, 0.78, 0.92, 1)
		for _, example in ipairs({ { -28, L("Logo") }, { 28, L("Map dot") } }) do
			local caption = Label(addon, column, "GameFontHighlightSmall")
			caption.themeRole = "body"
			gallery.themeLabels[#gallery.themeLabels + 1] = caption
			Call(addon, caption, "SetPoint", "TOP", column, "TOP", example[1], -80)
			Call(addon, caption, "SetText", example[2])
		end
	end
	return gallery
end

-- Slice the existing artwork so neither scroll roll nor its end caps stretch
-- with the body. All nine regions belong to this window.
local function CreateParchment(addon, frame)
	frame.parchmentPieces = {}
	local xs, ys = { 0, 32 / 1024, 992 / 1024, 1 }, { 0, 36 / 512, 476 / 512, 1 }
	for row = 1, 3 do
		for column = 1, 3 do
			local piece = Texture(addon, frame, nil, "BACKGROUND")
			frame.parchmentPieces[#frame.parchmentPieces + 1] = piece
			Call(addon, piece, "SetTexture", addon:GetScrollWindowTheme().texture)
			Call(addon, piece, "SetTexCoord", xs[column], xs[column + 1], ys[row], ys[row + 1])
			local left = column == 1 and 0 or 32
			local right = column == 3 and 0 or -32
			local top = row == 1 and 0 or -HEADER_HEIGHT
			local bottom = row == 3 and 0 or FOOTER_HEIGHT
			if column == 2 then
				Call(addon, piece, "SetPoint", "TOPLEFT", frame, "TOPLEFT", left, top)
				Call(addon, piece, "SetPoint", "BOTTOMRIGHT", frame, "BOTTOMRIGHT", right, bottom)
			else
				local side = column == 1 and "LEFT" or "RIGHT"
				Call(addon, piece, "SetPoint", "TOP" .. side, frame, "TOP" .. side, 0, top)
				Call(addon, piece, "SetPoint", "BOTTOM" .. side, frame, "BOTTOM" .. side, 0, bottom)
				Call(addon, piece, "SetWidth", 32)
			end
			-- The top/bottom slices have fixed heights, so replace the vertical anchors.
			if row ~= 2 then
				Call(addon, piece, "ClearAllPoints")
				local edge = row == 1 and "TOP" or "BOTTOM"
				if column == 2 then
					Call(addon, piece, "SetPoint", edge .. "LEFT", frame, edge .. "LEFT", 32, 0)
					Call(addon, piece, "SetPoint", edge .. "RIGHT", frame, edge .. "RIGHT", -32, 0)
				else
					local side = column == 1 and "LEFT" or "RIGHT"
					Call(addon, piece, "SetPoint", edge .. side, frame, edge .. side, 0, 0)
				end
				Call(addon, piece, "SetHeight", row == 1 and HEADER_HEIGHT or FOOTER_HEIGHT)
			end
		end
	end
end

local function HistoryRow(addon, frame, selected)
	local row = New(addon, "Button", frame.content)
	row.background = Texture(addon, row, nil, "BACKGROUND")
	Call(addon, row.background, "SetAllPoints")
	local highlight = Texture(addon, row, nil, "HIGHLIGHT")
	row.highlight = highlight
	Call(addon, highlight, "SetPoint", "TOPLEFT")
	Call(addon, highlight, "SetPoint", "BOTTOMLEFT")
	Call(addon, highlight, "SetWidth", 4)
	Call(addon, row, "SetHighlightTexture", highlight, "BLEND")
	row.rule = Texture(addon, row, nil, "BORDER")
	Call(addon, row.rule, "SetPoint", "BOTTOMLEFT", 12, 0)
	Call(addon, row.rule, "SetPoint", "BOTTOMRIGHT", -12, 0)
	Call(addon, row.rule, "SetHeight", 1)
	row.version = Label(addon, row, "GameFontNormal")
	Call(addon, row.version, "SetPoint", "TOPLEFT", 14, -10)
	row.date = Label(addon, row, "GameFontHighlightSmall")
	Call(addon, row.date, "SetPoint", "TOPRIGHT", -14, -12)
	Call(addon, row.date, "SetJustifyH", "RIGHT")
	Call(addon, row.date, "SetWidth", 110)
	row.label = Label(addon, row, "GameFontHighlight")
	Call(addon, row.label, "SetPoint", "TOPLEFT", 14, -32)
	Script(addon, frame, row, "OnClick", function()
		addon:ShowReleaseNotesPage(selected)
	end)
	return row
end

local function Create(addon, parent)
	local frame = New(addon, "Frame", parent)
	Call(addon, frame, "Hide")
	-- Cache immediately so an interrupted build can be hidden and retried.
	addon.releaseNotesWindow = frame
	Call(addon, frame, "SetPoint", "CENTER")
	Call(addon, frame, "SetFrameStrata", "MEDIUM")
	Call(addon, frame, "SetToplevel", true)
	Call(addon, frame, "SetFlattensRenderLayers", true)
	Call(addon, frame, "SetClampedToScreen", true)
	Call(addon, frame, "EnableMouse", true)
	CreateParchment(addon, frame)
	frame.headerLogo = Texture(addon, frame, nil, "ARTWORK", 26, 26)
	Call(addon, frame.headerLogo, "SetPoint", "TOPLEFT", 26, -11)
	Call(addon, frame.headerLogo, "SetTexture", LOGO)
	frame.title = Label(addon, frame, "GameFontNormalLarge")
	Call(addon, frame.title, "SetPoint", "LEFT", frame.headerLogo, "RIGHT", 10, 0)
	Call(addon, frame.title, "SetHeight", 30)
	Call(addon, frame.title, "SetJustifyV", "MIDDLE")
	Call(addon, frame.title, "SetWordWrap", false)
	frame.close = New(addon, "Button", frame, "UIPanelCloseButton")
	Call(addon, frame.close, "SetSize", 24, 24)
	Call(addon, frame.close, "SetPoint", "TOPRIGHT", -18, -8)
	-- Dismissal is safe on accessible, unprotected owned regions even when
	-- combat starts after presentation. Keep layout/native actions restricted.
	Call(addon, frame.close, "SetScript", "OnClick", function()
		if LibChev.CanMutateOwnedRegion(frame) and LibChev.CanMutateOwnedRegion(frame.close) then
			addon:DismissManagedWindow(frame)
		end
	end)
	if addon.GuardGamepadWindowActions then
		addon:GuardGamepadWindowActions(frame, { frame.close })
	end
	frame.settings = Button(addon, frame, frame, L("Settings"), function()
		if addon:OpenOptionsWindow() == true then
			Call(addon, frame, "Hide")
		end
	end)
	Call(addon, frame.settings, "SetSize", 130, 24)
	Call(addon, frame.settings, "SetPoint", "BOTTOMRIGHT", -40, ACTION_BOTTOM)
	frame.presets = Button(addon, frame, frame, L("Presets"), function()
		if addon:OpenPresetWindow() == true then
			Call(addon, frame, "Hide")
		end
	end)
	Call(addon, frame.presets, "SetPoint", "RIGHT", frame.settings, "LEFT", -8, 0)
	frame.discord = addon:CreatePatchNotesDiscordButton(function(onClick)
		return Button(addon, frame, frame, L("Join our Discord"), onClick)
	end, function() Call(addon, frame, "Hide") end)
	local discordTextWidth = addon:SafeToNumber(Call(addon, frame.discord.label, "GetStringWidth")) or 128
	Call(addon, frame.discord, "SetSize", math.ceil(discordTextWidth) + 32, 24)
	Call(addon, frame.discord, "SetPoint", "BOTTOMLEFT", 30, ACTION_BOTTOM)
	local actionRowWidth = 30 + 40 + 16
	for _, control in ipairs({ frame.discord, frame.presets, frame.settings }) do
		local textWidth = addon:SafeToNumber(Call(addon, control.label, "GetStringWidth")) or 128
		local buttonWidth = math.max(130, math.ceil(textWidth) + 32)
		Call(addon, control, "SetSize", buttonWidth, 24)
		actionRowWidth = actionRowWidth + buttonWidth
	end
	frame.minimumWidth = math.max(520, actionRowWidth)
	frame.navigation = {}
	for index, text in ipairs({ L("Oldest"), L("Older"), L("History"), L("Newer"), L("Latest") }) do
		local action = index
		frame.navigation[index] = Button(addon, frame, frame, text, function()
			local browser = rawget(addon, "releaseNotesBrowser")
			if not browser then
				return
			end
			if action == 1 then
				addon:ShowReleaseNotesPage(#browser.entries)
			elseif action == 2 then
				addon:ShowReleaseNotesPage(browser.index + 1)
			elseif action == 3 then
				addon:ShowReleaseNotesPage(browser.index, not browser.history)
			elseif action == 4 then
				addon:ShowReleaseNotesPage(browser.index - 1)
			else
				addon:ShowReleaseNotesPage(1)
			end
		end, index < 3 and "PrevPage" or index > 3 and "NextPage" or nil, index == 1 or index == 5)
	end
	frame.historyRows = {}
	frame.scroll = New(addon, "ScrollFrame", frame)
	Call(addon, frame.scroll, "SetPoint", "TOPLEFT", 30, -CONTENT_TOP)
	Call(addon, frame.scroll, "EnableMouseWheel", true)
	frame.content = New(addon, "Frame", frame.scroll)
	Call(addon, frame.scroll, "SetScrollChild", frame.content)
	frame.partnerExamples = CreatePartnerExamples(addon, frame.content)
	frame.scrollBar = addon:CreateOwnedScrollBar(addon.CreateReleaseNotesUIFrame, frame, false, function(value)
		if Guard(addon, frame) then
			SetScroll(addon, frame, value)
		end
	end)
	Call(addon, frame.scrollBar, "Hide")
	Call(addon, frame.scrollBar, "SetPoint", "TOPLEFT", frame.scroll, "TOPRIGHT", 8, 0)
	local function Wheel(delta)
		delta = addon:SafeToNumber(delta)
		if delta then
			SetScroll(addon, frame, (frame.scrollOffset or 0) - delta * 36)
		end
	end
	Script(addon, frame, frame.scroll, "OnMouseWheel", Wheel)
	-- Native right-stick navigation changes the ScrollFrame directly. Mirror
	-- that position into our scrollbar and layout state without setting it again.
	Script(addon, frame, frame.scroll, "OnVerticalScroll", function(value)
		SyncScroll(addon, frame, value)
	end)
	Call(addon, frame, "SetMovable", true)
	Call(addon, frame, "SetResizable", true)
	frame.dragHandle = New(addon, "Frame", frame)
	Call(addon, frame.dragHandle, "SetPoint", "TOPLEFT", 18, 0)
	Call(addon, frame.dragHandle, "SetPoint", "TOPRIGHT", -54, 0)
	Call(addon, frame.dragHandle, "SetHeight", HEADER_HEIGHT)
	Call(addon, frame.dragHandle, "EnableMouse", true)
	Call(addon, frame.dragHandle, "RegisterForDrag", "LeftButton")
	Script(addon, frame, frame.dragHandle, "OnDragStart", function()
		addon:StartWindowDrag(frame)
	end)
	frame.resizeGrip = New(addon, "Button", frame)
	Call(addon, frame.resizeGrip, "SetSize", 24, 24)
	Call(addon, frame.resizeGrip, "SetPoint", "BOTTOMRIGHT", -9, 6)
	for _, art in ipairs({
		{ "SetNormalTexture", "Up" },
		{ "SetPushedTexture", "Down" },
		{ "SetHighlightTexture", "Highlight" },
	}) do
		Call(addon, frame.resizeGrip, art[1], "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-" .. art[2])
	end
	Script(addon, frame, frame.resizeGrip, "OnMouseDown", function(button)
		if button == "LeftButton" then
			-- Arm before the native call: it can synchronously deliver OnSizeChanged.
			frame.userWidth = addon:SafeToNumber(Call(addon, frame, "GetWidth"))
			frame.userHeight = addon:SafeToNumber(Call(addon, frame, "GetHeight"))
			frame.resizing = true
			Call(addon, frame, "StartSizing", "BOTTOMRIGHT", true)
		end
	end)
	-- Stopping an owned drag remains safe if restrictions start mid-gesture.
	local function StopDrag()
		addon:StopWindowInteraction(frame)
	end
	Call(addon, frame.dragHandle, "SetScript", "OnDragStop", StopDrag)
	Call(addon, frame.resizeGrip, "SetScript", "OnMouseUp", StopDrag)
	Script(addon, frame, frame, "OnSizeChanged", function(width, height)
		if frame.resizing and not frame.rendering then
			width, height = addon:SafeToNumber(width), addon:SafeToNumber(height)
			if width and height and frame.notes then
				frame.userWidth, frame.userHeight = width, height
				addon:RenderReleaseNotesWindow(frame.notes, frame.version, frame.isFirstUse, true)
			end
		end
	end)
	frame.labels, frame.tipExamples, frame.ready = {}, {}, true
	frame.LayoutManagedWindow = function()
		if frame.notes and not frame.rendering then
			addon:RenderReleaseNotesWindow(frame.notes, frame.version, frame.isFirstUse, true, true)
		end
	end
	addon:RegisterManagedWindow(frame, "releaseNotes", frame.minimumWidth, 320)
	addon:ConfigureWindowController(frame, { theme = frame.LayoutManagedWindow })
	return frame
end

local function ApplyTheme(addon, frame)
	local theme = addon:GetScrollWindowTheme()
	local paper = addon:ApplyWindowThemeBackground(frame, frame.parchmentPieces, theme)
	if paper then
		if frame.inCinema then paper.SetPrintArea(nil, nil, nil)
		else paper.SetPrintArea(frame.notesEnd, CONTENT_BOTTOM, ACTION_BOTTOM) end
	end
	for _, piece in ipairs(frame.parchmentPieces) do
		Call(addon, piece, "SetVertexColor", unpack(theme.tint))
	end
	Call(addon, frame.title, "SetTextColor", unpack(theme.heading))
	Call(addon, frame.title, "SetShadowColor", 0, 0, 0, theme.dark and 0.75 or 0)
	for index, row in ipairs(frame.historyRows) do
		for _, label in ipairs({ row.version, row.date, row.label }) do
			Call(addon, label, "SetShadowColor", 0, 0, 0, theme.dark and 0.75 or 0)
		end
		Call(addon, row.version, "SetTextColor", unpack(theme.heading))
		Call(addon, row.date, "SetTextColor", unpack(theme.muted))
		Call(addon, row.label, "SetTextColor", unpack(theme.body))
		local shade = theme.dark and 0 or 1
		Call(addon, row.highlight, "SetColorTexture", unpack(theme.heading))
		Call(addon, row.background, "SetColorTexture", shade, shade, shade, index % 2 == 1 and .16 or .035)
		Call(
			addon,
			row.rule,
			"SetColorTexture",
			unpack(theme.dark and { 1, 0.85, 0.55, 0.18 } or { 0.3, 0.2, 0.1, 0.2 })
		)
	end
	for _, label in ipairs(frame.labels) do
		Call(addon, label, "SetTextColor", unpack(theme[label.themeRole or "body"]))
		Call(addon, label, "SetShadowColor", 0, 0, 0, theme.dark and 0.75 or 0)
	end
	for _, label in ipairs(frame.partnerExamples.themeLabels) do
		Call(addon, label, "SetTextColor", unpack(theme[label.themeRole]))
		Call(addon, label, "SetShadowColor", 0, 0, 0, theme.dark and 0.75 or 0)
	end
end

function QuestTogether:QueueReleaseNotesThemeRefresh()
	local frame = rawget(self, "releaseNotesWindow")
	if not frame or not frame.ready then
		return
	end
	self:ScheduleRuntimeWork("foreign_frame_mutation", "release_notes_theme", function()
		if rawget(self, "releaseNotesWindow") == frame and Guard(self, frame) then
			-- Recolor existing regions only: do not change pages, scroll, visibility,
			-- or the version acknowledgement when the preference changes.
			pcall(ApplyTheme, self, frame)
		end
	end, { lifetime = "ui", delay = 0, reason = "release notes theme" })
end

local function ShowPageControl(addon, frame, control, shown)
	if not shown and Call(addon, control, "IsShown") then
		PrepareControlChange(addon, frame, control)
	end
	Call(addon, control, shown and "Show" or "Hide")
end

local NEWS_TEXTURE = "Interface\\AddOns\\QuestTogether\\Media\\LoginAnnouncements\\"

local function LayoutAnnouncementTiles(addon, panel, clip, scale)
	local source = clip.source
	local index = 0
	for y = 0, source.height - 1, source.tileHeight do
		for x = 0, source.width - 1, source.tileWidth do
			index = index + 1
			local left, top = math.max(x, clip.left), math.max(y, clip.top)
			local right = math.min(x + source.tileWidth, clip.left + clip.width)
			local bottom = math.min(y + source.tileHeight, clip.top + clip.height)
			local tile = panel.tiles[index]
			if left < right and top < bottom then
				if not tile then
					local region = Texture(addon, panel, nil, "ARTWORK")
					for method, value in pairs({SetSnapToPixelGrid = false, SetTexelSnappingBias = 0}) do
						if type(addon:GetAccessibleFrameMember(region, method)) == "function" then
							Call(addon, region, method, value)
						end
					end
					tile = {region = region}
					panel.tiles[index] = tile
				end
				tile.left, tile.top, tile.right, tile.bottom = left - x, top - y, right - x, bottom - y
				Call(addon, tile.region, "SetPoint", "TOPLEFT", panel, "TOPLEFT", (left - clip.left) * scale, -(top - clip.top) * scale)
				Call(addon, tile.region, "SetSize", (right - left) * scale, (bottom - top) * scale)
				Call(addon, tile.region, "Show")
			elseif tile then
				Call(addon, tile.region, "Hide")
				tile.left = nil
			end
		end
	end
end

local function DrawAnnouncementPose(addon, panel, page, pose, force)
	local source = panel.art.source
	local slots = source.flavors[page][pose]
	local cellW, cellH = source.tileWidth + source.gutter * 2, source.tileHeight + source.gutter * 2
	for index, tile in pairs(panel.tiles) do
		local slot = slots[index]
		if tile.left and (force or tile.page ~= page or tile.slot ~= slot) then
			local sheet = math.floor(slot / source.tilesPerSheet) + 1
			if tile.sheet ~= sheet or tile.page ~= page then
				local path = NEWS_TEXTURE .. panel.art.texturePrefix .. string.format("%02d_%d.blp", page, sheet)
				Call(addon, tile.region, "SetTexture", path)
				tile.sheet, tile.page = sheet, page
			end
			local withinSheet = slot % source.tilesPerSheet
			local x = withinSheet % source.tilesAcross * cellW + source.gutter
			local y = math.floor(withinSheet / source.tilesAcross) * cellH + source.gutter
			Call(addon, tile.region, "SetTexCoord", (x + tile.left) / source.sheetWidth, (x + tile.right) / source.sheetWidth,
				(y + tile.top) / source.sheetHeight, (y + tile.bottom) / source.sheetHeight)
			tile.slot = slot
		end
	end
	panel.page, panel.pose = page, pose
end

local function RenderPromoAnimation(addon, frame, panelKey, art, width, offset, preserve)
	local panel = frame[panelKey]
	if not art then
		if panel then
			panel.art, panel.advance, panel.playing = nil, nil, nil
			Call(addon, panel, "SetScript", "OnUpdate", nil)
			Call(addon, panel, "Hide")
		end
		return offset
	end
	if not panel then
		panel = New(addon, "Frame", frame.content)
		panel.tiles = {}
		frame[panelKey] = panel
	end
	local effectiveScale = ParentDimension(addon, panel, "GetEffectiveScale") or 1
	local displayWidth = math.min(width, art.width / math.max(1, effectiveScale))
	local scale, height = displayWidth / art.width, displayWidth * art.height / art.width
	panel.contentTop, panel.contentHeight = offset, height
	Call(addon, panel, "SetPoint", "TOPLEFT", frame.content, "TOPLEFT", (width - displayWidth) / 2, -offset)
	Call(addon, panel, "SetSize", displayWidth, height)
	LayoutAnnouncementTiles(addon, panel, art, scale)
	Call(addon, panel, "Show")
	if not preserve or panel.art ~= art then
		panel.art = art
		local page, index, elapsed = 1, 1, 0
		local function Pose(force)
			DrawAnnouncementPose(addon, panel, page, art.poses[index], force)
		end
		local pageDuration = 0
		for _, delay in ipairs(art.durations) do pageDuration = pageDuration + delay end
		Pose(true)
		local function Advance(delta)
			elapsed = elapsed + delta
			if elapsed < art.durations[index] then return end
			-- Skip complete flavors in one step after a long stall.
			local skipped = math.floor(elapsed / pageDuration)
			page = (page - 1 + skipped) % art.pages + 1
			elapsed = elapsed - skipped * pageDuration
			while elapsed >= art.durations[index] do
				elapsed = elapsed - art.durations[index]
				index = index + 1
				if index > #art.durations then
					page, index = page % art.pages + 1, 1
				end
			end
			Pose()
		end
		panel.advance, panel.playing = Advance, nil
	end
	return offset + height + 16
end

local function FinishPage(addon, frame, layoutOnly)
	frame.rendering = nil
	addon:ApplyWindowLayout(frame)
	if not layoutOnly then
		Call(addon, frame, "Show")
	end
	if addon.IsGamepadWindowRegistered and addon:IsGamepadWindowRegistered(frame) then
		addon:RefreshGamepadNavigation(frame)
	end
	if layoutOnly then return true end
	local visible = Call(addon, frame, "IsVisible")
	return addon:CanAccessValue(visible) and visible == true
end

local function SetCinemaChrome(addon, frame, cinema)
	Call(addon, frame, "SetFlattensRenderLayers", not cinema)
	ShowPageControl(addon, frame, frame.close, not cinema)
	Call(addon, frame.resizeGrip, "SetPoint", "BOTTOMRIGHT", cinema and -2 or -9, cinema and 2 or 6)
	Call(addon, frame.resizeGrip, "SetAlpha", cinema and 0 or 1)
	Call(addon, frame.dragHandle, "SetHeight", cinema and 28 or HEADER_HEIGHT)
	for _, control in ipairs({frame.resizeGrip, frame.dragHandle}) do
		if not control.newsLevel then control.newsLevel = Call(addon, control, "GetFrameLevel") end
		Call(addon, control, "SetFrameLevel", cinema and frame.commercialStage.pictureTop + 2 or control.newsLevel)
	end
end

local function RenderCommercial(addon, frame, width, maxHeight, scale, preserve, layoutOnly)
	if not frame.commercialStage then
		addon:CreateCommercialPlayer(frame)
		Call(addon, frame, "HookScript", "OnSizeChanged", function(_, w, h)
			if frame.notes and frame.notes.commercial and Guard(addon, frame) then
				w, h = addon:SafeToNumber(w), addon:SafeToNumber(h)
				if w and h then addon:FitCommercialPlayer(frame, w, h) end
			end
		end)
	end
	if not preserve or not frame.inCinema then
		Call(addon, frame.commercialChrome, "Show")
		Call(addon, frame.commercialStage, "Show")
		if not addon:SetCommercialPoster(frame, true) then frame.rendering = nil; return false end
		SetCinemaChrome(addon, frame, true)
		RenderPromoAnimation(addon, frame, "announcementHero", nil)
		RenderPromoAnimation(addon, frame, "announcementTour", nil)
		for _, control in ipairs({frame.settings, frame.presets, frame.discord, frame.scrollBar, frame.scroll}) do
			ShowPageControl(addon, frame, control, false)
		end
		for _, control in ipairs(frame.navigation) do ShowPageControl(addon, frame, control, false) end
		if frame.announcementLink then
			ShowPageControl(addon, frame, frame.announcementLink, false)
			ShowPageControl(addon, frame, frame.announcementNotes, false)
		end
		Call(addon, frame.title, "Hide")
		Call(addon, frame.headerLogo, "Hide")
		addon:CueNewsCommercial(frame.commercialStage)
		addon:SetNewsCommercialLocale(frame.commercialStage, frame.notes.commercialLocale)
	end
	frame.inCinema = true
	if frame.windowThemeBackground then frame.windowThemeBackground.SetPrintArea(nil, nil, nil) end
	local poster = frame.commercialChrome.showPoster
	-- Older news windows may have saved a widescreen rectangle. Keep its
	-- usable footprint while fitting the film aperture to the current picture.
	width = math.max(frame.minimumWidth, addon:GetCommercialDefaultWidth(math.min(frame.userHeight or maxHeight, maxHeight), poster, width))
	local height = math.min(maxHeight, addon:GetCommercialDefaultHeight(width, poster))
	Call(addon, frame, "SetScale", scale)
	Call(addon, frame, "SetSize", width, height)
	addon:FitCommercialPlayer(frame, width, height)
	return FinishPage(addon, frame, layoutOnly)
end

local function Render(addon, notes, version, isFirstUse, preserveScroll, layoutOnly)
	if addon:IsRuntimeRestricted() or not addon:CanAccessTable(notes) then
		return false
	end
	local parent = addon:GetReleaseNotesUIParent()
	if not addon:CanAccessForeignFrame(parent) then
		return false
	end
	local parentWidth = ParentDimension(addon, parent, "GetWidth")
	local parentHeight = ParentDimension(addon, parent, "GetHeight")
	if not parentWidth or not parentHeight then
		return false
	end
	local frame = rawget(addon, "releaseNotesWindow")
	if frame and not Guard(addon, frame) then
		return false
	end
	if frame and not frame.ready then
		Call(addon, frame, "Hide")
		addon.releaseNotesWindow = nil
		frame = nil
	end
	frame = frame or Create(addon, parent)
	frame.rendering = true
	if frame.releaseFilmButton and (frame.notes ~= notes or not preserveScroll) then
		addon.LibChev.CloseReleaseFilm()
	end
	frame.notes, frame.version, frame.isFirstUse = notes, version, isFirstUse
	local oldScroll = preserveScroll and frame.scrollOffset or 0
	local minimumWidth = frame.minimumWidth
	local minimumHeight = notes.commercial and addon:GetCommercialDefaultHeight(minimumWidth) or 320
	local scale = math.min(addon:GetWindowScale(), parentWidth * 0.92 / minimumWidth, parentHeight * 0.92 / minimumHeight)
	local screenWidth, screenHeight = parentWidth * .92 / scale, parentHeight * .92 / scale
	local maximumWidth = math.max(minimumWidth, notes.commercial and screenWidth or math.min(1100, screenWidth))
	local maximumHeight = math.max(320, notes.commercial and screenHeight or math.min(1000, screenHeight))
	local defaultWidth = notes.commercial and addon:GetCommercialDefaultWidth(maximumHeight) or 700
	local width = math.max(minimumWidth, math.min(frame.userWidth or defaultWidth, maximumWidth))
	Call(addon, frame, "SetResizeBounds", minimumWidth, 320, maximumWidth, maximumHeight)
	if notes.commercial then
		if frame.releaseFilmButton then ShowPageControl(addon, frame, frame.releaseFilmButton, false) end
		return RenderCommercial(addon, frame, width, maximumHeight, scale, preserveScroll, layoutOnly)
	end
	if frame.inCinema then
		SetCinemaChrome(addon, frame, false)
		PrepareControlChange(addon, frame, frame.commercialChrome, frame.close)
		frame.inCinema = false
		Call(addon, frame.commercialStage, "Hide")
		Call(addon, frame.commercialChrome, "Hide")
		Call(addon, frame.title, "Show")
		Call(addon, frame.headerLogo, "Show")
		Call(addon, frame.scroll, "Show")
	end
	local contentWidth, offset, count, tipCount = width - 76, 0, 0, 0
	local browser = rawget(addon, "releaseNotesBrowser")
	local history = browser and browser.history
	local entry = browser and browser.entries[browser.index]
	local announcement = notes.announcement == true
	local contentTop = announcement and 62 or CONTENT_TOP
	Call(addon, frame.scroll, "SetPoint", "TOPLEFT", frame, "TOPLEFT", 30, -contentTop)
	if announcement and not frame.announcementLink then
		frame.announcementLink = Button(addon, frame, frame, notes.linkLabel, function()
			local page = frame.notes
			if page and page.announcement then addon:ShowCopyLinkDialog(page.url, page.title) end
		end)
		Call(addon, frame.announcementLink, "SetPoint", "BOTTOMLEFT", 30, ACTION_BOTTOM)
		frame.announcementNotes = Button(addon, frame, frame, L("Patch Notes"), function()
			addon:OpenReleaseNotes()
		end)
		Call(addon, frame.announcementNotes, "SetPoint", "BOTTOMRIGHT", -40, ACTION_BOTTOM)
	end
	for _, control in ipairs({frame.settings, frame.presets, frame.discord}) do
		ShowPageControl(addon, frame, control, not announcement)
	end
	if frame.announcementLink then
		ShowPageControl(addon, frame, frame.announcementLink, announcement)
		ShowPageControl(addon, frame, frame.announcementNotes, announcement)
		if announcement then
			Call(addon, frame.announcementLink, "SetText", notes.linkLabel)
			local linkWidth = (addon:SafeToNumber(Call(addon, frame.announcementLink.label, "GetStringWidth")) or 190) + 36
			local notesWidth = math.max(110, (addon:SafeToNumber(Call(addon, frame.announcementNotes.label, "GetStringWidth")) or 100) + 30)
			Call(addon, frame.announcementNotes, "SetSize", notesWidth, 26)
			Call(addon, frame.announcementLink, "SetSize", math.min(contentWidth - notesWidth - 12, linkWidth), 26)
		end
	end
	local watch = browser and browser.index == 1 and not history and not announcement
		and addon.LibChev.ReleaseFilmLabel(version, addon.locale)
	local historyWidth = 160
	local navigationWidth = historyWidth + 4 * 32 + 4 * 6
	local navigationLeft = 30 + (contentWidth - navigationWidth) / 2
	if watch and not frame.releaseFilmButton then
		local poster = New(addon, "Button", frame.content)
		addon:CreateReleaseFilmPoster(frame.content, contentWidth, "Interface\\AddOns\\QuestTogether\\Media\\", nil, nil, poster)
		Call(addon, poster, "SetPoint", "TOPLEFT", frame.content, "TOPLEFT")
		Script(addon, frame, poster, "OnClick", function()
			if not addon:IsRuntimeRestricted() and Call(addon, poster, "IsVisible") then
				addon.LibChev.PlayReleaseFilm(frame, frame.version, addon.locale)
			end
		end)
		frame.releaseFilmButton = poster
	end
	if frame.releaseFilmButton then
		ShowPageControl(addon, frame, frame.releaseFilmButton, not not watch)
		if watch then offset = frame.releaseFilmButton:FitFilmPoster(contentWidth) + 16 end
	end
	local navigationX = { 0, 38, 76, 82 + historyWidth, 120 + historyWidth }
	for index, button in ipairs(frame.navigation) do
		ShowPageControl(addon, frame, button, not announcement)
		local buttonWidth = index == 3 and historyWidth or 32
		Call(addon, button, "ClearAllPoints")
		Call(addon, button, "SetPoint", "TOPLEFT", navigationLeft + navigationX[index], -60)
		Call(addon, button, "SetSize", buttonWidth, 32)
		Call(addon, button.label, "SetWidth", buttonWidth - 8)
		local enabled = browser ~= nil
			and (
				index == 3
				or (index == 1 and (history or browser.index < #browser.entries))
				or (index == 5 and (history or browser.index > 1))
				or (
					not history
					and (index == 2 and browser.index < #browser.entries or index == 4 and browser.index > 1)
				)
			)
		if not enabled and not announcement then
			PrepareControlChange(addon, frame, button)
		end
		Call(addon, button, "SetEnabled", enabled)
		-- A click can disable its own navigation button at a history boundary.
		-- Do not retain the previous press across that page/enable transition.
		Call(addon, button, "SetButtonState", "NORMAL", false)
		if index ~= 3 then
			Call(addon, button, "SetAlpha", enabled and 1 or 0.4)
		end
	end
	Call(addon, frame.navigation[3], "SetText", history and L("Back") or L("History"))
	Call(addon, frame, "SetScale", scale)
	Call(addon, frame.title, "SetWidth", width - 134)
	Call(addon, frame.title, "SetText", "QuestTogether " .. addon:SafeTrimString(entry and entry.displayVersion or version, ""))
	local function Add(text, font, gap)
		text = addon:SafeTrimString(text, "")
		if text == "" then
			return
		end
		count = count + 1
		local label = frame.labels[count]
		if not label then
			label = Label(addon, frame.content, font)
			frame.labels[count] = label
		end
		Call(addon, label, "SetFontObject", font)
		label.themeRole = font:find("Normal", 1, true) and "heading" or "body"
		Call(addon, label, "ClearAllPoints")
		Call(addon, label, "SetPoint", "TOPLEFT", 0, -offset)
		Call(addon, label, "SetWidth", contentWidth)
		Call(addon, label, "SetText", text)
		Call(addon, label, "Show")
		local height = addon:SafeToNumber(Call(addon, label, "GetStringHeight"))
		if not height or height <= 0 then
			error("release notes text measurement unavailable", 0)
		end
		offset = offset + height + gap
	end
	local function AddTip(tip)
		if not addon:CanAccessTable(tip) then
			return
		end
		local text, label = addon:SafeTrimString(tip.text, ""), addon:SafeTrimString(tip.label, "")
		if text == "" or label == "" then
			return
		end
		tipCount = tipCount + 1
		local card = frame.tipExamples[tipCount]
		if not card then
			card = CreateTipExample(addon, frame.content)
			frame.tipExamples[tipCount] = card
		end
		offset = offset + 4
		Call(addon, card, "ClearAllPoints")
		Call(addon, card, "SetPoint", "TOPLEFT", 0, -offset)
		Call(addon, card.label, "SetWidth", contentWidth - 28)
		Call(addon, card.label, "SetText", addon:FormatHint(text, label))
		local height = addon:SafeToNumber(Call(addon, card.label, "GetStringHeight"))
		if not height or height <= 0 then
			error("release notes tip measurement unavailable", 0)
		end
		Call(addon, card, "SetSize", contentWidth, height + 28)
		Call(addon, card, "Show")
		offset = offset + height + 40
	end
	for _, card in ipairs(frame.tipExamples) do
		Call(addon, card, "Hide")
	end
	Call(addon, frame.partnerExamples, "Hide")
	for _, screenshot in pairs(frame.releaseScreenshots or {}) do
		Call(addon, screenshot, "Hide")
	end
	if not announcement then
		RenderPromoAnimation(addon, frame, "announcementHero", nil)
		RenderPromoAnimation(addon, frame, "announcementTour", nil)
	end
	if announcement then
		Call(addon, frame.title, "SetText", "QuestTogether — " .. notes.byline)
		Add(notes.title, "GameFontNormalLarge", 10)
		offset = RenderPromoAnimation(addon, frame, "announcementHero", notes.hero, contentWidth, offset, preserveScroll)
		Add(notes.intro, "GameFontHighlight", 12)
		Add(notes.body, "GameFontHighlight", 12)
		Add(notes.signoff, "GameFontHighlight", 16)
		offset = RenderPromoAnimation(addon, frame, "announcementTour", notes.tour, contentWidth, offset, preserveScroll)
	elseif history then
		offset = 0
		Call(addon, frame.title, "SetText", "QuestTogether — " .. L("Release history"))
		Add(L("Release history"), "GameFontNormalLarge", 12)
		Add(L("Choose a version to read its patch notes. Dates are in UTC."), "GameFontHighlight", 16)
		for index, item in ipairs(browser.entries) do
			local row = frame.historyRows[index]
			if not row then
				row = HistoryRow(addon, frame, index)
				frame.historyRows[index] = row
			end
			Call(addon, row.version, "SetWidth", contentWidth - 152)
			Call(addon, row.version, "SetText", item.displayVersion or item.version)
			Call(addon, row.date, "SetText", item.date or L("Date unavailable"))
			Call(addon, row.label, "SetWidth", contentWidth - 28)
			Call(addon, row.label, "SetText", addon:SafeTrimString(item.notes.sections[1].title, ""))
			local rowHeight = math.max(60, (addon:SafeToNumber(Call(addon, row.label, "GetStringHeight")) or 14) + 44)
			Call(addon, row, "ClearAllPoints")
			Call(addon, row, "SetPoint", "TOPLEFT", 0, -offset)
			Call(addon, row, "SetSize", contentWidth, rowHeight)
			Call(addon, row, "Show")
			offset = offset + rowHeight + 2
		end
	else
		Add(isFirstUse and L("Welcome to QuestTogether") or L("What's new"), "GameFontNormalLarge", 14)
		local releases = entry and entry.releases or { { notes = notes, date = entry and entry.date, englishOnly = entry and entry.englishOnly } }
		local examplesShown, imageUses = false, {}
		local regional = addon:UsesRegionalPlayerNames()
		for releaseIndex, release in ipairs(releases) do
			local itemNotes = release.notes
			if #releases > 1 then
				if releaseIndex > 1 then offset = offset + 18 end
				Add("QuestTogether " .. release.version, "GameFontNormalLarge", 12)
			end
			if release.date then
				Add(string.format(L("Release date (UTC): %s"), release.date), "GameFontHighlightSmall", 12)
			end
			if release.englishOnly then
				Add(L("These notes are available in English only."), "GameFontHighlightSmall", 12)
			end
			Add(itemNotes.welcome, "GameFontHighlight", 18)
			if addon:CanAccessTable(itemNotes.sections) then
				for _, section in ipairs(itemNotes.sections) do
					if addon:CanAccessTable(section) then
						Add(section.title, "GameFontNormal", 8)
						if addon:CanAccessTable(section.items) then
							for _, item in ipairs(section.items) do
								local text = addon:SafeTrimString(item, "")
								if text ~= "" then
									Add("• " .. text, "GameFontHighlight", 9)
								end
							end
						end
						AddTip(section.tip)
						if section.illustration == "quest-partners" and not examplesShown then
							local gallery = frame.partnerExamples
							Call(addon, gallery, "ClearAllPoints")
							Call(addon, gallery, "SetPoint", "TOPLEFT", 0, -offset)
							Call(addon, gallery, "SetSize", contentWidth, 112)
							for index, column in ipairs(gallery.columns) do
								Call(addon, column, "ClearAllPoints")
								Call(addon, column, "SetPoint", "TOPLEFT", (index - 1) * contentWidth / 2, 0)
								Call(addon, column, "SetSize", contentWidth / 2, 112)
							end
							Call(addon, gallery, "Show")
							offset, examplesShown = offset + 120, true
						end
						local asset, imageWidth, imageHeight
						local textureWidth, textureHeight = 2048, 1024
						if section.illustration == "party-quest-log" then
							asset = regional and "PartyQuestLogForever" or "PartyQuestLogRetail"
							imageWidth, imageHeight = regional and 1560 or 1564, regional and 899 or 898
						elseif section.illustration == "party-quest-objectives" and regional then
							asset, imageWidth, imageHeight = "PartyQuestObjectivesForever", 1564, 893
						elseif section.illustration == "party-quest-overview" then
							asset, imageWidth, imageHeight = "PartyQuestOverviewForever", 1465, 635
						elseif section.illustration == "party-quest-following" then
							asset, imageWidth, imageHeight = "PartyQuestFollowingForever", 1198, 199
							textureWidth, textureHeight = 2048, 256
						elseif section.illustration == "party-quest-focus-warning" then
							asset, imageWidth, imageHeight = "PartyQuestFocusWarningForever", 1824, 540
						end
						if section.illustration == "quest-tracker" then
							asset, imageWidth, imageHeight = "QuestTracker", 817, 897
							textureWidth, textureHeight = 1024, 1024
						elseif section.illustration == "quest-tracker-edit-mode" then
							asset, imageWidth, imageHeight = "QuestTrackerEditMode", 1024, 854
							textureWidth, textureHeight = 1024, 1024
						elseif section.illustration == "quest-tracker-display" then
							asset, imageWidth, imageHeight = "QuestTrackerDisplay", 476, 180
							textureWidth, textureHeight = 512, 256
						elseif section.illustration == "vip-cosmetics" then
							asset, imageWidth, imageHeight = "VIPCosmetics", 800, 420
							textureWidth, textureHeight = 1024, 512
						end
						if asset then
							frame.releaseScreenshots = frame.releaseScreenshots or {}
							imageUses[asset] = (imageUses[asset] or 0) + 1
							local imageKey = imageUses[asset] == 1 and asset or asset .. ":" .. imageUses[asset]
							local screenshot = frame.releaseScreenshots[imageKey]
							if not screenshot then
								screenshot = Call(addon, frame.content, "CreateTexture", nil, "ARTWORK")
								frame.releaseScreenshots[imageKey] = screenshot
								Call(
									addon,
									screenshot,
									"SetTexture",
									"Interface\\AddOns\\QuestTogether\\Media\\ReleaseNotes\\" .. asset
								)
								Call(addon, screenshot, "SetTexCoord", 0, imageWidth / textureWidth, 0, imageHeight / textureHeight)
							end
							local imageDisplayHeight = contentWidth * imageHeight / imageWidth
							Call(addon, screenshot, "ClearAllPoints")
							Call(addon, screenshot, "SetPoint", "TOPLEFT", 0, -offset)
							Call(addon, screenshot, "SetSize", contentWidth, imageDisplayHeight)
							Call(addon, screenshot, "Show")
							offset = offset + imageDisplayHeight + 12
						end
						offset = offset + 10
					end
				end
			end
		end
	end
	for index = count + 1, #frame.labels do
		Call(addon, frame.labels[index], "Hide")
	end
	-- Keep surviving rows visible during reflow. Hiding a selected row, even
	-- temporarily, would also hide Blizzard's cursor anchored to that control.
	for index = (history and #browser.entries or 0) + 1, #frame.historyRows do
		local row = frame.historyRows[index]
		PrepareControlChange(addon, frame, row)
		Call(addon, row, "Hide")
	end
	local contentHeight = math.max(1, offset)
	-- Only use spare room within the normal size limit. A scene must
	-- never introduce scrolling or override a player's saved size.
	frame.notesEnd = not history and not announcement and contentTop + contentHeight or nil
	local naturalHeight = contentTop + contentHeight + CONTENT_BOTTOM
	local limit = math.min(maximumHeight, announcement and 720 or 650)
	if frame.notesEnd and not frame.userHeight and limit - naturalHeight >= QuestTogether.WINDOW_SCENE_MIN_SPACE
		and addon:GetScrollWindowTheme().cell then
		naturalHeight = naturalHeight + QuestTogether.WINDOW_SCENE_SPACE
	end
	local height = math.min(maximumHeight, math.max(320, frame.userHeight or math.min(limit, naturalHeight)))
	local viewportHeight = height - contentTop - CONTENT_BOTTOM
	Call(addon, frame, "SetSize", width, height)
	Call(addon, frame.scroll, "SetSize", contentWidth, viewportHeight)
	Call(addon, frame.content, "SetSize", contentWidth, math.max(contentHeight, viewportHeight))
	Call(addon, frame.scrollBar, "SetHeight", viewportHeight)
	frame.maximumScroll = math.max(0, contentHeight - viewportHeight)
	frame.viewportHeight = viewportHeight
	if frame.maximumScroll <= 0 then
		PrepareControlChange(addon, frame, frame.scrollBar)
	end
	Call(addon, frame.scrollBar, frame.maximumScroll > 0 and "Show" or "Hide")
	SetScroll(addon, frame, oldScroll or 0)
	ApplyTheme(addon, frame)
	return FinishPage(addon, frame, layoutOnly)
end

function QuestTogether:RenderReleaseNotesWindow(notes, version, isFirstUse, preserveScroll, layoutOnly)
	local ok, visible = pcall(Render, self, notes, version, isFirstUse, preserveScroll, layoutOnly)
	if not ok then
		local frame = rawget(self, "releaseNotesWindow")
		if Guard(self, frame) then
			frame.rendering = nil
			pcall(Call, self, frame, "Hide")
		end
	end
	return ok and visible == true
end
