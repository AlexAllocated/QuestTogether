local L = _G.QuestTogether.Translate
--[[
QuestTogether Announcement Communication Layer

This file handles lightweight announcement events over group routes and the
public whisper mesh. Custom channels provide peer directories only.
Local quest events are always published. Each receiving client applies its own
display preferences when deciding whether to render bubbles or print chat logs.
]]

local QuestTogether = _G.QuestTogether

local ANNOUNCEMENT_WIRE_VERSION = 2
local ANNOUNCEMENT_MAX_TEXT_LENGTH = 220
local ANNOUNCEMENT_CHANNEL_FILTER_EVENTS = {
	"CHAT_MSG_CHANNEL",
	"CHAT_MSG_CHANNEL_NOTICE",
	"CHAT_MSG_CHANNEL_NOTICE_USER",
}
local GROUP_ANNOUNCEMENT_DISTRIBUTIONS = {
	PARTY = true,
	RAID = true,
	INSTANCE_CHAT = true,
}
local Emotes = QuestTogether.FriendlyEmotes
local raw_issecretvalue = type(issecretvalue) == "function" and issecretvalue or nil

local function IsSecretValue(value)
	if not raw_issecretvalue then
		return false
	end
	return raw_issecretvalue(value) and true or false
end

local function SafeAddonString(addon, value, fallback)
	if addon and addon.SafeToString then
		return addon:SafeToString(value, fallback or "")
	end

	if IsSecretValue(value) then
		return fallback or ""
	end

	local valueType = type(value)
	if valueType == "string" or valueType == "number" or valueType == "boolean" or valueType == "nil" then
		return tostring(value)
	end

	local ok, textValue = pcall(tostring, value)
	if ok then
		return textValue
	end
	return fallback or ""
end

local function SafePrimitiveString(addon, value, fallback)
	if addon and addon.CanAccessValue and not addon:CanAccessValue(value) then
		return fallback or ""
	end

	local valueType = type(value)
	if valueType == "string" or valueType == "number" or valueType == "boolean" then
		return tostring(value)
	end

	return fallback or ""
end

local function SafeTrimAddonString(addon, value, fallback)
	if addon and addon.SafeTrimString then
		return addon:SafeTrimString(value, fallback or "")
	end
	return SafeAddonString(addon, value, fallback or "")
end

local function SafeChannelNumber(addon, value)
	if addon and addon.SafeToNumber then
		return addon:SafeToNumber(value)
	end

	if IsSecretValue(value) then
		return nil
	end

	local numberValue = tonumber(value)
	if type(numberValue) ~= "number" then
		return nil
	end

	return numberValue
end

local function MatchesAnnouncementChannelName(addon, value)
	value = SafeTrimAddonString(addon, value, "")
	if value == "" then
		return false
	end

	local channelName = SafeAddonString(addon, addon.announcementChannelName or "", "")
	if channelName == "" then
		return false
	end

	if value == channelName then
		return true
	end

	local base = string.match(value, "^%d+%.%s+(.+)$") or value
	base = string.lower(base)
	return base == string.lower(channelName)
end

local function SafeNumber(addon, value)
	if addon and addon.SafeToNumber then
		return addon:SafeToNumber(value)
	end

	if IsSecretValue(value) then
		return nil
	end

	local numberValue = tonumber(value)
	if type(numberValue) ~= "number" then
		return nil
	end

	return numberValue
end

-- Lua's substring limit is measured in bytes. Preserve complete UTF-8 code
-- points when shortening local text or fitting escaped text into a wire packet.
local function TruncateUtf8(text, maxBytes)
	if #text <= maxBytes then
		return text
	end
	local nextIndex = math.max(0, maxBytes) + 1
	while nextIndex > 1 do
		local byte = string.byte(text, nextIndex)
		if not byte or byte < 128 or byte >= 192 then
			break
		end
		nextIndex = nextIndex - 1
	end
	return string.sub(text, 1, nextIndex - 1)
end

function QuestTogether:SanitizeAnnouncementText(text)
	local sanitized = SafeTrimAddonString(self, text, "")
	return TruncateUtf8(sanitized, ANNOUNCEMENT_MAX_TEXT_LENGTH)
end

function QuestTogether:GetAnnouncementServerTime()
	local getter = self.API and self.API.GetServerTime
	if type(getter) ~= "function" then
		return nil
	end
	local ok, value = pcall(getter)
	local now = ok and SafeNumber(self, value) or nil
	return now and now >= 1000000000 and now < 100000000000 and now == math.floor(now) and now or nil
end

function QuestTogether:SanitizeAnnouncementExtraData(extraData)
	local sanitized = {}
	if type(extraData) ~= "table" or not self:CanAccessTable(extraData) then
		return sanitized
	end

	local iconAsset = SafePrimitiveString(self, extraData.iconAsset, "")
	local iconKind = SafePrimitiveString(self, extraData.iconKind, "")
	local emoteToken = SafePrimitiveString(self, extraData.emoteToken, "")
	local facts = SafePrimitiveString(self, extraData.eventFacts, "")
	if self.DecodeAnnouncementFacts and self:DecodeAnnouncementFacts(facts) then
		sanitized.eventFacts = facts
	end
	if iconAsset ~= "" then
		sanitized.iconAsset = iconAsset
	end
	if iconKind ~= "" then
		sanitized.iconKind = iconKind
	end
	if emoteToken ~= "" then
		sanitized.emoteToken = emoteToken
	end

	return sanitized
end

function QuestTogether:SanitizeAnnouncementEventData(eventData)
	if type(eventData) ~= "table" or not self:CanAccessTable(eventData) then
		return nil
	end

	local eventType = SafePrimitiveString(self, eventData.eventType, "")
	local senderName = SafePrimitiveString(self, eventData.senderName, "")
	local text = self:SanitizeAnnouncementText(eventData.text)
	if eventType == "" or senderName == "" or text == "" then
		return nil
	end

	local sanitizedExtraData = self:SanitizeAnnouncementExtraData(eventData)
	local normalizedQuestId = self.NormalizeQuestID and self:NormalizeQuestID(eventData.questId) or nil
	local numericCoordX = self.SafeToNumber and self:SafeToNumber(eventData.coordX) or nil
	local numericCoordY = self.SafeToNumber and self:SafeToNumber(eventData.coordY) or nil
	local numericMapID = SafeNumber(self, eventData.mapID)
	if numericMapID and (numericMapID <= 0 or numericMapID ~= math.floor(numericMapID)) then
		numericMapID = nil
	end
	local eventId = SafePrimitiveString(self, eventData.eventId, "")
	if #eventId > 64 or not eventId:match("^%d+%-%d+%-%d+$") then
		eventId = ""
	end
	local normalizedWarMode = nil
	local occurredAt = SafeNumber(self, eventData.occurredAt)
	if
		occurredAt and (occurredAt < 1000000000 or occurredAt >= 100000000000 or occurredAt ~= math.floor(occurredAt))
	then
		occurredAt = nil
	end
	if self.NormalizeAnnouncementWarModeValue then
		normalizedWarMode = self:NormalizeAnnouncementWarModeValue(eventData.warMode)
	end

	return {
		version = SafeNumber(self, eventData.version) or ANNOUNCEMENT_WIRE_VERSION,
		occurredAt = occurredAt,
		eventId = eventId,
		eventType = SafePrimitiveString(self, eventType, ""),
		senderGUID = SafePrimitiveString(self, eventData.senderGUID, ""),
		classFile = SafePrimitiveString(self, eventData.classFile, ""),
		senderName = senderName,
		text = text,
		questId = normalizedQuestId and SafePrimitiveString(self, normalizedQuestId, "") or "",
		iconAsset = sanitizedExtraData.iconAsset or "",
		iconKind = sanitizedExtraData.iconKind or "",
		zoneName = SafePrimitiveString(self, eventData.zoneName, ""),
		coordX = numericCoordX and string.format("%.1f", numericCoordX) or "",
		coordY = numericCoordY and string.format("%.1f", numericCoordY) or "",
		warMode = normalizedWarMode == nil and "" or (normalizedWarMode and "1" or "0"),
		emoteToken = sanitizedExtraData.emoteToken or "",
		eventFacts = sanitizedExtraData.eventFacts or "",
		mapID = numericMapID and SafePrimitiveString(self, numericMapID, "") or "",
	}
end

function QuestTogether:GetAnnouncementChannelLocalID(channelName)
	if not self.API or not self.API.GetChannelName then
		return nil
	end

	local localID = self.API.GetChannelName(channelName or self.announcementChannelName)
	local numericLocalID = SafeChannelNumber(self, localID)
	if numericLocalID and numericLocalID > 0 then
		return numericLocalID
	end

	return nil
end

function QuestTogether:GetGroupAnnouncementDistribution()
	if self.API and self.API.IsInInstanceGroup and self.API.IsInInstanceGroup() then
		return "INSTANCE_CHAT"
	end
	if self.API and self.API.IsInRaid and self.API.IsInRaid() then
		return "RAID"
	end
	if self.API and self.API.IsInParty and self.API.IsInParty() then
		return "PARTY"
	end
	return nil
end

