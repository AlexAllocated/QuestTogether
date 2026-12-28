--[[
QuestTogether Group Roster State

This file now owns only lightweight group identity data:
1) Normalized player/member names.
2) Current party/raid roster membership.
3) Class metadata for grouped players.
]]

local QuestTogether = _G.QuestTogether

QuestTogether.partyMembers = QuestTogether.partyMembers or {}
QuestTogether.partyMemberOrder = QuestTogether.partyMemberOrder or {}
QuestTogether.partyRosterFingerprint = QuestTogether.partyRosterFingerprint or ""

local function SafeText(value, fallback)
	return QuestTogether:SafeToString(value, fallback or "")
end

local function SafeMatch(text, pattern)
	local safeText = SafeText(text, "")
	if safeText == "" then
		return nil
	end

	local ok, first, second = pcall(string.match, safeText, pattern)
	if not ok then
		return nil
	end

	return first, second
end

local function NormalizeRealmName(addon, realmName)
	if not addon:CanAccessValue(realmName) then
		return nil
	end
	if realmName == nil or realmName == "" then
		realmName = addon.API.GetRealmName() or ""
	end
	if addon and addon.SafeStripWhitespace then
		return addon:SafeStripWhitespace(realmName, "")
	end
	-- Realm values can come from protected APIs; keep fallback normalization non-fatal.
	local okText, textValue = pcall(tostring, realmName)
	if not okText then
		return ""
	end
	local okStrip, stripped = pcall(string.gsub, textValue, "%s+", "")
	if not okStrip then
		return ""
	end
	return stripped
end

local function SortNames(nameList)
	table.sort(nameList, function(left, right)
		return SafeText(left, "") < SafeText(right, "")
	end)
end

function QuestTogether:UsesRegionalPlayerNames()
	local getter = self.API and self.API.RegionalUniqueNamesEnabled
	if type(getter) ~= "function" then
		return false
	end
	local ok, enabled = pcall(getter)
	return ok and self:CanAccessValue(enabled) and enabled == true
end

function QuestTogether:NormalizeMemberName(name)
	name = self:SafeTrimString(name, "")
	if name == "" then
		return nil
	end
	if self:UsesRegionalPlayerNames() then
		-- Forever transports First Surname, while old QT payloads used
		-- First-Surname. Normalize both to the native full identity. Never
		-- append a realm or remove a surname because of a display setting.
		local first, surname = SafeMatch(name, "^([^%s%-]+)%-(.+)$")
		if first and surname then
			return first .. " " .. surname
		end
		return name
	end

	local baseName, realmName = SafeMatch(name, "^([^%-]+)%-(.+)$")
	if not baseName then
		baseName = name
		realmName = NormalizeRealmName(self, nil)
	else
		realmName = NormalizeRealmName(self, realmName)
	end
	if not realmName or realmName == "" then
		return nil
	end

	local normalized = baseName .. "-" .. realmName
	return normalized
end

function QuestTogether:GetUnitFullName(unitToken)
	local name, realm
	if self.API.UnitFullName then
		name, realm = self.API.UnitFullName(unitToken)
	end
	name = self:SafeTrimString(name, "")
	if name == "" then
		local fallback = self:SafeTrimString(self.API.UnitName and self.API.UnitName(unitToken), "")
		-- A first name cannot establish a surname or a cross-realm party
		-- member's realm. Retry a populated slot instead of guessing.
		if self:UsesRegionalPlayerNames() then
			fallback = self:NormalizeMemberName(fallback)
			if not fallback or not fallback:find(" ", 1, true) then return nil end
			return fallback
		end
		if (SafeMatch(unitToken, "^party%d+$") or SafeMatch(unitToken, "^raid%d+$"))
			and self.API.UnitFullName and not fallback:find("-", 1, true) then return nil end
		return self:NormalizeMemberName(fallback)
	end
	if self:UsesRegionalPlayerNames() then
		if not self:CanAccessValue(realm) then
			return nil
		end
		local surname = self:SafeTrimString(realm, "")
		if surname ~= "" and not name:find(" ", 1, true) then
			name = name .. " " .. surname
		end
		local fullName = self:NormalizeMemberName(name)
		if fullName and fullName:find(" ", 1, true) then return fullName end
		return nil
	end
	realm = NormalizeRealmName(self, realm)
	if name == "" or not realm or realm == "" then
		return nil
	end
	return name .. "-" .. realm
