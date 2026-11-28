-- Exercise nameplate events through the real resolver, scheduler and presenter.
-- All API replacements and UI stand-ins are QuestTogether-owned fixtures.
local QT = _G.QuestTogether
local function Equal(actual, expected, message)
	assert(actual == expected, (message or "values differ") .. ": " .. tostring(actual) .. " ~= " .. tostring(expected))
end
local function WithPlate(fn)
	-- Each invocation models a separate UI lifetime, including looped cases.
	-- Preserve the real scheduler/reset path; never inherit blocked work from
	-- the previous fixture's private clock.
	QT:ResetRuntimeWorkStateStore()
	local state = {
		guid = "Creature-0-0-0-0-12345-0000000000", combat = true,
		present = true, shown = true, fillReady = true, tooltipReady = true,
		reads = 0, callbacks = {}, now = 0, sequence = 0, creations = 0, presentationMutations = 0, unsafeMutationAttempts = 0,
		unsafeReadAttempts = 0,
	}
	local function Region(parent, shown)
		local region = { parent = parent, shown = shown == true }
		function region:IsForbidden()
			return self.forbidden == true or (self.parent and self.parent:IsForbidden()) or false
		end
		function region:IsProtected()
			return self.protected == true or (self.parent and self.parent:IsProtected()) or false
		end
		function region:IsShown() return self.shown end
		function region:IsVisible()
			return self:IsShown() and (not self.parent or self.parent:IsVisible())
		end
		function region:GetParent() return self.parent end
		local function CheckMutation(self)
			local forbidden = self:IsForbidden()
			local restricted = self:IsProtected() and (state.combat or state.restriction)
			-- Preserve evidence even when a production error boundary catches the assertion.
			if forbidden or restricted then
				state.unsafeMutationAttempts = state.unsafeMutationAttempts + 1
			end
			assert(not forbidden, "forbidden visual mutated")
			assert(not restricted, "protected visual mutated while restricted")
		end
		function region:Show() CheckMutation(self); state.presentationMutations = state.presentationMutations + 1; self.shown = true end
		function region:Hide() CheckMutation(self); self.shown = false end
		function region:SetParent(newParent) CheckMutation(self); self.parent = newParent end
		function region:GetFrameStrata() return "LOW" end
		function region:GetFrameLevel() return 1 end
		for _, method in ipairs({ "ClearAllPoints", "SetPoint", "SetSize", "SetAllPoints", "SetVertexColor", "SetColorTexture", "SetAlpha", "SetFrameStrata", "SetFrameLevel", "SetTexture", "SetTexCoord", "SetAtlas", "SetBlendMode" }) do
			region[method] = function(self)
				CheckMutation(self)
				state.presentationMutations = state.presentationMutations + 1
			end
		end
		function region:CreateTexture(_, _, _, subLevel)
			CheckMutation(self)
			state.presentationMutations = state.presentationMutations + 1
			local texture = Region(self, true)
			if self == state.healthBar then
				if subLevel == 1 then state.highlight = texture else state.fill = texture end
			end
			return texture
		end
		return region
	end
	local plate = Region(nil, true)
	function plate:IsShown() return state.shown end
	local frame = Region(plate, true)
	function frame:IsProtected() return state.protected == true or self.parent:IsProtected() end
	frame.unit = "nameplate1"
	local healthBar = Region(frame, true)
	local liveFill = Region(healthBar, true)
	function liveFill:IsShown() return state.fillReady end
	function healthBar:GetStatusBarTexture() return liveFill end
	function healthBar:GetAlpha() return 1 end
	frame.healthBar, plate.UnitFrame = healthBar, frame
	state.frame, state.plate, state.healthBar = frame, plate, healthBar
	local icon, fill, highlight = Region(frame), Region(healthBar), Region(healthBar)
	icon.Icon = Region(icon, true)
	state.icon, state.fill, state.highlight = icon, fill, highlight
	local function SortCallbacks()
		table.sort(state.callbacks, function(a, b)
			return a.at < b.at or (a.at == b.at and a.sequence < b.sequence)
		end)
	end
	state.step = function()
		SortCallbacks()
		local entry = table.remove(state.callbacks, 1)
		if entry then state.now = entry.at; entry.callback() end
	end
	state.advance = function(seconds)
		local deadline, count = state.now + seconds, 0
		SortCallbacks()
		while state.callbacks[1] and state.callbacks[1].at <= deadline do
			count = count + 1
			assert(count < 100, "nameplate callbacks must not spin at the same deadline")
			state.step()
			SortCallbacks()
		end
		state.now = deadline
	end
	state.drain = function()
		local count = 0
		while #state.callbacks > 0 do
			count = count + 1
			assert(count < 40, "nameplate retries must be bounded")
			state.step()
		end
	end
	local canAccessTable = QT.CanAccessTable
	local wakeFrame = { SetScript = function(_, _, callback) state.onMapUpdate = callback end }
	local replacements = {
		deferredWorkWakeFrame = wakeFrame,
		deferredWorkWakeState = false,
		CreateDeferredWorkWakeFrame = function() return wakeFrame end,
		CanAccessTable = function(self, value)
			return value ~= state.inaccessible and canAccessTable(self, value)
		end,
		CreateNameplateQuestIconFrame = function(_, parent)
			Equal(parent, frame)
			if parent:IsProtected() and state.combat then
				state.unsafeMutationAttempts = state.unsafeMutationAttempts + 1
			end
			assert(not (parent:IsProtected() and state.combat), "protected parent used for first-time creation")
			state.creations = state.creations + 1
			state.icon = Region(parent)
			return state.icon
		end,
		API = {
			GetTime = function() return state.now end,
			GetNumQuestLogEntries = function() return 1 end,
			GetQuestLogInfo = function() return { questID = 123, title = "Wolf Hunt" } end,
			GetQuestLogIndexForQuestID = function() return 1 end,
			GetNumQuestLeaderBoards = function() return 1 end,
			GetQuestObjectiveInfo = function()
				return state.complete and "Wolf pelts: 8/8" or "Wolf pelts: 1/8", "item", state.complete == true, state.complete and 8 or 1, 8
			end,
			IsInRaid = function() return false end,
			GetNamePlateForUnit = function(token)
				Equal(token, "nameplate1")
				return state.present and plate or nil
			end,
			GetNamePlates = function() return state.present and { plate } or {} end,
			UnitGUID = function() return state.guid end,
			UnitExists = function() return state.present end,
			UnitIsPlayer = function() return false end,
			InCombatLockdown = function() return state.combat end,
			IsInInstance = function() return state.instance == true end,
			IsWorldMapVisible = function() return state.map == true end,
			Delay = function(seconds, callback)
				state.sequence = state.sequence + 1
				state.callbacks[#state.callbacks + 1] = { at = state.now + seconds, sequence = state.sequence, callback = callback }
			end,
			GetTooltipDataForUnit = function(token)
				Equal(token, "nameplate1")
				state.reads = state.reads + 1
				if not state.tooltipReady then return nil end
				if state.tooltipData then return state.tooltipData end
				return { lines = {
					{ type = "QuestTitle", leftText = "Wolf Hunt" },
					{ type = "QuestObjective", leftText = state.complete and "Wolf pelts: 8/8" or "Wolf pelts: 1/8" },
				} }
			end,
		},
		IsRuntimeRestrictionTypeActive = function(_, kind) return state.restriction == kind end,
		IsNameplateUnitTapDenied = function() return state.denied == true end,
		GetQuestieQuestObjectiveTooltipLines = function()
			if state.combat then state.unsafeReadAttempts = state.unsafeReadAttempts + 1 end
			assert(not state.combat, "combat discovery must not invoke Questie")
			return nil
		end,
		GetHiddenQuestObjectiveTooltipLines = function()
			if state.combat then state.unsafeReadAttempts = state.unsafeReadAttempts + 1 end
			assert(not state.combat, "combat discovery must not mutate a hidden tooltip")
			return nil
		end,
	}
	local originals = {}
	for key, value in pairs(replacements) do originals[key], QT[key] = QT[key], value end
	QT.isEnabled = true
	QT.db.profile.nameplateQuestIconEnabled = true
	QT.db.profile.nameplateQuestHealthColorEnabled = true
	QT:GetNameplateStateStore().textCache["Wolf Hunt"] = true
	QT:GetNameplateStateStore().iconByUnitFrame[frame] = icon
	QT:GetNameplateStateStore().healthOverlayByUnitFrame[frame] = { FillTexture = fill, Highlight = highlight }
	local ok, err = pcall(fn, state)
	for key in pairs(replacements) do QT[key] = originals[key] end
	assert(ok, err)
	Equal(state.unsafeMutationAttempts, 0, "unsafe visual mutation attempted")
	Equal(state.unsafeReadAttempts, 0, "a caught error concealed an unsafe tooltip read")
end
local function InaccessibleValue(state)
	local function Reject()
		state.unsafeReadAttempts = state.unsafeReadAttempts + 1
		error("inaccessible tooltip value read")
	end
	return setmetatable({}, { __index = Reject, __tostring = Reject })
end
local function Decorated(state)
	Equal(state.icon:IsVisible(), true, "quest icon missing or under a hidden parent")
	Equal(state.fill:IsVisible(), true, "quest tint missing or under a hidden parent")
	Equal(state.highlight:IsVisible(), true, "quest highlight missing or under a hidden parent")
end

local function Undecorated(state)
	Equal(state.icon:IsShown(), false, "completed mob regained its quest icon")
	Equal(state.fill:IsShown(), false, "completed mob regained its quest tint")
	Equal(state.highlight:IsShown(), false, "completed mob regained its quest highlight")
end

local function WithInstanceQuestCache(fn)
	WithPlate(function(state)
		state.combat, state.questLogReads = false, 0
		QT.API.GetNumQuestLogEntries = function()
			state.questLogReads = state.questLogReads + 1
			return 1
		end
		QT.API.GetQuestLogInfo = function(index)
			Equal(index, 1)
			return { questID = 123, questLogIndex = 1, title = "Wolf Hunt", isTask = false,
				isWorldQuest = false, isHeader = false, isHidden = false, isComplete = false,
				isOnMap = false, hasLocalPOI = false }
		end
		QT.API.GetQuestLogIndexByID = function(id) Equal(id, 123); return 1 end
		QT.API.GetNumQuestLeaderBoards = function(index) Equal(index, 1); return 1 end
		QT.API.GetQuestObjectiveInfo = function(id, index)
			Equal(id, 123); Equal(index, 1)
			return "Wolf pelts: 1/8", "item", false, 1
		end
		QT.API.IsWorldQuest = function() return false end
		QT.API.GetTaskQuestInfoByQuestID = function() return { displayAsObjective = false } end
		local originalJoin = QT.EnsureAnnouncementChannelJoined
		QT.EnsureAnnouncementChannelJoined = function() return true end
		local ok, err = pcall(function()
			QT:RebuildQuestSnapshotStore()
			QT:RebuildNameplateQuestTextCache()
			Equal(QT:GetQuestSnapshotStateStore().lastUnreadableRow, nil)
			Equal(QT:GetQuestSnapshotByQuestID()[123].title, "Wolf Hunt")
			QT:OnNameplateAdded("nameplate1")
			state.drain()
			Decorated(state)
			state.instance = true
			QT:HandleNameplateEvent("QUEST_LOG_UPDATE")
			state.drain()
			Decorated(state)
			Equal(QT:GetNameplateStateStore().textCache["Wolf Hunt"], true)
			fn(state)
		end)
		QT.EnsureAnnouncementChannelJoined = originalJoin
		assert(ok, err)
	end)
end

QT:RegisterTest("instance transitions retain quest evidence without an extra recovery scan", function()
	WithInstanceQuestCache(function(state)
		state.instance = false
		local taskGeneration = QT:GetTaskAreaSubsystemStateStore().generation
		QT:PLAYER_ENTERING_WORLD()
		Equal(QT:GetTaskAreaSubsystemStateStore().lastScanFailure, nil)
		assert(QT:GetTaskAreaSubsystemStateStore().generation > taskGeneration)
		Equal(QT:GetTaskAreaSubsystemStateStore().resolvedByQuestID[123].title, "Wolf Hunt")
		QT:HandleNameplateEvent("PLAYER_ENTERING_WORLD")
		QT:ZONE_CHANGED_NEW_AREA()
		QT:HandleNameplateEvent("ZONE_CHANGED_NEW_AREA")
		local snapshotGeneration = QT:GetQuestSnapshotStateStore().generation
		state.advance(1.1)
		Equal(QT:GetQuestSnapshotStateStore().generation, snapshotGeneration + 1,
			"only the scheduled area refresh needs a new snapshot")
		QT:OnNameplateAdded("nameplate1")
		QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
		state.drain()
		Decorated(state)
		Equal(QT:GetNameplateStateStore().textCache["Wolf Hunt"], true)
		local tooltipReads = state.reads
		local logReads = state.questLogReads
		for _, event in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }) do
			QT:HandleNameplateEvent(event)
		end
		state.drain()
		Equal(state.questLogReads, logReads, "ordinary outdoor zone events must not rebuild quest data")
		Equal(state.reads, tooltipReads, "unchanged outdoor relevance must reuse positive evidence")
	end)
