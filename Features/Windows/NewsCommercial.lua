-- SPDX-License-Identifier: GPL-3.0-only
-- QT provides the localized reel and host preferences. News and portfolio
-- playback both use the same LibChev transport and tiled picture driver.
local _, namespace = ...
local Addon = _G.QuestTogether
local reel = {picture=namespace.commercialPicture, captions=namespace.commercialCaptionTracks,
	audio=Addon.newsCommercialAudio}

function Addon:NewCommercialPlayback(options)
	local global = self.db and self.db.global
	options.ui, options.audioAPI = self, self.API
	options.create = function(kind, parent, template)
		return self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, kind, parent, template)
	end
	options.media = "Interface\\AddOns\\QuestTogether\\Media\\LoginAnnouncements\\"
	options.locale = self.localizationTestLocale or namespace.locale
	options.volume = self:SafeToNumber(global and global.promoVolume) or 75
	options.unmute = 75
	options.subtitles = not global or global.promoSubtitles ~= false
	options.onVolume = function(level)
		if self.db and self.db.global then self.db.global.promoVolume = level end
	end
	options.onSubtitles = function(enabled)
		if self.db and self.db.global then self.db.global.promoSubtitles = enabled end
	end
	return self.LibChev.NewTiledVideoPlayer(options, reel)
end

function Addon:SetNewsCommercialLocale(stage, locale)
	stage.videoPlayer:SetFilmLocale(locale or namespace.locale)
end

function Addon:CreateNewsCommercial(parent)
	return self:NewCommercialPlayback({}):CreateStage(parent)
end

-- Preserve the commands used by the managed news window and preview tools.
function Addon:CueNewsCommercial(stage)
	stage.videoPlayer:Cue()
end

function Addon:PlayNewsCommercial(stage)
	stage.videoPlayer:Play()
end

function Addon:ToggleNewsCommercialPlayback(stage)
	stage.videoPlayer:Toggle()
end

function Addon:SeekNewsCommercial(stage, seconds)
	stage.videoPlayer:Seek(seconds)
end

function Addon:SetNewsCommercialScrubbing(stage, active)
	stage.videoPlayer:Scrub(active)
end

function Addon:SetNewsCommercialVolume(stage, value)
	stage.videoPlayer:Volume(value)
end

function Addon:ToggleNewsCommercialMute(stage)
	stage.videoPlayer:Mute()
end

function Addon:SetNewsCommercialSubtitles(stage, enabled)
	stage.videoPlayer:Subtitles(enabled)
end
