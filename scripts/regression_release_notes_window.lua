-- This module runs in /qt test too: all regions and adapters are private.
local QuestTogether = _G.QuestTogether
local commercialFilm = QuestTogether.newsCommercialFilm
local commercialAudio = QuestTogether.newsCommercialAudio
local clientLocale = QuestTogether.locale
local activeFixtures
local function Register(name, callback, options)
	QuestTogether:RegisterTest(name, function()
		activeFixtures = {}
		local ok, err = pcall(callback)
		local fixtures = activeFixtures
		activeFixtures = nil
		for _, fixture in ipairs(fixtures) do
			assert((fixture.invalidCalls or 0) == 0, "a swallowed error hid an unsafe release notes UI call")
		end
		if not ok then
			error(err, 0)
		end
	end, options)
end
local function Equal(actual, expected)
	assert(actual == expected, "expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local function Region(addon, parent, kind)
	return QuestTogether:CreateTestUIRegion(addon, parent, kind)
end

local function Fixture()
	local addon = setmetatable(
		{ options = {}, regions = {}, frames = {}, settingsOpened = 0 },
		{ __index = QuestTogether }
	)
	addon.parent = Region(addon, nil, "Parent")
	addon.parent.width, addon.parent.height = 1920, 1080
	function addon:GetOption(key)
		return self.options[key]
	end
	function addon:GetReleaseNotesUIParent()
		return self.parent
	end
	function addon:CreateReleaseNotesUIFrame(kind, name, parent, template)
		if name or self.blocked or parent:IsForbidden() then
			self.invalidCalls = (self.invalidCalls or 0) + 1
			error("unsafe frame creation")
		end
		local frame = Region(self, parent, kind)
		self:ApplyTestUITemplate(frame, template)
		self.frames[#self.frames + 1] = frame
		self.regions[#self.regions + 1] = frame
		return frame
	end
	addon.GetOwnedUIParent = addon.GetReleaseNotesUIParent
	addon.CreateOwnedWindowFrame = addon.CreateReleaseNotesUIFrame
	function addon:GetWindowDragCursor()
		return 600, 500
	end
	function addon:IsRuntimeRestricted()
		return self.blocked == true
	end
	function addon:OpenOptionsWindow()
		self.settingsOpened = self.settingsOpened + 1
		if self.settingsThrows then
			error("fixture settings unavailable")
		end
		return self.settingsResult ~= false
	end
	function addon:OpenDiscordSupport()
		self.discordOpened = (self.discordOpened or 0) + 1
		return self.discordResult ~= false
	end
	function addon:OpenPresetWindow()
		self.presetsOpened = (self.presetsOpened or 0) + 1
		if self.presetsThrows then error("fixture chooser unavailable") end
		return self.presetsResult ~= false
	end
	activeFixtures[#activeFixtures + 1] = addon
	return addon
end

local function Notes(count)
	local items = {}
	for index = 1, count or 2 do
		items[index] = "Improvement " .. index .. ": quest progress is easier to follow with your party."
	end
	return {
		version = "5.9.2",
		welcome = "Quest progress and celebrations for your party.",
		sections = {
			{ title = "Latest changes", items = items },
		},
	}
end

Register("release notes window sizes to content and reuses only owned frames", function()
	local a = Fixture()
	assert(a:RenderReleaseNotesWindow(Notes(), "5.9.2", true))
	local frame, frameCount = a.releaseNotesWindow, #a.frames
	assert(frame:IsVisible())
	Equal(frame.title.text, "QuestTogether 5.9.2")
	Equal(frame.labels[1].text, "Welcome to QuestTogether")
	Equal(frame.labels[3].text, "Latest changes")
	assert(frame.labels[4].text:find("Improvement 1", 1, true))
	Equal(frame.scrollBar.shown, false)
	Equal(frame.maximumScroll, 0)
	Equal(a.parent.writes, 0)
	Equal(next(a.parent.scripts), nil)
	local firstHeight = frame.height
	assert(a:RenderReleaseNotesWindow(Notes(40), "5.10.0", false))
	Equal(a.releaseNotesWindow, frame)
	Equal(#a.frames, frameCount)
	Equal(frame.labels[1].text, "What's new")
	assert(frame.height > firstHeight and frame.maximumScroll > 0 and frame.scrollBar.shown)
	assert(frame.height * frame.scale < a.parent.height)
	assert(a:RenderReleaseNotesWindow(Notes(1), "5.10.0", false))
	Equal(frame.scrollBar.shown, false)
	Equal(frame.labels[5].shown, false)
	Equal(frame.scroll.offset, 0)
	Equal(frame.scrollBar:GetScrollPercentage(), 0)
	frame.settings.scripts.OnClick({})
	Equal(a.settingsOpened, 1)
	Equal(frame:IsVisible(), false)
	assert(a:RenderReleaseNotesWindow(Notes(1), "5.10.0", false))
	frame.close.scripts.OnClick({})
	Equal(frame:IsVisible(), false)
	Equal(frame.discord.label.text, "Join our Discord")
end)

Register("release film plays only on request from the newest notes page", function()
	local a, played, stopped = Fixture()
	a.hasLoggedIn, a.db = true, { global = {} }
	a.GetAddonVersion = function() return "5.9.2" end
	a.releaseNotes = Notes()
	local older = Notes()
	older.version = "5.8.0"
	a.releaseNotesHistory = { { version = older.version, locales = { enUS = older } } }
	a.LibChev = setmetatable({
		releaseFilm = { width = 1024, height = 1024, atlas = {poster = {0,0,960,540}}, duration = 39 },
		ReleaseFilmLabel = function(version) return version == "5.9.2" and "Watch video" end,
		PlayReleaseFilm = function(parent, version)
			assert(parent == a.releaseNotesWindow and version == "5.9.2")
			played = true
		end,
		CloseReleaseFilm = function() stopped = true end,
	}, { __index = QuestTogether.LibChev })
	assert(a:OpenReleaseNotes())
	local watch = a.releaseNotesWindow.releaseFilmButton
	assert(watch:IsVisible() and not played)
	Equal(watch:GetHeight(), math.floor(watch:GetWidth() * 9 / 16 + .5))
	watch.scripts.OnClick({})
	assert(played)
	assert(a:ShowReleaseNotesPage(1, true))
	assert(stopped and not watch:IsVisible())
	assert(a:ShowReleaseNotesPage(2))
	assert(not watch:IsVisible())
	assert(a:ShowReleaseNotesPage(1) and watch:IsVisible())
end)

Register("release notes browse history by page or dated picker and reopen at latest", function()
	local a = Fixture()
	a.hasLoggedIn, a.db = true, { global = {} }
	a.GetAddonVersion = function()
		return "5.9.2"
	end
	a.releaseNotes = Notes(2)
	a.releaseNotesDates = { ["5.9.2"] = "2026-09-27" }
	local older, oldest = Notes(40), Notes(1)
	older.version, oldest.version = "5.8.1", "5.7.0"
	older.sections[1].illustration = "quest-partners"
	a.releaseNotesHistory = {
		{ version = older.version, date = "2026-09-27", locales = { enUS = older } },
		{ version = oldest.version, date = "2026-09-26", locales = { enUS = oldest } },
	}
	assert(a:OpenReleaseNotes())
	local frame = a.releaseNotesWindow
	Equal(a.releaseNotesBrowser.index, 1)
	Equal(frame.navigation[4].enabled, false)
	Equal(frame.navigation[5].enabled, false)
	Equal(#frame.navigation, 5)
	assert(frame.navigation[1].enabled)
	for _, index in ipairs({ 1, 2, 4, 5 }) do
		local button = frame.navigation[index]
		for _, method in ipairs({ "SetPushedTexture", "SetHighlightTexture", "SetDisabledTexture" }) do
			Equal(button.buttonTextures[method].texture, button.buttonTextures.SetNormalTexture.texture)
		end
	end
	frame.navigation[1].buttonState = "PUSHED"
	frame.navigation[1].scripts.OnClick({})
	Equal(a.releaseNotesBrowser.index, 3)
	Equal(frame.navigation[1].enabled, false)
	Equal(frame.navigation[1].buttonState, "NORMAL")
	Equal(frame.navigation[1].buttonStateLocked, false)
	Equal(frame.navigation[2].enabled, false)
	frame.navigation[5].buttonState = "PUSHED"
	frame.navigation[5].scripts.OnClick({})
	Equal(frame.navigation[5].buttonState, "NORMAL")
	Equal(frame.navigation[5].enabled, false)
	Equal(a.releaseNotesBrowser.index, 1)
	frame.navigation[2].scripts.OnClick({})
	Equal(frame.title.text, "QuestTogether 5.8.1")
	Equal(frame.navigation[5].enabled, true)
	assert(frame.maximumScroll > 0 and frame.partnerExamples.shown)
	frame.scroll.scripts.OnMouseWheel({}, -10)
	assert(frame.scrollOffset > 0)
	frame.navigation[2].scripts.OnClick({})
	Equal(a.releaseNotesBrowser.index, 3)
	Equal(frame.navigation[2].enabled, false)
	Equal(frame.scrollOffset, 0)
	Equal(frame.partnerExamples.shown, false)
	Equal(a:ShowReleaseNotesPage(4), false)
	Equal(a:ShowReleaseNotesPage(0), false)
	Equal(a:ShowReleaseNotesPage(1.5), false)
	frame.navigation[3].scripts.OnClick({})
	assert(a.releaseNotesBrowser.history)
	assert(frame.historyRows[3].date.text:find("2026-09-26", 1, true))
	frame.historyRows[2].scripts.OnClick({})
	Equal(a.releaseNotesBrowser.index, 2)
	Equal(a.releaseNotesBrowser.history, false)
	Equal(frame.headerLogo.shown, true)
	Equal(frame.historyRows[2].shown, false)
	Equal(a.db.global.releaseNotesSeenVersion, "5.9.2")
	local frames = #a.frames
	frame.navigation[3].scripts.OnClick({})
	frame.navigation[3].scripts.OnClick({})
	Equal(#a.frames, frames)
	frame.navigation[5].scripts.OnClick({})
	Equal(a.releaseNotesBrowser.index, 1)
	Equal(frame.navigation[5].enabled, false)
	frame.navigation[3].scripts.OnClick({})
	Equal(frame.navigation[5].enabled, true)
	frame.navigation[5].scripts.OnClick({})
	Equal(a.releaseNotesBrowser.history, false)
	Equal(frame.navigation[5].enabled, false)
	frame.navigation[2].scripts.OnClick({})
	frame.close.scripts.OnClick({})
	assert(a:OpenReleaseNotes())
	Equal(a.releaseNotesBrowser.index, 1)
	Equal(a.releaseNotesBrowser.history, false)
	-- Retained UI callbacks must respect restrictions and never acknowledge history.
	a.blocked = true
	frame.navigation[2].scripts.OnClick({})
	frame.historyRows[3].scripts.OnClick({})
	Equal(a.releaseNotesBrowser.index, 1)
	Equal(a:ShowReleaseNotesPage(2), false)
	a.blocked = false
end)

Register("release notes settings action keeps the welcome visible when settings cannot open", function()
	local a = Fixture()
	assert(a:RenderReleaseNotesWindow(Notes(), "5.9.2", true))
	local frame = a.releaseNotesWindow
	a.settingsResult = false
	frame.settings.scripts.OnClick({})
	assert(frame:IsVisible())
	a.settingsThrows = true
	frame.settings.scripts.OnClick({})
	assert(frame:IsVisible())
	a.settingsThrows, a.settingsResult = false, true
	frame.settings.scripts.OnClick({})
	Equal(frame:IsVisible(), false)
	Equal(a.settingsOpened, 3)
end)

Register("release notes overflow scrolling clamps and resets when reopened", function()
	local a = Fixture()
	local staleUpdates = 0
	a.parent.width, a.parent.height = 480, 340
	assert(a:RenderReleaseNotesWindow(Notes(40), "5.9.2", false))
	local frame = a.releaseNotesWindow
	assert(frame.height * frame.scale <= a.parent.height)
	assert(frame.width * frame.scale <= a.parent.width)
	Equal(
		frame.scrollBar:GetVisibleExtentPercentage(),
		frame.viewportHeight / (frame.viewportHeight + frame.maximumScroll)
	)
	frame.scrollBar.Forward:RunScript("OnMouseDown", "LeftButton")
	Equal(frame.scroll.offset, 36)
	frame.scrollBar.Back:RunScript("OnMouseDown", "LeftButton")
	Equal(frame.scroll.offset, 0)
	frame.scroll.scripts.OnMouseWheel({}, -2)
	Equal(frame.scroll.offset, 72)
	assert(math.abs(frame.scrollBar:GetScrollPercentage() * frame.maximumScroll - 72) < 0.000001)
	frame.scrollBar:SetScrollPercentage(1, true)
	Equal(frame.scroll.offset, frame.maximumScroll)
	frame.scrollBar.scripts.OnMouseWheel(frame.scrollBar, 10000)
	assert(math.abs(frame.scroll.offset - (frame.maximumScroll - 72)) < 0.000001)
	frame.scrollBar:SetScrollPercentage(0, true)
	frame.scrollBar:TriggerEvent("OnScroll", math.huge)
	Equal(frame.scroll.offset, 0)
	frame.scrollBar:SetScrollPercentage(0.5, true)
	Equal(frame.scroll.offset, frame.maximumScroll / 2)
	assert(a:RenderReleaseNotesWindow(Notes(40), "5.9.2", false))
	Equal(frame.scroll.offset, 0)
	Equal(frame.scrollBar:GetScrollPercentage(), 0)
	frame.scrollBar:SetScript("OnUpdate", function()
		staleUpdates = staleUpdates + 1
	end)
	frame.close.scripts.OnClick({})
	Equal(frame.scrollBar.scripts.OnUpdate, nil)
	frame.scrollBar:TriggerEvent("OnScroll", 0.5)
	Equal(frame.scroll.offset, 0)
	Equal(staleUpdates, 0)
end)

Register("release notes Discord button opens support and dismisses only after success", function()
	local a = Fixture()
	assert(a:RenderReleaseNotesWindow(Notes(), "5.10.0", false))
	local frame = a.releaseNotesWindow
	a.discordResult = false
	frame.discord.scripts.OnClick({})
	assert(frame:IsVisible())
	a.blocked = true
	frame.discord.scripts.OnClick({})
	Equal(a.discordOpened, 1)
	a.blocked, a.discordResult = false, true
	frame.discord.scripts.OnClick({})
	Equal(a.discordOpened, 2)
	Equal(frame:IsVisible(), false)
end)

Register("release notes preset button opens the chooser without applying settings", function()
	local a = Fixture()
	function a:SetOption() error("opening the chooser must not change settings") end
	function a:ApplyPreset() error("opening the chooser must not apply a preset") end
	assert(a:RenderReleaseNotesWindow(Notes(), "5.10.0", false))
	local frame = a.releaseNotesWindow
	Equal(frame.presets.label.text, "Presets")
	assert(frame.minimumWidth >= frame.discord.width + frame.presets.width + frame.settings.width + 86)
	a.presetsResult = false
	frame.presets.scripts.OnClick({})
	assert(frame:IsShown())
	a.presetsThrows = true
	frame.presets.scripts.OnClick({})
	assert(frame:IsShown())
	a.blocked = true
	frame.presets.scripts.OnClick({})
	Equal(a.presetsOpened, 2)
	a.blocked, a.presetsThrows, a.presetsResult = false, false, true
	frame.presets.scripts.OnClick({})
	Equal(a.presetsOpened, 3)
	assert(not frame:IsShown())
end)

Register("release notes only confirms actual visibility and retries unavailable layout", function()
	local a = Fixture()
	a.parent.shown = false
	Equal(a:RenderReleaseNotesWindow(Notes(), "5.9.2", true), false)
	assert(a.releaseNotesWindow:IsShown())
	Equal(a.releaseNotesWindow:IsVisible(), false)
	a.parent.shown = true
	assert(a:RenderReleaseNotesWindow(Notes(), "5.9.2", true))
	a.measureUnavailable = true
	Equal(a:RenderReleaseNotesWindow(Notes(), "5.9.2", true), false)
	Equal(a.releaseNotesWindow:IsShown(), false)
	a.measureUnavailable = false
	assert(a:RenderReleaseNotesWindow(Notes(), "5.9.2", true))
	local b = Fixture()
	b.parent.width = 0
	Equal(b:RenderReleaseNotesWindow(Notes(), "5.9.2", true), false)
	Equal(#b.frames, 0)
	b.parent.width = math.huge
	Equal(b:RenderReleaseNotesWindow(Notes(), "5.9.2", true), false)
	Equal(#b.frames, 0)
	b.parent.width = 800
	assert(b:RenderReleaseNotesWindow(Notes(), "5.9.2", true))
end)

Register("release notes stale callbacks and rendering respect restrictions and quarantine", function()
	for _, boundary in ipairs({ "restricted", "forbidden", "protected" }) do
		local a = Fixture()
		assert(a:RenderReleaseNotesWindow(Notes(40), "5.9.2", false))
		local frame = a.releaseNotesWindow
		if boundary == "restricted" then
			a.blocked = true
		else
			a.parent[boundary] = true
		end
		local writes = 0
		for _, region in ipairs(a.regions) do
			writes = writes + region.writes
		end
		frame.close.scripts.OnClick({})
		frame.settings.scripts.OnClick({})
		frame.presets.scripts.OnClick({})
		frame.scroll.scripts.OnMouseWheel({}, -1)
		frame.scrollBar:TriggerEvent("OnScroll", 0.5)
		Equal(a:RenderReleaseNotesWindow(Notes(), "5.9.2", false), false)
		Equal(a.settingsOpened, 0)
		Equal(a.presetsOpened, nil)
		local after = 0
		for _, region in ipairs(a.regions) do
			after = after + region.writes
		end
		if boundary == "restricted" then
			assert(after > writes, "owned teardown should hide and stop descendants")
		else
			Equal(after, writes)
		end
		Equal(frame.shown, boundary ~= "restricted")
		a.blocked, a.parent.forbidden, a.parent.protected = false, false, false
		assert(a:RenderReleaseNotesWindow(Notes(), "5.9.2", false))
	end
	local a = Fixture()
	a.blocked = true
	Equal(a:RenderReleaseNotesWindow(Notes(), "5.9.2", true), false)
	Equal(#a.frames, 0)
	a.blocked, a.parent.forbidden = false, true
	Equal(a:RenderReleaseNotesWindow(Notes(), "5.9.2", true), false)
	Equal(#a.frames, 0)
end)

Register("release notes rejects an individually forbidden cached label without touching it", function()
	local a = Fixture()
	assert(a:RenderReleaseNotesWindow(Notes(), "5.9.2", false))
	local label = a.releaseNotesWindow.labels[4]
	label.forbidden = true
	local writes = label.writes
	Equal(a:RenderReleaseNotesWindow(Notes(), "5.9.2", false), false)
	Equal(label.writes, writes)
	Equal(a.releaseNotesWindow:IsShown(), false)
	label.forbidden = false
	assert(a:RenderReleaseNotesWindow(Notes(), "5.9.2", false))
end)

Register("release notes interrupted construction remains hidden and retries safely", function()
	local a = Fixture()
	a.failTextureCreate = true
	Equal(a:RenderReleaseNotesWindow(Notes(), "5.9.2", true), false)
	local partial = a.releaseNotesWindow
	assert(partial and not partial:IsShown() and not partial.ready)
	assert(a:RenderReleaseNotesWindow(Notes(), "5.9.2", true))
	assert(a.releaseNotesWindow ~= partial and a.releaseNotesWindow.ready)
	Equal(partial:IsShown(), false)
	Equal(a.parent.writes, 0)
end)

Register("settings chat destination selection rejects restrictions without changing or replaying the choice", function()
	local a = Fixture()
	local scheduled = 0
	a.db = { profile = QuestTogether:DeepCopy(QuestTogether.DEFAULTS.profile) }
	a.opens, a.closes, a.refreshes = 0, 0, 0
	a.API = {
		Delay = function()
			scheduled = scheduled + 1
		end,
	}
	function a:GetResolvedChatLogDestination()
		return self.db.profile.chatLogDestination
	end
	function a:EnsureQuestLogChatFrame()
		self.opens = self.opens + 1
		return {}
	end
	function a:ApplyMainChatFontSizeToChatFrame() end
	function a:CloseQuestLogChatFrame()
		self.closes = self.closes + 1
	end
	function a:RefreshOptionsWindow()
		self.refreshes = self.refreshes + 1
	end
	for _, transition in ipairs({ { "main", "separate" }, { "separate", "main" } }) do
		a.db.profile.chatLogDestination = transition[1]
		a.blocked = true
		local opens, closes, refreshes = a.opens, a.closes, a.refreshes
		Equal(a:ApplyOptionsDropdownSelection("chatLogDestination", transition[2]), false)
		Equal(a.db.profile.chatLogDestination, transition[1])
		Equal(a.opens, opens)
		Equal(a.closes, closes)
		Equal(a.refreshes, refreshes)
		a.blocked = false
		Equal(a.db.profile.chatLogDestination, transition[1], "unblocking does not replay a rejected choice")
		assert(a:ApplyOptionsDropdownSelection("chatLogDestination", transition[2]))
		Equal(a.db.profile.chatLogDestination, transition[2])
		Equal(a.refreshes, refreshes + 1)
		Equal(a.opens, opens + (transition[2] == "separate" and 1 or 0))
		Equal(a.closes, closes + (transition[2] == "main" and 1 or 0))
	end
	-- Ordinary preference-only dropdown edits retain their existing behavior.
	a.blocked = true
	assert(a:ApplyOptionsDropdownSelection("showProgressFor", "party_only"))
	Equal(a.db.profile.showProgressFor, "party_only")
	Equal(scheduled, 0, "rejected choices must not leave work to replay later")
end)

Register("release notes tip cards wrap resize and retire across pages and history", function()
	local a = Fixture()
	a.hasLoggedIn = true
	local notes, older = Notes(40), Notes(1)
	older.version = "5.9.1"
	notes.sections[1].tip = { label = "Tip:", text = string.rep("A long translated example. ", 20) }
	a.releaseNotesBrowser = {
		index = 1,
		entries = { { notes = notes, version = notes.version }, { notes = older, version = older.version } },
	}
	assert(a:ShowReleaseNotesPage(1))
	local frame = a.releaseNotesWindow
	local card, count = frame.tipExamples[1], #a.regions
	-- Translated footer labels can require more than the old 520-pixel minimum.
	-- Compare a genuinely wider layout with the narrowest supported layout.
	frame.userWidth = 1100
	assert(a:RenderReleaseNotesWindow(notes, notes.version, false))
	local wideHeight = card.height
	a.parent.width, a.parent.height = 480, 340
	frame.userWidth = 520
	a.options.lightMode = true
	assert(a:RenderReleaseNotesWindow(notes, notes.version, false))
	Equal(#a.regions, count)
	assert(card.height > wideHeight)
	Equal(card.width, frame.content.width)
	assert(-card.points[1][3] + card.height <= frame.content.height)
	assert(frame.width * frame.scale <= a.parent.width)
	assert(frame.height * frame.scale <= a.parent.height)
	assert(frame.maximumScroll > 0)
	assert(a:ShowReleaseNotesPage(2))
	Equal(card:IsVisible(), false)
	assert(a:ShowReleaseNotesPage(1))
	Equal(frame.tipExamples[1], card)
	Equal(card:IsVisible(), true)
	assert(a:ShowReleaseNotesPage(1, true))
	Equal(card:IsVisible(), false)
	assert(a:ShowReleaseNotesPage(1))
	Equal(card:IsVisible(), true)
	Equal(a.parent.writes, 0)
end, { locale = "client" })

Register("release notes tip samples respect owned region quarantine and recover", function()
	local a = Fixture()
	local notes = Notes(1)
	notes.sections[1].tip = { label = "Tip:", text = "A sample tip." }
	assert(a:RenderReleaseNotesWindow(notes, notes.version, false))
	local card = a.releaseNotesWindow.tipExamples[1]
	for _, region in ipairs({ card, card.label }) do
		region.forbidden = true
		local writes = region.writes
		Equal(a:RenderReleaseNotesWindow(notes, notes.version, false), false)
		Equal(region.writes, writes)
		region.forbidden = false
		assert(a:RenderReleaseNotesWindow(notes, notes.version, false))
		Equal(card:IsVisible(), true)
	end
	notes.sections[1].tip = { label = "Tip:" }
	assert(a:RenderReleaseNotesWindow(notes, notes.version, false))
	Equal(card:IsVisible(), false)
end, { locale = "client" })

Register("release screenshot regions retire between pages and reject forbidden reuse", function()
	local a, notes = Fixture(), Notes()
	notes.sections[1].illustration = "party-quest-log"
	assert(a:RenderReleaseNotesWindow(notes, "6.4.0", false))
	local frame = a.releaseNotesWindow
	local _, screenshot = next(frame.releaseScreenshots)
	assert(screenshot and screenshot:IsVisible())
	assert(a:RenderReleaseNotesWindow(Notes(), "6.3.1", false))
	assert(not screenshot:IsVisible())
	screenshot.forbidden = true
	local writes = screenshot.writes
	Equal(a:RenderReleaseNotesWindow(notes, "6.4.0", false), false)
	Equal(screenshot.writes, writes)
	screenshot.forbidden = false
	assert(a:RenderReleaseNotesWindow(notes, "6.4.0", false))
	assert(screenshot:IsVisible())
	for _, image in ipairs({
		{ "quest-tracker", "QuestTracker", 817, 897, 1024, 1024 },
		{ "quest-tracker-edit-mode", "QuestTrackerEditMode", 1024, 854, 1024, 1024 },
		{ "quest-tracker-display", "QuestTrackerDisplay", 476, 180, 512, 256 },
	}) do
		notes.sections[1].illustration = image[1]
		assert(a:RenderReleaseNotesWindow(notes, "7.4.0", false))
		local texture = frame.releaseScreenshots[image[2]]
		assert(texture:IsVisible())
		Equal(texture.texCoords[2], image[3] / image[5])
		Equal(texture.texCoords[4], image[4] / image[6])
		assert(math.abs(texture:GetHeight() / texture:GetWidth() - image[4] / image[3]) < 0.001)
	end
end)

Register("release notes visual examples quarantine forbidden regions and recover", function()
	local a = Fixture()
	local notes = Notes()
	notes.sections[1].illustration = "quest-partners"
	assert(a:RenderReleaseNotesWindow(notes, "5.13.0", false))
	local gallery = a.releaseNotesWindow.partnerExamples
	gallery.forbidden = true
	local writes = gallery.writes
	Equal(a:RenderReleaseNotesWindow(notes, "5.13.0", false), false)
	Equal(gallery.writes, writes)
	gallery.forbidden = false
	assert(a:RenderReleaseNotesWindow(notes, "5.13.0", false))
	assert(gallery.shown)
end)

local function LatestVisibleNotes(locale)
	local notes = QuestTogether.releaseNotesByLocale[locale] or QuestTogether.releaseNotes
	if #notes.sections == 0 then
		local entry = QuestTogether.releaseNotesHistory[1]
		notes = entry.locales[locale] or entry.locales.enUS
	end
	return notes
end

Register("client locale renders current notes and window navigation", function()
	assert(QuestTogether.localizationTestLocale == nil)
	local locale = QuestTogether:GetEventLocale()
	local a = Fixture()
	local notes = LatestVisibleNotes(locale)
	assert(a:RenderReleaseNotesWindow(notes, notes.version, false))
	Equal(a.releaseNotesWindow.labels[1].text, QuestTogether.TranslateForLocale("What's new", locale))
	Equal(a.releaseNotesWindow.labels[2].text, notes.welcome)
	Equal(a.releaseNotesWindow.discord.label.text, QuestTogether.TranslateForLocale("Join our Discord", locale))
	Equal(a.releaseNotesWindow.presets.label.text, QuestTogether.TranslateForLocale("Presets", locale))
	local frame = a.releaseNotesWindow
	assert(frame.width >= frame.discord.width + frame.presets.width + frame.settings.width + 86)
	a.parent.width, a.parent.height = 480, 340
	frame.userWidth = 520
	assert(a:RenderReleaseNotesWindow(notes, notes.version, false))
	assert(frame.width * frame.scale <= a.parent.width and frame.height * frame.scale <= a.parent.height)
	local count = 0
	for _, section in ipairs(notes.sections) do
		if section.tip then
			count = count + 1
			local card = a.releaseNotesWindow.tipExamples[count]
			assert(card and card:IsVisible())
			Equal(card.label.text, a:FormatHint(section.tip.text, section.tip.label))
		end
	end
	Equal(#a.releaseNotesWindow.tipExamples, count)
end, { locale = "client" })

Register("ChocolateBars scenes stay between the last note and the actions and yield to long pages", function()
	local a = Fixture()
	a.options.useChocolateBarsTheme = true
	a.API = setmetatable({GetChocolateBarsFlavor = function() return "smores" end}, {__index = a.API})
	local function show(items)
		assert(a:RenderReleaseNotesWindow(Notes(items), "6.2.3", false))
		return a.releaseNotesWindow
	end
	local f = show(2)
	local theme, picture = a:GetScrollWindowTheme(), f.windowThemeBackground.etching
	local function checkScene()
		local point, target, _, x, y = picture:GetPoint()
		assert(picture:IsShown() and picture.texCoords[3] == theme.scene[3])
		assert(point == "BOTTOM" and target == f and x == 0)
		assert(picture.width == 2 * picture.height and picture.width <= 204)
		assert(y >= a.WINDOW_ACTION_BOTTOM + 40 and f.height - y - picture.height >= f.notesEnd + 7)
		assert(f.maximumScroll == 0)
	end
	checkScene()
	f.userHeight = 650
	show(1)
	checkScene()
	show(50)
	assert(f.maximumScroll > 0 and picture:IsShown() and picture.texCoords[3] == theme.mark[3])
	assert(select(5, picture:GetPoint()) + picture.height < a.WINDOW_ACTION_BOTTOM)
	f.userHeight = 320
	show(4)
	assert(f.height == 320 and picture.texCoords[3] == theme.mark[3])
	f.userHeight = 650
	show(1)
	checkScene()
	a.options.useChocolateBarsTheme = false
	show(1)
	assert(not picture:IsShown())
end)

Register("release notes share the scroll theme without resetting browsing or acknowledging versions", function()
	local a = Fixture()
	local notes = Notes(40)
	notes.sections[1].illustration = "quest-partners"
	assert(a:RenderReleaseNotesWindow(notes, "6.2.3", false))
	local frame = a.releaseNotesWindow
	Equal(frame.parchmentPieces[1].vertexColor[1], 0.14)
	frame.scroll.scripts.OnMouseWheel({}, -3)
	local offset, count, heading = frame.scrollOffset, #a.regions, frame.labels[1].text
	a.releaseNotesBrowser = { index = 2, history = false }
	a.db = { global = { releaseNotesSeenVersion = "6.2.3" } }
	function a:ScheduleRuntimeWork(kind, key, callback, options)
		Equal(kind, "foreign_frame_mutation")
		Equal(key, "release_notes_theme")
		Equal(options.lifetime, "ui")
		self.themeUpdate = callback
	end
	a.options.lightMode = true
	a:QueueReleaseNotesThemeRefresh()
	a.themeUpdate()
	Equal(frame.parchmentPieces[1].vertexColor[1], 1)
	assert(frame.labels[2].textColor[1] < 0.3)
	for _, label in ipairs(frame.partnerExamples.themeLabels) do
		assert(label.textColor[1] < 0.3)
	end
	Equal(frame.labels[1].text, heading)
	Equal(frame.scrollOffset, offset)
	Equal(a.releaseNotesBrowser.index, 2)
	Equal(a.db.global.releaseNotesSeenVersion, "6.2.3")
	Equal(#a.regions, count)
	a.options.lightMode = false
	a:QueueReleaseNotesThemeRefresh()
	a.blocked = true
	a.themeUpdate()
	Equal(frame.parchmentPieces[1].vertexColor[1], 1)
	a.blocked = false
	a.themeUpdate()
	Equal(frame.parchmentPieces[1].vertexColor[1], 0.14)
	assert(frame.labels[2].textColor[1] > 0.8)
	frame:Hide()
	a.options.lightMode = true
	a:QueueReleaseNotesThemeRefresh()
	a.themeUpdate()
	Equal(frame.shown, false)
	local retired = a.themeUpdate
	a.releaseNotesWindow = nil
	a.releaseNotesBrowser = nil
	assert(a:RenderReleaseNotesWindow(notes, "6.2.3", false))
	local writes = frame.parchmentPieces[1].writes
	retired()
	Equal(frame.parchmentPieces[1].writes, writes)
end)

Register("release notes resizing preserves pages and keeps actions above the footer", function()
	local a = Fixture()
	a.db = { global = { releaseNotesSeenVersion = "6.2.3" } }
	assert(a:RenderReleaseNotesWindow(Notes(40), "6.2.3", false))
	local f = a.releaseNotesWindow
	Equal(#f.parchmentPieces, 9)
	Equal(f.parchmentPieces[2].height, 48)
	Equal(f.parchmentPieces[8].height, 40)
	Equal(f.logo, nil)
	assert(f.headerLogo.height + 11 <= 48)
	for _, button in ipairs({f.settings, f.discord}) do
		local _, _, bottom = button:GetPoint()
		assert(bottom >= f.parchmentPieces[8].height + 16)
		assert(bottom + button.height + 16 <= f.height - 108 - f.scroll.height)
	end
	f.scroll.scripts.OnMouseWheel({}, -4)
	local offset, count = f.scrollOffset, #a.regions
	f.dragHandle.scripts.OnDragStart({})
	assert(f.dragging)
	f.dragHandle.scripts.OnDragStop({})
	Equal(f.dragging, nil)
	count = #a.regions -- the drag driver is allocated once on first pickup
	local originalWidth, originalHeight = f.width, f.height
	f.resizeGrip.scripts.OnMouseDown({}, "LeftButton")
	assert(f.sizing)
	Equal(f.sizingPoint, "BOTTOMRIGHT")
	Equal(f.sizingFromMouse, true)
	Equal(f.resizeArmedOnStart, true)
	Equal(f.userWidth, originalWidth)
	Equal(f.userHeight, originalHeight)
	Equal(f.width, originalWidth)
	Equal(f.height, originalHeight)
	f:SetSize(520, 380)
	Equal(f.width, 520)
	Equal(f.height, 380)
	Equal(f.scrollOffset, offset)
	Equal(f.scroll.height, 380 - 108 - 104)
	Equal(#a.regions, count)
	Equal(f.rendering, nil)
	f.resizeGrip.scripts.OnMouseUp({})
	Equal(f.sizing, nil)
	assert(a:RenderReleaseNotesWindow(Notes(1), "6.2.2", false))
	Equal(f.width, 520)
	Equal(f.height, 380)
	Equal(f.scrollOffset, 0)
	Equal(a.db.global.releaseNotesSeenVersion, "6.2.3")
	f.resizeGrip.scripts.OnMouseDown({}, "LeftButton")
	a.blocked = true
	local writes = f.writes
	f.scripts.OnSizeChanged({}, 700, 500)
	Equal(f.writes, writes)
	f.close.scripts.OnClick({})
	Equal(f.sizing, nil)
	Equal(f.resizing, nil)
	a.blocked = false
end)

Register("release notes reflow on reset profile restore and smaller display without reopening", function()
	local a = Fixture()
	a.db = { profile = {}, global = { releaseNotesSeenVersion = "6.2.3" } }
	function a:Print() end
	local notes = Notes(40)
	assert(a:RenderReleaseNotesWindow(notes, "6.2.2", false))
	local f = a.releaseNotesWindow
	f.scroll.scripts.OnMouseWheel({}, -4)
	local offset = f.scrollOffset
	a.db.profile.windowLayouts = { releaseNotes = { width = 520, height = 380, x = 0.85, y = 0.8 } }
	a:RefreshManagedWindowLayouts()
	Equal(f.width, 520)
	Equal(f.height, 380)
	Equal(f.scroll.width, 520 - 76)
	Equal(f.scroll.height, 380 - 212)
	Equal(f.scrollBar.height, f.scroll.height)
	Equal(f.scrollOffset, offset)
	Equal(f.notes, notes)
	Equal(f.version, "6.2.2")
	assert(f:IsShown())
	f:Hide()
	a:ResetWindowLayouts()
	Equal(f.width, 700)
	Equal(f.height, 650)
	Equal(f.scroll.height, 650 - 212)
	Equal(f.scrollOffset, offset)
	assert(not f:IsShown(), "reset must not reopen dismissed notes")
	a.parent.width, a.parent.height = 640, 400
	a:DISPLAY_SIZE_CHANGED()
	Equal(f.scroll.width, f.width - 76)
	Equal(f.scroll.height, f.height - 212)
	Equal(f.scrollBar.height, f.scroll.height)
	assert(f.height * f.scale <= a.parent.height and f.width * f.scale <= a.parent.width)
	assert(not f:IsShown())
	Equal(a.db.global.releaseNotesSeenVersion, "6.2.3")
end)

Register("minor release pages append patch text tips and repeated illustrations without losing earlier content", function()
	local a = Fixture()
	a.hasLoggedIn, a.db = true, { global = { releaseNotesSeenVersion = "5.8.0" } }
	a.GetAddonVersion = function() return "5.9.2" end
	local base, patch = Notes(1), Notes(1)
	base.version, patch.version = "5.9.0", "5.9.2"
	base.welcome, patch.welcome = "Base feature guide", "Patch corrections"
	base.sections[1].illustration, patch.sections[1].illustration = "quest-tracker", "quest-tracker"
	base.sections[1].tip = { label = "Tip:", text = "Base tip" }
	patch.sections[1].tip = { label = "Tip:", text = "Patch tip" }
	a.releaseNotes = patch
	a.releaseNotesHistory = {
		{ version = base.version, date = "2026-09-26", locales = { enUS = base } },
	}
	assert(a:OpenReleaseNotes(true))
	local frame = a.releaseNotesWindow
	Equal(frame.title.text, "QuestTogether 5.9.0 - 5.9.2")
	local text = {}
	for _, label in ipairs(frame.labels) do
		if label.shown then text[#text + 1] = label.text end
	end
	text = table.concat(text, "\n")
	local first, second = text:find("Base feature guide", 1, true), text:find("Patch corrections", 1, true)
	assert(first and second and first < second)
	assert(text:find("QuestTogether 5.9.0", 1, true) and text:find("QuestTogether 5.9.2", 1, true))
	assert(frame.tipExamples[1].shown and frame.tipExamples[2].shown)
	local image, repeated = frame.releaseScreenshots.QuestTracker, frame.releaseScreenshots["QuestTracker:2"]
	assert(image and repeated and image ~= repeated and image.shown and repeated.shown)
	assert(frame.maximumScroll > 0)
	local regions = #a.regions
	assert(a:ShowReleaseNotesPage(1))
	Equal(#a.regions, regions)
	assert(a:ShowReleaseNotesPage(1, true))
	assert(not image.shown and not repeated.shown and not frame.tipExamples[2].shown)
	Equal(frame.historyRows[1].version.text, "5.9.0 - 5.9.2")
	assert(a:ShowReleaseNotesPage(1))
	assert(image.shown and repeated.shown)
	Equal(a.db.global.releaseNotesSeenVersion, "5.9.2")
end)

Register("release notes native scrolling updates layout memory and scrollbar without recursive scrolling", function()
	local a = Fixture()
	local notes = Notes(40)
	assert(a:RenderReleaseNotesWindow(notes, "5.9.2", false))
	local frame = a.releaseNotesWindow
	local original, writes, inside = frame.scroll.SetVerticalScroll, 0, false
	function frame.scroll:SetVerticalScroll(value)
		assert(not inside, "OnVerticalScroll recursively changed the native scroll position")
		inside, writes = true, writes + 1
		original(self, value)
		self.scripts.OnVerticalScroll(self, value)
		inside = false
	end
	frame.scroll:SetVerticalScroll(120)
	Equal(writes, 1)
	Equal(frame.scrollOffset, 120)
	Equal(frame.scrollBar:GetScrollPercentage(), 120 / frame.maximumScroll)
	assert(a:RenderReleaseNotesWindow(notes, "5.9.2", false, true, true))
	Equal(frame.scrollOffset, 120)
	Equal(frame.scroll.offset, 120)
	frame.scroll.scripts.OnMouseWheel({}, -1)
	Equal(frame.scrollOffset, 156)
	Equal(frame.scroll.offset, 156)
	local priorWrites, offset = writes, frame.scrollOffset
	frame.scroll.scripts.OnVerticalScroll({}, "unavailable")
	Equal(frame.scrollOffset, offset)
	Equal(writes, priorWrites)
	a.blocked = true
	frame.scroll.scripts.OnVerticalScroll({}, 80)
	Equal(frame.scrollOffset, offset)
	a.blocked = false
	assert(a:RenderReleaseNotesWindow(Notes(1), "5.9.2", false, true))
	Equal(frame.scrollOffset, 0)
	Equal(frame.scroll.offset, 0)
	Equal(frame.scrollBar:GetScrollPercentage(), 0)
end)

Register("release notes controller history parks disappearing selections and refreshes the completed layout", function()
	local a = Fixture()
	a.hasLoggedIn, a.db = true, { global = {} }
	a.GetAddonVersion = function() return "5.9.2" end
	a.releaseNotes = Notes(40)
	local older = Notes(1)
	older.version = "5.8.1"
	a.releaseNotesHistory = { {version = older.version, locales = {enUS = older}} }
	assert(a:OpenReleaseNotes())
	local frame = a.releaseNotesWindow
	a.controllerActive, a.navigationRefreshes = true, 0
	function a:IsGamepadWindowRegistered(window) return window == frame end
	function a:IsNativeGamepadMode() return true end
	function a:GetGamepadIntegrationStatus() return {failed = false} end
	function a:IsGamepadActionCurrent(window) return self.controllerActive and window == frame end
	function a:PrepareGamepadControlHide(control, fallback)
		if self.selection == control then
			assert(control:IsShown(), "selection was hidden before parking")
			assert(control.enabled ~= false, "selection was disabled before parking")
			self.selection, self.parked = fallback, (self.parked or 0) + 1
		end
		return true
	end
	function a:RefreshGamepadNavigation(window)
		Equal(window, frame)
		assert(not frame.rendering and frame.scroll.height == frame.viewportHeight)
		self.navigationRefreshes = self.navigationRefreshes + 1
	end
	a.selection = frame.navigation[2]
	frame.navigation[2].scripts.OnClick({})
	assert(a.releaseNotesBrowser.index == 2, "controller older action did not change page")
	Equal(a.selection, frame.navigation[3])
	Equal(a.parked, 1)
	Equal(a.navigationRefreshes, 1)
	frame.navigation[3].scripts.OnClick({})
	assert(a.navigationRefreshes == 2, "controller history action did not refresh")
	a.selection = frame.historyRows[1]
	local selected = a.selection
	local hide = selected.Hide
	function selected:Hide()
		assert(a.selection ~= self, "selected history row hidden before parking")
		return hide(self)
	end
	assert(a:RenderReleaseNotesWindow(older, older.version, false, true, true))
	Equal(a.selection, selected)
	Equal(a.navigationRefreshes, 3)
	selected.scripts.OnClick({})
	Equal(a.releaseNotesBrowser.index, 1)
	Equal(a.releaseNotesBrowser.history, false)
	Equal(a.selection, frame.navigation[3])
	assert(a.parked == 2, "history selection was not parked")
	Equal(a.navigationRefreshes, 4)
	assert(not selected:IsShown())
	-- A covered panel cannot execute retained controller actions, including
	-- dynamically created history rows and the footer's settings button.
	a.controllerActive = false
	frame.navigation[2].scripts.OnClick({})
	frame.historyRows[2].scripts.OnClick({})
	frame.settings.scripts.OnClick({})
	frame.discord.scripts.OnClick({})
	frame.close.scripts.OnClick({})
	frame.presets.scripts.OnClick({})
	Equal(a.releaseNotesBrowser.index, 1)
	Equal(a.settingsOpened, 0)
	Equal(a.discordOpened, nil)
	Equal(a.presetsOpened, nil)
	assert(frame:IsShown())
	Equal(a.navigationRefreshes, 4)
	a.controllerActive = true
	frame.close.scripts.OnClick({})
	assert(not frame:IsShown())
end)

-- A two-pose atlas exercises the announcement viewer without shipping retired tour textures.
local function AnimatedNewsFixture()
	local a = Fixture()
	function a:GetAddonVersion() return "10.7.0" end
	local news = a:GetScheduledLoginAnnouncement(a:GetAddonVersion()).build()
	local function clip(prefix, width, height, pages)
		local source = { width = width, height = height, tileWidth = width / 2, tileHeight = height,
			gutter = 2, sheetWidth = 2048, sheetHeight = 1024, tilesAcross = 2, tilesPerSheet = 2, flavors = {} }
		for page = 1, pages do
			source.flavors[page] = {{0, 1}, {2, 3}}
		end
		return { texturePrefix = prefix, source = source, width = width, height = height, top = 0, left = 0,
			pages = pages, poses = {1, 2}, durations = {.3, .5} }
	end
	news.hero = clip("HeroFixture", 1190, 482, 1)
	news.tour = clip("TourFixture", 756, 408, 3)
	function a:GetScheduledLoginAnnouncement() return {build = function() return news end} end
	a.hasLoggedIn = true
	return a
end

Register("login announcement animates on owned UI, offers the project link and returns to notes", function()
	local a = AnimatedNewsFixture()
	local news, version = a:GetLoginReleaseContent()
	assert(a:RenderReleaseNotesWindow(news, version, false))
	local frame = a.releaseNotesWindow
	assert(frame.title:GetText():find("QuestTogether",1,true))
	assert(frame.announcementLink:IsVisible() and frame.announcementNotes:IsVisible())
	assert(not frame.discord:IsShown() and not frame.navigation[3]:IsShown())
	local panel = frame.announcementHero
	assert(panel.page == 1 and panel.pose == 1 and panel.scripts.OnUpdate)
	panel.scripts.OnUpdate(panel, news.hero.durations[1] + 0.001)
	local advanced = panel.pose
	assert(advanced > 1)
	assert(a:RenderReleaseNotesWindow(news, version, false, true))
	Equal(panel.pose, advanced)
	Equal(panel.width, math.min(frame.width - 76, news.hero.width))
	frame.userWidth = 1100
	frame.LayoutManagedWindow()
	Equal(panel.width, math.min(frame.width - 76, news.hero.width))
	Equal(panel.pose, advanced)

	function a:ShowCopyLinkDialog(url,title) self.copiedURL,self.copiedTitle=url,title end
	frame.announcementLink.scripts.OnClick(frame.announcementLink)
	assert(a.copiedURL==news.url and a.copiedTitle==news.title)
	function a:GetCurrentReleaseNotes() return Notes(), "5.9.2" end
	frame.announcementNotes.scripts.OnClick(frame.announcementNotes)
	assert(frame.discord:IsVisible() and frame.navigation[3]:IsVisible() and not panel:IsShown())
	assert(not frame.announcementLink:IsShown() and not frame.announcementNotes:IsShown())
end)

Register("login announcement plays the hero above the text and the tour below when visible", function()
	local a = AnimatedNewsFixture()
	assert(a:PreviewLoginAnnouncement())
	local frame = a.releaseNotesWindow
	local panel, news = frame.announcementTour, frame.notes
	local tour, hero = news.tour, frame.announcementHero
	Equal(#frame.labels, 4)
	Equal(frame.labels[1]:GetText(), news.title)
	Equal(frame.labels[2]:GetText(), news.intro)
	Equal(frame.labels[4]:GetText(), news.signoff)
	local introAnchor = {frame.labels[2]:GetPoint(1)}
	assert(-introAnchor[#introAnchor] >= hero.contentTop + hero.contentHeight)
	local signoff = frame.labels[4]
	local signoffAnchor = {signoff:GetPoint(1)}
	assert(panel.contentTop >= -signoffAnchor[#signoffAnchor] + signoff:GetStringHeight())
	assert(not hero.scripts.OnClick and not panel.scripts.OnClick)
	frame.userHeight = 320
	frame.LayoutManagedWindow()
	assert(hero.scripts.OnUpdate and not panel.scripts.OnUpdate)
	local unwrap = news.hero
	for pose, delay in ipairs(unwrap.durations) do
		Equal(hero.pose, pose)
		local map = unwrap.source.flavors[1][pose]
		for index, tile in pairs(hero.tiles) do
			Equal(tile.slot, map[index])
			Equal(tile.region.texture, "Interface\\AddOns\\QuestTogether\\Media\\LoginAnnouncements\\HeroFixture01_" .. tile.sheet .. ".blp")
		end
		hero.scripts.OnUpdate(hero, delay + 0.000001)
	end
	Equal(hero.pose, 1)
	frame.scroll.scripts.OnVerticalScroll(frame.scroll, frame.maximumScroll)
	assert(not hero.scripts.OnUpdate and panel.scripts.OnUpdate and panel.page == 1)
	for page = 1, tour.pages do
		for pose, delay in ipairs(tour.durations) do
			Equal(panel.pose, tour.poses[pose])
			Equal(panel.page, page)
			local expected = tour.source.flavors[page][panel.pose]
			for index, tile in pairs(panel.tiles) do
				Equal(tile.slot, expected[index])
				local expectedPath = "Interface\\AddOns\\QuestTogether\\Media\\LoginAnnouncements\\" ..
					string.format("TourFixture%02d_%d.blp", page, tile.sheet)
				Equal(tile.region.texture, expectedPath)
				local uv = tile.region.texCoords
				assert(uv[1] >= 0 and uv[2] <= 1 and uv[1] < uv[2] and uv[3] >= 0 and uv[4] <= 1 and uv[3] < uv[4])
			end
			panel.scripts.OnUpdate(panel, delay + 0.000001)
		end
		if page == 1 then
			frame.scroll.scripts.OnVerticalScroll(frame.scroll, 0)
			assert(hero.scripts.OnUpdate and not panel.scripts.OnUpdate)
			frame.LayoutManagedWindow()
			Equal(panel.page, 2)
			frame.scroll.scripts.OnVerticalScroll(frame.scroll, frame.maximumScroll)
			assert(panel.scripts.OnUpdate and panel.page == 2)
		end
	end
	Equal(panel.page, 1)
	function a:GetCurrentReleaseNotes() return Notes(), "5.9.2" end
	frame.announcementNotes.scripts.OnClick(frame.announcementNotes)
	assert(not panel:IsShown() and not panel.scripts.OnUpdate and not panel.advance)
	assert(not hero:IsShown() and not hero.scripts.OnUpdate and not hero.advance)
	assert(a:PreviewLoginAnnouncement())
	Equal(frame.announcementTour, panel)
	Equal(panel.pose, 1)
	Equal(frame.scrollOffset, 0)
	assert(hero.scripts.OnUpdate and not panel.scripts.OnUpdate)
end)

-- Translate a pose from the original artwork into its playback time, so
-- visual regression checks can inspect individual tear and foil positions.
Register("commercial preview runs the whole spot in a video-only responsive news window", function()
	local a = AnimatedNewsFixture()
	a.db = { global = { releaseNotesSeenVersion = "10.6.2" } }
	function a:GetAddonVersion() return "10.7.1" end
	local time, starts, stops, muted = 2, 0, 0, false
	a.API = setmetatable({
		GetPreciseTime = false, IsAudioFilePlaying = false,
		GetTime = function() return time end,
		PlayAudioFile = function(path)
			assert(path:find("QuestTogether", 1, true) and path:find("CommercialScore.ogg", 1, true))
			starts = starts + 1
			if not muted then return true, starts end
			return false
		end,
		StopAudioFile = function(handle) stops = stops + 1; Equal(handle, starts) end,
	}, { __index = QuestTogether.API })
	assert(a:HandleSlashCommand("preview news"))
	assert(a:HandleSlashCommand("promo"))
	local frame, origin = a.releaseNotesWindow, time
	local stage = frame.commercialStage
	assert(not frame.title:IsShown() and not frame.scroll:IsVisible() and not frame.scrollBar:IsShown())
	assert(not frame.announcementLink:IsShown() and not frame.announcementNotes:IsShown())
	assert(not frame.navigation[3]:IsShown() and not frame.settings:IsShown())
	Equal(starts, 0)
	assert(not stage.scripts.OnUpdate and frame.commercialChrome.launch:IsVisible())
	frame.commercialChrome.launch:Click()
	stage.scripts.OnUpdate(stage)
	stage.scripts.OnUpdate(stage)
	Equal(starts, 1)
	Equal(stage.filmFrame, 0)
	local film = commercialFilm
	Equal(stage.picture.roles, film.roles[stage.picture.locale])
	assert(stage.picture.slots[1].shown)
	assert(math.abs(stage:GetWidth() / stage:GetHeight() - 4 / 3) < .001)
	time = origin + stage.duration
	stage.scripts.OnUpdate(stage)
	assert(stage.ended and not stage.scripts.OnUpdate)
	Equal(stops, 1)
	stage.scripts.OnClick(stage)
	stage.scripts.OnUpdate(stage)
	Equal(stage.filmFrame, 0)
	Equal(starts, 2)
	frame:Hide()
	assert(not stage.scripts.OnUpdate and not stage.soundHandle)
	Equal(stops, 2)
	assert(a:HandleSlashCommand("preview news snap"))
	assert(not stage.scripts.OnUpdate)
	frame.commercialChrome.launch:Click()
	stage.scripts.OnUpdate(stage)
	assert(a:HandleSlashCommand("preview news"))
	assert(frame.announcementHero:IsVisible() and frame.title:IsShown() and frame.scroll:IsShown() and not stage:IsShown())
	assert(frame.close:IsShown() and not frame.commercialChrome:IsShown())
	Equal(stops, 3)
	Equal(a.db.global.releaseNotesSeenVersion, "10.6.2")
	assert(not a:GetLoginReleaseContent().commercial)
	muted = true
	assert(a:HandleSlashCommand("preview news commercial"))
	origin = time
	frame.commercialChrome.launch:Click()
	stage.scripts.OnUpdate(stage)
	time = origin + stage.duration
	stage.scripts.OnUpdate(stage)
	assert(stage.ended and not stage.scripts.OnUpdate)
	Equal(stops, 3)
end)

Register("commercial preview transport keeps the picture and soundtrack together", function()
	local a = Fixture()
	a.hasLoggedIn, a.db = true, {global = {}}
	function a:GetAddonVersion() return "10.7.1" end
	local paths, handles, time = {}, {}, 30
	a.API = setmetatable({
		GetPreciseTime = false, IsAudioFilePlaying = false,
		GetTime = function() return time end,
		PlayAudioFile = function(path)
			assert(next(handles) == nil, "two copies of the score playing")
			paths[#paths+1] = path
			handles[#paths] = true
			return true, #paths
		end,
		StopAudioFile = function(handle)
			assert(handles[handle], "stopped the wrong sound")
			handles[handle] = nil
		end,
	}, {__index = QuestTogether.API})
	assert(a:HandleSlashCommand("preview news commercial"))
	local frame = a.releaseNotesWindow
	local stage, player = frame.commercialStage, frame.commercialChrome
	local function click(control) control.scripts.OnClick(control) end
	local function step(elapsed)
		time = time + elapsed
		stage.scripts.OnUpdate(stage)
	end
	assert(player.close:IsVisible() and not frame.close:IsShown())
	Equal(player.caption:GetText(), a.Translate("From the author of QuestTogether"))
	assert(not stage.playing and not stage.scripts.OnUpdate and player.launch:IsVisible())
	for _, control in ipairs({player.play, player.replay, player.mute, player.subtitles, player.slider, player.time}) do
		assert(not control:IsVisible())
	end
	time = time + 120
	frame.userWidth, frame.userHeight = 760, 360
	frame.LayoutManagedWindow()
	assert(math.abs(stage.width - (frame.width - 20)) < .001)
	assert(math.abs(stage.height - (frame.height - 28 - 10 - 52)) < .001)
	assert(math.abs(stage.width / stage.height - 4/3) < .001)
	assert(#paths == 0 and not stage.scripts.OnUpdate and stage.position == 0)
	click(player.close)
	assert(not frame:IsShown() and #paths == 0 and not next(handles))
	assert(a:HandleSlashCommand("preview news commercial"))
	click(player.launch)
	assert(stage.playing and not player.launch:IsVisible() and player.slider:IsVisible() and player.mute:IsVisible())
	assert(math.abs(stage.width - (frame.width - 20)) < .001)
	assert(math.abs(stage.height - (frame.height - 28 - 39 - 52)) < .001)
	assert(math.abs(stage.width / stage.height - 4/3) < .001)
	click(player.play) -- Pause before the first visible frame.
	assert(not stage.playing and not stage.scripts.OnUpdate and #paths == 0)
	click(player.play)
	step(0)
	assert(paths[1]:find("CommercialScore.ogg", 1, true))
	step(1.125)
	click(player.play)
	Equal(stage.position, 1.125)
	assert(not stage.scripts.OnUpdate and next(handles) == nil)
	time = time + 8
	click(player.play)
	step(0)
	Equal(stage.position, 1)
	assert(paths[2]:find("002.ogg", 1, true))
	step(3)
	assert(paths[3]:find("008.ogg", 1, true))
	click(player.mute)
	assert(stage.muted and not next(handles) and stage.playing)
	step(1)
	click(player.mute)
	step(0)
	assert(paths[4]:find("010.ogg", 1, true))

	local slider = player.slider
	slider.scripts.OnMouseDown(slider, "LeftButton")
	slider:SetValue(19.5)
	assert(not stage.playing and not next(handles) and stage.scrubbing)
	Equal(stage.position, 19.5)
	local length = math.floor(stage.duration)
	local totalLabel = string.format("%d:%02d", math.floor(length / 60), length % 60)
	Equal(player.time:GetText(), "0:19  /  " .. totalLabel)
	local before = #paths
	slider:SetValue(5.5)
	slider:SetValue(6.5)
	Equal(#paths, before)
	slider.scripts.OnMouseUp(slider, "LeftButton")
	step(0)
	assert(stage.playing and paths[#paths]:find("013.ogg", 1, true))
	click(player.play)
	slider.scripts.OnMouseDown(slider, "LeftButton")
	slider:SetValue(stage.duration)
	slider.scripts.OnMouseUp(slider, "LeftButton")
	assert(stage.ended and not stage.playing and not stage.scripts.OnUpdate)
	Equal(player.time:GetText(), totalLabel .. "  /  " .. totalLabel)
	click(player.play)
	step(0)
	Equal(stage.position, 0)
	assert(paths[#paths]:find("CommercialScore.ogg", 1, true))
	step(5)
	click(player.replay)
	step(0)
	Equal(stage.position, 0)
	step(3.25)
	click(player.close)
	assert(not frame:IsShown() and not next(handles) and not stage.scripts.OnUpdate)
	assert(a:HandleSlashCommand("preview news commercial"))
	assert(player.close:IsVisible() and player.launch:IsVisible() and not player.transport:IsVisible())
	assert(not stage.playing and not stage.scripts.OnUpdate and stage.position == 0)
end)

Register("login opens the paused commercial player after this update's notes were already shown", function()
	local a = Fixture()
	a.hasLoggedIn, a.db = true, {global = {releaseNotesSeenVersion = "10.9.2", hideSelfPromotions = false}}
	function a:GetAddonVersion() return "10.9.2" end
	function a:GetCurrentReleaseNotes() return Notes(), self:GetAddonVersion() end
	function a:CreateReleaseNotesWakeFrame()
		local wake = Region(self, self.parent, "Frame")
		function wake:UnregisterAllEvents() self.events = {} end
		return wake
	end
	assert(a:InitializeReleaseNotes())
	local frame = a.releaseNotesWindow
	assert(frame:IsVisible() and frame.commercialChrome.launch:IsVisible())
	assert(frame.notes.commercial and not frame.commercialStage.playing)
	frame.commercialChrome.okay:Click()
	assert(not frame:IsShown() and not a:InitializeReleaseNotes())
end)

Register("commercial preview opens on the playable QT credit and honors the account promotion preference", function()
	local a = Fixture()
	a.hasLoggedIn, a.db = true, {global = {releaseNotesSeenVersion = "10.7.1"}}
	function a:GetAddonVersion() return "10.8.0" end
	local regular = Notes()
	function a:GetCurrentReleaseNotes() return regular, self:GetAddonVersion() end
	local now, starts, stops = 0, 0, 0
	a.API = setmetatable({
		GetPreciseTime = false, IsAudioFilePlaying = false,
		GetTime = function() return now end,
		PlayAudioFile = function() starts = starts + 1; return true, starts end,
		StopAudioFile = function(handle) Equal(handle, starts); stops = stops + 1 end,
	}, {__index = QuestTogether.API})
	assert(a:GetLoginReleaseContent().commercial and a:GetLoginReleaseContent().selfPromotion)
	assert(a:OpenReleaseNotes(true))
	local frame = a.releaseNotesWindow
	local shell, stage = frame.commercialChrome, frame.commercialStage
	assert(stage.filmFrame < 45 and shell.launch:IsVisible() and not stage.playing and starts == 0)
	assert(shell.okay:IsVisible() and shell.optOut:IsVisible() and not shell.optOut:GetChecked())
	function a:ShowCopyLinkDialog(url, title) self.copiedURL, self.copiedTitle = url, title end
	assert(shell.projectLink:IsVisible())
	a:FitCommercialPlayer(frame, frame.minimumWidth, 320)
	assert(shell.projectLink:GetWidth() * 72 / 86 >= shell.projectLink.label:GetStringWidth() + 9)
	local available = frame.minimumWidth - 16 - 21 - 7 - 12 - 10 - 25
	assert(shell.optOut.Label:GetWidth() + shell.projectLink:GetWidth() + shell.okay:GetWidth() <= available)
	a:FitCommercialPlayer(frame, 960, a:GetCommercialDefaultHeight(960))
	Equal(shell.projectLink.label:GetText(), frame.notes.linkLabel)
	assert(shell.projectLink:GetWidth() * 72 / 86 >= shell.projectLink.label:GetStringWidth() + 9)
	shell.projectLink:Click()
	Equal(a.copiedURL, "https://www.curseforge.com/wow/addons/chocolatebars")
	Equal(a.copiedTitle, "ChocolateBars")
	assert(frame:IsShown() and not stage.playing and starts == 0)
	shell.optOut:SetChecked(true)
	shell.optOut:Click()
	assert(a:AreSelfPromotionsHidden() and a:GetLoginReleaseContent() == regular and frame:IsShown())
	shell.okay:Click()
	assert(not frame:IsShown() and stops == 0)
	Equal(a.db.global.releaseNotesSeenVersion, "10.7.1")
	assert(not a:ShouldShowReleaseNotes("10.8.0"))
	assert(a:HandleSlashCommand("preview news commercial"))
	assert(shell.optOut:GetChecked() and stage.filmFrame < 45)
	shell.launch:Click()
	stage.scripts.OnUpdate(stage)
	assert(stage.filmFrame < 45 and not shell.launch:IsVisible() and starts == 1)
	assert(shell.projectLink:IsVisible())
	for _, seconds in ipairs({0, .25, .5, .7499}) do
		now = seconds
		stage.scripts.OnUpdate(stage)
		assert(stage.filmFrame < 45)
	end
	now = .75
	stage.scripts.OnUpdate(stage)
	assert(stage.filmFrame == 45)
	shell.slider:SetValue(0)
	assert(stage.filmFrame < 45)
	stage.scripts.OnUpdate(stage)
	shell.okay:Click()
	assert(not frame:IsShown() and stops == starts and not stage.scripts.OnUpdate)
	assert(a:HandleSlashCommand("preview news commercial"))
	shell.optOut:SetChecked(false)
	shell.optOut:Click()
	assert(not a:AreSelfPromotionsHidden() and a:GetLoginReleaseContent() == regular)
	shell.close:Click()
	assert(not frame:IsShown() and not stage.scripts.OnUpdate)
	-- A future informational announcement is still eligible after opting out.
	a:SetSelfPromotionsHidden(true)
	function a:GetScheduledLoginAnnouncement() return {build = function() return {announcement = true} end} end
	assert(a:GetLoginReleaseContent().announcement)
end)

Register("commercial volume switches the mix on the running timeline and keeps the final card under the slowed read", function()
	local a = Fixture()
	a.hasLoggedIn, a.db = true, {global = {}}
	function a:GetAddonVersion() return "10.9.2" end
	local now, files, stops = 0, {}, 0
	a.API = setmetatable({
		GetPreciseTime = function() return now end, IsAudioFilePlaying = false,
		PlayAudioFile = function(path) files[#files+1] = path; return true, #files end,
		StopAudioFile = function() stops = stops + 1 end,
	}, {__index = QuestTogether.API})
	assert(a:HandleSlashCommand("preview news commercial"))
	local player, stage = a.releaseNotesWindow.commercialChrome, a.releaseNotesWindow.commercialStage
	Equal(player.volume:GetValue(), 75)
	player.launch:Click()
	stage.advance()
	local mediaRoot = "Interface\\AddOns\\QuestTogether\\Media\\LoginAnnouncements\\"
	for _, page in ipairs(stage.picture.pages) do
		Equal(stage.picture.loaders[page].texture, mediaRoot .. "Regional\\" .. commercialFilm.pages[page][1] .. ".blp")
	end
	local soundtrack = mediaRoot .. "CommercialAudio\\" .. clientLocale .. "\\" .. commercialAudio.prefixes[clientLocale]
	Equal(files[1], soundtrack .. "3-CommercialScore.ogg")
	now = 1.1
	stage.advance()
	player.volume:SetValue(25)
	assert(stage.playing and stops == 0 and a.db.global.promoVolume == 25)
	now = 1.25
	stage.advance()
	Equal(#files, 1)
	now = 1.5
	stage.advance()
	Equal(files[2], soundtrack .. "1-003.ogg")
	assert(stops == 1 and stage.position == now)
	player.volume:SetValue(0)
	assert(stage.muted and stops == 2 and player.volume:GetValue() == 0)
	player.mute:Click()
	Equal(stage.volume, 25)
	player.volume:SetValue(100)
	stage.advance()
	assert(files[#files]:match("%-4%-003%.ogg$"))
	now = commercialFilm.frames / commercialFilm.fps + 1
	a:SeekNewsCommercial(stage, now)
	Equal(stage.ended, now >= stage.duration)
	Equal(stage.filmFrame, commercialFilm.frames - 1)
	a:SeekNewsCommercial(stage, stage.duration)
	assert(stage.ended and stage.filmFrame == commercialFilm.frames - 1)
	local nextLogin = Fixture()
	nextLogin.hasLoggedIn, nextLogin.db = true, a.db
	assert(nextLogin:HandleSlashCommand("preview news commercial"))
	Equal(nextLogin.releaseNotesWindow.commercialChrome.volume:GetValue(), 100)
end, { locale = "client" })

Register("commercial subtitles follow the selected language, seeks, pauses and the frozen end card", function()
	local a = Fixture()
	a.hasLoggedIn, a.db = true, {global = {promoVolume = 0}}
	local now = 0
	a.API = setmetatable({GetPreciseTime = function() return now end}, {__index = QuestTogether.API})
	assert(a:HandleSlashCommand("promo frFR"))
	Equal(a.db.global.seenLoginAnnouncements, nil)
	local stage, player = a.releaseNotesWindow.commercialStage, a.releaseNotesWindow.commercialChrome
	local tracks = a.commercialCaptionTracks
	Equal(stage.captionTrack, tracks.frFR)
	Equal(stage.picture.locale, "frFR")
	assert(not stage.captionBand.shown)
	player.launch:Click()
	stage.advance()
	now = .35
	stage.advance()
	assert(stage.captionBand.shown)
	Equal(stage.captionLabel.text, tracks.frFR[1][3])
	a:ToggleNewsCommercialPlayback(stage)
	now = 8
	assert(not stage.playing)
	Equal(stage.captionLabel.text, tracks.frFR[1][3])
	a:SeekNewsCommercial(stage, 3.075)
	assert(not stage.captionBand.shown)
	a:SeekNewsCommercial(stage, 47)
	Equal(stage.captionLabel.text, tracks.frFR[#tracks.frFR-1][3])
	local endCard = stage.filmFrame
	a:SeekNewsCommercial(stage, 50)
	Equal(stage.filmFrame, endCard)
	Equal(stage.captionLabel.text, tracks.frFR[#tracks.frFR][3])
	a:SeekNewsCommercial(stage, stage.duration)
	assert(not stage.captionBand.shown)
	a:SeekNewsCommercial(stage, 13)
	Equal(stage.captionLabel.text, tracks.frFR[5][3])
	a:PlayNewsCommercial(stage)
	assert(not stage.captionBand.shown)
	assert(a:HandleSlashCommand("promo"))
	Equal(stage.captionTrack, tracks[clientLocale])
	Equal(stage.picture.locale, clientLocale)
	a:SeekNewsCommercial(stage, .50)
	assert(stage.captionBand.shown and stage.subtitlesEnabled)
	Equal(stage.captionLabel.text, stage.captionTrack[1][3])
end, { locale = "client" })

Register("promo selects one dub for every transport action and remembers the CC control", function()
	local a = Fixture()
	a.hasLoggedIn, a.db = true, {global = {}}
	local files, now = {}, 0
	a.API = setmetatable({
		GetPreciseTime = function() return now end, IsAudioFilePlaying = false,
		PlayAudioFile = function(path) files[#files+1] = path; return true, #files end,
		StopAudioFile = function() end,
	}, {__index = QuestTogether.API})
	local function preview(locale)
		assert(a:HandleSlashCommand("promo " .. locale))
		local stage, chrome = a.releaseNotesWindow.commercialStage, a.releaseNotesWindow.commercialChrome
		assert(not chrome.subtitles:IsVisible())
		chrome.launch:Click()
		stage.advance()
		assert(chrome.subtitles:IsVisible())
		local prefix = "CommercialAudio\\" .. locale .. "\\" .. commercialAudio.prefixes[locale]
		assert(files[#files]:find(prefix .. "3-CommercialScore.ogg", 1, true))
		return stage, chrome, prefix
	end
	local stage, chrome, prefix = preview("deDE")
	now = .5
	stage.advance()
	assert(stage.captionBand.shown and stage.subtitlesEnabled)
	local handle, position = stage.soundHandle, stage.position
	chrome.subtitles:Click()
	assert(not stage.captionBand.shown and not stage.subtitlesEnabled)
	Equal(a.db.global.promoSubtitles, false)
	Equal(stage.soundHandle, handle)
	Equal(stage.position, position)
	a:SeekNewsCommercial(stage, 10.5)
	stage.advance()
	assert(files[#files]:find(prefix .. "3-021.ogg", 1, true))
	chrome.volume:SetValue(25)
	stage.advance()
	assert(files[#files]:find(prefix .. "1-021.ogg", 1, true))
	chrome.play:Click()
	chrome.subtitles:Click()
	assert(stage.captionBand.shown and not stage.playing)
	Equal(stage.captionLabel.text, a.commercialCaptionTracks.deDE[4][3])
	chrome.subtitles:Click()
	chrome.volume:SetValue(75)
	stage, chrome, prefix = preview("enUS")
	now = now + .5
	stage.advance()
	assert(not stage.captionBand.shown and not stage.subtitlesEnabled)
	chrome.subtitles:Click()
	Equal(stage.captionLabel.text, a.commercialCaptionTracks.enUS[1][3])
	assert(stage.captionBand.shown and stage.playing)
	local reopened = a:CreateNewsCommercial(a.parent)
	assert(reopened.subtitlesEnabled)
	chrome.subtitles:Click()
	assert(not a:CreateNewsCommercial(a.parent).subtitlesEnabled)
end)

Register("commercial preview aligns late audio starts and seek clips to the presentation clock", function()
	local a = Fixture()
	a.hasLoggedIn, a.db = true, {global = {}}
	function a:GetAddonVersion() return "10.7.1" end
	local now, playing, handles, stops = 10, false, 0, 0
	local paths = {}
	a.API = setmetatable({
		GetTime = function() error("film used the cached frame clock") end,
		GetPreciseTime = function() return now end,
		IsAudioFilePlaying = function(handle) Equal(handle, handles); return playing end,
		PlayAudioFile = function(path)
			handles = handles + 1
			paths[handles] = path
			now = now + .0625 -- The native call took time to return.
			return true, handles
		end,
		StopAudioFile = function(handle) Equal(handle, handles); stops = stops + 1 end,
	}, {__index = QuestTogether.API})
	assert(a:HandleSlashCommand("preview news commercial"))
	local stage, player = a.releaseNotesWindow.commercialStage, a.releaseNotesWindow.commercialChrome
	local function update() stage.scripts.OnUpdate(stage) end
	player.launch:Click()
	update()
	local mixID = assert(paths[1]:match("([0-9a-f]+%-)CommercialScore%.ogg$"))
	now = now + .125
	update()
	Equal(stage.position, 0)
	playing = true
	-- A busy UI frame did not poll the sound handle until half a second later.
	now = now + .5
	update()
	Equal(stage.position, .5)
	assert(stage.filmFrame < 45)
	player.slider:SetValue(6.375)
	update()
	assert(paths[2]:find(mixID .. "013.ogg", 1, true))
	Equal(stage.position, 6.5)
	now = now + .125
	update()
	Equal(stage.position, 6.625)
	player.slider.scripts.OnValueChanged(player.slider, 3, false)
	Equal(stage.position, 6.625)
	Equal(stops, 1)
	player.close:Click()
	Equal(stops, 2)
	assert(not stage.soundHandle and not stage.scripts.OnUpdate)
end)

Register("compact promo audio continues past eight-second joins and covers the final half-second", function()
	local a = Fixture()
	a.db = {global = {promoVolume = 62.5}}
	local files, now = {}, 0
	a.API = setmetatable({
		GetPreciseTime = function() return now end, IsAudioFilePlaying = false,
		PlayAudioFile = function(path) files[#files+1] = path; return true, #files end,
		StopAudioFile = function() end,
	}, {__index = QuestTogether.API})
	local stage = a:CreateNewsCommercial(a.parent)
	Equal(stage.volume, 75)
	a:PlayNewsCommercial(stage)
	stage.advance()
	now = 16
	stage.advance()
	Equal(#files, 1) -- Uninterrupted Play keeps the stereo score.
	a:SeekNewsCommercial(stage, 7.62)
	stage.advance()
	Equal(stage.position, 7.5)
	local mix = assert(files[#files]:match("^(.*%-3%-)015%.ogg$"))
	for _, cue in ipairs({8, 16, 24, 32, 40, 48}) do
		now = 16 + cue - 7.5
		stage.advance()
		Equal(stage.position, cue)
		Equal(files[#files], mix .. string.format("%03d.ogg", 2 * cue))
	end
	a:SeekNewsCommercial(stage, stage.duration - .02)
	stage.advance()
	Equal(stage.position, 50.5)
	Equal(files[#files], mix .. "101.ogg")
	now = now + .5
	stage.advance()
	assert(stage.ended and not stage.playing)
	a:PlayNewsCommercial(stage)
	stage.advance()
	Equal(files[#files], mix .. "CommercialScore.ogg")
end)

Register("commercial seeks restore the regional picture and reveal mask on the score clock", function()
	local a = Fixture()
	local stage = a:CreateNewsCommercial(a.parent)
	local film, view = commercialFilm, stage.picture
	local seenWipe = false
	for _, frame in ipairs({0, 45, 337, 766, 768, 1500, 2203, 2210, 2264, 2587, film.frames - 1, 12, 1400, 0}) do
		a:SeekNewsCommercial(stage, frame / film.fps)
		Equal(stage.filmFrame, frame)
		local shot, following = film.timeline[view.cursor], film.timeline[view.cursor+1]
		assert(shot[1] <= frame and (not following or following[1] > frame))
		Equal(view.wiping, shot[2] ~= 0)
		for i = 3, #shot do
			Equal(view.slots[i-2].id, view.roles[shot[i][1]])
			assert(view.slots[i-2].shown)
		end
		for i = #shot-1, #view.slots do assert(not view.slots[i].shown) end
		if view.wiping then
			seenWipe = true
			assert(view.slots[2].masked and view.edge:IsShown())
		else
			assert(not view.edge:IsShown())
		end
	end
	assert(seenWipe)
end)
Register("commercial holds the opening credit until ready and preserves each texture's sheet", function()
	local a = Fixture()
	a.API = setmetatable({GetPreciseTime = function() return 100 end}, {__index = a.API})
	local stage = a:CreateNewsCommercial(a.parent)
	stage.muted = true
	local view = stage.picture
	local probe = view.loaders[view.pages[1]]
	probe.IsObjectLoaded = function() return false end
	a:PlayNewsCommercial(stage)
	stage.advance()
	assert(view.slots[1].shown and stage.position == 0 and not stage.startedAt)
	probe.IsObjectLoaded = function() return true end
	stage.advance()
	assert(stage.pictureReady and stage.startedAt)
	for _, frame in ipairs({0, 240, 500, 980, 1300, 1799, 2203, 2521, 2709, 1300, 240}) do
		a:SeekNewsCommercial(stage, frame / commercialFilm.fps)
		Equal(stage.filmFrame, frame)
		for _, slot in ipairs(view.slots) do
			for region in pairs(slot.active) do
				region.SetTexture = function() error("playback reassigned a texture sheet") end
			end
		end
	end
end)

Register("first setup plays only QT’s introduction then resumes once on finish, Escape or combat", function()
	for _, ending in ipairs({"finish","escape","combat"}) do
		local a = Fixture()
		a.hasLoggedIn, a.db = true, {global={welcomeSetupComplete=false},profile={}}
		a.accountIntro = assert(a.LibChev.NewAccountIntro({}))
		local audio, stopped = {}, 0
		a.API = setmetatable({
			PlayAudioFile=function(path) audio[#audio+1]=path;return true, 100 end,
			StopAudioFile=function() stopped=stopped+1 end,
		}, {__index=QuestTogether.API})
		function a:CreateReleaseNotesWakeFrame()
			local wake = Region({}, nil, "Frame")
			function wake:UnregisterAllEvents() self.events = {} end
			return wake
		end
		function a:RecordDiagnosticError(_,err) error(err) end
		a.blocked=true
		a:InitializePresetWelcome()
		assert(not a.accountIntro.attempted)
		a.blocked=false
		local wake = a.presetWakeFrame
		wake.scripts.OnEvent(wake,"PLAYER_REGEN_ENABLED")
		local player=assert(a.accountIntro.player)
		local stage=player.stage
		assert(a:InitializePresetWelcome(true))
		assert(stage.playing and stage.duration==91 and not a.presetsOpened and not a.releaseNotesWindow)
		assert(audio[1]:find("QuestFilm",1,true) and not wake.scripts.OnUpdate)
		if ending=="finish" then stage.scripts.OnUpdate(stage,92)
		elseif ending=="escape" then player.frame.scripts.OnKeyDown(player.frame,"ESCAPE")
		else
			a.blocked=true
			wake.scripts.OnEvent(wake,"PLAYER_REGEN_DISABLED")
			wake.scripts.OnUpdate(wake,1)
			assert(not a.presetsOpened)
			a.blocked=false
		end
		assert(not player.frame:IsShown() and not stage.playing and not a.accountIntro.player and stopped==1)
		wake.scripts.OnUpdate(wake,1)
		assert(a.presetsOpened==1 and #audio==1 and not wake.scripts.OnUpdate)
	end
end, { locale = "client" })

Register("Portfolio leads with ChocolateBars and plays both films without acknowledging news", function()
	local a, loaded = Fixture(), false
	a.hasLoggedIn = true
	a.db = {global = {hideSelfPromotions = true, releaseNotesSeenVersion = "10.7.1"}}
	function a:GetAddonVersion() return "10.12.0" end
	a.API = setmetatable({
		IsAddOnLoaded = function(id) return id=="chocolatebars" and loaded end,
		GetTime = function() return 0 end,
		PlayAudioFile = function() return false end,
		StopAudioFile = function() end,
		GetPreciseTime = function() return 0 end,
	}, {__index = QuestTogether.API})
	assert(not rawget(a, "moreAddonsWindow"))
	a.options.reduceMotion = false
	assert(a:OpenMoreAddons())
	local f = a.moreAddonsWindow
	local card = f.card
	local root = card.root
	assert(root.scripts.OnUpdate)
	root.scripts.OnUpdate(root, .175)
	assert(card.edges:IsShown() and card.viewport:GetHeight() < a.parent.height)
	root.scripts.OnUpdate(root, .175)
	assert(not root.scripts.OnUpdate and not card.edges:IsShown())
	assert(f:IsVisible() and not card.buttons[2].status:IsShown() and not card.link:HasFocus())
	Equal(f.title.text, QuestTogether.Translate("More Addons by Chev"))
	Equal(card.title.text, "ChocolateBars")
	Equal(card.buttons[1].status.text, QuestTogether.Translate("Loaded"))
	assert(f.allPoints == a.parent and not f.scripts.OnDragStart)
	local originalWidth = card.poster:GetWidth()
	a.parent.width, a.parent.height = 1200, 700
	a:RefreshManagedWindow(f, true)
	assert(card.poster:GetWidth() < originalWidth and f.allPoints == a.parent)
	Equal(card.current.id,"chocolatebars")
	Equal(card.link.text, "https://www.curseforge.com/wow/addons/chocolatebars")
	assert(card.buttons[1].status:IsShown() and #card.rows==5 and not f.player)
	f.copy:Click()
	assert(card.link:HasFocus())
	f.scripts.OnKeyDown(f, "ESCAPE")
	assert(f:IsShown() and not card.link:HasFocus() and root.scripts.OnUpdate)
	root.scripts.OnUpdate(root, .11)
	assert(f:IsShown() and card.edges:IsShown() and card.viewport:GetHeight() < a.parent.height)
	root.scripts.OnUpdate(root, .11)
	assert(not f:IsShown() and not card.link:HasFocus())
	loaded = true
	a.options.lightMode = true
	a.options.reduceMotion = true
	assert(a:OpenMoreAddons() and a.moreAddonsWindow == f)
	assert(not root.scripts.OnUpdate)
	assert(card.buttons[2].status:IsShown() and card.command.text=="/chocolatebars")
	card.watch:Click()
	assert(f:IsShown() and f.player.stage.playing and not a.releaseNotesWindow)
	local previous=f.player
	card.buttons[3]:Click()
	assert(not previous.stage.playing and not card.watch:IsShown() and card.art:IsShown())
	Equal(card.current.id,"NoPoizen")
	card.buttons[1]:Click()
	assert(card.watch:IsShown() and card.duration.text=="1:31")
	card.watch:Click()
	assert(f.player~=previous and f.player.stage.playing)
	a:DismissManagedWindowsForCombat()
	assert(not f:IsShown() and not f.player.stage.playing)
	assert(a:OpenMoreAddons() and card.index==1)
	f.scripts.OnKeyDown(f,"ESCAPE")
	assert(not f:IsShown())
	assert(a.db.global.hideSelfPromotions and not a.db.global.seenLoginAnnouncements)
	Equal(a.db.global.releaseNotesSeenVersion, "10.7.1")
	a.blocked = true
	assert(not a:OpenMoreAddons())
end, { locale = "client" })
_G.QuestTogether:RecordTestModule("scripts/regression_release_notes_window.lua")