end)

QT:RegisterTest("instance exit rebuilds readable quests while protected presentation waits", function()
	WithInstanceQuestCache(function(state)
		state.instance, state.combat, state.map, state.protected, state.restriction = false, true, true, true, "encounter"
		local logReads, tooltipReads = state.questLogReads, state.reads
		QT:HandleNameplateEvent("ZONE_CHANGED_NEW_AREA")
		QT:HandleNameplateEvent("PLAYER_ENTERING_WORLD")
		state.drain()
		Equal(state.questLogReads, logReads)
		Equal(state.reads, tooltipReads)
		state.combat = false
		QT:PLAYER_REGEN_ENABLED()
		state.drain()
		Equal(state.questLogReads, logReads)
		state.restriction = nil
		QT:ADDON_RESTRICTION_STATE_CHANGED()
		state.drain()
		Equal(state.questLogReads, logReads)
		Decorated(state) -- A still-current cached result needs no new tooltip query.
		state.map = false
		if state.onMapUpdate then state.onMapUpdate(nil, 0.2) end
		state.drain()
		Equal(state.questLogReads, logReads)
		Decorated(state)
	end)
end)

QT:RegisterTest("disabled instance exit work cannot rebuild into the next enabled lifetime", function()
	WithInstanceQuestCache(function(state)
		state.instance = false
		QT:HandleNameplateEvent("PLAYER_ENTERING_WORLD")
		local logReads = state.questLogReads
		QT:Disable()
		state.advance(0.2)
		Equal(state.questLogReads, logReads, "disabled exit callback must be cancelled")
		QT.isEnabled = true
		QT:EnableNameplateAugmentation()
		state.advance(0.85)
		Equal(state.questLogReads, logReads, "old exit callback must not run after reenable")
		state.advance(0.2)
		Equal(state.questLogReads, logReads + 1, "new augmentation lifetime must rebuild independently")
		Decorated(state)
		state.drain()
	end)
end)

QT:RegisterTest("completed mob type overrides an older spawn's positive combat cache", function()
	WithPlate(function(state)
		local oldSpawn = "Creature-0-0-0-0-12345-0000000001"
		QT:StoreResolvedNameplateQuestState("nameplate2", oldSpawn, true)
		state.complete = true
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Undecorated(state)
		QT:OnNameplateRemoved("nameplate1")
		state.guid, state.tooltipReady = oldSpawn, false
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Undecorated(state)
		QT:HandleNameplateEvent("UNIT_HEALTH", "nameplate1")
		state.drain()
		Undecorated(state)
	end)
end)

QT:RegisterTest("completed quest state survives spawn churn without a readable combat tooltip", function()
	WithPlate(function(state)
		state.complete = true
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], false)
		QT:OnNameplateRemoved("nameplate1")
		state.guid = "Creature-0-0-0-0-12345-0000000002"
		state.tooltipReady = false
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		local resolved, needed = QT:TryResolveNameplateQuestObjectiveState("nameplate1", state.frame, false)
		Equal(resolved, true, "new spawn should reuse confirmed completion by NPC ID")
		Equal(needed, false)
		Undecorated(state)
		QT:OnNameplateRemoved("nameplate1")
		state.guid = "Creature-0-0-0-0-54321-0000000002"
		state.tooltipReady, state.complete = true, false
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Decorated(state)
	end)
end)

