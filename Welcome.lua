local L = _G.QuestTogether.Translate
-- Welcome and release notes use account-wide version state, separate from the
-- enabled runtime lifetime so disabled announcements do not suppress the UI.
local Addon = _G.QuestTogether
local DISCORD_URL = "https://discord.gg/Uxyyvhfva9"

function Addon:RenderDiscordSupportLink(url)
	return self:ShowDiscordLinkDialog(url)
end

Addon.LibChev.UsePatchNotes(Addon, {
	account = function(self) return self.db and self.db.global end,
	automatic = function(self) return self:GetOption("showAutomaticReleaseNotes") end,
	current = function(self) return rawget(self, "releaseNotes") end,
	locale = function(self) return self.localizationTestLocale or self.locale end,
	setupPending = function(self) return self:IsWelcomeSetupPending() end,
	discordURL = DISCORD_URL,
	canOpenDiscord = function(self)
		return not self:IsRuntimeRestricted() and self:CanAccessForeignFrame(self:GetReleaseNotesUIParent(), true)
	end,
	discordFallback = function(self, url)
		self:Print(L("QuestTogether Discord — feedback and support tickets: ") .. url)
	end,
	warning = function(self, reason)
		self:RecordDiagnosticWarning("welcome", reason == "restricted"
			and L("Patch notes are unavailable right now. Try again when UI restrictions end.")
			or L("Unable to open patch notes right now."))
	end,
	onPresented = function(self, notes, automatic)
		if self.PresentStandardGamepadWindow then
			local frame = rawget(self, "releaseNotesWindow")
			if frame then
				local initial = notes.commercial and frame.commercialChrome and frame.commercialChrome.launch or frame.close
				self:PresentStandardGamepadWindow(frame, "release_notes", nil, initial, (not notes.commercial) and frame.scroll or nil,
					automatic and "automatic" or "user")
			end
		end
	end,
})

local chocolateBarsURL = "https://www.curseforge.com/wow/addons/chocolatebars"

local function ChocolateBarsCommercial()
	return {
		announcement = true, selfPromotion = true, commercial = true, title = "ChocolateBars",
		url = chocolateBarsURL, linkLabel = L("Find ChocolateBars on CurseForge"), compactLinkLabel = "CurseForge",
	}
end

-- The current campaign stays eligible across updates until seen or retired.
-- Earlier promotions were delivered only in their original release series.
-- Build the copy on demand so previews use the currently selected UI language.
local currentCommercial = {firstVersion = "10.9.2", id = "chocolatebars-same-key-commercial", build = ChocolateBarsCommercial}
local loginAnnouncements = {
	currentCommercial,
	{series = "10.8", id = "chocolatebars-cable", build = ChocolateBarsCommercial},
	{
		series = "10.7", id = "chocolatebars-introduction",
		build = function()
			return {
				announcement = true, selfPromotion = true, title = "ChocolateBars",
				byline = L("A shameless plug from Chev"),
				intro = L("I made a new addon! ChocolateBars lays out your action bars like your keyboard. Drag a heal onto F and press F to cast it. Hold Shift, drop your interrupt onto F, and now the same finger does both jobs."),
				body = L("Keep one bar that changes when you hold Shift, Ctrl, or Alt, or snap a second bar alongside it. I like seeing my interrupt cooldown even when I'm not holding Shift."),
				signoff = L("Druids, give F a different spell in Bear Form and your heal comes right back when you shift out. Pick a chocolate flavor, peel the wrapper, and give it a try on Retail or WoW Forever!"),
				url = chocolateBarsURL,
				linkLabel = L("Find ChocolateBars on CurseForge"),


			}
		end,
	},
}

function Addon:GetScheduledLoginAnnouncement(version)
	local major, minor = self:GetReleaseNotesSeries(version)
	if major then
		local series = major .. "." .. minor
		for _, announcement in ipairs(loginAnnouncements) do
			if announcement.series == series or (announcement.firstVersion
				and (self:CompareAddonVersions(version, announcement.firstVersion) or -1) >= 0) then
				return announcement
			end
		end
	end
end

function Addon:AreSelfPromotionsHidden()
	local global = self.db and self.db.global
	return type(global) == "table" and global.hideSelfPromotions == true
end

function Addon:SetSelfPromotionsHidden(hidden)
	local global = self.db and self.db.global
	if type(global) == "table" then global.hideSelfPromotions = hidden == true end
end

function Addon:GetLoginReleaseContent()
	local version = self:GetAddonVersion()
	local announcement = self:GetScheduledLoginAnnouncement(version)
	local global = self.db and self.db.global
	if announcement and not (global and global.seenLoginAnnouncements and global.seenLoginAnnouncements[announcement.id]) then
		local news = announcement.build()
		news.announcementID = announcement.id
		if not ((news.selfPromotion or news.commercial) and self:AreSelfPromotionsHidden()) then
			return news, version
		end
	end
	return self:GetCurrentReleaseNotes()
end

function Addon:CanPresentReleaseNotes()
	return self.hasLoggedIn == true
		and not self.isLoggingOut
		and not self:IsRuntimeRestricted()
		and self:CanAccessForeignFrame(self:GetReleaseNotesUIParent(), true)
end

function Addon:OpenCurrentPromo(commercialLocale)
	local version = self:GetAddonVersion()
	local news = currentCommercial.build()
	news.announcementID = currentCommercial.id
	news.commercialLocale = commercialLocale
	return self:PresentReleaseNotes(news, version, false, commercialLocale ~= nil)
end

function Addon:PreviewLoginAnnouncement(which)
	local version = self:GetAddonVersion()
	local entry = self:GetScheduledLoginAnnouncement(version) or loginAnnouncements[1]
	local news = which == "commercial" and ChocolateBarsCommercial() or entry.build()
	return self:PresentReleaseNotes(news, version, false, true)
end
