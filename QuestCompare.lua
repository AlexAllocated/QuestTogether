local L = _G.QuestTogether.Translate
local QuestTogether = _G.QuestTogether

local SHARE_LIFETIME = 60
local SHARE_COOLDOWN = 5
local SHARE_EVIDENCE_LIFETIME = 60
local GROUP_ROUTES = { PARTY = true, RAID = true, INSTANCE_CHAT = true }
local SHARE_STATUS = {
	request = true,
	pending = true,
	sent = true,
	declined = true,
	unavailable = true,
	expired = true,
}
local STATUS_TEXT = {
	pending = "Awaiting confirmation",
	sent = "Share attempted",
	declined = "Request declined",
	unavailable = "Sharing unavailable",
	expired = "Request expired",
	request = "Request sent",
}

local function PlayerName(addon)
	return addon:NormalizeMemberName(addon:GetPlayerFullName())
end

local function EntryMap(addon, entries)
	local result = {}
	for _, entry in ipairs(entries or {}) do
		local id = addon:NormalizeQuestID(entry.questId)
		if id then
			result[id] = entry
		end
	end
	return result
end

-- Publish a snapshot and its certificate together. Installed entry maps are not
-- mutated in place: refreshes stage privately and detail updates replace the map.
-- Passing nil retires all evidence owned by the previous snapshot.
function QuestTogether:SetPartyQuestMemberSnapshot(member, entries, revision, sampledAt)
	if not entries or member.isLocal or member.revision ~= revision then
		self:CancelPartyQuestCompletionRequest(member)
		member.questHistory = {}
		member.historyFailures = {}
		member.historyGeneration = (member.historyGeneration or 0) + 1
	end
	member.entries, member.revision, member.sampledAt =
		entries or {}, entries and revision or nil, entries and sampledAt or nil
end

function QuestTogether:UpdatePartyQuestMemberEntry(member, questId, entry)
	local previous = member.entries[questId]
	local sameSummary = (previous == nil and entry == nil) or (previous
		and entry
		and (previous.questTitle or "") == (entry.questTitle or "")
		and (previous.isComplete == true) == (entry.isComplete == true)
		and previous.isPushable == entry.isPushable)
	local entries = {}
	for id, value in pairs(member.entries) do
		entries[id] = value
	end
	entries[questId] = entry
	-- Objective progress alone does not change the certified log. Ownership,
	-- title, readiness or shareability changes require a new full certificate.
	self:SetPartyQuestMemberSnapshot(member, entries, sameSummary and member.revision or nil, member.sampledAt)
end

function QuestTogether:CancelPartyQuestCompare()
	local session = self.partyQuestCompareSession
	self:CancelPartyQuestObjectiveRequests(session)
	if self.CancelPartyQuestChains then self:CancelPartyQuestChains(session) end
	self.partyQuestCompareSession = nil
	for _, member in ipairs(session and session.members or {}) do
		self:CancelPartyQuestCompletionRequest(member)
		if not member.syncOwned and member.requestId and self.pendingQuestCompareRequests then
			self.pendingQuestCompareRequests[member.requestId] = nil
		end
	end
end

function QuestTogether:CancelIgnoredPlayerQuestCompare()
	self:UpdatePartyQuestSync()
	local state = self.partyQuestShareState
	local removedIncoming = false
	for key, request in pairs(state and state.incoming or {}) do
		if self:IsIgnoredPlayerName(request.sender) then
			state.incoming[key] = nil
			removedIncoming = true
		end
	end
	for key, request in pairs(state and state.outgoing or {}) do
		if self:IsIgnoredPlayerName(request.target) then
			state.outgoing[key] = nil
		end
	end
	local prompt = self.partyQuestSharePrompt
	if prompt and prompt.request and self:IsIgnoredPlayerName(prompt.request.sender) then
		-- This is an addon-owned, unprotected frame. Remove the old sender's
		-- prompt immediately; displaying another prompt still uses deferred work.
		prompt.request = nil
		prompt:Hide()
	end
	if removedIncoming then
		self:QueuePartyQuestSharePrompt()
	end
	local session = self.partyQuestCompareSession
	if not session then
		return
	end
	if session.mode == "target" and self:IsIgnoredPlayerName(session.targetName) then
		self:CancelPartyQuestCompare()
		if self.partyQuestCompareWindow then
			self.partyQuestCompareWindow:Hide()
		end
		return
	end
	for _, member in ipairs(session.members) do
		if not member.isLocal and self:IsIgnoredPlayerName(member.name) then
			if member.requestId and self.pendingQuestCompareRequests then
				self.pendingQuestCompareRequests[member.requestId] = nil
			end
			self:ReleasePartyQuestProgress(member)
			member.objectiveDetails = {}
			self:SetPartyQuestMemberSnapshot(member, nil)
			member.state, member.supportsShareRequests = "unavailable", nil
		end
	end
	-- Unignoring creates a fresh membership lifetime. Reattach the view to that
	-- new record rather than resurrecting its retired cached snapshot.
	for _, member in ipairs(session.members) do
		local current = self:GetPartyQuestSyncMember(member.name)
		if current and current ~= member then
			self:RefreshPartyQuestCompare(nil, nil, true)
			return
		end
	end
	self:QueuePartyQuestCompareRender()
end

function QuestTogether:ResetPartyQuestCompare()
	self:ClosePartyQuestComparePreview()
	self:CancelPartyQuestCompare()
	self.partyQuestShareState = nil
	self.questShareNativeResults = nil
	if self.partyQuestCompareWindow then
		self.partyQuestCompareWindow:Hide()
	end
	if self.partyQuestSharePrompt then
		self.partyQuestSharePrompt:Hide()
	end
end

function QuestTogether:TogglePartyQuestCompare()
	if self:IsWorkBlocked("foreign_frame_mutation") then
		return false
	end
	local closed = false
	for _, controller in ipairs({ self, rawget(self, "partyQuestComparePreview") }) do
		local frame = rawget(controller, "partyQuestCompareWindow")
		if frame and not self.LibChev.CanMutateOwnedRegion(frame) then
			return false
		end
		if frame and frame:IsShown() then
			controller:CancelPartyQuestCompare()
			frame:Hide()
			closed = true
		end
	end
	if closed then
		return true
	end
	return self:OpenPartyQuestCompare()
end

