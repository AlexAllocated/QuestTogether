-- FlareUI's public API owns marker placement; its viewport defines hover visibility. No hooks
-- or writes to its frames. Keep the few row-field reads in this adapter.
local QT = _G.QuestTogether
function QT:GetFlareUIQuestTrackerAPI() return _G.FlareUI_QuestTrackerAPI end
function QT:GetFlareUIQuestTrackerFrame() return _G.FlareUI_ObjectiveTracker end

function QT:DiscoverFlareUIQuestTracker()
	local state = rawget(self, "questTrackerProviderState")
	if not state then return end
	local api = self:GetFlareUIQuestTrackerAPI()
	if state.flareAPI == api then return end
	if state.flareAPI then
		local unregister = self:GetAccessibleFrameMember(state.flareAPI, "UnregisterCallback")
		if type(unregister) == "function" then pcall(unregister, state.flareAPI, state) end
		self:UnregisterQuestTrackerProvider("FlareUI")
		state.flareAPI = nil
	end
	local getRows, active = self:GetAccessibleFrameMember(api, "GetRows"), self:GetAccessibleFrameMember(api, "IsActive")
	if type(getRows) ~= "function" or type(active) ~= "function" then return end
	local function Read(frame, key) return self:GetAccessibleFrameMember(frame, key) end
	local function QuestID(frame)
		local kind=Read(frame,"kind")
		if kind=="title" or kind=="objective" then return self:NormalizeQuestID(Read(frame,"questID")) end
	end
	local registered = self:RegisterQuestTrackerProvider({
		name = "FlareUI",
		isActive = function() return active(api) end,
		getQuestID = QuestID,
		getAnchor = function() return self:GetFlareUIQuestTrackerFrame() end,
		-- FlareUI's secure click proxy lives under UIParent, not under the row.
		-- Read its current line; the registry must still match it to a live row.
		getHoverFrame = function(frame) return Read(frame, "line") end,
		getRows = function()
			local source = getRows(api)
			if not self:CanAccessTable(source) then return end
			local result, containers, markers = {}, {}, {}
			local function Children(frame)
				local getter = Read(frame, "GetChildren")
				if type(getter) ~= "function" then return {} end
				local ok, list = pcall(function() return { getter(frame) } end)
				return ok and self:CanAccessTable(list) and list or {}
			end
			local function Container(content, clip)
				local rect = self:GetQuestFocusRect(clip)
				if content and rect and self:ReadQuestTrackerFrame(content, "GetParent") == clip then
					containers[content] = { frame = clip, rect = rect }
				end
			end
			-- Published rows describe full button slots, not every hoverable line.
			-- Use them for marker placement; observe the scroll child for partial
			-- titles and objectives whose title has scrolled out of view.
			for i = 1, math.min(#source, 256) do
				local item = source[i]
				local id = self:CanAccessTable(item) and self:NormalizeQuestID(item.questID)
				if id and id == QuestID(item.line) then
					markers[item.line] = item
					local content = self:ReadQuestTrackerFrame(item.line, "GetParent")
					Container(content, self:ReadQuestTrackerFrame(content, "GetParent"))
				end
			end
			-- Also works when no complete title/button slots remain in view.
			local holder = self:GetFlareUIQuestTrackerFrame()
			local children = Children(holder)
			for i = 1, math.min(#children, 64) do
				local clip = children[i]
				Container(self:ReadQuestTrackerFrame(clip, "GetScrollChild"), clip)
			end
			for content, clip in pairs(containers) do
				local groups, titles = {}, {}
				local parts = Children(content)
				for i = 1, math.min(#parts, 1024) do
					local part = parts[i]
					local id, kind = QuestID(part), Read(part, "kind")
					local rect = id and (kind == "title" or kind == "objective") and self:GetQuestFocusRect(part)
					if rect then
						if kind == "title" then titles[id] = part end
						local view = clip.rect
						if rect.bottom < view.top and rect.top > view.bottom and rect.right > view.left and rect.left < view.right then
							local row = groups[id]
							if not row then
								row = { frame = part, questID = id, frames = {}, excludedFrames = {}, clipFrame = clip.frame }
								groups[id] = row; result[#result + 1] = row
							end
							if kind == "title" then row.frame = part end
							row.frames[#row.frames + 1] = part
							for _, key in ipairs({ "focusButton", "questIcon", "playButton" }) do
								local button = Read(part, key)
								if button then row.excludedFrames[#row.excludedFrames + 1] = button end
							end
							local marker = kind == "title" and markers[part]
							if marker and rect.top <= view.top and rect.bottom >= view.bottom then
								row.marker = { point = marker.point, x = marker.x, y = marker.y, size = marker.size }
							end
						end
					end
				end
				for id, row in pairs(groups) do row.anchorFrame = titles[id] or row.frame end
			end
			return result
		end,
	})
	if not registered then return end
	state.flareAPI = api
	local register = Read(api, "RegisterCallback")
	if type(register) == "function" then
		local ok = pcall(register, api, state, function()
			if rawget(self, "questTrackerProviderState") == state and state.flareAPI == api then self:RequestQuestTrackerProviderRefresh("FlareUI") end
		end)
		if not ok then self:RecordDiagnosticError("external_tracker", "FlareUI layout callback unavailable") end
	end
end