QT:RegisterTest("readable unfinished party progress supersedes remembered mob completion", function()
	WithPlate(function(state)
		state.complete = true
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		QT:OnNameplateRemoved("nameplate1")
		state.tooltipData = { lines = {
			{ type = "QuestTitle", leftText = "Wolf Hunt" },
			{ type = "QuestObjective", leftText = "Wolf pelts: 8/8" },
			{ type = "QuestPlayer", leftText = "Friend-Realm" },
			{ type = "QuestObjective", leftText = "Wolf pelts: 7/8" },
		} }
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Decorated(state)
	end)
end)

QT:RegisterTest("quest state changes let a completed mob become needed again", function()
	WithPlate(function(state)
		state.complete = true
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		state.complete = false
		QT:HandleNameplateEvent("QUEST_ACCEPTED", 123)
		state.drain()
		Decorated(state)
	end)
end)

QT:RegisterTest("partial tooltip data cannot record a mob type as completed", function()
	WithPlate(function(state)
		state.inaccessible = InaccessibleValue(state)
		state.tooltipData = { lines = {
			{ type = "QuestTitle", leftText = "Wolf Hunt" },
			{ type = "QuestObjective", leftText = "Wolf pelts: 8/8" },
			state.inaccessible,
		} }
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		state.guid = "Creature-0-0-0-0-12345-0000000002"
		state.tooltipReady = false
		local resolved = QT:TryResolveNameplateQuestObjectiveState("nameplate1", state.frame, false)
		Equal(resolved, false, "incomplete tooltip is not proof everyone finished")
	end)
end)

QT:RegisterTest("an initially empty quest block can recover after negative state is cached", function()
	WithPlate(function(state)
		state.tooltipData = { lines = { { type = "QuestTitle", leftText = "Wolf Hunt" } } }
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Undecorated(state)
		state.tooltipData = nil
		QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
		state.drain()
		Decorated(state)
	end)
end)

QT:RegisterTest("completed creature evidence does not transfer to pets or survive runtime reset", function()
	WithPlate(function(state)
		state.complete = true
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		local resolved, needed = QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-0000000002")
		Equal(resolved, true)
		Equal(needed, false)
		Equal(QT:TryGetCachedQuestObjectiveStateForGuid("Pet-0-0-0-0-12345-0000000002"), false)
		QT:ResetNameplateStateStore()
		Equal(QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-0000000002"), false)
	end)
end)

QT:RegisterTest("first seen quest mob gains both decorations during open world combat", function()
	for _, iconEnabled in ipairs({ true, false }) do
		QT:ResetNameplateStateStore()
		WithPlate(function(state)
			QT.db.profile.nameplateQuestIconEnabled = iconEnabled
			QT:OnNameplateAdded("nameplate1")
			state.drain()
			Equal(state.icon:IsVisible(), iconEnabled)
			Equal(state.fill:IsVisible(), true, "quest tint must work independently of the icon setting")
			Equal(state.highlight:IsVisible(), true)
			Equal(state.combat, true)
			Equal(state.reads, 1)
		end)
	end
end)

QT:RegisterTest("plate returning from behind the camera retries quest discovery", function()
	WithPlate(function(state)
		state.shown = false
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Equal(state.reads, 0)
		state.shown = true
		QT:HandleNameplateEvent("NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED", "nameplate1", false)
		state.drain()
		Decorated(state)
	end)
end)

QT:RegisterTest("late tooltip data retries even when the mob already has a guid", function()
	WithPlate(function(state)
		state.tooltipReady = false
		QT:OnNameplateAdded("nameplate1")
		Equal(state.reads, 0, "presentation must not scan inline")
		state.step() -- The resolver observes the initially unavailable/negative tooltip.
		Equal(state.icon.shown, false)
		state.tooltipReady = true
		state.drain()
		Decorated(state)
		Equal(state.reads, 2)
	end)
end)

QT:RegisterTest("initial negative tooltip result receives a bounded follow up", function()
	WithPlate(function(state)
		state.complete = true
		QT:OnNameplateAdded("nameplate1")
		Equal(state.reads, 0, "presentation must not scan inline")
		state.step() -- The resolver observes the initially unavailable/negative tooltip.
		Equal(state.icon.shown, false)
		state.complete = false
		state.drain()
		Decorated(state)
		Equal(state.reads, 2)
	end)
end)

QT:RegisterTest("nameplate frame that arrives after the first callback is retried", function()
	WithPlate(function(state)
		state.present = false
		QT:OnNameplateAdded("nameplate1")
		state.step()
		state.present = true
		state.drain()
		Decorated(state)
	end)
end)

QT:RegisterTest("health refresh restores icon and tint together from cached quest state", function()
	WithPlate(function(state)
		QT:StoreResolvedNameplateQuestState("nameplate1", state.guid, true)
		QT:HandleNameplateEvent("UNIT_THREAT_LIST_UPDATE", "nameplate1")
		state.drain()
		Decorated(state)
		Equal(state.reads, 0, "cached combat presentation must not scan tooltips")
	end)
end)

QT:RegisterTest("nameplate discovery runs over visible maps and resumes after native restrictions", function()
	WithPlate(function(state)
		state.map, state.restriction = true, "encounter"
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Equal(state.reads, 0)
		state.map, state.restriction = false, "encounter"
		Equal(type(state.onMapUpdate), "function", "native-restricted work must install its owned wakeup")
		state.onMapUpdate(nil, 0.2)
		state.drain()
		Equal(state.reads, 0)
		state.restriction, state.map = nil, true
		QT:ADDON_RESTRICTION_STATE_CHANGED()
		state.drain()
		Decorated(state)
	end)
end)

QT:RegisterTest("cached NPC direct adds defer existing and new visuals until every presentation restriction clears", function()
	for _, restriction in ipairs({ "encounter", "challenge", "pvp", "map" }) do
		for _, createVisuals in ipairs({ false, true }) do
			WithPlate(function(state)
				QT:StoreResolvedNameplateQuestState("nameplate1", state.guid, true)
				if createVisuals then
					QT:GetNameplateStateStore().iconByUnitFrame[state.frame] = nil
					QT:GetNameplateStateStore().healthOverlayByUnitFrame[state.frame] = nil
				else
					-- Existing mutable visuals may still be visible when a restriction starts.
					state.icon.shown, state.fill.shown, state.highlight.shown = true, true, true
				end
				if restriction == "map_visible" then state.map = true else state.restriction = restriction end
				Equal(QT:IsWorkBlocked("nameplate_refresh"), true)
				QT:HandleNameplateEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
				-- A second same-frame presentation request shares the pending token.
				QT:RefreshNameplateIcon(state.plate)
				Equal(#state.callbacks, 1)
				Equal(state.presentationMutations, 0, restriction .. " must prevent direct cached layout/show")
				Equal(state.creations, 0)
				state.drain()
				Equal(state.presentationMutations, 0)
				Undecorated(state)
				Equal(state.reads, 0, "cached presentation must not need a tooltip read")
				if restriction == "map_visible" then
					state.map = false
					assert(state.onMapUpdate, "map closure must have a real owned wakeup")
					state.onMapUpdate(nil, 0.2)
				else
					state.restriction = nil
					QT:ADDON_RESTRICTION_STATE_CHANGED()
				end
				state.drain()
				Decorated(state)
				Equal(state.creations, createVisuals and 1 or 0)
				Equal(state.reads, 0)
				Equal(state.combat, true, "ordinary combat must remain eligible after other restrictions clear")
			end)
		end
	end
end)

for _, restriction in ipairs({ "encounter", "challenge", "pvp", "map" }) do
	QT:RegisterTest("restricted option refreshes preserve negative tooltip recovery: " .. restriction, function()
		WithPlate(function(state)
			state.combat = false
			-- Quest titles can arrive before their objective rows on a new plate.
			state.tooltipData = { lines = { { type = "QuestTitle", leftText = "Wolf Hunt" } } }
			QT:HandleNameplateEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
			state.step() -- First resolver frame, before the restriction begins.
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], false)
			local reads = state.reads
			Equal(reads > 0, true)
			local retries = QT:GetNameplateTooltipResolveRetryCount("nameplate1")
			if restriction == "map_visible" then state.map = true else state.restriction = restriction end
			state.tooltipData = nil -- The objective becomes readable while work is blocked.
			for index = 1, 8 do
				QT:SetOption("nameplateQuestIconEnabled", index % 2 == 0)
				state.drain()
			end
			Equal(state.reads, reads, "restricted refresh must not read a tooltip")
			Equal(QT:GetNameplateTooltipResolveRetryCount("nameplate1"), retries,
				"blocked refreshes must not spend tooltip attempts")
			Undecorated(state)
			if restriction == "map_visible" then
				state.map = false
				assert(state.onMapUpdate)
				state.onMapUpdate(nil, 0.2)
			else
				state.restriction = nil
				QT:ADDON_RESTRICTION_STATE_CHANGED()
			end
			state.drain()
			Equal(state.reads > reads, true, "restriction release must recheck the objective")
			Decorated(state)
			Equal(QT:GetNameplateTooltipResolveRetryCount("nameplate1"), 0)
		end)
	end)
