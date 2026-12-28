-- SPDX-License-Identifier: GPL-3.0-only
-- Native aura, heal and resurrection observations only; no network event can request an emote.
local QT = _G.QuestTogether
local Emotes = QT.FriendlyEmotes
local MAX_AURAS, MAX_PENDING, MAX_COOLDOWNS = 256, 4, 64
local CASTER_COOLDOWN, GLOBAL_COOLDOWN, EXPIRY = 300, 15, 10

local function Number(a, value)
	local n = a:SafeToNumber(value)
	if n and n == n and n >= 0 and n < math.huge then
		return n
	end
end
local function Text(a, value, limit)
	if
		a:CanAccessValue(value)
		and type(value) == "string"
		and #value > 0
		and #value <= limit
		and not value:find("[%z\1-\31\127]")
	then
		return value
	end
end
local function Call(a, method, ...)
	local fn = a.API and a.API[method]
	if type(fn) ~= "function" then
		return
	end
	local ok, value = pcall(fn, ...)
	if ok then
		return value
	end
end
local function Active(a)
	return a.isEnabled
		and not a.isLoggingOut
		and not a.isLeavingWorld
		and not a.isRunningTests
		and not a.suppressLocalAnnouncementDisplayDuringTests
		and a:GetOption("autoThankBuffs") == true
end
local function Restricted(a)
	return a:IsRuntimeRestrictionTypeActive("chat")
