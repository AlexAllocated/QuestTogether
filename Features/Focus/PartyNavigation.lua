-- One small-party snapshot owns focus, native waypoint and follow intent.
-- No public-channel traffic or per-feature timers. Only follow intent persists.
local QT = _G.QuestTogether
local L = QT.Translate
local TTL = 90
local function Now(a)
	return a:SafeToNumber(a.API.GetTime and a.API.GetTime()) or 0
end
local function Number(a, v, lo, hi)
	v = a:SafeToNumber(v)
	return v and v >= lo and v <= hi and v == math.floor(v) and v or nil
end
local function Name(a, v)
	if not a:CanAccessValue(v) or type(v) ~= "string" or #v > 120 or v:find("[%c|,]") then
		return nil
	end
	return a:NormalizeMemberName(v)
end
local function Changed(a)
	if a.QueuePartyQuestCompareRender and rawget(a, "partyQuestCompareSession") then
		a:QueuePartyQuestCompareRender()
	end
end
function QT:GetPartyNavigationRoute()
	if not self.isEnabled or self.isLoggingOut or not self.API.IsInRaid or self.API.IsInRaid() then
		return nil
	end
	local route = self:GetGroupAnnouncementDistribution()
	if route ~= "PARTY" and route ~= "INSTANCE_CHAT" then
		return nil
	end
	local count = 0
	for _ in pairs(self.partyMembers or {}) do
		count = count + 1
	end
	return count >= 2 and count <= 5 and route or nil
end
-- Saved per character, not per options profile. Never persist a peer snapshot:
-- a restored follow waits for current, validated group navigation data.
local function FollowStore(a)
	local db = rawget(a, "db")
	local owner = rawget(a, "activeCharacterKey")
	if type(db) ~= "table" or type(db.global) ~= "table" or type(owner) ~= "string" then
		return nil
	end
	if type(db.global.partyQuestFollowByCharacter) ~= "table" then
		db.global.partyQuestFollowByCharacter = {}
	end
	return db.global.partyQuestFollowByCharacter, owner
end
function QT:SavePartyQuestFollow(name)
	local store, owner = FollowStore(self)
	if store then
		store[owner] = name and Name(self, name) or nil
	end
end
function QT:GetPartyNavigationState()
	local s = rawget(self, "partyNavigationState")
	if not s then
		s = {
			peers = {},
			seen = {},
			sequence = 0,
			hello = true,
			nextSend = Now(self) + 0.25,
		}
		local store, owner = FollowStore(self)
		local target = store and Name(self, store[owner])
		if target and not self:IsSelfSender(target) then
			s.following, s.resuming, s.followStatus = target, true, L("Waiting for quest focus")
			s.followToken = {}
		elseif store then
			store[owner] = nil
		end
		self.partyNavigationState = s
	end
	return s
end
function QT:QueuePartyNavigationUpdate()
	if not self:GetPartyNavigationRoute() then
		return
	end
	local s = self:GetPartyNavigationState()
	s.dirtyAt = s.dirtyAt or (Now(self) + 0.25)
end
function QT:StopPartyQuestFollow()
	return self:GetPartyFocusController():Stop()
end
function QT:GetAutomaticLeaderFocusTarget()
	if self:GetOption("automaticLeaderFocus") ~= true or not self:GetPartyNavigationRoute() then return false end
	local getter = self.API.GetPartyVisualLeaderUnit
	local ok, unit = pcall(getter or function() end)
	if not ok or not self:CanAccessValue(unit) or type(unit) ~= "string" then return true end
	if unit == "player" then return false end
	if not unit:match("^party[1-4]$") then return false end
	local name = Name(self, self:GetUnitFullName(unit))
	if not name or not self:IsGroupedSender(name) or self:IsIgnoredPlayerName(name) then return true end
	local connected = self.API.IsPartyFocusUnitConnected
	if connected and connected(unit) ~= true then return true, name, false end
	local peer = self:GetPartyNavigationPeer(name)
	local usable = peer and peer.questID > 0 and self.API.IsOnQuest(peer.questID) == true
	return true, name, usable == true
end
function QT:ExplainAutomaticLeaderFocus()
	self:Print(L("Turn off Automatically follow the party leader's quest focus in QT settings to stop following or choose another person."))
end
function QT:IsPartyFocusChangeLocked()
	if rawget(self, "nativePartyFocusOwner") then return false end
	local governed, leader, usable = self:GetAutomaticLeaderFocusTarget()
	return governed and usable and not self:WouldPartyQuestFollowCycle(leader) or false