end

QT:RegisterTest("restricted cached NPC presentation cannot revive removed recycled or disabled plates", function()
	for _, boundary in ipairs({ "removed", "recycled", "disabled" }) do
		WithPlate(function(state)
			local oldGuid = state.guid
			QT:StoreResolvedNameplateQuestState("nameplate1", oldGuid, true)
			state.restriction = "encounter"
			QT:HandleNameplateEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
			state.drain() -- Park the existing token generation before its lifetime ends.
			Equal(state.presentationMutations, 0)
			if boundary == "disabled" then
				QT:Disable()
			else
				QT:HandleNameplateEvent("NAME_PLATE_UNIT_REMOVED", "nameplate1")
				state.present = false
				if boundary == "recycled" then
					state.guid, state.complete, state.present = "Creature-0-0-0-0-54321-0000000002", true, true
					QT:HandleNameplateEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
				end
			end
			state.restriction = nil
			QT:ADDON_RESTRICTION_STATE_CHANGED()
			state.drain()
			Undecorated(state)
			Equal(state.presentationMutations, 0, "stale pending presentation must never decorate")
			if boundary == "recycled" then
				Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], false)
				Equal(QT:GetNameplateStateStore().questStateByGuid[oldGuid], true)
			else
				Equal(state.reads, 0)
			end
		end)
	end
end)

QT:RegisterTest("quest discovery decorates accessible instance mobs but rejects denied taps", function()
	WithPlate(function(state)
		state.instance = true
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Decorated(state)
		assert(state.reads > 0)
		state.instance, state.denied = false, true
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Equal(state.icon.shown, false)
		Equal(state.fill.shown, false)
	end)
end)

QT:RegisterTest("missing tooltip data stops retrying and mouseover can restart discovery", function()
	WithPlate(function(state)
		state.tooltipReady = false
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		assert(state.reads > 1 and state.reads <= 5, "expected a bounded tooltip retry budget")
		Equal(#state.callbacks, 0)
		state.tooltipReady = true
		QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
		state.drain()
		Decorated(state)
	end)
end)

QT:RegisterTest("delayed tooltip callback cannot resolve a removed or recycled plate", function()
	WithPlate(function(state)
		state.tooltipReady = false
		QT:OnNameplateAdded("nameplate1")
		QT:OnNameplateRemoved("nameplate1")
		state.guid = "Creature-0-0-0-0-54321-0000000000"
		state.tooltipReady = true
		state.drain()
		Equal(state.reads, 0, "removal before the next frame cancels discovery entirely")
		Equal(state.icon.shown, false)
		Equal(state.fill.shown, false)
	end)
end)

QT:RegisterTest("missing live guid never reuses a recycled combat frame identity or loops tint refreshes", function()
	WithPlate(function(state)
		local oldGuid = state.guid
		state.frame.unitGUID = oldGuid
		QT:GetNameplateStateStore().questStateByGuid[oldGuid] = true
		state.guid = nil
		Equal(QT:GetNameplateTooltipScanGuid("nameplate1", state.frame), nil)
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Decorated(state)
		assert(state.reads > 1 and state.reads <= 5, "missing guid must use bounded discovery retries")
		Equal(QT:GetNameplateStateStore().questGuidByUnitToken.nameplate1, nil)
		state.guid = "Creature-0-0-0-0-67890-0000000000"
		QT:HandleNameplateEvent("PLAYER_TARGET_CHANGED")
		state.drain()
		Equal(QT:GetNameplateStateStore().questGuidByUnitToken.nameplate1, state.guid)
		Decorated(state)
	end)
end)

QT:RegisterTest("combat discovery leaves protected visuals untouched until combat ends", function()
	WithPlate(function(state)
		state.protected = true
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Equal(state.icon.shown, false)
		Equal(state.fill.shown, false)
		state.combat = false
		QT:HandleNameplateEvent("PLAYER_REGEN_ENABLED")
		state.drain()
		Decorated(state)
	end)
end)

QT:RegisterTest("late health fill can recover tint without another tooltip scan", function()
	WithPlate(function(state)
		state.fillReady = false
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Equal(state.icon.shown, true)
		Equal(state.fill.shown, false)
		state.fillReady = true
		QT:HandleNameplateEvent("UNIT_HEALTH", "nameplate1")
		state.drain()
		Decorated(state)
		Equal(state.reads, 1)
	end)
end)

QT:RegisterTest("combat nameplate work keeps noncombat restrictions and protected mutations blocked", function()
	WithPlate(function(state)
		Equal(QT:IsWorkBlocked("nameplate_tooltip_resolve"), false)
		Equal(QT:IsWorkBlocked("nameplate_refresh"), false)
		Equal(QT:IsWorkBlocked("foreign_frame_mutation"), true)
		Equal(QT:IsWorkBlocked("quest_snapshot_refresh"), false)
		for _, restriction in ipairs({ "encounter", "challenge", "pvp", "map" }) do
			state.restriction = restriction
			Equal(QT:IsWorkBlocked("nameplate_tooltip_resolve"), true)
			Equal(QT:IsWorkBlocked("nameplate_refresh"), true)
			Equal(QT:IsWorkBlocked("nameplate_tint_refresh"), true)
		end
	end)
end)

QT:RegisterTest("combat quest discovery never traverses inaccessible tooltip containers", function()
	WithPlate(function(state)
		local invalidReads, errorsBefore = 0, QT.diagnosticErrorCount or 0
		state.inaccessible = setmetatable({}, {
			__index = function() invalidReads = invalidReads + 1; error("inaccessible tooltip traversed") end,
			__tostring = function() invalidReads = invalidReads + 1; error("inaccessible tooltip formatted") end,
		})
		state.tooltipData = state.inaccessible
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Equal(state.icon.shown, false)
		Equal(state.fill.shown, false)
		state.tooltipData = { lines = state.inaccessible }
		QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
		state.drain()
		Equal(state.icon.shown, false)
		Equal(state.fill.shown, false)
		Equal(invalidReads, 0, "guarded callback errors must not conceal forbidden access attempts")
		Equal(QT.diagnosticErrorCount or 0, errorsBefore, "discovery must not swallow unexpected errors")
	end)
end)

QT:RegisterTest("combat release preserves the pending quest tooltip refresh deadline", function()
	for _, earlyRelease in ipairs({ false, true }) do
		WithInstanceQuestCache(function(state)
			state.instance = false
			QT:HandleNameplateEvent("ZONE_CHANGED_NEW_AREA")
			state.drain()
			state.combat = true
			QT:OnNameplateAdded("nameplate1")
			state.drain()
			Decorated(state)
			QT:HandleNameplateEvent("UNIT_QUEST_LOG_CHANGED", "player")
			state.advance(0.1)
			local reads = state.reads
			if earlyRelease then
				state.combat = false
				QT:PLAYER_REGEN_ENABLED()
				Equal(state.reads, reads, "restriction flush must not consume a future tooltip refresh")
			end
			-- The tooltip catches up after combat release, before the original deadline.
			state.complete = true
			state.advance(0.8)
			Equal(state.reads, reads, "the one-second quest-data delay must still apply")
			state.advance(0.11)
			Undecorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], false)
		end)
	end
end)

QT:RegisterTest("completed objective updates an existing positive plate through combat quest events", function()
	WithPlate(function(state)
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Decorated(state)
		local initialReads = state.reads
		state.complete = true
		QT:HandleNameplateEvent("UNIT_QUEST_LOG_CHANGED", "player")
		QT:HandleNameplateEvent("QUEST_LOG_UPDATE")
		Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], nil, "quest events must retire old GUID evidence immediately")
		state.advance(0.9)
		Equal(state.reads, initialReads, "quest-data refresh must honor its delay")
		state.advance(0.11)
		Undecorated(state)
		Equal(state.reads, initialReads + 1, "coalesced events should read the current tooltip once")
		Equal(state.combat, true)
		Equal(QT:IsWorkBlocked("quest_snapshot_refresh"), false, "readable quest data remains available during combat")
	end)
