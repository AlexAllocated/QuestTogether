-- Offline peers execute the real coordinator, transport, caches, views and clock.
local QT = _G.QuestTogether
local function Case(name, fn, locale)
	QT:RegisterTest("diagnostic wizard " .. name, fn, { offline = true, locale = locale })
end
local function Network(size, route)
	local net, actors = QT:CreateTestNetwork({fps=10}), {}
	for i = 1, size or 2 do
		local a = net:AddPeer("Secret" .. i .. "-VeiledRealm", { group="one", distribution=route })
		actors[i] = a
		a.API.IsInInstanceGroup = function() return route == "INSTANCE_CHAT" end
		net:SetQuestLog(a, {{questID=515, title="SensitiveQuest"}})
		function a:ReadQuestCompareObjectives()
			return {{questId=515, objectiveIndex=1, text="SensitiveObjective", kind="item", current=1, required=2, finished=false}}
		end
	end
	for _, a in ipairs(actors) do net:StartPeer(a) end
	net:Advance(3)
	return net, unpack(actors)
end
local function UI(p)
	p.supportTestUI = true
	function p:CreateOwnedWindowFrame(kind, _, parent, template)
		return QT:ApplyTestUITemplate(QT:CreateTestUIRegion(self, parent, kind), template)
	end
	local root = QT:CreateTestUIRegion(p)
	root:SetSize(1920,1080)
	function p:GetOwnedUIParent() return root end
	p.LibChev = QT.LibChev
	p.SCROLL_DIALOG_INSET, p.WINDOW_ACTION_BOTTOM = QT.SCROLL_DIALOG_INSET, QT.WINDOW_ACTION_BOTTOM
end
local function Wait(net, a, phase, limit)
	for i = 1, limit * 2 do
		if phase == "results" and a.lastDiagnosticReport then return a.lastDiagnosticReport end
		if a.diagnosticSession and a.diagnosticSession.phase == phase then return a.diagnosticSession end
		net:Advance(.5)
	end
	error("never reached " .. phase .. " for " .. a.name)