end
function QT:ReconcileAutomaticLeaderFocus()
	local controller = self:GetPartyFocusController()
	controller:ReconcileAutomatic()
	controller:Apply()
end
-- Departures preserve follow intent; the controller resumes when a peer returns.
function QT:RetirePartyNavigationPeer(name)
	local state = rawget(self, "partyNavigationState")
	if not state or not state.peers[name] then
		return
	end
	state.peers[name] = nil
	if state.following == name then
		state.attempt = nil
		state.followStatus = L("Waiting for quest focus")
	end
	Changed(self)
	if self.RefreshPartyWaypointPins then
		self:RefreshPartyWaypointPins()
	end
end
function QT:GetPartyNavigationPeer(name)
	name = Name(self, name)
	local s = rawget(self, "partyNavigationState")
	if
		not name
		or not s
		or not self:GetPartyNavigationRoute()
		or not self:IsGroupedSender(name)
		or self:IsIgnoredPlayerName(name)
	then
		return nil
	end
	if self:IsSelfSender(name) then
		return s.localState
	end
	local p = s.peers[name]
	local now = Now(self)
	if p and now >= p.at and now - p.at < TTL then
		return p
	end
end
function QT:GetPartyFocusController()
	local controller = rawget(self, "partyFocusController")
	if controller then
		return controller
	end
	local a = self
	controller = self:CreatePartyFocusController({
		automaticTarget = function() return a:GetAutomaticLeaderFocusTarget() end,
		explainAutomatic = function() a:ExplainAutomaticLeaderFocus() end,
		dismissChange = function()
			local frame = rawget(a, "partyFocusChangeDialog")
			if frame then a:DismissManagedWindow(frame, "replace") end
		end,
		dismissChoices = function()
			a:CancelPartyQuestFocusFollowRequest()
			local frame = rawget(a, "partyFocusChangeDialog")
			if frame then a:DismissManagedWindow(frame, "replace") end
		end,
		state = function()
			return a:GetPartyNavigationState()
		end,
		peek = function()
			return rawget(a, "partyNavigationState")
		end,
		ownName = function()
			return a:GetPlayerFullName()
		end,
		normalize = function(name)
			return Name(a, name)
		end,
		peer = function(name)
			return a:GetPartyNavigationPeer(name)
		end,
		member = function(name)
			return a:IsGroupedSender(name)
		end,
		ignored = function(name)
			return a:IsIgnoredPlayerName(name)
		end,
		raid = function()
			return a.API.IsInRaid and a.API.IsInRaid()
		end,
		groupInvalid = function()
			return (a.API.IsInRaid and a.API.IsInRaid()) or (a.API.IsInParty and not a.API.IsInParty())
		end,
		loggingOut = function()
			return a.isLoggingOut
		end,
		now = function()
			local now = a:SafeToNumber(a.API.GetTime and a.API.GetTime())
			return now and now >= 0 and now or nil
		end,
		trace = function(event, questID)
			-- The existing bounded diagnostic log records timing and public quest
			-- IDs only; no party identities or native objects cross this boundary.
			a:Debugf("QUEST", "party_focus event=%s questID=%d", event, Number(a, questID, 0, 1000000000) or 0)
		end,
		restricted = function()
			return a:IsRuntimeRestricted()
		end,
		blocked = function()
			return a:IsWorkBlocked("foreign_frame_mutation")
		end,
		active = function()
			return not rawget(a, "nativePartyFocusOwner") or a.nativePartyFocusOwner == controller
		end,
		currentQuest = function()
			return a.API.GetActiveTrackedQuestID()
		end,
		native = function()
			return a.API.GetPartyNavigationNativeState()
		end,
		readable = function(value)
			return a:CanAccessTable(value)
		end,
		owns = function(id)
			return a.API.IsOnQuest(id)
		end,
		setQuest = function(id)
			return a.API.SetPartyNavigationQuest(id)
		end,
		onApplied = function(id)
			-- The native adapter confirms the new focus before this callback.
			-- Each actual transition gets its own identity, including A -> B -> A.
			a:PlayAudioCue("focus", { questID = id })
		end,
		questID = function(id)
			return Number(a, id, 0, 1000000000)
		end,
		save = function(name)
			a:SavePartyQuestFollow(name)
		end,
		canSuggest = function(name, id) return a:CanSuggestPartyFocus(name, id) end,
		suggest = function(name, id) return a:SuggestPartyFocus(name, id) end,
		confirm = function(name, callback, cancel, suggest, automatic)
			return a:ShowPartyFocusChangeDialog(name, callback, nil, nil, cancel, suggest, automatic)
		end,
		changed = function()
			Changed(a)
		end,
		publish = function()
			a:QueuePartyNavigationUpdate()
		end,
	})
	self.partyFocusController = controller
	return controller