end)

QT:RegisterTest("quest event invalidation cannot reuse old positive evidence when fresh tooltip data is unavailable", function()
	WithPlate(function(state)
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Decorated(state)
		state.tooltipReady = false
		QT:HandleNameplateEvent("QUEST_REMOVED", 123)
		state.drain()
		Undecorated(state)
		Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], nil)
	end)
end)

QT:RegisterTest("combat quest refresh still waits for encounter challenge pvp and map restrictions", function()
	WithPlate(function(state)
		for _, restriction in ipairs({ "encounter", "challenge", "pvp", "map" }) do
			state.complete = false
			QT:HandleNameplateEvent("UNIT_QUEST_LOG_CHANGED", "player")
			state.drain()
			Decorated(state)
			local readsBefore = state.reads
			state.complete, state.restriction = true, restriction
			QT:HandleNameplateEvent("UNIT_QUEST_LOG_CHANGED", "player")
			state.drain()
			Equal(state.reads, readsBefore, restriction .. " must keep live tooltip work deferred")
			state.restriction = nil
			QT:ADDON_RESTRICTION_STATE_CHANGED()
			state.drain()
			Undecorated(state)
		end
	end)
end)

QT:RegisterTest("first-time combat decoration creates an icon and textures under the current visible hierarchy", function()
	WithPlate(function(state)
		QT:GetNameplateStateStore().iconByUnitFrame[state.frame] = nil
		QT:GetNameplateStateStore().healthOverlayByUnitFrame[state.frame] = nil
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Equal(state.creations, 1)
		Equal(state.icon:GetParent(), state.frame)
		Equal(state.fill:GetParent(), state.healthBar)
		Equal(state.highlight:GetParent(), state.healthBar)
		Decorated(state)
		state.shown = false
		Equal(state.icon:IsShown(), true)
		Equal(state.icon:IsVisible(), false, "a shown child is not visible under a hidden base")
	end)
end)

QT:RegisterTest("first-time decoration creates no children under protected combat frames", function()
	WithPlate(function(state)
		QT:GetNameplateStateStore().iconByUnitFrame[state.frame] = nil
		QT:GetNameplateStateStore().healthOverlayByUnitFrame[state.frame] = nil
		state.protected = true
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Equal(state.creations, 0)
		Equal(QT:GetNameplateStateStore().healthOverlayByUnitFrame[state.frame], nil)
		state.combat = false
		QT:HandleNameplateEvent("PLAYER_REGEN_ENABLED")
		state.drain()
		Equal(state.creations, 1)
		Decorated(state)
	end)
end)

QT:RegisterTest("delayed quest refresh discards positives repopulated before new tooltip data arrives", function()
	WithPlate(function(state)
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		QT:HandleNameplateEvent("UNIT_QUEST_LOG_CHANGED", "player")
		QT:HandleNameplateEvent("UNIT_HEALTH", "nameplate1")
		state.advance(0.1)
		Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], true, "intervening health refresh still saw the old tooltip")
		state.complete = true
		state.advance(1)
		Undecorated(state)
		Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], false)
	end)
end)

-- Keep the production adapters: live test isolation deliberately stubs Questie
-- and hidden tooltip access. Only the addon-owned foreign-access seams below
-- are replaced; no shared client globals or actual UI objects are changed.
local ReadQuestieLines = QT.GetQuestieQuestObjectiveTooltipLines
local ReadHiddenLines = QT.GetHiddenQuestObjectiveTooltipLines
local function WithFallbackSources(fn)
	WithPlate(function(state)
		state.combat, state.tooltipReady = false, false
		state.hiddenLines, state.hiddenReads, state.questieReads = {}, 0, 0
		local tooltip = {
			Hide = function() end, ClearLines = function() end,
			SetUnit = function(_, unitToken)
				Equal(unitToken, "nameplate1")
				assert(not state.combat and not state.map, "restricted hidden tooltip read")
				state.hiddenReads = state.hiddenReads + 1
			end,
			NumLines = function()
				if state.countUnavailable then error("unreadable line count") end
				return state.hiddenCount or #state.hiddenLines
			end,
		}
		local canAccessValue = QT.CanAccessValue
		local replacements = {
			GetQuestieQuestObjectiveTooltipLines = ReadQuestieLines,
			GetHiddenQuestObjectiveTooltipLines = ReadHiddenLines,
			GetQuestieTooltipDataForNpc = function(_, npcId)
				Equal(npcId, 12345)
				assert(not state.combat and not state.map, "restricted Questie read")
				state.questieReads = state.questieReads + 1
				return state.questieLines
			end,
			GetOrCreateNameplateScanTooltip = function() return tooltip end,
			GetNameplateScanTooltipFontString = function(_, scanTooltip, index)
				Equal(scanTooltip, tooltip)
				return { GetText = function()
					if index == state.errorRow then error("unreadable fontstring") end
					return state.hiddenLines[index]
				end }
			end,
			CanAccessValue = function(self, value)
				if state.inaccessibleValue and value == state.inaccessibleValue then return false end
				return canAccessValue(self, value)
			end,
		}
		local originals = {}
		for key, value in pairs(replacements) do originals[key], QT[key] = QT[key], value end
		QT:GetNameplateStateStore().textCache["Known Quest"] = true
		local ok, err = pcall(fn, state)
		for key in pairs(replacements) do QT[key] = originals[key] end
		assert(ok, err)
	end)
end

QT:RegisterTest("real fallback adapters cannot attach another quest's progress to a completed known quest", function()
	WithFallbackSources(function(state)
		state.tooltipReady = true
		state.tooltipData = { lines = {
			{ type = "QuestTitle", leftText = "Known Quest" },
			{ type = "QuestObjective", leftText = "Wolf pelts: 8/8" },
			{ type = "QuestTitle", leftText = "Unowned Other Quest" },
			{ type = "QuestObjective", leftText = "Wolf teeth: 0/4" },
		} }
		for _, source in ipairs({ "hiddenLines", "questieLines" }) do
			state[source] = { "Known Quest", "Wolf pelts: 8/8", "Unowned Other Quest", "Wolf teeth: 0/4" }
			local resolved, needed = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
			Equal(resolved, true)
			Equal(needed, false, source .. " overrode the structured rejection")
			state[source] = {}
		end
		assert(state.hiddenReads > 0 and state.questieReads > 0, "production fallback sources were not traversed")
	end)
end)

QT:RegisterTest("real fallback adapters retain known quest objectives and roster backed party progress", function()
	WithFallbackSources(function(state)
		QT.partyMembers = {
			["Friend-Realm"] = { displayName = "Friend" },
			["First Surname"] = { displayName = "First Surname" },
		}
		for _, source in ipairs({ "hiddenLines", "questieLines" }) do
			state[source] = { "Known Quest", "Wolf pelts: 1/8" }
			local resolved, needed = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
			Equal(resolved, true)
			Equal(needed, true, source .. " lost the simple objective block")
			for _, name in ipairs({ "Friend", "Friend-Realm", "First Surname" }) do
				state[source] = { "Known Quest", "Wolf pelts: 8/8", "|cff00ff00" .. name .. "|r", "Wolf pelts: 7/8" }
				resolved, needed = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
				Equal(resolved, true)
				Equal(needed, true, source .. " lost recognized party progress for " .. name)
			end
			state[source] = { "Known Quest", "Wolf pelts: 8/8", "Unrelated label", "Other progress: 0/4" }
			resolved, needed = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
			Equal(needed, false, "unknown raw text must terminate quest association")
			state[source] = {}
		end
		state.questieLines = { "|cffffff00[12] Known Quest|r", "Wolf pelts: 1/8" }
		local resolved, needed = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
		Equal(resolved, true)
		Equal(needed, true, "Questie title normalization must remain supported")
	end)
end)

