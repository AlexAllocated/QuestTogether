-- LibChev owns the fullscreen reader. QT retains its input and combat lifecycle.
local QT = _G.QuestTogether
local L, Lib = QT.Translate, QT.LibChev

-- The introduction uses the same local film and controls as the catalog.
-- The portfolio itself stays closed and keeps its own selection and player.
function QT:PlayAccountIntro(intro)
	local screen = self:GetOwnedUIParent()
	local ok, err = intro:Start({
		screen=screen, locale=self.locale, audio=self.API,
		create=function(kind, owner, template) return self:CreateOwnedWindowFrame(kind, nil, owner, template) end,
		guard=function(window, control) self:GuardGamepadWindowActions(window, {control}) end,
		present=function(window, shell)
			self:RegisterManagedWindow(window)
			self:PresentStandardGamepadWindow(window, "portfolio_video", nil, shell.play, nil, "automatic")
		end,
	}, function()
		if not self.isLoggingOut and self:IsWelcomeSetupPending() then self:InitializePresetWelcome(true) end
	end)
	if err then self:RecordDiagnosticError("welcome", err) end
	return ok
end

local function Build(addon)
	local parent = addon:GetOwnedUIParent()
	if not addon:CanAccessForeignFrame(parent) then return end
	local function create(kind, owner, template)
		return addon:CreateOwnedWindowFrame(kind, nil, owner, template)
	end
	local frame = create("Frame",parent)
	if not Lib.CanMutateOwnedRegion(frame) then return end
	local locale = addon.localizationTestLocale or addon.locale
	local play, stop = Lib.PortfolioCinema(frame, {
		create=create, screen=parent, locale=locale, audio=addon.API,
		chocolate=function(options) return addon:NewCommercialPlayback(options) end,
		guard=function(window, control) addon:GuardGamepadWindowActions(window, {control}) end,
		present=function(window, shell)
			addon:RegisterManagedWindow(window)
			addon:PresentStandardGamepadWindow(window, "portfolio_video", nil, shell.play)
		end,
	})
	Lib.NewPortfolioWindow(parent, {
		window=frame, host="QuestTogether", media=Lib.portfolioMedia, create=create,
		title=L("More Addons by Chev"), locale=locale, isLoaded=addon.API.IsAddOnLoaded,
		scale=function() return addon:GetWindowScale() end,
		reduceMotion=function() return addon:GetOption("reduceMotion")==true end,
		dismiss=function() addon:DismissManagedWindow(frame) end,
		canEdit=function() return not addon:IsWorkBlocked("foreign_frame_mutation") end,
		loaded=L("Loaded"), copy=L("Copy CurseForge URL"),
		hint=L("Select the link, then press Ctrl+C or Command+C to copy it."),
		play=function(id) frame.player=play(id) end, stop=stop,
	})
	local card = frame.card
	addon:GuardGamepadWindowActions(frame,card.buttons)
	addon:GuardGamepadWindowActions(frame,{card.watch,card.next,card.prev})
	-- Register a custom layout so the movable window fitter never replaces
	-- the screen anchors when restoring profiles or changing UI scale.
	addon:RegisterManagedWindow(frame,nil,nil,nil,nil,frame.LayoutManagedWindow)
	return frame
end

function QT:OpenMoreAddons()
	if self:IsWorkBlocked("foreign_frame_mutation") then return false end
	local frame = rawget(self,"moreAddonsWindow") or Build(self)
	if not frame or not self:CanMutateOwnedUI(frame) then return false end
	self.moreAddonsWindow = frame
	if not frame:Open() then return false end
	self:PresentStandardGamepadWindow(frame,"more_addons",nil,frame.card.buttons[frame.card.index],frame.card.view)
	return true
end