end
local function Report(s)
	local report = assert(s.report)
	for _, token in ipairs({"Secret", "VeiledRealm", "Sensitive", "Player-1234", "10484002", "PRIVATE", "AnonymousNote", "BTag#1234"}) do
		assert(not report:find(token, 1, true), token)
	end
	local pos, lines, bytes = report:match("()END%-QT/1 lines=(%d+) bytesBeforeEnd=(%d+)$")
	local _, n = report:gsub("\n", "")
	assert(not report:find("|",1,true))
	assert(#report < 32768 and tonumber(lines) == n + 1 and pos == tonumber(bytes) + 1)
	assert(report:find("before.", 1, true))
end
local function Begin(a)
	local s = a:BeginDiagnosticSession()
	assert(a:StartDiagnosticChecks("party", true))
	return s
end
Case("offers all topics via either alias, expands checks, copies and reopens", function()
	local net, a = Network()
	UI(a)
	a:HandleSlashCommand("diag")
	local f = a.diagnosticWizard
	assert(f.page == "choose" and #f.rows == 11)
	assert(f.title.text == QT.Translate("Troubleshoot"))
	f.rows[1]:Click()
	assert(f.page == "options" and f.rows[5].title.text:find("Secret2",1,true))
	f.rows[1]:Click()
	f.actions[2]:Click()
	net:Advance(3)
	assert(f.page == "results")
	f.actions[2]:Click()
	assert(f.page == "details")
	f.rows[1]:Click()
	assert(f.rows[1].info.text:find("enabled=",1,true))
	f.actions[1]:Click()
	f.actions[3]:Click()
	local report = a.lastDiagnosticReport.report
	assert(f.page == "copy" and f.box:GetText() == report and report:find("symptom=loading"))
	f.actions[3]:Click()
	assert(not f:IsShown())
	a:HandleSlashCommand("diagnostics")
	f.actions[1]:Click()
	assert(f.page == "results" and not a.diagnosticSession)
	a:OpenDiagnosticWizard()
	f.rows[11]:Click()
	f.actions[2]:Click()
	net:Advance(6)
	assert(f.page == "results" and #a.lastDiagnosticReport.checks == 13)
	Report(a.lastDiagnosticReport)
end, "client")
Case("consent, real group, direct and fragmented echoes, summary and objective, receipt", function()
	for _, route in ipairs({"PARTY", "INSTANCE_CHAT"}) do
		local net, a, b = Network(2,route)
		UI(b)
		a.activeProfileKey, a.activeCharacterKey = "BTag#1234", "Secret"
		a:RecordDiagnosticError("Secret", "Player-1234-10484002 AnonymousNote PRIVATE")
		a:ObserveDiagnosticView("pot", b.name, "native")
		local s = Begin(a)
		local t = Wait(net,b,"consent",8)
		net:Advance(.6)
		assert(t.label == "B" and t.token == s.token and not s.peers[1].active)
		assert(b.diagnosticWizard.page == "consent" and b.diagnosticWizard:GetWidth() == 610)
		b.diagnosticWizard.actions[2]:Click()
		assert(b.diagnosticWizard:GetWidth() == 854 and t.phase == "running")
		Wait(net,a,"results",65)
		Wait(net,b,"results",65)
		local p = s.peers[1]
		assert(p.state == "complete" and p.remote and p.remote.installed == "1" and p.remote.objective == "1", p.state)
		assert(p.facts.party == "1" and p.facts.whisper == "1" and p.facts.bulk == "1" and p.facts.pot == "native")
		assert(t.peers[1].delivered and p.facts.ackW == "accepted")
		-- Prewarmed objective data must not certify a successful live test.
		assert(tonumber(s.after["count.detail"]) > tonumber(s.before["count.detail"] or 0))
		assert(tonumber(t.after["count.detail"]) > tonumber(t.before["count.detail"] or 0))
		assert(s.before.route == route and s.after["QDIA.received"] and s.during)
		assert(s.report:find(";B;send;QDIA;" .. route .. ";",1,true))
		assert(t.report:find(";A;send;QCRS;" .. route .. ";",1,true))
		Report(s)
		Report(t)
	end
end)
Case("paces a full five-player party without saturating fragment capacity", function()
	local net, a, b, c, d, e = Network(5)
	local s, helpers = Begin(a), {b,c,d,e}
	for i = 1, 122 do
		net:Advance(1)
		for _, helper in ipairs(helpers) do
			local pending = helper.diagnosticSession
			if pending and pending.phase == "consent" then helper:StartDiagnosticChecks("party",false) end
		end
		if s.report then break end
	end
	Report(s)
	assert(s.report:find("before.version.addon=",1,true) and s.report:find("peer.E.remoteValues=",1,true))
	for _, helper in ipairs(helpers) do
		local p = s.byName[helper.name]
		assert(p.state == "complete" and p.remote.bulk == "1", p.state)
	end
end)
Case("silence, rejected native send, one way and partial delivery stay bounded", function()
	for _, failure in ipairs({"silent","send","oneway","missing","ack"}) do
		local net, a, b = Network()
		net.deliveryRule = function(packet, receiver)
			local frame = a:DecodeCommFrame(packet.wire)
			if frame.operation ~= "QDIA" then return end
			if failure == "silent" or (failure == "oneway" and receiver == a)
				or (failure == "missing" and frame.total > 1 and frame.part == 2 and receiver == b)
				or (failure == "ack" and receiver == b and (a.diagnosticSession or a.lastDiagnosticReport)
					and (a.diagnosticSession or a.lastDiagnosticReport).peers[1].remote) then return {drop=true} end
		end
		if failure == "send" then
			net.sendRule = function(row) return row.wire:find("|QDIA|",1,true) and 9 or 0 end
		end
		local s = Begin(a)
		local p, t = s.peers[1]
		if failure ~= "silent" and failure ~= "send" then
			t = Wait(net,b,"consent",8)
			assert(b:StartDiagnosticChecks("party",false))
		end
		Wait(net,a,"results",75)
		Report(s)
		if t then Wait(net,b,"results",65); Report(t) end
		if failure == "ack" then
			assert(p.remote and not t.peers[1].delivered and t.peers[1].state == "unconfirmed")
		elseif failure == "missing" then
			assert(p.facts.bulk == "unknown" and p.state == "partial")
		else
			assert(p.state == "unreachable" and not p.remote)
			if failure == "send" then assert(p.facts.inviteG ~= "accepted") end
		end
	end
end)
Case("competing invite, deselection, declined help and interrupted sessions", function()
	local net, a, b, c = Network(3)
	local s = a:BeginDiagnosticSession()
	s.byName[c.name].selected = false
	a:StartDiagnosticChecks("party",true)
	local t = Wait(net,b,"consent",8)
	local packet = {token="abcdef0123456789",slot=3,step="invite",targetName=b.name}
	assert(not b:ReceiveDiagnosticProbe(packet,c.name,{distribution="PARTY"}))
	assert(t == b.diagnosticSession and not c.diagnosticSession)
	b:InterruptDiagnosticSession("early")
	Wait(net,a,"results",8)
	assert(s.byName[b.name].state == "decline" and not s.byName[b.name].remote and s.byName[c.name].state == "idle")
	local other = Begin(c)
	c:FinishDiagnosticChecks("early")
	assert(other.outcome == "early" and not c.diagnosticSession)
	UI(a)
	a:OpenDiagnosticWizard()
	a:StartDiagnosticChecks("all",true)
	a:DismissManagedWindow(a.diagnosticWizard, "combat")
	assert(a.lastDiagnosticReport.outcome == "combat" and not a.diagnosticWizard:IsShown() and not a.diagnosticSession)
	local z = Begin(a)
	a.commsWorldGeneration = (a.commsWorldGeneration or 0) + 1
	a:TickDiagnosticSession()
	assert(z.outcome == "changed" and z.report)
end)
Case("preserves faults, original evidence, allowlists and bounded high traffic", function()
	local net, a, b = Network()
	a.groupReception = {prefix="failed",event="failed"}
	a.partyRosterIncomplete = true
	a.API.IsAddonPrefixRegistered = function() return false end
	a.GetQuestCompareCommunicationDiagnostics = function() return {viewRemoteLoading=3,viewOrphanedLoads=1} end
	a:GetPartyQuestSyncMember(b.name).stale = true
	a.GetPartyMapNativeStatus = function() error("PRIVATE") end
	a:GetCommsDiagnostics().lastFailure = "BTag#1234"
	for i=1,600 do a:TraceDiagnostic("part",b.name,"QCRS","WHISPER",i,33,"PRIVATE") end
	local s = a:BeginDiagnosticSession()
	assert(s.suggest == "party" and s.before["fault.maps"] == "true" and s.before["view.viewOrphanedLoads"] == "1")
	a:StartDiagnosticChecks("all",false)
	a.partyRosterIncomplete = false
	a.groupReception.prefix = "registered"
	for i=1,600 do a:TraceDiagnostic("send",b.name,"QCRS","WHISPER",i,34,"PRIVATE") end
	net:Advance(6)
	Report(s)
	assert(s.report:match("omitted=[1-9]") and s.report:match("check.network=failed"))
	assert(s.report:match("check.party=warning") and s.report:match("check.maps=unknown"))
	assert(s.before.incomplete == "true" and s.after.incomplete == "false")
end)
Case("distinguishes a native event from dispatch, identity and payload rejection", function()
	local net, a, b = Network()
	local s = Begin(a)
	local wire = "3|QDIA|PRIVATE|88||1|2|0|PRIVATE"
	a:WitnessDiagnosticPacket("Other",wire,"PARTY",b.name)
	assert(not s.witness)
	a:WitnessDiagnosticPacket(a.commPrefix,wire,"PARTY",b.name)
	assert(s.witness == 1 and s.handler == 0)
	a:OnCommReceived(a.commPrefix,"PRIVATE","PARTY",b.name)
	a:OnCommReceived(a.commPrefix,wire,"PARTY","")
	assert(s.handler == 1)
	a:FinishDiagnosticChecks("early")
	Report(s)
	assert(s.report:find(";B;witness;QDIA;PARTY;88;1;2;",1,true))
	assert(s.after["count.decode"] and s.after["count.identity"])
end)
Case("flags local feature failures independently and retains the original snapshot", function()
	local net, a = Network()
	UI(a)
	a.GetPartyMapPresentationStatus = function() return {hoverFailed=true} end
	a.GetGamepadIntegrationStatus = function() return {enabled=true,failed=true,reloadRequired=true} end
	a.GetQuestChainProviderDiagnostics = function() return {reason="provider_missing"} end
	a.GetAddonWhisperMetrics = function() return {filterErrors=1} end
	a.pendingNameplateVisualCleanup = true
	a.audioState = {counters={failed=1}}
	a.questFocusWindow = QT:CreateTestUIRegion(a)
	a.questFocusWindow:Show()
	a.questFocusWindow.GetAlpha = function() return 0 end
	a:RecordDiagnosticError("runtime","PRIVATE")
	local s = a:BeginDiagnosticSession()
	a.questFocusWindow = nil
	a.pendingNameplateVisualCleanup = nil
	a.audioState = nil
	a:StartDiagnosticChecks("all",false)
	s.sample.frames, s.sample.slow, s.sample.max = 10, 1, .2
	net:Advance(6)
	Report(s)
	for _, key in ipairs({"quests","maps","controller","plates","chat","audio","windows","performance","errors"}) do
		assert(s.report:find("check."..key.."=warning",1,true), key)
	end
end)

Case("lost acknowledgment is retried once after the initiator finishes", function()
	local net, a, b = Network(2, "PARTY")
	local s = Begin(a)
	local t = Wait(net, b, "consent", 8)
	local attempts = 0
	net.deliveryRule = function(packet, receiver)
		if receiver == b and packet.wire:find("|QDIA|", 1, true) and packet.wire:find("ack", 1, true) then
			attempts = attempts + 1
			if attempts == 1 then return { drop = true } end
		end
	end
	assert(b:StartDiagnosticChecks("party", false))
	Wait(net, a, "results", 30)
	local first = s.report
	Wait(net, b, "results", 25)
	assert(attempts == 2 and s.peers[1].reacked and t.peers[1].resultRetried)
	assert(t.peers[1].state == "complete" and s.report == first)
	Report(s)
	Report(t)
end)

Case("late hitch and actual world exit survive final report collection", function()
	local net, a = Network()
	net.fps = 60
	local s = a:BeginDiagnosticSession()
	assert(a:StartDiagnosticChecks("all", true))
	net:Advance(6)
	net:Step(.2)
	net:Advance(1)
	a:PLAYER_LEAVING_WORLD()
	assert(s.outcome == "leaving" and s.after.leaving and QT.Support.snapshot(a).leaving)
	for _, check in ipairs(s.checks) do
		if check.key == "performance" then
			assert(check.status == "warning" and tonumber(s.after.worstFrameMS) >= 199)
			return
		end
	end
	error("missing performance check")
end)

Case("a counterless quest cannot mask a readable sample", function()
	for _, readable in ipairs({1, 2}) do
		local net, a, b = Network(2, "PARTY")
		net:SetQuestLog(b, {{questID=1,title="First"}, {questID=2,title="Second"}})
		b:InvalidateQuestCompareSnapshot()
		function b:ReadQuestCompareObjectives(id)
			if id ~= readable then return {} end
			return {{questId=id,objectiveIndex=1,text="Collect",kind="item",current=1,required=2,finished=false}}
		end
		local s = Begin(a)
		Wait(net,b,"consent",8)
		assert(b:StartDiagnosticChecks("party",false))
		Wait(net,a,"results",35)
		assert(s.peers[1].facts.objective == "1" and s.peers[1].state == "complete")
	end
end)

_G.QuestTogether:RecordTestModule("scripts/regression_diagnostic_wizard.lua")