local function WithSharedObjectiveSource(source, fn)
	WithFallbackSources(function(state)
		QT:GetPlayerTracker()[123] = {
			title = "Known Quest", isComplete = false, isReadyForTurnIn = false,
			objectives = { "Defeat enemies: 8/8", "Collect insignias: 0/1" },
		}
		QT:GetPlayerTracker()[124] = {
			title = "Later Quest", isComplete = false, isReadyForTurnIn = false,
			objectives = { "Collect seals: 1/1", "Other goal: 0/1" },
		}
		QT:RebuildNameplateQuestTextCache()
		Equal(QT:GetNameplateStateStore().textCache["Defeat enemies"], true,
			"use production objective normalization, not a title-only cache")
		local function SetLines(lines)
			if source == "generic structured" then
				state.tooltipReady, state.tooltipData = true, { lines = {} }
				for index, text in ipairs(lines) do
					state.tooltipData.lines[index] = { type = "None", leftText = text }
				end
			else
				state[source] = lines
			end
		end
		fn(state, SetLines)
	end)
end

for _, provider in ipairs({ "generic structured", "hiddenLines", "questieLines" }) do
	local source = provider
	QT:RegisterTest(source .. " closed quest blocks cannot reclaim shared objective plate evidence", function()
		WithSharedObjectiveSource(source, function(state, SetLines)
			SetLines({ "Known Quest", "Defeat enemies: 8/8", "Unowned Other Quest", "Defeat enemies: 0/4" })
			QT:OnNameplateAdded("nameplate1")
			state.drain()
			Undecorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], false)
			Equal(QT:GetNameplateStateStore().completedByNpcID[12345], true,
				"the readable owned objective is complete")
			QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
			state.drain()
			Undecorated(state)

			-- A shared label without counters is objective text, not permission to
			-- reopen the unowned block as if another known title had been read.
			for _, lines in ipairs({
				{ "Known Quest", "Unowned Other Quest", "Defeat enemies", "0/4" },
				{ "Known Quest", "Unowned Other Quest", "Defeat enemies: 4/4" },
			}) do
				SetLines(lines)
				QT:HandleNameplateEvent("UNIT_QUEST_LOG_CHANGED", "player")
				state.drain()
				Undecorated(state)
				Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], false)
				Equal(QT:GetNameplateStateStore().completedByNpcID[12345], nil,
					"the unowned block cannot establish completion for other spawns")
			end
			state.inaccessibleValue = InaccessibleValue(state)
			SetLines({ "Known Quest", "Defeat enemies: 8/8", state.inaccessibleValue, "Defeat enemies: 0/4" })
			QT:HandleNameplateEvent("UNIT_QUEST_LOG_CHANGED", "player")
			state.drain()
			Undecorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], nil,
				"an unavailable boundary leaves ownership unresolved")
			Equal(QT:GetNameplateStateStore().completedByNpcID[12345], nil)
		end)
	end)

	QT:RegisterTest(source .. " retains later owned party blocks and genuine titleless objectives", function()
		WithSharedObjectiveSource(source, function(state, SetLines)
			QT.partyMembers = { ["Friend-Realm"] = { displayName = "Friend" } }
			SetLines({ "Known Quest", "Defeat enemies: 8/8", "Unowned Other Quest", "Defeat enemies: 0/4",
				"Later Quest", "Collect seals: 1/1", "Friend-Realm", "Collect seals: 0/1" })
			QT:OnNameplateAdded("nameplate1")
			state.drain()
			Decorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], true)
			Equal(QT:GetNameplateStateStore().completedByNpcID[12345], nil)
			-- Snapshot-only quests must reopen a later block too. These are owned
			-- records, as they would be after a successful quest-log rebuild.
			QT:GetQuestSnapshotByQuestID()[124] = QT:GetPlayerTracker()[124]
			QT:GetQuestSnapshotOrder()[1] = 124
			QT:GetPlayerTracker()[124] = nil
			QT:RebuildNameplateQuestTextCache()
			QT:ClearNameplateQuestDetectionCache()
			QT:ClearNameplateResolvedQuestState()
			QT:OnNameplateAdded("nameplate1")
			state.drain()
			Decorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], true)
			SetLines({ "Defeat enemies: 0/4" })
			QT:HandleNameplateEvent("UNIT_QUEST_LOG_CHANGED", "player")
			state.drain()
			Decorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], true,
				"a genuinely titleless source still carries independent objective evidence")
		end)
	end)

	QT:RegisterTest(source .. " leading unavailable rows cannot create shared objective plate evidence", function()
		WithSharedObjectiveSource(source, function(state, SetLines)
			local unavailableReads = 0
			state.inaccessibleValue = setmetatable({}, {
				__tostring = function() unavailableReads = unavailableReads + 1; error("unavailable text formatted") end,
			})
			SetLines({ state.inaccessibleValue, "Defeat enemies: 0/4" })
			QT:OnNameplateAdded("nameplate1")
			state.drain()
			Undecorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], nil, "missing ownership must not create a positive cache")
			SetLines({ state.inaccessibleValue, "Defeat enemies: 4/4" })
			QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
			state.drain()
			Undecorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], nil)
			Equal(QT:GetNameplateStateStore().completedByNpcID[12345], nil, "partial ownership cannot prove NPC completion")

			QT.partyMembers = { ["Friend-Realm"] = { displayName = "Friend" } }
			SetLines({ state.inaccessibleValue, "Defeat enemies: 0/4", "Later Quest",
				"Collect seals: 1/1", "Friend-Realm", "Collect seals: 0/1" })
			QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
			state.drain()
			Decorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], true, "a later readable owned party block may resolve")

			-- Raw unit headers cannot be identified as quest titles. Preserve the
			-- existing readable-header and true titleless provider compatibility.
			for _, lines in ipairs({
				{ "Defeat enemies: 0/4" },
				{ "   ", "Defeat enemies: 0/4" },
				{ "Ordinary Creature", "Defeat enemies: 0/4" },
			}) do
				SetLines(lines)
				QT:HandleNameplateEvent("UNIT_QUEST_LOG_CHANGED", "player")
				state.drain()
				Decorated(state)
			end
			Equal(unavailableReads, 0, "unavailable text must never be inspected or formatted")
		end)
	end)
end

QT:RegisterTest("unavailable first structured rows retain ownership boundaries before typed objectives", function()
	WithFallbackSources(function(state)
		QT:GetPlayerTracker()[123] = { title = "Known Quest", objectives = { "Defeat enemies: 1/8" } }
		QT:RebuildNameplateQuestTextCache()
		Equal(QT:GetNameplateStateStore().textCache["Defeat enemies"], true)
		local unavailableReads = 0
		state.inaccessibleValue = setmetatable({}, {
			__index = function() unavailableReads = unavailableReads + 1; error("unavailable row indexed") end,
			__tostring = function() unavailableReads = unavailableReads + 1; error("unavailable value formatted") end,
		})
		state.inaccessible = state.inaccessibleValue
		state.combat, state.tooltipReady = true, true
		for _, row in ipairs({
			state.inaccessible,
			{ type = state.inaccessibleValue, leftText = "Unowned Other Quest" },
			{ type = "None", args = state.inaccessibleValue },
			{ type = "None", args = { { field = "leftText", stringVal = state.inaccessibleValue } } },
		}) do
			state.tooltipData = { lines = { row, { type = "QuestObjective", leftText = "Defeat enemies: 0/4" } } }
			QT:OnNameplateAdded("nameplate1")
			state.drain()
			Undecorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], nil)
			Equal(QT:GetNameplateStateStore().completedByNpcID[12345], nil)
		end
		state.tooltipData.lines[1] = { type = "UnitName", leftText = "Ordinary Creature" }
		QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
		state.drain()
		Decorated(state)
		Equal(unavailableReads, 0)
		Equal(state.hiddenReads, 0)
		Equal(state.questieReads, 0)
	end)
end)

