-- SPDX-License-Identifier: GPL-3.0-only
-- Optional protocol-3 extension for *background* reads. The summary revision
-- certifies titles, readiness and shareability. A batch returns only counters
-- in requested order. Any log change falls back to the ordinary primary row.
local QT = _G.QuestTogether
local MAX_BYTES = 1800

local function ValidVersion(n)
	return type(n) == "number" and n > 0 and n <= 1e12 and n % 1 == 0
end

function QT:ParseObjectiveBatch(data)
	local text = data.detailBatch
	if data.knownCounterVersion and not ValidVersion(data.knownCounterVersion) then return end
	if not data.partyOnly or not data.background or data.historyQuestIds or data.knownRevision
		or type(text) ~= "string" or #text > 240 then return end
	local revision, rest = text:match("^([%w%-]+):([%d,]+)$")
	if not revision or #revision > 64 then return end
	local ids, seen = {}, {}
	for digits in (rest .. ","):gmatch("(%d*),") do
		local id = tonumber(digits)
		if not id or id < 1 or id > 1e9 or seen[id] or #ids >= QT.PARTY_DETAIL_BATCH_LIMIT then return end
		ids[#ids + 1], seen[id] = id, true
	end
	if #ids >= 2 and ids[1] == data.objectiveQuestId then return ids, revision end
end

-- Length-prefix arbitrary localized text. Nil counters, a missing objective
-- provider and a valid zero-row sample are three different observations.
local function Pack(row)
	if not row.objectives then return "-;" end
	if #row.objectives > 20 then return end
	local parts = { #row.objectives .. ";" }
	for _, o in ipairs(row.objectives) do
		local kind, text = o.kind or "", o.text
		if #kind > 32 or kind:find("[^%a]") or not text or text == "" then return end
		parts[#parts + 1] = table.concat({ kind, o.finished == nil and "-" or o.finished and "1" or "0",
			o.current or "", o.required or "", #text }, ",") .. ":" .. text
	end
	return table.concat(parts)
end

function QT:BuildObjectiveBatch(job, first)
	local summary = self:BuildRevisionedQuestCompareEntries()
	if not summary or summary.revision ~= job.batchRevision then return end
	-- The log revision owns at most one bounded encoding per quest. Always
	-- read native counters again. Only omit bytes when they still match
	-- exactly and predate the requester's oldest accepted sample.
	local state = self.questCompareLocalRevision
	if not state or state.entries ~= summary then return end
	local known = job.data.knownCounterVersion or 0
	local cache = state.counters or {}
	state.counters = cache
	if known > (state.counterVersion or 0) then known = 0 end
	local snapshot, chunks, bytes = self.questCompareSnapshot, {}, 0
	for i, id in ipairs(job.batchIds) do
		local rows = i == 1 and first or self:BuildQuestCompareResponseEntries(id)
		if snapshot ~= self.questCompareSnapshot then return end
		local chunk = rows and rows[1] and Pack(rows[1])
		if not chunk or #chunk > MAX_BYTES then break end
		local old = cache[id]
		if not old or old.text ~= chunk then
			state.counterVersion = (state.counterVersion or 0) + 1
			cache[id] = { text = chunk, version = state.counterVersion }
		elseif old.version <= known then
			chunk = "="
		end
		if bytes + #chunk > MAX_BYTES then break end
		chunks[i], bytes = chunk, bytes + #chunk
	end
	if #chunks >= 2 then return table.concat(chunks), #chunks, state.counterVersion end
end

local function ReadRow(text, at, row, id)
	local _, stop, count = text:find("^([%d%-]+);", at)
	if not stop then return end
	at = stop + 1
	if count == "-" then return at end
	count = tonumber(count)
	if not count or count < 0 or count > 20 then return end
	row.objectives, row.objectiveCount = {}, count
	for index = 1, count do
		local _, last, kind, done, have, need, size = text:find("^(%a*),([01%-]),(%d*),(%d*),(%d+):", at)
		size = tonumber(size)
		if not last or not size or size < 1 or last + size > #text or #kind > 32
			or (have ~= "" and tonumber(have) > 1e9) or (need ~= "" and tonumber(need) > 1e9) then return end
		local finished
		if done ~= "-" then finished = done == "1" end
		row.objectives[index] = { questId = id, objectiveIndex = index, text = text:sub(last+1, last+size),
			kind = kind, finished = finished, current = tonumber(have), required = tonumber(need) }
		at = last + size + 1
	end
	return at
end

function QT:UnpackObjectiveBatch(data, pending)
	local request, text = pending.batch, data.packedObjectives
	if data.counterVersion and not ValidVersion(data.counterVersion) then return end
	if not request or not pending.requiresGroup or not pending.background or data.unchanged
		or data.entries or data.revision ~= request.revision or type(text) ~= "string" or #text > MAX_BYTES
		or not data.count or data.count < 2 or data.count > #request.ids or data.count % 1 ~= 0 then return end
	local rows, at = {}, 1
	for i = 1, data.count do
		local id = request.ids[i]
		local entry = request.entries[id]
		if not entry then return end
		local row = { questId = id, questTitle = entry.questTitle, isComplete = entry.isComplete, isPushable = entry.isPushable }
		if text:sub(at, at) == "=" then
			local old = request.prior and request.prior[id]
			if not old or old.counterRevision ~= request.revision or not request.version
				or not data.counterVersion or data.counterVersion < request.version then return end
			row.objectives, row.objectiveCount = old.objectives, old.objectiveCount
			at = at + 1
		else
			at = ReadRow(text, at, row, id)
			if not at then return end
		end
		row.counterRevision, row.counterVersion = request.revision, data.counterVersion
		rows[i] = row
	end
	if at == #text + 1 then return rows end
end
