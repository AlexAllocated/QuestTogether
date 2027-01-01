local _, namespace = ...
local QuestTogether = _G.QuestTogether
local L = QuestTogether.Translate
QuestTogether.SCROLL_DIALOG_INSET = 48
QuestTogether.WINDOW_ACTION_BOTTOM = 64
local SCENE_HEIGHT, SCENE_PADDING = 102, 8
QuestTogether.WINDOW_SCENE_MIN_SPACE = 72 + 2 * SCENE_PADDING
QuestTogether.WINDOW_SCENE_SPACE = SCENE_HEIGHT + 2 * SCENE_PADDING
local TEXTURE = "Interface\\AddOns\\QuestTogether\\Media\\QuestCompareScroll"
local DARK = {
	dark = true,
	texture = TEXTURE,
	tint = { 0.14, 0.17, 0.21 },
	heading = { 1, 0.85, 0.55 },
	body = { 0.93, 0.92, 0.88 },
	muted = { 0.80, 0.80, 0.77 },
}
local LIGHT = {
	dark = false,
	texture = TEXTURE,
	tint = { 1, 1, 1 },
	heading = { 0.18, 0.10, 0.04 },
	body = { 0.19, 0.14, 0.08 },
	muted = { 0.25, 0.22, 0.18 },
}

local DIALOGUE_LIGHT = {
	trackerBottom = 28, -- Keep the final objective above the parchment curl.
	dark = false, texture = TEXTURE, tint = { 1, 1, 1 },
	artwork = "Interface\\AddOns\\DialogueUI\\Art\\Theme_Brown\\Parchment.png",
	heading = { 0.13, 0.10, 0.06 }, body = { 0.16, 0.13, 0.09 }, muted = { 0.25, 0.22, 0.18 },
}
local DIALOGUE_DARK = {
	dark = true, texture = TEXTURE, tint = { 0.14, 0.17, 0.21 },
	artwork = "Interface\\AddOns\\DialogueUI\\Art\\Theme_Dark\\Parchment.png",
	heading = { 0.96, 0.96, 0.96 }, body = { 0.90, 0.90, 0.90 }, muted = { 0.78, 0.78, 0.78 },
}

-- Text uses bounded relative luminance instead of a fixed RGB multiplier:
-- the same multiplier leaves blue too dark on charcoal and yellow too pale
-- on parchment. Keep hue while lifting dark text or deepening light text.
-- Allow for compressed artwork, row tint and focus (dark <= .095, light >= .26).
local ON_DARK_MIN, ON_LIGHT_MAX = .62, .018
local function Linear(value)
	return value <= 0.04045 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
end
local function SRGB(value)
	return value <= 0.0031308 and value * 12.92 or 1.055 * value ^ (1 / 2.4) - 0.055
end
local function TextColor(r, g, b, dark)
	local red, green, blue = Linear(r), Linear(g), Linear(b)
	local luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
	if dark and luminance < ON_DARK_MIN then
		local mix = (ON_DARK_MIN - luminance) / (1 - luminance)
		return SRGB(red + (1 - red) * mix), SRGB(green + (1 - green) * mix), SRGB(blue + (1 - blue) * mix)
	elseif not dark and luminance > ON_LIGHT_MAX then
		local scale = ON_LIGHT_MAX / luminance
		return SRGB(red * scale), SRGB(green * scale), SRGB(blue * scale)
	end
	return r, g, b
end
local function RGB(hex)
	return { math.floor(hex / 65536) / 255, math.floor(hex / 256) % 256 / 255, (hex % 256) / 255 }
end

-- Title ink is specific to the stock under the quest column. The brighter
-- level fill has its own opaque ink and edge, independent of the stock. Both
-- are precomputed so scrolling never has to adjust individual colors.
local function DifficultyPalette(gray, green, gold, orange, red)
	return { trivial = RGB(gray), standard = RGB(green), difficult = RGB(gold),
		verydifficult = RGB(orange), impossible = RGB(red) }
end
local levelInk = RGB(0x151217)
local levelFill = DifficultyPalette(0xb4bdcc, 0x56dd7b, 0xffdf28, 0xff912a, 0xff5054)
local lightTitles = DifficultyPalette(0x414453, 0x005422, 0x5d4c00, 0x823400, 0x99002d)
local darkTitles = DifficultyPalette(0xb6bed2, 0x65eb87, 0xffe53d, 0xffa437, 0xff7f91)
local parchmentTitles = DifficultyPalette(0x252630, 0x00351a, 0x392f00, 0x501d00, 0x610024)
local lightBarTitles = DifficultyPalette(0x292b37, 0x00401f, 0x443900, 0x632600, 0x730026)
local darkBarTitles = DifficultyPalette(0xc4cada, 0x65eb87, 0xffe84d, 0xffc073, 0xffaebd)