QT:RegisterTest("hidden fontstring failures and missing rows cannot establish NPC completion", function()
	WithFallbackSources(function(state)
		state.hiddenCount = 3
		state.hiddenLines = { "Known Quest", "Wolf pelts: 8/8", "Wolf teeth: 0/4" }
		state.errorRow = 3
		local resolved = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
		Equal(resolved, false, "partial fontstring reads are unresolved")
		Equal(QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-2"), false)
		state.errorRow, state.hiddenLines[3] = nil, nil
		Equal(QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid), false)
		Equal(QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-2"), false)
		state.hiddenLines[3] = "Wolf teeth: 0/4"
		local _, needed = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
		Equal(needed, true, "readable data must recover after a partial scan")
	end)
end)

QT:RegisterTest("readable fallback spacers permit completion but inaccessible Questie rows do not", function()
	WithFallbackSources(function(state)
		state.inaccessibleValue = InaccessibleValue(state)
		for _, source in ipairs({ "hiddenLines", "questieLines" }) do
			state[source] = { "Known Quest", "Wolf pelts: 8/8", state.inaccessibleValue }
			Equal(QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid), false)
			Equal(QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-2"), false)
			state[source][3] = "   "
			local resolved, needed = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
			Equal(resolved, true)
			Equal(needed, false)
			local cached, cachedNeeded = QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-2")
			Equal(cached, true, "readable blank spacers must not invalidate completion")
			Equal(cachedNeeded, false)
			QT:ClearNameplateQuestDetectionCache()
			state[source] = {}
		end
	end)
end)

QT:RegisterTest("partial fallback evidence vetoes completion from another readable tooltip source", function()
	WithFallbackSources(function(state)
		state.tooltipReady = true
		state.tooltipData = { lines = {
			{ type = "QuestTitle", leftText = "Known Quest" },
			{ type = "QuestObjective", leftText = "Wolf pelts: 8/8" },
		} }
		state.inaccessibleValue = {}
		state.questieLines = { state.inaccessibleValue }
		Equal(QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid), false)
		Equal(QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-2"), false)
		state.questieLines = { "Known Quest", "Wolf pelts: 8/8" }
		state.hiddenCount, state.errorRow = 1, 1
		Equal(QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid), false)
		Equal(QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-2"), false)
		state.errorRow, state.countUnavailable = nil, true
		Equal(QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid), false)
		Equal(QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-2"), false)
		state.countUnavailable, state.hiddenCount = false, 0
		local resolved, needed = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
		Equal(resolved, true)
		Equal(needed, false)
		Equal(QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-2"), true)
	end)
end)

QT:RegisterTest("real fallback adapters stay unused during combat and map restrictions", function()
	WithFallbackSources(function(state)
		state.combat, state.tooltipReady = true, true
		local resolved, needed = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
		Equal(resolved, true)
		Equal(needed, true, "readable combat structured data still resolves")
		Equal(state.hiddenReads, 0)
		Equal(state.questieReads, 0)
		state.combat, state.map = false, true
		Equal(QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid), true)
		Equal(state.hiddenReads, 0)
		Equal(state.questieReads, 0)
	end)
end)

QT:RegisterTest("unavailable generic structured text cannot join quests or prove completion", function()
	WithFallbackSources(function(state)
		state.tooltipReady = true
		state.inaccessibleValue = InaccessibleValue(state)
		local unreadableRows = {
			{ type = "None", leftText = state.inaccessibleValue },
			{ type = "None", args = state.inaccessibleValue },
			{ type = "None", args = { { field = "leftText", stringVal = state.inaccessibleValue } } },
		}
		for _, unavailableRow in ipairs(unreadableRows) do
			state.tooltipData = { lines = {
				{ type = "None", leftText = "Known Quest" },
				{ type = "None", leftText = "Wolf pelts: 8/8" },
				unavailableRow,
				{ type = "None", leftText = "Wolf teeth: 0/4" },
			} }
			local resolved, needed = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
			Equal(resolved, false, "unreadable generic title must terminate the preceding quest block")
			Equal(needed, false)
			state.tooltipData.lines[4] = nil
			Equal(QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid), false)
			Equal(QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-2"), false)
		end
		state.tooltipData.lines[3] = { type = "None", leftText = "   " }
		local resolved, needed = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
		Equal(resolved, true, "readable generic blank rows are harmless spacers")
		Equal(needed, false)
		Equal(QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-2"), true)
		QT:ClearNameplateQuestDetectionCache()
		state.questieLines = { state.inaccessibleValue }
		state.tooltipData.lines[2].leftText = "Wolf pelts: 1/8"
		resolved, needed = QT:TryEvaluateQuestObjectiveViaTooltip("nameplate1", state.frame, state.guid)
		Equal(resolved, true)
		Equal(needed, true, "readable positive evidence remains valid after an incomplete earlier source")
	end)
end)

QT:RegisterTest("recycled frame hints cannot reuse another creature's cache before the live guid is readable", function()
	WithPlate(function(state)
		state.combat = false
		local previousGuid = "Creature-0-0-0-0-99999-0000000001"
		QT:StoreResolvedNameplateQuestState("nameplate2", previousGuid, true)
		state.frame.unitGUID = previousGuid
		state.guid = nil
		state.complete = true
		QT:OnNameplateAdded("nameplate1")
		Undecorated(state)
		Equal(QT:GetNameplateStateStore().questGuidByUnitToken.nameplate1, nil)
		Equal(QT:GetNameplateStateStore().questStateByGuid[previousGuid], true)
		state.guid = "Creature-0-0-0-0-12345-0000000002"
		state.drain()
		Undecorated(state)
		assert(state.reads > 0, "the readable current unit must be scanned")
		Equal(QT:GetNameplateStateStore().questGuidByUnitToken.nameplate1, state.guid)
		Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], false)
	end)
end)

QT:RegisterTest("explicit unowned quest titles cannot borrow another quest's normalized objective", function()
	WithPlate(function()
		QT:GetPlayerTracker()[123] = { title = "Known Quest", objectives = { "Defeat enemies: 1/8" } }
		QT:RebuildNameplateQuestTextCache()
		Equal(QT:GetNameplateStateStore().textCache["Defeat enemies"], true)
		local function Evaluate(lines)
			return QT:EvaluateTooltipQuestObjectiveLines(QT:ExtractQuestObjectiveTooltipLinesFromTooltipData({ lines = lines }))
		end
		local unknown = { type = "QuestTitle", leftText = "Unowned Other Quest" }
		local unfinished = { type = "QuestObjective", leftText = "Defeat enemies: 0/4" }
		local completed = { type = "QuestObjective", leftText = "Defeat enemies: 4/4" }
		Equal(Evaluate({ unknown, unfinished }), false)
		local relevant, complete = Evaluate({ unknown, completed })
		Equal(relevant, false)
		Equal(complete, false, "an unrelated quest cannot establish NPC completion either")
		Equal(Evaluate({ unfinished }), true, "titleless objective evidence remains supported")
		Equal(Evaluate({ { leftText = "Known Quest" }, { leftText = "Defeat enemies: 0/4" } }), true)
		Equal(Evaluate({ unknown, unfinished,
			{ type = "QuestTitle", leftText = "Known Quest" }, completed,
			{ type = "QuestPlayer", leftText = "Friend-Realm" }, unfinished,
		}), true, "the following owned quest must still include party progress")
	end)
end)

for _, provider in ipairs({ "unit", "hyperlink" }) do
	local source = provider
	QT:RegisterTest("unreadable leading " .. source .. " quest titles cannot cache shared objective plate positives", function()
		WithFallbackSources(function(state)
			QT:GetPlayerTracker()[123] = { title = "Known Quest", objectives = { "Defeat enemies: 1/8" } }
			QT:RebuildNameplateQuestTextCache()
			Equal(QT:GetNameplateStateStore().textCache["Defeat enemies"], true)
			state.inaccessibleValue = InaccessibleValue(state)
			local titleType = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.QuestTitle or "QuestTitle"
			local objectiveType = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.QuestObjective or "QuestObjective"
			local title = { type = titleType, leftText = state.inaccessibleValue }
			state.combat, state.tooltipReady = source == "unit", source == "unit"
			if source == "hyperlink" then
				-- Nested structured arguments must retain the same title boundary.
				title = { type = titleType, args = { { field = "leftText", stringVal = state.inaccessibleValue } } }
				QT.API.GetTooltipDataForHyperlink = function(link)
					Equal(link, "unit:" .. state.guid)
					state.reads = state.reads + 1
					return state.tooltipData
				end
			end
			state.tooltipData = { lines = { title, { type = objectiveType, leftText = "Defeat enemies: 0/4" } } }
			QT:OnNameplateAdded("nameplate1")
			state.drain()
			Undecorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], nil, "an unreadable title cannot resolve shared objective ownership")
			Equal(QT:GetNameplateStateStore().completedByNpcID[12345], nil)
			local reads = state.reads
			state.tooltipData.lines[1] = { type = titleType, leftText = "Unowned Other Quest" }
			QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
			state.drain()
			assert(state.reads > reads, "a repaired title must be read instead of reusing a false positive")
			Undecorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], false)
			Equal(QT:GetNameplateStateStore().completedByNpcID[12345], nil)
			state.tooltipData.lines[1].leftText = "Known Quest"
			QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
			state.drain()
			Decorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], true, "readable owned title must recover through the real resolver")
		end)
	end)
