local QuestTogether = _G.QuestTogether
local L = QuestTogether.Translate
local QUEST_COMPARE_MAX_ENTRIES = 100
local QUEST_COMPARE_SNAPSHOT_LIFETIME = 1
local function SafeNumber(a, v)
	return a:SafeToNumber(v)
end
local function SafeAddonString(a, v, fallback)
	return a:SafeToString(v, fallback)
end
local function Current(a, request)
	local db = rawget(a, "db")
	return request.profile == (db and db.profile)
		and a.isEnabled
		and not a.isLoggingOut
		and not a:IsIgnoredPlayerName(request.targetName)
		and (not request.requiresGroup or a:IsGroupedSender(request.targetName))
		and (not request.receiver or not request.receiver.isCurrent or request.receiver.isCurrent())
end
function QuestTogether:BuildQuestCompareEntries()
	if self.IsWorkBlocked and self:IsWorkBlocked("quest_snapshot_refresh") then
		self:TraceDiagnostic("restricted", nil, "QCRS"); return nil, "restricted"
	end
	local entries, questLogIndices = {}, {}
	local numQuestLogEntries = SafeNumber(self, self.API.GetNumQuestLogEntries and self.API.GetNumQuestLogEntries())
	if not numQuestLogEntries or numQuestLogEntries < 0 or numQuestLogEntries ~= math.floor(numQuestLogEntries) then
		self:TraceDiagnostic("log_count", nil, "QCRS"); return nil
	end
	-- Bound reads as well as retained packets. Headers count as rows, so leave
	-- ample room above the maximum number of shareable quest entries.
	if numQuestLogEntries > QUEST_COMPARE_MAX_ENTRIES * 5 then
		self:TraceDiagnostic("log_limit", nil, "QCRS"); return nil, "limit"
	end
	local seenQuestIds = {}

	for questLogIndex = 1, numQuestLogEntries do
		local questInfo = self.API.GetQuestLogInfo and self.API.GetQuestLogInfo(questLogIndex)
		if type(questInfo) ~= "table" or not self:CanAccessTable(questInfo) then
			self:TraceDiagnostic("row_unreadable", nil, "QCRS"); return nil
		end
		if not self:CanAccessValue(questInfo.isHeader) or not self:CanAccessValue(questInfo.isHidden) then
			self:TraceDiagnostic("row_flags", nil, "QCRS"); return nil
		end
		if not questInfo.isHeader and not questInfo.isHidden then
			local questId = self:NormalizeQuestID(questInfo.questID)
			if not questId then self:TraceDiagnostic("row_id", nil, "QCRS"); return nil, "unavailable" end
			local questTitle = self:SafeTrimString(questInfo.title, "")
			if questTitle == "" then
				questTitle = self:GetLocalizedQuestTitle(questId) or self:GetQuestTitle(questId)
			end
			-- Duplicate IDs can indicate rows shifted during the scan. A receiver
			-- deduplicates IDs, so advertising duplicates would never complete.
			if seenQuestIds[questId] then
				self:TraceDiagnostic("row_duplicate", nil, "QCRS"); return nil
			end
			seenQuestIds[questId] = true
			if #entries >= QUEST_COMPARE_MAX_ENTRIES then
				self:TraceDiagnostic("quest_limit", nil, "QCRS"); return nil, "limit"
			end
			local shareableLabel = self:GetQuestShareableStatusLabel(questId)
			local isPushable
			if shareableLabel == "Yes" then
				isPushable = true
			elseif shareableLabel == "No" then
				isPushable = false
			end
			-- Blizzard's quest tracker uses QuestMixin:IsComplete(), backed by
			-- C_QuestLog.IsComplete. GetInfo/legacy title flags can disagree (for
			-- example delivery quests), so keep their flag only as a fallback.
			local complete = self:CanAccessValue(questInfo.isComplete) and questInfo.isComplete == true or false
			if type(self.API.IsQuestComplete) == "function" then
				local ok, value = pcall(self.API.IsQuestComplete, questId)
				if ok and self:CanAccessValue(value) and type(value) == "boolean" then
					complete = value
				end
			end
			entries[#entries + 1] = {
				questId = SafeAddonString(self, questId, ""),
				questTitle = questTitle,
				isComplete = complete,
				isPushable = isPushable,
			}
			questLogIndices[questId] = questLogIndex
		end
	end
	local finalCount = SafeNumber(self, self.API.GetNumQuestLogEntries and self.API.GetNumQuestLogEntries())
	if finalCount ~= numQuestLogEntries then
		self:TraceDiagnostic("log_changed", nil, "QCRS"); return nil
	end

	return entries, nil, questLogIndices