end
function QT:WouldPartyQuestFollowCycle(name)
	return self:GetPartyFocusController():WouldCycle(name)
end
function QT:FollowPartyQuestFocus(name)
	return self:GetPartyFocusController():Follow(name)
end

-- Resolve only current group identities. In particular, an unqualified Retail
-- name must not silently prefer our realm when two members share that name.
function QT:ResolvePartyQuestFocusTarget(text)
	if text ~= nil and (not self:CanAccessValue(text) or type(text) ~= "string") then return nil, "member" end
	text = self:SafeTrimString(text, "")
	local fromTarget = text == ""
	if fromTarget then
		for _, method in ipairs({ "UnitExists", "UnitIsPlayer" }) do
			local getter = self.API and self.API[method]
			if type(getter) ~= "function" then return nil, "target" end
			local ok, value = pcall(getter, "target")
			if not ok or not self:CanAccessValue(value) or value ~= true then return nil, "target" end
		end
		local ok, name = pcall(self.GetUnitFullName, self, "target")
		if not ok or not Name(self, name) then return nil, "target" end
		text = name
	elseif #text >= 2 and (text:sub(1, 1) == '"' and text:sub(-1) == '"'
		or text:sub(1, 1) == "'" and text:sub(-1) == "'") then
		text = self:SafeTrimString(text:sub(2, -2), "")
	end
	local normalized = Name(self, text)
	if not normalized then return nil, fromTarget and "target" or "member" end
	local needle, normalizedNeedle = string.lower(text), string.lower(normalized)
	local qualified = fromTarget or text:find("[%s%-]") ~= nil
	local regional = self:UsesRegionalPlayerNames()
	local found
	for member in pairs(self.partyMembers or {}) do
		local full = Name(self, member)
		if full and not self:IsSelfSender(full) then
			local key = string.lower(full)
			local short = regional and full:match("^[^%s%-]+") or full:match("^[^%-]+")
			local matches = key == needle or (qualified and key == normalizedNeedle)
				or (not qualified and short and string.lower(short) == needle)
			if matches then
				if found and found ~= full then return nil, "ambiguous" end
				found = full
			end
		end
	end
	return found, not found and (fromTarget and "target" or "member") or nil
end

function QT:HandlePartyQuestFocusCommand(text)
	if not self.isInitialized or type(self.db) ~= "table" or type(self.db.profile) ~= "table" or self.isLoggingOut then
		return false
	end
	if not self.isEnabled then
		self:RecordDiagnosticWarning("partynavigation", L("QuestTogether is disabled."))
		return false
	end
	if self:IsRuntimeRestricted() then
		self:RecordDiagnosticWarning("partynavigation", L("Quest focus cannot be followed right now."))
		return false
	end
	local name, reason = self:ResolvePartyQuestFocusTarget(text)
	if not name then
		self:RecordDiagnosticWarning("partynavigation", reason == "ambiguous" and L("That name matches more than one party member. Use their full name.")
			or L("Target a party member, or use /qt focus <name>."))
		return false
	end
	if not self:FollowPartyQuestFocus(name) then
		if self:WouldPartyQuestFollowCycle(name) then
			self:RecordDiagnosticWarning("partynavigation", L("Following would create a loop"))
		else
			self:RecordDiagnosticWarning("partynavigation", L("Quest focus cannot be followed right now."))
		end
		return false
	end
	self:Print(string.format(L("Following: %s"), name))
	return true
end
function QT:ApplyPartyQuestFocus()
	return self:GetPartyFocusController():Apply()
end
function QT:OnPartyNavigationTrackingChanged()
	return self:GetPartyFocusController():OnTrackingChanged()
end
function QT:OnPartyNavigationQuestAccepted(questID)
	local controller = rawget(self, "partyFocusController")
	if controller then controller:OnQuestAccepted(questID) end