-- Follow the client's color, including scaling and trivial ranges. Leave
-- unfamiliar colors to the normal contrast treatment rather than guessing a tier.
function QuestTogether:GetWindowQuestDifficulty(color, theme)
	local r, g, b = color.r, color.g, color.b
	local tier
	if math.abs(r - .5) < .08 and math.max(r, g, b) - math.min(r, g, b) < .04 then
		tier = "trivial"
	elseif g > .55 and g - r > .25 and math.abs(r - b) < .08 then
		tier = "standard"
	elseif r > .9 and b < .35 then
		if g < .3 then tier = "impossible"
		elseif g < .7 then tier = "verydifficult"
		else tier = "difficult" end
	end
	return theme.difficulty[tier], levelFill[tier]
end

local function Palette(dark)
	local ready = RGB(dark and 0x58eb91 or 0x002b15)
	local unknown = RGB(dark and 0xcdd2de or 0x202432)
	return {
		Have = RGB(dark and 0xe6e6e0 or 0x191713), Completed = ready, Ready = ready,
		Missing = RGB(dark and 0xffca56 or 0x401800),
		Unavailable = RGB(dark and 0xffbed1 or 0x500020),
		Unknown = unknown, Absent = unknown, Loading = unknown,
	}
end
local lightStatus, darkStatus = Palette(false), Palette(true)
local function FinishTheme(theme)
	for _, role in ipairs({ "heading", "body", "muted" }) do
		local rgb = theme[role]
		theme[role] = { TextColor(rgb[1], rgb[2], rgb[3], theme.dark) }
	end
	theme.status = theme.dark and darkStatus or lightStatus
	theme.levelInk = levelInk
	if theme.cell then
		theme.difficulty = theme.dark and darkBarTitles or lightBarTitles
	elseif theme == DIALOGUE_LIGHT then
		theme.difficulty = parchmentTitles
	else
		theme.difficulty = theme.dark and darkTitles or lightTitles
	end
	theme.unreached = { TextColor(.5, .5, .5, theme.dark) }
	-- Paint selection underneath labels. Keep the brightest class colors in
	-- accents only, even when hover and keyboard focus coincide.
	theme.rowTint = theme.dark and { .08, .05, .03 } or { 1, .94, .79 }
	theme.focusTint = theme.dark and { .40, .28, .09 } or { 1, .84, .46 }
	theme.connector = theme.dark and { .78, .66, .43 } or { .32, .21, .08 }
end

for _, theme in ipairs({ LIGHT, DARK, DIALOGUE_LIGHT, DIALOGUE_DARK }) do FinishTheme(theme) end

-- The generator packs the two illustration grids below the nine-slices.
-- Half-texel insets keep filtering inside the selected flavor.
local function PrintCoords(cell, grid)
	local x = cell % grid.columns * grid.width
	local y = grid.top + math.floor(cell / grid.columns) * grid.height
	return {(x+.5)/2048, (x+grid.width-.5)/2048, (y+.5)/2048, (y+grid.height-.5)/2048}
end

local chocolateThemes = namespace.chocolateBarsThemes
for _, theme in pairs(chocolateThemes) do
	local base = theme.dark and DARK or LIGHT
	theme.body, theme.muted = base.body, base.muted
	theme.texture, theme.tint = TEXTURE, base.tint
	theme.artwork = "Interface\\AddOns\\QuestTogether\\Media\\ChocolateBarsWindows.blp"
	local x, y = (theme.cell % 8) * 256, math.floor(theme.cell / 8) * 256
	-- The 384px original omits 128 uniform pixels on each axis.
	theme.xs = {(x+.5)/2048, (x+120)/2048, (x+136)/2048, (x+255.5)/2048}
	theme.ys = {(y+.5)/2048, (y+108)/2048, (y+136)/2048, (y+255.5)/2048}
	theme.scene = PrintCoords(theme.cell, namespace.chocolateBarsPrints.scene)
	theme.mark = PrintCoords(theme.cell, namespace.chocolateBarsPrints.mark)
	FinishTheme(theme)
	theme.connector = theme.heading
end

local function ChocolateTheme(self)
	local id = self.API.GetChocolateBarsFlavor()
	if id then return chocolateThemes[id] or chocolateThemes.chocolate end
end

function QuestTogether:GetWindowTextColor(r, g, b, dark)
	if dark == nil then dark = self:GetScrollWindowTheme().dark end
	return TextColor(r, g, b, dark)
end

function QuestTogether:GetWindowClassTextColor(classFile, dark)
	local r, g, b = self:GetWindowClassColor(classFile, 1)
	return self:GetWindowTextColor(r, g, b, dark)
end

function QuestTogether:GetScrollWindowTheme()
	if self:GetOption("useChocolateBarsTheme") then
		local theme = ChocolateTheme(self)
		if theme then return theme end
	elseif self:GetOption("useDialogueUITheme") then
		local id = self.API.GetDialogueUITheme()
		if id == 1 then return DIALOGUE_LIGHT end
		if id == 2 then return DIALOGUE_DARK end
	end
	return self:GetOption("lightMode") == true and LIGHT or DARK
end