end

function QuestTogether:InvalidateQuestCompareSnapshot()
	self.questCompareSnapshotGeneration = (rawget(self, "questCompareSnapshotGeneration") or 0) + 1
	self.questCompareSnapshot = nil
	local revision = rawget(self, "questCompareLocalRevision")
	if revision then revision.sourceEntries = nil end
end

function QuestTogether:GetQuestCompareSnapshot(requireCurrentTick)
	-- Restrictions apply even to an already captured log. Never let a warm
	-- cache turn unavailable native state into a new certified response.
	if self.IsWorkBlocked and self:IsWorkBlocked("quest_snapshot_refresh") then
		return nil, "restricted"
	end
	local now = self.API.GetTime()
	local db = rawget(self, "db")
	local profile = db and db.profile
	local generation = rawget(self, "questCompareSnapshotGeneration") or 0
	local world = rawget(self, "commsWorldGeneration") or 0
	local cached = rawget(self, "questCompareSnapshot")
	if cached and cached.generation == generation and cached.world == world and cached.profile == profile
		and now >= cached.createdAt
		and (not requireCurrentTick or cached.createdAt == now)
		and ((cached.entries and now < cached.createdAt + QUEST_COMPARE_SNAPSHOT_LIFETIME)
			or (not cached.entries and now == cached.createdAt)) then
		return cached.entries and cached or nil, cached.reason
	end
	local entries, reason, questLogIndices = self:BuildQuestCompareEntries()
	if self.IsWorkBlocked and self:IsWorkBlocked("quest_snapshot_refresh") then
		return nil, "restricted"
	end
	db = rawget(self, "db")
	if generation ~= (rawget(self, "questCompareSnapshotGeneration") or 0)
		or world ~= (rawget(self, "commsWorldGeneration") or 0) or profile ~= (db and db.profile)
		or self.API.GetTime() < now then
		return nil, "pending"
	end
	local byQuestID = {}
	for _, entry in ipairs(entries or {}) do
		local id = self:NormalizeQuestID(entry.questId)
		if id then byQuestID[id] = entry end
	end
	-- Quest events invalidate immediately. The short maximum age also covers
	-- clients that deliver a native change before its corresponding event.
	-- Incomplete scans are shared only for this tick, never as an empty log.
	cached = { entries = entries, byQuestID = byQuestID, questLogIndices = questLogIndices,
		reason = reason, createdAt = now,
		generation = generation, world = world, profile = profile }
	self.questCompareSnapshot = cached
	return entries and cached or nil, reason
end

