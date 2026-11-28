-- Addon-owned models and transports only; native contracts stay in offline profiles.
local QT = _G.QuestTogether
local function Equal(a, b)
	assert(a == b, "expected " .. tostring(b) .. ", got " .. tostring(a))
end
local function Fixture(name)
	local a = setmetatable({
		name = name or "Me Realm",
		time = 100,
		isEnabled = true,
		options = { sharePartyFocus = true, sharePartyWaypoint = true, showPartyWaypoints = true },
		native = { questID = 1, mapID = 37, x = 0.4, y = 0.5 },
		owned = { [1] = 1, [2] = 2 },
		wire = {},
		writes = {},
		audioCues = {},
		ignored = {},
		partyMembers = {},
		partyMemberOrder = {},
		token = true,
		geographicCommsState = {},
		commPrefix = "QuestTogether",
	}, { __index = QT })
	function a:PlayAudioCue(key, identity)
		self.audioCues[#self.audioCues + 1] = { key = key, identity = identity }
	end
	a.API = {
		GetTime = function()
			return a.time
		end,
		Random = function(low)
			return low
		end,
		IsInRaid = function()
			return a.raid == true
		end,
		IsInParty = function()
			return #a.partyMemberOrder > 1
		end,
		IsInInstanceGroup = function()
			return a.instance == true
		end,
		GetPartyNavigationNativeState = function()
			if a.unreadable then
				return nil
			end
			return {
				questID = a.native.questID,
				mapID = a.native.mapID,
				x = a.native.x,
				y = a.native.y,
				questCleared = a.native.questCleared,
			}
		end,
		GetActiveTrackedQuestID = function()
			return a.native.questID > 0 and a.native.questID or nil
		end,
		IsOnQuest = function(id)
			return a.owned[id] ~= nil
		end,
		GetQuestLogIndexForSharing = function(id)
			return a.owned[id]
		end,
		SetPartyNavigationQuest = function(id)
			a.writes[#a.writes + 1] = id
			if a.reject or (id ~= 0 and not a.owned[id]) then
				return false
			end
			a.native.questID = id
			a:OnPartyNavigationTrackingChanged()
			return true
		end,
	}
	function a:QueuePartyFocusMissingNotice(name, id, title)
		self.notice = { name = name, questID = id, title = title }
		self.noticeCount = (self.noticeCount or 0) + 1
	end
	function a:ClearPartyFocusMissingNotice()
		self.notice = nil
	end
	function a:GetPlayerFullName()
		return self.name
	end
	function a:IsWorkBlocked()
		return self.blocked == true
	end
	function a:ShowPartyFocusChangeDialog(name, callback, _, _, cancel, suggest, automatic)
		self.confirmName, self.confirmAction, self.cancelAction = name, callback, cancel
		self.suggestAction, self.automaticDialog = suggest, automatic
		self.dialogCount = (self.dialogCount or 0) + 1
		return true
	end
	function a:GetOption(key)
		return self.options[key]
	end
	function a:IsRuntimeRestricted()
		return self.blocked == true
	end
	function a:IsRuntimeRestrictionTypeActive()
		return self.blocked == true
	end
	function a:NormalizeMemberName(n)
		return n
	end
	function a:IsSelfSender(n)
		return self.name == n
	end
	function a:IsIgnoredPlayerName(n)
		return self.ignored[n] == true
	end
	function a:GetLocalizedQuestTitle() end
	function a:GetQuestTitle(id)
		return "Quest title " .. id
	end
	function a:RecordQTPlayerPresence(n)
		self.discovered = n
		return true
	end
	function a:RecordCommsDiagnostic() end
	function a:RecordCommsTraffic() end
	function a:Debugf() end
	function a:GetAnnouncementServerTime()
		return 1800000000 + math.floor(self.time)
	end
	function a:Publish(operation, data, routes, options)
		assert(operation == "QTN2")
		if not self.token then
			return false, "capacity"
		end
		self.messageSequence = (self.messageSequence or 0) + 1
		local record = {
			data = QT:DeepCopy(data),
			route = routes[1].distribution,
			options = options,
			context = {
				distribution = routes[1].distribution,
				session = "navigation-1",
				sequence = self.messageSequence,
				stamp = options.sampledAt or self:GetAnnouncementServerTime(),
			},
		}
		self.wire[#self.wire + 1] = record
		if not self.holdAcceptance and options.onComplete then
			options.onComplete(true, "accepted")
		end
		return true, "queued"
	end
	function a:IsAnnouncementChannelEvent()
		return true
	end
	function a:Roster(...)
		self.partyMemberOrder, self.partyMembers = { ... }, {}
		for _, n in ipairs(self.partyMemberOrder) do
			self.partyMembers[n] = { classFile = "MAGE" }
		end
		self.partyRosterFingerprint = table.concat(self.partyMemberOrder, "|")
	end
	function a:Tick(dt)
		self.time = self.time + (dt or 0.3)
		self:UpdatePartyNavigation()
	end
	function a:Deliver(b, index, route)
		local message = self.wire[index or #self.wire]
		local context = QT:DeepCopy(message.context)
		context.distribution = route or message.route
		return b:HandlePartyNavigationMessage(QT:DeepCopy(message.data), self.name, context)
	end
	a:Roster(a.name, "Friend Realm")
	return a
end
local function Pair()
	local a, b = Fixture("Me Realm"), Fixture("Friend Realm")
	b:Roster(a.name, b.name)
	a:Tick(0)
	b:Tick(0)
	a:Tick()
	b:Tick()
	a:Deliver(b)
	b:Deliver(a)
	return a, b
end

local function ShortcutFixture(a, regional)
	a = a or Fixture()
	a.isInitialized, a.db, a.messages = true, { profile = {}, global = {} }, {}
	a.NormalizeMemberName = QT.NormalizeMemberName
	a.API.RegionalUniqueNamesEnabled = function() return regional ~= false end
	a.API.GetRealmName = function() return "Realm" end
	a.API.UnitExists = function(unit) assert(unit == "target"); return a.targetName ~= nil end
	a.API.UnitIsPlayer = function(unit) assert(unit == "target"); return not a.targetNPC end
	a.API.UnitFullName = function(unit) assert(unit == "target"); return a.targetName, a.targetRealm end
	a.API.UnitName = function(unit) assert(unit == "target"); return a.targetName end
	function a:Print(text) self.messages[#self.messages + 1] = text end
	return a
end

local function AutomaticPair()
	local a, b = Pair()
	a.options.automaticLeaderFocus = true
	a.leader = b.name
	a.API.GetPartyVisualLeaderUnit = function() return a.leader == a.name and "player" or a.leader and "party1" end
	a.API.IsPartyFocusUnitConnected = function() return not a.disconnected end
	function a:GetUnitFullName() return self.leader end
	function a:CancelPartyQuestFocusFollowRequest() self.dismissed = true end
	function a:Print(text) self.explanation = text end
	a:Tick()
	return a, b
end
QT:RegisterTest("automatic leader focus offers a choice without allowing local replacement", function()
	local a, b = AutomaticPair()
	Equal(a:GetPartyQuestFollowTarget(), b.name)
	Equal(a.native.questID, 1)
	assert(a:RequestPartyQuestFocus(a.name, 2))
	assert(a.automaticDialog)
	a.cancelAction()
	Equal(a.native.questID, 1)
	assert(not a:StopPartyQuestFollow() and a.explanation)
	Equal(a:GetPartyQuestFollowTarget(), b.name)
	a.native.questID = 2
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	Equal(a.native.questID, 1)
	Equal(a.dialogCount, 2)
	a.cancelAction()
	assert(not a:OpenPingWaypoint(37, 40, 50))
	a.options.automaticLeaderFocus = false
	a:ReconcileAutomaticLeaderFocus()
	Equal(a:GetPartyQuestFollowTarget(), nil)
	assert(a:RequestPartyQuestFocus(a.name, 2))
	Equal(a.native.questID, 2)
end)
QT:RegisterTest("focus suggestions preserve following and revalidate delayed sends and received consent", function()
	for _, automatic in ipairs({ false, true }) do
		local a, b
		if automatic then a, b = AutomaticPair() else a, b = Pair(); assert(a:FollowPartyQuestFocus(b.name)) end
		a.db, b.db = { profile = {} }, { profile = {} }
		a.partyNavigationState.peers[b.name].focusSuggestions = true
		b.options.allowFocusSuggestions = true
		b.partyNavigationState.peers[a.name].following = b.name
		function a:Emit(operation, data, routes, options)
			Equal(operation, "QFSG"); Equal(routes[1].target, b.name)
			self.suggestion = { data = data, options = options }
			return true
		end
		function a:Print(text) self.notice = text end
		function b:ShowPartyFocusSuggestionDialog(name, id, accept, current)
			Equal(name, a.name); Equal(id, 2)
			self.acceptSuggestion, self.suggestionCurrent = accept, current
			return true
		end
		assert(a:RequestPartyQuestFocus(a.name, 2))
		assert(a.suggestAction and a.suggestAction())
		Equal(a:GetPartyQuestFollowTarget(), b.name); Equal(a.native.questID, 1)
		assert(a.suggestion.options.isCurrent())
		assert(b:HandlePartyFocusSuggestion(a.suggestion.data, a.name, { distribution = "WHISPER" }))
		Equal(b.native.questID, 1)
		assert(b.acceptSuggestion()); Equal(b.native.questID, 2)
		assert(not b:HandlePartyFocusSuggestion(a.suggestion.data, a.name, { distribution = "WHISPER" }))
		a.partyNavigationState.peers[b.name].focusSuggestions = false
		assert(not a.suggestion.options.isCurrent() and not a:CanSuggestPartyFocus(b.name, 2))
	end
end)

QT:RegisterTest("focus suggestions reject disabled strangers expired consent and lost quests", function()
	for _, reason in ipairs({ "disabled", "departed", "expired", "quest", "profile", "restricted", "preview" }) do
		local a, b = Pair()
		b.db = { profile = {} }; b.options.allowFocusSuggestions = true
		b.partyNavigationState.peers[a.name].following = b.name
		function b:ShowPartyFocusSuggestionDialog(_, _, accept, current)
			self.acceptSuggestion, self.suggestionCurrent = accept, current; return true
		end
		assert(b:HandlePartyFocusSuggestion({ targetName = b.name, questID = 2 }, a.name, { distribution = "WHISPER" }))
		if reason == "disabled" then b.options.allowFocusSuggestions = false
		elseif reason == "departed" then b:Roster(b.name)
		elseif reason == "expired" then b.time = b.time + 31
		elseif reason == "quest" then b.owned[2] = nil
		elseif reason == "profile" then b.db.profile = {}
		elseif reason == "restricted" then b.blocked = true
		elseif reason == "preview" then b.nativePartyFocusOwner = {} end
		assert(not b.suggestionCurrent() and not b.acceptSuggestion())
		Equal(b.native.questID, 1)
	end
end)

QT:RegisterTest("automatic following continues while a suggestion choice is open", function()
	local a, b = AutomaticPair()
	a.partyNavigationState.peers[b.name].focusSuggestions = true
	assert(a:RequestPartyQuestFocus(a.name, 2))
	local cancel = a.cancelAction
	a.owned[3], b.owned[3], b.native.questID = 3, 3, 3
	b:QueuePartyNavigationUpdate(); b:Tick(); b:Deliver(a)
	Equal(a.native.questID, 3)
	Equal(a:GetPartyQuestFollowTarget(), b.name)
	assert(cancel())
	Equal(a.native.questID, 3)
end)

QT:RegisterTest("automatic focus restoration makes one native attempt after a rejected selection", function()
	local a = AutomaticPair()
	a.native.questID, a.reject = 2, true
	a:OnPartyNavigationTrackingChanged(); a:Tick()
	local attempts = #a.writes
	assert(attempts > 0)
	for _ = 1, 5 do a:Tick() end
	Equal(#a.writes, attempts)
end)

QT:RegisterTest("automatic leader focus allows unavailable manual selection and resumes only a usable leader", function()
	local a, b = AutomaticPair()
	a.disconnected = true; a:Tick()
	Equal(a:GetPartyQuestFollowTarget(), nil)
	assert(a:RequestPartyQuestFocus(a.name, 2))
	Equal(a.native.questID, 2)
	a.disconnected = false; a:Tick()
	Equal(a.native.questID, 1)
	a.owned[1] = nil; a:Tick()
	assert(a:RequestPartyQuestFocus(a.name, 2))
	a.owned[1] = 1; a:Tick()
	Equal(a.native.questID, 1)
	a.partyNavigationState.peers[b.name] = nil; a:Tick()
	assert(a:RequestPartyQuestFocus(a.name, 2))
	b:QueuePartyNavigationUpdate(); b:Tick(); b:Deliver(a)
	Equal(a.native.questID, 1)
	Equal(a.dialogCount, nil)
end)

QT:RegisterTest("follow survives turn-in fallback before and after the peer focus update", function()
	for _, packetFirst in ipairs({ false, true }) do
		local a, b = Pair()
		assert(a:FollowPartyQuestFocus(b.name))
		b.owned[1] = nil -- Native tracking still points at the removed quest.
		b:QueuePartyNavigationUpdate(); b:Tick()
		Equal(b.wire[#b.wire].data.questID, 0)
		if packetFirst then assert(b:Deliver(a)) end
		a.native.questID = 2; a:OnPartyNavigationTrackingChanged()
		a:Tick()
		local oldAccept = a.confirmAction
		if not packetFirst then assert(b:Deliver(a)) end
		Equal(a:GetPartyQuestFollowTarget(), b.name)
		Equal(a:GetPartyFocusController().choice, nil)
		if oldAccept then assert(not oldAccept()) end
		Equal(a:GetPartyQuestFollowTarget(), b.name)
		b.native.questID = 2; b:QueuePartyNavigationUpdate(); b:Tick(); b:Deliver(a)
		Equal(a.native.questID, 2); Equal(a:GetPartyQuestFollowTarget(), b.name)
		-- A genuinely manual change after the transition still asks.
		a.owned[3], a.native.questID = 3, 3
		a:OnPartyNavigationTrackingChanged(); a:Tick()
		assert(a:GetPartyFocusController().choice)
	end
end)

QT:RegisterTest("following does not mistake fallback after the local quest disappears for a manual override", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	-- The previous quest left the local log before native fallback and peer update.
	a.owned[1] = nil
	a.native.questID = 2; a:OnPartyNavigationTrackingChanged()
	b.native.questID = 2; b:QueuePartyNavigationUpdate(); b:Tick(); b:Deliver(a)
	a:Tick()
	Equal(a.dialogCount, nil)
	Equal(a.native.questID, 2); Equal(a:GetPartyQuestFollowTarget(), b.name)
end)
QT:RegisterTest("automatic leader focus retires old leaders and respects self leadership raids and cycles", function()
	local a, b = AutomaticPair()
	a.leader = a.name; a:Tick()
	Equal(a:GetPartyQuestFollowTarget(), nil)
	assert(a:RequestPartyQuestFocus(a.name, 2))
	a.leader = b.name; a:Tick()
	Equal(a.native.questID, 1)
	a.raid = true; a:Tick()
	Equal(a:GetPartyQuestFollowTarget(), nil)
	a.raid = false; a:Tick()
	b:QueuePartyNavigationUpdate(); b:Tick(); b:Deliver(a)
	a.partyNavigationState.peers[b.name].following = a.name
	a:Tick()
	Equal(a:GetPartyQuestFollowTarget(), nil)
	assert(not a:IsPartyFocusChangeLocked())
	Equal(a.dialogCount, nil)
end)

QT:RegisterTest("automatic leader focus retires a pending manual choice and survives acceptance restrictions", function()
	local a, b = AutomaticPair()
	a.options.automaticLeaderFocus = false; a:Tick()
	assert(a:FollowPartyQuestFocus(b.name))
	assert(a:RequestPartyQuestFocus(a.name, 2))
	local stale = assert(a.confirmAction)
	a.options.automaticLeaderFocus = true; a:Tick()
	assert(not stale() and a.native.questID == 1 and a:GetPartyQuestFollowTarget() == b.name)
	local dialogs = a.dialogCount
	a.blocked = true; a.native.questID = 2
	a:OnPartyNavigationQuestAccepted(2); a:OnPartyNavigationTrackingChanged(); a:Tick()
	assert(a.native.questID == 2)
	a.blocked = false; a:Tick()
	assert(a.native.questID == 1 and a.dialogCount == dialogs)
end)
QT:RegisterTest("automatic leader focus does not follow the former leader after leadership changes", function()
	local a, b = AutomaticPair()
	local third = "Third-Realm"
	a:Roster(a.name, b.name, third)
	a.partyNavigationState.peers[third] = {questID=2, at=a.time, following=""}
	a.leader = third; a:Tick()
	assert(a:GetPartyQuestFollowTarget() == third and a.native.questID == 2)
	b.native.questID = 1; b:QueuePartyNavigationUpdate(); b:Tick(); b:Deliver(a)
	assert(a.native.questID == 2 and a:GetPartyQuestFollowTarget() == third)
	a.partyNavigationState.peers[third].questID = 0; a:Tick()
	assert(a:GetPartyQuestFollowTarget() == nil and a:RequestPartyQuestFocus(a.name, 1))
	a.partyNavigationState.peers[third].questID = 2; a:Tick()
	assert(a.native.questID == 2)
end)

QT:RegisterTest("party focus shortcuts resolve full and unique short roster names without guessing", function()
	local a = ShortcutFixture()
	a:Roster("Me Realm", "Friend Surname", "Third Person")
	for _, text in ipairs({ "Friend Surname", "  friend surname  ", '"Friend Surname"', "Friend-Surname", "friend" }) do
		Equal(a:ResolvePartyQuestFocusTarget(text), "Friend Surname")
	end
	a:Roster("Me Realm", "Friend Surname", "Friend Other")
	local name, reason = a:ResolvePartyQuestFocusTarget("Friend")
	Equal(name, nil)
	Equal(reason, "ambiguous")
	Equal(a:ResolvePartyQuestFocusTarget("Friend Surname"), "Friend Surname")
	for _, text in ipairs({ "Me Realm", "Unknown", '"Friend Surname', "Friend|Surname", "Friend\nSurname" }) do
		Equal(a:ResolvePartyQuestFocusTarget(text), nil)
	end

	local retail = ShortcutFixture(Fixture("Me-Realm"), false)
	retail:Roster("Me-Realm", "Friend-Realm", "Friend-Elsewhere")
	name, reason = retail:ResolvePartyQuestFocusTarget("friend")
	Equal(name, nil)
	Equal(reason, "ambiguous")
	Equal(retail:ResolvePartyQuestFocusTarget("FRIEND-elsewhere"), "Friend-Elsewhere")
	Equal(retail:ResolvePartyQuestFocusTarget("Friend-Realm"), "Friend-Realm")
	retail:Roster("Me-Realm", "Friend-Elsewhere")
	Equal(retail:ResolvePartyQuestFocusTarget("Friend"), "Friend-Elsewhere")
end)

QT:RegisterTest("party focus target shortcut rejects absent nonplayer self foreign and unreadable targets", function()
	local a = ShortcutFixture()
	a:Roster("Me Realm", "Friend Surname")
	a.targetName, a.targetRealm = "Friend", "Surname"
	Equal(a:ResolvePartyQuestFocusTarget(""), "Friend Surname")
	a.targetNPC = true
	Equal(a:ResolvePartyQuestFocusTarget(""), nil)
	a.targetNPC, a.targetName, a.targetRealm = nil, nil, nil
	Equal(a:ResolvePartyQuestFocusTarget(""), nil)
	a.targetName, a.targetRealm = "Me", "Realm"
	Equal(a:ResolvePartyQuestFocusTarget(""), nil)
	a.targetName, a.targetRealm = "Stranger", "Surname"
	Equal(a:ResolvePartyQuestFocusTarget(""), nil)
	a.targetName, a.targetRealm = "Friend", "Surname"
	local secret = {}
	function a:CanAccessValue(value) return value ~= secret end
	for _, method in ipairs({ "UnitExists", "UnitIsPlayer" }) do
		local original = a.API[method]
		a.API[method] = function() return secret end
		Equal(a:ResolvePartyQuestFocusTarget(""), nil)
		a.API[method] = function() error("unreadable target") end
		Equal(a:ResolvePartyQuestFocusTarget(""), nil)
		a.API[method] = original
	end
	a.targetName = secret
	Equal(a:ResolvePartyQuestFocusTarget(""), nil)
	a.targetName, a.targetRealm = "Friend", secret
	Equal(a:ResolvePartyQuestFocusTarget(""), nil)
	assert(#a.writes == 0 and not a.partyNavigationState, "resolution cannot alter native focus or follow intent")
end)

QT:RegisterTest("party focus commands start the existing follower and reject invalid replacement intent", function()
	local a, b = Pair()
	ShortcutFixture(a)
	a.targetName, a.targetRealm = "Friend", "Realm"
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	assert(a:HandlePartyQuestFocusCommand(""))
	Equal(a:GetPartyQuestFollowTarget(), b.name)
	Equal(a.native.questID, 2)
	Equal(#a.writes, 1)
	assert(a:HandlePartyQuestFocusCommand(b.name), "repeating the shortcut must remain a start operation, not a toggle")
	Equal(a:GetPartyQuestFollowTarget(), b.name)
	Equal(#a.writes, 1, "an already matching focus must not cause another native quest change")
	local before, messageCount = a.partyNavigationState.followToken, #a.messages
	local warning
	function a:RecordDiagnosticWarning(_, text) warning = text end
	assert(not a:HandlePartyQuestFocusCommand("Unknown Player"))
	Equal(a.partyNavigationState.followToken, before)
	Equal(#a.messages, messageCount, "invalid shortcut must not print a warning")
	assert(warning, "invalid shortcut must record diagnostic feedback")
end)

QT:RegisterTest("party focus command honors lifecycle restrictions expiry previews and follow loops", function()
	for _, boundary in ipairs({ "initialize", "profile", "disabled", "logout", "restricted", "preview", "expired", "unshared", "loop", "departed", "raid" }) do
		local a, b = Pair()
		ShortcutFixture(a)
		assert(a:FollowPartyQuestFocus(b.name))
		local token, writes = a.partyNavigationState.followToken, #a.writes
		if boundary == "initialize" then a.isInitialized = false
		elseif boundary == "profile" then a.db.profile = nil
		elseif boundary == "disabled" then a.isEnabled = false
		elseif boundary == "logout" then a.isLoggingOut = true
		elseif boundary == "restricted" then a.blocked = true
		elseif boundary == "preview" then a.nativePartyFocusOwner = {}
		elseif boundary == "expired" then a.time = a.time + 91
		elseif boundary == "unshared" then a.partyNavigationState.peers[b.name].questID = -1
		elseif boundary == "loop" then a.partyNavigationState.peers[b.name].following = a.name
		elseif boundary == "departed" then a:Roster(a.name)
		else a.raid = true end
		assert(not a:HandlePartyQuestFocusCommand(b.name), boundary)
		Equal(a.partyNavigationState.followToken, token, "a rejected shortcut cannot replace existing intent")
		Equal(#a.writes, writes, "a rejected shortcut cannot change native focus")
	end
end)

QT:RegisterTest("party navigation combines changes and routes only to the current small party", function()
	local a, b = Pair()
	Equal(#a.audioCues, 1)
	Equal(a.audioCues[1].key, "waypoint")
	Equal(#a.wire, 1)
	Equal(a.wire[1].route, "PARTY")
	Equal(a:GetPartyNavigationPeer(b.name).mapID, 37)
	Equal(a.discovered, b.name)
	b.native.questID, b.native.x = 2, 0.7
	b:QueuePartyNavigationUpdate()
	b:Tick(0.1)
	Equal(#b.wire, 1)
	b:Tick(0.2)
	b:Deliver(a)
	Equal(a:GetPartyNavigationPeer(b.name).questID, 2)
	Equal(a:GetPartyNavigationPeer(b.name).x, 0.7)
	Equal(#a.audioCues, 2)
	Equal(a.audioCues[2].identity, a:GetPartyNavigationPeer(b.name))
	b:Deliver(a)
	Equal(#a.audioCues, 2, "a replay cannot repeat the waypoint cue")
	b:Tick(31)
	a.time = b.time
	b:Deliver(a)
	Equal(#a.audioCues, 2, "idle navigation heartbeats must stay quiet")
	Equal(#a.writes, 0)
	a.instance = true
	a:Tick()
	a:Tick()
	Equal(a.wire[#a.wire].route, "INSTANCE_CHAT")
	a.raid = true
	local sent = #a.wire
	a:Tick(50)
	Equal(#a.wire, sent)
	Equal(a:GetPartyNavigationPeer(b.name), nil)
end)
QT:RegisterTest("party navigation rejects public nonmember malformed replayed and retired snapshots", function()
	local a, b = Pair()
	local peer = a:GetPartyNavigationPeer(b.name)
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a, nil, "CHANNEL")
	Equal(a:GetPartyNavigationPeer(b.name), peer)
	b:Deliver(a, nil, "WHISPER")
	Equal(a:GetPartyNavigationPeer(b.name), peer)
	b:Deliver(a)
	Equal(a:GetPartyNavigationPeer(b.name).questID, 2)
	b:Deliver(a, 1)
	Equal(a:GetPartyNavigationPeer(b.name).questID, 2)
	local context =
		{ distribution = "PARTY", session = "malformed-1", sequence = 99, stamp = a:GetAnnouncementServerTime() }
	Equal(a:HandlePartyNavigationMessage({ questID = 1, mapID = 37, x = 1.0001, y = 0 }, b.name, context), false)
	Equal(a:HandlePartyNavigationMessage({ questID = 1, mapID = 37, x = 0.1, y = 0 }, "Stranger Realm", context), false)
	b:ResetPartyNavigation()
	b:Tick()
	b:Tick()
	b:Deliver(a)
	local new = a:GetPartyNavigationPeer(b.name)
	b:Deliver(a, 1)
	Equal(a:GetPartyNavigationPeer(b.name), new)
	a.ignored[b.name] = true
	a:Tick()
	Equal(a:GetPartyNavigationPeer(b.name), nil)
end)
QT:RegisterTest("party focus follower query uses current shared intent even while waiting for a shared quest", function()
	local a, b = Pair()
	Equal(a:IsPartyQuestFocusFollower(b.name), false, "same focus is not a follow relationship")
	assert(b:FollowPartyQuestFocus(a.name))
	b:Tick()
	b:Deliver(a)
	Equal(a:IsPartyQuestFocusFollower(b.name), true)
	Equal(a:IsPartyQuestFocusFollower(a.name), false)
	-- Follow intent remains true when the leader advances to a quest the
	-- follower has not accepted; their visible quest IDs now differ.
	b.owned[2] = nil
	a.native.questID = 2
	a:QueuePartyNavigationUpdate()
	a:Tick()
	a:Deliver(b)
	Equal(b.partyNavigationState.followStatus, "Waiting for a shared quest")
	b:Tick(30)
	a.time = b.time
	b:Deliver(a)
	Equal(a:GetPartyQuestFocusID(b.name), 1)
	Equal(a:IsPartyQuestFocusFollower(b.name), true)
	a.ignored[b.name] = true
	Equal(a:IsPartyQuestFocusFollower(b.name), false)
	a.ignored[b.name] = nil
	a.partyMembers[b.name] = nil
	Equal(a:IsPartyQuestFocusFollower(b.name), false)
	a.partyMembers[b.name] = { classFile = "MAGE" }
	b:StopPartyQuestFollow()
	b:Tick()
	a.time = b.time
	b:Deliver(a)
	Equal(a:IsPartyQuestFocusFollower(b.name), false, "stopping follow replaces the prior intent")
	assert(b:FollowPartyQuestFocus(a.name))
	b:Tick()
	a.time = b.time
	b:Deliver(a)
	Equal(a:IsPartyQuestFocusFollower(b.name), true)
	local peer = a:GetPartyNavigationPeer(b.name)
	a.time = peer.at + 90
	Equal(a:IsPartyQuestFocusFollower(b.name), false, "expired intent must not survive until periodic pruning")
	a.time = peer.at
	-- An older payload without a follow target is simply unknown/not following.
	peer.following = nil
	Equal(a:IsPartyQuestFocusFollower(b.name), false)
end)
QT:RegisterTest("party navigation publishes follow intent alongside a native waypoint", function()
	local a, b = Pair()
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	assert(a:FollowPartyQuestFocus(b.name))
	a:Tick()
	local sent = a.wire[#a.wire].data
	Equal(sent.questID, 2)
	Equal(sent.following, b.name)
	Equal(sent.mapID, 37)
	Equal(sent.x, 0.4)
	Equal(sent.y, 0.5)
	assert(a:Deliver(b))
	Equal(b:GetPartyQuestFocusID(a.name), 2)
	Equal(b:IsPartyQuestFocusFollower(a.name), true)
	local rows = b:GetPartyWaypointRows()
	Equal(#rows, 1)
	Equal(rows[1].name, a.name)
	Equal(rows[1].classFile, "MAGE")
	Equal(rows[1].mapID, 37)
	Equal(rows[1].x, 0.4)
	Equal(rows[1].y, 0.5)
end)
QT:RegisterTest("party focus observes manual changes when only the native waypoint is unavailable", function()
	local a, b = Pair()
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	assert(a:FollowPartyQuestFocus(b.name))
	a:Tick()
	a:Deliver(b)
	Equal(#b:GetPartyWaypointRows(), 1)
	-- An unreadable waypoint is an unknown waypoint, not an unreadable quest.
	-- Preserve the focus observation so changing quests still asks about follow.
	a.native.mapID, a.native.x, a.native.y = -1, 0, 0
	a.native.questID = 1
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	Equal(a.dialogCount, 1)
	Equal(a.partyNavigationState.following, b.name)
	Equal(a.native.questID, 1)
	Equal(#a.writes, 1)
	assert(a:Deliver(b))
	Equal(b:GetPartyQuestFocusID(a.name), 1)
	Equal(b:IsPartyQuestFocusFollower(a.name), true)
	Equal(b:GetPartyNavigationPeer(a.name).mapID, -1)
	Equal(#b:GetPartyWaypointRows(), 0)
	-- Cancel restores the followed quest without requiring a readable waypoint.
	assert(a.cancelAction())
	Equal(a.native.questID, 2)
	Equal(a.partyNavigationState.following, b.name)
	a:Tick()
	assert(a:Deliver(b))
	Equal(b:GetPartyQuestFocusID(a.name), 2)
	Equal(b:IsPartyQuestFocusFollower(a.name), true)
	Equal(#b:GetPartyWaypointRows(), 0)
	a.native.questID = 1
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	Equal(a.dialogCount, 2)
	assert(a.confirmAction())
	a:Tick()
	assert(a:Deliver(b))
	Equal(a.native.questID, 1)
	Equal(a.partyNavigationState.following, nil)
	Equal(b:GetPartyQuestFocusID(a.name), 1)
	Equal(b:IsPartyQuestFocusFollower(a.name), false)
	Equal(#b:GetPartyWaypointRows(), 0)
end)
QT:RegisterTest("party quest following asks before applying external quest navigation", function()
	local a, b = Pair()
	a.audioCues = {}
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	assert(a:FollowPartyQuestFocus(b.name))
	Equal(a.native.questID, 2)
	Equal(#a.writes, 1)
	Equal(#a.audioCues, 1)
	Equal(a.audioCues[1].key, "focus")
	Equal(a.audioCues[1].identity.questID, 2)
	a:Tick()
	Equal(a.partyNavigationState.following, b.name)
	for _ = 1, 5 do
		a:Tick()
	end
	Equal(#a.writes, 1)
	Equal(#a.audioCues, 1, "periodic follow reconciliation must not replay the transition")
	a.native.questID = 1
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	Equal(a.partyNavigationState.following, b.name)
	Equal(a.native.questID, 1)
	Equal(a.dialogCount, 1)
	for _ = 1, 5 do a:Tick() end
	Equal(a.native.questID, 1)
	Equal(#a.writes, 1)
	assert(a.confirmAction())
	Equal(a.partyNavigationState.following, nil)
	Equal(a.native.questID, 1)
	Equal(#a.writes, 1)
	Equal(#a.audioCues, 1, "a manual focus selection is not an automatic follow sound")
end)
QT:RegisterTest("accepted quest focus restores following for either event order but later manual choices still prompt", function()
	for _, trackingFirst in ipairs({ false, true }) do
		for _, eventGap in ipairs({ 0, 0.016, 0.15 }) do
			local a, b = Pair()
			assert(a:FollowPartyQuestFocus(b.name))
			local token = a.partyNavigationState.followToken
			if not trackingFirst then
				a:OnPartyNavigationQuestAccepted(2)
				a.time = a.time + eventGap
			end
			a.native.questID = 2
			a:OnPartyNavigationTrackingChanged()
			if trackingFirst then
				a.time = a.time + eventGap
				a:OnPartyNavigationQuestAccepted(2)
			end
			a:OnPartyNavigationQuestAccepted(2) -- Duplicate event, same acceptance.
			a:Tick()
			Equal(a.native.questID, 1)
			Equal(a.partyNavigationState.followToken, token)
			Equal(a.partyNavigationState.following, b.name)
			Equal(a.dialogCount, nil)
			Equal(#a.writes, 1)
			Equal(a.wire[#a.wire].data.questID, 1)
			for _ = 1, 3 do a:Tick() end
			Equal(#a.writes, 1)
			-- The same quest is a deliberate choice after the acceptance event.
			a.native.questID = 2
			a:OnPartyNavigationTrackingChanged()
			a:Tick()
			Equal(a.dialogCount, 1)
			Equal(a.native.questID, 2)
			assert(a.cancelAction())
			Equal(a.native.questID, 1)
			Equal(a.partyNavigationState.following, b.name)
		end
	end
end)
QT:RegisterTest("accepted quest focus survives unchanged samples and tracking callbacks across frames", function()
	for _, sequence in ipairs({ "unchanged_sample", "early_tracking_sample", "duplicate_tracking" }) do
		local a, b = Pair()
		assert(a:FollowPartyQuestFocus(b.name))
		local controller = a:GetPartyFocusController()
		if sequence ~= "early_tracking_sample" then a:OnPartyNavigationQuestAccepted(2) end
		if sequence == "unchanged_sample" then
			a:Tick(0.016) -- A normal update ran before native focus changed.
			Equal(a.native.questID, 1)
			Equal(#a.writes, 0)
		end
		a.native.questID = 2
		a:OnPartyNavigationTrackingChanged()
		if sequence == "early_tracking_sample" then
			controller:ObserveNative() -- The corresponding acceptance is still queued.
			Equal(a.dialogCount, nil)
			Equal(#a.writes, 0)
			a.time = a.time + 0.016
			a:OnPartyNavigationQuestAccepted(2)
		elseif sequence == "duplicate_tracking" then
			a.time = a.time + 0.016
			a:OnPartyNavigationTrackingChanged() -- Another state notification is not another quest choice.
		end
		a:Tick()
		Equal(a.native.questID, 1)
		Equal(a.partyNavigationState.following, b.name)
		Equal(a.dialogCount, nil)
		Equal(#a.writes, 1)
		-- Consuming the acceptance must not hide a new choice of that same quest.
		a.native.questID = 2
		a:OnPartyNavigationTrackingChanged()
		a:Tick()
		Equal(a.native.questID, 2)
		Equal(a.dialogCount, 1)
		Equal(#a.writes, 1)
	end
end)
QT:RegisterTest("accepted quest batches preserve the first automatic focus and ignore unrelated selections", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	a.owned[3] = 3
	a.native.questID = 2
	a:OnPartyNavigationTrackingChanged()
	a:OnPartyNavigationQuestAccepted(2)
	a.time = a.time + 0.016
	a:OnPartyNavigationQuestAccepted(3) -- Native focus stayed on the first pickup.
	a:Tick()
	Equal(a.native.questID, 1)
	Equal(a.dialogCount, nil)
	Equal(#a.writes, 1)
	a:OnPartyNavigationQuestAccepted(2)
	a.owned[4] = 4
	a.native.questID = 4 -- An unrelated quest must never use the acceptance exception.
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	Equal(a.native.questID, 4)
	Equal(a.dialogCount, 1)
	Equal(#a.writes, 1)
end)
QT:RegisterTest("accepted quest batches restore each pickup before the followed partner accepts", function()
	for _, manualQuest in ipairs({ 2, 4 }) do
		local a, b = Pair()
		-- The partner still focuses the shared quest and has neither new pickup.
		b.owned[2], b.owned[3] = nil, nil
		a.owned[3], a.owned[4] = 3, 4
		assert(a:FollowPartyQuestFocus(b.name))
		local token = a.partyNavigationState.followToken
		a:OnPartyNavigationQuestAccepted(2)
		a.time = a.time + 0.016
		a:OnPartyNavigationQuestAccepted(3)
		for index, questID in ipairs({ 2, 3 }) do
			a.native.questID = questID
			a:OnPartyNavigationTrackingChanged()
			a:Tick()
			Equal(a.native.questID, 1)
			Equal(b.native.questID, 1)
			Equal(a.partyNavigationState.followToken, token)
			Equal(a.partyNavigationState.following, b.name)
			Equal(a.dialogCount, nil)
			Equal(#a.writes, index)
		end
		-- Neither a consumed pickup nor an unrelated quest is automatic now.
		a.native.questID = manualQuest
		a:OnPartyNavigationTrackingChanged()
		a:Tick()
		Equal(a.native.questID, manualQuest)
		Equal(a.dialogCount, 1)
		Equal(#a.writes, 2)
		assert(a.cancelAction())
		Equal(a.native.questID, 1)
		Equal(a.partyNavigationState.following, b.name)
	end
end)
QT:RegisterTest("accepted quest batch restoration does not extend another pickup deadline", function()
	local a, b = Pair()
	b.owned[2], b.owned[3], a.owned[3] = nil, nil, 3
	assert(a:FollowPartyQuestFocus(b.name))
	a:OnPartyNavigationQuestAccepted(2)
	a.time = a.time + 0.016
	a:OnPartyNavigationQuestAccepted(3)
	local secondAcceptanceAt = a.time
	a.time = a.time + 1.7
	a.native.questID = 2
	a:OnPartyNavigationTrackingChanged()
	a:Tick(0.016)
	Equal(a.native.questID, 1)
	Equal(a.dialogCount, nil)
	Equal(#a.writes, 1)
	-- Matching quest 2 must not give unused quest 3 a fresh two seconds.
	a.time = secondAcceptanceAt + 2.1
	a.native.questID = 3
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	Equal(a.native.questID, 3)
	Equal(a.dialogCount, 1)
	Equal(#a.writes, 1)
	Equal(a.partyNavigationState.following, b.name)
end)
QT:RegisterTest("accepted quest pending pickups cannot hide consumed unrelated or explicit choices", function()
	for _, manualQuest in ipairs({ 2, 4, 3 }) do
		local a, b = Pair()
		b.owned[2], b.owned[3] = nil, nil
		a.owned[3], a.owned[4] = 3, 4
		assert(a:FollowPartyQuestFocus(b.name))
		a:OnPartyNavigationQuestAccepted(2)
		a:OnPartyNavigationQuestAccepted(3)
		a.native.questID = 2
		a:OnPartyNavigationTrackingChanged()
		a:Tick()
		Equal(a.native.questID, 1)
		Equal(a.dialogCount, nil)
		-- Quest 3 is still an unused pickup; it cannot excuse another choice.
		if manualQuest == 3 then
			assert(a:GetPartyFocusController():Request(a.name, manualQuest))
		else
			a.native.questID = manualQuest
			a:OnPartyNavigationTrackingChanged()
		end
		a:Tick()
		Equal(a.native.questID, manualQuest == 3 and 1 or manualQuest)
		Equal(a.dialogCount, 1)
		Equal(#a.writes, 1)
		Equal(a.partyNavigationState.following, b.name)
	end
end)
QT:RegisterTest("accepted quest native samples restore following before or after an unchanged tracking notification", function()
	for _, trackingFirst in ipairs({ false, true }) do
		local a, b = Pair()
		b.owned[2] = nil
		assert(a:FollowPartyQuestFocus(b.name))
		local token = a.partyNavigationState.followToken
		a:OnPartyNavigationQuestAccepted(2)
		if trackingFirst then a:OnPartyNavigationTrackingChanged() end
		a:Tick(0.016) -- Native focus still matches; the accepted quest has not appeared yet.
		Equal(a.native.questID, 1)
		Equal(#a.writes, 0)
		a.native.questID = 2
		a:Tick(0.016) -- No new tracking callback accompanies this readable transition.
		Equal(a.native.questID, 1)
		Equal(b.native.questID, 1)
		Equal(a.partyNavigationState.followToken, token)
		Equal(a.partyNavigationState.following, b.name)
		Equal(a.dialogCount, nil)
		Equal(#a.writes, 1)
		a:OnPartyNavigationTrackingChanged() -- A later notification sees the restored focus.
		a:Tick()
		Equal(a.dialogCount, nil)
		Equal(#a.writes, 1)
		-- Once consumed, the same quest still requires the manual-choice prompt.
		a.native.questID = 2
		a:OnPartyNavigationTrackingChanged()
		a:Tick()
		Equal(a.native.questID, 2)
		Equal(a.dialogCount, 1)
		Equal(#a.writes, 1)
	end
end)
QT:RegisterTest("accepted quest unchanged tracking preserves the pending pickup and late notifications stay quiet", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	a:OnPartyNavigationQuestAccepted(2)
	a:OnPartyNavigationQuestAccepted(1) -- This accepted quest already matches the followed focus.
	a:OnPartyNavigationTrackingChanged()
	a:Tick(0.016)
	Equal(a.native.questID, 1)
	Equal(a.dialogCount, nil)
	Equal(#a.writes, 0)
	-- An unchanged tracking notification must not consume the other pickup.
	a.native.questID = 2
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	Equal(a.native.questID, 1)
	Equal(a.dialogCount, nil)
	Equal(#a.writes, 1)
	for _ = 1, 4 do
		a:OnPartyNavigationTrackingChanged() -- Delayed native notifications after restoration.
		a:Tick(0.016)
	end
	Equal(a.native.questID, 1)
	Equal(a.partyNavigationState.following, b.name)
	Equal(a.dialogCount, nil)
	Equal(#a.writes, 1)
end)
QT:RegisterTest("accepted quest focus handles consecutive pickups without reusing consumed evidence", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	a.owned[3] = 3
	for _, questID in ipairs({ 2, 3 }) do
		a:OnPartyNavigationQuestAccepted(questID)
		a.time = a.time + 0.016
		a.native.questID = questID
		a:OnPartyNavigationTrackingChanged()
		a:Tick()
		Equal(a.native.questID, 1)
		Equal(a.dialogCount, nil)
	end
	Equal(#a.writes, 2)
	a.native.questID = 2
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	Equal(a.native.questID, 2)
	Equal(a.dialogCount, 1)
	Equal(#a.writes, 2)
end)
QT:RegisterTest("accepted quest evidence expires without suppressing later native selections", function()
	for _, sampleBeforeSelection in ipairs({ false, true }) do
		local a, b = Pair()
		assert(a:FollowPartyQuestFocus(b.name))
		a:OnPartyNavigationQuestAccepted(2)
		a.time = a.time + 2.1
		if sampleBeforeSelection then a:GetPartyFocusController():ObserveNative() end
		a.native.questID = 2
		a:OnPartyNavigationTrackingChanged()
		a:Tick()
		Equal(a.native.questID, 2)
		Equal(a.dialogCount, 1)
		Equal(#a.writes, 0)
		Equal(a.partyNavigationState.following, b.name)
	end
end)
QT:RegisterTest("accepted quest duplicates cannot prolong correlation and expired batches release capacity", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	a:OnPartyNavigationQuestAccepted(2)
	a.time = a.time + 1.8
	a:OnPartyNavigationQuestAccepted(2)
	a.time = a.time + 0.3
	a.native.questID = 2
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	Equal(a.native.questID, 2)
	Equal(a.dialogCount, 1)
	Equal(#a.writes, 0)

	a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	local controller = a:GetPartyFocusController()
	for questID = 2, 100 do
		a:OnPartyNavigationQuestAccepted(questID)
		a:OnPartyNavigationQuestAccepted(questID)
	end
	assert(controller.acceptances and controller.acceptances.count <= 32)
	Equal(#a.writes, 0)
	Equal(a.dialogCount, nil)
	-- A full old batch must not prevent a later real pickup from being handled.
	a.time = a.time + 2.1
	a.owned[101] = 101
	a:OnPartyNavigationQuestAccepted(101)
	a.native.questID = 101
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	Equal(a.native.questID, 1)
	Equal(a.dialogCount, nil)
	Equal(#a.writes, 1)
	Equal(controller.acceptances, nil)
end)
QT:RegisterTest("accepted quest focus defers restoration under restrictions and preserves later manual intent", function()
	for _, laterManual in ipairs({ false, true }) do
		local a, b = Pair()
		assert(a:FollowPartyQuestFocus(b.name))
		a.blocked = true
		a:OnPartyNavigationQuestAccepted(2)
		a.native.questID = 2
		a:OnPartyNavigationTrackingChanged()
		a:Tick(5) -- An already-matching transition survives a restriction longer than the ticket window.
		Equal(#a.writes, 0)
		Equal(a.dialogCount, nil)
		if laterManual then
			a.owned[3], a.native.questID = 3, 3
			a:OnPartyNavigationTrackingChanged()
		end
		a.blocked = false
		a:Tick()
		Equal(a.partyNavigationState.following, b.name)
		Equal(a.native.questID, laterManual and 3 or 1)
		Equal(a.dialogCount, laterManual and 1 or nil)
		Equal(#a.writes, laterManual and 0 or 1)
	end
end)
QT:RegisterTest("accepted quest deferred sampling rejects a later same-quest selection after correlation expires", function()
	for _, barrier in ipairs({ "blocked", "unreadable" }) do
		for _, laterSelection in ipairs({ false, true }) do
			local a, b = Pair()
			assert(a:FollowPartyQuestFocus(b.name))
			a[barrier] = true
			a:OnPartyNavigationQuestAccepted(2)
			a.native.questID = 2
			a:OnPartyNavigationTrackingChanged()
			a:Tick(10)
			Equal(a.dialogCount, nil)
			Equal(#a.writes, 0)
			if laterSelection then
				-- An old unobserved pickup must not excuse a new selection forever.
				a:OnPartyNavigationTrackingChanged()
			end
			a[barrier] = false
			a:Tick()
			Equal(a.native.questID, laterSelection and 2 or 1)
			Equal(a.dialogCount, laterSelection and 1 or nil)
			Equal(#a.writes, laterSelection and 0 or 1)
			Equal(a.partyNavigationState.following, b.name)
		end
	end
end)
QT:RegisterTest("accepted quest evidence cannot outlive a follow choice or suppress explicit focus requests", function()
	for _, transition in ipairs({ "restart", "suspend", "resume", "request", "token", "state" }) do
		local a, b = Pair()
		assert(a:FollowPartyQuestFocus(b.name))
		a:OnPartyNavigationQuestAccepted(2)
		if transition ~= "request" then
			a.native.questID = 2
			a:OnPartyNavigationTrackingChanged()
		end
		local controller = a:GetPartyFocusController()
		if transition == "restart" then
			a:StopPartyQuestFollow()
			assert(a:FollowPartyQuestFocus(b.name))
			a.native.questID = 2
			a:OnPartyNavigationTrackingChanged()
		elseif transition == "suspend" then controller:Suspend()
		elseif transition == "resume" then controller:Resume()
		elseif transition == "request" then
			assert(controller:Request(a.name, 2))
		elseif transition == "token" then a.partyNavigationState.followToken = {}
		else a.partyNavigationState = a:DeepCopy(a.partyNavigationState) end
		a:Tick()
		if transition == "resume" then
			-- Resume establishes a fresh baseline, then follows normally.
			Equal(a.dialogCount, nil)
			Equal(a.native.questID, 1)
		else
			Equal(a.dialogCount, 1)
			Equal(a.native.questID, transition == "request" and 1 or 2)
		end
		Equal(controller.acceptances, nil)
	end
end)
QT:RegisterTest("accepted quest focus failures remain bounded and invalid timestamps cannot hide choices", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	a:OnPartyNavigationQuestAccepted(2)
	a.native.questID, a.reject = 2, true
	a:OnPartyNavigationTrackingChanged()
	for _ = 1, 5 do a:Tick() end
	Equal(a.dialogCount, nil)
	Equal(a.partyNavigationState.following, b.name)
	Equal(#a.writes, 1)
	Equal(a.partyNavigationState.followStatus, "Unable to track this quest")
	for _, clock in ipairs({ "unreadable", "lost", "backward" }) do
		a, b = Pair()
		assert(a:FollowPartyQuestFocus(b.name))
		local eventTime = clock ~= "unreadable" and a.time or nil
		a:GetPartyFocusController().adapter.now = function() return eventTime end
		a:OnPartyNavigationQuestAccepted(2)
		a.native.questID = 2
		a:OnPartyNavigationTrackingChanged()
		if clock == "backward" then eventTime = eventTime - 1 end
		if clock == "lost" then eventTime = nil end
		a:GetPartyFocusController():ObserveNative()
		Equal(a.dialogCount, 1)
		Equal(#a.writes, 0)
	end
end)
QT:RegisterTest("party focus waits for shared quests and defers restricted native changes", function()
	local a, b = Pair()
	a.audioCues = {}
	a.owned[2] = nil
	b.owned = { [2] = 2, [3] = 3, [4] = 4 }
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	assert(a:FollowPartyQuestFocus(b.name))
	local token = a.partyNavigationState.followToken
	Equal(#a.writes, 0)
	Equal(a.native.questID, 1)
	Equal(a.partyNavigationState.following, b.name)
	Equal(a.partyNavigationState.followStatus, "Waiting for a shared quest")
	Equal(a.notice, nil)
	-- Several unshared focus changes keep the same follow intent quietly.
	for _, id in ipairs({ 3, 4, 2 }) do
		b.native.questID = id
		b:QueuePartyNavigationUpdate()
		b:Tick()
		b:Deliver(a)
		a:Tick()
		Equal(a.partyNavigationState.followToken, token)
		Equal(a.partyNavigationState.followStatus, "Waiting for a shared quest")
		Equal(a.native.questID, 1)
	end
	Equal(#a.writes, 0)
	Equal(a.noticeCount, nil)
	Equal(#a.audioCues, 0, "unshared quests wait silently")
	-- Acquiring the friend's already-focused quest does not need a new packet.
	local received = a:GetPartyNavigationPeer(b.name)
	a.owned[2] = 2
	a:Tick()
	Equal(a:GetPartyNavigationPeer(b.name), received)
	Equal(a.native.questID, 2)
	Equal(a.partyNavigationState.following, b.name)
	Equal(a.partyNavigationState.followStatus, nil)
	Equal(#a.writes, 1)
	Equal(#a.audioCues, 1, "acquiring a shared quest sounds only once the native focus changes")
	for _ = 1, 5 do a:Tick() end
	Equal(#a.writes, 1)
	-- Waiting must also clear if the friend returns to our current native focus.
	b.native.questID = 3
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	Equal(a.partyNavigationState.followStatus, "Waiting for a shared quest")
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	Equal(a.partyNavigationState.followStatus, nil)
	Equal(#a.writes, 1)
	a, b = Pair()
	a.audioCues = {}
	assert(a:FollowPartyQuestFocus(b.name))
	a.blocked = true
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	a:Tick()
	Equal(#a.writes, 0)
	a.blocked, a.reject = false, true
	a:Tick()
	Equal(#a.writes, 1)
	Equal(#a.audioCues, 0, "a rejected native focus change must stay quiet")
	for _ = 1, 5 do
		a:Tick()
	end
	Equal(#a.writes, 1)
	Equal(a.partyNavigationState.followStatus, "Unable to track this quest")
	a:StopPartyQuestFollow()
	a.reject = false
	assert(a:FollowPartyQuestFocus(b.name))
	Equal(#a.writes, 2)
	b.native.questID = 0
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	Equal(a.native.questID, 2)
	Equal(a.partyNavigationState.followStatus, "No focused quest")
end)
QT:RegisterTest("party follow cycles and departures stop while expired snapshots wait", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	a:Tick()
	a:Deliver(b)
	Equal(b:FollowPartyQuestFocus(a.name), false)
	a:Tick(91)
	b:Deliver(a, 1)
	Equal(a:GetPartyNavigationPeer(b.name), nil)
	Equal(a.partyNavigationState.following, b.name)
	Equal(a.partyNavigationState.followStatus, "Waiting for quest focus")
	Equal(#a:GetPartyWaypointRows(), 0)
	b:Tick(1)
	b:Tick(30)
	b:Deliver(a)
	assert(a:FollowPartyQuestFocus(b.name))
	a:Roster(a.name)
	a:Tick()
	Equal(a.partyNavigationState.following, nil)
	a:ResetPartyNavigation()
	Equal(a.partyNavigationState, nil)
end)
QT:RegisterTest("party navigation options clear sharing without altering personal navigation", function()
	local a, b = Pair()
	Equal(#a.audioCues, 1)
	b.options.sharePartyFocus, b.options.sharePartyWaypoint = false, false
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	Equal(a:GetPartyNavigationPeer(b.name).questID, -1)
	Equal(#a:GetPartyWaypointRows(), 0)
	Equal(#a.audioCues, 1, "withdrawing a waypoint is silent")
	Equal(b.native.questID, 1)
	Equal(b.native.mapID, 37)
	Equal(a:FollowPartyQuestFocus(b.name), false)
	b.options.sharePartyFocus, b.options.sharePartyWaypoint = true, true
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	a.options.showPartyWaypoints = false
	Equal(#a:GetPartyWaypointRows(), 0)
	Equal(#a.audioCues, 2)
	b.native.x = 0.75
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	Equal(#a.audioCues, 2, "hidden party waypoints must not make a sound")
	a.options.showPartyWaypoints = true
	Equal(#a:GetPartyWaypointRows(), 1)
	b:WithdrawPartyNavigation()
	b:Deliver(a)
	Equal(#a:GetPartyWaypointRows(), 0)
	Equal(#a.audioCues, 2, "showing cached waypoints and withdrawal stay silent")
end)
QT:RegisterTest("party snapshot pacing sends latest state and bounds idle heartbeats", function()
	local a = Fixture()
	a.token = false
	a:Tick(0)
	a:Tick()
	Equal(#a.wire, 0)
	a.native.questID, a.native.x = 2, 0.9
	a:QueuePartyNavigationUpdate()
	a:Tick()
	a.token = true
	a:Tick(2)
	Equal(#a.wire, 1)
	Equal(a.wire[1].data.questID, 2)
	Equal(a.partyNavigationState.localState.questID, 2)
	for _ = 1, 100 do
		a:Tick(0.2)
	end
	Equal(#a.wire, 1)
	a:Tick(10)
	Equal(#a.wire, 2)
	a.unreadable = true
	a:Tick(40)
	Equal(#a.wire, 2)
end)
QT:RegisterTest("party waypoint navigation rechecks ownership and stops quest following", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	function a:OpenPingWaypoint(map, x, y)
		self.destination = { map, x, y }
		return true
	end
	assert(a:NavigateToPartyWaypoint(b.name))
	Equal(a.destination[1], 37)
	Equal(a.destination[2], 40)
	Equal(a.partyNavigationState.following, nil)
	a.blocked = true
	Equal(a:NavigateToPartyWaypoint(b.name), false)
	a.blocked = false
	a:Roster(a.name)
	Equal(a:NavigateToPartyWaypoint(b.name), false)
end)
QT:RegisterTest("party focus manual navigation wins over incoming packets and unreadable observations", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	a.native.questID = 0
	a:OnPartyNavigationTrackingChanged()
	a.unreadable = true
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	Equal(#a.writes, 0)
	assert(a.partyNavigationState.checkExternal)
	a.unreadable = false
	a:Tick()
	Equal(a.partyNavigationState.following, nil)
	Equal(a.native.questID, 0)
	Equal(#a.writes, 0)
end)
QT:RegisterTest("party focus retains only latest intent during restrictions and rechecks on resume", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	a.blocked = true
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	Equal(a:GetPartyNavigationPeer(b.name).questID, 2)
	Equal(#a.writes, 0)
	b.native.questID = 1
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	a.blocked = false
	a:Tick()
	Equal(#a.writes, 0)
	Equal(a.partyNavigationState.following, b.name)
	a.blocked = true
	a:Roster(a.name)
	a:Tick()
	Equal(a.partyNavigationState.following, nil)
end)
QT:RegisterTest("party focus native failures refresh UI once without retrying", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	a.partyQuestCompareSession = {}
	a.renders = 0
	function a:QueuePartyQuestCompareRender()
		self.renders = self.renders + 1
	end
	a.reject = true
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	a:Tick()
	local renders = a.renders
	a.reject = true
	a:Tick()
	Equal(a.renders, renders)
	Equal(a.partyNavigationState.followStatus, "Unable to track this quest")
	Equal(#a.writes, 1)
	a:Tick()
	Equal(#a.writes, 1)
end)
QT:RegisterTest("explicit coordinate navigation stops following even with TomTom", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	function a:CreateTomTomWaypoint()
		return true
	end
	assert(a:OpenPingWaypoint(37, 50, 50))
	Equal(a.partyNavigationState.following, nil)
end)

QT:RegisterTest("own focus ignores stale shared state and handles native read restrictions", function()
	local a = Fixture()
	a:Tick()
	a.native.questID = 2
	Equal(a.partyNavigationState.localState.questID, 1)
	Equal(a:GetPartyFocusLabel(a.name), "Quest title 2")
	a.raid = true
	Equal(a:GetPartyFocusLabel(a.name), "Quest title 2")
	a.blocked = true
	Equal(a:GetPartyFocusLabel(a.name), "Waiting for restrictions")
	a.blocked, a.unreadable = false, true
	Equal(a:GetPartyFocusLabel(a.name), "Focus unavailable")
	a.unreadable = false
	a.native.questID = -1
	Equal(a:GetPartyFocusLabel(a.name), "Focus unavailable")
	a.native.questID = 2
	Equal(a:GetPartyFocusLabel(a.name), "Quest title 2")
end)

QT:RegisterTest("party follow restores per character only after fresh validated data and survives silence", function()
	local a, b = Pair()
	a.db, a.activeCharacterKey = { global = {} }, "Me"
	assert(a:FollowPartyQuestFocus(b.name))
	Equal(a.db.global.partyQuestFollowByCharacter.Me, b.name)
	local restored = Fixture()
	restored.db, restored.activeCharacterKey = a.db, "Me"
	restored:Tick(0)
	Equal(restored.partyNavigationState.following, b.name)
	Equal(#restored.writes, 0)
	-- Native startup events must not cancel restoration before the first snapshot.
	restored:OnPartyNavigationTrackingChanged()
	restored:Tick()
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(restored)
	Equal(restored.native.questID, 2)
	Equal(#restored.writes, 1)
	restored:Tick(91)
	Equal(restored.partyNavigationState.following, b.name)
	Equal(restored.db.global.partyQuestFollowByCharacter.Me, b.name)
	b:Tick(95)
	b:Deliver(restored)
	Equal(#restored.writes, 1)
	local other = Fixture()
	other.db, other.activeCharacterKey = a.db, "Other"
	Equal(other:GetPartyNavigationState().following, nil)
	restored:Roster(restored.name)
	restored:ReconcilePartyQuestFollow()
	Equal(restored.partyNavigationState.following, nil)
	Equal(restored.db.global.partyQuestFollowByCharacter.Me, nil)
end)
QT:RegisterTest("unshared focus survives reload and resumes when the friend focuses a shared quest", function()
	local a, b = Pair()
	a.db, a.activeCharacterKey = { global = {} }, "Me"
	assert(a:FollowPartyQuestFocus(b.name))
	a.owned[2] = nil
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	Equal(a.native.questID, 1)
	Equal(a.partyNavigationState.following, b.name)
	Equal(a.db.global.partyQuestFollowByCharacter.Me, b.name)
	Equal(a.notice, nil)
	local restored = Fixture()
	restored.db, restored.activeCharacterKey = a.db, "Me"
	restored.owned[2] = nil
	restored:Tick(0)
	restored:OnPartyNavigationTrackingChanged()
	restored:Tick()
	Equal(restored.partyNavigationState.following, b.name)
	Equal(#restored.writes, 0)
	b:Tick(35)
	restored.time = b.time
	b:Deliver(restored)
	restored:Tick()
	Equal(restored.partyNavigationState.followStatus, "Waiting for a shared quest")
	Equal(restored.native.questID, 1)
	Equal(restored.db.global.partyQuestFollowByCharacter.Me, b.name)
	Equal(restored.noticeCount, nil)
	-- The friend catches up to another quest we already own. Apply only once
	-- native navigation is allowed, without another follow action or packet.
	restored.owned[3], b.owned[3] = 3, 3
	restored.blocked = true
	b.native.questID = 3
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(restored)
	restored:Tick()
	Equal(restored.native.questID, 1)
	Equal(#restored.writes, 0)
	restored.blocked = false
	restored:Tick()
	Equal(restored.native.questID, 3)
	Equal(restored.partyNavigationState.followStatus, nil)
	Equal(restored.partyNavigationState.following, b.name)
	Equal(#restored.writes, 1)
end)

QT:RegisterTest("own PQL focus selection stops following and validates ownership and restrictions", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	assert(a:SelectPartyQuestFocus(a.name, 2))
	Equal(a.native.questID, 2)
	Equal(a.partyNavigationState.following, nil)
	Equal(a:GetPartyQuestFocusID(a.name), 2)
	Equal(a:SelectPartyQuestFocus(a.name, 99), false)
	Equal(a:SelectPartyQuestFocus(b.name, 2), false)
	a.blocked = true
	Equal(a:SelectPartyQuestFocus(a.name, 1), false)
	Equal(a.native.questID, 2)
end)
QT:RegisterTest("unavailable focus preserves intent but ignore raid and disable clear saved follows", function()
	for _, reason in ipairs({ "ignore", "raid", "disable", "manual" }) do
		local a, b = Pair()
		a.db, a.activeCharacterKey = { global = {} }, "Me"
		assert(a:FollowPartyQuestFocus(b.name))
		b.options.sharePartyFocus = false
		b:QueuePartyNavigationUpdate()
		b:Tick()
		b:Deliver(a)
		Equal(a.partyNavigationState.following, b.name)
		if reason == "ignore" then
			a.ignored[b.name] = true
			a:Tick()
		elseif reason == "raid" then
			a.raid = true
			a:Tick()
		elseif reason == "disable" then
			a:ResetPartyNavigation()
		else
			-- Explicit QT navigation still asks to stop following, even while
			-- the friend's focus is unavailable.
			assert(a:RequestPartyQuestFocus(a.name, 2))
			Equal(a.partyNavigationState.following, b.name)
			assert(a.confirmAction())
		end
		Equal(a.db.global.partyQuestFollowByCharacter.Me, nil)
	end
end)

QT:RegisterTest("waiting follow survives native quest acquisition turn-in and reload", function()
	local a, b = Pair()
	a.db, a.activeCharacterKey = { global = {} }, "Me"
	a.owned[2] = nil
	b.native.questID = 2
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(a)
	assert(a:FollowPartyQuestFocus(b.name))
	local restored = Fixture()
	restored.db, restored.activeCharacterKey = a.db, "Me"
	restored.owned[2] = nil
	restored:Tick(0)
	-- Native quest selection can change automatically during pickup/turn-in.
	-- While waiting for the friend, retain intent without restoring stale focus.
	restored.owned[3], restored.native.questID = 3, 3
	restored:OnPartyNavigationTrackingChanged()
	restored:Tick()
	Equal(restored.native.questID, 3)
	Equal(restored.partyNavigationState.following, b.name)
	restored.owned[3], restored.native.questID = nil, 0
	restored.native.questCleared = true
	restored:OnPartyNavigationTrackingChanged()
	restored:Tick()
	Equal(restored.native.questID, 0)
	Equal(restored.partyNavigationState.following, b.name)
	Equal(restored.dialogCount, nil)
	Equal(#restored.writes, 0)
	b:Tick(30)
	restored.time = b.time
	b:Deliver(restored)
	Equal(restored.partyNavigationState.followStatus, "Waiting for a shared quest")
	-- The native pickup event arrives before another remote snapshot. It must
	-- not cancel waiting at the exact moment this quest becomes shared.
	restored.owned[2], restored.native.questID = 2, 2
	restored.native.questCleared = false
	restored:OnPartyNavigationTrackingChanged()
	restored:Tick()
	Equal(restored.native.questID, 2)
	Equal(restored.partyNavigationState.followStatus, nil)
	Equal(restored.partyNavigationState.following, b.name)
	Equal(restored.db.global.partyQuestFollowByCharacter.Me, b.name)
	Equal(restored.dialogCount, nil)
	Equal(#restored.writes, 0)
	-- Finishing the previously shared quest also returns to waiting quietly.
	restored.owned[2], restored.native.questID = nil, 0
	restored.native.questCleared = true
	restored:OnPartyNavigationTrackingChanged()
	restored:Tick()
	Equal(restored.native.questID, 0)
	Equal(restored.partyNavigationState.followStatus, "Waiting for a shared quest")
	Equal(restored.partyNavigationState.following, b.name)
	Equal(#restored.writes, 0)
	b.native.questID = 1
	b:QueuePartyNavigationUpdate()
	b:Tick()
	b:Deliver(restored)
	Equal(restored.native.questID, 1)
	Equal(restored.partyNavigationState.followStatus, nil)
	Equal(restored.partyNavigationState.following, b.name)
	Equal(#restored.writes, 1)
end)

QT:RegisterTest("focus override waits for confirmation and rejects an obsolete follow token", function()
	local a, b = Pair()
	function a:ShowPartyFocusChangeDialog(name, callback)
		self.confirmName, self.confirmAction = name, callback
		return true
	end
	assert(a:FollowPartyQuestFocus(b.name))
	assert(a:RequestPartyQuestFocus(a.name, 2))
	Equal(a.partyNavigationState.following, b.name)
	Equal(a.native.questID, 1)
	local old = a.confirmAction
	a:StopPartyQuestFollow()
	assert(a:FollowPartyQuestFocus(b.name))
	Equal(old(), false)
	Equal(a.partyNavigationState.following, b.name)
	assert(a:RequestPartyQuestFocus(a.name, 2))
	assert(a.confirmAction())
	Equal(a.native.questID, 2)
	Equal(a.partyNavigationState.following, nil)
end)

QT:RegisterTest("native focus warning preserves follow on cancel and rejects older choices", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	a.native.questID = 2
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	local obsolete, obsoleteCancel = a.confirmAction, a.cancelAction
	Equal(a.native.questID, 2)
	Equal(a.partyNavigationState.following, b.name)
	-- Repeated ticks/echoes leave the chosen quest alone while asking.
	a:OnPartyNavigationTrackingChanged()
	for _ = 1, 5 do
		a:Tick()
	end
	Equal(a.dialogCount, 1)
	Equal(#a.writes, 0)
	assert(a.cancelAction())
	Equal(a.native.questID, 1)
	Equal(#a.writes, 1)
	Equal(a.partyNavigationState.following, b.name)
	a.native.questID = 0
	a.native.questCleared = true
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	Equal(a.native.questID, 0)
	Equal(a.dialogCount, 2)
	Equal(obsolete(), false)
	Equal(obsoleteCancel(), false)
	assert(a.confirmAction())
	Equal(a.native.questID, 0)
	Equal(a.partyNavigationState.following, nil)
end)

QT:RegisterTest("pending native focus choices survive peer updates and cancel to the latest shared focus", function()
	for _, shared in ipairs({ true, false }) do
		local a, b = Pair()
		a.owned[4], b.owned[3] = 4, 3
		if shared then a.owned[3] = 3 end
		assert(a:FollowPartyQuestFocus(b.name))
		a.native.questID = 2
		a:OnPartyNavigationTrackingChanged()
		a:Tick()
		local previous, previousCancel = a.confirmAction, a.cancelAction
		b.native.questID = 3
		b:QueuePartyNavigationUpdate()
		b:Tick()
		b:Deliver(a)
		for _ = 1, 5 do a:Tick() end
		Equal(a.native.questID, 2)
		Equal(#a.writes, 0)
		-- An older dialog callback can run before the next periodic observation.
		-- It must notice the newer native choice rather than applying the old one.
		a.native.questID = 4
		a:OnPartyNavigationTrackingChanged()
		Equal(previous(), false)
		Equal(previousCancel(), false)
		Equal(a.dialogCount, 2)
		Equal(a.native.questID, 4)
		assert(a.cancelAction())
		Equal(a.partyNavigationState.following, b.name)
		Equal(a.native.questID, shared and 3 or 4)
		if not shared then
			Equal(a.partyNavigationState.followStatus, "Waiting for a shared quest")
			a.owned[3] = 3
			a:Tick()
			Equal(a.native.questID, 3)
		end
		Equal(#a.writes, 1)
	end
end)

QT:RegisterTest("native focus warning defers restrictions and guards departed or missing choices", function()
	for _, reason in ipairs({ "departed", "missing", "restricted", "unreadable" }) do
		local a, b = Pair()
		assert(a:FollowPartyQuestFocus(b.name))
		a.blocked = true
		a.native.questID = 2
		a:OnPartyNavigationTrackingChanged()
		a:Tick()
		Equal(#a.writes, 0)
		Equal(a.dialogCount, nil)
		a.blocked = false
		a:Tick()
		Equal(a.native.questID, 2)
		if reason == "departed" then
			a:Roster(a.name)
		elseif reason == "missing" then
			a.owned[2] = nil
		elseif reason == "restricted" then
			a.blocked = true
		else
			a:OnPartyNavigationTrackingChanged()
			a.unreadable = true
		end
		Equal(a.confirmAction(), false)
		Equal(a.native.questID, reason == "missing" and 1 or 2)
		if reason == "departed" then
			Equal(a.partyNavigationState.following, nil)
		else
			Equal(a.partyNavigationState.following, b.name)
		end
		if reason == "restricted" then
			a.blocked = false
			a:Tick()
			Equal(a.native.questID, 1)
		elseif reason == "unreadable" then
			Equal(a:GetPartyFocusController().choice, nil)
			a.unreadable = false
			a:Tick()
			Equal(a.dialogCount, 2)
			Equal(a.native.questID, 2)
			assert(a.cancelAction())
			Equal(a.native.questID, 1)
		end
	end
end)

QT:RegisterTest("unavailable focus confirmation cannot leave following suspended or overwrite a native choice", function()
	for _, native in ipairs({ true, false }) do
		local a, b = Pair()
		assert(a:FollowPartyQuestFocus(b.name))
		function a:ShowPartyFocusChangeDialog()
			self.dialogCount = (self.dialogCount or 0) + 1
			return false
		end
		if native then
			a.native.questID = 2
			a:OnPartyNavigationTrackingChanged()
			a:Tick()
		else
			Equal(a:RequestPartyQuestFocus(a.name, 2), false)
		end
		for _ = 1, 5 do a:Tick() end
		Equal(a:GetPartyFocusController().choice, nil)
		if native then Equal(a.partyNavigationState.following, nil) else Equal(a.partyNavigationState.following, b.name) end
		Equal(a.native.questID, native and 2 or 1)
		Equal(a.dialogCount, 1)
		Equal(#a.writes, 0)
	end
end)

QT:RegisterTest("cancelled focus warning handles native restoration failures without repeated writes", function()
	for _, throws in ipairs({ false, true }) do
		local a, b = Pair()
		assert(a:FollowPartyQuestFocus(b.name))
		a.reject = true
		if throws then
			a.API.SetPartyNavigationQuest = function()
				a.writes[#a.writes + 1] = 1
				error("native unavailable")
			end
		end
		a.native.questID = 2
		a:OnPartyNavigationTrackingChanged()
		a:Tick()
		Equal(a.native.questID, 2)
		Equal(#a.writes, 0)
		Equal(a.dialogCount, 1)
		assert(a.cancelAction())
		Equal(a.partyNavigationState.following, b.name)
		Equal(a.partyNavigationState.followStatus, "Unable to track this quest")
		for _ = 1, 5 do
			a:Tick()
		end
		Equal(#a.writes, 1)
	end
end)

QT:RegisterTest("focus controller leases invalidate old choices while preserving live follow intent", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	a.native.questID = 2
	a:OnPartyNavigationTrackingChanged()
	a:Tick()
	local stale, staleCancel, token = a.confirmAction, a.cancelAction, a.partyNavigationState.followToken
	local preview = a:CreatePartyFocusController({
		active = function()
			return true
		end,
	})
	a:AcquirePartyFocusController(preview)
	Equal(a:ApplyPartyQuestFocus(), nil)
	Equal(a.partyNavigationState.following, b.name)
	Equal(a.partyNavigationState.followToken, token)
	Equal(stale(), false)
	Equal(staleCancel(), false)
	assert(a:ReleasePartyFocusController(preview))
	Equal(stale(), false)
	Equal(staleCancel(), false)
	Equal(a.partyNavigationState.following, b.name)
	Equal(a.partyNavigationState.resuming, true)
	local fresh = Fixture()
	fresh:AcquirePartyFocusController(preview)
	assert(fresh:ReleasePartyFocusController(preview))
	Equal(rawget(fresh, "partyNavigationState"), nil)
end)

QT:RegisterTest("party navigation advances heartbeat only after acceptance and invalidates queued old focus", function()
	local a = Fixture()
	a.holdAcceptance = true
	a:Tick(0)
	a:Tick()
	local first = a.wire[1]
	Equal(a.partyNavigationState.hello, true)
	assert(a.partyNavigationState.pending)
	a:Tick(5)
	Equal(#a.wire, 1)
	a.native.questID = 2
	a:QueuePartyNavigationUpdate()
	a:Tick()
	local second = a.wire[2]
	Equal(first.options.isCurrent(), false)
	Equal(second.options.isCurrent(), true)
	first.options.onComplete(false, "superseded")
	assert(a.partyNavigationState.pending)
	second.options.onComplete(true, "accepted")
	Equal(a.partyNavigationState.pending, nil)
	Equal(a.partyNavigationState.hello, false)
	Equal(a.partyNavigationState.nextSend, a.time + 28)
	a:Tick(20)
	Equal(#a.wire, 2)
end)

QT:RegisterTest(
	"party navigation failed admission waits before retrying and stale envelopes cannot revive focus",
	function()
		local a = Fixture()
		a.token = false
		a:Tick(0)
		a:Tick()
		Equal(a.partyNavigationState.dirtyAt, nil)
		a.token = true
		a:Tick(1)
		Equal(#a.wire, 0)
		a:Tick(1)
		Equal(#a.wire, 1)
		local b = Fixture("Friend Realm")
		b:Roster(a.name, b.name)
		b.time = a.time
		assert(a:Deliver(b))
		local previous = b:GetPartyNavigationPeer(a.name)
		local record = QT:DeepCopy(a.wire[1].data)
		record.questID = 2
		local context = QT:DeepCopy(a.wire[1].context)
		context.sequence = context.sequence + 1
		context.stamp = b:GetAnnouncementServerTime() + 2
		Equal(b:HandlePartyNavigationMessage(record, a.name, context), false)
		context.stamp = b:GetAnnouncementServerTime() - 90
		Equal(b:HandlePartyNavigationMessage(record, a.name, context), false)
		Equal(b:GetPartyNavigationPeer(a.name), previous)
	end
)

-- Full multi-peer recovery simulations run offline.
QT:RegisterTest("party navigation crosses the shared protocol atomically and refreshes a lost snapshot", function()
	local net = QT:CreateTestNetwork({ fps = 20, latency = 0.05 })
	local a = net:AddPeer("Focus-Realm", { group = "party" })
	local b = net:AddPeer("Follower-Realm", { group = "party", clockOffset = -40 })
	local title = string.rep("Quest title ", 35):sub(1, -2)
	for _, peer in ipairs({ a, b }) do
		peer.native = { questID = 7, mapID = 37, x = 0.25, y = 0.75 }
		peer.API.GetPartyNavigationNativeState = function()
			return QT:DeepCopy(peer.native)
		end
		peer.API.GetActiveTrackedQuestID = function()
			return peer.native.questID
		end
		peer.API.IsOnQuest = function()
			return true
		end
		function peer:GetQuestTitle()
			return title
		end
		function peer:GetLocalizedQuestTitle()
			return nil
		end
		peer.OnCommReceived = peer.ReceiveCommunication
		peer:InitializeCommunications()
		local frame = net:CreateFrame(peer)
		frame:SetScript("OnUpdate", function()
			if peer == a then
				peer:UpdatePartyNavigation()
			end
			peer:UpdateCommunicationRuntime()
		end)
	end
	local installed = 0
	function b:HandlePartyNavigationMessage(data, sender, context)
		local accepted = QT.HandlePartyNavigationMessage(self, data, sender, context)
		if accepted then installed = installed + 1 end
		return accepted
	end
	local lost, generation
	net.deliveryRule = function(packet, receiver)
		local frame = a:DecodeCommFrame(packet.wire)
		if receiver == b and frame and frame.operation == "QTN2" then
			generation = generation or frame.messageId
			if frame.messageId == generation and frame.part == 2 then
				lost = true
				return { drop = true }
			end
			return { copies = 2, delay = frame.part == 1 and 0.2 or 0.05 }
		end
	end
	net:Advance(5)
	assert(lost, "long navigation records must exercise actual framing")
	Equal(b:GetPartyNavigationPeer(a.name), nil, "partial state must not reach focus consumers")
	net:Advance(35)
	local info = b:GetPartyNavigationPeer(a.name)
	assert(info)
	Equal(info.title, title)
	Equal(info.questID, 7)
	Equal(info.x, 0.25)
	Equal(installed, 1, "duplicate fragments must not dispatch another navigation snapshot")
end, { offline = true })


QT:RegisterTest("combat navigation reports fresh focus without applying deferred follow actions", function()
	local a, b = Pair()
	assert(a:FollowPartyQuestFocus(b.name))
	local token, writes = a.partyNavigationState.followToken, #a.writes
	a.blocked = true
	a.native.questID, a.native.x = 2, 0.8
	a:OnPartyNavigationTrackingChanged()
	a:Tick(1)
	local message = a.wire[#a.wire]
	Equal(message.data.questID, 2)
	Equal(message.data.x, 0.8)
	assert(message.options.isCurrent())
	Equal(a.partyNavigationState.followToken, token)
	Equal(#a.writes, writes)
	Equal(a.dialogCount, nil)
	assert(a.partyNavigationState.checkExternal, "reporting cannot consume deferred user intent")
	a.unreadable = true
	Equal(a:SamplePartyNavigation(), nil)
	Equal(a.partyNavigationState.followToken, token)
end)

_G.QuestTogether:RecordTestModule("scripts/regression_party_navigation.lua")