-- The compact tracker can place its second line directly over the wrapper
-- seam. Give the title the same inset as the details, with only as much
-- backing as the stock needs. Fully transparent mode keeps just the shadow.
local hudGold, hudShade, hudPaper = { 1, .85, .55 }, RGB(0x121317), RGB(0xffefcc)
function QuestTogether:GetQuestTrackerHeadingStyle(theme, opacity)
	local bright = theme.dark or opacity < .65
	local ink = bright and (not theme.dark or not theme.cell) and hudGold or theme.heading
	local backing = theme.cell and .76 or theme.artwork and .44 or (1 - opacity)
	if not theme.dark and bright then backing = .76 end
	return ink, bright and hudShade or hudPaper, math.min(backing, opacity * 1.2), bright
end

function QuestTogether:GetWindowThemeChoice()
	if self:GetOption("useChocolateBarsTheme") then return "chocolatebars" end
	if self:GetOption("useDialogueUITheme") then return "dialogueui" end
	return self:GetOption("lightMode") and "qt_light" or "qt_dark"
end

function QuestTogether:GetWindowThemeLabel(choice)
	if choice == "qt_light" then return L("QT Light") end
	if choice == "qt_dark" then return L("QT Dark") end
	if choice == "chocolatebars" then
		return ChocolateTheme(self) and "ChocolateBars" or "|cff888888ChocolateBars|r"
	end
	return self.API.GetDialogueUITheme() and "DialogueUI" or "|cff888888DialogueUI|r"
end

function QuestTogether:SelectWindowTheme(choice)
	if choice == "chocolatebars" then
		if not ChocolateTheme(self) then
			self:ShowChocolateBarsThemeNotice()
			return false
		end
		return self:SetOptions({useChocolateBarsTheme = true, useDialogueUITheme = false})
	elseif choice == "dialogueui" then
		if not self.API.GetDialogueUITheme() then
			self:ShowDialogueUIThemeNotice()
			return false
		end
		return self:SetOptions({useDialogueUITheme = true, useChocolateBarsTheme = false})
	end
	if choice ~= "qt_light" and choice ~= "qt_dark" then return false end
	return self:SetOptions({ useDialogueUITheme = false, useChocolateBarsTheme = false, lightMode = choice == "qt_light" })
end

local function LinkedAppearance(self)
	if self:GetOption("useChocolateBarsTheme") then return self.API.GetChocolateBarsFlavor() end
	return self.API.GetDialogueUITheme()
end

-- Both addons expose the selected appearance without a change subscription.
-- Watch only while linked; never alter its options, callbacks or font objects.
function QuestTogether:RefreshLinkedWindowThemeTracking()
	local frame = rawget(self, "linkedWindowThemeWatcher")
	if not self:GetOption("useDialogueUITheme") and not self:GetOption("useChocolateBarsTheme") then
		if frame then frame:Hide() end
		return
	end
	if not frame then
		frame = self:CreateOwnedWindowFrame("Frame", nil, self:GetOwnedUIParent())
		self.linkedWindowThemeWatcher = frame
		frame:SetScript("OnUpdate", function(watcher, elapsed)
			watcher.elapsed = watcher.elapsed + elapsed
			if watcher.elapsed < watcher.pollInterval then return end
			watcher.elapsed = 0
			local id, scale = LinkedAppearance(self)
			if watcher.themeID == id and watcher.artScale == scale then return end
			watcher.themeID, watcher.artScale = id, scale
			self:RefreshWindowThemes()
			if rawget(self, "accessibilityFrame") then
				self:ScheduleRuntimeWork("foreign_frame_mutation", "linked_theme_settings", function()
					if self:CanMutateOwnedUI(self.accessibilityFrame) and self.accessibilityFrame:IsShown() then
						self:RefreshAccessibilityWindow()
					end
				end, { lifetime = "ui", delay = 0, reason = "linked theme settings" })
			end
		end)
	end
	frame.pollInterval = self:GetOption("useChocolateBarsTheme") and .2 or 1
	frame.elapsed = 0
	frame.themeID, frame.artScale = LinkedAppearance(self)
	frame:Show()
end

