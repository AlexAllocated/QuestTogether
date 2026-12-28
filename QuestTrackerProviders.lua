-- External trackers describe their rows. QT observes them without hooks,
-- reparenting, cached quest identities, or a second focus/navigation owner.
local QT = _G.QuestTogether
local MAX_PROVIDERS, MAX_ROWS, MAX_FRAMES = 16, 256, 64

function QT:InitializeQuestTrackerProviders()
	self.questTrackerProviderState = { providers = {}, order = {}, rows = {} }
end
QT:InitializeQuestTrackerProviders()

function QT:ReadQuestTrackerFrame(frame, method, ...)
	local fn = self:GetAccessibleFrameMember(frame, method)
	if type(fn) ~= "function" then return end
	local ok, value = pcall(fn, frame, ...)
	if ok and self:CanAccessValue(value) then return value end
end

local function Call(a, provider, method, ...)
	local fn = provider[method]
	if not fn then return end
	local ok, value = pcall(fn, ...)
	if not ok then
		if not provider.failures[method] then a:RecordDiagnosticError("external_tracker", provider.name .. ": " .. method .. " failed") end
		provider.failures[method] = true
		return
	end
	provider.failures[method] = nil
	if a:CanAccessValue(value) then return value end
end

local function Visible(a, frame)
	return a:CanAccessForeignFrame(frame, true) and a:ReadQuestTrackerFrame(frame, "IsVisible") == true
end

local function Active(a, provider)
	return not provider.isActive or Call(a, provider, "isActive") == true
end