function QuestTogether:GetAnnouncementWireRoutes()
	local groupedDistribution = self:GetGroupAnnouncementDistribution()
	local routes = {}
	if groupedDistribution then
		routes[#routes + 1] = {
			distribution = groupedDistribution,
			target = nil,
			requiresChannelJoin = false,
		}
	end
	if self:IsPublicSharingAllowed() then routes[#routes + 1] = { distribution = "MESH", scope = "global" } end
	return routes
end

function QuestTogether:GetCommsDiagnostics()
	local runtime = self:GetRuntimeWorkStateStore()
	runtime.commsDiagnostics = runtime.commsDiagnostics or {}
	return runtime.commsDiagnostics
end

-- Fixed command buckets keep unknown traffic from growing diagnostic state.
function QuestTogether:RecordCommsTraffic(kind, message, result)
	local diagnostics = self:GetCommsDiagnostics()
	local now = SafeNumber(self, self.API.GetTime and self.API.GetTime())
	diagnostics.trafficStartedAt = diagnostics.trafficStartedAt or now
	diagnostics.trafficObservedAt = now
	diagnostics.traffic = diagnostics.traffic or {}
	local command = message:match("^3|([^|]+)|")
	command = self:GetCommOperation(command) and command or "OTHER"
	local bucket = diagnostics.traffic[command] or {}
	diagnostics.traffic[command] = bucket
	bucket[kind] = (bucket[kind] or 0) + 1
	bucket[kind .. "Bytes"] = (bucket[kind .. "Bytes"] or 0) + #message
	if result == 3 or result == 8 then
		bucket.throttled = (bucket.throttled or 0) + 1
	end
end

function QuestTogether:RecordAnnouncementLatency(eventData)
	local now = self:GetAnnouncementServerTime()
	local age = now and eventData.occurredAt and now - eventData.occurredAt or nil
	local diagnostics = self:GetCommsDiagnostics()
	-- These are sender-reported, second-resolution timestamps, not trusted
	-- network telemetry. Future or implausibly old values remain unknown.
	if age and age >= 0 and age <= 86400 then
		diagnostics.announcementAgeSamples = (diagnostics.announcementAgeSamples or 0) + 1
		diagnostics.announcementAgeTotal = (diagnostics.announcementAgeTotal or 0) + age
		diagnostics.announcementAgeMax = math.max(diagnostics.announcementAgeMax or 0, age)
		diagnostics.announcementAgeLast = age
	else
		age = nil
		diagnostics.announcementAgeUnknown = (diagnostics.announcementAgeUnknown or 0) + 1
	end
	self:Debugf(
		"comms",
		"announcement age sender=%s event=%s reportedAgeSeconds=%s",
		eventData.senderName,
		eventData.eventType,
		age and tostring(age) or "unknown"
	)
end

function QuestTogether:RecordCommsDiagnostic(kind, detail)
	local diagnostics = self:GetCommsDiagnostics()
	if kind == "suppressedAnnouncements" then
		local bucket = detail and detail:match("^scope ") and "byScope" or "byOption"
		diagnostics[bucket] = (diagnostics[bucket] or 0) + 1
	end
	diagnostics[kind] = (diagnostics[kind] or 0) + 1
	if kind == "failedRoutes" or kind == "invalidMessages" or kind == "serverChannelRefusals" or kind == "whisperUnavailable" then
		diagnostics.lastFailure = detail
	end
	-- Keep every display decision: these are needed to explain a user's bubble.
	-- Sample transport chatter, while retaining its exact aggregate counters.
	local count = diagnostics[kind]
	if kind == "acceptedAnnouncements" or kind == "suppressedAnnouncements" or count <= 5 or count % 100 == 0 then
		self:Debugf("comms", "%s count=%d %s", kind, count, detail or "")
	end
end

-- Channel membership is a discovery directory, never a data-delivery route.
-- A refusal can delay a missing directory join; it says nothing about whisper
-- delivery and must not discard an otherwise readable member list.
function QuestTogether:CHAT_MSG_CHANNEL_NOTICE(_, notice, _, _, channelName, _, _, _, _, channelBaseName)
	if not self.isEnabled or self.isLoggingOut or not self:CanAccessValue(notice)
		or notice ~= "NOT_ALLOWED_IN_CHANNEL" then
		return false
	end
	local name = self:SafeTrimString(channelBaseName, "")
	if name == "" then name = self:SafeTrimString(channelName, "") end
	name = name:gsub("^%d+%.%s+", "")
	if not MatchesAnnouncementChannelName(self, name) and not self:IsGeographicChannelName(name) then
		return false
	end
	self:RecordMeshDirectoryRefusal(name)
	self:RecordCommsDiagnostic("meshDirectoryRefusals", "directory=" .. name .. " notice=NOT_ALLOWED_IN_CHANNEL")
	return true
end

function QuestTogether:AnnouncementChannelChatFilter(_, _, ...)
	-- Only channel metadata identifies this channel. Scanning message text and
	-- player names both hides unrelated conversations and touches secret data.
	return MatchesAnnouncementChannelName(self, select(4, ...))
		or MatchesAnnouncementChannelName(self, select(9, ...))
		or self:IsGeographicChannelName(select(4, ...))
		or self:IsGeographicChannelName(select(9, ...))
end

function QuestTogether:RegisterAnnouncementChannelChatFilters()
	if self.announcementChannelChatFiltersRegistered then
		return
	end
	if not self.API or not self.API.AddMessageEventFilter then
		return
	end

	self.announcementChannelChatFilterFunc = self.announcementChannelChatFilterFunc
		or function(...)
			return QuestTogether:AnnouncementChannelChatFilter(...)
		end

	for _, eventName in ipairs(ANNOUNCEMENT_CHANNEL_FILTER_EVENTS) do
		self.API.AddMessageEventFilter(eventName, self.announcementChannelChatFilterFunc)
	end
	self.announcementChannelChatFiltersRegistered = true
end

function QuestTogether:UnregisterAnnouncementChannelChatFilters()
	if not self.announcementChannelChatFiltersRegistered then
		return
	end
	if not self.API or not self.API.RemoveMessageEventFilter or not self.announcementChannelChatFilterFunc then
		self.announcementChannelChatFiltersRegistered = nil
		return
	end

	for _, eventName in ipairs(ANNOUNCEMENT_CHANNEL_FILTER_EVENTS) do
		self.API.RemoveMessageEventFilter(eventName, self.announcementChannelChatFilterFunc)
	end
	self.announcementChannelChatFiltersRegistered = nil
end

-- Offline-recipient notices identify a player, but not the originating send.
-- Correlate only actual native QT whispers, and fail open for ordinary whispers
-- to that player. Keep the decision across chat frames; filters are not a queue
-- of one-use events, and can run before or after our event handler.
local WHISPER_NOTICE_SECONDS, WHISPER_UNAVAILABLE_SECONDS = 120, 60
local WHISPER_TARGET_LIMIT, WHISPER_PRIVATE_RESERVE = 128, 16
local WHISPER_FILTER_RETRY_SECONDS = 5
local WHISPER_OBSERVER_METRICS = {
	"filterInvocations", "filterSuppressed", "filterPassed", "filterErrors", "filterRegistrationFailures",
	"filterMatched", "filterOrdinary", "filterOrdinaryUnknown", "filterUntracked", "filterExpired",
	"filterUnavailable", "filterInaccessible", "filterUnsupportedFormat", "cleanupErrors", "noticeLogErrors",
}
local WHISPER_FILTER_DECISIONS = {
	matched = "filterMatched", ordinary = "filterOrdinary", ordinaryUnknown = "filterOrdinaryUnknown",
	untracked = "filterUntracked", expired = "filterExpired", unavailableFilter = "filterUnavailable",
	inaccessible = "filterInaccessible", unsupportedFormat = "filterUnsupportedFormat",
}
local function CountWhisperObserver(s, key)
	if not s then return end
	s.observerMetrics = s.observerMetrics or {}
	s.observerMetrics[key] = math.min(2147483647, (s.observerMetrics[key] or 0) + 1)
end
local function WhisperNow(a)
	return a:SafeToNumber(a.API and a.API.GetTime and a.API.GetTime()) or 0
end
local function WhisperName(a, value)
	if not a:CanAccessValue(value) or type(value) ~= "string" or #value > 120 or value:find("[%c|,:]") then
		return nil
	end
	local name = a:NormalizeMemberName(value)
	if not a:CanAccessValue(name) or type(name) ~= "string" or name == "" or #name > 120
		or name:find("[%c|,:]") then return nil end
	return name
end
local function WhisperState(a, create)
	-- Native notices and ordinary whisper intent belong to the UI lifetime,
	-- not a transport generation. Loading screens/disable cannot retract sends
	-- already accepted by the engine or retire the observer protecting humans.
	local s = rawget(a, "addonWhisperState")
	if not s and create then
		s = { targets = {}, ordinary = {} }
		a.addonWhisperState = s
	end
	return s
end
local function WhisperRoutingCurrent(a, s, row, now, exactAttempt)
	local transport = rawget(a, "transportState")
	return WhisperState(a) == s and transport ~= nil and a.isEnabled and not a.isLoggingOut
		and not transport.departing and row.transport == transport and row.generation == transport.generation
		and s.targets[row.name:lower()] == row and now >= row.at and now < row.at + WHISPER_NOTICE_SECONDS
		and (exactAttempt or not (row.olderLifetimeUntil and now < row.olderLifetimeUntil))
end
local function ApplyWhisperUnavailable(a, s, row, key, now, exactAttempt)
	if not WhisperRoutingCurrent(a, s, row, now, exactAttempt) or row.replied or row.unavailableUntil then return end
	-- Install the barrier before cancelling transfers: their cleanup and
	-- completion callbacks can themselves try to send more packets.
	row.unavailableUntil = now + WHISPER_UNAVAILABLE_SECONDS
	row.expires = math.max(row.expires, row.unavailableUntil)
	if a.RetireMeshPeer then a:RetireMeshPeer(row.name, "unavailable") end
	if not WhisperRoutingCurrent(a, s, row, now, exactAttempt) then return end
	a:CancelCommunicationWhere(function(work)
		if not WhisperRoutingCurrent(a, s, row, now, exactAttempt) then return false end
		local route = work.route
		-- A targeted group response still uses the group route. A failed whisper
		-- to its recipient must not cancel that transfer or its cached reply.
		if not route or route.distribution ~= "WHISPER" then return false end
		local recipient = WhisperName(a, route.target)
		return recipient ~= nil and recipient:lower() == key
	end, "unavailable")
end
local function ProcessWhisperUnavailable(a, s, row, key, now, exactAttempt)
	local shouldLog = not row.noticeRecorded
	row.noticeRecorded = true
	-- The send barrier must precede every callback, including diagnostic sinks.
	local ok = pcall(ApplyWhisperUnavailable, a, s, row, key, now, exactAttempt)
	if shouldLog then
		local ok = pcall(a.RecordCommsDiagnostic, a, "whisperUnavailable", exactAttempt
			and "route=WHISPER result=12 TargetOffline" or "route=WHISPER notice=PLAYER_NOT_FOUND")
		if not ok then CountWhisperObserver(s, "noticeLogErrors") end
	end
	if not ok then
		CountWhisperObserver(s, "cleanupErrors")
		-- This is deliberately separate from display filtering. Keep the native
		-- receipt and the already-installed send barrier even if cleanup fails.
		-- Do not copy an exception's possible player names into routine reports.
		pcall(a.RecordDiagnosticError, a, "whisper failure cleanup", "Unavailable-peer cleanup failed; receipt retained.")
	end
end
local function PruneWhisperTargets(rows, now)
	local count = 0
	for key, row in pairs(rows) do
		if now < row.at or now >= row.expires then
			rows[key] = nil
		else
			count = count + 1
		end
	end
	return count
end
local function WhisperTargetCount(s, now)
	-- A drain can inspect many queued destinations in one frame. Prune the
	-- bounded ledger once per clock value, then maintain its count on inserts.
	if s.targetsPrunedAt ~= now then
		s.targetCount, s.targetsPrunedAt = PruneWhisperTargets(s.targets, now), now
	end
	return s.targetCount or 0
end
local function WhisperNoticeResult(s, now, suppress, decision)
	-- Even unrelated system traffic releases expired receipts after disable.
	-- Call after matching so the current event can still report an expiry.
	if s then WhisperTargetCount(s, now) end
	return suppress, decision
end
local function PruneWhisperObserver(a, s)
	WhisperTargetCount(s, WhisperNow(a))
end
local function WhisperNoticeText(text)
	-- Chat filters can add colors without changing the native message. Compare
	-- visible text, but retain links, prefixes and malformed escapes so they
	-- cannot manufacture a match for a different player or system notice.
	return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end
local function ReadWhisperNoticePattern(a)
	local getter = a.API.GetPlayerNotFoundMessageFormat
	if type(getter) ~= "function" then return nil end
	local ok, format = pcall(getter)
	if not ok or not a:CanAccessValue(format) or type(format) ~= "string" or #format > 512 then return nil end
	return a:CompileSingleStringMessagePattern(WhisperNoticeText(format))
end
local function WhisperNoticeFormatSupported(a, s, now)
	if s.noticeFormatCheckedAt and now >= s.noticeFormatCheckedAt
		and now < s.noticeFormatCheckedAt + WHISPER_FILTER_RETRY_SECONDS then
		return s.noticeFormatSupported
	end
	local ok, pattern = pcall(ReadWhisperNoticePattern, a)
	s.noticeFormatCheckedAt, s.noticeFormatSupported = now, ok and pattern ~= nil
	return s.noticeFormatSupported
end

function QuestTogether:RecordOrdinaryWhisperAttempt(distribution, target)
	local s = WhisperState(self)
	if not s then
		return
	end
	local now = WhisperNow(self)
	WhisperTargetCount(s, now)
	if not self:CanAccessValue(distribution) or type(distribution) ~= "string" then
		s.ordinaryUnknownUntil = now + WHISPER_NOTICE_SECONDS
		return
	end
	if distribution ~= "WHISPER" then
		return
	end
	local name = WhisperName(self, target)
	local count = PruneWhisperTargets(s.ordinary, now)
	local key = name and name:lower()
	if not key or (not s.ordinary[key] and count >= WHISPER_TARGET_LIMIT) then
		-- An unreadable target or an unusually large burst must never cause us
		-- to conceal an ordinary whisper failure.
		s.ordinaryUnknownUntil = now + WHISPER_NOTICE_SECONDS
		return
	end
	s.ordinary[key] = { at = now, expires = now + WHISPER_NOTICE_SECONDS }
end

local ClassifyWhisperNotice
function QuestTogether:RegisterAddonWhisperChatFilter(beforeSend)
	local s = WhisperState(self, true)
	local now = WhisperNow(self)
	local refresh = beforeSend and rawget(self, "addonWhisperChatFilterRegistered")
	if not refresh and s.filterRetryAt and now < s.filterRetryAt then return end
	-- Another chat owner can replace a registry after login. Restore the same
	-- callback before native sends and periodically during admission; native
	-- registration deduplicates it. Failed installation retries remain paced,
	-- never repeated for every queued packet.
	s.filterRetryAt = now + WHISPER_FILTER_RETRY_SECONDS
	self.addonWhisperChatFilterRegistered = nil
	if not self.API.SetOrdinaryWhisperObserver or not self.API.AddMessageEventFilter then
		CountWhisperObserver(s, "filterRegistrationFailures")
		return
	end
	s.ordinaryCallback = s.ordinaryCallback or function(distribution, target)
		if WhisperState(self) == s then self:RecordOrdinaryWhisperAttempt(distribution, target) end
	end
	local ok, observing = pcall(self.API.SetOrdinaryWhisperObserver, s.ordinaryCallback)
	if not ok or observing ~= true then
		CountWhisperObserver(s, "filterRegistrationFailures")
		return
	end
	-- Reuse the callback if an adapter fails after partially registering it.
	-- Native registration deduplicates by callback identity.
	s.filterCallback = s.filterCallback or function(_, event, message)
		if WhisperState(self) ~= s or event ~= "CHAT_MSG_SYSTEM" then return false end
		CountWhisperObserver(s, "filterInvocations")
		-- Native chat treats a throwing filter as "show the message". Keep this
		-- path independent of mesh retirement, transfer callbacks and logging.
		local classified, suppress, decision = pcall(ClassifyWhisperNotice, self, message)
		if not classified then
			CountWhisperObserver(s, "filterErrors")
			suppress = false
		elseif WHISPER_FILTER_DECISIONS[decision] then
			CountWhisperObserver(s, WHISPER_FILTER_DECISIONS[decision])
		end
		CountWhisperObserver(s, suppress and "filterSuppressed" or "filterPassed")
		-- Release expired receipt references on passive activity as well. This
		-- bounded maintenance cannot affect the already-computed decision.
		pcall(PruneWhisperObserver, self, s)
		return suppress == true
	end
	self.addonWhisperChatFilterFunc = s.filterCallback
	local added, result = pcall(self.API.AddMessageEventFilter, "CHAT_MSG_SYSTEM", self.addonWhisperChatFilterFunc)
	self.addonWhisperChatFilterRegistered = added and result == true or nil
	if not self.addonWhisperChatFilterRegistered then CountWhisperObserver(s, "filterRegistrationFailures") end
end

function QuestTogether:CanRecordAddonWhisperAttempt(target, meshTraffic)
	local name, transport = WhisperName(self, target), rawget(self, "transportState")
	if not name or not transport then return false, "invalid" end
	local s = WhisperState(self, true)
	local now = WhisperNow(self)
	if meshTraffic then
		self:RegisterAddonWhisperChatFilter()
		local ordinary = s.ordinary[name:lower()]
		if not rawget(self, "addonWhisperChatFilterRegistered")
			or (s.ordinaryUnknownUntil and now < s.ordinaryUnknownUntil)
			or not WhisperNoticeFormatSupported(self, s, now) then
			return false, "filter-unavailable"
		end
		if ordinary and now >= ordinary.at and now < ordinary.expires then
			return false, "filter-unavailable", ordinary.expires
		end
	end
	local count = WhisperTargetCount(s, now)
	local limit = meshTraffic and WHISPER_TARGET_LIMIT - WHISPER_PRIVATE_RESERVE or WHISPER_TARGET_LIMIT
	if s.targets[name:lower()] == nil and count >= limit then return false, "capacity" end
	return true
end

function QuestTogether:RecordAddonWhisperAttempt(target, meshTraffic)
	self:RegisterAddonWhisperChatFilter(true)
	local allowed, reason = self:CanRecordAddonWhisperAttempt(target, meshTraffic)
	if not allowed then return false, reason end
	local s, name = WhisperState(self), WhisperName(self, target)
	local transport = rawget(self, "transportState")
	if not s or not name or not transport then return false, "invalid" end
	local now, key = WhisperNow(self), name:lower()
	local count = WhisperTargetCount(s, now)
	local limit = meshTraffic and WHISPER_TARGET_LIMIT - WHISPER_PRIVATE_RESERVE or WHISPER_TARGET_LIMIT
	if count >= limit and not s.targets[key] then
		return false, "capacity"
	end
	local prior = s.targets[key]
	local olderUntil = prior and prior.olderLifetimeUntil
	if prior and (prior.transport ~= transport or prior.generation ~= transport.generation) then
		olderUntil = math.max(olderUntil or 0, prior.at + WHISPER_NOTICE_SECONDS)
	end
	if not s.targets[key] then s.targetCount = count + 1 end
	local row = { name = name, at = now, expires = now + WHISPER_NOTICE_SECONDS,
		transport = transport, generation = transport.generation, olderLifetimeUntil = olderUntil }
	s.targets[key] = row
	return { state = s, key = key, row = row, prior = prior, transport = transport, generation = transport.generation }
end

function QuestTogether:FinalizeAddonWhisperAttempt(token, definitelyUnsent)
	if type(token) ~= "table" or token.finalized then return end
	token.finalized = true
	if not definitelyUnsent then return end
	local s, transport = WhisperState(self), rawget(self, "transportState")
	if s ~= token.state or not transport or transport ~= token.transport or transport.generation ~= token.generation
		or s.targets[token.key] ~= token.row or token.row.noticeRecorded or token.row.replied then return end
	local prior, now = token.prior, WhisperNow(self)
	if prior and (now < prior.at or now >= prior.expires) then prior = nil end
	s.targets[token.key], s.targetsPrunedAt = prior, nil
end

function QuestTogether:MarkAddonWhisperAttemptUnavailable(token)
	if type(token) ~= "table" then return end
	local s, row, now = WhisperState(self), token.row, WhisperNow(self)
	if s ~= token.state or not row or not WhisperRoutingCurrent(self, s, row, now, true) or row.replied then return end
	-- TargetOffline identifies this exact native call, unlike a target-only
	-- system notice. It can safely stop current work despite an older receipt.
	ProcessWhisperUnavailable(self, s, row, token.key, now, true)
end

function QuestTogether:IsAddonWhisperTargetUnavailable(target)
	local s, name = WhisperState(self), WhisperName(self, target)
	local row = s and name and s.targets[name:lower()]
	local now = WhisperNow(self)
	return row ~= nil and now >= row.at and row.unavailableUntil ~= nil and now < row.unavailableUntil
end

function QuestTogether:ClearAddonWhisperFailure(target)
	local s, name = WhisperState(self), WhisperName(self, target)
	local transport = rawget(self, "transportState")
	if s and name and transport and not transport.departing and self.isEnabled and not self.isLoggingOut then
		local row = s.targets[name:lower()]
		if row then
			-- A reply proves the address is reachable, but cannot acknowledge every
			-- earlier native send. Preserve correlation for delayed failure notices.
			row.unavailableUntil = nil
			row.replied = true
		end
	end
end

local WHISPER_NOTICE_METRICS = {
	matched = "matched", ordinary = "ordinary", ordinaryUnknown = "ordinaryUnknown",
	untracked = "untracked", expired = "expired", unavailableFilter = "unavailableFilter",
	inaccessible = "systemMessagesInaccessible", unsupportedFormat = "unsupportedFormat", classificationError = "classificationErrors",
}

function QuestTogether:RecordAddonWhisperNoticeDecision(reason)
	local key = WHISPER_NOTICE_METRICS[reason]
	if not key then return end
	local diagnostics = self:GetCommsDiagnostics()
	diagnostics.whisperNotices = diagnostics.whisperNotices or {}
	diagnostics.whisperNotices[key] = (diagnostics.whisperNotices[key] or 0) + 1
end

function QuestTogether:GetAddonWhisperMetrics()
	local metrics = {}
	local diagnostics = self:GetCommsDiagnostics().whisperNotices or {}
	for _, key in pairs(WHISPER_NOTICE_METRICS) do metrics[key] = diagnostics[key] or 0 end
	metrics.filterRegistered = rawget(self, "addonWhisperChatFilterRegistered") == true
	metrics.trackedTargets, metrics.ordinaryTargets, metrics.ordinaryUnknownSeconds = 0, 0, 0
	local s = WhisperState(self)
	for _, key in ipairs(WHISPER_OBSERVER_METRICS) do
		metrics[key] = s and s.observerMetrics and s.observerMetrics[key] or 0
	end
	if s then
		local now = WhisperNow(self)
		WhisperTargetCount(s, now)
		PruneWhisperTargets(s.ordinary, now)
		for _, row in pairs(s.targets) do
			if now >= row.at and now < row.expires then metrics.trackedTargets = metrics.trackedTargets + 1 end
		end
		for _, row in pairs(s.ordinary) do
			if now >= row.at and now < row.expires then metrics.ordinaryTargets = metrics.ordinaryTargets + 1 end
		end
		metrics.ordinaryUnknownSeconds = math.max(0, (s.ordinaryUnknownUntil or now) - now)
	end
	metrics.noticeFormatSupported = s and WhisperNoticeFormatSupported(self, s, WhisperNow(self)) == true or false
	metrics.meshAdmissionBlocked = not metrics.filterRegistered or metrics.ordinaryUnknownSeconds > 0 or not metrics.noticeFormatSupported
	return metrics
end

ClassifyWhisperNotice = function(self, message)
	local s, now = WhisperState(self), WhisperNow(self)
	if not self:CanAccessValue(message) then return false, "inaccessible" end
	if type(message) ~= "string" or #message > 1024 then return false end
	local pattern = ReadWhisperNoticePattern(self)
	if not pattern then return false, "unsupportedFormat" end
	local name = WhisperName(self, WhisperNoticeText(message):match(pattern))
	local key = name and name:lower()
	if not key then return false end
	local row = s and s.targets[key]
	if not row then return false, "untracked" end
	if now < row.at or now >= row.at + WHISPER_NOTICE_SECONDS then
		return false, "expired"
	end
	local suppress, decision = true, "matched"
	if not rawget(self, "addonWhisperChatFilterRegistered") then
		suppress, decision = false, "unavailableFilter"
	elseif s.ordinaryUnknownUntil and now < s.ordinaryUnknownUntil then
		suppress, decision = false, "ordinaryUnknown"
	elseif s.ordinary[key] and now >= s.ordinary[key].at and now < s.ordinary[key].expires then
		suppress, decision = false, "ordinary"
	end
	return suppress, decision, s, row, key, now
end

function QuestTogether:HandleAddonWhisperSystemMessage(message)
	local ok, suppress, decision, s, row, key, now = pcall(ClassifyWhisperNotice, self, message)
	if not ok then return false, "classificationError" end
	-- A human whisper makes the notice ambiguous for display, not evidence
	-- that QT should keep sending to an address just reported unavailable.
	-- Keep that feedback visible while applying the same bounded send hold.
	-- Delayed notices still filter after retirement, but cannot affect a new
	-- transport lifetime or a peer that has replied since the attempt.
	if row then ProcessWhisperUnavailable(self, s, row, key, now) end
	return WhisperNoticeResult(s or WhisperState(self), now or WhisperNow(self), suppress, decision)
end

function QuestTogether:ResetAddonWhisperFailures(preserveReceipts)
	if preserveReceipts then
		local s = WhisperState(self)
		if s then
			local now = WhisperNow(self)
			s.targetCount, s.targetsPrunedAt = PruneWhisperTargets(s.targets, now), now
			PruneWhisperTargets(s.ordinary, now)
		end
		return
	end
	if rawget(self, "addonWhisperChatFilterRegistered") and self.API.RemoveMessageEventFilter then
		pcall(self.API.RemoveMessageEventFilter, "CHAT_MSG_SYSTEM", self.addonWhisperChatFilterFunc)
	end
	if self.API.SetOrdinaryWhisperObserver then
		pcall(self.API.SetOrdinaryWhisperObserver, nil)
	end
	self.addonWhisperChatFilterRegistered, self.addonWhisperChatFilterFunc, self.addonWhisperState = nil, nil, nil
end

function QuestTogether:HideAnnouncementChannelFromChatWindows(channelName)
	if
		not self.API
		or not self.API.GetNumChatWindows
		or not self.API.GetChatFrameByID
		or not self.API.RemoveChatWindowChannel
	then
		return
	end

	local maxWindows = SafeNumber(self, self.API.GetNumChatWindows()) or 0
	for chatFrameID = 1, maxWindows do
		local chatFrame = self.API.GetChatFrameByID(chatFrameID)
		if chatFrame then
			-- Some chat frames reject channel removal in edge states; keep cleanup best-effort.
			for _, name in ipairs(channelName and { channelName } or { self.announcementChannelName }) do
				pcall(self.API.RemoveChatWindowChannel, chatFrame, name)
			end
		end
	end
end

local function ChannelClock(self)
	local getter = self.API and self.API.GetTime
	local ok, value = false, nil
	if type(getter) == "function" then ok, value = pcall(getter) end
	local now = ok and SafeNumber(self, value)
	return now and now >= 0 and now < math.huge and now or nil
end

-- Blizzard's normal channels get the first opportunity to join after loading.
-- Saved memberships remain usable immediately; no delayed callback owns a join.
function QuestTogether:BeginAnnouncementChannelStartup()
	self.chatChannelJoinState = { awaitingWorld = true }
end

function QuestTogether:SuspendAnnouncementChannelJoins()
	local state = rawget(self, "chatChannelJoinState") or {}
	self.chatChannelJoinState = state
	state.awaitingWorld, state.notBefore, state.needsClock = true, nil, nil
end

function QuestTogether:ResumeAnnouncementChannelJoins()
	local state = rawget(self, "chatChannelJoinState")
	if state and state.awaitingWorld then
		local now = ChannelClock(self)
		if now then
			state.awaitingWorld, state.notBefore, state.lastTime, state.needsClock = false, now + 10, now, nil
		else
			state.awaitingWorld, state.needsClock = false, true
		end
	end
	self:InvalidateAnnouncementChannelOrder()
end

function QuestTogether:CanJoinAnnouncementChannel()
	if not self.isEnabled or self.isLoggingOut or self:IsRuntimeRestricted()
		or self:IsRuntimeRestrictionTypeActive("chat") then return false end
	local state = rawget(self, "chatChannelJoinState")
	if not state then return true end
	if state.awaitingWorld then return false end
	local now = ChannelClock(self)
	if not now then return false end
	if state.needsClock or state.lastTime and now < state.lastTime then
		state.needsClock, state.notBefore = nil, now + 10
	end
	state.lastTime = now
	return not state.notBefore or now >= state.notBefore
end

function QuestTogether:EnsureAnnouncementChannelJoined(channelName)
	if not self:IsPublicSharingAllowed() then return false end
	if not channelName then
		return self:EnsureAnnouncementChannelJoined(self.announcementChannelName)
	end
	local cacheKey = channelName == self.announcementChannelName and "announcementChannelLocalID" or nil
	if not cacheKey and not self:IsGeographicChannelName(channelName) then
		return false
	end
	if not self.isEnabled then
		self:Debug("Skipping channel join because addon is disabled", "comms")
		return false
	end

	-- Existing permanent channels survive /reload too; they need our filters
	-- even when no JoinPermanentChannel call is necessary.
	self:RegisterAnnouncementChannelChatFilters()
	local currentLocalID = self:GetAnnouncementChannelLocalID(channelName)
	if currentLocalID then
		if cacheKey then
			self[cacheKey] = currentLocalID
		end
		local bindings = rawget(self, "announcementChannelBindings") or {}
		self.announcementChannelBindings = bindings
		if bindings[channelName] ~= currentLocalID and not self:IsRuntimeRestricted()
			and not self:IsRuntimeRestrictionTypeActive("chat") then
			self:HideAnnouncementChannelFromChatWindows(channelName)
			bindings[channelName] = currentLocalID
		end
		return true
	end
	if cacheKey then
		self[cacheKey] = nil
	end
	if self.announcementChannelBindings then
		self.announcementChannelBindings[channelName] = nil
	end
	if not self:CanJoinAnnouncementChannel() then return false end

	if not self.API or not self.API.JoinPermanentChannel then
		self:Debug("JoinPermanentChannel API unavailable", "comms")
		return false
	end

	-- Directory text is hidden from every chat window after joining. Use the
	-- native primary window rather than inspecting a replaceable foreign frame.
	local chatFrameId = 1
	self:Debugf(
		"comms",
		"Joining peer directory name=%s chatFrameId=%s",
		SafeAddonString(self, channelName),
		SafeAddonString(self, chatFrameId)
	)
	local joined = pcall(self.API.JoinPermanentChannel, channelName, nil, chatFrameId, 1)
	self:InvalidateAnnouncementChannelOrder()
	if not joined or not self.isEnabled or self.isLoggingOut then return false end

	currentLocalID = self:GetAnnouncementChannelLocalID(channelName)
	if currentLocalID then
		if cacheKey then
			self[cacheKey] = currentLocalID
		end
		if self.HideAnnouncementChannelFromChatWindows and not self:IsRuntimeRestricted()
			and not self:IsRuntimeRestrictionTypeActive("chat") then
			self:HideAnnouncementChannelFromChatWindows(channelName)
			self.announcementChannelBindings = self.announcementChannelBindings or {}
			self.announcementChannelBindings[channelName] = currentLocalID
		end
		self:Debugf("comms", "Joined peer directory localID=%s", SafeAddonString(self, currentLocalID))
		return true
	end

	self:Debug("Unable to join peer directory " .. SafeAddonString(self, channelName), "comms")
	return false
end

-- Keep hidden directories behind human channels. RuntimeCoordinator owns the
-- cadence; every step resolves names again instead of retaining native indices.
local function OwnedDirectory(self, name)
	if MatchesAnnouncementChannelName(self, name) or self:IsGeographicChannelName(name) then return true end
	local base = name:gsub("^%d+%.%s+", ""):lower()
	if base == "questtogether3" or base == "questtogetherannounce1" then return true end
	local zone = tonumber(base:match("^questtogether3z([1-9]%d*)$") or base:match("^questtogetherz([1-9]%d*)$"))
	return zone ~= nil and zone <= 1000000
end

function QuestTogether:InvalidateAnnouncementChannelOrder()
	local state = rawget(self, "chatChannelOrderState")
	if not state then return end
	state.dirty = true
	self:WakeFeature("Announcements","UpdateAnnouncementChannelOrder")
	if not state.recoveryPending then state.lastResult, state.lastStage = "pending", "channel_change" end
	-- Channel events can fire synchronously inside a native swap. Wake an idle
	-- check without ever bypassing the current attempt's one-second floor.
	local now = ChannelClock(self)
	if now then state.nextAt = math.max(state.nextAttemptAt or now, math.min(state.nextAt or now, now)) end
end

local function ReadChannelOrder(self, api)
	if type(api.GetChatChannelList) ~= "function" then return nil, "unavailable" end
	local ok, list = pcall(api.GetChatChannelList)
	if not ok or not self:CanAccessTable(list) or type(list) ~= "table" then return nil, "unreadable" end
	if #list > 90 or #list % 3 ~= 0 then return nil, "invalid" end
	local rows, ids, names = {}, {}, {}
	for index = 1, #list, 3 do
		local id = SafeChannelNumber(self, list[index])
		if not self:CanAccessValue(list[index + 1]) or type(list[index + 1]) ~= "string" then return nil, "unreadable" end
		local name = SafeTrimAddonString(self, list[index + 1], "")
		if not id or id < 1 or id > 30 or id ~= math.floor(id) or name == "" or #name > 256
			or name:find("[%c|]") or ids[id] or names[name:lower()] then return nil, "invalid" end
		ids[id], names[name:lower()] = true, true
		rows[#rows + 1] = { id = id, name = name, qt = OwnedDirectory(self, name) }
	end
	table.sort(rows, function(a, b) return a.id < b.id end)
	return rows
end

function QuestTogether:UpdateAnnouncementChannelOrder()
	if not self.isEnabled or self.isLoggingOut then return end
	local api = self.API or {}
	local state = rawget(self, "chatChannelOrderState")
	if not state then state = {}; self.chatChannelOrderState = state end
	if state.inFlight then return end
	if self:IsRuntimeRestricted() or self:IsRuntimeRestrictionTypeActive("chat") then
		state.lastResult, state.lastStage = "restricted", "restrictions"
		return
	end
	local now = ChannelClock(self)
	if not now then state.lastResult, state.lastStage = "unavailable", "clock"; return end
	if state.lastTime and now < state.lastTime then state.nextAt, state.nextAttemptAt = nil, nil end
	state.lastTime = now
	if now < (state.nextAt or 0) then return end
	state.nextAt, state.nextAttemptAt, state.dirty = now + 1, now + 1, false
	local function Current()
		return rawget(self, "chatChannelOrderState") == state and self.isEnabled and not self.isLoggingOut
	end
	local function RecoveryFailure(reason, stage)
		state.recoveryPending, state.suspended = true, true
		state.lastResult, state.lastStage = reason, stage
		state.nextAt = now + 5
		if not state.reportedRecovery then
			state.reportedRecovery = true
			self:RecordDiagnosticError("chat channel ordering", "Native reorder requires verification; further changes wait for safe recovery.")
		end
	end
	if state.recoveryPending or type(api.CheckChatChannelOrderRecovery) == "function" then
		if type(api.CheckChatChannelOrderRecovery) ~= "function" then
			state.lastResult, state.lastStage, state.nextAt = "unavailable", "recovery", now + 5
			return
		end
		state.inFlight = true
		local called, resolved, reason, stage = pcall(api.CheckChatChannelOrderRecovery)
		state.inFlight = nil
		if not Current() then return end
		if not called or resolved ~= true then
			RecoveryFailure(called and (reason or "pending") or "pending", called and stage or "recovery")
			return
		end
		if state.recoveryPending or reason ~= "none" then
			state.recoveryPending, state.suspended, state.reportedRecovery = false, false, nil
			state.recoveries = (state.recoveries or 0) + 1
			if reason == "swapped" then state.swaps = (state.swaps or 0) + 1 end
			state.lastResult, state.lastStage = "recovered", nil
			return
		end
	end
	local rows, failure = ReadChannelOrder(self, api)
	if not Current() then return end
	if not rows then state.lastResult, state.lastStage = failure, "channel_list"; return end
	state.checkedAt, state.channelCount = now, #rows
	for index = 2, #rows do
		if rows[index - 1].qt and not rows[index].qt then
			if type(api.SwapChatChannelsPreservingState) ~= "function" then
				state.lastResult, state.lastStage, state.nextAt = "unavailable", "native_helpers", now + 5
				return
			end
			state.inFlight = true
			local called, swapped, reason, stage = pcall(api.SwapChatChannelsPreservingState, rows[index - 1].name, rows[index].name)
			state.inFlight = nil
			if not Current() then return end
			state.lastResult, state.lastStage = swapped == true and "swapped" or (called and reason or "pending"), called and stage or "native_reorder"
			if not called or reason == "pending" or reason == "inconsistent" then
				RecoveryFailure(called and reason or "pending", state.lastStage)
			elseif swapped == true then
				state.swaps = (state.swaps or 0) + 1
				state.suspended = false
			elseif reason == "unavailable" then
				state.nextAt = now + 5
			else
				state.lastResult = reason or "deferred"
			end
			return
		end
	end
	state.lastResult, state.lastStage, state.suspended = "ordered", nil, false
	state.nextAt = now + 5
end

function QuestTogether:CHANNEL_COUNT_UPDATE()
	self:InvalidateAnnouncementChannelOrder()
	local state = rawget(self, "geographicCommsState")
	if state then state.reconciledChannels = nil end
end

function QuestTogether:LeaveAnnouncementChannel()
	if self.API and self.API.LeaveChannelByName then
		self:Debugf(
			"comms",
			"Leaving peer directory name=%s",
			SafeAddonString(self, self.announcementChannelName)
		)
		-- Channel leave can fail if Blizzard already removed it; no need to hard fail disable.
		pcall(self.API.LeaveChannelByName, self.announcementChannelName)
	end
	self.announcementChannelLocalID = nil
	self:ResetCommsState()
	if self.UnregisterAnnouncementChannelChatFilters then
		self:UnregisterAnnouncementChannelChatFilters()
	end
end

function QuestTogether:ResetCommsState()
	if self.ResetRuntimeCoordinator then
		self:ResetRuntimeCoordinator()
	end
	self:EndCommunicationSession()
	self.communicationState = nil
	self:ResetTransport()
	self:ResetAddonWhisperFailures(true)
	self:ClosePartyChatReminderPreview()
	self:ResetPartyChatReminder()
	if self.ResetGeographicComms then
		self:ResetGeographicComms()
	end
	self.announcementChannelBindings = nil
	self:ResetLocalizedQuestTitles()
	if self.ResetPartyJoin then
		self:ResetPartyJoin()
	end
	if self.ResetPartyVisuals then
		self:ResetPartyVisuals()
	end
	if self.ResetQTPlayerPresence then
		self:ResetQTPlayerPresence()
	end
	if self.ResetPlayerLocations then
		self:ResetPlayerLocations()
	end
	if self.ResetPartyQuestCompare then
		self:ResetPartyQuestCompare()
	end
	self.pendingPingRequests = {}
	self.pendingQuestCompareRequests = {}
	self.recentCommMessageSignatures = {}
	self.recentCommSignatureIndex = nil
	-- Pending timer closures retain the old state only; they cannot send after
	-- disable/re-enable or remove work from a replacement queue.
	self.questComparePendingResponses = nil
	self.questCompareResponseCache = nil
	self.questCompareLocalRevision = nil
	self.pingReplyState = nil
	if self.ResetDeveloperDiagnostics then
		self:ResetDeveloperDiagnostics()
	end
	if self.ResetPlayerDetails then
		self:ResetPlayerDetails()
	end
	if self.ResetPeerSnapshots then
		self:ResetPeerSnapshots()
	end
end

function QuestTogether:GetPlayerPingMetadata()
	local fullName = self:GetPlayerFullName() or self:GetPlayerName() or "Unknown"
	local realmName = ""
	if not self:UsesRegionalPlayerNames() then
		local unitRealm
		if self.API.UnitFullName then
			local _
			_, unitRealm = self.API.UnitFullName("player")
		end
		realmName = SafeTrimAddonString(self, unitRealm, "")
		if realmName == "" and self.API.GetRealmName then
			realmName = self.API.GetRealmName()
		end
	end
	local className, classFile
	if self.API.UnitClass then
		className, classFile = self.API.UnitClass("player")
	end
	local raceName = nil
	if self.API.UnitRace then
		raceName = self.API.UnitRace("player")
	end
	local level = self.API.UnitLevel and self.API.UnitLevel("player") or ""
	local locationInfo = (not self.CanPublishPlayerLocation or self:CanPublishPlayerLocation())
			and self.GetPlayerAnnouncementLocationInfo
			and self:GetPlayerAnnouncementLocationInfo()
		or {}
	local numericCoordX = locationInfo and self.SafeToNumber and self:SafeToNumber(locationInfo.coordX) or nil
	local numericCoordY = locationInfo and self.SafeToNumber and self:SafeToNumber(locationInfo.coordY) or nil
	local warMode
	if locationInfo and self:SupportsWarMode() == true then
		warMode = self:NormalizeAnnouncementWarModeValue(locationInfo.warMode)
	end

	return {
		senderName = SafeAddonString(self, fullName or "", ""),
		realmName = SafeAddonString(self, realmName or "", ""),
		raceName = SafeAddonString(self, raceName or "", ""),
		classFile = SafeAddonString(self, classFile or "", ""),
		className = SafeAddonString(self, className or "", ""),
		addonVersion = SafeAddonString(self, self:GetAddonVersion() or "", ""),
		level = level and SafeAddonString(self, level, "") or "",
		zoneName = locationInfo and SafeAddonString(self, locationInfo.zoneName or "", "") or "",
		coordX = numericCoordX and string.format("%.1f", numericCoordX) or "",
		coordY = numericCoordY and string.format("%.1f", numericCoordY) or "",
		warMode = warMode == nil and "" or (warMode and "1" or "0"),
		mapID = locationInfo and SafeAddonString(self, locationInfo.mapID or "", "") or "",
	}
end

function QuestTogether:BuildChannelRequestId(prefix)
	return (prefix or "req") .. "-" .. self:GetCommunicationSession() .. "-" .. self:NextCommunicationSequence()
end

function QuestTogether:BuildLocalAnnouncementEvent(eventType, text, questId, extraData)
	local senderName = self:GetPlayerFullName() or self:GetPlayerName()
	local senderGUID = ""
	if self.API.UnitGUID then
		local okGuid, guidValue = pcall(self.API.UnitGUID, "player")
		if okGuid and not self:IsSecretValue(guidValue) then
			senderGUID = SafeAddonString(self, guidValue or "", "")
		end
	end
	local sanitizedText = self:SanitizeAnnouncementText(text)
	local iconAsset, iconKind = self:GetAnnouncementIconInfo(eventType, questId)
	local sanitizedExtraData = self:SanitizeAnnouncementExtraData(extraData)
	if sanitizedExtraData.iconAsset then
		iconAsset = sanitizedExtraData.iconAsset
		iconKind = sanitizedExtraData.iconKind or iconKind
	end
	local locationInfo = (not self.CanPublishPlayerLocation or self:CanPublishPlayerLocation())
			and self.GetPlayerAnnouncementLocationInfo
			and self:GetPlayerAnnouncementLocationInfo()
		or nil
	local numericCoordX = locationInfo and self.SafeToNumber and self:SafeToNumber(locationInfo.coordX) or nil
	local numericCoordY = locationInfo and self.SafeToNumber and self:SafeToNumber(locationInfo.coordY) or nil
	local warMode
	if locationInfo and self:SupportsWarMode() == true then
		warMode = self:NormalizeAnnouncementWarModeValue(locationInfo.warMode)
	end
	if sanitizedText == "" then
		return nil
	end

	return self:SanitizeAnnouncementEventData({
		version = ANNOUNCEMENT_WIRE_VERSION,
		occurredAt = self:GetAnnouncementServerTime(),
		eventType = SafeAddonString(self, eventType or "", ""),
		senderGUID = SafeAddonString(self, senderGUID or "", ""),
		classFile = SafeAddonString(self, self:GetPlayerClassFile() or "", ""),
		senderName = SafeAddonString(self, senderName or "", ""),
		text = sanitizedText,
		questId = questId and SafeAddonString(self, questId, "") or "",
		iconAsset = SafeAddonString(self, iconAsset or "", ""),
		iconKind = SafeAddonString(self, iconKind or "", ""),
		zoneName = locationInfo and SafeAddonString(self, locationInfo.zoneName or "", "") or "",
		coordX = numericCoordX and string.format("%.1f", numericCoordX) or "",
		coordY = numericCoordY and string.format("%.1f", numericCoordY) or "",
		warMode = warMode == nil and "" or (warMode and "1" or "0"),
		emoteToken = sanitizedExtraData.emoteToken or "",
		eventFacts = sanitizedExtraData.eventFacts or (self.BuildAnnouncementFacts and self:BuildAnnouncementFacts(
			eventType
		)) or "",
		mapID = locationInfo and locationInfo.mapID or nil,
	})
end

function QuestTogether:BuildAnnouncementEventForUnit(unitToken, eventType, text)
	if type(unitToken) ~= "string" or unitToken == "" then
		return nil
	end

	local sanitizedText = self:SanitizeAnnouncementText(text)
	if sanitizedText == "" then
		return nil
	end

	local senderName = self:GetUnitFullName(unitToken)
	if not senderName then
		return nil
	end

	local _, classFile = self.API.UnitClass(unitToken)
	local senderGUID = ""
	if self.API.UnitGUID then
		local okGuid, guidValue = pcall(self.API.UnitGUID, unitToken)
		if okGuid and not self:IsSecretValue(guidValue) then
			senderGUID = SafeAddonString(self, guidValue or "", "")
		end
	end
	return self:SanitizeAnnouncementEventData({
		version = ANNOUNCEMENT_WIRE_VERSION,
		eventType = SafeAddonString(self, eventType or "", ""),
		senderGUID = SafeAddonString(self, senderGUID or "", ""),
		classFile = SafeAddonString(self, classFile or "", ""),
		senderName = senderName,
		text = sanitizedText,
		questId = "",
		iconAsset = "",
		iconKind = "",
		zoneName = "",
		coordX = "",
		coordY = "",
		warMode = "",
		emoteToken = "",
	})
end

function QuestTogether:SendAnnouncementEvent(eventType, text, questId, extraData)
	if not self.isEnabled then
		return false
	end

	local eventData = self:BuildLocalAnnouncementEvent(eventType, text, questId, extraData)
	if not eventData then
		self:Debugf(
			"comms",
			"Failed to build local announcement event eventType=%s",
			SafeAddonString(self, eventType, "")
		)
		return false
	end

	return self:SendAnnouncementWireEvent(eventData)
end

function QuestTogether:GetSafeRemoteCompletionEmote(emoteToken)
	if not self:CanAccessValue(emoteToken) or type(emoteToken) ~= "string" then
		return nil
	end
	local token = string.lower(self:SafeTrimString(emoteToken, ""))
	if Emotes.Contains(token) then
		return token
	end
	return nil
end

function QuestTogether:PlayRemoteCelebrationEmote(eventData, nearbyUnitToken, senderName)
	if
		type(eventData) ~= "table"
		or not self.isEnabled
		or self:IsRuntimeRestrictionTypeActive("chat")
	then
		return false
	end
	local optionKey = eventData.eventType == "PLAYER_LEVEL_UP" and "emoteOnNearbyPlayerLevelUp"
		or "emoteOnNearbyPlayerQuestCompletion"
	if not self:GetOption(optionKey) then
		return false
	end

	-- Revalidate immediately before the action: aliases and plates can be
	-- recycled, and coordinate proximity says nothing about another layer.
	local api = self.API or {}
	if
		not self:CanAccessValue(nearbyUnitToken)
		or type(nearbyUnitToken) ~= "string"
		or not api.CanTargetUnitForEmote
		or not api.DoEmote
	then
		return false
	end
	local ok, targetable = pcall(api.CanTargetUnitForEmote, nearbyUnitToken)
	if not ok or not self:CanAccessValue(targetable) or targetable ~= true then
		return false
	end
	local matched, matches =
		pcall(self.DoesUnitTokenMatchSender, self, nearbyUnitToken, eventData.senderGUID, senderName)
	if not matched or not self:CanAccessValue(matches) or matches ~= true then
		return false
	end

	local token = self:GetSafeRemoteCompletionEmote(eventData.emoteToken)
	if not token then
		return false
	end

	-- Mirror only approved wire tokens. A valid but unwanted reaction can
	-- be replaced from our own list without accepting arbitrary sender input.
	local excluded = Emotes.Exclusions(self, optionKey)
	if Emotes.IsExcluded(token, excluded) then
		token = Emotes.Pick(api.Random, function(value) return self:CanAccessValue(value) end, excluded)
		if not token then return false end
	end
	self.API.DoEmote(token, nearbyUnitToken, excluded)
	return true
end

function QuestTogether:SendAnnouncementWireEvent(eventData)
	if not self.isEnabled or type(eventData) ~= "table" then
		return false
	end
	eventData = self:SanitizeAnnouncementEventData(eventData)
	if not eventData then
		return false
	end
	if not self:CanPublishPlayerLocation() then
		eventData.coordX, eventData.coordY, eventData.mapID, eventData.zoneName = "", "", "", ""
	end
	local operation = eventData.eventType == "PLAYER_LEVEL_UP" and "LVL" or "ANN"
	return self:Emit(operation, eventData, nil, { owner = self, expires = self.API.GetTime() + 30 })
end

function QuestTogether:SendBubbleAnnouncementTest(text, senderName)
	if not self.isEnabled then
		return false, L("QuestTogether is disabled.")
	end

	local eventData = nil
	if self.API.UnitExists and self.API.UnitExists("target") then
		if not self.API.UnitIsPlayer or not self.API.UnitIsPlayer("target") then
			return false, L("Your target must be a player.")
		end

		eventData = self:BuildAnnouncementEventForUnit("target", "QUEST_PROGRESS", text)
		if not eventData then
			return false, L("Unable to build a test announcement from your target.")
		end
	else
		local trimmedSenderName = SafeTrimAddonString(self, senderName or "", "")
		if trimmedSenderName == "" then
			return false, L("Target a nearby player or provide a visible player name.")
		end
		if not self.FindVisiblePlayerNameplateForSender then
			return false, L("Visible player lookup is unavailable.")
		end

		local nameplate = self:FindVisiblePlayerNameplateForSender("", trimmedSenderName)
		local unitToken = nameplate and nameplate.GetUnit and nameplate:GetUnit() or nil
		if not unitToken or unitToken == "" then
			return false, L("No visible nearby player matched that name.")
		end

		eventData = self:BuildAnnouncementEventForUnit(unitToken, "QUEST_PROGRESS", text)
		if not eventData then
			return false, L("Unable to build a test announcement for that player.")
		end
	end

	-- This is a local preview of the selected player. A network packet claiming
	-- that identity cannot pass the receiver's authoritative transport check.
	if not self:HandleAnnouncementEvent(eventData, false) then
		return false, L("The local preview was suppressed by your announcement settings.")
	end

	return true, eventData.senderName
end

function QuestTogether:ShouldShowAnnouncementsForRemoteSender(senderName, hasNearbyNameplate)
	if self:IsIgnoredPlayerName(senderName) then
		return false
	end
	local isGrouped = self:IsGroupedSender(senderName)
	local scope = self:GetOption("showProgressFor")

	if scope == "party_only" then
		return isGrouped
	end

	return isGrouped or hasNearbyNameplate
end

function QuestTogether:ShouldPlayRemoteEmoteForAnnouncement(eventData)
	if type(eventData) ~= "table" then
		return false
	end

	return eventData.eventType == "QUEST_COMPLETED"
		or eventData.eventType == "WORLD_QUEST_COMPLETED"
		or eventData.eventType == "BONUS_OBJECTIVE_COMPLETED"
		or eventData.eventType == "PLAYER_LEVEL_UP"
end

function QuestTogether:HandleAnnouncementEvent(eventData, isLocal, skipTitleWait)
	eventData = self:SanitizeAnnouncementEventData(eventData)
	if type(eventData) ~= "table" then
		self:Debug("Rejected announcement event because payload was invalid", "comms")
		return false
	end
	local allowedByOption = self:ShouldDisplayAnnouncementType(eventData.eventType)
	if not allowedByOption then
		self:RecordCommsDiagnostic(
			"suppressedAnnouncements",
			"option event=" .. eventData.eventType .. " quest=" .. eventData.questId
		)
		return false
	end

	local senderName = self:NormalizeMemberName(eventData.senderName) or eventData.senderName
	if not isLocal and self:IsIgnoredPlayerName(senderName) then
		return false
	end
	local classFile = eventData.classFile
	local isGrouped = false
	if (not classFile or classFile == "") and not isLocal then
		classFile = self:GetGroupedSenderClassFile(senderName)
	end

	local nearbyNameplate = nil
	local hasNearbyNameplate = false
	local nearbyUnitToken = nil
	local nearbyByLocation = false
	local hasNearbySignal = false
	if not isLocal and self.FindVisiblePlayerNameplateForSender then
		nearbyNameplate = self:FindVisiblePlayerNameplateForSender(eventData.senderGUID, senderName)
		hasNearbyNameplate = nearbyNameplate ~= nil
	end
	if not isLocal and not hasNearbyNameplate and self.FindNearbyPlayerUnitTokenForSender then
		nearbyUnitToken = self:FindNearbyPlayerUnitTokenForSender(eventData.senderGUID, senderName)
	end
	if
		not isLocal
		and not hasNearbyNameplate
		and nearbyUnitToken == nil
		and self.IsAnnouncementSenderNearbyByLocation
	then
		nearbyByLocation =
			self:IsAnnouncementSenderNearbyByLocation(eventData, eventData.eventType == "LOOKING_FOR_QUEST_PARTNERS")
	end
	hasNearbySignal = hasNearbyNameplate or nearbyUnitToken ~= nil or nearbyByLocation
	isGrouped = self:IsGroupedSender(senderName)
	local forceAllChatLogs = not isLocal and self:GetOption("showChatLogs") and self:GetOption("devLogAllAnnouncements")
	local allowRemoteDisplay = isLocal or self:ShouldShowAnnouncementsForRemoteSender(senderName, hasNearbySignal)

	if not allowRemoteDisplay and not forceAllChatLogs then
		self:RecordCommsDiagnostic(
			"suppressedAnnouncements",
			"scope sender=" .. senderName .. " event=" .. eventData.eventType .. " quest=" .. eventData.questId
		)
		return false
	end

	-- This is an addon-owned sanitized copy. Keep the wire/party-chat text intact.
	local originalText = eventData.text
	if
		not isLocal
		and (self:GetOption("showChatLogs") or self:GetOption("showChatBubbles"))
		and self.LocalizeAnnouncementEvent
	then
		local localizedText, waitingForTitle = self:LocalizeAnnouncementEvent(eventData)
		if not skipTitleWait and self:QueueLocalizedAnnouncement(eventData, waitingForTitle) then
			return true
		end
		eventData.text = localizedText
	end
	local isLevelUp = eventData.eventType == "PLAYER_LEVEL_UP"
	if not isLevelUp and self:GetOption("showChatLogs") then
		local shouldPrint = isLocal or isGrouped or hasNearbySignal or forceAllChatLogs
		if shouldPrint then
			self:PrintConsoleAnnouncement(
				eventData.text,
				senderName,
				classFile,
				eventData.eventType,
				eventData.iconAsset,
				eventData.iconKind,
				eventData
			)
		end
	end

	if
		not isLocal
		and allowRemoteDisplay
		and hasNearbySignal
		and self:ShouldPlayRemoteEmoteForAnnouncement(eventData)
	then
		local emoteTarget = nearbyUnitToken
		if not emoteTarget and hasNearbyNameplate and nearbyNameplate then
			local getUnit = self:GetAccessibleFrameMember(nearbyNameplate, "GetUnit")
			if type(getUnit) == "function" then
				local ok, unit = pcall(getUnit, nearbyNameplate)
				if ok and self:CanAccessValue(unit) and type(unit) == "string" then
					emoteTarget = unit
				end
			end
		end
		self:PlayRemoteCelebrationEmote(eventData, emoteTarget, senderName)
	end

	if not isLevelUp and self:GetOption("showChatBubbles") then
		if isLocal then
			if self:ShouldShowOwnChatBubble() and self.ShowAnnouncementBubbleOnUnitNameplate then
				self:ShowAnnouncementBubbleOnUnitNameplate(
					"player",
					eventData.text,
					eventData.eventType,
					eventData.iconAsset,
					eventData.iconKind
				)
			end
		elseif allowRemoteDisplay and hasNearbyNameplate and self.ShowAnnouncementBubbleOnNameplate then
			self:ShowAnnouncementBubbleOnNameplate(
				nearbyNameplate,
				eventData.text,
				eventData.eventType,
				eventData.iconAsset,
				eventData.iconKind,
				senderName
			)
		end
	end
	self:RecordCommsDiagnostic(
		"acceptedAnnouncements",
		string.format(
			"local=%s sender=%s event=%s quest=%s bubbles=%s ownBubbleMode=%s text=%s",
			tostring(isLocal == true),
			senderName,
			eventData.eventType,
			eventData.questId,
			tostring(self:GetOption("showChatBubbles")),
			self:GetOwnChatBubbleMode(),
			string.sub(originalText, 1, 220)
		)
	)

	return true
end

-- Shared by forwarding and its reminder; unreadable group data is not proof
-- of a non-QT member. Always read current native identities.
function QuestTogether:GetNonQTPartyMembers()
	local api = self.API or {}
	local function ReadBoolean(query, ...)
		if type(query) ~= "function" then
			return nil
		end
		local ok, value = pcall(query, ...)
		if ok and self:CanAccessValue(value) and type(value) == "boolean" then
			return value
		end
	end
	local raid = ReadBoolean(api.IsInRaid)
	if raid == nil then
		return nil
	end
	if raid then
		return {}
	end
	local instance = ReadBoolean(api.IsInInstanceGroup)
	if instance == nil then
		return nil
	end
	if not instance then
		local party = ReadBoolean(api.IsInParty)
		if party == nil then
			return nil
		end
		if not party then
			return {}
		end
	end
	local missingQT = {}
	for index = 1, 4 do
		local unit = "party" .. index
		local exists = ReadBoolean(api.UnitExists, unit)
		if exists == nil then
			return nil
		end
		if exists then
			local ok, name = pcall(self.GetUnitFullName, self, unit)
			if
				not ok
				or not self:CanAccessValue(name)
				or type(name) ~= "string"
				or name == ""
				or #name > 120
				or name:find("[%c|]")
			then
				return nil
			end
			if not self:IsKnownQTPlayer(name) then
				missingQT[#missingQT + 1] = name
			end
		end
	end
	table.sort(missingQT)
	return missingQT, instance and "INSTANCE_CHAT" or "PARTY"
end

-- Only local publication reaches this path; received events are never relayed.
function QuestTogether:AnnounceToNonQTParty(eventData)
	if
		not self.isEnabled
		or not self:GetOption("announceToNonQTParty")
		or self.suppressLocalAnnouncementDisplayDuringTests
		or not self:ShouldDisplayAnnouncementType(eventData.eventType)
	then
		return false
	end
	if self:IsRuntimeRestrictionTypeActive("chat") then
		return false
	end
	local api = self.API or {}
	if type(api.SendPartyChatMessage) ~= "function" then
		return false
	end
	local members, distribution = self:GetNonQTPartyMembers()
	if not members or #members == 0 or not self:UpdatePartyChatReminder(members) then
		return false
	end
	-- Plain text only: custom QT links/textures are not usable by non-QT clients.
	local text = SafeTrimAddonString(self, eventData.text, "")
	text = text:gsub("|H.-|h(.-)|h", "%1"):gsub("|[TA].-|[ta]", "")
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", "")
	text = text:gsub("[%c]", " ")
	text = self:SafeTrimString(text, "")
	if text == "" then
		return false
	end
	local prefix = "[QT] "
	local ok, sent = pcall(api.SendPartyChatMessage, prefix .. TruncateUtf8(text, 255 - #prefix), distribution)
	return ok and sent == true
end

function QuestTogether:PublishAnnouncementEvent(eventType, text, questId, extraData)
	if self.API.UnitIsDeadOrGhost and self.API.UnitIsDeadOrGhost("player") then
		return false
	end

	local eventData = self:BuildLocalAnnouncementEvent(eventType, text, questId, extraData)
	if not eventData then
		self:Debugf(
			"comms",
			"PublishAnnouncementEvent dropped eventType=%s due to empty payload",
			SafeAddonString(self, eventType, "")
		)
		return false
	end

	return self:PublishPreparedAnnouncement(eventData, extraData)
end

function QuestTogether:DispatchAnnouncementEvent(eventData)
	self:ObserveLocalQuestFocusProgress(eventData)
	self:SendAnnouncementWireEvent(eventData)
	self:AnnounceToNonQTParty(eventData)
	if self.suppressLocalAnnouncementDisplayDuringTests then
		return true
	end
	self:HandleAnnouncementEvent(eventData, true)
	return true
end

function QuestTogether:SendQTChannelChat(message)
	if not self.isEnabled or self:IsRuntimeRestrictionTypeActive("chat") then
		return false
	end
	message = SafeTrimAddonString(self, message, "")
	message = TruncateUtf8(message:gsub("[%c]", " "), 255)
	if message == "" then return false end
	local record = { text = message }
	local sent = self:Emit("QTCHAT", record, { { distribution = "MESH", scope = "global" } }, {
		owner = self,
		expires = self.API.GetTime() + 30,
	})
	if sent then self:HandleQTMeshChat(record, self:GetPlayerFullName(), { localEcho = true }) end
	return sent == true
end

function QuestTogether:ShouldShowQTChannelChatFromSender(name)
	if self:GetOption("qtChatScope") ~= "zone_only" or self:IsSelfSender(name) then
		return true
	end
	local api = self.API or {}
	if not api.GetBestMapForUnit then
		return false
	end
	local ok, localMapID = pcall(api.GetBestMapForUnit, "player")
	localMapID = ok and self:SafeToNumber(localMapID) or nil
	local remoteMapID = self:GetRecentPlayerLocationMapID(name)
	return localMapID ~= nil and remoteMapID ~= nil and localMapID == remoteMapID
end

-- The coordinator supplies an admitted origin; text itself grants no presence,
-- location, developer status or rendering permissions.
function QuestTogether:HandleQTMeshChat(record, sender, context)
	if not self.isEnabled or self:GetOption("showQTChat") == false or self:IsRuntimeRestrictionTypeActive("chat") then
		return false
	end
	if type(record) ~= "table" then return false end
	local message = record.text
	local name = SafeTrimAddonString(self, sender, "")
	if name == "" then
		return false
	end
	name = self:NormalizeMemberName(name)
	if not name or self:IsIgnoredPlayerName(name) or not self:ShouldShowQTChannelChatFromSender(name) then
		return false
	end
	local text = SafePrimitiveString(self, message, "")
	-- Preserve link labels as plain text, without accepting user-supplied UI markup.
	text = text:gsub("|H.-|h(.-)|h", "%1"):gsub("|[TA].-|[ta]", "")
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", "")
	text = TruncateUtf8(self:SafeTrimString(text:gsub("[%c]", " "), ""), 255)
	if text == "" then
		return false
	end
	local icon = "Interface\\AddOns\\QuestTogether\\Media\\ChatBubbleIcon"
	if not self:IsSelfSender(name) and (self:GetOption("showChatLogs") or self:GetOption("showChatBubbles")) then
		self:PlayAudioCue("chat")
	end
	if self:GetOption("showChatLogs") then
		self:PrintConsoleAnnouncement(text, name, nil, "QT_CHAT", icon, "texture")
	end
	if self:GetOption("showChatBubbles") then
		if self:IsSelfSender(name) then
			if self:ShouldShowOwnChatBubble() then
				self:ShowAnnouncementBubbleOnUnitNameplate("player", text, "QT_CHAT", icon, "texture")
			end
		else
			local plate = self:FindVisiblePlayerNameplateForSender("", name)
			if plate then
				self:ShowAnnouncementBubbleOnNameplate(plate, text, "QT_CHAT", icon, "texture", name)
			end
		end
	end
	return true
end

function QuestTogether:CHAT_MSG_ADDON(_, prefix, message, channel, sender, _, _, localID, name)
	self:OnCommReceived(prefix, message, channel, sender, localID, name)
end

function QuestTogether:OnCommReceived(prefix, message, channel, sender, localID, name)
	return self:ReceiveCommunication(prefix, message, channel, sender, localID, name)
end
