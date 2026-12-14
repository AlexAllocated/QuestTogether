local L = _G.QuestTogether.Translate
-- Welcome and release notes use account-wide version state, separate from the
-- enabled runtime lifetime so disabled announcements do not suppress the UI.
local Addon = _G.QuestTogether
local DISCORD_URL = "https://discord.gg/Uxyyvhfva9"

function Addon:RenderDiscordSupportLink(url)
	return self:ShowDiscordLinkDialog(url)
end

function Addon:OpenDiscordSupport()
	if self:IsRuntimeRestricted() or not self:CanAccessForeignFrame(self:GetReleaseNotesUIParent(), true) then
		return false
	end
	local ok, shown = pcall(self.RenderDiscordSupportLink, self, DISCORD_URL)
	if not ok or shown ~= true then
		self:Print(L("QuestTogether Discord — feedback and support tickets: ") .. DISCORD_URL)
		return false
	end
	return true
end

function Addon:GetReleaseNotesSeries(version)
	local text = self:SafeTrimString(version, "")
	local major, minor, patch, suffix = text:match("^(%d+)%.(%d+)%.(%d+)(.*)$")
	if not major or (suffix ~= "" and not suffix:match("^%-alpha%.%d+$") and not suffix:match("^%-beta%.%d+$")) then
		return nil
	end
	major, minor, patch = self:SafeToNumber(major), self:SafeToNumber(minor), self:SafeToNumber(patch)
	if not major or not minor or not patch then
		return nil
	end
	return major, minor, patch, suffix
end

function Addon:ShouldShowReleaseNotes(version, announcementID)
	if self:IsWelcomeSetupPending() then return false end
	if not self.db or type(self.db.global) ~= "table" then
		return false
	end
	local major, minor = self:GetReleaseNotesSeries(version)
	if not major then
		return false
	end
	local global = self.db.global
	if announcementID then
		return not (global.seenLoginAnnouncements and global.seenLoginAnnouncements[announcementID])
	end
	if rawget(self, "loginPromoPresented") or self:GetOption("showAutomaticReleaseNotes") == false then return false end
	local seenMajor, seenMinor = self:GetReleaseNotesSeries(global.releaseNotesSeenVersion)
	return not seenMajor or major > seenMajor or (major == seenMajor and minor > seenMinor)
end

function Addon:GetCurrentReleaseNotes()
	local version = self:GetAddonVersion()
	local notes = rawget(self, "releaseNotes")
	local translated = self.releaseNotesByLocale and self.releaseNotesByLocale[self.localizationTestLocale or self.locale]
	if translated and notes and translated.version == notes.version then notes = translated end
	-- Silent patches keep the latest published guide available without inventing
	-- a new history entry or relabeling older notes as the current patch.
	if type(notes) == "table" and notes.version == version and notes.welcome == ""
		and type(notes.sections) == "table" and #notes.sections == 0 then
		local locale = self.localizationTestLocale or self.locale or "enUS"
		for _, entry in ipairs(rawget(self, "releaseNotesHistory") or {}) do
			local archived = type(entry.locales) == "table" and (entry.locales[locale] or entry.locales.enUS)
			if type(archived) == "table" and archived.version == entry.version
				and self:GetReleaseNotesSeries(entry.version) and type(archived.welcome) == "string"
				and archived.welcome ~= "" and type(archived.sections) == "table" and #archived.sections > 0 then
				return archived, entry.version
			end
		end
	end
	if
		not self:GetReleaseNotesSeries(version)
		or type(notes) ~= "table"
		or notes.version ~= version
		or type(notes.welcome) ~= "string"
		or notes.welcome == ""
		or type(notes.sections) ~= "table"
		or #notes.sections == 0
	then
		return nil
	end
	return notes, version
end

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

