-- These fixtures call addon-owned methods only, both offline and in /qt test.
local QT = _G.QuestTogether
local function Equal(actual, expected)
	assert(actual == expected, "expected " .. tostring(expected) .. ", got " .. tostring(actual))
end
local function NewRuntime()
	local addon = setmetatable({
		isEnabled = true,
		state = { entries = {}, generations = {} },
		delayed = {},
		errors = {},
		blocked = false,
	}, { __index = QT })
	addon.API = {
		Delay = function(_, fn)
			addon.delayed[#addon.delayed + 1] = fn
		end,
	}
	function addon:GetDeferredWorkStateStore()
		return self.state
	end
	function addon:IsWorkBlocked()
		return self.blocked
	end
	function addon:Debugf() end
	function addon:RecordDiagnosticError(context, err)
		self.errors[#self.errors + 1] = context
	end
	return addon
end

QT:RegisterTest("bubble option controls receive boolean visibility values", function()
	local shown = {}
	local function NewControl()
		return {
			SetShown = function(_, value)
				assert(type(value) == "boolean", "widget visibility must be boolean")
				shown[#shown + 1] = value
			end,
		}
	end
	local addon = setmetatable({
		whereToAnnounceFrame = {},
		whereToAnnounceControls = {
			personalBubbleEditHint = NewControl(),
			openHudEditMode = NewControl(),
		},
	}, { __index = QT })
	for _, case in ipairs({ { nil, false }, { false, false }, { true, true }, { "legacy", true } }) do
		shown = {}
		function addon:GetOption(key)
			return key == "showChatBubbles" and case[1] or nil
		end
		addon:RefreshWhereToAnnounceWindow()
		Equal(#shown, 2)
		Equal(shown[1], case[2])
		Equal(shown[2], case[2])
	end
end)

-- The console contract is exercised with private stores and a recording view;
-- these tests never construct a live frame or replace a Blizzard API.
local function NewDebugSession()
	local addon = setmetatable({
		isInitialized = true,
		isRunningTests = false,
		suppressLocalAnnouncementDisplayDuringTests = false,
		db = { global = { debugLogCategoryFilter = "ALL", debugLogSearchFilter = "" } },
		debugLogLines = {},
		debugLogStoreNormalized = true,
		debugLogTextLengthSum = 0,
		diagnosticLogSequence = 0,
		diagnosticDroppedLogLines = 0,
		API = {},
		tests = {},
		opened = {},
		pendingTestFrames = {},
		testFrame = 0,
	}, { __index = QT })
	addon.API.GetTime = function()
		return addon.testFrame / 60
	end
	addon.API.Delay = function(delay, callback)
		Equal(delay, 0)
		addon.pendingTestFrames[#addon.pendingTestFrames + 1] = callback
	end
	function addon:AdvanceTestFrame()
		self.testFrame = self.testFrame + 1
		local pending = self.pendingTestFrames
		self.pendingTestFrames = {}
		for _, callback in ipairs(pending) do
			callback()
		end
	end
	function addon:FinishTests()
		for _ = 1, #self.tests + 2 do
			if not self:GetDebugController().runningTests then
				return
			end
			assert(#self.pendingTestFrames > 0, "running suite must have its next frame queued")
			self:AdvanceTestFrame()
		end
		assert(not self:GetDebugController().runningTests, "private test frames did not finish the suite")
	end
	function addon:IsRuntimeRestricted()
		return false
	end
	local controller = addon:GetDebugController()
	function controller:Refresh() end
	function controller:ShowLog()
		addon.opened[#addon.opened + 1] = {
			text = self:GetText(),
			category = self:GetCategory(),
			search = self:GetSearch(),
		}
		return true
	end
	return addon
end

QT:RegisterTest("warnings and caught errors stay in bounded diagnostics without player output", function()
	local addon = NewDebugSession()
	local messages = 0
	function addon:Print() messages = messages + 1 end
	function addon:PrintRaw() messages = messages + 1 end
	function addon:PrintChatLogRaw() messages = messages + 1 end
	addon:RecordDiagnosticWarning("fixture", "unavailable")
	function addon:GetQuestShareAvailability() return nil, "share blocked" end
	assert(not addon:ShareQuestFromChatLog(1))
	function addon:GetQuestJournalAvailability() return 1 end
	addon.API.OpenQuestJournal = function() return false end
	assert(not addon:OpenQuestJournalFromChatLog(1))
	addon:PrintChatLogWarningMessage("legacy warning")
	addon:PrintChatLogWarningDetailMessage("legacy detail")
	local ok = addon:RunGuardedCallback("fixture", function() error("caught fixture error") end)
	Equal(ok, false)
	Equal(addon.diagnosticErrorCount, 1)
	assert(addon:GetDebugLogText("WARNING", ""):find("legacy warning", 1, true))
	assert(addon:GetDebugLogText("WARNING", ""):find("legacy detail", 1, true))
	assert(addon:GetDebugLogText("ERROR", ""):find("caught fixture error", 1, true))
	-- A console that cannot open must not dump its report into ordinary chat.
	addon:GetDebugController():Fallback("private diagnostic report")
	Equal(messages, 0)
	assert(addon:GetDebugLogText("DEBUG", ""):find("private diagnostic report", 1, true))
	Equal(#addon.opened, 0)
end)

QT:RegisterTest("bootstrap event failures are logged once and later events still run", function()
	local addon = NewDebugSession()
	local callback, successful = nil, 0
	addon.eventFrame = {
		SetScript = function(_, _, value) callback = value end,
		RegisterEvent = function() end,
	}
	function addon:Print() error("events must not print diagnostics") end
	function addon:FIXTURE_FAILURE() error("event fixture failure") end
	function addon:FIXTURE_SUCCESS() successful = successful + 1 end
	addon:RegisterBootstrapEvents()
	callback(addon.eventFrame, "FIXTURE_FAILURE")
	callback(addon.eventFrame, "FIXTURE_SUCCESS")
	Equal(addon.diagnosticErrorCount, 1)
	Equal(successful, 1)
	assert(addon:GetDebugLogText("ERROR", ""):find("event fixture failure", 1, true))
	Equal(#addon.opened, 0)
end)

QT:RegisterTest("debug test command presents fresh results and preserves unrelated history", function()
	local addon = NewDebugSession()
	addon:LogDebugLine("keep domain event", { category = "QUEST" })
	addon:LogDebugLine("obsolete test result", { category = "TEST" })
	addon:SetDebugLogSearchFilter("hide all results")
	addon.tests = { { name = "private passing fixture", fn = function() end } }
	addon:HandleSlashCommand("test")
	assert(addon:GetDebugController().runningTests)
	addon:FinishTests()
	local first = assert(addon.opened[#addon.opened])
	Equal(first.category, "TEST")
	Equal(first.search, "")
	assert(first.text:find("1 passed, 0 failed", 1, true))
	local _, firstSummaryCount = first.text:gsub("Test summary:", "")
	Equal(firstSummaryCount, 1)
	assert(not addon:GetDebugLogText("ALL", ""):find("obsolete test result", 1, true))
	assert(addon:GetDebugLogText("QUEST", ""):find("keep domain event", 1, true))
	addon.tests = { {
		name = "private failing fixture",
		fn = function()
			error("fixture failure")
		end,
	} }
	local _, _, _, result = addon:RunTests(false, true)
	Equal(result.status, "running")
	addon:FinishTests()
	Equal(result.failed, 1)
	local second = assert(addon.opened[#addon.opened])
	assert(second.text:find("0 passed, 1 failed", 1, true))
	local _, secondSummaryCount = second.text:gsub("Test summary:", "")
	Equal(secondSummaryCount, 1)
	assert(second.text:find("private failing fixture", 1, true))
	assert(not second.text:find("1 passed, 0 failed", 1, true))
	Equal(addon.isRunningTests, false)
	Equal(addon.suppressLocalAnnouncementDisplayDuringTests, false)
end)

QT:RegisterTest("live test frames restore owner state and keep ordinary work active between cases", function()
	local addon = NewDebugSession()
	local originalDB, originalAPI, originalMarker = QT.db, QT.API, QT.testFrameIsolationMarker
	local calls = {}
	addon.tests = {
		{
			name = "first isolated case",
			fn = function()
				assert(QT.db ~= originalDB and QT.API ~= originalAPI)
				assert(QT.isRunningTests and QT.suppressLocalAnnouncementDisplayDuringTests)
				QT.testFrameIsolationMarker = "first fixture"
				calls[#calls + 1] = addon.testFrame
			end,
		},
		{
			name = "offline stress case",
			offline = true,
			fn = function()
				error("live run must not execute offline stress cases")
			end,
		},
		{
			name = "second isolated case",
			fn = function()
				Equal(QT.testFrameIsolationMarker, originalMarker)
				calls[#calls + 1] = addon.testFrame
				error("intentional second case failure")
			end,
		},
	}
	local _, _, _, result = addon:RunTests(false, true)
	Equal(result.status, "running")
	Equal(#calls, 0)
	addon:AdvanceTestFrame()
	Equal(#calls, 1)
	Equal(QT.db, originalDB)
	Equal(QT.API, originalAPI)
	Equal(QT.testFrameIsolationMarker, originalMarker)
	Equal(addon.isRunningTests, false)
	Equal(addon.suppressLocalAnnouncementDisplayDuringTests, false)
	addon:LogDebugLine("ordinary owner work between cases", { category = "QUEST" })
	addon:FinishTests()
	Equal(#calls, 2)
	assert(calls[2] > calls[1], "cases must execute on different frames")
	Equal(result.completed, 2)
	Equal(result.skipped, 1)
	Equal(result.passed, 1)
	Equal(result.failed, 1)
	Equal(QT.db, originalDB)
	Equal(QT.API, originalAPI)
	Equal(QT.testFrameIsolationMarker, originalMarker)
	assert(addon:GetDebugLogText("QUEST", ""):find("ordinary owner work between cases", 1, true))
end)

QT:RegisterTest("cancelled live test runs retain partial results and reject stale scheduled callbacks", function()
	local addon, calls = NewDebugSession(), 0
	addon.tests = {
		{
			name = "first case",
			fn = function()
				calls = calls + 1
			end,
		},
		{
			name = "cancelled case",
			fn = function()
				error("cancelled case executed")
			end,
		},
	}
	local controller = addon:GetDebugController()
	local _, _, _, cancelled = addon:RunTests(false, true)
	addon:AdvanceTestFrame()
	Equal(calls, 1)
	local stale = assert(addon.pendingTestFrames[1])
	assert(controller:CancelTests("fixture cancellation"))
	Equal(cancelled.status, "cancelled")
	Equal(cancelled.completed, 1)
	Equal(cancelled.passed, 1)
	Equal(controller.runningTests, false)
	addon.tests = { {
		name = "replacement case",
		fn = function()
			calls = calls + 1
		end,
	} }
	local _, _, _, replacement = addon:RunTests(false, true)
	stale()
	Equal(calls, 1)
	Equal(cancelled.status, "cancelled")
	Equal(replacement.completed, 0)
	addon:FinishTests()
	Equal(calls, 2)
	Equal(replacement.passed, 1)
	Equal(replacement.failed, 0)
	Equal(addon.isRunningTests, false)
	Equal(addon.suppressLocalAnnouncementDisplayDuringTests, false)
end)

QT:RegisterTest("headless debug tests retain history and filters without player output", function()
	local addon = NewDebugSession()
	function addon:Print() error("headless diagnostics must not print") end
	addon:LogDebugLine("keep history", { category = "QUEST" })
	addon:SetDebugLogCategoryFilter("QUEST")
	addon:SetDebugLogSearchFilter("history")
	local log, sequence = addon:GetDebugLogText("ALL", ""), addon.diagnosticLogSequence
	addon.tests = { { name = "headless fixture", fn = function() end } }
	local success, passed, failed, result = addon:RunTests()
	Equal(success, true)
	Equal(passed, 1)
	Equal(failed, 0)
	Equal(result.total, 1)
	Equal(#addon.opened, 0)
	assert(addon:GetDebugLogText("ALL", ""):find(log, 1, true))
	assert(addon:GetDebugLogText("DEBUG", ""):find("1 passed, 0 failed", 1, true))
	assert(addon.diagnosticLogSequence > sequence)
	Equal(addon:GetDebugLogCategoryFilter(), "QUEST")
	Equal(addon:GetDebugLogSearchFilter(), "history")
end)

QT:RegisterTest("QT isolation detaches and restores the debug controller after a failing case", function()
	local controller = QT:GetDebugController()
	QT:LogDebugLine("outer private fixture history", { category = "QUEST" })
	local entries = QT:GetDebugLogStore()
	local originalText = QT:GetDebugLogText("ALL", "")
	local ok = pcall(QT:GetDebugTestOptions().run, function()
		assert(QT:GetDebugController() ~= controller)
		assert(QT:GetDebugLogStore() ~= entries)
		QT:LogDebugLine("inner private fixture history", { category = "TEST" })
		error("intentional private fixture failure")
	end)
	Equal(ok, false)
	Equal(QT:GetDebugController(), controller)
	Equal(QT:GetDebugLogStore(), entries)
	Equal(QT:GetDebugLogText("ALL", ""), originalText)
end)

QT:RegisterTest("audit reset invalidates scheduled callbacks even after reenable", function()
	local addon, calls = NewRuntime(), 0
	addon:ScheduleDeferredWork("nameplate_refresh", "plate", function()
		calls = calls + 1
	end, 1)
	addon.state = { entries = {}, generations = {} }
	addon.delayed[1]()
	Equal(calls, 0)
end)

QT:RegisterTest("audit immediate work replaces parked work with the same key", function()
	local addon, old, fresh = NewRuntime(), 0, 0
	addon.blocked = true
	addon:RunOrDeferWork("nameplate_refresh", "plate", function()
		old = old + 1
	end)
	addon.blocked = false
	addon:RunOrDeferWork("nameplate_refresh", "plate", function()
		fresh = fresh + 1
	end)
	addon:FlushDeferredWork()
	Equal(old, 0)
	Equal(fresh, 1)
end)

QT:RegisterTest("shared runtime permits explicit waypoint clicks while disabled but parks background work", function()
	local addon, waypointCalls, backgroundCalls = NewRuntime(), 0, 0
	addon.isEnabled = false
	Equal(
		addon:RunOrDeferWork("waypoint_mutation", "user_waypoint", function()
			waypointCalls = waypointCalls + 1
		end),
		true
	)
	Equal(
		addon:RunOrDeferWork("quest_snapshot_refresh", "snapshot", function()
			backgroundCalls = backgroundCalls + 1
		end),
		false
	)
	Equal(waypointCalls, 1)
	Equal(backgroundCalls, 0)
	Equal(addon:FlushDeferredWork(), false)
	-- Disabled work becomes due only when its original timer fires; enable
	-- then releases that parked entry without skipping its settling delay.
	addon.delayed[1]()
	Equal(backgroundCalls, 0)
	addon.isEnabled = true
	addon:FlushDeferredWork()
	Equal(backgroundCalls, 1)
end)

QT:RegisterTest("shared runtime immediate waypoint consumes an older timer while disabled", function()
	local addon, calls = NewRuntime(), 0
	addon:ScheduleDeferredWork("waypoint_mutation", "user_waypoint", function()
		calls = calls + 100
	end, 1)
	addon.isEnabled = false
	addon:RunOrDeferWork("waypoint_mutation", "user_waypoint", function()
		calls = calls + 1
	end)
	addon.isEnabled = true
	addon.delayed[1]()
	Equal(calls, 1)
end)

QT:RegisterTest("audit flush does not resurrect entries consumed by another callback", function()
	local addon, stale, replacement = NewRuntime(), 0, 0
	addon.blocked = true
	addon:ScheduleDeferredWork("nameplate_refresh", "a", function() end)
	addon:ScheduleDeferredWork("nameplate_refresh", "b", function() end)
	local firstKey = next(addon.state.entries)
	local secondKey = next(addon.state.entries, firstKey)
	local first, second = addon.state.entries[firstKey], addon.state.entries[secondKey]
	first.callback = function()
		addon:ScheduleDeferredWork(second.workClass, second.key, function()
			replacement = replacement + 1
		end, 0)
	end
	second.callback = function()
		stale = stale + 1
	end
	addon.blocked = false
	addon:FlushDeferredWork()
	Equal(stale, 0)
	Equal(replacement, 1)
end)

QT:RegisterTest("audit deferred failure records error and does not discard other work", function()
	local addon, calls = NewRuntime(), 0
	addon.blocked = true
	addon:ScheduleDeferredWork("nameplate_refresh", "bad", function()
		error("fixture failure")
	end)
	addon:ScheduleDeferredWork("nameplate_refresh", "good", function()
		calls = calls + 1
	end)
	addon.blocked = false
	addon:FlushDeferredWork()
	Equal(calls, 1)
	Equal(#addon.errors, 1)
	Equal(next(addon.state.entries), nil)
end)

QT:RegisterTest("audit finished deferred keys do not accumulate generation state", function()
	local addon = NewRuntime()
	for i = 1, 200 do
		addon:ScheduleDeferredWork("nameplate_refresh", "guid" .. i, function() end, 0)
	end
	Equal(next(addon.state.entries), nil)
	Equal(next(addon.state.generations), nil)
end)

QT:RegisterTest("audit flush honors restrictions separately for each work class", function()
	local addon, calls, blockedCalls = NewRuntime(), 0, 0
	local plateBlocked = true
	function addon:IsWorkBlocked(work)
		return work == "quest_log_drain" or plateBlocked
	end
	addon:ScheduleDeferredWork("quest_log_drain", "scan", function()
		blockedCalls = blockedCalls + 1
	end)
	addon:ScheduleDeferredWork("nameplate_refresh", "plate", function()
		calls = calls + 1
	end, 1)
	addon:FlushDeferredWork()
	Equal(calls, 0)
	addon.delayed[1]() -- The deadline elapses while presentation is still blocked.
	Equal(calls, 0)
	plateBlocked = false
	addon:FlushDeferredWork()
	Equal(calls, 1)
	Equal(blockedCalls, 0)
	assert(addon.state.entries[QT.LibChev.WorkKey("quest_log_drain", "scan")] ~= nil)
end)

QT:RegisterTest("audit inaccessible frame methods fail closed", function()
	local frame = setmetatable({}, {
		__index = function()
			error("inaccessible")
		end,
	})
	Equal(QT:CanAccessForeignFrame(frame), false)
	Equal(QT:IsProtectedFrame(frame), true)
	Equal(
		QT:CanAccessForeignFrame({
			IsForbidden = function()
				error("blocked")
			end,
		}),
		false
	)
end)

QT:RegisterTest("audit inaccessible visibility result is not treated as shown", function()
	local addon = setmetatable({}, { __index = QT })
	Equal(
		addon:CanAccessForeignFrame({
			IsShown = function()
				error("inaccessible")
			end,
		}, true),
		false
	)
end)

QT:RegisterTest("audit nearby unit identity retains the remote realm return", function()
	local addon = setmetatable({
		API = {
			UnitExists = function()
				return true
			end,
			UnitGUID = function()
				return "Player-1-FRIEND"
			end,
			UnitFullName = function()
				return "Friend", "OtherRealm"
			end,
			GetRealmName = function()
				return "HomeRealm"
			end,
		},
	}, { __index = QT })
	function addon:IsNameplateUnitPlayer()
		return true
	end
	Equal(addon:DoesUnitTokenMatchSender("target", "Player-1-FRIEND", "Friend-OtherRealm"), true)
	Equal(addon:DoesUnitTokenMatchSender("target", "Player-1-FRIEND", "Friend-HomeRealm"), false)
end)

QT:RegisterTest("audit log entries are timestamped bounded and report dropped history", function()
	local addon = setmetatable({
		logs = {},
		DEBUG_LOG_MAX_LINES = 3,
		DEBUG_LOG_MAX_CHARS = 20000,
		diagnosticLogSequence = 0,
		diagnosticDroppedLogLines = 0,
		debugLogTextLengthSum = 0,
		API = {
			GetTime = function()
				return 123.5
			end,
		},
	}, { __index = QT })
	function addon:GetDebugLogStore()
		return self.logs
	end
	function addon:RequestDebugLogWindowRefresh() end
	for i = 1, 5 do
		addon:LogDebugLine("event" .. i, { category = "QUEST" })
	end
	Equal(#addon.logs, 3)
	Equal(addon.diagnosticDroppedLogLines, 2)
	Equal(addon.logs[1].sequence, 3)
	assert(addon:GetDebugLogEntryDisplayText(addon.logs[1]):find("123.500", 1, true))
	addon:LogDebugLine(string.rep("x", 10000))
	assert(#addon.logs[3].text < 4200)
end)

QT:RegisterTest("audit diagnostic report uses cached quest state without live quest reads", function()
	local unexpectedCalls = 0
	local addon = setmetatable({
		runtime = {
			questSnapshot = { byQuestID = {}, generation = 7 },
			taskArea = {},
			nameplate = {},
			runtime = { deferredWorkState = { entries = {} } },
		},
		API = {
			GetQuestLogInfo = function()
				unexpectedCalls = unexpectedCalls + 1
				error("must not read live quests")
			end,
		},
	}, { __index = QT })
	function addon:GetDiagnosticEnvironment()
		return { version = "1.60.1", build = "69977", interface = "16001", locale = "enUS" }
	end
	function addon:GetAddonVersion()
		return "audit"
	end
	function addon:EnsureRuntimeStateStore()
		return self.runtime
	end
	function addon:IsRuntimeRestricted()
		return true
	end
	function addon:IsMapTooltipSensitiveStateActive()
		return true
	end
	function addon:IsRuntimeRestrictionTypeActive()
		return true
	end
	function addon:GetOption()
		return false
	end
	function addon:GetPlayerTracker()
		return { [12] = { title = "Photo Quest", objectives = { "80% Photos" }, objectiveValues = { 80 } } }
	end
	function addon:GetCommsDiagnostics()
		return { serverChannelRefusals = 3, serverChannelRefusalsGlobal = 1, serverChannelRefusalsGeographic = 2, whisperUnavailable = 4 }
	end
	function addon:GetDebugLogStore()
		return {}
	end
	local report = addon:BuildDiagnosticReport(12)
	assert(report:find("build=69977", 1, true))
	assert(report:find("objective.1=80% Photos", 1, true))
	assert(report:find("addon=QuestTogether", 1, true))
	assert(report:find("client.interface=16001", 1, true))
	assert(report:find("comms.serverChannelRefusals=3", 1, true))
	assert(report:find("comms.serverChannelRefusalsGlobal=1", 1, true))
	assert(report:find("comms.serverChannelRefusalsGeographic=2", 1, true))
	assert(report:find("comms.whisperUnavailable=4", 1, true))
	Equal(unexpectedCalls, 0)
end)

QT:RegisterTest("shared diagnostic window export retains newest events within its copy budget", function()
	local addon = setmetatable({ entries = {} }, { __index = QT })
	function addon:GetDebugLogStore()
		return self.entries
	end
	function addon:BuildDiagnosticReport()
		return "addon=QuestTogether\nfixture=true"
	end
	for index = 1, 600 do
		addon.entries[index] = { category = "TEST", text = "event-" .. index .. ":" .. string.rep("x", 100) }
	end
	local exported = addon:BuildDiagnosticExport()
	assert(#exported <= 32768)
	assert(exported:find("event-600:", 1, true))
	assert(not exported:find("event-1:", 1, true))
	assert(exported:find("event-599:", 1, true) < exported:find("event-600:", 1, true))
end)

-- Restriction recovery is observed by an addon-owned frame. No Blizzard frame or
-- callback registry is modified by this fixture or the production watcher.
local function NewMapWakeFixture()
	local addon = NewRuntime()
	addon.mapVisible, addon.combat, addon.encounter = true, false, false
	addon.createdFrames = 0
	addon.API.IsWorldMapVisible = function()
		return addon.mapVisible
	end
	addon.API.InCombatLockdown = function()
		return addon.combat
	end
	addon.IsWorkBlocked = QT.IsWorkBlocked
	function addon:IsRuntimeRestrictionTypeActive(kind)
		return kind == "encounter" and self.encounter
	end
	function addon:CreateDeferredWorkWakeFrame()
		self.createdFrames = self.createdFrames + 1
		return {
			SetScript = function(frame, name, callback)
				frame[name] = callback
			end,
		}
	end
	function addon:Tick(elapsed)
		local frame = self.deferredWorkWakeFrame
		if frame and frame.OnUpdate then
			frame.OnUpdate(frame, elapsed or 0.2)
		end
	end
	return addon
end

QT:RegisterTest("readable quest and unit data remain available in all UI contexts", function()
	local a = NewMapWakeFixture()
	for _, kind in ipairs({ "quest_snapshot_refresh", "quest_log_drain", "task_area_refresh", "quest_progress_read" }) do
		Equal(a:IsWorkBlocked(kind), false, kind)
	end
	Equal(a:IsWorkBlocked("nameplate_tooltip_resolve"), false)
	a.API.IsWorldMapVisible = function() error("visibility unavailable") end
	Equal(a:IsWorkBlocked("quest_snapshot_refresh"), false)
	Equal(a:IsWorkBlocked("quest_progress_read"), false)
	Equal(a:IsWorkBlocked("nameplate_tooltip_resolve"), false)
	a.encounter = true
	Equal(a:IsWorkBlocked("quest_snapshot_refresh"), false)
	Equal(a:IsWorkBlocked("quest_progress_read"), false)
end)

QT:RegisterTest("clearing a native restriction resumes parked work through the actual watcher", function()
	local addon, calls = NewMapWakeFixture(), 0
	addon.encounter = true
	addon:ScheduleDeferredWork("nameplate_tooltip_resolve", "plate", function()
		calls = calls + 1
	end, 0)
	Equal(calls, 0)
	Equal(addon.createdFrames, 1)
	addon:Tick(1)
	Equal(calls, 0, "native-restricted work must stay blocked")
	addon.encounter = false
	addon:Tick(0.1)
	Equal(calls, 0, "watcher respects its polling interval")
	addon:Tick(0.1)
	Equal(calls, 1)
	Equal(addon.deferredWorkWakeFrame.OnUpdate, nil)
	Equal(next(addon.state.entries), nil)
end)

QT:RegisterTest("map-close recovery keeps combat and encounter restrictions intact", function()
	local addon, scans, plates = NewMapWakeFixture(), 0, 0
	addon.combat, addon.encounter = true, true
	addon:ScheduleDeferredWork("foreign_frame_mutation", "scan", function()
		scans = scans + 1
	end, 0)
	addon:ScheduleDeferredWork("nameplate_refresh", "plates", function()
		plates = plates + 1
	end, 0)
	Equal(addon.createdFrames, 1, "many blocked jobs share a watcher")
	addon.mapVisible = false
	addon:Tick()
	Equal(scans, 0)
	Equal(plates, 0)
	addon.encounter = false
	addon:ADDON_RESTRICTION_STATE_CHANGED()
	Equal(plates, 1)
	Equal(scans, 0)
	addon.combat = false
	addon:PLAYER_REGEN_ENABLED()
	Equal(scans, 1)
end)

QT:RegisterTest("restriction recovery resumes UI work without a final native event", function()
	local addon, calls = NewMapWakeFixture(), 0
	addon.mapVisible, addon.combat = false, true
	addon:ScheduleDeferredWork("foreign_frame_mutation", "frame", function() calls = calls + 1 end, 0)
	addon:Tick()
	Equal(calls, 0)
	addon.combat = false
	-- A loading transition may clear the native state without this session
	-- receiving the release event. Read current policy instead of waiting forever.
	addon:Tick()
	Equal(calls, 1)
	Equal(next(addon.state.entries), nil)
end)

QT:RegisterTest("restriction recovery survives map combat and encounter overlap", function()
	local addon, scans, plates = NewMapWakeFixture(), 0, 0
	addon.combat, addon.encounter = true, true
	addon:ScheduleDeferredWork("foreign_frame_mutation", "scan", function() scans = scans + 1 end, 0)
	addon:ScheduleDeferredWork("nameplate_refresh", "plates", function() plates = plates + 1 end, 0)
	addon.mapVisible = false
	addon:Tick()
	Equal(scans, 0)
	Equal(plates, 0)
	addon.encounter = false
	addon:Tick()
	Equal(plates, 1)
	Equal(scans, 0)
	addon.combat = false
	addon:Tick()
	Equal(scans, 1)
	addon:Tick()
	Equal(scans, 1)
	Equal(plates, 1)
end)

QT:RegisterTest("restriction recovery waits for world entry and original deadlines", function()
	local addon, calls = NewMapWakeFixture(), 0
	addon.mapVisible, addon.encounter = false, true
	addon:ScheduleDeferredWork("foreign_frame_mutation", "due", function() calls = calls + 1 end, 0)
	addon:ScheduleDeferredWork("foreign_frame_mutation", "delayed", function() calls = calls + 10 end, 1)
	addon.isLoggingOut, addon.encounter = true, false
	addon:Tick()
	Equal(calls, 0)
	addon.isLoggingOut = false
	addon:Tick()
	Equal(calls, 1)
	addon.delayed[1]()
	Equal(calls, 11)
	addon:Tick()
	Equal(addon.deferredWorkWakeFrame.OnUpdate, nil)
end)

QT:RegisterTest("quest reads bypass native UI state while actions retain mutation restrictions", function()
	local a = NewMapWakeFixture()
	a.mapVisible, a.combat = false, true
	assert(not a:IsWorkBlocked("quest_progress_read"))
	for _, kind in ipairs({ "quest_share", "foreign_frame_mutation", "waypoint_mutation" }) do
		assert(a:IsWorkBlocked(kind))
	end
	for _, restricted in ipairs({ "encounter", "challenge", "pvp", "map" }) do
		function a:IsRuntimeRestrictionTypeActive(kind) return kind == restricted end
		assert(not a:IsWorkBlocked("quest_progress_read"))
	end
	function a:IsRuntimeRestrictionTypeActive() return false end
	a.mapVisible = true
	assert(not a:IsWorkBlocked("quest_progress_read"))
end)

QT:RegisterTest("restriction watcher stops on disable and cannot revive another work lifetime", function()
	local addon, calls = NewMapWakeFixture(), 0
	addon.encounter = true
	addon:ScheduleDeferredWork("nameplate_refresh", "plates", function()
		calls = calls + 1
	end, 0)
	local oldUpdate = addon.deferredWorkWakeFrame.OnUpdate
	addon.isEnabled = false
	addon:Tick()
	Equal(addon.deferredWorkWakeFrame.OnUpdate, nil)
	addon.isEnabled = true
	addon.state = { entries = {}, generations = {} }
	addon:ScheduleDeferredWork("nameplate_refresh", "new", function()
		calls = calls + 1
	end, 0)
	oldUpdate(addon.deferredWorkWakeFrame, 1)
	assert(addon.deferredWorkWakeFrame.OnUpdate, "stale callback must not stop current watcher")
	addon.encounter = false
	addon:Tick()
	Equal(calls, 1, "only new lifetime may run")
end)

QT:RegisterTest("unreadable map visibility only selects the restricted tooltip source", function()
	local addon, calls = NewMapWakeFixture(), 0
	addon.API.IsWorldMapVisible = function()
		error("inaccessible visibility")
	end
	addon:ScheduleDeferredWork("nameplate_tooltip_resolve", "plate", function()
		calls = calls + 1
	end, 0)
	addon:Tick()
	Equal(calls, 1)
	addon.API.IsWorldMapVisible = function()
		return nil
	end
	addon:Tick()
	Equal(calls, 1, "visibility does not stop structured unit reads")
	addon.API.IsWorldMapVisible = function()
		return false
	end
	addon:Tick()
	Equal(calls, 1)
end)



QT:RegisterTest("audit message format compiler keeps literal syntax and exactly one player slot", function()
	for _, format in ipairs({ "No player '%s' [100%%].", "No player '%1$s' [100%%]." }) do
		local pattern = QT:CompileSingleStringMessagePattern(format)
		Equal(("No player 'First Last' [100%]."):match(pattern), "First Last")
		Equal(("prefix No player 'First Last' [100%]."):match(pattern), nil)
	end
	Equal(QT:CompileSingleStringMessagePattern("%s %s"), nil)
	Equal(QT:CompileSingleStringMessagePattern("%d"), nil)
	Equal(QT:CompileSingleStringMessagePattern("no slot"), nil)
end)

QT:RegisterTest("audit communication reads and transport state do not install native observers", function()
	local a = setmetatable({ communicationState = { session = "sample", sequence = 4 },
		API = { GetTime = function() return 100 end } }, { __index = QT })
	function a:RegisterAddonWhisperChatFilter() error("state access installed an observer") end
	Equal(a:GetCommunicationSession(), "sample")
	Equal(a:NextCommunicationSequence(), 5)
	Equal(rawget(a, "transportState"), nil)
	local transport = a:InitializeTransport()
	Equal(a:InitializeTransport(), transport)
end)

QT:RegisterTest("audit rejected partner observations cannot retire sessions or evict records", function()
	local a = setmetatable({}, { __index = QT })
	local state = a:GetQTPlayerPresenceState()
	local previous = { session = "old", sequence = 5, retired = { "older" }, receivedAt = 1 }
	state.questPartners.friend = previous
	for i = 1, 255 do state.questPartners["peer" .. i] = { receivedAt = i + 1 } end
	function a:CommitPeerObservation() return false end
	local update = { session = "new", sequence = 1, receivedAt = 400 }
	Equal(a:CommitQuestPartnerObservation("status", "friend", update, {}, true, true), false)
	Equal(state.questPartners.friend, previous); Equal(#previous.retired, 1)
	Equal(a:CommitQuestPartnerObservation("status", "newcomer", update, {}, true, true), false)
	Equal(state.questPartners.friend, previous); Equal(state.questPartners.newcomer, nil)
	function a:CommitPeerObservation() return true end
	Equal(a:CommitQuestPartnerObservation("status", "friend", update, {}, true, true), true)
	Equal(#previous.retired, 1); Equal(update.retired[2], "old")
	Equal(a:CommitQuestPartnerObservation("status", "friend", previous, {}, true, true), false)
	Equal(state.questPartners.friend, update)
	local other = setmetatable({}, { __index = QT })
	assert(other:GetQTPlayerPresenceState() ~= state)
end)

QT:RegisterTest("audit local history reader preserves sixty second evidence and bounded work", function()
	local a, calls = setmetatable({}, { __index = QT }), 0
	function a:ReadCharacterQuestHistoryStatus() calls = calls + 1; return "completed" end
	local member = { entries = { [3] = {} }, questHistory = { [1] = { status = "completed", sampledAt = 100 } } }
	local changed, pending = a:RefreshPartyQuestLocalHistory(member, { 1, 2, 3, 4 }, 1, 159)
	Equal(changed, true); Equal(pending, true); Equal(calls, 1)
	Equal(member.questHistory[1].sampledAt, 100); Equal(member.questHistory[2].sampledAt, 159)
	Equal(member.questHistory[3], nil); Equal(member.questHistory[4], nil)
	a:RefreshPartyQuestLocalHistory(member, { 1, 2, 3, 4 }, 1, 160)
	Equal(calls, 2); Equal(member.questHistory[1].sampledAt, 160)
end)


QT:RegisterTest("blocked map pin diagnostics are local bounded and ignore other addons", function()
	local a = setmetatable({ addonName = "QuestTogether", logs = {}, captures = 0,
		errors = 0, API = {} }, { __index = QT })
	function a:RecordDiagnosticError() self.errors = self.errors + 1 end
	function a:Debug(text, category) self.logs[#self.logs + 1] = { text, category } end
	a.API.GetWorldMapDiagnostics = function()
		a.captures = a.captures + 1
		return { available = true, ["details.questID"] = "tainted:QuestTogether" }
	end
	a:ADDON_ACTION_BLOCKED("ADDON_ACTION_BLOCKED", "OtherAddon", "Button:SetPassThroughButtons()")
	Equal(a.errors, 0)
	a:ADDON_ACTION_BLOCKED("ADDON_ACTION_BLOCKED", "QuestTogether", "OtherAction()")
	Equal(a.captures, 0)
	local now = 578943.445
	a.API.GetTime = function() return now end
	a.API.InCombatLockdown = function() return true end
	for index = 1, 10 do
		a:ADDON_ACTION_BLOCKED("ADDON_ACTION_BLOCKED", "QuestTogether", "Button:SetPassThroughButtons()")
		if index == 3 then
			Equal(a.captures, 1)
			Equal(a.errors, 4)
			Equal(a.lastMapBlock, a.logs[1][1])
			assert(a.lastMapBlock:find("combat=true", 1, true))
		end
		if index >= 3 then now = now + 1 end
	end
	Equal(a.captures, 3)
	Equal(#a.logs, 3)
	Equal(a.errors, 11)
	Equal(a.logs[1][2], "MAP_TAINT")
	assert(a.logs[1][1]:find("details.questID=tainted:QuestTogether", 1, true))
	a.mapBlockedDiagnosticCaptures = nil
	a.API.GetWorldMapDiagnostics = function() error("unavailable") end
	a:ADDON_ACTION_BLOCKED("ADDON_ACTION_BLOCKED", "QuestTogether", "Button:SetPassThroughButtons()")
	Equal(#a.logs, 3)
end)

_G.QuestTogether:RecordTestModule("scripts/regression_runtime.lua")
