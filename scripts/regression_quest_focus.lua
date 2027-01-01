-- Actual owned view/model with private native seams; never touch the live HUD.
local QT = _G.QuestTogether
local Equal = QT.LibChev.AssertEqual
local function Fixture()
	local a = setmetatable({
		isEnabled = true,
		db = { profile = { questTrackerMode = "both", questFocusOpacity = 75, reduceMotion = true } },
		partyMemberOrder = { "Me", "Friend" },
		jobs = {},
		sent = {},
		now = 10,
		focus = 42,
		runtimeStateStore = nil,
	}, { __index = QT })
	a.API = {
		IsInGroup = function() return #a.partyMemberOrder > 1 end,
		GetTime = function()
			return a.now
		end,
		Delay = function(_, callback)
			a.jobs[#a.jobs + 1] = callback
		end,
	}
	function a:GetOption(key)
		return self.db.profile[key]
	end
	function a:SetOption(key, value)
		self.db.profile[key] = value
		self:QueueQuestFocusRefresh()
	end
	function a:SetOptions(values)
		for key, value in pairs(values) do self:SetOption(key, value) end
	end
	function a:IsRuntimeRestricted()
		return self.restricted == true
	end
	function a:IsWorkBlocked(workClass)
		return workClass ~= "quest_focus_presentation" and self.restricted == true
	end
	function a:IsMapTooltipSensitiveStateActive()
		return false
	end
	function a:RunGuardedCallback(_, callback)
		callback()
		return true
	end
	function a:NormalizeMemberName(name)
		return name
	end
	function a:IsIgnoredPlayerName(name)
		return name == self.ignored
	end
	function a:GetPlayerFullName()
		return "Me"
	end
	function a:GetPlayerClassFile()
		return "MAGE"
	end
	function a:GetGroupedSenderClassFile()
		return "WARRIOR"
	end
	function a:IsGroupedSender(name)
		for _, n in ipairs(self.partyMemberOrder) do
			if n == name then
				return true
			end
		end
		return false
	end
	function a:GetClassColorCode()
		return "|cffffffff"
	end
	function a:GetHoveredTrackerQuestID()
		return self.hover, self.hoverBlock, self.hoverNative
	end
	function a:IsNativeGamepadMode() return self.controller == true end
	function a:GetWindowDragCursor() return self.cursorX, self.cursorY end
	function a:Tick(dt)
		local frame = self.questFocusWindow
		if frame and frame.scripts.OnUpdate then frame.scripts.OnUpdate(frame, dt) end
	end
	function a:GetQuestFocusNativeTooltip()
		return self.nativeTooltip
	end
	function a:GetQuestFocusHoverEventRegistry()
		return self.hoverEvents
	end
	function a:GetPartyQuestFocusID()
		return self.focus
	end
	function a:GetLocalizedQuestTitle(id)
		return "Focused quest " .. id
	end
	function a:BuildQuestCompareResponseEntries(id)
		self.localReads = (self.localReads or 0) + 1
		return {
			{
				questId = id,
				questTitle = "Local quest",
				objectives = {
					{ text = "Local objective", current = self.count or 1, required = 8, objectiveIndex = 1 },
				},
			},
		}
	end
	function a:GetGroupAnnouncementDistribution() return "PARTY" end
	function a:GetCommunicationRequestProgress(id)
		return self.sent[tonumber(id)] and { startedAt = self.now }
	end
	function a:RequestQuestCompare(name, receiver)
		self.sent[#self.sent + 1] = { name = name, receiver = receiver }
		self.pendingQuestCompareRequests = self.pendingQuestCompareRequests or {}
		self.pendingQuestCompareRequests[tostring(#self.sent)] = { receiver = receiver }
		return true, tostring(#self.sent)
	end
	function a:GetQuestFocusEditManager()
		return self.manager
	end
	function a:GetQuestTrackerAnchorFrame()
		return self.nativeTracker
	end
	function a:BindQuestFocusEditCallbacks(manager)
		self.bound = manager
	end
	function a:Drain()
		for _ = 1, 20 do
			if not next(self.jobs) then
				return
			end
			local jobs = self.jobs
			self.jobs = {}
			for _, callback in pairs(jobs) do
				callback()
			end
		end
		error("focus render must settle")
	end
	a.root = QT:CreateTestUIRegion(a)
	a.root:SetSize(1200, 900)
	function a:GetOwnedUIParent()
		return self.root
	end
	function a:CreateOwnedWindowFrame(kind, _, parent, template)
		return self:ApplyTestUITemplate(self:CreateTestUIRegion(self, parent, kind), template)
	end
	function a:ConfigureHUDEditSlider(frame, data, callback)
		frame.change, frame.settingData = callback, data
		frame.Label = frame.Label or frame:CreateFontString()
		frame.Label:SetText(data.settingName)
		frame.Slider = frame.Slider or self:CreateTestUIRegion(self, frame)
		frame.Slider.RightText = frame.Slider.RightText or frame.Slider:CreateFontString()
	end
	function a:DeselectPersonalBubbleAnchor()
		self.bubbleDeselected = true
	end
	return a
end

QT:RegisterTest("remote focus headings and objectives sanitize markup while preserving wire observations", function()
	local peer = QT:CreateTestPartyQuestCompareFixture({})
	local accepted
	local ok, id = peer:RequestQuestCompare("Friend-Realm", {
		objectiveQuestId = 42, onEntry = function(entry) accepted = entry end, onDone = function() end,
	})
	assert(ok)
	local title = "|cffff0000|Hquest:42:0|h[결속]|h|r|TIcon:128:128|t|Aatlas:128:128|a"
	local objective = "|cffff0000|Hquest:42:0|h[任務: 1/8]|h|r|TIcon:128:128|t|Aatlas:128:128|a"
	local wire = assert(peer:EncodeCommRecord("QCRS", {
		requestId = id, snapshotId = "focus-markup", revision = "focus-markup-v1", count = 1, objectiveQuestId = 42,
		entries = { { questId = 42, questTitle = title, isPushable = true, objectiveCount = 1,
			objectives = { { questId = 42, objectiveIndex = 1, text = objective, kind = "item",
				current = 1, required = 8, finished = false } } } },
	}))
	local decoded = assert(peer:DecodeCommRecord("QCRS", wire))
	assert(peer:HandleQuestCompareResponse(decoded, "Friend-Realm"))
	local a = Fixture()
	function a:GetLocalizedQuestTitle() end
	function a:BuildQuestCompareResponseEntries() return {} end
	a:UpdateQuestFocusWindow()
	a:Drain()
	local receiver = assert(a.sent[1]).receiver
	receiver.onEntry(accepted)
	receiver.onDone()
	a:Drain()
	Equal(a.questFocusWindow.heading.text, "[결속]")
	local found = false
	for _, row in ipairs(a.questFocusWindow.rows) do
		if row.title.text:find("任務", 1, true) then
			Equal(row.title.text, "[任務: 1/8]")
			found = true
		end
	end
	assert(found)
	Equal(accepted.questTitle, title)
	Equal(accepted.objectives[1].text, objective)
	Equal(assert(peer:EncodeCommRecord("QCRS", decoded)), wire)
	function a:GetLocalizedQuestTitle() return "|cffffffffLocal quest|r" end
	Equal(a:GetQuestFocusTitle(a.questFocusState), "Local quest")
	function a:GetLocalizedQuestTitle() return "|TIcon:128:128|t" end
	Equal(a:GetQuestFocusTitle(a.questFocusState), "[결속]")
end)
QT:RegisterTest(
	"focus HUD follows native focus and shares immediate remote progress while local reads stay event driven",
	function()
		local a = Fixture()
		a:UpdateQuestFocusWindow()
		a:Drain()
		local frame, state = a.questFocusWindow, a.questFocusState
		Equal(frame:IsShown(), true)
		Equal(frame.heading.text, "Focused quest 42")
		Equal(#a.sent, 1)
		for _ = 1, 10 do
			a:UpdateQuestFocusWindow()
		end
		Equal(a.localReads, 1)
		local receiver = a.sent[1].receiver
		receiver.onEntry({
			questId = 42,
			objectives = { { objectiveIndex = 1, text = "Bandanas: 1/8", current = 1, required = 8 } },
		})
		receiver.onDone()
		a:Drain()
		Equal(state.members[2].objectiveDetails[42].objectives[1].current, 1)
		local rows = a:BuildQuestFocusRows(state)
		Equal(rows[1].status, nil)
		Equal(rows[1].questStatus, "Have")
		Equal(rows[3].questStatus, "Have")
		Equal(frame.rows[1].statusIcon:GetAtlas(), "Quest-In-Progress-Icon-yellow")
		Equal(frame.rows[3].statusIcon:GetAtlas(), "Quest-In-Progress-Icon-yellow")
		Equal(frame.rows[2].statusIcon:IsShown(), false)
		Equal(frame.rows[2].statusSymbol:IsShown(), false)
		local track = frame.rows[4].progressTrack
		Equal(frame.rows[4].progressFill:GetWidth(), track:GetWidth() / 8)
		Equal(frame.rows[3].background.textureColor[4], 0.08)
		for _, row in ipairs(frame.rows) do
			for _, edge in ipairs(row.panelEdges) do
				Equal(edge:IsShown(), false)
			end
			Equal(row.panelCorners, nil)
		end
		a:ObservePartyQuestProgress({
			questId = 42,
			eventType = "QUEST_PROGRESS",
			text = "Bandanas: 7/8",
			occurredAt = 20,
			eventFacts = a:BuildAnnouncementFacts("QUEST_PROGRESS", 1, "item", false, 7, 8),
		}, "Friend", { session = "s", sequence = 1 })
		a:Drain()
		assert(frame.rows[4].title.text:find("7/8", 1, true))
		Equal(frame.rows[4].progressFill:GetWidth(), track:GetWidth() * 7 / 8)
		Equal(#a.sent, 1)
		a.count = 5
		a:QueueQuestFocusRefresh(true)
		a:Drain()
		Equal(state.members[1].objectiveDetails[42].objectives[1].current, 5)
		a.focus = 43
		a:UpdateQuestFocusWindow()
		a:Drain()
		Equal(a.questFocusState.id, 43)
		receiver.onEntry({ questId = 42, questTitle = "Late" })
		receiver.onDone()
		a:Drain()
		Equal(frame.heading.text, "Focused quest 43")
		a.focus = nil
		a:UpdateQuestFocusWindow()
		a:Drain()
		Equal(frame:IsShown(), false)
		Equal(next(a.partyQuestProgress), nil)
	end
)
QT:RegisterTest("tracker heading protects wrapped text across linked artwork and clears at zero opacity", function()
	local a = Fixture()
	local flavor = "chocolate"
	a.API.GetChocolateBarsFlavor = function() return flavor end
	a.API.GetDialogueUITheme = function() return 1 end
	a:SetOption("useChocolateBarsTheme", true)
	a:UpdateQuestFocusWindow()
	a:Drain()
	local frame = a.questFocusWindow
	local paper = frame.headingPaper
	local parts = paper.panelParts
	assert(not frame.panel.windowThemeBackground.etching)
	Equal(frame.heading:GetWidth(), frame:GetWidth() - 44)
	assert(paper.textureColor[1] < .25 and paper.textureColor[4] > .7)
	function frame.heading:GetStringHeight() return 36 end
	flavor = "white"
	a:QueueQuestFocusRefresh()
	a:Drain()
	assert(paper.textureColor[1] > .9 and frame.heading.textColor[1] < .5)
	Equal(paper:GetHeight(), 48)
	a:SetOptions({useChocolateBarsTheme=false, useDialogueUITheme=true})
	a:Drain()
	Equal(paper.panelParts, parts)
	Equal(frame.heading:GetWidth(), frame:GetWidth() - 24)
	assert(paper.textureColor[1] > .9 and paper.textureColor[4] > 0)
	a:SetOption("questFocusOpacity", 0)
	a:Drain()
	Equal(paper.textureColor[4], 0)
	Equal(parts[3].vertexColor[4], 0)
end)
QT:RegisterTest("tracker centers objectives inside the wrapper rules and reserves the curl only on parchment", function()
	local a = Fixture()
	local flavor = "peanutbuttercups"
	a.API.GetChocolateBarsFlavor = function() return flavor end
	a.API.GetDialogueUITheme = function() return 1 end
	a:SetOption("useChocolateBarsTheme", true)
	a:UpdateQuestFocusWindow()
	a:Drain()
	local frame = a.questFocusWindow
	local function CheckBody(top, bottom)
		local points = frame.viewport.points
		Equal(points[#points-1][5], -top)
		Equal(points[#points][5], bottom)
		Equal(frame.panel:GetHeight(), top + frame.body:GetHeight() + bottom)
		local row = frame.rows[2]
		local track = row.progressTrack
		local x = select(2, track:GetPoint(1))
		Equal(x * 2 + track:GetWidth(), row:GetWidth())
		Equal(row.title:GetWidth(), track:GetWidth())
	end
	CheckBody(44 + 10, 7 + 10)
	flavor = "icecream"
	a:QueueQuestFocusRefresh()
	a:Drain()
	CheckBody(44 + 10, 7 + 10)
	function frame.heading:GetStringHeight() return 36 end
	a:QueueQuestFocusRefresh()
	a:Drain()
	CheckBody(54 + 10, 7 + 10)
	a:SetOption("questFocusOpacity", 0)
	a:Drain()
	CheckBody(58, 12)
	a:SetOptions({useChocolateBarsTheme=false, useDialogueUITheme=true, questFocusOpacity=75})
	a:Drain()
	CheckBody(58, 28)
end)
QT:RegisterTest("focus HUD edit layout restores per profile and opacity affects only rounded background", function()
	local a = Fixture()
	a:UpdateQuestFocusWindow()
	a:Drain()
	local frame = a.questFocusWindow
	Equal(frame.strata, "LOW", "normal windows and item tooltips must cover the HUD")
	assert(frame.panel:GetFrameLevel() > frame:GetFrameLevel())
	assert(frame.rows[1]:GetFrameLevel() > frame.panel:GetFrameLevel())
	function frame:EnableMouse(enabled)
		self:Check()
		self.mouseEnabled = enabled
	end
	a.manager = a:CreateTestUIRegion(a)
	function a.manager:SaveLayouts() end
	function a.manager:IsEditModeActive()
		return self.active
	end
	a:UpdateQuestFocusWindow()
	a:Drain()
	Equal(frame.strata, "LOW", "Edit Mode controls must remain above the tracker")
	Equal(frame.mouseEnabled, true)
	assert(frame.Selection:IsShown())
	Equal(frame.Selection.isSelected, false)
	Equal(frame.Selection.system:GetSystemName(), "Party Objective Tracker")
	Equal(frame.editControls, nil)
	frame.scripts.OnMouseDown(frame, "LeftButton")
	assert(frame.editControls:IsShown())
	Equal(frame.editControls.strata, "DIALOG")
	Equal(a.bubbleDeselected, true)
	Equal(frame.Selection.isSelected, true)
	Equal(frame.editControls.SaveButton.enabled, false)
	Equal(frame.editControls.RevertButton.enabled, false)
	Equal(a.bound, a.manager)
	frame.editControls.WidthSlider.change(500)
	frame.editControls.HeightSlider.change(220)
	frame.editControls.OpacitySlider.change(40)
	a:Drain()
	Equal(frame.editControls.SaveButton.enabled, true)
	Equal(frame.editControls.RevertButton.enabled, true)
	Equal(a.db.profile.windowLayouts.questFocus.width, 500)
	Equal(frame.background[1].textureColor[4], 0.4)
	Equal(frame.background[4].vertexColor[4], 0.4)
	a:RevertQuestFocusEditLayout()
	a:Drain()
	Equal(frame:GetWidth(), 340)
	Equal(a:GetQuestFocusOpacity(), 75)
	frame.editControls.WidthSlider.change(440)
	a:CaptureQuestFocusEditLayout()
	frame.editControls.WidthSlider.change(460)
	a:RevertQuestFocusEditLayout()
	a:Drain()
	Equal(frame:GetWidth(), 440)
	frame.editControls.ResetButton.scripts.OnClick()
	a:Drain()
	Equal(frame:GetWidth(), 340)
	Equal(a:GetQuestFocusOpacity(), 75)
	frame.editControls.RevertButton.scripts.OnClick()
	a:Drain()
	Equal(frame:GetWidth(), 440)
	frame.editControls.CloseButton.scripts.OnClick()
	a:Drain()
	Equal(frame.editControls:IsShown(), false)
	Equal(frame.strata, "LOW", "dismissing settings does not exit Edit Mode")
	Equal(frame.Selection.isSelected, false)
	assert(frame.Selection:IsShown())
	a:UpdateQuestFocusWindow()
	Equal(frame.editControls:IsShown(), false)
	frame.scripts.OnMouseDown(frame, "LeftButton")
	Equal(frame.editControls:IsShown(), true)
	a.db.profile.lightMode = true
	a:QueueQuestFocusRefresh()
	a:Drain()
	Equal(frame.background[1].textureColor[1], 0.94)
	Equal(frame.rows[1].title.textColor[1], (a:GetWindowClassTextColor("PRIEST")))
	for _, light in ipairs({ false, true }) do
		a.db.profile.lightMode = light
		a:SetOption("questFocusOpacity", 0)
		a:Drain()
		Equal(frame.background[1].textureColor[4], 0)
		Equal(frame.headingPaper.textureColor[4], 0)
		local tintAlpha = frame.rows[1].background.textureColor[4]
		Equal(tintAlpha, 0.08)
		local paperAlpha = frame.rows[1].paper.textureColor[4]
		Equal(paperAlpha, 0)
		assert(math.abs(tintAlpha + paperAlpha * (1 - tintAlpha) - 0.08) < 0.00001)
		Equal(frame.rows[1].title.textColor[1], 1)
		Equal(frame.rows[2].title.textColor[1], 0.93)
		Equal(frame.heading.textColor[1], 1)
		for _, sample in ipairs({ { 25, 0.08 }, { 50, 0.08 }, { 75, 0.08 }, { 100, 0.08 } }) do
			a:SetOption("questFocusOpacity", sample[1])
			a:Drain()
			Equal(frame.background[1].textureColor[4], sample[1] / 100)
			Equal(frame.rows[1].background.textureColor[4], sample[2])
			local ink, backing, alpha = a:GetQuestTrackerHeadingStyle(a:GetScrollWindowTheme(), sample[1] / 100)
			Equal(frame.heading.textColor[1], ink[1])
			Equal(frame.headingPaper.textureColor[1], backing[1])
			Equal(frame.headingPaper.textureColor[4], alpha)
		end
	end
	a.manager:Hide()
	a:UpdateQuestFocusWindow()
	a:Drain()
	Equal(frame.editControls:IsShown(), false)
	Equal(frame.strata, "LOW", "leaving Edit Mode must not raise the HUD above other windows")
	Equal(frame.mouseEnabled, false, "the HUD must not capture normal tracker clicks")
	Equal(a.questFocusEditBaseline, nil)
	Equal(frame.Selection:IsShown(), false)
	a.db.profile = { questTrackerMode = "both", questFocusOpacity = 90 }
	a:UpdateQuestFocusWindow()
	a:Drain()
	Equal(frame:GetWidth(), 340)
	Equal(frame.background[1].textureColor[4], 0.9)
	Equal(frame.strata, "LOW", "saved-layout restoration must preserve ordinary HUD ordering")
end)
QT:RegisterTest("focus HUD restriction disable and ignored roster changes cannot resurrect obsolete views", function()
	local a = Fixture()
	a:UpdateQuestFocusWindow()
	a:Drain()
	local frame, reply = a.questFocusWindow, a.sent[1].receiver
	function frame:EnableMouse(value) self.mouseEnabled = value end
	a.questFocusEditing, frame.editSelected = true, true
	a.questFocusState.editing = true
	frame:EnableMouse(true)
	frame.grip:Show()
	local dialog = a:CreateOwnedWindowFrame("Frame", nil, a:GetOwnedUIParent())
	a:ConfigureWindowController(dialog)
	dialog:Show()
	a:DismissManagedWindowsForCombat()
	Equal(frame:IsShown(), true, "combat must preserve the passive POT")
	Equal(dialog:IsShown(), false, "ordinary windows still close")
	Equal(a.questFocusEditing, false)
	Equal(frame.mouseEnabled, false)
	Equal(frame.grip:IsShown(), false)
	a.restricted = true
	a:DismissManagedWindowsForCombat()
	Equal(frame:IsShown(), true, "duplicate combat events must not dismiss POT")
	a.count = 6
	a:QueueQuestFocusRefresh(true)
	a:Drain()
	Equal(a.localReads, 1)
	a:ObserveLocalQuestFocusProgress({
		questId = 42,
		eventType = "QUEST_PROGRESS",
		text = "Local objective: 6/8",
		eventFacts = a:BuildAnnouncementFacts("QUEST_PROGRESS", 1, "item", false, 6, 8),
	})
	a:Drain()
	assert(frame.rows[2].title.text:find("6/8", 1, true))
	Equal(frame:IsShown(), true, "combat progress stays visible")
	Equal(frame.rows[2].progressFill:GetWidth(), frame.rows[2].progressTrack:GetWidth() * 6 / 8)
	frame.rows[2].progressFill.forbidden = true
	a:QueueQuestFocusRefresh()
	a:Drain()
	Equal(a.invalidCalls, nil)
	frame.rows[2].progressFill.forbidden = false
	for _, name in ipairs({ "statusIcon", "statusSymbol" }) do
		local region = frame.rows[1][name]
		local writes = region.writes
		region.forbidden = true
		a:QueueQuestFocusRefresh()
		a:Drain()
		Equal(region.writes, writes, "restricted status art must not be repainted")
		Equal(a.invalidCalls, nil)
		region.forbidden = false
	end
	Equal(a.localReads, 1)
	frame.forbidden = true
	a:QueueQuestFocusRefresh()
	a:Drain()
	Equal(a.invalidCalls, nil)
	frame.forbidden = false
	a.restricted = false
	a:UpdateQuestFocusWindow()
	a:Drain()
	Equal(a.localReads, 2)
	a.ignored = "Friend"
	a:UpdateQuestFocusWindow()
	a:Drain()
	Equal(#a.questFocusState.members, 1)
	reply.onDone()
	a:Drain()
	Equal(#a.questFocusState.members, 1)
	a.restricted = true
	a.db.profile.questTrackerMode = "hidden"
	a:UpdateQuestFocusWindow()
	a:Drain()
	Equal(frame:IsShown(), false)
	a.restricted = false
	a.db.profile.questTrackerMode = "both"
	a:UpdateQuestFocusWindow()
	a.isEnabled = false
	a:ResetQuestFocusWindow()
	a:Drain()
	Equal(frame:IsShown(), false)
end)

QT:RegisterTest("focus HUD construction and resize callbacks never reenter native scrollbar creation", function()
	local a = Fixture()
	local create, bars = a.CreateOwnedWindowFrame, 0
	function a:CreateOwnedWindowFrame(kind, name, parent, template)
		if template == "MinimalScrollBar" then
			bars = bars + 1
			Equal(bars, 1, "refresh must not create a second HUD during construction")
			-- Native frame validation may deliver layout callbacks inside CreateFrame.
			self:QueueQuestFocusRefresh()
		end
		return create(self, kind, name, parent, template)
	end
	a:UpdateQuestFocusWindow()
	a:Drain()
	Equal(bars, 1)
	local frame = a.questFocusWindow
	for _ = 1, 5 do
		a:QueueQuestFocusRefresh()
	end
	Equal(#a.jobs, 1, "refresh bursts must coalesce into one next-frame render")
	frame:SetSize(400, 200)
	a:Drain()
	Equal(a.questFocusWindow, frame)
	Equal(bars, 1)
	Equal(frame:GetWidth(), 400)
	Equal(frame.body:GetWidth(), 400 - 24)
	Equal(frame.rows[1]:GetWidth(), frame.body:GetWidth())
	local track = frame.rows[2].progressTrack
	Equal(track:GetWidth(), frame.body:GetWidth() - 26)
	frame:SetSize(600, 120)
	a:Drain()
	assert(frame.maximum > 0)
	Equal(frame.body:GetWidth(), 600 - 36)
	Equal(track:GetWidth(), frame.body:GetWidth() - 26)
	frame:SetHeight(800)
	a:Drain()
	Equal(frame.maximum, 0)
	Equal(frame.body:GetWidth(), 600 - 24)
	Equal(frame.rows[1]:GetWidth(), frame.body:GetWidth())
end)

QT:RegisterTest("tracker snapping follows native geometry and controls manual movement without disabling size sliders", function()
	local a = Fixture()
	a.nativeTracker = a:CreateTestUIRegion(a, a.root)
	local tracker = a.nativeTracker
	tracker:SetSize(240, 500)
	tracker.left, tracker.top = 900, 800
	local writes = tracker.writes
	a:UpdateQuestFocusWindow()
	a:Drain()
	local frame = a.questFocusWindow
	local function Anchor(point, x, y)
		local p, relative, rp, px, py = frame:GetPoint(1)
		Equal(p, point)
		Equal(relative, a.root)
		Equal(rp, "BOTTOMLEFT")
		Equal(px, x)
		Equal(py, y)
	end
	Anchor("TOPRIGHT", 900, 800)
	local border = a:CreateTestUIRegion(a, tracker)
	tracker.NineSlice = border
	border.left, border.top = 870, 800
	border:SetSize(275, 500)
	local borderWrites = border.writes
	a:UpdateQuestFocusWindow()
	Anchor("TOPRIGHT", 870, 800)
	Equal(border.writes, borderWrites, "outer bounds are read-only")
	border.left, tracker.left = 70, 100
	a:UpdateQuestFocusWindow()
	Anchor("TOPLEFT", 345, 800)
	tracker.scale = 1.5
	a:UpdateQuestFocusWindow()
	Anchor("TOPLEFT", 517.5, 1200)
	tracker.NineSlice, tracker.scale = nil, 1
	tracker.left = 100
	a:UpdateQuestFocusWindow()
	Anchor("TOPLEFT", 340, 800)
	frame:SetWidth(420)
	a:SaveWindowLayout(frame)
	Equal(a.db.profile.windowLayouts.questFocus.width, 420)
	tracker.left, tracker.scale = 500, 1.5
	a:UpdateQuestFocusWindow()
	a:Drain()
	Anchor("TOPRIGHT", 750, 1200)
	Equal(tracker.writes, writes, "docking must never mutate Blizzard's tracker")
	a.root:SetScale(0.64)
	a:UpdateQuestFocusWindow()
	Anchor("TOPRIGHT", 750, 1200)
	a.root:SetScale(1)
	a:UpdateQuestFocusWindow()
	tracker.forbidden = true
	a:UpdateQuestFocusWindow()
	Anchor("TOPRIGHT", 750, 1200)
	tracker.forbidden = false
	a.restricted = true
	tracker.left = 100
	a:UpdateQuestFocusWindow()
	Anchor("TOPRIGHT", 750, 1200)
	a.restricted = false
	a:SetOption("questTrackerSnapToBlizzard", false)
	a:UpdateQuestFocusWindow()
	Anchor("TOPRIGHT", 750, 1200)
	a.manager = a:CreateTestUIRegion(a)
	a:UpdateQuestFocusWindow(); a:Drain()
	a:SelectQuestFocusWindow()
	local panel = frame.editControls
	local checkbox = panel.SnapCheckbox.Checkbox
	Equal(checkbox:GetChecked(), false)
	assert(frame.grip:IsShown())
	function a:GetWindowDragCursor() return 600, 500 end
	frame.scripts.OnDragStart()
	Equal(frame.dragging, true)
	frame.scripts.OnDragStop()
	frame.grip.scripts.OnMouseDown(frame.grip, "LeftButton")
	Equal(frame.resizing, true)
	frame.grip.scripts.OnMouseUp()
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", a.root, "BOTTOMLEFT", 300, 400)
	a:SaveWindowLayout(frame)
	checkbox:SetChecked(true); checkbox.scripts.OnClick(checkbox); a:Drain()
	Anchor("TOPLEFT", 510, 1200)
	Equal(frame.grip:IsShown(), false)
	frame.grip.scripts.OnMouseDown(frame.grip, "LeftButton")
	Equal(frame.resizing, nil, "stale resize callbacks cannot resize a snapped tracker")
	panel.WidthSlider.change(480); panel.HeightSlider.change(700); a:Drain()
	Equal(frame:GetWidth(), 480)
	Equal(frame:GetHeight(), 700)
	Anchor("TOPLEFT", 510, 1200)
	frame.scripts.OnDragStart(); a:Drain()
	Equal(frame.dragging, true)
	Equal(a:IsQuestTrackerSnapped(), false, "dragging away disables snap")
	assert(frame.grip:IsShown())
	frame.scripts.OnDragStop()
	panel.RevertButton.scripts.OnClick(); a:Drain()
	Equal(a:IsQuestTrackerSnapped(), false)
	assert(frame.grip:IsShown())
	panel.ResetButton.scripts.OnClick(); a:Drain()
	Equal(a:IsQuestTrackerSnapped(), false, "default hover mode has no static snap")
	Equal(frame.grip:IsShown(), true)
	a:SetOption("questTrackerMode", "focus"); a:Drain()
	Equal(a:IsQuestTrackerSnapped(), true)
	Anchor("TOPLEFT", 510, 1200)
	panel.SaveButton.scripts.OnClick(); a:Drain()
	checkbox:SetChecked(false); checkbox.scripts.OnClick(checkbox); a:Drain()
	panel.RevertButton.scripts.OnClick(); a:Drain()
	Equal(a:IsQuestTrackerSnapped(), true)
	Equal(a.invalidCalls, nil)
end)

QT:RegisterTest("tracker content shrinks below its saved maximum and Edit Mode retains full placement bounds", function()
	local a = Fixture()
	a:UpdateQuestFocusWindow()
	a:Drain()
	local frame = a.questFocusWindow
	Equal(frame:GetHeight(), 600)
	assert(frame.panel:GetHeight() < 600)
	Equal(frame.maximum, 0)
	local initialHeight = frame.panel:GetHeight()
	local reply = a.sent[1].receiver
	local objectives = {}
	for i = 1, 20 do
		objectives[i] = { objectiveIndex = i, text = "A long objective that needs room to wrap across the tracker width", current = i, required = 25 }
	end
	reply.onEntry({ questId = 42, objectives = objectives })
	reply.onDone()
	a:Drain()
	Equal(frame.panel:GetHeight(), 600)
	assert(frame.maximum > 0)
	frame.offset = frame.maximum
	a.manager = a:CreateTestUIRegion(a)
	a.manager:Show()
	a:UpdateQuestFocusWindow()
	a:Drain()
	a:SelectQuestFocusWindow()
	frame.editControls.HeightSlider.change(420)
	a:Drain()
	Equal(frame.panel:GetHeight(), 420)
	Equal(a.db.profile.windowLayouts.questFocus.height, 420)
	Equal(frame.editControls.HeightSlider.settingData.settingName, "Max height")
	a.ignored = "Friend"
	a:UpdateQuestFocusWindow()
	a:Drain()
	Equal(frame.panel:GetHeight(), 420, "Edit Mode shows the full maximum even with little content")
	a.manager:Hide()
	a:UpdateQuestFocusWindow()
	a:Drain()
	assert(frame.panel:GetHeight() <= initialHeight)
	Equal(frame:GetHeight(), 420)
	Equal(a.db.profile.windowLayouts.questFocus.height, 420)
	Equal(frame.offset, 0)
	Equal(frame.maximum, 0)
	Equal(frame.panel.points[1][2], frame)
	Equal(frame.panel.points[1][3], "TOPLEFT")
	a:ApplyWindowLayout(frame, true)
	a:Drain()
	assert(frame.panel:GetHeight() < 420)
	Equal(frame:GetHeight(), 420)
end)

QT:RegisterTest(
	"quest status without objective counters is shared by HUD and PQL for local and remote members",
	function()
		local a = Fixture()
		function a:BuildQuestCompareResponseEntries(id)
			return { { questId = id, questTitle = "Delivery quest", isComplete = true } }
		end
		a:UpdateQuestFocusWindow()
		a:Drain()
		local state = a.questFocusState
		local remote = a.sent[1].receiver
		remote.onEntry({ questId = 42, isComplete = true, objectives = {} })
		remote.onDone()
		a:Drain()
		local rows = a:BuildQuestFocusRows(state)
		Equal(#rows, 2)
		Equal(rows[1].title, "You are ready to turn in this quest.")
		Equal(rows[2].title, "Friend is ready to turn in this quest.")
		Equal(rows[1].questStatus, "Ready")
		Equal(rows[2].questStatus, "Ready")
		local icon, symbol = a.questFocusWindow.rows[1].statusIcon, a.questFocusWindow.rows[1].statusSymbol
		Equal(icon:GetAtlas(), "UI-QuestIcon-TurnIn-Normal")
		Equal(icon:IsShown(), true)
		Equal(symbol:IsShown(), false)
		a.partyQuestCompareSession = { members = state.members, expandedQuestIds = { [42] = true } }
		local pql = a:BuildPartyQuestCompareDisplayRows({ { questId = 42, cells = { "Ready", "Ready" } } })
		Equal(pql[2].hint, "Ready")
		Equal(pql[3].hint, "Ready")
		local member = state.members[1]
		member.entries[42].isComplete = false
		Equal(a:BuildQuestFocusRows(state)[1].title, "You are still working on this quest.")
		a:ObserveLocalQuestFocusProgress({ questId = 42, eventType = "QUEST_READY_TO_TURN_IN" })
		a:Drain()
		Equal(member.entries[42].isComplete, true)
		Equal(a:BuildQuestFocusRows(state)[1].title, "You are ready to turn in this quest.")
		a:ObserveLocalQuestFocusProgress({ questId = 42, eventType = "QUEST_COMPLETED" })
		a:Drain()
		Equal(member.entries[42], nil)
		Equal(a:BuildQuestFocusRows(state)[1].title, "You have completed this quest.")
		Equal(a:BuildQuestFocusRows(state)[1].questStatus, "Completed")
		Equal(icon.texture, "Interface\\Buttons\\UI-CheckBox-Check")
		Equal(icon:GetAtlas(), nil, "completed history must discard the previous turn-in atlas")
		Equal(icon:IsShown(), true)
		a:ObserveLocalQuestFocusProgress({ questId = 42, eventType = "QUEST_ACCEPTED" })
		a:Drain()
		Equal(a:BuildQuestFocusRows(state)[1].title, "Loading your quest progress…")
		Equal(a:BuildQuestFocusRows(state)[1].questStatus, "Loading")
		Equal(icon:IsShown(), false)
		Equal(symbol:IsShown(), true)
		Equal(symbol:GetText(), "...")
		member.state = "unknown"
		member.objectiveDetails[42].state = "unknown"
		Equal(a:BuildQuestFocusRows(state)[1].title, "Your quest status is not available yet.")
		a:QueueQuestFocusRefresh(); a:Drain()
		Equal(a:BuildQuestFocusRows(state)[1].questStatus, "Unknown")
		Equal(symbol:GetText(), "?")
	end
)

QT:RegisterTest("ready quest snapshots take priority over objective bars in POT and PQL", function()
	local a = Fixture()
	local objective = { text = "Cleanse the well", kind = "event", current = 0, required = 1, finished = false }
	function a:BuildQuestCompareResponseEntries(id)
		return { { questId = id, questTitle = "Cleansing", isComplete = true, objectives = { objective } } }
	end
	a:UpdateQuestFocusWindow(); a:Drain()
	local state = a.questFocusState
	local remote = a.sent[1].receiver
	remote.onEntry({ questId = 42, isComplete = true, objectives = { objective } })
	remote.onDone(); a:Drain()
	a.partyQuestCompareSession = { members = state.members, expandedQuestIds = { [42] = true } }
	local function CheckReady()
		local rows = a:BuildQuestFocusRows(state)
		Equal(#rows, 2)
		Equal(rows[1].title, "You are ready to turn in this quest.")
		Equal(rows[2].title, "Friend is ready to turn in this quest.")
		local pql = a:BuildPartyQuestCompareDisplayRows({ { questId = 42, cells = { "Ready", "Ready" } } })
		Equal(#pql, 3)
		Equal(pql[2].hint, "Ready")
		Equal(pql[3].hint, "Ready")
	end
	CheckReady()
	for _, member in ipairs(state.members) do
		local detail = member.objectiveDetails[42]
		detail.notice = "Ready" -- A refreshed peer detail must not undo the status.
		detail.objectives = { objective }
	end
	CheckReady()
	objective.finished = nil -- Missing evidence must not be manufactured either.
	CheckReady()
	objective.finished = true -- Contradictory numeric counters remain hidden.
	CheckReady()
	Equal(objective.current, 0)
	Equal(objective.required, 1)
	objective.current = 1
	CheckReady() -- Consistent completed objectives also collapse to readiness.
	for _, member in ipairs(state.members) do
		member.objectiveDetails[42].notice = nil -- Local snapshots have no notice.
	end
	CheckReady()
	for _, member in ipairs(state.members) do
		member.entries[42].isComplete = false
		member.objectiveDetails[42].notice = nil
	end
	objective.finished, objective.current = false, 0
	local rows = a:BuildQuestFocusRows(state)
	Equal(#rows, 4) -- Reverted readiness restores actual unfinished progress.
	Equal(rows[2].hint, "0/1")
	Equal(rows[2].fraction, 0)
end)

QT:RegisterTest("POT status icons retain known readiness while details load and clear reused objective rows", function()
	local a = Fixture()
	a.localObjectives = {}
	function a:BuildQuestCompareResponseEntries(id)
		return { { questId = id, questTitle = "Delivery quest", objectives = self.localObjectives } }
	end
	a:UpdateQuestFocusWindow(); a:Drain()
	local state, frame = a.questFocusState, a.questFocusWindow
	local member, reused = state.members[2], frame.rows[2]
	Equal(reused.statusSymbol:GetText(), "...")
	Equal(reused.statusSymbol:IsShown(), true)
	-- The accepted summary already establishes readiness; the separate
	-- objective request is still pending and must not erase that evidence.
	member.entries[42], member.state = { questId = 42, isComplete = true }, "ready"
	member.objectiveDetails[42].state = "loading"
	a:QueueQuestFocusRefresh(); a:Drain()
	local rows = a:BuildQuestFocusRows(state)
	Equal(rows[2].status, "Ready")
	Equal(rows[2].questStatus, "Ready")
	Equal(reused.statusIcon:GetAtlas(), "UI-QuestIcon-TurnIn-Normal")
	Equal(reused.statusIcon:IsShown(), true)
	Equal(reused.statusSymbol:IsShown(), false)
	a.localObjectives = { { text = "Local objective", objectiveIndex = 1, current = 1, required = 8 } }
	a:QueueQuestFocusRefresh(true); a:Drain()
	Equal(frame.rows[2], reused)
	Equal(a:BuildQuestFocusRows(state)[2].kind, "objective")
	Equal(reused.statusIcon:IsShown(), false)
	Equal(reused.statusSymbol:IsShown(), false)
	Equal(reused.progressTrack:GetWidth(), frame.body:GetWidth() - 26)
	Equal(frame.rows[3].statusIcon:GetAtlas(), "UI-QuestIcon-TurnIn-Normal")
	Equal(a.invalidCalls, nil)
end)

QT:RegisterTest("tracker hover previews another quest without changing focus and retires late replies", function()
	local a = Fixture()
	a:UpdateQuestFocusWindow()
	a:Drain()
	local frame = a.questFocusWindow
	a.hover = 99
	a:UpdateQuestFocusWindow()
	a:Drain()
	Equal(a.questFocusState.id, 99)
	Equal(a.focus, 42)
	local reply = a.sent[#a.sent].receiver
	a.hover = nil
	a:UpdateQuestFocusWindow()
	a:Drain()
	Equal(a.questFocusState.id, 42)
	reply.onEntry({ questId = 99, questTitle = "Late hovered quest" })
	reply.onDone()
	a:Drain()
	Equal(frame.heading.text, "Focused quest 42")
	a.focus = nil
	a:UpdateQuestFocusWindow()
	Equal(frame:IsShown(), false)
	a.hover = 99
	a:UpdateQuestFocusWindow()
	a:Drain()
	Equal(frame:IsShown(), true)
	Equal(a.questFocusState.id, 99)
	a.hover = nil
	a:UpdateQuestFocusWindow()
	Equal(frame:IsShown(), false)
	Equal(next(a.partyQuestProgress), nil)
end)

QT:RegisterTest("native tracker hover identifies only visible readable quest blocks through their children", function()
	local a = Fixture()
	local module = a:CreateTestUIRegion(a, a.root)
	local block = a:CreateTestUIRegion(a, module)
	block.parentModule, block.id = module, 42
	local header = a:CreateTestUIRegion(a, block)
	function a:GetQuestFocusHoverSources()
		return { header }, { quest = module }
	end
	a.GetHoveredTrackerQuestID = QT.GetHoveredTrackerQuestID
	Equal(a:GetHoveredTrackerQuestID(), 42)
	block.id = 43
	Equal(a:GetHoveredTrackerQuestID(), 43)
	block.parentModule = a:CreateTestUIRegion(a, a.root)
	Equal(a:GetHoveredTrackerQuestID(), nil)
	block.parentModule = module
	block:Hide()
	Equal(a:GetHoveredTrackerQuestID(), nil)
	block:Show()
	block.forbidden = true
	Equal(a:GetHoveredTrackerQuestID(), nil)
	block.forbidden = false
	a.restricted = true
	function a:GetQuestFocusHoverSources()
		error("restricted read")
	end
	Equal(a:GetHoveredTrackerQuestID(), nil)
end)

QT:RegisterTest("focus and hover retains the active quest when unrelated waypoint state is unavailable", function()
	local a = Fixture()
	a.GetPartyQuestFocusID = QT.GetPartyQuestFocusID
	a.API.GetActiveTrackedQuestID = function() return a.focus end
	a.API.GetPartyNavigationNativeState = function() error("unreadable waypoint") end
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState.id, 42)
	a.hover = 99
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState.id, 99)
	a.hover = nil
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState.id, 42)
	a.focus = nil
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState, nil, "no active native focus must still hide the window")
	Equal(a.questFocusWindow:IsShown(), false)
end)

QT:RegisterTest("quest tracker preserves full Forever and Retail party identities in headers and statuses", function()
	for _, name in ipairs({ "Mira Frostbrook", "Mira-MoonGuard" }) do
		local a = Fixture()
		a.partyMemberOrder = { "Me", name }
		a:UpdateQuestFocusWindow()
		a:Drain()
		local reply = a.sent[1].receiver
		reply.onEntry({ questId = 42, objectives = { { text = "Supplies", current = 1, required = 8, objectiveIndex = 1 } } })
		reply.onDone()
		a:Drain()
		Equal(a:BuildQuestFocusRows(a.questFocusState)[3].title, name)
		local member = a.questFocusState.members[2]
		member.objectiveDetails[42].objectives = {}
		member.entries[42].isComplete = true
		Equal(a:BuildQuestFocusRows(a.questFocusState)[3].title, name .. " is ready to turn in this quest.")
	end
end)

QT:RegisterTest("quest tracker display modes choose focus hover and hidden without retaining obsolete requests", function()
	local a = Fixture()
	Equal(a:GetQuestTrackerMode(), "both")
	a.hover = 84
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState.id, 84)
	a:SetOption("questTrackerMode", "focus"); a:Drain()
	Equal(a.questFocusState.id, 42)
	a:SetOption("questTrackerMode", "hover"); a:Drain()
	Equal(a.questFocusState.id, 84)
	a.hover = nil
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState, nil)
	a:SetOption("questTrackerMode", "both")
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState.id, 42)
	local stale = a.sent[#a.sent].receiver
	a:SetOption("questTrackerMode", "hidden"); a:Drain()
	Equal(a.questFocusState, nil)
	Equal(a.questFocusWindow:IsShown(), false)
	stale.onEntry({ questId = 42, objectives = {} }); stale.onDone(); a:Drain()
	Equal(a.questFocusState, nil)
	a.manager = a:CreateTestUIRegion(a)
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState.id, nil)
	assert(a.questFocusWindow:IsShown())
	a:SelectQuestFocusWindow()
	local panel = a.questFocusWindow.editControls
	local menu = panel.ModeDropdown.Dropdown
	Equal(#menu.entries, 4)
	Equal(menu.entries[1].text, "Hidden")
	assert(menu.entries[1].selected())
	menu.entries[4].choose(); a:Drain()
	Equal(a:GetQuestTrackerMode(), "both")
	Equal(a.questFocusState.id, 42)
	Equal(panel.TooltipPlacementDropdown, nil)
	Equal(panel.HideTooltipCheckbox, nil)
	assert(panel:IsShown(), "switching displayed quest must not close the mode editor")
	panel.RevertButton.scripts.OnClick(); a:Drain()
	Equal(a:GetQuestTrackerMode(), "hidden")
	assert(panel:IsShown())
	panel.ResetButton.scripts.OnClick(); a:Drain()
	Equal(a:GetQuestTrackerMode(), "hover")
	Equal(a:IsQuestTrackerSnapped(), false)
	Equal(panel.SnapCheckbox.Checkbox.enabled, false)
	menu.entries[2].choose(); a:Drain()
	Equal(panel.SnapCheckbox.Checkbox.enabled, true)
	panel.SaveButton.scripts.OnClick(); a:Drain()
	menu.entries[3].choose(); a:Drain()
	panel.RevertButton.scripts.OnClick(); a:Drain()
	Equal(a:GetQuestTrackerMode(), "focus")
	local oldChoice = menu.entries[1].choose
	a.db.profile = { questTrackerMode = "both", questFocusOpacity = 75, reduceMotion = true }
	oldChoice(); a:Drain()
	Equal(a:GetQuestTrackerMode(), "both", "old menus cannot change another profile")
end)

QT:RegisterTest("quest tracker solo option follows actual grouping and keeps Edit Mode reachable", function()
	local a = Fixture()
	a.partyMemberOrder = { "Me" }
	a:ApplyDefaults(a.db.profile, QT.DEFAULTS.profile)
	Equal(a:GetOption("questTrackerHideSolo"), true)
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState, nil, "new profiles hide the tracker while solo")
	a:SetOption("questTrackerHideSolo", false)
	a:ApplyDefaults(a.db.profile, QT.DEFAULTS.profile)
	Equal(a:GetOption("questTrackerHideSolo"), false, "saved choices survive default application")
	a:UpdateQuestFocusWindow(); a:Drain()
	assert(a.questFocusWindow:IsShown(), "solo display remains available when opted in")
	a:SetOption("questTrackerHideSolo", true); a:Drain()
	Equal(a.questFocusState, nil)
	Equal(a.questFocusWindow:IsShown(), false)
	a.partyMemberOrder = { "Me", "Friend" }
	a:UpdateQuestFocusWindow(); a:Drain()
	assert(a.questFocusWindow:IsShown())
	local stale = a.sent[#a.sent].receiver
	a.restricted = true
	a.partyMemberOrder = { "Me" }
	a:UpdateQuestFocusWindow(); a:Drain()
	stale.onEntry({ questId = 42, objectives = {} }); stale.onDone(); a:Drain()
	Equal(a.questFocusState, nil)
	a.restricted = false
	a.manager = a:CreateTestUIRegion(a)
	a:UpdateQuestFocusWindow(); a:Drain()
	assert(a.questFocusWindow:IsShown())
	a:SelectQuestFocusWindow()
	local panel = a.questFocusWindow.editControls
	local checkbox = panel.HideSoloCheckbox.Checkbox
	Equal(checkbox:GetChecked(), true)
	checkbox:SetChecked(false); checkbox.scripts.OnClick(checkbox); a:Drain()
	Equal(a:GetOption("questTrackerHideSolo"), false)
	panel.RevertButton.scripts.OnClick(); a:Drain()
	Equal(a:GetOption("questTrackerHideSolo"), true)
	panel.ResetButton.scripts.OnClick(); a:Drain()
	Equal(a:GetOption("questTrackerHideSolo"), true)
	Equal(panel.ResetButton.enabled, false)
	panel.SaveButton.scripts.OnClick(); a:Drain()
	checkbox:SetChecked(false); checkbox.scripts.OnClick(checkbox); a:Drain()
	panel.RevertButton.scripts.OnClick(); a:Drain()
	Equal(a:GetOption("questTrackerHideSolo"), true)
end)

local function TooltipFixture()
	local a = Fixture()
	a.cursorX, a.cursorY = 700, 650
	a.root.top = 900
	a.hover = 42
	a.hoverBlock = a:CreateTestUIRegion(a, a.root)
	a.hoverBlock.id = 42
	a.hoverBlock.left, a.hoverBlock.top = 900, 650
	a.hoverBlock:SetSize(240, 80)
	a.hoverNative = true
	a.nativeTracker = a:CreateTestUIRegion(a, a.root)
	a.nativeTracker.left, a.nativeTracker.top = 900, 800
	a.nativeTracker:SetSize(240, 500)
	a.nativeTooltip = a:CreateTestUIRegion(a, a.root)
	local tip = a.nativeTooltip
	tip.left, tip.top = 550, 650
	tip:SetSize(300, 180)
	function tip:GetOwner() return self.tooltipOwner end
	tip.tooltipOwner = a.hoverBlock
	return a, tip
end

QT:RegisterTest("POT hover anchors to the quest block independently of focus snapping", function()
	for _, snap in ipairs({ true, false }) do
		local a, tip = TooltipFixture()
		a.db.profile.questTrackerSnapToBlizzard = snap
		a:UpdateQuestFocusWindow(); a:Drain()
		local frame = a.questFocusWindow
		Equal(tip:IsShown(), false)
		Equal(frame.panel.strata, "TOOLTIP")
		local point, relative, rp, x, y = frame.panel:GetPoint(1)
		Equal(point, "TOPLEFT"); Equal(relative, a.root); Equal(rp, "BOTTOMLEFT")
		Equal(x + frame.panel:GetWidth(), a.hoverBlock.left); Equal(y, a.hoverBlock.top)
		a.cursorX, a.cursorY = 300, 200
		a:Tick(0.1)
		Equal(select(4, frame.panel:GetPoint(1)), x, "moving inside a block does not move its tooltip")
		local anchor = { frame:GetPoint(1) }
		a.hoverBlock.left, a.hoverBlock.top = 20, 40
		a:Tick(0.1)
		local _, _, _, edgeX, edgeY = frame.panel:GetPoint(1)
		assert(edgeX >= 0 and edgeX + frame.panel:GetWidth() <= 1200)
		assert(edgeY <= 900 and edgeY - frame.panel:GetHeight() >= 0)
		for i, v in ipairs(anchor) do Equal(({ frame:GetPoint(1) })[i], v) end
		Equal(a.db.profile.windowLayouts, nil, "hover must not save its position")
		a.hover = nil; a:UpdateQuestFocusWindow(); a:Drain()
		Equal(select(2, frame.panel:GetPoint(1)), frame)
		Equal(frame.panel.strata, "LOW")
	end
end)

QT:RegisterTest("POT full block hover includes objectives but excludes focus and item controls", function()
	local a = TooltipFixture()
	local module = a:CreateTestUIRegion(a, a.root)
	local block = a.hoverBlock
	block:SetParent(module)
	block.parentModule, block.used = module, true
	block:SetSize(240, 220)
	block.HeaderButton = a:CreateTestUIRegion(a, block, "Button")
	block.poiButton = a:CreateTestUIRegion(a, block, "Button")
	block.ItemButton = a:CreateTestUIRegion(a, block, "Button")
	block.poiButton.left, block.poiButton.top = 870, 655
	block.poiButton:SetSize(35, 35)
	block.ItemButton.left, block.ItemButton.top = 1090, 550
	block.ItemButton:SetSize(40, 40)
	local icon = a:CreateTestUIRegion(a, block.ItemButton)
	function module:EnumerateActiveBlocks(callback) callback(block) end
	local foci = { a.root }
	function a:GetQuestFocusHoverSources() return foci, { quest = module } end
	a.GetHoveredTrackerQuestID = QT.GetHoveredTrackerQuestID
	a.cursorX, a.cursorY = 950, 480 -- objective area, not a mouse-enabled header
	Equal(a:GetHoveredTrackerQuestID(), 42)
	a.root:SetScale(0.8); a.cursorX, a.cursorY = 760, 384
	Equal(a:GetHoveredTrackerQuestID(), 42, "hit testing uses physical screen coordinates")
	a.root:SetScale(1); a.cursorX, a.cursorY = 950, 480
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState.id, 42)
	foci = { block.HeaderButton }; Equal(a:GetHoveredTrackerQuestID(), 42)
	foci = { block, icon }; Equal(a:GetHoveredTrackerQuestID(), nil)
	foci = { block.poiButton }; Equal(a:GetHoveredTrackerQuestID(), nil)
	Equal(a:ResolveQuestTrackerHoverFrame(block.poiButton, { quest = module }), nil,
		"controller focus controls use the same exclusion")
	foci = { a.root }; a.cursorX, a.cursorY = 1110, 530
	Equal(a:GetHoveredTrackerQuestID(), nil, "item rectangle excluded even with background foci")
	a.cursorX, a.cursorY = 900, 640
	Equal(a:GetHoveredTrackerQuestID(), nil, "overlapping focus button rectangle excluded")
	a.cursorX, a.cursorY = 950, 480
	foci = { a:CreateTestUIRegion(a, a.root) }
	Equal(a:GetHoveredTrackerQuestID(), nil, "another window occludes the tracker")
	foci = { a.root }; block.used = false
	Equal(a:GetHoveredTrackerQuestID(), nil)
	block.used = true; module:Hide(); Equal(a:GetHoveredTrackerQuestID(), nil)
	module:Show(); block:Hide(); Equal(a:GetHoveredTrackerQuestID(), nil)
	block:Show(); block.id = 73; Equal(a:GetHoveredTrackerQuestID(), 73, "pooled blocks resolve current identity")
	block.forbidden = true; Equal(a:GetHoveredTrackerQuestID(), nil)
	block.forbidden = false; a.restricted = true; Equal(a:GetHoveredTrackerQuestID(), nil)
end)

QT:RegisterTest("POT controller hover retains native placement after suppression and handles UI scale", function()
	local a, tip = TooltipFixture()
	a.controller = true
	a.root:SetScale(0.8); tip.scale, tip.left, tip.top = 1.25, 300, 500
	local right, top = a.hoverBlock.left * a.hoverBlock:GetEffectiveScale(), a.hoverBlock.top * a.hoverBlock:GetEffectiveScale()
	local hide = tip.Hide
	function tip:Hide() hide(self); self.tooltipOwner, self.left, self.top = nil, nil, nil end
	a:UpdateQuestFocusWindow(); a:Drain()
	local frame = a.questFocusWindow
	for _ = 1, 3 do
		a:UpdateQuestFocusWindow(); a:Drain()
		local _, _, _, x, y = frame.panel:GetPoint(1)
		assert(math.abs((x + frame.panel:GetWidth()) * frame:GetEffectiveScale() - right) < 0.001)
		assert(math.abs(y * frame:GetEffectiveScale() - top) < 0.001)
	end
	a.hover = nil; a:UpdateQuestFocusWindow(); a:Drain()
	Equal(select(2, frame.panel:GetPoint(1)), frame)
end)

QT:RegisterTest("POT eases hover movement returns home and delays dismissal without retaining interests", function()
	local a = TooltipFixture()
	a.db.profile.reduceMotion = false
	a.hover = nil
	a:UpdateQuestFocusWindow(); a:Drain()
	local frame = a.questFocusWindow
	Equal(frame:GetAlpha(), 0)
	a:Tick(0.08); assert(frame:GetAlpha() > 0 and frame:GetAlpha() < 1)
	a:Tick(0.2); Equal(frame:GetAlpha(), 1)
	local homeX = frame.presentation.x
	a.hover = 42; a:UpdateQuestFocusWindow(); a:Drain()
	a:Tick(0.04)
	assert(frame.presentation.x > homeX and frame.presentation.x < 560)
	a:Tick(0.2); Equal(frame.presentation.x, 560)
	a.hover = 84; a.hoverBlock.id = 84; a.hoverBlock.left = 600
	a:UpdateQuestFocusWindow(); a:Drain(); a:Tick(0.04)
	assert(frame.presentation.x > 260 and frame.presentation.x < 560)
	a.hover = nil; a:UpdateQuestFocusWindow(); a:Drain(); a:Tick(0.2)
	Equal(select(2, frame.panel:GetPoint(1)), frame)
	Equal(frame.heading.text, "Focused quest 42")
	a.hover = 84; a.focus = nil
	a:UpdateQuestFocusWindow(); a:Drain(); a:Tick(0.2)
	a.hover = nil; a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState, nil, "requests retire before the leave delay ends")
	a:Tick(0.1); Equal(frame:GetAlpha(), 1)
	a:UpdateQuestFocusWindow(); a:Drain(); a:Tick(0.1)
	Equal(frame:GetAlpha(), 1, "polling must not restart the delay")
	a:Tick(0.1); assert(frame:GetAlpha() < 1)
	a:Tick(0.2); Equal(frame:IsShown(), false)
	Equal(frame.scripts.OnUpdate, nil)
end)

QT:RegisterTest("POT focus changes fade old content then reveal the latest quest and cancel stale transitions", function()
	local a = Fixture()
	a.db.profile.reduceMotion = false
	a:UpdateQuestFocusWindow(); a:Drain(); a:Tick(0.2)
	local frame = a.questFocusWindow
	a.focus = 43; a:UpdateQuestFocusWindow(); a:Drain()
	Equal(frame.heading.text, "Focused quest 42")
	a:Tick(0.06); assert(frame:GetAlpha() > 0 and frame:GetAlpha() < 1)
	a.focus = 44; a:UpdateQuestFocusWindow(); a:Drain(); a:Tick(0.1)
	Equal(frame.heading.text, "Focused quest 44")
	Equal(frame:GetAlpha(), 0)
	a:Tick(0.2); Equal(frame:GetAlpha(), 1)
	a.focus = nil; a:UpdateQuestFocusWindow(); a:Drain(); a:Tick(0.1)
	Equal(frame:GetAlpha(), 1, "clearing focus observes the dismissal delay too")
	a:Tick(0.16)
	assert(frame:GetAlpha() < 1 and frame:IsShown())
	a.focus = 44; a:UpdateQuestFocusWindow(); a:Drain(); a:Tick(0.2)
	Equal(frame:GetAlpha(), 1); assert(frame:IsShown())
	a.focus = 45; a:UpdateQuestFocusWindow(); a:Drain()
	a.db.profile = { questTrackerMode = "hidden" }
	a:Tick(0.2); Equal(frame:IsShown(), false); Equal(frame.presentation, nil)
end)

QT:RegisterTest("POT leaves the native tooltip visible until matching content can render", function()
	local a, tip = TooltipFixture()
	a.hover = nil; a:UpdateQuestFocusWindow(); a:Drain()
	local frame = a.questFocusWindow
	frame.heading.forbidden = true
	a.hover, a.hoverBlock.id = 84, 84
	a:UpdateQuestFocusWindow(); a:Drain(); a:Tick(0.2)
	Equal(tip:IsShown(), true)
	Equal(frame.presentation.id, 42)
	frame.heading.forbidden = false
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(frame.heading.text, "Focused quest 84")
	Equal(tip:IsShown(), false)
end)

QT:RegisterTest("POT reduced motion skips movement fades and the hover leave delay", function()
	local a = TooltipFixture()
	a.db.profile.questTrackerMode = "hover"
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusWindow:GetAlpha(), 1)
	a.hover = nil; a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusWindow:IsShown(), false)
	Equal(a.questFocusWindow.scripts.OnUpdate, nil)
end)

QT:RegisterTest("POT restores native quest tooltips when switching to hidden or focus display", function()
	for _, mode in ipairs({ "hidden", "focus" }) do
		local a, tip = TooltipFixture()
		local module = a:CreateTestUIRegion(a, a.root)
		a.hoverBlock.parentModule = module
		local rebuilt = 0
		function module:OnBlockHeaderEnter(block)
			Equal(block, a.hoverBlock)
			rebuilt = rebuilt + 1
			tip.tooltipOwner = block
			tip:Show()
		end
		a:UpdateQuestFocusWindow(); a:Drain()
		Equal(tip:IsShown(), false)
		-- Native Hide is allowed to clear its owner; rebuild current data.
		tip.tooltipOwner = nil
		a:SetOption("questTrackerMode", mode); a:Drain()
		Equal(tip:IsShown(), true)
		Equal(rebuilt, 1)
		for _ = 1, 3 do a:UpdateQuestFocusWindow(); a:Drain() end
		Equal(rebuilt, 1, "restoration runs once")
		Equal(tip:IsShown(), true, "non-hover modes leave the native tooltip alone")
		a:SetOption("questTrackerMode", "both"); a:UpdateQuestFocusWindow(); a:Drain()
		Equal(tip:IsShown(), false)
	end
end)

QT:RegisterTest("POT tooltip restoration rejects retired headers and defers inaccessible native UI", function()
	for _, change in ipairs({
		function(a) a.hover = nil end,
		function(a) a.hoverBlock.id = 99 end,
		function(a) a.hoverBlock:Hide() end,
		function(a) a.hoverBlock.parentModule = a:CreateTestUIRegion(a) end,
		function(a, tip) tip.tooltipOwner = a:CreateTestUIRegion(a) end,
		function(a, tip) tip:Show() end,
		function(a, tip) tip.GetOwner = function() error("unreadable") end end,
	}) do
		local a, tip = TooltipFixture()
		local module = a:CreateTestUIRegion(a, a.root)
		a.hoverBlock.parentModule = module
		local rebuilt = 0
		function module:OnBlockHeaderEnter() rebuilt = rebuilt + 1 end
		a:UpdateQuestFocusWindow(); a:Drain()
		change(a, tip)
		a:SetOption("questTrackerMode", "hidden"); a:Drain()
		Equal(a.questFocusSuppressedTooltip, nil)
		Equal(rebuilt, 0, "must not restore a reused or departed tooltip")
		Equal(a.invalidCalls, nil)
	end
	local a, tip = TooltipFixture()
	local module = a:CreateTestUIRegion(a, a.root)
	a.hoverBlock.parentModule = module
	local rebuilt = 0
	function module:OnBlockHeaderEnter() rebuilt = rebuilt + 1; tip:Show() end
	a:UpdateQuestFocusWindow(); a:Drain()
	a.restricted = true
	a:SetOption("questTrackerMode", "focus"); a:Drain()
	Equal(rebuilt, 0)
	a.restricted = false
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(rebuilt, 1)
	Equal(tip:IsShown(), true)
end)

QT:RegisterTest("POT native tooltip suppression cannot hide unrelated pooled protected or restricted UI", function()
	-- Only replace a tooltip when POT is presenting that exact hover.
	for _, configure in ipairs({
		function(a) a.db.profile.questTrackerMode = "hidden" end,
		function(a) a.db.profile.questTrackerMode = "focus"; a.focus = nil end,
		function(a) a.db.profile.questTrackerMode = "focus"; a.focus = 84 end,
		function(a) a.db.profile.questTrackerMode = "hover"; a.hover = nil end,
		function(a) a.focus, a.hover = nil, nil end,
		function(a) a.db.profile.questTrackerHideSolo = true; a.partyMemberOrder = { "Me" } end,
		function(a) a.manager = a:CreateTestUIRegion(a) end,
	}) do
		local gated, native = TooltipFixture()
		configure(gated)
		gated:UpdateQuestFocusWindow(); gated:Drain()
		Equal(native:IsShown(), true, "native tooltip must remain when POT is not presenting that hover")
	end
	local a, tip = TooltipFixture()
	-- A child button can share a quest ancestor while its tooltip is an item.
	tip.tooltipOwner = a:CreateTestUIRegion(a, a.hoverBlock)
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(tip:IsShown(), true)
	tip.tooltipOwner = a.hoverBlock
	a.hoverNative = false -- bonus/world reward headers are not quest progress
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(tip:IsShown(), true)
	a.hoverNative = true
	a.hoverBlock.id = 99
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(tip:IsShown(), true, "recycled quest owner must not qualify")
	a.hoverBlock.id = 42
	tip.protected = true
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(tip:IsShown(), true)
	tip.protected, tip.forbidden = false, true
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(tip.shown, true)
	tip.forbidden = false
	a.restricted = true
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(tip:IsShown(), true)
	a.restricted = false
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(tip:IsShown(), false)
	Equal(a.questFocusWindow:IsShown(), true)
	Equal(a.invalidCalls, nil)
	tip:Show()
	a.questFocusWindow.panel:Hide()
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(tip:IsVisible(), true, "a shown POT frame with invisible content must not suppress the native tooltip")
	a.questFocusWindow.panel:Show()
	local stale = a.questFocusState
	a.db.profile = { questTrackerMode = "both", reduceMotion = true }
	a:SuppressQuestFocusTooltip(a.questFocusWindow, stale)
	Equal(tip:IsShown(), true, "an obsolete profile must not hide a native tooltip before the next render")
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(tip:IsShown(), false, "the current visible POT still replaces its matching tooltip")
	tip:Show()
	a.db.profile.questTrackerMode = "hidden"
	a:SuppressQuestFocusTooltip(a.questFocusWindow, a.questFocusState)
	Equal(tip:IsShown(), true, "changing display mode must take effect before any queued render")
	-- Blizzard owns the next Show; disable/leave must never resurrect it.
	local writes = tip.writes
	a.isEnabled = false
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(tip.writes, writes)
	Equal(a.questFocusWindow:IsShown(), false)
end)

QT:RegisterTest("native quest hover events coalesce and revalidate after leave disable and edit mode", function()
	local a, tip = TooltipFixture()
	a.hoverEvents = a:CreateTestUIRegion(a)
	a:UpdateQuestFocusWindow(); a:Drain()
	local events, frame = a.hoverEvents, a.questFocusWindow
	for _ = 1, 3 do events:TriggerEvent("OnQuestBlockHeader.OnEnter") end
	Equal(#a.jobs, 1)
	a.hover = nil
	a:Drain()
	Equal(select(2, frame.panel:GetPoint(1)), frame)
	a.hover = 42
	events:TriggerEvent("OnQuestBlockHeader.OnEnter")
	a.isEnabled = false
	a:ResetQuestFocusWindow(); a:Drain()
	Equal(frame:IsShown(), false)
	a.isEnabled = true
	tip:Show()
	a.manager = a:CreateTestUIRegion(a)
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(select(2, frame.panel:GetPoint(1)), frame, "Edit Mode retains normal full placement bounds")
	Equal(tip:IsShown(), true)
end)

QT:RegisterTest("controller tracker browsing follows native selected POIs without changing focus and restores mouse hover deliberately", function()
	local a = Fixture()
	local module = a:CreateTestUIRegion(a, a.root)
	local block = a:CreateTestUIRegion(a, module)
	block.parentModule, block.id = module, 51
	local poi = a:CreateTestUIRegion(a, block)
	local mouseBlock = a:CreateTestUIRegion(a, module)
	mouseBlock.parentModule, mouseBlock.id = module, 52
	a.mouseX, a.mouseY = 10, 20
	function a:GetPlayerLocationHoverCursorPosition() return self.mouseX, self.mouseY end
	function a:IsNativeGamepadMode() return true end
	function a:RegisterGamepadObserver(owner, callback) self.observerOwner, self.observer = owner, callback end
	function a:UnregisterGamepadObserver(owner) Equal(owner, self.observerOwner); self.observer = nil end
	function a:GetQuestFocusHoverSources() return { mouseBlock }, { quest = module } end
	a.GetHoveredTrackerQuestID = QT.GetHoveredTrackerQuestID
	a:InitializeGamepadTracker()
	local notify = a.observer
	notify({ available = true, uiFocused = true, frame = module, button = poi })
	Equal(a:GetHoveredTrackerQuestID(), 51)
	Equal(a.focus, 42, "previewing a selected header never sets tracked focus")
	block.id = 53
	Equal(a:GetHoveredTrackerQuestID(), 53, "pooled native blocks must resolve their current identity")
	a.mouseX = 11
	Equal(a:GetHoveredTrackerQuestID(), 52)
	notify({ available = true, uiFocused = true, frame = module, button = poi })
	Equal(a:GetHoveredTrackerQuestID(), 52, "an unchanged focus snapshot must not steal mouse hover")
	notify({ available = true, uiFocused = true, frame = module, button = block })
	Equal(a:GetHoveredTrackerQuestID(), 53)
	block:Hide()
	Equal(a:GetHoveredTrackerQuestID(), nil)
	block:Show()
	notify({ available = false, uiFocused = false })
	Equal(a:GetHoveredTrackerQuestID(), 52)
	a:ResetGamepadTracker()
	notify({ available = true, uiFocused = true, frame = module, button = poi })
	Equal(a:GetHoveredTrackerQuestID(), 52, "retired observer cannot restore a controller hover")
end)

QT:RegisterTest("controller tracker hover preserves mode eligibility and never adopts unrelated or forbidden native frames", function()
	local a = Fixture()
	local module = a:CreateTestUIRegion(a, a.root)
	local block = a:CreateTestUIRegion(a, module)
	block.parentModule, block.id = module, 51
	function a:IsNativeGamepadMode() return true end
	function a:GetPlayerLocationHoverCursorPosition() return 0, 0 end
	function a:GetQuestFocusHoverSources() return {}, { quest = module } end
	a.GetHoveredTrackerQuestID = QT.GetHoveredTrackerQuestID
	a.gamepadTracker = { available = true, uiFocused = true, button = block, mouseX = 0, mouseY = 0 }
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState.id, 51)
	a.db.profile.questTrackerMode = "focus"
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState.id, 42)
	a.db.profile.questTrackerMode = "hover"
	block.parentModule = a:CreateTestUIRegion(a, a.root)
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState, nil)
	block.parentModule, block.forbidden = module, true
	Equal(a:GetHoveredTrackerQuestID(), nil)
	block.forbidden = false
	a.restricted = true
	Equal(a:GetHoveredTrackerQuestID(), nil)
end)



QT:RegisterTest("native party tooltip reader copies player blocks and rejects inaccessible data", function()
	local a = Fixture(); local secret = {}; local data
	function a:CanAccessValue(v) return v ~= secret end
	function a:CanAccessTable(v) return type(v) == "table" and v ~= secret end
	function a:RecordDiagnosticError() self.errors = (self.errors or 0) + 1 end
	local read = a:CreatePartyQuestNativeAdapter({
		LineTypes = { QuestPlayer = 18, QuestTitle = 17, QuestObjective = 8 },
		GetQuestPartyProgress = function(id, omit, ignoreSelf)
			Equal(id, 42); Equal(omit, true); Equal(ignoreSelf, true); return data
		end,
	})
	data = { lines = {
		{ type = 17, leftText = "Quest" },
		{ type = 18, leftText = "|cff00ff00Friend|r" },
		{ type = 8, leftText = "Wolves 2/8" },
		{ args = { { field = "type", intVal = 18 }, { field = "leftText", stringVal = "Other" } } },
		{ type = 0, leftText = "Ready for turn-in" },
	} }
	local blocks = assert(read(42)); Equal(#blocks, 2)
	Equal(blocks[1].name, "Friend"); Equal(blocks[1].lines[1], "Wolves 2/8")
	Equal(blocks[2].lines[1], "Ready for turn-in")
	data.lines[3].leftText = "Changed"; Equal(blocks[1].lines[1], "Wolves 2/8")
	data.lines[4] = { type = 18, leftText = secret }
	blocks = read(42); Equal(#blocks, 1); Equal(#blocks[1].lines, 1)
	data = { lines = secret }; Equal(read(42), nil)
	data = { lines = setmetatable({}, { __index = function() error("unreadable") end }) }
	data.lines[1] = secret; Equal(#read(42), 0)
	a.restricted = true; Equal(read(42), nil)
end, { offline = true })

QT:RegisterTest("quest focus native party data replaces loading and respects roster and QT detail", function()
	local a = Fixture()
	local member = { name = "Friend", state = "loading", supportsObjectives = true, entries = {}, objectiveDetails = {} }
	local state = { id = 42, members = { member }, nativeBlocks = {
		{ name = "Friend", lines = { "Wolves 2/8" } },
		{ name = "Departed", lines = { "Should not be shown" } },
	} }
	local rows = a:BuildQuestFocusRows(state)
	Equal(#rows, 2); Equal(rows[1].title, "Friend"); Equal(rows[2].title, "Wolves 2/8"); Equal(rows[2].fraction, 0.25)
	member.objectiveDetails[42] = { questId = 42, state = "ready", objectives = { { text = "QT wolves", current = 3, required = 8 } } }
	rows = a:BuildQuestFocusRows(state); Equal(rows[2].title, "QT wolves")
	member.objectiveDetails[42] = { state = "unknown" }
	state.nativeBlocks[1].lines = { "Ready for turn-in" }
	rows = a:BuildQuestFocusRows(state); Equal(rows[2].title, "Ready for turn-in"); Equal(rows[2].fraction, nil)
	state.nativeBlocks = nil; rows = a:BuildQuestFocusRows(state); Equal(#rows, 1)
end)
QT:RegisterTest("quest focus native party ambiguous short names never attach to the wrong realm", function()
	local a = Fixture()
	local state = { id = 42, members = {
		{ name = "Friend-One", state = "loading", entries = {}, objectiveDetails = {} },
		{ name = "Friend-Two", state = "loading", entries = {}, objectiveDetails = {} },
	}, nativeBlocks = { { name = "Friend", lines = { "Wolves 2/8" } } } }
	local rows = a:BuildQuestFocusRows(state); Equal(#rows, 2)
	state.nativeBlocks[1].name = "Friend-Two"
	rows = a:BuildQuestFocusRows(state); Equal(#rows, 3); Equal(rows[2].title, "Friend-Two")
end)
QT:RegisterTest("quest focus native party changes refresh without incoming QT packets", function()
	local a = Fixture(); local count = 2
	a.API.GetNativePartyQuestProgress = function(id)
		Equal(id, 42); return { { name = "Friend", lines = { "Wolves " .. count .. "/8" } } }
	end
	a:UpdateQuestFocusWindow()
	local rows = a:BuildQuestFocusRows(a.questFocusState)
	Equal(rows[#rows].title, "Wolves 2/8")
	count = 3; a:UpdateQuestFocusWindow(); rows = a:BuildQuestFocusRows(a.questFocusState)
	Equal(rows[#rows].title, "Wolves 3/8")
	a.ignored = "Friend"; a:UpdateQuestFocusWindow(); rows = a:BuildQuestFocusRows(a.questFocusState)
	for _, row in ipairs(rows) do assert(row.title ~= "Wolves 3/8") end
end)


QT:RegisterTest("POT and PQL prioritize confirmed readiness without inferring it from finished objectives", function()
	local a = Fixture()
	a:UpdateQuestFocusWindow(); a:Drain()
	local state = a.questFocusState
	local objectives = {}
	for i = 1, 3 do objectives[i] = { text = "Objective " .. i, kind = "monster", finished = true, current = 3, required = 3 } end
	a.partyQuestCompareSession = {members = state.members, expandedQuestIds = {[42] = true}}
	for _, member in ipairs(state.members) do
		member.state = "ready"
		member.entries[42] = {questId = 42, isComplete = true}
		member.objectiveDetails[42] = {questId = 42, state = "ready", objectives = objectives}
	end
	for _, detailState in ipairs({"ready", "loading", "unknown", "absent"}) do
		for _, member in ipairs(state.members) do
			member.objectiveDetails[42] = detailState ~= "absent" and {questId = 42, state = detailState, objectives = objectives} or nil
		end
		local pot = a:BuildQuestFocusRows(state)
		Equal(#pot, 2)
		Equal(pot[1].title, "You are ready to turn in this quest.")
		Equal(pot[2].title, "Friend is ready to turn in this quest.")
		local pql = a:BuildPartyQuestCompareDisplayRows({{questId = 42, cells = {"Ready", "Ready"}}})
		Equal(#pql, 3); Equal(pql[2].hint, "Ready"); Equal(pql[3].hint, "Ready")
	end
	for _, member in ipairs(state.members) do
		member.entries[42].isComplete = false
		member.objectiveDetails[42] = {questId = 42, state = "ready", objectives = objectives}
	end
	local pot = a:BuildQuestFocusRows(state)
	Equal(#pot, 8); Equal(pot[1].questStatus, "Have"); Equal(pot[1].status, nil)
	Equal(pot[2].fraction, 1)
	Equal(#objectives, 3); Equal(objectives[1].current, 3)
end)

local function ExternalTrackerFixture()
	local a, tip = TooltipFixture()
	a:InitializeQuestTrackerProviders()
	function a:BindQuestFocusTooltipShow(tooltip, callback)
		self.tooltipShowBindings = (self.tooltipShowBindings or 0) + 1
		local show = tooltip.Show
		function tooltip:Show() show(self); callback(self) end
		return true
	end
	a.GetHoveredTrackerQuestID = QT.GetHoveredTrackerQuestID
	a.GetQuestTrackerAnchorFrame = QT.GetQuestTrackerAnchorFrame
	function a:UpdatePartyQuestFocusIndicators() end -- unrelated routing uses its own private fixture
	function a:GetFlareUIQuestTrackerAPI() return self.flare end
	function a:GetFlareUIQuestTrackerFrame() return self.nativeTracker end
	a.trackerClip = a:CreateTestUIRegion(a, a.nativeTracker)
	a.trackerClip.left, a.trackerClip.top = 900, 750
	a.trackerClip:SetSize(240, 300)
	a.content = a:CreateTestUIRegion(a, a.trackerClip)
	function a.trackerClip:GetScrollChild() return a.content end
	a.line = a:CreateTestUIRegion(a, a.content)
	a.line.questID, a.line.kind = 42, "title"
	a.line.left, a.line.top = 900, 700
	a.line:SetSize(240, 20)
	function a.line:GetFrameStrata() return "MEDIUM" end
	a.objective = a:CreateTestUIRegion(a, a.content)
	a.objective.questID, a.objective.kind = 42, "objective"
	a.objective.left, a.objective.top = 910, 675
	a.objective:SetSize(230, 30)
	a.line.focusButton = a:CreateTestUIRegion(a, a.line)
	a.line.focusButton.left, a.line.focusButton.top = 880, 700
	a.line.focusButton:SetSize(12, 12)
	a.foci = { a.line }
	function a:GetQuestFocusHoverSources() return self.foci, {}, self.root end
	a.flareRows = { { questID = 42, line = a.line, point = "TOPRIGHT", x = 875, y = 702, size = 22 } }
	a.flareActive = true
	local api = {}
	function api:IsActive() return a.flareActive end
	function api:GetRows() return a.flareRows end
	function api:RegisterCallback(owner, callback) a.observerOwner, a.observer = owner, callback end
	function api:UnregisterCallback(owner) Equal(owner, a.observerOwner); a.observer = nil end
	a.testFlareAPI = api
	tip.tooltipOwner = a.line
	return a, tip
end

QT:RegisterTest("FlareUI public rows support late loading objective hover proxy controls and recycling without frame hooks", function()
	local a = ExternalTrackerFixture()
	Equal(a:GetHoveredTrackerQuestID(), nil)
	a.flare = a.testFlareAPI
	Equal(a:GetHoveredTrackerQuestID(), 42)
	local nativeWrites = a.line.writes
	a.foci = { a.objective }; Equal(a:GetHoveredTrackerQuestID(), 42)
	local proxy = a:CreateTestUIRegion(a, a.root)
	proxy.line = a.objective
	a.foci = { proxy }; Equal(a:GetHoveredTrackerQuestID(), 42)
	a.foci = { a.line.focusButton }; Equal(a:GetHoveredTrackerQuestID(), nil)
	a.foci = { a.root }; a.cursorX, a.cursorY = 930, 660
	Equal(a:GetHoveredTrackerQuestID(), 42, "whole objective area works without mouse-enabled text")
	local overlay = a:CreateTestUIRegion(a, a.root)
	a.foci = { overlay }; Equal(a:GetHoveredTrackerQuestID(), nil, "unrelated window covers the tracker")
	a.foci = { a.line }
	a.line.questID = 99
	Equal(a:GetHoveredTrackerQuestID(), 99, "recycled titles use current identity, never the stale API ID")
	Equal(a:GetExternalQuestTrackerMarker(99), nil)
	a.line.questID = 42
	a.objective.questID = 99; a.foci = { a.objective }
	Equal(a:GetHoveredTrackerQuestID(), 99, "recycled objectives cannot retain old membership")
	Equal(a.line.writes, nativeWrites)
	Equal(a.line.scripts.OnEnter, nil); Equal(a.line.scripts.OnLeave, nil)
	a.flareActive = false; a.foci = { a.line }; Equal(a:GetHoveredTrackerQuestID(), nil)
	a.flareActive = true; a.line:Hide(); Equal(a:GetHoveredTrackerQuestID(), nil)
	a.line:Show(); a.line.forbidden = true; Equal(a:GetHoveredTrackerQuestID(), nil)
	a.line.forbidden = false
	local callback = a.observer
	a.flare = nil; a:RefreshExternalQuestTrackerRows()
	Equal(a.observer, nil)
	callback(); a:Drain(); Equal(a:GetHoveredTrackerQuestID(), nil)
end)

QT:RegisterTest("FlareUI POT replaces only its live quest tooltip and restores alpha for other modes and owners", function()
	for _, mode in ipairs({ "focus", "hidden" }) do
		local a, tip = ExternalTrackerFixture(); a.flare = a.testFlareAPI
		tip:SetAlpha(0.8)
		a:UpdateQuestFocusWindow(); a:Drain()
		Equal(a.questFocusState.id, 42); Equal(tip:GetAlpha(), 0); Equal(tip:IsShown(), true)
		Equal(a.questFocusWindow.panel.strata, "TOOLTIP")
		a:SetOption("questTrackerMode", mode); a:Drain()
		Equal(tip:GetAlpha(), 0.8); Equal(tip:IsShown(), true)
	end
	local a, tip = ExternalTrackerFixture(); a.flare = a.testFlareAPI
	a:UpdateQuestFocusWindow(); a:Drain(); Equal(tip:GetAlpha(), 0)
	tip.tooltipOwner = a:CreateTestUIRegion(a, a.root)
	a:UpdateQuestFocusWindow(); a:Drain(); Equal(tip:GetAlpha(), 1, "item and unrelated tooltips recover")
	tip.tooltipOwner = a.objective; a.foci = { a.objective }
	a:UpdateQuestFocusWindow(); a:Drain(); Equal(tip:GetAlpha(), 0)
	a.db.profile = { questTrackerMode = "focus" }; a:UpdateQuestFocusWindow(); a:Drain()
	Equal(tip:GetAlpha(), 1)
	a.db.profile.questTrackerMode = "both"; a:UpdateQuestFocusWindow(); a:Drain()
	Equal(tip:GetAlpha(), 0)
	a.isEnabled = false; a:UpdateQuestFocusWindow(); a:Drain(); Equal(tip:GetAlpha(), 1)
end)

QT:RegisterTest("external tracker registration validates providers and preserves native fallback through errors", function()
	local a = ExternalTrackerFixture()
	assert(not a:RegisterQuestTrackerProvider({ name = "Broken", getRows = true }))
	local rows = { {questID = 42, frame = a.line} }
	local config = { name = "Other", getRows = function() return rows end,
		getQuestID = function(f) return f.questID end }
	assert(a:RegisterQuestTrackerProvider(config)); config.getRows = function() error("changed config") end
	Equal(a:GetHoveredTrackerQuestID(), 42, "registration owns its callback configuration")
	assert(a:UnregisterQuestTrackerProvider("Other")); Equal(a:GetHoveredTrackerQuestID(), nil)
	assert(not a:RequestQuestTrackerProviderRefresh("Other"))
	assert(a:RegisterQuestTrackerProvider({name = "Broken", getRows = function() error("provider failed") end,
		getQuestID = function(f) return f.questID end}))
	Equal(a:GetHoveredTrackerQuestID(), nil)
	a.isEnabled = false; a:Drain()
	Equal(#a.questTrackerProviderState.rows, 0)
end)

QT:RegisterTest("FlareUI focus markers use the public item-safe edge and retire on collapse", function()
	local a = ExternalTrackerFixture(); a.flare = a.testFlareAPI
	a:RefreshExternalQuestTrackerRows()
	local marker = a:GetExternalQuestTrackerMarker(42)
	assert(marker); Equal(marker.edge, 875); Equal(marker.direction, -1)
	Equal(a:GetQuestTrackerAnchorFrame(), a.nativeTracker)
	a.flareRows[1].point, a.flareRows[1].x = "TOPLEFT", 1165
	a:RefreshExternalQuestTrackerRows(); marker = a:GetExternalQuestTrackerMarker(42)
	Equal(marker.edge, 1165); Equal(marker.direction, 1)
	a.flareRows = {}; a.trackerClip:Hide(); a.observer(); a:Drain()
	Equal(a:GetExternalQuestTrackerMarker(42), nil)
end)

QT:RegisterTest("FlareUI controller hover retains provider identity and recovers from inaccessible rows", function()
	local a, tip = ExternalTrackerFixture(); a.flare = a.testFlareAPI
	function a:IsNativeGamepadMode() return true end
	function a:GetPlayerLocationHoverCursorPosition() return 0, 0 end
	a.foci = {}
	a.gamepadTracker = { available = true, uiFocused = true, button = a.objective, mouseX = 0, mouseY = 0 }
	tip.tooltipOwner = a.objective
	a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a.questFocusState.hoverExternal.questID, 42); Equal(tip:GetAlpha(), 0)
	Equal(a.focus, 42, "controller browsing does not change quest focus")
	a.gamepadTracker.button = a.line.focusButton
	a:UpdateQuestFocusWindow(); a:Drain(); Equal(tip:GetAlpha(), 1)
	a.gamepadTracker.button = a.objective
	a.objective.forbidden = true
	Equal(a:GetHoveredTrackerQuestID(), nil)
	a.objective.forbidden = false
	Equal(a:GetHoveredTrackerQuestID(), 42)
	a.restricted = true; Equal(a:GetHoveredTrackerQuestID(), nil)
	a.restricted = false; Equal(a:GetHoveredTrackerQuestID(), 42)
	a.flareRows = {}; a.trackerClip:Hide(); a.observer(); a:Drain()
	Equal(a:GetHoveredTrackerQuestID(), nil); Equal(tip:GetAlpha(), 1)
end)

QT:RegisterTest("FlareUI tooltip Show replaces first and repeated hovers before a presentation tick", function()
	local a, tip = ExternalTrackerFixture(); a.flare = a.testFlareAPI
	a.db.profile.reduceMotion = false
	a:RefreshExternalQuestTrackerRows()
	Equal(a.questFocusState, nil)
	Equal(a.tooltipShowBindings, 1)
	tip:Hide(); tip:SetAlpha(0.8); tip:Show()
	Equal(a.questFocusState.id, 42)
	Equal(a.questFocusWindow:IsShown(), true)
	Equal(tip:GetAlpha(), 0, "original tooltip must disappear during Show, without a paced tick")
	-- FlareUI can reuse an already-shown tooltip and pooled rows before its
	-- layout notification is delivered. OnShow alone would miss this change.
	a.line.questID, a.objective.questID, a.flareRows[1].questID = 99, 99, 99
	tip:Show()
	Equal(a.questFocusState.id, 99); Equal(tip:GetAlpha(), 0)
	Equal(a.tooltipShowBindings, 1, "refreshes must not stack hooks")
	tip.tooltipOwner = a:CreateTestUIRegion(a, a.root)
	tip:Show(); Equal(tip:GetAlpha(), 0.8, "unrelated item tooltip is restored synchronously")
	tip.tooltipOwner = a.line
	tip:Show(); Equal(tip:GetAlpha(), 0)
	tip:Hide(); a:ReleaseExternalQuestFocusTooltip()
	Equal(tip:GetAlpha(), 0.8, "hidden shared tooltip must not retain our alpha")
	a:Drain()
end)

QT:RegisterTest("FlareUI immediate tooltip replacement respects modes solo hiding restrictions and render failures", function()
	for _, reason in ipairs({ "hidden", "focus", "solo", "disabled", "restricted", "failed" }) do
		local a, tip = ExternalTrackerFixture(); a.flare = a.testFlareAPI
		a:RefreshExternalQuestTrackerRows()
		if reason == "hidden" or reason == "focus" then a.db.profile.questTrackerMode = reason
		elseif reason == "solo" then a.db.profile.questTrackerHideSolo = true; a.partyMemberOrder = { "Me" }
		elseif reason == "disabled" then a.isEnabled = false
		elseif reason == "restricted" then a.restricted = true
		else function a:RenderQuestFocusWindow() return false end end
		tip:Hide(); tip:Show()
		Equal(tip:GetAlpha(), 1, reason .. " must leave original tooltip available")
	end
	local a, tip = ExternalTrackerFixture(); a.flare = a.testFlareAPI
	a:RefreshExternalQuestTrackerRows(); tip:Show(); Equal(tip:GetAlpha(), 0)
	a.isEnabled = false; tip:Show(); Equal(tip:GetAlpha(), 1)
	a.isEnabled = true
	function a:UpdateQuestFocusWindow() tip:Show(); error("render failed") end
	tip:Show(); Equal(tip:GetAlpha(), 1, "reentrant Show and failed rendering leave the original usable")
	Equal(a.questFocusTooltipShowObserver.running, nil)
end)

QT:RegisterTest("FlareUI partial titles and orphaned visible objectives hover without full button slots", function()
	local a, tip = ExternalTrackerFixture(); a.flare = a.testFlareAPI
	a.flareRows = {} -- FlareUI omits a title without a full 22px button slot.
	a.line.top, a.objective.top = 457, 430 -- viewport ends at 450
	a:RefreshExternalQuestTrackerRows()
	Equal(a:GetHoveredTrackerQuestID(), 42)
	Equal(a:GetExternalQuestTrackerMarker(42), nil)
	tip:Show(); Equal(tip:GetAlpha(), 0, "partial title replaces tooltip synchronously")
	local proxy = a:CreateTestUIRegion(a, a.root); proxy.line = a.line
	a.foci = { proxy }; Equal(a:GetHoveredTrackerQuestID(), 42)
	a.foci = { a.objective }; Equal(a:GetHoveredTrackerQuestID(), nil, "fully clipped objective is not hoverable")
	a.foci = { a.root }; a.cursorX, a.cursorY = 930, 453
	Equal(a:GetHoveredTrackerQuestID(), 42)
	a.cursorY = 445; Equal(a:GetHoveredTrackerQuestID(), nil, "geometry fallback cannot reach outside viewport")
	-- At the top, a title may be completely scrolled away while objectives remain.
	a.line.top, a.objective.top = 790, 755
	a.foci = { a.objective }; tip.tooltipOwner = a.objective
	Equal(a:GetHoveredTrackerQuestID(), 42); tip:Show(); Equal(tip:GetAlpha(), 0)
	Equal(a:GetExternalQuestTrackerMarker(42), nil)
	a.objective.kind = "heading"; Equal(a:GetHoveredTrackerQuestID(), nil)
	a.objective.kind, a.objective.questID = "objective", nil; Equal(a:GetHoveredTrackerQuestID(), nil)
	a.objective.questID = 42
	a.trackerClip:Hide(); a:UpdateQuestFocusWindow(); a:Drain()
	Equal(a:GetHoveredTrackerQuestID(), nil); Equal(tip:GetAlpha(), 1)
end)

QT:RegisterTest("FlareUI objectives keep their title anchor while hover ownership follows the active line", function()
	local a, tip = ExternalTrackerFixture(); a.flare = a.testFlareAPI
	a:UpdateQuestFocusWindow(); a:Drain()
	local frame = a.questFocusWindow
	local x, y = a:GetQuestFocusPanelPosition(frame, a.questFocusState)
	a.foci = { a.objective }; tip.tooltipOwner = a.objective
	tip:Show()
	Equal(a.questFocusState.hoverBlock, a.objective)
	local ox, oy = a:GetQuestFocusPanelPosition(frame, a.questFocusState)
	Equal(ox, x, "objective indentation must not move POT sideways")
	Equal(oy, y, "objectives share the title's vertical anchor")
	Equal(tip:GetAlpha(), 0)
	local row = a.questFocusState.hoverExternal
	a.line.questID = 99
	Equal(a:GetExternalQuestTrackerHoverAnchor(row), nil, "a recycled title cannot anchor another quest")
	a.line.questID = 42
	a.line:Hide()
	Equal(a:GetExternalQuestTrackerHoverAnchor(row), nil)
end)

QT:RegisterTest("party recovery never assigns local objectives by sort order and retries unavailable reads", function()
	for _, order in ipairs({ { "Friend", "Me" }, { "Me", "Friend" } }) do
		local a = Fixture()
		a.hover, a.partyMemberOrder = 42, order
		local read, name, calls = a.BuildQuestCompareResponseEntries, a.GetPlayerFullName, 0
		function a:GetPlayerFullName() end
		function a:BuildQuestCompareResponseEntries(...)
			calls = calls + 1
			if calls > 1 then return read(self, ...) end
		end
		a:UpdateQuestFocusWindow()
		Equal(calls, 0)
		assert(not a.questFocusState.members[1].entries[42])
		a.GetPlayerFullName = name
		a:UpdateQuestFocusWindow()
		local me = a.questFocusState.members[1]
		assert(me.isLocal and me.name == "Me")
		for _ = 1, 20 do a.now = a.now + 0.2; a:UpdateQuestFocusWindow() end
		Equal(calls, 2)
		assert(me.entries[42] and me.state == "ready")
	end
end, { offline = true })

_G.QuestTogether:RecordTestModule("scripts/regression_quest_focus.lua")