end
function QT:SamplePartyNavigation()
	local controller = self:GetPartyFocusController()
	controller:ReconcileAutomatic()
	if controller:IsAutomaticLocked() then controller:Apply() end
	local native = controller:ObserveNative()
	if not native then
		return nil
	end
	local state = self:GetPartyNavigationState()
	local qid = self:GetOption("sharePartyFocus") == true and native.questID or -1
	-- Supertracking may briefly retain a quest after it leaves the log. Do not
	-- advertise that stale destination to followers while native UI settles.
	if qid > 0 and self.API.IsOnQuest(qid) == false then qid = 0 end
	local map = self:GetOption("sharePartyWaypoint") == true and native.mapID or -1
	local title = ""
	if qid > 0 then
		title = self:GetLocalizedQuestTitle(qid) or self:GetQuestTitle(qid) or ""
		if self:IsPlaceholderQuestTitle(qid, title) then
			title = ""
		end
		title = self:SafeTrimString(title, ""):gsub("[%c|]", "")
	end
	return {
		questID = qid,
		title = title,
		mapID = map,
		x = map > 0 and native.x or 0,
		y = map > 0 and native.y or 0,
		following = controller:IsActive() and state.following or "",
		sampledAt = self.GetAnnouncementServerTime and self:GetAnnouncementServerTime() or nil,
	}
end
-- Navigation is one owned state record; the coordinator supplies the shared
-- session, sequence and source timestamp used by presence and departure fencing.
function QT:SendPartyNavigationSnapshot(p, hello, routes, direct, completion)
	local state = self:GetPartyNavigationState()
	state.sequence = state.sequence + 1
	local sequence, signature = state.sequence, state.signature
	local record = {
		questID = p.questID,
		title = p.title or "",
		mapID = p.mapID,
		x = p.x or 0,
		y = p.y or 0,
		following = p.following or "",
		hello = hello == true,
		focusSuggestions = self:GetOption("allowFocusSuggestions") == true,
	}
	return self:Publish("QTN2", record, routes, {
		owner = state,
		key = "party-navigation",
		expires = Now(self) + 15,
		direct = direct,
		sampledAt = p.sampledAt,
		isCurrent = function()
			return rawget(self, "partyNavigationState") == state
				and state.sequence == sequence
				and state.signature == signature
				and (record.questID == -1 or self:GetOption("sharePartyFocus") == true)
				and (record.mapID == -1 or self:GetOption("sharePartyWaypoint") == true)
		end,
		onComplete = completion,
	})
end
function QT:HandlePartyNavigationMessage(data, sender, context)
	if type(context) ~= "table" or context.distribution ~= self:GetPartyNavigationRoute() then
		return false
	end
	local name = Name(self, sender)
	if
		not name
		or self:IsSelfSender(name)
		or not self:IsGroupedSender(name)
		or self:IsIgnoredPlayerName(name)
		or type(data) ~= "table"
	then
		return false
	end
	local stamp, serverNow = Number(self, context.stamp, 1000000000, 99999999999), self:GetAnnouncementServerTime()
	if not stamp or not serverNow or stamp > serverNow + 1 or serverNow - stamp >= TTL then
		return false
	end
	local session, sequence = context.session, Number(self, context.sequence, 1, 1e12)
	if type(session) ~= "string" or #session > 64 or not session:match("^[%w%-]+$") or not sequence then
		return false
	end
	local qid, map = Number(self, data.questID, -1, 1000000000), Number(self, data.mapID, -1, 1000000)
	local x, y = self:SafeToNumber(data.x), self:SafeToNumber(data.y)
	if
		not qid
		or not map
		or not x
		or not y
		or x < 0
		or x > 1
		or y < 0
		or y > 1
		or (map <= 0 and (x ~= 0 or y ~= 0))
	then
		return false
	end
	local following, title = data.following or "", data.title or ""
	if following ~= "" then
		following = Name(self, following)
		if not following or not self:IsGroupedSender(following) or following == name then
			return false
		end
	end
	if type(title) ~= "string" or #title > 1024 or title:find("[%c|]") then
		return false
	end
	local s, now = self:GetPartyNavigationState(), Now(self)
	local observation = self:CreatePeerObservation(name, "QTN2", {
		source = "navigation",
		age = math.max(0, serverNow - stamp),
		lifetime = TTL,
		session = session,
		sequence = sequence,
		stamp = stamp,
	})
	if not self:CanAcceptPeerObservation(observation) then
		return false
	end
	local record = {
		stamp = stamp,
		session = session,
		sequence = sequence,
		at = observation.sampledAt,
		questID = qid,
		title = title,
		mapID = map,
		x = x,
		y = y,
		following = following,
		focusSuggestions = data.focusSuggestions == true,
	}
	if not self:CommitPeerObservation(observation, record, true) then
		return false
	end
	local previous = s.seen[name]
	s.peers[name], s.seen[name] = record, record
	-- Focus changes and idle heartbeats reuse this snapshot. Only a new shared
	-- waypoint calls for attention, never its redraw or an accepted keepalive.
	if map > 0 and self:GetOption("showPartyWaypoints") == true
		and (not previous or previous.mapID ~= map or previous.x ~= x or previous.y ~= y) then
		self:PlayAudioCue("waypoint", record)
	end
	if data.hello == true and (not s.lastReply or now - s.lastReply >= 2) then
		s.lastReply = now
		self:QueuePartyNavigationUpdate()
	end
	self:ApplyPartyQuestFocus()
	Changed(self)
	return true