function QuestTogether:BuildRevisionedQuestCompareEntries(objectiveQuestId, requireCurrentTick)
	local entries, reason = self:BuildQuestCompareResponseEntries(objectiveQuestId, requireCurrentTick)
	if not entries or objectiveQuestId then
		return entries, reason
	end
	local previous, now = rawget(self, "questCompareLocalRevision"), self.API.GetTime()
	local generation = rawget(self, "commsWorldGeneration") or 0
	local db = rawget(self, "db")
	local profile = db and db.profile
	local previousCurrent = previous and previous.generation == generation
		and previous.profile == profile and now >= previous.createdAt
	if previousCurrent and previous.sourceEntries == entries then
		return previous.entries
	end
	local fields = {}
	for _, entry in ipairs(entries) do
		fields[#fields + 1] = table.concat({
			tostring(entry.questId),
			tostring(#(entry.questTitle or "")) .. ":" .. (entry.questTitle or ""),
			entry.isComplete and "1" or "0",
			entry.isPushable == nil and "?" or (entry.isPushable and "1" or "0"),
		}, ",")
	end
	table.sort(fields)
	local fingerprint = table.concat(fields, ";")
	if previousCurrent and previous.fingerprint == fingerprint then
		previous.sourceEntries = entries
		return previous.entries
	end
	self.questCompareRevisionSequence = (rawget(self, "questCompareRevisionSequence") or 0) + 1
	local revision = string.format(
		"%.0f-%.0f-%d-%.0f",
		self:GetAnnouncementServerTime() or 0,
		math.floor(now * 1000),
		self.API.Random(1, 1000000000),
		self.questCompareRevisionSequence
	)
	local copy = {}
	for index, entry in ipairs(entries) do
		copy[index] = {
			questId = entry.questId,
			questTitle = entry.questTitle,
			isComplete = entry.isComplete,
			isPushable = entry.isPushable,
		}
	end
	copy.revision = revision
	self.questCompareLocalRevision =
		{ entries = copy, sourceEntries = entries, fingerprint = fingerprint, createdAt = now,
			generation = generation, profile = profile }
	return copy
end

function QuestTogether:GetPendingQuestCompare(id)
	return self.pendingQuestCompareRequests and self.pendingQuestCompareRequests[id]
end

-- Allow time for transport admission and both repairs, without spending
-- the entire large-transfer lifetime waiting on a silent peer.
function QuestTogether:IsPartyQuestResponseStalled(progress, now)
	if progress.lastProgressAt then return now - progress.lastProgressAt >= 50 end
	if progress.acceptedAt then return now - progress.acceptedAt >= 30 end
	return now - progress.startedAt >= 60
end

-- Both owners must still agree. A pending table alone cannot deliver a reply.
function QuestTogether:GetLiveQuestCompare(id)
	local pending = id and self:GetPendingQuestCompare(id)
	if not pending then return nil end
	local progress = self:GetCommunicationRequestProgress(id, pending)
	if progress then return pending, progress end
end

function QuestTogether:GetQuestCompareCommunicationDiagnostics()
	local now = self:SafeToNumber(self.API and self.API.GetTime and self.API.GetTime()) or 0
	local result = {
		pendingRequests = 0,
		pendingSnapshots = 0,
		pendingObjectives = 0,
		pendingHistory = 0,
		oldestRequestAge = 0,
		responseJobs = 0,
		responseJobsPreparing = 0,
		responseJobsSubmitted = 0,
		oldestResponseJobAge = 0,
		viewActive = false,
		viewTargeted = false,
		viewLocalLoading = false,
		viewRemoteLoading = 0,
		viewRemoteReady = 0,
		viewRemoteTimeout = 0,
		viewRemoteUnavailable = 0,
		viewOrphanedLoads = 0,
	}
	local session = rawget(self, "partyQuestCompareSession")
	if session then
		result.viewActive, result.viewTargeted = true, session.mode == "target"
		for _, member in ipairs(session.members) do
			local display = self:GetPartyQuestDisplayState(member)
			if member.isLocal then
				result.viewLocalLoading = display == "loading"
			elseif display == "loading" then
				result.viewRemoteLoading = result.viewRemoteLoading + 1
				if (member.requestId and not self:GetLiveQuestCompare(member.requestId))
					or (member.requesting and now - (member.lastRequest or 0) >= 2)
					or (not member.syncOwned and not member.requesting and not member.requestId) then
					result.viewOrphanedLoads = result.viewOrphanedLoads + 1
				end
			elseif member.state == "ready" then
				result.viewRemoteReady = result.viewRemoteReady + 1
			elseif member.state == "timeout" then
				result.viewRemoteTimeout = result.viewRemoteTimeout + 1
			else
				result.viewRemoteUnavailable = result.viewRemoteUnavailable + 1
			end
		end
	end
	for _, pending in pairs(rawget(self, "pendingQuestCompareRequests") or {}) do
		result.pendingRequests = result.pendingRequests + 1
		local key = pending.historyQuestIds and "pendingHistory"
			or pending.objectiveQuestId and "pendingObjectives" or "pendingSnapshots"
		result[key] = result[key] + 1
		local startedAt = self:SafeToNumber(pending.startedAt) or now
		result.oldestRequestAge = math.max(result.oldestRequestAge, math.max(0, now - startedAt))
		if result.pendingRequests >= 128 then break end
	end
	for _, job in pairs(rawget(self, "questCompareResponseCache") or {}) do
		result.responseJobs = result.responseJobs + 1
		local key = job.submitted and "responseJobsSubmitted" or "responseJobsPreparing"
		result[key] = result[key] + 1
		local startedAt = self:SafeToNumber(job.startedAt) or now
		result.oldestResponseJobAge = math.max(result.oldestResponseJobAge, math.max(0, now - startedAt))
		if result.responseJobs >= 16 then break end
	end
	return result