-- The dialogue atlas contains its scroll in the upper 1024 x 1152 region.
-- Preserve the curled ends and stretch each side once, rather than tiling the
-- generic settings-panel border. Horizontal slices also fit wide QT windows.
function QuestTogether:CreateWindowThemeBackground(frame)
	local pieces = {}
	local xs, ys = {96 / 1024, 256 / 1024, 768 / 1024, 928 / 1024},
		{96 / 2048, 256 / 2048, 896 / 2048, 1056 / 2048}
	for row = 1, 3 do
		for col = 1, 3 do
			local piece = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
			pieces[#pieces + 1] = piece
			piece:Hide()
		end
	end
	-- Windows explicitly offer unused space, measured from the top of the
	-- window to the last content edge and from the bottom to the controls.
	-- A compact footer is a separate opt-in. Never use text as a backdrop.
	local function LayoutPrint()
		local theme, illustration = pieces.theme, pieces.etching
		if not (theme and theme.cell) then return end
		if not (pieces.contentEnd or pieces.footer) then
			if illustration then illustration:Hide() end
			return
		end
		local width, height = frame:GetWidth(), frame:GetHeight()
		local gap = pieces.contentEnd and height - pieces.contentEnd - pieces.actionArea or 0
		local coords, w, h, y
		if gap >= QuestTogether.WINDOW_SCENE_MIN_SPACE and width >= 240 then
			h = math.min(SCENE_HEIGHT, gap - 2 * SCENE_PADDING)
			coords, w, y = theme.scene, h * 2, pieces.actionArea + (gap - h) / 2
		elseif pieces.footer and pieces.footer >= 56 and height >= 152 and width >= 160 then
			coords, w, h, y = theme.mark, 128, 32, (pieces.footer - 32) / 2
		else
			if illustration then illustration:Hide() end
			return
		end
		if not illustration then
			illustration = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
			illustration:SetTexture(theme.artwork)
			pieces.etching = illustration
		end
		illustration:SetAlpha(pieces.printOpacity)
		illustration:SetTexCoord(unpack(coords))
		illustration:ClearAllPoints()
		illustration:SetPoint("BOTTOM", frame, "BOTTOM", 0, math.floor(y + .5))
		illustration:SetSize(w, h)
		illustration:Show()
	end
	function pieces.SetPrintArea(contentEnd, actionArea, footer)
		if contentEnd == pieces.contentEnd and actionArea == pieces.actionArea and footer == pieces.footer then return end
		pieces.contentEnd, pieces.actionArea, pieces.footer = contentEnd, actionArea, footer
		LayoutPrint()
	end
	local function Layout()
		if not QuestTogether.LibChev.CanMutateOwnedRegion(frame) then return end
		local theme = pieces.theme
		if not theme then return end
		local sideInset, topInset, bottomInset, cornerX, cornerY
		if theme.cell then
			sideInset, topInset, bottomInset, cornerX, cornerY = 8, 9, 8, 70, 62
		else
			local _, scale = self.API.GetDialogueUITheme()
			scale = scale or 546.13 / 1024 * 1.1
			sideInset, topInset, bottomInset, cornerX, cornerY = 48*scale, 48*scale, 24*scale, 160*scale, 160*scale
		end
		LayoutPrint()
		local edgeX = math.min(cornerX, (frame:GetWidth() + 2 * sideInset) / 2)
		local edgeY = math.min(cornerY, (frame:GetHeight() + topInset + bottomInset) / 2)
		for row = 1, 3 do
			for col = 1, 3 do
				local piece = pieces[(row - 1) * 3 + col]
				local side = col == 3 and "RIGHT" or "LEFT"
				local edgeName = row == 3 and "BOTTOM" or "TOP"
				local x = col == 1 and -sideInset or col == 3 and sideInset or edgeX - sideInset
				local y = row == 1 and topInset or row == 3 and -bottomInset or -edgeY + topInset
				piece:ClearAllPoints()
				piece:SetPoint(edgeName .. side, frame, edgeName .. side, x, y)
				if col == 2 and row == 2 then
					piece:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -edgeX + sideInset, edgeY - bottomInset)
				elseif col == 2 then
					piece:SetPoint(edgeName .. "RIGHT", frame, edgeName .. "RIGHT", -edgeX + sideInset, y)
					piece:SetHeight(edgeY)
				elseif row == 2 then
					piece:SetPoint("BOTTOM" .. side, frame, "BOTTOM" .. side, x, edgeY - bottomInset)
					piece:SetWidth(edgeX)
				else
					piece:SetSize(edgeX, edgeY)
				end
			end
		end
	end
	pieces.xs, pieces.ys = xs, ys
	pieces.Layout = Layout
	frame:HookScript("OnSizeChanged", Layout)
	Layout()
	frame.windowThemeBackground = pieces
	return pieces
end

function QuestTogether:ApplyWindowThemeBackground(frame, originals, theme, opacity)
	local pieces = frame.windowThemeBackground
	if not pieces and not theme.artwork then return end
	if not pieces and theme.artwork then pieces = self:CreateWindowThemeBackground(frame) end
	if pieces then pieces.theme = theme.artwork and theme or nil end
	if pieces and theme.cell then
		pieces.printOpacity = opacity or 1
	elseif pieces and pieces.etching then
		pieces.etching:Hide()
	end
	if pieces and theme.artwork then pieces.Layout() end
	for i, piece in ipairs(pieces or {}) do
		if theme.artwork then
			piece:SetTexture(theme.artwork)
			local col, row = (i-1)%3+1, math.floor((i-1)/3)+1
			local x, y = theme.xs or pieces.xs, theme.ys or pieces.ys
			piece:SetTexCoord(x[col], x[col+1], y[row], y[row+1])
			piece:SetVertexColor(1, 1, 1, opacity or 1)
			piece:Show()
		else piece:Hide() end
	end
	for _, original in ipairs(originals) do original:SetShown(not theme.artwork) end
	if theme.cell then return pieces end
end

function QuestTogether:UsesClassicMenuArtwork()
	-- The audited style getter returns constants only; do not create a native
	-- menu or retain its table merely to discover the client's loaded artwork.
	local mixin = MenuStyle1Mixin
	if not self:CanAccessTable(mixin) then return false end
	local ok, getter = pcall(function() return mixin.GetInset end)
	if not ok or not self:CanAccessValue(getter) or type(getter) ~= "function" then return false end
	local read, inset = pcall(getter, mixin)
	if not read or not self:CanAccessTable(inset) then return false end
	local values, left, top, right, bottom = pcall(function()
		return self:SafeToNumber(inset.left), self:SafeToNumber(inset.top), self:SafeToNumber(inset.right), self:SafeToNumber(inset.bottom)
	end)
	return values and left == 16 and top == 10 and right == 16 and bottom == 10