end
function QT:ReconcilePartyQuestFollow()
	return self:GetPartyFocusController():Reconcile()
end
function QT:UpdatePartyNavigation()
	self:UpdatePartyFocusSuggestion()
	local s = self:GetPartyNavigationState()
	local route, now = self:GetPartyNavigationRoute(), Now(self)
	local fingerprint = (route or "") .. ":" .. self:GetPartyRosterFingerprint()
	if fingerprint ~= s.roster then
		s.roster, s.hello, s.nextSend = fingerprint, true, now + 0.25
		for name in pairs(s.seen) do
			if not route or not self:IsGroupedSender(name) then
				s.peers[name], s.seen[name] = nil, nil
			end
		end
		Changed(self)
	end
	for name, p in pairs(s.peers) do
		if now < p.at or now - p.at >= TTL or self:IsIgnoredPlayerName(name) then
			s.peers[name] = nil
			Changed(self)
		end
	end
	self:ReconcilePartyQuestFollow()
	if not route then
		return
	end
	local p = self:SamplePartyNavigation()
	if not p then
		return
	end
	self:ApplyPartyQuestFocus()
	-- Applying follow can change both the native selection and published intent.
	p = self:SamplePartyNavigation() or p
	local signature = table.concat({ p.questID, p.mapID, p.x, p.y, p.following, p.title }, "|")
	if signature ~= s.signature then
		s.signature, s.localState = signature, p
		self:QueuePartyNavigationUpdate()
		Changed(self)
	end
	local due = s.dirtyAt and math.min(s.dirtyAt, s.nextSend) or s.nextSend
	if now < due then
		return
	end
	if s.pending and s.pending.signature == signature then
		return
	end
	local pending = { signature = signature }
	s.pending = pending
	local admitted = self:SendPartyNavigationSnapshot(
		p,
		s.hello,
		{ { distribution = route, requiresGroup = true } },
		false,
		function(sent)
			if rawget(self, "partyNavigationState") ~= s or s.pending ~= pending then
				return
			end
			s.pending = nil
			if sent and s.signature == signature then
				s.hello, s.dirtyAt, s.nextSend = false, nil, Now(self) + self.API.Random(28, 32)
			else
				if s.signature == signature then
					s.dirtyAt = nil
				end
				s.nextSend = Now(self) + 2
			end
		end
	)
	if not admitted and s.pending == pending then
		s.pending, s.dirtyAt, s.nextSend = nil, nil, now + 2
	end
end
function QT:ResetPartyNavigation()
	self:GetPartyFocusController():Stop(true)
	local state = rawget(self, "partyNavigationState")
	self.partyNavigationState = nil
	if state then
		self:CancelTransportOwner(state)
	end
	if self.HidePartyWaypointPins then
		self:HidePartyWaypointPins()
	end
end
function QT:WithdrawPartyNavigation()
	local route = self:GetPartyNavigationRoute()
	if not route or self:IsRuntimeRestricted() then
		return
	end
	self:SendPartyNavigationSnapshot(
		{ questID = -1, mapID = -1, x = 0, y = 0 },
		false,
		{ { distribution = route, requiresGroup = true } }
	)
