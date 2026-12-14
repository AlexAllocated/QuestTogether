local Addon = _G.QuestTogether
local film = Addon.newsCommercialFilm
local media = "Interface\\AddOns\\QuestTogether\\Media\\LoginAnnouncements\\"
local audio = Addon.newsCommercialAudio
local audioPrefix = media .. "CommercialAudio\\" .. audio.prefix
local volumeStep = 100 / audio.levels
local function normalizeVolume(value)
	return math.max(0, math.min(audio.levels, math.floor((value or 75) / volumeStep + .5))) * volumeStep
end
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

local function sheetsReady(addon, stage)
	if stage.pictureReady then return true end
	for _, region in pairs(stage.sheetRegions) do
		if region.IsObjectLoaded and not addon:CallOwnedUI(region, "IsObjectLoaded") then return false end
	end
	stage.pictureReady = true
	addon:CallOwnedUI(stage.poster, "Hide")
	addon:CallOwnedUI(stage.canvas, "SetScript", "OnUpdate", nil)
	return true
end

local function setPosition(addon, stage, seconds)
	stage.position = math.min(duration, math.max(0, seconds))
	stage.ended = stage.position >= duration
	local frame = math.min(film.frames - 1, math.floor(stage.position * film.fps + 0.000001))
	if frame == stage.filmFrame then return end
	local forward = stage.filmFrame and frame > stage.filmFrame
	local inset = (film.cell - film.tile) / 2
	for i, track in ipairs(film.tracks) do
		local tile = stage.tiles[i]
		local index = tile.index
		if not forward or not index or (track[index + 1] and frame >= track[index + 1]) then
			index = selectTile(track, frame)
			if index ~= tile.index then
				tile.index = index
				local cell = track[index]
				local x = (cell % perRow) * film.cell + inset
				local y = (math.floor(cell / perRow) % perRow) * film.cell + inset
				addon:CallOwnedUI(tile.region, "SetTexCoord", x / film.sheet, (x + film.tile) / film.sheet,
					y / film.sheet, (y + film.tile) / film.sheet)
			end
		end
	end
	stage.filmFrame = frame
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
	local mix = audioPrefix .. math.floor(stage.volume / volumeStep + .5) .. "-"
	local path = mix .. (tick == 0 and "CommercialScore.ogg" or string.format("%03d.ogg", tick))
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
	for _, interval in ipairs(audio.joinIntervals) do
		if tick % interval ~= 0 then
			stage.audioTick = tick - tick % interval + interval
			break
		end
	end
	return clipStart
end

function Addon:CreateNewsCommercial(parent)
	local stage = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Button", parent)
	self:CallOwnedUI(stage, "SetClipsChildren", true)
	local canvas = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Frame", stage)
	self:CallOwnedUI(canvas, "SetPoint", "TOPLEFT", stage, "TOPLEFT", 0, 0)
	self:CallOwnedUI(canvas, "SetSize", film.width, film.height)
	stage.canvas, stage.tiles, stage.sheetRegions = canvas, {}, {}
	stage.duration, stage.position = duration, 0
	local global = self.db and self.db.global
	stage.volume = normalizeVolume(self:SafeToNumber(global and global.promoVolume))
	stage.muted = stage.volume == 0
	local columns = film.width / film.tile
	for i = 1, #film.tracks do
		local region = self:CallOwnedUI(canvas, "CreateTexture", nil, "ARTWORK")
		self:CallOwnedUI(region, "SetPoint", "TOPLEFT", canvas, "TOPLEFT",
			((i - 1) % columns) * film.tile, -math.floor((i - 1) / columns) * film.tile)
		self:CallOwnedUI(region, "SetSize", film.tile, film.tile)
		if region.SetSnapToPixelGrid then self:CallOwnedUI(region, "SetSnapToPixelGrid", false) end
		if region.SetTexelSnappingBias then self:CallOwnedUI(region, "SetTexelSnappingBias", 0) end
		local page = math.floor(film.tracks[i][2] / (perRow * perRow))
		files[page] = files[page] or (media .. film.prefix .. string.format("%03d.blp", page))
		if not region.IsObjectLoaded and region.SetBlockingLoadsRequested then
			self:CallOwnedUI(region, "SetBlockingLoadsRequested", true)
		end
		self:CallOwnedUI(region, "SetTexture", files[page])
		stage.tiles[i] = {region = region, page = page}
		stage.sheetRegions[page] = region
	end
	-- Keep a single complete credit picture over the visible loading regions.
	-- During playback each region only changes its UVs on its permanent sheet.
	stage.poster = self:CallOwnedUI(canvas, "CreateTexture", nil, "OVERLAY")
	self:CallOwnedUI(stage.poster, "SetAllPoints", canvas)
	if stage.poster.SetBlockingLoadsRequested then self:CallOwnedUI(stage.poster, "SetBlockingLoadsRequested", true) end
	self:CallOwnedUI(stage.poster, "SetTexture", media .. film.prefix .. "Poster.blp")
	self:CallOwnedUI(stage.poster, "SetTexCoord", 0, film.width / 1024, 0, film.height / 1024)
	local scanlines = self:CallOwnedUI(canvas, "CreateTexture", nil, "OVERLAY", nil, 1)
	self:CallOwnedUI(scanlines, "SetAllPoints", canvas)
	self:CallOwnedUI(scanlines, "SetTexture", media .. "CableScanlines.blp")
	self:CallOwnedUI(scanlines, "SetTexCoord", 0, 1, 0, film.height / 1024)
	if not sheetsReady(self, stage) then
		self:CallOwnedUI(canvas, "SetScript", "OnUpdate", function()
			if self:CanMutateOwnedUI(canvas) then sheetsReady(self, stage) end
		end)
	end
	self:CallOwnedUI(stage, "SetScript", "OnHide", function()
		stop(self, stage)
		stage.scrubbing, stage.resumeAfterScrub = false, false
	end)
	setPosition(self, stage, 0)
	self:CallOwnedUI(stage, "SetScript", "OnClick", function()
		if stage.ended and self:CanMutateOwnedUI(stage) then self:PlayNewsCommercial(stage) end
	end)
	stage.advance = function()
		if not self:CanMutateOwnedUI(canvas) then stop(self, stage); return end
		if not sheetsReady(self, stage) then return end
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

function Addon:SetNewsCommercialVolume(stage, value)
	local volume = normalizeVolume(self:SafeToNumber(value))
	if volume == stage.volume and stage.muted == (volume == 0) then return end
	if volume == 0 and stage.volume > 0 then stage.lastAudibleVolume = stage.volume end
	stage.volume, stage.muted = volume, volume == 0
	local global = self.db and self.db.global
	if global then global.promoVolume = volume end
	if stage.muted then
		silence(self, stage)
	elseif stage.playing then
		-- Keep the old mix audible until the new one can join on a seek boundary.
		local position = stage.startedAt and clock(self) - stage.startedAt or stage.position
		stage.audioTick = math.ceil(math.max(0, position) * 4)
	end
	sync(stage)
end

function Addon:ToggleNewsCommercialMute(stage)
	self:SetNewsCommercialVolume(stage, stage.muted and (stage.lastAudibleVolume or 75) or 0)
end