end

-- Visual equivalents of Blizzard's dropdowns on a plain QT-owned Button.
-- No DropdownButton intrinsic, menu mixin, native scripts, or input bindings.
function QuestTogether:CreateOwnedDropdownButton(parent, style, classic)
	local button = self:CreateOwnedWindowFrame("Button", nil, parent)
	if not self:CanMutateOwnedUI(button) then return nil end
	local settings = style == "settings"
	button.dropdownStyle, button.dropdownClassic = settings and "settings" or "standard", classic == true
	button:EnableMouse(true)
	button:RegisterForClicks("LeftButtonUp")
	button:SetMotionScriptsWhileDisabled(true)
	button.Background = button:CreateTexture(nil, "BACKGROUND")
	button.Arrow = button:CreateTexture(nil, "OVERLAY")
	button.Text = button:CreateFontString(nil, "OVERLAY", settings and "GameFontNormal"
		or classic and "GameFontHighlightSmall" or "GameFontHighlight")
	button.Text:SetWordWrap(false)
	button:SetFontString(button.Text)
	if settings then
		button.Background:SetPoint("TOPLEFT", -7, 7)
		button.Background:SetPoint("BOTTOMRIGHT", 7, -7)
		button.Arrow:SetAtlas("common-dropdown-c-button-hover-arrow", true)
		button.Arrow:SetPoint("BOTTOM", 0, -5)
		button.Text:SetJustifyH("CENTER"); button.Text:SetHeight(20)
	else
		button.Background:SetPoint("TOPLEFT", classic and -9 or -8, classic and 8 or 7)
		button.Background:SetPoint("BOTTOMRIGHT", 8, -9)
		button.Arrow:SetPoint("RIGHT", classic and -1 or 1, classic and 0 or -3)
		button.Text:SetJustifyH(classic and "RIGHT" or "LEFT"); button.Text:SetHeight(10)
		button.Text:SetPoint("TOPRIGHT", button.Arrow, "LEFT")
		button.Text:SetPoint("TOPLEFT", classic and 9 or 8, classic and -7 or -8)
	end
	local function Refresh()
		if self:IsWorkBlocked("foreign_frame_mutation") or not self:CanMutateOwnedUI(button) then return end
		local enabled, over, down = button:IsEnabled(), button.dropdownOver, button.dropdownDown
		if not enabled then down, over = false, false; button.dropdownDown, button.dropdownOver = false, false end
		if settings then
			local suffix = not enabled and "-disabled" or down and over and "-pressedhover-1"
				or over and "-hover-1" or down and "-pressed-1" or button.dropdownMenuOpen and "-open" or ""
			button.Background:SetAtlas("common-dropdown-c-button" .. suffix)
			button.Arrow:SetShown(over == true); button.Arrow:SetDesaturated(not enabled)
			button.Text:ClearAllPoints()
			button.Text:SetPoint("LEFT", down and 15 or 13, down and -1 or 0)
			button.Text:SetPoint("RIGHT", down and -11 or -13, down and -1 or 0)
		else
			local suffix = not enabled and "-disabled" or down and over and "-pressedhover"
				or over and "-hover" or down and "-pressed" or (not classic and button.dropdownMenuOpen) and "-open" or ""
			button.Background:SetAtlas(classic and (button:GetWidth() <= 100 and "common-dropdown-classic-textholder-small"
				or "common-dropdown-classic-textholder") or "common-dropdown-textholder")
			button.Arrow:SetAtlas((classic and "common-dropdown-classic-a-buttonDown" or "common-dropdown-a-button") .. suffix, true)
			button.Arrow:Show()
		end
		if not enabled then button.Text:SetTextColor(0.5, 0.5, 0.5)
		elseif settings then button.Text:SetTextColor(1, 0.82, 0)
		else button.Text:SetTextColor(1, 1, 1) end
	end
	button.RefreshVisualState = Refresh
	function button:SetOwnedMenuOpen(open)
		self.dropdownMenuOpen = open == true
		Refresh()
	end
	button:SetScript("OnEnter", function() button.dropdownOver = button:IsEnabled() == true; Refresh() end)
	button:SetScript("OnLeave", function() button.dropdownOver = false; Refresh() end)
	button:SetScript("OnMouseDown", function(_, key)
		if key == "LeftButton" and button:IsEnabled() then button.dropdownDown = true; Refresh() end
	end)
	button:SetScript("OnMouseUp", function() button.dropdownDown = false; Refresh() end)
	button:SetScript("OnEnable", Refresh)
	button:SetScript("OnDisable", function() button.dropdownDown, button.dropdownOver = false, false; Refresh() end)
	button:SetScript("OnHide", function()
		button.dropdownOver, button.dropdownDown, button.dropdownMenuOpen = false, false, false
		Refresh()
	end)
	button:SetScript("OnShow", Refresh)
	button:SetScript("OnSizeChanged", Refresh)
	Refresh()
	return button