end

function QuestTogether:GetPlayerFullName()
	return self:GetUnitFullName("player")
end

function QuestTogether:InitializePartyState()
	self.partyMembers = self.partyMembers or {}
	self.partyMemberOrder = self.partyMemberOrder or {}
	self.partyRosterFingerprint = self.partyRosterFingerprint or ""
end

local function AddUnitToRoster(addon, unitToken, membersByName, orderedNames)
	if not addon.API.UnitExists(unitToken) then
		return
	end

	local fullName = addon:GetUnitFullName(unitToken)

	if not fullName then return true end
	if membersByName[fullName] then
		return not unitToken:find("^raid")
	end

	local _, classFile = addon.API.UnitClass(unitToken)
	classFile = addon:SafeTrimString(classFile, "")
	membersByName[fullName] = {
		fullName = fullName,
		displayName = addon:GetShortDisplayName(fullName),
		classFile = classFile ~= "" and classFile or nil,
	}
	orderedNames[#orderedNames + 1] = fullName
	return false
end

function QuestTogether:RefreshPartyRoster()
	-- Stamp the departing roster before replacing it, so leaving a long party
	-- records when we last grouped rather than only when that party formed.
	self:RecordRecentCompanions(true)
	local membersByName = {}
	local orderedNames = {}

	local incomplete = AddUnitToRoster(self, "player", membersByName, orderedNames) or #orderedNames == 0

	if self.API.IsInRaid() then
		for raidIndex = 1, 40 do
			incomplete = AddUnitToRoster(self, "raid" .. SafeText(raidIndex, ""), membersByName, orderedNames) or incomplete
		end
	else
		for partyIndex = 1, 4 do
			incomplete = AddUnitToRoster(self, "party" .. SafeText(partyIndex, ""), membersByName, orderedNames) or incomplete
		end
	end

	-- UnitExists can lag the native count on the same loading screen.
	if self.API.GetPartyJoinInfo then
		local grouped, _, count = self.API.GetPartyJoinInfo()
		if grouped and count and #orderedNames < count then incomplete = true end
	end
	self.partyRosterIncomplete = incomplete == true
	if incomplete and self.API.GetTime then
		local delay = math.min(30, (self.partyRosterRetryDelay or 0.5) * 2)
		self.partyRosterRetryDelay = delay
		self.partyRosterRetryAt = self.partyRosterRetryAt or self.API.GetTime() + delay
		self:WakeFeature("Party","RecoverPartyRoster",self.partyRosterRetryAt)
	else
		self.partyRosterRetryAt, self.partyRosterRetryDelay = nil, nil
	end
	SortNames(orderedNames)
	self.partyMembers = membersByName
	self.partyMemberOrder = orderedNames
	self.partyRosterFingerprint = table.concat(orderedNames, "|")
	local visuals = rawget(self, "partyVisualState")
	if visuals then visuals.localAt, visuals.localInfo = nil, nil end
	self:RecordRecentCompanions()
end

-- Native unit names can resolve after the last GROUP_ROSTER_UPDATE.
function QuestTogether:RecoverPartyRoster()
	if self.isLoggingOut or not self.partyRosterRetryAt or self.API.GetTime() < self.partyRosterRetryAt then return end
	self.partyRosterRetryAt = nil
	if self.API.UnitExists and self.API.UnitExists("player") then
		self:HandleGroupRosterChanged("roster_recovery")
	elseif self.partyRosterIncomplete then
		self.partyRosterRetryAt = self.API.GetTime() + 5
	end
end

function QuestTogether:GetPartyRosterFingerprint()
	return self.partyRosterFingerprint or ""
end

function QuestTogether:IsGroupedSender(senderName)
	local normalizedName = self:NormalizeMemberName(senderName)
	if not normalizedName then
		return false
	end
	return self.partyMembers and self.partyMembers[normalizedName] ~= nil
end

function QuestTogether:GetGroupedSenderClassFile(senderName)
	local normalizedName = self:NormalizeMemberName(senderName)
	if not normalizedName then
		return nil
	end

	local member = self.partyMembers and self.partyMembers[normalizedName]
	return member and member.classFile or nil
end
