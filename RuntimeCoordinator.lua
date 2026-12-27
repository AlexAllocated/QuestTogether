-- One addon-owned periodic lifetime; individual feature stores do not own the clock.
local QT = _G.QuestTogether
local UPDATE_INTERVAL = 0.2
-- One owner for periodic publication. Share this tick's addon-owned location
-- sample with nearby streams; never retain it across frames or privacy changes.
function QT:UpdatePlayerCommunications()
	local reception = self.groupReception
	if reception and reception.retryAt and self.API.GetTime() >= reception.retryAt then self:CheckGroupReception() end
	if self.partyRosterRetryAt then self:RecoverPartyRoster() end
	self:UpdatePlayerDetailsInterests()
	self:UpdatePartyQuestSync()
	if rawget(self, "diagnosticSession") then self:TickDiagnosticSession() end
	self:UpdatePartyQuestCompareFreshness()
	if self.questChainProviderState then self:UpdateNativeQuestLineWait() end
	self:UpdateQuestFocusWindow()
	self:UpdatePartyQuestProgress()
	if self.UpdatePartyQuestCompletion then self:UpdatePartyQuestCompletion() end
	self:UpdatePlayerPhaseObservations()
	if self.UpdateQTPlayerPresence then
		self:UpdateQTPlayerPresence()
	end
	local sample
	if rawget(self, "geographicCommsState") then
		sample = self:UpdateGeographicComms()
	else
		self:BroadcastPlayerLocation()
	end
	self:UpdateNearbyStreams(sample)
end

-- Keep camera transforms responsive and paced observations ordered, but resume
-- the remaining owners next frame once the shared callback has used its slice.
local FRAME_UPDATES = {
	"UpdateCommunicationRuntime", "RefreshWorldMapOverlayGeometry",
	"RetireUnavailablePartyMapPins", "RefreshMinimapLocationGeometry",
	"UpdatePlayerLocationHover", "RefreshPartyQuestFocusIndicatorGeometry",
}
local PACED_UPDATES = {
	"UpdateAnnouncementChannelOrder", "UpdateQTAudio", "UpdateAutoThanks",
	"UpdateQuestStarterItems", "UpdatePartyNavigation", "UpdatePartyQuestFocusIndicators",
	"RefreshQuestTogetherMapControl", "RefreshPartyWaypointPins", "UpdatePlayerCommunications",
	"PrunePlayerLocations", "RefreshPlayerLocationPins", "RefreshPartyMapPins",
	"UpdatePartyMapHover", "UpdatePlayerTooltipBadge", "UpdateChatLogPlayerTooltip",
}
local OPTIONAL_UPDATES = { RetireUnavailablePartyMapPins = true, RefreshPartyMapPins = true, UpdatePartyMapHover = true }
local FRAME_BUDGET_MS = 2

function QT:GetRuntimeCoordinatorMetrics()
	local state = rawget(self, "runtimeCoordinatorState")
	return state and state.metrics or {}
end

function QT:CreateRuntimeCoordinatorFrame()
	return CreateFrame("Frame")
end

function QT:InitializeRuntimeCoordinator()
	if not self.isEnabled or not self.hasLoggedIn then
		return false
	end
	self:InitializeDeveloperAnnouncements()
	local state = { elapsed = 0, nextStep = 1, metrics = {} }
	self.runtimeCoordinatorState = state
	local frame = rawget(self, "runtimeCoordinatorFrame")
	if not frame then
		frame = self:CreateRuntimeCoordinatorFrame()
		self.runtimeCoordinatorFrame = frame
	end
	if not self.LibChev.CanMutateOwnedRegion(frame) then
		return false
	end
	frame:SetScript("OnUpdate", function(_, delta)
		if rawget(self, "runtimeCoordinatorState") ~= state or not self.isEnabled then return end
		if state.activeStep then
			state.metrics.interruptedStep = state.activeStep
			state.metrics.interruptions = (state.metrics.interruptions or 0) + 1
			state.activeStep = nil
		end
		local elapsed = self:SafeToNumber(delta) or 0
		local session = rawget(self, "diagnosticSession")
		if session and session.sample and session.phase == "running" then
			local sample = session.sample
			sample.frames, sample.max = sample.frames + 1, math.max(sample.max, elapsed)
			if elapsed >= .05 then sample.slow = sample.slow + 1 end
		end
		if elapsed >= 0 and elapsed <= 1000 then state.elapsed = math.min(UPDATE_INTERVAL, state.elapsed + elapsed) end
		local profile = self.API.ProfileMilliseconds
		local started = profile and profile()
		for _ = 1, #FRAME_UPDATES + #PACED_UPDATES do
			if rawget(self, "runtimeCoordinatorState") ~= state or not self.isEnabled then return end
			local updates = state.paced and PACED_UPDATES or FRAME_UPDATES
			local name = updates[state.nextStep]
			local before = started and profile()
			state.nextStep = state.nextStep + 1
			local complete = false
			if state.nextStep > #updates then
				state.nextStep = 1
				if not state.paced and state.elapsed >= UPDATE_INTERVAL then
					state.paced, state.elapsed = true, 0
				else
					state.paced, complete = nil, true
				end
			end
			state.activeStep = name
			if not OPTIONAL_UPDATES[name] or self[name] then self[name](self) end
			state.activeStep = nil
			if rawget(self, "runtimeCoordinatorState") ~= state or not self.isEnabled then return end
			local finished = started and profile()
			if before and finished then
				local duration = math.max(0, finished - before)
				if session and session.sample and session.phase == "running" then
					local timings = session.sample.steps
					timings[name] = math.max(timings[name] or 0, duration)
				end
				if duration > (state.metrics.maxStepMilliseconds or 0) then
					state.metrics.maxStepMilliseconds, state.metrics.slowestStep = duration, name
				end
			end
			if finished then
				state.metrics.maxFrameMilliseconds = math.max(state.metrics.maxFrameMilliseconds or 0, finished - started)
			end
			if complete then return end
			if finished and (finished < started or finished - started >= FRAME_BUDGET_MS) then
				state.metrics.budgetYields = (state.metrics.budgetYields or 0) + 1
				return
			end
		end
	end)
	-- First update uses the same paced path as recovery and movement.
	return true
end

function QT:ResetRuntimeCoordinator()
	self:ResetAutoThanks()
	if self.HidePartyMapPins then self:HidePartyMapPins() end
	self:HideQuestTogetherMapControl()
	self:ResetPartyNavigation()
	self:ResetPartyQuestFocusIndicators()
	self:ResetQuestFocusWindow()
	self:ResetPartyQuestSync()
	self.questFocusEditing, self.questFocusEditBaseline = nil, nil
	self:ResetPartyQuestProgress()
	self:HideChatLogPlayerTooltip()
	self:HidePlayerTooltipBadge()
	self.runtimeCoordinatorState = nil
	self:ResetNearbyStreams()
	self:ResetPlayerPhases()
	local frame = rawget(self, "runtimeCoordinatorFrame")
	if frame and self.LibChev.CanMutateOwnedRegion(frame) then
		frame:SetScript("OnUpdate", nil)
	end
	if self.HidePlayerLocationPins then
		self:HidePlayerLocationPins()
	end
end