end

function QuestTogether:ApplyOwnedMenuArtwork(frame, style, classic)
	if not self:CanMutateOwnedUI(frame) then return end
	local background = frame.menuBackground or frame:CreateTexture(nil, "BACKGROUND", nil, -6)
	frame.menuBackground = background
	background:ClearAllPoints()
	if classic then
		background:SetAtlas(style == "settings" and "common-dropdown-classic-b-bg" or "common-dropdown-classic-bg")
		background:SetPoint("TOPLEFT", -3, style == "settings" and 1 or 3)
		background:SetPoint("BOTTOMRIGHT", 3, -4); background:SetAlpha(1)
		frame.menuUnderlay = frame.menuUnderlay or frame:CreateTexture(nil, "BACKGROUND", nil, -7)
		frame.menuUnderlay:SetColorTexture(0, 0, 0, 0.8)
		frame.menuUnderlay:ClearAllPoints()
		frame.menuUnderlay:SetPoint("TOPLEFT", background, "TOPLEFT", style == "settings" and 7 or 6, style == "settings" and -4 or -6)
		frame.menuUnderlay:SetPoint("BOTTOMRIGHT", background, "BOTTOMRIGHT", style == "settings" and -8 or -6, style == "settings" and 8 or 6)
		frame.menuUnderlay:Show()
	else
		if frame.menuUnderlay then frame.menuUnderlay:Hide() end
		background:SetAtlas(style == "settings" and "common-dropdown-c-bg" or "common-dropdown-bg")
		background:SetPoint("TOPLEFT", style == "settings" and -17 or -10, style == "settings" and 12 or 3)
		background:SetPoint("BOTTOMRIGHT", style == "settings" and 17 or 10, style == "settings" and -22 or -3)
		background:SetAlpha(style == "settings" and 1 or 0.925)
	end
end

-- Use the rendered position and physical cursor delta. Native StartMoving can
-- reanchor scaled/attached windows on pickup and leave the cursor offset.
function QuestTogether:GetWindowDragCursor()
	if type(GetCursorPosition) ~= "function" then return nil end
	local ok, x, y = pcall(GetCursorPosition)
	if not ok then return nil end
	return self:SafeToNumber(x), self:SafeToNumber(y)
end

local function DragDimension(addon, region, method)
	local getter = addon:GetAccessibleFrameMember(region, method)
	if type(getter) ~= "function" then return nil end
	local ok, value = pcall(getter, region)
	return ok and addon:SafeToNumber(value) or nil
end

function QuestTogether:StopWindowDrag(frame, skipSave)
	local wasDragging = frame.dragging
	frame.windowDrag, frame.dragging = nil, nil
	local driver = frame.windowDragDriver
	if driver and self.LibChev.CanMutateOwnedRegion(driver) then
		driver:SetScript("OnUpdate", nil)
		if driver:IsShown() then driver:Hide() end
	end
	if wasDragging and not skipSave then self:SaveWindowLayout(frame) end
end

function QuestTogether:StartWindowDrag(frame)
	if self:IsWorkBlocked("foreign_frame_mutation") or not self.LibChev.CanMutateOwnedRegion(frame) then return false end
	local root = self:GetOwnedUIParent()
	if not self:CanAccessForeignFrame(root) then return false end
	local scale = DragDimension(self, frame, "GetEffectiveScale")
	local rootScale = DragDimension(self, root, "GetEffectiveScale")
	local left, top = DragDimension(self, frame, "GetLeft"), DragDimension(self, frame, "GetTop")
	local rootLeft, rootBottom = DragDimension(self, root, "GetLeft"), DragDimension(self, root, "GetBottom")
	local cursorX, cursorY = self:GetWindowDragCursor()
	if not scale or scale <= 0 or not rootScale or rootScale <= 0 or not left or not top
		or not rootLeft or not rootBottom or not cursorX or not cursorY then return false end
	local driver = frame.windowDragDriver
	if not driver then
		driver = self:CreateOwnedWindowFrame("Frame", nil, frame)
		if not self.LibChev.CanMutateOwnedRegion(driver) then return false end
		frame.windowDragDriver = driver
		driver:SetScript("OnHide", function() self:StopWindowDrag(frame) end)
	end
	if not self.LibChev.CanMutateOwnedRegion(driver) then return false end
	local drag = { scale = scale, rootScale = rootScale }
	local previousX, previousY = cursorX, cursorY
	frame.windowDrag, frame.dragging = drag, true
	driver:SetScript("OnUpdate", function()
		if frame.windowDrag ~= drag or self:IsWorkBlocked("foreign_frame_mutation")
			or not self.LibChev.CanMutateOwnedRegion(frame) or not self:CanAccessForeignFrame(root)
			or DragDimension(self, frame, "GetEffectiveScale") ~= scale
			or DragDimension(self, root, "GetEffectiveScale") ~= rootScale then
			self:StopWindowDrag(frame)
			return
		end
		local x, y = self:GetWindowDragCursor()
		if not x or not y then self:StopWindowDrag(frame); return end
		if x == previousX and y == previousY then return end
		previousX, previousY = x, y
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", root, "BOTTOMLEFT",
			left + (x - cursorX - rootLeft * rootScale) / scale,
			top + (y - cursorY - rootBottom * rootScale) / scale)
	end)
	driver:Show()
	return true
