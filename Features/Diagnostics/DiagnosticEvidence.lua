-- SPDX-License-Identifier: GPL-3.0-only
-- Only structured observations enter support reports. Never scrape the debug log.
local QT = _G.QuestTogether
local D = {}
QT.Support = D
local function Set(words)
	local t = {}
	for key in words:gmatch("%S+") do t[key] = true end
	return t
end
D.categories = { "party", "quests", "chat", "maps", "windows", "plates", "audio", "controller", "performance", "errors", "all" }
local enums = Set([[registered failed unknown exception inaccessible success inactive enabled unavailable missing
	loading ready timeout scheduled idle receiving waiting queued orphaned retry stale coalescing submitting
	disabled true false none pending active closed unsupported questiedb native index_loading provider_missing
	normal focus global zone normal party party_nearby
	ignore_check_unavailable ignored emote_api_unavailable not_ready attempted not_attempted adapter_error
	native_return_unreadable native_return_true native_return_false native_return_nil native_return_other native_error
	unreadable remote_error unavailable timeout busy invalid_response malformed departure
	PLAYER_ENTERING_WORLD PLAYER_LEAVING_WORLD PLAYER_REGEN_DISABLED PLAYER_REGEN_ENABLED
	GROUP_ROSTER_UPDATE QUEST_ACCEPTED QUEST_REMOVED QUEST_TURNED_IN SUPER_TRACKING_CHANGED
	SetPassThroughButtons GetAuraDataByIndex SetAttribute SetPoint SetBindingClick
	ToggleWorldMap Show Hide SetParent unknown_action nearby everyone focused hover both hidden always never solo main separate
	qt_light qt_dark light dark chocolatebars dialogueui map_visibility capability macro_present placed security_event idle FrameHidden FrameShown HandlePopupShown
	SetTargetButtonForFrame SetScrollFrameForFrame RefreshButtonGroups owned_callback owned_navigation_metadata
	WHISPER PARTY INSTANCE_CHAT RAID OTHER QCMP QCRS QDIA FXACK FXEND FXMISS FXSTAT ANN QTN2
	Ready Completed Have Loading Missing Unknown accepted invalid expired denied capacity rejected cancelled
	interrupted superseded limit restricted oversize route unavailable ambiguous duplicate not_initialized
	nativeUnknown nativeNoResult nativeException nativeBooleanSuccess ADDON_ACTION_BLOCKED ADDON_ACTION_FORBIDDEN
	communication_dispatch communication_receive runtime native_gamepad UpdateCommunicationRuntime
	UpdatePlayerCommunications RefreshMinimapLocationGeometry RefreshWorldMapOverlayGeometry
	enUS enGB deDE esES esMX frFR itIT ptBR ruRU koKR zhCN zhTW]])
for i = 0, 12 do enums["nativeResult" .. i] = true end
local function Scalar(v)
	return QT.LibChev.DiagnosticValue(v, enums)
end
D.scalar = Scalar
function D.now(a)
	return a.API.GetTime()
end
local function Count(t)
	local n = 0
	for _ in pairs(t or {}) do n = n + 1 end
	return n
end
local function History(a)
	local h = rawget(a, "supportHistory")
	if not h then
		h = { size = 0, events = {}, counts = {}, views = {}, first = {} }
		a.supportHistory = h
	end
	return h
end
local function Increment(t, key)
	t[key] = (t[key] or 0) + 1
end
-- Codes are literal call-site constants. Peer keys stay local, in a bounded ring.
D.lifecycle = Set([[PLAYER_ENTERING_WORLD PLAYER_LEAVING_WORLD PLAYER_REGEN_DISABLED PLAYER_REGEN_ENABLED
	GROUP_ROSTER_UPDATE QUEST_ACCEPTED QUEST_REMOVED QUEST_TURNED_IN SUPER_TRACKING_CHANGED]])