end
function QT:GetPartyQuestFocusID(name)
	if self:IsSelfSender(name) then
		if self:IsRuntimeRestricted() then
			return nil
		end
		-- Local presentation needs only the active quest. An unreadable user
		-- waypoint must not hide it by invalidating the combined wire snapshot.
		local ok, questID = pcall(self.API.GetActiveTrackedQuestID)
		return ok and Number(self, questID, 1, 1000000000) or nil
	end
	local peer = self:GetPartyNavigationPeer(name)
	return peer and peer.questID or nil
end
function QT:GetPartyQuestFollowTarget()
	return self:GetPartyFocusController():GetTarget()
end
function QT:IsPartyQuestFocusFollower(name)
	-- Intent is already part of the ordered, expiring navigation snapshot.
	-- Matching quest IDs alone says nothing about whether someone follows us.
	if self:IsSelfSender(name) then return false end
	local peer = self:GetPartyNavigationPeer(name)
	local own = Name(self, self:GetPlayerFullName())
	return own ~= nil and peer ~= nil and peer.following == own
end
function QT:RequestPartyQuestFocus(name, questID)
	return self:GetPartyFocusController():Request(name, questID)
end

function QT:CanSuggestPartyFocus(name, questID)
	local peer = self:GetPartyNavigationPeer(name)
	return self.isEnabled and not self.isLoggingOut and not self:IsRuntimeRestricted()
		and not rawget(self, "nativePartyFocusOwner") and self:GetPartyQuestFollowTarget() == name
		and Number(self, questID, 1, 1000000000) ~= nil and self.API.IsOnQuest(questID) == true
		and peer ~= nil and peer.focusSuggestions == true and peer.questID ~= questID
end

function QT:SuggestPartyFocus(name, questID)
	if not self:CanSuggestPartyFocus(name, questID) then return false end
	local state, now, profile = self:GetPartyNavigationState(), Now(self), self.db.profile
	if state.suggestedAt and now - state.suggestedAt < 5 then return false end
	state.suggestedAt = now
	local _, token = self:GetPartyQuestFollowTarget()
	local function Current()
		local target, currentToken = self:GetPartyQuestFollowTarget()
		return rawget(self, "partyNavigationState") == state and self.db.profile == profile
			and target == name and token == currentToken and self:CanSuggestPartyFocus(name, questID)
	end
	return self:Emit("QFSG", { targetName = name, questID = questID },
		{ { distribution = "WHISPER", target = name, requiresGroup = true } }, {
			owner = state, expires = now + 15, isCurrent = Current,
			onComplete = function(sent)
				if Current() then
					if sent then self:Print(L("Quest focus suggestion sent."))
					else self:RecordDiagnosticWarning("focus_suggestion", L("Unable to send quest focus suggestion.")) end
				end
			end,
		})
end

function QT:HandlePartyFocusSuggestion(data, sender, context)
	local id, name = Number(self, data.questID, 1, 1000000000), Name(self, sender)
	if not id or not name or not context or context.distribution ~= "WHISPER"
		or Name(self, data.targetName) ~= self:GetPlayerFullName() then return false end
	local state, profile, now = self:GetPartyNavigationState(), self.db.profile, Now(self)
	local function Current()
		local peer = self:GetPartyNavigationPeer(name)
		return self.isEnabled and not self.isLoggingOut and rawget(self, "partyNavigationState") == state
			and self.db.profile == profile and Now(self) >= now and Now(self) - now < 30
			and not self:IsWorkBlocked("foreign_frame_mutation") and not self:IsRuntimeRestricted()
			and not rawget(self, "nativePartyFocusOwner") and self:GetOption("allowFocusSuggestions") == true
			and peer ~= nil and peer.following == self:GetPlayerFullName()
			and self.API.IsOnQuest(id) == true and self.API.GetActiveTrackedQuestID() ~= id
	end
	if not Current() or (state.suggestionAt and now - state.suggestionAt < 5) then return false end
	local frame = rawget(self, "partyFocusSuggestionDialog")
	if frame and frame:IsShown() then return false end
	state.suggestionAt = now
	return self:ShowPartyFocusSuggestionDialog(name, id, function()
		if not Current() then return false end
		return self:RequestPartyQuestFocus(self:GetPlayerFullName(), id)
	end, Current)
end

function QT:UpdatePartyFocusSuggestion()
	local frame = rawget(self, "partyFocusSuggestionDialog")
	if frame and frame:IsShown() and frame.suggestionCurrent and not frame.suggestionCurrent() then
		self:DismissManagedWindow(frame)
	end