function QT:RegisterQuestTrackerProvider(config)
	local state = rawget(self, "questTrackerProviderState")
	if not state or not self:CanAccessTable(config) then return false end
	local name = config.name
	if type(name) ~= "string" or #name == 0 or #name > 80 or type(config.getRows) ~= "function"
		or type(config.getQuestID) ~= "function" then return false end
	local copy = { name = name, failures = {} }
	for _, key in ipairs({ "getRows", "getQuestID", "isActive", "getAnchor", "getHoverFrame" }) do
		if config[key] ~= nil and type(config[key]) ~= "function" then return false end
		copy[key] = config[key]
	end
	if not state.providers[name] then
		if #state.order >= MAX_PROVIDERS then return false end
		state.order[#state.order + 1] = name
	end
	state.providers[name] = copy
	self:RequestQuestTrackerProviderRefresh()
	return true
end

function QT:UnregisterQuestTrackerProvider(name)
	local state = rawget(self, "questTrackerProviderState")
	if not state or type(name) ~= "string" or not state.providers[name] then return false end
	state.providers[name] = nil
	for i, key in ipairs(state.order) do if key == name then table.remove(state.order, i); break end end
	self:RequestQuestTrackerProviderRefresh()
	return true
end

function QT:RequestQuestTrackerProviderRefresh(name)
	local state = rawget(self, "questTrackerProviderState")
	if not state or (name and not state.providers[name]) then return false end
	state.validUntil = nil
	if self.isEnabled and not self.isLoggingOut then
		self:ScheduleRuntimeWork("external_quest_trackers", "quest_focus_render", function()
			if not self.isEnabled or self.isLoggingOut then return end
			self:RefreshExternalQuestTrackerRows()
			self:UpdateQuestFocusWindow()
			self:UpdatePartyQuestFocusIndicators()
		end, { mode = "nextFrame", coalesce = true, reason = "external tracker layout" })
	end
	return true
end

function QT:IsExternalQuestTrackerRowCurrent(row)
	local state = rawget(self, "questTrackerProviderState")
	return state and state.providers[row.provider.name] == row.provider and Active(self, row.provider)
		and Visible(self, row.frame) and self:NormalizeQuestID(Call(self, row.provider, "getQuestID", row.frame)) == row.questID
end

-- A layout callback invalidates immediately. The deadline covers providers
-- which recycle rows without a notification. Still validate each hit live.
function QT:EnsureTrackerLayout()
	local state=rawget(self,"questTrackerProviderState")
	if not state then return end
	self:DiscoverFlareUIQuestTracker()
	local now=self.API.GetTime()
	if state.validUntil and now>=state.sampledAt and now<state.validUntil then return end
	self:RefreshExternalQuestTrackerRows()
end

function QT:RefreshRecycledTrackerRow(frame)
	local state=rawget(self,"questTrackerProviderState")
	if not state or not state.flareAPI or not self:CanAccessForeignFrame(frame,true) then return end
	local proxy=self:GetAccessibleFrameMember(frame,"line")
	local part=proxy or frame
	local id=self:NormalizeQuestID(self:GetAccessibleFrameMember(part,"questID"))
	local kind=self:GetAccessibleFrameMember(part,"kind")
	if kind~="title" and kind~="objective" then id=nil end
	if state.parts and state.parts[part] ~= id then
		self:RefreshExternalQuestTrackerRows()
	end
end

function QT:MightOwnTrackerTooltip(frame)
	local state=rawget(self,"questTrackerProviderState")
	if not state or not frame or not self:CanAccessForeignFrame(frame,true) then return false end
	for _,name in ipairs(state.order) do
		local provider=state.providers[name]
		local target=Call(self,provider,"getHoverFrame",frame) or frame
		if state.parts and state.parts[target] then return true end
		if self:NormalizeQuestID(Call(self,provider,"getQuestID",target)) then return true end
		for _=1,16 do
			target=self:ReadQuestTrackerFrame(target,"GetParent")
			if not self:CanAccessForeignFrame(target,true) then break end
			if state.parts and state.parts[target] then return true end
		end
	end
	return false
end

function QT:RefreshExternalQuestTrackerRows()
	local state = rawget(self, "questTrackerProviderState")
	if not state or not self.isEnabled or self.isLoggingOut or self:IsWorkBlocked("foreign_frame_mutation") then return end
	self:DiscoverFlareUIQuestTracker()
	local rows = {}
	for _, name in ipairs(state.order) do
		local provider = state.providers[name]
		local source = Active(self, provider) and Call(self, provider, "getRows")
		if self:CanAccessTable(source) then
			for i = 1, math.min(#source, MAX_ROWS) do
				local item = source[i]
				if self:CanAccessTable(item) then
					local row = { provider = provider, frame = item.frame, questID = self:NormalizeQuestID(item.questID),
						clipFrame = item.clipFrame, anchorFrame = item.anchorFrame, frames = {}, excludedFrames = {} }
					if self:CanAccessTable(item.marker) then
						row.marker = { point = item.marker.point, x = item.marker.x, y = item.marker.y, size = item.marker.size }
					end
					if row.questID and self:IsExternalQuestTrackerRowCurrent(row) then
						row.frames[1] = row.frame
						for _, key in ipairs({ "frames", "excludedFrames" }) do
							if self:CanAccessTable(item[key]) then
								for j = 1, math.min(#item[key], MAX_FRAMES) do
									local f = item[key][j]
									if self:CanAccessForeignFrame(f, true) and f ~= row.frame then row[key][#row[key] + 1] = f end
								end
							end
						end
						rows[#rows + 1] = row
					end
				end
			end
		end
	end
	state.rows,state.parts = rows,{}
	for _,row in ipairs(rows) do
		for _,part in ipairs(row.frames) do state.parts[part]=row.questID end
	end
	state.sampledAt=self.API.GetTime()
	state.validUntil=state.sampledAt+.2
	self:InstallExternalQuestFocusTooltipObserver()
end

function QT:QuestTrackerFrameContains(parent, frame)
	if not parent then return false end
	for _ = 1, 16 do
		if not self:CanAccessForeignFrame(frame, true) then return false end
		if frame == parent then return true end
		frame = self:ReadQuestTrackerFrame(frame, "GetParent")
	end
	return false
end

function QT:IsExternalQuestTrackerPart(row, frame)
	for _, part in ipairs(row.frames) do
		if Visible(self, part) and self:NormalizeQuestID(Call(self, row.provider, "getQuestID", part)) == row.questID
			and self:QuestTrackerFrameContains(part, frame) then
			local rect, clip = self:GetQuestFocusRect(part), row.clipFrame and self:GetQuestFocusRect(row.clipFrame)
			if rect and (not row.clipFrame or (clip and rect.bottom < clip.top and rect.top > clip.bottom
				and rect.right > clip.left and rect.left < clip.right)) then return part end
		end
	end
	return false
end

function QT:ResolveExternalQuestTrackerHover(frame)
	local state = rawget(self, "questTrackerProviderState")
	for _, row in ipairs(state and state.rows or {}) do
		if self:IsExternalQuestTrackerRowCurrent(row) then
			for _, excluded in ipairs(row.excludedFrames) do
				if self:QuestTrackerFrameContains(excluded, frame) then return nil, nil, false, true end
			end
			local target = Call(self, row.provider, "getHoverFrame", frame) or frame
			local part = self:IsExternalQuestTrackerPart(row, target)
			if part then return row.questID, part, false, false, row end
		end
	end
end

function QT:FindExternalQuestTrackerAtCursor(foci, world)
	local state = rawget(self, "questTrackerProviderState")
	local x, y = self:GetWindowDragCursor()
	if not x or not y then return end
	local root = self:GetOwnedUIParent()
	local function Under(frame)
		local r = self:GetQuestFocusRect(frame)
		return r and x >= r.left and x <= r.right and y <= r.top and y >= r.bottom
	end
	for _, row in ipairs(state and state.rows or {}) do
		if self:IsExternalQuestTrackerRowCurrent(row) and (not row.clipFrame or Under(row.clipFrame)) then
			local exposed = true
			for i = 1, math.min(#foci, 8) do
				local f = foci[i]
				if f ~= root and f ~= world and not self:QuestTrackerFrameContains(f, row.frame) then exposed = false; break end
			end
			for _, excluded in ipairs(row.excludedFrames) do if Under(excluded) then exposed = false end end
			if exposed then
				for _, part in ipairs(row.frames) do
					if Under(part) and self:IsExternalQuestTrackerPart(row, part) then return row.questID, part, false, row end
				end
			end
		end
	end
end

function QT:GetExternalQuestTrackerHoverAnchor(row)
	if row and self:IsExternalQuestTrackerRowCurrent(row) and Visible(self, row.anchorFrame)
		and self:NormalizeQuestID(Call(self, row.provider, "getQuestID", row.anchorFrame)) == row.questID then
		return row.anchorFrame
	end
end

function QT:GetExternalQuestTrackerAnchor()
	local state = rawget(self, "questTrackerProviderState")
	for _, name in ipairs(state and state.order or {}) do
		local p = state.providers[name]
		local frame = Active(self, p) and Call(self, p, "getAnchor")
		if Visible(self, frame) then return frame end
	end
end

function QT:GetExternalQuestTrackerMarker(questID)
	local state = rawget(self, "questTrackerProviderState")
	for _, row in ipairs(state and state.rows or {}) do
		if row.questID == questID and self:IsExternalQuestTrackerRowCurrent(row) then
			local rect, marker = self:GetQuestFocusRect(row.frame), row.marker
			local root = self:GetQuestFocusRect(self:GetOwnedUIParent())
			if rect and root and self:CanAccessTable(marker) then
				local x, y, size = self:SafeToNumber(marker.x), self:SafeToNumber(marker.y), self:SafeToNumber(marker.size)
				local strata = self:ReadQuestTrackerFrame(row.frame, "GetFrameStrata")
				local level = self:SafeToNumber(self:ReadQuestTrackerFrame(row.frame, "GetFrameLevel"))
				if x and y and size and level and x == x and y == y and size > 0 and size < 1000
					and math.abs(x) < 100000 and math.abs(y) < 100000 and level >= 0 and level < 10000
					and (marker.point == "TOPLEFT" or marker.point == "TOPRIGHT")
					and ({ BACKGROUND = true, LOW = true, MEDIUM = true, HIGH = true, DIALOG = true })[strata] then
					return { edge = x, top = y, scale = root.scale, height = size, level = level + 1, strata = strata,
						direction = marker.point == "TOPLEFT" and 1 or -1 }
				end
			end
		end
	end
end

_G.QuestTogether_RegisterTracker = function(config) return QT:RegisterQuestTrackerProvider(config) end
_G.QuestTogether_RefreshTracker = function(name) return QT:RequestQuestTrackerProviderRefresh(name) end
_G.QuestTogether_UnregisterTracker = function(name) return QT:UnregisterQuestTrackerProvider(name) end