function Addon:GetReleaseNotesCatalog(notes, version)
	local dates = rawget(self, "releaseNotesDates") or {}
	local entries = { { notes = notes, version = version, date = dates[version] } }
	local locale = self.localizationTestLocale or self.locale or "enUS"
	if locale == "enGB" then locale = "enUS" end
	local seen = { [version] = true }
	for _, entry in ipairs(rawget(self, "releaseNotesHistory") or {}) do
		local archived = type(entry.locales) == "table" and (entry.locales[locale] or entry.locales.enUS)
		if type(archived) == "table" and self:GetReleaseNotesSeries(entry.version)
			and not seen[entry.version] and archived.version == entry.version then
			entries[#entries + 1] = {
				notes = archived, version = entry.version, date = entry.date,
				englishOnly = locale ~= "enUS" and not entry.locales[locale],
			}
			seen[entry.version] = true
		end
	end
	-- Navigate by major/minor series. Within a page, read the original feature
	-- release first, followed by each patch in version order.
	table.sort(entries, function(a, b)
		local am, an, ap, as = self:GetReleaseNotesSeries(a.version)
		local bm, bn, bp, bs = self:GetReleaseNotesSeries(b.version)
		if am ~= bm then return am > bm end
		if an ~= bn then return an > bn end
		if ap ~= bp then return ap > bp end
		local function Stage(suffix)
			if suffix == "" then return 3, 0 end
			return suffix:find("beta", 1, true) and 2 or 1, tonumber(suffix:match("%d+$")) or 0
		end
		local ar, av = Stage(as)
		local br, bv = Stage(bs)
		return ar > br or (ar == br and av > bv)
	end)
	local pages, bySeries = {}, {}
	for _, entry in ipairs(entries) do
		local major, minor = self:GetReleaseNotesSeries(entry.version)
		local key = major .. "." .. minor
		local page = bySeries[key]
		if not page then
			page = { version = entry.version, releases = {} }
			bySeries[key], pages[#pages + 1] = page, page
		end
		table.insert(page.releases, 1, entry)
	end
	for _, page in ipairs(pages) do
		local first = page.releases[1]
		page.notes, page.date, page.englishOnly = first.notes, first.date, first.englishOnly
		page.displayVersion = first.version == page.version and page.version
			or first.version .. " - " .. page.version
	end
	return pages
end

function Addon:ShowReleaseNotesPage(index, history)
	local browser = rawget(self, "releaseNotesBrowser")
	index = self:SafeToNumber(index)
	if not browser or not index or index ~= math.floor(index) or not browser.entries[index]
		or not self:CanPresentReleaseNotes() then return false end
	local oldIndex, oldHistory = browser.index, browser.history
	browser.index, browser.history = index, history == true
	local entry = browser.entries[index]
	local ok, shown = pcall(self.RenderReleaseNotesWindow, self, entry.notes, entry.version, false)
	if not ok or shown ~= true then
		browser.index, browser.history = oldIndex, oldHistory
		return false
	end
	-- Browsing history never acknowledges an upgrade or changes startup state.
	return true
end

function Addon:CreateReleaseNotesWakeFrame()
	-- No foreign parent or hooks. The short-lived listener also works while
	-- runtime announcements are disabled or UIParent is temporarily hidden.
	return CreateFrame("Frame")
end

function Addon:StopReleaseNotesWakeup()
	self.pendingReleaseNotes = nil
	local frame = rawget(self, "releaseNotesWakeFrame")
	if frame and self.LibChev.CanMutateOwnedRegion(frame) then
		frame:SetScript("OnUpdate", nil)
		frame:UnregisterAllEvents()
	end
end

local function PresentLoginPage(self, notes, version, automatic, preview)
	if not notes or not self:CanPresentReleaseNotes() then
		if not automatic then
			self:RecordDiagnosticWarning("welcome", L("Patch notes are unavailable right now. Try again when UI restrictions end."))
		end
		return false
	end
	local global = self.db and self.db.global
	local seenMajor, seenMinor = self:GetReleaseNotesSeries(global and global.releaseNotesSeenVersion)
	local previousBrowser = rawget(self, "releaseNotesBrowser")
	self.releaseNotesBrowser = nil
	if not notes.announcement then
		self.releaseNotesBrowser = { entries = self:GetReleaseNotesCatalog(notes, version), index = 1, history = false }
	end
	-- Contain a partial installation or a failed UI build without breaking login.
	-- The renderer guards native access itself; pcall is not a taint barrier.
	local entry = self.releaseNotesBrowser and self.releaseNotesBrowser.entries[1]
	local ok, shown = pcall(self.RenderReleaseNotesWindow, self, entry and entry.notes or notes,
		entry and entry.version or version, seenMajor == nil)
	if not ok or shown ~= true then
		self.releaseNotesBrowser = previousBrowser
		if not automatic then
			self:RecordDiagnosticWarning("welcome", L("Unable to open patch notes right now."))
		end
		return false
	end
	local major, minor = self:GetReleaseNotesSeries(version)
	if not preview and global and notes.announcementID then
		global.seenLoginAnnouncements = global.seenLoginAnnouncements or {}
		global.seenLoginAnnouncements[notes.announcementID] = true
		self.loginPromoPresented = true
	elseif not preview and global and (not seenMajor or major > seenMajor or (major == seenMajor and minor >= seenMinor)) then
		-- Record only a successfully visible window; never lower the remembered
		-- release series on a downgrade, or repeat for another character/profile.
		global.releaseNotesSeenVersion = version
	end
	self.releaseNotesAutomatic = automatic == true
	if not preview then self:StopReleaseNotesWakeup() end
	if self.PresentStandardGamepadWindow then
		local frame = rawget(self, "releaseNotesWindow")
		if frame then
			local initial = notes.commercial and frame.commercialChrome and frame.commercialChrome.launch or frame.close
			self:PresentStandardGamepadWindow(frame, "release_notes", nil, initial, (not notes.commercial) and frame.scroll or nil,
				automatic and "automatic" or "user")
		end
	end
	return true
end

function Addon:OpenReleaseNotes(automatic)
	local notes, version
	if automatic then notes, version = self:GetLoginReleaseContent()
	else notes, version = self:GetCurrentReleaseNotes() end
	return PresentLoginPage(self, notes, version, automatic, false)
end

function Addon:OpenCurrentPromo()
	local version = self:GetAddonVersion()
	local news = currentCommercial.build()
	news.announcementID = currentCommercial.id
	return PresentLoginPage(self, news, version, false, false)
end

function Addon:PreviewLoginAnnouncement(which)
	local version = self:GetAddonVersion()
	local entry = self:GetScheduledLoginAnnouncement(version) or loginAnnouncements[1]
	local news = which == "commercial" and ChocolateBarsCommercial() or entry.build()
	return PresentLoginPage(self, news, version, false, true)
end

function Addon:TryPendingReleaseNotes()
	local pending = rawget(self, "pendingReleaseNotes")
	if not pending then
		return false
	end
	local notes, version = self:GetLoginReleaseContent()
	local samePromo = notes and notes.announcementID and notes.announcementID == pending.announcementID
	if self.isLoggingOut or not notes or (version ~= pending.version and not samePromo)
		or not self:ShouldShowReleaseNotes(version, notes.announcementID) then
		self:StopReleaseNotesWakeup()
		return false
	end
	if not self:CanPresentReleaseNotes() then
		return false
	end
	-- Poll only for presentation eligibility, not failed render attempts. A
	-- failed build may retry on a release event or an explicit user request.
	local frame = rawget(self, "releaseNotesWakeFrame")
	if frame and self.LibChev.CanMutateOwnedRegion(frame) then
		frame:SetScript("OnUpdate", nil)
	end
	return self:OpenReleaseNotes(true)
end

function Addon:InitializeReleaseNotes()
	local notes, version = self:GetLoginReleaseContent()
	if not self.hasLoggedIn or not notes or not self:ShouldShowReleaseNotes(version, notes.announcementID) then
		self:StopReleaseNotesWakeup()
		return false
	end
	local frame = rawget(self, "releaseNotesWakeFrame")
	if not frame then
		frame = self:CreateReleaseNotesWakeFrame()
		self.releaseNotesWakeFrame = frame
	end
	if not self.LibChev.CanMutateOwnedRegion(frame) then
		return false
	end
	local pending = { version = version, announcementID = notes.announcementID, elapsed = 0 }
	self.pendingReleaseNotes = pending
	frame:SetScript("OnEvent", function()
		self:TryPendingReleaseNotes()
	end)
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED" }) do
		pcall(frame.RegisterEvent, frame, event)
	end
	frame:SetScript("OnUpdate", function(_, elapsed)
		if rawget(self, "pendingReleaseNotes") ~= pending then
			return
		end
		pending.elapsed = pending.elapsed + math.max(0, self:SafeToNumber(elapsed) or 0)
		if pending.elapsed >= 0.5 then
			pending.elapsed = 0
			self:TryPendingReleaseNotes()
		end
	end)
	return self:TryPendingReleaseNotes()
end
