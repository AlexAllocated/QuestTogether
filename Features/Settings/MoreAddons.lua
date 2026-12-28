-- The showcase is opened explicitly from Quick links. Watching the video here
-- is a preview and leaves the player's startup and patch-note history alone.
local QT = _G.QuestTogether
local L = QT.Translate
local icon = "Interface\\AddOns\\QuestTogether\\Media\\"

local function Build(addon)
	local frame = addon:CreateScrollDialog(656, 470, L("More Addons by Chev"))
	if not frame then return end
	local link = addon:CreateOwnedWindowFrame("EditBox", nil, frame)
	link:SetFontObject("GameFontHighlight")
	link:SetJustifyH("CENTER")
	link:SetTextInsets(8, 8, 2, 2)
	addon:AddScrollDialogLabel(frame, link)
	frame.memberPanel = link:CreateTexture(nil, "BACKGROUND")
	frame.memberPanel:SetAllPoints()
	local function Label(role, text)
		local font = role == "title" and "GameFontNormalLarge" or role == "hint" and "GameFontHighlightSmall" or "GameFontHighlight"
		local label = frame:CreateFontString(nil, "OVERLAY", font)
		label:SetText(text)
		label:SetJustifyH("LEFT")
		label:SetJustifyV("MIDDLE")
		label:SetWordWrap(true)
		addon:AddScrollDialogLabel(frame, label, (role == "title" or role == "status") and "heading" or "body")
		return label
	end
	local card = addon.LibChev.CreateAddonShowcase(frame, {
		id = "chocolatebars", icon = icon .. "ChocolateBarsIcon", label = Label, link = link,
		isLoaded = function(id) return addon.API.IsAddOnLoaded(id) end,
		canEdit = function() return not addon:IsWorkBlocked("foreign_frame_mutation") end,
		loaded = L("Loaded"),
		subtitle = L("Action bars laid out like your keyboard, mouse or keypad."),
		features = {
			{ "Interface\\Icons\\Spell_Holy_Heal", L("Drag a heal onto F. Hold Shift and drop an interrupt on the same key.") },
			{ "Interface\\Icons\\Ability_Druid_CatForm", L("See cooldowns on each key and switch abilities as you change forms.") },
			{ icon .. "QuestTogetherIcon", L("Choose ChocolateBars in QuestTogether's theme settings to match your favorite flavor.") },
		},
		hint = L("Select the link, then press Ctrl+C or Command+C to copy it."),
	})
	frame.card = card
	local function Button(x, width, title, callback)
		local button = addon:CreateOwnedWindowFrame("Button", nil, frame, "UIPanelButtonTemplate")
		button:SetPoint("BOTTOMLEFT", frame.contentInset + x, frame.contentBottom)
		button:SetSize(width, 28)
		button:SetText(title)
		button:SetScript("OnClick", callback)
		return button
	end
	frame.copy = Button(0, 218, L("Copy CurseForge URL"), function() card:SelectLink() end)
	frame.video = Button(230, 182, L("Watch video"), function()
		if frame:IsVisible() and addon:PreviewLoginAnnouncement("commercial") then
			addon:DismissManagedWindow(frame)
		end
	end)
	frame.close = Button(frame.contentWidth - 120, 120, L("Close"), function() addon:DismissManagedWindow(frame) end)
	addon:GuardGamepadWindowActions(frame, { frame.video })
	addon:ConfigureWindowController(frame, { suspend = function() card:ClearFocus() end })
	function frame:LayoutManagedWindow()
		local height = card:Layout(self.contentInset, self.contentTop, self.contentWidth)
		self:SetHeight(self.contentTop + height + 12 + 28 + self.contentBottom)
		addon:FitScrollDialog(self)
	end
	return frame
end

function QT:OpenMoreAddons()
	if self:IsWorkBlocked("foreign_frame_mutation") then return false end
	local frame = rawget(self, "moreAddonsWindow") or Build(self)
	if not frame or not self:ApplyScrollDialogTheme(frame) then return false end
	self.moreAddonsWindow = frame
	frame.card:Refresh()
	frame:LayoutManagedWindow()
	frame:Show()
	frame:Raise()
	self:PresentStandardGamepadWindow(frame, "more_addons", nil, frame.copy)
	return true
end
