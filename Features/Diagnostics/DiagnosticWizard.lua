-- SPDX-License-Identifier: GPL-3.0-only
-- Names exist on the local presentation model only. Reports use test labels.
local QT = _G.QuestTogether
local D, L = QT.Support, QT.Translate
local function Choices()
	return {
		party = {L("Party members aren't syncing"), L("Party Quest Log"), "INV_BannerPVP_02"},
		quests = {L("Quest tracking"), L("Party Tracker & Focus"), "INV_Misc_Book_09"},
		chat = {L("Announcements and chat"), L("Announcement Scope"), "INV_Letter_15"},
		maps = {L("Maps & Minimap"), L("Player Locations"), "INV_Misc_Map_01"},
		windows = {L("Windows and appearance"), L("Appearance & Accessibility"), "INV_Misc_Spyglass_03"},
		plates = {L("Nameplates and bubbles"), L("Quest Plates") .. " / " .. L("Chat Bubbles"), "Ability_Hunter_SniperShot"},
		audio = {L("Sounds and emotes"), L("Audio") .. " / " .. L("Emote manager"), "INV_Misc_Horn_01"},
		controller = {L("Controller"), L("Party Navigation"), "INV_Gizmo_GoblinBoomBox_01"},
		performance = {L("Performance and freezing"), L("Frame times and memory"), "INV_Misc_PocketWatch_01"},
		errors = {L("Errors and blocked actions"), L("Recent events:"), "Ability_Warrior_ShieldWall"},
		all = {L("Check everything"), L("Full diagnostic scan"), "INV_Misc_EngGizmos_30"},
		installation = {L("QuestTogether"), L("QT Version")},
		network = {L("Blizzard messaging"), L("Party status unknown")},
		report = {L("Report"), L("Report")},
	}
end
local function Privacy()
	return L("Names are shown here only. The report contains no character names or player IDs. Nothing is uploaded to the developer.")
end
local function Close(a, reason)
	local s = rawget(a, "diagnosticSession")
	if s then a:InterruptDiagnosticSession(reason == "combat" and "combat" or "early")
	else a:HideDiagnosticWizard() end
end
function QT:HideDiagnosticWizard()
	local f = rawget(self, "diagnosticWizard")
	if f and f:IsShown() then self:DismissManagedWindow(f, "hide") end
end
local function Presenter(a, compact)
	local function Exit() Close(a) end
	return QT.LibChev.NewDiagnosticWizard({
		allowed = function(f) return not a:IsRuntimeRestricted() and (not f or a:CanMutateOwnedUI(f)) end,
		createWindow = function()
			local f = a:CreateScrollDialog(compact and 610 or 854, compact and 428 or 692, L("Troubleshoot"))
			if not f then return end
			a.diagnosticWizard = f
			a:ConfigureWindowController(f, {
				dismiss = function(reason) if reason ~= "hide" then Close(a, reason) end end,
				theme = function() a:ApplyScrollDialogTheme(f); if f:IsShown() then a:RefreshDiagnosticWizard(f.session) end end,
			})
			-- The normal coordinator owns the checks. Also finish a stalled
			-- or disabled runtime from the visible window's clock.
			f:SetScript("OnUpdate", function(_, dt)
				local s = rawget(a, "diagnosticSession")
				if not s or s.phase ~= "running" then return end
				if not a:GetOption("reduceMotion") then
					f.fill:SetAlpha(.83 + .17 * math.sin(D.now(a) * 5))
				else f.fill:SetAlpha(1) end
				if D.now(a) - (s.lastTick or s.runAt) >= .5 then a:TickDiagnosticSession() end
			end)
			return f
		end,
		createFrame = function(kind, _, parent, template)
			return a:CreateOwnedUIFrame(a.CreateOwnedWindowFrame, kind, parent, template)
		end,
		guard = function(f, buttons) a:GuardGamepadWindowActions(f, buttons) end,
		scrollBar = function(f, scroll)
			f.scrollBar = a:CreateOwnedScrollBar(a.CreateOwnedWindowFrame, f, false, scroll)
			f.scrollBar:SetPoint("TOPLEFT", f.scroll, "TOPRIGHT", 8, 0)
		end,
		syncScroll = function(f, value)
			a:UpdateOwnedScrollBar(f.scrollBar, value, f.maximum, f.scroll:GetHeight(), 42)
		end,
		fit = function(f) a:FitScrollDialog(f) end,
		close = Exit,
		theme = function()
			local t = a:GetScrollWindowTheme()
			return {light=not t.dark, heading=t.heading, body=t.body, muted=t.muted, success=t.status.Ready,
				error=t.status.Unavailable, warning=t.status.Missing}
		end,
		present = function(f, page, reset)
			f.session = page.session
			local first = page.rows[1] and page.rows[1].action and f.rows[1] or f.actions[1]
			if reset then
				a:PresentStandardGamepadWindow(f, "diagnostics", Exit, first, f.scroll, page.id == "consent" and "automatic" or "user")
				a:RefreshGamepadNavigation(f, first)
			end
		end,
	})