function QuestTogether:OpenPartyQuestCompare(preferredName)
	if not self.isEnabled then
		self:RecordDiagnosticWarning("questcompare", L("Enable QuestTogether to compare party quests."))
		return false
	end
	if self:IsWorkBlocked("foreign_frame_mutation") then
		self:RecordDiagnosticWarning("questcompare", L("Quest comparison is unavailable while restricted. Try again when restrictions end."))
		return false
	end
	if not self:CreatePartyQuestCompareWindow() then
		return false
	end
	-- Opening the party view explicitly leaves a previous two-player session.
	self:CancelPartyQuestCompare()
	self:RefreshPartyRoster()
	if not self:RefreshPartyQuestCompare(preferredName, nil, true) then
		return false
	end
	-- Paint the current session before showing the window; later updates stay coalesced.
	self:RenderPartyQuestCompare()
	self.partyQuestCompareWindow:Show()
	if self.RequestPartyQuestGamepadFocus then self:RequestPartyQuestGamepadFocus(self.partyQuestCompareWindow) end
	self:RequestPartyQuestKeyboardFocus(self.partyQuestCompareWindow)
	return true
end

function QuestTogether:OpenPlayerQuestCompare(name)
	if not self.isEnabled then
		self:RecordDiagnosticWarning("questcompare", L("Enable QuestTogether to compare quests."))
		return false
	end
	if self:IsWorkBlocked("foreign_frame_mutation") then
		self:RecordDiagnosticWarning("questcompare", L("Quest comparison is unavailable while restricted. Try again when restrictions end."))
		return false
	end
	if not self:CanAccessValue(name) or type(name) ~= "string" then
		return false
	end
	local targetName = self:NormalizeMemberName(self:SafeTrimString(name, ""))
	if not targetName or targetName == "" or targetName == PlayerName(self) or self:IsIgnoredPlayerName(targetName) then
		return false
	end
	if not self:CreatePartyQuestCompareWindow() then
		return false
	end
	self:CancelPartyQuestCompare()
	self:RefreshPartyRoster()
	if not self:RefreshPartyQuestCompare(nil, targetName, true) then
		return false
	end
	-- Paint the current session before showing the window; later updates stay coalesced.
	self:RenderPartyQuestCompare()
	self.partyQuestCompareWindow:Show()
	if self.RequestPartyQuestGamepadFocus then self:RequestPartyQuestGamepadFocus(self.partyQuestCompareWindow) end
	self:RequestPartyQuestKeyboardFocus(self.partyQuestCompareWindow)
	return true
end