local significant = Set("QCMP QCRS QDIA")
local ordinary = Set("event witness processed part send self installed pql pqlDetail pot summary detail request response leaving disabled")
local function Trace(a, code, name, op, route, value, sequence, detail, total)
	local h = History(a)
	Increment(h.counts, code)
	if code == "self" or (op and not significant[op] and ordinary[code]) then return end
	local now = D.now(a)
	local event = { time = now, code = code, name = name, op = Scalar(op), route = Scalar(route),
		value = value, seq = tonumber(sequence), detail = detail, total = total }
	h.size = h.size + 1
	h.events[(h.size - 1) % 256 + 1] = event
	if not ordinary[code] and code ~= "life" and not h.first[code] then h.first[code] = event end
	if code == "error" or code == "blocked" then
		h.context = {}
		for i = h.size, math.max(1, h.size - 12), -1 do h.context[#h.context + 1] = h.events[(i-1)%256+1] end
	end
end
function QT:TraceDiagnostic(...)
	-- Observation must never interrupt the operation being diagnosed.
	if not pcall(Trace, self, ...) then self.supportTraceFault = true end
end
function QT:ObserveDiagnosticView(kind, name, value)
	if not name then return end
	local h = History(self)
	if not h.views[name] then
		if Count(h.views) >= 40 then h.views = {} end
		h.views[name] = {}
	end
	local row = h.views[name]
	if row[kind] ~= value then
		row[kind] = value
		self:TraceDiagnostic(kind, name, nil, nil, nil, nil, value)
	end
end
local function Read(a, fn, ...)
	if type(fn) ~= "function" then return "unavailable" end
	local ok, v = pcall(fn, ...)
	if not ok then return "exception" end
	if not a:CanAccessValue(v) then return "inaccessible" end
	if v == nil then return "unknown" end
	return v
end
function QT:ReadDiagnosticNative(out)
	if self ~= QT or self.isRunningTests then return end
	local function Check(group, owner, key, ...)
		local fn = type(owner) == "table" and self.NativeAccess.Read(owner, key)
		out[group .. "." .. key] = Read(self, fn, ...)
	end
	Check("chat", C_ChatInfo, "InChatMessagingLockdown")
	for _, key in ipairs({"CanSendChat", "CanReceiveChat", "IsChatDisabled"}) do Check("social", C_SocialRestrictions, key) end
	for _, key in ipairs({"IsInGroup", "IsInRaid", "GetNumGroupMembers"}) do
		Check("home", _G, key, LE_PARTY_CATEGORY_HOME)
		Check("instance", _G, key, LE_PARTY_CATEGORY_INSTANCE)
	end
	if self:CanAccessValue(WOW_PROJECT_ID) then out.project = self:SafeToNumber(WOW_PROJECT_ID) end
	out.sendAPI = type(self.NativeAccess.Read(C_ChatInfo, "SendAddonMessage")) == "function"
	out.registerAPI = type(self.NativeAccess.Read(C_ChatInfo, "RegisterAddonMessagePrefix")) == "function"
	Check("client", _G, "GetFramerate")
	Check("client", _G, "GetAddOnMemoryUsage", "QuestTogether")
	local ok, _, _, home, world = pcall(GetNetStats)
	if ok then out.homeMS, out.worldMS = self:SafeToNumber(home), self:SafeToNumber(world) end
	local list = Read(self, C_ChatInfo and C_ChatInfo.GetRegisteredAddonMessagePrefixes)
	if self:CanAccessTable(list) then
		out.prefixCount, out.prefixListed = #list, false
		for i=1, math.min(512, #list) do
			local prefix = list[i]
			if self:CanAccessValue(prefix) and prefix == self.commPrefix then out.prefixListed = true end
		end
	end
	for i = 0, 4 do
		local unit = i == 0 and "player" or "party" .. i
		Check(unit, _G, "UnitIsConnected", unit)
		Check(unit, _G, "UnitIsGroupLeader", unit)
	end
end
local function Fields(out, prefix, data, fields)
	if type(data) ~= "table" then return end
	for k in fields:gmatch("%S+") do
		if data[k] ~= nil then out[prefix .. k] = data[k] end
	end
end
local function CaptureIdentity(a, out)
	out.regional = a:UsesRegionalPlayerNames()
	out.surname = Read(a, a.API.ShouldDisplaySurname)
	local realm = Read(a, a.API.GetRealmName)
	out.blankRealm = realm == ""
	out.playerKnown = a:GetPlayerFullName() ~= nil
	out.route = a:GetGroupAnnouncementDistribution() or "none"
	out.raid = Read(a, a.API.IsInRaid)
	out.rosterSize = #(a.partyMemberOrder or {})
	out.incomplete = a.partyRosterIncomplete == true
	out.retryDelay = a.partyRosterRetryDelay
	local seen = {}
	for i = 0, 4 do
		local unit = i == 0 and "player" or "party" .. i
		if i == 0 or Read(a, a.API.UnitExists, unit) == true then
			local ok, first, second = pcall(a.API.UnitFullName, unit)
			local status = not ok and "exception" or (not a:CanAccessValue(first) or not a:CanAccessValue(second))
				and "inaccessible" or type(first) ~= "string" or first == ""
			out[unit .. ".missing"] = status
			if status == false then
				out[unit .. ".second"] = type(second) == "string" and second ~= ""
				out[unit .. ".compound"] = first:find("[ %-]") ~= nil
			end
			local name = a:GetUnitFullName(unit)
			out[unit .. ".normalized"] = name ~= nil
			out[unit .. ".cached"] = name ~= nil and (a.partyMembers or {})[name] ~= nil
			if name then
				if seen[name] then out.duplicateIdentity = true end
				seen[name] = true
			end
		end
	end
end
local function CaptureNetwork(a, out)
	local rx = a.groupReception or {}
	Fields(out, "registration.", rx, "prefix event native registrations attempts")
	out.listener = Read(a, a.eventFrame and a.eventFrame.IsEventRegistered, a.eventFrame, "CHAT_MSG_ADDON")
	out.prefixCheck = Read(a, a.API.IsAddonPrefixRegistered, a.commPrefix)
	out.setupPending = a:IsWelcomeSetupPending()
	out.public = a:IsPublicSharingAllowed()
	out.protocol = 3
	out.locationEligible = a:CanPublishPlayerLocation()
	out.commInitialized = rawget(a, "communicationState") ~= nil
	out.generation = a.commsWorldGeneration
	local sync = a:GetPartyQuestSyncDiagnostics()
	Fields(out, "sync.", sync, "members quests objectiveSnapshots freshDetails staleDetails counterlessDetails oldestDetailWait pendingSummaries refreshFailures oldestSnapshotAge lastGroupMessageAge")
	for i = 1, 5 do
		local key = "slot" .. i .. "."
		for field in ("display lastFailure phase pending route retries queueSeconds age lastProgressAge failures nextAttempt"):gmatch("%S+") do
			out[key .. field] = sync[key .. field]
		end
	end
	Fields(out, "view.", a:GetQuestCompareCommunicationDiagnostics(), [[viewActive viewTargeted viewRemoteLoading viewLocalLoading viewOrphanedLoads
		viewRemoteTimeout viewRemoteReady viewRemoteUnavailable pendingRequests responseJobs responseJobsPreparing pendingHistory pendingObjectives pendingSnapshots oldestResponseJobAge oldestRequestAge]])
	Fields(out, "net.", a:GetCommunicationMetrics(), [[received admitted rejected duplicates ingressDropped expiredRequests runtimePasses transportIdle transportParked transportDrains runtimeMaxMilliseconds runtimeBudgetYields
		requestQueueWaitMax responseCompletionMax firstResponseMax requestCompletionMax]])
	Fields(out, "queue.", a:GetTransportMetrics(), [[queuedBytes queuedPackets oldestAge byteTokens packetTokens attempts accepted throttled rejected cancelled expired
		superseded capacity highWater maxQueueWait meshPackets meshByteTokens meshPacketTokens whisperUnavailable]])
	Fields(out, "transfer.", a:GetCommTransferMetrics(), [[incoming outgoing bytes completed capacity assemblyMax oldestIncomingAge oldestIncomingIdle oldestOutgoingAge
		oldestOutgoingIdle invalid expired acknowledged repairs queued]])
	Fields(out, "mesh.", a:GetMeshNetworkMetrics(), "neighbors candidates handshakeTimeouts handshakes pendingPublications")
	local transfer = rawget(a, "commTransferState")
	for _, item in pairs(transfer and transfer.incoming or {}) do
		local op = item.frame.operation
		if significant[op] then
			out[op .. ".missingParts"] = (out[op .. ".missingParts"] or 0) + item.frame.total - item.count
		end
	end
	local comms = a:GetCommsDiagnostics()
	Fields(out, "messages.", comms, "receivedMessages invalidMessages duplicateMessages sentRoutes failedRoutes whisperUnavailable acceptedAnnouncements suppressedAnnouncements byScope byOption")
	for op in ("QCMP QCRS QDIA FXEND FXACK FXMISS FXSTAT ANN QTN2"):gmatch("%S+") do
		Fields(out, op .. ".", (comms.traffic or {})[op], "queued sent received receivedBytes duplicate failed throttled")
	end
	Fields(out, "whisper.", a:GetAddonWhisperMetrics(), "filterRegistered filterErrors filterPassed classificationErrors filterSuppressed meshAdmissionBlocked")
end
local function CaptureSettings(a, out)
	for key in ([[sharingAudience showProgressFor announceProgress showChatBubbles showChatLogs chatLogDestination
		ownChatBubbleMode showPlayerLocations questTrackerMode questTrackerHideSolo nameplateQuestIconEnabled
		nameplateQuestHealthColorEnabled audioEnabled audioVolume audioInterval autoThankBuffs reduceMotion
		compareAutoRefresh audioMuteInCombat announceToNonQTParty nearbyAnnouncementRange sharePartyFocus
		sharePartyWaypoint showPartyWaypoints sharePlayerLocation showWorldMapData clusterPlayerLocations onlyShowQuestPartners
		nameplatePlayerIconEnabled chatBubbleSize chatBubbleDuration nativeGamepadNavigation questTrackerSnapToBlizzard
		questFocusOpacity showQTChat qtChatScope experimentalLayerDetection]]):gmatch("%S+") do out["option." .. key] = a:GetOption(key) end
	for _, key in ipairs({"combat","encounter","challenge","pvp","map","chat"}) do
		out["restricted." .. key] = a:IsRuntimeRestrictionTypeActive(key)
	end
	out.enabled, out.leaving = a.isEnabled == true, a.isLoggingOut == true
	out.errors, out.dropped = a.diagnosticErrorCount or 0, a.diagnosticDroppedLogLines or 0
end
local function CaptureViews(a, out)
	out.theme = a:GetWindowThemeChoice()
	local theme = a:GetScrollWindowTheme()
	out.dark = theme.dark == true
	out.effectiveTheme = theme.cell and "chocolatebars" or theme.artwork and "dialogueui"
		or theme.dark and "qt_dark" or "qt_light"
	out.flavorCell = theme.cell
	out.scale = a:GetWindowScale()
	local state = a.questFocusState or {}
	out.focus = state.id ~= nil and not state.hoverID
	out.hover = state.hoverID ~= nil
	out.following = a:GetPartyQuestFollowTarget() ~= nil
	local root = a:GetOwnedUIParent()
	local function Metric(f, method)
		return Read(a, a:GetAccessibleFrameMember(f, method), f)
	end
	local width, height, scale = Metric(root, "GetWidth"), Metric(root, "GetHeight"), Metric(root, "GetEffectiveScale")
	out.uiWidth, out.uiHeight = width, height
	for _, key in ipairs({"questFocusWindow","partyQuestCompareWindow","releaseNotesWindow","presetWindow","questDetailsWindow"}) do
		local frame = rawget(a, key)
		if frame and a:CanAccessForeignFrame(frame) then
			for _, method in ipairs({"IsVisible","IsShown","GetAlpha","GetEffectiveScale","GetWidth","GetHeight","GetLeft","GetTop","IsClipsChildren"}) do
				out[key .. "." .. method] = Metric(frame, method)
			end
			if out[key .. ".IsShown"] == true then
				local left, top, w, h, fs = Metric(frame, "GetLeft"), Metric(frame, "GetTop"), Metric(frame, "GetWidth"), Metric(frame, "GetHeight"), Metric(frame, "GetEffectiveScale")
				if Metric(frame, "GetEffectiveAlpha") == 0 or Metric(frame, "GetAlpha") == 0 then out.transparent = true end
				if tonumber(left) and tonumber(top) and tonumber(w) and tonumber(h) and tonumber(width) and tonumber(height)
					and tonumber(scale) and tonumber(fs) and (left < -1 or top - h < -1 or (left + w) * fs > width * scale + 1 or top * fs > height * scale + 1) then
					out.offscreen = true
				end
			end
		end
	end
	local tracker = rawget(a, "questTrackerProviderState") or {}
	out.flare, out.externalRows, out.providers = tracker.flareAPI ~= nil, Count(tracker.rows), Count(tracker.providers)
	out.providerFailures = 0
	for _, provider in pairs(tracker.providers or {}) do out.providerFailures = out.providerFailures + Count(provider.failures) end
end
local function CaptureQuests(a, out)
	Fields(out, "bags.", a:GetQuestItemMetrics(), "stacks candidates unknown pending")
	local s = a:EnsureRuntimeStateStore()
	out.snapshot, out.unreadableRow = s.questSnapshot.generation, s.questSnapshot.lastUnreadableRow
	out.quests, out.tracked = Count(s.questSnapshot.byQuestID), Count(a:GetPlayerTracker())
	out.retired, out.deferred = Count(a.retiredQuestIds), Count(s.runtime.deferredWorkState.entries)
	local complete, ready, mismatch = 0, 0, 0
	for _, q in pairs(a:GetPlayerTracker()) do
		if q.isComplete then complete = complete + 1 end
		if q.isReadyForTurnIn then ready = ready + 1 end
		if q.isComplete ~= nil and q.isReadyForTurnIn ~= nil and q.isComplete ~= q.isReadyForTurnIn then mismatch = mismatch + 1 end
	end
	out.complete, out.ready, out.differentFlags = complete, ready, mismatch
	Fields(out, "chain.", a:GetQuestChainProviderDiagnostics(), "state kind reason pendingMetadata indexed total conflicts unresolvedReferences")
	Fields(out, "chainView.", a:GetPartyQuestChainDiagnostics(), "active loading open partial nodes")
end
local function CaptureAudio(a, out)
	local emotes = QT.FriendlyEmotes
	for _, key in ipairs(emotes.Contexts) do
		local exclusions, eligible, moving = emotes.Exclusions(a, key), 0, 0
		for _, token in ipairs(emotes.GetTokens()) do
			if not emotes.IsExcluded(token, exclusions) then
				eligible = eligible + 1
				if not emotes.StationaryOnly(token) then moving = moving + 1 end
			end
		end
		out[key], out[key .. ".pool"], out[key .. ".moving"] = a:GetOption(key), eligible, moving
	end
	for _, cue in ipairs(a:GetAudioCueCatalog()) do
		out["audio." .. cue.key .. ".enabled"] = a:GetOption(cue.enabledKey)
		out["audio." .. cue.key .. ".volume"] = a:GetAudioVolume(cue.volumeKey)
	end
	local thanks = a.autoThanksState or {}
	out.thanksPending = Count(thanks.pending)
	Fields(out, "thanks.", thanks, "initialized attempts lastResult")
	if type(thanks.lastAttempt) == "number" then out.thanksAge = D.now(a) - thanks.lastAttempt end
	for i, token in ipairs(emotes.GetTokens()) do if token == thanks.lastEmote then out.thanksChoice = i end end
	if type(thanks.nextAllowed) == "number" then out.thanksCooldown = math.max(0, thanks.nextAllowed - D.now(a)) end
	Fields(out, "audio.", (a.audioState or {}).counters, "played failed suppressed")
end
local function CaptureMap(a, out)
	Fields(out, "map.", a:GetPlayerLocationDiagnostics(), [[mapEligibleRecords currentPublicMapRecords cachedPublicMapRecords mapVersionMissing mapVersionKnown]])
	Fields(out, "pins.", a:GetPartyMapPresentationStatus(), "active hoverFailed failed restorationPending")
	Fields(out, "pinNative.", a:GetPartyMapNativeStatus(), "stage failed supported")
end
local function CapturePlates(a, out)
	local plates = a:EnsureRuntimeStateStore().nameplate
	out["plates.liveScans"] = plates.liveScans or 0
	out["plates.cacheServed"] = plates.cacheServed or 0
	for key in ("questStateByGuid questStateByUnitToken refreshPendingByUnitToken healthTintRefreshPendingByUnitToken tooltipResolveRetryCountByUnitToken bubbleStateByFrame"):gmatch("%S+") do
		out["plates." .. key] = Count(plates[key])
	end
	out.pendingVisualCleanup = a.pendingNameplateVisualCleanup == true
end
local function CaptureErrors(a, out)
	-- Native diagnostics may contain third-party owner names. Count them only.
	for _, key in ipairs({"GetWorldMapDiagnostics", "GetObjectiveTrackerDiagnostics"}) do
		local data = Read(a, a.API[key])
		if type(data) == "table" then
			local secure, other = 0, 0
			for _, value in pairs(data) do
				if value == "secure" then secure = secure + 1 elseif type(value) == "string" then other = other + 1 end
			end
			out[key .. ".secure"], out[key .. ".other"] = secure, other
		end
	end
	out.mapBlocks = a.mapBlockedDiagnosticCaptures or 0
	out.mapTaintedAtBlock = rawget(a, "supportMapTaint")
	out.traceFault = a.supportTraceFault == true
end
local function CaptureController(a, out)
	Fields(out, "pad.", a:GetGamepadIntegrationStatus(), "enabled available failed failure blockedDuring registered reloadRequired worldReady dismissalRestricted supportedClient")
	Fields(out, "macro.", a:GetGamepadLauncherStatus(), "status")
end
local function CaptureRuntime(a, out)
	Fields(out, "runtime.", a:GetRuntimeCoordinatorMetrics(), "interruptions interruptedStep slowestStep maxFrameMilliseconds maxStepMilliseconds budgetYields")
	local env = a:GetDiagnosticEnvironment()
	out.locale, out["version.library"] = env.locale, QT.LibChev.VERSION
	for _, k in ipairs({"build", "version", "interface", "addon"}) do
		local value = k == "addon" and a:GetAddonVersion() or env[k]
		if type(value) == "number" then value = tostring(value) end
		if type(value) == "string" and #value <= 24 and value:match("^%d[%d%.]*$") then out["version." .. k] = value end
	end
end
local checks = {
	settings = CaptureSettings, identity = CaptureIdentity, network = CaptureNetwork, native = QT.ReadDiagnosticNative,
	quests = CaptureQuests, maps = CaptureMap, windows = CaptureViews, plates = CapturePlates,
	audio = CaptureAudio, controller = CaptureController, performance = CaptureRuntime, errors = CaptureErrors,
}
function D.snapshot(a)
	local result = QT.LibChev.CaptureDiagnosticChecks(a, checks, function(field, value)
		return field:match("^version%.") and value or Scalar(value)
	end)
	local h = History(a)
	for code, n in pairs(h.counts) do result["count." .. code] = tostring(n) end
	result.historyDropped = tostring(math.max(0, h.size - 256))
	return result
end
function D.history(a)
	local h, rows, included = History(a), {}, {}
	local function Include(event)
		if not included[event] then rows[#rows + 1], included[event] = event, true end
	end
	for _, event in pairs(h.first) do Include(event) end
	for _, event in ipairs(h.context or {}) do Include(event) end
	for i = h.size, math.max(1, h.size - 255), -1 do
		local event = h.events[(i - 1) % 256 + 1]
		if event.time < D.now(a) - 600 then break end
		Include(event)
	end
	return rows
end
local function Keys(t)
	local result = {}
	for k in pairs(t) do result[#result + 1] = k end
	table.sort(result)
	return result
end
-- Complete lines only. Reserve space for each peer, the baseline and both timelines.
function D.report(a, s)
	local report = QT.LibChev.NewSupportReport("QT-SUPPORT/1", "END-QT/1")
	local Line, Section = report.line, report.section
	Line("test=" .. s.token)
	Line("local=" .. s.label)
	Line("issue=" .. s.category)
	Line("outcome=" .. s.outcome)
	for _, choice in ipairs(Keys(s.answers)) do if s.answers[choice] then Line("symptom=" .. choice) end end
	for _, check in ipairs(s.checks) do Line("check." .. check.key .. "=" .. check.status) end
	local combined = false
	for _, p in ipairs(s.peers) do
		local prefix = "peer." .. p.label .. "."
		Line(prefix .. "state=" .. p.state)
		Section(prefix, p.facts)
		if p.remote then
			-- A common heading keeps four helpers from crowding out the
			-- original failure. No remote keys or free text are accepted.
			if not combined then Line("remoteFields=" .. table.concat(D.remoteFields, ",")); combined = true end
			local values = {}
			for i, key in ipairs(D.remoteFields) do values[i] = p.remote[key] end
			Line(prefix .. "remoteValues=" .. table.concat(values, ","))
		end
	end
	local function Snapshot(prefix, values, previous, limit)
		local important, extra = {}, {}
		for k, v in pairs(values) do
			local priority = k:match("^version%.") or k:match("^registration%.") or k:match("^view%.")
				or k:match("^sync%.") or k:match("^slot") or k:match("^fault%.") or k:match("^count%.")
				or not k:find(".", 1, true)
			local section = priority and important or extra
			section[k] = v
		end
		Section(prefix, important, previous, limit)
		Section(prefix, extra, previous, limit)
	end
	Snapshot("before.", s.before, nil, 18200)
	Snapshot("during.", s.during or {}, s.before, 20300)
	Snapshot("after.", s.after, s.before, 23800)
	local function Timeline(phase, events, limit)
		for _, e in ipairs(events) do
			if phase == "before" or e.time >= s.started then
				local p = s.byName[e.name]
				-- The wire sequence is a packet ordinal, never a character/session identifier.
				Line(table.concat({phase, Scalar(e.time - s.started), p and p.label or "-", e.code, e.op,
					e.route, Scalar(e.seq), Scalar(e.value), Scalar(e.total), Scalar(e.detail)}, ";"), limit)
			end
		end
	end
	Timeline("before", s.events, 27000)
	Timeline("test", D.history(a), 32600)
	return report.finish()
end
