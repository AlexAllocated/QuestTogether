-- The portfolio and its films belong to this managed dialog. A deliberate
-- play never changes which news or login announcements the player has seen.
local QT = _G.QuestTogether
local L, Lib = QT.Translate, QT.LibChev

local function Build(addon)
	local frame = addon:CreateScrollDialog(Lib.portfolioWidth + 2*addon.SCROLL_DIALOG_INSET,
		Lib.portfolioHeight + 76 + addon.WINDOW_ACTION_BOTTOM, L("More Addons by Chev"))
	if not frame then return end
	local function create(kind, parent, template)
		return addon:CreateOwnedWindowFrame(kind, nil, parent, template)
	end
	local locale = addon.localizationTestLocale or addon.locale
	local play, stop = Lib.PortfolioCinema(frame, {
		create=create, screen=addon:GetOwnedUIParent(), locale=locale, audio=addon.API,
		chocolate=function(options) return addon:NewCommercialPlayback(options) end,
		guard=function(window, control) addon:GuardGamepadWindowActions(window, {control}) end,
		present=function(window, shell)
			addon:RegisterManagedWindow(window)
			addon:PresentStandardGamepadWindow(window, "portfolio_video", nil, shell.play)
		end,
	})
	local card = Lib.CreateAddonPortfolio(frame, {
		host="QuestTogether", media=Lib.portfolioMedia, create=create,
		x=frame.contentInset, y=frame.contentTop, locale=locale,
		isLoaded=addon.API.IsAddOnLoaded,
		canEdit=function() return not addon:IsWorkBlocked("foreign_frame_mutation") end,
		loaded=L("Loaded"), copy=L("Copy CurseForge URL"),
		hint=L("Select the link, then press Ctrl+C or Command+C to copy it."),
		play=function(id) frame.player=play(id) end, stop=stop,
	})
	frame.card, frame.copy = card, card.copy
	frame.close = create("Button", frame, "UIPanelButtonTemplate")
	frame.close:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-frame.contentInset,-30)
	frame.close:SetSize(120,28)
	frame.close:SetText(L("Close"))
	frame.close:SetScript("OnClick",function() addon:DismissManagedWindow(frame) end)
	addon:GuardGamepadWindowActions(frame,card.buttons)
	addon:GuardGamepadWindowActions(frame,{card.watch,card.next,card.prev})
	addon:ConfigureWindowController(frame, { suspend=function() card:Suspend() end })
	function frame:LayoutManagedWindow() addon:FitScrollDialog(self) end
	return frame
end

function QT:OpenMoreAddons()
	if self:IsWorkBlocked("foreign_frame_mutation") then return false end
	local frame = rawget(self,"moreAddonsWindow") or Build(self)
	if not frame or not self:ApplyScrollDialogTheme(frame) then return false end
	self.moreAddonsWindow = frame
	frame:LayoutManagedWindow()
	frame:Show()
	frame:Raise()
	frame.card:Refresh()
	self:PresentStandardGamepadWindow(frame,"more_addons",nil,frame.card.buttons[frame.card.index],frame.card.view)
	return true
end
