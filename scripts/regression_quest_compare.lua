-- All fixtures are private addon objects. Never replace game globals in /qt test.
local QuestTogether = _G.QuestTogether
local function Equal(actual, expected)
	if actual ~= expected then
		error("expected " .. tostring(expected) .. ", got " .. tostring(actual))
	end
end
local function FinishExpansion(frame)
	for _ = 1, 5 do
		local update = frame.expansionAnimator.scripts.OnUpdate
		if not update then
			return
		end
		update(frame.expansionAnimator, 0.1)
	end
	error("expansion animation did not finish")
end

local function Quest(id, title, pushable, complete)
	return { questId = id, questTitle = title or ("Quest " .. id), isPushable = pushable, isComplete = complete == true }
end

local function Fixture(name, entries)
	local addon = setmetatable({
		isEnabled = true,
		name = name or "Me-Realm",
		entries = entries or {},
		now = 100,
		partyMembers = {},
		partyMemberOrder = {},
		pendingQuestCompareRequests = {},
		recentCommMessageSignatures = {},
		partyQuestCompareSession = false,
		partyQuestCompareWindow = false,
		partyQuestComparePreview = false,
		partyQuestSharePrompt = false,
		partyQuestShareState = false,
		questCompareResponseQueue = false,
		channelRequestSequence = 0,
		options = {},
		delayed = {},
		wire = {},
		pushes = 0,
		renders = 0,
		prompts = 0,
		workState = { entries = {}, generations = {} },
		audioCues = {},
	}, { __index = QuestTogether })
	function addon:PlayAudioCue(key, identity)
		self.audioCues[#self.audioCues + 1] = { key = key, identity = identity }
	end
	addon.API = {
		IsPartyQuestKeyboardInputBlocked = function(frame)
			return addon.keyboardBlocked == true or frame.search:HasFocus()
		end,
		IsMouseOverPartyQuestWindow = function()
			return addon.mouseOverWindow == true
		end,
		GetTime = function()
			return addon.now
		end,
		IsWorldMapVisible = function()
			return addon.mapVisible == true
		end,
		Random = function()
			return 1000
		end,
		Delay = function(delay, callback)
			addon.delayed[#addon.delayed + 1] = { time = addon.now + delay, callback = callback }
		end,
		CanShareQuests = function()
			return true
		end,
		IsInGroup = function()
			return addon.grouped ~= false
		end,
		GetQuestLogIndexForSharing = function(id)
			for index, entry in ipairs(addon.entries) do
				if entry.questId == id then
					return index
				end
			end
		end,
		IsPushableQuest = function(id)
			for _, entry in ipairs(addon.entries) do
				if entry.questId == id then
					return entry.isPushable
				end
			end
		end,
		PushQuestToParty = function()
			addon.pushes = addon.pushes + 1
			return not addon.pushFails
		end,
	}
	function addon:GetPlayerFullName()
		return self.name
	end
	function addon:GetPlayerName()
		return self.name
	end
	function addon:GetPlayerClassFile()
		return "MAGE"
	end
	function addon:NormalizeMemberName(value)
		return value
	end
	function addon:IsSelfSender(value)
		return value == self.name
	end
	function addon:IsIgnoredPlayerName(value)
		return value == self.ignored
	end
	function addon:GetOption(key)
		return self.options[key]
	end
	function addon:SetOption(key, value)
		self.options[key] = value
		return true
	end
	function addon:IsRuntimeRestricted()
		return self.blocked == true
	end
	function addon:GetDeferredWorkStateStore()
		return self.workState
	end
	function addon:EnsureDeferredWorkWakeup()
		self.mapWakeups = (self.mapWakeups or 0) + 1
	end
	function addon:RunGuardedCallback(_, callback)
		-- Do not swallow scheduler failures in a fixture or log through live UI.
		callback()
		return true
	end
	function addon:GetGroupAnnouncementDistribution()
		return self.grouped ~= false and "PARTY" or nil
	end
	function addon:RefreshPartyRoster() end
	function addon:BuildQuestCompareEntries()
		if self:IsWorkBlocked("quest_snapshot_refresh") then
			return nil, "restricted"
		end
		self.snapshotReads = (self.snapshotReads or 0) + 1
		if not self.unreadable then
			return self.entries
		end
	end
	function addon:QueuePartyQuestCompareRender()
		self.renders = self.renders + 1
	end
	function addon:QueuePartyQuestSharePrompt()
		self.prompts = self.prompts + 1
	end
	function addon:RecordCommsDiagnostic() end
	function addon:Debug() end
	function addon:Debugf() end
	function addon:Print()
		error("comparison must not print to chat")
	end
	addon.PrintQuestCompareStart, addon.PrintQuestCompareMessage = addon.Print, addon.Print
	addon.PrintQuestCompareDone, addon.PrintConsoleAnnouncement = addon.Print, addon.Print
	function addon:SubmitRecord(op, record, routes, options)
		if self.sendFails then
			return false
		end
		options = options or {}
		if options.isCurrent then
			local ok, current = pcall(options.isCurrent)
			if not ok or not current then
				return false
			end
		end
		local copy = assert(self:CopyCommRecord(op, record))
		local message = { operation = op, record = copy }
		self.wire[#self.wire + 1] = message
		self.lastRoutes = routes
		self.wireRoutes = self.wireRoutes or {}
		self.wireRoutes[#self.wireRoutes + 1] = routes[1]
		if self.packets then
			self.packets[#self.packets + 1] =
				{ message = message, distribution = routes[1].distribution,
					target = routes[1].target, recipient = routes[1].recipient }
		end
		if options.onComplete then
			options.onComplete(true, "accepted")
		end
		return true
	end
	function addon:Request(op, record, routes, options)
		options = options or {}
		self.requests = self.requests or {}
		self.requests[record.requestId] = options
		local ok = self:SubmitRecord(op, record, routes, options)
		if ok then
			self.API.Delay(
				math.max(0, (options.expires or (self.now + self:GetCommOperation(op).lifetime)) - self.now),
				function()
					if self.requests[record.requestId] == options then
						self.requests[record.requestId] = nil
						if options.onExpire then
							options.onExpire()
						end
					end
				end
			)
		end
		return ok
	end
	function addon:Respond(...)
		return self:SubmitRecord(...)
	end
	function addon:GetCommunicationRequestProgress(id, owner)
		local options = self.requests and self.requests[id]
		if options and options.owner == owner then return { startedAt = owner.startedAt } end
	end
	function addon:CancelCommRequest(id)
		if self.requests then
			self.requests[id] = nil
		end
	end
	function addon:OnCommReceived(prefix, message, route, sender)
		if type(message) ~= "table" or self:IsIgnoredPlayerName(sender) or not self.isEnabled then
			return false
		end
		local op = message.operation
		local data = self:CopyCommRecord(op, message.record)
		if not data then
			return false
		end
		data.senderName, data.requesterName = sender, sender
		if op == "QSHR" then
			return self:HandlePartyQuestShareMessage(data, sender, { distribution = route })
		end
		if op == "QCMP" then
			return self:HandleQuestCompareRequest(data)
		end
		if op == "QCRS" then
			return self:HandleQuestCompareResponse(data, sender)
		end
		return false
	end
	addon.API.IsOnQuest = function(id)
		if addon.unreadable then
			return nil
		end
		for _, entry in ipairs(addon.entries) do
			if entry.questId == id then
				return true
			end
		end
		return false
	end
	function addon:Advance(seconds)
		self.now = self.now + seconds
		self:ProgressQuestCompareResponses(self.now)
		for _ = 1, 1000 do
			local nextIndex
			for i, job in ipairs(self.delayed) do
				if job.time <= self.now then
					nextIndex = i
					break
				end
			end
			if not nextIndex then
				return
			end
			table.remove(self.delayed, nextIndex).callback()
		end
		error("unbounded fixture timer loop")
	end
	function addon:Roster(...)
		self.partyMembers, self.partyMemberOrder = {}, { ... }
		for _, member in ipairs(self.partyMemberOrder) do
			self.partyMembers[member] = { fullName = member, classFile = "MAGE" }
		end
	end
	addon:Roster(addon.name, "Friend-Realm")
	return addon
end

local function CompleteReply(addon, name, id, count)
	local held = addon.heldReplies and addon.heldReplies[id] or {}
	return addon:HandleQuestCompareResponse({
		requestId = id,
		snapshotId = "fixture-snapshot",
		revision = "fixture-revision",
		classFile = "MAGE",
		count = count or #held,
		entries = held,
	}, name)
end
local function Reply(addon, name, entries, complete)
	local member = addon.partyQuestCompareSession.byName[name]
	local id = member.requestId
	addon.heldReplies = addon.heldReplies or {}
	addon.heldReplies[id] = addon:DeepCopy(entries)
	if complete then
		return CompleteReply(addon, name, id)
	end
end

local function SharePacket(addon, requestId, questId, status, target)
	return {
		requestId = requestId or "share-1",
		targetName = target or addon.name,
		questID = questId or 1,
		status = status or "request",
	}
end

QuestTogether:RegisterTest(
	"party compare defaults to all quests with an opt-in own-quest filter and waits for complete snapshots",
	function()
		local a = Fixture(nil, { Quest(1, "Local", true) })
		Equal(QuestTogether.DEFAULTS.profile.compareHideOtherQuests, false)
		-- Earlier unreleased profiles must also receive the new show-all default.
		a.options = { compareShowOtherQuests = false }
		a:ApplyDefaults(a.options, QuestTogether.DEFAULTS.profile)
		a:RefreshPartyQuestCompare()
		Equal(#a:BuildPartyQuestDiffRows(), 1)
		Equal(a:BuildPartyQuestDiffRows()[1].cells[2], "Loading")
		Reply(a, "Friend-Realm", { Quest(2, "Other", true, true) }, false)
		Equal(#a:BuildPartyQuestDiffRows(), 1) -- Uncertified remote rows stay private.
		a:SetOption("compareHideOtherQuests", true)
		Equal(#a:BuildPartyQuestDiffRows(), 1)
		Equal(a:BuildPartyQuestDiffRows()[1].title, "Local")
		a:SetOption("compareHideOtherQuests", false)
		Equal(#a:BuildPartyQuestDiffRows(), 1) -- Uncertified remote rows stay private.
		Equal(a:BuildPartyQuestDiffRows()[1].cells[1], "Have")
		local member = a.partyQuestCompareSession.byName["Friend-Realm"]
		CompleteReply(a, member.name, member.requestId, 1)
		local rows = a:BuildPartyQuestDiffRows()
		Equal(rows[1].title, "Local")
		Equal(rows[1].cells[2], "Absent")
		Equal(rows[1].action, "share")
		Equal(rows[2].cells[2], "Ready")
		Equal(rows[2].action, "request")
	end
)

QuestTogether:RegisterTest(
	"party diff rejects mismatched atomic counts before marking absent quests missing",
	function()
		local a = Fixture(nil, { Quest(1) })
		a:RefreshPartyQuestCompare()
		local member = a.partyQuestCompareSession.byName["Friend-Realm"]
		Equal(CompleteReply(a, member.name, member.requestId, 2), false)
		Reply(a, member.name, { Quest(2) }, false)
		Equal(CompleteReply(a, member.name, member.requestId, 2), false)
		Equal(member.state, "loading")
		Reply(a, member.name, { Quest(2), Quest(3) }, true)
		Equal(member.state, "ready")
		Equal(a:BuildPartyQuestDiffRows()[1].cells[2], "Absent")
	end
)

QuestTogether:RegisterTest("party diff keeps timeout and unreadable snapshots unknown", function()
	local a = Fixture(nil, { Quest(1) })
	a:RefreshPartyQuestCompare()
	a:Advance(181)
	Equal(a:BuildPartyQuestDiffRows()[1].cells[2], "Unknown")
	Equal(a:BuildPartyQuestDiffRows()[1].action, nil)
	a:RefreshPartyQuestCompare()
	Reply(a, "Friend-Realm", { Quest(2, nil, true) }, true)
	a.unreadable = true
	a:RefreshLocalPartyQuestCompare()
	a:SetOption("compareHideOtherQuests", false)
	Equal(a:BuildPartyQuestDiffRows()[1].cells[1], "Unknown")
	Equal(a:BuildPartyQuestDiffRows()[1].action, nil)
end)

QuestTogether:RegisterTest("party diff refresh isolates generations and same-tick requests", function()
	local a = Fixture()
	a:Roster(a.name, "Friend-Realm", "Third-Realm")
	a:RefreshPartyQuestCompare()
	local old = a.partyQuestCompareSession
	local oldId = old.byName["Friend-Realm"].requestId
	assert(oldId ~= old.byName["Third-Realm"].requestId)
	a:RefreshPartyQuestCompare()
	assert(oldId ~= a.partyQuestCompareSession.byName["Friend-Realm"].requestId)
	Equal(CompleteReply(a, "Friend-Realm", oldId, 0), false)
	Equal(a.partyQuestCompareSession.byName["Friend-Realm"].state, "loading")
	a:ResetCommsState()
	a:Advance(200)
	Equal(a.partyQuestCompareSession, nil)
end)

QuestTogether:RegisterTest("party diff rejects outsiders and clears departed member snapshots", function()
	local a = Fixture(nil, { Quest(1) })
	a:RefreshPartyQuestCompare()
	local id = a.partyQuestCompareSession.byName["Friend-Realm"].requestId
	Equal(CompleteReply(a, "Stranger-Realm", id, 0), false)
	a:Roster(a.name)
	a:OnPartyQuestRosterChanged()
	Equal(#a.partyQuestCompareSession.members, 1)
	Equal(CompleteReply(a, "Friend-Realm", id, 0), false)
end)

QuestTogether:RegisterTest("party diff reports send failures and requires the current protocol", function()
	local a = Fixture()
	a.sendFails = true
	a:RefreshPartyQuestCompare()
	Equal(a.partyQuestCompareSession.byName["Friend-Realm"].state, "unavailable")
	a.sendFails = false
	a:RefreshPartyQuestCompare()
	Reply(a, "Friend-Realm", { Quest(1, nil, true) }, true)
	a:SetOption("compareHideOtherQuests", false)
	Equal(a:BuildPartyQuestDiffRows()[1].action, "request")
	Equal(a.partyQuestCompareSession.byName["Friend-Realm"].supportsShareRequests, true)
	Equal(a:DecodeCommFrame("QCDN|1,r,Friend-Realm,0"), nil)
	Equal(a:DecodeCommFrame("QCQE|1,r,Friend-Realm,quest"), nil)
end)

QuestTogether:RegisterTest("party diff share rechecks live ownership shareability and restrictions", function()
	local a = Fixture(nil, { Quest(1, nil, true) })
	Equal(a:SharePartyDiffQuest(1), true)
	a.entries[1].isPushable = false
	Equal(a:SharePartyDiffQuest(1), false)
	a.entries[1].isPushable = true
	a.blocked = true
	Equal(a:SharePartyDiffQuest(1), false)
	a.blocked = false
	a.entries = {}
	Equal(a:SharePartyDiffQuest(1), false)
	Equal(a.pushes, 1)
end)

QuestTogether:RegisterTest("share requests disabled by an ordinary option decline and retire pending prompts", function()
	local a = Fixture(nil, {Quest(1, nil, true)})
	a:SetOption("allowIncomingShareRequests", false)
	local replies = {}
	function a:SendPartyQuestShareMessage(_, _, _, status) replies[#replies+1] = status; return true end
	assert(not a:HandlePartyQuestShareMessage(SharePacket(a), "Friend-Realm", "PARTY"))
	assert(not a:GetNextPartyQuestShareRequest() and a.pushes == 0 and replies[1] == "declined")
	a:SetOption("allowIncomingShareRequests", true); a:Advance(6)
	assert(a:HandlePartyQuestShareMessage(SharePacket(a, "second"), "Friend-Realm", "PARTY"))
	local pending = assert(a:GetNextPartyQuestShareRequest())
	a:SetOption("allowIncomingShareRequests", false)
	a:ApplyFeaturePolicies({allowIncomingShareRequests=true}, false)
	assert(not a:GetNextPartyQuestShareRequest() and replies[#replies] == "declined")
	assert(not a:ConfirmPartyQuestShare(pending, true, false) and a.pushes == 0)
end)

QuestTogether:RegisterTest("party share requests ask by default and remember explicit always allow consent", function()
	local a = Fixture(nil, { Quest(1, nil, true) })
	Equal(a:HandlePartyQuestShareMessage(SharePacket(a), "Friend-Realm", "PARTY"), true)
	Equal(a.pushes, 0)
	local request = a:GetNextPartyQuestShareRequest()
	assert(request)
	Equal(a:ConfirmPartyQuestShare(request, true, false), true)
	Equal(a:GetOption("autoAcceptPartyShareRequests"), true)
	Equal(a.pushes, 1)
	a:Advance(6)
	Equal(a:HandlePartyQuestShareMessage(SharePacket(a, "r2"), "Friend-Realm", "PARTY"), true)
	Equal(a.pushes, 2)
	Equal(a:GetNextPartyQuestShareRequest(), nil)
	a:SetOption("autoAcceptPartyShareRequests", false)
	a:Advance(6)
	a:HandlePartyQuestShareMessage(SharePacket(a, "r3"), "Friend-Realm", "PARTY")
	Equal(a.pushes, 2)
	assert(a:GetNextPartyQuestShareRequest())
end)

QuestTogether:RegisterTest("party share failed automatic call falls back to manual consent once", function()
	local a = Fixture(nil, { Quest(1, nil, true) })
	a:SetOption("autoAcceptPartyShareRequests", true)
	a.pushFails = true
	a:HandlePartyQuestShareMessage(SharePacket(a), "Friend-Realm", "PARTY")
	Equal(a.pushes, 1)
	local request = a:GetNextPartyQuestShareRequest()
	assert(request)
	a:Advance(1)
	Equal(a.pushes, 1)
	a.pushFails = false
	Equal(a:ConfirmPartyQuestShare(request, false, false), true)
	Equal(a.pushes, 2)
end)

QuestTogether:RegisterTest("party share requests validate routes identities and typed request fields", function()
	local a = Fixture(nil, { Quest(1, nil, true) })
	for _, route in ipairs({ "CHANNEL", "RAID_WARNING", "GUILD" }) do
		Equal(a:HandlePartyQuestShareMessage(SharePacket(a), "Friend-Realm", route), false)
	end
	Equal(a:HandlePartyQuestShareMessage(SharePacket(a), "Stranger-Realm", "PARTY"), false)
	Equal(
		a:HandlePartyQuestShareMessage(SharePacket(a, nil, nil, nil, "Someone-Realm"), "Friend-Realm", "PARTY"),
		false
	)
	for _, change in ipairs({
		{ key = "questID", value = 0 },
		{ key = "questID", value = 1.5 },
		{ key = "questID", value = -1 },
		{ key = "questID", value = math.huge },
		{ key = "questID", value = 2147483648 },
		{ key = "status", value = "unknown" },
		{ key = "requestId", value = "" },
		{ key = "requestId", value = "invalid,id" },
		{ key = "requestId", value = string.rep("r", 81) },
	}) do
		local payload = SharePacket(a)
		payload[change.key] = change.value
		assert(not a:HandlePartyQuestShareMessage(payload, "Friend-Realm", "PARTY"), change.key)
		Equal(a.partyQuestShareState, false)
		Equal(#a.wire, 0)
	end
	Equal(a:HandlePartyQuestShareMessage("1,r," .. a.name .. ",1,request", "Friend-Realm", "PARTY"), false)
	a.ignored = "Friend-Realm"
	Equal(a:HandlePartyQuestShareMessage(SharePacket(a), "Friend-Realm", "PARTY"), false)
	Equal(a.pushes, 0)
	Equal(a:GetNextPartyQuestShareRequest(), nil)
	a.ignored = nil
	assert(a:HandlePartyQuestShareMessage(SharePacket(a), "Friend-Realm", "PARTY"))
	assert(a:GetNextPartyQuestShareRequest(), "the same fixture must admit a valid request")
end)

QuestTogether:RegisterTest("party share replay and bursts do not repeat automatic shares", function()
	local a = Fixture(nil, { Quest(1, nil, true) })
	a:SetOption("autoAcceptPartyShareRequests", true)
	local packet = SharePacket(a)
	a:HandlePartyQuestShareMessage(packet, "Friend-Realm", "PARTY")
	Equal(a:HandlePartyQuestShareMessage(packet, "Friend-Realm", "PARTY"), false)
	Equal(a:HandlePartyQuestShareMessage(SharePacket(a, "r2"), "Friend-Realm", "PARTY"), false)
	a:Advance(6)
	Equal(a:HandlePartyQuestShareMessage(packet, "Friend-Realm", "PARTY"), false)
	Equal(a.pushes, 1)
end)

QuestTogether:RegisterTest("party share stale consent never shares or enables automatic sharing", function()
	for _, change in ipairs({ "departed", "expired", "removed", "unshareable", "restricted", "disabled", "ignored" }) do
		local a = Fixture(nil, { Quest(1, nil, true) })
		a:HandlePartyQuestShareMessage(SharePacket(a), "Friend-Realm", "PARTY")
		local request = a:GetNextPartyQuestShareRequest()
		if change == "departed" then
			a:Roster(a.name)
		elseif change == "expired" then
			a.now = a.now + 61
		elseif change == "removed" then
			a.entries = {}
		elseif change == "unshareable" then
			a.entries[1].isPushable = false
		elseif change == "restricted" then
			a.blocked = true
		elseif change == "disabled" then
			a.isEnabled = false
		elseif change == "ignored" then
			a.ignored = "Friend-Realm"
		end
		Equal(a:ConfirmPartyQuestShare(request, true, false), false)
		Equal(a.pushes, 0)
		Equal(a:GetOption("autoAcceptPartyShareRequests"), nil)
	end
end)

QuestTogether:RegisterTest("party share restricted incoming requests never queue a later share", function()
	local a = Fixture(nil, { Quest(1, nil, true) })
	a:SetOption("autoAcceptPartyShareRequests", true)
	a.blocked = true
	Equal(a:HandlePartyQuestShareMessage(SharePacket(a), "Friend-Realm", "PARTY"), false)
	a.blocked = false
	a:Advance(180)
	Equal(a.pushes, 0)
	Equal(a:GetNextPartyQuestShareRequest(), nil)
end)

QuestTogether:RegisterTest("party share expiry decline and disable clear pending prompts", function()
	local a = Fixture(nil, { Quest(1, nil, true) })
	a:HandlePartyQuestShareMessage(SharePacket(a), "Friend-Realm", "PARTY")
	a:Advance(61)
	Equal(a:GetNextPartyQuestShareRequest(), nil)
	a:HandlePartyQuestShareMessage(SharePacket(a, "r2"), "Friend-Realm", "PARTY")
	Equal(a:FinishPartyQuestShare(a:GetNextPartyQuestShareRequest(), "declined"), true)
	Equal(a:GetNextPartyQuestShareRequest(), nil)
	a:Advance(6)
	a:HandlePartyQuestShareMessage(SharePacket(a, "r3"), "Friend-Realm", "PARTY")
	local stale = a:GetNextPartyQuestShareRequest()
	a:ResetCommsState()
	a:Advance(61)
	Equal(a:ConfirmPartyQuestShare(stale, true), false)
	Equal(a.pushes, 0)
end)

QuestTogether:RegisterTest("party share request and consent complete through two addon transports", function()
	local a, b = Fixture("Me-Realm"), Fixture("Friend-Realm", { Quest(1, "Together", true) })
	a:Roster(a.name, b.name)
	b:Roster(a.name, b.name)
	a:SetOption("compareHideOtherQuests", false)
	a:RefreshPartyQuestCompare()
	Reply(a, b.name, b.entries, true)
	local function Deliver(sender, receiver)
		receiver:OnCommReceived(receiver.commPrefix, sender.wire[#sender.wire], "PARTY", sender.name)
	end
	Equal(a:RequestPartyQuestShare(1, b.name), true)
	Equal(a:RequestPartyQuestShare(1, b.name), false)
	Deliver(a, b)
	Equal(b.pushes, 0)
	Deliver(b, a)
	Equal(a:GetPartyQuestShareStatus(1), "Awaiting confirmation")
	Equal(b:ConfirmPartyQuestShare(b:GetNextPartyQuestShareRequest(), false), true)
	Deliver(b, a)
	Equal(a:GetPartyQuestShareStatus(1), "Share attempted")
	Equal(b.pushes, 1)
end)

QuestTogether:RegisterTest("focused player share actions ignore list filters and the default quest owner", function()
	for _, filter in ipairs({ { "ownership", "all" }, { "ownership", "mine" }, { "search", "unrelated" },
		{ "progress", "ready" }, { "action", "share" } }) do
		for _, target in ipairs({ "Friend-Realm", "Third-Realm" }) do
			local a = Fixture(nil, { Quest(1, "Local quest", true) })
			a:Roster(a.name, "Friend-Realm", "Third-Realm")
			a:RefreshPartyQuestCompare()
			Reply(a, "Friend-Realm", { Quest(2, "Shared quest", true) }, true)
			Reply(a, "Third-Realm", { Quest(2, "Shared quest", true) }, true)
			local owner
			for _, row in ipairs(a:BuildPartyQuestDiffRows()) do
				if row.questId == 2 then owner = row.owner end
			end
			Equal(owner, "Friend-Realm")
			a:SetPartyQuestCompareFilter(filter[1], filter[2])
			if filter[2] ~= "all" then
				for _, row in ipairs(a:BuildPartyQuestDiffRows()) do assert(row.questId ~= 2) end
			end
			a.API.IsInRaid = function() return false end
			function a:GetPartyNavigationPeer() return { questID = 2, title = "Shared quest" } end
			function a:WouldPartyQuestFollowCycle() return false end
			local actions, menu = {}, { CreateTitle = function() end }
			function menu:CreateButton(label, callback) actions[label] = callback end
			a:PopulatePartyFocusMenu(menu, target)
			local before = #a.wire
			assert(actions["Request Share"])()
			Equal(#a.wire, before + 1)
			Equal(a.wire[#a.wire].operation, "QSHR")
			Equal(a.wire[#a.wire].record.questID, 2)
			Equal(a.wire[#a.wire].record.targetName, target)
			Equal(a.lastRoutes[1].target, target)
			actions["Request Share"]()
			Equal(#a.wire, before + 1, "repeated menu clicks retain the request cooldown")
		end
	end
end)

QuestTogether:RegisterTest("selected share owners still require complete capable current snapshots", function()
	for _, change in ipairs({ "loading", "unsupported", "notPushable", "absent", "localLoading", "localOwned" }) do
		local a = Fixture()
		a:RefreshPartyQuestCompare()
		Reply(a, "Friend-Realm", { Quest(1, "Shared quest", true) }, true)
		local session = a.partyQuestCompareSession
		local member = session.byName["Friend-Realm"]
		if change == "loading" then member.state = "loading"
		elseif change == "unsupported" then member.supportsShareRequests = false
		elseif change == "notPushable" then member.entries[1].isPushable = nil
		elseif change == "absent" then member.entries[1] = nil
		elseif change == "localLoading" then session.byName[a.name].state = "loading"
		else session.byName[a.name].entries[1] = Quest(1) end
		local before = #a.wire
		Equal(a:RequestPartyQuestShare(1, member.name), false)
		Equal(#a.wire, before)
	end
end)

QuestTogether:RegisterTest(
	"party diff snapshots preserve Forever full names across the codec boundary",
	function()
		local a = Fixture("Anakin Ofthesea", { Quest(1, "Shared", true) })
		local b = Fixture("Anakin Othername", { Quest(1, "Shared", true), Quest(2, "Remote only", true) })
		a:Roster(a.name, b.name)
		b:Roster(a.name, b.name)
		a:RefreshPartyQuestCompare()
		b:OnCommReceived(b.commPrefix, a.wire[1], "PARTY", a.name)
		b:Advance(0.2)
		b:Advance(0.2)
		Equal(#b.wire, 1)
		a:OnCommReceived(a.commPrefix, b.wire[1], "PARTY", b.name)
		Equal(a.partyQuestCompareSession.byName[b.name].state, "ready")
		Equal(a.partyQuestCompareSession.byName[b.name].supportsShareRequests, true)
		a:SetOption("compareHideOtherQuests", false)
		local rows = a:BuildPartyQuestDiffRows()
		Equal(#rows, 2)
		Equal(rows[1].title, "Remote only")
		Equal(rows[1].owner, "Anakin Othername")
		Equal(rows[1].action, "request")
	end
)

QuestTogether:RegisterTest("party share acknowledgement requires exact request sender and quest", function()
	local a = Fixture()
	a:Roster(a.name, "Friend-Realm", "Third-Realm")
	a:SetOption("compareHideOtherQuests", false)
	a:RefreshPartyQuestCompare()
	Reply(a, "Friend-Realm", { Quest(1, nil, true) }, true)
	a:RequestPartyQuestShare(1, "Friend-Realm")
	local id = next(a.partyQuestShareState.outgoing)
	Equal(a:HandlePartyQuestShareMessage(SharePacket(a, id, 1, "sent"), "Third-Realm", "PARTY"), false)
	Equal(a:HandlePartyQuestShareMessage(SharePacket(a, id, 2, "sent"), "Friend-Realm", "PARTY"), false)
	Equal(a:HandlePartyQuestShareMessage(SharePacket(a, "wrong", 1, "sent"), "Friend-Realm", "PARTY"), false)
	Equal(a:HandlePartyQuestShareMessage(SharePacket(a, id, 1, "declined"), "Friend-Realm", "PARTY"), true)
	Equal(a:HandlePartyQuestShareMessage(SharePacket(a, id, 1, "sent"), "Friend-Realm", "PARTY"), false)
	Equal(a:GetPartyQuestShareStatus(1), "Request declined")
end)

QuestTogether:RegisterTest(
	"party share requester expires missing replies and rechecks newly accepted quests",
	function()
		local a = Fixture()
		a:SetOption("compareHideOtherQuests", false)
		a:RefreshPartyQuestCompare()
		Reply(a, "Friend-Realm", { Quest(1, nil, true) }, true)
		a.entries = { Quest(1, nil, true) }
		Equal(a:RequestPartyQuestShare(1, "Friend-Realm"), false)
		a.entries = {}
		Equal(a:RequestPartyQuestShare(1, "Friend-Realm"), true)
		a:Advance(61)
		Equal(a:GetPartyQuestShareStatus(1), "Request expired")
		Equal(a:RequestPartyQuestShare(1, "Friend-Realm"), true)
	end
)

QuestTogether:RegisterTest("party share incoming queue has a hard bound", function()
	local a = Fixture(nil, { Quest(1, nil, true) })
	for i = 1, 11 do
		local name = "Member" .. i .. "-Realm"
		a.partyMembers[name] = { fullName = name }
		Equal(a:HandlePartyQuestShareMessage(SharePacket(a, "r" .. i), name, "PARTY"), i <= 10)
	end
	local count = 0
	for _ in pairs(a.partyQuestShareState.incoming) do
		count = count + 1
	end
	Equal(count, 10)
	a:Advance(61)
	Equal(next(a.partyQuestShareState.incoming), nil)
end)

local function Frame(parent, owner, template)
	return QuestTogether:ApplyTestUITemplate(
		QuestTogether:CreateTestUIRegion(owner or (parent and parent.owner), parent, "Frame"), template
	)
end

local function SetScrollOffset(bar, pixels)
	bar:SetScrollPercentage(bar.qtScrollMaximum > 0 and pixels / bar.qtScrollMaximum or 0, true)
end

local function GetScrollOffset(bar)
	return bar:GetScrollPercentage() * bar.qtScrollMaximum
end

local function AttachUI(addon)
	local parent = Frame(nil, addon)
	function addon:GetOwnedUIParent()
		return parent
	end
	function addon:CanAccessForeignFrame()
		return true
	end
	function addon:CreateOwnedWindowFrame(_, _, owner, template)
		return Frame(owner, nil, template)
	end
	function addon:CreateOwnedUICleanupFrame()
		-- Parentless cleanup observers are independent of a retired UI owner's
		-- broad combat flag, just as the production cleanup driver is.
		return Frame(nil, {})
	end
	return parent
end

function QuestTogether:CreateTestPartyQuestCompareFixture(entries)
	local addon = Fixture(nil, entries)
	AttachUI(addon)
	return addon
end

QuestTogether:RegisterTest("PQL paints the selected theme before its first visible frame", function()
	for _, mode in ipairs({ "party", "target" }) do
		for _, theme in ipairs({ "qt_dark", "qt_light", "dialogue_light", "dialogue_dark" }) do
			local a = Fixture(nil, { Quest(1, "First quest") })
			AttachUI(a)
			a.options.lightMode = theme == "qt_light"
			a.options.useDialogueUITheme = theme:find("dialogue", 1, true) ~= nil
			a.API.GetDialogueUITheme = function() return theme == "dialogue_dark" and 2 or 1 end
			a.QueuePartyQuestCompareRender = QuestTogether.QueuePartyQuestCompareRender
			local frame = a:CreatePartyQuestCompareWindow()
			local shows = 0
			frame:HookScript("OnShow", function()
				shows = shows + 1
				local expected = a:GetScrollWindowTheme()
				assert(frame.displaySession == a.partyQuestCompareSession, "session must render before Show")
				Equal(frame.title.textColor[1], expected.heading[1])
				if expected.artwork then
					assert(not frame.parchment:IsShown())
					Equal(frame.windowThemeBackground[1].texture, expected.artwork)
					assert(frame.windowThemeBackground[1]:IsShown())
				else
					Equal(frame.parchment.vertexColor[1], expected.tint[1])
				end
			end)
			assert(mode == "party" and a:OpenPartyQuestCompare() or a:OpenPlayerQuestCompare("Friend-Realm"))
			Equal(shows, 1)
		end
	end
end)

QuestTogether:RegisterTest("native owned scrollbars preserve pixel ranges and retire held input on hide", function()
	local a = Fixture()
	local parent = AttachUI(a)
	local calls, offset = 0, nil
	local bar = a:CreateOwnedScrollBar(a.CreateOwnedWindowFrame, parent, false, function(value)
		calls, offset = calls + 1, value
	end)
	Equal(bar.template, "MinimalScrollBar")
	Equal(a:UpdateOwnedScrollBar(bar, 75, 300, 100, 30), 75)
	Equal(calls, 0) -- Model-to-control updates must not feed back into rendering.
	Equal(bar:GetVisibleExtentPercentage(), 0.25)
	Equal(bar:GetScrollPercentage(), 0.25)
	bar.Forward:RunScript("OnMouseDown", "LeftButton")
	Equal(calls, 1)
	Equal(offset, 105)
	bar:TriggerEvent("OnScroll", "bad")
	Equal(calls, 1)
	local heldUpdate = assert(bar:GetScript("OnUpdate"))
	a.blocked = true
	bar:TriggerEvent("OnScroll", 0.5)
	bar.Forward:RunScript("OnMouseDown", "LeftButton")
	heldUpdate(bar, 0.5)
	Equal(calls, 1)
	a.blocked = false
	heldUpdate(bar, 0.5)
	Equal(calls, 1)
	Equal(bar:GetScript("OnUpdate"), nil)
	bar.Forward:RunScript("OnMouseDown", "LeftButton")
	Equal(calls, 2)
	parent:Hide()
	Equal(bar:GetScript("OnUpdate"), nil)
	bar:TriggerEvent("OnScroll", 1)
	bar.Forward:RunScript("OnMouseDown", "LeftButton")
	Equal(bar:GetScript("OnUpdate"), nil)
	Equal(calls, 2)
	parent:Show()
	Equal(a:UpdateOwnedScrollBar(bar, 75, 0, 100, 30), 0)
	Equal(bar:IsShown(), false)
	Equal(bar:GetScrollPercentage(), 0)
	Equal(calls, 2)
	Equal(a.invalidCalls, nil)
end)

QuestTogether:RegisterTest("party quest search retains native clear and focus scripts alongside filtering", function()
	local a = Fixture(nil, { Quest(1, "Find me"), Quest(2, "Another quest") })
	AttachUI(a)
	a:OpenPartyQuestCompare()
	a:RenderPartyQuestCompare()
	local search = a.partyQuestCompareWindow.search
	Equal(search.template, "SearchBoxTemplate")
	search:SetFocus()
	search:SetText("Find")
	Equal(a.partyQuestCompareSession.search, "Find")
	Equal(search.clearButton:IsShown(), true)
	Equal(search.Instructions:IsShown(), false)
	search.clearButton:Click()
	Equal(a.partyQuestCompareSession.search, "")
	Equal(search:HasFocus(), false)
	Equal(search.clearButton:IsShown(), false)
	Equal(search.Instructions:IsShown(), true)
end)

QuestTogether:RegisterTest(
	"party chat reminder renders choices resets checkbox and safely dismisses during restrictions",
	function()
		local a = Fixture()
		AttachUI(a)
		a.db = { profile = a.options }
		a.options.announceToNonQTParty = true
		a.suppressLocalAnnouncementDisplayDuringTests = false
		function a:GetNonQTPartyMembers()
			return { "Friend-Realm" }
		end
		function a:IsRuntimeRestrictionTypeActive()
			return false
		end
		function a:RefreshOptionsWindow() end
		a:UpdatePartyChatReminder()
		a.now = a.now + 10
		a:UpdatePartyChatReminder()
		local frame = a.partyChatReminderFrame
		assert(frame:IsShown())
		Equal(frame.remember:GetChecked(), false)
		assert(frame.members.text:find("Friend-Realm", 1, true))
		frame.remember:SetChecked(true)
		a.blocked = true
		frame.close.scripts.OnClick()
		Equal(frame:IsShown(), false)
		Equal(a.options.hidePartyChatReminder, nil)
		a.blocked = false
		a:UpdatePartyChatReminder()
		Equal(frame:IsShown(), true)
		frame.keep.scripts.OnClick()
		Equal(frame:IsShown(), false)
		Equal(a.options.hidePartyChatReminder, true)
		Equal(a.options.announceToNonQTParty, true)
		a.options.hidePartyChatReminder = false
		a:ResetPartyChatReminder()
		a:UpdatePartyChatReminder()
		a.now = a.now + 10
		a:UpdatePartyChatReminder()
		Equal(frame.remember:GetChecked(), false)
		frame.disable.scripts.OnClick()
		Equal(a.options.announceToNonQTParty, false)
		Equal(frame:IsShown(), false)
		a:RenderPartyChatReminder(nil)
	end
)

QuestTogether:RegisterTest(
	"party chat reminder saves explicit preferences despite discovery before the button click",
	function()
		for _, turnOff in ipairs({ false, true }) do
			local a = Fixture()
			AttachUI(a)
			a.db = { profile = { announceToNonQTParty = true, hidePartyChatReminder = false } }
			-- Exercise real validation, persistence, and the synchronous settings
			-- callback that retires the reminder when its preference changes.
			a.GetOption = QuestTogether.GetOption
			a.SetOption = QuestTogether.SetOption
			a.suppressLocalAnnouncementDisplayDuringTests = false
			local members = { "Friend-Realm" }
			function a:GetNonQTPartyMembers() return members end
			function a:IsRuntimeRestrictionTypeActive() return false end
			function a:RefreshOptionsWindow() end
			a:UpdatePartyChatReminder()
			a.now = a.now + 10
			a:UpdatePartyChatReminder()
			local frame = a.partyChatReminderFrame
			assert(frame:IsShown())
			frame.remember:SetChecked(true)
			-- Presence arrives after the displayed roster, before the click's
			-- membership recheck. Discovery must not discard a settings choice.
			members = {}
			local button = turnOff and frame.disable or frame.keep
			button.scripts.OnClick()
			Equal(a:GetOption("hidePartyChatReminder"), true)
			Equal(a:GetOption("announceToNonQTParty"), not turnOff)
			Equal(frame:IsShown(), false)
			members = { "New-Realm" }
			a:UpdatePartyChatReminder()
			a.now = a.now + 10
			a:UpdatePartyChatReminder()
			Equal(frame:IsShown(), false)
			a:ResetPartyChatReminder()
			a:UpdatePartyChatReminder()
			Equal(frame:IsShown(), false)
		end
	end
)

QuestTogether:RegisterTest(
	"party chat reminder preserves a visible roster redraw but resets choices across prompt lifetimes",
	function()
		local function Reminder()
			local a = Fixture()
			AttachUI(a)
			a.db = { profile = { announceToNonQTParty = true, hidePartyChatReminder = false } }
			a.GetOption, a.SetOption = QuestTogether.GetOption, QuestTogether.SetOption
			a.suppressLocalAnnouncementDisplayDuringTests = false
			a.reminderMembers = { "A-Realm", "B-Realm" }
			function a:GetNonQTPartyMembers() return self.reminderMembers end
			function a:IsRuntimeRestrictionTypeActive() return false end
			function a:RefreshOptionsWindow() end
			a:UpdatePartyChatReminder()
			a.now = a.now + 10
			a:UpdatePartyChatReminder()
			local frame = a.partyChatReminderFrame
			assert(frame:IsShown())
			frame.remember:SetChecked(true)
			return a, frame
		end
		local a, frame = Reminder()
		a.reminderMembers = { "B-Realm" }
		a:UpdatePartyChatReminder()
		Equal(frame:IsShown(), true)
		Equal(frame.remember:GetChecked(), true)
		Equal(frame.members.text, "B-Realm")
		frame.keep.scripts.OnClick()
		Equal(a:GetOption("hidePartyChatReminder"), true)
		a.reminderMembers = { "B-Realm", "C-Realm" }
		a:UpdatePartyChatReminder()
		a.now = a.now + 10
		a:UpdatePartyChatReminder()
		Equal(frame:IsShown(), false)

		for _, boundary in ipairs({ "hidden", "reset", "profile", "clock", "preview" }) do
			local owner, prompt = Reminder()
			if boundary == "hidden" then
				owner.reminderMembers = {}
				owner:UpdatePartyChatReminder()
			elseif boundary == "reset" then owner:ResetPartyChatReminder()
			elseif boundary == "profile" then
				owner.db.profile = { announceToNonQTParty = true, hidePartyChatReminder = false }
			elseif boundary == "clock" then owner.now = 1
			elseif boundary == "preview" then
				owner:ShowPartyChatReminderPreview()
				local preview = owner.partyChatReminderPreviewFrame
				Equal(preview.remember:GetChecked(), false)
				preview.remember:SetChecked(true)
				owner:ShowPartyChatReminderPreview()
				Equal(preview.remember:GetChecked(), false)
				owner:ClosePartyChatReminderPreview()
				owner:ResetPartyChatReminder()
			end
			owner.reminderMembers = { "B-Realm" }
			owner:UpdatePartyChatReminder()
			owner.now = owner.now + 10
			owner:UpdatePartyChatReminder()
			Equal(prompt:IsShown(), true)
			Equal(prompt.remember:GetChecked(), false)
			Equal(owner:GetOption("hidePartyChatReminder"), false)
		end
	end
)

QuestTogether:RegisterTest(
	"party chat preview command is isolated from real acknowledgements settings and normal help",
	function()
		local a = Fixture()
		AttachUI(a)
		a.db = { profile = {} }
		a.printed = {}
		function a:Print(text)
			self.printed[#self.printed + 1] = text
		end
		function a:GetNonQTPartyMembers()
			error("preview must not inspect party")
		end
		local real = { request = {} }
		a.partyChatReminderState = real
		assert(a:HandleSlashCommand("partychatpreview"))
		local frame = a.partyChatReminderPreviewFrame
		assert(frame:IsShown())
		frame.remember:SetChecked(true)
		frame.disable.scripts.OnClick()
		Equal(frame:IsShown(), false)
		Equal(a.options.announceToNonQTParty, nil)
		Equal(a.options.hidePartyChatReminder, nil)
		Equal(a.partyChatReminderState, real)
		Equal(#a.wire, 0)
		assert(a:ShowPartyChatReminderPreview())
		Equal(frame.remember:GetChecked(), false)
		frame.keep.scripts.OnClick()
		Equal(a.partyChatReminderState, real)
		a:PrintHelp()
		assert(not table.concat(a.printed, "\n"):find("partychatpreview", 1, true))
		a:PrintDebugHelp()
		assert(table.concat(a.printed, "\n"):find("/qt preview share|join|partychat", 1, true))
		a.blocked = true
		Equal(a:ShowPartyChatReminderPreview(), false)
		Equal(frame:IsShown(), false)
	end
)

QuestTogether:RegisterTest("late quest title notifications refresh exhausted PQL polling and surviving cache consumers", function()
	for _, mode in ipairs({ "cached", "evicted" }) do
		local a = Fixture()
		AttachUI(a)
		a.QueuePartyQuestCompareRender = QuestTogether.QueuePartyQuestCompareRender
		local loaded = {}
		function a:GetQuestSnapshot() end
		a.API.GetLocalizedQuestTitle = function(id) return loaded[id] end
		a.API.RequestLocalizedQuestTitle = function() return true end
		assert(a:OpenPartyQuestCompare())
		Reply(a, "Friend-Realm", { Quest(1, "결속") }, true)
		a:Advance(0.1)
		a:Advance(31)
		a:Advance(31)
		local frame, session = a.partyQuestCompareWindow, a.partyQuestCompareSession
		Equal(session.titleRequests[1].count, 2)
		assert(not session.titleRefreshPending, "fixture must exhaust the bounded title polling")
		Equal(frame.rows[1].title.text, "[?] 결속")
		loaded[1] = "The Binding"
		a.now = a.now + 6
		if mode == "cached" then
			-- A hover gets the now-available native title before its load event.
			Equal(a:GetLocalizedQuestTitle(1), "The Binding")
		else
			-- Other displayed quests can evict a completed load's negative entry.
			for id = 2, 258 do
				loaded[id] = "Other local quest " .. id
				a:GetLocalizedQuestTitle(id)
			end
			assert(not a.localizedQuestTitles.entries[1])
		end
		a:QUEST_DATA_LOAD_RESULT(nil, 1, true)
		a:Advance(0.1)
		Equal(frame.rows[1].title.text, "[?] The Binding")
		Equal(session.members[2].entries[1].questTitle, "결속", "presentation cannot rewrite the certified snapshot")
		-- A queued notification must not refresh a replacement or dismissed UI.
		a:OnPartyQuestTitleChanged(1)
		a:CancelPartyQuestCompare()
		frame:Hide()
		function a:RenderPartyQuestCompare() error("retired title notification reached the renderer") end
		a.partyQuestCompareSession = { members = { { entries = { [1] = Quest(1) } } } }
		a:Advance(0.1)
		assert(not frame:IsShown())
	end
end)

QuestTogether:RegisterTest("remote PQL titles render plain text without rewriting certified wire snapshots", function()
	local a = Fixture()
	AttachUI(a)
	function a:GetQuestSnapshot() end
	function a:GetLocalizedQuestTitle() end
	a.QueuePartyQuestCompareRender = QuestTogether.QueuePartyQuestCompareRender
	assert(a:OpenPartyQuestCompare())
	local member = a.partyQuestCompareSession.byName["Friend-Realm"]
	local source = "|cffff0000|Hquest:1:0|h[결속]|h|r|TInterface\\Icons\\INV_Misc_QuestionMark:128:128|t|Aknown:128:128|a\n"
	local record = {
		requestId = member.requestId, snapshotId = "plain-title-snapshot", revision = "plain-title-revision",
		count = 2, entries = { Quest(1, source), Quest(2, "|TOnlyAnIcon:128:128|t") },
	}
	local wire = assert(a:EncodeCommRecord("QCRS", record))
	local decoded = assert(a:DecodeCommRecord("QCRS", wire))
	assert(a:HandleQuestCompareResponse(decoded, member.name))
	a:Advance(0.1)
	local titles = {}
	for _, row in ipairs(a.partyQuestCompareWindow.rows) do
		if row.data then titles[row.data.questId] = row.title.text end
	end
	Equal(titles[1], "[?] [결속]")
	Equal(titles[2], "[?] Quest 2")
	Equal(member.entries[1].questTitle, source)
	Equal(member.revision, "plain-title-revision")
	Equal(assert(a:EncodeCommRecord("QCRS", decoded)), wire)
	-- A reused revision must retain its original certificate and sanitized view.
	a:RefreshPartyQuestCompare(nil, nil, true)
	member = a.partyQuestCompareSession.byName[member.name]
	assert(a:HandleQuestCompareResponse({ requestId = member.requestId, snapshotId = "unchanged-title-snapshot",
		revision = "plain-title-revision", count = 2, unchanged = true }, member.name))
	a:Advance(0.1)
	Equal(member.entries[1].questTitle, source)
	Equal(member.revision, "plain-title-revision")
end)

QuestTogether:RegisterTest("comparison titles refresh on load results and drain a bounded load queue", function()
	local a = Fixture()
	AttachUI(a)
	a.QueuePartyQuestCompareRender = QuestTogether.QueuePartyQuestCompareRender
	local loaded, requests = {}, {}
	function a:GetQuestSnapshot()
		return nil
	end
	a.API.GetLocalizedQuestTitle = function(id)
		return loaded[id]
	end
	a.API.RequestLocalizedQuestTitle = function(id)
		requests[#requests + 1] = id
	end
	a:OpenPartyQuestCompare()
	local remote = {}
	for id = 1, 12 do
		remote[id] = Quest(id, "Foreign title " .. id)
	end
	Reply(a, "Friend-Realm", remote, true)
	a:Advance(0.1)
	Equal(#requests, 10)
	local id = a.partyQuestCompareWindow.rows[1].data.questId
	loaded[id] = "A loaded local title"
	a:QUEST_DATA_LOAD_RESULT(nil, id, true)
	a:Advance(0.1)
	local displayed = false
	for _, row in ipairs(a.partyQuestCompareWindow.rows) do
		if row.data and row.data.questId == id then
			Equal(row.title.text, "[?] A loaded local title")
			displayed = true
		end
	end
	assert(displayed, "native load completion must replace the displayed fallback immediately")
	local wires = #a.wire
	for _ = 1, 8 do
		a:Advance(30)
	end
	local counts = {}
	for _, questID in ipairs(requests) do
		counts[questID] = (counts[questID] or 0) + 1
	end
	for questID = 1, 12 do
		Equal(counts[questID], questID == id and 1 or 2)
	end
	Equal(#a.wire, wires, "title refresh must not request new remote snapshots")
	assert(not a.partyQuestCompareSession.titleRefreshPending)
	local total = #requests
	a:Advance(90)
	Equal(#requests, total)
end)

QuestTogether:RegisterTest("quest title load events guard restrictions and cannot revive closed comparisons", function()
	local a = Fixture()
	AttachUI(a)
	a.QueuePartyQuestCompareRender = QuestTogether.QueuePartyQuestCompareRender
	local title
	function a:GetQuestSnapshot()
		return nil
	end
	a.API.GetLocalizedQuestTitle = function()
		return title
	end
	a.API.RequestLocalizedQuestTitle = function() end
	a:OpenPartyQuestCompare()
	Reply(a, "Friend-Realm", { Quest(1, "Sent title") }, true)
	a:Advance(0.1)
	Equal(a.partyQuestCompareWindow.rows[1].title.text, "[?] Sent title")
	title = "Local title"
	a:QUEST_DATA_LOAD_RESULT(nil, 1, false)
	a:Advance(0.1)
	Equal(a.partyQuestCompareWindow.rows[1].title.text, "[?] Sent title")
	a.blocked = true
	a:QUEST_DATA_LOAD_RESULT(nil, 1, true)
	a:Advance(0.1)
	Equal(a.partyQuestCompareWindow.rows[1].title.text, "[?] Sent title")
	a.blocked = false
	a:FlushDeferredWork("test resume")
	Equal(a.partyQuestCompareWindow.rows[1].title.text, "[?] Local title")
	-- Queue another result, then close before its callback executes.
	a.localizedQuestTitles.entries[1].title = nil
	a:QUEST_DATA_LOAD_RESULT(nil, 1, true)
	a:CancelPartyQuestCompare()
	a.partyQuestCompareWindow:Hide()
	a:Advance(60)
	assert(not a.partyQuestCompareSession and not a.partyQuestCompareWindow:IsShown())
	-- Replacing a session before a queued render must not render its successor.
	a:OpenPartyQuestCompare()
	a:Advance(0.1)
	a:QueuePartyQuestCompareRender()
	a:CancelPartyQuestCompare()
	a.partyQuestCompareSession = { members = {} }
	function a:RenderPartyQuestCompare()
		error("stale render reached replacement session")
	end
	a:Advance(0.1)
end)

QuestTogether:RegisterTest(
	"party compare vertical scrollbar follows filtered rows and resets a collapsed range",
	function()
		local entries = {}
		for id = 1, 11 do
			entries[id] = Quest(id)
		end
		local a = Fixture(nil, entries)
		AttachUI(a)
		a:OpenPartyQuestCompare()
		local frame = a.partyQuestCompareWindow
		Equal(frame.vertical:IsShown(), false)
		Equal(frame.horizontal:IsShown(), false)
		a:RenderPartyQuestCompare()
		Equal(frame.vertical:IsShown(), false) -- Exactly one full page fits.
		Reply(a, "Friend-Realm", { Quest(14), Quest(15) }, true)
		a:RenderPartyQuestCompare()
		Equal(frame.vertical:IsShown(), true)
		Equal(frame.horizontal:IsShown(), false)
		SetScrollOffset(frame.vertical, 1 * 42)
		Equal(a.partyQuestCompareSession.offset, 1)
		a:SetPartyQuestCompareFilter("ownership", "mine")
		a:RenderPartyQuestCompare()
		Equal(frame.vertical:IsShown(), false)
		Equal(GetScrollOffset(frame.vertical), 0)
		Equal(a.partyQuestCompareSession.offset, 0)
		a:SetPartyQuestCompareFilter("ownership", "all")
		a:RenderPartyQuestCompare()
		Equal(frame.vertical:IsShown(), true)
		frame.refresh.scripts.OnClick()
		a:RenderPartyQuestCompare()
		Equal(frame.vertical:IsShown(), true) -- Retain old rows while fresh data is pending.
	end
)

QuestTogether:RegisterTest(
	"party compare horizontal scrollbar follows column overflow independently of rows",
	function()
		local a = Fixture(nil, { Quest(1) })
		local parent = AttachUI(a)
		parent:SetSize(1920, 1200)
		a:OpenPartyQuestCompare()
		a:RenderPartyQuestCompare()
		local frame = a.partyQuestCompareWindow
		a:Roster(a.name, "Friend-Realm", "Third-Realm", "Fourth-Realm", "Fifth-Realm", "Sixth-Realm")
		a:OnPartyQuestRosterChanged()
		a:RenderPartyQuestCompare()
		local originalWidth = frame:GetWidth()
		-- Wide viewports stretch the action area; find the fixed column minimum.
		frame:SetSize(780, frame:GetHeight())
		a:RenderPartyQuestCompare()
		frame:SetSize(frame.content:GetWidth() + 62, frame:GetHeight())
		a:RenderPartyQuestCompare()
		Equal(frame.horizontal:IsShown(), false) -- Exactly fitting columns need no bar.
		frame:SetSize(frame.content:GetWidth() + 61, frame:GetHeight())
		a:RenderPartyQuestCompare()
		Equal(frame.horizontal:IsShown(), true)
		Equal(frame.vertical:IsShown(), false)
		SetScrollOffset(frame.horizontal, 1)
		Equal(frame.viewport.horizontalScroll, 1)
		frame:SetSize(originalWidth, frame:GetHeight())
		a:Roster(a.name, "Friend-Realm")
		a:OnPartyQuestRosterChanged()
		a:RenderPartyQuestCompare()
		Equal(frame.horizontal:IsShown(), false)
		Equal(GetScrollOffset(frame.horizontal), 0)
		Equal(frame.viewport.horizontalScroll, 0)
		a:Roster(a.name, "Friend-Realm", "Third-Realm", "Fourth-Realm", "Fifth-Realm", "Sixth-Realm")
		a:OnPartyQuestRosterChanged()
		a:RenderPartyQuestCompare()
		Equal(frame.horizontal:IsShown(), true)
		SetScrollOffset(frame.horizontal, 20)
		Equal(frame.viewport.horizontalScroll, 20)
		a:Roster(a.name, "Friend-Realm")
		a:OnPartyQuestRosterChanged()
		a:RenderPartyQuestCompare()
		Equal(frame.horizontal:IsShown(), false)
		Equal(frame.vertical:IsShown(), false)
		Equal(GetScrollOffset(frame.horizontal), 0)
		Equal(frame.viewport.horizontalScroll, 0)
	end
)

QuestTogether:RegisterTest("party diff UI renders a bounded row pool and filter and share callbacks", function()
	local a = Fixture(nil, { Quest(1, "Share me", true) })
	function a:GetOwnedUIParent()
		return Frame()
	end
	function a:CanAccessForeignFrame()
		return true
	end
	function a:CreateOwnedWindowFrame(_, _, parent, template)
		return Frame(parent, nil, template)
	end
	a:OpenPartyQuestCompare()
	Reply(a, "Friend-Realm", { Quest(2, "Request me", true) }, true)
	a:RenderPartyQuestCompare()
	local frame = a.partyQuestCompareWindow
	Equal(#frame.rows, 26)
	Equal(frame.title.text, "Party Quest Log")
	Equal(frame.filter.text, "Filters")
	Equal(#a:BuildPartyQuestDiffRows(), 2)
	a:SetPartyQuestCompareFilter("ownership", "mine")
	a:RenderPartyQuestCompare()
	Equal(a:GetOption("compareHideOtherQuests"), true)
	Equal(#a:BuildPartyQuestDiffRows(), 1)
	Equal(frame.rows[1].action.text, "Share")
	frame.rows[1].action.scripts.OnClick()
	Equal(a.pushes, 1)
	a:SetPartyQuestCompareFilter("ownership", "all")
	a:RenderPartyQuestCompare()
	Equal(frame.rows[1].action.text, "Request Share")
	frame.rows[1].action.scripts.OnClick()
	Equal(a:GetPartyQuestShareStatus(2), "Request sent")
	a:RenderPartyQuestCompare()
	Equal(frame.rows[1].hint.text, "Request sent")
	frame:Hide()
	Equal(a.partyQuestCompareSession, nil)
end)

QuestTogether:RegisterTest("party share consent UI resets checkbox between requests and hides on expiry", function()
	local a = Fixture(nil, { Quest(1, "Share me", true) })
	function a:GetOwnedUIParent()
		return Frame()
	end
	function a:CanAccessForeignFrame()
		return true
	end
	function a:CreateOwnedWindowFrame(_, _, parent, template)
		return Frame(parent, nil, template)
	end
	function a:GetQuestTitle()
		return "Share me"
	end
	a:HandlePartyQuestShareMessage(SharePacket(a), "Friend-Realm", "PARTY")
	a:RenderPartyQuestSharePrompt()
	local frame = a.partyQuestSharePrompt
	Equal(frame.always.checked, false)
	frame.always:SetChecked(true)
	a:FinishPartyQuestShare(frame.request, "declined")
	a:RenderPartyQuestSharePrompt()
	Equal(frame.shown, false)
	a:Advance(6)
	a:HandlePartyQuestShareMessage(SharePacket(a, "r2"), "Friend-Realm", "PARTY")
	a:RenderPartyQuestSharePrompt()
	Equal(frame.always.checked, false)
	a:Advance(61)
	a:RenderPartyQuestSharePrompt()
	Equal(frame.shown, false)
end)

local function PreviewFixture()
	local addon = Fixture()
	addon.createdFrames = 0
	function addon:GetOwnedUIParent()
		return Frame()
	end
	function addon:CanAccessForeignFrame()
		return true
	end
	function addon:CreateOwnedWindowFrame(_, _, parent, template)
		self.createdFrames = self.createdFrames + 1
		return Frame(parent, nil, template)
	end
	local function RejectLiveAccess()
		error("preview must not access live quest, sharing or saved-option paths")
	end
	for _, method in ipairs({
		"RefreshPartyRoster",
		"RequestQuestCompare",
		"GetQuestShareAvailability",
		"SharePartyDiffQuest",
		"RequestPartyQuestShare",
		"SendPartyQuestShareMessage",
		"GetPartyQuestShareStatus",
		"SendWireMessageToAnnouncementRoutes",
		"SetOption",
	}) do
		addon[method] = RejectLiveAccess
	end
	function addon:BuildQuestCompareEntries()
		return nil
	end -- Standalone fictional fixture.
	addon.API.PushQuestToParty = RejectLiveAccess
	return addon
end

QuestTogether:RegisterTest("open Party Quest Log preview follows ChocolateBars with its search and session intact", function()
	local a = PreviewFixture()
	a.isEnabled = false
	a.options.useChocolateBarsTheme = true
	local flavor = "espresso"
	a.API.GetChocolateBarsFlavor = function() return flavor end
	assert(a:OpenPartyQuestComparePreview())
	local preview = a.partyQuestComparePreview
	local log, session = preview.partyQuestCompareWindow, preview.partyQuestCompareSession
	local artwork = log.windowThemeBackground
	Equal(artwork.theme.name, "Espresso Truffle")
	log:SetHeight(500)
	assert(not artwork.etching or not artwork.etching:IsShown(), "full quest list must have a clean background")
	preview:SetPartyQuestCompareFilter("search", "Defias")
	log:SetHeight(690)
	local picture = artwork.etching
	assert(picture:IsShown() and picture.texCoords[1] == artwork.theme.scene[1])
	local y = select(5, picture:GetPoint())
	assert(y >= 40 and log:GetHeight() - y - picture.height >= artwork.contentEnd)
	a:RefreshLinkedWindowThemeTracking()
	flavor = "peanutbutter"
	local watcher = a.linkedWindowThemeWatcher
	watcher:GetScript("OnUpdate")(watcher, .2)
	Equal(artwork.theme.name, "Peanut Butter Chocolate")
	assert(picture:IsShown() and picture.texCoords[1] == artwork.theme.scene[1])
	Equal(preview.partyQuestCompareSession, session)
	Equal(log.search:GetText(), "Defias")
	assert(log:IsShown() and log.windowThemeBackground == artwork)
end)

QuestTogether:RegisterTest("compare debug command opens private UI without live state or settings", function()
	local a = PreviewFixture()
	a.isEnabled = false -- A visual preview also works solo with runtime features off.
	a.options.compareHideOtherQuests = true
	local liveSession = { members = {}, marker = "live" }
	local liveShares = { outgoing = { untouched = true } }
	a.partyQuestCompareSession, a.partyQuestShareState = liveSession, liveShares
	a.pendingQuestCompareRequests.keep = { marker = "pending" }
	assert(a:HandleSlashCommand("  preview   COMPARE  "))
	local preview, livePending = a.partyQuestComparePreview, a.pendingQuestCompareRequests.keep
	local frame = preview.partyQuestCompareWindow
	Equal(frame.shown, true)
	Equal(a.options.compareHideOtherQuests, true)
	Equal(a.partyQuestCompareSession, liveSession)
	Equal(a.partyQuestShareState, liveShares)
	Equal(a.pendingQuestCompareRequests.keep, livePending)
	Equal(#a.wire, 0)
	Equal(a.pushes, 0)
	Equal(#a.delayed, 0)
end)

QuestTogether:RegisterTest("compare preview actions simulate feedback and Refresh and filter stay private", function()
	local a = PreviewFixture()
	assert(a:OpenPartyQuestComparePreview())
	local preview, share, request = a.partyQuestComparePreview
	local frame = preview.partyQuestCompareWindow
	for _, row in ipairs(frame.rows) do
		if row.data and row.data.action == "share" and not share then
			share = row
		end
		if row.data and row.data.action == "request" and not request then
			request = row
		end
	end
	assert(share and request)
	local sharedID, requestedID = share.data.questId, request.data.questId
	share.action.scripts.OnClick()
	Equal(share.hint.text, "Share attempted")
	request.action.scripts.OnClick()
	Equal(request.hint.text, "Awaiting confirmation")
	assert(frame.summary.text:find("Preview only", 1, true))
	preview:SetPartyQuestCompareFilter("ownership", "mine")
	for _, row in ipairs(preview:BuildPartyQuestDiffRows()) do
		assert(
			preview.partyQuestCompareSession.byName[preview.partyQuestCompareSession.playerName].entries[row.questId]
		)
	end
	Equal(a.options.compareHideOtherQuests, nil)
	frame.refresh.scripts.OnClick()
	Equal(preview.statuses[sharedID], nil)
	Equal(preview.statuses[requestedID], nil)
	Equal(preview.partyQuestCompareSession.offset, 0)
	Equal(GetScrollOffset(frame.horizontal), 0)
	Equal(frame.filter.text, "Filters (1)")
	Equal(#a.wire, 0)
	Equal(a.pushes, 0)
end)

QuestTogether:RegisterTest("compare preview reuses its window and cancels closed and restricted actions", function()
	local a = PreviewFixture()
	assert(a:OpenPartyQuestComparePreview())
	local preview = a.partyQuestComparePreview
	local frame, created = preview.partyQuestCompareWindow, a.createdFrames
	local shareRow
	for _, row in ipairs(frame.rows) do
		if row.data and row.data.action == "share" then
			shareRow = row
			break
		end
	end
	assert(shareRow)
	local questID, callback = shareRow.data.questId, shareRow.action.scripts.OnClick
	frame:Hide()
	Equal(preview.partyQuestCompareSession, nil)
	callback()
	Equal(preview.statuses[questID], nil, "a stale row callback must not act after close")
	assert(a:OpenPartyQuestComparePreview())
	Equal(a.partyQuestComparePreview, preview)
	Equal(a.createdFrames, created)
	a.blocked = true
	callback()
	Equal(preview.statuses[questID], nil)
	a.blocked = false
	a:ResetPartyQuestCompare()
	Equal(frame.shown, false)
	Equal(preview.partyQuestCompareSession, nil)
	assert(a:OpenPartyQuestComparePreview())
	function a:OpenPartyQuestCompare()
		return "live"
	end
	for _, command in ipairs({ "pql", "  PQL  ", "compare" }) do
		assert(a:OpenPartyQuestComparePreview())
		Equal(a:HandleSlashCommand(command), "live")
		Equal(frame.shown, false)
		Equal(preview.partyQuestCompareSession, nil)
	end
end)

QuestTogether:RegisterTest("compare preview refuses restricted creation without creating UI or work", function()
	local a = PreviewFixture()
	a.blocked = true
	local printed
	function a:Print() error("preview failures must not print") end
	function a:RecordDiagnosticWarning(_, message)
		printed = message
	end
	Equal(a:OpenPartyQuestComparePreview(), false)
	assert(printed:find("restricted", 1, true))
	Equal(rawget(a, "partyQuestComparePreview"), false)
	Equal(a.createdFrames, 0)
	Equal(#a.wire, 0)
	Equal(#a.delayed, 0)
end)

QuestTogether:RegisterTest("party diff reads continue while UI presentation is restricted", function()
	for _, restriction in ipairs({ "native", "combat" }) do
		local a = Fixture(nil, { Quest(1, "Local", true) })
		AttachUI(a)
		a.QueuePartyQuestCompareRender = QuestTogether.QueuePartyQuestCompareRender
		if restriction == "native" then
			a.mapVisible = true
		end
		assert(a:OpenPartyQuestCompare())
		a.blocked = true
		a:Roster(a.name, "Friend-Realm", "Third-Realm")
		a:OnPartyQuestRosterChanged()
		local session = a.partyQuestCompareSession
		Equal(session.byName[a.name].state, "ready")
		local reads = a.snapshotReads or 0
		a:Advance(1)
		Equal(a.snapshotReads or 0, reads, "a completed snapshot does not poll")
		a.mapVisible, a.blocked = false, false
		a:FlushDeferredWork("restriction ended")
		a:Advance(0.1)
		Equal(a.snapshotReads, reads)
		Equal(session.byName[a.name].state, "ready")
		Equal(a.partyQuestCompareWindow.rows[1].data.questId, 1)
		Equal(a.pushes, 0)
	end
end)

QuestTogether:RegisterTest("party diff deferred local reads belong to one comparison lifetime", function()
	local a = Fixture(nil, { Quest(1) })
	-- Artificially park preparation to test retired view work, not native access policy.
	local policy = a.IsWorkBlocked
	function a:IsWorkBlocked(kind)
		return kind == "quest_snapshot_refresh" and self.blocked or policy(self, kind)
	end
	a.blocked = true
	a:RefreshPartyQuestCompare()
	local old = a.partyQuestCompareSession
	local oldWork
	for _, work in pairs(a.workState.entries) do
		if work.key == "party_compare_local" then
			oldWork = work
		end
	end
	assert(oldWork)
	a:RefreshPartyQuestCompare()
	a.blocked = false
	oldWork.callback()
	Equal(a.snapshotReads, nil)
	Equal(old.byName[a.name].state, "loading")
	a:FlushDeferredWork("restriction ended")
	Equal(a.snapshotReads, 1)
	Equal(a.partyQuestCompareSession.byName[a.name].state, "ready")
	a:OnPartyQuestLogChanged()
	a:CancelPartyQuestCompare()
	a:Advance(1)
	Equal(a.snapshotReads, 1)
	a:RefreshPartyQuestCompare()
	a:OnPartyQuestLogChanged()
	a:ResetPartyQuestCompare()
	a:Advance(1)
	Equal(a.snapshotReads, 2)
end)

QuestTogether:RegisterTest(
	"party share successive quests wait for their owner cooldown without delayed sends",
	function()
		local a = Fixture("Me-Realm")
		local b = Fixture("Friend-Realm", { Quest(1, "First", true), Quest(2, "Second", true) })
		a:Roster(a.name, b.name)
		b:Roster(a.name, b.name)
		a.options.compareHideOtherQuests = false
		a:RefreshPartyQuestCompare()
		Reply(a, b.name, b.entries, true)
		local function Deliver(sender, receiver)
			receiver:OnCommReceived(receiver.commPrefix, sender.wire[#sender.wire], "PARTY", sender.name)
		end
		assert(a:RequestPartyQuestShare(1, b.name))
		Deliver(a, b)
		Deliver(b, a)
		Equal(a:GetPartyQuestShareStatus(1), "Awaiting confirmation")
		local sent = #a.wire
		a:Advance(1)
		b:Advance(1)
		Equal(a:RequestPartyQuestShare(2, b.name), false)
		Equal(#a.wire, sent)
		Equal(a:GetPartyQuestShareStatus(2), nil)
		assert(a:GetPartyQuestShareRequestCooldown(b.name) > 0)
		local renders = a.renders
		a:Advance(5)
		b:Advance(5)
		assert(a.renders > renders, "cooldown expiry must refresh disabled buttons")
		Equal(#a.wire, sent, "expiry must never send or share for the user")
		Equal(b.pushes, 0)
		Equal(a:GetPartyQuestShareRequestCooldown(b.name), 0)
		assert(a:RequestPartyQuestShare(2, b.name))
		Deliver(a, b)
		Deliver(b, a)
		Equal(a:GetPartyQuestShareStatus(2), "Awaiting confirmation")
		local count = 0
		for _ in pairs(b.partyQuestShareState.incoming) do
			count = count + 1
		end
		Equal(count, 2)
	end
)

QuestTogether:RegisterTest(
	"party share admission failures reply and rejected requests never become later approvals",
	function()
		for _, reason in ipairs({ "cooldown", "queue", "replay capacity" }) do
			local a, b = Fixture("Me-Realm"), Fixture("Friend-Realm", { Quest(1, "Remote", true) })
			a:Roster(a.name, b.name)
			b:Roster(a.name, b.name)
			a.options.compareHideOtherQuests = false
			a:RefreshPartyQuestCompare()
			Reply(a, b.name, b.entries, true)
			local state = b:GetPartyQuestShareState()
			if reason == "cooldown" then
				state.peers[a.name] = b.now + 5
			end
			if reason == "queue" then
				for i = 1, 10 do
					state.incoming["occupied" .. i] = { expires = b.now + 60 }
				end
			end
			if reason == "replay capacity" then
				for i = 1, 128 do
					state.recent["old" .. i] = b.now + 120
				end
			end
			assert(a:RequestPartyQuestShare(1, b.name))
			local wire = a.wire[#a.wire]
			b:OnCommReceived(b.commPrefix, wire, "PARTY", a.name)
			Equal(#b.wire, 1)
			a:OnCommReceived(a.commPrefix, b.wire[1], "PARTY", b.name)
			local status, waiting = a:GetPartyQuestShareStatus(1)
			Equal(status, "The other player has too many share requests. Try again shortly.")
			Equal(waiting, false)
			Equal(b.pushes, 0)
			-- Replay suppression remains bounded. An admitted replay-cache entry
			-- also rejects the same request after the cooldown/queue frees up.
			if reason ~= "replay capacity" then
				state.incoming = {}
				b:Advance(6)
				b.options.autoAcceptPartyShareRequests = true
				b:OnCommReceived(b.commPrefix, wire, "PARTY", a.name)
				Equal(b.pushes, 0)
				Equal(#b.wire, 1)
			end
		end
	end
)

QuestTogether:RegisterTest("party diff inherited visibility preserves sessions but explicit close cancels", function()
	for _, kind in ipairs({ "live", "preview" }) do
		local a = Fixture(nil, { Quest(1, "Local", true) })
		local parent = AttachUI(a)
		local controller = a
		if kind == "live" then
			assert(a:OpenPartyQuestCompare())
			a:RenderPartyQuestCompare()
		else
			assert(a:OpenPartyQuestComparePreview())
			controller = a.partyQuestComparePreview
		end
		local frame, session = controller.partyQuestCompareWindow, controller.partyQuestCompareSession
		parent:Hide()
		assert(frame:IsShown() and not frame:IsVisible())
		Equal(controller.partyQuestCompareSession, session)
		parent:Show()
		assert(frame:IsVisible())
		Equal(controller.partyQuestCompareSession, session)
		parent:Hide()
		frame.close.scripts.OnClick()
		Equal(controller.partyQuestCompareSession, nil)
		Equal(frame:IsShown(), false)
		parent:Show()
		Equal(frame:IsVisible(), false)
	end
end)

QuestTogether:RegisterTest("quest area and level filters combine with party ownership and sort unknowns last", function()
	local a = Fixture(nil, { Quest(1, "Zulu", true), Quest(2, "Alpha", true) })
	a:RefreshPartyQuestCompare(); a:Advance(0)
	Reply(a, "Friend-Realm", { Quest(2, "Alpha", true), Quest(3, "Beta", true), Quest(4, "Gamma", true) }, true)
	local session = a.partyQuestCompareSession
	session.questPresentation = {
		[1] = { questLevel = 10, questAreaMapID = 101 }, [2] = { questLevel = 25, questAreaMapID = 102 },
		[3] = { questLevel = 15, questAreaMapID = 101 }, [4] = {},
	}
	session.questAreaContext = { mapID = 101, name = "Forest", playerLevel = 20, areas = { [101] = "Forest", [102] = "Marsh" } }
	local function IDs()
		local result = {}; for _, row in ipairs(a:BuildPartyQuestDiffRows()) do result[#result + 1] = row.questId end
		return table.concat(result, ",")
	end
	a:SetPartyQuestCompareFilter("area", "current"); Equal(IDs(), "3,1")
	a:SetPartyQuestCompareFilter("ownership", "missing"); Equal(IDs(), "3"); Equal(session.totalQuests, 4)
	a:ResetPartyQuestCompareFilters(); a:SetPartyQuestCompareFilter("area", "map:102"); Equal(IDs(), "2")
	a:SetPartyQuestCompareFilter("area", "unknown"); Equal(IDs(), "4")
	a:ResetPartyQuestCompareFilters(); a:SetPartyQuestCompareFilter("level", "below"); Equal(IDs(), "3,1")
	a:SetPartyQuestCompareFilter("level", "above"); Equal(IDs(), "2")
	a:SetPartyQuestCompareFilter("level", "unknown"); Equal(IDs(), "4")
	a:ResetPartyQuestCompareFilters(); session.expandedQuestIds[1] = true
	a:SetPartyQuestCompareFilter("sort", "low"); Equal(IDs(), "1,3,2,4"); Equal(session.expandedQuestIds[1], true)
	a:SetPartyQuestCompareFilter("sort", "high"); Equal(IDs(), "2,3,1,4")
	a:SetPartyQuestCompareFilter("sort", "title"); Equal(IDs(), "2,3,4,1")
	a:ResetPartyQuestCompareFilters(); Equal(IDs(), "3,4,1,2")
	Equal(a:IsPartyQuestCompareFilterValue("area", "map:101"), true)
	Equal(a:IsPartyQuestCompareFilterValue("area", "map:00101"), false)
	Equal(a:IsPartyQuestCompareFilterValue("area", "map:1000001"), false)
	a.options.compareQuestArea = "map:101"; session.questAreaContext = nil
	Equal(a:GetPartyQuestCompareFilters().area, "map:101")
	local _, label = a:GetPartyQuestCompareFilterLabel(); assert(label:find("101", 1, true))
end, { offline = true })

QuestTogether:RegisterTest("quest area presentation resolves zones once and rendering consumes cached evidence", function()
	local a = Fixture(nil, { Quest(1), Quest(2), Quest(3) })
	a:RefreshPartyQuestCompare(); a:Advance(0)
	local session, reads = a.partyQuestCompareSession, 0
	a.API.UnitLevel = function() return 20 end
	a.API.GetBestMapForUnit = function() return 110 end
	a.API.GetMapInfo = function(id)
		reads = reads + 1
		return ({ [110] = { name = "Cave", mapType = 4, parentMapID = 101 },
			[101] = { name = "Forest", mapType = 3 }, [102] = { name = "Marsh", mapType = 3 },
			[1] = { name = "Continent", mapType = 2 } })[id]
	end
	a.API.GetQuestNextWaypointMapID = function(id) return id == 2 and 102 or 1 end
	a:PreparePartyQuestPresentation(session, { 1, 2, 3, 99 }, { [1] = { questAreaMapID = 110 }, [99] = { questAreaMapID = 102 } })
	Equal(session.questAreaContext.mapID, 101); Equal(session.questAreaContext.playerLevel, 20)
	Equal(session.questPresentation[1].questAreaMapID, 101)
	Equal(session.questPresentation[2].questAreaMapID, 102)
	Equal(session.questPresentation[3].questAreaMapID, nil)
	local before = reads
	a.API.GetQuestNextWaypointMapID = function() error("render must not read native quest locations") end
	a.API.GetMapInfo = function() error("render must not read native maps") end
	a:BuildPartyQuestDiffRows(); a:GetPartyQuestCompareFilterLabel(); a:GetPartyQuestCompareFilters()
	Equal(reads, before)
	local published = session.questPresentation
	a.partyQuestCompareSession = false
	a:PreparePartyQuestPresentation(session, { 1 }, {})
	Equal(session.questPresentation, published)
end, { offline = true })

-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest("party headers survive inherited visibility and retire hidden roster columns", function()
	for _, kind in ipairs({ "live", "preview" }) do
		local a = Fixture(nil, { Quest(1, "Local", true) })
		local parent = AttachUI(a)
		local function Open()
			if kind == "preview" then
				assert(a:OpenPartyQuestComparePreview())
				return a.partyQuestComparePreview
			end
			assert(a:OpenPartyQuestCompare())
			a:RenderPartyQuestCompare()
			return a
		end
		local controller = Open()
		local frame = controller.partyQuestCompareWindow
		local header = frame.focusButtons[2]
		assert(header:IsVisible() and header.paper:IsVisible())
		for _ = 1, 2 do
			parent:Hide()
			assert(header:IsShown() and not header:IsVisible())
			parent:Show()
			-- No new snapshot or render is needed to recover the header artwork.
			assert(header.paper:IsVisible())
			for _, part in ipairs(header.paper.panelParts) do
				Equal(part:IsShown(), part.panelActive == true)
			end
		end
		parent:Hide()
		frame.close.scripts.OnClick()
		parent:Show()
		Equal(frame:IsVisible(), false)
		controller = Open()
		Equal(controller.partyQuestCompareWindow, frame)
		assert(header.paper:IsVisible())
		if kind == "live" then
			parent:Hide()
			a:Roster(a.name)
			a:RefreshPartyQuestCompare()
			a:RenderPartyQuestCompare()
			Equal(header:IsShown(), false)
			parent:Show()
			Equal(header.paper:IsVisible(), false)
			for _, part in ipairs(header.paper.panelParts) do
				Equal(part:IsVisible(), false)
			end
			a:Roster(a.name, "Friend-Realm")
			a:RefreshPartyQuestCompare()
			a:RenderPartyQuestCompare()
			assert(header:IsVisible() and header.paper:IsVisible())
		end
	end
end, { offline = true })

QuestTogether:RegisterTest("party diff renders cooldown and terminal feedback beside retry actions", function()
	local a = Fixture()
	AttachUI(a)
	a.options.compareHideOtherQuests = false
	a:OpenPartyQuestCompare()
	Reply(a, "Friend-Realm", { Quest(1, "First", true), Quest(2, "Second", true) }, true)
	assert(a:RequestPartyQuestShare(1, "Friend-Realm"))
	a:RenderPartyQuestCompare()
	local frame = a.partyQuestCompareWindow
	Equal(frame.rows[2].action.enabled, false)
	Equal(frame.rows[2].action.text, "Please wait")
	a:Advance(6)
	a:RenderPartyQuestCompare()
	Equal(frame.rows[2].action.enabled, true)
	Equal(frame.rows[2].action.text, "Request Share")
	local id = next(a.partyQuestShareState.outgoing)
	a:HandlePartyQuestShareMessage(SharePacket(a, id, 1, "declined"), "Friend-Realm", "PARTY")
	a:RenderPartyQuestCompare()
	assert(frame.rows[1].action.shown and frame.rows[1].action.enabled)
	assert(frame.rows[1].hint.shown)
	Equal(frame.rows[1].hint.text, "Request declined")
	assert(a:RequestPartyQuestShare(1, "Friend-Realm"))
	a:Advance(61)
	a:RenderPartyQuestCompare()
	assert(frame.rows[1].action.shown and frame.rows[1].action.enabled)
	assert(frame.rows[1].hint.shown)
	Equal(frame.rows[1].hint.text, "Request expired")
	Equal(frame.rows[1].action.text, "Request Share")
	assert(a:RequestPartyQuestShare(1, "Friend-Realm"))
	a:RenderPartyQuestCompare()
	Equal(frame.rows[1].action.shown, false)
	Equal(frame.rows[1].hint.text, "Request sent")
end)

-- These UI fixtures pass schema-validated immutable objects through private
-- peers. Network fixtures cover actual framing, scheduling, loss and repair.
local function TargetFixture(name, entries)
	local addon = Fixture(name, entries)
	AttachUI(addon)
	addon.packets, addon.notices = {}, {}
	function addon:Print(message)
		self.notices[#self.notices + 1] = message
	end
	return addon
end

local function DeliverTargetPacket(sender, receiver, index, transportSender, channelName)
	local packet = sender.packets[index]
	receiver:OnCommReceived(
		receiver.commPrefix,
		packet.message,
		packet.distribution,
		transportSender or sender.name,
		7,
		channelName or "QuestTogether"
	)
end

QuestTogether:RegisterTest(
	"target compare authenticates private snapshots and isolates selected full identity",
	function()
		local a = TargetFixture("Anakin Ofthesea", { Quest(1, "Local", true) })
		local b = TargetFixture("Anakin Othername", { Quest(2, "Remote", true) })
		a:Roster(a.name, "Third Person")
		b:Roster(b.name)
		b.grouped = false
		assert(a:OpenPlayerQuestCompare(b.name))
		local session = a.partyQuestCompareSession
		Equal(session.mode, "target")
		Equal(session.targetName, b.name)
		Equal(#session.members, 2)
		Equal(session.members[2].name, b.name)
		Equal(session.byName["Third Person"], nil)
		Equal(#a.packets, 1)
		Equal(a.packets[1].distribution, "WHISPER")
		Equal(a.packets[1].target, b.name)
		DeliverTargetPacket(a, b, 1)
		b:Advance(0.2)
		Equal(#b.packets, 1)
		Equal(b.packets[1].distribution, "WHISPER")
		DeliverTargetPacket(b, a, 1, "Anakin Impostor")
		Equal(next(session.members[2].entries), nil)
		-- A forged sender cannot supply the complete snapshot.
		Equal(session.members[2].state, "loading")
		DeliverTargetPacket(b, a, 1)
		Equal(session.members[2].state, "ready")
		Equal(session.members[2].supportsShareRequests, true)
		local rows = a:BuildPartyQuestDiffRows()
		Equal(#rows, 2)
		for _, row in ipairs(rows) do
			Equal(row.action, nil)
			Equal(row.hint, "Join a party together to share quests.")
		end
		Equal(a:SharePartyDiffQuest(1), false)
		Equal(a:RequestPartyQuestShare(2, b.name), false)
		Equal(a.pushes, 0)
		Equal(#a.packets, 1)
		a:RenderPartyQuestCompare()
		Equal(a.partyQuestCompareWindow.title.text, "Compare Quests")
		assert(string.find(a.partyQuestCompareWindow.summary.text, "Join a party together", 1, true))
		Equal(a.partyQuestCompareWindow.rows[1].action.shown, false)
	end
)

QuestTogether:RegisterTest(
	"target compare changes route with membership without expanding the selected comparison",
	function()
		local a = TargetFixture(nil, { Quest(1, "Local", true) })
		a:Roster(a.name, "Friend-Realm", "Third-Realm")
		assert(a:OpenPlayerQuestCompare("Friend-Realm"))
		Equal(a.packets[1].distribution, "PARTY")
		Equal(a.packets[1].recipient, "Friend-Realm")
		Equal(#a.packets, 1)
		Reply(a, "Friend-Realm", {}, true)
		Equal(a:BuildPartyQuestDiffRows()[1].action, "share")
		a:RenderPartyQuestCompare()
		local staleAction = a.partyQuestCompareWindow.rows[1].action.scripts.OnClick
		local oldSession = a.partyQuestCompareSession
		a:Roster(a.name, "Third-Realm")
		-- Membership is rechecked even before the roster event refreshes the UI.
		Equal(a:SharePartyDiffQuest(1), false)
		a:OnPartyQuestRosterChanged()
		Equal(#a.partyQuestCompareSession.members, 2)
		Equal(a.partyQuestCompareSession.targetName, "Friend-Realm")
		Equal(a.packets[#a.packets].distribution, "WHISPER")
		assert(a.partyQuestCompareSession ~= oldSession)
		staleAction()
		Equal(a.pushes, 0)
		a:Roster(a.name, "Friend-Realm", "Third-Realm")
		a:OnPartyQuestRosterChanged()
		Equal(#a.partyQuestCompareSession.members, 2)
		Equal(a.packets[#a.packets].distribution, "PARTY")
		Equal(a.packets[#a.packets].recipient, "Friend-Realm")
		Reply(a, "Friend-Realm", {}, true)
		a:RenderPartyQuestCompare()
		a.partyQuestCompareWindow.rows[1].action.scripts.OnClick()
		Equal(a.pushes, 1)
		assert(a:OpenPartyQuestCompare())
		Equal(a.partyQuestCompareSession.mode, "party")
		Equal(#a.partyQuestCompareSession.members, 3)
		a:RenderPartyQuestCompare()
		Equal(a.partyQuestCompareWindow.title.text, "Party Quest Log")
	end
)

QuestTogether:RegisterTest("target compare refresh replacement close and disable reject late callbacks", function()
	local a = TargetFixture()
	assert(a:OpenPlayerQuestCompare("Nearby-Realm"))
	local oldSession = a.partyQuestCompareSession
	local oldId = oldSession.members[2].requestId
	local oldReceiver = a.pendingQuestCompareRequests[oldId].receiver
	a.partyQuestCompareWindow.refresh.scripts.OnClick()
	Equal(a.partyQuestCompareSession.targetName, "Nearby-Realm")
	Equal(a.pendingQuestCompareRequests[oldId], nil)
	oldReceiver.onEntry(Quest(1, "Stale", true))
	oldReceiver.onDone(true)
	Equal(next(oldSession.members[2].entries), nil)
	Equal(oldSession.members[2].state, "loading")
	assert(a:OpenPlayerQuestCompare("Other-Realm"))
	local session = a.partyQuestCompareSession
	local receiver = a.pendingQuestCompareRequests[session.members[2].requestId].receiver
	a.partyQuestCompareWindow.close.scripts.OnClick()
	Equal(a.partyQuestCompareSession, nil)
	Equal(next(a.pendingQuestCompareRequests), nil)
	receiver.onEntry(Quest(2, "Late", true))
	receiver.onDone(true)
	Equal(next(session.members[2].entries), nil)
	assert(a:OpenPlayerQuestCompare("Nearby-Realm"))
	session = a.partyQuestCompareSession
	receiver = a.pendingQuestCompareRequests[session.members[2].requestId].receiver
	a.isEnabled = false
	a:ResetPartyQuestCompare()
	receiver.onEntry(Quest(3, "Disabled", true))
	receiver.onDone(true)
	a:Advance(181)
	Equal(a.partyQuestCompareSession, nil)
	Equal(next(session.members[2].entries), nil)
	Equal(next(a.pendingQuestCompareRequests), nil)
end)

QuestTogether:RegisterTest(
	"target compare validates ignored self empty inaccessible and restricted selections",
	function()
		local a = TargetFixture()
		a.ignored = "Ignored-Realm"
		local unreadable = {}
		local canAccessValue = a.CanAccessValue
		function a:CanAccessValue(value)
			return value ~= unreadable and canAccessValue(self, value)
		end
		for _, name in ipairs({ "", a.name, a.ignored, unreadable }) do
			Equal(a:OpenPlayerQuestCompare(name), false)
		end
		a.blocked = true
		Equal(a:OpenPlayerQuestCompare("Nearby-Realm"), false)
		a.blocked = false
		a.isEnabled = false
		Equal(a:OpenPlayerQuestCompare("Nearby-Realm"), false)
		Equal(#a.packets, 0)
		Equal(a.partyQuestCompareSession, false)
	end
)

QuestTogether:RegisterTest("closing a target comparison immediately releases network and view ownership", function()
	local a = TargetFixture(nil, { Quest(1, "Local", true) })
	assert(a:OpenPlayerQuestCompare("Friend-Realm"))
	local id = a.partyQuestCompareSession.members[2].requestId
	assert(id and a.requests[id] and a:GetPendingQuestCompare(id))
	a:CancelPartyQuestCompare()
	assert(not a.requests[id] and not a:GetPendingQuestCompare(id))
end)

QuestTogether:RegisterTest("target compare ignore cleanup cancels snapshots and stale sharing actions", function()
	local a = TargetFixture(nil, { Quest(1, "Local", true) })
	assert(a:OpenPlayerQuestCompare("Friend-Realm"))
	local session = a.partyQuestCompareSession
	local receiver = a.pendingQuestCompareRequests[session.members[2].requestId].receiver
	Reply(a, "Friend-Realm", { Quest(2, "Remote", true) }, true)
	a:RenderPartyQuestCompare()
	a.ignored = "Friend-Realm"
	Equal(a:SharePartyDiffQuest(1), false)
	Equal(a:RequestPartyQuestShare(2, "Friend-Realm"), false)
	a:CancelIgnoredPlayerQuestCompare()
	Equal(a.partyQuestCompareSession, nil)
	Equal(a.partyQuestCompareWindow:IsShown(), false)
	receiver.onEntry(Quest(3, "Ignored", true))
	Equal(session.members[2].entries[3], nil)
	Equal(a.pushes, 0)
	Equal(next(a.pendingQuestCompareRequests), nil)
end)

QuestTogether:RegisterTest("target compare rejected requests and timeouts never claim missing quests", function()
	for _, failure in ipairs({ "send", "timeout" }) do
		local a = TargetFixture(nil, { Quest(1, "Local", true) })
		a.sendFails = failure == "send"
		assert(a:OpenPlayerQuestCompare("Nearby-Realm"))
		if failure == "timeout" then
			a:Advance(181)
		end
		Equal(a:BuildPartyQuestDiffRows()[1].cells[2], "Unknown")
		Equal(a:BuildPartyQuestDiffRows()[1].action, nil)
		Equal(next(a.pendingQuestCompareRequests), nil)
	end
end)

QuestTogether:RegisterTest("target compare retires orphaned loading columns while the map is open", function()
	local a = TargetFixture(nil, { Quest(1, "Local", true) })
	a.mapVisible = true
	assert(a:OpenPlayerQuestCompare("Nearby-Realm"))
	local session = a.partyQuestCompareSession
	local member = session.byName["Nearby-Realm"]
	local id, pending = member.requestId, a:GetPendingQuestCompare(member.requestId)
	assert(pending)
	a:ClearPendingQuestCompare(id, pending, "cancelled")
	local diagnostic = a:GetQuestCompareCommunicationDiagnostics()
	Equal(diagnostic.pendingRequests, 0)
	Equal(diagnostic.viewTargeted, true)
	Equal(diagnostic.viewRemoteLoading, 1)
	Equal(diagnostic.viewOrphanedLoads, 1)
	a:UpdatePartyQuestCompareFreshness()
	Equal(member.state, "unavailable")
	Equal(member.requestId, nil)
	Equal(member.refreshToken, nil)
	diagnostic = a:GetQuestCompareCommunicationDiagnostics()
	Equal(diagnostic.viewOrphanedLoads, 0)
	Equal(diagnostic.viewRemoteUnavailable, 1)
	Equal(session.byName[a.name].state, "ready", "visible map must not block local reads")
	pending.receiver.onEntry(Quest(2, "Stale", true))
	pending.receiver.onDone(true, true)
	Equal(member.state, "unavailable")
	Equal(member.entries[2], nil)
	assert(a:RefreshPartyQuestCompareMember(member.name))
	Equal(member.state, "loading")
	assert(a:GetPendingQuestCompare(member.requestId))
end)

QuestTogether:RegisterTest("target compare reads local data and receives remote data with the map open", function()
	local a = TargetFixture(nil, { Quest(1, "Local", true) })
	a.mapVisible = true
	assert(a:OpenPlayerQuestCompare("Nearby-Realm"))
	local session = a.partyQuestCompareSession
	local member = session.byName["Nearby-Realm"]
	a:UpdatePartyQuestCompareFreshness()
	Equal(member.state, "loading")
	Equal(a:GetPartyQuestSnapshotLabel(member), "Loading")
	Equal(session.byName[a.name].state, "ready")
	Reply(a, member.name, { Quest(2, "Remote", true) }, true)
	Equal(member.state, "ready")
	Equal(session.byName[a.name].state, "ready")
	Equal(member.entries[2].questTitle, "Remote")
	local diagnostic = a:GetQuestCompareCommunicationDiagnostics()
	Equal(diagnostic.viewRemoteReady, 1)
	Equal(diagnostic.viewLocalLoading, false)
	Equal(diagnostic.viewRemoteLoading, 0)
end)

QuestTogether:RegisterTest("target compare synchronous completion never reinstalls a finished request", function()
	for _, outcome in ipairs({ "ready", "timeout" }) do
		local a = TargetFixture(nil, { Quest(1, "Local", true) })
		function a:RequestQuestCompare(_, receiver)
			-- Reentrant maintenance must not retire the request before dispatch
			-- has returned its identity to the view.
			self:UpdatePartyQuestCompareFreshness()
			Equal(self.partyQuestCompareSession.members[2].state, "loading")
			if outcome == "ready" then receiver.onDone(true, true) else receiver.onTimeout() end
			return true, "finished-request"
		end
		assert(a:OpenPlayerQuestCompare("Nearby-Realm"))
		local member = a.partyQuestCompareSession.members[2]
		Equal(member.state, outcome)
		Equal(member.requestId, nil)
		Equal(member.refreshToken, nil)
		Equal(member.requesting, nil)
	end
end)

QuestTogether:RegisterTest("target compare clears terminal request identities and ignores late callbacks", function()
	for _, outcome in ipairs({ "ready", "timeout" }) do
		local a = TargetFixture(nil, { Quest(1, "Local", true) })
		assert(a:OpenPlayerQuestCompare("Nearby-Realm"))
		local member = a.partyQuestCompareSession.byName["Nearby-Realm"]
		local pending = a:GetPendingQuestCompare(member.requestId)
		if outcome == "ready" then
			Reply(a, member.name, { Quest(2, "Remote", true) }, true)
		else
			a:Advance(181)
		end
		Equal(member.state, outcome)
		Equal(member.requestId, nil)
		Equal(member.refreshToken, nil)
		pending.receiver.onTimeout()
		pending.receiver.onDone(true, true)
		Equal(member.state, outcome)
	end
end)

QuestTogether:RegisterTest(
	"target compare grouped requests preserve consent and keep other members out of the view",
	function()
		local a = TargetFixture("Me-Realm")
		local b = TargetFixture("Friend-Realm", { Quest(1, "Remote", true) })
		a:Roster(a.name, b.name, "Third-Realm")
		b:Roster(a.name, b.name, "Third-Realm")
		assert(a:OpenPlayerQuestCompare(b.name))
		DeliverTargetPacket(a, b, 1)
		b:Advance(0.2)
		for i = 1, #b.packets do
			DeliverTargetPacket(b, a, i)
		end
		Equal(#a.partyQuestCompareSession.members, 2)
		local row = a:BuildPartyQuestDiffRows()[1]
		Equal(row.owner, b.name)
		Equal(row.action, "request")
		assert(a:RequestPartyQuestShare(1, b.name))
		DeliverTargetPacket(a, b, #a.packets)
		Equal(b.pushes, 0)
		DeliverTargetPacket(b, a, #b.packets)
		Equal(a:GetPartyQuestShareStatus(1), "Awaiting confirmation")
		assert(b:ConfirmPartyQuestShare(b:GetNextPartyQuestShareRequest(), false))
		DeliverTargetPacket(b, a, #b.packets)
		Equal(a:GetPartyQuestShareStatus(1), "Share attempted")
		Equal(b.pushes, 1)
		for _, packet in ipairs(a.packets) do
			Equal(packet.distribution, packet.message.operation == "QCMP" and "PARTY" or "WHISPER")
		end
		for _, packet in ipairs(b.packets) do
			Equal(packet.distribution, packet.message.operation == "QCRS" and "PARTY" or "WHISPER")
		end
		-- A share result from the previous recipient is not feedback for a newly selected player.
		assert(a:OpenPlayerQuestCompare("Third-Realm"))
		Equal(a:GetPartyQuestShareStatus(1), nil)
	end
)

-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest(
	"target compare exposes another player's pending share and restores actions after completion or expiry",
	function()
		for _, acknowledged in ipairs({ false, true }) do
			for _, outcome in ipairs({ "declined", "expired" }) do
				local a = TargetFixture("Me-Realm")
				local b = TargetFixture("Friend-Realm", { Quest(1, "Same quest", true) })
				local c = TargetFixture("Third-Realm", { Quest(1, "Same quest", true) })
				for _, addon in ipairs({ a, b, c }) do
					addon:Roster(a.name, b.name, c.name)
				end
				local function Compare(peer)
					assert(a:OpenPlayerQuestCompare(peer.name))
					DeliverTargetPacket(a, peer, #a.packets)
					peer:Advance(0.2)
					for i = 1, #peer.packets do
						DeliverTargetPacket(peer, a, i)
					end
					a:RenderPartyQuestCompare()
					return a.partyQuestCompareWindow.rows[1]
				end
				local row = Compare(b)
				assert(row.action.shown and row.action.enabled)
				row.action.scripts.OnClick()
				DeliverTargetPacket(a, b, #a.packets)
				if acknowledged then
					DeliverTargetPacket(b, a, #b.packets)
				end
				Equal(a:GetPartyQuestShareStatus(1), acknowledged and "Awaiting confirmation" or "Request sent")
				row = Compare(c)
				local status, waiting = a:GetPartyQuestShareStatus(1)
				Equal(status, "Waiting for " .. b.name)
				Equal(waiting, true)
				Equal(row.action.shown, false)
				assert(row.hint.shown)
				Equal(row.hint.text, status)
				local sent, renders = #a.packets, a.renders
				-- Invoke the actual callback as if its previous enabled state was
				-- clicked before the pending-state render reached the window.
				row.action.scripts.OnClick()
				Equal(#a.packets, sent)
				assert(a.renders > renders, "a stale click must refresh the pending explanation")
				Equal(a.pushes + b.pushes + c.pushes, 0)
				if outcome == "expired" then
					a:Advance(61)
					b:Advance(61)
				else
					assert(b:FinishPartyQuestShare(b:GetNextPartyQuestShareRequest(), outcome))
					DeliverTargetPacket(b, a, #b.packets)
				end
				assert(
					a:GetPartyQuestShareStatus(1) == nil,
					"the previous player's terminal status is not the new player's result"
				)
				a:RenderPartyQuestCompare()
				assert(row.action.shown and row.action.enabled)
				Equal(row.action.text, "Request Share")
				Equal(row.hint.shown, true)
				Equal(row.hint.text, "Eligibility unknown")
				assert(#a.packets == sent, "completion and expiry must not send another request")
				Equal(a.pushes + b.pushes + c.pushes, 0)
				row.action.scripts.OnClick()
				Equal(#a.packets, sent + 1)
				DeliverTargetPacket(a, c, #a.packets)
				DeliverTargetPacket(c, a, #c.packets)
				Equal(a:GetPartyQuestShareStatus(1), "Awaiting confirmation")
				Equal(c.pushes, 0)
				assert(c:ConfirmPartyQuestShare(c:GetNextPartyQuestShareRequest(), false))
				DeliverTargetPacket(c, a, #c.packets)
				Equal(a:GetPartyQuestShareStatus(1), "Share attempted")
				assert(c.pushes == 1, "only the newly requested player's explicit confirmation shares")
			end
		end
	end,
	{ offline = true }
)

QuestTogether:RegisterTest(
	"target compare reads local snapshots while presentation waits for restriction recovery",
	function()
		for _, restriction in ipairs({ "native", "combat" }) do
			local a = TargetFixture(nil, { Quest(1, "Local", true) })
			a.QueuePartyQuestCompareRender = QuestTogether.QueuePartyQuestCompareRender
			a.mapVisible = restriction == "native"
			assert(a:OpenPlayerQuestCompare("Nearby-Realm"))
			a.blocked = true
			a:OnPartyQuestRosterChanged()
			local session = a.partyQuestCompareSession
			local reads = a.snapshotReads or 0
			a:Advance(1)
			Equal(a.snapshotReads or 0, reads)
			Equal(session.byName[a.name].state, "ready")

			a.blocked, a.mapVisible = false, false
			a:FlushDeferredWork("restriction ended")
			a:Advance(0.1)
			Equal(a.snapshotReads, reads)
			Equal(session.byName[a.name].state, "ready")
			Equal(session.targetName, "Nearby-Realm")
			Equal(#session.members, 2)
			Equal(a.partyQuestCompareWindow.title.text, "Compare Quests")
			assert(a.partyQuestCompareWindow.summary.text ~= "Close the world map to finish loading quests.")
			Equal(a.pushes, 0)
		end
	end
)

QuestTogether:RegisterTest("quest comparison work cannot cross a profile replacement", function()
	local a, b = Fixture("Me-Realm"), Fixture("Friend-Realm", { Quest(1, "Shared quest", true) })
	a.db, b.db = { profile = {} }, { profile = {} }
	-- A restricted read has not reached the coordinator yet. Replacing the
	-- profile must retire this preparation job before it can submit later.
	-- Artificial preparation delay isolates the profile ownership boundary.
	local policy = b.IsWorkBlocked
	function b:IsWorkBlocked(kind)
		return kind == "quest_snapshot_refresh" and self.blocked or policy(self, kind)
	end
	b.blocked = true
	assert(b:HandleQuestCompareRequest({ requesterName = a.name, targetName = b.name, requestId = "old-profile" }))
	assert(next(b.questCompareResponseCache))
	b.db.profile, b.blocked = {}, false
	b:Advance(1)
	Equal(#b.wire, 0)
	Equal(next(b.questCompareResponseCache), nil)
	assert(b:HandleQuestCompareRequest({ requesterName = a.name, targetName = b.name, requestId = "new-profile" }))
	Equal(#b.wire, 1)

	-- Explicitly execute both late-response and expiry paths from a pending
	-- read after switching profiles. Neither may reach the old receiver.
	local callbacks = 0
	local function Received() callbacks = callbacks + 1 end
	local sent, id = a:RequestQuestCompare(b.name, {
		onEntry = Received, onDone = Received, onTimeout = Received,
	})
	assert(sent)
	local expired = assert(a.requests[id]).onExpire
	a.db.profile = {}
	Equal(a:HandleQuestCompareResponse({ requestId = id, snapshotId = "late", count = 1,
		entries = { Quest(1, "Shared quest", true) } }, b.name), false)
	expired()
	Equal(callbacks, 0)
	Equal(a:GetPendingQuestCompare(id), nil)

	-- Failure replies leave the preparation cache immediately but may still
	-- wait in transport. Keep their lifetime fence after that cache removal.
	for _, failure in ipairs({ "oversize", "invalid", "unavailable" }) do
		for _, boundary in ipairs({ "current", "profile", "world", "ignore", "party" }) do
			local peer = Fixture("Responder-Realm", { Quest(1, "Shared quest", true) })
			peer.db, peer.member = { profile = {} }, true
			function peer:IsGroupedSender() return self.member end
			local queued
			function peer:Respond(operation, record, routes, options)
				if operation == "QCRS" then return false, failure end
				queued = { operation, record, routes, options }
				return true
			end
			if failure == "unavailable" then
				peer.BuildRevisionedQuestCompareEntries = function() return nil, "unavailable" end
			end
			assert(peer:HandleQuestCompareRequest({ requesterName = a.name, targetName = peer.name,
				requestId = "failure", partyOnly = true }))
			for _ = 1, 5 do peer:Advance(1) end
			assert(queued and queued[1] == "ERROR")
			Equal(next(peer.questCompareResponseCache), nil)
			if boundary == "profile" then peer.db.profile = {}
			elseif boundary == "world" then peer.commsWorldGeneration = 1
			elseif boundary == "ignore" then peer.ignored = a.name
			elseif boundary == "party" then peer.member = false end
			peer:SubmitRecord(unpack(queued))
			Equal(#peer.wire, boundary == "current" and 1 or 0)
		end
	end
end)

QuestTogether:RegisterTest("target compare response queue stops when requester becomes ignored", function()
	for _, unreadable in ipairs({ false, true }) do
		local net = QuestTogether:CreateTestNetwork({ fps = 30 })
		local a, b = net:AddPeer("Me-Realm"), net:AddPeer("Nearby-Realm")
		for _, peer in ipairs({ a, b }) do
			peer:InitializeCommunications()
			peer.OnCommReceived = peer.ReceiveCommunication
			net:CreateFrame(peer):SetScript("OnUpdate", function()
				peer:UpdateCommunicationRuntime()
			end)
		end
		local reads, rows = 0, {}
		for id = 1, 30 do
			rows[id] = { questId = id, questTitle = "Quest " .. id .. string.rep("x", 100) }
		end
		rows.revision = "one"
		function b:BuildRevisionedQuestCompareEntries()
			reads = reads + 1
			if not unreadable then
				return rows
			end
		end
		b:GetTransportState().blockedUntil = b.now + 10
		local visible, completed = 0, 0
		assert(a:RequestQuestCompare(b.name, {
			onEntry = function()
				visible = visible + 1
			end,
			onDone = function()
				completed = completed + 1
			end,
			onTimeout = function() end,
		}))
		net:Advance(1)
		assert(reads > 0)
		if unreadable then
			assert(next(b.questCompareResponseCache))
		else
			assert(b.commTransferState and #b.commTransferState.outgoing > 0)
		end
		local initialReads, initialAttempts = reads, #b.attempts
		b.ignored[a.name] = true
		net:Advance(12)
		Equal(reads, initialReads)
		Equal(#b.attempts, initialAttempts)
		Equal(next(b.questCompareResponseCache), nil)
		Equal(b.commTransferState and #b.commTransferState.outgoing or 0, 0)
		Equal(visible, 0)
		Equal(completed, 0)
		Equal(
			b:HandleQuestCompareRequest({ requesterName = a.name, targetName = b.name, requestId = "ignored-request" }),
			false
		)
	end
end)

QuestTogether:RegisterTest(
	"party compare ignore cleanup clears cached ignored snapshots without closing the party view",
	function()
		local a = TargetFixture(nil, { Quest(1, "Local", true) })
		a:Roster(a.name, "Friend-Realm", "Third-Realm")
		assert(a:OpenPartyQuestCompare())
		Reply(a, "Friend-Realm", { Quest(2, "Ignored later", true) }, false)
		Reply(a, "Third-Realm", { Quest(3, "Visible", true) }, true)
		local session = a.partyQuestCompareSession
		local id = session.byName["Friend-Realm"].requestId
		local receiver = a.pendingQuestCompareRequests[id].receiver
		a.ignored = "Friend-Realm"
		a:CancelIgnoredPlayerQuestCompare()
		Equal(a.partyQuestCompareSession, session)
		Equal(a.partyQuestCompareWindow:IsShown(), true)
		Equal(a.pendingQuestCompareRequests[id], nil)
		Equal(next(session.byName["Friend-Realm"].entries), nil)
		Equal(session.byName["Friend-Realm"].state, "unavailable")
		assert(session.byName["Third-Realm"].entries[3])
		receiver.onEntry(Quest(4, "Late ignored", true))
		receiver.onDone(true)
		Equal(next(session.byName["Friend-Realm"].entries), nil)
		a:RefreshPartyQuestCompare()
		Equal(a.partyQuestCompareSession.byName["Friend-Realm"].requestId, nil)
		Equal(a.partyQuestCompareSession.byName["Friend-Realm"].state, "unavailable")
	end
)

QuestTogether:RegisterTest(
	"ignored players lose incoming and outgoing sharing state even without an open comparison",
	function()
		local a = TargetFixture(nil, { Quest(1, "Local", true) })
		a:Roster(a.name, "Friend-Realm", "Third-Realm")
		function a:GetQuestTitle()
			return "Local"
		end
		assert(a:HandlePartyQuestShareMessage(SharePacket(a, "friend-request", 1, "request"), "Friend-Realm", "PARTY"))
		assert(a:HandlePartyQuestShareMessage(SharePacket(a, "third-request", 1, "request"), "Third-Realm", "PARTY"))
		local state = a.partyQuestShareState
		state.outgoing.friend = { target = "Friend-Realm", questId = 2, status = "pending", expires = a.now + 60 }
		state.outgoing.third = { target = "Third-Realm", questId = 3, status = "pending", expires = a.now + 60 }
		a:RenderPartyQuestSharePrompt()
		local prompt, oldRequest = a.partyQuestSharePrompt, a:GetNextPartyQuestShareRequest()
		Equal(oldRequest.sender, "Friend-Realm")
		Equal(prompt:IsShown(), true)
		a.ignored = "Friend-Realm"
		Equal(a:GetNextPartyQuestShareRequest().sender, "Third-Realm")
		a.blocked = true
		a:CancelIgnoredPlayerQuestCompare()
		Equal(a.partyQuestCompareSession, false)
		Equal(prompt:IsShown(), false)
		Equal(prompt.request, nil)
		Equal(state.incoming[oldRequest.key], nil)
		Equal(state.outgoing.friend, nil)
		assert(state.outgoing.third)
		local sent = #a.packets
		Equal(a:ConfirmPartyQuestShare(oldRequest, true), false)
		Equal(a:FinishPartyQuestShare(oldRequest, "expired"), false)
		Equal(a:SendPartyQuestShareMessage("Friend-Realm", 1, "late", "expired"), false)
		Equal(#a.packets, sent)
		Equal(a.pushes, 0)
		a.blocked = false
		a:RenderPartyQuestSharePrompt()
		Equal(prompt:IsShown(), true)
		Equal(prompt.request.sender, "Third-Realm")
	end
)

-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest("client locale renders comparison and sharing consent controls", function()
	assert(QuestTogether.localizationTestLocale == nil)
	local locale = QuestTogether:GetEventLocale()
	local function T(key)
		return QuestTogether.TranslateForLocale(key, locale)
	end
	local a = Fixture(nil, { Quest(1, "Local quest", true) })
	AttachUI(a)
	a:OpenPartyQuestCompare()
	Reply(a, "Friend-Realm", {}, true)
	a:RenderPartyQuestCompare()
	local frame = a.partyQuestCompareWindow
	Equal(frame.title.text, T("Party Quest Log"))
	Equal(frame.filter.text, T("Filters"))
	Equal(frame.rows[1].action.text, T("Share"))
	Equal(frame.rows[1].title.text, "[?] Local quest")
	frame.rows[1].action.scripts.OnClick(frame.rows[1].action)
	Equal(a.pushes, 1)
	function a:GetQuestTitle()
		return "Local quest"
	end
	assert(a:HandlePartyQuestShareMessage(SharePacket(a), "Friend-Realm", "PARTY"))
	a:RenderPartyQuestSharePrompt()
	local prompt = a.partyQuestSharePrompt
	Equal(prompt.title.text, T("QuestTogether · Share request"))
	Equal(prompt.always.children[1].text, T("Always allow party share requests"))
	Equal(
		prompt.message.text,
		string.format(T("%s would like you to share\n[%s]\nwith the party."), "Friend-Realm", "Local quest")
	)
	Equal(a.pushes, 1, "displaying a consent request must not share again")
end, { locale = "client" })

QuestTogether:RegisterTest("direct share controls retain group authorization and manual consent", function()
	local a = Fixture(nil, { Quest(1, nil, true) })

	Equal(a:HandlePartyQuestShareMessage(SharePacket(a), "Stranger-Realm", "WHISPER"), false)
	Equal(a.pushes, 0)
	Equal(a:HandlePartyQuestShareMessage(SharePacket(a), "Friend-Realm", "WHISPER"), true)
	Equal(a.pushes, 0)
	Equal(a.lastRoutes[1].distribution, "WHISPER")
	Equal(a.lastRoutes[1].target, "Friend-Realm")
	a.partyMembers = {}
	Equal(a:SendPartyQuestShareMessage("Friend-Realm", 1, "stale", "sent"), false)
	Equal(a.pushes, 0)
end)

QuestTogether:RegisterTest("closing share and join prompts preserves a synchronously displayed successor", function()
	for _, kind in ipairs({ "share", "join" }) do
		for _, action in ipairs({ "close", "escape" }) do
			for _, parentHidden in ipairs({ false, true }) do
				local a = Fixture(nil, { Quest(1, "Share me", true) })
				local parent = AttachUI(a)
				a.QueuePartyQuestSharePrompt = QuestTogether.QueuePartyQuestSharePrompt
				function a:GetQuestTitle()
					return "Share me"
				end
				function a:SendPartyQuestShareMessage()
					return true
				end
				function a:SendPartyJoinMessage()
					return true
				end
				local first = {
					sender = kind == "share" and "Friend-Realm" or "Visitor-Realm",
					key = "first",
					questId = 1,
					requestId = "r1",
					id = "j1",
					order = 1,
					created = 100,
					expires = 160,
				}
				local second = {
					sender = kind == "share" and "Friend-Realm" or "Other-Realm",
					key = "second",
					questId = 1,
					requestId = "r2",
					id = "j2",
					order = 2,
					created = 101,
					expires = 170,
				}
				local frame, state
				if kind == "share" then
					a.partyQuestShareState = { incoming = { first = first, second = second } }
					a:RenderPartyQuestSharePrompt()
					frame, state = a.partyQuestSharePrompt, a.partyQuestShareState
				else
					a.partyJoinState = { incoming = { [first.sender] = first, [second.sender] = second } }
					a:RenderPartyJoinPrompt()
					frame, state = a.partyJoinPrompt, a.partyJoinState
				end
				assert(frame.request == first and frame:IsShown())
				Equal(#a.audioCues, 1)
				Equal(a.audioCues[1].key, "attention")
				Equal(a.audioCues[1].identity, first)
				a:PlayPromptAttentionAudio(frame, first)
				Equal(#a.audioCues, 1, "repainting the first prompt must not replay its cue")
				if parentHidden then
					parent:Hide()
				end
				if action == "close" then
					frame.close:Click()
				else
					frame.scripts.OnKeyDown(frame, "ESCAPE")
				end
				assert(
					frame.request == second and frame:IsShown(),
					"closing the first request must not hide its successor"
				)
				assert(state.incoming[kind == "share" and "first" or first.sender] == nil)
				assert(state.incoming[kind == "share" and "second" or second.sender] == second)
				if parentHidden then
					parent:Show()
				end
				assert(frame:IsVisible())
				if not parentHidden then
					Equal(#a.audioCues, 2)
					Equal(a.audioCues[2].identity, second)
				end
				frame.close:Click()
				assert(not frame:IsShown() and not next(state.incoming))
			end
		end
	end
end)

QuestTogether:RegisterTest(
	"retired share and join prompts dismiss safely during restrictions without showing their successors",
	function()
		for _, kind in ipairs({ "share", "join" }) do
			local a = Fixture(nil, { Quest(1, "Share me", true) })
			AttachUI(a)
			a.QueuePartyQuestSharePrompt = QuestTogether.QueuePartyQuestSharePrompt
			function a:GetQuestTitle()
				return "Share me"
			end
			function a:SendPartyQuestShareMessage()
				return true
			end
			function a:SendPartyJoinMessage()
				return true
			end
			local first = {
				sender = kind == "share" and "Friend-Realm" or "Visitor-Realm",
				key = "first",
				questId = 1,
				requestId = "r1",
				id = "j1",
				order = 1,
				created = 100,
				expires = 160,
			}
			local second = {
				sender = kind == "share" and "Friend-Realm" or "Other-Realm",
				key = "second",
				questId = 1,
				requestId = "r2",
				id = "j2",
				order = 2,
				created = 101,
				expires = 170,
			}
			local render, finish, queue, state, frameKey
			if kind == "share" then
				a.partyQuestShareState = { incoming = { first = first, second = second } }
				state = a.partyQuestShareState
				render, finish, queue =
					a.RenderPartyQuestSharePrompt, a.FinishPartyQuestShare, a.QueuePartyQuestSharePrompt
				frameKey = "partyQuestSharePrompt"
			else
				a.partyJoinState = { incoming = { [first.sender] = first, [second.sender] = second } }
				state = a.partyJoinState
				render, finish, queue = a.RenderPartyJoinPrompt, a.FinishPartyJoin, a.QueuePartyJoinPrompt
				frameKey = "partyJoinPrompt"
			end
			render(a)
			local frame = a[frameKey]
			Equal(frame.request, first)
			Equal(frame.shown, true)
			a.blocked = true
			Equal(finish(a, first, "declined"), true)
			Equal(frame.shown, false)
			Equal(frame.request, nil)
			a:Advance(0.1)
			Equal(frame.shown, false)
			assert(next(state.incoming), "the next consent request must remain pending")
			Equal(a.pushes, 0)
			a.blocked = false
			a:FlushDeferredWork("test restrictions ended")
			Equal(frame.shown, true)
			Equal(frame.request, second)
			-- Expiry does not require a successful layout/render callback either.
			a.blocked = true
			a.now = 171
			queue(a)
			Equal(frame.shown, false)
			Equal(frame.request, nil)
		end
	end
)

QuestTogether:RegisterTest(
	"retired consent prompts quarantine protected and forbidden frames until safe teardown",
	function()
		for _, boundary in ipairs({ "protected", "forbidden" }) do
			local a = Fixture()
			AttachUI(a)
			local frame = Frame()
			frame.request, frame[boundary] = {}, true
			a.partyQuestSharePrompt = frame
			a.partyQuestShareState = { incoming = {} }
			a.blocked = true
			local hides = 0
			local hide = frame.Hide
			function frame:Hide()
				assert(not self.protected and not self.forbidden, "quarantined prompt must not mutate")
				hides = hides + 1
				hide(self)
			end
			a:RenderPartyQuestSharePrompt()
			Equal(hides, 0)
			Equal(frame.request, nil)
			frame[boundary] = false
			a:RenderPartyQuestSharePrompt()
			Equal(hides, 1)
			Equal(frame.shown, false)
		end
	end
)

local function ObjectiveFixture(name)
	local a = Fixture(name, { Quest(1, "A shared quest", true), Quest(2, "Another quest", false) })
	a.objectiveRows = {
		[1] = {
			{ text = "Bandanas collected: 3/8", kind = "item", current = 3, required = 8, finished = false },
			{ text = "Speak to the watch", kind = "event", finished = true },
		},
		[2] = { { text = "Inspect the cave", kind = "event", finished = false } },
	}
	a.API.GetQuestLogIndexForQuestID = function(id)
		for i, entry in ipairs(a.entries) do
			if entry.questId == id then
				return i
			end
		end
	end
	a.API.GetNumQuestLeaderBoards = function(index)
		local entry = a.entries[index]
		local rows = entry and a.objectiveRows[entry.questId]
		return rows and #rows or 0
	end
	a.API.GetQuestObjectiveInfo = function(id, index)
		local row = a.objectiveRows[id] and a.objectiveRows[id][index]
		if row then
			return row.text, row.kind, row.finished, row.current, row.required
		end
	end
	a.API.GetQuestProgressBarPercent = function()
		return a.percent
	end
	a.wireRoutes = {}
	return a
end

QuestTogether:RegisterTest("unfinished one-step objectives cannot show a full party progress bar", function()
	local a = ObjectiveFixture()
	local native = { text = "Use Walk on Air", kind = "object", finished = false, current = 1, required = 1 }
	a.objectiveRows[2] = { native }
	local objectives = a:ReadQuestCompareObjectives(2)
	Equal(objectives[1].current, 0)
	Equal(objectives[1].finished, false)
	Equal(native.current, 1) -- Never modify the native source or received snapshot.
	local member = { state = "ready", supportsObjectives = true, name = "Other Player", entries = { [2] = {} },
		objectiveDetails = { [2] = { questId = 2, state = "ready", objectives = { native } } } }
	local rows = {}
	a:AppendPartyQuestObjectiveRows(rows, member, 2)
	Equal(rows[2].hint, "0/1")
	Equal(rows[2].fraction, 0)
	Equal(rows[2].complete, false)
	Equal(native.current, 1)
	native.finished = true
	Equal(a:ReadQuestCompareObjectives(2)[1].current, 1)
	rows = {}
	a:AppendPartyQuestObjectiveRows(rows, member, 2)
	Equal(rows[2].hint, "1/1")
	Equal(rows[2].fraction, 1)
	Equal(rows[2].complete, true)
	-- Missing completion evidence, real counters, and percentages are not
	-- evidence of this specific contradictory one-step result.
	Equal(a:NormalizeQuestObjectiveCounters("object", nil, 1, 1), 1)
	Equal(a:NormalizeQuestObjectiveCounters("item", false, 3, 8), 3)
	Equal(a:NormalizeQuestObjectiveCounters("monster", false, 8, 8), 8)
	Equal(a:NormalizeQuestObjectiveCounters("progressbar", false, 1, 1), 1)
end)

local function BeginObjectiveExchange()
	local a, b = ObjectiveFixture("Barbara Myers"), ObjectiveFixture("Sam Othername")
	a:Roster(a.name, b.name)
	b:Roster(a.name, b.name)
	a:RefreshPartyQuestCompare()
	a:Advance(0)
	Equal(a.wireRoutes[1].distribution, "PARTY")
	Equal(a.wireRoutes[1].recipient, b.name)
	b:OnCommReceived(b.commPrefix, a.wire[1], "PARTY", a.name)
	for _ = 1, 4 do
		b:Advance(0.2)
	end
	for _, wire in ipairs(b.wire) do
		a:OnCommReceived(a.commPrefix, wire, "PARTY", b.name)
	end
	Equal(a.partyQuestCompareSession.byName[b.name].supportsObjectives, true)
	a:TogglePartyQuestObjectives(1)
	a:Advance(0)
	Equal(a.wireRoutes[#a.wireRoutes].distribution, "PARTY")
	Equal(a.wireRoutes[#a.wireRoutes].recipient, b.name)
	Equal(a.wireRoutes[#a.wireRoutes].target, nil)
	Equal(a.wireRoutes[#a.wireRoutes].requiresGroup, true)

	b.wire, b.wireRoutes = {}, {}
	b:OnCommReceived(b.commPrefix, a.wire[#a.wire], "PARTY", a.name)
	for _ = 1, 6 do
		b:Advance(0.2)
	end
	Equal(#b.wire, 1) -- one immutable quest/objective snapshot
	for _, route in ipairs(b.wireRoutes) do
		Equal(route.distribution, "PARTY")
		Equal(route.recipient, a.name)
		Equal(route.target, nil)
	end
	return a, b
end

QuestTogether:RegisterTest("expanded comparison objectives accept only complete scoped snapshots", function()
	local a, b = BeginObjectiveExchange()
	local member = a.partyQuestCompareSession.byName[b.name]
	local id = member.objectiveDetails[1].requestId
	local message = a:DeepCopy(b.wire[1])
	Equal(a:OnCommReceived(a.commPrefix, message, "WHISPER", "Other Player"), false)
	message.record.entries[1].objectives[1].questId = 2
	Equal(a:OnCommReceived(a.commPrefix, message, "WHISPER", b.name), false)
	message = a:DeepCopy(b.wire[1])
	message.record.entries[1].objectives[1].objectiveIndex = 20
	Equal(a:OnCommReceived(a.commPrefix, message, "WHISPER", b.name), false)
	Equal(member.objectiveDetails[1].state, "loading")
	assert(a.pendingQuestCompareRequests[id])
	assert(a:OnCommReceived(a.commPrefix, b.wire[1], "WHISPER", b.name))
	Equal(member.objectiveDetails[1].state, "ready")
	Equal(#member.objectiveDetails[1].objectives, 2)
	Equal(member.objectiveDetails[1].objectives[1].current, 3)
	Equal(member.objectiveDetails[1].objectives[1].required, 8)
	Equal(member.objectiveDetails[1].objectives[2].finished, true)
	Equal(a.pendingQuestCompareRequests[id], nil)
	Equal(member.entries[2].questTitle, "Another quest")
	Equal(a:OnCommReceived(a.commPrefix, b.wire[1], "WHISPER", b.name), false)
end)

QuestTogether:RegisterTest("remote PQL objective markup renders as plain text without changing received snapshots", function()
	local a, b = BeginObjectiveExchange()
	local source = "|cffff0000|Hquest:1:0|h[任務: 3/8]|h|r|TIcon:128:128|t|Aatlas:128:128|a"
	local record = a:DeepCopy(b.wire[1].record)
	record.entries[1].objectives[1].text = source
	local wire = assert(a:EncodeCommRecord("QCRS", record))
	local decoded = assert(a:DecodeCommRecord("QCRS", wire))
	assert(a:HandleQuestCompareResponse(decoded, b.name))
	local acceptedWire = assert(a:EncodeCommRecord("QCRS", decoded))
	AttachUI(a)
	assert(a:CreatePartyQuestCompareWindow())
	a:RenderPartyQuestCompare()
	local found = false
	for _, row in ipairs(a.partyQuestCompareWindow.rows) do
		if row.data and row.data.kind == "objective" and row.title.text:find("任務", 1, true) then
			Equal(row.data.title, "[任務: 3/8]")
			Equal(row.title.text, "[任務: 3/8]")
			Equal(row.data.fraction, 3 / 8)
			found = true
		end
	end
	assert(found)
	local detail = a.partyQuestCompareSession.byName[b.name].objectiveDetails[1]
	Equal(detail.objectives[1].text, source)
	Equal(assert(a:EncodeCommRecord("QCRS", decoded)), acceptedWire)
end)

QuestTogether:RegisterTest("invalid objective snapshots time out as unknown without losing quest ownership", function()
	local a, b = BeginObjectiveExchange()
	local member = a.partyQuestCompareSession.byName[b.name]
	local incomplete = a:DeepCopy(b.wire[1])
	table.remove(incomplete.record.entries[1].objectives)
	Equal(a:OnCommReceived(a.commPrefix, incomplete, "WHISPER", b.name), false)
	Equal(member.objectiveDetails[1].state, "loading")
	a:Advance(181)
	Equal(member.objectiveDetails[1].state, "unknown")
	Equal(member.state, "ready")
	Equal(member.entries[1].isComplete, false)
	local display = a:BuildPartyQuestCompareDisplayRows(a:BuildPartyQuestDiffRows())
	local found = false
	for _, row in ipairs(display) do
		if row.kind == "member" and row.title == b.name then
			Equal(row.hint, "Unknown")
			found = true
		end
	end
	assert(found)
end)

QuestTogether:RegisterTest("collapsed closed and ignored comparisons reject late objective replies", function()
	for _, change in ipairs({ "collapse", "close", "refresh", "ignore", "depart", "disable", "filter" }) do
		local a, b = BeginObjectiveExchange()
		local session = a.partyQuestCompareSession
		local member = session.byName[b.name]
		local id = member.objectiveDetails[1].requestId
		if change == "collapse" then
			a:TogglePartyQuestObjectives(1)
		elseif change == "filter" then
			a:SetPartyQuestCompareFilter("search", "Other quest")
		elseif change == "close" then
			a:CancelPartyQuestCompare()
		elseif change == "refresh" then
			a:RefreshPartyQuestCompare()
		elseif change == "ignore" then
			a.ignored = b.name
			a:CancelIgnoredPlayerQuestCompare()
		elseif change == "depart" then
			a:Roster(a.name)
			a:OnPartyQuestRosterChanged()
		else
			a.isEnabled = false
			a:ResetPartyQuestCompare()
		end
		Equal(a.pendingQuestCompareRequests[id], nil)
		for _, wire in ipairs(b.wire) do
			a:OnCommReceived(a.commPrefix, wire, "WHISPER", b.name)
		end
		assert(not member.objectiveDetails or not member.objectiveDetails[1])
	end
end)

QuestTogether:RegisterTest(
	"objective reads preserve text and distinguish percentages binary objectives and unavailable data",
	function()
		local a = ObjectiveFixture()
		local rows = a:ReadQuestCompareObjectives(1)
		Equal(rows[1].text, "Bandanas collected: 3/8")
		Equal(rows[2].finished, true)
		a.objectiveRows[1][1] =
			{ text = "Clear the area (36%)", kind = "progressbar", current = 7, required = 9, finished = false }
		a.percent = 36
		rows = a:ReadQuestCompareObjectives(1)
		Equal(rows[1].current, 36)
		Equal(rows[1].required, 100)
		a.percent = nil
		Equal(a:ReadQuestCompareObjectives(1)[1].current, nil)
		a.blocked = true
		assert(a:ReadQuestCompareObjectives(1), "UI restriction must not block readable objectives")
		a.blocked = false
		a.objectiveRows[1] = {}
		Equal(a:ReadQuestCompareObjectives(1), nil)
		a.objectiveRows[1] = { { text = "", kind = "item" } }
		Equal(a:ReadQuestCompareObjectives(1), nil)
		a.objectiveRows[1] = { { text = "Feinde besiegt: 4/8", kind = "monster", current = 4, required = 8 } }
		Equal(a:ReadQuestCompareObjectives(1)[1].text, "Feinde besiegt: 4/8")
		local count = 0
		a.API.GetQuestLogIndexForQuestID = function()
			count = count + 1
			return count == 1 and 1 or 2
		end
		Equal(a:ReadQuestCompareObjectives(1), nil)
	end
)

QuestTogether:RegisterTest(
	"objective detail codecs preserve full UTF8 text and domain rejects invalid counters",
	function()
		local a, b = BeginObjectiveExchange()
		local message = a:DeepCopy(b.wire[1])
		local objective = message.record.entries[1].objectives[1]
		objective.text = a:CleanQuestCompareObjectiveText(string.rep("任務,|", 150))
		local encoded = assert(a:EncodeCommRecord("QCRS", message.record))
		local decoded = assert(a:DecodeCommRecord("QCRS", encoded))
		Equal(decoded.entries[1].objectives[1].text, objective.text)
		assert(not objective.text:find("|", 1, true))
		Equal(a:CleanQuestCompareObjectiveText("|cffffffffText|r |Hquest:1|hQuest|h |Tfoo:12|t"), "Text Quest")
		for _, change in ipairs({
			{ key = "objectiveIndex", value = 0 },
			{ key = "objectiveIndex", value = 21 },
			{ key = "questId", value = 1.5 },
			{ key = "current", value = -1 },
			{ key = "current", value = 1.5 },
			{ key = "text", value = "" },
		}) do
			local invalid = a:DeepCopy(decoded)
			invalid.entries[1].objectives[1][change.key] = change.value
			Equal(a:HandleQuestCompareResponse(invalid, b.name), false)
		end
		Equal(a:DecodeCommFrame("QCOB|1,r,1,1,Text,item,0,1,2"), nil)
	end
)

QuestTogether:RegisterTest(
	"current peers fetch objectives while unanswered members remain explicitly unknown",
	function()
		local a = ObjectiveFixture()
		a:Roster(a.name, "Old Peer", "Quiet Peer")
		a:RefreshPartyQuestCompare()
		a:Advance(0)
		Reply(a, "Old Peer", { Quest(1, "Quest", true) }, true)
		local count = #a.wire
		a:TogglePartyQuestObjectives(1)
		a:Advance(0)
		Equal(#a.wire, count + 1)
		local function MemberHint(name)
			for _, row in ipairs(a:BuildPartyQuestCompareDisplayRows(a:BuildPartyQuestDiffRows())) do
				if row.title == name then return row.hint end
			end
			error("missing objective member row: " .. name)
		end
		Equal(MemberHint("Old Peer"), "Loading")
		Equal(MemberHint("Quiet Peer"), "Loading")
		a:Advance(181)
		Equal(MemberHint("Quiet Peer"), "Unknown")
	end
)

-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest(
	"objective preview expands in the reused row pool without changing quest totals or sending messages",
	function()
		local a = ObjectiveFixture()
		AttachUI(a)
		a:OpenPartyQuestComparePreview()
		local p, frame = a.partyQuestComparePreview, a.partyQuestComparePreview.partyQuestCompareWindow
		local count = #p:BuildPartyQuestDiffRows()
		local row = frame.rows[1]
		local id = row.data.questId
		row.scripts.OnMouseUp(row, "LeftButton")
		FinishExpansion(frame)
		Equal(p.partyQuestCompareSession.expandedQuestIds[id], true)
		Equal(#p:BuildPartyQuestDiffRows(), count)
		assert(#p:BuildPartyQuestCompareDisplayRows(p:BuildPartyQuestDiffRows()) > count)
		Equal(#frame.rows, 26)
		Equal(frame.rows[2].data.kind, "member")
		Equal(frame.rows[3].data.kind, "objective")
		Equal(frame.rows[3].action:IsShown(), false)
		Equal(frame.rows[3].hint.text, "2/8")
		SetScrollOffset(frame.vertical, 5 * 42)
		Equal(#frame.rows, 26)
		Equal(#a.wire, 0)
		SetScrollOffset(frame.vertical, 0)
		frame.rows[1].scripts.OnMouseUp(frame.rows[1], "LeftButton")
		FinishExpansion(frame)
		Equal(p.partyQuestCompareSession.expandedQuestIds[id], nil)
		Equal(frame.rows[2].data.kind, nil)
		Equal(frame.rows[2].title.width, 284) -- Owned quests reserve space for the quest-log button.
	end,
	{ offline = true }
)

QuestTogether:RegisterTest(
	"local expanded progress refreshes without polling remote players and Refresh replaces detail requests",
	function()
		local a, b = BeginObjectiveExchange()
		for _, wire in ipairs(b.wire) do
			a:OnCommReceived(a.commPrefix, wire, "WHISPER", b.name)
		end
		local session = a.partyQuestCompareSession
		local count = #a.wire
		a.objectiveRows[1][1].current = 7
		a:OnPartyQuestLogChanged()
		a:Advance(1)
		Equal(session.byName[a.name].objectiveDetails[1].objectives[1].current, 7)
		Equal(session.byName[b.name].objectiveDetails[1].objectives[1].current, 3)
		Equal(#a.wire, count)
		a:RefreshPartyQuestCompare()
		a:Advance(0)
		assert(a.partyQuestCompareSession ~= session)
		Equal(a.partyQuestCompareSession.expandedQuestIds[1], true)
		local member = a.partyQuestCompareSession.byName[b.name]
		assert(not member.objectiveDetails or not member.objectiveDetails[1])
		Reply(a, b.name, { Quest(1, "Updated title", true) }, true)
		-- Every current peer can supply fresh details after its refreshed log.
		Equal(member.objectiveDetails[1].state, "loading")
	end
)

QuestTogether:RegisterTest(
	"objective reply retries survive parked preparation and never fabricate zero objectives",
	function()
		local a, b = BeginObjectiveExchange()
		local request = a.wire[#a.wire]
		b.wire, b.wireRoutes = {}, {}
		local policy = b.IsWorkBlocked
		function b:IsWorkBlocked(kind)
			return kind == "quest_snapshot_refresh" and self.blocked or policy(self, kind)
		end
		b.blocked = true
		-- A different id supersedes the earlier request; dispatch through real codecs.
		local data = b:DeepCopy(request.record)
		data.requestId = "restricted-objectives"
		b:OnCommReceived(b.commPrefix, { operation = "QCMP", record = data }, "WHISPER", a.name)
		for _ = 1, 8 do
			b:Advance(1)
		end
		Equal(#b.wire, 0)
		b.blocked = false
		for _ = 1, 6 do
			b:Advance(1)
		end
		Equal(#b.wire, 1)
		local entry = b.wire[1].record.entries[1]
		Equal(entry.objectiveCount, 2)
		b.objectiveRows[1] = {}
		local entries = b:BuildQuestCompareResponseEntries(1)
		Equal(#entries, 1)
		Equal(entries[1].objectiveCount, nil)
		local all = b:BuildQuestCompareResponseEntries()
		Equal(#all, 2)
		Equal(all[1].objectiveCount, nil)
	end
)

-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest(
	"compact objectives fit all five members with two objectives inside the default viewport",
	function()
		for _, lightMode in ipairs({ false, true }) do
			local a = PreviewFixture()
			a.options.lightMode = lightMode
			a:OpenPartyQuestComparePreview()
			local p = a.partyQuestComparePreview
			local frame = p.partyQuestCompareWindow
			p:SetPartyQuestCompareFilter("search", "Supplies for the Watch")
			-- Exercise the full in-progress layout; ready quests now use a
			-- single status row instead of repeating completed objectives.
			for _, member in ipairs(p.partyQuestCompareSession.members) do
				member.entries[3].isComplete = false
			end
			p:TogglePartyQuestObjectives(3)
			local members, objectives, height = 0, 0, 0
			for _, row in ipairs(frame.rows) do
				if row.data then
					height = height + row:GetHeight()
					if row.data.kind == "member" then
						members = members + 1
					end
					if row.data.kind == "objective" then
						objectives = objectives + 1
						if row.progressTrack:IsShown() then
							local barBottom = -row.progressTrack.points[1][3] + row.progressTrack:GetHeight()
							assert(barBottom < row:GetHeight(), "progress bars retain bottom padding")
						end
					end
				end
			end
			Equal(members, 5)
			Equal(objectives, 10)
			assert(height <= frame.rowsViewport:GetHeight(), "the complete five-player section fits without scrolling")
			assert(not frame.vertical:IsShown())
			Equal(#a.wire, 0)
		end
	end,
	{ offline = true }
)

QuestTogether:RegisterTest("party readiness counts missing and unknown members without inferring completion", function()
	local a = ObjectiveFixture()
	a.partyQuestCompareSession = { members = { { state = "ready" }, { state = "ready" }, { state = "ready" } } }
	local row = { cells = { "Ready", "Ready", "Ready" } }
	local text, state = a:GetPartyQuestReadiness(row)
	Equal(text, "Everyone ready")
	Equal(state, "Ready")
	row.cells[2], row.cells[3] = "Have", "Missing"
	text, state = a:GetPartyQuestReadiness(row)
	Equal(text, "1/3 ready · 1 missing")
	Equal(state, "Missing")
	-- Even a received ready entry cannot certify an incomplete snapshot.
	a.partyQuestCompareSession.members[1].state = "loading"
	text, state = a:GetPartyQuestReadiness(row)
	Equal(text, "0/3 ready · 1 missing · 1 unknown")
	Equal(state, "Unknown")
	a.partyQuestCompareSession.members[1].state = "timeout"
	Equal(a:GetPartyQuestReadiness(row), text)
end)

-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest(
	"compare preview class accents and objective progress clear when pooled rows are reused",
	function()
		local a = ObjectiveFixture()
		a.options.lightMode = true
		AttachUI(a)
		function a:GetClassColorCode(classFile)
			return ({ PALADIN = "|cfff58cba", MAGE = "|cff3fc7eb", WARRIOR = "|cffc79c6e" })[classFile] or "|cffffffff"
		end
		a:OpenPartyQuestComparePreview()
		local preview, frame = a.partyQuestComparePreview, a.partyQuestComparePreview.partyQuestCompareWindow
		Equal(frame.headers[1].textColor[1], (a:GetWindowClassTextColor("PALADIN")))
		Equal(frame.headers[2].textColor[1], (a:GetWindowClassTextColor("MAGE")))
		Equal(frame.headers[3].textColor[1], (a:GetWindowClassTextColor("WARRIOR")))
		for i = 1, 3 do
			local shade = frame.rows[1].cellShades[i]
			Equal(frame.focusButtons[i].points[1][2], shade.points[1][2])
			Equal(frame.focusButtons[i].width, shade.width)
			Equal(frame.headerAccents[i].points[1][2], shade.points[1][2])
			Equal(frame.headerAccents[i].width, shade.width)
		end
		assert(frame.rows[1].partySummary.text:find("missing", 1, true))
		frame.rows[1].scripts.OnMouseUp(frame.rows[1], "LeftButton")
		FinishExpansion(frame)
		local objective = frame.rows[3]
		assert(objective.progressTrack:IsShown() and objective.progressFill:IsShown())
		Equal(objective.progressFill.width / objective.progressTrack.width, 0.25)
		assert(not objective.cellShades[1]:IsShown())
		assert(not objective.accent:IsShown() and not frame.rows[2].accent:IsShown())
		Equal(frame.rows[2].title.textColor[1], (a:GetWindowClassTextColor("PALADIN")))
		assert(frame.rows[1].accent:IsShown()) -- Selected parent remains identifiable.
		assert(frame.rows[2].panelEdges[3]:IsShown()) -- Inset begins below the parent.
		assert(frame.rows[2].panelCorners[1]:IsShown() and frame.rows[2].panelCorners[2]:IsShown())
		assert(not frame.rows[2].panelCorners[3]:IsShown())
		assert(frame.rows[2].background.panelParts[3]:IsShown())
		assert(not frame.rows[2].hover.panelParts[3]:IsShown())
		assert(objective.paper:IsShown() and objective.panelEdges[1]:IsShown() and objective.panelEdges[2]:IsShown())
		assert(not objective.panelEdges[3]:IsShown() and not objective.panelEdges[4]:IsShown())
		-- Scrolling into a section must clip its continuing panel, then clear all
		-- decoration when these same row frames become ordinary quests again.
		SetScrollOffset(frame.vertical, 2 * 42)
		assert(frame.rows[1].data.kind == "objective" and not frame.rows[1].panelEdges[3]:IsShown())
		SetScrollOffset(frame.vertical, 0)
		frame.rows[1].scripts.OnMouseUp(frame.rows[1], "LeftButton")
		FinishExpansion(frame)
		assert(not objective.progressTrack:IsShown() and not objective.progressFill:IsShown())
		assert(objective.cellShades[1]:IsShown())
		assert(not objective.accent:IsShown())
		assert(not objective.paper:IsShown())
		for _, edge in ipairs(objective.panelEdges) do
			assert(not edge:IsShown())
		end
		for _, corner in ipairs(frame.rows[2].panelCorners or {}) do
			assert(not corner:IsShown())
		end
		for _, part in ipairs(frame.rows[2].background.panelParts or {}) do
			assert(not part:IsShown())
		end
		Equal(objective.title.textColor[1], a:GetScrollWindowTheme().body[1])
		Equal(#a.wire, 0)
	end,
	{ offline = true }
)

-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest(
	"quest log pixel scrolling animates without rebuilding snapshots and cancels on lifecycle changes",
	function()
		local a = ObjectiveFixture()
		AttachUI(a)
		a:OpenPartyQuestComparePreview()
		local p, frame = a.partyQuestComparePreview, a.partyQuestComparePreview.partyQuestCompareWindow
		local build = p.BuildPartyQuestDiffRows
		function p:BuildPartyQuestDiffRows()
			error("scrolling must not rebuild the quest model")
		end
		local header = frame.headers[1].text
		SetScrollOffset(frame.vertical, 10)
		Equal(p.partyQuestCompareSession.scrollPixels, 10)
		Equal(p.partyQuestCompareSession.offset, 0)
		Equal(frame.rowsViewport.verticalScroll, 10)
		SetScrollOffset(frame.vertical, 49)
		Equal(p.partyQuestCompareSession.offset, 1)
		Equal(frame.rowsViewport.verticalScroll, 7)
		Equal(frame.rows[1].data.questId, frame.displayRows[2].questId)
		frame.rowsViewport.scripts.OnMouseWheel(frame.rowsViewport, -1)
		local target = frame.wheelTarget
		frame.scripts.OnUpdate(frame, 1 / 60)
		local moved = p.partyQuestCompareSession.scrollPixels
		assert(moved > 49 and moved < target)
		a.blocked = true
		frame.scripts.OnUpdate(frame, 1 / 60)
		Equal(p.partyQuestCompareSession.scrollPixels, moved)
		a.blocked = false
		for _ = 1, 90 do
			if frame.scripts.OnUpdate then
				frame.scripts.OnUpdate(frame, 1 / 60)
			end
		end
		Equal(p.partyQuestCompareSession.scrollPixels, target)
		Equal(frame.scripts.OnUpdate, nil)
		Equal(frame.headers[1].text, header)
		Equal(#frame.rows, 26)
		p.BuildPartyQuestDiffRows = build
		frame.viewport.scripts.OnMouseWheel(frame.viewport, -1)
		p:SetPartyQuestCompareFilter("search", "Herbalist")
		Equal(frame.scripts.OnUpdate, nil)
		Equal(frame.rowsViewport.verticalScroll, 0)
		Equal(GetScrollOffset(frame.vertical), 0)
		p:ResetPartyQuestCompareFilters()
		frame.viewport.scripts.OnMouseWheel(frame.viewport, -1)
		frame.refresh.scripts.OnClick()
		Equal(frame.scripts.OnUpdate, nil)
		Equal(frame.rowsViewport.verticalScroll, 0)
		frame.viewport.scripts.OnMouseWheel(frame.viewport, -1)
		frame.close.scripts.OnClick()
		Equal(frame.scripts.OnUpdate, nil)
		Equal(#a.wire, 0)
	end,
	{ offline = true }
)

-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest(
	"objective expansion reveals clipped rows reverses smoothly and retires stale animation callbacks",
	function()
		local a = ObjectiveFixture()
		AttachUI(a)
		a:OpenPartyQuestComparePreview()
		local p, frame = a.partyQuestComparePreview, a.partyQuestComparePreview.partyQuestCompareWindow
		local id = frame.rows[1].data.questId
		local function Click()
			frame.rows[1].scripts.OnMouseUp(frame.rows[1], "LeftButton")
		end
		local function Tick(elapsed)
			frame.expansionAnimator.scripts.OnUpdate(frame.expansionAnimator, elapsed)
		end
		Click()
		assert(frame.expansions and frame.expansions[id].target > 0)
		Equal(frame.expansions[id].reveal, 0)
		local build = p.BuildPartyQuestDiffRows
		function p:BuildPartyQuestDiffRows()
			error("animation must not rebuild quest snapshots")
		end
		Tick(0.05)
		assert(frame.expansions[id].reveal > 0 and frame.expansions[id].reveal < frame.expansions[id].target)
		local clipped = false
		for _, row in ipairs(frame.rows) do
			if row.data and row.data.kind and row.clip.height < 42 then
				clipped = true
			end
		end
		assert(clipped, "the revealed last row must be clipped instead of scaling its text")
		a.blocked = true
		local paused = frame.expansions[id].reveal
		Tick(0.05)
		Equal(frame.expansions[id].reveal, paused)
		a.blocked = false
		FinishExpansion(frame)
		p.BuildPartyQuestDiffRows = build
		Equal(frame.expansions, nil)
		Click()
		Equal(frame.expansions[id].target, 0)
		Tick(0.05)
		local reversingFrom = frame.expansions[id].reveal
		local retired = frame.expansionAnimator.scripts.OnUpdate
		Click()
		Equal(frame.expansions[id].from, reversingFrom)
		local current = frame.expansions[id]
		retired(frame.expansionAnimator, 0.1)
		Equal(frame.expansions[id], current)
		Equal(current.reveal, reversingFrom)
		FinishExpansion(frame)
		Click()
		frame.viewport.scripts.OnMouseWheel(frame.viewport, -1)
		for _ = 1, 60 do
			if frame.expansionAnimator.scripts.OnUpdate then
				Tick(1 / 60)
			end
			if frame.scripts.OnUpdate then
				frame.scripts.OnUpdate(frame, 1 / 60)
			end
		end
		Equal(frame.expansions, nil)
		Equal(frame.scripts.OnUpdate, nil)
		SetScrollOffset(frame.vertical, 0)
		Click()
		retired = frame.expansionAnimator.scripts.OnUpdate
		p:SetPartyQuestCompareFilter("search", "Herbalist")
		Equal(frame.expansions, nil)
		retired(frame.expansionAnimator, 0.1)
		Equal(frame.expansions, nil)
		p:ResetPartyQuestCompareFilters()
		Click()
		frame.close.scripts.OnClick()
		Equal(frame.expansionAnimator.scripts.OnUpdate, nil)
		Equal(#a.wire, 0)
	end,
	{ offline = true }
)

QuestTogether:RegisterTest(
	"quest log filters combine ownership progress action and literal localized search",
	function()
		local a = Fixture(nil, { Quest(1, "ÄPFEL [1]", true, true), Quest(2, "Local supplies", true) })
		a:RefreshPartyQuestCompare()
		a:Advance(0)
		Reply(
			a,
			"Friend-Realm",
			{ Quest(1, "Apples", true, true), Quest(3, "Remote supplies", true), Quest(4, "Letters", true, true) },
			true
		)
		local sent = #a.wire
		local function Count(key, value, expected)
			a:SetPartyQuestCompareFilter(key, value)
			Equal(#a:BuildPartyQuestDiffRows(), expected)
		end
		Count("ownership", "mine", 2)
		Count("progress", "active", 1)
		Count("action", "share", 1)
		Count("search", "Local", 1)
		Count("search", "Remote", 0)
		a:ResetPartyQuestCompareFilters()
		Count("ownership", "missing", 2)
		Count("action", "request", 2)
		a:ResetPartyQuestCompareFilters()
		Count("ownership", "shared", 1)
		Count("progress", "ready", 1)
		Count("search", "äpfel [1]", 1)
		Count("search", "APPLES", 1) -- The peer's wording is searchable too.
		Count("search", "[", 1) -- No Lua pattern interpretation.
		Count("search", "1", 1)
		a:ResetPartyQuestCompareFilters()
		Count("progress", "someReady", 2)
		a:ResetPartyQuestCompareFilters()
		Count("ownership", "someoneMissing", 3)
		a:ResetPartyQuestCompareFilters()
		a.partyQuestCompareSession.byName["Friend-Realm"].state = "timeout"
		Count("progress", "ready", 0)
		Count("progress", "unknown", 4)
		Count("ownership", "shared", 0)
		a:ResetPartyQuestCompareFilters()
		Equal(#a:BuildPartyQuestDiffRows(), 4)
		Equal(#a.wire, sent)
	end
)

-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest("quest log filter menu search reset and preview incomplete data stay isolated", function()
	local a = ObjectiveFixture()
	AttachUI(a)
	local function Menu()
		local node = { items = {} }
		function node:CreateButton(label, click)
			local child = Menu()
			child.label, child.click = label, click
			self.items[#self.items + 1] = child
			return child
		end
		function node:CreateCheckbox(label, checked, click)
			local child = self:CreateButton(label, click)
			child.checked = checked
			return child
		end
		function node:CreateDivider() end
		return node
	end
	local menu
	function a:CreatePartyQuestFilterMenu(owner, generator)
		menu = Menu()
		generator(owner, menu)
		return true
	end
	a:OpenPartyQuestComparePreview()
	local p, frame = a.partyQuestComparePreview, a.partyQuestComparePreview.partyQuestCompareWindow
	frame.filter.scripts.OnClick(frame.filter)
	menu.items[1].items[2].click()
	assert(menu.items[1].items[2].checked())
	Equal(frame.filter.text, "Filters (1)")
	p.partyQuestCompareSession.restoreAnchor = { questId = 1, offset = 30 }
	frame.search:SetText("  HERBALIST  ")
	Equal(p.partyQuestCompareSession.restoreAnchor, nil)
	Equal(#p:BuildPartyQuestDiffRows(), 1)
	Equal(frame.reset.enabled, true)
	frame.reset.scripts.OnClick()
	Equal(frame.search:GetText(), "")
	Equal(#p:BuildPartyQuestDiffRows(), 16)
	Equal(frame.reset.enabled, false)
	for _, item in ipairs(menu.items) do
		if item.label == "Preview incomplete data" then item.click() end
	end
	menu.items[2].items[5].click()
	Equal(#p:BuildPartyQuestDiffRows(), 16)
	Equal(p:GetPartyQuestCompareFilters().progress, "unknown")
	local oldClick = menu.items[1].items[2].click
	frame.refresh.scripts.OnClick()
	oldClick()
	Equal(p:GetPartyQuestCompareFilters().ownership, "all")
	Equal(p.incompleteData, false)
	Equal(a.options.compareQuestOwnership, nil)
	Equal(#a.wire, 0)
end, { offline = true })

QuestTogether:RegisterTest(
	"multiple expanded quests retain separate snapshots and serialize requests to each peer",
	function()
		local a, b = BeginObjectiveExchange()
		local session, sent = a.partyQuestCompareSession, #a.wire
		local member = session.byName[b.name]
		a:TogglePartyQuestObjectives(2)
		a:Advance(0)
		Equal(#a.wire, sent)
		assert(session.expandedQuestIds[1] and session.expandedQuestIds[2])
		assert(member.objectiveDetails[1].requestId)
		Equal(member.objectiveDetails[2].requestId, nil)
		for _, wire in ipairs(b.wire) do
			a:OnCommReceived(a.commPrefix, wire, "WHISPER", b.name)
		end
		Equal(member.objectiveDetails[1].state, "ready")
		a:UpdatePartyQuestProgress() -- the shared runtime tick advances queued details
		assert(member.objectiveDetails[2].requestId)
		Equal(#a.wire, sent + 1)
		Equal(a.wire[#a.wire].record.objectiveQuestId, 2)
		-- Closing a completed section must not cancel another quest's active request.
		local secondRequest = member.objectiveDetails[2].requestId
		a:TogglePartyQuestObjectives(1)
		assert(a.pendingQuestCompareRequests[secondRequest])
		b.wire = {}
		b:OnCommReceived(b.commPrefix, a.wire[#a.wire], "WHISPER", a.name)
		for _ = 1, 6 do
			b:Advance(0.2)
		end
		for _, wire in ipairs(b.wire) do
			a:OnCommReceived(a.commPrefix, wire, "WHISPER", b.name)
		end
		Equal(member.objectiveDetails[2].state, "ready")
		Equal(member.objectiveDetails[2].objectives[1].text, "Inspect the cave")
		Equal(member.objectiveRequestQuestId, nil)
		Equal(member.objectiveDetails[1], nil)
		Equal(session.expandedQuestIds[2], true)
	end
)

QuestTogether:RegisterTest(
	"objective request pipeline advances on timeout or collapse without accepting cancelled replies",
	function()
		for _, action in ipairs({ "timeout", "collapse" }) do
			local a, b = BeginObjectiveExchange()
			local session = a.partyQuestCompareSession
			local member = session.byName[b.name]
			a:TogglePartyQuestObjectives(2)
			local first = member.objectiveDetails[1].requestId
			if action == "timeout" then
				a:Advance(181)
			else
				a:TogglePartyQuestObjectives(1)
			end
			Equal(a.pendingQuestCompareRequests[first], nil)
			a:UpdatePartyQuestProgress() -- the shared runtime tick advances queued details
		assert(member.objectiveDetails[2].requestId)
			for _, wire in ipairs(b.wire) do
				a:OnCommReceived(a.commPrefix, wire, "WHISPER", b.name)
			end
			Equal(member.objectiveDetails[2].state, "loading")
			if action == "timeout" then
				Equal(member.objectiveDetails[1].state, "unknown")
			else
				Equal(member.objectiveDetails[1], nil)
			end
			a:CancelPartyQuestCompare()
			Equal(member.objectiveRequestQuestId, nil)
			Equal(next(member.objectiveDetails), nil)
		end
	end
)

-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest(
	"quest log resizing retains expanded rows and clamps scrolling without new model reads",
	function()
		local a = ObjectiveFixture()
		local parent = AttachUI(a)
		parent:SetSize(1920, 1200)
		a:OpenPartyQuestComparePreview()
		local p, frame = a.partyQuestComparePreview, a.partyQuestComparePreview.partyQuestCompareWindow
		local session = p.partyQuestCompareSession
		frame.rows[1].scripts.OnMouseUp(frame.rows[1], "LeftButton")
		FinishExpansion(frame)
		local expanded = frame.rows[1].data.questId
		function p:BuildPartyQuestDiffRows()
			error("resizing must reuse the cached quest model")
		end
		frame.resizeGrip.scripts.OnMouseDown(nil, "RightButton")
		Equal(frame.sizing, nil)
		a.blocked = true
		frame.resizeGrip.scripts.OnMouseDown(nil, "LeftButton")
		Equal(frame.sizing, nil)
		a.blocked = false
		frame.resizeGrip.scripts.OnMouseDown(nil, "LeftButton")
		frame:SetSize(1600, 1100)
		local capacity = #frame.rows
		assert(capacity >= #frame.visibleRows)
		assert(session.expandedQuestIds[expanded])
		SetScrollOffset(frame.vertical, 99999)
		frame:SetSize(1400, 700)
		Equal(#frame.rows, capacity) -- Existing rows survive shrinking.
		for i = #frame.visibleRows + 1, #frame.rows do
			assert(not frame.rows[i]:IsShown())
		end
		frame.resizeGrip.scripts.OnMouseUp()
		Equal(frame.sizing, nil)
		frame:SetSize(1600, 1100)
		assert(session.scrollPixels <= frame.vertical.qtScrollMaximum)
		frame.resizeGrip.scripts.OnMouseDown(nil, "LeftButton")
		frame.close.scripts.OnClick()
		Equal(frame.sizing, nil)
		Equal(#a.wire, 0)
	end,
	{ offline = true }
)

QuestTogether:RegisterTest("quest log leader crown updates without requesting new snapshots", function()
	local a = Fixture(nil, { Quest(1, "Local quest", true) })
	AttachUI(a)
	a.leaderUnit = "player"
	a.API.GetPartyVisualLeaderUnit = function()
		return a.leaderUnit
	end
	function a:GetUnitFullName(unit)
		return unit == "player" and self.name or "Friend-Realm"
	end
	function a:QueuePartyNavigationUpdate() end
	a:OpenPartyQuestCompare()
	a:Advance(0)
	a:RenderPartyQuestCompare()
	local frame, session = a.partyQuestCompareWindow, a.partyQuestCompareSession
	assert(frame.headerCrowns[1]:IsShown())
	assert(not frame.headerCrowns[2]:IsShown())
	local sent, renders = #a.wire, a.renders
	a.leaderUnit = "party1"
	a:HandleGroupRosterChanged("GROUP_ROSTER_UPDATE")
	Equal(a.partyQuestCompareSession, session)
	Equal(a.renders, renders + 1)
	Equal(#a.wire, sent)
	a:RenderPartyQuestCompare()
	assert(not frame.headerCrowns[1]:IsShown())
	assert(frame.headerCrowns[2]:IsShown())
	-- Unavailable/invalid native data clears the crown instead of retaining it.
	a.leaderUnit = "target"
	a:RenderPartyQuestCompare()
	assert(not frame.headerCrowns[1]:IsShown() and not frame.headerCrowns[2]:IsShown())
	a.leaderUnit = "player"
	a.blocked = true
	Equal(a:GetPartyQuestLeaderName(), nil)
	a.blocked = false
	session.mode = "target"
	a:RenderPartyQuestCompare()
	assert(not frame.headerCrowns[1]:IsShown() and not frame.headerCrowns[2]:IsShown())
	session.mode = "party"
	a.leaderUnit = "party1"
	a:RenderPartyQuestCompare()
	assert(frame.headerCrowns[2]:IsShown())
	table.remove(session.members, 2)
	a:RenderPartyQuestCompare()
	assert(not frame.headerCrowns[2]:IsShown())
end)

QuestTogether:RegisterTest(
	"quest log journal buttons open only owned current quests and leave expansion alone",
	function()
		local a = ObjectiveFixture()
		AttachUI(a)
		a.openedQuests = {}
		a.API.CanOpenQuestJournal = function()
			return true
		end
		a.API.OpenQuestJournal = function(id)
			a.openedQuests[#a.openedQuests + 1] = id
			return true
		end
		function a:Print() error("journal failures must not print") end
		function a:RecordDiagnosticWarning(_, text)
			self.lastMessage = text
		end
		a:OpenPartyQuestCompare()
		a:Advance(0)
		Reply(a, "Friend-Realm", { Quest(3, "Remote quest", true) }, true)
		a:RenderPartyQuestCompare()
		local frame, ownRow, missingRow = a.partyQuestCompareWindow
		for _, row in ipairs(frame.rows) do
			if row.data and row.data.questId == 1 then
				ownRow = row
			end
			if row.data and row.data.questId == 3 then
				missingRow = row
			end
		end
		assert(ownRow.journal:IsShown())
		assert(not missingRow.journal:IsShown())
		assert(ownRow.title:GetWidth() < missingRow.title:GetWidth())
		ownRow.journal.scripts.OnClick()
		Equal(a.openedQuests[1], 1)
		assert(not a.partyQuestCompareSession.expandedQuestIds[1])
		missingRow.journal.scripts.OnClick()
		Equal(#a.openedQuests, 1)
		a.blocked = true
		ownRow.journal.scripts.OnClick()
		Equal(#a.openedQuests, 1)
		a.blocked = false
		-- Native ownership can disappear before the visible snapshot refreshes.
		a.entries = {}
		ownRow.journal.scripts.OnClick()
		Equal(#a.openedQuests, 1)
		Equal(a.lastMessage, "This quest is not in your quest log.")
		a.partyQuestCompareSession = nil
		ownRow.journal.scripts.OnClick()
		Equal(#a.openedQuests, 1)
	end
)

QuestTogether:RegisterTest(
	"quest log preview journal buttons simulate opening and clear on pooled detail rows",
	function()
		local a = PreviewFixture()
		function a:OpenQuestJournalFromChatLog()
			error("preview opened a native quest")
		end
		a:OpenPartyQuestComparePreview()
		local preview, frame = a.partyQuestComparePreview, a.partyQuestComparePreview.partyQuestCompareWindow
		local row
		for _, candidate in ipairs(frame.rows) do
			if candidate.data and candidate.journal:IsShown() then
				row = candidate
				break
			end
		end
		assert(row)
		row.journal.scripts.OnClick()
		assert(frame.summary.text:find("Preview only: Open in Quest Log", 1, true))
		preview:TogglePartyQuestObjectives(row.data.questId)
		for _, candidate in ipairs(frame.rows) do
			if candidate.data and candidate.data.kind then
				assert(not candidate.journal:IsShown())
			end
		end
		Equal(#a.wire, 0)
		Equal(a.pushes, 0)
	end
)

QuestTogether:RegisterTest("themed request previews cannot consume live requests or change preferences", function()
	local a = Fixture()
	AttachUI(a)
	function a:RecordDiagnosticWarning(_, text)
		self.previewWarning = text
	end
	local liveShare, liveJoin = {}, {}
	a.partyQuestSharePrompt, a.partyJoinPrompt = liveShare, liveJoin
	function a:ConfirmPartyQuestShare()
		error("preview shared a real quest")
	end
	function a:ConfirmPartyJoin()
		error("preview invited a real player")
	end
	function a:FinishPartyQuestShare()
		error("preview consumed a real share")
	end
	function a:FinishPartyJoin()
		error("preview consumed a real join")
	end
	assert(a:HandleSlashCommand("preview share"))
	local share = a.partyQuestSharePreviewPrompt
	assert(share.previewNote and share:IsShown())
	share.always:SetChecked(true)
	share.share.scripts.OnClick()
	assert(not share:IsShown())
	assert(a:HandleSlashCommand("preview join"))
	local join = a.partyJoinPreviewPrompt
	join.friends:SetChecked(true)
	join.lfg:SetChecked(true)
	join.invite.scripts.OnClick()
	assert(not join:IsShown())
	Equal(a.partyQuestSharePrompt, liveShare)
	Equal(a.partyJoinPrompt, liveJoin)
	Equal(a.options.autoInviteFriends, nil)
	Equal(a.options.autoInviteWhileLFG, nil)
	Equal(#a.wire, 0)
	assert(a:ShowDialogPreview("share"))
	Equal(share.always:GetChecked(), false)
	share.close.scripts.OnClick()
	assert(not share:IsShown())
	a.blocked = true
	Equal(a:ShowDialogPreview("join"), false)
	assert(a.previewWarning:find("unavailable", 1, true))
	assert(not join:IsShown())
end)

QuestTogether:RegisterTest("bubble dialog preview uses private controls without touching live edit state", function()
	local a = Fixture()
	AttachUI(a)
	local liveDialog, liveSession = {}, {}
	a.personalBubbleEditModeDialog, a.personalBubbleEditSession = liveDialog, liveSession
	function a:ConfigurePersonalBubbleDialogSlider(frame, data, callback)
		frame.settingData, frame.change = data, callback
		frame.Label = frame.Label or Frame(frame)
		frame.Slider = frame.Slider or Frame(frame)
		frame.Slider.RightText = frame.Slider.RightText or Frame(frame.Slider)
		function frame.Label:GetStringHeight()
			return 32
		end
	end
	function a:SetOption()
		error("preview changed a saved option")
	end
	function a:DeselectPersonalBubbleAnchor()
		error("preview deselected the live bubble")
	end
	assert(a:HandleSlashCommand("preview bubble"))
	local frame = a.personalBubbleEditModePreviewDialog
	assert(frame:IsShown())
	frame.SizeSlider.change(160)
	frame.DurationSlider.change(8)
	frame.SaveButton.scripts.OnClick()
	frame.RevertButton.scripts.OnClick()
	frame.ResetButton.scripts.OnClick()
	Equal(a.personalBubbleEditModeDialog, liveDialog)
	Equal(a.personalBubbleEditSession, liveSession)
	assert(not frame.SaveButton.enabled)
	frame.CloseButton.scripts.OnClick()
	assert(not frame:IsShown())
	Equal(#a.wire, 0)
end)

QuestTogether:RegisterTest("layout reset preserves measured dialogs and pending choices without reopening", function()
	local a = Fixture()
	local parent = AttachUI(a)
	a.db = { profile = {} }
	function a:Print() end
	local actions = 0
	local confirm = function()
		actions = actions + 1
	end
	assert(a:ShowDialogPreview("share"))
	assert(a:ShowDialogPreview("join"))
	assert(a:ShowPartyFocusChangeDialog("Friend", confirm, true))
	assert(a:ShowDiscordLinkDialog("https://example.invalid/fixture"))
	a:RenderPartyChatReminder({ preview = true, names = { "First Friend", "Second Friend" } })
	local share, join = a.partyQuestSharePreviewPrompt, a.partyJoinPreviewPrompt
	share.always:SetChecked(true)
	join.friends:SetChecked(true)
	join:Hide()
	local frames = {
		share,
		join,
		a.partyFocusChangePreview,
		a.copyLinkDialog,
		a.partyChatReminderPreviewFrame,
	}
	local sizes = {}
	for _, frame in ipairs(frames) do
		sizes[frame] = { frame:GetWidth(), frame:GetHeight(), frame:IsShown() }
	end
	a:ResetWindowLayouts()
	parent:SetSize(800, 600)
	a:DISPLAY_SIZE_CHANGED()
	for _, frame in ipairs(frames) do
		Equal(frame:GetWidth(), sizes[frame][1])
		Equal(frame:GetHeight(), sizes[frame][2])
		Equal(frame:IsShown(), sizes[frame][3])
		assert(frame:GetWidth() * frame:GetScale() <= 800)
		assert(frame:GetHeight() * frame:GetScale() <= 600)
	end
	assert(share.always:GetChecked() and join.friends:GetChecked())
	Equal(a.partyFocusChangePreview.confirmAction, confirm)
	Equal(actions, 0)
	Equal(#a.wire, 0)
end)

QuestTogether:RegisterTest("bubble settings reset keeps measured wrapped labels inside the dialog", function()
	local a = Fixture()
	local parent = AttachUI(a)
	a.db = { profile = {} }
	function a:Print() end
	function a:ConfigurePersonalBubbleDialogSlider(frame, data, callback)
		frame.Label, frame.Slider = Frame(frame), Frame(frame)
		frame.Slider.RightText = Frame(frame.Slider)
		function frame.Label:GetStringHeight()
			return 28
		end
	end
	assert(a:ShowPersonalBubbleSettingsPreview())
	local frame = a.personalBubbleEditModePreviewDialog
	function frame.SaveStatus:GetStringHeight()
		return 28
	end
	a:LayoutPersonalBubbleDialog(frame)
	local width, height = frame:GetWidth(), frame:GetHeight()
	assert(height > a.managedWindows[frame].height)
	frame:Hide()
	a:ResetWindowLayouts()
	parent:SetSize(640, 360)
	a:DISPLAY_SIZE_CHANGED()
	Equal(frame:GetWidth(), width)
	Equal(frame:GetHeight(), height)
	assert(frame:GetHeight() * frame:GetScale() <= 360)
	assert(not frame:IsShown())
	Equal(#a.wire, 0)
end)

QuestTogether:RegisterTest("window dragging preserves pickup position and scaled cursor offset", function()
	local a = Fixture()
	local root = AttachUI(a)
	function root:GetEffectiveScale()
		return 0.8
	end
	function root:GetLeft()
		return 10
	end
	function root:GetBottom()
		return 20
	end
	a.cursorX, a.cursorY = 600, 500
	function a:GetWindowDragCursor()
		return self.cursorX, self.cursorY
	end
	local frame = a:CreateScrollDialog(500, 400, "Drag fixture")
	frame:Show()
	frame.effectiveScale = 0.6
	function frame:GetEffectiveScale()
		return self.effectiveScale
	end
	function frame:GetLeft()
		return 200
	end
	function frame:GetTop()
		return 700
	end
	local initialPoint = frame.points[1]
	frame.scripts.OnDragStart(frame)
	assert(frame.dragging)
	Equal(frame.points[1], initialPoint)
	local driver = frame.windowDragDriver
	driver.scripts.OnUpdate()
	Equal(frame.points[1], initialPoint)
	a.cursorX, a.cursorY = 660, 470
	driver.scripts.OnUpdate()
	local point = frame.points[1]
	Equal(point[1], "TOPLEFT")
	Equal(point[2], root)
	assert(math.abs(point[4] * 0.6 + 10 * 0.8 - (200 * 0.6 + 60)) < 0.001)
	assert(math.abs(point[5] * 0.6 + 20 * 0.8 - (700 * 0.6 - 30)) < 0.001)
	-- Returning to the exact pickup position must also update the anchor.
	a.cursorX, a.cursorY = 600, 500
	driver.scripts.OnUpdate()
	assert(math.abs(frame.points[1][4] * 0.6 + 8 - 120) < 0.001)
	frame.scripts.OnDragStop(frame)
	Equal(frame.dragging, nil)
	Equal(driver.scripts.OnUpdate, nil)
	assert(not driver:IsShown())
	-- Repeated pickup after a scale/reanchor still starts without changing points.
	frame.effectiveScale = 1
	initialPoint = frame.points[1]
	assert(a:StartWindowDrag(frame))
	Equal(frame.windowDragDriver, driver)
	Equal(frame.points[1], initialPoint)
	a.blocked = true
	driver.scripts.OnUpdate()
	Equal(frame.dragging, nil)
	Equal(a:StartWindowDrag(frame), false)
	a.blocked = false
	assert(a:StartWindowDrag(frame))
	frame:Hide()
	Equal(frame.dragging, nil)
	Equal(driver.scripts.OnUpdate, nil)
	frame:Show()
	assert(a:StartWindowDrag(frame))
	frame.effectiveScale = 0.5
	driver.scripts.OnUpdate()
	Equal(frame.dragging, nil)
end)

QuestTogether:RegisterTest("preview namespace lists choices without triggering previews or sending chat", function()
	local a = Fixture()
	a.printed, a.opened = {}, {}
	function a:Print(text)
		self.printed[#self.printed + 1] = text
	end
	function a:SendQTChannelChat()
		error("preview input must not become chat")
	end
	function a:GetDebugController()
		error("preview help must not execute diagnostics")
	end
	function a:OpenPartyQuestComparePreview()
		self.opened[#self.opened + 1] = "compare"
		return true
	end
	function a:OpenReleaseNotes()
		self.opened[#self.opened + 1] = "notes"
		return true
	end
	function a:ShowDialogPreview(kind)
		self.opened[#self.opened + 1] = kind
		return true
	end
	for _, command in ipairs({ "preview", "preview help", "preview typo", "preview join extra" }) do
		a:HandleSlashCommand(command)
	end
	Equal(#a.opened, 0)
	assert(#a.printed > 0, "invalid preview commands should produce local guidance")
	Equal(#a.wire, 0)
end)

QuestTogether:RegisterTest("snapshot freshness per-member refresh and closed-window polling stay bounded", function()
	local a = Fixture(nil, { Quest(1) })
	AttachUI(a)
	a:OpenPartyQuestCompare()
	a:Advance(0)
	Reply(a, "Friend-Realm", { Quest(2) }, true)
	local member = a.partyQuestCompareSession.byName["Friend-Realm"]
	Equal(a:GetPartyQuestSnapshotLabel(member), "Updated 0s ago")
	a.now = a.now + 20
	Equal(a:GetPartyQuestSnapshotLabel(member), "Updated 20s ago")
	local localMember = a.partyQuestCompareSession.byName[a.name]
	a:RefreshPartyQuestCompareMember(member.name)
	Equal(a.partyQuestCompareSession.byName[a.name], localMember)
	Equal(member.state, "loading")
	Reply(a, "Friend-Realm", { Quest(3) }, true)
	Equal(member.entries[2], nil)
	assert(member.entries[3])
	a.options.compareAutoRefresh = true
	a.now = a.now + 31
	a:UpdatePartyQuestCompareFreshness()
	local session = a.partyQuestCompareSession
	assert(session.byName[member.name] ~= member)
	a.partyQuestCompareWindow:Hide()
	local sent = #a.wire
	a.now = a.now + 120
	a:UpdatePartyQuestCompareFreshness()
	Equal(#a.wire, sent)
end)
QuestTogether:RegisterTest("refresh retains scroll anchor and full text is accessible on hovered rows", function()
	local entries = {}
	for id = 1, 30 do
		entries[id] = Quest(id, string.format("Quest %02d long complete title", id))
	end
	local a = Fixture(nil, entries)
	AttachUI(a)
	function a:ShowSettingsTooltip(_, title, text)
		self.tooltipTitle, self.tooltipText = title, text
	end
	function a:HideSettingsTooltip()
		self.tooltipTitle = nil
	end
	a:OpenPartyQuestCompare()
	a:Advance(0)
	Reply(a, "Friend-Realm", entries, true)
	a:RenderPartyQuestCompare()
	local frame = a.partyQuestCompareWindow
	SetScrollOffset(frame.vertical, 300)
	local before = a.partyQuestCompareSession.scrollPixels
	a:RefreshPartyQuestCompare()
	a:Advance(0)
	Reply(a, "Friend-Realm", entries, true)
	a:RenderPartyQuestCompare()
	Equal(a.partyQuestCompareSession.scrollPixels, before)
	local row = frame.rows[1]
	row.scripts.OnEnter()
	Equal(a.tooltipTitle, "[?] " .. row.data.title)
	assert(a.tooltipText:find("Quest ID: " .. row.data.questId .. "|r", 1, true))
	row.scripts.OnLeave()
	Equal(a.tooltipTitle, nil)
end)
-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest("reduced motion preview changes expansion and scrolling without animation", function()
	local a = Fixture()
	AttachUI(a)
	a.options.reduceMotion = true
	a:OpenPartyQuestComparePreview()
	local p, f = a.partyQuestComparePreview, a.partyQuestComparePreview.partyQuestCompareWindow
	local row = f.rows[1]
	row.scripts.OnMouseUp(row, "LeftButton")
	assert(not f.expansions and not f.expansionAnimator.scripts.OnUpdate)
	f.rowsViewport.scripts.OnMouseWheel(f.rowsViewport, -1)
	assert(p.partyQuestCompareSession.scrollPixels > 0 and not f.scripts.OnUpdate)
end, { offline = true })

QuestTogether:RegisterTest("PQL focus buttons gray by active follow and switch only after confirmation", function()
	local a = PreviewFixture()
	a:GetOwnedUIParent():SetSize(1920, 2000)
	a:OpenPartyQuestComparePreview()
	local p = a.partyQuestComparePreview
	local frame = p.partyQuestCompareWindow
	frame:SetSize(frame:GetWidth(), 1500)
	p:RenderPartyQuestCompare()
	local function Find(id, column)
		for _, row in ipairs(frame.rows) do
			if row.data and not row.data.kind and row.data.questId == id then
				return row.focusCells[column]
			end
		end
		error("quest not visible")
	end
	local own, remote = Find(2, 1), Find(2, 2)
	assert(not own.selected and remote.selected)
	assert(own.enabled and remote.enabled)
	assert(not own.icon.desaturated and not remote.icon.desaturated)
	assert(Find(13, 2).icon.desaturated and not Find(13, 2).enabled)
	Equal(remote.normal.atlas, "UI-QuestPoi-QuestNumber-SuperTracked")
	Equal(remote.icon.atlas, "Quest-In-Progress-Icon-Brown")
	Equal(Find(6, 1).icon.atlas, "UI-QuestIcon-TurnIn-Normal")
	own.scripts.OnClick()
	Equal(p.previewFocus, 2)
	remote.scripts.OnClick()
	Equal(p.previewFollowing, p.partyQuestCompareSession.members[2].name)
	assert(own.icon.desaturated)
	assert(not remote.icon.desaturated)
	assert(Find(13, 2).icon.desaturated)
	assert(Find(13, 3).icon.desaturated)
	-- Celia's active quest is gray but remains clickable to change follow target.
	local otherActive = Find(5, 4)
	assert(otherActive.selected and otherActive.enabled and otherActive.icon.desaturated)
	otherActive.scripts.OnClick()
	local warning = a.partyFocusChangePreview
	assert(warning:IsShown())
	Equal(p.previewFollowing, p.partyQuestCompareSession.members[2].name)
	warning.cancel.scripts.OnClick()
	Equal(p.previewFollowing, p.partyQuestCompareSession.members[2].name)
	otherActive.scripts.OnClick()
	warning.confirm.scripts.OnClick()
	Equal(p.previewFollowing, p.partyQuestCompareSession.members[4].name)
	assert(not otherActive.icon.desaturated)
	assert(remote.icon.desaturated)
	-- Peer focus changes transfer the only colored button within that column.
	p:AdvancePartyQuestFocus(p.previewFollowing)
	Equal(p.previewFocus, 6)
	assert(otherActive.icon.desaturated)
	assert(not Find(6, 4).icon.desaturated)
	Find(13, 1).scripts.OnClick()
	Equal(p.previewFocus, 6)
	warning.confirm.scripts.OnClick()
	Equal(p.previewFocus, 13)
	Equal(p.previewFollowing, nil)
	assert(not Find(13, 1).icon.desaturated)
	assert(not remote.icon.desaturated and not Find(6, 4).icon.desaturated)
	assert(Find(13, 2).icon.desaturated)
	for _, row in ipairs(frame.rows) do
		if row.data and not row.data.kind then
			for _, button in ipairs(row.focusCells) do
				Equal(button.icon.vertexColor[4], 1)
				Equal(button.normal.vertexColor[4], 1)
			end
		end
	end
	Equal(#a.wire, 0)
	p:CancelPartyQuestCompare()
	own.scripts.OnClick()
	Equal(p.previewFocus, 13)
end)
QuestTogether:RegisterTest("focus-change preview rejects stale confirmations and restrictions", function()
	local a = PreviewFixture()
	a:OpenPartyQuestComparePreview()
	local p = a.partyQuestComparePreview
	local session = p.partyQuestCompareSession
	local first, second = session.members[2].name, session.members[4].name
	assert(p:SelectPartyQuestFocus(first, 2))
	assert(p:RequestPartyQuestFocus(second, 5))
	local dialog = a.partyFocusChangePreview
	Equal(p.previewFollowing, first)
	a.blocked = true
	dialog.confirm.scripts.OnClick()
	Equal(p.previewFollowing, first)
	assert(dialog:IsShown())
	a.blocked = false
	dialog.confirm.scripts.OnClick()
	Equal(p.previewFollowing, second)
	assert(p:RequestPartyQuestFocus(session.playerName, 13))
	p:StopPartyQuestFollow()
	p:SelectPartyQuestFocus(first, 2)
	p:SelectPartyQuestFocus(second, 5)
	dialog.confirm.scripts.OnClick()
	Equal(p.previewFollowing, second)
	Equal(p.previewFocus, 5)
	assert(p:RequestPartyQuestFocus(session.playerName, 13))
	dialog.escapeAction()
	Equal(p.previewFollowing, second)
	Equal(#a.wire, 0)
	assert(a:HandleSlashCommand("preview unfollow"))
	dialog.confirm.scripts.OnClick()
	Equal(p.previewFollowing, second)
end)

local function NativePreviewFixture()
	local a = PreviewFixture()
	a.nativeFocus, a.nativeWrites = 101, {}
	a.actualEntries = {
		Quest(101, "Real quest one", true),
		Quest(102, "Real quest two", false),
		Quest(103, "Real quest three", true, true),
	}
	function a:BuildQuestCompareEntries()
		return self.actualEntries
	end
	function a:ReadQuestCompareObjectives(id)
		return { { text = "Real objective " .. id, kind = "item", current = 3, required = 7, finished = false } }
	end
	a.API.GetActiveTrackedQuestID = function()
		return a.nativeFocus > 0 and a.nativeFocus or nil
	end
	a.API.GetPartyNavigationNativeState = function()
		return { questID = a.nativeFocus, questCleared = a.nativeFocus == 0, mapID = 0, x = 0, y = 0 }
	end
	a.API.IsOnQuest = function(id)
		for _, entry in ipairs(a.actualEntries) do
			if entry.questId == id then
				return true
			end
		end
		return false
	end
	a.API.SetPartyNavigationQuest = function(id)
		assert(id == 0 or a.API.IsOnQuest(id), "synthetic quest reached native setter")
		a.nativeWrites[#a.nativeWrites + 1] = id
		if a.reject then
			return false
		end
		a.nativeFocus = id
		local p = a.partyQuestComparePreview
		if p and p.navigationObserver then
			p.navigationObserver.scripts.OnEvent()
		end
		return true
	end
	function a:ExternalFocus(id)
		self.nativeFocus = id
		local p = self.partyQuestComparePreview
		p.navigationObserver.scripts.OnEvent()
		p.navigationObserver.scripts.OnUpdate(p.navigationObserver, 0.3)
	end
	return a
end

QuestTogether:RegisterTest("native compare preview copies real quests and isolates simulated party progress", function()
	local a = NativePreviewFixture()
	assert(a:OpenPartyQuestComparePreview())
	local p = a.partyQuestComparePreview
	assert(p.liveQuestData)
	local session = p.partyQuestCompareSession
	Equal(session.playerName, a.name)
	Equal(session.members[1].classFile, "MAGE")
	Equal(#p:BuildPartyQuestDiffRows(), 5)
	Equal(session.members[1].entries[101].questTitle, "Real quest one")
	Equal(session.members[1].entries[102].isPushable, false)
	Equal(session.members[1].entries[103].isComplete, true)
	Equal(session.members[1].entries[900000000], nil)
	assert(session.members[2].entries[900000000])
	p:TogglePartyQuestObjectives(101)
	Equal(session.members[1].objectiveDetails[101].objectives[1].current, 3)
	Equal(session.members[2].objectiveDetails[101].objectives[1].text, "Real objective 101")
	session.members[2].entries[101].questTitle = "Edited simulation"
	Equal(a.actualEntries[1].questTitle, "Real quest one")
	Equal(#a.nativeWrites, 0)
	Equal(#a.wire, 0)
	Equal(a.pushes, 0)
end)

QuestTogether:RegisterTest("native compare preview follows mock changes and warns for Blizzard changes", function()
	local a = NativePreviewFixture()
	assert(a:OpenPartyQuestComparePreview())
	local p = a.partyQuestComparePreview
	local name = p.partyQuestCompareSession.members[2].name
	assert(p:SelectPartyQuestFocus(name, 101))
	Equal(p:GetPartyQuestFollowTarget(), name)
	p:AdvancePartyQuestFocus(name)
	Equal(a.nativeFocus, 102)
	Equal(p:GetPartyQuestFocusID(name), 102)
	a:ExternalFocus(103)
	Equal(a.nativeFocus, 103)
	Equal(p:GetPartyQuestFollowTarget(), name)
	local dialog = a.partyFocusChangePreview
	assert(dialog:IsShown())
	assert(dialog.message.text:find("affect your navigation", 1, true))
	dialog.cancel.scripts.OnClick()
	Equal(p:GetPartyQuestFollowTarget(), name)
	Equal(a.nativeFocus, 102)
	a:ExternalFocus(103)
	dialog.confirm.scripts.OnClick()
	Equal(a.nativeFocus, 103)
	Equal(p:GetPartyQuestFollowTarget(), nil)
	assert(p:SelectPartyQuestFocus(name, 102))
	p.partyQuestCompareSession.members[2].focusQuestId = 900000000
	p:ApplyPartyQuestFocus()
	Equal(p:GetPartyQuestFollowTarget(), name)
	Equal(a.nativeFocus, 102)
	Equal(p.partyNavigationState.followStatus, "Waiting for a shared quest")
	assert(not rawget(a, "partyFocusMissingPreview"))
	p.partyQuestCompareSession.members[2].focusQuestId = 101
	p:ApplyPartyQuestFocus()
	Equal(p:GetPartyQuestFollowTarget(), name)
	Equal(a.nativeFocus, 101)
	Equal(p.partyNavigationState.followStatus, nil)
	Equal(#a.wire, 0)
end)

-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest(
	"native focus warning survives inherited visibility and confirms the original choice",
	function()
		local a = NativePreviewFixture()
		local parent = AttachUI(a)
		assert(a:OpenPartyQuestComparePreview())
		local preview = a.partyQuestComparePreview
		local name = preview.partyQuestCompareSession.members[2].name
		assert(preview:SelectPartyQuestFocus(name, 101))
		a:ExternalFocus(102)
		local dialog = a.partyFocusChangePreview
		local original = dialog.confirmAction
		Equal(a.nativeFocus, 102)
		for _ = 1, 2 do
			parent:Hide()
			assert(dialog:IsShown() and not dialog:IsVisible())
			Equal(dialog.confirmAction, original)
			parent:Show()
			assert(dialog:IsVisible())
			preview:ApplyPartyQuestFocus()
			Equal(a.nativeFocus, 102)
		end
		dialog.confirm.scripts.OnClick()
		Equal(a.nativeFocus, 102)
		Equal(preview:GetPartyQuestFollowTarget(), nil)
		Equal(dialog:IsShown(), false)
		Equal(dialog.confirmAction, nil)
		Equal(#a.wire, 0)
	end,
	{ offline = true }
)

QuestTogether:RegisterTest(
	"focus warning dismissal clears hidden choices and reopening replaces the callback",
	function()
		for _, preview in ipairs({ false, true }) do
			for _, dismissal in ipairs({ "cancel", "close", "escape", "hide" }) do
				local a = Fixture()
				local parent = AttachUI(a)
				local accepted, replacement = 0, 0
				assert(a:ShowPartyFocusChangeDialog("Friend-Realm", function()
					accepted = accepted + 1
				end, preview))
				local dialog = preview and a.partyFocusChangePreview or a.partyFocusChangeDialog
				if dismissal == "hide" then
					-- Direct explicit hiding also invalidates a visible dialog.
					dialog:Hide()
				else
					-- An explicit action must clear state even when inherited hiding
					-- already delivered OnHide and another Hide cannot deliver it again.
					parent:Hide()
					if dismissal == "escape" then
						dialog.escapeAction()
					else
						dialog[dismissal].scripts.OnClick()
					end
				end
				Equal(dialog.confirmAction, nil)
				parent:Show()
				Equal(dialog:IsVisible(), false)
				assert(a:ShowPartyFocusChangeDialog("Other-Realm", function()
					replacement = replacement + 1
				end, preview))
				Equal(preview and a.partyFocusChangePreview or a.partyFocusChangeDialog, dialog)
				parent:Hide()
				parent:Show()
				dialog.confirm.scripts.OnClick()
				Equal(accepted, 0)
				Equal(replacement, 1)
				Equal(dialog.confirmAction, nil)
			end
		end
	end
)

QuestTogether:RegisterTest("native preview closes pending choices and never overwrites live follow intent", function()
	local a = NativePreviewFixture()
	a.partyNavigationState = { following = "Real Friend", followToken = {}, expectedQuest = 101 }
	a.db = { global = { partyQuestFollowByCharacter = { Me = "Real Friend" } } }
	a.activeCharacterKey = "Me"
	assert(a:OpenPartyQuestComparePreview())
	local p = a.partyQuestComparePreview
	local name = p.partyQuestCompareSession.members[2].name
	assert(p:SelectPartyQuestFocus(name, 101))
	a:ExternalFocus(102)
	local stale = a.partyFocusChangePreview.confirmAction
	a:ApplyPartyQuestFocus()
	Equal(a.partyNavigationState.following, "Real Friend")
	Equal(a.db.global.partyQuestFollowByCharacter.Me, "Real Friend")
	a:ClosePartyQuestComparePreview()
	Equal(p.partyQuestCompareSession, nil)
	Equal(p.partyNavigationState, nil)
	Equal(a:IsPartyQuestCompareNavigationPreviewActive(), false)
	Equal(stale(), false)
	Equal(p:SelectPartyQuestFocus("Me", 102), false)
	Equal(a.nativeFocus, 102)
	Equal(#a.wire, 0)
end)

QuestTogether:RegisterTest(
	"party diff explains nonshareable and unknown quests without implying recipient eligibility",
	function()
		local a =
			Fixture("Me", { Quest(1, "Not shareable", false), Quest(2, "Unknown", nil), Quest(3, "Shared", true) })
		a.partyQuestCompareSession = {
			playerName = "Me",
			members = {
				{
					name = "Me",
					state = "ready",
					isLocal = true,
					entries = { [1] = a.entries[1], [2] = a.entries[2], [3] = a.entries[3] },
				},
				{
					name = "Other",
					state = "ready",
					supportsShareRequests = true,
					entries = { [4] = Quest(4, "Remote nonshareable", false), [5] = Quest(5, "Remote unknown", nil) },
				},
			},
			byName = {},
		}
		for _, member in ipairs(a.partyQuestCompareSession.members) do
			a.partyQuestCompareSession.byName[member.name] = member
		end
		local rows = {}
		for _, row in ipairs(a:BuildPartyQuestDiffRows()) do
			rows[row.questId] = row
		end
		Equal(rows[1].hint, "Not shareable")
		Equal(rows[2].hint, "Shareability unknown")
		Equal(rows[3].action, "share")
		Equal(rows[3].hint, nil)
		Equal(rows[4].hint, "Not shareable")
		Equal(rows[5].hint, "Shareability unknown")
	end
)

QuestTogether:RegisterTest(
	"native preview defers unreadable ownership and restrictions then refreshes real data",
	function()
		local a = NativePreviewFixture()
		assert(a:OpenPartyQuestComparePreview())
		local p = a.partyQuestComparePreview
		local name = p.partyQuestCompareSession.members[2].name
		assert(p:SelectPartyQuestFocus(name, 101))
		a.blocked = true
		p:AdvancePartyQuestFocus(name)
		Equal(a.nativeFocus, 101)
		a.blocked = false
		local getter = a.API.IsOnQuest
		a.API.IsOnQuest = function()
			return nil
		end
		p:ApplyPartyQuestFocus()
		Equal(p:GetPartyQuestFollowTarget(), name)
		Equal(a.nativeFocus, 101)
		a.API.IsOnQuest = getter
		p.navigationObserver.scripts.OnUpdate(p.navigationObserver, 0.3)
		Equal(a.nativeFocus, 102)
		-- Refresh reads a new owned snapshot, with no fabricated ownership.
		a.actualEntries = { Quest(201, "New real quest", true) }
		p:RefreshPartyQuestCompare()
		Equal(p:GetPartyQuestFollowTarget(), nil)
		Equal(p.partyQuestCompareSession.members[1].entries[101], nil)
		Equal(p.partyQuestCompareSession.members[1].entries[201].questTitle, "New real quest")
		Equal(#a.wire, 0)
		Equal(a.pushes, 0)
	end
)

QuestTogether:RegisterTest("closing native preview resumes an already applied real party focus", function()
	local a = NativePreviewFixture()
	a:Roster(a.name, "Real Friend")
	a.API.IsInRaid = function()
		return false
	end
	function a:GetPartyNavigationPeer(name)
		if name == "Real Friend" then
			return { questID = 101, title = "Real quest one" }
		end
	end
	a.partyNavigationState = { following = "Real Friend", followToken = {}, expectedQuest = 101, attempt = 101 }
	assert(a:OpenPartyQuestComparePreview())
	local p = a.partyQuestComparePreview
	assert(p:SelectPartyQuestFocus(a.name, 102))
	Equal(a.nativeFocus, 102)
	a:ApplyPartyQuestFocus()
	Equal(a.nativeFocus, 102)
	a:ClosePartyQuestComparePreview()
	assert(a.partyNavigationState.resuming)
	Equal(a.partyNavigationState.attempt, nil)
	a:ApplyPartyQuestFocus()
	Equal(a.nativeFocus, 101)
	Equal(a.partyNavigationState.following, "Real Friend")
	Equal(a.partyNavigationState.resuming, nil)
end)

QuestTogether:RegisterTest("reused focus textures reset atlas crops across readiness and selection changes", function()
	local a = Fixture(nil, { Quest(1, "Recycled quest", false, false) })
	AttachUI(a)
	function a:GetPartyQuestFocusID()
		return self.focusID or 0
	end
	function a:GetPartyQuestFollowTarget()
		return self.followTarget
	end
	a:OpenPartyQuestCompare()
	a:Advance(0)
	a:RenderPartyQuestCompare()
	local frame = a.partyQuestCompareWindow
	local button = frame.rows[1].focusCells[1]
	local appliedWithFullCrop = {}
	assert(
		button.icon.parent ~= button.normal.parent,
		"fresh focus symbols must not share the button-state texture plane"
	)
	Equal(button.icon.parent.parent, button)
	assert(
		button.icon.parent:GetFrameLevel() > button.normal.parent:GetFrameLevel(),
		"focus symbol must render above the circle"
	)
	for _, texture in ipairs({ button.normal, button.pushed, button.icon }) do
		function texture:SetAtlas(atlas)
			appliedWithFullCrop[self] = table.concat(self.texCoords or {}, ",") == "0,1,0,1"
			self.atlas = atlas
			-- Model a previously cropped atlas on this same recycled texture.
			self.texCoords = { 0.7, 0.8, 0.2, 0.3 }
		end
		texture.texCoords = { 0.7, 0.8, 0.2, 0.3 }
	end
	local entry = a.partyQuestCompareSession.members[1].entries[1]
	for _, state in ipairs({ { true, 1 }, { true, 0 }, { false, 0 }, { false, 1 }, { true, 1, "Friend-Realm" } }) do
		entry.isComplete, a.focusID, a.followTarget = state[1], state[2], state[3]
		a:RenderPartyQuestCompare()
		Equal(frame.rows[1].focusCells[1], button)
		for _, texture in ipairs({ button.normal, button.pushed, button.icon }) do
			assert(appliedWithFullCrop[texture], "previous atlas crop must be reset before applying new artwork")
			Equal(texture.desaturated, state[3] ~= nil)
		end
		Equal(
			button.icon.atlas,
			state[1] and "UI-QuestIcon-TurnIn-Normal"
				or (state[2] == 1 and "Quest-In-Progress-Icon-Brown" or "Quest-In-Progress-Icon-yellow")
		)
		Equal(button.icon:GetWidth(), 16)
		Equal(button.icon:GetHeight(), 16)
	end
end)

-- Full preview lifecycle, animation, and rendering matrices run offline.
QuestTogether:RegisterTest(
	"focus artwork falls back on failed or silently rejected atlas changes and recovers",
	function()
		for _, failure in ipairs({ "missing", "throw", "false", "unchanged", "cleared", "unreadable" }) do
			local a = Fixture(nil, { Quest(1, "Ready quest", false, true) })
			AttachUI(a)
			a:OpenPartyQuestCompare()
			a:Advance(0)
			a:RenderPartyQuestCompare()
			local button = a.partyQuestCompareWindow.rows[1].focusCells[1]
			local icon = button.icon
			local originalSet, originalGet = icon.SetAtlas, icon.GetAtlas
			icon.atlas, icon.texCoords = "Quest-In-Progress-Icon-yellow", { 0.7, 0.8, 0.2, 0.3 }
			icon.SetAtlas = function(self)
				if failure == "throw" then
					error("fixture missing atlas")
				end
				if failure == "false" then
					return false
				end
				if failure == "cleared" then
					self.atlas = nil
				end
			end
			if failure == "missing" then
				icon.SetAtlas = false
			end
			if failure == "unreadable" then
				icon.GetAtlas = function()
					error("fixture unavailable atlas")
				end
			end
			a:RenderPartyQuestCompare()
			Equal(icon.texture, "Interface\\GossipFrame\\ActiveQuestIcon")
			Equal(table.concat(icon.texCoords, ","), "0,1,0,1")
			assert(button:IsShown())
			icon.SetAtlas, icon.GetAtlas = originalSet, originalGet
			a:RenderPartyQuestCompare()
			Equal(icon.atlas, "UI-QuestIcon-TurnIn-Normal")
		end
	end,
	{ offline = true }
)

local function QueuedSharePair()
	local a, b = Fixture("Me-Realm"), Fixture("Friend-Realm", { Quest(1, "Together", true) })
	a:Roster(a.name, b.name)
	b:Roster(a.name, b.name)
	-- Install the same certified source data used by real menu and row actions.
	a:RefreshPartyQuestCompare()
	Reply(a, b.name, b.entries, true)
	for _, pair in ipairs({ { a, b }, { b, a } }) do
		local sender, receiver = pair[1], pair[2]
		sender.Request, sender.Respond = QuestTogether.Request, QuestTogether.Respond
		sender.CancelCommRequest = QuestTogether.CancelCommRequest
		sender.db, sender.nativeWire, sender.nativeAttempts = { profile = {} }, {}, 0
		sender.API.GetServerTime = function()
			return 1800000000 + sender.now
		end
		sender:InitializeCommunications()
		sender.now = sender.now + 1
		sender.API.SendAddonMessage = function(prefix, wire, route, target)
			sender.nativeAttempts = sender.nativeAttempts + 1
			if sender.throttled then
				return 3
			end
			assert(route == "WHISPER" and target == receiver.name)
			sender.nativeWire[#sender.nativeWire + 1] = wire
			receiver:ReceiveCommunication(prefix, wire, route, sender.name)
			return 0
		end
	end
	return a, b
end

QuestTogether:RegisterTest("queued share requests retire when accepted cancelled or no longer eligible", function()
	for _, mode in ipairs({
		"accepted",
		"ignored",
		"left-party",
		"roster",
		"profile",
		"retired",
		"replaced",
		"expired",
		"unavailable",
		"restricted",
		"world",
		"retry",
	}) do
		local a, b = QueuedSharePair()
		b.options.autoAcceptPartyShareRequests = true
		assert(a:RequestPartyQuestShare(1, b.name))
		Equal(b.pushes, 0)
		local id, request = next(a.partyQuestShareState.outgoing)
		if mode == "accepted" or mode == "retry" then
			if mode == "retry" then
				a.throttled = true
				a:DrainTransport()
				a.throttled = nil
				a.now = a.now + 2
			end
			a.entries = { Quest(1, "Together", true) }
		elseif mode == "ignored" then
			a.ignored = b.name
			a:CancelIgnoredPlayerQuestCompare()
		elseif mode == "left-party" then
			a.grouped = false
			a:Roster(a.name)
			a.partyRosterFingerprint = "alone"
		elseif mode == "roster" then
			a.partyRosterFingerprint = "changed"
		elseif mode == "profile" then
			a.db.profile = {}
		elseif mode == "retired" then
			a.partyQuestShareState = nil
		elseif mode == "replaced" then
			a.partyQuestShareState.outgoing[id] = a:DeepCopy(request)
		elseif mode == "expired" then
			request.expires = a.now
		elseif mode == "unavailable" then
			request.status = "unavailable"
		elseif mode == "restricted" then
			a.blocked = true
		elseif mode == "world" then
			a:EndTransportSession()
			a:ResumeTransportSession()
		end
		a:DrainTransport()
		assert(#a.nativeWire == 0 and b.pushes == 0, "stale share delivered: " .. mode)
		Equal(#a.transportState.queue, 0)
		Equal(a.nativeAttempts, mode == "retry" and 1 or 0)
	end
end)

QuestTogether:RegisterTest("queued share requests require confirmed ownership absence", function()
	for _, mode in ipairs({ "unknown", "missing", "failed", "invalid" }) do
		local a, b = QueuedSharePair()
		b.options.autoAcceptPartyShareRequests = true
		assert(a:RequestPartyQuestShare(1, b.name))
		-- The log was readable when requested; losing that proof before
		-- native delivery must not authorize a party-wide share attempt.
		if mode == "unknown" then
			a.API.IsOnQuest = function()
				return nil
			end
		elseif mode == "missing" then
			a.API.IsOnQuest = nil
		elseif mode == "failed" then
			a.API.IsOnQuest = function()
				error("unreadable ownership")
			end
		else
			a.API.IsOnQuest = function()
				return 0
			end
		end
		a:DrainTransport()
		Equal(#a.nativeWire, 0)
		Equal(b.pushes, 0)
		Equal(#a.transportState.queue, 0)
	end
end)

QuestTogether:RegisterTest("queued share acknowledgements survive retiring accepted or declined requests", function()
	for _, accepted in ipairs({ true, false }) do
		local a, b = QueuedSharePair()
		b.options.autoAcceptPartyShareRequests = accepted
		assert(a:RequestPartyQuestShare(1, b.name))
		local requestId = next(a.partyQuestShareState.outgoing)
		a:DrainTransport()
		Equal(#a.nativeWire, 1)
		if not accepted then
			local request = b:GetNextPartyQuestShareRequest()
			assert(request)
			b:DrainTransport()
			Equal(a.partyQuestShareState.outgoing[requestId].status, "pending")
			assert(b:FinishPartyQuestShare(request, "declined"))
		end
		Equal(next(b.partyQuestShareState.incoming), nil)
		b:DrainTransport()
		Equal(a.partyQuestShareState.outgoing[requestId].status, accepted and "sent" or "declined")
		Equal(b.pushes, accepted and 1 or 0)
	end
end)

QuestTogether:RegisterTest("focus and PQL share progress before display and a late baseline cannot roll it back", function()
	local a, b = BeginObjectiveExchange()
	local member = a.partyQuestCompareSession.byName[b.name]
	local owner, updates, sent = {}, 0, #a.wire
	local shared = a:AcquirePartyQuestProgress(b.name, 1, owner, function() updates = updates + 1 end, true)
	Equal(shared, member.objectiveDetails[1])
	Equal(#a.wire, sent)
	local event = { questId = "1", eventType = "QUEST_PROGRESS", text = "Bandanas collected: 7/8", occurredAt = 120,
		eventFacts = a:BuildAnnouncementFacts("QUEST_PROGRESS", 1, "item", false, 7, 8) }
	a:ObservePartyQuestProgress(event, b.name, {session="one", sequence=10})
	Equal(updates, 1)
	Equal(member.objectiveDetails[1].objectives[1].current, 7)
	for _, wire in ipairs(b.wire) do a:OnCommReceived(a.commPrefix, wire, "WHISPER", b.name) end
	Equal(shared.objectives[1].current, 7)
	Equal(#shared.objectives, 2)
	a:TogglePartyQuestObjectives(1)
	Equal(a.partyQuestProgress[shared.key], shared) -- HUD still owns this interest.
	event.text, event.occurredAt = "Bandanas collected: 8/8", 121
	event.eventFacts = a:BuildAnnouncementFacts("QUEST_PROGRESS", 1, "item", true, 8, 8)
	a:ObservePartyQuestProgress(event, b.name, {session="one", sequence=11})
	Equal(shared.objectives[1].current, 8)
	a:ReleasePartyQuestProgress(owner)
	Equal(next(a.partyQuestProgress), nil)
end)

QuestTogether:RegisterTest("objective ordering is per row and retired stages cannot revive after a lifecycle event", function()
	local a, b = BeginObjectiveExchange()
	for _, wire in ipairs(b.wire) do a:OnCommReceived(a.commPrefix, wire, "WHISPER", b.name) end
	local r = a.partyQuestCompareSession.byName[b.name].objectiveDetails[1]
	local function Event(index, value, stamp, seq, text, kind)
		a:ObservePartyQuestProgress({questId="1", eventType=kind or "QUEST_PROGRESS", occurredAt=stamp,
			text=text or ("Bandanas collected: " .. value .. "/8"),
			eventFacts=a:BuildAnnouncementFacts("QUEST_PROGRESS", index, "item", false, value, 8)},
			b.name, {session="one", sequence=seq})
	end
	Event(1, 7, 120, 10)
	Event(1, 4, 119, 9)
	Event(1, 0, 118, 7, "", "QUEST_REMOVED")
	Equal(r.objectives[1].current, 7)
	Event(2, 1, 119, 8, "Speak to the watch")
	Equal(r.objectives[2].current, 1) -- Older packet, different row, still useful.
	Event(1, 0, 120, 11, "", "QUEST_READY_TO_TURN_IN")
	local rows = {}
	a:AppendPartyQuestObjectiveRows(rows, a.partyQuestCompareSession.byName[b.name], 1)
	Equal(#rows, 1) -- Show authoritative readiness instead of stale partial counts.
	Equal(rows[1].hint, "Ready")
	Event(1, 0, 121, 12, "", "QUEST_COMPLETED")
	Equal(r.notice, "Completed")
	Event(1, 5, 120, 10)
	Equal(r.objectives, nil)
	Event(1, 0, 122, 13, "", "QUEST_ACCEPTED")
	Equal(r.notice, nil)
	Equal(r.state, "loading")
	Event(1, 1, 123, 14, "New stage: 1/8")
	Equal(#r.objectives, 1)
	Equal(r.objectives[1].text, "New stage: 1/8")
end)

QuestTogether:RegisterTest("shared objective requests retire stale consumers without cancelling a still-active view", function()
	for _, change in ipairs({"focus", "ignore", "depart", "disable"}) do
		local a, b = BeginObjectiveExchange()
		local owner, active, calls = {}, true, 0
		local record = a:AcquirePartyQuestProgress(b.name, 1, owner, function() calls = calls + 1 end, true, function() return active end)
		local request = a.pendingQuestCompareRequests[record.requestId]
		a:CancelPartyQuestCompare()
		assert(a.pendingQuestCompareRequests[record.requestId])
		if change == "focus" then active = false elseif change == "ignore" then a.ignored=b.name
		elseif change == "depart" then a:Roster(a.name) else a.isEnabled=false end
		a:UpdatePartyQuestProgress()
		request.receiver.onEntry(Quest(1, "Late quest", true))
		request.receiver.onDone()
		Equal(calls, 0)
		Equal(next(a.partyQuestProgress), nil)
	end
end)

_G.QuestTogether:RecordTestModule("scripts/regression_quest_compare.lua")
