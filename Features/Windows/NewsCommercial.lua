local _, namespace = ...
local Addon = _G.QuestTogether
local film = Addon.newsCommercialFilm
local media = "Interface\\AddOns\\QuestTogether\\Media\\LoginAnnouncements\\"
local audio = Addon.newsCommercialAudio
local volumeStep = 100 / audio.levels
local function normalizeVolume(value)
	return math.max(0, math.min(audio.levels, math.floor((value or 75) / volumeStep + .5))) * volumeStep
end
local duration = audio.duration
local tickRate = audio.ticksPerSecond
local lastTick = math.ceil(duration * tickRate) - 1
local function updateCaption(addon, stage)
	local lines = stage.captionTrack
	if not stage.subtitlesEnabled or not lines then return end
	local at = stage.position
	-- Keep captions clear of the monitor's spell instructions along the bottom.
	local above = at >= 8.85 and at < 18.25
	if stage.captionAbove ~= above then
		addon:CallOwnedUI(stage.captionBand, "ClearAllPoints")
		local anchor = above and "TOP" or "BOTTOM"
		addon:CallOwnedUI(stage.captionBand, "SetPoint", anchor, stage.canvas, anchor, 0, above and -10 or 12)
		stage.captionAbove = above
	end
	if stage.captionFrom and stage.captionFrom <= at and at < stage.captionUntil then return end
	local from, untilTime = 0, duration + 1
	local text
	for _, cue in ipairs(lines) do
		if at < cue[1] then
			untilTime = cue[1]
			break
		end
		if at < cue[2] then
			from, untilTime, text = cue[1], cue[2], cue[3]
			break
		end
		from = cue[2]
	end
	stage.captionFrom, stage.captionUntil = from, untilTime
	if not text then
		addon:CallOwnedUI(stage.captionBand, "Hide")
		return
	end
	local label = stage.captionLabel
	addon:CallOwnedUI(label, "SetWidth", 0)
	addon:CallOwnedUI(label, "SetText", text)
	local width = math.min(540, math.ceil(addon:SafeToNumber(addon:CallOwnedUI(label, "GetStringWidth")) or 540) + 2)
	addon:CallOwnedUI(label, "SetWidth", width)
	local height = addon:SafeToNumber(addon:CallOwnedUI(label, "GetStringHeight")) or 36
	addon:CallOwnedUI(stage.captionBand, "SetSize", width + 20, height + 10)
	addon:CallOwnedUI(stage.captionBand, "Show")
end

local function refreshCaptions(addon, stage)
	stage.captionFrom, stage.captionUntil = nil, nil
	addon:CallOwnedUI(stage.captionBand, "Hide")
	updateCaption(addon, stage)
end

function Addon:SetNewsCommercialLocale(stage, previewLocale)
	self:SetCommercialPictureLocale(stage, previewLocale or namespace.locale)
	local locale = stage.picture.locale
	stage.audioPrefix = media .. "CommercialAudio\\" .. locale .. "\\" .. audio.prefixes[locale]
	stage.captionTrack = namespace.commercialCaptionTracks[locale]
	refreshCaptions(self, stage)
end

function Addon:SetNewsCommercialSubtitles(stage, enabled)
	stage.subtitlesEnabled = enabled
	if self.db and self.db.global then self.db.global.promoSubtitles = enabled end
	refreshCaptions(self, stage)
	if stage.syncControls then stage.syncControls() end
end