function QuestTogether:RefreshPartyQuestCompare(preferredName, targetName, conditional)
	local previous = self.partyQuestCompareSession
	local anchor = self:CapturePartyQuestScrollAnchor()
	if not targetName and previous and previous.mode == "target" then
		targetName = previous.targetName
	end
	if targetName and self:IsIgnoredPlayerName(targetName) then
		self:CancelIgnoredPlayerQuestCompare()
		return false
	end
	self:CancelPartyQuestCompare()
	if not self.isEnabled then
		return false
	end
	self:UpdatePartyQuestSync()
	local ownName = PlayerName(self)
	if not ownName then
		return false
	end
	local session = {
		playerName = ownName,
		members = {},
		byName = {},
		offset = previous and previous.offset or 0,
		scrollPixels = previous and previous.scrollPixels or 0,
		refreshedAt = self:GetPartyQuestCompareTime(),
		restoreAnchor = anchor,
		mode = targetName and "target" or "party",
		targetName = targetName,
		expandedQuestIds = previous and previous.expandedQuestIds or {},
		objectiveOwner = {},
		search = previous and previous.search or "",
		collapsedPlayers = {},
	}
	local preserveColumns = previous and previous.mode == session.mode and previous.targetName == targetName
	self.partyQuestCompareSession = session
	self:FeatureChanged("QuestLog","open")
	local names = { ownName }
	if targetName then
		names[#names + 1] = targetName
	elseif preferredName ~= ownName and self.partyMembers[preferredName] then
		names[#names + 1] = preferredName
	end
	if not targetName then
		for _, name in ipairs(self.partyMemberOrder or {}) do
			if name ~= ownName and name ~= preferredName then
				names[#names + 1] = name
			end
		end
	end
	for _, name in ipairs(names) do
		local shared = self:GetPartyQuestSyncMember(name)
		local member = shared or { name = name, entries = {}, state = "loading", isLocal = name == ownName }
		local prior = previous and previous.byName[member.name]
		if prior and not shared then
			self:SetPartyQuestMemberSnapshot(member, prior.entries, prior.revision, prior.sampledAt)
		end
		member.classFile = member.isLocal and self:GetPlayerClassFile() or self:GetGroupedSenderClassFile(name)
		session.members[#session.members + 1] = member
		session.byName[name] = member
		if preserveColumns and previous.collapsedPlayers and previous.collapsedPlayers[name] then
			session.collapsedPlayers[name] = true
		end
	end
	if self.AttachPartyQuestChains then self:AttachPartyQuestChains(session, preserveColumns and previous or nil) end
	self:RefreshLocalPartyQuestCompare()
	for _, member in ipairs(session.members) do
		if not member.isLocal then
			self:RefreshPartyQuestCompareMember(member.name, conditional)
		end
	end
	self:QueuePartyQuestCompareRender()
	return true
end

function QuestTogether:GetPartyQuestCompareTime()
	return self.API and self.API.GetTime and self:SafeToNumber(self.API.GetTime()) or 0
end

function QuestTogether:GetPartyQuestDisplayState(member)
	if member.forceRefresh or member.refreshStatus == "refreshing" then return "loading" end
	return member.state
end

function QuestTogether:GetPartyQuestSnapshotLabel(member)
	if self:GetPartyQuestDisplayState(member) == "loading" then
		if member.isLocal and self:IsWorkBlocked("quest_snapshot_refresh") then return L("Waiting for restrictions") end
		if not member.isLocal and member.lastRequest and member.requestId and self:GetPartyQuestCompareTime() - member.lastRequest >= 8 then
			local _, progress = self:GetLiveQuestCompare(member.requestId)
			if progress and progress.acceptedAt
				and self:GetPartyQuestCompareTime() - (progress.lastProgressAt or progress.acceptedAt) >= 8 then
				return L("Waiting for reply")
			end
		end
		return L("Loading")
	end
	if member.stale and member.sampledAt then
		return string.format(L("Last known %ds ago"), math.max(0, math.floor(self:GetPartyQuestCompareTime() - member.sampledAt)))
	end
	if member.state == "timeout" then
		return L("No response")
	end
	if member.state ~= "ready" then
		return L("Snapshot unavailable")
	end
	if member.isLocal then
		return L("Up to date")
	end
	if not member.sampledAt then
		return L("Snapshot received")
	end
	local age = math.max(0, math.floor(self:GetPartyQuestCompareTime() - member.sampledAt))
	return string.format(L("Updated %ds ago"), age)
end

function QuestTogether:RefreshPartyQuestCompareMember(name, conditional)
	local session = self.partyQuestCompareSession
	local member = session and session.byName[name]
	if not member or not self.isEnabled then
		return false
	end
	if member.isLocal then
		self:RefreshLocalPartyQuestCompare()
		return true
	end
	if member.syncOwned then
		local sent = self:RefreshPartyQuestSyncMember(name, not conditional)
		self:LoadPartyQuestObjectives(member)
		self:QueuePartyQuestCompareRender()
		return sent
	end
	if member.requestId and self.pendingQuestCompareRequests then
		self:ClearPendingQuestCompare(member.requestId, self.pendingQuestCompareRequests[member.requestId], "superseded")
	end
	self:ReleasePartyQuestProgress(member)
	member.objectiveDetails = {}
	local entries, token, done = {}, {}, false
	member.state, member.refreshToken, member.requestId, member.requesting = "loading", token, nil, true
	local function OwnsRequest()
		return self.partyQuestCompareSession == session
			and session.byName[member.name] == member
			and member.refreshToken == token
	end
	local function Current()
		return self.isEnabled and OwnsRequest()
			and not self:IsIgnoredPlayerName(member.name)
			and (session.mode == "target" or self:IsGroupedSender(member.name))
	end
	local sent, requestId
	member.lastRequest = self:GetPartyQuestCompareTime()
	if not self:IsIgnoredPlayerName(member.name) then
		sent, requestId = self:StartQuestComparison(member.name, session.mode ~= "target", {
			isCurrent = Current,
			knownRevision = conditional and member.revision or nil,
			previousEntries = conditional and member.entries or nil,
			onEntry = function(entry)
				if not Current() then
					return
				end
				entries[self:NormalizeQuestID(entry.questId)] = entry
				if entry.classFile and entry.classFile ~= "" then
					member.classFile = entry.classFile
				end
			end,
			onDone = function(supportsShareRequests, supportsObjectives, classFile, revision, supportsQuestHistory)
				if not Current() then
					return
				end
				done = true
				member.requestId, member.refreshToken, member.requesting = nil, nil, nil
				self:SetPartyQuestMemberSnapshot(member, entries, revision, self:GetPartyQuestCompareTime())
				member.state = "ready"
				member.supportsShareRequests = supportsShareRequests
				member.supportsObjectives = supportsObjectives
				member.supportsQuestHistory = supportsQuestHistory == true
				if classFile and classFile ~= "" then
					member.classFile = classFile
				end
				self:LoadPartyQuestObjectives(member)
				self:QueuePartyQuestCompareRender()
			end,
			onTimeout = function(reason)
				if not OwnsRequest() then
					return
				end
				done = true
				member.requestId, member.refreshToken, member.requesting = nil, nil, nil
				member.state = (not reason or reason == "timeout") and "timeout" or "unavailable"
				member.lastError = reason
				self:QueuePartyQuestCompareRender()
			end,
		})
	end
	if not done and OwnsRequest() then
		member.requesting = nil
		if sent and Current() then
			member.requestId = requestId
		else
			member.state, member.refreshToken = "unavailable", nil
			if requestId then self:ClearPendingQuestCompare(requestId, self:GetPendingQuestCompare(requestId), "cancelled") end
		end
	end
	self:QueuePartyQuestCompareRender()
	return sent == true
end

function QuestTogether:IsPartyQuestCompareBackgroundSynced(session)
	if not session then return false end
	for _, member in ipairs(session.members) do
		if not member.isLocal and (not member.syncOwned or self:GetPartyQuestSyncMember(member.name) ~= member) then return false end
	end
	return true
end

function QuestTogether:ReconcilePartyQuestCompareSources()
	local session = rawget(self, "partyQuestCompareSession")
	local communication = rawget(self, "communicationState")
	if not session or not self.isEnabled or self.isLoggingOut or (communication and communication.departing) then return end
	for _, member in ipairs(session.members) do
		if not member.isLocal then
			local current = self:GetPartyQuestSyncMember(member.name)
			if (current and current ~= member) or (member.syncOwned and not current) then
				self:RefreshPartyQuestCompare(nil, nil, true)
				return
			end
		end
	end
end

function QuestTogether:UpdatePartyQuestCompareFreshness()
	local session, frame = rawget(self, "partyQuestCompareSession"), rawget(self, "partyQuestCompareWindow")
	if
		not session
		or not frame
		or self:IsWorkBlocked("foreign_frame_mutation")
		or not self.LibChev.CanMutateOwnedRegion(frame)
		or not frame:IsVisible()
	then
		return
	end
	local now = self:GetPartyQuestCompareTime()
	if now < (session.nextFreshnessUpdate or 0) then
		return
	end
	session.nextFreshnessUpdate = now + 1
	for i, member in ipairs(session.members) do
		-- A retired request cannot finish a column. Reconcile view-owned loads
		-- against the request owner without adding another timeout or retry loop.
		-- Local reads and party-owned refreshes have independent lifetimes.
		if not member.isLocal and not member.syncOwned and member.state == "loading"
			and (not member.requesting or now - (member.lastRequest or 0) >= 2)
			and not self:GetLiveQuestCompare(member.requestId) then
			if member.requestId then self:ClearPendingQuestCompare(member.requestId, self:GetPendingQuestCompare(member.requestId), "cancelled") end
			member.requesting = nil
			member.state, member.requestId, member.refreshToken = "unavailable", nil, nil
			self:QueuePartyQuestCompareRender()
		end
		if frame.headerStatuses[i] then
			frame.headerStatuses[i]:SetText(self:GetPartyQuestSnapshotLabel(member))
			if not member.isLocal then self:ObserveDiagnosticView("pql", member.name, self:GetPartyQuestDisplayState(member)) end
		end
	end
	if
		not self:IsPartyQuestCompareBackgroundSynced(session) and self:GetOption("compareAutoRefresh")
		and now - (session.refreshedAt or now) >= 30
		and not self:IsWorkBlocked("quest_snapshot_refresh")
	then
		for _, member in ipairs(session.members) do
			if member.state == "loading" or self:HasPendingPartyQuestProgress(member) or member.historyRequestId then
				return
			end
		end
		self:RefreshPartyQuestCompare(nil, nil, true)
	end
end

function QuestTogether:RefreshLocalPartyQuestCompare(delaySeconds)
	local session = self.partyQuestCompareSession
	if not session or not self.isEnabled then
		return
	end
	local member = session.byName[session.playerName]
	if not member then return end
	if not member.sampledAt and member.state ~= "unavailable" then member.state = "loading" end
	-- Bound coalescing to the first event in the burst and to this view.
	self:ScheduleRuntimeWork("quest_snapshot_refresh", "party_compare_local", function()
		if self.partyQuestCompareSession ~= session or not self.isEnabled then
			return
		end
		local entries = self:BuildQuestCompareEntries()
		if not entries then
			member.localRetry = math.min(5, (member.localRetry or 0.25) * 2)
			member.state = "unavailable"
			member.stale = member.sampledAt ~= nil
			self:QueuePartyQuestCompareRender()
			self:RefreshLocalPartyQuestCompare(member.localRetry)
			return
		end
		member.localRetry, member.stale = nil, nil
		self:SetPartyQuestMemberSnapshot(
			member,
			EntryMap(self, entries),
			nil,
			self:GetPartyQuestCompareTime()
		)
		member.state = "ready"
		member.objectiveDetails = {}
		for id in pairs(session.expandedQuestIds or {}) do
			member.objectiveDetails[id] = {
				questId = id,
				state = "ready",
				objectives = member.entries[id] and self:ReadQuestCompareObjectives(id) or nil,
			}
		end
		self:QueuePartyQuestCompareRender()
	end, { mode = "bounded", owner = session, delay = delaySeconds or 0, reason = "party compare local snapshot" })
end

function QuestTogether:OnPartyQuestLogChanged()
	self:QueueQuestFocusRefresh(true)
	self:RefreshLocalPartyQuestCompare(0.2)
end

function QuestTogether:GetPartyQuestLeaderName()
	if self:IsWorkBlocked("foreign_frame_mutation") then
		return nil
	end
	local getter = self.API and self.API.GetPartyVisualLeaderUnit
	if type(getter) ~= "function" then
		return nil
	end
	local ok, unit = pcall(getter)
	if
		not ok
		or not self:CanAccessValue(unit)
		or type(unit) ~= "string"
		or not (unit == "player" or unit:match("^party[1-4]$") or unit:match("^raid%d+$"))
	then
		return nil
	end
	local named, name = pcall(self.GetUnitFullName, self, unit)
	if not named or not self:CanAccessValue(name) or type(name) ~= "string" then
		return nil
	end
	return self:NormalizeMemberName(name)
end

function QuestTogether:OnPartyQuestRosterChanged()
	self:UpdatePartyQuestSync()
	if self.partyQuestCompareSession then
		self:RefreshPartyQuestCompare(nil, nil, true)
	end
	local state = self.partyQuestShareState
	for key, request in pairs(state and state.incoming or {}) do
		if not self:IsGroupedSender(request.sender) then
			state.incoming[key] = nil
		end
	end
	for _, request in pairs(state and state.outgoing or {}) do
		if not self:IsGroupedSender(request.target) then
			request.status = "unavailable"
		end
	end
	self:QueuePartyQuestSharePrompt()
end

-- Run in deferred snapshot preparation, never from row layout or hover. The
-- resulting primitives belong to this session and can be painted repeatedly.
function QuestTogether:PreparePartyQuestPresentation(session, ids, metadata)
	if self.partyQuestCompareSession ~= session or self:IsWorkBlocked("quest_snapshot_refresh") then return end
	local presentation, palette = {}, {}
	local groupRecommendations = session.questGroupRecommendations or {}
	session.questGroupRecommendations = groupRecommendations
	local function Level(value)
		local level = self:SafeToNumber(value)
		return level and level > 0 and level <= 1000 and level == math.floor(level) and level or nil
	end
	local function Read(fn, ...)
		if type(fn) ~= "function" then return nil end
		local ok, value = pcall(fn, ...)
		if ok then return value end
	end
	local function Boolean(value)
		if self:CanAccessValue(value) and type(value) == "boolean" then return value end
	end
	local mapCache = {}
	local function Area(value)
		local id = self:SafeToNumber(value)
		if not id or id <= 0 or id > 1000000 or id ~= math.floor(id) then return end
		if mapCache[id] ~= nil then return mapCache[id] or nil end
		local original, seen, result = id, {}, nil
		for _ = 1, 8 do
			if seen[id] then break end
			seen[id] = true
			local info = Read(self.API.GetMapInfo, id)
			if not self:CanAccessTable(info) or type(info) ~= "table" then break end
			local kind = self:SafeToNumber(info.mapType)
			if not kind or kind < 3 then break end -- World/continent are not quest areas.
			local name = self:NormalizeQuestDisplayTitleText(info.name)
			if name == "" then break end
			result = { mapID = id, name = name }
			if kind == 3 then break end
			local parent = self:SafeToNumber(info.parentMapID)
			if not parent or parent <= 0 or parent > 1000000 or parent ~= math.floor(parent) then break end
			id = parent
		end
		mapCache[original] = result or false
		return result
	end
	local current = Area(Read(self.API.GetBestMapForUnit, "player"))
	local context = { mapID = current and current.mapID, name = current and current.name,
		playerLevel = Level(Read(self.API.UnitLevel, "player")), areas = {} }
	local active = {}
	for _, member in ipairs(session.members or {}) do
		for id in pairs(member.entries or {}) do active[id] = true end
	end
	local selected = self:GetOption("compareQuestArea")
	local selectedID = type(selected) == "string" and selected:match("^map:(%d+)$")
	local selectedArea = selectedID and Area(tonumber(selectedID))
	if selectedArea then context.areas[selectedArea.mapID] = selectedArea.name end
	for _, id in ipairs(ids or {}) do
		local snapshot = self.GetQuestSnapshot and self:GetQuestSnapshot(id)
		local info = metadata and metadata[id]
		local level = Level(Read(self.API.GetQuestDifficultyLevel, id))
			or Level(snapshot and snapshot.questLevel) or Level(info and info.questLevel)
		local recommended = Boolean(Read(self.API.GetQuestGroupRecommended, id))
		if recommended == nil then recommended = Boolean(snapshot and snapshot.questGroupRecommended) end
		if recommended == nil then recommended = Boolean(info and info.questGroupRecommended) end
		if recommended ~= nil then groupRecommendations[id] = recommended
		else recommended = groupRecommendations[id] end
		local color
		if level then
			if palette[level] == nil then
				local native = Read(self.API.GetQuestDifficultyColor, level)
				local r, g, b
				if self:CanAccessTable(native) then
					r, g, b = self:SafeToNumber(native.r), self:SafeToNumber(native.g), self:SafeToNumber(native.b)
				end
				palette[level] = r and g and b and r >= 0 and r <= 1 and g >= 0 and g <= 1 and b >= 0 and b <= 1
					and { r = r, g = g, b = b } or false
			end
			color = palette[level] or nil
		end
		local area = Area(info and info.questAreaMapID) or Area(Read(self.API.GetQuestNextWaypointMapID, id))
		if area and active[id] then context.areas[area.mapID] = area.name end
		presentation[id] = { questLevel = level, questDifficultyColor = color, questGroupRecommended = recommended,
			questAreaMapID = area and area.mapID, questAreaName = area and area.name }
	end
	if self.partyQuestCompareSession ~= session then return end
	session.questPresentation = presentation
	session.questAreaContext = context
end

-- These readers consume only prepared snapshots. Missing history and a list of
-- satisfied database requirements never certify that Blizzard will accept a
-- quest for a character.
function QuestTogether:GetPartyQuestCachedShareRequirements(member, questId)
	local session, now = self.partyQuestCompareSession, self:GetPartyQuestCompareTime()
	local chains = session and session.chains
	if not chains or chains.retired or chains.profile ~= (self.db and self.db.profile) then return nil end
	local result = chains and chains.shareRequirements and chains.shareRequirements[questId]
	result = result and result[member.name]
	local certificate = result and result.certificate
	if not certificate or certificate.member ~= member or certificate.entries ~= member.entries
		or certificate.state ~= member.state or certificate.historyGeneration ~= (member.historyGeneration or 0)
		or certificate.snapshotSampledAt ~= member.sampledAt
		or certificate.provider ~= self.questChainProviderSnapshot
		or (certificate.provider and (certificate.providerGeneration ~= certificate.provider.generation
			or certificate.providerRevision ~= certificate.provider.revision))
		or now < certificate.sampledAt or now >= certificate.expiresAt then return nil end
	for id, evidence in pairs(certificate.histories) do
		if (member.questHistory and member.questHistory[id] or false) ~= evidence then return nil end
	end
	return result
end

function QuestTogether:GetPartyQuestEligibilityStatus(member, questId, status)
	if status ~= "Missing" and status ~= "Absent" then return status end
	local requirements = self:GetPartyQuestCachedShareRequirements(member, questId)
	if requirements and requirements.state == "blocked" and requirements.permanentlyBlocked then return "Unavailable" end
	return status
end

function QuestTogether:GetPartyQuestMemberShareReadiness(member, questId)
	local result = { name = member.name, isLocal = member.isLocal == true, state = "unknown", requirementState = "unknown" }
	local entry = member.entries and member.entries[questId]
	local now = self:GetPartyQuestCompareTime()
	local snapshotFresh = member.sampledAt and now >= member.sampledAt and now < member.sampledAt + SHARE_EVIDENCE_LIFETIME
	local history = member.questHistory and member.questHistory[questId]
	local fresh = history and now >= history.sampledAt and now < history.sampledAt + SHARE_EVIDENCE_LIFETIME
	local session = self.partyQuestCompareSession
	local interested = session and session.historyInterests and session.historyInterests[questId]
	local failed = member.historyFailures and member.historyFailures[questId]
	if member.state == "ready" then
		if entry and snapshotFresh then result.state = entry.isComplete and "ready" or "have"
		elseif fresh and history.status == "active" then result.state = "have"
		elseif fresh and history.status == "completed" then result.state = "completed"
		elseif fresh and (history.status == "incomplete" or history.status == "repeatable") then result.state = "missing"
		elseif not entry and not fresh and interested and not failed and (member.supportsQuestHistory
			or (member.isLocal and type(self.API.GetCharacterQuestHistoryStatus) == "function")) then result.state = "checking" end
	elseif member.state == "loading" and (member.requestId or member.refreshToken or member.isLocal) then result.state = "checking" end
	local requirements = self:GetPartyQuestCachedShareRequirements(member, questId)
	if requirements then
		result.requirements, result.requirementState = requirements, requirements.state
		if requirements.state == "blocked" and result.state ~= "have" and result.state ~= "ready"
			and result.state ~= "completed" then result.state = "blocked" end
	end
	result.canAttempt = result.state ~= "have" and result.state ~= "ready"
		and result.state ~= "completed" and result.state ~= "blocked"
	return result
end

function QuestTogether:GetPartyQuestShareReadiness(questId, action, target)
	local session = self.partyQuestCompareSession
	local result = { action = action, state = "unknown", disabled = false, recipients = {}, byName = {},
		counts = { have = 0, ready = 0, completed = 0, blocked = 0, checking = 0, unknown = 0, missing = 0 } }
	if not session then return result end
	for _, member in ipairs(session.members) do
		result.byName[member.name] = self:GetPartyQuestMemberShareReadiness(member, questId)
	end
	local seen, possible = {}, 0
	local function Add(name)
		if seen[name] then return end
		seen[name] = true
		local member = result.byName[name] or { name = name, state = "unknown", requirementState = "unknown", canAttempt = true }
		result.byName[name] = member
		result.recipients[#result.recipients + 1] = member
		result.counts[member.state] = result.counts[member.state] + 1
		if member.canAttempt then possible = possible + 1 end
	end
	if action == "request" then
		Add(session.playerName)
	else
		-- Native sharing is partywide even in a two-column target comparison.
		-- An unrepresented or unavailable party member remains a possible recipient.
		for _, member in ipairs(session.members) do
			if not member.isLocal and self:IsGroupedSender(member.name) then Add(member.name) end
		end
		for _, name in ipairs(self.partyMemberOrder or {}) do
			if name ~= session.playerName and self:IsGroupedSender(name) then Add(name) end
		end
		local remaining = {}
		for name in pairs(self.partyMembers or {}) do
			if name ~= session.playerName and self:IsGroupedSender(name) and not seen[name] then remaining[#remaining + 1] = name end
		end
		table.sort(remaining)
		for _, name in ipairs(remaining) do Add(name) end
	end
	result.disabled = #result.recipients > 0 and possible == 0
	if result.disabled then
		result.state = "blocked"
		local recipient = #result.recipients == 1 and result.recipients[1]
		result.reason = recipient and (recipient.state == "blocked" and "requirements" or recipient.state) or "all_unavailable"
	elseif result.counts.checking > 0 then
		result.state = "checking"
		if possible == result.counts.checking then result.disabled, result.reason = true, "checking" end
	elseif result.counts.unknown > 0 then result.state = "unknown"
	else result.state = "possible" end
	return result
end

-- Revalidate at activation, including delayed request dispatch and owner
-- confirmation. No preflight result is permission to bypass native sharing.
function QuestTogether:IsPartyQuestShareRecipientBlocked(member, questId, refreshLocal)
	if not member then return false end
	if refreshLocal and member.isLocal then
		local status = self:ReadCharacterQuestHistoryStatus(questId)
		if member.state == "ready" and not member.entries[questId] then
			member.questHistory = member.questHistory or {}
			member.questHistory[questId] = { status = status, sampledAt = self:GetPartyQuestCompareTime() }
		end
		if status == "active" or status == "completed" then return true, status end
	end
	if self.RefreshPartyQuestShareRequirements then self:RefreshPartyQuestShareRequirements(member, questId, refreshLocal) end
	local readiness = self:GetPartyQuestMemberShareReadiness(member, questId)
	return not readiness.canAttempt, readiness.state
end

-- Absence is evidence only after the complete snapshot arrives. Partial lists,
-- timeouts and restricted local reads must never become a false "Missing".
function QuestTogether:BuildPartyQuestDiffRows()
	local session = self.partyQuestCompareSession
	if not session then
		return {}
	end
	local own = session.byName[session.playerName]
	local targetCanShare = session.mode ~= "target"
		or (self:IsGroupedSender(session.targetName) and not self:IsIgnoredPlayerName(session.targetName))
	local union, rows = {}, {}
	for _, member in ipairs(session.members) do
		for id, entry in pairs(member.entries) do
			if not union[id] or member.isLocal then
				union[id] = entry
			end
		end
	end
	for id, entry in pairs(union) do
		local localTitle = self:GetLocalizedQuestTitle(id)
		-- Keep the certified sender snapshot unchanged. Only the derived display
		-- title is plain text, including while local quest data is still loading.
		local title = self:NormalizeQuestDisplayTitleText(localTitle or entry.questTitle)
		local row = {
			rowId = "quest:" .. id,
			selectable = true,
			questId = id,
			title = title ~= "" and title or (L("Quest ") .. id),
			needsLocalTitle = not localTitle,
			cells = {},
			missing = 0,
		}
		local presentation = session.questPresentation and session.questPresentation[id]
		row.questLevel = presentation and presentation.questLevel
		row.questGroupRecommended = presentation and presentation.questGroupRecommended
		row.questDifficultyColor = presentation and presentation.questDifficultyColor
		row.questAreaMapID = presentation and presentation.questAreaMapID
		row.questAreaName = presentation and presentation.questAreaName
		for i, member in ipairs(session.members) do
			local quest = not member.stale and member.entries[id]
			row.cells[i] = quest and (quest.isComplete and "Ready" or "Have")
				or self:GetPartyQuestEligibilityStatus(member, id, self:GetPartyQuestAbsenceState(member, id))
			if row.cells[i] == "Missing" or row.cells[i] == "Absent" or row.cells[i] == "Unavailable" then
				row.missing = row.missing + 1
			end
		end
		if not own.stale and own.entries[id] then
			local recipients = #session.members > 1
			if row.missing > 0 or recipients then
				if own.entries[id].isPushable == true then
					row.action = "share"
				elseif own.entries[id].isPushable == false then
					row.hint = L("Not shareable")
				else
					row.hint = L("Shareability unknown")
				end
			end
		elseif own.state == "ready" then
			local unknown = false
			for _, member in ipairs(session.members) do
				if member.state ~= "ready" or (member.entries[id] and member.entries[id].isPushable == nil) then
					unknown = true
				end
			end
			row.hint = unknown and L("Shareability unknown") or L("Not shareable")
			for _, member in ipairs(session.members) do
				if member.state == "ready" and member.entries[id] and member.entries[id].isPushable == true then
					row.hint = L("Owner needs an update")
					if member.supportsShareRequests then
						row.action, row.owner, row.hint = "request", member.name, nil
						break
					end
				end
			end
		end
		if not targetCanShare and (row.action or row.hint) then
			row.action, row.owner, row.hint = nil, nil, L("Join a party together to share quests.")
		end
		if self.GetPartyQuestShareReadiness then
			row.shareReadiness = self:GetPartyQuestShareReadiness(id, own.entries[id] and "share" or "request", row.owner)
		end
		rows[#rows + 1] = row
	end
	return self:FilterPartyQuestCompareRows(rows)
end

function QuestTogether:OpenPartyQuestJournal(questId)
	local session = self.partyQuestCompareSession
	local own = session and session.byName[session.playerName]
	if self:IsWorkBlocked("foreign_frame_mutation") or not own or not own.entries[questId] then
		return false
	end
	-- The shared journal adapter rechecks native ownership before opening.
	return self:OpenQuestJournalFromChatLog(questId)
end

function QuestTogether:SharePartyDiffQuest(questId)
	local session = self.partyQuestCompareSession
	if
		session
		and session.mode == "target"
		and (not self:IsGroupedSender(session.targetName) or self:IsIgnoredPlayerName(session.targetName))
	then
		session.message = L("Join a party together to share quests.")
		self:QueuePartyQuestCompareRender()
		return false
	end
	if session then
		for _, member in ipairs(session.members) do
			if not member.isLocal and self.RefreshPartyQuestShareRequirements then
				self:RefreshPartyQuestShareRequirements(member, questId)
			end
		end
		if self:GetPartyQuestShareReadiness(questId, "share").disabled then
			self:QueuePartyQuestCompareRender()
			return false
		end
	end
	local index, reason = self:GetQuestShareAvailability(questId)
	local ok = index and self.API.PushQuestToParty(index) == true
	if session then
		session.message = ok and L("Share attempted. WoW checks each player's eligibility.")
			or reason
			or L("Unable to share that quest.")
	end
	self:QueuePartyQuestCompareRender()
	return ok == true
end

function QuestTogether:GetPartyQuestShareState()
	if not self.partyQuestShareState then
		self.partyQuestShareState = {
			incoming = {},
			outgoing = {},
			recent = {},
			peers = {},
			outgoingCooldowns = {},
			sequence = 0,
		}
	end
	return self.partyQuestShareState
end

function QuestTogether:SendPartyQuestShareMessage(target, questId, requestId, status, reasonCode)
	local route = self:GetGroupAnnouncementDistribution()
	if not route or not self:IsGroupedSender(target) or self:IsIgnoredPlayerName(target) then
		return false
	end
	local record = { requestId = requestId, targetName = target, questID = questId, status = status,
		reasonCode = status == "unavailable" and reasonCode or nil }
	local routes = { { distribution = "WHISPER", target = target, requiresGroup = true } }
	if status ~= "request" then
		return self:Respond("QSHR", record, routes, { expires = self.API.GetTime() + SHARE_LIFETIME })
	end
	local state, db = rawget(self, "partyQuestShareState"), rawget(self, "db")
	local request, profile = state and state.outgoing[requestId], db and db.profile
	local function Current()
		local currentDB, now = rawget(self, "db"), self.API.GetTime()
		return request ~= nil
			and rawget(self, "partyQuestShareState") == state
			and state.outgoing[requestId] == request
			and request.target == target
			and request.questId == questId
			and (request.status == "request" or request.status == "pending")
			and (currentDB and currentDB.profile) == profile
			and now < request.expires
			and self.isEnabled
			and not self:IsWorkBlocked("quest_share")
			and self:IsGroupedSender(target)
			and not self:IsIgnoredPlayerName(target)
	end
	return self:Request("QSHR", record, routes, {
		owner = request,
		expires = request and request.expires or self.API.GetTime() + SHARE_LIFETIME,
		responseCurrent = Current,
		isCurrent = function()
			if not Current() or request.status ~= "request" then
				return false
			end
			-- Only confirmed absence authorizes a delayed share request.
			local owns = self.API.IsOnQuest and self.API.IsOnQuest(questId)
			local session = self.partyQuestCompareSession
			local own = session and session.byName[session.playerName]
			return self:CanAccessValue(owns) and owns == false
				and self:ReadCharacterQuestHistoryStatus(questId) ~= "completed"
				and not self:IsPartyQuestShareRecipientBlocked(own, questId, true)
		end,
		onResponse = function(data, sender, context)
			return self:HandlePartyQuestShareMessage(data, sender, context)
		end,
		onComplete = function(sent)
			if not sent and state and state.outgoing[requestId] == request then
				state.outgoing[requestId] = nil
				self:CancelCommRequest(requestId, "cancelled")
				self:QueuePartyQuestCompareRender()
			end
		end,
	})
end

function QuestTogether:GetPartyQuestShareRequestCooldown(target)
	local state = self.partyQuestShareState
	local expires = state and state.outgoingCooldowns and state.outgoingCooldowns[target]
	return expires and math.max(0, expires - self.API.GetTime()) or 0
end

function QuestTogether:RequestPartyQuestShare(questId, target)
	if
		not self.isEnabled
		or not self:IsGroupedSender(target)
		or self:IsIgnoredPlayerName(target)
		or self:IsWorkBlocked("quest_share")
	then
		return false
	end
	if self:GetPartyQuestShareRequestCooldown(target) > 0 then
		if self.partyQuestCompareSession then
			self.partyQuestCompareSession.message = L("Please wait before requesting another quest from this player.")
		end
		self:QueuePartyQuestCompareRender()
		return false
	end
	-- The focused-player menu can select any owner, including one hidden by
	-- the list filters. Eligibility belongs to that member's certified data.
	local session = self.partyQuestCompareSession
	local own = session and session.byName[session.playerName]
	local member = session and session.byName[target]
	local quest = member and member.entries[questId]
	if not own or own.state ~= "ready" or own.entries[questId]
		or not member or member.isLocal or member.state ~= "ready" or not member.supportsShareRequests
		or not quest or quest.isPushable ~= true then
		return false
	end
	-- Re-read local ownership: the user may already have accepted this quest.
	local entries = self:BuildQuestCompareEntries()
	if not entries then return false end
	local currentEntries = EntryMap(self, entries)
	if currentEntries[questId] then self:QueuePartyQuestCompareRender(); return false end
	self:SetPartyQuestMemberSnapshot(own, currentEntries, nil, self:GetPartyQuestCompareTime())
	if self:ReadCharacterQuestHistoryStatus(questId) == "completed" then
		if self.partyQuestCompareSession then
			self.partyQuestCompareSession.message = L("You have already completed this quest.")
		end
		self:QueuePartyQuestCompareRender()
		return false
	end
	if self:IsPartyQuestShareRecipientBlocked(own, questId, true) then
		self:QueuePartyQuestCompareRender()
		return false
	end
	local state, now = self:GetPartyQuestShareState(), self.API.GetTime()
	local count = 0
	for key, request in pairs(state.outgoing) do
		if
			now >= request.expires
			or (request.questId == questId and request.status ~= "request" and request.status ~= "pending")
		then
			state.outgoing[key] = nil
			self:CancelCommRequest(key, "expired")
		else
			count = count + 1
			if request.questId == questId then
				-- The selected player may have changed since the request began.
				-- Refresh the same waiting state that disables the row action.
				self:QueuePartyQuestCompareRender()
				return false
			end
		end
	end
	if count >= 20 then
		return false
	end
	local id = self:BuildChannelRequestId("share")
	local request = { target = target, questId = questId, expires = now + SHARE_LIFETIME, status = "request" }
	state.outgoing[id] = request
	if not self:SendPartyQuestShareMessage(target, questId, id, "request") then
		state.outgoing[id] = nil
		if self.partyQuestCompareSession then
			self.partyQuestCompareSession.message = L("Could not send the share request. Try again.")
		end
		self:QueuePartyQuestCompareRender()
		return false
	end
	if self.partyQuestCompareSession then
		self.partyQuestCompareSession.message = nil
	end
	local cooldownExpires = now + SHARE_COOLDOWN
	state.outgoingCooldowns[target] = cooldownExpires
	-- Only update our UI at expiry. Never retry or delay a sharing action.
	self.API.Delay(SHARE_COOLDOWN, function()
		if self.partyQuestShareState == state and state.outgoingCooldowns[target] == cooldownExpires then
			state.outgoingCooldowns[target] = nil
			self:QueuePartyQuestCompareRender()
		end
	end)
	self.API.Delay(SHARE_LIFETIME, function()
		if self.partyQuestShareState ~= state or state.outgoing[id] ~= request then
			return
		end
		if request.status == "request" or request.status == "pending" then
			request.status = "expired"
		end
		self:CancelCommRequest(id, "expired")
		self:QueuePartyQuestCompareRender()
	end)
	self:QueuePartyQuestCompareRender()
	return true
end

function QuestTogether:GetPartyQuestShareFailureText(code)
	if code == "restricted" then
		return L("The other player cannot share quests while restricted.")
	elseif code == "unsupported" then
		return L("The other player's client does not support quest sharing.")
	elseif code == "group" then
		return L("Join a party together to share quests.")
	elseif code == "not_owned" then
		return L("The other player no longer has this quest.")
	elseif code == "not_shareable" then
		return L("This quest cannot be shared.")
	elseif code == "unknown" then
		return L("Quest shareability is unavailable.")
	elseif code == "busy" then
		return L("The other player has too many share requests. Try again shortly.")
	end
end

function QuestTogether:GetPartyQuestShareStatus(questId)
	local state = self.partyQuestShareState
	local session = self.partyQuestCompareSession
	for _, request in pairs(state and state.outgoing or {}) do
		if request.questId == questId then
			local pending = request.status == "request" or request.status == "pending"
			local waiting = pending and self.API.GetTime() < request.expires
			if waiting and session and session.mode == "target" and request.target ~= session.targetName then
				-- A pending request blocks this quest for every target. Keep that
				-- owner visible without attributing their later result to this player.
				return L("Waiting for ") .. request.target, true
			end
			if
				not session
				or session.mode ~= "target"
				or (request.target == session.targetName and self:IsGroupedSender(session.targetName))
			then
				if request.status == "unavailable" then
					local explanation = self:GetPartyQuestShareFailureText(request.reasonCode)
					if explanation then
						return explanation, false
					end
				end
				return L(STATUS_TEXT[pending and not waiting and "expired" or request.status]), waiting
			end
		end
	end
end

function QuestTogether:HandlePartyQuestShareMessage(data, sender, context)
	local route = type(context) == "table" and context.distribution or context
	if
		not self.isEnabled
		or (not GROUP_ROUTES[route] and route ~= "WHISPER")
		or not self:IsGroupedSender(sender)
		or sender == PlayerName(self)
		or self:IsIgnoredPlayerName(sender)
		or type(data) ~= "table"
	then
		return false
	end
	local requestId, target, status = data.requestId, self:NormalizeMemberName(data.targetName), data.status
	local questId = self:SafeToNumber(data.questID)
	if
		not questId
		or questId <= 0
		or questId > 2147483647
		or questId ~= math.floor(questId)
		or not target
		or type(requestId) ~= "string"
		or #requestId > 80
		or not requestId:match("^[%w%-]+$")
		or not SHARE_STATUS[status]
	then
		return false
	end
	self:RecordQTPlayerPresence(sender, true)
	if target ~= PlayerName(self) then
		return false
	end
	local state, now = self:GetPartyQuestShareState(), self.API.GetTime()
	if status ~= "request" then
		local request = state.outgoing[requestId]
		if
			not request
			or request.target ~= sender
			or request.questId ~= questId
			or now >= request.expires
			or (request.status ~= "request" and request.status ~= "pending")
		then
			return false
		end
		request.status = status
		request.reasonCode = status == "unavailable" and data.reasonCode or nil
		if status ~= "pending" then
			self:CancelCommRequest(requestId, "complete")
		end
		self:QueuePartyQuestCompareRender()
		return true
	end
	local key = sender .. ":" .. requestId
	local recentCount, pendingCount = 0, 0
	for name, expiry in pairs(state.peers) do
		if expiry <= now then
			state.peers[name] = nil
		end
	end
	for id, expiry in pairs(state.recent) do
		if expiry <= now then
			state.recent[id] = nil
		else
			recentCount = recentCount + 1
		end
	end
	for _ in pairs(state.incoming) do
		pendingCount = pendingCount + 1
	end
	if state.recent[key] then
		return false
	end
	-- Remember rejected requests too: replaying them must not become a later
	-- approval. Bounds and rate limits reject new requests with a terminal reply.
	if recentCount < 128 then
		state.recent[key] = now + 120
	end
	if recentCount >= 128 or pendingCount >= 10 or (state.peers[sender] or 0) > now then
		self:SendPartyQuestShareMessage(sender, questId, requestId, "unavailable", "busy")
		return false
	end
	state.peers[sender] = now + SHARE_COOLDOWN
	if self:GetOption("allowIncomingShareRequests") == false then
		self:SendPartyQuestShareMessage(sender, questId, requestId, "declined")
		return false
	end
	local index, _, reasonCode = self:GetQuestShareAvailability(questId)
	if not index then
		self:SendPartyQuestShareMessage(sender, questId, requestId, "unavailable", reasonCode)
		return false
	end
	state.sequence = state.sequence + 1
	local request = {
		key = key,
		sender = sender,
		questId = questId,
		requestId = requestId,
		expires = now + SHARE_LIFETIME,
		order = state.sequence,
	}
	state.incoming[key] = request
	if self:GetOption("autoAcceptPartyShareRequests") == true then
		-- This is a single attempt, never a delayed/retried share after restrictions.
		if self:ConfirmPartyQuestShare(request, false, true) then
			return true
		end
		if state.incoming[key] ~= request then
			return false
		end
	end
	self:SendPartyQuestShareMessage(sender, questId, requestId, "pending")
	self.API.Delay(SHARE_LIFETIME, function()
		if self.partyQuestShareState == state and state.incoming[key] == request then
			self:FinishPartyQuestShare(request, "expired")
		end
	end)
	self:QueuePartyQuestSharePrompt()
	return true
end

function QuestTogether:GetNextPartyQuestShareRequest()
	local state, nextRequest = self.partyQuestShareState, nil
	for _, request in pairs(state and state.incoming or {}) do
		if
			self.API.GetTime() < request.expires
			and self:IsGroupedSender(request.sender)
			and not self:IsIgnoredPlayerName(request.sender)
			and (not nextRequest or request.order < nextRequest.order)
		then
			nextRequest = request
		end
	end
	return nextRequest
end

function QuestTogether:FinishPartyQuestShare(request, status, reasonCode)
	local state = self.partyQuestShareState
	if not state or state.incoming[request.key] ~= request then
		return false
	end
	state.incoming[request.key] = nil
	self:SendPartyQuestShareMessage(request.sender, request.questId, request.requestId, status, reasonCode)
	self:QueuePartyQuestSharePrompt()
	return true
end

function QuestTogether:ConfirmPartyQuestShare(request, alwaysAllow, automatic)
	if self:GetOption("allowIncomingShareRequests") == false then
		if request then self:FinishPartyQuestShare(request, "declined") end; return false
	end
	local state = self.partyQuestShareState
	if not request or not state or state.incoming[request.key] ~= request then
		return false
	end
	if
		not self.isEnabled
		or self.API.GetTime() >= request.expires
		or not self:IsGroupedSender(request.sender)
		or self:IsIgnoredPlayerName(request.sender)
	then
		self:FinishPartyQuestShare(request, "expired")
		return false
	end
	local session = self.partyQuestCompareSession
	local recipient = session and session.byName[request.sender]
		or (self.GetPartyQuestSyncMember and self:GetPartyQuestSyncMember(request.sender))
	if self:IsPartyQuestShareRecipientBlocked(recipient, request.questId) then
		self:FinishPartyQuestShare(request, "unavailable")
		return false
	end
	local index, _, reasonCode = self:GetQuestShareAvailability(request.questId)
	if not index then
		self:FinishPartyQuestShare(request, "unavailable", reasonCode)
		return false
	end
	if not automatic and alwaysAllow == true then
		self:SetOption("autoAcceptPartyShareRequests", true)
	end
	if self.API.PushQuestToParty(index) ~= true then
		if not automatic then
			self:FinishPartyQuestShare(request, "unavailable")
		end
		return false
	end
	self:FinishPartyQuestShare(request, "sent")
	return true
end