end
local function Snapshot(a)
	local rows = Call(a, "GetAutoThanksAuras")
	if not a:CanAccessTable(rows) or type(rows) ~= "table" or #rows > MAX_AURAS then
		return
	end
	local byID, ordered = {}, {}
	for i = 1, #rows do
		local row = rows[i]
		if not a:CanAccessTable(row) or type(row) ~= "table" then
			return
		end
		local id = Number(a, row.id)
		if not id or id == 0 or id ~= math.floor(id) or byID[id] then
			return
		end
		local guid = Text(a, row.guid, 64)
		if guid and not guid:match("^Player%-%d+%-%x+$") then
			guid = nil
		end
		local clean = {
			id = id,
			guid = guid,
			duration = Number(a, row.duration),
			unit = Text(a, row.unit, 40),
			name = Text(a, row.name, 120),
		}
		byID[id], ordered[#ordered + 1] = clean, clean
	end
	return byID, ordered
end
local function ClearObservation(s)
	s.baseline, s.pending, s.dirty, s.resurrection = nil, {}, true, nil
end
local function Random(a, low, high)
	local value = Number(a, Call(a, "Random", low, high))
	if value and value >= low and value <= high and value == math.floor(value) then
		return value
	end
	return low
end
local function PendingAura(s, pending)
	local found
	for id in pairs(pending.ids) do
		local aura = s.baseline and s.baseline[id]
		if aura and aura.guid == pending.guid and aura.duration and aura.duration >= 60 then
			if not found or id < found.id then
				found = aura
			end
		else
			pending.ids[id] = nil
		end
	end
	return pending.help or found
end

function QT:ResetAutoThanks()
	self.autoThanksState = nil
end
function QT:SuspendAutoThanks()
	local s = rawget(self, "autoThanksState")
	if s then
		ClearObservation(s)
		self:WakeFeature("Audio","UpdateAutoThanks",self.API.GetTime()+.2)
	end
end
function QT:PLAYER_REGEN_DISABLED()
	self:UpdateQTAudio()
	self:DismissManagedWindowsForCombat()
end
function QT:InitializeAutoThanks()
	self:ResetAutoThanks()
	if not Active(self) then
		return false
	end
	self.autoThanksState = { profile = self.db and self.db.profile, pending = {}, cooldowns = {}, dirty = true }
	Call(self, "InstallAutoThanksResurrectionHooks")
	self:WakeFeature("Audio","UpdateAutoThanks",self.API.GetTime()+.2)
	return true
end
function QT:UNIT_AURA(_, unit)
	if not self:CanAccessValue(unit) or unit ~= "player" then
		return
	end
	local s = rawget(self, "autoThanksState")
	if s then
		if Restricted(self) then
			ClearObservation(s)
		else
			s.dirty = true
			self:WakeFeature("Audio","UpdateAutoThanks",self.API.GetTime()+.2)
		end
	end
end
-- All gratitude shares the existing bounded queue and cooldowns. Native help
-- events do not depend on an aura still being present when the pause ends.
function QT:QueueAutoThanksHelp(source)
	local s = rawget(self, "autoThanksState")
	if not s or not Active(self) or Restricted(self) or s.profile ~= (self.db and self.db.profile)
		or not self:CanAccessTable(source) then return end
	local name, guid = Text(self, source.name, 120), Text(self, source.guid, 64)
	local now = Number(self, Call(self, "GetTime"))
	if not name or not now or (s.nextAllowed and now < s.nextAllowed) then return end
	local key = guid or ("name:" .. name)
	if (s.cooldowns[key] and now < s.cooldowns[key])
		or (s.cooldowns["name:" .. name] and now < s.cooldowns["name:" .. name]) then return end
	local count, cooldownCount = 0, 0
	for _ in pairs(s.pending) do count = count + 1 end
	for _, expires in pairs(s.cooldowns) do if expires > now then cooldownCount = cooldownCount + 1 end end
	if cooldownCount >= MAX_COOLDOWNS then return end
	local pending = s.pending[key]
	if not pending then
		if count >= MAX_PENDING then return end
		pending = { id = 0, ids = {}, guid = key,
			due = now + Random(self, 2000, 4000) / 1000, expires = now + EXPIRY }
		s.pending[key] = pending
		self:WakeFeature("Audio","UpdateAutoThanks",self.API.GetTime()+.2)
	end
	pending.help = { name = name, guid = guid }
end
function QT:CanObserveAutoThanksHealing()
	return Call(self, "CanObserveAutoThanksHealing") == true
end
function QT:COMBAT_LOG_EVENT_UNFILTERED()
	if not rawget(self, "autoThanksState") or not Active(self) then return end
	local source = Call(self, "GetAutoThanksCombatHelp")
	if source then self:QueueAutoThanksHelp(source) end
end
function QT:RESURRECT_REQUEST(_, name)
	local s = rawget(self, "autoThanksState")
	if not s then return end
	s.resurrection = nil
	if not Active(self) or Restricted(self) or Call(self, "IsAutoThanksPlayerDead") ~= true then return end
	local source = Call(self, "GetAutoThanksResurrectionSource", name)
	local now = Number(self, Call(self, "GetTime"))
	if source and now then s.resurrection = { source = source, expires = now + 120 } end
end
function QT:AcceptAutoThanksResurrection()
	local s = rawget(self, "autoThanksState")
	if s and s.resurrection and Active(self) and not Restricted(self) then
		local now = Number(self, Call(self, "GetTime"))
		if now then
			s.resurrection.accepted = true
			self:WakeFeature("Audio","UpdateAutoThanks",now+.2)
			s.resurrection.expires = math.min(s.resurrection.expires, now + 15)
		end
	end
end
function QT:CancelAutoThanksResurrection()
	local s = rawget(self, "autoThanksState")
	if s then s.resurrection = nil end
end
function QT:UpdateAutoThanks()
	local s = rawget(self, "autoThanksState")
	if not s then
		return
	end
	if not Active(self) or s.profile ~= (self.db and self.db.profile) then
		self:ResetAutoThanks()
		return
	end
	local now = Number(self, Call(self, "GetTime"))
	if not now or s.lastTime and now < s.lastTime then
		ClearObservation(s)
		s.cooldowns, s.nextAllowed, s.lastTime = {}, nil, now
		return
	end
	s.lastTime = now
	if Restricted(self) then
		ClearObservation(s)
		return
	end
	local resurrection = s.resurrection
	if resurrection then
		if now > resurrection.expires then s.resurrection = nil
		elseif resurrection.accepted and Call(self, "IsAutoThanksPlayerDead") == false then
			s.resurrection = nil
			self:QueueAutoThanksHelp(resurrection.source)
		end
	end
	local cooldownCount = 0
	for guid, untilTime in pairs(s.cooldowns) do
		if now >= untilTime then
			s.cooldowns[guid] = nil
		else
			cooldownCount = cooldownCount + 1
		end
	end
	if s.dirty then
		s.dirty = false
		local current, ordered = Snapshot(self)
		if not current then
			-- A later complete sample is a silent baseline, never a set of new buffs.
			s.baseline = nil
			for guid, pending in pairs(s.pending) do
				pending.ids = {}
				if not pending.help then s.pending[guid] = nil end
			end
		end
		local previous = s.baseline
		s.baseline = current
		if current and previous and (not s.nextAllowed or now >= s.nextAllowed) and cooldownCount < MAX_COOLDOWNS then
			local pendingCount = 0
			for _ in pairs(s.pending) do
				pendingCount = pendingCount + 1
			end
			for _, row in ipairs(ordered) do
				if
					not previous[row.id]
					and row.guid
					and row.duration
					and row.duration >= 60
					and not s.cooldowns[row.guid]
					and (not row.name or not s.cooldowns["name:" .. row.name])
				then
					local pending = s.pending[row.guid]
					if pending then
						pending.ids[row.id] = true
					elseif pendingCount < MAX_PENDING then
						s.pending[row.guid] = {
							id = row.id,
							ids = { [row.id] = true },
							guid = row.guid,
							due = now + Random(self, 2000, 4000) / 1000,
							expires = now + EXPIRY,
						}
						pendingCount = pendingCount + 1
					end
				end
			end
		end
	end
	local candidate
	for guid, pending in pairs(s.pending) do
		if now > pending.expires or not PendingAura(s, pending) then
			s.pending[guid] = nil
		elseif
			now >= pending.due
			and (
				not candidate
				or pending.due < candidate.due
				or pending.due == candidate.due and pending.id < candidate.id
			)
		then
			candidate = pending
		end
	end
	if not candidate then
		return
	end
	s.pending[candidate.guid] = nil
	if s.nextAllowed and now < s.nextAllowed or s.cooldowns[candidate.guid] then
		return
	end
	-- One fresh scan at action time handles a lost/coalesced removal event or
	-- newly inaccessible aura data. It never creates more gratitude candidates.
	local evidence = candidate.help
	if not evidence then
		local current = Snapshot(self)
		if not current then ClearObservation(s); return end
		s.baseline = current
		evidence = PendingAura(s, candidate)
	end
	if not evidence then return end
	local target
	if candidate.help then
		if Call(self, "IsAutoThanksPlayerDead") ~= false then return end
		target = Text(self, Call(self, "GetAutoThanksHelpTarget", evidence), 120)
	else
		-- Tokens can be recycled during the pause; check native identity again.
		target = Text(self, Call(self, "GetAutoThanksTarget", candidate.guid, evidence.unit, evidence.name), 120)
	end
	if
		not target
		or rawget(self, "autoThanksState") ~= s
		or s.profile ~= (self.db and self.db.profile)
		or not Active(self)
		or Restricted(self)
	then
		return
	end
	local checked, ignored = pcall(self.IsIgnoredPlayerName, self, target)
	if not checked or not self:CanAccessValue(ignored) or ignored ~= false then
		return
	end
	local excluded = Emotes.Exclusions(self, "autoThankBuffs")
	local emote = Emotes.Pick(self.API.Random, function(value) return self:CanAccessValue(value) end, excluded)
	if not emote then return end
	if
		rawget(self, "autoThanksState") ~= s
		or s.profile ~= (self.db and self.db.profile)
		or not Active(self)
		or Restricted(self)
	then
		return
	end
	-- Reserve the cooldown before crossing the native boundary. Failed attempts
	-- are never retried as a burst of social actions.
	s.nextAllowed, s.cooldowns[candidate.guid] = now + GLOBAL_COOLDOWN, now + CASTER_COOLDOWN
	s.cooldowns["name:" .. target] = now + CASTER_COOLDOWN
	s.pending = {}
	-- Retain only bounded outcome fields, never recipient identities or native
	-- error text. A nonthrowing call is not proof of visible emote delivery.
	s.attempts = math.min((s.attempts or 0) + 1, 1000000)
	s.lastAttempt, s.lastEmote = now, emote
	local ok, attempted, outcome, performedEmote = pcall(self.API.PerformAutoThanks, emote, target, excluded)
	performedEmote = ok and Text(self, performedEmote, 16) or nil
	if Emotes.Contains(performedEmote) then
		s.lastEmote = performedEmote
	end
	s.lastResult = ok and (Text(self, outcome, 64) or (attempted == true and "attempted" or "not_attempted")) or "adapter_error"
end