local function setPosition(addon, stage, seconds)
	stage.position = math.min(duration, math.max(0, seconds))
	stage.ended = stage.position >= duration
	updateCaption(addon, stage)
	local frame = math.min(film.frames - 1, math.floor(stage.position * film.fps + 0.000001))
	if frame ~= stage.filmFrame then addon:DrawCommercialPicture(stage, frame) end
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
	if not stage.muted then
		-- Scrubbing can preview any frame. Start the selected sound and picture
		-- together on the nearest playable half-second when playback resumes.
		local tick = math.min(lastTick, math.floor(stage.position * tickRate + .5))
		stage.audioTick = tick
		setPosition(addon, stage, tick / tickRate)
	end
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
	local tick = math.min(lastTick, math.floor(seconds * tickRate + .000001))
	if seconds >= duration or not stage.audioTick or tick < stage.audioTick then return seconds end

	silence(addon, stage)
	local mix = stage.audioPrefix .. math.floor(stage.volume / volumeStep + .5) .. "-"
	local path = mix .. (tick == 0 and "CommercialScore.ogg" or string.format("%03d.ogg", tick))
	local played, handle = addon.API.PlayAudioFile(path)
	if not played then return seconds end
	stage.soundHandle = handle
	-- Use the actual start of the chosen clip as the picture's time reference.
	-- A late UI update or a slow PlaySoundFile call must not leave the film ahead.
	local dispatchedAt = clock(addon)
	local clipStart = tick / tickRate
	stage.startedAt = dispatchedAt - clipStart
	if handle and addon.API.IsAudioFilePlaying and addon.API.IsAudioFilePlaying(handle) == false then
		stage.audioWaitSince, stage.startedAt = dispatchedAt, nil
	end
	if tick > 0 then
		local span = 1
		while span < audio.maxClipTicks and tick % (2 * span) == 0 do span = 2 * span end
		stage.audioTick = tick + span
	end
	return clipStart
end

function Addon:CreateNewsCommercial(parent)
	local stage = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Button", parent)
	self:CallOwnedUI(stage, "SetClipsChildren", true)
	local canvas = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Frame", stage)
	self:CallOwnedUI(canvas, "SetPoint", "TOPLEFT", stage, "TOPLEFT", 0, 0)
	self:CallOwnedUI(canvas, "SetSize", film.width, film.height)
	stage.canvas = canvas
	stage.duration, stage.position = duration, 0
	local global = self.db and self.db.global
	stage.subtitlesEnabled = not global or global.promoSubtitles ~= false
	stage.volume = normalizeVolume(self:SafeToNumber(global and global.promoVolume))
	stage.muted = stage.volume == 0
	local fx = self:CreateCommercialPicture(stage)
	local scanlines = self:CallOwnedUI(fx, "CreateTexture", nil, "OVERLAY", nil, 1)
	self:CallOwnedUI(scanlines, "SetAllPoints", canvas)
	self:CallOwnedUI(scanlines, "SetTexture", media .. "CableScanlines.blp")
	self:CallOwnedUI(scanlines, "SetTexCoord", 0, 1, 0, film.height / 1024)
	local band = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Frame", canvas)
	self:CallOwnedUI(band, "SetFrameLevel", stage.pictureTop + 1)
	self:CallOwnedUI(band, "SetScale", 1.5)
	self:CallOwnedUI(band, "SetPoint", "BOTTOM", canvas, "BOTTOM", 0, 12)
	local shade = self:CallOwnedUI(band, "CreateTexture", nil, "BACKGROUND")
	self:CallOwnedUI(shade, "SetAllPoints", band)
	self:CallOwnedUI(shade, "SetColorTexture", 0, 0, 0, .86)
	local label = self:CallOwnedUI(band, "CreateFontString", nil, "OVERLAY", "GameFontHighlightLarge")
	self:CallOwnedUI(label, "SetPoint", "CENTER", band, "CENTER")
	self:CallOwnedUI(label, "SetWordWrap", true)
	self:CallOwnedUI(label, "SetJustifyH", "CENTER")
	stage.captionBand, stage.captionLabel = band, label
	self:SetNewsCommercialLocale(stage)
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
		if not self:IsCommercialPictureReady(stage) then return end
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
		stage.audioTick = math.ceil(math.max(0, position) * tickRate - .000001)
	end
	sync(stage)
end

function Addon:ToggleNewsCommercialMute(stage)
	self:SetNewsCommercialVolume(stage, stage.muted and (stage.lastAudibleVolume or 75) or 0)
end