end

function QuestTogether:ClearPendingQuestCompare(id, pending, reason)
	if self.pendingQuestCompareRequests and self.pendingQuestCompareRequests[id] == pending then
		self.pendingQuestCompareRequests[id] = nil
	end
	self:CancelCommRequest(id, reason or "completed")
end

-- A response is one immutable object. No rows become visible until all fragments,
-- schema checks and the requested revision have been validated.
function QuestTogether:HandleQuestCompareResponse(data, sender)
	local pending = self:GetPendingQuestCompare(data.requestId)
	if not pending or pending.targetName ~= sender or not Current(self, pending) then
		self:TraceDiagnostic("request_mismatch", sender, "QCRS"); return false
	end
	if pending.historyQuestIds then
		return self:HandleQuestHistoryResponse(data, pending)
	elseif data.historyStates then
		self:TraceDiagnostic("history_mismatch", sender, "QCRS"); return false
	end
	if data.objectiveQuestId ~= pending.objectiveQuestId then
		self:TraceDiagnostic("objective_mismatch", sender, "QCRS"); return false
	end
	local entries, order = {}, {}
	local packed = data.packedObjectives
	if packed then
		data.entries = self:UnpackObjectiveBatch(data, pending)
		if not data.entries then self:TraceDiagnostic("invalid_entry", sender, "QCRS"); return false end
	end
	if data.unchanged then
		if
			pending.objectiveQuestId
			or not pending.previousEntries
			or data.revision ~= pending.knownRevision
			or data.count ~= #pending.previousOrder
			or (data.entries and #data.entries > 0)
		then
			self:TraceDiagnostic("revision_mismatch", sender, "QCRS"); return false
		end
		entries, order = pending.previousEntries, pending.previousOrder
	else
		if type(data.entries) ~= "table" or #data.entries > 100 or data.count ~= #data.entries then
			self:TraceDiagnostic("count_mismatch", sender, "QCRS"); return false
		end
		if pending.objectiveQuestId and not packed and #data.entries > 1 then
			self:TraceDiagnostic("excess_entries", sender, "QCRS"); return false
		end
		for _, row in ipairs(data.entries) do
			local id = self:NormalizeQuestID(row.questId)
			if
				not id
				or entries[id]
				or (pending.objectiveQuestId and id ~= pending.objectiveQuestId and not packed)
				or type(row.questTitle) ~= "string"
				or row.questTitle == ""
			then
				self:TraceDiagnostic("invalid_entry", sender, "QCRS"); return false
			end
			if row.objectives then
				if not pending.objectiveQuestId or row.objectiveCount ~= #row.objectives then
					self:TraceDiagnostic("objective_count", sender, "QCRS"); return false
				end
				for index, objective in ipairs(row.objectives) do
					if
						objective.questId ~= id
						or objective.objectiveIndex ~= index
						or not objective.text
						or objective.text == ""
						or (objective.current and (objective.current < 0 or objective.current % 1 ~= 0))
						or (objective.required and (objective.required < 0 or objective.required % 1 ~= 0))
					then
						self:TraceDiagnostic("invalid_objective", sender, "QCRS"); return false
					end
				end
			elseif row.objectiveCount then
				self:TraceDiagnostic("missing_objectives", sender, "QCRS"); return false
			end
			row.senderName = sender
			row.classFile = data.classFile
			entries[id], order[#order + 1] = row, id
		end
	end
	self:TraceDiagnostic(pending.objectiveQuestId and "detail" or "summary", sender, "QCRS", nil, #order)
	self:ClearPendingQuestCompare(data.requestId, pending)
	for _, id in ipairs(order) do
		if pending.receiver then
			pending.receiver.onEntry(entries[id])
		elseif self.PrintQuestCompareMessage then
			self:PrintQuestCompareMessage(sender, entries[id], data.classFile)
		end
	end
	if pending.receiver then
		pending.receiver.onDone(true, true, data.classFile, data.revision, data.supportsQuestHistory == true, data.supportsDetailBatch == true)
	elseif self.PrintQuestCompareDone then
		self:PrintQuestCompareDone(sender, #order, data.classFile)
	end
	return true
end

-- Route selection and admission can both fail during native group transitions.
-- Retire only work created by this exact submission, even on a synchronous error.
function QuestTogether:StartQuestComparison(name, grouped, receiver)
	local ok, sent, id = pcall(function()
		receiver.routes = self:GetQuestCompareRoutes(name, grouped)
		if not receiver.routes or not receiver.routes[1] then return false end
		return self:RequestQuestCompare(name, receiver)
	end)
	if ok then return sent, id end
	for key, pending in pairs(self.pendingQuestCompareRequests or {}) do
		if pending.receiver == receiver then self:ClearPendingQuestCompare(key, pending, "cancelled") end
	end
	self:RecordDiagnosticError("quest_compare_submit", sent)
	return false
end

local comparisonErrors = { unavailable = true, invalid = true, oversize = true, limit = true, cancelled = true }
function QuestTogether:RequestQuestCompare(speakerName, receiver)
	local target = self:NormalizeMemberName(speakerName)
	if not self.isEnabled or not target or self:IsIgnoredPlayerName(target) then
		return false
	end
	if receiver and receiver.historyQuestIds and (receiver.objectiveQuestId or receiver.knownRevision
		or not self:ValidateQuestHistoryQuery(receiver.historyQuestIds)) then
		return false
	end
	if self:IsSelfSender(target) then
		-- Local completion reads have their own bounded runtime cadence; do not
		-- route a history-only receiver through the active-log callbacks.
		if receiver and receiver.historyQuestIds then
			return false
		end
		local entries = self:BuildQuestCompareEntries()
		if not entries then
			return false
		end
		for _, entry in ipairs(entries) do
			if receiver then
				receiver.onEntry(entry)
			else
				self:PrintQuestCompareMessage(target, entry, self:GetPlayerClassFile())
			end
		end
		if receiver then
			receiver.onDone(true, true, self:GetPlayerClassFile())
		else
			self:PrintQuestCompareDone(target, #entries, self:GetPlayerClassFile())
		end
		return true
	end
	local id = self:BuildChannelRequestId("qcmp")
	local routes = receiver and receiver.routes or self:GetQuestCompareRoutes(target, false)
	local db = rawget(self, "db")
	local pending = {
		profile = db and db.profile,
		targetName = target,
		receiver = receiver,
		startedAt = self.API.GetTime(),
		objectiveQuestId = receiver and receiver.objectiveQuestId,
		batch = receiver and receiver.batch,
		historyQuestIds = receiver and receiver.historyQuestIds,
		requiresGroup = routes[1] and routes[1].requiresGroup,
		classFile = self:GetGroupedSenderClassFile(target),
		background = receiver and receiver.background == true,
	}
	if
		receiver
		and type(receiver.knownRevision) == "string"
		and #receiver.knownRevision <= 64
		and receiver.previousEntries
		and not receiver.objectiveQuestId
	then
		local entries, order = {}, {}
		for key, entry in pairs(receiver.previousEntries) do
			local qid = self:NormalizeQuestID(key)
			if qid and type(entry) == "table" and self:NormalizeQuestID(entry.questId) == qid then
				local copy = {}
				for k, v in pairs(entry) do
					copy[k] = v
				end
				entries[qid], order[#order + 1] = copy, qid
			end
		end
		if #order <= 100 then
			pending.knownRevision, pending.previousEntries, pending.previousOrder =
				receiver.knownRevision, entries, order
		end
	end
	self.pendingQuestCompareRequests = self.pendingQuestCompareRequests or {}
	self.pendingQuestCompareRequests[id] = pending
	local function Active()
		return self:GetPendingQuestCompare(id) == pending and Current(self, pending)
	end
	local function Expire(reason)
		if self:GetPendingQuestCompare(id) ~= pending then
			return
		end
		self.pendingQuestCompareRequests[id] = nil
		local currentDB = rawget(self, "db")
		if pending.profile ~= (currentDB and currentDB.profile) then return end
		if receiver then
			receiver.onTimeout((not reason or reason == "expired") and "timeout" or comparisonErrors[reason] and reason or "unavailable")
		elseif self.isEnabled then
			self:RecordDiagnosticWarning("quest_compare",
				string.format(L("Quest comparison timed out (%d quests received)."), 0))
		end
	end
	local ok = self:Request("QCMP", {
		requestId = id,
		targetName = target,
		objectiveQuestId = pending.objectiveQuestId,
		detailBatch = pending.batch and pending.batch.wire,
		knownCounterVersion = pending.batch and pending.batch.version,
		knownRevision = pending.knownRevision,
		partyOnly = pending.requiresGroup == true,
		historyQuestIds = pending.historyQuestIds,
		background = pending.background or nil,
	}, routes, { owner = pending, isCurrent = Active, onExpire = Expire,
		priority = pending.background and "background" or nil })
	if not ok then
		self.pendingQuestCompareRequests[id] = nil
		return false
	end
	if not receiver and self.PrintQuestCompareStart then
		self:PrintQuestCompareStart(target, pending.classFile)
	end
	return true, id
end

function QuestTogether:HandleQuestCompareRequest(data)
	local sender = self:NormalizeMemberName(data.requesterName)
	if
		not self.isEnabled
		or not sender
		or self:IsIgnoredPlayerName(sender)
		or self:NormalizeMemberName(data.targetName) ~= self:NormalizeMemberName(self:GetPlayerFullName())
	then
		self:TraceDiagnostic("target_mismatch", sender, "QCMP"); return false
	end
	local ids, revision
	if data.detailBatch then
		ids, revision = self:ParseObjectiveBatch(data)
		if not ids or not self:IsGroupedSender(sender) then
			self:TraceDiagnostic("invalid_entry", sender, "QCMP")
			return false
		end
	end
	if data.historyQuestIds and (data.objectiveQuestId or data.knownRevision
		or not self:ValidateQuestHistoryQuery(data.historyQuestIds)) then
		self:TraceDiagnostic("invalid_history", sender, "QCMP"); return false
	end
	local now = self.API.GetTime()
	local cache = rawget(self, "questCompareResponseCache")
	if not cache then
		cache = {}
		self.questCompareResponseCache = cache
	end
	local key = sender .. ":" .. data.requestId
	local existing = cache[key]
	if existing and now >= existing.startedAt and now < existing.expiresAt then
		return true
	end
	local count = 0
	for id, row in pairs(cache) do
		if now < row.startedAt or now >= row.expiresAt then
			cache[id] = nil
		else
			count = count + 1
		end
	end
	if count >= 16 then
		self:TraceDiagnostic("response_capacity", sender, "QCMP"); return false
	end
	local db = rawget(self, "db")
	local job = {
		profile = db and db.profile,
		data = data,
		targetName = sender,
		requiresGroup = data.partyOnly == true,
		batchIds = ids, batchRevision = revision,
		startedAt = now,
		expiresAt = now + 180,
		nextAttempt = now,
		attempts = 0,
		generation = rawget(self, "commsWorldGeneration") or 0,
	}
	self:TraceDiagnostic("request", sender, "QCMP")
	cache[key] = job
	self:ProgressQuestCompareResponses(now)
	return true
end
function QuestTogether:ProgressQuestCompareResponses(now)
	local cache = rawget(self, "questCompareResponseCache")
	local historyBudget = 16
	for key, job in pairs(cache or {}) do
		if
			now < job.startedAt
			or now >= job.expiresAt
			or not Current(self, job)
			or job.generation ~= (rawget(self, "commsWorldGeneration") or 0)
		then
			cache[key] = nil
		elseif not job.submitted and now >= job.nextAttempt then
			job.nextAttempt = now + 1
			local entries, reason
			if job.data.historyQuestIds then
				local used
				entries, reason, used = self:ProgressQuestHistoryResponse(job, math.min(8, historyBudget))
				historyBudget = historyBudget - used
			else
				-- An explicit refresh asks for a new baseline even if native
				-- quest events have not arrived yet. Same-frame callers can
				-- still share that capture; background/conditional work may
				-- reuse the short event-invalidated cache across frames.
				local requireCurrentTick = not job.data.objectiveQuestId
					and not job.data.background and not job.data.knownRevision
				entries, reason = self:BuildRevisionedQuestCompareEntries(job.data.objectiveQuestId, requireCurrentTick)
			end
			if entries then
				local packed, count, version
				if job.batchIds then packed, count, version = self:BuildObjectiveBatch(job, entries) end
				local unchanged = entries.revision ~= nil and entries.revision == job.data.knownRevision
				local response = {
					requestId = job.data.requestId,
					snapshotId = self:BuildChannelRequestId("snapshot"),
					revision = entries.revision,
					unchanged = unchanged,
					classFile = self:GetPlayerClassFile(),
					objectiveQuestId = job.data.objectiveQuestId,
					count = job.historyStates and #job.historyStates or #entries,
					entries = unchanged and {} or entries,
					supportsQuestHistory = true,
					historyStates = job.historyStates,
					supportsDetailBatch = job.requiresGroup and not job.data.objectiveQuestId and not job.historyStates or nil,
				}
				if packed then
					response.packedObjectives, response.count, response.counterVersion = packed, count, version
					response.entries, response.revision = nil, job.batchRevision
				end
				job.expiresAt = job.startedAt + 600
				local ok, status = self:Respond(
					"QCRS",
					response,
					self:GetQuestCompareRoutes(job.targetName, job.requiresGroup),
					{
						owner = job,
						priority = job.data.background and "background" or nil,
						startedAt = job.startedAt,
						expires = job.expiresAt,
						isCurrent = function()
							return self.questCompareResponseCache == cache
								and Current(self, job)
								and job.generation == (rawget(self, "commsWorldGeneration") or 0)
						end,
						onComplete = function(accepted, result)
							job.result = result
							job.accepted = accepted
							if result ~= "capacity" and cache[key] == job then
								cache[key] = nil
							end
						end,
					}
				)
				if ok then
					job.submitted = true
				elseif status == "oversize" or status == "invalid" then
					job.submitted = true
					job.result = status
					self:RecordCommsDiagnostic("failedComparisons", status)
					self:Respond(
						"ERROR",
						{ requestId = job.data.requestId, operation = "QCMP", code = status },
						self:GetQuestCompareRoutes(job.targetName, job.requiresGroup),
						{ owner = job, isCurrent = function()
							return self.questCompareResponseCache == cache and Current(self, job)
								and job.generation == (rawget(self, "commsWorldGeneration") or 0)
						end }
					)
					cache[key] = nil
				end
			elseif reason ~= "restricted" and reason ~= "pending" then
				job.attempts = job.attempts + 1
				if job.attempts >= 5 then
					job.submitted = true
					job.result = reason or "unavailable"
					self:Respond(
						"ERROR",
						{ requestId = job.data.requestId, operation = "QCMP", code = job.result },
						self:GetQuestCompareRoutes(job.targetName, job.requiresGroup),
						{ owner = job, isCurrent = function()
							return self.questCompareResponseCache == cache and Current(self, job)
								and job.generation == (rawget(self, "commsWorldGeneration") or 0)
						end }
					)
					cache[key] = nil
				end
			end
		end
	end
end