end

QT:RegisterTest("unreadable typed title completion stays unresolved while later owned party evidence remains positive", function()
	WithFallbackSources(function(state)
		QT:GetPlayerTracker()[123] = { title = "Known Quest", objectives = { "Defeat enemies: 1/8" } }
		QT:RebuildNameplateQuestTextCache()
		state.combat, state.tooltipReady = true, true
		state.inaccessibleValue = InaccessibleValue(state)
		state.tooltipData = { lines = {
			{ type = "QuestTitle", leftText = state.inaccessibleValue },
			{ type = "QuestObjective", leftText = "Defeat enemies: 4/4" },
		} }
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Undecorated(state)
		Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], nil, "partial data must not install a negative spawn cache")
		Equal(QT:TryGetCachedQuestObjectiveStateForGuid("Creature-0-0-0-0-12345-2"), false,
			"an unreadable title must not mark other spawns of this NPC complete")
		state.tooltipData.lines[3] = { type = "QuestTitle", leftText = "Known Quest" }
		state.tooltipData.lines[4] = { type = "QuestObjective", leftText = "Defeat enemies: 8/8" }
		state.tooltipData.lines[5] = { type = "QuestPlayer", leftText = "Friend-Realm" }
		state.tooltipData.lines[6] = { type = "QuestObjective", leftText = "Defeat enemies: 7/8" }
		QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
		state.drain()
		Decorated(state)
		Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], true)
		Equal(QT:GetNameplateStateStore().completedByNpcID[12345], nil)
	end)
end)

QT:RegisterTest("titleless providers remain positive beside an independent unreadable structured title", function()
	WithFallbackSources(function(state)
		QT:GetPlayerTracker()[123] = { title = "Known Quest", objectives = { "Defeat enemies: 1/8" } }
		QT:RebuildNameplateQuestTextCache()
		state.inaccessibleValue = InaccessibleValue(state)
		state.tooltipReady = true
		for _, source in ipairs({ "structured", "questieLines", "hiddenLines" }) do
			QT:ClearNameplateQuestDetectionCache()
			QT:ClearNameplateResolvedQuestState()
			state.tooltipData = { lines = { { type = "QuestObjective", leftText = "Defeat enemies: 0/4" } } }
			if source ~= "structured" then
				state.tooltipData.lines[1] = { type = "QuestTitle", leftText = state.inaccessibleValue }
				state[source] = { "Defeat enemies: 0/4" }
			end
			QT:OnNameplateAdded("nameplate1")
			state.drain()
			Decorated(state)
			Equal(QT:GetNameplateStateStore().questStateByGuid[state.guid], true, source .. " lost independent titleless objective evidence")
			if source ~= "structured" then state[source] = {} end
		end
	end)
end)

QT:RegisterTest("party roster changes retire cached relevance while unchanged rosters do not rescan", function()
	WithPlate(function(state)
		local grouped = true
		QT.API.UnitExists = function(unit) return unit == "player" or unit == "nameplate1" or (unit == "party1" and grouped) end
		QT.API.UnitFullName = function(unit) return unit == "party1" and "Friend" or "MyPlayer", "Realm" end
		QT.API.GetRealmName = function() return "Realm" end
		QT.API.UnitClass = function() return "Mage", "MAGE" end
		QT.API.IsInRaid = function() return false end
		local title = { type = "QuestTitle", leftText = "Wolf Hunt" }
		local complete = { type = "QuestObjective", leftText = "Wolf pelts: 8/8" }
		local player = { type = "QuestPlayer", leftText = "Friend-Realm" }
		local unfinished = { type = "QuestObjective", leftText = "Wolf pelts: 7/8" }
		state.tooltipData = { lines = { title, complete, player, unfinished } }
		QT:GROUP_ROSTER_UPDATE()
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Decorated(state)
		grouped = false
		state.tooltipData = { lines = { title, complete } }
		QT:GROUP_ROSTER_UPDATE()
		state.drain()
		Undecorated(state)
		grouped = true
		state.tooltipData = { lines = { title, complete, player, unfinished } }
		QT:GROUP_ROSTER_UPDATE()
		state.drain()
		Decorated(state)
		local reads = state.reads
		QT:GROUP_ROSTER_UPDATE()
		state.drain()
		Equal(state.reads, reads, "unchanged roster must not invalidate positive relevance")
	end)
end)

QT:RegisterTest("deferred disabled cleanup cannot hide current quest visuals after reenable", function()
	WithPlate(function(state)
		local staleIcon = {
			IsForbidden = function() return true end,
			Hide = function()
				state.unsafeMutationAttempts = state.unsafeMutationAttempts + 1
				error("forbidden old icon must never be touched")
			end,
		}
		local staleUnitFrame = {}
		QT:GetNameplateStateStore().iconByUnitFrame[staleUnitFrame] = staleIcon
		QT.isEnabled = false
		QT:DisableNameplateAugmentation()
		Equal(QT.pendingNameplateVisualCleanup, true)
		QT.isEnabled = true
		QT:EnableNameplateAugmentation()
		QT:GetNameplateStateStore().textCache["Wolf Hunt"] = true
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Decorated(state)
		QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
		Decorated(state)
		state.drain()
		Decorated(state)
	end)
end)

QT:RegisterTest("reused icons and tints leave old cleanup while quarantined handles remain guarded", function()
	WithPlate(function(state)
		local forbidden, oldHides = true, 0
		local staleIcon = {
			IsForbidden = function() return forbidden end,
			Hide = function()
				if forbidden then state.unsafeMutationAttempts = state.unsafeMutationAttempts + 1 end
				assert(not forbidden, "quarantined icon must not be hidden")
				oldHides = oldHides + 1
			end,
		}
		local staleUnitFrame = {}
		QT:GetNameplateStateStore().iconByUnitFrame[staleUnitFrame] = staleIcon
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		Decorated(state)
		state.protected, QT.isEnabled = true, false
		QT:DisableNameplateAugmentation()
		Equal(QT.pendingNameplateVisualCleanup, true)
		local pending = QT:GetNameplateStateStore().pendingVisualCleanupByFrame
		assert(pending[state.icon] and pending[state.fill] and pending[state.highlight], "restricted handles must remain pending")
		QT.isEnabled, state.protected = true, false
		QT:EnableNameplateAugmentation()
		-- A deferred presenter or option refresh can reuse handles before the
		-- next cleanup event. That new presentation supersedes their old teardown.
		QT:ApplyResolvedQuestStateToNameplate(state.plate, "nameplate1", state.frame, true, false, state.guid)
		Decorated(state)
		Equal(pending[state.icon], nil)
		Equal(pending[state.fill], nil)
		Equal(pending[state.highlight], nil)
		Equal(QT:RetryPendingNameplateVisualCleanup(), false)
		Equal(oldHides, 0)
		Decorated(state)
		forbidden = false
		Equal(QT:RetryPendingNameplateVisualCleanup(), true)
		Equal(oldHides, 1)
		Decorated(state)
	end)
end)

QT:RegisterTest("ordinary health and threat events respect exhausted tooltip discovery retries", function()
	WithPlate(function(state)
		state.tooltipData = { lines = { { type = "None", leftText = "Ordinary Wolf" } } }
		QT:OnNameplateAdded("nameplate1")
		state.drain()
		local initial = state.reads
		assert(initial > 1 and initial <= 5)
		for i = 1, 100 do
			QT:HandleNameplateEvent(i % 2 == 0 and "UNIT_HEALTH" or "UNIT_THREAT_LIST_UPDATE", "nameplate1")
			state.advance(0.1)
		end
		Equal(state.reads, initial, "presentation ticks must not restart exhausted discovery")
		state.tooltipData = nil
		QT:HandleNameplateEvent("UPDATE_MOUSEOVER_UNIT")
		state.drain()
		Decorated(state)
	end)
end)

_G.QuestTogether:RecordTestModule("scripts/regression_nameplate_discovery.lua")
