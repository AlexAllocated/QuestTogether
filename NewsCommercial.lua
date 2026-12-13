local Addon = _G.QuestTogether
local film = Addon.newsCommercialFilm
local media = "Interface\\AddOns\\QuestTogether\\Media\\LoginAnnouncements\\"
local audio = Addon.newsCommercialAudio
local audioPrefix = media .. "CommercialAudio\\" .. audio.prefix
local music = audioPrefix .. "CommercialScore.ogg"
local duration = audio.duration
local perRow = film.sheet / film.cell
local files = {}

local function selectTile(track, frame)
	local lo, hi = 1, #track / 2
	while lo < hi do
		local mid = math.floor((lo + hi + 1) / 2)
		if track[mid * 2 - 1] <= frame then lo = mid else hi = mid - 1 end
	end
	return lo * 2
end

local lastPage = 0
for _, track in ipairs(film.tracks) do
	lastPage = math.max(lastPage, math.floor(track[#track] / (perRow * perRow)))
end

local function sheetPath(page)
	files[page] = files[page] or (media .. film.prefix .. string.format("%03d.blp", page))
	return files[page]
end

local function setPosition(addon, stage, seconds)
	stage.position = math.min(duration, math.max(0, seconds))
	stage.ended = stage.position >= duration
	local frame = math.min(film.frames - 1, math.floor(stage.position * film.fps + 0.000001))
	if frame == stage.filmFrame and not stage.waitingForPicture then return end
	local forward = stage.filmFrame and frame > stage.filmFrame
	local dirty, ready, newest = stage.dirty, true, 0
	local count = 0
	for i, track in ipairs(film.tracks) do
		local tile = stage.tiles[i]
		local index = tile.index
		if not forward or not index or (track[index + 1] and frame >= track[index + 1]) then
			index = selectTile(track, frame)
			if index ~= tile.index then
				local cell = track[index]
				local page = math.floor(cell / (perRow * perRow))
				newest = math.max(newest, page)
				if page ~= tile.page then
					if page ~= tile.backPage then
						addon:CallOwnedUI(tile.back, "SetTexture", sheetPath(page))
						tile.backPage = page
					end
					if tile.back.IsObjectLoaded and not addon:CallOwnedUI(tile.back, "IsObjectLoaded") then
						ready = false
					end
				end
				count = count + 1
				dirty[count], tile.nextIndex, tile.nextPage, tile.nextCell = tile, index, page, cell
			end
		end
	end
	if count > 0 and newest < lastPage and stage.preloadedPage ~= newest + 1 then
		stage.preloadedPage = newest + 1
		addon:CallOwnedUI(stage.preload, "SetTexture", sheetPath(newest + 1))
	end
	if not ready then
		if not stage.waitingForPicture then
			stage.waitingForPicture = true
			addon:CallOwnedUI(stage.canvas, "SetScript", "OnUpdate", stage.retryPicture)
		end
		return
	end
	-- WoW can stream a sheet over multiple render frames. Commit the entire
	-- picture together so no visible region ever points at an unloaded sheet.
	local inset = (film.cell - film.tile) / 2
	for n = 1, count do
		local tile = dirty[n]
		local region = tile.nextPage == tile.page and tile.region or tile.back
		local cell = tile.nextCell
		local x = (cell % perRow) * film.cell + inset
		local y = (math.floor(cell / perRow) % perRow) * film.cell + inset
		addon:CallOwnedUI(region, "SetTexCoord", x / film.sheet, (x + film.tile) / film.sheet,
			y / film.sheet, (y + film.tile) / film.sheet)
		if region ~= tile.region then
			addon:CallOwnedUI(region, "Show")
			addon:CallOwnedUI(tile.region, "Hide")
			tile.region, tile.back = region, tile.region
			tile.page, tile.backPage = tile.nextPage, tile.page
		end
		tile.index = tile.nextIndex
	end
	stage.filmFrame = frame
	if stage.waitingForPicture then
		stage.waitingForPicture = nil
		addon:CallOwnedUI(stage.canvas, "SetScript", "OnUpdate", nil)
	end
end

local function silence(addon, stage)
	if stage.soundHandle then
		addon.API.StopAudioFile(stage.soundHandle)
		stage.soundHandle = nil
	end
	stage.audioTick, stage.audioWaitSince, stage.lastAudioPoll = nil, nil, nil
end

local function stop(addon, stage)
	silence(addon, stage)
	stage.startedAt, stage.playing = nil, false
	if addon:CanMutateOwnedUI(stage, true) then stage:SetScript("OnUpdate", nil) end
end

local function sync(stage)
	if stage.syncControls then stage.syncControls() end
end

local function start(addon, stage)
	stage.playing, stage.startedAt = true, nil
	if not stage.muted then stage.audioTick = math.ceil(stage.position * 4) end
	addon:CallOwnedUI(stage, "SetScript", "OnUpdate", stage.advance)
	sync(stage)
end

local function clock(addon)
	return (addon.API.GetPreciseTime or addon.API.GetTime)()
end

local function playbackPosition(addon, stage)
	local now = clock(addon)
	if stage.audioWaitSince then
		local playing = addon.API.IsAudioFilePlaying(stage.soundHandle)
		if playing == false and now - stage.audioWaitSince < 1 then
			stage.lastAudioPoll = now
			return stage.position
		end
		-- The sound may already be running after a long render stall. Anchor to
		-- the last observation before it started, rather than replaying that gap.
		local onset = stage.lastAudioPoll or stage.audioWaitSince
		stage.startedAt = onset - stage.position
		stage.audioWaitSince, stage.lastAudioPoll = nil, nil
	end
	stage.startedAt = stage.startedAt or now - stage.position
	local seconds = math.max(0, now - stage.startedAt)
	local tick = math.floor(seconds * 4 + .000001)
	if seconds >= duration or not stage.audioTick or tick < stage.audioTick then return seconds end

	silence(addon, stage)
	local path = tick == 0 and music or audioPrefix .. string.format("%03d.ogg", tick)
	local played, handle = addon.API.PlayAudioFile(path)
	if not played then return seconds end
	stage.soundHandle = handle
	-- Use the actual start of the chosen clip as the picture's time reference.
	-- A late UI update or a slow PlaySoundFile call must not leave the film ahead.
	local dispatchedAt = clock(addon)
	local clipStart = tick / 4
	stage.startedAt = dispatchedAt - clipStart
	if handle and addon.API.IsAudioFilePlaying and addon.API.IsAudioFilePlaying(handle) == false then
		stage.audioWaitSince, stage.startedAt = dispatchedAt, nil
	end
	if tick % 16 ~= 0 then stage.audioTick = tick - tick % 16 + 16 end
	return clipStart
end

function Addon:CreateNewsCommercial(parent)
	local stage = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Button", parent)
	self:CallOwnedUI(stage, "SetClipsChildren", true)
	local canvas = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Frame", stage)
	self:CallOwnedUI(canvas, "SetPoint", "TOPLEFT", stage, "TOPLEFT", 0, 0)
	self:CallOwnedUI(canvas, "SetSize", film.width, film.height)
	stage.canvas, stage.tiles, stage.dirty = canvas, {}, {}
	stage.preload = self:CallOwnedUI(canvas, "CreateTexture", nil, "ARTWORK")
	self:CallOwnedUI(stage.preload, "Hide")
	stage.retryPicture = function()
		if self:CanMutateOwnedUI(canvas) then setPosition(self, stage, stage.position) end
	end
	stage.duration, stage.position = duration, 0
	local columns = film.width / film.tile
	for i = 1, #film.tracks do
		local region = self:CallOwnedUI(canvas, "CreateTexture", nil, "ARTWORK")
		self:CallOwnedUI(region, "SetPoint", "TOPLEFT", canvas, "TOPLEFT",
			((i - 1) % columns) * film.tile, -math.floor((i - 1) / columns) * film.tile)
		self:CallOwnedUI(region, "SetSize", film.tile, film.tile)
		if region.SetSnapToPixelGrid then self:CallOwnedUI(region, "SetSnapToPixelGrid", false) end
		if region.SetTexelSnappingBias then self:CallOwnedUI(region, "SetTexelSnappingBias", 0) end
		local back = self:CallOwnedUI(canvas, "CreateTexture", nil, "ARTWORK")
		self:CallOwnedUI(back, "SetAllPoints", region)
		if back.SetSnapToPixelGrid then self:CallOwnedUI(back, "SetSnapToPixelGrid", false) end
		if back.SetTexelSnappingBias then self:CallOwnedUI(back, "SetTexelSnappingBias", 0) end
		if not back.IsObjectLoaded and back.SetBlockingLoadsRequested then
			self:CallOwnedUI(back, "SetBlockingLoadsRequested", true)
			self:CallOwnedUI(region, "SetBlockingLoadsRequested", true)
		end
		self:CallOwnedUI(back, "Hide")
		stage.tiles[i] = {region = region, back = back}
	end
	self:CallOwnedUI(stage, "SetScript", "OnHide", function()
		stop(self, stage)
		stage.waitingForPicture = nil
		if self:CanMutateOwnedUI(canvas, true) then canvas:SetScript("OnUpdate", nil) end
		stage.scrubbing, stage.resumeAfterScrub = false, false
	end)
	setPosition(self, stage, 0)
	self:CallOwnedUI(stage, "SetScript", "OnClick", function()
		if stage.ended and self:CanMutateOwnedUI(stage) then self:PlayNewsCommercial(stage) end
	end)
	stage.advance = function()
		if not self:CanMutateOwnedUI(canvas) then stop(self, stage); return end
		setPosition(self, stage, playbackPosition(self, stage))
		if stage.ended then stop(self, stage) end
		sync(stage)
	end
	return stage
end

function Addon:CueNewsCommercial(stage)
	stop(self, stage)
	stage.scrubbing, stage.resumeAfterScrub = false, false
	setPosition(self, stage, 0)
	sync(stage)
end

function Addon:PlayNewsCommercial(stage)
	self:CueNewsCommercial(stage)
	start(self, stage)
end

function Addon:ToggleNewsCommercialPlayback(stage)
	if stage.scrubbing then return end
	if stage.playing then
		if stage.startedAt then setPosition(self, stage, clock(self) - stage.startedAt) end
		stop(self, stage)
		sync(stage)
	elseif stage.ended then
		self:PlayNewsCommercial(stage)
	else
		start(self, stage)
	end
end

function Addon:SeekNewsCommercial(stage, seconds)
	local playing = stage.playing
	stop(self, stage)
	setPosition(self, stage, seconds)
	if playing and not stage.ended then start(self, stage) else sync(stage) end
end

function Addon:SetNewsCommercialScrubbing(stage, active)
	if active then
		if stage.scrubbing then return end
		stage.resumeAfterScrub = stage.playing
		if stage.playing then self:ToggleNewsCommercialPlayback(stage) end
		stage.scrubbing = true
	else
		if not stage.scrubbing then return end
		stage.scrubbing = false
		if stage.resumeAfterScrub and not stage.ended then start(self, stage) end
		stage.resumeAfterScrub = false
	end
	sync(stage)
end

function Addon:ToggleNewsCommercialMute(stage)
	stage.muted = not stage.muted
	silence(self, stage)
	if not stage.muted and stage.playing then
		local position = stage.startedAt and clock(self) - stage.startedAt or stage.position
		stage.audioTick = math.ceil(math.max(0, position) * 4)
	end
	sync(stage)
end