end

function QuestTogether:RefreshWindowThemes()
	self:QueueQuestFocusRefresh()
	self:QueueScrollDialogThemeRefresh()
	self:QueueReleaseNotesThemeRefresh()
	self:QueuePartyQuestCompareRender()
	local preview = rawget(self, "partyQuestComparePreview")
	if preview and preview.partyQuestCompareSession then
		self:ScheduleRuntimeWork("foreign_frame_mutation", "party_compare_preview_theme", function()
			if self.partyQuestComparePreview == preview then
				preview:QueuePartyQuestCompareRender()
			end
		end, { lifetime = "ui", delay = 0, reason = "party compare preview theme" })
	end
end

-- QT-owned dialog chrome. Fixed-size rolls keep the artwork crisp on small
-- prompts, while the center stretches with translated content.
function QuestTogether:ApplyScrollDialogTheme(frame)
	if self:IsWorkBlocked("foreign_frame_mutation") or not self.LibChev.CanMutateOwnedRegion(frame) then return false end
	local theme = self:GetScrollWindowTheme()
	local paper = self:ApplyWindowThemeBackground(frame, frame.scrollPieces or {}, theme)
	if paper then paper.SetPrintArea(nil, nil, frame.contentBottom) end
	for _, piece in ipairs(frame.scrollPieces or {}) do
		if self.LibChev.CanMutateOwnedRegion(piece) then piece:SetVertexColor(unpack(theme.tint)) end
	end
	for _, item in ipairs(frame.themeLabels or {}) do
		if self.LibChev.CanMutateOwnedRegion(item.region) then
			item.region:SetTextColor(unpack(theme[item.role]))
			item.region:SetShadowColor(0, 0, 0, theme.dark and 0.75 or 0)
		end
	end
	if frame.memberPanel and self.LibChev.CanMutateOwnedRegion(frame.memberPanel) then
		local tone = theme.dark and 0 or 1
		frame.memberPanel:SetColorTexture(tone, tone, tone, .22)
	end
	return true
end