end
function QT:SelectPartyQuestFocus(name, questID)
	return self:GetPartyFocusController():Select(name, questID)
end

function QT:GetPartyFocusLabel(name)
	local p
	if self:IsSelfSender(name) then
		-- Own navigation is local UI state, not a received/shared snapshot. In
		-- particular, being solo or disabling sharing must not hide our focus.
		if self:IsRuntimeRestricted() then
			return L("Waiting for restrictions")
		end
		local ok, native = pcall(self.API.GetPartyNavigationNativeState)
		local id = ok and self:CanAccessTable(native) and Number(self, native.questID, -1, 1000000000)
		if not id or id < 0 then
			return L("Focus unavailable")
		end
		p = { questID = id, title = id > 0 and self:GetQuestTitle(id) or "" }
	else
		p = self:GetPartyNavigationPeer(name)
	end
	if not p then
		local state = rawget(self, "partyNavigationState")
		if state and state.seen[name] then
			return L("Focus data expired")
		end
		local version = self:GetPlayerAddonVersion(name)
		if version and self:CompareAddonVersions(version, "6.3.0") == -1 then
			return L("Quest focus unsupported")
		end
		return L("Waiting for quest focus")
	end
	if p.questID < 0 then
		return L("Focus not shared or unavailable")
	end
	if p.questID == 0 then
		return L("No focused quest")
	end
	return self:GetLocalizedQuestTitle(p.questID) or (p.title ~= "" and p.title) or (L("Quest ") .. p.questID)
end
function QT:PopulatePartyFocusMenu(root, name)
	if
		not self:GetPartyNavigationRoute()
		or not self:IsGroupedSender(name)
		or self:IsSelfSender(name)
		or self:IsIgnoredPlayerName(name)
	then
		return
	end
	if self:GetAutomaticLeaderFocusTarget() then
		root:CreateButton(L("Automatically follow the party leader's quest focus"), function() self:ExplainAutomaticLeaderFocus() end)
		root:CreateTitle(self:GetPartyFocusLabel(name))
		return
	end
	local s = rawget(self, "partyNavigationState")
	local following = s and s.following == self:NormalizeMemberName(name)
	local p = self:GetPartyNavigationPeer(name)
	local button = root:CreateButton(following and L("Stop following") or L("Follow quest focus"), function()
		if following then
			self:StopPartyQuestFollow()
		else
			self:FollowPartyQuestFocus(name)
		end
	end)
	if button and button.SetEnabled then
		button:SetEnabled(following or (p ~= nil and p.questID >= 0 and not self:WouldPartyQuestFollowCycle(name)))
	end
	root:CreateTitle(self:GetPartyFocusLabel(name))
	if not following and p and self:WouldPartyQuestFollowCycle(name) then
		root:CreateTitle(L("Following would create a loop"))
	end
	local session = self.partyQuestCompareSession
	local member = session and session.byName[name]
	local entry = p and member and member.entries and member.entries[p.questID]
	if entry and entry.isPushable and member.supportsShareRequests and self.API.IsOnQuest(p.questID) == false then
		root:CreateButton(L("Request Share"), function()
			self:RequestPartyQuestShare(p.questID, name)
		end)
	end
end
function QT:GetPartyWaypointRows()
	local rows = {}
	if self:GetOption("showPartyWaypoints") ~= true then
		return rows
	end
	for _, name in ipairs(self.partyMemberOrder or {}) do
		local p = not self:IsSelfSender(name) and self:GetPartyNavigationPeer(name)
		if p and p.mapID > 0 then
			rows[#rows + 1] =
				{ name = name, mapID = p.mapID, x = p.x, y = p.y, classFile = self:GetGroupedSenderClassFile(name) }
		end
	end
	return rows
end
function QT:NavigateToPartyWaypoint(name)
	if self:IsPartyFocusChangeLocked() then return false end
	local p = self:GetPartyNavigationPeer(name)
	if not p or p.mapID <= 0 or self:IsRuntimeRestricted() then
		return false
	end
	self:StopPartyQuestFollow()
	return self:OpenPingWaypoint(p.mapID, p.x * 100, p.y * 100)
end

function QT:GetPartyFollowingText()
	local s = rawget(self, "partyNavigationState")
	if not s or not s.following then
		return ""
	end
	return string.format(L("Following: %s"), s.following) .. (s.followStatus and ("\n" .. s.followStatus) or "")
end
