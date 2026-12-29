-- Live-safe fixtures: these tests only replace fields on private addon objects.
local QuestTogether = _G.QuestTogether

local function ObserveLocation(a, data, name, age, session, sequence)
	local observation = a:CreatePeerObservation(
		name,
		"LOC",
		{ source = "snapshot", age = age or 0, lifetime = 600, session = session, sequence = sequence }
	)
	return a:HandlePlayerLocationMessage(data, name, observation)
end

local function Equal(actual, expected)
	if actual ~= expected then
		error("expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local function WireEvent(addon, operation, record)
	addon.fixtureSequence = (addon.fixtureSequence or 0) + 1
	return assert(addon:BuildCommFrames(operation, record, {
		session = "1791300000-1234",
		messageId = tostring(addon.fixtureSequence),
		stamp = addon:GetAnnouncementServerTime() or 1791300000,
	}))
end
local function ReadRecord(addon, frames)
	if type(frames) == "string" then
		frames = { frames }
	end
	local parts, operation = {}
	for _, wire in ipairs(frames) do
		local frame, body = addon:DecodeCommFrame(wire)
		assert(frame)
		parts[frame.part] = body
		operation = frame.operation
	end
	return addon:DecodeCommRecord(operation, table.concat(parts)), operation
end

local function QuietNetwork()
	local net = QuestTogether:CreateTestNetwork({ fps = 30 })
	local peer = net:AddPeer("Friend-Realm")
	net:Join(peer, peer.announcementChannelName, true)
	peer:InitializeCommunications()
	peer:InitializeRuntimeCoordinator()
	function peer:UpdatePlayerCommunications() end
	return net, peer
end

local function NewCommsFixture()
	local addon = setmetatable({
		isEnabled = true,
		isLocalDeveloper = true,
		partyMembers = {},
		pendingPingRequests = {},
		pendingQuestCompareRequests = {},
		recentCommMessageSignatures = {},
		delayed = {},
		printed = {},
		wire = {},
		runtime = {},
		now = 100,
		channelID = 7,
	}, { __index = QuestTogether })
	addon.API = {
		GetTime = function()
			return addon.now
		end,
		Random = function()
			return 1234
		end,
		IsWarModeFeatureEnabled = function()
			return true
		end,
		GetRealmName = function()
			return "Realm"
		end,
		UnitFullName = function()
			return "MyPlayer", "Realm"
		end,
		UnitName = function()
			return "MyPlayer"
		end,
		UnitClass = function()
			return "Mage", "MAGE"
		end,
		GetChannelName = function()
			return addon.channelID
		end,
		IsInParty = function()
			return false
		end,
		IsInRaid = function()
			return false
		end,
		IsInInstanceGroup = function()
			return false
		end,
		Delay = function(_, callback)
			addon.delayed[#addon.delayed + 1] = callback
		end,
		SendAddonMessage = function(prefix, message, distribution, target)
			addon.wire[#addon.wire + 1] = { prefix, message, distribution, target }
			return 0
		end,
	}
	function addon:PrepareDeveloperPingRequest(request)
		return request
	end
	function addon:GetRuntimeWorkStateStore()
		return self.runtime
	end
	function addon:Debugf() end
	function addon:Debug() end
	function addon:IsIgnoredPlayerName()
		return false
	end
	function addon:GetPlayerClassFile()
		return "MAGE"
	end
	function addon:GetPlayerAnnouncementLocationInfo()
		return {}
	end
	function addon:GetAddonVersion()
		return "test"
	end
	function addon:PrintQuestCompareStart() end
	function addon:PrintQuestCompareMessage(_, entry)
		self.printed[#self.printed + 1] = entry.questId
	end
	function addon:PrintQuestCompareDone(_, count)
		self.printed[#self.printed + 1] = "done:" .. count
	end
	function addon:PrintPingResponse(response)
		self.printed[#self.printed + 1] = response.senderName
	end
	function addon:PrintConsoleAnnouncement(message)
		self.printed[#self.printed + 1] = message
	end
	function addon:Emit(op, record, routes, options)
		local frames = WireEvent(self, op, record)
		for _, route in ipairs(self:GetCommunicationRoutes(op, routes)) do
			self.wire[#self.wire + 1] = { self.commPrefix, frames, route.distribution, route.target }
		end
		if options and options.onComplete then
			options.onComplete(true, "accepted")
		end
		return true
	end
	function addon:OnCommReceived(prefix, wire, route, sender, ...)
		if type(wire) == "table" then
			local accepted = false
			for _, frame in ipairs(wire) do
				accepted = QuestTogether.OnCommReceived(self, prefix, frame, route, sender, ...) or accepted
			end
			return accepted
		end
		return QuestTogether.OnCommReceived(self, prefix, wire, route, sender, ...)
	end
	function addon:RefreshQTPlayerPlatePresence() end
	return addon
end

local function Event(text)
	return {
		eventType = "QUEST_PROGRESS",
		senderName = "Friend-Realm",
		senderGUID = "Player-1-ABC",
		classFile = "MAGE",
		text = text or "1/5 Things",
		questId = "12345",
	}
end

local function WhisperFailureFixture(regional)
	local a = NewCommsFixture()
	a.filters, a.retired, a.shareMessages = {}, {}, {}
	a.API.GetPlayerNotFoundMessageFormat = function()
		return a.failureFormat or "No player named '%s' is currently playing."
	end
	a.API.SetOrdinaryWhisperObserver = function(callback)
		a.ordinaryObserver = callback
		return true
	end
	a.API.AddMessageEventFilter = function(event, callback)
		a.filters[event] = callback
		return true
	end
	a.API.RemoveMessageEventFilter = function(event, callback)
		assert(a.filters[event] == callback)
		a.filters[event] = nil
		return true
	end
	function a:UsesRegionalPlayerNames()
		return regional == true
	end
	function a:RetireMeshPeer(name)
		self.retired[#self.retired + 1] = name
	end
	function a:HandleQuestShareSystemMessage(message)
		self.shareMessages[#self.shareMessages + 1] = message
	end
	function a:Notice(name)
		return "No player named '" .. name .. "' is currently playing."
	end
	function a:Filter(message)
		return self.filters.CHAT_MSG_SYSTEM({}, "CHAT_MSG_SYSTEM", message)
	end
	function a:ReceiveNotice(message)
		local suppressed = self:Filter(message)
		self:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", message)
		return suppressed
	end
	function a:Attempt(name)
		self.now = self.now + 1
		assert(self:SendTransportNow("private-wire", "MHEL", { distribution = "WHISPER", target = name }))
	end
	a:InitializeTransport()
	a:RegisterAddonWhisperChatFilter()
	return a
end

QuestTogether:RegisterTest(
	"offline addon whisper notices correlate actual attempts across every chat frame and cancel queued work",
	function()
		local a = WhisperFailureFixture(true)
		local name, completions = "Chronic Exhaustion", 0
		a:Attempt(name)
		assert(a:QueueTransportWire("next-fragment", "MPUB", { distribution = "WHISPER", target = name }, {
			onComplete = function(sent, reason)
				assert(not sent and reason == "unavailable")
				completions = completions + 1
			end,
		}))
		local message = a:Notice(name)
		assert(a:Filter(message))
		a:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", message)
		assert(a:Filter(message), "another chat frame must receive the same suppression decision")
		Equal(completions, 1)
		Equal(#a.retired, 1)
		Equal(a.retired[1], name)
		Equal(a:GetCommsDiagnostics().whisperUnavailable, 1)
		Equal(a:GetAddonWhisperMetrics().matched, 1, "native events are counted once despite multiple chat frames")
		Equal(a.shareMessages[1], message)
		Equal(a:Filter(a:Notice("Other Person")), false)
		Equal(a:Filter("You loot 18 Copper."), false)
		a:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", a:Notice("Other Person"))
		a:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", "You loot 18 Copper.")
		Equal(a:GetAddonWhisperMetrics().untracked, 1, "unrelated system text is not a failed-whisper diagnostic")
		local report = a:GetCommsDiagnostics()
		assert(not tostring(report.lastFailure):find(name, 1, true), "routine diagnostics must omit identities")
	end
)

QuestTogether:RegisterTest(
	"colored offline whisper notices still suppress and stop retries without hiding human errors",
	function()
		for _, regional in ipairs({ true, false }) do
			for _, human in ipairs({ true, false }) do
				for _, style in ipairs({ "message", "name", "format" }) do
					local a = WhisperFailureFixture(regional)
					local name = regional and "Yuncia Thethird" or "Yuncia-Realm"
					a:Attempt(name)
					if human then a.ordinaryObserver("WHISPER", name) end
					local message = a:Notice(name)
					if style == "message" then
						message = "|cffffff00" .. message .. "|r"
					elseif style == "name" then
						message = a:Notice("|cff40ff40" .. name .. "|r")
					else
						a.failureFormat = "|cffffff00No player named '%s' is currently playing.|r"
					end
					Equal(a:ReceiveNotice(message), not human)
					assert(a:IsAddonWhisperTargetUnavailable(name))
					local sent, reason = a:SendTransportNow("retry", "MHEL", { distribution = "WHISPER", target = name })
					assert(not sent and reason == "unavailable")
					Equal(a:Filter(message), not human, "all chat frames keep the same decision")
					Equal(a:Filter("|cffffff00" .. a:Notice("Different Person") .. "|r"), false)
					Equal(a:Filter(a:Notice("|czzzzzzzz" .. name .. "|r")), false, "invalid markup is not a known target")
				end
			end
		end
	end
)

QuestTogether:RegisterTest(
	"native whisper filtering is independent of failing cleanup in either event order",
	function()
		for _, eventFirst in ipairs({ false, true }) do
			for _, failure in ipairs({ "retirement", "cancellation", "diagnostics", "diagnostic-reentry" }) do
				for _, human in ipairs({ false, true }) do
					local a, name = WhisperFailureFixture(), "Absent-Realm"
					a:Attempt(name)
					if human then a.ordinaryObserver("WHISPER", name) end
					local cleanupCalls, diagnosticCalls = 0, 0
					function a:RetireMeshPeer()
						cleanupCalls = cleanupCalls + 1
						if failure == "retirement" then error("injected retirement failure") end
					end
					function a:CancelCommunicationWhere()
						if failure == "cancellation" then error("injected cancellation failure") end
					end
					function a:RecordCommsDiagnostic()
						diagnosticCalls = diagnosticCalls + 1
						if failure == "diagnostics" then error("injected diagnostics failure") end
						if failure == "diagnostic-reentry" then
							local sent, reason = self:SendTransportNow("reentrant", "MHEL", { distribution = "WHISPER", target = name })
							assert(not sent and reason == "unavailable", "barrier must precede diagnostic callbacks too")
						end
					end
					function a:RecordDiagnosticError() error("injected diagnostic logger failure") end
					local message, visible = a:Notice(name), 0
					if eventFirst then a:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", message) end
					for _ = 1, 2 do
						-- Native securecallfunction treats a throwing filter as nil,
						-- showing the notice. Model that contract for two chat windows.
						local ok, suppressed = pcall(a.filters.CHAT_MSG_SYSTEM, {}, "CHAT_MSG_SYSTEM", message)
						if not ok or not suppressed then visible = visible + 1 end
					end
					Equal(visible, human and 2 or 0)
					if not eventFirst then
						Equal(cleanupCalls, 0, "filter callbacks must never run networking cleanup")
						Equal(diagnosticCalls, 0, "filter callbacks must never invoke diagnostic logging")
						a:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", message)
					end
					assert(a:IsAddonWhisperTargetUnavailable(name), "the barrier survives cleanup failure")
					Equal(cleanupCalls, 1)
					Equal(diagnosticCalls, 1)
					Equal(a.shareMessages[1], message, "cleanup failure must not skip unrelated system handlers")
					local metrics = a:GetAddonWhisperMetrics()
					Equal(metrics.filterInvocations, 2)
					Equal(metrics.filterSuppressed, human and 0 or 2)
					Equal(metrics.filterPassed, human and 2 or 0)
					Equal(metrics.filterErrors, 0)
					Equal(metrics[human and "ordinary" or "matched"], 1, "event classifications remain separate")
					Equal(metrics.cleanupErrors, (failure == "retirement" or failure == "cancellation") and 1 or 0)
					Equal(metrics.noticeLogErrors, failure == "diagnostics" and 1 or 0)
					a:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", message)
					Equal(cleanupCalls, 1, "duplicate notices cannot repeat failed cleanup")
				end
			end
		end
	end
)

QuestTogether:RegisterTest(
	"whisper filter metrics distinguish native classification bypass and fail-open callback errors",
	function()
		local a = WhisperFailureFixture()
		a:Attempt("Absent-Realm")
		a:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", a:Notice("Absent"))
		local metrics = a:GetAddonWhisperMetrics()
		Equal(metrics.matched, 1)
		Equal(metrics.filterInvocations, 0, "an event classification is not proof native chat invoked our filter")
		-- Native filters may replace event arguments for filters later in the
		-- chain, while QT's independent native-event handler sees the original.
		Equal(a:Filter("[other chat filter] " .. a:Notice("Absent")), false)
		metrics = a:GetAddonWhisperMetrics()
		Equal(metrics.filterInvocations, 1)
		Equal(metrics.filterPassed, 1)
		Equal(metrics.filterSuppressed, 0)
		Equal(metrics.matched, 1)
		a.NormalizeMemberName = function() error("injected name adapter failure") end
		Equal(a:Filter(a:Notice("Absent")), false, "classification errors preserve human feedback")
		metrics = a:GetAddonWhisperMetrics()
		Equal(metrics.filterInvocations, 2)
		Equal(metrics.filterErrors, 1)
		Equal(metrics.filterPassed, 2)
		Equal(metrics.filterSuppressed, 0)
		Equal(metrics.matched, 1)
	end
)

QuestTogether:RegisterTest(
	"unsafe whisper filtering pauses mesh admission with paced registration recovery",
	function()
		for _, failedAdapter in ipairs({ "observer", "filter" }) do
			local a, attempts = WhisperFailureFixture(), 0
			a:ResetAddonWhisperFailures()
			local original = a.API[failedAdapter == "observer" and "SetOrdinaryWhisperObserver" or "AddMessageEventFilter"]
			local method = failedAdapter == "observer" and "SetOrdinaryWhisperObserver" or "AddMessageEventFilter"
			a.API[method] = function() attempts = attempts + 1; return false end
			for _ = 1, 20 do
				local allowed, reason = a:CanRecordAddonWhisperAttempt("Candidate-Realm", true)
				assert(not allowed and reason == "filter-unavailable")
				a.now = a.now + 0.1
			end
			Equal(attempts, 1, "broken registration is not retried on every drain/frame")
			assert(a:CanRecordAddonWhisperAttempt("Private-Realm", false), "intentional private work is not paused")
			Equal(next(a.addonWhisperState.targets), nil)
			Equal(#a.wire, 0)
			a.API[method] = original
			a.now = a.now + 5
			assert(a:CanRecordAddonWhisperAttempt("Candidate-Realm", true))
			Equal(a:GetAddonWhisperMetrics().meshAdmissionBlocked, false)
			a.ordinaryObserver(nil, nil)
			local allowed, reason = a:CanRecordAddonWhisperAttempt("Candidate-Realm", true)
			assert(not allowed and reason == "filter-unavailable", "unknown human intent cannot produce speculative error spam")
			assert(a:CanRecordAddonWhisperAttempt("Private-Realm", false))
			Equal(a:GetAddonWhisperMetrics().meshAdmissionBlocked, true)
			a.now = a.now + 121
			assert(a:CanRecordAddonWhisperAttempt("Candidate-Realm", true))
			Equal(a:GetAddonWhisperMetrics().meshAdmissionBlocked, false)
		end
		local a = WhisperFailureFixture()
		local formatCalls = 0
		a.API.GetPlayerNotFoundMessageFormat = function()
			formatCalls = formatCalls + 1
			return "%s %s"
		end
		for _ = 1, 20 do
			local allowed, reason = a:CanRecordAddonWhisperAttempt("Candidate-Realm", true)
			assert(not allowed and reason == "filter-unavailable", "installed filter must also support the native notice format")
			a.now = a.now + 0.1
		end
		Equal(formatCalls, 1)
		Equal(a:GetAddonWhisperMetrics().noticeFormatSupported, false)
		assert(a:CanRecordAddonWhisperAttempt("Private-Realm", false))
		a.API.GetPlayerNotFoundMessageFormat = function() return "No player named '%s' is currently playing." end
		a.now = a.now + 5
		assert(a:CanRecordAddonWhisperAttempt("Candidate-Realm", true))
		Equal(a:GetAddonWhisperMetrics().noticeFormatSupported, true)
	end
)

QuestTogether:RegisterTest(
	"mesh whispers avoid destinations with ordinary whisper intent at admission and drain",
	function()
		local a, name = WhisperFailureFixture(true), "Yuncia Thethird"
		local route = { distribution = "WHISPER", target = name, meshTraffic = true }
		a.ordinaryObserver("WHISPER", name)
		local allowed, reason = a:CanRecordAddonWhisperAttempt(name, true)
		assert(not allowed and reason == "filter-unavailable", "do not generate errors QT cannot distinguish from a human whisper")
		assert(a:CanRecordAddonWhisperAttempt("Different Person", true))
		assert(a:CanRecordAddonWhisperAttempt(name, false), "explicit private requests remain available")
		local queued, _, ticket = a:QueueTransportWire("probe", "MHEL", route, { expires = a.now + 200 })
		assert(queued)
		a.now = a.now + 2
		a:DrainTransport()
		Equal(#a.wire, 0)
		Equal(ticket.status, "queued")
		a.now = a.now + 120
		a:DrainTransport()
		Equal(#a.wire, 1)
		Equal(ticket.status, "accepted")
		assert(a:ReceiveNotice(a:Notice(name)))
	end
)

QuestTogether:RegisterTest(
	"whisper filter registration recovers removed callbacks without duplicates or per-frame installs",
	function()
		local a = WhisperFailureFixture()
		local callback, registrations = a.filters.CHAT_MSG_SYSTEM, 0
		a.API.AddMessageEventFilter = function(event, fn)
			registrations = registrations + 1
			Equal(fn, callback, "reinstallation must preserve callback identity")
			a.filters[event] = fn
			return true
		end
		a.filters.CHAT_MSG_SYSTEM = nil -- Another owner replaces its chat filter registry.
		a.now = a.now + 5
		assert(a:CanRecordAddonWhisperAttempt("Candidate-Realm", true))
		Equal(a.filters.CHAT_MSG_SYSTEM, callback)
		Equal(registrations, 1)
		for _ = 1, 20 do
			a.now = a.now + 0.1
			assert(a:CanRecordAddonWhisperAttempt("Candidate-Realm", true))
		end
		Equal(registrations, 1)
		a:Attempt("Candidate-Realm")
		assert(a:ReceiveNotice(a:Notice("Candidate-Realm")))
		a.now = a.now + 5
		a.API.AddMessageEventFilter = function() return false end
		local allowed, reason = a:CanRecordAddonWhisperAttempt("Other-Realm", true)
		assert(not allowed and reason == "filter-unavailable", "a failed renewal cannot retain a stale success flag")
	end
)

QuestTogether:RegisterTest(
	"native whisper sends restore a removed filter before its periodic refresh",
	function()
		for _, mesh in ipairs({ true, false }) do
			local a = WhisperFailureFixture()
			local callback = a.filters.CHAT_MSG_SYSTEM
			a.filters.CHAT_MSG_SYSTEM = nil
			a.now = a.now + 1
			assert(a:SendTransportNow("probe", "MHEL", {
				distribution = "WHISPER", target = "Candidate-Realm", meshTraffic = mesh,
			}))
			Equal(a.filters.CHAT_MSG_SYSTEM, callback, "the next native send must restore its filter immediately")
			assert(a:ReceiveNotice(a:Notice("Candidate-Realm")))
		end
		local a, registrations = WhisperFailureFixture(), 0
		a.now = a.now + 1
		a.API.AddMessageEventFilter = function()
			registrations = registrations + 1
			return false
		end
		local sent, reason = a:SendTransportNow("probe", "MHEL", {
			distribution = "WHISPER", target = "Candidate-Realm", meshTraffic = true,
		})
		assert(not sent and reason == "filter-unavailable")
		Equal(#a.wire, 0, "failed restoration must not send an unfilterable background whisper")
		for _ = 1, 20 do
			a.now = a.now + 0.1
			assert(not a:CanRecordAddonWhisperAttempt("Candidate-Realm", true))
		end
		Equal(registrations, 1, "failed restoration retains paced retries")
	end
)

QuestTogether:RegisterTest(
	"offline whispers cancel only their direct transfers and cached replies while group delivery continues",
	function()
		for _, distribution in ipairs({ "PARTY", "RAID", "INSTANCE_CHAT" }) do
			for _, trigger in ipairs({ "notice", "native" }) do
				for _, activeTransfer in ipairs({ true, false }) do
					local a = WhisperFailureFixture(true)
					a:InitializeCommunications()
					local name, completions = "Absent Player", 0
					local groupRoute = { distribution = distribution, recipient = name }
					local whisperRoute = { distribution = "WHISPER", target = name }
					local context = { operation = "QCRS", requestId = "snapshot", session = "sender", messageId = "reply", stamp = 100 }
					local frames = assert(a:BuildCommFrames("QCRS", {
						requestId = context.requestId, snapshotId = "snapshot", count = 1,
						entries = { { questId = 42, questTitle = string.rep("quest", 150) } },
					}, context))
					local groupJob
					if activeTransfer then
						local accepted, reason
						accepted, reason, groupJob = a:QueueCommTransfer(frames, context, groupRoute, { reliable = true })
						assert(accepted, reason)
						assert(a:QueueCommTransfer(frames, context, whisperRoute, {
							reliable = true,
							onComplete = function(sent, failure)
								assert(not sent and failure == "unavailable")
								completions = completions + 1
							end,
						}))
						a:UpdateCommTransfers()
						assert(groupJob.inFlight, "the failure must occur during a real group snapshot transfer")
					end
					-- Exercise the response cache independently too: it invokes cancellation
					-- predicates even when no outgoing transfer currently exists.
					for _, item in ipairs({
						{ "group", groupRoute },
						{ "whisper", whisperRoute },
						{ "other", { distribution = "WHISPER", target = "Other Player" } },
					}) do
						a:CacheCommResponse({ operation = "QCRS", requestId = item[1] }, "cached", item[2], { expires = 200 })
					end
					Equal(a.communicationState.replyBytes, 18)
					if trigger == "native" then
						a.API.SendAddonMessage = function() return 12 end
							a.now = a.now + 1
						local sent, reason = a:SendTransportNow("probe", "MHEL", whisperRoute)
						assert(not sent and reason == "rejected", tostring(reason))
					else
						a:Attempt(name)
					end
					assert(a:ReceiveNotice(a:Notice(name)))
					assert(a:Filter(a:Notice(name)), "repeated chat frames must not repeat cancellation")
					Equal(completions, activeTransfer and 1 or 0)
					Equal(a.communicationState.replyBytes, 12)
					assert(a.communicationState.replies[name .. ":group:QCRS"])
					assert(a.communicationState.replies["Other Player:other:QCRS"])
					Equal(a.communicationState.replies[name .. ":whisper:QCRS"], nil)
					if activeTransfer then
						Equal(#a.commTransferState.outgoing, 1)
						Equal(a.commTransferState.outgoing[1], groupJob)
						a.API.SendAddonMessage = function(_, _, route)
							Equal(route, distribution)
							return 0
						end
						a.now = a.now + 1
						a:DrainTransport()
						Equal(groupJob.nextPart, 2)
						Equal(completions, 1)
					end
				end
			end
		end
	end
)

QuestTogether:RegisterTest(
	"ordinary whisper intent before or after QT attempts keeps player-not-found feedback visible",
	function()
		for _, before in ipairs({ true, false }) do
			local a = WhisperFailureFixture()
			if before then
				a.ordinaryObserver("WHISPER", "Peer")
			end
			a:Attempt("Peer-Realm")
			if not before then
				a.ordinaryObserver("WHISPER", "Peer")
			end
			local completed = 0
			assert(a:QueueTransportWire("next-fragment", "MPUB", { distribution = "WHISPER", target = "Peer-Realm" }, {
				onComplete = function(sent, reason)
					assert(not sent and reason == "unavailable")
					completed = completed + 1
				end,
			}))
			Equal(a:Filter(a:Notice("Peer")), false)
			a:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", a:Notice("Peer"))
			Equal(a:Filter(a:Notice("Peer")), false, "keep the human whisper failure visible in every chat frame")
			assert(a:IsAddonWhisperTargetUnavailable("Peer-Realm"), "visible errors still stop QT's own retries")
			Equal(#a.retired, 1)
			Equal(completed, 1)
			Equal(a:GetAddonWhisperMetrics().ordinary, 1)
			local sent, reason = a:SendTransportNow("retry", "MHEL", { distribution = "WHISPER", target = "Peer-Realm" })
			assert(not sent and reason == "unavailable")
		end
		local a = WhisperFailureFixture()
		a:Attempt("Peer-Elsewhere")
		a.ordinaryObserver("WHISPER", "Peer-Realm")
		assert(a:Filter(a:Notice("Peer-Elsewhere")), "realms must not be conflated")
		local b = WhisperFailureFixture()
		b:Attempt("Peer-Realm")
		function b:CanAccessValue(value)
			return value ~= "secret-target"
		end
		b.ordinaryObserver("WHISPER", "secret-target")
		Equal(b:Filter(b:Notice("Peer")), false)
		b:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", b:Notice("Peer"))
		assert(b:IsAddonWhisperTargetUnavailable("Peer-Realm"), "unreadable human intent must not permit a QT retry flood")
		Equal(b:Filter("secret-target"), false)
		b:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", "secret-target")
		Equal(b:GetAddonWhisperMetrics().ordinaryUnknown, 1)
		Equal(b:GetAddonWhisperMetrics().systemMessagesInaccessible, 1)
		assert(b:GetAddonWhisperMetrics().ordinaryUnknownSeconds > 0)
		Equal(#b.retired, 1, "an inaccessible message itself cannot be interpreted as a failure")
	end
)

QuestTogether:RegisterTest(
	"delayed offline whisper notices survive successful replies without retiring a recovered peer",
	function()
		for _, failedFirst in ipairs({ false, true }) do
			local a, name = WhisperFailureFixture(true), "Chronic Exhaustion"
			a:Attempt(name)
			if failedFirst then
				assert(a:ReceiveNotice(a:Notice(name)))
				assert(a:IsAddonWhisperTargetUnavailable(name))
			end
			a.now = a.now + 1
			a:ClearAddonWhisperFailure(name)
			assert(not a:IsAddonWhisperTargetUnavailable(name))
			a.now = a.now + 35
			assert(a:ReceiveNotice(a:Notice(name)), "a reply must not erase correlation for earlier native attempts")
			assert(a:Filter(a:Notice(name)), "every chat window must suppress the delayed notice")
			Equal(#a.retired, failedFirst and 1 or 0)
			Equal(a:GetCommsDiagnostics().whisperUnavailable, 1, "delayed failures stay in QT diagnostics")
			assert(not a:IsAddonWhisperTargetUnavailable(name), "an older failure must not retire a recovered address")
			a:Attempt(name)
			assert(a:ReceiveNotice(a:Notice(name)))
			assert(a:IsAddonWhisperTargetUnavailable(name), "a subsequent failed attempt still installs the barrier")
			Equal(#a.retired, failedFirst and 2 or 1)
		end
	end
)

QuestTogether:RegisterTest(
	"late whisper failures stay bounded and preserve ordinary whisper feedback for the same window",
	function()
		local a, name = WhisperFailureFixture(true), "Chronic Exhaustion"
		a:Attempt(name)
		local sentAt = a.now
		a.now = sentAt + 90
		assert(a:ReceiveNotice(a:Notice(name)), "server failures can arrive after the original 30-second window")
		assert(a:IsAddonWhisperTargetUnavailable(name))
		a.now = sentAt + 121
		Equal(a:Filter(a:Notice(name)), false, "notice correlation still has a finite lifetime")
		a:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", a:Notice(name))
		Equal(a:GetAddonWhisperMetrics().expired, 1)
		assert(a:IsAddonWhisperTargetUnavailable(name), "notice expiry must not truncate the separate send hold")
		a.now = sentAt + 151
		assert(not a:IsAddonWhisperTargetUnavailable(name))
		for _, target in ipairs({ name, "secret-target" }) do
			local b = WhisperFailureFixture(true)
			function b:CanAccessValue(value) return value ~= "secret-target" end
			b:Attempt(name)
			b.ordinaryObserver("WHISPER", target)
			b.now = b.now + 90
			Equal(b:Filter(b:Notice(name)), false, "late ordinary whisper errors must remain visible")
		end
	end
)

QuestTogether:RegisterTest(
	"full whisper correlation ledger reserves private capacity without spending budget or blocking party traffic",
	function()
		local a = WhisperFailureFixture()
		local firstSent
		for index = 1, 112 do
			a.now = a.now + 0.6
			assert(a:SendTransportNow("probe", "MHEL", {
				distribution = "WHISPER", target = "Peer" .. index .. "-Realm", meshTraffic = true,
			}))
			firstSent = firstSent or a.now
		end
		a:DrainTransport()
		local s, sent = a:GetTransportState(), #a.wire
		local credits = { s.tokens, s.byteTokens, s.meshTokens, s.meshByteTokens }
		local route = { distribution = "WHISPER", target = "New-Realm", meshTraffic = true }
		local accepted, reason = a:SendTransportNow("untracked", "MHEL", route)
		Equal(accepted, false)
		Equal(reason, "capacity")
		Equal(#a.wire, sent)
		Equal(s.metrics.attempts, sent)
		Equal(s.tokens, credits[1])
		Equal(s.byteTokens, credits[2])
		Equal(s.meshTokens, credits[3])
		Equal(s.meshByteTokens, credits[4])
		local completed = 0
		local queued, _, ticket = a:QueueTransportWire("later", "MHEL", route, {
			expires = a.now + 100,
			onComplete = function(success)
				assert(success)
				completed = completed + 1
			end,
		})
		assert(queued)
		assert(a:QueueTransportWire("party", "QCMP", { distribution = "PARTY" }))
		assert(a:QueueTransportWire("private", "QTHQ", { distribution = "WHISPER", target = "Private1-Realm" }))
		a:DrainTransport()
		Equal(#a.wire, sent + 2, "public receipts must leave room for both party and targeted private work")
		local partySent, privateSent = false, false
		for index = sent + 1, #a.wire do
			partySent = partySent or a.wire[index][3] == "PARTY"
			privateSent = privateSent or a.wire[index][4] == "Private1-Realm"
		end
		assert(partySent and privateSent)
		Equal(ticket.status, "queued")
		Equal(completed, 0)
		for index = 2, 16 do
			a.now = a.now + 0.6
			assert(a:SendTransportNow("private", "QTHQ", {
				distribution = "WHISPER", target = "Private" .. index .. "-Realm",
			}))
		end
		local tracked = 0
		for _ in pairs(a.addonWhisperState.targets) do tracked = tracked + 1 end
		Equal(tracked, 128)
		credits = { s.tokens, s.byteTokens, s.meshTokens, s.meshByteTokens }
		sent = #a.wire
		accepted, reason = a:SendTransportNow("private", "QTHQ", { distribution = "WHISPER", target = "Private17-Realm" })
		assert(not accepted and reason == "capacity", "private reserve does not expand the total ledger bound")
		Equal(#a.wire, sent)
		Equal(s.tokens, credits[1])
		Equal(s.byteTokens, credits[2])
		Equal(s.meshTokens, credits[3])
		Equal(s.meshByteTokens, credits[4])
		a.now = a.now + 1
		assert(a:SendTransportNow("existing", "MHEL", {
			distribution = "WHISPER", target = "Peer112-Realm", meshTraffic = true,
		}))
		assert(a:Filter(a:Notice("Peer1")), "capacity pressure must not evict outstanding receipts")
		a.now = firstSent + 132
		a:DrainTransport()
		Equal(ticket.status, "accepted")
		Equal(completed, 1)
		Equal(a.wire[#a.wire][4], "New-Realm")
		assert(a:Filter(a:Notice("New")))
	end
)

QuestTogether:RegisterTest(
	"world departure whisper notices are filtered without changing retired routing or hiding ordinary whispers",
	function()
		local a, name = WhisperFailureFixture(), "Departed-Realm"
		a.now = a.now + 2
		a:EndTransportSession()
		local frames = WireEvent(a, "BYE", { reason = "departure" })
		assert(#frames == 1)
		assert(a:SendTransportNow(frames[1], "BYE", { distribution = "WHISPER", target = name }, "departure"))
		assert(a:Filter(a:Notice(name)), "departure is an actual native whisper attempt")
		Equal(#a.retired, 0)
		assert(not a:IsAddonWhisperTargetUnavailable(name))
		a.ordinaryObserver("WHISPER", name)
		Equal(a:Filter(a:Notice(name)), false, "ordinary intent stays observable during the world transition")
		a = WhisperFailureFixture()
		a:Attempt(name)
		a.isLoggingOut = true
		assert(a:Filter(a:Notice(name)), "loading screens retain receipts and ordinary observation")
		a.isLoggingOut, a.isEnabled = false, false
		assert(a:Filter(a:Notice(name)), "disable does not retract a native attempt")
		a.ordinaryObserver("WHISPER", name)
		Equal(a:Filter(a:Notice(name)), false, "ordinary intent remains protected while disabled")
		Equal(#a.retired, 0)
	end
)

QuestTogether:RegisterTest(
	"whisper notice matching respects localized templates exact identities expiry and lifecycle",
	function()
		local a = WhisperFailureFixture(true)
		a.failureFormat = "[Hinweis] Kein Spieler namens '%1$s' online (100%%)."
		a:Attempt("Chronic Exhaustion")
		assert(a:ReceiveNotice("[Hinweis] Kein Spieler namens 'Chronic Exhaustion' online (100%)."))
		Equal(a:Filter("[Hinweis] Kein Spieler namens 'Chronic' online (100%)."), false)
		a.failureFormat = "%s %s"
		Equal(a:Filter("Chronic Exhaustion"), false)
		a.failureFormat = nil
		a.now = a.now + 31
		assert(a:ReceiveNotice(a:Notice("Chronic Exhaustion")))
		assert(a:IsAddonWhisperTargetUnavailable("Chronic Exhaustion"))
		a.now = a.now + 30
		Equal(a:IsAddonWhisperTargetUnavailable("Chronic Exhaustion"), false)
		a:Attempt("Chronic Exhaustion")
		assert(a:ReceiveNotice(a:Notice("Chronic Exhaustion")))
		a:EndTransportSession()
		assert(a:IsAddonWhisperTargetUnavailable("Chronic Exhaustion"), "departure cleanup must keep the send barrier")
		assert(a:Filter(a:Notice("Chronic Exhaustion")))
		a:ResetTransport()
		a:InitializeTransport()
		assert(a:Filter(a:Notice("Chronic Exhaustion")), "transport replacement does not erase native receipts")
		a:ClearAddonWhisperFailure("Chronic Exhaustion")
		a:Attempt("Chronic Exhaustion")
		local oldFilter, oldObserver = a.filters.CHAT_MSG_SYSTEM, a.ordinaryObserver
		a:ResetAddonWhisperFailures()
		assert(not a.filters.CHAT_MSG_SYSTEM and not a.ordinaryObserver)
		Equal(oldFilter({}, "CHAT_MSG_SYSTEM", a:Notice("Chronic Exhaustion")), false)
		a:Attempt("Chronic Exhaustion")
		oldObserver("WHISPER", "Chronic Exhaustion")
		Equal(oldFilter({}, "CHAT_MSG_SYSTEM", a:Notice("Chronic Exhaustion")), false)
		assert(a:Filter(a:Notice("Chronic Exhaustion")), "disposed callbacks cannot suppress or modify a new ledger")
		a = WhisperFailureFixture(true)
		a:Attempt("Chronic Exhaustion")
		function a:RetireMeshPeer(name)
			self:ResetTransport()
			self:InitializeTransport()
			self:ClearAddonWhisperFailure(name)
			assert(self:QueueTransportWire("new-lifetime", "MHEL", { distribution = "WHISPER", target = name }))
		end
		assert(a:ReceiveNotice(a:Notice("Chronic Exhaustion")))
		Equal(a:GetTransportMetrics().queuedPackets, 1, "an old notice must not cancel a new lifetime")
	end
)

QuestTogether:RegisterTest(
	"whisper receipts and ordinary intent survive real world and enable lifecycles without retiring new work",
	function()
		for _, lifecycle in ipairs({ "world", "disable", "transport" }) do
			local net = QuestTogether:CreateTestNetwork({ whisperNotices = true })
			local a = net:AddPeer("Self-Realm")
			-- Native event/nameplate installation is unrelated to receipt ownership.
			a.RegisterRuntimeEvents = function() end
			a.EnableNameplateAugmentation = function() end
			a.TryInstallPersonalBubbleEditModeHooks = function() end
			a:InitializeTransport()
			a.now = a.now + 2
			for _, name in ipairs({ "Absent-Realm", "Manual-Realm" }) do
				assert(a:SendTransportNow("wire", "MHEL", { distribution = "WHISPER", target = name }))
			end
			local ledger, filter, observer = a.addonWhisperState, a.chatFilters.CHAT_MSG_SYSTEM, a.ordinaryWhisperObserver
			local function Notice(name) return "No player named '" .. name .. "' is currently playing." end
			if lifecycle == "world" then
				a:PLAYER_LEAVING_WORLD()
				assert(a.isLoggingOut)
			elseif lifecycle == "disable" then
				a:Disable()
				assert(not a.isEnabled and not a:GetTransportState())
			else
				a:ResetTransport()
			end
			Equal(a.addonWhisperState, ledger)
			Equal(a.chatFilters.CHAT_MSG_SYSTEM, filter)
			Equal(a.ordinaryWhisperObserver, observer)
			observer("WHISPER", "Manual-Realm")
			assert(filter({}, "CHAT_MSG_SYSTEM", Notice("Absent-Realm")))
			Equal(filter({}, "CHAT_MSG_SYSTEM", Notice("Manual-Realm")), false)
			assert(not a:IsAddonWhisperTargetUnavailable("Absent-Realm"))
			if lifecycle == "world" then a:PLAYER_ENTERING_WORLD()
			elseif lifecycle == "disable" then a:Enable()
			else a:InitializeTransport() end
			local queued, _, ticket = a:QueueTransportWire("new-work", "MHEL", { distribution = "WHISPER", target = "Absent-Realm" })
			assert(queued)
			assert(filter({}, "CHAT_MSG_SYSTEM", Notice("Absent-Realm")))
			Equal(ticket.status, "queued", "an old receipt cannot cancel work in the resumed lifetime")
			Equal(filter({}, "CHAT_MSG_SYSTEM", Notice("Manual-Realm")), false)
			-- Even after a new attempt, a target-only notice may refer to the old
			-- generation. An exact native outcome can identify the current call.
			a.now = a.now + 2
			assert(a:SendTransportNow("new-attempt", "MHEL", { distribution = "WHISPER", target = "Absent-Realm" }))
			assert(filter({}, "CHAT_MSG_SYSTEM", Notice("Absent-Realm")))
			Equal(ticket.status, "queued")
			assert(not a:IsAddonWhisperTargetUnavailable("Absent-Realm"))
			a.now = a.now + 121
			Equal(filter({}, "CHAT_MSG_SYSTEM", "Unrelated system text"), false)
			Equal(next(ledger.targets), nil, "post-disable activity releases expired transport references")
		end
	end
)

QuestTogether:RegisterTest(
	"initially disabled login observes ordinary whispers before later enabling native sends",
	function()
		local net = QuestTogether:CreateTestNetwork({ whisperNotices = true })
		local a = net:AddPeer("Self-Realm")
		a.isEnabled, a.hasLoggedIn, a.db.profile.enabled = false, false, false
		-- Keep the actual login/enable lifecycle; omit native UI installation.
		for _, method in ipairs({ "InitializeMinimapLauncher", "InitializeReleaseNotes", "NotifyAddonUpdate",
			"ScheduleStartupHint", "RegisterRuntimeEvents", "EnableNameplateAugmentation",
			"TryInstallPersonalBubbleEditModeHooks" }) do a[method] = function() end end
		a:OnLogin()
		assert(not a.isEnabled and not a:GetTransportState() and not rawget(a, "communicationState"))
		Equal(net.metrics.attempts, 0, "passive observation must not start communication")
		Equal(next(a.joined), nil)
		Equal(next(a.joining), nil)
		assert(a.ordinaryWhisperObserver and a.chatFilters.CHAT_MSG_SYSTEM,
			"ordinary intent must be observed even before the first enabled lifetime")
		a.ordinaryWhisperObserver("WHISPER", "Manual-Realm")
		Equal(next(a.addonWhisperState.targets), nil, "ordinary intent never manufactures an addon receipt")
		a:Enable()
		a.now = a.now + 1
		for _, name in ipairs({ "Manual-Realm", "Hidden-Realm" }) do
			assert(a:SendTransportNow("probe", "MHEL", { distribution = "WHISPER", target = name }))
		end
		local filter = a.chatFilters.CHAT_MSG_SYSTEM
		Equal(filter({}, "CHAT_MSG_SYSTEM", "No player named 'Manual-Realm' is currently playing."), false)
		assert(filter({}, "CHAT_MSG_SYSTEM", "No player named 'Hidden-Realm' is currently playing."))
	end
)

QuestTogether:RegisterTest(
	"exact native offline outcomes cannot mutate replaced expired or retired whisper attempts",
	function()
		for _, change in ipairs({ "none", "new-attempt", "new-generation", "new-transport", "disposed", "replied", "expired", "disabled" }) do
			local a, name = WhisperFailureFixture(), "Absent-Realm"
			local token = assert(a:RecordAddonWhisperAttempt(name))
			a:FinalizeAddonWhisperAttempt(token, false)
			if change == "new-attempt" then a:RecordAddonWhisperAttempt(name)
			elseif change == "new-generation" then a:EndTransportSession(); a:ResumeTransportSession()
			elseif change == "new-transport" then a:ResetTransport(); a:InitializeTransport()
			elseif change == "disposed" then a:ResetAddonWhisperFailures(); a:RecordAddonWhisperAttempt(name)
			elseif change == "replied" then a:ClearAddonWhisperFailure(name)
			elseif change == "expired" then a.now = a.now + 121
			elseif change == "disabled" then a.isEnabled = false end
			a:MarkAddonWhisperAttemptUnavailable(token)
			Equal(#a.retired, change == "none" and 1 or 0)
			Equal(a:IsAddonWhisperTargetUnavailable(name), change == "none")
			Equal(a:GetAddonWhisperMetrics().matched, 0, "a native return value is not a synthetic system event")
			if change == "none" then
				assert(a:Filter(a:Notice(name)))
				Equal(#a.retired, 1)
				Equal(a:GetCommsDiagnostics().whisperUnavailable, 1)
			end
		end
		local a, name = WhisperFailureFixture(), "Absent-Realm"
		a:RecordAddonWhisperAttempt(name)
		a:EndTransportSession()
		a:ResumeTransportSession()
		local token = assert(a:RecordAddonWhisperAttempt(name))
		a:FinalizeAddonWhisperAttempt(token, false)
		assert(a:Filter(a:Notice(name)))
		Equal(#a.retired, 0, "a target-only notice could refer to the older generation")
		a:MarkAddonWhisperAttemptUnavailable(token)
		Equal(#a.retired, 1, "the native TargetOffline result identifies the current attempt")
		assert(a:IsAddonWhisperTargetUnavailable(name))
	end
)

QuestTogether:RegisterTest(
	"whisper filtering fails open without observation and remains bounded during target floods",
	function()
		local a = WhisperFailureFixture()
		local allowed, reason = a:RecordAddonWhisperAttempt(string.rep("x", 118))
		assert(not allowed and reason == "invalid", "realm normalization must not exceed the address bound")
		a:ResetTransport()
		allowed, reason = a:RecordAddonWhisperAttempt("Peer-Realm")
		assert(not allowed and reason == "invalid", "no receipt can be installed without a native transport lifetime")
		a:InitializeTransport()
		a:ResetAddonWhisperFailures()
		a.API.SetOrdinaryWhisperObserver = function()
			return false
		end
		a:Attempt("Peer-Realm")
		Equal(a:HandleAddonWhisperSystemMessage(a:Notice("Peer")), false)
		a:CHAT_MSG_SYSTEM("CHAT_MSG_SYSTEM", a:Notice("Peer"))
		assert(a:IsAddonWhisperTargetUnavailable("Peer-Realm"), "missing filtering support still permits routing feedback")
		Equal(a:GetAddonWhisperMetrics().filterRegistered, false)
		Equal(a:GetAddonWhisperMetrics().unavailableFilter, 1)
		a = WhisperFailureFixture()
		assert(a:QueueTransportWire("not-sent", "MHEL", { distribution = "WHISPER", target = "Queued-Realm" }))
		Equal(a:Filter(a:Notice("Queued")), false, "queue admission is not a native attempt")
		for index = 1, 200 do
			a:RecordAddonWhisperAttempt("Peer" .. index .. "-Realm")
			a.ordinaryObserver("WHISPER", "Manual" .. index .. "-Realm")
		end
		local targets, ordinary = 0, 0
		for _ in pairs(a.addonWhisperState.targets) do
			targets = targets + 1
		end
		for _ in pairs(a.addonWhisperState.ordinary) do
			ordinary = ordinary + 1
		end
		assert(targets <= 128 and ordinary <= 128)
		Equal(a:Filter(a:Notice("Peer1")), false, "manual guard overflow must fail open")
		a.now = a.now + 121
		a:Attempt("Peer1-Realm")
		assert(a:Filter(a:Notice("Peer1")))
		a.now = a.now - 5
		Equal(a:Filter(a:Notice("Peer1")), false)
	end
)

local function DeveloperFixture(name)
	local a = NewCommsFixture()
	a.db = { profile = QuestTogether:DeepCopy(QuestTogether.DEFAULTS.profile), global = {} }
	a.name = name or "Dev-Realm"
	a.PrepareDeveloperPingRequest = QuestTogether.PrepareDeveloperPingRequest
	a.API.GetServerTime = function()
		return 1791300000 + math.floor(a.now)
	end
	function a:GetPlayerFullName()
		return self.name
	end
	function a:IsSelfSender(n)
		return self:NormalizeMemberName(n) == self.name
	end
	function a:IsRuntimeRestricted()
		return false
	end
	function a:RefreshQTPlayerPlatePresence() end
	function a:RefreshPlayerLocationPins() end
	function a:HideAnnouncementChannelFromChatWindows() end
	function a:BuildPartyVisualMetadata()
		return { size = 0 }
	end
	function a:ReadLocalPlayerLocation()
		self.reads = (self.reads or 0) + 1
		return { mapID = 12, x = 0.42, y = 0.63, faction = "Alliance", warMode = false }
	end
	function a:BuildDiagnosticReport(_, extraFields)
		local lines = { "QT diagnostic snapshot\n" .. string.rep("Long diagnostic state\n", 70) }
		for _, field in ipairs(extraFields or {}) do
			lines[#lines + 1] = field[1] .. "=" .. tostring(field[2])
		end
		return table.concat(lines, "\n")
	end
	local seed = ("9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60"):gsub("..", function(x)
		return string.char(tonumber(x, 16))
	end)
	a.developerPublicKeyHex = "d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a"
	function a:SignDeveloperRequest(message)
		return self.Ed25519.Sign(seed, message)
	end
	function a:GetDebugController()
		return {
			ShowReport = function(_, body, title)
				a.report, a.reportTitle = body, title
			end,
		}
	end
	function a:PrintPingResponse(response)
		self.printed[#self.printed + 1] = response
	end
	local clock = a:CreateTestClock(100)
	a.API.GetTime = function()
		return clock:GetTime()
	end
	a.API.Delay = function(seconds, callback)
		clock:After(seconds, callback)
	end
	a.clock = clock
	return a
end

local function FinishDeveloperVerification(peer)
	local steps = 0
	while peer.developerRequestState and #peer.developerRequestState.jobs > 0 do
		steps = steps + 1
		assert(steps < 10000, "incremental verifier did not finish")
		peer:DrainDeveloperPingVerifications()
		peer.clock:Advance(0.1)
	end
end

QuestTogether:RegisterTest(
	"developer verification budgets work and cancels on opt-out without reading diagnostics",
	function()
		local peer = DeveloperFixture("Friend-Realm")
		local work, callback = 0, false
		peer.Ed25519 = {
			NewVerification = function()
				return coroutine.create(function()
					for _ = 1, 100 do
						work = work + 1
						coroutine.yield()
					end
					return true
				end)
			end,
		}
		local request = {
			requestId = "dev-1791300100-1234-1",
			issuedAt = peer:GetAnnouncementServerTime(),
			developerRequest = true,
			supportsPagedPong = true,
			supportsDirectComms = true,
			signature = string.rep("0", 128),
		}
		Equal(
			peer:QueueDeveloperPingVerification(request, "Dev-Realm", function()
				callback = true
			end),
			true
		)
		Equal(work, 0)
		peer:DrainDeveloperPingVerifications()
		peer.clock:Advance(0.1)
		Equal(work, 8, "missing profiler still has a hard step limit")
		Equal(callback, false)
		Equal(peer.reads, nil)
		local milliseconds = 0
		peer.API.ProfileMilliseconds = function()
			milliseconds = milliseconds + 0.6
			return milliseconds
		end
		peer:DrainDeveloperPingVerifications()
		peer.clock:Advance(0.1)
		Equal(work, 10, "frame budget yields before the step limit")
		peer:SetOption("shareDeveloperDiagnostics", false)
		peer:SetOption("shareDeveloperDiagnostics", true)
		peer.clock:Drain()
		Equal(work, 10)
		Equal(callback, false)
		Equal(peer.reads, nil)
	end
)

QuestTogether:RegisterTest(
	"developer requests stay unique in one tick and expose bounded authentication timing",
	function()
		local peer = DeveloperFixture("Dev-Realm")
		peer.SignDeveloperRequest = function()
			return string.rep("x", 64)
		end
		local first = assert(peer:PrepareDeveloperPingRequest({}, "Friend-Realm", false))
		local second = assert(peer:PrepareDeveloperPingRequest({}, "Friend-Realm", false))
		assert(first.requestId ~= second.requestId)
		local recipient = DeveloperFixture("Friend-Realm")
		recipient.Ed25519 = {
			NewVerification = function()
				return coroutine.create(function()
					coroutine.yield()
					return true
				end)
			end,
		}
		Equal(recipient:GetDeveloperCommunicationMetrics().queued, 0)
		Equal(rawget(recipient, "developerRequestState"), nil)
		assert(recipient:QueueDeveloperPingVerification(first, "Dev-Realm", function() end))
		recipient.clock:Advance(2)
		recipient:DrainDeveloperPingVerifications()
		local metrics = recipient:GetDeveloperCommunicationMetrics()
		Equal(metrics.admitted, 1)
		Equal(metrics.verified, 1)
		Equal(metrics.steps, 2)
		Equal(metrics.queueSecondsLast, 2)
		Equal(metrics.queued, 0)
		assert(metrics.verificationSecondsLast >= 0)
	end
)

QuestTogether:RegisterTest(
	"developer verification copies requests bounds admission and backs off invalid senders",
	function()
		local unexpectedCalls = 0
		local peer, verified = DeveloperFixture("Friend-Realm"), {}
		peer.Ed25519 = {
			NewVerification = function(_, message)
				return coroutine.create(function()
					coroutine.yield()
					return not message:find("Bad-Realm", 1, true)
				end)
			end,
		}
		local function request(id)
			return {
				requestId = "dev-1791300100-1234-" .. id,
				issuedAt = peer:GetAnnouncementServerTime(),
				developerRequest = true,
				supportsPagedPong = true,
				signature = string.rep("0", 128),
			}
		end
		local original = request(1)
		Equal(
			peer:QueueDeveloperPingVerification(original, "Good-Realm", function(copy)
				verified[#verified + 1] = copy
			end),
			true
		)
		original.requestId, original.targetName = "tampered", "Other-Realm"
		Equal(
			peer:QueueDeveloperPingVerification(request(2), "Good-Realm", function() end),
			false,
			"one pending job per sender"
		)
		for index = 2, 4 do
			Equal(
				peer:QueueDeveloperPingVerification(request(index), "Peer" .. index .. "-Realm", function() end),
				true
			)
		end
		Equal(peer:QueueDeveloperPingVerification(request(5), "Overflow-Realm", function() end), false)
		FinishDeveloperVerification(peer)
		Equal(verified[1].requestId, "dev-1791300100-1234-1")
		Equal(verified[1].targetName, nil)
		Equal(verified[1].developerVerified, true)
		Equal(
			peer:QueueDeveloperPingVerification(request(6), "Bad-Realm", function()
				unexpectedCalls = unexpectedCalls + 1
				error("invalid request accepted")
			end),
			true
		)
		FinishDeveloperVerification(peer)
		Equal(peer:QueueDeveloperPingVerification(request(7), "Bad-Realm", function() end), false)
		peer.clock:Advance(5)
		Equal(peer:QueueDeveloperPingVerification(request(7), "Bad-Realm", function() end), true)
		peer.developerRequestState = nil -- Same cancellation fence used by departure/reset.
		peer.clock:Drain()
		Equal(unexpectedCalls, 0)
	end
)

QuestTogether:RegisterTest(
	"profile switches copies and resets retire developer verification and queued replies",
	function()
		for _, change in ipairs({ "switch", "copy", "reset" }) do
			local peer = DeveloperFixture("Friend-Realm")
			local work, callbacks = 0, 0
			peer.Ed25519 = {
				NewVerification = function()
					return coroutine.create(function()
						for _ = 1, 40 do
							work = work + 1
							coroutine.yield()
						end
						return true
					end)
				end,
			}
			-- Exercise the real profile methods; UI refreshes belong to separate
			-- private fixtures and must not touch the player's live windows here.
			for _, method in ipairs({
				"EnsureQuestLogChatFrame",
				"CloseQuestLogChatFrame",
				"RefreshPartyRoster",
				"RefreshNameplateAugmentation",
				"RefreshActiveAnnouncementBubbles",
				"RefreshPersonalBubbleAnchorVisualState",
				"RefreshPersonalBubbleEditModeDialog",
				"RefreshMinimapButton",
				"RefreshManagedWindowLayouts",
				"OnPlayerLocationOptionsChanged",
				"BroadcastQuestPartnerStatus",
				"RefreshOptionsWindow",
				"RefreshProfilesWindow",
				"QueuePartyNavigationUpdate",
				"RefreshWindowThemes",
			}) do
				peer[method] = function() end
			end
			peer.hasLoggedIn = true
			peer.activeCharacterKey, peer.activeProfileKey = peer.name, "Initial"
			peer.db.profile.chatLogDestination = "main"
			peer.db.profiles = { Initial = peer.db.profile, Private = peer:DeepCopy(peer.db.profile) }
			peer.db.profiles.Private.shareDeveloperDiagnostics = false
			peer.db.profileKeys = { [peer.name] = "Initial" }
			local request = {
				requestId = "dev-1791300100-1234-1",
				issuedAt = peer:GetAnnouncementServerTime(),
				developerRequest = true,
				supportsPagedPong = true,
				signature = string.rep("0", 128),
			}
			assert(peer:QueueDeveloperPingVerification(request, "Dev-Realm", function()
				callbacks = callbacks + 1
				peer:ReadLocalPlayerLocation()
			end))
			peer:DrainDeveloperPingVerifications()
			peer.clock:Advance(0.1)
			Equal(work, 8)
			peer:InitializeCommunications()
			local generation = rawget(peer, "diagnosticReplyGeneration") or 0
			assert(
				peer:Respond(
					"DREPORT",
					{ requestId = "old-profile", diagnosticText = string.rep("x", 800) },
					{ { distribution = "WHISPER", target = "Dev-Realm" } },
					{
						owner = peer,
						isCurrent = function()
							return generation == (rawget(peer, "diagnosticReplyGeneration") or 0)
								and peer:GetOption("shareDeveloperDiagnostics")
						end,
					}
				)
			)
			local sent = #peer.wire
			peer.questCompareSnapshot = { entries = {}, profile = peer.db.profile }
			if change == "switch" then
				assert(peer:SetActiveProfile("Private"))
				assert(peer:SetActiveProfile("Initial"))
			elseif change == "copy" then
				assert(peer:CopyProfileIntoActiveProfile("Private"))
				peer:SetOption("shareDeveloperDiagnostics", true)
			else
				-- Reset also replaces an opted-in profile with another opted-in one.
				assert(peer:ResetActiveProfile())
			end
			peer.clock:Drain()
			Equal(work, 8)
			Equal(callbacks, 0)
			Equal(peer.reads, nil)
			Equal(#peer.wire, sent)
			Equal(peer.developerRequestState, nil)
			Equal(peer.questCompareSnapshot, nil)
		end
	end
)

QuestTogether:RegisterTest(
	"developer verification bounds failed senders and discards work when the clock rewinds",
	function()
		local unexpectedCalls = 0
		local peer = DeveloperFixture("Friend-Realm")
		peer.API.GetServerTime = function()
			return 1791300000 + math.floor(peer.clock:GetTime())
		end
		peer.Ed25519 = {
			NewVerification = function()
				return coroutine.create(function()
					return false
				end)
			end,
		}
		local function Reject(id, sender)
			local request = {
				requestId = "dev-1791300100-1234-" .. id,
				issuedAt = peer:GetAnnouncementServerTime(),
				developerRequest = true,
				supportsPagedPong = true,
				signature = string.rep("0", 128),
			}
			assert(peer:QueueDeveloperPingVerification(request, sender, function()
				unexpectedCalls = unexpectedCalls + 1
				error("invalid signature accepted")
			end))
			FinishDeveloperVerification(peer)
			local count = 0
			for _ in pairs(peer.developerRequestState.failures) do
				count = count + 1
			end
			assert(count <= 64, "invalid identities must not grow an unbounded failure cache")
			peer.clock:Advance(5)
		end
		-- Build long backoffs through actual failures, then churn fresh identities.
		-- Their longer retention overlaps enough newcomers to exercise eviction.
		for round = 1, 5 do
			for index = 1, 8 do
				Reject(round * 10 + index, "Repeat" .. index .. "-Realm")
			end
		end
		for index = 1, 150 do
			Reject(1000 + index, "Peer" .. index .. "-Realm")
		end
		peer.Ed25519 = {
			NewVerification = function()
				return coroutine.create(function()
					for _ = 1, 40 do
						coroutine.yield()
					end
					return true
				end)
			end,
		}
		local request = {
			requestId = "dev-1791300100-1234-999",
			issuedAt = peer:GetAnnouncementServerTime(),
			developerRequest = true,
			supportsPagedPong = true,
			signature = string.rep("0", 128),
		}
		assert(peer:QueueDeveloperPingVerification(request, "Dev-Realm", function()
			unexpectedCalls = unexpectedCalls + 1
			error("retired clock lifetime accepted")
		end))
		peer:DrainDeveloperPingVerifications()
		peer.clock:Advance(0.1)
		peer.clock.now = peer.clock.now - 1
		-- Model the timer firing after a reset of the monotonic clock.
		peer:DrainDeveloperPingVerifications()
		Equal(peer.developerRequestState, nil)
		peer.clock:Drain()
		Equal(unexpectedCalls, 0)
	end
)

-- Full RFC vectors include repeated scalar arithmetic; bounded verifier contracts remain live.
QuestTogether:RegisterTest("developer Ed25519 signatures match RFC8032 and reject altered content", function()
	local E = QuestTogether.Ed25519
	local function unhex(s)
		return (s:gsub("..", function(x)
			return string.char(tonumber(x, 16))
		end))
	end
	local seed = unhex("9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60")
	local key = unhex("d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a")
	local sig = unhex(
		"e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b"
	)
	Equal(E.PublicKey(seed), key)
	Equal(E.Sign(seed, ""), sig)
	Equal(E.Verify(key, "", sig), true)
	Equal(E.Verify(key, "changed", sig), false)
	Equal(E.Verify(key, "", sig:sub(1, 63)), false)
	Equal(E.Verify(key, "", sig:sub(1, 32) .. string.rep(string.char(255), 32)), false)
	for _, message in ipairs({ "", "changed" }) do
		local verifier, slices = E.NewVerification(key, message, sig), 0
		while coroutine.status(verifier) ~= "dead" do
			local ok, valid = coroutine.resume(verifier)
			assert(ok)
			slices = slices + 1
			if coroutine.status(verifier) == "dead" then
				Equal(valid, message == "")
			end
		end
		assert(slices > 100, "verification must expose bounded arithmetic steps")
	end
end, { offline = true })

local function Pong(a, shared, sampleTime)
	return {
		senderName = "Friend-Realm",
		developer = true,
		locationShared = shared,
		mapID = "12",
		coordX = "42",
		coordY = "63",
		classFile = "MAGE",
		className = "Mage",
		raceName = "Human",
		faction = "Alliance",
		level = "60",
		warMode = "0",
		sampledAt = sampleTime or a:GetAnnouncementServerTime(),
	}
end

QuestTogether:RegisterTest("shared developer pong refreshes the normal cache and obeys normal map filters", function()
	local a = DeveloperFixture()
	a:AcceptDeveloperPingResponse(Pong(a, true), { developerRequest = true })
	local row = a:GetVisiblePlayerLocations("map")[1]
	assert(row)
	Equal(row, a.playerLocationState.peers["Friend-Realm"])
	Equal(row.x, 0.42)
	Equal(row.level, 60)
	Equal(row.classFile, "MAGE")
	Equal(row.developerOnly, nil)
	Equal(a.developerPlayerData["Friend-Realm"], nil)
	Equal(a:GetRecentPlayerLocationMapID("Friend-Realm"), 12)
	Equal(#a:GetVisiblePlayerLocations("minimap"), 1)
	a.db.profile.mapPartyOnly = true
	Equal(#a:GetVisiblePlayerLocations("map"), 0)
	a.db.profile.mapPartyOnly = false
	a.db.profile.onlyShowQuestPartners = true
	Equal(#a:GetVisiblePlayerLocations("map"), 0)
	a.db.profile.onlyShowQuestPartners = false
	a.clock:Advance(211) -- Longer than the old dev TTL and a global update interval.
	Equal(#a:GetVisiblePlayerLocations("map"), 1)
	a.clock:Advance(389)
	Equal(#a:GetVisiblePlayerLocations("map"), 0)
end)

QuestTogether:RegisterTest("manual location refresh preserves sample age and real LOC sequence", function()
	local a = DeveloperFixture()
	local payload = {
		mask = 3,
		mapID = 12,
		x = 0.1,
		y = 0.2,
		classFile = "MAGE",
		className = "Mage",
		race = "Human",
		faction = "Alliance",
		level = 60,
		warMode = false,
	}
	assert(ObserveLocation(a, payload, "Friend-Realm", 30, "1000-1", 8))
	a:AcceptDeveloperPingResponse(Pong(a, true, a:GetAnnouncementServerTime() - 20), { developerRequest = true })
	local row = a.playerLocationState.peers["Friend-Realm"]
	Equal(row.sampledAt, 80)
	Equal(row.lifetime, 580)
	Equal(row.session, "1000-1")
	Equal(row.sequence, 8)
	Equal(row.x, 0.42)
	-- A higher sequence may still contain a sample older than the manual refresh.
	Equal(ObserveLocation(a, payload, "Friend-Realm", 25, "1000-1", 9), false)
	Equal(ObserveLocation(a, payload, "Friend-Realm", 5, "1000-1", 10), true)
	Equal(a.playerLocationState.peers["Friend-Realm"].x, 0.1)
	-- Delayed pongs cannot move the location back again.
	a:AcceptDeveloperPingResponse(Pong(a, true, a:GetAnnouncementServerTime() - 20), { developerRequest = true })
	Equal(a.playerLocationState.peers["Friend-Realm"].sequence, 10)
	Equal(a.playerLocationState.peers["Friend-Realm"].x, 0.1)
	a.clock:Advance(595)
	Equal(#a:GetVisiblePlayerLocations("map"), 0)
end)

QuestTogether:RegisterTest("hidden pongs withdraw public positions without persisting private coordinates", function()
	local a = DeveloperFixture()
	a.activeCharacterKey = a.name
	a:AcceptDeveloperPingResponse(Pong(a, true, a:GetAnnouncementServerTime() - 10), { developerRequest = true })
	a:AcceptDeveloperPingResponse(Pong(a, false), { developerRequest = true })
	local row = a.playerLocationState.peers["Friend-Realm"]
	Equal(row.mask, 0)
	Equal(row.x, nil)
	Equal(row.mapID, nil)
	Equal(a:GetVisiblePlayerLocations("map")[1].publicLocationHidden, true)
	a:SavePlayerLocationCache()
	Equal(#a.db.global.playerLocationCache.rows, 0)
	-- Neither an older nor a tied shared pong can undo a privacy withdrawal.
	for _, age in ipairs({ 0, 10 }) do
		a:AcceptDeveloperPingResponse(Pong(a, true, a:GetAnnouncementServerTime() - age), { developerRequest = true })
		Equal(a.playerLocationState.peers["Friend-Realm"].mask, 0)
	end
	a.clock:Advance(121)
	Equal(#a:GetVisiblePlayerLocations("map"), 0)
	Equal(a:GetRecentPlayerLocationMapID("Friend-Realm"), nil)
end)

QuestTogether:RegisterTest(
	"new public broadcasts replace hidden developer snapshots even with filtered maps",
	function()
		local a = DeveloperFixture()
		a:AcceptDeveloperPingResponse(Pong(a, false), { developerRequest = true })
		a.clock:Advance(1)
		assert(ObserveLocation(a, {
			mask = 3,
			mapID = 12,
			x = 0.1,
			y = 0.2,
			classFile = "MAGE",
			className = "Mage",
			race = "Human",
			faction = "Alliance",
			level = 60,
			warMode = false,
		}, "Friend-Realm", 0, "1000-1", 1))
		Equal(a.developerPlayerData["Friend-Realm"], nil)
		a.db.profile.mapPartyOnly = true
		Equal(#a:GetVisiblePlayerLocations("map"), 0)
	end
)

QuestTogether:RegisterTest("shared pong locations survive normal reload caching and later live LOC updates", function()
	local a = DeveloperFixture()
	a.activeCharacterKey = a.name
	a:AcceptDeveloperPingResponse(Pong(a, true), { developerRequest = true })
	a:SavePlayerLocationCache()
	Equal(#a.db.global.playerLocationCache.rows, 1)
	local b = DeveloperFixture()
	b.activeCharacterKey, b.db.global = a.name, a.db.global
	b:RestorePlayerLocationCache()
	Equal(b:GetVisiblePlayerLocations("map")[1].x, 0.42)
	assert(ObserveLocation(b, {
		mask = 3,
		mapID = 12,
		x = 0.1,
		y = 0.2,
		classFile = "MAGE",
		className = "Mage",
		race = "Human",
		faction = "Alliance",
		level = 60,
		warMode = false,
	}, "Friend-Realm", 0, "1000-1", 1))
	Equal(b:GetVisiblePlayerLocations("map")[1].x, 0.1)
end)

QuestTogether:RegisterTest(
	"newer shared pong removes red private dot and stale hidden replies cannot undo it",
	function()
		local a = DeveloperFixture()
		a:AcceptDeveloperPingResponse(Pong(a, false, a:GetAnnouncementServerTime() - 10), { developerRequest = true })
		a:AcceptDeveloperPingResponse(Pong(a, true), { developerRequest = true })
		Equal(a.developerPlayerData["Friend-Realm"], nil)
		Equal(a:GetVisiblePlayerLocations("map")[1].developerOnly, nil)
		a:AcceptDeveloperPingResponse(Pong(a, false, a:GetAnnouncementServerTime() - 5), { developerRequest = true })
		Equal(a.developerPlayerData["Friend-Realm"], nil)
		Equal(a.playerLocationState.peers["Friend-Realm"].mask, 3)
	end
)

QuestTogether:RegisterTest("manual public refreshes use the normal bounded location cache", function()
	local a = DeveloperFixture()
	function a:GetPlayerLocationPriorityOrigin()
		return nil
	end
	for i = 1, 513 do
		local response = Pong(a, true)
		response.senderName = "Peer" .. i .. "-Realm"
		a:AcceptDeveloperPingResponse(response, { developerRequest = true })
	end
	local count = 0
	for _ in pairs(a.playerLocationState.peers) do
		count = count + 1
	end
	Equal(count, 512)
	Equal(next(a.developerPlayerData), nil)
end)

QuestTogether:RegisterTest("malformed expired and unverified pongs cannot refresh public locations", function()
	local a = DeveloperFixture()
	for _, change in ipairs({ "coordinates", "expired", "future", "consent", "unverified", "ignored" }) do
		local pong, pending = Pong(a, true), { developerRequest = true }
		if change == "coordinates" then
			pong.coordX = "nan"
		elseif change == "expired" then
			pong.sampledAt = pong.sampledAt - 600
		elseif change == "future" then
			pong.sampledAt = pong.sampledAt + 31
		elseif change == "consent" then
			pong.locationShared = nil
		elseif change == "unverified" then
			pending.developerRequest = false
		else
			function a:IsIgnoredPlayerName()
				return true
			end
		end
		a:AcceptDeveloperPingResponse(pong, pending)
		Equal(#a:GetVisiblePlayerLocations("map"), 0)
	end
end)

QuestTogether:RegisterTest("unknown addon packets do not fall through into human channel chat", function()
	local addon = NewCommsFixture()
	function addon:CHAT_MSG_CHANNEL()
		error("addon traffic cannot become human chat")
	end
	function addon:RecordQTPlayerPresence()
		error("unknown commands cannot identify peers")
	end
	addon:OnCommReceived(
		addon.commPrefix,
		"FUTURE|Quest 844 — Objective 1: 5/7",
		"WHISPER",
		"Friend-Realm",
		7,
		addon.announcementChannelName
	)
	Equal(#addon.printed, 0)
	Equal(#addon.wire, 0)
end)

QuestTogether:RegisterTest("admitted QT chat displays once without establishing presence or republishing", function()
	local addon = NewCommsFixture()
	local options = { showChatLogs = true, showChatBubbles = true }
	local bubbles, plate = {}, {}
	function addon:GetOption(key)
		return options[key]
	end
	function addon:PrintConsoleAnnouncement(text, _, _, eventType, icon, kind)
		Equal(eventType, "QT_CHAT")
		Equal(icon, "Interface\\AddOns\\QuestTogether\\Media\\ChatBubbleIcon")
		Equal(kind, "texture")
		self.printed[#self.printed + 1] = text
	end
	function addon:IsRuntimeRestrictionTypeActive()
		return self.restricted == true
	end
	function addon:IsSelfSender(name)
		return name == "MyPlayer-Realm"
	end
	function addon:FindVisiblePlayerNameplateForSender(guid, name)
		Equal(guid, "")
		Equal(name, "Friend-Realm")
		return self.visible and plate or nil
	end
	function addon:ShowAnnouncementBubbleOnNameplate(frame, text, eventType, icon, kind, name)
		Equal(eventType, "QT_CHAT")
		Equal(icon, "Interface\\AddOns\\QuestTogether\\Media\\ChatBubbleIcon")
		Equal(kind, "texture")
		Equal(frame, plate)
		Equal(name, "Friend-Realm")
		bubbles[#bubbles + 1] = text
	end
	function addon:ShowAnnouncementBubbleOnUnitNameplate(unit, text, eventType, icon, kind)
		Equal(eventType, "QT_CHAT")
		Equal(unit, "player")
		Equal(icon, "Interface\\AddOns\\QuestTogether\\Media\\ChatBubbleIcon")
		Equal(kind, "texture")
		bubbles[#bubbles + 1] = text
	end
	function addon:RecordQTPlayerPresence()
		error("plain chat cannot establish addon presence")
	end
	local function Receive(text, sender)
		return addon:HandleQTMeshChat({ text = text }, sender or "Friend-Realm", { distribution = "MESH" })
	end
	-- Remote chat reaches the log even without proximity or group membership.
	Equal(Receive("Hello!"), true)
	Equal(#addon.printed, 1)
	Equal(#bubbles, 0)
	addon.visible = true
	Equal(Receive("|cffffffffHi|r |Hitem:123|h[item]|h |Tbad:99|t\nthere"), true)
	Equal(addon.printed[2], "Hi [item]  there")
	Equal(bubbles[1], addon.printed[2])
	Equal(Receive("hello", "MyPlayer-Realm"), true)
	Equal(#bubbles, 2)
	options.ownChatBubbleMode = "hidden"
	Receive("hello", "MyPlayer-Realm")
	Equal(#bubbles, 2)
	options.showChatLogs, options.showChatBubbles = false, false
	Receive("hidden")
	Equal(#addon.printed, 4)
	Equal(#bubbles, 2)
	Equal(#addon.wire, 0)
	Equal(#addon.delayed, 0)
	options.showQTChat = false
	Equal(Receive("muted"), false)
	options.showQTChat = true
	Equal(Receive(" "), false)
	Equal(Receive("hello", ""), false)
	local inaccessible = setmetatable({}, {
		__tostring = function()
			error("inaccessible chat read")
		end,
	})
	function addon:CanAccessValue(value)
		return value ~= inaccessible
	end
	Equal(Receive(inaccessible), false)
	Equal(Receive("hello", inaccessible), false)
	options.showChatLogs = true
	Receive(string.rep("é", 130))
	Equal(#addon.printed[#addon.printed], 254)
	addon.restricted = true
	Equal(Receive("restricted"), false)
	addon.restricted = false
	function addon:IsIgnoredPlayerName()
		return true
	end
	Equal(Receive("ignored"), false)
	addon.isEnabled = false
	Equal(Receive("disabled"), false)
end)

local function NewRegionalNameFixture()
	local addon = NewCommsFixture()
	addon.showSurname = false
	addon.suppressLocalAnnouncementDisplayDuringTests = false
	addon.API.RegionalUniqueNamesEnabled = function()
		return true
	end
	addon.API.ShouldDisplaySurname = function()
		return addon.showSurname
	end
	addon.API.UnitFullName = function(unit)
		return "Anakin", unit == "player" and "Ofthesea" or "Othername"
	end
	addon.API.UnitName = function()
		return "Anakin"
	end
	addon.API.UnitGUID = function()
		return "Player-fixture-self"
	end
	addon.API.UnitExists = function(unit)
		return unit == "player" or unit == "party1"
	end
	addon.API.IsInRaid = function()
		return false
	end
	function addon:GetOption(key)
		return key == "showChatLogs"
	end
	function addon:ShouldDisplayAnnouncementType()
		return true
	end
	function addon:GetAnnouncementIconInfo()
		return "", ""
	end
	function addon:FindVisiblePlayerNameplateForSender()
		return nil
	end
	function addon:FindNearbyPlayerUnitTokenForSender()
		return nil
	end
	function addon:IsAnnouncementSenderNearbyByLocation()
		return true
	end
	function addon:ShouldShowAnnouncementsForRemoteSender()
		return true
	end
	function addon:PrintConsoleAnnouncement(text, sender)
		self.printed[#self.printed + 1] = { text = text, sender = sender, label = self:GetShortDisplayName(sender) }
	end
	return addon
end

QuestTogether:RegisterTest("Forever local announcements reject their own channel and party echoes", function()
	local addon = NewRegionalNameFixture()
	Equal(addon:PublishAnnouncementEvent("QUEST_PROGRESS", "1/5 objectives", 123), true)
	Equal(#addon.printed, 1)
	Equal(addon.printed[1].label, "Anakin")
	local packet = addon.wire[1][2]
	addon:OnCommReceived(addon.commPrefix, packet, "WHISPER", "Anakin Ofthesea", 7, addon.announcementChannelName)
	addon:OnCommReceived(addon.commPrefix, packet, "PARTY", "Anakin-Ofthesea")
	Equal(#addon.printed, 1)
	Equal(addon:GetCommsDiagnostics().acceptedAnnouncements, 1)
	-- A different character sharing the first name must still be accepted,
	-- even if the payload claims our GUID. Only transport identity is trusted.
	addon:OnCommReceived(addon.commPrefix, packet, "WHISPER", "Anakin Othername", 7, addon.announcementChannelName)
	Equal(#addon.printed, 1) -- conflicting claimed identity is rejected
end)

QuestTogether:RegisterTest(
	"Forever surname setting changes labels without changing identity or profile keys",
	function()
		local addon = NewRegionalNameFixture()
		for _, show in ipairs({ false, true, false }) do
			addon.showSurname = show
			Equal(addon:GetPlayerFullName(), "Anakin Ofthesea")
			Equal(addon:GetCurrentCharacterKey(), "Anakin-Ofthesea")
			Equal(addon:GetPersonalBubbleAnchorKey(), "Anakin-Ofthesea")
			Equal(addon:GetShortDisplayName("Anakin Ofthesea"), show and "Anakin Ofthesea" or "Anakin")
			Equal(addon:GetShortDisplayName("Anakin-Ofthesea"), show and "Anakin Ofthesea" or "Anakin")
			Equal(addon:GetShortDisplayName("Anakin Othername"), "Anakin Othername")
			Equal(addon:IsSelfSender("Anakin Ofthesea"), true)
			Equal(addon:IsSelfSender("Anakin-Ofthesea"), true)
			Equal(addon:IsSelfSender("Anakin Othername"), false)
			Equal(addon:IsSelfSender("Anakin"), false)
			Equal(addon:BuildLocalAnnouncementEvent("QUEST_PROGRESS", "progress", 123).senderName, "Anakin Ofthesea")
		end
	end
)

QuestTogether:RegisterTest("Forever roster unit announcements and ping metadata preserve full names", function()
	local addon = NewRegionalNameFixture()
	addon:RefreshPartyRoster()
	Equal(addon.partyMembers["Anakin Ofthesea"].displayName, "Anakin")
	Equal(addon.partyMembers["Anakin Othername"].displayName, "Anakin Othername")
	Equal(addon:IsGroupedSender("Anakin-Othername"), true)
	Equal(addon:BuildAnnouncementEventForUnit("party1", "QUEST_PROGRESS", "progress").senderName, "Anakin Othername")
	Equal(addon:GetPlayerPingMetadata().realmName, "")
	Equal(addon:GetPlayerPingMetadata().senderName, "Anakin Ofthesea")
	addon.API.UnitFullName = function()
		return "Anakin Ofthesea", nil
	end
	Equal(addon:GetPlayerFullName(), "Anakin Ofthesea")
end)

QuestTogether:RegisterTest("Forever empty realm keeps profile anchors roster and protocol identities unchanged", function()
	local addon = NewRegionalNameFixture()
	for _, blank in ipairs({ "", "   " }) do
		addon.API.GetRealmName = function() return blank end
		Equal(addon:GetCurrentCharacterKey(), "Anakin-Ofthesea")
		Equal(addon:GetPersonalBubbleAnchorKey(), "Anakin-Ofthesea")
		Equal(addon:GetPlayerFullName(), "Anakin Ofthesea")
		Equal(addon:NormalizeMemberName("Anakin-Othername"), "Anakin Othername")
		addon:RefreshPartyRoster()
		Equal(addon:IsGroupedSender("Anakin Othername"), true)
		Equal(addon:GetPlayerPingMetadata().senderName, "Anakin Ofthesea")
		Equal(addon:GetPlayerPingMetadata().realmName, "")
	end
	addon.API.GetRealmName = function() error("Forever identity must not query a realm") end
	Equal(addon:GetCurrentCharacterKey(), "Anakin-Ofthesea")
	Equal(addon:GetPlayerPingMetadata().senderName, "Anakin Ofthesea")
end)

QuestTogether:RegisterTest("Forever unavailable surname profile fallback never invents a realm", function()
	local unexpectedCalls = 0
	local addon = NewRegionalNameFixture()
	addon.API.UnitFullName = function()
		return nil, nil
	end
	addon.GetPlayerFullName = function()
		return nil
	end
	addon.API.GetRealmName = function()
		unexpectedCalls = unexpectedCalls + 1
		error("regional profile fallback must not read a realm")
	end
	Equal(addon:GetCurrentCharacterKey(), "Anakin")
	Equal(addon:GetPersonalBubbleAnchorKey(), "Anakin")
	addon.API.UnitFullName = function()
		return "Anakin", "Ofthesea"
	end
	Equal(addon:GetCurrentCharacterKey(), "Anakin-Ofthesea")
	Equal(addon:GetPersonalBubbleAnchorKey(), "Anakin-Ofthesea")
	Equal(unexpectedCalls, 0)
end)

QuestTogether:RegisterTest("Forever hidden surnames never become social interaction targets", function()
	local addon = NewRegionalNameFixture()
	local queried = {}
	addon.API.IsOnIgnoredList = function(name)
		queried[#queried + 1] = name
		return false
	end
	Equal(QuestTogether.IsIgnoredPlayerName(addon, "Anakin Ofthesea"), false)
	Equal(#queried, 1)
	Equal(queried[1], "Anakin Ofthesea")
	addon.API.InviteUnit = function(name)
		queried[#queried + 1] = name
	end
	addon:InviteChatLogSpeaker("Anakin Ofthesea")
	Equal(queried[2], "Anakin Ofthesea")
end)

local function UseNativeLocationModel(addon)
	function addon:IsRuntimeRestricted()
		return false
	end
	function addon:GetLocationPinMapWorldSize()
		return 4000, 2000
	end
	addon.GetPlayerAnnouncementLocationInfo = QuestTogether.GetPlayerAnnouncementLocationInfo
	addon.CanPublishPlayerLocation = function()
		return true
	end
	addon.API.GetBestMapForUnit = function()
		return 37
	end
	addon.API.GetMapInfo = function()
		return { mapID = 37, name = "Elwynn Forest" }
	end
	addon.API.GetPlayerMapPosition = function()
		return { x = 0.5, y = 0.5 }
	end
end

QuestTogether:RegisterTest("Forever metadata never reads or displays realms and War Mode", function()
	local unexpectedCalls = 0
	local addon = NewRegionalNameFixture()
	UseNativeLocationModel(addon)
	addon.API.GetRealmName = function()
		unexpectedCalls = unexpectedCalls + 1
		error("Forever has no realm identity")
	end
	addon.API.IsWarModeFeatureEnabled = function()
		unexpectedCalls = unexpectedCalls + 1
		error("regional clients have no War Mode")
	end
	addon.API.IsWarModeActive = function()
		unexpectedCalls = unexpectedCalls + 1
		error("unsupported mode must not be polled")
	end
	Equal(addon:SupportsWarMode(), false)
	local location = addon:GetPlayerAnnouncementLocationInfo()
	Equal(location.warMode, nil)
	Equal(location.mapID, 37)
	local metadata = addon:GetPlayerPingMetadata()
	Equal(metadata.realmName, "")
	Equal(metadata.warMode, "")
	Equal(metadata.senderName, "Anakin Ofthesea")
	metadata.requestId = "regional-ping"
	local decoded = addon:DecodeCommRecord("PONG", addon:EncodeCommRecord("PONG", metadata))
	Equal(decoded.realmName, "")
	Equal(decoded.warMode, "")
	Equal(decoded.senderName, metadata.senderName)
	local event = addon:BuildLocalAnnouncementEvent("QUEST_PROGRESS", "Wolves: 1/8", 123)
	Equal(event.warMode, "")
	Equal(addon:DecodeCommRecord("ANN", addon:EncodeCommRecord("ANN", event)).warMode, "")
	-- Older clients still send a dummy realm and WM Off; ignore these labels
	-- without discarding their real name, map or coordinates.
	decoded.realmName, decoded.warMode = "LegacyRealm", "0"
	local message = addon:BuildPingResponseMessage(decoded)
	assert(not message:find("LegacyRealm", 1, true))
	assert(not message:find("WM Off", 1, true))
	assert(message:find("Elwynn Forest", 1, true))
	assert(not addon:BuildAnnouncementLocationSuffix(decoded):find("WM Off", 1, true))
	Equal(unexpectedCalls, 0)
end)

QuestTogether:RegisterTest("announcement metadata preserves unknown War Mode instead of inventing Off", function()
	for _, capability in ipairs({ "enabled", "disabled", "unreadable", "missing" }) do
		for _, state in ipairs({ "on", "off", "unknown" }) do
			local addon = NewCommsFixture()
			UseNativeLocationModel(addon)
			local polls = 0
			addon.API.IsWarModeFeatureEnabled = function()
				if capability == "enabled" then
					return true
				end
				if capability == "disabled" then
					return false
				end
				return nil
			end
			if capability == "missing" then
				addon.API.IsWarModeFeatureEnabled = nil
			end
			addon.API.IsWarModeActive = function()
				polls = polls + 1
				if state == "on" then
					return true
				end
				if state == "off" then
					return false
				end
			end
			local expected = ""
			if capability == "enabled" and state ~= "unknown" then
				expected = state == "on" and "1" or "0"
			end
			local metadata = addon:GetPlayerPingMetadata()
			Equal(metadata.warMode, expected)
			Equal(addon:BuildLocalAnnouncementEvent("QUEST_PROGRESS", "Wolves: 1/8", 123).warMode, expected)
			Equal(polls, capability == "enabled" and 2 or 0)
			local suffix = addon:BuildAnnouncementLocationSuffix(metadata)
			Equal(suffix:find("WM ", 1, true) ~= nil, expected ~= "")
		end
	end
end)

QuestTogether:RegisterTest("unavailable War Mode capability cannot certify nearby announcement state", function()
	local addon = NewCommsFixture()
	UseNativeLocationModel(addon)
	local remote = { mapID = 37, zoneName = "Elwynn Forest", coordX = 50, coordY = 50, warMode = "0" }
	local inaccessible = setmetatable({}, {
		__tostring = function()
			error("inaccessible mode formatted")
		end,
	})
	function addon:CanAccessValue(value)
		return value ~= inaccessible
	end
	addon.API.IsWarModeActive = function()
		return false
	end
	addon.API.IsWarModeFeatureEnabled = function()
		return inaccessible
	end
	Equal(addon:SupportsWarMode(), nil)
	Equal(addon:NormalizeAnnouncementWarModeValue(inaccessible), nil)
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), false)
	addon.API.IsWarModeFeatureEnabled = function()
		error("capability unavailable")
	end
	Equal(addon:SupportsWarMode(), nil)
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), false)
	addon.API.IsWarModeFeatureEnabled = function()
		return false
	end
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), true)
	addon.API.IsWarModeFeatureEnabled = function()
		return true
	end
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), true)
	remote.warMode = "1"
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), false)
end)

QuestTogether:RegisterTest("Forever nearby announcements use map distance without Retail War Mode", function()
	local sender, receiver = NewRegionalNameFixture(), NewRegionalNameFixture()
	UseNativeLocationModel(sender)
	UseNativeLocationModel(receiver)
	receiver.API.UnitFullName = function()
		return "Anakin", "Othername"
	end
	receiver.IsAnnouncementSenderNearbyByLocation = QuestTogether.IsAnnouncementSenderNearbyByLocation
	receiver.ShouldShowAnnouncementsForRemoteSender = QuestTogether.ShouldShowAnnouncementsForRemoteSender
	receiver.GetOption = function(_, key)
		if key == "showProgressFor" then
			return "party_nearby"
		end
		return key == "showChatLogs"
	end
	local event = sender:BuildLocalAnnouncementEvent("QUEST_PROGRESS", "Wolves: 1/8", 123)
	for _, legacyMode in ipairs({ "", "0", "1" }) do
		event.warMode = legacyMode
		assert(sender:SendAnnouncementWireEvent(event))
		receiver:OnCommReceived(
			receiver.commPrefix,
			sender.wire[#sender.wire][2],
			"WHISPER",
			"Anakin Ofthesea",
			7,
			receiver.announcementChannelName
		)
		receiver.now = receiver.now + 1
	end
	Equal(#receiver.printed, 3)
	event.mapID = "999"
	assert(sender:SendAnnouncementWireEvent(event))
	receiver:OnCommReceived(
		receiver.commPrefix,
		sender.wire[#sender.wire][2],
		"WHISPER",
		"Anakin Ofthesea",
		7,
		receiver.announcementChannelName
	)
	Equal(#receiver.printed, 3)
	event.mapID, event.coordX, event.coordY = "37", "90", "90"
	assert(sender:SendAnnouncementWireEvent(event))
	receiver:OnCommReceived(
		receiver.commPrefix,
		sender.wire[#sender.wire][2],
		"WHISPER",
		"Anakin Ofthesea",
		7,
		receiver.announcementChannelName
	)
	Equal(#receiver.printed, 3)
end)

QuestTogether:RegisterTest("Forever nameplate matching preserves surnames and rejects conflicting GUIDs", function()
	local addon = NewRegionalNameFixture()
	function addon:IsNameplateUnitPlayer()
		return true
	end
	addon.API.UnitGUID = function()
		return nil
	end
	Equal(addon:DoesUnitTokenMatchSender("party1", nil, "Anakin Othername"), true)
	Equal(addon:DoesUnitTokenMatchSender("party1", nil, "Anakin-Othername"), true)
	Equal(addon:DoesUnitTokenMatchSender("party1", nil, "Anakin Ofthesea"), false)
	Equal(addon:DoesUnitTokenMatchSender("party1", nil, "Anakin"), false)
	addon.API.UnitGUID = function()
		return "Player-fixture-other"
	end
	Equal(addon:DoesUnitTokenMatchSender("party1", "Player-fixture-self", "Anakin Othername"), false)
	Equal(addon:DoesUnitTokenMatchSender("party1", "Player-fixture-other", "Anakin Othername"), true)
end)

QuestTogether:RegisterTest("Forever display settings fail closed and inaccessible names stay unread", function()
	local addon = NewRegionalNameFixture()
	local inaccessible = setmetatable({}, {
		__tostring = function()
			error("foreign name traversed")
		end,
	})
	function addon:CanAccessValue(value)
		return value ~= inaccessible
	end
	Equal(addon:GetShortDisplayName(inaccessible), "Unknown")
	addon.API.ShouldDisplaySurname = function()
		return inaccessible
	end
	Equal(addon:GetShortDisplayName("Anakin Ofthesea"), "Anakin")
	addon.API.ShouldDisplaySurname = function()
		error("unknown setting")
	end
	Equal(addon:GetShortDisplayName("Anakin Ofthesea"), "Anakin")
	Equal(addon:GetShortDisplayName("Anakin Othername"), "Anakin Othername")
	addon.API.UnitFullName = function()
		return "Anakin", inaccessible
	end
	Equal(addon:GetPlayerFullName(), nil)
end)

QuestTogether:RegisterTest("retail names keep realm identity and native short display", function()
	local unexpectedCalls = 0
	local addon = NewCommsFixture()
	addon.API.RegionalUniqueNamesEnabled = function()
		return false
	end
	addon.API.Ambiguate = function(name, context)
		Equal(context, "short")
		return name:match("^[^-]+")
	end
	addon.API.ShouldDisplaySurname = function()
		unexpectedCalls = unexpectedCalls + 1
		error("not a regional name")
	end
	Equal(addon:GetPlayerFullName(), "MyPlayer-Realm")
	Equal(addon:GetShortDisplayName("MyPlayer-Realm"), "MyPlayer")
	Equal(addon:NormalizeMemberName("Other-Other Realm"), "Other-OtherRealm")
	Equal(addon:IsSelfSender("MyPlayer-Realm"), true)
	Equal(addon:IsSelfSender("MyPlayer-OtherRealm"), false)
	Equal(unexpectedCalls, 0)
end)

QuestTogether:RegisterTest("announcement fragments preserve complete UTF8 and every declared field", function()
	local a = NewCommsFixture()
	local event = Event(string.rep("任務,|%", 100))
	event.zoneName = string.rep("Долина", 30)
	local frames = WireEvent(a, "ANN", event)
	assert(#frames > 1)
	for _, wire in ipairs(frames) do
		assert(#wire <= 255)
	end
	local decoded = ReadRecord(a, frames)
	Equal(decoded.text, event.text)
	Equal(decoded.zoneName, event.zoneName)
end)

QuestTogether:RegisterTest("chat channel filter ignores mentions and similarly named channels", function()
	local addon = NewCommsFixture()
	Equal(
		addon:AnnouncementChannelChatFilter(
			nil,
			"CHAT_MSG_CHANNEL",
			addon.announcementChannelName,
			"Friend",
			"",
			"General"
		),
		false
	)
	Equal(
		addon:AnnouncementChannelChatFilter(
			nil,
			"CHAT_MSG_CHANNEL",
			"hi",
			"Friend",
			"",
			"7. " .. addon.announcementChannelName
		),
		true
	)
	Equal(
		addon:AnnouncementChannelChatFilter(
			nil,
			"CHAT_MSG_CHANNEL",
			"hi",
			"Friend",
			"",
			addon.announcementChannelName .. "Other"
		),
		false
	)
end)

QuestTogether:RegisterTest("directory refusals retain membership and never claim payload failure", function()
	local addon = NewCommsFixture()
	local refused, errors = {}, 0
	addon.geographicCommsState = { subscriptions = { QuestTogether3Z12 = true } }
	function addon:RecordMeshDirectoryRefusal(name) refused[#refused + 1] = name end
	function addon:RecordDiagnosticError() errors = errors + 1 end
	local function Notice(token, name)
		return addon:CHAT_MSG_CHANNEL_NOTICE(nil, token, nil, nil, name)
	end
	for _ = 1, 20 do Equal(Notice("NOT_ALLOWED_IN_CHANNEL", "7. QuestTogether"), true) end
	Equal(Notice("NOT_ALLOWED_IN_CHANNEL", "QuestTogether3Z12"), true)
	Equal(Notice("NOT_ALLOWED_IN_CHANNEL", "QuestTogether3"), false)
	Equal(Notice("NOT_ALLOWED_IN_CHANNEL", "QuestTogether3Other"), false)
	Equal(Notice("YOU_JOINED", "QuestTogether"), false)
	addon.isEnabled = false
	Equal(Notice("NOT_ALLOWED_IN_CHANNEL", "QuestTogether"), false)
	Equal(#refused, 21)
	Equal(refused[1], "QuestTogether")
	Equal(errors, 0)
	Equal(addon:GetCommsDiagnostics().meshDirectoryRefusals, 21)
	Equal(addon:GetCommsDiagnostics().lastFailure, nil)
	Equal(addon:GetAnnouncementChannelLocalID(), 7)
end)

QuestTogether:RegisterTest("party normalization rejects inaccessible names and realms", function()
	local addon = NewCommsFixture()
	function addon:CanAccessValue(value)
		return value ~= "hidden"
	end
	Equal(addon:NormalizeMemberName("hidden"), nil)
	Equal(addon:NormalizeMemberName("  Friend-Other Realm  "), "Friend-OtherRealm")
	Equal(addon:NormalizeMemberName(""), nil)
	Equal(addon:NormalizeMemberName(nil), nil)
	addon.API.UnitFullName = function()
		return "Friend", "hidden"
	end
	Equal(addon:GetPlayerFullName(), nil)
end)

QuestTogether:RegisterTest("ping metadata keeps class and realm secondary return values", function()
	local addon = NewCommsFixture()
	addon.API.UnitFullName = function()
		return "Friend", "Other Realm"
	end
	local response = addon:GetPlayerPingMetadata()
	Equal(response.classFile, "MAGE")
	Equal(response.realmName, "Other Realm")
end)

QuestTogether:RegisterTest("quest comparison deduplicates entries for the entire request", function()
	local a = NewCommsFixture()
	a.pendingQuestCompareRequests.test = { targetName = "Friend-Realm" }
	local row = { questId = 12345, questTitle = "Quest" }
	local response = { requestId = "test", snapshotId = "snapshot", count = 2, entries = { row, row } }
	Equal(a:HandleQuestCompareResponse(response, "Friend-Realm"), false)
	Equal(#a.printed, 0)
	response.entries = { row }
	response.count = 1
	assert(a:HandleQuestCompareResponse(response, "Friend-Realm"))
	Equal(a:HandleQuestCompareResponse(response, "Friend-Realm"), false)
	Equal(#a.printed, 2)
end)

QuestTogether:RegisterTest("quest comparison never exposes rows from an incomplete atomic object", function()
	local a = NewCommsFixture()
	a.pendingQuestCompareRequests.test = { targetName = "Friend-Realm" }
	local response = {
		requestId = "test",
		snapshotId = "snapshot",
		count = 2,
		entries = {
			{ questId = 100, questTitle = "First" },
		},
	}
	Equal(a:HandleQuestCompareResponse(response, "Friend-Realm"), false)
	Equal(#a.printed, 0)
	response.entries[2] = { questId = 200, questTitle = "Second" }
	assert(a:HandleQuestCompareResponse(response, "Friend-Realm"))
	Equal(a.pendingQuestCompareRequests.test, nil)
	Equal(a.printed[3], "done:2")
end)

QuestTogether:RegisterTest("ping responses deduplicate each sender for entire request", function()
	local addon = NewCommsFixture()
	addon.pendingPingRequests.test = { responders = {}, responderCount = 0, remoteReplies = 0, startedAt = addon.now }
	local response = { requestId = "test", senderName = "Friend-Realm" }
	Equal(addon:HandlePingResponse(response), true)
	addon.now = 105
	Equal(addon:HandlePingResponse(response), false)
	Equal(addon:HandlePingResponse({ requestId = "test", senderName = "Friend-OtherRealm" }), true)
	Equal(#addon.printed, 2)
end)

QuestTogether:RegisterTest("stale quest compare timeout cannot clear a replacement request", function()
	local a = NewCommsFixture()
	assert(a:RequestQuestCompare("Friend-Realm"))
	local id = next(a.pendingQuestCompareRequests)
	local replacement = { targetName = "Friend-Realm" }
	a.pendingQuestCompareRequests[id] = replacement
	a.now = a.now + 181
	a:UpdateCommunicationRuntime()
	Equal(a.pendingQuestCompareRequests[id], replacement)
	Equal(#a.printed, 0)
end)

QuestTogether:RegisterTest("incomplete quest comparison logs timeout without chat or completion", function()
	local a = NewCommsFixture()
	local warning
	function a:RecordDiagnosticWarning(_, message) warning = message end
	assert(a:RequestQuestCompare("Friend-Realm"))
	local id = next(a.pendingQuestCompareRequests)
	Equal(
		a:HandleQuestCompareResponse({
			requestId = id,
			snapshotId = "snapshot",
			count = 2,
			entries = { { questId = 100, questTitle = "First" } },
		}, "Friend-Realm"),
		false
	)
	a.now = a.now + 181
	a:UpdateCommunicationRuntime()
	Equal(a.pendingQuestCompareRequests[id], nil)
	Equal(#a.printed, 0)
	Equal(warning, "Quest comparison timed out (0 quests received).")
end)

QuestTogether:RegisterTest("leaving comm channel clears outstanding response and replay state", function()
	local addon = NewCommsFixture()
	addon.pendingPingRequests.test = true
	addon.pendingQuestCompareRequests.test = {}
	addon.recentCommMessageSignatures.test = 100
	addon:LeaveAnnouncementChannel()
	Equal(next(addon.pendingPingRequests), nil)
	Equal(next(addon.pendingQuestCompareRequests), nil)
	Equal(next(addon.recentCommMessageSignatures), nil)
end)

QuestTogether:RegisterTest("incoming claimed identity cannot impersonate another player", function()
	local a = NewCommsFixture()
	local seen
	function a:HandleAnnouncementEvent(row)
		seen = row.senderName
	end
	local event = Event()
	event.senderName = "Spoofed-Realm"
	a:OnCommReceived(a.commPrefix, WireEvent(a, "ANN", event), "WHISPER", "Friend-Realm", 7, a.announcementChannelName)
	Equal(seen, nil)
	event.senderName = "Friend-Realm"
	a:OnCommReceived(a.commPrefix, WireEvent(a, "ANN", event), "WHISPER", "Friend-Realm", 7, a.announcementChannelName)
	Equal(seen, "Friend-Realm")
end)

QuestTogether:RegisterTest("disabled comm receiver does not dispatch announcements", function()
	local addon = NewCommsFixture()
	local count = 0
	function addon:HandleAnnouncementEvent()
		count = count + 1
	end
	local function Receive()
		return addon:OnCommReceived(
			addon.commPrefix,
			WireEvent(addon, "ANN", Event()),
			"WHISPER",
			"Friend-Realm",
			7,
			addon.announcementChannelName
		)
	end
	addon.isEnabled = false
	Equal(Receive(), false)
	Equal(count, 0)
	addon.isEnabled = true
	Equal(Receive(), true)
	Equal(count, 1)
end)

QuestTogether:RegisterTest("quest compare done rejects invalid or fractional counts", function()
	local addon = NewCommsFixture()
	for _, count in ipairs({ "bad", -1, 1.5 }) do
		addon.pendingQuestCompareRequests.test = { targetName = "Friend-Realm" }
		Equal(
			addon:HandleQuestCompareResponse(
				{ requestId = "test", snapshotId = "snapshot", count = count, entries = {} },
				"Friend-Realm"
			),
			false
		)
	end
end)

local function NewLevelUpFixture()
	local addon = NewCommsFixture()
	addon.db = { profile = addon:DeepCopy(addon.DEFAULTS.profile) }
	addon.suppressLocalAnnouncementDisplayDuringTests = false
	addon.emotes = {}
	addon.API.Random = function()
		return 1
	end
	addon.API.DoEmote = function(token, target)
		addon.emotes[#addon.emotes + 1] = { token = token, target = target }
	end
	addon.API.CanTargetUnitForEmote = function(unit)
		return unit == "target" or unit == "nameplate1"
	end
	addon.API.UnitExists = function(unit)
		return unit == "player" or unit == "target" or unit == "nameplate1"
	end
	addon.API.UnitIsPlayer = function()
		return true
	end
	addon.API.UnitGUID = function(unit)
		return unit == "player" and "Player-self" or "Player-1-ABC"
	end
	addon.API.UnitFullName = function(unit)
		return unit == "player" and "MyPlayer" or "Friend", "Realm"
	end
	addon.API.UnitName = function(unit)
		return unit == "player" and "MyPlayer" or "Friend"
	end
	function addon:IsRuntimeRestricted()
		return false
	end
	function addon:IsRuntimeRestrictionTypeActive()
		return false
	end
	function addon:FindVisiblePlayerNameplateForSender()
		return nil
	end
	function addon:FindNearbyPlayerUnitTokenForSender()
		return "target"
	end
	function addon:IsAnnouncementSenderNearbyByLocation()
		return false
	end
	function addon:ShowAnnouncementBubbleOnUnitNameplate()
		error("level-up should only play an emote")
	end
	function addon:ShowAnnouncementBubbleOnNameplate()
		error("level-up should only play an emote")
	end
	return addon
end

local function LevelUpEvent()
	local event = Event("Level 20")
	event.eventType = "PLAYER_LEVEL_UP"
	event.questId = ""
	event.emoteToken = "cheer"
	return event
end

local function NewRemoteCelebrationFixture()
	local addon = NewLevelUpFixture()
	addon.db.profile.showChatBubbles = false
	addon.db.profile.showChatLogs = false
	addon.db.profile.showProgressFor = "party_nearby"
	addon.API.UnitFullName = function(unit)
		return unit == "player" and "MyPlayer" or "Friend", "Realm"
	end
	addon.API.UnitName = function(unit)
		return unit == "player" and "MyPlayer" or "Friend"
	end
	addon.API.UnitExists = function(unit)
		return unit == "player" or unit == "target"
	end
	addon.API.UnitIsPlayer = function()
		return true
	end
	addon.API.UnitGUID = function(unit)
		return unit == "player" and "Player-self" or "Player-friend"
	end
	addon.API.IsMounted = function()
		return false
	end
	addon.API.GetFaction = function()
		return "Neutral"
	end
	addon.FindVisiblePlayerNameplateForSender = nil
	addon.FindNearbyPlayerUnitTokenForSender = nil
	addon.ForEachVisibleNamePlate = function() end
	return addon
end

local function ReceiveCelebration(addon, eventType, token, sender)
	local event = Event("Quest Completed: Wolves")
	event.eventType = eventType
	event.senderGUID = "Player-friend"
	event.emoteToken = token
	local command = eventType == "PLAYER_LEVEL_UP" and "LVL" or "ANN"
	local wire = WireEvent(addon, command, event)
	Equal(#wire <= 255, true)
	addon:OnCommReceived(addon.commPrefix, wire, "WHISPER", sender or "Friend-Realm", 7, addon.announcementChannelName)
end

QuestTogether:RegisterTest("nearby emotes mirror allowed tokens and reroll excluded tokens only for their occasion", function()
	for _, kind in ipairs({ "QUEST_COMPLETED", "PLAYER_LEVEL_UP" }) do
		for _, token in ipairs({ "roar", "smile", "rude" }) do
			local addon = NewRemoteCelebrationFixture()
			addon.db.profile.emoteExclusions = {
				emoteOnNearbyPlayerQuestCompletion = { roar = true, thank = true },
				emoteOnNearbyPlayerLevelUp = { roar = true },
			}
			ReceiveCelebration(addon, kind, token)
			if token == "rude" then Equal(#addon.emotes, 0)
			else
				Equal(#addon.emotes, 1)
				Equal(addon.emotes[1].token, token == "smile" and token or kind == "PLAYER_LEVEL_UP" and "thank" or "bow")
			end
		end
		local addon = NewRemoteCelebrationFixture()
		local excluded = {}
		for _, token in ipairs(addon.FriendlyEmotes.GetTokens()) do excluded[token] = true end
		addon.db.profile.emoteExclusions = {
			emoteOnNearbyPlayerLevelUp = excluded, emoteOnNearbyPlayerQuestCompletion = excluded,
		}
		ReceiveCelebration(addon, kind, "chicken")
		Equal(#addon.emotes, 0)
	end
end)

QuestTogether:RegisterTest("local emote lists are independent and an empty list still publishes", function()
	local addon = NewLevelUpFixture()
	local blocked = {}
	for _, token in ipairs(addon.FriendlyEmotes.GetTokens()) do blocked[token] = true end
	addon.db.profile.emoteExclusions = { emoteOnLevelUp = blocked, emoteOnQuestCompletion = { thank = true } }
	Equal(addon:PickRandomCompletionEmote(), "bow")
	Equal(addon:PLAYER_LEVEL_UP("PLAYER_LEVEL_UP", 20), true)
	Equal(#addon.emotes, 0)
	Equal(#addon.wire, 1)
	local event = ReadRecord(addon, addon.wire[1][2])
	Equal(addon.FriendlyEmotes.Contains(event.emoteToken), true)
	blocked.salute = nil
	addon:PLAYER_LEVEL_UP("PLAYER_LEVEL_UP", 21)
	Equal(#addon.emotes, 1)
	Equal(addon.emotes[1].token, "salute")
end)

QuestTogether:RegisterTest("received celebrations reject unsupported and malformed emote tokens", function()
	for _, eventType in ipairs({ "QUEST_COMPLETED", "PLAYER_LEVEL_UP" }) do
		for _, token in ipairs({
			"rude",
			"not-an-emote",
			"cheer rude",
			"cheer\nrude",
			"|Hplayer:Friend|hcheer|h",
			"123",
			"true",
			"",
		}) do
			local addon = NewRemoteCelebrationFixture()
			ReceiveCelebration(addon, eventType, token)
			Equal(addon:GetCommsDiagnostics().acceptedAnnouncements, 1)
			Equal(#addon.emotes, 0)
		end
	end
end)

QuestTogether:RegisterTest("nearby reactions require opt-in even when the sender chose an optional emote", function()
	for _, kind in ipairs({ "QUEST_COMPLETED", "WORLD_QUEST_COMPLETED", "BONUS_OBJECTIVE_COMPLETED", "PLAYER_LEVEL_UP" }) do
		for _, token in ipairs({ "chicken", "roar", "sexy", "smirk" }) do
			local addon = NewRemoteCelebrationFixture()
			addon.db.profile.emoteExclusions = { autoThankBuffs = { [token] = false } }
			ReceiveCelebration(addon, kind, token)
			Equal(#addon.emotes, 1)
			Equal(addon.emotes[1].token, "thank")
		end
	end
end)

QuestTogether:RegisterTest("received celebrations canonicalize every approved local emote", function()
	for _, eventType in ipairs({ "QUEST_COMPLETED", "PLAYER_LEVEL_UP" }) do
		for _, token in ipairs(QuestTogether.FriendlyEmotes.GetTokens()) do
			local addon = NewRemoteCelebrationFixture()
			local key = eventType == "PLAYER_LEVEL_UP" and "emoteOnNearbyPlayerLevelUp" or "emoteOnNearbyPlayerQuestCompletion"
			addon.db.profile.emoteExclusions[key] = { [token] = false }
			ReceiveCelebration(addon, eventType, " \t" .. string.upper(token) .. " \n")
			Equal(#addon.emotes, 1)
			Equal(addon.emotes[1].token, token)
			Equal(addon.emotes[1].target, "target")
		end
	end
end)

QuestTogether:RegisterTest(
	"received out-of-list special celebrations are rejected regardless of mount or faction",
	function()
		for _, eventType in ipairs({
			"QUEST_COMPLETED",
			"WORLD_QUEST_COMPLETED",
			"BONUS_OBJECTIVE_COMPLETED",
			"PLAYER_LEVEL_UP",
		}) do
			for _, token in ipairs({ " MOUNTSPECIAL ", " FORTHEHORDE ", " FORTHEALLIANCE " }) do
				for _, faction in ipairs({ "Alliance", "Horde", "Neutral" }) do
					local addon = NewRemoteCelebrationFixture()
					addon.API.IsMounted = function()
						return true
					end
					addon.API.GetFaction = function()
						return faction
					end
					ReceiveCelebration(addon, eventType, token)
					Equal(addon:GetCommsDiagnostics().acceptedAnnouncements, 1)
					Equal(#addon.emotes, 0)
				end
			end
		end
	end
)

QuestTogether:RegisterTest("received celebration validation retains identity scope and option checks", function()
	for _, eventType in ipairs({ "QUEST_COMPLETED", "PLAYER_LEVEL_UP" }) do
		for _, blockedBy in ipairs({ "option", "scope", "ignored", "self", "identity" }) do
			local addon = NewRemoteCelebrationFixture()
			if blockedBy == "option" then
				local option = eventType == "PLAYER_LEVEL_UP" and "emoteOnNearbyPlayerLevelUp"
					or "emoteOnNearbyPlayerQuestCompletion"
				addon.db.profile[option] = false
			elseif blockedBy == "scope" then
				addon.db.profile.showProgressFor = "party_only"
			elseif blockedBy == "ignored" then
				addon.IsIgnoredPlayerName = function()
					return true
				end
			end
			local sender = blockedBy == "self" and "MyPlayer-Realm"
				or (blockedBy == "identity" and "Other-Realm" or "Friend-Realm")
			ReceiveCelebration(addon, eventType, "CHEER", sender)
			Equal(#addon.emotes, 0)
		end
	end
end)

QuestTogether:RegisterTest(
	"remote celebration validation never stringifies inaccessible or non-string tokens",
	function()
		local addon = NewRemoteCelebrationFixture()
		local inaccessible = setmetatable({}, {
			__tostring = function()
				error("inaccessible token stringified")
			end,
		})
		local accessible = setmetatable({}, {
			__tostring = function()
				error("non-string token stringified")
			end,
		})
		addon.CanAccessValue = function(_, value)
			return value ~= inaccessible
		end
		for _, token in ipairs({ inaccessible, accessible, 123, true, false }) do
			Equal(addon:GetSafeRemoteCompletionEmote(token), nil)
		end
		Equal(addon:GetSafeRemoteCompletionEmote(nil), nil)
	end
)

QuestTogether:RegisterTest("remote celebrations cannot expand their shipped list through runtime mutation", function()
	local unexpectedCalls = 0
	local addon = NewRemoteCelebrationFixture()
	local copy = addon.FriendlyEmotes.GetTokens()
	local rejected = { "rude", "mountspecial", "forthealliance", "forthehorde", "strut", "magnificent", "golfclap", "huzzah", "impressed" }
	for i, token in ipairs(rejected) do copy[i] = token end
	addon.API.Random = function()
		unexpectedCalls = unexpectedCalls + 1
		error("unsupported incoming emotes must not pick a substitute")
	end
	for _, token in ipairs(rejected) do
		Equal(addon:GetSafeRemoteCompletionEmote(token), nil)
	end
	Equal(#addon.emotes, 0)
	Equal(addon:GetSafeRemoteCompletionEmote("cheer"), "cheer")
	Equal(unexpectedCalls, 0)
end)

QuestTogether:RegisterTest("remote rejected celebrations never query mount or faction or choose a fallback", function()
	local unexpectedCalls = 0
	local addon = NewRemoteCelebrationFixture()
	addon.API.IsMounted = function()
		unexpectedCalls = unexpectedCalls + 1
		error("mount state is irrelevant")
	end
	addon.API.GetFaction = function()
		unexpectedCalls = unexpectedCalls + 1
		error("faction is irrelevant")
	end
	addon.API.Random = function()
		unexpectedCalls = unexpectedCalls + 1
		error("no replacement emote")
	end
	for _, token in ipairs({ "mountspecial", "forthealliance", "forthehorde", "rude" }) do
		Equal(addon:GetSafeRemoteCompletionEmote(token), nil)
	end
	Equal(unexpectedCalls, 0)
end)

QuestTogether:RegisterTest("level-up sends one shared emote token on party and nearby routes", function()
	local addon = NewLevelUpFixture()
	addon.db.profile.emoteOnQuestCompletion = false
	addon.API.IsInParty = function()
		return true
	end
	Equal(addon:PLAYER_LEVEL_UP("PLAYER_LEVEL_UP", 20), true)
	Equal(#addon.wire, 2)
	Equal(addon.wire[1][3], "PARTY")
	Equal(addon.wire[2][3], "MESH")
	Equal(addon.wire[1][2], addon.wire[2][2])
	local event, command = ReadRecord(addon, addon.wire[1][2])
	Equal(command, "LVL")

	Equal(event.eventType, "PLAYER_LEVEL_UP")
	Equal(event.text, "Level 20")
	Equal(event.questId, "")
	Equal(#addon.emotes, 1)
	Equal(addon.emotes[1].token, event.emoteToken)
	Equal(addon.emotes[1].target, "MyPlayer")
	Equal(#addon.printed, 0)
end)

QuestTogether:RegisterTest("local level-up toggle and test suppression still publish to peers", function()
	for _, suppressTests in ipairs({ false, true }) do
		local addon = NewLevelUpFixture()
		addon.db.profile.emoteOnLevelUp = suppressTests
		addon.suppressLocalAnnouncementDisplayDuringTests = suppressTests
		Equal(addon:PLAYER_LEVEL_UP("PLAYER_LEVEL_UP", 20), true)
		Equal(#addon.wire, 1)
		Equal(#addon.emotes, 0)
	end
end)

QuestTogether:RegisterTest("disabled addon and invalid level-up payloads cannot celebrate or publish", function()
	local addon = NewLevelUpFixture()
	-- Forever traps division by zero, so constructing NaN here aborts the fixture
	-- before the handler runs. NaN coverage belongs to the offline contracts.
	for _, level in ipairs({ 0, -1, 1.5, false, {}, "invalid", math.huge }) do
		Equal(addon:PLAYER_LEVEL_UP("PLAYER_LEVEL_UP", level), false)
	end
	Equal(addon:PLAYER_LEVEL_UP("PLAYER_LEVEL_UP", nil), false)
	addon.CanAccessValue = function()
		return false
	end
	Equal(addon:PLAYER_LEVEL_UP("PLAYER_LEVEL_UP", 20), false)
	addon.CanAccessValue = nil
	addon.isEnabled = false
	Equal(addon:PLAYER_LEVEL_UP("PLAYER_LEVEL_UP", 20), false)
	Equal(#addon.emotes, 0)
	Equal(#addon.wire, 0)
end)

QuestTogether:RegisterTest("remote level-up obeys its own toggle independently of quest and chat options", function()
	for _, enabled in ipairs({ false, true }) do
		local addon = NewLevelUpFixture()
		addon.db.profile.emoteOnNearbyPlayerLevelUp = enabled
		addon.db.profile.emoteOnNearbyPlayerQuestCompletion = not enabled
		addon.db.profile.emoteOnLevelUp = false
		addon.db.profile.showChatLogs = false
		addon.db.profile.showChatBubbles = false
		Equal(addon:HandleAnnouncementEvent(LevelUpEvent(), false), true)
		Equal(#addon.emotes, enabled and 1 or 0)
		if enabled then
			Equal(addon.emotes[1].token, "cheer")
			Equal(addon.emotes[1].target, "target")
		end
	end
end)

QuestTogether:RegisterTest("level-up reactions require proximity and obey party-only scope", function()
	local addon = NewLevelUpFixture()
	addon.db.profile.showProgressFor = "party_only"
	addon:HandleAnnouncementEvent(LevelUpEvent(), false)
	Equal(#addon.emotes, 0)
	addon.partyMembers["Friend-Realm"] = { fullName = "Friend-Realm", classFile = "MAGE" }
	addon:HandleAnnouncementEvent(LevelUpEvent(), false)
	Equal(#addon.emotes, 1)
	addon.FindNearbyPlayerUnitTokenForSender = function()
		return nil
	end
	addon:HandleAnnouncementEvent(LevelUpEvent(), false)
	Equal(#addon.emotes, 1)
	addon.db.profile.showProgressFor = "party_nearby"
	addon.partyMembers = {}
	addon.db.profile.devLogAllAnnouncements = true
	addon:HandleAnnouncementEvent(LevelUpEvent(), false)
	Equal(#addon.emotes, 1)
	addon.IsAnnouncementSenderNearbyByLocation = function()
		return true
	end
	addon:HandleAnnouncementEvent(LevelUpEvent(), false)
	Equal(#addon.emotes, 1) -- Coordinates cannot establish visibility in this layer.
	addon.FindVisiblePlayerNameplateForSender = function()
		return {
			GetUnit = function()
				return "nameplate1"
			end,
		}
	end
	addon:HandleAnnouncementEvent(LevelUpEvent(), false)
	Equal(#addon.emotes, 2)
	Equal(addon.emotes[2].target, "nameplate1")
	Equal(#addon.printed, 0)
end)

QuestTogether:RegisterTest(
	"level-up wire uses transport identity and suppresses duplicates self and ignored senders",
	function()
		local addon = NewLevelUpFixture()
		addon.FindNearbyPlayerUnitTokenForSender = function(_, _, senderName)
			Equal(senderName, "Friend-Realm")
			return "target"
		end
		local event = LevelUpEvent()
		event.senderName = "Friend-Realm"
		addon.partyMembers["Friend-Realm"] = {}
		local wire = WireEvent(addon, "LVL", event)
		addon:OnCommReceived(addon.commPrefix, wire, "PARTY", "Friend-Realm")
		addon:OnCommReceived(addon.commPrefix, wire, "WHISPER", "Friend-Realm", 7, addon.announcementChannelName)
		Equal(#addon.emotes, 1)
		Equal(#addon.printed, 0)
		addon:OnCommReceived(addon.commPrefix, wire, "PARTY", "MyPlayer-Realm")
		addon.IsIgnoredPlayerName = function()
			return true
		end
		addon:OnCommReceived(addon.commPrefix, wire, "PARTY", "Ignored-Realm")
		Equal(#addon.emotes, 1)
	end
)

QuestTogether:RegisterTest(
	"remote celebrations require a current visible matching unit even with dev logging",
	function()
		for _, eventType in ipairs({
			"QUEST_COMPLETED",
			"WORLD_QUEST_COMPLETED",
			"BONUS_OBJECTIVE_COMPLETED",
			"PLAYER_LEVEL_UP",
		}) do
			for _, failure in ipairs({
				"coordinates",
				"other layer",
				"gone",
				"recycled GUID",
				"wrong name",
				"not player",
				"chat restricted",
				"unknown",
				"error",
			}) do
				local addon = NewRemoteCelebrationFixture()
				addon.db.profile.showChatLogs = true
				addon.db.profile.devLogAllAnnouncements = true
				addon.IsAnnouncementSenderNearbyByLocation = function()
					return true
				end
				if failure == "coordinates" then
					addon.FindNearbyPlayerUnitTokenForSender = function()
						return nil
					end
				elseif failure == "other layer" then
					addon.API.CanTargetUnitForEmote = function()
						return false
					end
				elseif failure == "gone" then
					addon.FindNearbyPlayerUnitTokenForSender = function()
						return "target"
					end
					addon.API.UnitExists = function()
						return false
					end
				elseif failure == "recycled GUID" then
					addon.FindNearbyPlayerUnitTokenForSender = function()
						return "target"
					end
					addon.API.UnitGUID = function()
						return "Player-other"
					end
				elseif failure == "wrong name" then
					addon.FindNearbyPlayerUnitTokenForSender = function()
						return "target"
					end
					addon.API.UnitFullName = function()
						return "SomeoneElse", "Realm"
					end
				elseif failure == "not player" then
					addon.FindNearbyPlayerUnitTokenForSender = function()
						return "target"
					end
					addon.API.UnitIsPlayer = function()
						return false
					end
				elseif failure == "restricted" then
					addon.IsRuntimeRestricted = function()
						return true
					end
				elseif failure == "chat restricted" then
					addon.IsRuntimeRestrictionTypeActive = function(_, kind)
						return kind == "chat"
					end
				elseif failure == "unknown" then
					local inaccessible = {}
					addon.CanAccessValue = function(_, value)
						return value ~= inaccessible
					end
					addon.API.CanTargetUnitForEmote = function()
						return inaccessible
					end
				elseif failure == "error" then
					addon.API.CanTargetUnitForEmote = function()
						error("unit unavailable")
					end
				end
				ReceiveCelebration(addon, eventType, "cheer")
				Equal(#addon.emotes, 0)
				if eventType ~= "PLAYER_LEVEL_UP" then
					Equal(#addon.printed, 1)
				end
				Equal(#addon.delayed, 0) -- Never defer a reaction until someone becomes visible.
			end
		end
	end
)

QuestTogether:RegisterTest("remote plate celebrations handle recycled forbidden and unreadable plate units", function()
	for _, failure in ipairs({ "valid", "recycled", "forbidden", "getter error", "unreadable" }) do
		local addon = NewRemoteCelebrationFixture()
		local inaccessible = {}
		addon.CanAccessValue = function(_, value)
			return value ~= inaccessible
		end
		addon.API.UnitExists = function(unit)
			return unit == "nameplate1"
		end
		addon.API.UnitGUID = function()
			return failure == "recycled" and "Player-other" or "Player-friend"
		end
		local plate = {
			IsForbidden = function()
				return failure == "forbidden"
			end,
			GetUnit = function()
				if failure == "forbidden" or failure == "getter error" then
					error("do not read plate")
				end
				return failure == "unreadable" and inaccessible or "nameplate1"
			end,
		}
		addon.FindVisiblePlayerNameplateForSender = function()
			return plate
		end
		ReceiveCelebration(addon, "QUEST_COMPLETED", "cheer")
		Equal(#addon.emotes, failure == "valid" and 1 or 0)
	end
end)

QuestTogether:RegisterTest("self celebrations do not require remote target visibility", function()
	local unexpectedCalls = 0
	local addon = NewLevelUpFixture()
	addon.API.CanTargetUnitForEmote = function()
		unexpectedCalls = unexpectedCalls + 1
		error("self emotes must not use remote targeting")
	end
	addon.API.UnitExists = function()
		return false
	end
	Equal(addon:PlayLocalCompletionEmote("cheer"), true)
	Equal(addon:PlayLocalCelebrationEmote("applaud", "emoteOnLevelUp"), true)
	Equal(#addon.emotes, 2)
	Equal(addon.emotes[1].target, "MyPlayer")
	Equal(addon.emotes[2].target, "MyPlayer")
	Equal(unexpectedCalls, 0)
end)

QuestTogether:RegisterTest("level-up wire rejects other event types", function()
	local addon = NewLevelUpFixture()
	local accepted = 0
	function addon:HandleAnnouncementEvent()
		accepted = accepted + 1
	end
	local event = LevelUpEvent()
	event.eventType = "QUEST_COMPLETED"
	local function Receive()
		return addon:OnCommReceived(
			addon.commPrefix,
			WireEvent(addon, "LVL", event),
			"WHISPER",
			"Friend-Realm",
			7,
			addon.announcementChannelName
		)
	end
	Equal(Receive(), false)
	Equal(accepted, 0)
	event.eventType = "PLAYER_LEVEL_UP"
	Equal(Receive(), true)
	Equal(accepted, 1)
end)

QuestTogether:RegisterTest("length prefixed text preserves delimiters and UTF8 and rejects NUL", function()
	local a = NewCommsFixture()
	local text = "Дорн, 100% | test\n"
	local decoded = assert(a:DecodeCommRecord("ANN", assert(a:EncodeCommRecord("ANN", Event(text)))))
	Equal(decoded.text, text)
	Equal(a:EncodeCommRecord("ANN", Event(text .. string.char(0))), nil)
	Equal(a:DecodeCommRecord("ANN", "1,QUEST_PROGRESS,old"), nil)
end)

local function InstallResponseClock(addon)
	addon.delayed, addon.responses = {}, {}
	function addon:Respond(operation, record, routes, options)
		options = options or {}
		if options.isCurrent and not options.isCurrent() then
			return false, "cancelled"
		end
		if self.sendFails then
			return false, "capacity"
		end
		self.fixtureResponseSequence = (self.fixtureResponseSequence or 0) + 1
		local frames = assert(self:BuildCommFrames(operation, record, {
			session = "100-1234",
			messageId = tostring(self.fixtureResponseSequence),
			requestId = record.requestId,
			stamp = 1800000000,
		}))
		local copied = assert(self:CopyCommRecord(operation, record))
		self.responses[#self.responses + 1] = { operation = operation, record = copied, options = options }
		self.wire[#self.wire + 1] = {
			self.commPrefix, frames, routes[1].distribution, routes[1].target, recipient = routes[1].recipient,
		}
		if options.onComplete and not self.holdAcceptance then
			options.onComplete(true, "accepted")
		end
		return true
	end
end
local function RunResponseTimer(addon)
	addon.now = addon.now + 1
	addon:ProgressQuestCompareResponses(addon.now)
	return next(addon.questCompareResponseCache or {}) ~= nil
end
local function ReceiveComparison(addon, id, extra)
	local data = extra or {}
	data.requestId = id
	data.requesterName = data.requesterName or "Friend-Realm"
	data.targetName = "MyPlayer-Realm"
	return addon:HandleQuestCompareRequest(data)
end
local function ResponseCount(addon)
	local count = 0
	for _ in pairs(addon.questCompareResponseCache or {}) do
		count = count + 1
	end
	return count
end
local function ComparisonNetwork(count)
	local net = QuestTogether:CreateTestNetwork({ fps = 30, latency = 0.03 })
	local receiver = net:AddPeer("Viewer-Realm", { group = "party" })
	local sender = net:AddPeer("Responder-Realm", { group = "party" })
	function sender:BuildQuestCompareEntries()
		local rows = {}
		for index = 1, count do
			rows[index] = { questId = index, questTitle = "Quest " .. index, isComplete = false, isPushable = true }
		end
		return rows
	end
	for _, peer in ipairs({ receiver, sender }) do
		peer:InitializeCommunications()
		peer.OnCommReceived = peer.ReceiveCommunication
		local frame = net:CreateFrame(peer)
		frame:SetScript("OnUpdate", function()
			peer:UpdateCommunicationRuntime()
		end)
	end
	local result = { entries = {}, completed = 0 }
	local function Request()
		result.entries = {}
		local ok, id = receiver:RequestQuestCompare(sender.name, {
			routes = receiver:GetQuestCompareRoutes(sender.name, true),
			onEntry = function(row)
				result.entries[#result.entries + 1] = row
			end,
			onDone = function()
				result.completed = result.completed + 1
				result.at = net.now
			end,
			onTimeout = function()
				result.timeout = true
			end,
		})
		assert(ok)
		result.id = id
		return id
	end
	return net, sender, receiver, result, Request
end

local function SetComparisonEntries(addon, count)
	function addon:BuildQuestCompareEntries()
		local entries = {}
		for index = 1, count do
			entries[index] = { questId = tostring(index), questTitle = "Quest " .. index, isComplete = false }
		end
		return entries
	end
end

QuestTogether:RegisterTest("existing channels install filters once and avoid per-packet chat cleanup", function()
	local a = NewCommsFixture()
	local filters, cleanups = 0, 0
	a.announcementChannelChatFiltersRegistered = false
	a.API.AddMessageEventFilter = function()
		filters = filters + 1
	end
	function a:HideAnnouncementChannelFromChatWindows()
		cleanups = cleanups + 1
	end
	function a:IsRuntimeRestricted()
		return false
	end
	for _ = 1, 20 do
		assert(a:EnsureAnnouncementChannelJoined())
	end
	Equal(filters, 3)
	Equal(cleanups, 1)
	a.channelID = 9
	assert(a:EnsureAnnouncementChannelJoined())
	Equal(cleanups, 2)
end)

QuestTogether:RegisterTest("local publication samples one event for wire party chat and local presentation", function()
	local a = NewCommsFixture()
	local builds = 0
	function a:BuildLocalAnnouncementEvent()
		builds = builds + 1
		return { eventType = "QUEST_PROGRESS", senderName = "Me-Realm", text = "sample " .. builds }
	end
	function a:SendAnnouncementWireEvent(event)
		self.sentEvent = event
		return true
	end
	function a:AnnounceToNonQTParty(event)
		self.partyEvent = event
	end
	function a:HandleAnnouncementEvent(event)
		self.localEvent = event
	end
	a.suppressLocalAnnouncementDisplayDuringTests = false
	assert(a:PublishAnnouncementEvent("QUEST_PROGRESS", "Progress"))
	Equal(builds, 1)
	Equal(a.sentEvent, a.partyEvent)
	Equal(a.sentEvent, a.localEvent)
end)

QuestTogether:RegisterTest("inbound size admission and frame decoding reject oversized and NUL packets", function()
	local a = NewCommsFixture()
	local decoded, handled = 0, 0
	local decode = a.DecodeCommFrame
	function a:DecodeCommFrame(...)
		decoded = decoded + 1
		return decode(self, ...)
	end
	function a:HandleAnnouncementEvent()
		handled = handled + 1
	end
	local wire = WireEvent(a, "ANN", Event())[1]
	local function Receive(packet)
		return a:OnCommReceived(a.commPrefix, packet, "WHISPER", "Friend-Realm", 7, a.announcementChannelName)
	end
	Equal(Receive(wire .. string.rep("x", 256 - #wire)), false)
	Equal(decoded, 0)
	Equal(Receive(wire .. "\0"), false)
	Equal(decoded, 1)
	Equal(handled, 0)
	Equal(Receive(wire), true)
	Equal(decoded, 2)
	Equal(handled, 1)
end)

QuestTogether:RegisterTest("quest comparison paces and retries delivery before completing the real receiver", function()
	local net, sender, receiver, result, request = ComparisonNetwork(12)
	local attempts, throttled = 0, false
	net.sendRule = function(packet)
		if packet.sender == sender.name then
			attempts = attempts + 1
			if attempts == 2 then
				throttled = true
				return 3
			end
		end
		return 0
	end
	request()
	net:Advance(30)
	assert(throttled)
	Equal(result.completed, 1)
	Equal(#result.entries, 12)
	Equal(next(receiver.pendingQuestCompareRequests), nil)
end)

-- Full cryptographic vectors and long-running retry/capacity simulations run offline.
QuestTogether:RegisterTest("quest comparison retry exhaustion never advertises a partial result as complete", function()
	local net, sender, receiver, result, request = ComparisonNetwork(3)
	net.deliveryRule = function(packet, peer)
		if peer == receiver then
			return { drop = true }
		end
	end
	request()
	net:Advance(610)
	Equal(result.completed, 0)
	Equal(#result.entries, 0)
	assert(result.timeout)
	Equal(next(receiver.pendingQuestCompareRequests), nil)
end, { offline = true })

QuestTogether:RegisterTest("quest comparison response memory has job and packet bounds", function()
	local a = NewCommsFixture()
	InstallResponseClock(a)
	SetComparisonEntries(a, 1)
	a.holdAcceptance = true
	for i = 1, 16 do
		assert(ReceiveComparison(a, "request-" .. i))
	end
	Equal(ReceiveComparison(a, "overflow"), false)
	Equal(ResponseCount(a), 16)
	for _, response in ipairs(a.responses) do
		response.options.onComplete(true, "accepted")
	end
	Equal(ResponseCount(a), 0)
	assert(ReceiveComparison(a, "next"))
end)

QuestTogether:RegisterTest("oversized mandatory wire identity is rejected rather than truncated", function()
	local net, addon = QuietNetwork()
	local identity = string.rep("Длинное", 100) .. "-Realm"
	local event = Event("1/5 objectives")
	event.senderName = identity
	Equal(addon:SendAnnouncementWireEvent(event), false)
	Equal(addon:EncodeCommRecord("PONG", { requestId = "test", senderName = identity }), nil)
	net:Advance(2)
	Equal(#addon.sent, 0)
end)

-- Full cryptographic vectors and long-running retry/capacity simulations run offline.
QuestTogether:RegisterTest("completed comparisons release domain capacity for repeated empty-log refreshes", function()
	local net, sender, receiver, result, request = ComparisonNetwork(0)
	for i = 1, 20 do
		request()
		net:Advance(3)
		Equal(result.completed, i)
	end
	Equal(ResponseCount(sender), 0)
	Equal(#sender.commTransferState.outgoing, 0)
end, { offline = true })

QuestTogether:RegisterTest("queued group comparisons stop when requester leaves the roster", function()
	local net, sender, receiver, result, request = ComparisonNetwork(30)
	sender:GetTransportState().blockedUntil = sender.now + 10
	request()
	net:Advance(2)
	net:SetGroup(receiver, nil)
	net:Advance(12)
	Equal(result.completed, 0)
	Equal(#result.entries, 0)
	Equal(ResponseCount(sender), 0)
end)

QuestTogether:RegisterTest("group comparisons follow the party channel when the party becomes a raid", function()
	local net, sender, receiver, result, request = ComparisonNetwork(2)
	request()
	net:Advance(10)
	Equal(result.completed, 1)
	for _, peer in ipairs({ sender, receiver }) do
		assert(#peer.sent > 0)
		for _, packet in ipairs(peer.sent) do
			local frame = assert(peer:DecodeCommFrame(packet.wire))
			if frame.operation:match("^QC") or frame.operation == "FXEND" or frame.operation == "FXACK" then
				Equal(packet.route, "PARTY")
				Equal(packet.target, nil)
			end
		end
		peer.sent = {}
	end
	receiver.groupDistribution, sender.groupDistribution = "RAID", "RAID"
	request()
	net:Advance(10)
	Equal(result.completed, 2)
	for _, peer in ipairs({ sender, receiver }) do
		assert(#peer.sent > 0)
		for _, packet in ipairs(peer.sent) do
			local frame = assert(peer:DecodeCommFrame(packet.wire))
			if frame.operation:match("^QC") or frame.operation == "FXEND" or frame.operation == "FXACK" then
				Equal(packet.route, "RAID")
				Equal(packet.target, nil)
			end
		end
	end
end)

QuestTogether:RegisterTest("comparison snapshots wait for both quest count and every row before sending", function()
	local a = NewCommsFixture()
	InstallResponseClock(a)
	local phase = 0
	a.IsWorkBlocked = function()
		return false
	end
	a.API.GetNumQuestLogEntries = function()
		return phase > 0 and 2 or nil
	end
	a.API.GetQuestLogInfo = function(i)
		if i == 2 and phase < 2 then
			return
		end
		return { questID = i, title = "Quest " .. i }
	end
	a.GetQuestShareableStatusLabel = function()
		return "No"
	end
	assert(ReceiveComparison(a, "loading"))
	Equal(#a.wire, 0)
	phase = 1
	RunResponseTimer(a)
	Equal(#a.wire, 0)
	phase = 2
	RunResponseTimer(a)
	Equal(#a.responses, 1)
	Equal(a.responses[1].record.count, 2)
	Equal(#a.responses[1].record.entries, 2)
	Equal(ResponseCount(a), 0)
end)

QuestTogether:RegisterTest("missing comparison rows cannot become a certified partial quest log", function()
	local a = NewCommsFixture()
	InstallResponseClock(a)
	local missing = 0
	a.IsWorkBlocked = function()
		return false
	end
	a.API.GetNumQuestLogEntries = function()
		return 2
	end
	a.API.GetQuestLogInfo = function(i)
		if i == 2 then
			missing = missing + 1
			return
		end
		return { questID = 123, title = "Readable quest" }
	end
	a.GetQuestShareableStatusLabel = function()
		return "No"
	end
	assert(ReceiveComparison(a, "partial"))
	for _ = 1, 10 do
		RunResponseTimer(a)
	end
	Equal(missing, 5)
	Equal(#a.responses, 1)
	Equal(a.responses[1].operation, "ERROR")
end)

QuestTogether:RegisterTest("a readable empty quest log still completes a comparison", function()
	local a = NewCommsFixture()
	InstallResponseClock(a)
	a.IsWorkBlocked = function()
		return false
	end
	a.API.GetNumQuestLogEntries = function()
		return 0
	end
	assert(ReceiveComparison(a, "empty"))
	Equal(#a.responses, 1)
	Equal(a.responses[1].operation, "QCRS")
	Equal(a.responses[1].record.count, 0)
end)

QuestTogether:RegisterTest("comparison snapshots defer restricted reads and reject changing counts", function()
	local addon = NewCommsFixture()
	local blocked, reads = true, 0
	addon.IsWorkBlocked = function()
		return blocked
	end
	addon.API.GetNumQuestLogEntries = function()
		reads = reads + 1
		return reads == 1 and 0 or 1
	end
	Equal(addon:BuildQuestCompareEntries(), nil)
	Equal(reads, 0)
	blocked = false
	Equal(addon:BuildQuestCompareEntries(), nil)
	Equal(reads, 2)
end)

QuestTogether:RegisterTest("self comparison reports an unavailable snapshot without claiming completion", function()
	local a = NewCommsFixture()
	a.IsWorkBlocked = function()
		return false
	end
	a.API.GetNumQuestLogEntries = function()
		return nil
	end
	Equal(a:RequestQuestCompare("MyPlayer-Realm"), false)
	Equal(#a.printed, 0)
end)

QuestTogether:RegisterTest(
	"comparison snapshots share known IDs through title gaps and skip hidden rows without IDs",
	function()
		for _, title in ipairs({ false, "  ", "inaccessible", "Loaded quest" }) do
			local a = NewCommsFixture()
			InstallResponseClock(a)
			a.IsWorkBlocked = function() return false end
			a.API.GetNumQuestLogEntries = function() return 2 end
			a.API.GetQuestLogInfo = function(i)
				if i == 2 then return { isHidden = true } end
				return { questID = 123, title = title or nil }
			end
			a.CanAccessValue = function(_, v) return v ~= "inaccessible" end
			a.GetQuestShareableStatusLabel = function() return "No" end
			assert(ReceiveComparison(a, "title"))
			Equal(#a.responses, 1)
			Equal(#a.responses[1].record.entries, 1)
			Equal(a.responses[1].record.entries[1].questTitle, title == "Loaded quest" and title or "Quest 123")
		end
	end
)

QuestTogether:RegisterTest("comparison snapshots can omit explicitly known header and hidden rows", function()
	local addon = NewCommsFixture()
	addon.IsWorkBlocked = function()
		return false
	end
	addon.API.GetNumQuestLogEntries = function()
		return 2
	end
	addon.API.GetQuestLogInfo = function(index)
		if index == 1 then
			return { isHeader = true }
		end
		return { questID = 123, isHidden = true }
	end
	local entries = addon:BuildQuestCompareEntries()
	Equal(type(entries), "table")
	Equal(#entries, 0)
end)

local function NewSnapshotComparisonFixture()
	local addon = NewCommsFixture()
	addon.API.IsInParty = function()
		return true
	end
	InstallResponseClock(addon)
	local clock = addon:CreateTestClock(100)
	addon.restrictions = {}
	addon.questReads = 0
	addon.API.GetTime = function()
		return clock:GetTime()
	end
	addon.API.Delay = function(seconds, callback)
		clock:After(seconds, callback)
	end
	addon.API.InCombatLockdown = function()
		return addon.restrictions.combat == true
	end
	addon.API.IsWorldMapVisible = function()
		return addon.restrictions.map == true
	end
	addon.IsRuntimeRestrictionTypeActive = function(_, restrictionType)
		return addon.restrictions[restrictionType] == true
	end
	addon.API.GetNumQuestLogEntries = function()
		Equal(addon:IsWorkBlocked("quest_snapshot_refresh"), false)
		addon.questReads = addon.questReads + 1
		if addon.snapshotUnavailable then
			return nil
		end
		return 1
	end
	addon.API.GetQuestLogInfo = function()
		Equal(addon:IsWorkBlocked("quest_snapshot_refresh"), false)
		return { questID = 123, title = "Readable quest", isComplete = false }
	end
	addon.GetTrackedQuestStatusState = function()
		return { isOnQuest = true }
	end
	addon.API.IsPushableQuest = function()
		return nil
	end
	addon.partyMembers["Friend-Realm"] = {}
	local advance = clock.Advance
	function clock:Advance(dt)
		advance(self, dt)
		addon.now = self:GetTime()
		addon:ProgressQuestCompareResponses(addon.now)
	end
	return addon, clock
end

local function ReceiveSnapshotComparisonRequest(addon, id)
	return ReceiveComparison(addon, id, { partyOnly = true })
end

QuestTogether:RegisterTest("comparison replies read fresh snapshots with the world map open", function()
	local a, clock = NewSnapshotComparisonFixture()
	a.API.IsWorldMapVisible = function() return true end
	assert(ReceiveSnapshotComparisonRequest(a, "visible-map"))
	clock:Advance(1)
	assert(a.questReads > 0)
	Equal(#a.responses, 1)
	Equal(a.responses[1].record.entries[1].questId, 123)
	Equal(ResponseCount(a), 0)
	-- Visibility is not a substitute for readable data or native permission.
	a:InvalidateQuestCompareSnapshot()
	a.snapshotUnavailable = true
	Equal(a:GetQuestCompareSnapshot(), nil)
	a.restrictions.map = true
	local reads = a.questReads
	Equal(a:GetQuestCompareSnapshot(), nil)
	Equal(a.questReads, reads)
end)

QuestTogether:RegisterTest("comparison replies continue during combat map and encounter restrictions", function()
	for _, restriction in ipairs({ "combat", "map", "encounter" }) do
		local a, clock = NewSnapshotComparisonFixture()
		a.restrictions[restriction] = true
		assert(ReceiveSnapshotComparisonRequest(a, restriction))
		for _ = 1, 12 do
			clock:Advance(1)
		end
		Equal(ResponseCount(a), 0)
		assert(a.questReads > 0)
		Equal(#a.responses, 1)
		a.restrictions[restriction] = nil
		clock:Advance(1)
		Equal(#a.responses, 1)
		Equal(a.responses[1].record.entries[1].questId, 123)
		Equal(ResponseCount(a), 0)
	end
end)

QuestTogether:RegisterTest("unavailable snapshots exhaust the bounded retry budget even during combat", function()
	local a, clock = NewSnapshotComparisonFixture()
	a.snapshotUnavailable = true
	ReceiveSnapshotComparisonRequest(a, "unavailable")
	clock:Advance(1)
	clock:Advance(1)
	Equal(a.questReads, 3)
	a.restrictions.combat = true
	for _ = 1, 12 do
		clock:Advance(1)
	end
	Equal(a.questReads, 5)
	a.restrictions.combat = nil
	clock:Advance(1)
	clock:Advance(1)
	Equal(a.questReads, 5)
	Equal(#a.responses, 1)
	Equal(a.responses[1].operation, "ERROR")
end)

QuestTogether:RegisterTest("parked comparison jobs still expire without reading or sending", function()
	local a, clock = NewSnapshotComparisonFixture()
	-- Hold preparation explicitly to exercise expiry/cancellation independently of UI state.
	local policy = a.IsWorkBlocked
	function a:IsWorkBlocked(kind)
		if kind == "quest_snapshot_refresh" then return self.restrictions.combat or self.restrictions.map end
		return policy(self, kind)
	end
	a.restrictions.map = true
	ReceiveSnapshotComparisonRequest(a, "expired")
	clock:Advance(179)
	Equal(ResponseCount(a), 1)
	clock:Advance(1)
	Equal(ResponseCount(a), 0)
	a.restrictions.map = nil
	clock:Advance(10)
	Equal(a.questReads, 0)
	Equal(#a.wire, 0)
	Equal(#clock.timers, 0)
end)

QuestTogether:RegisterTest("parked comparison callbacks cannot revive canceled or disabled work", function()
	local a, clock = NewSnapshotComparisonFixture()
	-- Hold preparation explicitly to exercise expiry/cancellation independently of UI state.
	local policy = a.IsWorkBlocked
	function a:IsWorkBlocked(kind)
		if kind == "quest_snapshot_refresh" then return self.restrictions.combat or self.restrictions.map end
		return policy(self, kind)
	end
	a.restrictions.combat = true
	ReceiveSnapshotComparisonRequest(a, "old")
	local old = a.questCompareResponseCache
	a:ResetCommsState()
	ReceiveSnapshotComparisonRequest(a, "new")
	assert(a.questCompareResponseCache ~= old)
	a.isEnabled = false
	a.restrictions.combat = nil
	clock:Advance(10)
	Equal(a.questReads, 0)
	Equal(#a.wire, 0)
	Equal(ResponseCount(a), 0)
end)

QuestTogether:RegisterTest("comparison source wire and display preserve all three shareability states", function()
	for _, expected in ipairs({ "Yes", "No", "Unknown" }) do
		local a = NewSnapshotComparisonFixture()
		a.API.IsPushableQuest = function()
			if expected == "Yes" then
				return true
			elseif expected == "No" then
				return false
			end
		end
		a.GetQuestStatusLabel = function()
			return "Not Started"
		end
		a.BuildChatLogQuestLabel = function(_, _, title)
			return title
		end
		local entry = a:BuildQuestCompareEntries()[1]
		local copied = assert(a:CopyCommRecord("QCENTRY", entry))
		copied.classFile = "MAGE"
		Equal(copied.questId, 123)
		Equal(a:GetQuestCompareShareableToYouLabel(copied.isPushable), expected)
		Equal(
			a:BuildQuestCompareMessage("Friend-Realm", copied),
			"Readable quest | Them: In Progress | You: Not Started | Shareable to You: " .. expected
		)
	end
end)

local function NewLocationReceiver()
	local addon = NewCommsFixture()
	addon.API.UnitFullName = function()
		return "Receiver", "Realm"
	end
	addon.API.UnitName = function()
		return "Receiver"
	end
	addon.db = { profile = addon:DeepCopy(addon.DEFAULTS.profile) }
	addon.db.profile.showProgressFor = "party_nearby"
	addon.db.profile.showChatLogs = true
	addon.db.profile.showChatBubbles = false
	addon.FindVisiblePlayerNameplateForSender = function()
		return nil
	end
	addon.FindNearbyPlayerUnitTokenForSender = function()
		return nil
	end
	function addon:IsRuntimeRestricted()
		return false
	end
	function addon:GetLocationPinMapWorldSize()
		return 4000, 2000
	end
	return addon
end

QuestTogether:RegisterTest("received nearby announcements use map identity across localized labels", function()
	local cases = {
		{ remoteID = 37, localID = 37, remoteName = "Elwynn Forest", localName = "Wald von Elwynn", visible = true },
		{ remoteID = 37, localID = 99999, remoteName = "Same label", localName = "Same label", visible = false },
		{ remoteID = 37, localID = 37, remoteName = "", localName = "", visible = true },
		{
			remoteID = 37,
			localID = 37,
			remoteName = "Same label",
			localName = "Same label",
			far = true,
			visible = false,
		},
		{
			remoteID = 37,
			localID = 37,
			remoteName = "Same label",
			localName = "Same label",
			differentWarMode = true,
			visible = false,
		},
		{ localID = 37, remoteName = "Legacy label", localName = "Legacy label", visible = true },
		{ remoteID = 37, remoteName = "Legacy label", localName = "Legacy label", visible = true },
		{ remoteName = "Different label", localName = "Legacy label", visible = false },
	}
	for _, case in ipairs(cases) do
		local sender, receiver = NewCommsFixture(), NewLocationReceiver()
		sender.GetPlayerAnnouncementLocationInfo = function()
			return { mapID = case.remoteID, zoneName = case.remoteName, coordX = 50, coordY = 50, warMode = false }
		end
		receiver.GetPlayerAnnouncementLocationInfo = function()
			return {
				mapID = case.localID,
				zoneName = case.localName,
				coordX = case.far and 90 or 50,
				coordY = 50,
				warMode = case.differentWarMode == true,
			}
		end
		local event = sender:BuildLocalAnnouncementEvent("QUEST_PROGRESS", "Wolves: 1/8", 123)
		Equal(sender:SendAnnouncementWireEvent(event), true)
		receiver:OnCommReceived(
			receiver.commPrefix,
			sender.wire[1][2],
			"WHISPER",
			"MyPlayer-Realm",
			7,
			receiver.announcementChannelName
		)
		Equal(#receiver.printed, case.visible and 1 or 0)
	end
end)

QuestTogether:RegisterTest("announcement map metadata rejects invalid IDs and old layouts", function()
	local a = NewCommsFixture()
	Equal(a:DecodeCommRecord("ANN", "3,QUEST_PROGRESS,Player-1,MAGE,Friend,Old,123"), nil)
	for _, invalid in ipairs({ "0", "-1", "1.5", "nan", "inf", "garbage", "" }) do
		local event = Event()
		event.mapID = invalid
		Equal(a:SanitizeAnnouncementEventData(event).mapID, "")
	end
	local secret = setmetatable({}, {
		__tostring = function()
			error("secret")
		end,
	})
	a.CanAccessValue = function(_, value)
		return value ~= secret
	end
	local event = Event()
	event.mapID = secret
	Equal(a:SanitizeAnnouncementEventData(event).mapID, "")
end)

QuestTogether:RegisterTest(
	"announcement packet fitting retains numeric location when display labels are too large",
	function()
		local sender, receiver = NewCommsFixture(), NewLocationReceiver()
		sender.GetPlayerAnnouncementLocationInfo = function()
			return { mapID = 2248, zoneName = string.rep("Долина", 40), coordX = 50, coordY = 50, warMode = false }
		end
		receiver.GetPlayerAnnouncementLocationInfo = function()
			return { mapID = 2248, zoneName = "Isle of Dorn", coordX = 50, coordY = 50, warMode = false }
		end
		local event = sender:BuildLocalAnnouncementEvent("QUEST_PROGRESS", "Wolves: 1/8", 123)
		Equal(sender:SendAnnouncementWireEvent(event), true)
		local wire = sender.wire[1][2]
		Equal(#wire <= 255, true)
		local received = ReadRecord(sender, wire)
		Equal(received.zoneName, event.zoneName)
		Equal(received.mapID, "2248")
		Equal(received.coordX, "50.0")
		Equal(received.coordY, "50.0")
		Equal(received.warMode, "0")
		receiver:OnCommReceived(
			receiver.commPrefix,
			wire,
			"WHISPER",
			"MyPlayer-Realm",
			7,
			receiver.announcementChannelName
		)
		Equal(#receiver.printed, 1)
	end
)

local function NewBubblePreviewFixture()
	local addon = NewCommsFixture()
	addon.db = { profile = addon:DeepCopy(addon.DEFAULTS.profile) }
	addon.db.profile.showChatBubbles = true
	addon.db.profile.showChatLogs = false
	addon.partyMembers["Target-Realm"] = {}
	addon.API.UnitFullName = function(unit)
		return unit == "player" and "MyPlayer" or "Target", "Realm"
	end
	addon.API.UnitGUID = function(unit)
		return unit == "player" and "Player-self" or "Player-target"
	end
	addon.API.UnitExists = function(unit)
		return unit == "target" or unit == "nameplate1" or unit == "player"
	end
	addon.API.UnitIsPlayer = function()
		return true
	end
	addon.IsWorkBlocked = function()
		return false
	end
	local plate = {
		UnitFrame = { unit = "nameplate1" },
		GetUnit = function()
			return "nameplate1"
		end,
	}
	addon.ForEachVisibleNamePlate = function(_, callback)
		callback(plate)
	end
	addon.bubbles = {}
	addon.ShowAnnouncementBubbleOnNameplate = function(_, frame, text)
		Equal(frame, plate)
		addon.bubbles[#addon.bubbles + 1] = text
		return true
	end
	return addon
end

QuestTogether:RegisterTest("bubbletest previews target locally without broadcasting another identity", function()
	local addon = NewBubblePreviewFixture()
	local ok, name = addon:SendBubbleAnnouncementTest("Local target preview")
	Equal(ok, true)
	Equal(name, "Target-Realm")
	Equal(#addon.wire, 0)
	Equal(#addon.bubbles, 1)
	Equal(addon.bubbles[1], "Local target preview")
	addon.API.UnitExists = function(unit)
		return unit == "nameplate1" or unit == "player"
	end
	ok, name = addon:SendBubbleAnnouncementTest("Explicit player preview", "Target-Realm")
	Equal(ok, true)
	Equal(name, "Target-Realm")
	Equal(#addon.wire, 0)
	Equal(#addon.bubbles, 2)
end)

QuestTogether:RegisterTest("local bubble previews do not depend on transport and report suppression", function()
	local addon = NewBubblePreviewFixture()
	addon.SendAnnouncementWireEvent = function()
		error("a local preview must not use the network")
	end
	Equal(addon:SendBubbleAnnouncementTest("Local preview"), true)
	addon.db.profile.announceProgress = false
	local ok, message = addon:SendBubbleAnnouncementTest("Suppressed preview")
	Equal(ok, false)
	Equal(message, "The local preview was suppressed by your announcement settings.")
	Equal(#addon.bubbles, 1)
end)

local function NewBubbleSlashFixture(regional, hasTarget)
	local addon = NewBubblePreviewFixture()
	addon.warnings = {}
	function addon:RecordDiagnosticWarning(_, message) self.warnings[#self.warnings + 1] = message end
	addon.messages = {}
	addon.Print = function(_, message)
		addon.messages[#addon.messages + 1] = message
	end
	addon.GetDebugController = function()
		return {
			HandleCommand = function()
				return false
			end,
		}
	end
	addon.API.RegionalUniqueNamesEnabled = function()
		return regional
	end
	addon.API.ShouldDisplaySurname = function()
		return false
	end
	addon.API.UnitExists = function(unit)
		return unit == "player" or unit == "nameplate1" or unit == "nameplate2" or (hasTarget and unit == "target")
	end
	addon.API.UnitFullName = function(unit)
		if not regional then
			return unit == "player" and "MyPlayer" or "Target", "Realm"
		end
		if unit == "player" then
			return "MyPlayer", "Selfname"
		end
		return "Anakin", unit == "nameplate2" and "Elsewhere" or "Othername"
	end
	addon.API.UnitName = function(unit)
		return unit == "player" and "MyPlayer" or (regional and "Anakin" or "Target")
	end
	addon.API.UnitGUID = function(unit)
		return unit == "player" and "Player-self" or (unit == "nameplate2" and "Player-other" or "Player-target")
	end
	if regional then
		-- The other character with the same first name appears first, so a
		-- weakened first-name lookup would render on the wrong private frame.
		local firstPlate = addon.ForEachVisibleNamePlate
		local otherPlate = {
			UnitFrame = { unit = "nameplate2" },
			GetUnit = function()
				return "nameplate2"
			end,
		}
		addon.ForEachVisibleNamePlate = function(self, callback)
			callback(otherPlate)
			firstPlate(self, callback)
		end
	end
	return addon
end

QuestTogether:RegisterTest("bubbletest slash accepts full regional quoted and legacy identities", function()
	for _, command in ipairs({
		"bubbletest Anakin Othername hello there",
		"preview announcement Anakin Othername hello there",
		"bubbletest Anakin   Othername hello there",
		'bubbletest "Anakin Othername" hello there',
		'preview announcement "Anakin Othername" hello there',
		"bubbletest Anakin-Othername hello there",
	}) do
		local addon = NewBubbleSlashFixture(true, false)
		addon:HandleSlashCommand(command)
		Equal(#addon.bubbles, 1)
		Equal(addon.bubbles[1], "hello there")
		Equal(#addon.wire, 0)
		Equal(addon.messages[#addon.messages], "Ran local bubble preview for Anakin Othername")
	end
	local addon = NewBubbleSlashFixture(true, false)
	Equal(addon:SendBubbleAnnouncementTest("Direct preview", "Anakin Othername"), true)
	Equal(#addon.bubbles, 1)
	Equal(addon.bubbles[1], "Direct preview")
end)

QuestTogether:RegisterTest("bubbletest slash retains retail single-token and quoted player names", function()
	for _, command in ipairs({
		"bubbletest Target hello there",
		"bubbletest Target-Realm hello there",
		"preview announcement Target-Realm hello there",
		'bubbletest "Target-Realm" hello there',
		'preview announcement "Target-Realm" hello there',
	}) do
		local addon = NewBubbleSlashFixture(false, false)
		addon:HandleSlashCommand(command)
		Equal(#addon.bubbles, 1)
		Equal(addon.bubbles[1], "hello there")
		Equal(#addon.wire, 0)
	end
end)

QuestTogether:RegisterTest(
	"bubbletest slash keeps complete target text including quotes and player-like words",
	function()
		for _, regional in ipairs({ false, true }) do
			local addon = NewBubbleSlashFixture(regional, true)
			local text = '"Anakin Othername" Hello THERE'
			addon:HandleSlashCommand("preview ANNOUNCEMENT " .. text)
			Equal(#addon.bubbles, 1)
			Equal(addon.bubbles[1], text)
			Equal(#addon.wire, 0)
		end
	end
)

QuestTogether:RegisterTest("bubbletest slash rejects malformed names empty text and ambiguous first names", function()
	for _, regional in ipairs({ false, true }) do
		for _, arguments in ipairs({
			'"" hello',
			'"   " hello',
			'"Anakin Othername hello',
			'"Anakin Othername"hello',
			'"Anakin Othername"',
			'"Anakin Othername"   ',
			"Target-Realm",
		}) do
			local addon = NewBubbleSlashFixture(regional, false)
			addon:HandleSlashCommand("bubbletest " .. arguments)
			Equal(#addon.bubbles, 0)
			Equal(#addon.wire, 0)
			Equal(addon.messages[#addon.messages], 'Usage without a target: /qt preview announcement "<player>" <text>')
		end
	end
	for _, arguments in ipairs({ '"Anakin" hello there', "Anakin hello there" }) do
		local addon = NewBubbleSlashFixture(true, false)
		addon:HandleSlashCommand("bubbletest " .. arguments)
		Equal(#addon.bubbles, 0)
		Equal(#addon.wire, 0)
		Equal(#addon.messages, 0)
		Equal(addon.warnings[#addon.warnings], "No visible nearby player matched that name.")
	end
end)

-- Full cryptographic vectors and long-running retry/capacity simulations run offline.
QuestTogether:RegisterTest(
	"rapid party comparison refreshes supersede obsolete peer responses and complete the newest session",
	function()
		local net, sender, receiver, result, request = ComparisonNetwork(35)
		local ids = {}
		for i = 1, 4 do
			if ids[i - 1] then
				receiver:ClearPendingQuestCompare(ids[i - 1], receiver:GetPendingQuestCompare(ids[i - 1]))
			end
			ids[i] = request()
			net:Advance(0.3)
		end
		net:Advance(40)
		Equal(result.completed, 1)
		Equal(#result.entries, 35)
		for _, id in ipairs(ids) do
			Equal(receiver:GetPendingQuestCompare(id), nil)
		end
	end,
	{ offline = true }
)

QuestTogether:RegisterTest("comparison transactions isolate equal request IDs by authenticated sender", function()
	local a = NewCommsFixture()
	InstallResponseClock(a)
	SetComparisonEntries(a, 1)
	a.holdAcceptance = true
	for _, sender in ipairs({ "Alpha-Realm", "Beta-Realm", "Gamma-Realm", "Delta-Realm" }) do
		assert(ReceiveComparison(a, "same-id", { requesterName = sender }))
	end
	Equal(ResponseCount(a), 4)
	local alpha = a.questCompareResponseCache["Alpha-Realm:same-id"]
	assert(ReceiveComparison(a, "same-id", { requesterName = "Alpha-Realm" }))
	Equal(a.questCompareResponseCache["Alpha-Realm:same-id"], alpha)
	Equal(#a.responses, 4)
	assert(ReceiveComparison(a, "new", { requesterName = "Alpha-Realm" }))
	Equal(ResponseCount(a), 5)
end)

QuestTogether:RegisterTest("parked comparison requests share the runtime clock and cannot survive reset", function()
	local a, clock = NewSnapshotComparisonFixture()
	-- Hold preparation explicitly to exercise expiry/cancellation independently of UI state.
	local policy = a.IsWorkBlocked
	function a:IsWorkBlocked(kind)
		if kind == "quest_snapshot_refresh" then return self.restrictions.combat or self.restrictions.map end
		return policy(self, kind)
	end
	a.restrictions.combat = true
	ReceiveSnapshotComparisonRequest(a, "first")
	ReceiveSnapshotComparisonRequest(a, "second")
	Equal(ResponseCount(a), 2)
	Equal(a.questReads, 0)
	Equal(#clock.timers, 0)
	a:ResetCommsState()
	a.restrictions.combat = nil
	clock:Advance(2)
	Equal(#a.wire, 0)
	Equal(ResponseCount(a), 0)
end)

local function PartyChatFixture()
	local addon = NewCommsFixture()
	addon.suppressLocalAnnouncementDisplayDuringTests = false
	addon.qtPlayerPresenceState = _G.QuestTogether:CreateTestPlayerPresenceState({ peers = {} })
	function addon:IsRuntimeRestrictionTypeActive()
		return self.chatRestricted == true
	end
	addon.chatMessages, addon.members = {}, { party1 = "Friend-Realm" }
	addon.partyOption, addon.eventOption = true, true
	addon.db = { profile = { hidePartyChatReminder = true } }
	function addon:GetOption(key)
		if key == "hidePartyChatReminder" then
			return self.db.profile.hidePartyChatReminder
		end
		if key == "announceToNonQTParty" then
			return self.partyOption
		end
		if key == "announceProgress" then
			return self.eventOption
		end
		return false
	end
	function addon:GetUnitFullName(unit)
		return self.members[unit]
	end
	addon.API.UnitExists = function(unit)
		return addon.members[unit] ~= nil
	end
	addon.API.IsInParty = function()
		return true
	end
	addon.API.SendPartyChatMessage = function(text, route)
		addon.chatMessages[#addon.chatMessages + 1] = { text, route }
		return true
	end
	return addon
end

QuestTogether:RegisterTest("party announcements require a currently unidentified party member", function()
	local a = PartyChatFixture()
	local event = { eventType = "QUEST_PROGRESS", text = "Wolves: 2/8" }
	Equal(QuestTogether.DEFAULTS.profile.announceToNonQTParty, true)
	Equal(a:AnnounceToNonQTParty(event), true)
	Equal(a.chatMessages[1][1], "[QT] Wolves: 2/8")
	Equal(a.chatMessages[1][2], "PARTY")
	a:RecordQTPlayerPresence("Friend-Realm", true)
	Equal(a:AnnounceToNonQTParty(event), false)
	a.members.party2 = "Other-Realm"
	Equal(a:AnnounceToNonQTParty(event), true)
	a.members.party2 = nil
	Equal(a:AnnounceToNonQTParty(event), false)
	Equal(#a.chatMessages, 2)
end)

local function ReminderFixture()
	local a = PartyChatFixture()
	a.db.profile.hidePartyChatReminder = false
	function a:IsRuntimeRestricted()
		return self.blocked == true
	end
	function a:RenderPartyChatReminder(request)
		self.rendered = request
	end
	function a:RefreshOptionsWindow() end
	function a:SetOption(key, value)
		if key == "announceToNonQTParty" then
			self.partyOption = value
		else
			self.db.profile[key] = value
		end
		return true
	end
	function a:SetOptions(values)
		for key, value in pairs(values) do self:SetOption(key, value) end
		return true
	end
	return a
end

QuestTogether:RegisterTest("party reminder gates forwarding until acknowledged and rearms for new members", function()
	local a, event = ReminderFixture(), { eventType = "QUEST_PROGRESS", text = "Progress" }
	Equal(QuestTogether.DEFAULTS.profile.hidePartyChatReminder, false)
	Equal(a:AnnounceToNonQTParty(event), false)
	Equal(a.rendered, nil)
	a.now = 109
	Equal(a:UpdatePartyChatReminder(), false)
	Equal(a.rendered, nil)
	a.now = 110
	Equal(a:UpdatePartyChatReminder(), false)
	local request = a.rendered
	Equal(request.names[1], "Friend-Realm")
	Equal(a:AcknowledgePartyChatReminder(request, false, false), true)
	Equal(a:AnnounceToNonQTParty(event), true)
	Equal(#a.chatMessages, 1) -- Nothing queued or replayed from before acknowledgement.
	a.blocked = true
	Equal(a:AnnounceToNonQTParty(event), true) -- UI restrictions do not revoke acknowledgement.
	a.blocked = false
	Equal(a:UpdatePartyChatReminder(), true)
	a.members.party2 = "New-Realm"
	Equal(a:AnnounceToNonQTParty(event), false)
	a.now = 120
	a:UpdatePartyChatReminder()
	Equal(a.rendered.names[1], "New-Realm")
	a:RecordQTPlayerPresence("New-Realm", true)
	Equal(a:UpdatePartyChatReminder(), true)
	Equal(a.rendered, nil)
	a.members = {}
	a:UpdatePartyChatReminder()
	a.members.party1 = "Friend-Realm"
	Equal(a:UpdatePartyChatReminder(), false)
end)

QuestTogether:RegisterTest("party reminder choices persist only on valid acknowledgement", function()
	for _, off in ipairs({ false, true }) do
		local a = ReminderFixture()
		a:UpdatePartyChatReminder()
		a.now = 110
		a:UpdatePartyChatReminder()
		Equal(a:AcknowledgePartyChatReminder(a.rendered, true, off), true)
		Equal(a.db.profile.hidePartyChatReminder, true)
		Equal(a.partyOption, not off)
		a:ResetPartyChatReminder()
		Equal(a:UpdatePartyChatReminder(), not off)
	end
	for _, stale in ipairs({ "profile", "leave", "known", "off", "disabled", "restricted", "unreadable", "logout" }) do
		local a = ReminderFixture()
		a:UpdatePartyChatReminder()
		a.now = 110
		a:UpdatePartyChatReminder()
		local old = a.rendered
		if stale == "profile" then
			a.db.profile = { hidePartyChatReminder = false }
		elseif stale == "leave" then
			a.members = {}
		elseif stale == "known" then
			a:RecordQTPlayerPresence("Friend-Realm", true)
		elseif stale == "off" then
			a.partyOption = false
		elseif stale == "disabled" then
			a.isEnabled = false
		elseif stale == "restricted" then
			a.blocked = true
		elseif stale == "logout" then
			a.isLoggingOut = true
		else
			a.API.UnitExists = function()
				return nil
			end
		end
		-- Plain roster acknowledgement stays strict. A displayed settings choice
		-- is roster-independent, covered with the actual UI/settings above.
		local persistent = stale ~= "leave" and stale ~= "known" and stale ~= "unreadable"
		Equal(a:AcknowledgePartyChatReminder(old, persistent, false), false)
		Equal(a.db.profile.hidePartyChatReminder, false)
	end
end)

QuestTogether:RegisterTest("party reminder cancels discovery candidates and handles clock resets", function()
	local a = ReminderFixture()
	a:UpdatePartyChatReminder()
	a.now = 105
	a:RecordQTPlayerPresence("Friend-Realm", true)
	Equal(a:UpdatePartyChatReminder(), true)
	Equal(a.rendered, nil)
	a:RecordQTPlayerPresence("Friend-Realm", false)
	a:UpdatePartyChatReminder()
	a.now = 115
	a:UpdatePartyChatReminder()
	local old = a.rendered
	a.now = 10
	Equal(a:AcknowledgePartyChatReminder(old, true, false), false)
	Equal(a.rendered, nil)
	a.now = 20
	a:UpdatePartyChatReminder()
	assert(a.rendered ~= old)
	a:ResetCommsState()
	Equal(a.partyChatReminderState, nil)
end)

QuestTogether:RegisterTest("party announcements honor options group routes and unreadable identities", function()
	local event = { eventType = "QUEST_PROGRESS", text = "Progress" }
	for _, scenario in ipairs({
		"off",
		"eventOff",
		"disabled",
		"restricted",
		"solo",
		"raid",
		"unknownRaid",
		"unknownMember",
		"unknownName",
		"tests",
	}) do
		local a = PartyChatFixture()
		if scenario == "off" then
			a.partyOption = false
		elseif scenario == "eventOff" then
			a.eventOption = false
		elseif scenario == "disabled" then
			a.isEnabled = false
		elseif scenario == "restricted" then
			a.chatRestricted = true
		elseif scenario == "solo" then
			a.API.IsInParty = function()
				return false
			end
		elseif scenario == "raid" then
			a.API.IsInRaid = function()
				return true
			end
		elseif scenario == "unknownRaid" then
			a.API.IsInRaid = function()
				error("unavailable")
			end
		elseif scenario == "unknownMember" then
			a.API.UnitExists = function()
				return nil
			end
		elseif scenario == "unknownName" then
			a.GetUnitFullName = function()
				return nil
			end
		else
			a.suppressLocalAnnouncementDisplayDuringTests = true
		end
		Equal(a:AnnounceToNonQTParty(event), false)
		Equal(#a.chatMessages, 0)
	end
	local a = PartyChatFixture()
	a.API.IsInInstanceGroup = function()
		return true
	end
	Equal(a:AnnounceToNonQTParty(event), true)
	Equal(a.chatMessages[1][2], "INSTANCE_CHAT")
end)

QuestTogether:RegisterTest("party announcements contain bounded plain text and do not retry failures", function()
	local a = PartyChatFixture()
	Equal(
		a:AnnounceToNonQTParty({
			eventType = "QUEST_PROGRESS",
			text = "|cffffffff|Hquest:1|h[Quest]|h|r\nDone |Ticon:16|t",
		}),
		true
	)
	Equal(a.chatMessages[1][1], "[QT] [Quest] Done")
	Equal(a:AnnounceToNonQTParty({ eventType = "QUEST_PROGRESS", text = string.rep("é", 150) }), true)
	assert(#a.chatMessages[2][1] <= 255)
	Equal(a.chatMessages[2][1], "[QT] " .. string.rep("é", 125))
	local attempts = 0
	a.API.SendPartyChatMessage = function()
		attempts = attempts + 1
		error("blocked")
	end
	Equal(a:AnnounceToNonQTParty({ eventType = "QUEST_PROGRESS", text = "Progress" }), false)
	Equal(attempts, 1)
	Equal(#a.delayed, 0)
end)

QuestTogether:RegisterTest("local publication sends one party announcement independent of addon transport", function()
	local a = PartyChatFixture()
	function a:BuildLocalAnnouncementEvent(eventType, text)
		return { eventType = eventType, text = text }
	end
	function a:SendAnnouncementWireEvent()
		return false
	end
	function a:HandleAnnouncementEvent() end
	Equal(a:PublishAnnouncementEvent("QUEST_PROGRESS", "Progress"), true)
	Equal(#a.chatMessages, 1)
	-- Incoming events use HandleAnnouncementEvent, never the local publisher.
	Equal(a:AnnounceToNonQTParty({ eventType = "PLAYER_LEVEL_UP", text = "Level 10" }), true)
end)

QuestTogether:RegisterTest("protocol upgrade rejects all addon channels and retired wire generations", function()
	local a = NewCommsFixture()
	local wire = WireEvent(a, "ANN", Event())
	local seen = 0
	function a:HandleAnnouncementEvent() seen = seen + 1; return true end
	for _, channel in ipairs({ "QuestTogether", "QuestTogetherAnnounce1", "QuestTogether3" }) do
		Equal(a:OnCommReceived(a.commPrefix, wire, "CHANNEL", "Friend-Realm", 7, channel), false)
	end
	for _, frame in ipairs(wire) do
		Equal(a:OnCommReceived(a.commPrefix, frame:gsub("^3|", "2|"), "WHISPER", "Friend-Realm"), false)
	end
	Equal(seen, 0)
	Equal(#a.wire, 0)
	Equal(a:OnCommReceived(a.commPrefix, wire, "WHISPER", "Friend-Realm"), true)
	Equal(seen, 1)
end)

local function NewChannelOrderingFixture()
	local addon = NewCommsFixture()
	addon.db = { profile = {} }
	addon.mapID = 12
	addon:InitializeGeographicComms()
	addon.channels = { "QuestTogether", "General", "QuestTogether3Z12", "Trade", "MyFriends", "QuestTogether3Z45", "QuestTogether3", "QuestTogether3ZFriends" }
	addon.colors = { [2] = "general-gold", [4] = "trade-pink", [5] = "friends-green", [8] = "community-blue" }
	addon.chatFrames = { { target = 5, channels = {} }, { target = 4, channels = {} } }
	addon.leaves, addon.swaps = {}, {}
	for _, frame in ipairs(addon.chatFrames) do
		for _, name in ipairs(addon.channels) do frame.channels[name] = true end
	end
	function addon:IsRuntimeRestricted() return self.blocked == true end
	function addon:IsRuntimeRestrictionTypeActive() return self.chatBlocked == true end
	function addon:GetViewedQuestTogetherMapID() return nil end
	-- Do not install callbacks on the live client's global chat frames.
	function addon:RegisterAnnouncementChannelChatFilters() end
	addon.API.GetBestMapForUnit = function() return addon.mapID end
	addon.API.GetMapInfo = function() return { mapType = 3 } end
	addon.API.GetChannelName = function(name)
		for id, channel in pairs(addon.channels) do
			if channel == name then return id end
		end
	end
	addon.API.GetChatChannelList = function()
		local rows = {}
		-- Native enumeration order is not guaranteed to be numeric-ID order.
		for id = 16, 1, -1 do
			if addon.channels[id] then
				rows[#rows + 1], rows[#rows + 2], rows[#rows + 3] = id, addon.channels[id], false
			end
		end
		return rows
	end
	addon.API.JoinPermanentChannel = function(name)
		for id = 1, 16 do
			if not addon.channels[id] then
				addon.channels[id] = name
				for _, frame in ipairs(addon.chatFrames) do frame.channels[name] = true end
				return
			end
		end
		error("fixture channel capacity exceeded")
	end
	addon.API.LeaveChannelByName = function(name)
		addon.leaves[name] = (addon.leaves[name] or 0) + 1
		addon.channels[assert(addon.API.GetChannelName(name))] = nil
	end
	addon.API.GetNumChatWindows = function() return #addon.chatFrames end
	addon.API.GetChatFrameByID = function(id) return addon.chatFrames[id] end
	addon.API.RemoveChatWindowChannel = function(frame, name) frame.channels[name] = nil end
	-- This models the preserving adapter's contract. Its real native state
	-- transaction is covered separately by the offline client API checks.
	addon.API.SwapChatChannelsPreservingState = function(firstName, secondName)
		local first, second = assert(addon.API.GetChannelName(firstName)), assert(addon.API.GetChannelName(secondName))
		addon.swaps[#addon.swaps + 1] = { firstName, secondName, first, second }
		for _, frame in ipairs(addon.chatFrames) do
			if type(frame.target) == "number" then frame.target = addon.channels[frame.target] end
		end
		addon.channels[first], addon.channels[second] = addon.channels[second], addon.channels[first]
		addon.colors[first], addon.colors[second] = addon.colors[second], addon.colors[first]
		return true
	end
	return addon
end

QuestTogether:RegisterTest("global directory rename frees a full channel list and retries failed retirement", function()
	for _, failFirst in ipairs({ false, true }) do
		local addon = NewChannelOrderingFixture()
		addon.channels[1] = "QuestTogether3Other"
		for id = 9, 16 do addon.channels[id] = "HumanChannel" .. id end
		local leave, attempts = addon.API.LeaveChannelByName, 0
		addon.API.LeaveChannelByName = function(name)
			attempts = attempts + 1
			Equal(name, "QuestTogether3")
			if failFirst and attempts == 1 then return false end
			leave(name)
		end
		local joined = addon:EnsureMeshDirectoryJoined(addon.announcementChannelName)
		Equal(joined, not failFirst)
		if failFirst then
			Equal(addon:EnsureMeshDirectoryJoined(addon.announcementChannelName), false)
			Equal(attempts, 1)
			addon.now = addon.meshNetworkState.joins[addon.announcementChannelName].retryAt
			Equal(addon:EnsureMeshDirectoryJoined(addon.announcementChannelName), true)
		end
		Equal(addon.API.GetChannelName("QuestTogether3"), nil)
		Equal(addon.API.GetChannelName("QuestTogether"), 7)
		Equal(addon.API.GetChannelName("QuestTogether3Other"), 1)
		Equal(addon.API.GetChannelName("QuestTogether3Z12"), 3)
		Equal(addon.API.GetChannelName("QuestTogether3ZFriends"), 8)
		Equal(addon.commPrefix, "QuestTogether3")
	end
end)

QuestTogether:RegisterTest("QT-last directory lifecycle preserves human channel colors destinations and visible messages", function()
	local addon = NewChannelOrderingFixture()
	local channels, frames, leaves = addon.channels, addon.chatFrames, addon.leaves
	local function SettleOrdering()
		for _ = 1, 32 do
			addon.now = addon.now + 1
			local before = #addon.swaps
			addon:UpdateAnnouncementChannelOrder()
			assert(#addon.swaps - before <= 1, "ordering must do at most one swap per pass")
		end
		Equal(#addon.delayed, 0)
	end
	local function CheckHumanChat(extra)
		local ordered = {}
		for id = 1, 16 do
			if channels[id] then ordered[#ordered + 1] = channels[id] end
		end
		Equal(table.concat(ordered, ","), "General,Trade,MyFriends,QuestTogether3ZFriends," .. (extra or "")
			.. "QuestTogether," .. addon.geographicCommsState.currentChannel)
		Equal(addon.colors[addon.API.GetChannelName("General")], "general-gold")
		Equal(addon.colors[addon.API.GetChannelName("Trade")], "trade-pink")
		Equal(addon.colors[addon.API.GetChannelName("MyFriends")], "friends-green")
		Equal(addon.colors[addon.API.GetChannelName("QuestTogether3ZFriends")], "community-blue")
		for index, destination in ipairs({ "MyFriends", "Trade" }) do
			local frame = frames[index]
			Equal(frame.target, destination)
			Equal(frame.channels[destination], true)
			Equal(addon:AnnouncementChannelChatFilter(nil, "CHAT_MSG_CHANNEL", "QuestTogether is useful", "Friend", "",
				addon.API.GetChannelName(destination) .. ". " .. destination), false)
			Equal(frame.channels.QuestTogether, nil)
		end
		Equal(addon:AnnouncementChannelChatFilter(nil, "CHAT_MSG_CHANNEL", "community message", "Friend", "", "QuestTogether3ZFriends"), false)
	end
	Equal(addon:EnsureMeshDirectoryJoined(addon.announcementChannelName), true)
	addon:CHANNEL_COUNT_UPDATE()
	addon:UpdateGeographicSubscriptions()
	Equal(leaves.QuestTogether3, 1)
	Equal(leaves.QuestTogether3Z45, 1)
	Equal(addon.geographicCommsState.currentChannel, "QuestTogether3Z12")
	Equal(frames[1].channels.QuestTogether3Z12, nil)
	Equal(addon:AnnouncementChannelChatFilter(nil, "CHAT_MSG_CHANNEL", "directory message", "Friend", "", "3. QuestTogether3Z12"), true)
	SettleOrdering()
	assert(#addon.swaps > 0)
	CheckHumanChat()

	addon.mapID, addon.now = 13, addon.now + 3
	addon:UpdateGeographicSubscriptions()
	Equal(leaves.QuestTogether3Z12, 1)
	Equal(addon.geographicCommsState.currentChannel, "QuestTogether3Z13")
	Equal(frames[1].channels.QuestTogether3Z13, nil)
	SettleOrdering()
	CheckHumanChat()

	-- A human channel arriving later belongs before the directories. At the
	-- same time native IDs change; the next pass must use the new name mapping.
	local globalID, zoneID = addon.API.GetChannelName("QuestTogether"), addon.API.GetChannelName("QuestTogether3Z13")
	channels[9], channels[globalID] = channels[globalID], nil
	channels[10], channels[zoneID] = channels[zoneID], nil
	channels[11], channels[12] = "QuestTogether3Z99", "AfterLogin"
	addon.colors[12] = "later-orange"
	addon:CHANNEL_COUNT_UPDATE()
	Equal(addon.geographicCommsState.reconciledChannels, nil)
	addon.blocked, addon.now = true, addon.now + 3
	local before = #addon.swaps
	addon:UpdateGeographicSubscriptions()
	addon:UpdateAnnouncementChannelOrder()
	Equal(#addon.swaps, before)
	Equal(leaves.QuestTogether3Z99, 1, "directory reconciliation is independent of protected channel reordering")
	addon.blocked, addon.now = false, addon.now + 2
	Equal(addon:EnsureMeshDirectoryJoined(addon.announcementChannelName), true)
	addon:UpdateGeographicSubscriptions()
	Equal(addon.announcementChannelLocalID, 9)
	Equal(addon.announcementChannelBindings.QuestTogether3Z13, addon.API.GetChannelName("QuestTogether3Z13"))
	Equal(leaves.QuestTogether3Z99, 1)
	SettleOrdering()
	CheckHumanChat("AfterLogin,")
	Equal(addon.colors[addon.API.GetChannelName("AfterLogin")], "later-orange")
	Equal(addon:GetAnnouncementChannelLocalID("QuestTogether3Z13"), addon.API.GetChannelName("QuestTogether3Z13"))
end)

QuestTogether:RegisterTest("channel ordering paces retries and respects stopped restricted and inconsistent lifetimes", function()
	-- A real channel change wakes a deferred check, but cannot bypass the
	-- one-second attempt floor even when callbacks reenter synchronously.
	for _, case in ipairs({ { "deferred", 1 }, { "unavailable", 1 }, { "inconsistent", false } }) do
		local addon, calls = NewChannelOrderingFixture(), 0
		addon.API.SwapChatChannelsPreservingState = function()
			calls = calls + 1
			-- Native channel callbacks can run before the adapter returns.
			addon:CHANNEL_COUNT_UPDATE()
			addon:UpdateAnnouncementChannelOrder()
			return false, case[1], "channel_metadata"
		end
		addon:UpdateAnnouncementChannelOrder()
		Equal(calls, 1)
		Equal(addon.chatChannelOrderState.lastStage, "channel_metadata")
		addon.now = addon.now + 0.5
		addon:CHANNEL_COUNT_UPDATE()
		addon:UpdateAnnouncementChannelOrder()
		Equal(calls, 1)
		addon.now = 100 + (case[2] or 1000) - 0.01
		addon:CHANNEL_COUNT_UPDATE()
		addon:UpdateAnnouncementChannelOrder()
		Equal(calls, 1)
		addon.now = 100 + (case[2] or 1000)
		addon:UpdateAnnouncementChannelOrder()
		Equal(calls, case[2] and 2 or 1)
		Equal(#addon.delayed, 0)
	end
	for _, state in ipairs({ "isEnabled", "isLoggingOut", "blocked", "chatBlocked" }) do
		local addon, calls = NewChannelOrderingFixture(), 0
		addon.API.SwapChatChannelsPreservingState = function()
			calls = calls + 1
			return false, "deferred"
		end
		addon:UpdateAnnouncementChannelOrder()
		Equal(calls, 1)
		addon[state] = state ~= "isEnabled"
		addon.now = addon.now + 2
		addon:UpdateAnnouncementChannelOrder()
		Equal(calls, 1)
		addon[state] = state == "isEnabled"
		addon.now = addon.now + 2
		addon:UpdateAnnouncementChannelOrder()
		Equal(calls, 2)
		Equal(#addon.delayed, 0)
	end
end)

QuestTogether:RegisterTest("channel startup waits for world entry without native joins retirement or retry debt", function()
	local addon = NewChannelOrderingFixture()
	addon.channels = { "General", "Trade", "QuestTogether3" }
	addon.geographicCommsState.subscriptions.QuestTogether3Z12 = true
	addon:BeginAnnouncementChannelStartup()
	local function AssertWaiting()
		for _, name in ipairs({ "QuestTogether", "QuestTogether3Z12" }) do
			Equal(addon:EnsureMeshDirectoryJoined(name), false)
			Equal(addon:EnsureAnnouncementChannelJoined(name), false)
		end
		Equal(next(addon.meshNetworkState.joins), nil)
		Equal(addon.meshNetworkState.metrics.directoryJoinAttempts or 0, 0)
		Equal(next(addon.leaves), nil)
		Equal(table.concat(addon.channels, ","), "General,Trade,QuestTogether3")
		Equal(#addon.delayed, 0)
	end
	AssertWaiting()
	addon.now = addon.now + 20
	AssertWaiting()
	addon:ResumeAnnouncementChannelJoins()
	addon.now = addon.now + 4
	addon:ResumeAnnouncementChannelJoins()
	AssertWaiting()
	addon.now = 129.99
	AssertWaiting()
	addon.now = 130
	Equal(addon:EnsureMeshDirectoryJoined("QuestTogether"), true)
	Equal(addon:EnsureMeshDirectoryJoined("QuestTogether3Z12"), true)
	Equal(addon.leaves.QuestTogether3, 1)
	Equal(table.concat(addon.channels, ","), "General,Trade,QuestTogether,QuestTogether3Z12")
	Equal(addon.meshNetworkState.metrics.directoryJoinAttempts, 2)
	Equal(#addon.delayed, 0)
end)

QuestTogether:RegisterTest("channel startup accepts and repairs saved memberships before new joins become eligible", function()
	local addon = NewChannelOrderingFixture()
	addon.channels = { "QuestTogether", "General", "Trade" }
	addon:BeginAnnouncementChannelStartup()
	addon.API.JoinPermanentChannel = function() error("saved membership must not be rejoined") end
	Equal(addon:EnsureMeshDirectoryJoined("QuestTogether"), true)
	Equal(addon.announcementChannelLocalID, 1)
	Equal(addon:CanJoinAnnouncementChannel(), false)
	addon:UpdateAnnouncementChannelOrder()
	Equal(addon.channels[1], "General")
	addon.now = addon.now + 1
	addon:UpdateAnnouncementChannelOrder()
	Equal(table.concat(addon.channels, ","), "General,Trade,QuestTogether")
	Equal(next(addon.meshNetworkState.joins), nil)
	Equal(#addon.delayed, 0)
end)

QuestTogether:RegisterTest("channel join grace survives restrictions disable and world reentry without orphan native work", function()
	local addon = NewChannelOrderingFixture()
	addon.channels = { "General", "Trade" }
	addon:BeginAnnouncementChannelStartup()
	addon:ResumeAnnouncementChannelJoins()
	addon.now = 110
	for _, flag in ipairs({ "blocked", "chatBlocked", "isLoggingOut", "isEnabled" }) do
		addon[flag] = flag ~= "isEnabled"
		Equal(addon:CanJoinAnnouncementChannel(), false)
		Equal(addon:EnsureAnnouncementChannelJoined("QuestTogether"), false)
		addon[flag] = flag == "isEnabled"
	end
	Equal(addon:CanJoinAnnouncementChannel(), true)
	local clock = addon.API.GetTime
	addon.API.GetTime = function() return nil end
	Equal(addon:CanJoinAnnouncementChannel(), false)
	addon.API.GetTime = clock
	addon:SuspendAnnouncementChannelJoins()
	addon.now = 200
	Equal(addon:CanJoinAnnouncementChannel(), false)
	addon:ResumeAnnouncementChannelJoins()
	addon.now = 209.99
	Equal(addon:CanJoinAnnouncementChannel(), false)
	addon:ResumeAnnouncementChannelJoins()
	addon.now = 210
	Equal(addon:EnsureMeshDirectoryJoined("QuestTogether"), true)
	Equal(table.concat(addon.channels, ","), "General,Trade,QuestTogether")
	Equal(addon.meshNetworkState.metrics.directoryJoinAttempts, 1)
	Equal(#addon.delayed, 0)
end)

QuestTogether:RegisterTest("channel startup grace follows login world entry and enable lifetimes", function()
	local net = QuestTogether:CreateTestNetwork()
	local addon = net:AddPeer("Self-Realm")
	addon.isEnabled, addon.hasLoggedIn, addon.db.profile.enabled = false, false, false
	for _, method in ipairs({ "InitializeMinimapLauncher", "InitializeReleaseNotes", "NotifyAddonUpdate",
		"ScheduleStartupHint", "RegisterRuntimeEvents", "EnableNameplateAugmentation",
		"TryInstallPersonalBubbleEditModeHooks" }) do addon[method] = function() end end
	local joins = 0
	addon.API.JoinPermanentChannel = function(name)
		joins = joins + 1
		net:Join(addon, name, true)
	end
	addon:OnLogin()
	addon.now = 130
	addon:Enable()
	Equal(addon:CanJoinAnnouncementChannel(), false)
	Equal(joins, 0)
	addon:PLAYER_ENTERING_WORLD()
	addon.now = 135
	addon:PLAYER_ENTERING_WORLD()
	addon:Disable()
	addon:Enable()
	Equal(addon:CanJoinAnnouncementChannel(), false)
	Equal(joins, 0)
	addon.now = 140
	Equal(addon:CanJoinAnnouncementChannel(), true)
	addon:PLAYER_LEAVING_WORLD()
	addon.now = 200
	Equal(addon:CanJoinAnnouncementChannel(), false)
	addon:PLAYER_ENTERING_WORLD()
	Equal(addon:CanJoinAnnouncementChannel(), false)
	Equal(joins, 0)
	addon.now = 210
	Equal(addon:EnsureMeshDirectoryJoined("QuestTogether"), true)
	Equal(joins, 1)
end)

QuestTogether:RegisterTest("channel ordering replaces stale success on unreadable lists and recovers without channel events", function()
	local invalidLists = {
		function() error("native list unavailable") end,
		function() return nil end,
		function() return "unreadable" end,
		function() return { 1, "QuestTogether" } end,
		function() return { 1, "QuestTogether", false, 2, "", false } end,
		function() return { 1, "QuestTogether", false, 1, "General", false } end,
		function() return { 1, "QuestTogether", false, 2, "QuestTogether", false } end,
		function() return { 0, "QuestTogether", false, 2, "General", false } end,
		function() return { 31, "QuestTogether", false, 2, "General", false } end,
		function() return { 1.5, "QuestTogether", false, 2, "General", false } end,
	}
	for _, unreadable in ipairs(invalidLists) do
		local addon = NewChannelOrderingFixture()
		addon.channels = { "General", "QuestTogether" }
		addon:UpdateAnnouncementChannelOrder()
		Equal(addon.chatChannelOrderState.lastResult, "ordered")
		local list = addon.API.GetChatChannelList
		addon.API.GetChatChannelList = unreadable
		addon.channels = { "QuestTogether", "General" }
		addon.now = addon.now + 5
		addon:UpdateAnnouncementChannelOrder()
		assert(addon.chatChannelOrderState.lastResult == "unreadable" or addon.chatChannelOrderState.lastResult == "invalid",
			"unreadable native data must not retain a successful ordering diagnosis")
		Equal(addon.chatChannelOrderState.lastStage, "channel_list")
		Equal(#addon.swaps, 0)
		addon.API.GetChatChannelList = list
		addon.now = addon.now + 30
		addon:UpdateAnnouncementChannelOrder()
		Equal(addon.channels[1], "General")
		Equal(addon.channels[2], "QuestTogether")
		Equal(#addon.swaps, 1)
		Equal(#addon.delayed, 0)
	end
end)

QuestTogether:RegisterTest("channel count events retire stale ordering without bypassing the native swap cadence", function()
	local addon = NewChannelOrderingFixture()
	addon.channels = { "QuestTogether" }
	addon:UpdateAnnouncementChannelOrder()
	Equal(addon.chatChannelOrderState.lastResult, "ordered")
	addon.channels[2], addon.channels[3] = "General", "Trade"
	addon.now = addon.now + 0.25
	addon:CHANNEL_COUNT_UPDATE()
	assert(addon.chatChannelOrderState.lastResult ~= "ordered",
		"a newly arrived human channel invalidates the previous ordered snapshot")
	for _ = 1, 20 do
		addon:CHANNEL_COUNT_UPDATE()
		addon:UpdateAnnouncementChannelOrder()
	end
	Equal(#addon.swaps, 0)
	addon.now = 101
	addon:UpdateAnnouncementChannelOrder()
	Equal(#addon.swaps, 1)
	Equal(addon.channels[1], "General")
	local swap = addon.API.SwapChatChannelsPreservingState
	addon.API.SwapChatChannelsPreservingState = function(...)
		for _ = 1, 20 do
			addon:CHANNEL_COUNT_UPDATE()
			addon:UpdateAnnouncementChannelOrder()
		end
		return swap(...)
	end
	for _ = 1, 20 do
		addon:CHANNEL_COUNT_UPDATE()
		addon:UpdateAnnouncementChannelOrder()
	end
	Equal(#addon.swaps, 1)
	addon.now = 102
	addon:UpdateAnnouncementChannelOrder()
	Equal(#addon.swaps, 2)
	Equal(table.concat(addon.channels, ","), "General,Trade,QuestTogether")
	Equal(#addon.delayed, 0)
end)

QuestTogether:RegisterTest("channel ordering retries unchanged native deferrals and eventually restores human channels", function()
	for _, reason in ipairs({ "busy", "restricted", "invalid", "inaccessible", "prepare", "unavailable" }) do
		local addon, attempts = NewChannelOrderingFixture(), 0
		addon.channels = { "QuestTogether", "General" }
		local swap = addon.API.SwapChatChannelsPreservingState
		addon.API.SwapChatChannelsPreservingState = function(...)
			attempts = attempts + 1
			if attempts == 1 then return false, reason, "native_reorder" end
			return swap(...)
		end
		addon:UpdateAnnouncementChannelOrder()
		Equal(addon.channels[1], "QuestTogether")
		Equal(addon.chatChannelOrderState.lastResult, reason)
		assert(not addon.chatChannelOrderState.recoveryPending,
			"a verified unchanged native refusal must remain an ordinary retry")
		addon.now = addon.now + (reason == "unavailable" and 5 or 1)
		addon:UpdateAnnouncementChannelOrder()
		Equal(table.concat(addon.channels, ","), "General,QuestTogether")
		Equal(attempts, 2)
		Equal(#addon.swaps, 1)
		Equal(#addon.delayed, 0)
	end
end)

QuestTogether:RegisterTest("channel ordering reconciles pending native state even when channels already look ordered", function()
	for _, channelsAlreadyMoved in ipairs({ false, true }) do
		local addon, attempts, recoveryChecks, ready, unresolved = NewChannelOrderingFixture(), 0, 0, false, false
		addon.channels = { "QuestTogether", "General" }
		local swap = addon.API.SwapChatChannelsPreservingState
		addon.API.SwapChatChannelsPreservingState = function(...)
			attempts = attempts + 1
			if attempts == 1 then unresolved = true; return false, "inconsistent", "result_validation" end
			return swap(...)
		end
		addon.API.CheckChatChannelOrderRecovery = function()
			if not unresolved then return true, "none" end
			recoveryChecks = recoveryChecks + 1
			if not ready then return false, "pending", "result_validation" end
			unresolved = false
			return true, channelsAlreadyMoved and "swapped" or "no_op"
		end
		addon:UpdateAnnouncementChannelOrder()
		Equal(attempts, 1)
		Equal(addon.chatChannelOrderState.recoveryPending, true)
		if channelsAlreadyMoved then addon.channels = { "General", "QuestTogether" } end
		addon.now = addon.now + 5
		addon:UpdateAnnouncementChannelOrder()
		Equal(recoveryChecks, 1)
		Equal(attempts, 1)
		Equal(addon.chatChannelOrderState.recoveryPending, true)
		ready = true
		for _ = 1, 12 do
			addon.now = addon.now + 1
			addon:UpdateAnnouncementChannelOrder()
		end
		assert(recoveryChecks >= 2)
		assert(not addon.chatChannelOrderState.recoveryPending)
		Equal(table.concat(addon.channels, ","), "General,QuestTogether")
		Equal(attempts, channelsAlreadyMoved and 1 or 2)
		Equal(addon.chatChannelOrderState.lastResult, "ordered")
		Equal(#addon.delayed, 0)
	end
end)

QuestTogether:RegisterTest("channel ordering preserves human lookalikes while sorting current and retired hidden directories", function()
	local addon = NewChannelOrderingFixture()
	addon.channels = { "questtogether", "QuestTogether3Z12", "QuestTogether3", "General", "QuestTogetherAnnounce1",
		"QuestTogether3ZFriends", "Trade", "QuestTogetherZ45", "QuestTogether3Other", "QUESTTOGETHER3Z99" }
	addon.geographicCommsState.subscriptions.QuestTogether3Z12 = true
	addon.colors = { [4] = "general-gold", [6] = "friends-blue", [7] = "trade-pink", [9] = "other-green" }
	addon.chatFrames[1].target, addon.chatFrames[2].target = 6, 7
	for _ = 1, 30 do
		addon:UpdateAnnouncementChannelOrder()
		addon.now = addon.now + 1
	end
	Equal(table.concat(addon.channels, ","), "General,QuestTogether3ZFriends,Trade,QuestTogether3Other,questtogether,QuestTogether3Z12,"
		.. "QuestTogether3,QuestTogetherAnnounce1,QuestTogetherZ45,QUESTTOGETHER3Z99")
	for name, color in pairs({ General = "general-gold", QuestTogether3ZFriends = "friends-blue", Trade = "trade-pink",
		QuestTogether3Other = "other-green" }) do
		Equal(addon.colors[addon.API.GetChannelName(name)], color)
	end
	Equal(addon.chatFrames[1].target, "QuestTogether3ZFriends")
	Equal(addon.chatFrames[2].target, "Trade")
	Equal(addon.chatChannelOrderState.lastResult, "ordered")
	Equal(#addon.delayed, 0)
end)

QuestTogether:RegisterTest("QT slash chat emits one global mesh event and echoes only admitted text", function()
	local addon, sends, echoes = NewCommsFixture(), {}, {}
	function addon:IsRuntimeRestrictionTypeActive() return self.blocked == true end
	function addon:Emit(operation, record, routes)
		Equal(operation, "QTCHAT")
		Equal(#routes, 1)
		Equal(routes[1].distribution, "MESH")
		Equal(routes[1].scope, "global")
		sends[#sends + 1] = record.text
		return not self.failed
	end
	function addon:HandleQTMeshChat(record, sender)
		Equal(sender, self:GetPlayerFullName())
		echoes[#echoes + 1] = record.text
		return true
	end
	Equal(addon:SendQTChannelChat("Hi everyone!"), true)
	Equal(sends[1], "Hi everyone!")
	Equal(echoes[1], "Hi everyone!")
	addon.channelID = nil -- A readable channel is not necessary to send to known peers.
	Equal(addon:SendQTChannelChat("Hello again"), true)
	Equal(#echoes, 2)
	addon.failed = true
	Equal(addon:SendQTChannelChat("attempt"), false)
	Equal(#echoes, 2)
	Equal(#addon.delayed, 0)
	addon.blocked = true
	Equal(addon:SendQTChannelChat("restricted"), false)
	addon.blocked, addon.isEnabled = false, false
	Equal(addon:SendQTChannelChat("disabled"), false)
	Equal(#sends, 3)
end)

QuestTogether:RegisterTest("nearby range uses physical map proportions keeps minimum and covers entire zone", function()
	local addon = NewCommsFixture()
	UseNativeLocationModel(addon)
	addon.db = { profile = addon:DeepCopy(addon.DEFAULTS.profile) }
	addon.API.IsWarModeFeatureEnabled = function()
		return false
	end
	local remote = { mapID = 37, coordX = 60, coordY = 50 }
	Equal(addon:GetNearbyAnnouncementRange(), 25)
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), true)
	addon.db.profile.nearbyAnnouncementRange = 5
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), false)
	remote.coordX, remote.coordY = 53, 54
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), true)
	remote.coordY = 54.01
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), false)
	addon.db.profile.nearbyAnnouncementRange = 25
	remote.coordX, remote.coordY = 80, 50 -- 1200 yards on a 4000x2000 map
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), false)
	remote.coordX, remote.coordY = 50, 80 -- 600 yards along the shorter axis
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), true)
	addon.GetPlayerAnnouncementLocationInfo = function()
		return { mapID = 37, coordX = 0, coordY = 0 }
	end
	remote.coordX, remote.coordY = 100, 100
	addon.db.profile.nearbyAnnouncementRange = 100
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), true)
	remote.mapID = 38 -- Keep the requested zone-boundary rule even at Entire Zone.
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), false)
	remote.mapID, remote.coordX = 37, 101
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), false)
	addon.GetLocationPinMapWorldSize = function()
		return nil
	end
	remote.coordX, remote.coordY = 50, 50
	Equal(addon:IsAnnouncementSenderNearbyByLocation(remote), false)
end)

QuestTogether:RegisterTest(
	"nearby percentage slider validates and refreshes profiles without writing on initialization",
	function()
		local addon = NewCommsFixture()
		addon.db = { profile = addon:DeepCopy(addon.DEFAULTS.profile) }
		local writes = 0
		function addon:SetOption(key, value)
			Equal(key, "nearbyAnnouncementRange")
			self.db.profile[key] = value
			writes = writes + 1
			return true
		end
		local slider = { callbacks = {} }
		function slider:RegisterCallback(event, callback, owner)
			self.callbacks[event] = { callback, owner }
		end
		function slider:SetValue(value)
			self.value = value
			local listener = self.callbacks.OnValueChanged
			if listener then
				listener[1](listener[2], value)
			end
		end
		addon:ConfigureNearbyRangeSlider(slider)
		Equal(writes, 0)
		Equal(slider.value, 25)
		slider:SetValue(60)
		Equal(writes, 1)
		Equal(addon.db.profile.nearbyAnnouncementRange, 60)
		addon.db.profile = { nearbyAnnouncementRange = 10 }
		slider:RefreshNearbyRange()
		Equal(slider.value, 10)
		Equal(writes, 1)
		for _, invalid in ipairs({ 4, 101, -1, math.huge, "invalid", false }) do
			Equal(addon:NormalizeNearbyAnnouncementRange(invalid), nil)
		end
	end
)

QuestTogether:RegisterTest(
	"Global QT chat does not need locations while Zone Only requires fresh matching zones",
	function()
		local unexpectedCalls = 0
		local addon = NewCommsFixture()
		addon.db = { profile = addon:DeepCopy(addon.DEFAULTS.profile) }
		function addon:IsRuntimeRestricted()
			return false
		end
		function addon:IsRuntimeRestrictionTypeActive()
			return false
		end
		function addon:FindVisiblePlayerNameplateForSender()
			return nil
		end
		addon.API.GetBestMapForUnit = function()
			return 37
		end
		addon.db.profile.showChatBubbles = false
		local function Receive()
			return addon:HandleQTMeshChat({ text = "hello" }, "Friend-Realm", { distribution = "MESH" })
		end
		Equal(Receive(), true) -- Global, no known player or location
		addon.db.profile.qtChatScope = "zone_only"
		Equal(Receive(), false)
		addon.playerLocationState = { peers = { ["Friend-Realm"] = { mapID = 37, receivedAt = addon.now, mask = 3 } } }
		Equal(Receive(), true)
		local peer = addon.playerLocationState.peers["Friend-Realm"]
		peer.mapID = 38
		Equal(Receive(), false)
		peer.mapID, peer.receivedAt = 37, addon.now - 120
		Equal(Receive(), false)
		peer.receivedAt, peer.mask = addon.now, 0
		Equal(Receive(), false)
		addon.db.profile.qtChatScope = "global"
		addon.playerLocationState = nil
		addon.API.GetBestMapForUnit = function()
			unexpectedCalls = unexpectedCalls + 1
			error("Global must not read location")
		end
		Equal(Receive(), true)
		Equal(unexpectedCalls, 0)
	end
)

QuestTogether:RegisterTest(
	"nearby range and QT chat scope persist valid profile options and reject invalid choices",
	function()
		local addon = NewCommsFixture()
		addon.db = { profile = addon:DeepCopy(addon.DEFAULTS.profile) }
		Equal(addon:SetOption("nearbyAnnouncementRange", 60), true)
		Equal(addon:GetNearbyAnnouncementRange(), 60)
		Equal(addon:SetOption("nearbyAnnouncementRange", 101), false)
		Equal(addon:GetNearbyAnnouncementRange(), 60)
		Equal(addon:SetOption("qtChatScope", "zone_only"), true)
		Equal(addon:GetOption("qtChatScope"), "zone_only")
		Equal(addon:SetOption("qtChatScope", "invalid"), false)
		Equal(addon:GetOption("qtChatScope"), "zone_only")
		addon.db.profile.nearbyAnnouncementRange = "invalid"
		addon:NormalizeSettingsProfile()
		Equal(addon:GetNearbyAnnouncementRange(), 25)
	end
)

QuestTogether:RegisterTest("partner search announces only explicit off to on transitions", function()
	local addon = NewLocationReceiver()
	local announcements, broadcasts = 0, 0
	function addon:AnnounceQuestPartnerSearch()
		announcements = announcements + 1
	end
	function addon:BroadcastQuestPartnerStatus()
		broadcasts = broadcasts + 1
	end
	function addon:RefreshMinimapPartnerGlow() end
	function addon:RefreshOptionsWindow() end
	Equal(addon:SetOption("lookingForQuestPartners", false), true)
	Equal(announcements, 0)
	Equal(addon:SetOption("lookingForQuestPartners", true), true)
	Equal(announcements, 1)
	Equal(addon:SetOption("lookingForQuestPartners", true), true)
	Equal(announcements, 1)
	Equal(addon:SetOption("lookingForQuestPartners", false), true)
	Equal(announcements, 1)
	Equal(addon:SetOption("lookingForQuestPartners", "true"), false)
	Equal(announcements, 1)
	Equal(addon:SetOption("lookingForQuestPartners", true), true)
	Equal(announcements, 2)
	Equal(broadcasts, 3, "only effective changes publish status")
end)

QuestTogether:RegisterTest(
	"partner announcement cooldown leaves status changes immediate and never queues retries",
	function()
		local addon = NewLocationReceiver()
		local announcements, statuses, glows = 0, 0, 0
		function addon:SendAnnouncementWireEvent()
			announcements = announcements + 1
			return not self.failSend
		end
		function addon:BroadcastQuestPartnerStatus()
			statuses = statuses + 1
		end
		function addon:RefreshMinimapPartnerGlow()
			glows = glows + 1
		end
		function addon:RefreshOptionsWindow() end
		local function ToggleOn()
			assert(addon:SetOption("lookingForQuestPartners", false))
			assert(addon:SetOption("lookingForQuestPartners", true))
			Equal(addon:GetOption("lookingForQuestPartners"), true)
		end
		ToggleOn()
		Equal(announcements, 1)
		addon.now = 129.9
		ToggleOn()
		Equal(announcements, 1)
		Equal(statuses, 3)
		Equal(glows, 3)
		addon.qtPlayerPresenceState = nil -- Metadata lifecycle must not reset the cooldown.
		ToggleOn()
		Equal(announcements, 1)
		addon.now = 130
		ToggleOn()
		Equal(announcements, 2)
		addon.now, addon.failSend = 160, true
		ToggleOn()
		ToggleOn()
		Equal(announcements, 3)
		Equal(#addon.delayed, 0)
		-- A clock reset starts a fresh interval instead of suppressing indefinitely.
		addon.now = 1
		ToggleOn()
		Equal(announcements, 4)
	end
)

QuestTogether:RegisterTest(
	"partner search crosses the zone once through normal transport without changing quest range",
	function()
		local unexpectedCalls = 0
		local sender, receiver = NewLocationReceiver(), NewLocationReceiver()
		sender.suppressLocalAnnouncementDisplayDuringTests = false
		sender.API.UnitFullName = function()
			return "Friend", "Realm"
		end
		sender.API.UnitName = function()
			return "Friend"
		end
		sender.db.profile.lookingForQuestPartners = true
		local localMapID, remoteMapID, localWarMode = 37, 37, false
		function sender:GetPlayerAnnouncementLocationInfo()
			return { mapID = remoteMapID, zoneName = "Elwynn", coordX = 99, coordY = 99, warMode = false }
		end
		function receiver:GetPlayerAnnouncementLocationInfo()
			return { mapID = localMapID, zoneName = "Elwynn", coordX = 1, coordY = 1, warMode = localWarMode }
		end
		receiver.db.profile.nearbyAnnouncementRange = 5
		function receiver:GetLocationPinMapWorldSize()
			unexpectedCalls = unexpectedCalls + 1
			error("LFQP must not need map dimensions")
		end
		function sender:AnnounceToNonQTParty()
			unexpectedCalls = unexpectedCalls + 1
			error("partner search is a QT announcement")
		end
		function receiver:RecordQTPlayerPresence() end
		sender.db.profile.announceQuestPartners = false
		Equal(sender:AnnounceQuestPartnerSearch(), false)
		Equal(#sender.wire, 0)
		sender.db.profile.announceQuestPartners = true
		Equal(sender:AnnounceQuestPartnerSearch(), true)
		assert(#sender.printed == 1, "local partner search should print once")
		local wire = sender.wire[1][2]
		local event, command = ReadRecord(sender, wire)
		Equal(command, "ANN")
		Equal(event.eventType, "LOOKING_FOR_QUEST_PARTNERS")
		Equal(event.text, QuestTogether.Translate("Looking for questing partners") .. " :)")
		Equal(event.iconAsset, "Interface\\AddOns\\QuestTogether\\Media\\QuestTogetherIcon")
		local iconTag = receiver:GetAnnouncementIconChatTag(event.eventType, 14, event.iconAsset, event.iconKind)
		assert(
			iconTag:find("QuestTogetherPartnerIcon", 1, true),
			"LFQP uses local glow artwork with a legacy-safe wire icon"
		)
		receiver:OnCommReceived(sender.commPrefix, wire, "WHISPER", "Friend-Realm", 7, receiver.announcementChannelName)
		receiver:OnCommReceived(sender.commPrefix, wire, "PARTY", "Friend-Realm")
		assert(#receiver.printed == 1, "remote partner search should print once across routes")
		Equal(receiver.printed[1], QuestTogether.Translate("Looking for questing partners") .. " :)")
		event.eventType = "QUEST_PROGRESS"
		Equal(receiver:HandleAnnouncementEvent(event, false), false)
		event.eventType = "LOOKING_FOR_QUEST_PARTNERS"
		localMapID = 38
		Equal(receiver:HandleAnnouncementEvent(event, false), false)
		localMapID, localWarMode = 37, true
		Equal(receiver:HandleAnnouncementEvent(event, false), false)
		localWarMode = false
		receiver.db.profile.showProgressFor = "party_only"
		Equal(receiver:HandleAnnouncementEvent(event, false), false)
		receiver.db.profile.showProgressFor = "party_nearby"
		receiver.db.profile.announceQuestPartners = false
		Equal(receiver:HandleAnnouncementEvent(event, false), false)
		receiver.db.profile.announceQuestPartners = true
		function receiver:IsIgnoredPlayerName()
			return true
		end
		Equal(receiver:HandleAnnouncementEvent(event, false), false)
		Equal(#receiver.printed, 1)
		local count = #sender.wire
		sender.isEnabled = false
		Equal(sender:AnnounceQuestPartnerSearch(), false)
		sender.isEnabled = true
		function sender:IsRuntimeRestricted()
			return true
		end
		Equal(sender:AnnounceQuestPartnerSearch(), false)
		function sender:IsRuntimeRestricted()
			return false
		end
		sender.db.profile.lookingForQuestPartners = false
		Equal(sender:AnnounceQuestPartnerSearch(), false)
		Equal(#sender.wire, count)
		-- Sharing disabled still redacts location; the new event cannot bypass it.
		sender.now = sender.now + 30
		sender.db.profile.lookingForQuestPartners = true
		sender.db.profile.sharePlayerLocation = false
		Equal(sender:AnnounceQuestPartnerSearch(), true)
		local privateEvent = ReadRecord(sender, sender.wire[#sender.wire][2])
		Equal(privateEvent.mapID, "")
		Equal(privateEvent.coordX, "")
		Equal(unexpectedCalls, 0)
	end
)

QuestTogether:RegisterTest("ping localizes available identity and zone while preserving sender fallback", function()
	local a = NewCommsFixture()
	function a:IsRuntimeRestricted()
		return self.blocked == true
	end
	a.API.GetLocalizedClassName = function(id)
		if id == "MAGE" then
			return "Local Mage"
		end
	end
	a.API.GetMapInfo = function(id)
		if id == 37 then
			return { name = "Local Forest" }
		end
	end
	a.API.GetLocalizedRaceName = function(id)
		if id == 3 then
			return "Local Dwarf"
		end
	end
	a.nearbyStreamState = { capabilities = { ["Remote-Realm"] = { receivedAt = a.now, raceID = 3 } } }
	local pong = {
		senderName = "Remote-Realm",
		className = "Magier",
		classFile = "MAGE",
		raceName = "Zwerg",
		zoneName = "Wald",
		mapID = 37,
	}
	local text = a:BuildPingResponseMessage(pong)
	assert(
		text:find("Local Mage", 1, true) and text:find("Local Forest", 1, true) and text:find("Local Dwarf", 1, true)
	)
	assert(not text:find("Magier", 1, true) and not text:find("Zwerg", 1, true) and not text:find("Wald", 1, true))
	a.API.GetLocalizedClassName, a.API.GetMapInfo, a.API.GetLocalizedRaceName =
		function() end, function() end, function() end
	text = a:BuildPingResponseMessage(pong)
	assert(text:find("Magier", 1, true) and text:find("Zwerg", 1, true) and text:find("Wald", 1, true))
	a.blocked = true
	a.API.GetLocalizedClassName, a.API.GetMapInfo =
		function()
			error("restricted lookup")
		end, function()
			error("restricted lookup")
		end
	text = a:BuildPingResponseMessage(pong)
	assert(text:find("Magier", 1, true) and text:find("Wald", 1, true))
end)

QuestTogether:RegisterTest("compare completion matches native tracker and survives wire encoding", function()
	for _, native in ipairs({ true, false }) do
		local a = NewSnapshotComparisonFixture()
		a.GetQuestShareableStatusLabel = function()
			return "Yes"
		end
		a.API.GetQuestLogInfo = function()
			return { questID = 123, title = "Delivery quest", isComplete = not native }
		end
		a.API.IsQuestComplete = function(id)
			Equal(id, 123)
			return native
		end
		local entry = a:BuildQuestCompareEntries()[1]
		Equal(entry.isComplete, native)
		Equal(assert(a:CopyCommRecord("QCENTRY", entry)).isComplete, native)
	end
end)
QuestTogether:RegisterTest("compare completion falls back safely when native data cannot be read", function()
	for _, value in ipairs({ "missing", "nil", "invalid", "throws", "inaccessible" }) do
		local addon = NewSnapshotComparisonFixture()
		function addon:GetQuestShareableStatusLabel()
			return "Yes"
		end
		addon.API.GetQuestLogInfo = function()
			return { questID = 123, title = "Ready quest", isComplete = true }
		end
		local unreadable = {}
		function addon:CanAccessValue(v)
			return v ~= unreadable
		end
		if value ~= "missing" then
			addon.API.IsQuestComplete = function()
				if value == "throws" then
					error("unavailable")
				end
				if value == "invalid" then
					return "false"
				end
				if value == "inaccessible" then
					return unreadable
				end
			end
		end
		Equal(addon:BuildQuestCompareEntries()[1].isComplete, true)
		function addon:IsWorkBlocked()
			return true
		end
		addon.API.IsQuestComplete = function()
			error("restricted native read")
		end
		Equal(addon:BuildQuestCompareEntries(), nil)
	end
end)

QuestTogether:RegisterTest("immutable snapshot identity and full UTF8 titles cross bounded shared fragments", function()
	local a = NewCommsFixture()
	local title = string.rep("é", 200)
	local response = {
		requestId = "comparison",
		snapshotId = "snapshot-1",
		revision = "revision-1",
		count = 1,
		entries = { { questId = 1, questTitle = title } },
	}
	local frames = assert(
		a:BuildCommFrames(
			"QCRS",
			response,
			{ session = "100-1234", messageId = "1", requestId = "comparison", stamp = 1800000000 }
		)
	)
	assert(#frames > 1)
	for _, wire in ipairs(frames) do
		assert(#wire <= 255)
	end
	local decoded = ReadRecord(a, frames)
	Equal(decoded.snapshotId, response.snapshotId)
	Equal(decoded.entries[1].questTitle, title)
	Equal(a:EncodeCommRecord("QCRS", { requestId = "comparison", count = 0, entries = {} }), nil)
end)

QuestTogether:RegisterTest("own bubble policy applies equally to announcements and QT chat without affecting logs or publication", function()
	local a = NewCommsFixture()
	a.db = { profile = a:DeepCopy(a.DEFAULTS.profile), global = {} }
	a.suppressLocalAnnouncementDisplayDuringTests = false
	local grouped, personal, remote, sent, partySent = false, 0, 0, 0, 0
	local plate = {}
	a.API.IsInAnyGroup = function() return grouped end
	function a:IsSelfSender(name) return name == "MyPlayer-Realm" end
	function a:IsRuntimeRestrictionTypeActive() return false end
	function a:ObserveLocalQuestFocusProgress() end
	function a:SendAnnouncementWireEvent() sent = sent + 1; return true end
	function a:AnnounceToNonQTParty() partySent = partySent + 1; return true end
	function a:FindVisiblePlayerNameplateForSender() return plate end
	function a:PlayAudioCue() end
	function a:LocalizeAnnouncementEvent(data) return data.text end
	function a:ShowAnnouncementBubbleOnUnitNameplate(unit)
		Equal(unit, "player")
		personal = personal + 1
	end
	function a:ShowAnnouncementBubbleOnNameplate(frame)
		Equal(frame, plate)
		remote = remote + 1
	end
	local function Chat(sender)
		return a:HandleQTMeshChat({ text = "Hello!" }, sender, { distribution = "MESH" })
	end
	local event = Event("New own progress")
	event.senderName = "MyPlayer-Realm"
	for index, case in ipairs({
		{ "always", false, true, true },
		{ "always", true, true, true },
		{ "solo", false, true, true },
		{ "solo", true, true, false },
		{ "party", false, true, false },
		{ "party", true, true, true },
		{ "party", true, false, false },
		{ "hidden", false, true, false },
		{ "hidden", true, true, false },
		{ "always", false, false, false },
		{ "solo", false, true, true }, -- leaving a group permits a new event
	}) do
		a.db.profile.ownChatBubbleMode, grouped, a.db.profile.showChatBubbles = case[1], case[2], case[3]
		local oldPersonal, oldRemote, oldLogs = personal, remote, #a.printed
		Equal(a:DispatchAnnouncementEvent(event), true)
		Equal(Chat("MyPlayer-Realm"), true)
		Equal(personal - oldPersonal, case[4] and 2 or 0)
		Equal(#a.printed - oldLogs, 2, "own mode must not hide chat logs")
		Equal(sent, index)
		Equal(partySent, index)
		Equal(a:HandleAnnouncementEvent(Event("Other player's progress"), false, true), true)
		Equal(Chat("Friend-Realm"), true)
		Equal(remote - oldRemote, case[3] and 2 or 0)
	end
	Equal(#a.delayed, 0, "own visibility must not schedule network or replay work")
end)

local function SharedComparisonSnapshotFixture(count)
	local a = NewCommsFixture()
	a.db = { profile = {} }
	a.rows, a.rowReads = {}, 0
	for id = 1, count do a.rows[id] = { questID = id, title = "Quest " .. id, isComplete = false } end
	function a:IsWorkBlocked() return self.blocked == true end
	function a:GetQuestShareableStatusLabel() return "No" end
	a.API.GetNumQuestLogEntries = function() return #a.rows end
	a.API.GetQuestLogInfo = function(index)
		a.rowReads = a.rowReads + 1
		return a.rows[index]
	end
	InstallResponseClock(a)
	return a
end

QuestTogether:RegisterTest("comparison snapshots share one native log capture across simultaneous responders", function()
	local a = SharedComparisonSnapshotFixture(100)
	for index = 1, 16 do
		assert(ReceiveComparison(a, "shared-" .. index, { requesterName = "Viewer" .. index .. "-Realm" }))
	end
	Equal(a.rowReads, 100)
	Equal(#a.responses, 16)
	local revision = a.responses[1].record.revision
	for _, response in ipairs(a.responses) do
		Equal(response.record.count, 100)
		Equal(response.record.revision, revision)
	end
	local first = a:BuildRevisionedQuestCompareEntries()
	Equal(a:BuildRevisionedQuestCompareEntries(), first)
	Equal(a.rowReads, 100)
	-- An unchanged native refresh retains its revision after the bounded reuse
	-- interval, while still sampling native state once for the next readers.
	a.now = a.now + 1
	Equal(a:BuildRevisionedQuestCompareEntries(), first)
	Equal(a.rowReads, 200)
end)

QuestTogether:RegisterTest("comparison snapshot details reuse ownership but always read fresh objectives", function()
	local a = SharedComparisonSnapshotFixture(100)
	local counter, reads = 1, 0
	function a:ReadQuestCompareObjectives(id)
		Equal(id, 42)
		reads = reads + 1
		return { { questId = id, objectiveIndex = 1, text = "Wolves", current = counter, required = 10 } }
	end
	local summary = assert(a:BuildRevisionedQuestCompareEntries())
	local first = a:BuildRevisionedQuestCompareEntries(42)[1]
	counter = 2
	local second = a:BuildQuestCompareResponseEntries(42)[1]
	Equal(a.rowReads, 100)
	Equal(reads, 2)
	Equal(first.objectives[1].current, 1)
	Equal(second.objectives[1].current, 2)
	Equal(summary[42].objectives, nil)
	Equal(a.questCompareSnapshot.entries[42].objectives, nil)
	second.questTitle = "Changed by consumer"
	Equal(a:BuildQuestCompareResponseEntries(42)[1].questTitle, "Quest 42")
	Equal(#a:BuildQuestCompareResponseEntries(101), 0)
end)

QuestTogether:RegisterTest("comparison snapshot invalidation cannot certify unreadable or restricted native state", function()
	local a = SharedComparisonSnapshotFixture(2)
	local before = assert(a:BuildRevisionedQuestCompareEntries())
	a.rows[2].questID = nil
	a:InvalidateQuestCompareSnapshot()
	for _ = 1, 16 do Equal(a:BuildRevisionedQuestCompareEntries(), nil) end
	Equal(a.rowReads, 4) -- The incomplete attempt is shared only within this tick.
	a.rows[2].questID = 2
	a.rows[2].title = "Updated title"
	a.now = a.now + 0.01
	local after = assert(a:BuildRevisionedQuestCompareEntries())
	Equal(after[2].questTitle, "Updated title")
	assert(after.revision ~= before.revision)
	Equal(a.rowReads, 6)
	a.blocked = true
	local entries, reason = a:BuildRevisionedQuestCompareEntries()
	Equal(entries, nil)
	Equal(reason, "restricted")
	Equal(a.rowReads, 6)
	a.blocked = false
	Equal(a:BuildRevisionedQuestCompareEntries(), after)
	-- Invalidation during a native read must not publish an intermediate log.
	a:InvalidateQuestCompareSnapshot()
	local get = a.API.GetQuestLogInfo
	a.API.GetQuestLogInfo = function(index)
		if index == 2 then a:InvalidateQuestCompareSnapshot() end
		return get(index)
	end
	entries, reason = a:BuildRevisionedQuestCompareEntries()
	Equal(entries, nil)
	Equal(reason, "pending")
	Equal(a.questCompareSnapshot, nil)
	a.API.GetQuestLogInfo = function(index)
		if index == 2 then a.blocked = true end
		return get(index)
	end
	entries, reason = a:BuildRevisionedQuestCompareEntries()
	Equal(entries, nil)
	Equal(reason, "restricted")
	Equal(a.questCompareSnapshot, nil)
end)

QuestTogether:RegisterTest("comparison objective reads cannot return retired or newly restricted summaries", function()
	for _, boundary in ipairs({ "restricted", "event", "profile", "world", "clock" }) do
		local a = SharedComparisonSnapshotFixture(1)
		assert(a:BuildRevisionedQuestCompareEntries())
		function a:ReadQuestCompareObjectives()
			if boundary == "restricted" then self.blocked = true
			elseif boundary == "event" then self:InvalidateQuestCompareSnapshot()
			elseif boundary == "profile" then self.db.profile = {}
			elseif boundary == "world" then self.commsWorldGeneration = (self.commsWorldGeneration or 0) + 1
			else self.now = self.now - 1 end
			return {}
		end
		local entries, reason = a:BuildQuestCompareResponseEntries(1)
		Equal(entries, nil)
		Equal(reason, boundary == "restricted" and "restricted" or "pending")
	end
end)

QuestTogether:RegisterTest("comparison snapshot index hints avoid cold searches and validate reordered native rows", function()
	local a = SharedComparisonSnapshotFixture(100)
	local searches, objectiveReads = 0, 0
	a.API.GetQuestLogIndexForQuestID = function(id)
		searches = searches + 1
		for index = 1, #a.rows do
			if a.API.GetQuestLogInfo(index).questID == id then return index end
		end
	end
	a.API.GetNumQuestLeaderBoards = function(index)
		Equal(a.rows[index].questID, 42)
		return 1
	end
	a.API.GetQuestObjectiveInfo = function(id, objectiveIndex, _, index)
		Equal(id, 42)
		Equal(objectiveIndex, 1)
		Equal(a.rows[index].questID, id)
		objectiveReads = objectiveReads + 1
		return "Wolves", "monster", false, 2, 5
	end
	local summary = assert(a:BuildRevisionedQuestCompareEntries())
	Equal(summary[42].questLogIndex, nil)
	Equal(a.questCompareSnapshot.entries[42].questLogIndex, nil)
	Equal(a.questCompareSnapshot.questLogIndices[42], 42)
	local detail = a:BuildQuestCompareResponseEntries(42)[1]
	Equal(detail.objectives[1].current, 2)
	Equal(detail.questLogIndex, nil)
	Equal(searches, 0)
	Equal(a.rowReads, 102) -- One capture, then two native identity checks.
	a.rows[42], a.rows[84] = a.rows[84], a.rows[42]
	detail = a:BuildQuestCompareResponseEntries(42)[1]
	Equal(detail.questId, "42")
	Equal(detail.objectives[1].required, 5)
	Equal(objectiveReads, 2)
	Equal(searches, 1) -- A stale hint must use the current native position.
end)

QuestTogether:RegisterTest("comparison snapshot cache follows quest events profiles world and monotonic time", function()
	local a = SharedComparisonSnapshotFixture(1)
	a.onQuestLogUpdate = {}
	function a:OnPartyQuestLogChanged() end
	function a:ScheduleQuestStateRefreshWork() end
	function a:ScheduleQuestLogTaskDrain() end
	function a:ScheduleTaskAreaRefresh() end
	function a:GetRuntimeFlag() return false end
	local function Title(value)
		a.rows[1].title = value
		Equal(a:BuildRevisionedQuestCompareEntries()[1].questTitle, value)
	end
	Title("Initial")
	a:QUEST_LOG_UPDATE()
	Title("Log event")
	a:UNIT_QUEST_LOG_CHANGED(nil, "player")
	Title("Objective event")
	Equal(a.rowReads, 3)
	a:UNIT_QUEST_LOG_CHANGED(nil, "party1")
	Equal(a:BuildRevisionedQuestCompareEntries()[1].questTitle, "Objective event")
	Equal(a.rowReads, 3)
	a.db.profile = {}
	Title("New profile")
	a.commsWorldGeneration = (a.commsWorldGeneration or 0) + 1
	Title("New world")
	a.now = a.now - 1
	Title("Rewound clock")
	a:EndCommunicationSession()
	Equal(a.questCompareSnapshot, nil)
	Equal(a.questCompareLocalRevision, nil)
	Title("Ended world")
	Equal(a.rowReads, 7)
end)

QuestTogether:RegisterTest("explicit comparison refresh samples native changes before quest events arrive", function()
	local a = SharedComparisonSnapshotFixture(2)
	local previous = assert(a:BuildRevisionedQuestCompareEntries())
	a.rows[1].isComplete = true
	a.rows[2].title = "Changed before native event"
	a.now = a.now + 0.1
	assert(ReceiveComparison(a, "manual-refresh"))
	Equal(a.responses[1].record.entries[1].isComplete, true)
	Equal(a.responses[1].record.entries[2].questTitle, "Changed before native event")
	assert(a.responses[1].record.revision ~= previous.revision)
	Equal(a.rowReads, 4)
	assert(ReceiveComparison(a, "another-viewer", { requesterName = "Other-Realm" }))
	Equal(a.rowReads, 4, "simultaneous foreground requests still share the refreshed capture")
end)

_G.QuestTogether:RecordTestModule("scripts/regression_comms.lua")