end
local function Page(id, title, body, s)
	local page = {id = id, title = title, body = body, rows = {}, actions = {}, session = s}
	function page:Button(text, fn, enabled)
		self.actions[#self.actions + 1] = {title=text, action=fn, enabled=enabled}
	end
	function page:Row(titleText, info, action, tone, selected, icon)
		self.rows[#self.rows + 1] = {title=titleText, info=info, action=action, tone=tone, selected=selected,
			icon=icon and "Interface\\Icons\\" .. icon}
	end
	return page
end
local function Name(p) return (p.name:gsub("|", "||")) end
local function Choose(a, s)
	local page = Page("choose", L("What seems to be giving you trouble?"),
		L("Choose a topic. QT will check your setup and prepare an anonymous report."), s)
	local choices = Choices()
	page.columns = 2
	for _, key in ipairs(D.categories) do
		local item = choices[key]
		local suggested = key == s.suggest
		page:Row(item[1], suggested and L("Recommended") or item[2], function()
			s.category, s.answers = key, {}
			if key == "party" or (D.multiplayer[key] and #s.peers > 0) then
				s.phase = "options"
				a:RefreshDiagnosticWizard()
			else a:StartDiagnosticChecks(key, false) end
		end, suggested and "success" or "heading", suggested, item[3])
	end
	local old = rawget(a, "lastDiagnosticReport")
	if old then
		page:Button(L("Previous report"), function()
			a.diagnosticSession = nil
			old.phase = "results"
			a:RefreshDiagnosticWizard(old)
		end)
	end
	page:Button(L("Close"), function() Close(a) end)
	return page
end
local function Check(text, selected)
	return (selected and "|TInterface\\Buttons\\UI-CheckBox-Check:18|t " or "|TInterface\\Buttons\\UI-CheckBox-Up:18|t ") .. text
end
local function Options(a, s)
	local page = Page("options", #s.peers > 0 and L("Let's check both sides.") or L("Party Quest Log"),
		(#s.peers > 0 and L("Choose who to invite. Each player can decline or return anonymous test results.") or
		L("No eligible recipients")) .. "\n" .. Privacy(), s)
	local selected = 0
	if s.category == "party" then
		local answers = { {"loading", L("Stuck on Loading")}, {"stale", L("Progress isn't updating")},
			{"missing", L("Missing party members")}, {"unsure", L("Something else or unsure")} }
		for _, item in ipairs(answers) do
			local key = item[1]
			page:Row(Check(item[2], s.answers[key]), nil, function()
				local enabled = not s.answers[key]
				if key == "unsure" then s.answers = {} else s.answers.unsure = nil end
				s.answers[key] = enabled
				a:RefreshDiagnosticWizard()
			end, "body", s.answers[key])
		end
	end
	for _, p in ipairs(s.peers) do
		if p.selected then selected = selected + 1 end
		local info = p.seen == "recent" and L("QuestTogether detected") or p.seen == "past" and L("Previously detected") or L("Party status unknown")
		page:Row(Check(Name(p), p.selected), info, function()
			p.selected = not p.selected
			a:RefreshDiagnosticWizard()
		end, "heading", p.selected)
	end
	page:Button(L("Back"), function() s.phase = "choose"; a:RefreshDiagnosticWizard() end)
	page:Button(L("Continue on my own"), function() a:StartDiagnosticChecks(s.category, false) end)
	if #s.peers > 0 then
		page:Button(L("Invite selected players"), function() a:StartDiagnosticChecks(s.category, true) end, selected > 0)
	end
	return page
end
local function Consent(a, s)
	local name = Name(s.peers[1])
	local page = Page("consent", string.format(L("%s would like your help"), name),
		L("Join a short connection test? QT will return anonymous test results to this player. Your settings will stay the same.") ..
		"\n\n" .. Privacy(), s)
	page:Button(L("No thanks"), function() Close(a) end)
	page:Button(string.format(L("Help %s"), name), function() a:StartDiagnosticChecks("party", false) end)
	return page
end
local function Details(s, check)
	local parts = {}
	local p = check.peer
	if p then
		for key, v in pairs(p.facts) do parts[#parts + 1] = key .. "=" .. v end
		table.sort(parts)
	else
		for field in D.groups[check.key]:gmatch("%S+") do
			local initial, latest = s.before[field], (s.after or s.during or s.before)[field]
			if initial and latest and initial ~= latest then
				parts[#parts + 1] = field .. "=" .. initial .. " -> " .. latest
			elseif initial or latest then
				parts[#parts + 1] = field .. "=" .. (initial or latest)
			end
		end
	end
	return table.concat(parts, "   ")
end
local function Progress(a, s)
	local done, total = QT.LibChev.DiagnosticProgress(s.checks)
	local active = s.phase == "running"
	local page = Page(s.phase, active and L("Running checks") or L("View details"),
		string.format(L("%d/%d complete"), done, total), s)
	page.progress = done / total
	local choices = Choices()
	local status = {pass=L("Passed"), warning=L("Check this"), failed=L("Failed"), running=L("In progress"),
		unknown=L("Inconclusive"), pending=L("Waiting"), skipped=L("Skipped")}
	local tones = {pass="success", warning="warning", failed="error", running="heading", skipped="muted", pending="muted"}
	for _, c in ipairs(s.checks) do
		local p = c.peer
		local title = p and Name(p) or choices[c.key][1]
		local info = status[c.status]
		if p and not p.done and active then
			info = (p.active and L("In progress") or p.invited and L("Awaiting confirmation") or L("Waiting")) .. "  ·  " ..
				string.format(L("%d sec"), math.max(0, math.ceil(p.deadline - D.now(a))))
		end
		local action
		if c.key ~= "report" then
			action = function() c.open = not c.open; a:RefreshDiagnosticWizard(s) end
			title = (c.open and "-  " or "+  ") .. title
			if c.open then info = info .. "\n" .. Details(s, c) end
		end
		page:Row(title, info, action, tones[c.status])
	end
	if active then page:Button(L("Finish early"), function() a:FinishDiagnosticChecks("early") end)
	else page:Button(L("Back"), function() s.phase = "results"; a:RefreshDiagnosticWizard(s) end) end
	return page
end
local function Finding(key)
	local reasons = {
		installation = L("Check that QT is enabled and setup is complete."),
		network = L("Messaging may be restricted or registration failed."),
		party = L("The roster or quest data may be incomplete."),
		quests = L("Some quest data was unavailable or inconsistent."),
		chat = L("Check announcement settings and chat filters."),
		maps = L("Check location sharing and map access."),
		windows = L("A window may be transparent or outside the screen."),
		plates = L("Some visual updates are still pending."),
		audio = L("Check volume, playback and enabled emotes."),
		controller = L("Controller access is limited. Check the launcher and bindings."),
		performance = L("We recorded a pause or slow frame."),
		errors = L("QT recorded an error or a blocked action."),
	}
	return reasons[key] or L("Some checks were inconclusive.")
end
local function Results(a, s)
	local p = s.peers[1]
	local headline = s.helper and L("Thanks for helping!") or s.concerns > 0 and L("We found something worth checking.") or L("Your report is ready.")
	local message = s.helper and p.delivered and string.format(L("%s received your anonymous results."), Name(p))
		or L("Copy the report and send it privately to the developer.")
	if s.outcome ~= "complete" then message = L("The test ended early. We saved a partial report.") end
	local page = Page("results", headline, message .. "\n\n" .. Privacy(), s)
	local choices = Choices()
	local passed, issues, unknown = 0, 0, 0
	for _, c in ipairs(s.checks) do
		if c.status == "pass" then passed = passed + 1
		elseif c.status == "unknown" or c.status == "skipped" then unknown = unknown + 1
		else issues = issues + 1 end
	end
	page:Row(L("Report"), L("Passed") .. "  " .. passed .. "     " .. L("Check this") .. "  " .. issues ..
		"     " .. L("Inconclusive") .. "  " .. unknown, nil, "heading", true, "INV_Misc_Note_01")
	for _, peer in ipairs(s.peers) do
		if peer.state ~= "idle" then
			local text = peer.state == "decline" and L("Request declined")
				or peer.state == "complete" and L("Passed")
				or peer.state == "partial" and (peer.facts.summary ~= "1" or peer.remote and peer.remote.summary ~= "1")
					and L("We made contact, but quest data was incomplete.")
				or peer.state == "partial" and L("Some checks were inconclusive.")
				or peer.state == "unconfirmed" and peer.active and
					(L("Copy the report and send it privately to the developer.") .. " " ..
					string.format(L("Delivery unconfirmed. Please run /qt diagnostics on %s's computer too."), Name(peer)))
				or string.format(L("Delivery unconfirmed. Please run /qt diagnostics on %s's computer too."), Name(peer))
			page:Row(Name(peer), text, nil, peer.state == "complete" and "success" or "warning")
		end
	end
	for _, c in ipairs(s.checks) do
		if not c.peer and (c.status == "failed" or c.status == "warning") then
			page:Row(choices[c.key][1], Finding(c.key), nil, "warning")
		end
	end
	page:Button(L("Done"), function() Close(a) end)
	page:Button(L("View details"), function() s.phase = "details"; a:RefreshDiagnosticWizard(s) end)
	page:Button(L("Copy report"), function() s.phase = "copy"; a:RefreshDiagnosticWizard(s) end)
	return page
end
local function Copy(a, s)
	local page = Page("copy", L("Copy report"), L("Report selected. Press Ctrl+C or Command+C to copy.") .. "\n" .. Privacy(), s)
	page.report = s.report
	page:Button(L("Back"), function() s.phase = "results"; a:RefreshDiagnosticWizard(s) end)
	page:Button(L("Select all"), function() a:RefreshDiagnosticWizard(s) end)
	page:Button(L("Done"), function() Close(a) end)
	return page
end
local pages = {choose=Choose, options=Options, consent=Consent, running=Progress, results=Results, details=Progress, copy=Copy}
function QT:RefreshDiagnosticWizard(s)
	if self ~= QT and not rawget(self, "supportTestUI") then return false end
	if self == QT and self.isRunningTests then return false end
	s = s or rawget(self, "diagnosticSession")
	if not s or self:IsRuntimeRestricted() then return false end
	if not rawget(self, "diagnosticPresenter") then self.diagnosticPresenter = Presenter(self, s.phase == "consent") end
	local f = self.diagnosticPresenter.window
	if f then
		local width = s.phase == "consent" and 610 or 854
		if f:GetWidth() ~= width then
			f:SetSize(width, s.phase == "consent" and 428 or 692)
			f.contentWidth = width - f.contentInset * 2
		end
	end
	local shown = self.diagnosticPresenter:Show(pages[s.phase](self, s))
	if shown then s.presented = true end
	return shown
end
function QT:OpenDiagnosticWizard()
	if self:IsRuntimeRestricted() then return false end
	local s = rawget(self, "diagnosticSession") or self:BeginDiagnosticSession()
	return self:RefreshDiagnosticWizard(s)
end