function QuestTogether:AddScrollDialogLabel(frame, region, role)
	frame.themeLabels[#frame.themeLabels + 1] = { region = region, role = role or "body" }
	self:ApplyScrollDialogTheme(frame)
end

function QuestTogether:DecorateScrollDialog(frame, title)
	if self:IsWorkBlocked("foreign_frame_mutation") or not self.LibChev.CanMutateOwnedRegion(frame) then return false end
	frame.scrollPieces, frame.themeLabels = {}, {}
	local xs, ys = { 0, 32 / 1024, 992 / 1024, 1 }, { 0, 36 / 512, 476 / 512, 1 }
	for row = 1, 3 do
		for column = 1, 3 do
			local piece = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
			frame.scrollPieces[#frame.scrollPieces + 1] = piece
			piece:SetTexture(self:GetScrollWindowTheme().texture)
			piece:SetTexCoord(xs[column], xs[column + 1], ys[row], ys[row + 1])
			local side = column == 1 and "LEFT" or "RIGHT"
			if row == 2 then
				if column == 2 then
					piece:SetPoint("TOPLEFT", frame, "TOPLEFT", 32, -48)
					piece:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -32, 40)
				else
					piece:SetPoint("TOP" .. side, frame, "TOP" .. side, 0, -48)
					piece:SetPoint("BOTTOM" .. side, frame, "BOTTOM" .. side, 0, 40)
					piece:SetWidth(32)
				end
			else
				local edge = row == 1 and "TOP" or "BOTTOM"
				if column == 2 then
					piece:SetPoint(edge .. "LEFT", frame, edge .. "LEFT", 32, 0)
					piece:SetPoint(edge .. "RIGHT", frame, edge .. "RIGHT", -32, 0)
				else
					piece:SetPoint(edge .. side, frame, edge .. side, 0, 0)
					piece:SetWidth(32)
				end
				piece:SetHeight(row == 1 and 48 or 40)
			end
		end
	end
	frame.logo = frame:CreateTexture(nil, "ARTWORK")
	frame.logo:SetTexture(self.NAMEPLATE_PLAYER_ICON_TEXTURE or "Interface\\AddOns\\QuestTogether\\Media\\QuestTogetherIcon")
	frame.logo:SetPoint("TOPLEFT", frame, "TOPLEFT", 24, -10)
	frame.logo:SetSize(28, 28)
	frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	frame.title:SetPoint("LEFT", frame.logo, "RIGHT", 10, 0)
	frame.title:SetWidth(frame:GetWidth() - 110)
	frame.title:SetHeight(32)
	frame.title:SetJustifyH("LEFT")
	frame.title:SetJustifyV("MIDDLE")
	frame.title:SetMaxLines(1)
	frame.title:SetText(title)
	self:AddScrollDialogLabel(frame, frame.title, "heading")
	local registry = rawget(self, "scrollDialogs")
	if not registry then registry = setmetatable({}, { __mode = "k" }); self.scrollDialogs = registry end
	registry[frame] = true
	return true
end

function QuestTogether:CreateScrollDialog(width, height, title)
	local parent = self:GetOwnedUIParent()
	if self:IsWorkBlocked("foreign_frame_mutation") or not self:CanAccessForeignFrame(parent) then return nil end
	local frame = self:CreateOwnedWindowFrame("Frame", nil, parent)
	if not self.LibChev.CanMutateOwnedRegion(frame) then return nil end
	frame:Hide()
	frame:SetSize(width, height)
	frame.contentInset = self.SCROLL_DIALOG_INSET
	frame.contentWidth = width - frame.contentInset * 2
	frame.contentTop, frame.contentBottom = 76, self.WINDOW_ACTION_BOTTOM
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("DIALOG")
	frame:SetToplevel(true)
	frame:SetFlattensRenderLayers(true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function()
		if not self:IsWorkBlocked("foreign_frame_mutation") and self.LibChev.CanMutateOwnedRegion(frame) then self:StartWindowDrag(frame) end
	end)
	frame:SetScript("OnDragStop", function()
		if self.LibChev.CanMutateOwnedRegion(frame) then self:StopWindowDrag(frame) end
	end)
	self:DecorateScrollDialog(frame, title)
	self:FitScrollDialog(frame)
	self:RegisterManagedWindow(frame)
	self:ConfigureWindowController(frame, { theme = function() self:ApplyScrollDialogTheme(frame) end })
	return frame
end

function QuestTogether:QueueScrollDialogThemeRefresh()
	self:ScheduleRuntimeWork("foreign_frame_mutation", "scroll_dialog_themes", function()
		for frame in pairs(rawget(self, "scrollDialogs") or {}) do self:ApplyScrollDialogTheme(frame) end
	end, { lifetime = "ui", delay = 0, reason = "scroll dialog themes" })
end

function QuestTogether:FitScrollDialog(frame)
	if self:IsWorkBlocked("foreign_frame_mutation") or not self.LibChev.CanMutateOwnedRegion(frame) then return false end
	local parent = self:GetOwnedUIParent()
	if not self:CanAccessForeignFrame(parent) then return false end
	local sizes = {}
	for _, method in ipairs({ "GetWidth", "GetHeight" }) do
		local getter = self:GetAccessibleFrameMember(parent, method)
		if type(getter) ~= "function" then return false end
		local ok, value = pcall(getter, parent)
		value = ok and self:SafeToNumber(value) or nil
		if not value or value <= 0 then return false end
		sizes[#sizes + 1] = value
	end
	frame:SetScale(math.min(self:GetWindowScale(), sizes[1] * 0.94 / frame:GetWidth(), sizes[2] * 0.94 / frame:GetHeight()))
	return true
end

-- Rounded fill made from non-overlapping pieces: low opacity stays uniform at
-- the corners and seams. The existing QT panel asset supplies only the curve.
function QuestTogether:CreateRoundedWindowBackground(frame)
	local pieces = {}
	for i = 1, 7 do pieces[i] = frame:CreateTexture(nil, "BACKGROUND") end
	local corners = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }
	local uv = { {0,.5,0,.5}, {.5,1,0,.5}, {0,.5,.5,1}, {.5,1,.5,1} }
	for i, point in ipairs(corners) do
		pieces[i + 3]:SetTexture("Interface\\AddOns\\QuestTogether\\Media\\PanelCornerFill")
		pieces[i + 3]:SetTexCoord(unpack(uv[i]))
		pieces[i + 3]:SetSize(8, 8)
		pieces[i + 3]:SetPoint(point, frame, point)
	end
	pieces[1]:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, 0)
	pieces[1]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 0)
	pieces[2]:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -8)
	pieces[2]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 8)
	pieces[2]:SetWidth(8)
	pieces[3]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -8)
	pieces[3]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 8)
	pieces[3]:SetWidth(8)
	return pieces
end
function QuestTogether:ColorRoundedWindowBackground(pieces, color, alpha)
	for i, texture in ipairs(pieces) do
		if i <= 3 then texture:SetColorTexture(color[1], color[2], color[3], alpha)
		else texture:SetVertexColor(color[1], color[2], color[3], alpha) end
	end
end

-- Limit the background tint independently of the text or accent hue.
function QuestTogether:GetWindowClassFill(classFile, dark)
	local r, g, b = self:GetWindowClassColor(classFile, 1)
	local floor, span = dark and 0 or .68, dark and .29 or .32
	return floor + span * r, floor + span * g, floor + span * b
end

-- Decorative class accents retain their native tint. Text has its own contrast treatment.
function QuestTogether:GetWindowClassColor(classFile, lightBrightness)
	local code = self:GetClassColorCode(classFile)
	local brightness = (lightBrightness == 1 or self:GetScrollWindowTheme().dark) and 1 or lightBrightness or 0.48
	return tonumber(code:sub(5, 6), 16) / 255 * brightness,
		tonumber(code:sub(7, 8), 16) / 255 * brightness,
		tonumber(code:sub(9, 10), 16) / 255 * brightness
end
