local QT = _G.QuestTogether
local function Fixture()
	local a = setmetatable({ isEnabled = true, db = { profile = {} }, options = {}, runtimeStateStore = nil }, { __index = QT })
	local clock = QT:CreateTestClock(0)
	a.audioCues = {}
	function a:PlayAudioCue(key, identity)
		self.audioCues[#self.audioCues + 1] = { key = key, identity = identity }
	end
	a.API = {
		Delay = function(delay, run)
			clock:After(delay, run)
		end,
	}
	function a:IsRuntimeRestricted()
		return self.blocked == true
	end
	function a:IsWorkBlocked()
		return self.blocked == true
	end
	function a:IsMapTooltipSensitiveStateActive()
		return false
	end
	function a:GetOption(key)
		return self.options[key]
	end
	function a:CreateOwnedUICleanupFrame()
		return QT:CreateTestUIRegion(self)
	end
	function a:CreateRuntimeUIWorkFrame()
		-- This parentless observer has no protected geometry or feature UI.
		return QT:CreateTestUIRegion({})
	end
	function a:CreateLocationPinFrame(_, _, parent)
		return QT:CreateTestUIRegion(self, parent)
	end
	function a:CreateOwnedWindowFrame(kind, _, parent, template)
		return QT:ApplyTestUITemplate(QT:CreateTestUIRegion(self, parent, kind), template)
	end
	local root = QT:CreateTestUIRegion(a)
	root:SetSize(1920, 1080)
	function a:GetOwnedUIParent()
		return root
	end
	function a:GetLocationPinTooltipParent()
		return root
	end
	function a:GetReleaseNotesUIParent() return root end
	function a:CreateReleaseNotesWakeFrame() return QT:CreateTestUIRegion(self) end
	return a, clock, root
end

QT:RegisterTest("welcome cards apply once keyboard chooses presets and closing manual setup cancels", function()
	local a = Fixture()
	a.hasLoggedIn = true
	a.db = { profile = QT:DeepCopy(QT.DEFAULTS.profile), global = {welcomeSetupComplete = false} }
	a.GetOption = QT.GetOption
	a.API.IsPartyQuestKeyboardInputBlocked = function() return false end
	function a:ApplySettingsTransaction() self.applies = (self.applies or 0) + 1; return true end
	function a:RefreshOptionsWindow() end
	function a:OnLogin() self.logins = (self.logins or 0) + 1 end
	function a:GetAddonVersion() return "10.1.0" end
	assert(a:IsPresetSetupActive(), "companion must wait even before setup opens")
	assert(a:OpenPresetWindow())
	local frame = a.presetWindow
	assert(frame.selected == "full" and #frame.cards == 4 and frame.future:GetChecked())
	local key = frame:GetScript("OnKeyDown")
	key(frame, "SPACE"); assert(frame.future:GetChecked() and not frame.future:IsEnabled())
	key(frame, "DOWN"); key(frame, "DOWN"); key(frame, "DOWN")
	assert(frame.selected == "kid")
	key(frame, "ENTER")
	assert(not frame:IsShown() and a:GetMatchingPreset() == "kid" and a.logins == 1)
	assert(a:GetOption("autoThankBuffs") and a:GetOption("emoteOnQuestCompletion"))
	assert(not a:IsPresetSetupActive())
	assert(a:OpenPresetWindow())
	assert(a:IsPresetSetupActive(), "manual setup also occupies the screen")
	frame.cards[1]:Click()
	frame.close:Click()
	assert(a:GetMatchingPreset() == "kid" and not frame:IsShown())
	a.db.global.welcomeSetupComplete = false
	assert(a:OpenPresetWindow())
	frame.close:Click()
	assert(a:GetMatchingPreset() == "full" and a.logins == 2 and not frame:IsShown())
	a.db.global.welcomeSetupComplete = false
	assert(a:OpenPresetWindow())
	frame:GetScript("OnKeyDown")(frame, "ESCAPE")
	assert(not frame:IsShown() and not a:IsWelcomeSetupPending())
	if a.presetWakeFrame then
		local update = a.presetWakeFrame:GetScript("OnUpdate")
		if update then update(a.presetWakeFrame, 1) end
	end
	assert(not frame:IsShown(), "a stale wake must not reopen completed welcome")
	assert((a.invalidCalls or 0) == 0)
end)

QT:RegisterTest("welcome preset details browse without applying and scroll through every setting", function()
	local a = Fixture()
	a.hasLoggedIn = true
	a.db = { profile = QT:DeepCopy(QT.DEFAULTS.profile), global = {welcomeSetupComplete = true} }
	a.GetOption = QT.GetOption
	a.API.IsPartyQuestKeyboardInputBlocked = function() return false end
	function a:RefreshOptionsWindow() end
	function a:ApplySettingsTransaction() error("browsing must not apply a preset") end
	assert(a:OpenPresetWindow())
	local frame = a.presetWindow
	local height, scale = frame:GetHeight(), frame:GetScale()
	local key = frame:GetScript("OnKeyDown")
	local initial = frame.scrollMaximum
	for _, card in ipairs(frame.cards) do
		card.expand:Click()
		assert(frame.selected == "full" and frame.expandedPreset == card.id and card.details:IsShown())
		assert(frame:GetHeight() == height and frame:GetScale() == scale, "details must scroll, not shrink the dialog")
		assert(frame.scrollMaximum > initial and #card.detailRows > 39)
		local count = 0
		for _, row in ipairs(card.detailRows) do if row.key then count = count + 1 end end
		local expected = 0
		for _ in pairs(a:GetPresetValues(card.id)) do expected = expected + 1 end
		assert(count == expected)
		local top = frame.scrollOffset
		key(frame, "PAGEDOWN"); assert(frame.scrollOffset > top)
		frame.scroll:SetVerticalScroll(frame.scrollMaximum)
		frame.scroll:GetScript("OnVerticalScroll")(frame.scroll, frame.scrollMaximum)
		assert(frame.scrollOffset == frame.scrollMaximum and frame.scrollBar.qtScrollMaximum == frame.scrollMaximum)
		card.expand:Click()
		assert(not frame.expandedPreset and not card.details:IsShown() and frame.scrollOffset <= frame.scrollMaximum)
	end
	frame.cards[2].expand:Click(); frame.cards[4].expand:Click()
	assert(not frame.cards[2].details:IsShown() and frame.cards[4].details:IsShown() and frame.selected == "full")
	a.blocked = true
	frame.cards[1].expand:Click(); assert(frame.expandedPreset == "kid")
	a.blocked = false
	key(frame, "DOWN"); key(frame, "RIGHT")
	assert(frame.selected == "quiet" and frame.expandedPreset == "quiet")
	key(frame, "LEFT"); assert(not frame.expandedPreset)
	frame.close:Click()
	assert(a:GetMatchingPreset() == "full" and not frame:IsShown())
	assert(a:OpenPresetWindow() and frame.scrollOffset == 0 and not frame.expandedPreset)
	a.db.profile = QT:DeepCopy(a.db.profile)
	frame.cards[4].expand:Click(); assert(not frame.expandedPreset)
	assert((a.invalidCalls or 0) == 0)
end, { locale = "client" })

QT:RegisterTest("welcome ignores stale profile actions and keyboard input owned by another surface", function()
	local a = Fixture()
	a.hasLoggedIn = true
	a.db = { profile = QT:DeepCopy(QT.DEFAULTS.profile), global = {welcomeSetupComplete = true} }
	a.GetOption = QT.GetOption
	function a:RefreshOptionsWindow() end
	assert(a:OpenPresetWindow())
	local frame = a.presetWindow
	a.API.IsPartyQuestKeyboardInputBlocked = function() return true end
	frame:GetScript("OnKeyDown")(frame, "DOWN")
	assert(frame.selected == "full")
	a.db.profile = QT:DeepCopy(a.db.profile)
	frame.cards[4]:Click(); frame.apply:Click()
	assert(a:GetOption("automaticLeaderFocus") == false and frame.selected == "full")
	a.blocked = true
	assert(not a:OpenPresetWindow())
	assert((a.invalidCalls or 0) == 0)
end)

QT:RegisterTest("runtime timing modes keep next-frame discovery separate and bound refresh deadlines", function()
	local a, clock = Fixture()
	local calls = {}
	a:ScheduleRuntimeWork("example", "inline", function()
		calls[#calls + 1] = "inline"
	end, { mode = "immediate" })
	a:ScheduleRuntimeWork("example", "next", function()
		calls[#calls + 1] = "next"
	end, { mode = "nextFrame" })
	assert(#calls == 1 and calls[1] == "inline")
	a:FlushDeferredWork("restriction release")
	assert(#calls == 1, "a flush cannot make the next frame due")
	clock:Advance(0)
	assert(#calls == 2 and calls[2] == "next")
	local count = 0
	local function Refresh()
		count = count + 1
	end
	a:ScheduleRuntimeWork("example", "bounded", Refresh, { mode = "bounded", delay = 1 })
	clock:Advance(0.75)
	a:ScheduleRuntimeWork("example", "bounded", Refresh, { mode = "bounded", delay = 1 })
	clock:Advance(0.25)
	assert(count == 1, "new events must not postpone the original deadline")
end)

QT:RegisterTest("runtime owner cancellation retires timers while cleanup has its own enablement lifetime", function()
	local a, clock = Fixture()
	local calls = 0
	local owner = a:NewRuntimeWorkOwner()
	a:ScheduleRuntimeWork("example", "owned", function()
		calls = calls + 1
	end, { owner = owner, mode = "nextFrame" })
	a:CancelRuntimeWorkOwner(owner)
	clock:Advance(0)
	assert(calls == 0 and not next(a:GetDeferredWorkStateStore().entries))
	assert(not a:ScheduleRuntimeWork("example", "owned", function() end, { owner = owner }))
	a.isEnabled, a.blocked = false, true
	a:ScheduleRuntimeWork("example", "cleanup", function()
		calls = calls + 1
	end, { lifetime = "cleanup", mode = "nextFrame" })
	clock:Advance(0)
	assert(calls == 0)
	a.blocked = false
	a:FlushDeferredWork("restriction ended while disabled")
	assert(calls == 1)
	a.isEnabled = true
	local retiredCalls = 0
	a:ScheduleRuntimeWork("example", "reset", function()
		retiredCalls = retiredCalls + 1
	end, { mode = "nextFrame" })
	a:ResetRuntimeWorkStateStore()
	clock:Advance(0)
	assert(retiredCalls == 0, "reset work must not execute, even behind the scheduler's error boundary")
end)

QT:RegisterTest("owned UI teardown survives disable and never hides a reused region", function()
	local a, _, root = Fixture()
	local child = QT:CreateTestUIRegion(a, root)
	root.forbidden, a.isEnabled = true, false
	assert(not a:HideOwnedUI(child))
	local cleanup = a:GetOwnedUICleanupState()
	assert(cleanup.pending[child])
	root.forbidden = false
	cleanup.driver.scripts.OnUpdate(cleanup.driver, 0.3)
	assert(not child:IsShown() and not next(cleanup.pending))
	a:CallOwnedUI(child, "Show")
	root.protected = true
	a:HideOwnedUI(child)
	local staleTick = cleanup.driver.scripts.OnUpdate
	root.protected = false
	a:CallOwnedUI(child, "Show")
	staleTick(cleanup.driver, 0.3)
	assert(child:IsShown() and not next(cleanup.pending))
	assert((a.invalidCalls or 0) == 0)
end)

QT:RegisterTest("managed windows distinguish inherited hiding explicit dismissal and request retirement", function()
	local a, _, root = Fixture()
	local frame = QT:CreateTestUIRegion(a, root)
	local dismissed, suspended, nativeHide = 0, 0, 0
	a:ConfigureWindowController(frame, {
		dismiss = function()
			dismissed = dismissed + 1
		end,
		suspend = function()
			suspended = suspended + 1
		end,
	})
	-- HookScript survives a later feature SetScript, as it does in the client.
	frame:SetScript("OnHide", function()
		nativeHide = nativeHide + 1
	end)
	root:Hide()
	assert(frame:IsShown() and not frame:IsVisible() and dismissed == 0 and suspended == 1 and nativeHide == 1)
	a:DismissManagedWindow(frame)
	assert(not frame:IsShown() and dismissed == 1)
	a:DismissManagedWindow(frame)
	assert(dismissed == 1)
	root:Show()
	frame:Show()
	frame:Hide()
	assert(dismissed == 2)
	local declined = 0
	a:ConfigureRequestPrompt(frame, function()
		declined = declined + 1
	end)
	frame.request = {}
	frame:Show()
	root:Hide()
	a:DismissManagedWindow(frame, "escape")
	assert(declined == 1)
	root:Show()
	frame:Show()
	frame.request = nil
	a:HideOwnedUI(frame)
	assert(declined == 1, "retiring a request must not acknowledge a different request")
end)

QT:RegisterTest(
	"nameplate presenter cannot resolve tooltips inline and presentation does not retire discovery",
	function()
		local clock = QT:CreateTestClock()
		QT.isEnabled = true
		QT.API = {
			Delay = function(delay, run)
				clock:After(delay, run)
			end,
		}
		function QT:IsWorkBlocked()
			return false
		end
		function QT:IsNameplateUnitPlayer()
			return false
		end
		function QT:GetNameplateTooltipScanGuid()
			return "Creature-1"
		end
		function QT:TryResolveNameplateQuestObjectiveState()
			return false
		end
		function QT:HideNameplateIcon() end
		function QT:GetAccessibleNameplateFrameForUnit()
			return nil
		end
		function QT:MaybeScheduleNameplateTooltipRetry() end
		local scans = 0
		function QT:ResolveNameplateQuestStateForUnitToken()
			scans = scans + 1
		end
		local plate = { UnitFrame = { unit = "nameplate1" } }
		QT:RefreshNameplateIcon(plate)
		assert(scans == 0)
		QT:ScheduleNameplateRefresh("nameplate1")
		clock:Advance(0)
		assert(scans == 1, "presentation must not invalidate the queued resolver")
		QT:ScheduleNameplateTooltipResolution("nameplate1", "Creature-1", 0)
		local identities = QT:GetNameplateStateStore().identityGenerationByUnitToken
		identities.nameplate1 = (identities.nameplate1 or 0) + 1
		clock:Advance(0)
		assert(scans == 1, "a replaced identity must invalidate the queued resolver")
	end
)

QT:RegisterTest(
	"profile application repaints an already open focus dialog through the shared settings effect",
	function()
		local a, clock = Fixture()
		a.db.profile = QT:DeepCopy(QT.DEFAULTS.profile)
		a.db.global = {}
		a.GetOption = QT.GetOption
		a.hasLoggedIn = false
		-- Only unrelated domain effects are replaced; real profile transaction,
		-- work scheduler, chrome, controller, frame tree and theme refresh all run.
		for _, method in ipairs({
			"CancelDeveloperDiagnosticReplies",
			"RefreshPartyRoster",
			"QueuePartyNavigationUpdate",
			"RefreshPlayerLocationPins",
			"QueueReleaseNotesThemeRefresh",
			"QueuePartyQuestCompareRender",
			"UpdatePartyChatReminder",
			"BroadcastQuestPartnerStatus",
			"RefreshMinimapPartnerGlow",
			"OnPlayerLocationOptionsChanged",
			"RefreshMinimapButton",
			"EnsureQuestLogChatFrame",
			"CloseQuestLogChatFrame",
			"RefreshActiveAnnouncementBubbles",
			"RefreshPersonalBubbleAnchorVisualState",
			"RefreshPersonalBubbleEditModeDialog",
			"RefreshNameplateAugmentation",
			"RefreshOptionsWindow",
			"RefreshProfilesWindow",
		}) do
			a[method] = function() end
		end
		local choice = function() end
		assert(a:ShowPartyFocusChangeDialog("Friend-Realm", choice, false))
		local frame = a.partyFocusChangeDialog
		assert(frame.strata == "TOOLTIP" and frame:GetFrameLevel() == 200)
		assert(frame.scrollPieces[1].vertexColor[1] == 0.14)
		a.db.profile = QT:DeepCopy(a.db.profile)
		a.db.profile.lightMode = true
		assert(a:ApplyActiveProfileState("switch"))
		clock:Advance(0)
		assert(frame:IsShown() and frame.scrollPieces[1].vertexColor[1] == 1)
		assert(frame.confirmAction == choice, "theme application must preserve the open request")
		assert(a:SetOption("lightMode", false))
		assert(frame.scrollPieces[1].vertexColor[1] == 0.14)
		assert((a.invalidCalls or 0) == 0)
	end
)

QT:RegisterTest("focus dialogs cancel each retired choice once and never cancel acceptance", function()
	for _, exit in ipairs({ "cancel", "close", "escape", "hide" }) do
		local a, _, parent = Fixture()
		local accepted, cancelled = 0, 0
		assert(a:ShowPartyFocusChangeDialog("Friend-Realm", function() accepted = accepted + 1 end,
			false, false, function() cancelled = cancelled + 1 end))
		local frame = a.partyFocusChangeDialog
		assert(#a.audioCues == 1 and a.audioCues[1].key == "attention")
		parent:Hide(); parent:Show()
		a:PlayPromptAttentionAudio(frame, frame.focusChoice)
		assert(#a.audioCues == 1, "resuming or repainting the same choice must stay quiet")
		assert(cancelled == 0, "inherited hiding only suspends a choice")
		if exit == "escape" then frame.escapeAction()
		elseif exit == "hide" then frame:Hide()
		else frame[exit].scripts.OnClick() end
		frame.escapeAction()
		assert(cancelled == 1 and accepted == 0 and frame.cancelAction == nil)
		assert(a:ShowPartyFocusChangeDialog("Friend-Realm", function() accepted = accepted + 1 end,
			false, false, function() cancelled = cancelled + 1 end))
		assert(#a.audioCues == 2, "a new choice may call for attention again")
		frame.confirm.scripts.OnClick()
		assert(cancelled == 1 and accepted == 1)
	end
	local a = Fixture()
	a:ShowPartyFocusChangeDialog("Preview-Realm", function() end, true)
	assert(#a.audioCues == 0, "dialog previews are silent")
	local oldCancelled, newCancelled = 0, 0
	a:ShowPartyFocusChangeDialog("First-Realm", function() end, false, false, function()
		oldCancelled = oldCancelled + 1
	end)
	local staleConfirm = a.partyFocusChangeDialog.confirm:GetScript("OnClick")
	local staleCancel = a.partyFocusChangeDialog.cancel:GetScript("OnClick")
	a:ShowPartyFocusChangeDialog("Second-Realm", function() end, false, false, function()
		newCancelled = newCancelled + 1
	end)
	staleConfirm(); staleCancel()
	assert(a.partyFocusChangeDialog.focusChoice and a.partyFocusChangeDialog:IsShown(), "retired callbacks affected the successor choice")
	assert(oldCancelled == 1 and newCancelled == 0)
	a.partyFocusChangeDialog.escapeAction()
	assert(oldCancelled == 1 and newCancelled == 1)
	local successor = function() end
	a:ShowPartyFocusChangeDialog("First-Realm", function() end, false, false, function()
		a:ShowPartyFocusChangeDialog("Successor-Realm", successor)
	end)
	assert(a:ShowPartyFocusChangeDialog("Replaced-Realm", function() end) == false)
	assert(a.partyFocusChangeDialog.confirmAction == successor, "retirement must not overwrite a reentrant successor")
end)

QT:RegisterTest("focus suggestion buttons retain choice identity and automatic mode hides local override", function()
	local a = Fixture()
	local suggested, changed, cancelled = 0, 0, 0
	local function Show(automatic)
		assert(a:ShowPartyFocusChangeDialog("Friend-Realm", function() changed = changed + 1 end,
			false, false, function() cancelled = cancelled + 1 end,
			function() suggested = suggested + 1 end, automatic))
	end
	Show(false)
	local frame = a.partyFocusChangeDialog
	assert(frame.confirm:IsShown() and frame.suggest:IsShown())
	local stale = frame.suggest:GetScript("OnClick")
	Show(true)
	assert(not frame.confirm:IsShown() and frame.suggest:IsShown())
	stale(); assert(suggested == 0)
	frame.suggest:GetScript("OnClick")()
	assert(suggested == 1 and changed == 0 and cancelled == 1 and not frame:IsShown())
	Show(false); frame.cancel:GetScript("OnClick")()
	assert(cancelled == 2 and suggested == 1)
end)

local function FocusFollowFixture()
	local a, clock = Fixture()
	a.db.profile = QT:DeepCopy(QT.DEFAULTS.profile)
	a.activeProfileKey = "First"
	a.API.GetTime = function() return clock.now end
	a.nativeFocus = 123
	a.API.GetActiveTrackedQuestID = function() return a.nativeFocus end
	a.followCalls = 0
	a.partyFocusController = { IsActive = function() return true end }
	a.partyNavigationState = { peers = { ["Friend-Realm"] = { questID = 123, at = 0 } } }
	function a:NormalizeMemberName(name) return name end
	function a:IsSelfSender(name) return name == "Self-Realm" end
	function a:IsGroupedSender(name) return name == "Friend-Realm" and not self.departed end
	function a:IsIgnoredPlayerName() return self.ignored == true end
	function a:GetPartyNavigationRoute() return self.isEnabled and not self.isLoggingOut and "PARTY" or nil end
	function a:WouldPartyQuestFollowCycle() return self.cycle == true end
	function a:GetPartyQuestFollowTarget()
		local state = self.partyNavigationState
		return state and state.following, state and state.followToken
	end
	function a:FollowPartyQuestFocus(name)
		self.followCalls = self.followCalls + 1
		if self.failFollow then return false end
		self.partyNavigationState.following, self.partyNavigationState.followToken = name, {}
		return true
	end
	function a:ApplySettingsTransaction() return true end
	return a, clock
end

QT:RegisterTest("focus dot confirmation follows only current choices and remembers only successful consent", function()
	local a = FocusFollowFixture()
	assert(a.db.profile.skipPartyFocusFollowConfirmation == false)
	assert(a:RequestPartyQuestFocusFollow("Friend-Realm"))
	local frame = a.partyFocusFollowDialog
	assert(frame.strata == "TOOLTIP" and frame:GetFrameLevel() == 200)
	assert(frame:IsShown() and not frame.remember:GetChecked() and a.followCalls == 0)
	frame.remember:SetChecked(true)
	frame.cancel.scripts.OnClick()
	assert(a.followCalls == 0 and not a.db.profile.skipPartyFocusFollowConfirmation)
	assert(a:RequestPartyQuestFocusFollow("Friend-Realm"))
	assert(not frame.remember:GetChecked(), "cancelled checkbox state must not carry forward")
	frame.remember:SetChecked(true)
	a.failFollow = true
	frame.confirm.scripts.OnClick()
	assert(a.followCalls == 1 and not a.db.profile.skipPartyFocusFollowConfirmation)
	a.failFollow = nil
	assert(a:RequestPartyQuestFocusFollow("Friend-Realm"))
	frame.remember:SetChecked(true)
	frame.confirm.scripts.OnClick()
	assert(a.followCalls == 2 and a.db.profile.skipPartyFocusFollowConfirmation == true)
	assert(not frame:IsShown() and a.partyFocusFollowRequest == nil)
	assert(a:RequestPartyQuestFocusFollow("Friend-Realm"))
	assert(a.followCalls == 3 and not frame:IsShown(), "remembered consent skips the prompt")
	a.db.profile, a.activeProfileKey = QT:DeepCopy(QT.DEFAULTS.profile), "Second"
	assert(a:RequestPartyQuestFocusFollow("Friend-Realm"))
	assert(frame:IsShown() and a.followCalls == 3, "other profiles still require consent")
	local profile, stale = a.db.profile, frame.confirmAction
	a.db.profile, a.activeProfileKey = QT:DeepCopy(QT.DEFAULTS.profile), "Third"
	assert(a:ApplyActiveProfileState("switch"))
	assert(not frame:IsShown() and a.partyFocusFollowRequest == nil)
	a.db.profile, a.activeProfileKey = profile, "Second"
	assert(stale(true) == false and a.followCalls == 3, "returning to an old profile must not revive its prompt")
end)

QT:RegisterTest("focus dot delayed acceptance rejects retired lifetimes peers profiles and follow decisions", function()
	local mutations = {
		function(a) a.isEnabled = false end,
		function(a) a.isLoggingOut = true end,
		function(a) a.blocked = true end,
		function(a) a.departed = true end,
		function(a) a.ignored = true end,
		function(a) a.cycle = true end,
		function(a) a.partyNavigationState.peers["Friend-Realm"].questID = 0 end,
		function(a) a.partyNavigationState.peers["Friend-Realm"].at = -91 end,
		function(a) a.db.profile = QT:DeepCopy(a.db.profile) end,
		function(a) a.activeProfileKey = "Other" end,
		function(a) a:GetRuntimeWorkStateStore().deferredWorkState = QT.LibChev.NewWorkState() end,
		function(a) a.partyNavigationState = { peers = a.partyNavigationState.peers } end,
		function(a) a.partyNavigationState.following, a.partyNavigationState.followToken = "Other-Realm", {} end,
		-- Following and then stopping another player returns to no target, but
		-- the retained token still records that newer user decision.
		function(a) a.partyNavigationState.following, a.partyNavigationState.followToken = nil, {} end,
		function(a) a.partyFocusController.choice = {} end,
		function(a) a.nativeFocus = 456 end,
		function(a) a.API.GetActiveTrackedQuestID = function() error("native focus unavailable") end end,
	}
	for _, mutate in ipairs(mutations) do
		local a = FocusFollowFixture()
		assert(a:RequestPartyQuestFocusFollow("Friend-Realm"))
		local stale = a.partyFocusFollowDialog.confirmAction
		mutate(a)
		assert(stale(true) == false and a.followCalls == 0 and not a.db.profile.skipPartyFocusFollowConfirmation)
	end
	local a = FocusFollowFixture()
	assert(a:RequestPartyQuestFocusFollow("Friend-Realm"))
	local stale = a.partyFocusFollowDialog.confirmAction
	assert(a:RequestPartyQuestFocusFollow("Friend-Realm"))
	assert(stale(true) == false and a.followCalls == 0)
	a.partyFocusFollowDialog.confirm.scripts.OnClick()
	assert(a.followCalls == 1 and not a.db.profile.skipPartyFocusFollowConfirmation)
end)

QT:RegisterTest("older follow-start consent cannot replace a newer native or controller focus choice", function()
	for _, scenario in ipairs({ "pending manual choice", "before tracking event", "not following", "followed player advances" }) do
		local a = FocusFollowFixture()
		a.nativeFocus = 1
		a.partyNavigationState.peers = { Alice = { questID = 1, at = 0 }, Bob = { questID = 2, at = 0 } }
		function a:IsGroupedSender(name) return self.partyNavigationState.peers[name] ~= nil end
		local controller = a:CreatePartyFocusController({
			state = function() return a.partyNavigationState end,
			peek = function() return a.partyNavigationState end,
			ownName = function() return "Self-Realm" end,
			normalize = function(name) return name end,
			peer = function(name) return a:GetPartyNavigationPeer(name) end,
			member = function(name) return a:IsGroupedSender(name) end,
			ignored = function() return false end,
			raid = function() return false end,
			groupInvalid = function() return false end,
			loggingOut = function() return false end,
			restricted = function() return false end,
			blocked = function() return false end,
			active = function() return true end,
			currentQuest = function() return a.nativeFocus end,
			native = function() return { questID = a.nativeFocus } end,
			readable = function() return true end,
			owns = function() return true end,
			setQuest = function(id) a.nativeFocus = id; return true end,
			questID = function(id) return id end,
			save = function() end, publish = function() end, changed = function() end,
			confirm = function(name, accept, cancel) return a:ShowPartyFocusChangeDialog(name, accept, nil, nil, cancel) end,
		})
		a.partyFocusController = controller
		a.FollowPartyQuestFocus = QT.FollowPartyQuestFocus
		a.WouldPartyQuestFollowCycle = QT.WouldPartyQuestFollowCycle
		if scenario ~= "not following" then assert(controller:Follow("Alice")) end
		assert(a:RequestPartyQuestFocusFollow("Bob"))
		local older = a.partyFocusFollowDialog.confirmAction
		if scenario == "followed player advances" then
			a.partyNavigationState.peers.Alice.questID = 4
			controller:Apply()
			assert(a.nativeFocus == 4 and a.partyNavigationState.expectedQuest == 4)
		else
			a.nativeFocus = 3
		end
		if scenario == "pending manual choice" then
			controller:OnTrackingChanged(); controller:ObserveNative()
			assert(controller.choice and controller.choice.nativeOverride)
		end
		if scenario == "followed player advances" then
			assert(older(true) == true, "automatic following must not revoke consent to follow another player")
			assert(a.nativeFocus == 2 and controller:GetTarget() == "Bob")
			assert(a.db.profile.skipPartyFocusFollowConfirmation)
		else
			local newer = controller.choice
			assert(older(true) == false)
			assert(a.nativeFocus == 3 and controller.choice == newer)
			assert(controller:GetTarget() == (scenario ~= "not following" and "Alice" or nil))
			assert(not a.db.profile.skipPartyFocusFollowConfirmation)
		end
	end
end)

QT:RegisterTest("owned UI retirement batches retries and contains a failed completion callback", function()
	local a = Fixture()
	local checks = 0
	local regions = {}
	for index = 1, 64 do
		local region = QT:CreateTestUIRegion(a)
		regions[index] = region
		a:QueueOwnedUICleanup(
			region,
			function(r)
				r:Hide()
			end,
			nil,
			function()
				checks = checks + 1
				return false
			end
		)
	end
	assert(checks == 64, "queueing a batch must not rescan every pending marker")
	a:FlushOwnedUICleanup()
	assert(checks == 128)
	for _, region in ipairs(regions) do
		a:CancelOwnedUICleanup(region)
	end
	local frame = QT:CreateTestUIRegion(a)
	function a:RecordDiagnosticError()
		self.cleanupError = true
	end
	a:QueueOwnedUICleanup(frame, function(r)
		r:Hide()
	end, function()
		error("failed completion")
	end)
	assert(a.cleanupError and not a:GetOwnedUICleanupState().flushing and not next(a:GetOwnedUICleanupState().pending))
end)

QT:RegisterTest("settings and minimap tooltip retirement shares cleanup and fences reused hover sessions", function()
	for _, kind in ipairs({ "Settings", "Minimap" }) do
		local a, _, root = Fixture()
		function a:GetSettingsTooltipParent()
			return root
		end
		function a:CreateSettingsTooltipFrame(parent)
			return QT:CreateTestUIRegion(self, parent)
		end
		function a:GetSettingsTooltipCursorPosition() return nil end
		function a:GetMinimapTooltipParent()
			return root
		end
		function a:CreateMinimapUIFrame(_, _, parent)
			return QT:CreateTestUIRegion(self, parent)
		end
		function a:RefreshMinimapTooltipStatus() end
		local oldAnchor, newAnchor = QT:CreateTestUIRegion(a, root), QT:CreateTestUIRegion(a, root)
		local show, hide = a["Show" .. kind .. "Tooltip"], a["Hide" .. kind .. "Tooltip"]
		show(a, oldAnchor, "A setting", "Some help")
		local tooltip = a[kind == "Settings" and "settingsTooltip" or "minimapTooltip"]
		local staleTick = tooltip.scripts.OnUpdate
		tooltip.forbidden = true
		a.isEnabled = false
		hide(a)
		local cleanup = a:GetOwnedUICleanupState()
		assert(cleanup.pending[tooltip])
		tooltip.forbidden = false
		cleanup.driver.scripts.OnUpdate(cleanup.driver, 0.3)
		assert(not tooltip:IsShown() and not tooltip.scripts.OnUpdate)
		a.isEnabled = true
		show(a, oldAnchor, "A setting", "Some help")
		tooltip.protected = true
		hide(a)
		tooltip.protected = false
		show(a, newAnchor, "Another setting", "More help")
		oldAnchor.forbidden = true
		staleTick(tooltip, 1)
		a:FlushOwnedUICleanup()
		assert(tooltip:IsShown() and not cleanup.pending[tooltip])
		assert((a.invalidCalls or 0) == 0)
	end
end)

QT:RegisterTest("same-key synchronous successor retains its own work owner", function()
	local a, clock = Fixture()
	local first, successor = a:NewRuntimeWorkOwner(), a:NewRuntimeWorkOwner()
	local calls = 0
	a:ScheduleRuntimeWork("example", "same", function()
		a:ScheduleRuntimeWork("example", "same", function()
			calls = calls + 1
		end, { mode = "nextFrame", owner = successor })
	end, { owner = first })
	a:CancelRuntimeWorkOwner(first)
	clock:Advance(0)
	assert(calls == 1)
end)

QT:RegisterTest("nameplate readiness refresh coalesces and respects restrictions and lifetimes", function()
	local a, clock = Fixture()
	local snapshots, paints = 0, 0
	function a:RebuildQuestSnapshotStore() snapshots = snapshots + 1; return {} end
	function a:ReconcileQuestTracking() end
	function a:RefreshNameplatesForQuestStateChange() paints = paints + 1 end
	a.blocked = true
	a:ScheduleDeferredNameplateQuestStateRefresh("startup", 1)
	a:ScheduleDeferredNameplateQuestStateRefresh("quest data ready", 1)
	clock:Advance(2)
	assert(snapshots == 0 and paints == 0)
	a.blocked = false
	a:FlushDeferredWork("restriction ended")
	assert(snapshots == 1 and paints == 1)
	a:ScheduleDeferredNameplateQuestStateRefresh("old lifetime", 1)
	a:ResetRuntimeWorkStateStore()
	a:ScheduleDeferredNameplateQuestStateRefresh("new lifetime", 1)
	clock:Advance(6)
	assert(snapshots == 2 and paints == 2 and not next(a:GetDeferredWorkStateStore().entries))
end)

QT:RegisterTest("UI work survives disabled runtime resets and stops polling after completion or cancellation", function()
	local a, clock = Fixture()
	local featureCalls, uiCalls, cancelledCalls = 0, 0, 0
	a.blocked = true
	a:ScheduleRuntimeWork("foreign_frame_mutation", "feature", function() featureCalls = featureCalls + 1 end)
	a:ScheduleRuntimeWork("foreign_frame_mutation", "window", function() uiCalls = uiCalls + 1 end,
		{ lifetime = "ui", delay = 0 })
	local owner = a:NewRuntimeWorkOwner()
	a:ScheduleRuntimeWork("foreign_frame_mutation", "retired-window", function()
		cancelledCalls = cancelledCalls + 1
	end, { lifetime = "ui", mode = "nextFrame", owner = owner })
	a:CancelRuntimeWorkOwner(owner)
	local driver = a.runtimeUIWorkFrame
	assert(driver.scripts.OnUpdate and featureCalls == 0 and uiCalls == 0)
	a.isEnabled = false
	a:ResetRuntimeWorkStateStore()
	driver.scripts.OnUpdate(driver, 0.3)
	assert(uiCalls == 0, "UI lifetime must still obey restrictions")
	a.blocked = false
	driver.scripts.OnUpdate(driver, 0.3)
	assert(uiCalls == 1 and featureCalls == 0)
	assert(not driver.scripts.OnUpdate and not next(a:GetRuntimeUIWorkState().entries))
	clock:Advance(0)
	a.isEnabled = true
	a:FlushDeferredWork("enabled again")
	assert(featureCalls == 0, "disabled feature work must remain retired")
	local lastOwner = a:NewRuntimeWorkOwner()
	a.blocked = true
	a:ScheduleRuntimeWork("foreign_frame_mutation", "last-window", function()
		cancelledCalls = cancelledCalls + 1
	end, { lifetime = "ui", owner = lastOwner })
	assert(driver.scripts.OnUpdate)
	a:CancelRuntimeWorkOwner(lastOwner)
	assert(not driver.scripts.OnUpdate and not next(a:GetRuntimeUIWorkState().entries))
	assert(cancelledCalls == 0, "cancelled UI callbacks must never execute")
end)

QT:RegisterTest("visible support windows update themes and fit the display while the addon is disabled", function()
	for _, disableAfterQueue in ipairs({ false, true }) do
		local a, _, root = Fixture()
		a.GetReleaseNotesUIParent = a.GetOwnedUIParent
		a.CreateReleaseNotesUIFrame = a.CreateOwnedWindowFrame
		a.isEnabled = disableAfterQueue
		local dialog = a:CreateScrollDialog(520, 300, "Support")
		dialog:Show()
		assert(a:RenderReleaseNotesWindow({ version = "6.5.9", welcome = "Welcome",
			sections = { { title = "Features", items = { "A feature" } } } }, "6.5.9", false))
		local notes = a.releaseNotesWindow
		assert(dialog.scrollPieces[1].vertexColor[1] == 0.14 and notes.parchmentPieces[1].vertexColor[1] == 0.14)
		root:SetSize(500, 300)
		a.options.lightMode, a.blocked = true, true
		a:QueueScrollDialogThemeRefresh()
		a:QueueReleaseNotesThemeRefresh()
		a:RefreshManagedWindowLayouts()
		local driver = a.runtimeUIWorkFrame
		assert(driver.scripts.OnUpdate)
		if disableAfterQueue then
			a.isEnabled = false
			a:ResetRuntimeWorkStateStore()
		end
		a.blocked = false
		-- No enabled runtime event is needed to resume presentation maintenance.
		driver.scripts.OnUpdate(driver, 0.3)
		assert(dialog.scrollPieces[1].vertexColor[1] == 1 and notes.parchmentPieces[1].vertexColor[1] == 1)
		assert(dialog:IsShown() and notes:IsShown())
		for _, frame in ipairs({ dialog, notes }) do
			assert(frame:GetWidth() * frame:GetScale() <= root:GetWidth() * 0.94 + 0.01)
			assert(frame:GetHeight() * frame:GetScale() <= root:GetHeight() * 0.94 + 0.01)
		end
		assert(not driver.scripts.OnUpdate and (a.invalidCalls or 0) == 0)
		-- Ordinary, unrestricted changes while disabled run immediately too.
		a.options.lightMode = false
		a:QueueScrollDialogThemeRefresh()
		a:QueueReleaseNotesThemeRefresh()
		assert(dialog.scrollPieces[1].vertexColor[1] == 0.14 and notes.parchmentPieces[1].vertexColor[1] == 0.14)
		assert(not driver.scripts.OnUpdate)
	end
end)

QT:RegisterTest("temporary native Edit Mode settings visits preserve the bubble revert baseline", function()
	local a, _, root = Fixture()
	a.options.chatBubbleSize, a.options.chatBubbleDuration = 100, 3
	function a:GetPersonalBubbleAnchor() return { point = "CENTER", relativePoint = "CENTER", x = 0, y = 0 } end
	function a:RefreshPersonalBubbleAnchorVisualState() end
	function a:RefreshPersonalBubbleEditModeDialog() end
	function a:DeselectPersonalBubbleAnchor() end
	function a:ApplyPersonalBubbleEditSnapshot(snapshot)
		self.options.chatBubbleSize, self.options.chatBubbleDuration = snapshot.chatBubbleSize, snapshot.chatBubbleDuration
	end
	local manager, revert = QT:CreateTestUIRegion(a, root), QT:CreateTestUIRegion(a, root)
	manager.editModeActive = true
	function manager:IsEditModeActive() return self.editModeActive end
	-- Native Settings/Quick Keybind transitions hide a locked manager without
	-- ending Edit Mode; ordinary exit clears editModeActive before OnHide hooks.
	manager:SetScript("OnHide", function()
		if not manager.locked then manager.editModeActive = false end
	end)
	manager:SetScript("OnShow", function() manager.editModeActive = true end)
	a:BindPersonalBubbleEditModeCallbacks(manager, revert, function() end)
	a:EnsurePersonalBubbleEditSession()
	a.options.chatBubbleSize = 140
	local session = a.personalBubbleEditSession
	manager.locked = true
	manager:Hide()
	assert(manager.editModeActive and a.personalBubbleEditSession == session)
	manager:Show()
	revert:Click()
	assert(a.options.chatBubbleSize == 100)
	-- An actual exit commits immediate edits and starts a fresh baseline.
	a.options.chatBubbleSize = 160
	manager.locked = false
	manager:Hide()
	assert(not manager.editModeActive and not a.personalBubbleEditSession)
	manager:Show()
	assert(a.personalBubbleEditSession.saved.chatBubbleSize == 160)
	a.options.chatBubbleSize = 180
	revert:Click()
	assert(a.options.chatBubbleSize == 160)
end)


QT:RegisterTest("combat start dismisses owned managed windows once and preserves hidden and foreign frames", function()
	local a, _, root = Fixture()
	local first, hidden, foreign = QT:CreateTestUIRegion(a, root), QT:CreateTestUIRegion(a, root), QT:CreateTestUIRegion(a, root)
	local dismissals = 0
	for _, frame in ipairs({ first, hidden, foreign }) do
		a:ConfigureWindowController(frame, { dismiss = function(reason)
			assert(reason == "combat"); dismissals = dismissals + 1
		end })
	end
	-- A hidden window is not a new user dismissal.
	hidden.shown = false
	foreign.forbidden = true
	a.blocked = true
	a:PLAYER_REGEN_DISABLED()
	assert(not first:IsShown() and foreign.shown and dismissals == 1)
	a:PLAYER_REGEN_DISABLED()
	assert(dismissals == 1 and a.closingWindowsForCombat == nil)
	local welcome = Fixture()
	welcome.hasLoggedIn = true
	welcome.db = { profile = QT:DeepCopy(QT.DEFAULTS.profile), global = { welcomeSetupComplete = false } }
	welcome.GetOption = QT.GetOption
	function welcome:ApplySettingsTransaction() error("Combat must not choose a preset") end
	function welcome:RefreshOptionsWindow() end
	assert(welcome:OpenPresetWindow())
	welcome.blocked = true
	welcome:PLAYER_REGEN_DISABLED()
	assert(not welcome.presetWindow:IsShown() and welcome:IsWelcomeSetupPending())
	assert(not welcome.presetWindow.finishDefault, "Combat queued automatic preset selection")
end)

QT:RegisterTest("restriction event routes native payload before ordinary deferred work", function()
	local a, _, root = Fixture()
	local events = {}
	function a:IsCombatWindowCloseEvent(event, kind, phase)
		assert(event == "ADDON_RESTRICTION_STATE_CHANGED" and kind == "combatType" and phase == "activatingState")
		return true
	end
	function a:DismissManagedWindowsForCombat() events[#events + 1] = "close" end
	function a:SuspendAutoThanks() events[#events + 1] = "thanks" end
	function a:HideLocationTargetButton() events[#events + 1] = "target" end
	function a:FlushDeferredWork() events[#events + 1] = "flush" end
	a:ADDON_RESTRICTION_STATE_CHANGED("ADDON_RESTRICTION_STATE_CHANGED", "combatType", "activatingState")
	assert(table.concat(events, ",") == "close,target,flush")
end)


QT:RegisterTest("DialogueUI theme follows external light and dark without changing native preference", function()
	local a = Fixture()
	local id, writes = nil, 0
	a.API.GetDialogueUITheme = function() return id end
	function a:SetOptions(values)
		writes = writes + 1
		for k, v in pairs(values) do self.options[k] = v end
		return true
	end
	function a:SetOption(k, v) return self:SetOptions({[k] = v}) end
	function a:ShowDialogueUIThemeNotice() self.notices = (self.notices or 0) + 1 end
	a.options.lightMode = true
	assert(a:GetWindowThemeChoice() == "qt_light")
	assert(not a:SelectWindowTheme("dialogueui") and writes == 0 and a.notices == 1)
	assert(a:GetWindowThemeChoice() == "qt_light" and not a:GetScrollWindowTheme().dark)
	id = 2
	assert(a:SelectWindowTheme("dialogueui") and writes == 1 and a.options.lightMode)
	assert(a:GetWindowThemeChoice() == "dialogueui" and a:GetScrollWindowTheme().dark)
	local dialog = a:CreateScrollDialog(660, 310, "Sample")
	assert(not dialog.scrollPieces[1]:IsShown() and dialog.windowThemeBackground[1]:IsShown())
	assert(dialog.windowThemeBackground[1].texture:find("Theme_Dark", 1, true))
	id = 1
	a:ApplyScrollDialogTheme(dialog)
	assert(dialog.windowThemeBackground[1].texture:find("Theme_Brown", 1, true))
	assert(dialog.title.textColor[1] == a:GetScrollWindowTheme().heading[1])
	id = nil
	a:ApplyScrollDialogTheme(dialog)
	assert(dialog.scrollPieces[1]:IsShown() and not dialog.windowThemeBackground[1]:IsShown())
	assert(dialog.scrollPieces[1].vertexColor[1] == 1 and a.options.useDialogueUITheme)
	assert(a:SelectWindowTheme("qt_dark") and writes == 2)
	assert(not a.options.useDialogueUITheme and not a.options.lightMode)
	assert(not a:SelectWindowTheme("invalid") and writes == 2)
end)

QT:RegisterTest("DialogueUI theme watcher retires with preference and observes late provider arrival", function()
	local a = Fixture()
	local id, scale, refreshes = nil, nil, 0
	a.API.GetDialogueUITheme = function() return id, scale end
	function a:RefreshWindowThemes() refreshes = refreshes + 1 end
	function a:RefreshAccessibilityWindow() end
	a:RefreshLinkedWindowThemeTracking()
	assert(rawget(a, "linkedWindowThemeWatcher") == nil)
	a.options.useDialogueUITheme = true
	a:RefreshLinkedWindowThemeTracking()
	local frame = a.linkedWindowThemeWatcher
	local tick = frame:GetScript("OnUpdate")
	tick(frame, 1); assert(refreshes == 0)
	id = 1; tick(frame, 0.5); assert(refreshes == 0)
	tick(frame, 0.5); assert(refreshes == 1 and not a:GetScrollWindowTheme().dark)
	tick(frame, 1); assert(refreshes == 1)
	id = 2; tick(frame, 1); assert(refreshes == 2 and a:GetScrollWindowTheme().dark)
	scale = 0.75; tick(frame, 1); assert(refreshes == 3, "size-only changes must repaint the skin")
	a.options = { lightMode = true }
	a:RefreshLinkedWindowThemeTracking()
	assert(not frame:IsShown() and not a:GetScrollWindowTheme().dark)
	a.options.useDialogueUITheme = true
	a:RefreshLinkedWindowThemeTracking()
	assert(frame == a.linkedWindowThemeWatcher and frame:IsShown())
end)

QT:RegisterTest("saved ChocolateBars theme repaints open windows after startup without reselecting it", function()
	local a = Fixture()
	local saved = { profiles = { Candy = { useChocolateBarsTheme = true } }, profileKeys = { Tester = "Candy" } }
	local flavor = "espresso"
	a.GetOption = QT.GetOption
	function a:GetCurrentCharacterKey() return "Tester" end
	function a:InitializeDatabase() QT.InitializeDatabase(self, saved) end
	a.API.GetChocolateBarsFlavor = function() return flavor end
	-- Exercise the real startup and window presenter with isolated saved data.
	for _, name in ipairs({ "InitializeGamepadIntegration", "InitializeGamepadTracker", "InitializeGamepadMap",
		"TryInstallNameplateHooks", "TryInstallPersonalBubbleEditModeHooks", "TryInstallChatLogLinkHandler",
		"TryInstallChatWindowHooks", "InitializeSlashCommands", "InitializeOptionsWindow" }) do
		a[name] = function() end
	end
	a:OnInitialize()
	local watcher = assert(rawget(a, "linkedWindowThemeWatcher"), "saved theme must start watching at addon initialization")
	local first = a:CreateScrollDialog(620, 410, "First")
	local second = a:CreateScrollDialog(410, 320, "Second")
	first:Show()
	second:Show()
	local initial = first.windowThemeBackground.theme
	assert(initial.name == "Espresso Truffle" and second.windowThemeBackground.theme == initial)

	-- The two peanut butter flavors use different molds, stamps and illustrations.
	flavor = "peanutbuttercups"
	watcher:GetScript("OnUpdate")(watcher, .2)
	local cups = first.windowThemeBackground.theme
	assert(cups.name == "Peanut Butter Cups" and second.windowThemeBackground.theme == cups)
	flavor = "peanutbutter"
	watcher:GetScript("OnUpdate")(watcher, .2)
	local bar = first.windowThemeBackground.theme
	assert(bar.name == "Peanut Butter Chocolate" and second.windowThemeBackground.theme == bar)
	assert(bar.cell ~= cups.cell)
	flavor = "icecream"
	watcher:GetScript("OnUpdate")(watcher, .2)
	local ice = first.windowThemeBackground.theme
	assert(ice.name == "Ice Cream Sandwich" and ice.dark and second.windowThemeBackground.theme == ice)
	assert(ice.heading[3] > ice.heading[1] and ice.cell ~= bar.cell)

	-- Support windows and previews remain available with gameplay features disabled.
	a.isEnabled = false
	a.partyQuestCompareSession = false
	local previewPaints = 0
	a.partyQuestComparePreview = { partyQuestCompareSession = {}, QueuePartyQuestCompareRender = function()
		previewPaints = previewPaints + 1
	end }
	flavor = "mint"
	watcher:GetScript("OnUpdate")(watcher, .2)
	local mint = a:GetScrollWindowTheme()
	assert(mint.name == "Mint Chocolate" and first.windowThemeBackground.theme == mint)
	assert(second.windowThemeBackground.theme == mint and first:IsShown() and second:IsShown())
	assert(previewPaints == 1 and a:GetOption("useChocolateBarsTheme"))
	watcher:GetScript("OnUpdate")(watcher, .2)
	assert(previewPaints == 1, "the same flavor must not repaint the preview")

	a.blocked = true
	flavor = "dark"
	watcher:GetScript("OnUpdate")(watcher, .2)
	flavor = "white"
	watcher:GetScript("OnUpdate")(watcher, .2)
	assert(first.windowThemeBackground.theme == mint and previewPaints == 1)
	a.blocked = false
	a:FlushRuntimeUIWork()
	assert(first.windowThemeBackground.theme.name == "White Chocolate" and previewPaints == 2)
	assert(second.windowThemeBackground.theme == first.windowThemeBackground.theme)
end)

QT:RegisterTest("ChocolateBars window theme tracks flavor changes and preserves the QT fallback", function()
	local a = Fixture()
	local flavor, renders
	a.options.lightMode = true
	a.API.GetChocolateBarsFlavor = function() return flavor end
	a.API.GetDialogueUITheme = function() return 2 end
	function a:SetOptions(values) for k,v in pairs(values) do self.options[k] = v end; return true end
	assert(not a:SelectWindowTheme("chocolatebars"))
	local notice = a.chocolateBarsThemeNotice
	assert(notice:IsShown() and a:GetWindowThemeChoice() == "qt_light")
	notice.copy.scripts.OnClick(notice.copy)
	assert(a.copyLinkDialog.url == "https://www.curseforge.com/wow/addons/chocolatebars")
	flavor = "espresso"
	assert(a:SelectWindowTheme("chocolatebars") and a:GetWindowThemeChoice() == "chocolatebars")
	local dialog = a:CreateScrollDialog(660, 310, "Sample")
	local art = dialog.windowThemeBackground
	local espresso = a:GetScrollWindowTheme()
	assert(espresso.name == "Espresso Truffle" and art[1]:IsShown() and not dialog.scrollPieces[1]:IsShown())
	local etching = art.etching
	assert(etching:IsShown())
	local fullWidth = etching:GetWidth()
	assert(fullWidth == 128 and etching:GetHeight() == 32)
	local point, relative, _, dx, dy = etching:GetPoint()
	assert(point == "BOTTOM" and relative == dialog and dx == 0)
	assert(dy >= 12 and dy + etching:GetHeight() <= dialog.contentBottom - 12)
	assert(etching.texCoords[1] == espresso.mark[1])
	dialog:SetSize(160, 110)
	art.Layout()
	assert(not etching:IsShown(), "there is no safe print area on this small prompt")
	dialog:SetSize(660, 310)
	art.Layout()
	assert(etching:IsShown() and etching:GetWidth() == fullWidth)
	a:ApplyWindowThemeBackground(dialog, dialog.scrollPieces, espresso, .45)
	assert(etching:GetAlpha() == .45)
	function a:RefreshWindowThemes() renders = (renders or 0)+1; self:ApplyScrollDialogTheme(dialog) end
	a:RefreshLinkedWindowThemeTracking()
	local watcher = a.linkedWindowThemeWatcher
	flavor = "white"
	watcher.scripts.OnUpdate(watcher, 1)
	local white = a:GetScrollWindowTheme()
	assert(renders == 1 and white.name == "White Chocolate" and white.cell ~= espresso.cell and not white.dark)
	assert(dialog.windowThemeBackground == art and art.theme == white and dialog.title.textColor[1] == white.heading[1])
	assert(etching:IsShown() and etching.texCoords[1] == white.mark[1])
	watcher.scripts.OnUpdate(watcher, 1)
	assert(renders == 1)
	flavor = nil
	watcher.scripts.OnUpdate(watcher, 1)
	assert(renders == 2 and a:GetWindowThemeChoice() == "chocolatebars" and not a:GetScrollWindowTheme().dark)
	assert(not art[1]:IsShown() and dialog.scrollPieces[1]:IsShown())
	assert(art.etching == etching and not etching:IsShown())
	assert(a:SelectWindowTheme("dialogueui") and not a.options.useChocolateBarsTheme and a.options.lightMode)
	a:ApplyScrollDialogTheme(dialog)
	assert(art[1].texture:find("Theme_Dark", 1, true) and art[1]:IsShown())
	assert(a:SelectWindowTheme("qt_light"))
	a:RefreshLinkedWindowThemeTracking()
	assert(not watcher:IsShown())
end)

QT:RegisterTest("DialogueUI missing notice preserves theme and opens selectable CurseForge address", function()
	local a = Fixture()
	a.API.GetDialogueUITheme = function() return nil end
	a.options.lightMode = true
	assert(not a:SelectWindowTheme("dialogueui"))
	local frame = a.dialogueUIThemeNotice
	assert(frame:IsShown() and a:GetWindowThemeChoice() == "qt_light")
	frame.close:Click()
	assert(not frame:IsShown() and a:GetWindowThemeChoice() == "qt_light")
	assert(a:ShowDialogueUIThemeNotice())
	frame.copy:Click()
	assert(not frame:IsShown())
	assert(a.copyLinkDialog.url == "https://www.curseforge.com/wow/addons/dialogueui")
	assert(a.copyLinkDialog:IsShown() and a:GetWindowThemeChoice() == "qt_light")
	a.copyLinkDialog.close:Click()
	assert(a:ShowDiscordLinkDialog("https://example.test/support"))
	assert(a.copyLinkDialog.title.text == QT.Translate("QuestTogether Discord — Feedback & Support"))
	assert(a.copyLinkDialog.url == "https://example.test/support")
	assert((a.invalidCalls or 0) == 0)
end)

QT:RegisterTest("DialogueUI dialogue parchment preserves atlas sections and fits small and wide windows", function()
	local a = Fixture()
	a.options.useDialogueUITheme = true
	local themeID, artScale = 1, 0.75
	a.API.GetDialogueUITheme = function() return themeID, artScale end
	local frame = QT:CreateTestUIRegion(a)
	frame:SetSize(1280, 720)
	local original = QT:CreateTestUIRegion(a, frame)
	a:ApplyWindowThemeBackground(frame, {original}, a:GetScrollWindowTheme(), 0.75)
	local pieces = frame.windowThemeBackground
	assert(#pieces == 9 and not original:IsShown() and pieces[1]:IsShown())
	assert(pieces[1].texture:find("Theme_Brown\\Parchment.png", 1, true))
	assert(pieces[1]:GetWidth() == 120 and pieces[1]:GetHeight() == 120)
	assert(pieces[1].vertexColor[4] == 0.75)
	assert(pieces[1].texCoords[3] == 96 / 2048 and pieces[1].texCoords[4] == 256 / 2048)
	assert(pieces[4].texCoords[3] == 256 / 2048 and pieces[4].texCoords[4] == 896 / 2048)
	assert(pieces[7].texCoords[3] == 896 / 2048 and pieces[7].texCoords[4] == 1056 / 2048)
	frame:SetSize(100, 40)
	assert(pieces[1]:GetWidth() == 86 and pieces[1]:GetHeight() == 47)
	frame:SetSize(1280, 720)
	assert(pieces[1]:GetWidth() == 120 and pieces[1]:GetHeight() == 120)
	artScale = 0.6
	themeID = 2
	a:ApplyWindowThemeBackground(frame, {original}, a:GetScrollWindowTheme())
	assert(pieces[1]:GetWidth() == 96 and pieces[1]:GetHeight() == 96)
	assert(pieces[1].texture:find("Theme_Dark\\Parchment.png", 1, true))
	a.options.useDialogueUITheme = false
	a:ApplyWindowThemeBackground(frame, {original}, a:GetScrollWindowTheme())
	assert(original:IsShown() and not pieces[1]:IsShown() and pieces == frame.windowThemeBackground)
end)



QT:RegisterTest("theme text keeps contrast across parchment charcoal and semantic colors", function()
	local a = Fixture()
	local function Luminance(rgb)
		local function Linear(v) return v <= .04045 and v / 12.92 or ((v + .055) / 1.055) ^ 2.4 end
		return .2126 * Linear(rgb[1]) + .7152 * Linear(rgb[2]) + .0722 * Linear(rgb[3])
	end
	local function Check(rgb, dark)
		local text = Luminance(rgb)
		-- Conservative reference surfaces include row tint/selection, not just
		-- the bare parchment. Transparency over the game world is not bounded.
		local contrast = dark and (text + .05) / (.095 + .05) or (.26 + .05) / (text + .05)
		assert(contrast >= 4.5, "theme text contrast: " .. contrast)
	end
	local colors = { {1, 0, 0}, {1, .5, 0}, {1, 1, 0}, {0, 1, 0}, {.5, .5, .5},
		{.25, .78, .92}, {.96, .55, .73}, {.22, .44, .87}, {1, 1, 1}, {0, 0, 0} }
	function a:GetClassColorCode(code) return "|cff" .. code end
	-- Blizzard QuestDifficultyColors, in increasing difficulty order.
	local tiers = {
		{ "trivial", .5, .5, .5 }, { "standard", .25, .75, .25 }, { "difficult", 1, .82, 0 },
		{ "verydifficult", 1, .5, .25 }, { "impossible", 1, .1, .1 },
	}
	local modes = { "qtLight", "qtDark", "dialogueLight", "dialogueDark" }
	-- The companion runs in its own namespace. Exercise every linked flavor
	-- through the same option and capability callback as a live theme change.
	for _, flavor in ipairs({
		"chocolate", "dark", "white", "peanutbuttercups", "peanutbutter", "cookiescream",
		"caramel", "mint", "orange", "cherry", "smores", "honeycomb", "ruby", "pistachio",
		"wafer", "birthdaycake", "redvelvet", "ube", "pretzel", "neapolitan", "espresso",
		"peppermintbark", "coconut", "brownie", "macadamia", "icecream",
	}) do
		modes[#modes + 1] = flavor
	end
	local seen = {}
	for mode, flavor in ipairs(modes) do
		a.options.useChocolateBarsTheme = mode > 4
		a.API.GetChocolateBarsFlavor = function() return flavor end
		a.options.useDialogueUITheme = mode == 3 or mode == 4
		a.options.lightMode = mode == 1
		a.API.GetDialogueUITheme = function() return mode - 2 end
		local theme = a:GetScrollWindowTheme()
		if mode > 4 then
			assert(theme.cell and not seen[theme.cell], "missing or duplicate flavor " .. flavor)
			seen[theme.cell] = true
		end
		for _, role in ipairs({ "heading", "body", "muted", "unreached" }) do Check(theme[role], theme.dark) end
		for _, code in ipairs({ "ffffff", "000000", "0070de", "fff569", "f58cba", "ff7d0a", "00ff98", "c41f3b" }) do
			Check({a:GetWindowClassTextColor(code)}, theme.dark)
			local bg = Luminance({a:GetWindowClassFill(code, theme.dark)})
			assert(theme.dark and bg <= .095 or not theme.dark and bg >= .26)
		end
		for _, tint in ipairs({theme.focusTint, theme.rowTint}) do
			local bg = Luminance(tint)
			assert(theme.dark and bg <= .095 or not theme.dark and bg >= .26)
		end
		for _, rgb in pairs(theme.status) do Check(rgb, theme.dark) end
		local fills = {}
		for index, tier in ipairs(tiers) do
			local name, r, g, b = unpack(tier)
			local ink, fill = a:GetWindowQuestDifficulty({r=r, g=g, b=b}, theme)
			assert(ink and ink == theme.difficulty[name], "wrong difficulty: " .. name)
			assert((Luminance(fill) + .05) / (Luminance(theme.levelInk) + .05) >= 4.5)
			for _, other in ipairs(fills) do
				local distance = math.max(math.abs(other[1] - fill[1]), math.abs(other[2] - fill[2]), math.abs(other[3] - fill[3]))
				assert(distance >= .22, "level colors too similar: " .. name)
			end
			fills[index] = fill
		end
		for _, rgb in ipairs(colors) do
			Check({ a:GetWindowTextColor(unpack(rgb)) }, theme.dark)
		end
		-- Controls with native dark artwork are not part of the parchment palette.
		if mode <= 5 then
			local dialog = a:CreateScrollDialog(660, 310, "Sample")
			local button = a:CreateOwnedDropdownButton(dialog, "settings", true)
			button:SetEnabled(true)
			assert(button.Text.textColor[1] == 1)
		end
	end
end)

_G.QuestTogether:RecordTestModule("scripts/regression_ui_runtime.lua")
