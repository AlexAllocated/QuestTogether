-- Offline-only client contracts. No real game globals are changed by these checks.
return function(client)
	local profiles = { retail = "12.1.0", forever = "1.60.1", era = "1.15.9", tbc = "2.5.6", mists = "5.5.4", titan = "3.80.2" }
	assert(profiles[client], "unknown client profile")
	local classic = client ~= "retail" and client ~= "forever"
	local selected, pushable, secret = 7, true, {}
	local inaccessibleReads = 0
	local inaccessible = setmetatable({}, {
		__index = function()
			inaccessibleReads = inaccessibleReads + 1
			error("inaccessible fixture must not be indexed")
		end,
		__tostring = function() error("inaccessible fixture must not be formatted") end,
	})
	local objective = { text = "Wolves slain: 2/5", type = "monster", finished = false, numFulfilled = 2, numRequired = 5 }
	issecretvalue = function(value) return value == secret end
	canaccessvalue = function(value) return value ~= inaccessible end
	canaccesstable = function(value) return value ~= inaccessible end
	GetBuildInfo = function() return profiles[client], "fixture", "", 0 end
	local function Info(index)
		if index == 7 then return { questID = 12345, title = "Wolf Hunt", isHeader = false, isComplete = false } end
		return { questID = 54321, title = "Another quest", isHeader = false, isComplete = false }
	end
	GetNumQuestLogEntries = classic and function() return 7 end or nil
	GetQuestLogTitle = classic and function(index)
		local row = Info(index)
		return row.title, 20, nil, false, false, nil, nil, row.questID
	end or nil
	GetQuestLogSelection = function() return selected end
	GetQuestLogPushable = function() return pushable end
	SelectQuestLogEntry = function() error("addon must not move selected quest") end
	GetNumQuestLeaderBoards = function(index) assert(index == 7)
return 1 end
	C_QuestLog = {
		GetQuestObjectives = function(id) assert(id == 12345)
return { objective } end,
		GetInfo = not classic and Info or nil,
		GetLogIndexForQuestID = not classic and function(id) assert(id == 12345)
return 7 end or nil,
		SetSelectedQuest = function() error("addon must not move selected quest") end,
		GetNumQuestLogEntries = not classic and function() return 7 end or nil,
		IsPushableQuest = not classic and function(id) assert(id == 12345)
return pushable end or nil,
	}
	GetQuestObjectiveInfo = not classic and function(id, index)
		assert(id == 12345 and index == 1)
		return objective.text, objective.type, objective.finished, objective.numFulfilled, objective.numRequired
	end or nil
	return function(addon)
		do
			local keys = { "issecurevariable", "ObjectiveTrackerFrame", "ScenarioObjectiveTracker", "C_UnitAuras" }
			local saved = {}; for _, key in ipairs(keys) do saved[key] = _G[key] end
			local ok, err = pcall(function()
				-- No diagnostic may invoke native layout or inspect quest/aura data.
				ObjectiveTrackerFrame = setmetatable({}, { __index = function() error("native field read") end })
				ScenarioObjectiveTracker = inaccessible
				C_UnitAuras = {}
				local calls = 0
				issecurevariable = function(object, field)
					calls = calls + 1
					if object == ObjectiveTrackerFrame and field == "dirtyCallback" then return false, "QuestTogether" end
					if field == "dirty" then return false, secret end
					if field == "modules" then error("unavailable") end
					return true
				end
				local report = addon.API.GetObjectiveTrackerDiagnostics()
				assert(report.available and report["container.dirtyCallback"] == "tainted:QuestTogether")
				assert(report["container.dirty"] == "tainted" and report["container.modules"] == "unavailable")
				assert(report["auras.GetAuraDataByIndex"] == "secure" and report.scenario == "unavailable")
				assert(calls == 7)
				issecurevariable = nil
				assert(addon.API.GetObjectiveTrackerDiagnostics().available == false)
			end)
			for _, key in ipairs(keys) do _G[key] = saved[key] end
			assert(ok, err)
		end
		do
			local keys = { "issecurevariable", "WorldMapFrame", "QuestMapFrame", "EventRegistry", "QuestDataProviderMixin" }
			local saved = {}; for _, key in ipairs(keys) do saved[key] = _G[key] end
			local ok, err = pcall(function()
				local forbid = {
					__index = function() error("diagnostics must not invoke native lookup") end,
					__newindex = function() error("diagnostics must not modify native state") end,
				}
				local pool, details = setmetatable({ activeObjects = {} }, forbid), setmetatable({}, forbid)
				local function NativeOnly() error("diagnostics invoked a native handler") end
				local scroll = setmetatable({}, forbid)
				QuestDataProviderMixin = { RefreshAllData = NativeOnly }
				local provider = setmetatable({ RefreshAllData = NativeOnly }, forbid)
				local callbacks = { [provider] = NativeOnly }
				EventRegistry = { callbackTables = { {}, { ["Supertracking.OnChanged"] = callbacks } } }
				WorldMapFrame = setmetatable({
					pinPools = { QuestPinTemplate = pool }, ScrollContainer = scroll,
					dataProviders = { [provider] = true, [pool] = true },
					callbackTables = { { ClearFocusedQuestID = { [provider] = NativeOnly } }, {} },
				}, forbid)
				QuestMapFrame = setmetatable({ DetailsFrame = details }, forbid)
				issecurevariable = function(object, field)
					if object == callbacks and field == provider then return false, "QuestTogether" end
					if field == "Supertracking.OnChanged" then return false, "Invalid owner!" end
					if object == scroll and field == "targetScale" then return false, "OtherAddon" end
					if object == details and field == "questID" then return false, "QuestTogether" end
					if object == pool and field == "activeObjects" then return false, secret end
					if field == "createFunc" then error("inaccessible") end
					return true
				end
				local report = addon.API.GetWorldMapDiagnostics()
				assert(report.available and report["details.questID"] == "tainted:QuestTogether")
				assert(report["questPool.activeObjects"] == "tainted")
				assert(report["questPool.createFunc"] == "unavailable")
				WorldMapFrame.pinPools.QuestPinTemplate = setmetatable({}, forbid)
				local proxy = addon.API.GetWorldMapDiagnostics()
				assert(proxy.questPool == "opaque" and proxy["questPool.activeObjects"] == nil)
				assert(report["map.AcquirePin"] == "secure")
				assert(report["scroll.targetScale"] == "tainted:OtherAddon")
				assert(report["provider.owningMap"] == "secure")
				assert(report["events.Supertracking.OnChanged"] == "tainted")
				assert(report["callbacks.Supertracking.OnChanged"] == "tainted:QuestTogether")
				assert(report["callbacks.ClearFocusedQuestID"] == "secure")
				EventRegistry.callbackTables = inaccessible
				assert(addon.API.GetWorldMapDiagnostics()["callbacks.Supertracking.OnChanged"] == "unavailable")
				WorldMapFrame.dataProviders = inaccessible
				assert(addon.API.GetWorldMapDiagnostics().provider == "unavailable")
				WorldMapFrame, QuestMapFrame = inaccessible, secret
				report = addon.API.GetWorldMapDiagnostics()
				assert(report.map == "unavailable" and report.details == "unavailable")
				issecurevariable = nil
				assert(addon.API.GetWorldMapDiagnostics().available == false)
			end)
			for _, key in ipairs(keys) do _G[key] = saved[key] end
			assert(ok, err)
		end
		do
			-- Only plain character addresses may escape social APIs. These fixtures
			-- deliberately contain account data and inaccessible fields that the
			-- discovery adapters must never inspect or serialize.
			local keys = { "C_FriendList", "C_BattleNet", "BNGetNumFriends", "WOW_PROJECT_ID",
				"RegionalUniqueNamesEnabled", "UnitExists", "UnitIsVisible", "UnitIsPlayer",
				"UnitIsFriend", "UnitFullName", "GetRealmName" }
			local saved = {}
			for _, key in ipairs(keys) do saved[key] = _G[key] end
			local ok, err = pcall(function()
				local friend = { connected = true, name = "Mira-Other Realm", notes = inaccessible }
				C_FriendList = {
					GetNumFriends = function() return 2 end,
					GetFriendInfoByIndex = function(index) assert(index == 1); return friend end,
				}
				assert(addon.API.GetMeshFriendCount() == 2)
				assert(addon.API.GetMeshFriendName(1) == "Mira-Other Realm")
				for _, value in ipairs({ false, secret, inaccessible, 1 }) do
					friend.connected = value
					assert(addon.API.GetMeshFriendName(1) == nil)
				end
				friend.connected = true
				for _, value in ipairs({ secret, inaccessible, "", "bad|name", "line\nbreak", string.rep("x", 121) }) do
					friend.name = value
					assert(addon.API.GetMeshFriendName(1) == nil)
				end
				friend = inaccessible
				local before = inaccessibleReads
				assert(addon.API.GetMeshFriendName(1) == nil and inaccessibleReads == before)
				C_FriendList = inaccessible
				assert(addon.API.GetMeshFriendCount() == 0 and addon.API.GetMeshFriendName(1) == nil)
				assert(inaccessibleReads == before)
				C_FriendList = { GetNumFriends = function() error("unavailable") end }
				assert(addon.API.GetMeshFriendCount() == 0)
				assert(addon.API.GetMeshFriendName(secret) == nil and addon.API.GetMeshFriendName(0) == nil)
				WOW_PROJECT_ID = 42
				RegionalUniqueNamesEnabled = function() return false end
				local account = {
					isOnline = true, isAppearOffline = false, clientProgram = "WoW", isInCurrentRegion = true,
					wowProjectID = 42, characterName = "Mira", realmName = "Other Realm",
					gameAccountID = inaccessible, accountName = inaccessible, battleTag = inaccessible,
				}
				BNGetNumFriends = function() return 2 end
				C_BattleNet = {
					GetFriendNumGameAccounts = function(index) assert(index == 1); return 2 end,
					GetFriendGameAccountInfo = function(index, accountIndex)
						assert(index == 1 and accountIndex == 2); return account
					end,
				}
				assert(addon.API.GetMeshBattleNetFriendCount() == 2)
				assert(addon.API.GetMeshBattleNetGameAccountCount(1) == 2)
				assert(addon.API.GetMeshBattleNetFriendName(1, 2) == "Mira-OtherRealm")
				for _, change in ipairs({
					{ "isOnline", false }, { "isAppearOffline", true }, { "clientProgram", "D3" },
					{ "isInCurrentRegion", false }, { "wowProjectID", 43 }, { "realmName", "" },
				}) do
					local previous = account[change[1]]
					account[change[1]] = change[2]
					assert(addon.API.GetMeshBattleNetFriendName(1, 2) == nil)
					account[change[1]] = previous
				end
				for _, field in ipairs({ "isOnline", "isAppearOffline", "clientProgram", "isInCurrentRegion",
					"wowProjectID", "characterName", "realmName" }) do
					local previous = account[field]
					for _, value in ipairs({ secret, inaccessible }) do
						account[field] = value
						assert(addon.API.GetMeshBattleNetFriendName(1, 2) == nil)
					end
					account[field] = previous
				end
				RegionalUniqueNamesEnabled = function() return true end
				account.characterName, account.realmName = "Mira Dawn", inaccessible
				assert(addon.API.GetMeshBattleNetFriendName(1, 2) == "Mira Dawn")
				assert(inaccessibleReads == before, "BNet account identity and Forever backing realm must not be read")
				account = inaccessible
				assert(addon.API.GetMeshBattleNetFriendName(1, 2) == nil)
				for _, value in ipairs({ -1, 1.5, math.huge, secret, inaccessible }) do
					BNGetNumFriends = function() return value end
					assert(addon.API.GetMeshBattleNetFriendCount() == 0)
					assert(addon.API.GetMeshBattleNetGameAccountCount(value) == 0)
					assert(addon.API.GetMeshBattleNetFriendName(value, 2) == nil)
				end
				C_BattleNet = inaccessible
				assert(addon.API.GetMeshBattleNetGameAccountCount(1) == 0)
				assert(addon.API.GetMeshBattleNetFriendName(1, 2) == nil)
				assert(inaccessibleReads == before)
				-- Tooltip preferences use current native friendship, not an old
				-- mesh candidate's source or a second cached social roster.
				local tooltipFriend, tooltipAccount, tooltipInfo = false, nil, nil
				C_FriendList = {
					IsFriend = function(guid) assert(guid == "Player-1"); return tooltipFriend end,
					GetFriendInfo = function(name) assert(name == "Mira Dawn"); return tooltipInfo end,
				}
				C_BattleNet = { GetAccountInfoByGUID = function(guid)
					assert(guid == "Player-1"); return tooltipAccount
				end }
				assert(not addon.API.IsPlayerTooltipFriend("Player-1", "Mira Dawn"))
				tooltipFriend = true
				assert(addon.API.IsPlayerTooltipFriend("Player-1", "Mira Dawn"))
				tooltipFriend, tooltipAccount = false, { isFriend = true, battleTag = inaccessible }
				assert(addon.API.IsPlayerTooltipFriend("Player-1", "Mira Dawn"))
				tooltipAccount.isFriend = false
				assert(not addon.API.IsPlayerTooltipFriend("Player-1", "Mira Dawn"))
				tooltipInfo = { name = "Mira Dawn" }
				assert(addon.API.IsPlayerTooltipFriend("Player-1", "Mira Dawn"))
				tooltipInfo.name = "Mira Other"
				assert(not addon.API.IsPlayerTooltipFriend("Player-1", "Mira Dawn"))
				for _, value in ipairs({ secret, inaccessible }) do
					tooltipFriend, tooltipAccount, tooltipInfo = value, value, value
					assert(not addon.API.IsPlayerTooltipFriend("Player-1", "Mira Dawn"))
					tooltipAccount, tooltipInfo = { isFriend = value }, { name = value }
					assert(not addon.API.IsPlayerTooltipFriend("Player-1", "Mira Dawn"))
					assert(not addon.API.IsPlayerTooltipFriend(value, "Mira Dawn"))
				end
				C_FriendList, C_BattleNet = inaccessible, inaccessible
				assert(not addon.API.IsPlayerTooltipFriend("Player-1", "Mira Dawn"))
				assert(inaccessibleReads == before, "tooltip friendship must not inspect hidden account data")
				UnitExists, UnitIsVisible, UnitIsPlayer, UnitIsFriend = function() return true end,
					function() return true end, function() return true end, function() return true end
				local name, realm = "Mira", "Dawn"
				UnitFullName = function() return name, realm end
				assert(addon.API.GetMeshUnitPlayerName("target") == "Mira Dawn")
				name, realm = "Mira Dawn", "Dawn"
				assert(addon.API.GetMeshUnitPlayerName("mouseover") == "Mira Dawn")
				RegionalUniqueNamesEnabled = function() return false end
				name, realm = "Mira", "Other Realm"
				assert(addon.API.GetMeshUnitPlayerName("nameplate1") == "Mira-OtherRealm")
				GetRealmName = function() return "Home Realm" end
				realm = nil
				assert(addon.API.GetMeshUnitPlayerName("target") == "Mira-HomeRealm")
				for _, value in ipairs({ secret, inaccessible, 7, "bad|realm" }) do
					realm = value
					assert(addon.API.GetMeshUnitPlayerName("target") == nil)
				end
				realm = "Other Realm"
				for _, key in ipairs({ "UnitExists", "UnitIsVisible", "UnitIsPlayer", "UnitIsFriend" }) do
					for _, value in ipairs({ false, secret, inaccessible }) do
						_G[key] = function() return value end
						assert(addon.API.GetMeshUnitPlayerName("target") == nil)
					end
					_G[key] = function() return true end
				end
				for _, value in ipairs({ secret, inaccessible, "", "target|invalid", string.rep("x", 33) }) do
					assert(addon.API.GetMeshUnitPlayerName(value) == nil)
				end
			end)
			for _, key in ipairs(keys) do _G[key] = saved[key] end
			assert(ok, err)
		end
		do
			-- These native adapter checks are offline-only: live tests must never
			-- install real secure hooks or alter Blizzard's shared filter registry.
			local saved = {}
			local keys = { "ChatFrameUtil", "ChatFrame_AddMessageEventFilter", "ChatFrame_RemoveMessageEventFilter",
				"C_ChatInfo", "SendChatMessage", "hooksecurefunc", "EventRegistry", "ERR_CHAT_PLAYER_NOT_FOUND_S" }
			for _, key in ipairs(keys) do saved[key] = _G[key] end
			local enabled, loggingOut, runningTests = addon.isEnabled, addon.isLoggingOut, addon.isRunningTests
			local ok, err = pcall(function()
				local adds, removes, legacyCalls = 0, 0, 0
				local filter = function() end
				ChatFrameUtil = {
					AddMessageEventFilter = function(event, fn)
						assert(event == "CHAT_MSG_SYSTEM" and fn == filter); adds = adds + 1
					end,
					RemoveMessageEventFilter = function(event, fn)
						assert(event == "CHAT_MSG_SYSTEM" and fn == filter); removes = removes + 1
					end,
				}
				ChatFrame_AddMessageEventFilter = function() legacyCalls = legacyCalls + 1 end
				ChatFrame_RemoveMessageEventFilter = ChatFrame_AddMessageEventFilter
				assert(addon.API.AddMessageEventFilter("CHAT_MSG_SYSTEM", filter))
				assert(addon.API.RemoveMessageEventFilter("CHAT_MSG_SYSTEM", filter))
				assert(adds == 1 and removes == 1 and legacyCalls == 0)
				ChatFrameUtil.AddMessageEventFilter = function() error("registration unavailable") end
				assert(not addon.API.AddMessageEventFilter("CHAT_MSG_SYSTEM", filter))
				ChatFrameUtil = inaccessible
				local before = inaccessibleReads
				assert(addon.API.AddMessageEventFilter("CHAT_MSG_SYSTEM", filter))
				assert(addon.API.RemoveMessageEventFilter("CHAT_MSG_SYSTEM", filter))
				assert(legacyCalls == 2 and inaccessibleReads == before)
				ChatFrame_AddMessageEventFilter, ChatFrame_RemoveMessageEventFilter = nil, nil
				assert(not addon.API.AddMessageEventFilter("CHAT_MSG_SYSTEM", filter))
				assert(not addon.API.RemoveMessageEventFilter("CHAT_MSG_SYSTEM", filter))
				ERR_CHAT_PLAYER_NOT_FOUND_S = "Kein Spieler namens '%s' ist derzeit aktiv."
				assert(addon.API.GetPlayerNotFoundMessageFormat() == ERR_CHAT_PLAYER_NOT_FOUND_S)
				for _, value in ipairs({ secret, inaccessible, 7, "", string.rep("x", 1025) }) do
					ERR_CHAT_PLAYER_NOT_FOUND_S = value
					assert(addon.API.GetPlayerNotFoundMessageFormat() == nil)
				end
				local observations, hooks, registrations, preSend, preSendOwner = {}, 0, 0
				local function Observer(...)
					assert(select("#", ...) == 2, "the observer must not receive chat content")
					observations[#observations + 1] = { ... }
				end
				addon.isEnabled, addon.isLoggingOut = true, false
				C_ChatInfo, SendChatMessage, hooksecurefunc, EventRegistry = {}, nil, nil, nil
				assert(not addon.API.SetOrdinaryWhisperObserver(Observer))
				hooksecurefunc = function(owner, method, callback)
					if type(owner) == "string" then owner, method, callback = _G, owner, method end
					local native = owner[method]
					hooks = hooks + 1
					owner[method] = function(...)
						local value = native(...)
						callback(...)
						return value
					end
				end
				assert(not addon.API.SetOrdinaryWhisperObserver(Observer))
				C_ChatInfo.SendChatMessage = function() return "native result" end
				SendChatMessage = function(...) return C_ChatInfo.SendChatMessage(...) end
				EventRegistry = { RegisterCallback = function(_, event, fn, owner)
					assert(event == "ChatFrame.OnEditBoxPreSendText")
					registrations, preSend, preSendOwner = registrations + 1, fn, owner
				end }
				assert(addon.API.SetOrdinaryWhisperObserver(Observer))
				assert(addon.API.SetOrdinaryWhisperObserver(Observer) and hooks == 2 and registrations == 1)
				C_ChatInfo.SendChatMessage("public text")
				C_ChatInfo.SendChatMessage("public text", nil, nil, "Peer-Realm")
				assert(#observations == 2 and observations[1][1] == "SAY" and observations[2][1] == "SAY",
					"an omitted native chat type means SAY, not an unreadable whisper destination")
				preSend(preSendOwner, { GetNumLetters = function() return 4 end,
					GetChatType = function() return nil end, GetTellTarget = function() return "Peer-Realm" end,
					GetText = function() error("must not read private chat text") end })
				assert(#observations == 3 and observations[3][1] == nil,
					"unreadable edit-box metadata must remain unknown rather than defaulting to SAY")
				C_ChatInfo.SendChatMessage("private text", secret, nil, "Peer-Realm")
				assert(#observations == 4 and observations[4][1] == secret,
					"inaccessible native chat types must remain unknown to the observer")
				observations = {}
				local letters = 0
				local box = { GetChatType = function() return "WHISPER" end,
					GetTellTarget = function() return "Chronic Exhaustion" end,
					GetNumLetters = function() return letters end,
					GetText = function() error("must not read private chat text") end }
				-- Native SendText fires OnPreSendText even after ParseText has
				-- executed a slash command and cleared its text. A sticky whisper
				-- target alone is not an ordinary whisper attempt.
				preSend(preSendOwner, box)
				assert(#observations == 0, "an empty sticky whisper must not create ordinary intent")
				for _, unreadable in ipairs({ secret, inaccessible, false }) do
					letters = unreadable
					preSend(preSendOwner, box)
				end
				assert(#observations == 3, "unavailable text length must preserve ordinary whisper feedback")
				observations = {}
				letters = 4
				preSend(preSendOwner, box)
				assert(#observations == 1 and observations[1][1] == "WHISPER"
					and observations[1][2] == "Chronic Exhaustion")
				assert(C_ChatInfo.SendChatMessage("private text", "WHISPER", nil, "Peer-Realm") == "native result")
				assert(#observations == 2 and observations[2][2] == "Peer-Realm")
				assert(SendChatMessage("private text", "WHISPER", nil, "Peer-Realm") == "native result")
				assert(#observations == 4, "legacy forwarding may produce two idempotent observations")
				addon.isRunningTests = true
				assert(not addon.API.SetOrdinaryWhisperObserver(nil))
				assert(not addon.API.SetOrdinaryWhisperObserver(function() error("test observer") end))
				assert(not addon.API.AddMessageEventFilter("CHAT_MSG_SYSTEM", filter))
				assert(not addon.API.RemoveMessageEventFilter("CHAT_MSG_SYSTEM", filter))
				addon.isRunningTests = false
				C_ChatInfo.SendChatMessage("private text", "WHISPER", nil, "Peer-Realm")
				assert(#observations == 5, "live tests must not retire or replace the live observer")
				addon.isEnabled = false
				preSend(preSendOwner, box); C_ChatInfo.SendChatMessage("private text", "WHISPER", nil, "Peer-Realm")
				assert(#observations == 7, "the callback owns protection for in-flight notices after disable")
				addon.isEnabled, addon.isLoggingOut = true, true
				preSend(preSendOwner, box); C_ChatInfo.SendChatMessage("private text", "WHISPER", nil, "Peer-Realm")
				assert(#observations == 9, "the callback owns protection for in-flight notices while departing")
				addon.isLoggingOut = false
				assert(addon.API.SetOrdinaryWhisperObserver(nil))
				preSend(preSendOwner, box); C_ChatInfo.SendChatMessage("private text", "WHISPER", nil, "Peer-Realm")
				assert(#observations == 9, "retiring the callback must make retained native hooks inert")
				addon.isEnabled = false
				preSend(preSendOwner, box); C_ChatInfo.SendChatMessage("private text", "WHISPER", nil, "Peer-Realm")
				addon.isEnabled = true
				preSend(preSendOwner, box); C_ChatInfo.SendChatMessage("private text", "WHISPER", nil, "Peer-Realm")
				assert(#observations == 9, "changing runtime state must not reactivate a retired observer")
				assert(addon.API.SetOrdinaryWhisperObserver(function() error("bad observer") end))
				assert(C_ChatInfo.SendChatMessage("private text", "WHISPER", nil, "Peer-Realm") == "native result")
				-- A hook failure must not leave a partially installed active observer.
				hooksecurefunc = function() error("hook unavailable") end
				C_ChatInfo = { SendChatMessage = function() return "new native result" end }
				assert(not addon.API.SetOrdinaryWhisperObserver(Observer))
				SendChatMessage("private text", "WHISPER", nil, "Peer-Realm")
				assert(#observations == 9)
			end)
			addon.API.SetOrdinaryWhisperObserver(nil)
			for _, key in ipairs(keys) do _G[key] = saved[key] end
			addon.isEnabled, addon.isLoggingOut, addon.isRunningTests = enabled, loggingOut, runningTests
			assert(ok, err)
		end
		do
			-- Capability discovery is offline-only: probe the real native adapter
			-- without replacing any Blizzard namespace in the in-game test suite.
			local keys = {
				"C_AddOns", "C_Map", "C_NamePlate", "C_PvP", "C_QuestLog", "C_SuperTrack", "C_TaskQuest",
				"C_TooltipInfo", "EditModeManagerFrame", "LoadAddOn", "MenuUtil", "QuestLogPushQuest",
				"QuestMapFrame", "QuestMapFrame_GetDetailQuestID", "QuestMapFrame_OpenToQuestDetails",
				"RegionalUniqueNamesEnabled", "TomTom", "UiMapPoint", "WorldMapFrame",
				"WOW_PROJECT_ID", "WOW_PROJECT_MAINLINE",
			}
			local function Case(callback)
				local saved = {}
				for _, key in ipairs(keys) do saved[key], _G[key] = _G[key], nil end
				local ok, err = pcall(callback)
				for _, key in ipairs(keys) do _G[key] = saved[key] end
				assert(ok, err)
			end
			local function MustNotRun()
				error("hint capability discovery must not query or mutate gameplay state")
			end
			local function AvailableMainline(regional)
				WOW_PROJECT_ID, WOW_PROJECT_MAINLINE = 1, 1
				RegionalUniqueNamesEnabled = function() return regional end
				MenuUtil = { CreateContextMenu = MustNotRun }
				QuestLogPushQuest = MustNotRun
				C_QuestLog = { GetLogIndexForQuestID = MustNotRun, GetInfo = MustNotRun,
					IsPushableQuest = MustNotRun, IsWorldQuest = MustNotRun }
				C_TaskQuest = { GetQuestInfoByQuestID = MustNotRun }
				C_TooltipInfo = { GetHyperlink = MustNotRun }
				C_NamePlate = { GetNamePlateForUnit = MustNotRun }
				C_SuperTrack = { IsSuperTrackingQuest = MustNotRun, GetSuperTrackedQuestID = MustNotRun,
					SetSuperTrackedQuestID = MustNotRun, SetSuperTrackedUserWaypoint = MustNotRun }
				C_Map = { GetUserWaypoint = MustNotRun, SetUserWaypoint = MustNotRun,
					CanSetUserWaypointOnMap = MustNotRun }
				UiMapPoint = { CreateFromCoordinates = MustNotRun }
				C_PvP = { IsWarModeFeatureEnabled = function() return true end }
				LoadAddOn = MustNotRun
				C_AddOns = {
					LoadAddOn = MustNotRun,
					GetAddOnInfo = function(name)
						assert(name == "Blizzard_EditMode")
						-- The native contract returns a name first, not an info table.
						return name, "Edit Mode", "", true, nil, "SECURE"
					end,
				}
			end
			Case(function()
				local capabilities = addon.API.GetHintCapabilities()
				for _, name in ipairs({ "menu", "sharing", "details", "journal", "focus", "waypoint", "navigation",
					"navigationFocus", "hud", "nameplates", "worldQuests", "bonusObjectives", "layers", "warMode", "chains", "retail" }) do
					assert(capabilities[name] == false, "missing APIs must exclude hint capability: " .. name)
				end
			end)
			Case(function()
				local previousReads = inaccessibleReads
				for _, key in ipairs({ "C_AddOns", "C_Map", "C_NamePlate", "C_SuperTrack", "C_TaskQuest",
					"MenuUtil", "TomTom", "UiMapPoint" }) do _G[key] = inaccessible end
				local capabilities = addon.API.GetHintCapabilities()
				assert(not capabilities.menu and not capabilities.focus and not capabilities.waypoint
					and not capabilities.navigation and not capabilities.hud and not capabilities.nameplates)
				assert(inaccessibleReads == previousReads, "inaccessible capability namespaces must not be indexed")
			end)
			for _, regional in ipairs({ false, true }) do
				Case(function()
					AvailableMainline(regional)
					local capabilities = addon.API.GetHintCapabilities()
					for _, name in ipairs({ "menu", "sharing", "details", "focus", "waypoint", "navigation",
						"navigationFocus", "hud", "nameplates" }) do
						assert(capabilities[name] == true, "available mainline hint capability missing: " .. name)
					end
					assert(EditModeManagerFrame == nil, "discovering HUD hints must not load or open Edit Mode")
					assert(capabilities.worldQuests == not regional and capabilities.bonusObjectives == not regional,
						"Forever must exclude Retail activities even when it exports their API functions")
					assert(capabilities.layers == regional and capabilities.warMode == not regional)
					assert(capabilities.chains == true and capabilities.retail == not regional)
				end)
			end
			Case(function()
				AvailableMainline(false)
				WOW_PROJECT_ID = 2
				local capabilities = addon.API.GetHintCapabilities()
				assert(not capabilities.worldQuests and not capabilities.bonusObjectives,
					"non-Retail client profiles must not advertise Retail activities from shared exports")
				assert(not capabilities.chains and not capabilities.retail,
					"ordinary Classic clients must not advertise supported-client chain tips")
			end)
			for _, result in ipairs({ secret, inaccessible, false, {}, "Other_AddOn" }) do
				Case(function()
					AvailableMainline(false)
					C_AddOns.GetAddOnInfo = function() return result end
					assert(addon.API.GetHintCapabilities().hud == false, "unusable addon metadata must not enable HUD hints")
				end)
			end
			Case(function()
				AvailableMainline(false)
				C_AddOns.GetAddOnInfo = function() error("addon metadata unavailable") end
				assert(addon.API.GetHintCapabilities().hud == false)
			end)
		end
		do
			-- Offline-only negative controls for the read-only layer adapter.
			local saved = { UnitExists = UnitExists, UnitIsVisible = UnitIsVisible,
				UnitPlayerControlled = UnitPlayerControlled, UnitGUID = UnitGUID, UnitPhaseReason = UnitPhaseReason }
			local visibility, controlled, guid, reason = true, false, "Creature-0-1-0-100-123-ABC", nil
			UnitExists = function() return true end
			UnitIsVisible = function() return visibility end
			UnitPlayerControlled = function() return controlled end
			UnitGUID = function() return guid end
			UnitPhaseReason = function() return reason end
			assert(addon.API.GetLayerObservationUnit("target").guid == guid)
			for _, value in ipairs({ false, secret, inaccessible }) do
				visibility = value
				assert(addon.API.GetLayerObservationUnit("target") == nil)
			end
			visibility = true
			for _, value in ipairs({ secret, inaccessible }) do
				controlled = value
				assert(addon.API.GetLayerObservationUnit("target") == nil)
			end
			controlled = false
			for _, value in ipairs({ secret, inaccessible, 123 }) do
				guid = value
				assert(addon.API.GetLayerObservationUnit("target") == nil)
			end
			guid = "Player-1-ABC"
			for _, value in ipairs({ 1, secret, inaccessible }) do
				reason = value
				assert(addon.API.GetLayerObservationUnit("target") == nil)
			end
			reason = nil
			UnitPlayerControlled = nil
			assert(addon.API.GetLayerObservationUnit("target") == nil)
			for _, key in ipairs({ "UnitExists", "UnitIsVisible", "UnitPlayerControlled", "UnitGUID", "UnitPhaseReason" }) do
				_G[key] = saved[key]
			end
		end
		do
			-- Explicit native phase evidence is separate from absent/hidden units.
			local keys = { "UnitExists", "UnitIsVisible", "UnitIsPlayer", "UnitPlayerControlled",
				"UnitGUID", "UnitPhaseReason", "UnitInPhase", "Enum" }
			local saved = {}
			for _, key in ipairs(keys) do saved[key] = _G[key] end
			local exists, visible, player, controlled, guid, reason = true, true, true, true, "Player-1-ABC", nil
			UnitExists = function() return exists end
			UnitIsVisible = function() return visible end
			UnitIsPlayer = function() return player end
			UnitPlayerControlled = function() return controlled end
			UnitGUID = function() return guid end
			UnitPhaseReason = function() return reason end
			UnitInPhase = nil
			Enum = { PhaseReason = { Phasing = 0, Sharding = 1 } }
			local observation = addon.API.GetLayerObservationUnit("nameplate1")
			assert(observation and observation.guid == guid and not observation.phaseMismatch)
			exists, visible, reason = false, false, 0
			observation = addon.API.GetLayerObservationUnit("nameplate1")
			assert(observation and observation.guid == guid and observation.phaseMismatch == true,
				"a readable native phase reason must survive absent visibility")
			for _, token in ipairs({ "target", "focus", "mouseover", "party1", "raid1" }) do
				assert(addon.API.GetLayerObservationUnit(token).phaseMismatch == true)
			end
			for _, token in ipairs({ "Friend-Realm", "", secret, inaccessible }) do
				assert(addon.API.GetLayerObservationUnit(token) == nil)
			end
			for _, invalid in ipairs({ false, "1", 0.5, 999, secret, inaccessible }) do
				reason = invalid
				assert(addon.API.GetLayerObservationUnit("nameplate1") == nil)
			end
			reason = nil
			assert(addon.API.GetLayerObservationUnit("nameplate1") == nil, "missing visibility is unknown, not another phase")
			exists, visible, reason = true, true, 1
			-- A native Player GUID already establishes identity. The explicit
			-- phase path must not depend on unrelated loaded-unit flag queries.
			local flagKeys = { "UnitExists", "UnitIsVisible", "UnitIsPlayer", "UnitPlayerControlled" }
			local flags, flagCalls = {}, 0
			for _, key in ipairs(flagKeys) do flags[key], _G[key] = _G[key], nil end
			assert(addon.API.GetLayerObservationUnit("party1").phaseMismatch == true)
			for _, key in ipairs(flagKeys) do
				_G[key] = function() flagCalls = flagCalls + 1; error("unavailable unit flags") end
			end
			assert(addon.API.GetLayerObservationUnit("party1").phaseMismatch == true and flagCalls == 0)
			for _, key in ipairs(flagKeys) do _G[key] = flags[key] end
			for _, invalid in ipairs({ "Creature-0-1-0-100-123-ABC", "", secret, inaccessible }) do
				guid = invalid
				assert(addon.API.GetLayerObservationUnit("nameplate1") == nil)
			end
			guid = "Player-1-ABC"
			UnitGUID = nil
			assert(addon.API.GetLayerObservationUnit("party1") == nil)
			UnitGUID = function() error("unavailable unit identity") end
			assert(addon.API.GetLayerObservationUnit("party1") == nil)
			UnitGUID = function() return guid end
			Enum.PhaseReason = inaccessible
			local before = inaccessibleReads
			assert(addon.API.GetLayerObservationUnit("nameplate1") == nil and inaccessibleReads == before)
			Enum = inaccessible
			assert(addon.API.GetLayerObservationUnit("nameplate1") == nil and inaccessibleReads == before)
			UnitPhaseReason = function() error("unavailable phase information") end
			assert(addon.API.GetLayerObservationUnit("nameplate1") == nil)
			UnitPhaseReason = nil
			UnitInPhase = function() return false end
			assert(addon.API.GetLayerObservationUnit("party1").phaseMismatch == true)
			for _, invalid in ipairs({ false, secret, inaccessible }) do
				player = invalid
				assert(addon.API.GetLayerObservationUnit("party1") == nil)
			end
			player = true
			for _, invalid in ipairs({ false, secret, inaccessible }) do
				controlled = invalid
				assert(addon.API.GetLayerObservationUnit("party1") == nil)
			end
			controlled = true
			exists = false
			assert(addon.API.GetLayerObservationUnit("party1") == nil)
			exists, visible = true, false
			assert(addon.API.GetLayerObservationUnit("party1") == nil)
			visible = true
			for _, invalid in ipairs({ secret, inaccessible, 1 }) do
				UnitInPhase = function() return invalid end
				assert(addon.API.GetLayerObservationUnit("party1") == nil)
			end
			UnitInPhase = function() return true end
			assert(not addon.API.GetLayerObservationUnit("party1").phaseMismatch)
			UnitInPhase = function() error("unavailable phase information") end
			assert(addon.API.GetLayerObservationUnit("party1") == nil)
			for _, key in ipairs(keys) do _G[key] = saved[key] end
		end
		do
			-- Offline only: exercise native visibility/phase access failures without
			-- replacing any globals during the live /qt test suite.
			local keys = { "UnitExists", "UnitIsPlayer", "UnitIsVisible", "UnitPhaseReason", "UnitInPhase" }
			local saved = {}
			for _, key in ipairs(keys) do saved[key] = _G[key] end
			local function Visible()
				UnitExists = function() return true end
				UnitIsPlayer = function() return true end
				UnitIsVisible = function() return true end
				UnitPhaseReason = function() return nil end
				UnitInPhase = nil
			end
			Visible()
			for _, unit in ipairs({ "target", "focus", "mouseover", "nameplate1" }) do
				assert(addon.API.CanTargetUnitForEmote(unit))
			end
			for _, unit in ipairs({ "Friend-Realm", "player", "", secret, inaccessible }) do
				assert(not addon.API.CanTargetUnitForEmote(unit))
			end
			for _, key in ipairs({ "UnitExists", "UnitIsPlayer", "UnitIsVisible" }) do
				for _, result in ipairs({ false, 1, secret, inaccessible }) do
					Visible(); _G[key] = function() return result end
					assert(not addon.API.CanTargetUnitForEmote("target"))
				end
				Visible(); _G[key] = nil
				assert(not addon.API.CanTargetUnitForEmote("target"))
				Visible(); _G[key] = function() error("restricted unit query") end
				assert(not addon.API.CanTargetUnitForEmote("target"))
			end
			for _, reason in ipairs({ 0, 1, secret, inaccessible }) do
				Visible(); UnitPhaseReason = function() return reason end
				assert(not addon.API.CanTargetUnitForEmote("target"))
			end
			Visible(); UnitPhaseReason = function() error("restricted phase query") end
			assert(not addon.API.CanTargetUnitForEmote("target"))
			Visible(); UnitPhaseReason = nil
			assert(addon.API.CanTargetUnitForEmote("target"))
			UnitInPhase = function() return true end
			assert(addon.API.CanTargetUnitForEmote("target"))
			for _, result in ipairs({ false, secret, inaccessible }) do
				UnitInPhase = function() return result end
				assert(not addon.API.CanTargetUnitForEmote("target"))
			end
			UnitInPhase = function() error("restricted legacy phase query") end
			assert(not addon.API.CanTargetUnitForEmote("target"))
			for _, key in ipairs(keys) do _G[key] = saved[key] end
		end
		do
			local original = GetServerTime
			GetServerTime = function() return 1791086400 end
			assert(addon.API.GetServerTime() == 1791086400)
			GetServerTime = function() return secret end
			assert(addon.API.GetServerTime() == nil)
			GetServerTime = function() error("unavailable") end
			assert(addon.API.GetServerTime() == nil)
			GetServerTime = nil
			assert(addon.API.GetServerTime() == nil)
			GetServerTime = original
		end
		do
			local oldUtil, oldLegacy, oldRestricted = ChatFrameUtil, ChatFrame_OpenChat, addon.IsRuntimeRestricted
			local calls, restricted = 0, false
			addon.IsRuntimeRestricted = function() return restricted end
			local function OpenChat(text, preferred)
				assert(text == "/questtogether " and preferred == nil)
				calls = calls + 1
			end
			for _, legacy in ipairs({ false, true }) do
				ChatFrameUtil = not legacy and { OpenChat = OpenChat } or nil
				ChatFrame_OpenChat = legacy and OpenChat or nil
				assert(addon.API.OpenQTChatComposer() == true)
				local before = calls
				restricted = true
				assert(addon.API.OpenQTChatComposer() == false and calls == before)
				restricted = false
			end
			for _, value in ipairs({ secret, inaccessible, function() error("unavailable") end, function() return false end }) do
				ChatFrameUtil, ChatFrame_OpenChat = { OpenChat = value }, nil
				assert(addon.API.OpenQTChatComposer() == false)
			end
			ChatFrameUtil, ChatFrame_OpenChat = inaccessible, nil
			local before = inaccessibleReads
			assert(addon.API.OpenQTChatComposer() == false and inaccessibleReads == before)
			ChatFrameUtil, ChatFrame_OpenChat = nil, nil
			assert(addon.API.OpenQTChatComposer() == false)
			ChatFrameUtil, ChatFrame_OpenChat, addon.IsRuntimeRestricted = oldUtil, oldLegacy, oldRestricted
		end
		do
			local oldMap, oldTrack, oldQuest, oldBlocked = C_Map, C_SuperTrack, C_QuestLog, addon.IsRuntimeRestricted
			local blocked, active, id, owns, writes = false, true, 123, true, 0
			-- The native waypoint result contains plain x/y coordinates, not a
			-- required Vector2D method. Keep the actual client shape in this contract.
			local waypoint = { uiMapID = 37, position = { x = 0.4, y = 0.5 } }
			addon.IsRuntimeRestricted = function() return blocked end
			C_Map = { GetUserWaypoint = function() return waypoint end }
			C_QuestLog = { IsOnQuest = function() return owns end }
			C_SuperTrack = {
				IsSuperTrackingQuest = function() return active end,
				IsSuperTrackingAnything = function() return active end,
				GetSuperTrackedQuestID = function() return id end,
				SetSuperTrackedQuestID = function(value) writes = writes + 1; id = value; active = true end,
			}
			-- A native focus change can run between a turn-in and removal.
			-- No tracking setter can run at that boundary in combat.
			C_Map.SetUserWaypoint = function() writes = writes + 1; return true end
			C_SuperTrack.SetSuperTrackedUserWaypoint = function() writes = writes + 1 end
			blocked = true
			assert(not addon.API.SetPartyNavigationQuest(0))
			assert(not addon.API.SetPartyNavigationQuest(187))
			addon.API.SetUserWaypoint(waypoint)
			addon.API.SetSuperTrackedUserWaypoint(true)
			assert(writes == 0, "combat reached a map or supertracking setter")
			blocked = false
			local p = addon.API.GetPartyNavigationNativeState()
			assert(p and p.questID == 123 and p.mapID == 37 and p.x == 0.4 and p.y == 0.5,
				"native plain-coordinate waypoints must preserve both focus and waypoint")
			-- Method-only vectors remain accepted for compatible client adapters.
			waypoint = { uiMapID = 37, position = { GetXY = function() return 0.4, 0.5 end } }
			p = addon.API.GetPartyNavigationNativeState()
			assert(p and p.mapID == 37 and p.x == 0.4 and p.y == 0.5)
			waypoint = { uiMapID = 37, position = setmetatable({ x = 0.4, y = 0.5 }, {
				__index = function() error("plain coordinates must not inspect a vector getter") end,
			}) }
			p = addon.API.GetPartyNavigationNativeState()
			assert(p and p.mapID == 37 and p.x == 0.4 and p.y == 0.5,
				"valid plain coordinates must not depend on optional vector methods")
			for _, coordinates in ipairs({ { 0, 0 }, { 0, 1 }, { 1, 0 }, { 1, 1 } }) do
				waypoint = { uiMapID = 37, position = { x = coordinates[1], y = coordinates[2] } }
				p = addon.API.GetPartyNavigationNativeState()
				assert(p and p.mapID == 37 and p.x == coordinates[1] and p.y == coordinates[2],
					"valid map edges must not be treated as missing coordinates")
			end
			assert(addon.API.SetPartyNavigationQuest(456) == true and writes == 1)
			owns = false; assert(addon.API.SetPartyNavigationQuest(789) == false and writes == 1)
			owns = true; C_SuperTrack.SetSuperTrackedQuestID = function() writes = writes + 1 end
			assert(addon.API.SetPartyNavigationQuest(789) == false and writes == 2)
			active, waypoint = false, nil
			p = addon.API.GetPartyNavigationNativeState(); assert(p.questID == 0 and p.mapID == 0 and p.questCleared)
			C_SuperTrack.IsSuperTrackingAnything = function() return true end
			assert(not addon.API.GetPartyNavigationNativeState().questCleared)
			assert(addon.API.SetPartyNavigationQuest(0) == false)
			C_SuperTrack.IsSuperTrackingAnything = function() return active end
			C_SuperTrack.SetSuperTrackedQuestID = function(value) id = value; active = value > 0 end
			assert(addon.API.SetPartyNavigationQuest(123))
			assert(addon.API.SetPartyNavigationQuest(0) and not active)
			for _, invalid in ipairs({ secret, inaccessible, function() return secret end, function() error("unavailable") end }) do
				C_SuperTrack.IsSuperTrackingAnything = invalid
				assert(addon.API.SetPartyNavigationQuest(0) == false)
			end
			C_SuperTrack.IsSuperTrackingAnything = function() return active end
			active, id = true, 123
			local function UnavailableWaypoint()
				local ok, state = pcall(addon.API.GetPartyNavigationNativeState)
				assert(ok and state and state.questID == 123 and state.mapID == -1 and state.x == 0 and state.y == 0,
					"unreadable waypoints must preserve valid quest focus and clear only waypoint coordinates")
			end
			for _, value in ipairs({ secret, inaccessible }) do
				waypoint = value; UnavailableWaypoint()
				waypoint = { uiMapID = value, position = { GetXY = function() return 0.4, 0.5 end } }
				UnavailableWaypoint()
				waypoint = { uiMapID = 37, position = value }
				UnavailableWaypoint()
				waypoint = { uiMapID = 37, position = { GetXY = value } }
				UnavailableWaypoint()
				C_SuperTrack.SetSuperTrackedQuestID = value
				assert(addon.API.SetPartyNavigationQuest(123) == false)
			end
			local fallbackCalls = 0
			local function Fallback()
				fallbackCalls = fallbackCalls + 1
				return 0.4, 0.5
			end
			for _, value in ipairs({ secret, inaccessible, false, {}, "invalid", -0.01, 1.01, math.huge, 0 / 0 }) do
				for _, axis in ipairs({ "x", "y" }) do
					local position = { x = 0.4, y = 0.5, GetXY = Fallback }
					position[axis] = value
					waypoint = { uiMapID = 37, position = position }
					UnavailableWaypoint()
				end
			end
			for _, position in ipairs({ { x = 0.4, GetXY = Fallback }, { y = 0.5, GetXY = Fallback } }) do
				waypoint = { uiMapID = 37, position = position }
				UnavailableWaypoint()
			end
			assert(fallbackCalls == 0, "invalid or partial fields must not be replaced by a fallback vector")
			for _, value in ipairs({ secret, inaccessible, false, {}, "invalid", -0.01, 1.01, math.huge, 0 / 0 }) do
				for _, axis in ipairs({ "x", "y" }) do
					waypoint = { uiMapID = 37, position = { GetXY = function()
						if axis == "x" then return value, 0.5 end
						return 0.4, value
					end } }
					UnavailableWaypoint()
				end
			end
			for _, value in ipairs({ false, {}, "invalid", 0, -1, 1.5, 1000001, math.huge, 0 / 0 }) do
				waypoint = { uiMapID = value, position = { x = 0.4, y = 0.5 } }
				UnavailableWaypoint()
			end
			local hostile = setmetatable({}, { __index = function() error("hostile native field") end })
			for _, value in ipairs({ hostile, { uiMapID = 37, position = hostile },
				{ uiMapID = 37, position = {} },
				{ uiMapID = 37, position = { GetXY = function() error("hostile vector getter") end } },
			}) do
				waypoint = value
				UnavailableWaypoint()
			end
			C_Map.GetUserWaypoint = function() error("waypoint temporarily unavailable") end
			UnavailableWaypoint()
			blocked = true
			C_Map.GetUserWaypoint = function() error("restricted read") end
			assert(addon.API.GetPartyNavigationNativeState().mapID == -1 and addon.API.SetPartyNavigationQuest(123) == false)
			blocked = false; C_Map, C_SuperTrack = {}, {}
			p = addon.API.GetPartyNavigationNativeState(); assert(p.questID == -1 and p.mapID == -1)
			C_Map, C_SuperTrack, C_QuestLog, addon.IsRuntimeRestricted = oldMap, oldTrack, oldQuest, oldBlocked
			assert(inaccessibleReads == 0)
		end
		-- Native tracking is read-only: a waypoint is not a quest, even if a
		-- previously tracked quest ID remains cached by the engine.
		do
			local oldTrack, oldBlocked, oldSensitive = C_SuperTrack, addon.IsRuntimeRestricted, addon.IsMapTooltipSensitiveStateActive
			local blocked, active, id, reads = false, true, 12345, 0
			addon.IsRuntimeRestricted = function() return blocked end
			C_SuperTrack = {
				IsSuperTrackingQuest = function() return active end,
				GetSuperTrackedQuestID = function() reads = reads + 1; return id end,
			}
			addon.IsMapTooltipSensitiveStateActive = function() return true end
			assert(addon.API.GetActiveTrackedQuestID() == 12345 and reads == 1)
			for _, value in ipairs({ false, secret, inaccessible }) do
				active = value; assert(addon.API.GetActiveTrackedQuestID() == nil and reads == 1)
			end
			active, blocked = true, true
			assert(addon.API.GetActiveTrackedQuestID() == 12345 and reads == 2)
			blocked = false
			for _, value in ipairs({ 0, -1, 1.5, 1000000001, secret, inaccessible }) do
				id = value; assert(addon.API.GetActiveTrackedQuestID() == nil)
			end
			C_SuperTrack.GetSuperTrackedQuestID = function() error("unavailable") end
			assert(addon.API.GetActiveTrackedQuestID() == nil)
			C_SuperTrack.IsSuperTrackingQuest = function() error("unavailable") end
			assert(addon.API.GetActiveTrackedQuestID() == nil)
			for _, value in ipairs({ {}, secret, inaccessible }) do
				C_SuperTrack = value; assert(addon.API.GetActiveTrackedQuestID() == nil)
			end
			C_SuperTrack = nil; assert(addon.API.GetActiveTrackedQuestID() == nil)
			C_SuperTrack, addon.IsRuntimeRestricted, addon.IsMapTooltipSensitiveStateActive = oldTrack, oldBlocked, oldSensitive
			assert(inaccessibleReads == 0)
		end
		do
			local oldMap, oldVector, oldBlocked = C_Map, CreateVector2D, addon.IsRuntimeRestricted
			local blocked, width, height = false, 4000, 2000
			addon.IsRuntimeRestricted = function() return blocked end
			CreateVector2D = function(x, y) return { x = x, y = y } end
			C_Map = {
				GetMapWorldSize = function(id) assert(id == 37); return width, height end,
				GetWorldPosFromMapPos = function(id, pos)
					assert(id == 37)
					return 0, { GetXY = function() return 1000 - pos.y * 2000, 2000 - pos.x * 4000 end }
				end,
			}
			local w, h = addon:GetLocationPinMapWorldSize(37)
			assert(w == 4000 and h == 2000)
			C_Map.GetMapWorldSize = nil -- Classic capability fallback
			w, h = addon:GetLocationPinMapWorldSize(37)
			assert(w == 4000 and h == 2000)
			blocked = true
			assert(addon:GetLocationPinMapWorldSize(37) == 4000)
			blocked = false
			for _, value in ipairs({ secret, inaccessible, 0, -1, 1.5 }) do
				assert(addon:GetLocationPinMapWorldSize(value) == nil)
			end
			C_Map.GetWorldPosFromMapPos = function() return secret, inaccessible end
			assert(addon:GetLocationPinMapWorldSize(37) == nil)
			C_Map, CreateVector2D, addon.IsRuntimeRestricted = oldMap, oldVector, oldBlocked
		end

		-- Native title/link/tooltip reads are offline fixtures, never UI mutation.
		do
			local keys = { "C_QuestLog", "GetQuestLink", "C_TooltipInfo", "Enum", "SetItemRef",
				"RETRIEVING_DATA", "LOADING", "UNKNOWN", "UNKNOWNOBJECT" }
			local saved = {}
			for _, key in ipairs(keys) do saved[key] = _G[key] end
			local oldBlocked = addon.IsWorkBlocked
			local blocked, calls, loads, linkReads, tooltipReads = false, 0, 0, 0, 0
			local title, link, tooltip = "Localized title", nil, nil
			addon.IsWorkBlocked = function(_, kind) assert(kind == "quest_snapshot_refresh"); return blocked end
			local log = {
				GetTitleForQuestID = function(id) assert(id == 12345); calls = calls + 1; return title end,
				RequestLoadQuestByID = function(id) assert(id == 12345); loads = loads + 1 end,
			}
			C_QuestLog = log
			GetQuestLink = function(id) assert(id == 12345); linkReads = linkReads + 1; return link end
			C_TooltipInfo = { GetHyperlink = function(hyperlink)
				assert(hyperlink == "quest:12345:0" or hyperlink == "quest:12345:20")
				tooltipReads = tooltipReads + 1
				return tooltip
			end }
			Enum = { TooltipDataType = { Quest = 23 }, TooltipDataLineType = { None = 0, QuestTitle = 17, QuestObjective = 8 } }
			RETRIEVING_DATA, LOADING, UNKNOWN, UNKNOWNOBJECT = "Retrieving data", "Loading...", "Unknown", "Unknown object"
			SetItemRef = function() error("title lookup must not mutate native tooltip UI") end
			assert(addon.API.GetLocalizedQuestTitle(12345) == title and calls == 1)
			assert(linkReads == 0 and tooltipReads == 0, "resolved title must not invoke fallbacks")
			assert(addon.API.RequestLocalizedQuestTitle(12345) == true and loads == 1)
			blocked = true
			assert(addon.API.GetLocalizedQuestTitle(12345) == nil and calls == 1)
			assert(addon.API.RequestLocalizedQuestTitle(12345) == false and loads == 1)
			assert(linkReads == 0 and tooltipReads == 0)
			blocked = false
			for _, value in ipairs({ secret, inaccessible, {}, 0, -1, 1.5, 1000000001, math.huge, "bad" }) do
				assert(addon.API.GetLocalizedQuestTitle(value) == nil)
				assert(addon.API.RequestLocalizedQuestTitle(value) == false)
			end
			assert(addon.API.GetLocalizedQuestTitle(nil) == nil and addon.API.RequestLocalizedQuestTitle(nil) == false)
			assert(calls == 1 and loads == 1 and linkReads == 0 and tooltipReads == 0, "invalid IDs must not query native caches")
			local before = inaccessibleReads
			for _, value in ipairs({ secret, inaccessible, {}, 123, "", "  ", string.rep("x", 513), "Title\nprose",
				"|Hquest:54321:0|h[Other]|h", "Quest 12345", RETRIEVING_DATA, LOADING, UNKNOWN }) do
				title = value
				assert(addon.API.GetLocalizedQuestTitle(12345) == nil)
			end
			title, link = nil, "|cffffff00|Hquest:12345:20|h[The Binding]|h|r"
			local earlier = tooltipReads
			assert(addon.API.GetLocalizedQuestTitle("12345") == "The Binding" and tooltipReads == earlier)
			C_QuestLog = nil
			assert(addon.API.GetLocalizedQuestTitle(12345) == "The Binding", "native link must work without the quest-title namespace")
			assert(addon.API.RequestLocalizedQuestTitle(12345) == false)
			link = nil
			tooltip = { type = 23, id = 12345, lines = { { type = 0, leftText = "|cffffff00The Binding|r" },
				{ type = 0, leftText = "Long objective description that is not a title." } } }
			local header = tooltip.lines[1]
			assert(addon.API.GetLocalizedQuestTitle(12345) == "The Binding")
			assert(header.leftText == "|cffffff00The Binding|r" and header.type == 0,
				"native tooltip data must remain untouched")
			header.type = 17
			assert(addon.API.GetLocalizedQuestTitle(12345) == "The Binding")
			for _, value in ipairs({ secret, inaccessible, "|Hquest:54321:20|h[Wrong quest]|h", "raw text",
				"|Hitem:12345:0|h[Item title]|h", "prefix |Hquest:12345:20|h[Other title]|h",
				"|Hquest:12345:--20|h[Invalid native fields]|h",
				"|Hquest:12345:20|h[Loading...]|h", string.rep("x", 1025) }) do
				link = value
				assert(addon.API.GetLocalizedQuestTitle(12345) == "The Binding", "invalid link must fall through to local tooltip")
			end
			GetQuestLink = function() error("not cached") end
			C_QuestLog = { GetTitleForQuestID = function() error("not cached") end }
			assert(addon.API.GetLocalizedQuestTitle(12345) == "The Binding", "getter failures must not block tooltip fallback")
			for _, value in ipairs({ secret, inaccessible }) do
				C_QuestLog = value
				assert(addon.API.GetLocalizedQuestTitle(12345) == "The Binding")
				assert(addon.API.RequestLocalizedQuestTitle(12345) == false)
			end
			C_QuestLog, GetQuestLink = nil, nil
			local valid = tooltip
			for _, value in ipairs({ secret, inaccessible, {}, { type = 23, id = 54321, lines = valid.lines },
				{ type = secret, id = 12345, lines = valid.lines }, { type = 23, id = secret, lines = valid.lines },
				{ type = 0, id = 12345, lines = valid.lines }, { type = 23, id = 12345, lines = inaccessible },
				{ type = 23, id = 12345, lines = { inaccessible } },
				{ type = 23, id = 12345, lines = { { type = 8, leftText = "Objective prose" }, valid.lines[1] } },
				{ type = 23, id = 12345, lines = { { type = 0, leftText = LOADING }, valid.lines[1] } },
				{ type = 23, id = 12345, lines = { { type = secret, leftText = "Secret type" } } },
				{ type = 23, id = 12345, lines = { { type = 17, leftText = secret } } },
				{ type = 23, id = 12345, lines = { { type = 17, leftText = string.rep("x", 513) } } },
				{ type = 23, id = 12345, lines = { { type = 17, leftText = "", rightText = "Not the title" } } } }) do
				tooltip = value
				assert(addon.API.GetLocalizedQuestTitle(12345) == nil, "invalid header must not become a local title")
			end
			assert(inaccessibleReads == before, "inaccessible title values must never be inspected")
			C_TooltipInfo = { GetHyperlink = function() error("tooltip unavailable") end }
			assert(addon.API.GetLocalizedQuestTitle(12345) == nil)
			for _, value in ipairs({ secret, inaccessible, {}, { GetHyperlink = secret } }) do
				C_TooltipInfo = value
				assert(addon.API.GetLocalizedQuestTitle(12345) == nil)
			end
			for _, key in ipairs(keys) do _G[key] = saved[key] end
			addon.IsWorkBlocked = oldBlocked
		end
		-- Exercise the actual native own-bubble membership adapter here; live
		-- policy tests replace only their private addon API table.
		do
			local oldGroup, oldRaid, oldCategory = IsInGroup, IsInRaid, LE_PARTY_CATEGORY_INSTANCE
			local grouped, raid, instance = false, false, false
			-- Preserve false instance results independently of ordinary groups.
			local function NativeGroup(category)
				if category == 2 then return instance end
				return grouped
			end
			local function NativeRaid() return raid end
			IsInGroup, IsInRaid, LE_PARTY_CATEGORY_INSTANCE = NativeGroup, NativeRaid, 2
			for _, case in ipairs({
				{ false, false, false, false },
				{ true, false, false, true },
				{ false, true, false, true },
				{ false, false, true, true },
				{ true, true, true, true },
			}) do
				grouped, raid, instance = case[1], case[2], case[3]
				assert(addon.API.IsInAnyGroup() == case[4], "native own-bubble group category mismatch")
			end
			grouped, raid, instance = false, false, false
			local before = inaccessibleReads
			for _, value in ipairs({ secret, inaccessible, "false", 0 }) do
				grouped = value; assert(addon.API.IsInAnyGroup() == nil); grouped = false
				raid = value; assert(addon.API.IsInAnyGroup() == nil); raid = false
				instance = value; assert(addon.API.IsInAnyGroup() == nil); instance = false
			end
			grouped = nil; assert(addon.API.IsInAnyGroup() == nil); grouped = false
			raid = nil; assert(addon.API.IsInAnyGroup() == nil); raid = false
			instance = nil; assert(addon.API.IsInAnyGroup() == nil); instance = false
			for _, query in ipairs({ secret, inaccessible, function() error("native membership unavailable") end }) do
				IsInGroup = query; assert(addon.API.IsInAnyGroup() == nil); IsInGroup = NativeGroup
				IsInRaid = query; assert(addon.API.IsInAnyGroup() == nil); IsInRaid = NativeRaid
			end
			IsInGroup = nil; assert(addon.API.IsInAnyGroup() == nil); IsInGroup = NativeGroup
			IsInRaid = nil; assert(addon.API.IsInAnyGroup() == nil); IsInRaid = NativeRaid
			LE_PARTY_CATEGORY_INSTANCE = nil
			assert(addon.API.IsInAnyGroup() == false, "an absent category must preserve known native solo state")
			grouped = true; assert(addon.API.IsInAnyGroup() == true); grouped = false
			raid = true; assert(addon.API.IsInAnyGroup() == true); raid = false
			for _, value in ipairs({ secret, inaccessible, "2" }) do
				LE_PARTY_CATEGORY_INSTANCE = value
				assert(addon.API.IsInAnyGroup() == nil, "unreadable categories must not imply solo")
			end
			assert(inaccessibleReads == before, "native group data must never inspect inaccessible values")
			IsInGroup, IsInRaid, LE_PARTY_CATEGORY_INSTANCE = oldGroup, oldRaid, oldCategory
		end
		-- Native party contracts are simulated offline only. Nil InviteUnit return
		-- means invocation, not confirmed delivery; inaccessible data fails closed.
		do
			local oldCategory = LE_PARTY_CATEGORY_INSTANCE
			LE_PARTY_CATEGORY_INSTANCE = 2
			local oldParty, oldFriends = C_PartyInfo, C_FriendList
			local oldGroup, oldRaid, oldCount = IsInGroup, IsInRaid, GetNumGroupMembers
			local oldLeader = UnitIsGroupLeader
			local oldRestricted = addon.IsRuntimeRestricted
			local blocked, grouped, raid, instance, count, permitted = false, true, false, false, 2, true
			local calls, invited, friendInfo, result = 0, nil, nil, nil
			addon.IsRuntimeRestricted = function() return blocked end
			IsInGroup = function(category) if category == LE_PARTY_CATEGORY_INSTANCE then return instance end; return grouped end
			IsInRaid = function() return raid end
			GetNumGroupMembers = function() return count end
			C_PartyInfo = {
				CanInvite = function() return permitted end,
				InviteUnit = function(name) calls, invited = calls + 1, name; return result end,
			}
			C_FriendList = { GetFriendInfo = function() return friendInfo end }
			local g, allowed, _, relay = addon.API.GetPartyJoinInfo()
			assert(g == true and allowed == true and relay == true)
			UnitIsGroupLeader = function(unit) return unit == "player" end
			assert(addon.API.GetPartyVisualLeaderUnit() == "player")
			UnitIsGroupLeader = function(unit) return unit == "party3" end
			assert(addon.API.GetPartyVisualLeaderUnit() == "party3")
			raid = true; UnitIsGroupLeader = function(unit) return unit == "raid40" end
			assert(addon.API.GetPartyVisualLeaderUnit() == "raid40")
			blocked = true; assert(addon.API.GetPartyVisualLeaderUnit() == "raid40"); blocked = false
			for _, value in ipairs({ secret, inaccessible }) do
				UnitIsGroupLeader = value; assert(addon.API.GetPartyVisualLeaderUnit() == nil)
				UnitIsGroupLeader = function() return value end; assert(addon.API.GetPartyVisualLeaderUnit() == nil)
				IsInRaid = function() return value end; assert(addon.API.GetPartyVisualLeaderUnit() == nil)
			end
			IsInRaid = function() return raid end
			UnitIsGroupLeader = function() error("unavailable") end; assert(addon.API.GetPartyVisualLeaderUnit() == nil)
			raid = false
			local leaderCalls = 0
			UnitIsGroupLeader = function(unit) leaderCalls = leaderCalls + 1; return unit == "party2" end
			assert(addon.API.GetPartyJoinLeaderUnit() == "party2" and leaderCalls == 2)
			blocked = true; assert(addon.API.GetPartyJoinLeaderUnit() == "party2" and leaderCalls == 4); blocked = false
			for _, value in ipairs({ secret, inaccessible }) do
				UnitIsGroupLeader = value; assert(addon.API.GetPartyJoinLeaderUnit() == nil)
				UnitIsGroupLeader = function() return value end; assert(addon.API.GetPartyJoinLeaderUnit() == nil)
			end
			UnitIsGroupLeader = function() error("unavailable") end; assert(addon.API.GetPartyJoinLeaderUnit() == nil)
			UnitIsGroupLeader = function() return false end; assert(addon.API.GetPartyJoinLeaderUnit() == nil)
			for _, case in ipairs({ "full", "raid", "instance", "solo" }) do
				count = case == "full" and 5 or 2
				raid, instance, grouped = case == "raid", case == "instance", case ~= "solo"
				local _, _, _, mayRelay = addon.API.GetPartyJoinInfo(); assert(mayRelay == false)
			end
			count, raid, instance, grouped = 2, false, false, true
			count = 5; g, allowed = addon.API.GetPartyJoinInfo(); assert(allowed == false)
			count, raid = 2, true; g, allowed = addon.API.GetPartyJoinInfo(); assert(allowed == false)
			raid, instance = false, true; g, allowed = addon.API.GetPartyJoinInfo(); assert(allowed == false)
			instance, permitted = false, secret; g, allowed = addon.API.GetPartyJoinInfo(); assert(allowed == false)
			count = secret; assert(addon.API.GetPartyJoinInfo() == nil)
			assert(addon.API.InviteUnit("Friend-Realm") == true and calls == 1 and invited == "Friend-Realm")
			blocked = true; assert(addon.API.InviteUnit("Friend-Realm") == false and calls == 1); blocked = false
			for _, value in ipairs({ false, secret, inaccessible }) do result = value; assert(addon.API.InviteUnit("Friend-Realm") == false) end
			friendInfo = { name = "Friend-Realm" }; assert(addon.API.IsPartyJoinFriend("Friend-Realm") == true)
			friendInfo = { name = "Friend-OtherRealm" }; assert(addon.API.IsPartyJoinFriend("Friend-Realm") == false)
			local before = inaccessibleReads
			for _, value in ipairs({ secret, inaccessible }) do
				friendInfo = value; assert(addon.API.IsPartyJoinFriend("Friend-Realm") == false)
				friendInfo = { name = value }; assert(addon.API.IsPartyJoinFriend("Friend-Realm") == false)
				C_PartyInfo, C_FriendList = value, value
				assert(addon.API.InviteUnit("Friend-Realm") == false and addon.API.IsPartyJoinFriend("Friend-Realm") == false)
			end
			assert(inaccessibleReads == before)
			C_PartyInfo, C_FriendList = oldParty, oldFriends
			IsInGroup, IsInRaid, GetNumGroupMembers = oldGroup, oldRaid, oldCount
			UnitIsGroupLeader = oldLeader
			addon.IsRuntimeRestricted = oldRestricted
			LE_PARTY_CATEGORY_INSTANCE = oldCategory
		end
		local originalChat, originalLegacyChat = C_ChatInfo, SendChatMessage
		local calls = {}
		local function send(text, channel) calls[#calls + 1] = {text, channel} end
		C_ChatInfo = { SendChatMessage = send }
		SendChatMessage = function() error("modern API should win") end
		assert(addon.API.SendPartyChatMessage("hello", "PARTY"))
		assert(calls[1][1] == "hello" and calls[1][2] == "PARTY")
		assert(not addon.API.SendPartyChatMessage("hello", "RAID") and #calls == 1)
		C_ChatInfo, SendChatMessage = {}, send
		assert(addon.API.SendPartyChatMessage("hello", "INSTANCE_CHAT"))
		assert(calls[2][2] == "INSTANCE_CHAT")
		SendChatMessage = function() error("blocked") end
		assert(not addon.API.SendPartyChatMessage("hello", "PARTY"))
		SendChatMessage = nil
		assert(not addon.API.SendPartyChatMessage("hello", "PARTY"))
		C_ChatInfo, SendChatMessage = originalChat, originalLegacyChat
		-- Native contracts stay offline; the live suite uses private adapters.
		do
			local oldChat, oldList, oldRoster = C_ChatInfo, GetChannelList, GetChannelRosterInfo
			C_ChatInfo = {}
			GetChannelList = function() return 1, "General", false, 2, "QuestTogether", false end
			local channels = addon.API.GetChatChannelList()
			assert(#channels == 6 and channels[2] == "General" and channels[5] == "QuestTogether")
			-- A directory row supplies only a candidate name. Preserve native
			-- regional surnames; authentication happens after the handshake.
			local candidate = client == "forever" and "Friend Surname" or "Friend-Realm"
			C_ChatInfo.GetChannelRosterInfo = function(index, member)
				assert(index == 4 and member == 2)
				return candidate
			end
			GetChannelRosterInfo = function() error("modern roster API should win") end
			assert(addon.API.GetChannelRosterInfo(4, 2) == candidate)
			GetChannelRosterInfo = C_ChatInfo.GetChannelRosterInfo
			C_ChatInfo = {}
			assert(addon.API.GetChannelRosterInfo(4, 2) == candidate)
			for _, unavailable in ipairs({ secret, inaccessible }) do
				GetChannelRosterInfo = function() return unavailable end
				assert(addon.API.GetChannelRosterInfo(4, 2) == nil)
			end
			GetChannelRosterInfo = function() error("unavailable roster") end
			assert(addon.API.GetChannelRosterInfo(4, 2) == nil)
			GetChannelList, GetChannelRosterInfo = nil, nil
			assert(addon.API.GetChatChannelList() == nil)
			assert(addon.API.GetChannelRosterInfo(4, 2) == nil)
			C_ChatInfo, GetChannelList, GetChannelRosterInfo = oldChat, oldList, oldRoster

			local calls, echoes = 0, 0
			local fixture = setmetatable({ isEnabled = true, API = {
				GetTime = function() return 10 end,
				SendAddonMessage = function() error("directory channels must not carry payloads") end,
			}, IsRuntimeRestrictionTypeActive = function() return false end,
				GetPlayerFullName = function() return candidate end,
				Emit = function(_, operation, record, routes)
					assert(operation == "QTCHAT" and record.text == "hello")
					assert(#routes == 1 and routes[1].distribution == "MESH" and routes[1].scope == "global")
					calls = calls + 1
					return true
				end,
				HandleQTMeshChat = function(_, record, sender, context)
					assert(record.text == "hello" and sender == candidate and context.localEcho)
					echoes = echoes + 1
				end,
			}, { __index = addon })
			assert(fixture:SendQTChannelChat("hello") and calls == 1 and echoes == 1)
			fixture:InitializeTransport()
			local sent, reason = fixture:SendTransportNow("payload", {}, { distribution = "CHANNEL", channelID = 2 })
			assert(not sent and reason == "invalid")
			local queued
			queued, reason = fixture:QueueTransportWire("payload", {}, { distribution = "CHANNEL", channelID = 2 })
			assert(not queued and reason == "invalid")
		end


		-- Native channel sorting must carry the whole chat type record and bind
		-- remembered destinations by identity before any channel number changes.
		-- These contracts model secure dispatch, not the engine's taint tracking.
		do
			local keys = { "C_ChatInfo", "C_AddOns", "LoadAddOn", "GetChannelList", "GetChannelName", "GetChatTypeIndex", "ChatTypeInfo", "CHAT_FRAMES",
				"NUM_CHAT_WINDOWS", "ChatFrame1", "ChatFrame12", "ChatFrame15", "ChatFrame1EditBox", "ChatFrame12EditBox",
				"ChatConfigChannelSettings_SwapChannelsByIndex", "securecallfunction", "issecurevariable",
				"ChannelFrame", "ChatConfigFrame", "ChatConfigChannelSettingsLeft", "ColorPickerFrame",
				"ACTIVE_CHAT_EDIT_BOX", "InCombatLockdown", "GetCurrentKeyBoardFocus" }
			local saved = {}
			for _, key in ipairs(keys) do saved[key] = _G[key] end
			local oldBlocked, oldRestricted, oldRestriction = addon.IsWorkBlocked, addon.IsRuntimeRestricted,
				addon.IsRuntimeRestrictionTypeActive
			local oldEnabled, oldRunning, oldLoggingOut = addon.isEnabled, addon.isRunningTests, addon.isLoggingOut
			local ok, err = pcall(function()
				local state, boxes, records, active
				local function Reset()
					state = { channels = { "QuestTogether", "General", "Trade" }, swaps = 0, helperCalls = 0, nativeCalls = 0, loadCalls = 0 }
					LoadAddOn = nil
					addon.isEnabled, addon.isRunningTests, addon.isLoggingOut = true, nil, nil
					records = {
						{ r = 1, g = 1, b = 1, id = 31, sticky = 0, flashTab = false },
						{ r = 0.2, g = 0.4, b = 1, id = 32, sticky = 1, flashTab = true },
						{ r = 1, g = 0.5, b = 0.2, id = 33, sticky = 1, colorNameByClass = true },
					}
					ChatTypeInfo = { CHANNEL1 = records[1], CHANNEL2 = records[2], CHANNEL3 = records[3] }
					GetChatTypeIndex = function(key) return tonumber(key:match("^CHANNEL(%d+)$")) + 30 end
					GetChannelName = function(target)
						if state.failNumericLookup and type(target) == "number" then return 0, nil end
						for id, name in pairs(state.channels) do
							local canonical = state.canonicalNames and state.canonicalNames[name] or name
							if state.failCanonicalLookup and target == canonical and canonical ~= name then return 0, nil end
							if state.inconsistentNumericName and target == id then return id, "Different identity" end
							if target == id or target == name or target == canonical then return id, canonical end
						end
						return 0, nil
					end
					GetChannelList = function()
						local result = {}
						for id = 1, 12 do
							if state.channels[id] then
								result[#result + 1], result[#result + 2], result[#result + 3] = id, state.channels[id], false
							end
						end
						return (table.unpack or unpack)(result)
					end
					boxes = {}
					for index, target in ipairs({ 2, 1, 3 }) do
						local box = { target = target, text = "", focused = false, shown = false,
							chatType = "CHANNEL", stickyType = "CHANNEL", writes = 0 }
						function box:IsForbidden() return self.forbidden == true end
						function box:IsProtected() return self.protected == true end
						function box:IsShown() return self.shown end
						function box:IsVisible()
							if self.visible ~= nil then return self.visible end
							return self.shown
						end
						function box:HasFocus() return self.focused end
						function box:GetText()
							assert(active == self.GetText, "draft checks must use the trusted native getter")
							self.textReads = (self.textReads or 0) + 1
							return self.text
						end
						function box:GetNumLetters() return self.lengthOverride or #self.text end
						function box:GetAttribute(key)
							if key == "channelTarget" and self.hideTargetAfterSwap and state.swaps > 0 then return inaccessible end
							if key == "channelTarget" then return self.target end
							if key == "chatType" then return self.chatType end
							if key == "stickyType" then return self.stickyType end
						end
						function box:GetChannelTarget() return GetChannelName(self.target) end
						function box:SetChannelTarget(value)
							assert(active == self.SetChannelTarget, "dispatch the native setter, never an addon closure")
							if self.reject then error("target unavailable") end
							self.writes = self.writes + 1
							self.target = self.normalize and GetChannelName(value) or value
						end
						function box:UpdateHeader() self.target = GetChannelName(self.target) end
						boxes[index] = box
					end
					-- Temporary chat windows live beyond NUM_CHAT_WINDOWS but still
					-- own a destination that must survive a reorder.
					CHAT_FRAMES, NUM_CHAT_WINDOWS = { "ChatFrame1", "ChatFrame12", "ChatFrame15" }, 1
					ChatFrame1, ChatFrame12, ChatFrame15 = { editBox = boxes[1] }, { editBox = boxes[2] }, { editBox = boxes[3] }
					ChatFrame1EditBox, ChatFrame12EditBox = boxes[1], boxes[2]
					ChannelFrame, ColorPickerFrame, ACTIVE_CHAT_EDIT_BOX = nil, nil, nil
					ChatConfigFrame = { IsShown = function() return false end }
					ChatConfigChannelSettingsLeft = { IsShown = function() return false end }
					GetCurrentKeyBoardFocus = function()
						for _, box in ipairs(boxes) do if box.focused then return box end end
					end
					InCombatLockdown = function() return state.blocked == true end
					addon.IsWorkBlocked = function() return state.blocked == true end
					addon.IsRuntimeRestricted = function() return state.blocked == true end
					addon.IsRuntimeRestrictionTypeActive = function() return state.blocked == true end
					issecurevariable = function(owner, key)
						if state.tainted then return false end
						if state.taintKind and (not state.taintAfter or state.helperCalls > 0) then
							if state.taintKind == "slot" and owner == ChatTypeInfo and key == "CHANNEL1" then return false end
							if state.taintKind == "field" and owner == records[2] and key == "r" then return false end
						end
						return true
					end
					C_ChatInfo = { SwapChatChannelsByChannelIndex = function(first, second)
						assert(active == ChatConfigChannelSettings_SwapChannelsByIndex
							or (state.allowPartialCompletion and active == C_ChatInfo.SwapChatChannelsByChannelIndex
								and state.helperCalls == 1 and state.swaps == 0
								and ChatTypeInfo["CHANNEL" .. first] == records[second]
								and ChatTypeInfo["CHANNEL" .. second] == records[first]),
							"raw C swaps may only complete the verified missing half of a prior native helper")
						state.nativeCalls = state.nativeCalls + 1
						if state.reentrantRecovery then
							local done, reason, stage = addon.API.CheckChatChannelOrderRecovery()
							assert(done == false and reason == "pending" and stage == "recovery_pending")
							state.reentrantChecks = (state.reentrantChecks or 0) + 1
						end
						assert(type(boxes[1].target) == "string" and type(boxes[2].target) == "string",
							"pin every affected destination before native mutation")
						if state.failure == "before" then error("native swap refused") end
						state.swaps = state.swaps + 1
						state.channels[first], state.channels[second] = state.channels[second], state.channels[first]
						if state.normalizeMetadataIDs then
							ChatTypeInfo["CHANNEL" .. first].id, ChatTypeInfo["CHANNEL" .. second].id = first + 30, second + 30
						end
						if state.corruptMetadata then records[1].sticky = 42 end
						if state.unreadableAfterSwap then state.failNumericLookup = true end
						if state.refreshHeaders then
							for _, box in ipairs(boxes) do box:UpdateHeader() end
						end
						if state.failure == "after" then error("UI refresh failed") end
					end }
					ChatConfigChannelSettings_SwapChannelsByIndex = function(first, second)
						assert(active == ChatConfigChannelSettings_SwapChannelsByIndex,
							"the Blizzard helper must enter through securecallfunction")
						state.helperCalls = state.helperCalls + 1
						if state.reentrantRecovery then
							local done, reason = addon.API.CheckChatChannelOrderRecovery()
							assert(done == false and reason == "pending")
							state.reentrantChecks = (state.reentrantChecks or 0) + 1
						end
						if state.failure == "no-op" then return end
						if state.failure == "unreadable-no-op" then state.failNumericLookup = true; return end
						ChatTypeInfo["CHANNEL" .. first], ChatTypeInfo["CHANNEL" .. second] =
							ChatTypeInfo["CHANNEL" .. second], ChatTypeInfo["CHANNEL" .. first]
						C_ChatInfo.SwapChatChannelsByChannelIndex(first, second)
					end
					local nativeSwapHelper = ChatConfigChannelSettings_SwapChannelsByIndex
					C_AddOns = { LoadAddOn = function(name)
						assert(active == C_AddOns.LoadAddOn and name == "Blizzard_ChatFrame",
							"load the native chat UI only through its trusted native entry point")
						state.loadCalls = state.loadCalls + 1
						if state.loadNativeHelper then
							ChatConfigChannelSettings_SwapChannelsByIndex = nativeSwapHelper
							return true
						end
						return false, "MISSING"
					end }
					securecallfunction = function(fn, ...)
						local previous = active
						active = fn
						local function Pack(...) return { n = select("#", ...), ... } end
						local result = Pack(pcall(fn, ...))
						active = previous
						-- The native dispatcher can absorb errors. The adapter must
						-- validate outcomes instead of trusting the dispatch return.
						if result[1] then return (table.unpack or unpack)(result, 2, result.n) end
					end
				end
				Reset()
				state.reentrantRecovery = true
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true)
				assert(state.channels[1] == "General" and state.channels[2] == "QuestTogether")
				assert(ChatTypeInfo.CHANNEL1 == records[2] and ChatTypeInfo.CHANNEL2 == records[1],
					"full record identity, not just RGB, must follow each channel")
				assert(GetChannelName(boxes[1].target) == 1 and GetChannelName(boxes[2].target) == 2)
				assert(state.swaps == 1 and state.helperCalls == 1)
				assert(state.reentrantChecks == 2 and state.nativeCalls == 1,
					"reentrant callbacks during the native helper must not dispatch a nested swap")

				assert(not boxes[1].textReads and not boxes[2].textReads and not boxes[3].textReads,
					"empty edit boxes must not require draft contents")
				assert(state.channels[3] == "Trade" and ChatTypeInfo.CHANNEL3 == records[3]
					and boxes[3].target == 3 and boxes[3].writes == 0,
					"unrelated channels and remembered destinations must remain untouched")
				boxes[1]:UpdateHeader(); boxes[2]:UpdateHeader()
				assert(boxes[1].target == 1 and boxes[2].target == 2,
					"later native header normalization must retain the same channels")
				Reset()
				ChatFrame15.editBox = nil
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true,
					"an output-only chat window has no edit destination to preserve")
				assert(boxes[3].writes == 0 and ChatTypeInfo.CHANNEL3 == records[3])
				Reset()
				ChatFrame12.editBox = nil
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true)
				assert(boxes[2].writes == 1 and GetChannelName(boxes[2].target) == 2,
					"a missing frame association must still preserve its native named editbox destination")
				for _, invalidBox in ipairs({ false, 1, secret, inaccessible }) do
					Reset()
					ChatFrame15.editBox = invalidBox
					local before = inaccessibleReads
					assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
					assert(state.swaps == 0 and inaccessibleReads == before,
						"a nonnil unreadable or invalid editbox must not be treated as an output-only window")
				end
				Reset()
				state.normalizeMetadataIDs = true
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true,
					"native refresh may normalize per-slot message type IDs using the engine's verified index")
				assert(ChatTypeInfo.CHANNEL1 == records[2] and records[2].id == 31 and records[2].sticky == 1
					and records[2].flashTab == true and records[2].r == 0.2
					and ChatTypeInfo.CHANNEL2 == records[1] and records[1].id == 32 and records[1].sticky == 0,
					"ID normalization must preserve full per-channel record identity and every other preference")
				Reset()
				state.corruptMetadata = true
				local metadataAccepted, metadataReason = addon.API.SwapChatChannelsPreservingState("QuestTogether", "General")
				assert(metadataAccepted == false and metadataReason == "inconsistent" and state.swaps == 1)
				local metadataRecovered, metadataRecoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(metadataRecovered == false and metadataRecoveryReason == "inconsistent" and state.nativeCalls == 1,
					"a changed sticky setting must remain quarantined rather than being excused as an ID refresh")
				records[1].sticky = 0
				metadataRecovered, metadataRecoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(metadataRecovered == true and metadataRecoveryReason == "swapped" and state.nativeCalls == 1)
				Reset()
				state.unreadableAfterSwap = true
				local unreadableAccepted, unreadableReason = addon.API.SwapChatChannelsPreservingState("QuestTogether", "General")
				assert(unreadableAccepted == false and unreadableReason == "pending" and state.swaps == 1)
				local unreadableRecovered, unreadableRecoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(unreadableRecovered == false and unreadableRecoveryReason == "pending" and state.nativeCalls == 1)
				state.failNumericLookup = false
				unreadableRecovered, unreadableRecoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(unreadableRecovered == true and unreadableRecoveryReason == "swapped" and state.nativeCalls == 1,
					"transient channel lookup failures must recover without replaying a completed native swap")
				Reset()
				boxes[2].hideTargetAfterSwap = true
				local targetAccepted, targetReason = addon.API.SwapChatChannelsPreservingState("QuestTogether", "General")
				assert(targetAccepted == false and targetReason == "pending" and state.swaps == 1)
				boxes[2].hideTargetAfterSwap = false
				local targetRecovered, targetRecoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(targetRecovered == true and targetRecoveryReason == "swapped" and state.nativeCalls == 1,
					"transient destination unreadability must settle through revalidation")

				Reset()
				boxes[1].shown, state.refreshHeaders = true, true
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true,
					"idle visible IM editboxes may refresh their headers after the native swap")
				assert(boxes[1].target == 1 and boxes[2].target == 2)
				Reset()
				ACTIVE_CHAT_EDIT_BOX = boxes[2]
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true,
					"a stale active-box pointer without focused input must not block sorting forever")
				assert(ACTIVE_CHAT_EDIT_BOX == boxes[2] and not boxes[2].focused and boxes[2].text == "")
				Reset()
				CHAT_FRAMES[3], ACTIVE_CHAT_EDIT_BOX, boxes[3].target = nil, boxes[3], 2
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true)
				assert(GetChannelName(boxes[3].target) == 1 and boxes[3].writes == 1,
					"an unregistered stale active editbox still needs its affected destination preserved")
				Reset()
				ACTIVE_CHAT_EDIT_BOX, boxes[3].focused = boxes[3], true
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
				assert(state.swaps == 0 and not boxes[3].textReads,
					"focused unrelated chat input must defer before reading or changing destinations")
				Reset()
				boxes[2].text = "unfinished message"
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true,
					"hidden plain-text drafts can keep their verified channel identity")
				assert(boxes[2].text == "unfinished message" and boxes[2].textReads > 0
					and GetChannelName(boxes[2].target) == 2)
				boxes[2]:UpdateHeader()
				assert(boxes[2].target == 2 and boxes[2].text == "unfinished message")
				Reset()
				boxes[3].text = "saved trade message"
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true)
				assert(boxes[3].text == "saved trade message" and boxes[3].target == 3 and boxes[3].writes == 0,
					"an unrelated hidden plain-text draft must retain both its contents and destination")
				Reset()
				boxes[2].shown, boxes[2].visible, boxes[2].text = true, false, "hidden by parent"
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true,
					"effective visibility decides whether a retained draft is on screen")
				Reset()
				boxes[2].shown, boxes[2].text = true, "on screen"
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
				assert(not boxes[2].textReads and state.swaps == 0 and boxes[2].text == "on screen",
					"visible drafts must defer without inspecting their contents")
				for _, draft in ipairs({ "/2", " \t/1", "/say hello", string.rep("x", 4097), secret, inaccessible }) do
					Reset()
					boxes[2].text, boxes[2].lengthOverride = draft, 4
					local before = inaccessibleReads
					assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false,
						"hidden command drafts and unreadable text must remain deferred")
					assert(state.swaps == 0 and boxes[2].target == 1 and boxes[2].text == draft
						and inaccessibleReads == before)
				end
				for _, getter in ipairs({ false, secret, inaccessible }) do
					Reset()
					boxes[2].text, boxes[2].GetText = "retained message", getter or nil
					local before = inaccessibleReads
					assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
					assert(state.swaps == 0 and inaccessibleReads == before,
						"unavailable native text reads cannot establish a hidden draft is safe")
				end

				for alias, canonical in pairs({ General = "General - Ironforge", LocalDefense = "LocalDefense - Ironforge",
					Services = "Trade (Services) - English 43", TradeLocal = "Trade (Local) - Ironforge" }) do
					Reset()
					state.channels[2], state.canonicalNames = alias, { [alias] = canonical }
					assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", alias) == true,
						"native channel aliases must preserve canonical identity: " .. alias)
					assert(state.channels[1] == alias and state.channels[2] == "QuestTogether")
					assert(boxes[1].target == canonical and boxes[2].target == "QuestTogether")
					assert(GetChannelName(boxes[1].target) == 1 and GetChannelName(boxes[2].target) == 2)
					assert(ChatTypeInfo.CHANNEL1 == records[2] and ChatTypeInfo.CHANNEL2 == records[1])
				end
				Reset()
				state.canonicalNames, state.failCanonicalLookup = { General = "General - Ironforge" }, true
				local resolved, resolutionReason, resolutionStage = addon.API.SwapChatChannelsPreservingState("QuestTogether", "General")
				assert(resolved == true, "an exact alias and numeric identity can bind a channel when its display name cannot")
				assert(boxes[1].target == "General" and GetChannelName(boxes[1].target) == 1)
				boxes[1]:UpdateHeader()
				assert(boxes[1].target == 1 and ChatTypeInfo.CHANNEL1 == records[2])
				Reset()
				state.canonicalNames, state.inconsistentNumericName = { General = "General - Ironforge" }, true
				resolved, resolutionReason, resolutionStage = addon.API.SwapChatChannelsPreservingState("QuestTogether", "General")
				assert(resolved == false and resolutionReason == "invalid" and resolutionStage == "channel_identity")
				assert(state.helperCalls == 0 and state.swaps == 0 and boxes[1].target == 2,
					"contradictory numeric identity must stop before destination changes")

				for _, kind in ipairs({ "focus", "draft", "blocked", "channel-ui", "settings-ui", "reject", "normalize", "tainted" }) do
					Reset()
					if kind == "focus" then boxes[2].focused = true
					elseif kind == "draft" then boxes[2].text = "/2 unfinished message"
					elseif kind == "blocked" then state.blocked = true
					elseif kind == "channel-ui" then ChannelFrame = { IsShown = function() return true end }
					elseif kind == "settings-ui" then ChatConfigFrame = { IsShown = function() return true end }
					elseif kind == "reject" then boxes[2].reject = true
					elseif kind == "normalize" then boxes[2].normalize = true
					elseif kind == "tainted" then state.tainted = true end
					local swapped, _, stage = addon.API.SwapChatChannelsPreservingState("QuestTogether", "General")
					assert(swapped == false, kind)
					local expectedStage = ({ focus = "chat_edit_box_state", draft = "chat_edit_box_state",
						blocked = "restrictions", ["channel-ui"] = "channel_configuration",
						["settings-ui"] = "channel_configuration", reject = "destination_preparation",
						normalize = "destination_preparation", tainted = "secure_dispatch" })[kind]
					assert(stage == expectedStage, "channel ordering must identify its blocked stage: " .. kind)
					assert(state.helperCalls == 0 and state.swaps == 0, kind .. " must defer before any swap")
					assert(GetChannelName(boxes[1].target) == 2 and GetChannelName(boxes[2].target) == 1)
					boxes[2].focused, boxes[2].text, boxes[2].reject, boxes[2].normalize = false, "", false, false
					state.blocked, state.tainted, ChannelFrame = false, false, nil
					ChatConfigFrame = { IsShown = function() return false end }
					assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true,
						kind .. " must recover after the transient blocker ends")
				end
				for _, value in ipairs({ false, secret, inaccessible }) do
					Reset()
					ChatConfigChannelSettings_SwapChannelsByIndex = value or nil
					assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
					assert(state.swaps == 0, "missing helper cannot fall back to raw channel swaps")
					assert(state.loadCalls == (value == false and 1 or 0),
						"only a genuinely absent helper may trigger a native addon load")
					Reset()
					boxes[2].target = value
					local before = inaccessibleReads
					assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
					assert(state.swaps == 0 and inaccessibleReads == before)
				end
				Reset()
				ChatConfigChannelSettings_SwapChannelsByIndex = nil
				state.loadNativeHelper = true
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true)
				assert(state.loadCalls == 1 and state.helperCalls == 1 and state.swaps == 1,
					"loading an absent native helper may unblock the metadata-preserving path")
				Reset()
				ChatConfigChannelSettings_SwapChannelsByIndex = nil
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
				state.loadNativeHelper = true
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true)
				assert(state.loadCalls == 2 and state.swaps == 1,
					"a transient native addon load failure must be retryable")
				Reset()
				ChatConfigChannelSettings_SwapChannelsByIndex, C_AddOns = nil, nil
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
				assert(state.helperCalls == 0 and state.swaps == 0,
					"clients without a native helper or loader must fail before mutation")
				for _, field in ipairs({ "metadata", "frame", "method" }) do
					Reset()
					local before = inaccessibleReads
					if field == "metadata" then ChatTypeInfo = inaccessible
					elseif field == "frame" then ChatFrame12 = inaccessible
					else boxes[2].GetAttribute = inaccessible end
					assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
					assert(state.swaps == 0 and inaccessibleReads == before,
						"unreadable " .. field .. " must fail before mutation or field inspection")
				end
				Reset()
				state.failure = "before"
				local swapped, reason = addon.API.SwapChatChannelsPreservingState("QuestTogether", "General")
				assert(swapped == false and reason == "inconsistent")
				assert(state.swaps == 0 and state.helperCalls == 1, "never blindly reverse a partial failure")
				assert(GetChannelName(boxes[1].target) == 2 and GetChannelName(boxes[2].target) == 1,
					"even a partial native failure must leave sends bound to their original channel names")
				state.allowPartialCompletion, state.reentrantRecovery = true, true
				local recovered, recoveryReason, recoveryStage = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == false and recoveryReason == "inconsistent" and state.swaps == 0)
				state.failure, state.allowPartialCompletion = nil, true
				state.blocked = true
				recovered, recoveryReason, recoveryStage = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == false and recoveryReason == "pending" and recoveryStage == "recovery_restrictions")
				assert(state.swaps == 0 and state.helperCalls == 1)
				local retry, retryReason, retryStage = addon.API.SwapChatChannelsPreservingState("QuestTogether", "General")
				assert(retry == false and retryReason == "pending" and retryStage == "recovery_pending",
					"an outstanding partial native swap must prevent another ordinary transaction")
				state.blocked = false
				boxes[2].focused = true
				recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == false and recoveryReason == "pending" and state.swaps == 0,
					"partial completion must wait for active input to end")
				boxes[2].focused = false
				recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == true and recoveryReason == "swapped")
				assert(state.swaps == 1 and state.helperCalls == 1 and state.channels[1] == "General"
					and ChatTypeInfo.CHANNEL1 == records[2] and ChatTypeInfo.CHANNEL2 == records[1],
					"recovery may finish only the missing native channel swap, never repeat the metadata exchange")
				assert(GetChannelName(boxes[1].target) == 1 and GetChannelName(boxes[2].target) == 2)
				assert(state.reentrantChecks == 2, "native callbacks must not reenter either partial recovery attempt")
				recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == true and recoveryReason == "none", "a resolved receipt must be cleared")
				Reset()
				state.failure = "before"
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
				state.failure, state.allowPartialCompletion = nil, true
				local newBox = setmetatable({ target = 2, text = "/2", focused = true, shown = false, writes = 0 },
					{ __index = boxes[3] })
				ChatFrame15.editBox, ACTIVE_CHAT_EDIT_BOX = newBox, newBox
				recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == false and recoveryReason == "pending" and state.nativeCalls == 1,
					"new focused temporary windows must prevent partial completion")
				newBox.focused = false
				recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == false and recoveryReason == "pending" and state.nativeCalls == 1,
					"new hidden command drafts must also prevent partial completion")
				newBox.text = "new temporary message"
				recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == true and recoveryReason == "swapped" and state.nativeCalls == 2)
				assert(newBox.writes == 1 and GetChannelName(newBox.target) == 1
					and newBox.text == "new temporary message" and boxes[3].target == 3,
					"recovery must pin newly created windows before completing the channel number change")
				Reset()
				state.failure = "before"
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
				state.failure, state.allowPartialCompletion, boxes[3].target = nil, true, 1
				local savedNativeSwap = C_ChatInfo.SwapChatChannelsByChannelIndex
				C_ChatInfo.SwapChatChannelsByChannelIndex = nil
				recovered, recoveryReason, recoveryStage = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == false and recoveryReason == "pending" and recoveryStage == "recovery_helpers"
					and state.nativeCalls == 1)
				C_ChatInfo.SwapChatChannelsByChannelIndex = savedNativeSwap
				recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == true and recoveryReason == "swapped" and boxes[3].writes == 1
					and GetChannelName(boxes[3].target) == 2,
					"recovery must preserve an existing window newly aimed at an affected channel")
				Reset()
				state.failure = "before"
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
				state.failure, state.allowPartialCompletion = nil, true
				state.canonicalNames = { General = "General - Different Zone" }
				recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == false and recoveryReason == "pending" and state.nativeCalls == 1,
					"a changed canonical identity must not be guessed from a reused alias during recovery")
				state.canonicalNames = nil
				recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == true and recoveryReason == "swapped" and state.nativeCalls == 2)
				Reset()
				state.failure = "before"
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == false)
				state.allowPartialCompletion = true
				local retainedBoxes, bounded = {}, false
				for index = 1, 130 do
					local temporary = setmetatable({ target = 2, text = "", focused = false, shown = false, writes = 0 },
						{ __index = boxes[3] })
					ChatFrame15.editBox = temporary
					local callsBefore = state.nativeCalls
					recovered, recoveryReason, recoveryStage = addon.API.CheckChatChannelOrderRecovery()
					assert(recovered == false and state.swaps == 0)
					if temporary.writes > 0 then retainedBoxes[#retainedBoxes + 1] = temporary end
					if recoveryReason == "pending" and recoveryStage == "recovery_chat_input" then
						bounded = true
						assert(state.nativeCalls == callsBefore, "a full receipt must defer before the remaining native mutation")
					end
				end
				assert(bounded and #retainedBoxes <= 126,
					"repeated new windows must not grow one recovery receipt beyond its retained-frame bound")
				ChatFrame15.editBox, state.failure = boxes[3], nil
				recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == true and recoveryReason == "swapped")
				for _, box in ipairs(retainedBoxes) do
					assert(GetChannelName(box.target) == 1, "every retained temporary destination must survive eventual completion")
				end
				Reset()
				state.failure = "no-op"
				swapped, reason, recoveryStage = addon.API.SwapChatChannelsPreservingState("QuestTogether", "General")
				assert(swapped == false and reason == "no_op" and recoveryStage == "result_validation")
				assert(state.swaps == 0 and state.helperCalls == 1 and ChatTypeInfo.CHANNEL1 == records[1]
					and ChatTypeInfo.CHANNEL2 == records[2])
				recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == true and recoveryReason == "none", "a verified no-op must not leave a quarantine")
				state.failure = nil
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true)
				assert(state.helperCalls == 2 and state.swaps == 1, "a harmless rejected swap can retry normally")
				Reset()
				state.failure = "unreadable-no-op"
				swapped, reason = addon.API.SwapChatChannelsPreservingState("QuestTogether", "General")
				assert(swapped == false and reason == "pending" and state.swaps == 0)
				state.failNumericLookup = false
				recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
				assert(recovered == true and recoveryReason == "no_op" and state.nativeCalls == 0,
					"an initially unreadable no-op can clear its receipt after identity verification")
				state.failure = nil
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true)
				Reset()
				state.failure = "after"
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true,
					"an error after a completed native swap must be judged by the verified state")
				assert(state.swaps == 1 and state.helperCalls == 1)

				Reset()
				state.failNumericLookup = true
				local accepted, detail = addon.API.SwapChatChannelsPreservingState("QuestTogether", "General")
				assert(accepted == false and detail == "invalid")
				assert(state.helperCalls == 0 and state.swaps == 0,
					"failed numeric identity lookup must stop before preparing remembered destinations")

				for _, kind in ipairs({ "slot", "field" }) do
					for _, after in ipairs({ false, true }) do
						Reset()
						state.taintKind, state.taintAfter = kind, after
						local accepted, detail = addon.API.SwapChatChannelsPreservingState("QuestTogether", "General")
						assert(accepted == false and detail == (after and "pending" or "inaccessible"))
						assert(state.swaps == (after and 1 or 0), "metadata taint must stop the transaction")
						assert(state.helperCalls == (after and 1 or 0), "taint must not trigger a blind repair")
						if after then
							local recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
							assert(recovered == false and recoveryReason == "pending")
							state.taintKind = nil
							recovered, recoveryReason = addon.API.CheckChatChannelOrderRecovery()
							assert(recovered == true and recoveryReason == "swapped" and state.swaps == 1,
								"readability recovery must validate the completed transaction without another swap")
						end
					end
				end
				Reset()
				InCombatLockdown = function() return nil end
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true,
					"native nil combat-lockdown result means out of combat")

				Reset()
				state.channels[7], state.channels[1] = state.channels[1], nil
				ChatTypeInfo.CHANNEL7, ChatTypeInfo.CHANNEL1 = ChatTypeInfo.CHANNEL1, nil
				boxes[2].target = 7
				assert(addon.API.SwapChatChannelsPreservingState("QuestTogether", "General") == true)
				assert(GetChannelName(boxes[1].target) == 7 and GetChannelName(boxes[2].target) == 2,
					"look up current IDs by name rather than reusing an earlier index")
			end)
			for _, key in ipairs(keys) do _G[key] = saved[key] end
			addon.IsWorkBlocked, addon.IsRuntimeRestricted, addon.IsRuntimeRestrictionTypeActive =
				oldBlocked, oldRestricted, oldRestriction
			addon.isEnabled, addon.isRunningTests, addon.isLoggingOut = oldEnabled, oldRunning, oldLoggingOut
			assert(ok, err)
		end

		-- Shared Mainline exports do not imply that Forever has War Mode.
		-- Keep native API probes in this offline process, not the live test suite.
		do
			local originalPvP, originalRegional = C_PvP, RegionalUniqueNamesEnabled
			local active, enabled, capabilityCalls, desiredCalls = false, not classic, 0, 0
			RegionalUniqueNamesEnabled = function() return client == "forever" end
			C_PvP = {
				IsWarModeFeatureEnabled = function() capabilityCalls = capabilityCalls + 1
return enabled end,
				IsWarModeActive = function() return active end,
				IsWarModeDesired = function() desiredCalls = desiredCalls + 1
return not active end,
			}
			assert(addon:SupportsWarMode() == (client == "retail"))
			assert(capabilityCalls == (client == "forever" and 0 or 1))
			for _, value in ipairs({ true, false, secret, inaccessible, "true", 1 }) do
				active, enabled = value, value
				local expected
				if type(value) == "boolean" then expected = value end
				assert(addon.API.IsWarModeFeatureEnabled() == expected)
				assert(addon.API.IsWarModeActive() == expected)
			end
			active, enabled = nil, nil
			assert(addon.API.IsWarModeFeatureEnabled() == nil)
			assert(addon.API.IsWarModeActive() == nil)
			C_PvP.IsWarModeActive = nil
			assert(addon.API.IsWarModeActive() == nil)
			assert(desiredCalls == 0, "actual mode must not be replaced with the desired preference")
			C_PvP.IsWarModeActive = function() error("unavailable active mode") end
			C_PvP.IsWarModeFeatureEnabled = function() error("unavailable feature") end
			assert(addon.API.IsWarModeActive() == nil)
			assert(addon.API.IsWarModeFeatureEnabled() == nil)
			local before = inaccessibleReads
			for _, unavailable in ipairs({ secret, inaccessible }) do
				C_PvP = unavailable
				assert(addon.API.IsWarModeActive() == nil)
				assert(addon.API.IsWarModeFeatureEnabled() == nil)
			end
			assert(inaccessibleReads == before, "inaccessible C_PvP tables must not be indexed")
			C_PvP = nil
			assert(addon.API.IsWarModeActive() == nil)
			assert(addon.API.IsWarModeFeatureEnabled() == nil)
			C_PvP, RegionalUniqueNamesEnabled = originalPvP, originalRegional
		end
		-- A successful missing modern CVar permits the legacy alias; an unreadable
		-- native boundary must fail closed instead of enabling friendly overlays.
		do
			local originalCVar = C_CVar
			local modern, legacy = "nameplateShowFriendlyPlayers", "nameplateShowFriends"
			local values, calls, failure = {}, {}, nil
			C_CVar = {
				GetCVar = function(key)
					calls[#calls + 1] = key
					if key == failure then
						error("CVar unavailable")
					end
					return values[key]
				end,
			}
			local value, readable = addon.API.GetCVar(modern)
			assert(value == nil and readable == true, "an absent CVar is a successful read")
			for _, case in ipairs({
				{ modern = "1", legacy = "0", expected = true, reads = 1 },
				{ modern = "0", legacy = "1", expected = false, reads = 1 },
				{ legacy = "1", expected = true, reads = 2 },
				{ legacy = "0", expected = false, reads = 2 },
				{ reads = 2 },
			}) do
				values, calls = { [modern] = case.modern, [legacy] = case.legacy }, {}
				assert(addon:GetFriendlyPlayerNameplateVisibility() == case.expected)
				assert(#calls == case.reads and calls[1] == modern)
				if case.reads == 2 then
					assert(calls[2] == legacy)
				end
			end
			for _, unavailable in ipairs({ secret, inaccessible, "", "invalid", 1, true }) do
				values, calls = { [modern] = unavailable, [legacy] = "1" }, {}
				assert(addon:GetFriendlyPlayerNameplateVisibility() == nil)
				assert(#calls == 1, "invalid modern data must not enable legacy fallback")
				if unavailable == secret or unavailable == inaccessible then
					value, readable = addon.API.GetCVar(modern)
					assert(value == nil and readable == false)
				end
			end
			for _, key in ipairs({ modern, legacy }) do
				values, calls, failure = { [legacy] = "1" }, {}, key
				assert(addon:GetFriendlyPlayerNameplateVisibility() == nil)
				assert(#calls == (key == modern and 1 or 2))
				value, readable = addon.API.GetCVar(key)
				assert(value == nil and readable == false)
			end
			failure = nil
			local before = inaccessibleReads
			for _, unavailable in ipairs({ secret, inaccessible, false }) do
				C_CVar = unavailable
				value, readable = addon.API.GetCVar(modern)
				assert(value == nil and readable == false)
				assert(addon:GetFriendlyPlayerNameplateVisibility() == nil)
				C_CVar = { GetCVar = unavailable }
				value, readable = addon.API.GetCVar(modern)
				assert(value == nil and readable == false)
			end
			C_CVar = nil
			value, readable = addon.API.GetCVar(modern)
			assert(value == nil and readable == false)
			C_CVar = {}
			value, readable = addon.API.GetCVar(modern)
			assert(value == nil and readable == false)
			assert(inaccessibleReads == before, "inaccessible CVar namespace must not be read")
			C_CVar = originalCVar
		end
		-- Foreign native map returns are checked before any field access. This
		-- standalone fixture never replaces C_Map inside a live client.
		do
			local originalMap = C_Map
			local result
			C_Map = { GetMapInfo = function() return result end, GetPlayerMapPosition = function() return result end }
			local before = inaccessibleReads
			for _, unavailable in ipairs({ secret, inaccessible, false, "bad return", 42 }) do
				result = unavailable
				assert(addon.API.GetMapInfo(84) == nil)
				assert(addon.API.GetPlayerMapPosition(84, "player") == nil)
			end
			assert(inaccessibleReads == before, "pcall must not hide inaccessible native map reads")
			result = { mapID = 84, name = "Stormwind", mapType = 3, parentMapID = 13 }
			local info = addon.API.GetMapInfo(84)
			assert(info ~= result and info.mapID == 84 and info.name == "Stormwind" and info.mapType == 3 and info.parentMapID == 13)
			result = { mapID = secret, name = inaccessible, mapType = secret, parentMapID = inaccessible }
			info = addon.API.GetMapInfo(84)
			assert(info.mapID == 84 and info.name == nil and info.mapType == nil and info.parentMapID == nil)
			for _, position in ipairs({ { x = 0, y = 1 }, { GetXY = function() return 0, 1 end } }) do
				result = position
				local copy = addon.API.GetPlayerMapPosition(84, "player")
				assert(copy ~= position and copy.x == 0 and copy.y == 1)
			end
			for _, position in ipairs({ { x = secret, y = 0 }, { x = 0, y = inaccessible },
				{ GetXY = secret }, { GetXY = function() return inaccessible, 0 end } }) do
				result = position
				assert(addon.API.GetPlayerMapPosition(84, "player") == nil)
			end
			assert(inaccessibleReads == before)
			C_Map = originalMap
		end
		-- Native chat-frame contracts remain offline. Retail/Forever's IM-mode
		-- ChooseBoxForSend uses a visible preferred frame's editBox directly.
		do
			local originalUtil, originalLegacy = ChatFrameUtil, ChatFrame_SendTell
			local style, parsed, calls, lastPreferred = "im", 0, 0, nil
			local editBox = { ParseText = function() parsed = parsed + 1 end }
			local chat = { editBox = editBox, IsShown = function() return true end }
			local pin = { IsShown = function() return true end }
			local function SendTell(name, preferred)
				calls, lastPreferred = calls + 1, preferred
				assert(name == "Friend-Realm")
				local box
				if style == "classic" then box = editBox
				elseif preferred and preferred:IsShown() then box = preferred.editBox
				else box = editBox end
				box:ParseText(0)
			end
			local forbiddenReads = 0
			local forbidden = setmetatable({ IsForbidden = function() return true end }, {
				__index = function()
					forbiddenReads = forbiddenReads + 1
					error("forbidden chat owner read")
				end,
			})
			for _, legacy in ipairs({ false, true }) do
				ChatFrameUtil = not legacy and { SendTell = SendTell } or nil
				ChatFrame_SendTell = legacy and SendTell or nil
				for _, chatStyle in ipairs({ "im", "classic" }) do
					style = chatStyle
					assert(addon.API.SendTell("Friend-Realm", chat) == true)
					assert(lastPreferred == chat, "a real chat owner should retain its destination")
					for _, owner in ipairs({ pin, forbidden, { editBox = forbidden }, secret, inaccessible }) do
						local before = parsed
						assert(addon.API.SendTell("Friend-Realm", owner) == true)
						assert(lastPreferred == nil and parsed == before + 1)
					end
					local callback
					addon:PopulateChatLogSpeakerMenu({
						CreateTitle = function() end,
						CreateButton = function(_, title, run) if title == addon.Translate("Whisper") then callback = run end end,
					}, pin, "Friend-Realm")
					local before = parsed
					assert(callback)
					callback()
					assert(lastPreferred == nil and parsed == before + 1, "dot menu must open a whisper")
				end
			end
			assert(forbiddenReads == 0, "pcall must not hide forbidden owner reads")
			assert(parsed == calls)
			for _, legacy in ipairs({ false, true }) do
				local function Failure() error("native whisper failed") end
				ChatFrameUtil = not legacy and { SendTell = Failure } or nil
				ChatFrame_SendTell = legacy and Failure or nil
				assert(addon:WhisperChatLogSpeaker("Friend-Realm", pin) == false)
				for _, result in ipairs({ false, secret, inaccessible }) do
					local function Unavailable() return result end
					ChatFrameUtil = not legacy and { SendTell = Unavailable } or nil
					ChatFrame_SendTell = legacy and Unavailable or nil
					assert(addon:WhisperChatLogSpeaker("Friend-Realm", pin) == false)
				end
			end
			ChatFrameUtil, ChatFrame_SendTell = nil, nil
			assert(addon:WhisperChatLogSpeaker("Friend-Realm", pin) == false)
			ChatFrameUtil, ChatFrame_SendTell = originalUtil, originalLegacy
		end
		-- Identity flags must be readable booleans before plate code branches.
		do
			local oldExists, oldPlayer, oldFriend = UnitExists, UnitIsPlayer, UnitIsFriend
			for _, value in ipairs({ true, false, secret, inaccessible, "true", 1 }) do
				UnitExists = function() return value end
				UnitIsPlayer = function() return value end
				UnitIsFriend = function() return value end
				assert(addon.API.UnitExists("nameplate1") == (value == true))
				assert(addon.API.UnitIsPlayer("nameplate1") == (value == true))
				local result = addon.API.UnitIsFriend("player", "nameplate1")
				if type(value) == "boolean" then assert(result == value)
				else assert(result == nil) end
			end
			UnitIsFriend = function() error("unavailable unit") end
			assert(addon.API.UnitIsFriend("player", "nameplate1") == nil)
			UnitIsFriend = nil
			assert(addon.API.UnitIsFriend("player", "nameplate1") == nil)
			UnitExists, UnitIsPlayer, UnitIsFriend = oldExists, oldPlayer, oldFriend
		end
		-- Native sharing/menu contracts stay offline: these are fake globals in
		-- this process, never monkeypatches in /qt test.
		do
			local suffixes = { "CLASS", "RACE", "PREREQUISITE", "LOW_LEVEL", "HIGH_LEVEL",
				"LOW_FACTION", "HIGH_FACTION", "EXPANSION", "NEW_PLAYER_EXPERIENCE",
				"NOT_GARRISON_OWNER", "WRONG_COVENANT", "WRONG_FACTION" }
			local saved, savedRestricted = {}, addon.IsRuntimeRestricted
			local blocked = false
			addon.IsRuntimeRestricted = function() return blocked end
			for _, suffix in ipairs(suffixes) do
				local key = "ERR_QUEST_PUSH_" .. suffix .. "_S"
				saved[key] = _G[key]
				_G[key] = suffix .. ": %1$s"
			end
			local formats = addon.API.GetQuestShareResultFormats()
			for _, suffix in ipairs(suffixes) do
				local key = "ERR_QUEST_PUSH_" .. suffix .. "_S"
				assert(formats[key] == _G[key], "native refusal formats must retain the client's localized text")
			end
			for _, invalid in ipairs({ secret, inaccessible, false, 1, "", string.rep("x", 1025) }) do
				ERR_QUEST_PUSH_PREREQUISITE_S = invalid
				assert(addon.API.GetQuestShareResultFormats().ERR_QUEST_PUSH_PREREQUISITE_S == nil)
			end
			ERR_QUEST_PUSH_PREREQUISITE_S = nil
			assert(addon.API.GetQuestShareResultFormats().ERR_QUEST_PUSH_PREREQUISITE_S == nil)
			blocked = true
			assert(addon.API.GetQuestShareResultFormats().ERR_QUEST_PUSH_CLASS_S == ERR_QUEST_PUSH_CLASS_S)
			for _, suffix in ipairs(suffixes) do
				local key = "ERR_QUEST_PUSH_" .. suffix .. "_S"
				_G[key] = saved[key]
			end
			addon.IsRuntimeRestricted = savedRestricted
		end
		do
			local rawIndex, rawRow = 7, { questID = 12345, isHeader = false }
			local sends, throws = {}, false
			QuestLogPushQuest = function(...)
				assert(select("#", ...) == 1 and (...) == rawIndex, "share must pass an explicit live index")
				if throws then error("native sharing unavailable") end
				sends[#sends + 1] = (...)
				-- The native API has no acknowledgement return value.
			end
			assert(addon.API.CanShareQuests() == not classic)
			local originalIndex, originalInfo = C_QuestLog.GetLogIndexForQuestID, C_QuestLog.GetInfo
			if classic then
				assert(addon.API.GetQuestLogIndexForSharing(12345) == nil)
				assert(addon.API.PushQuestToParty(7) == false, "legacy sharing must not change selection")
			else
				C_QuestLog.GetLogIndexForQuestID = function(id) assert(id == 12345)
return rawIndex end
				C_QuestLog.GetInfo = function(index) assert(index == rawIndex)
return rawRow end
				assert(addon.API.GetQuestLogIndexForSharing("12345") == 7)
				assert(addon.API.PushQuestToParty(7) == true, "no native return still means the call was attempted")
				rawIndex = 9
				assert(addon.API.GetQuestLogIndexForSharing(12345) == 9, "must resolve the current index")
				for _, invalid in ipairs({ 0, -1, 0.5, math.huge, secret, inaccessible }) do
					rawIndex = invalid
					assert(addon.API.GetQuestLogIndexForSharing(12345) == nil)
					assert(addon.API.PushQuestToParty(invalid) == false)
				end
				rawIndex = nil
				assert(addon.API.GetQuestLogIndexForSharing(12345) == nil)
				assert(addon.API.PushQuestToParty(nil) == false, "nil must not share the selected quest")
				rawIndex = 7
				for _, row in ipairs({ secret, inaccessible, {}, { questID = 54321 },
					{ questID = 12345, isHeader = true }, { questID = 12345, isHeader = secret }, { questID = secret } }) do
					rawRow = row
					assert(addon.API.GetQuestLogIndexForSharing(12345) == nil)
				end
				for _, invalid in ipairs({ 0, -1, 12345.5, math.huge, secret, inaccessible }) do
					assert(addon.API.GetQuestLogIndexForSharing(invalid) == nil)
				end
				C_QuestLog.GetInfo = function() error("native row unavailable") end
				assert(addon.API.GetQuestLogIndexForSharing(12345) == nil)
				C_QuestLog.GetLogIndexForQuestID = function() error("native index unavailable") end
				assert(addon.API.GetQuestLogIndexForSharing(12345) == nil)
				throws = true
				assert(addon.API.PushQuestToParty(7) == false)
				assert(#sends == 1)
			end
			C_QuestLog.GetLogIndexForQuestID, C_QuestLog.GetInfo = originalIndex, originalInfo
			QuestLogPushQuest = nil
			assert(addon.API.CanShareQuests() == false)
			local grouped
			IsInGroup = function() return grouped end
			for _, value in ipairs({ false, secret, inaccessible, "true", 1 }) do
				grouped = value
				assert(addon.API.IsInGroup() == false)
			end
			grouped = true
			assert(addon.API.IsInGroup() == true)
			IsInGroup = nil
			assert(addon.API.IsInGroup() == false)
			local opens = 0
			MenuUtil = { CreateContextMenu = function(owner, generator)
				opens = opens + 1
				generator(owner, {})
				return {}
			end }
			local owner = {}
			assert(addon.API.CreateContextMenu(owner, function(actual) assert(actual == owner) end))
			local forbidden = setmetatable({ IsForbidden = function() return true end }, {
				__index = function() error("forbidden owner must not be inspected further") end,
			})
			assert(addon.API.CreateContextMenu(forbidden, function() error("must not open") end) == false)
			assert(addon.API.CreateContextMenu(inaccessible, function() error("must not open") end) == false)
			assert(opens == 1)
			MenuUtil = nil
			assert(addon.API.CreateContextMenu(owner, function() end) == false)
		end
		-- Offline-only quest-tooltip data contracts. The live suite tests QT's
		-- owned adapter instead of replacing native tooltip APIs or globals.
		do
			local keys = { "SetItemRef", "GetQuestLink", "ItemRefTooltip", "UIParent", "C_TooltipInfo" }
			local saved = {}
			for _, key in ipairs(keys) do saved[key] = _G[key] end
			local originalRestricted, originalIndex = addon.IsRuntimeRestricted, C_QuestLog.GetLogIndexForQuestID
			local restricted, nativeText, linkReads = false, nil, 0
			local displayCalls, tooltipReads, frameReads = 0, 0, 0
			local readOnly = {
				__index = function(_, key) frameReads = frameReads + 1; error("quest details must not inspect native frame " .. key) end,
				__newindex = function() error("addon must not store state on native tooltip frames") end,
			}
			addon.IsRuntimeRestricted = function() return restricted end
			C_QuestLog.GetLogIndexForQuestID = function() error("quest details must not require an owned quest") end
			ItemRefTooltip, UIParent = setmetatable({}, readOnly), setmetatable({}, readOnly)
			SetItemRef = function() displayCalls = displayCalls + 1; error("quest details must not open a native tooltip") end
			GetQuestLink, C_TooltipInfo = nil, nil
			assert(addon.API.CanOpenQuestDetails() == false)
			assert(addon.API.GetQuestDetailsLink(12345) == nil)
			C_TooltipInfo = {}
			assert(addon.API.CanOpenQuestDetails() == false)
			assert(addon.API.GetQuestDetailsLink(12345) == nil)
			C_TooltipInfo.GetHyperlink = function() tooltipReads = tooltipReads + 1; error("link creation must not retrieve tooltip contents") end
			assert(addon.API.CanOpenQuestDetails() == true)
			assert(addon.API.GetQuestDetailsLink("12345") == "quest:12345:0")
			assert(addon.API.GetQuestDetailsLink(12345) == "quest:12345:0")
			GetQuestLink = function(id)
				assert(id == 12345)
				linkReads = linkReads + 1
				return nativeText
			end
			nativeText = "|cffffff00|Hquest:12345:20:10:70:1234|h[Native Wolf Hunt]|h|r"
			assert(addon.API.GetQuestDetailsLink(12345) == "quest:12345:20:10:70:1234",
				"the client's complete scaling fields must survive")
			for _, value in ipairs({ false, 12, secret, inaccessible, "not a link",
				"|Hquest:54321:0|h[Wrong quest]|h", "|Hitem:12345:0|h[Not a quest]|h",
				"|Hquest:12345garbage|h[Malformed]|h", "|Hquest:12345:0:bad|h[Bad field]|h",
				"|Hquest:12345:0|h[Incomplete]" }) do
				nativeText = value
				assert(addon.API.GetQuestDetailsLink(12345) == "quest:12345:0",
					"unusable client links must use the requested quest's fallback")
			end
			nativeText = nil
			assert(addon.API.GetQuestDetailsLink(12345) == "quest:12345:0")
			GetQuestLink = function() error("quest not cached") end
			assert(addon.API.GetQuestDetailsLink(12345) == "quest:12345:0")
			GetQuestLink = function() linkReads = linkReads + 1; return nil end
			local beforeReads = linkReads
			for _, id in ipairs({ 0, -1, 12345.5, 2147483648, math.huge, "bad", false, secret, inaccessible }) do
				assert(addon.API.GetQuestDetailsLink(id) == nil)
			end
			assert(addon.API.GetQuestDetailsLink(nil) == nil)
			restricted = true
			assert(addon.API.GetQuestDetailsLink(12345) == nil)
			restricted = false
			C_TooltipInfo = nil
			assert(addon.API.GetQuestDetailsLink(12345) == nil)
			assert(linkReads == beforeReads,
				"invalid, restricted, or unavailable actions must stop before native link lookup")
			assert(displayCalls == 0 and tooltipReads == 0 and frameReads == 0,
				"link creation must not display, retrieve, or inspect native tooltip UI")
			assert(selected == 7, "details must preserve the selected quest")
			for _, key in ipairs(keys) do _G[key] = saved[key] end
			addon.IsRuntimeRestricted, C_QuestLog.GetLogIndexForQuestID = originalRestricted, originalIndex
		end
		-- Check the native entry-point contract only; standalone Lua cannot
		-- reproduce the game engine's taint tracking. These fixtures are offline.
		local originalSecureCall, activeSecureFunction = securecallfunction, nil
		local function SecureNativeDispatch(fn, ...)
			assert(fn == QuestMapFrame_OpenToQuestDetails or fn == OpenQuestLog,
				"dispatch the actual native function, never an addon closure")
			activeSecureFunction = fn
			local ok, result = pcall(fn, ...)
			activeSecureFunction = nil
			if not ok then error(result) end
			return result
		end
		securecallfunction = SecureNativeDispatch
		-- Journal navigation uses Blizzard's quest-ID entry point and verifies
		-- visible details. All native frames/functions here exist only offline.
		do
			assert(addon.API.CanOpenQuestJournal() == false)
			if not classic then
				local shown, selectedID, opens, restricted, throws, wrongQuest, keepHidden = false, nil, 0, false, false, false, false
				local originalRestricted = addon.IsRuntimeRestricted
				addon.IsRuntimeRestricted = function() return restricted end
				local details = {}
				local map = { IsShown = function() return shown end }
				QuestMapFrame = { DetailsFrame = details, IsShown = function() return shown end }
				QuestMapFrame_GetDetailQuestID = function() return selectedID end
				QuestMapFrame_OpenToQuestDetails = function(id)
					assert(activeSecureFunction == QuestMapFrame_OpenToQuestDetails, "details need the native secure dispatcher")
					assert(id == 12345, "journal requires quest ID, not log index")
					opens = opens + 1
					if throws then error("journal unavailable") end
					WorldMapFrame = map -- The native entry point may load the map lazily.
					shown, selectedID = not keepHidden, wrongQuest and 54321 or id
				end
				assert(addon.API.CanOpenQuestJournal() == true)
				assert(addon.API.OpenQuestJournal("12345") == true)
				assert(opens == 1)
				for _, dispatcher in ipairs({ false, secret, inaccessible }) do
					securecallfunction = dispatcher or nil
					assert(addon.API.CanOpenQuestJournal() == false)
					assert(addon.API.OpenQuestJournal(12345) == false, "missing secure boundary must not fall back to an ordinary call")
				end
				securecallfunction = SecureNativeDispatch
				assert(opens == 1)
				for _, id in ipairs({ 0, -1, 12345.5, math.huge, secret, inaccessible }) do
					assert(addon.API.OpenQuestJournal(id) == false)
				end
				assert(addon.API.OpenQuestJournal(nil) == false)
				restricted = true
				assert(addon.API.OpenQuestJournal(12345) == false)
				restricted = false
				local forbidden = setmetatable({ IsForbidden = function() return true end }, {
					__index = function() error("forbidden journal must not be inspected") end,
				})
				local questMap = QuestMapFrame
				for _, frame in ipairs({ forbidden, inaccessible }) do
					QuestMapFrame = frame
					assert(addon.API.OpenQuestJournal(12345) == false)
					QuestMapFrame = questMap
					QuestMapFrame.DetailsFrame = frame
					assert(addon.API.OpenQuestJournal(12345) == false)
					QuestMapFrame.DetailsFrame = details
					WorldMapFrame = frame
					assert(addon.API.OpenQuestJournal(12345) == false)
					WorldMapFrame = map
				end
				assert(opens == 1, "invalid or restricted opens must stop before the native call")
				wrongQuest = true
				assert(addon.API.OpenQuestJournal(12345) == false)
				wrongQuest, keepHidden = false, true
				assert(addon.API.OpenQuestJournal(12345) == false)
				keepHidden, throws = false, true
				assert(addon.API.OpenQuestJournal(12345) == false)
				addon.IsRuntimeRestricted = originalRestricted
			end
			QuestMapFrame, WorldMapFrame = nil, nil
			QuestMapFrame_OpenToQuestDetails, QuestMapFrame_GetDetailQuestID = nil, nil
			assert(addon.API.CanOpenQuestJournal() == false)
		end
		-- Generic journal navigation uses the public opener, which returns no
		-- acknowledgement and never toggles an already-open journal closed.
		-- Only Retail/Forever exports are sourced; other profiles stay unavailable.
		do
			assert(addon.API.CanOpenQuestJournalWindow() == false)
			assert(addon.API.OpenQuestJournalWindow() == false)
			if not classic then
				local originalRestricted = addon.IsRuntimeRestricted
				local restricted, throws, disabled, calls = false, false, false, 0
				local mapShown, journalShown, mapResult, journalResult = false, false, true, true
				addon.IsRuntimeRestricted = function() return restricted end
				local readOnly = {
					__index = function(_, key) error("generic journal must not inspect " .. key) end,
					__newindex = function() error("addon must not store state on journal frames") end,
				}
				local map = setmetatable({
					IsForbidden = function() return false end,
					IsShown = function() return mapShown end,
				}, readOnly)
				local journal = setmetatable({
					IsForbidden = function() return false end,
					IsShown = function() return journalShown end,
				}, readOnly)
				WorldMapFrame, QuestMapFrame = map, journal
				local function OpenNativeJournal(...)
					assert(activeSecureFunction == OpenQuestLog, "journal needs the native secure dispatcher")
					assert(select("#", ...) == 0, "generic opener must not select a quest or map")
					calls = calls + 1
					if throws then error("native journal unavailable") end
					if disabled then return end -- Native WorldMapDisabled guard.
					mapShown, journalShown = mapResult, journalResult
					-- Native OpenQuestLog returns nil even after opening successfully.
				end
				OpenQuestLog = OpenNativeJournal
				assert(addon.API.CanOpenQuestJournalWindow() == true, "generic journal needs no DetailsFrame")
				assert(addon.API.OpenQuestJournalWindow() == true)
				assert(addon.API.OpenQuestJournalWindow() == true, "reopening must not toggle the journal closed")
				assert(calls == 2 and selected == 7, "opening must preserve quest selection")
				for _, dispatcher in ipairs({ false, secret, inaccessible }) do
					securecallfunction = dispatcher or nil
					assert(addon.API.CanOpenQuestJournalWindow() == false)
					assert(addon.API.OpenQuestJournalWindow() == false, "missing secure boundary must not fall back to an ordinary call")
				end
				securecallfunction = SecureNativeDispatch
				assert(calls == 2)
				restricted = true
				assert(addon.API.OpenQuestJournalWindow() == false)
				restricted = false
				local forbidden = setmetatable({ IsForbidden = function() return true end }, readOnly)
				for _, frame in ipairs({ forbidden, inaccessible, secret }) do
					WorldMapFrame = frame
					assert(addon.API.CanOpenQuestJournalWindow() == false)
					assert(addon.API.OpenQuestJournalWindow() == false)
					WorldMapFrame, QuestMapFrame = map, frame
					assert(addon.API.CanOpenQuestJournalWindow() == false)
					assert(addon.API.OpenQuestJournalWindow() == false)
					QuestMapFrame = journal
				end
				WorldMapFrame = nil
				assert(addon.API.OpenQuestJournalWindow() == false)
				WorldMapFrame, QuestMapFrame = map, nil
				assert(addon.API.OpenQuestJournalWindow() == false)
				QuestMapFrame, OpenQuestLog = journal, nil
				assert(addon.API.CanOpenQuestJournalWindow() == false)
				assert(addon.API.OpenQuestJournalWindow() == false)
				assert(calls == 2, "restricted/unavailable frames must stop before the native call")
				OpenQuestLog, throws = OpenNativeJournal, true
				assert(addon.API.OpenQuestJournalWindow() == false)
				throws, disabled, mapShown, journalShown = false, true, false, false
				assert(addon.API.OpenQuestJournalWindow() == false, "a silent native decline is not an opened journal")
				disabled = false
				for _, visibility in ipairs({ false, secret, inaccessible }) do
					mapResult, journalResult = visibility, true
					assert(addon.API.OpenQuestJournalWindow() == false)
					mapResult, journalResult = true, visibility
					assert(addon.API.OpenQuestJournalWindow() == false)
				end
				mapResult, journalResult = nil, true
				assert(addon.API.OpenQuestJournalWindow() == false)
				mapResult, journalResult = true, nil
				assert(addon.API.OpenQuestJournalWindow() == false)
				mapResult, journalResult = true, true
				OpenQuestLog = function()
					OpenNativeJournal()
					QuestMapFrame = forbidden
				end
				assert(addon.API.OpenQuestJournalWindow() == false, "post-open frame access must also be guarded")
				QuestMapFrame, OpenQuestLog = journal, OpenNativeJournal
				assert(addon.API.OpenQuestJournalWindow() == true, "a later safe click can recover")
				addon.IsRuntimeRestricted = originalRestricted
			end
			WorldMapFrame, QuestMapFrame, OpenQuestLog = nil, nil, nil
			assert(addon.API.CanOpenQuestJournalWindow() == false)
			assert(addon.API.OpenQuestJournalWindow() == false)
		end
		securecallfunction = originalSecureCall
		-- Find-player navigation uses one guarded native map opener. These
		-- foreign globals are replaced only in this offline client harness.
		do
			local originalBlocked, originalMap = addon.IsWorkBlocked, C_Map
			C_Map = {}
			local restricted, shown, mapID, calls, decline = false, false, nil, 0, false
			addon.IsWorkBlocked = function(_, workClass)
				assert(workClass == "foreign_frame_mutation")
				return restricted
			end
			local map = setmetatable({
				IsForbidden = function() return false end,
				IsShown = function() return shown end,
				GetMapID = function() return mapID end,
			}, { __newindex = function() error("map navigation cannot write addon state to foreign frames") end })
			WorldMapFrame = map
			local unsafeCalls = 0
			OpenWorldMap = function() unsafeCalls = unsafeCalls + 1; error("addon must not enter the Lua map opener") end
			C_Map.OpenWorldMap = function(id)
				calls = calls + 1
				if not decline then shown, mapID = true, id end
			end
			assert(addon.API.CanOpenPlayerLocationMap() == true)
			assert(addon.API.OpenPlayerLocationMap(85) == true and mapID == 85)
			assert(addon.API.OpenPlayerLocationMap(86) == true and shown and mapID == 86)
			local nativeOpen = C_Map.OpenWorldMap
			for _, unavailable in ipairs({ false, secret, inaccessible }) do
				C_Map.OpenWorldMap = unavailable or nil
				assert(addon.API.CanOpenPlayerLocationMap() == false)
				assert(addon.API.OpenPlayerLocationMap(85) == false)
			end
			for _, unavailable in ipairs({ false, secret, inaccessible }) do
				C_Map = unavailable or nil
				assert(addon.API.CanOpenPlayerLocationMap() == false)
				assert(addon.API.OpenPlayerLocationMap(85) == false)
			end
			C_Map = { OpenWorldMap = nativeOpen }
			assert(calls == 2 and unsafeCalls == 0, "no legacy map fallback when native API is unavailable")
			for _, invalid in ipairs({ 0, -1, 1.5, 2147483648, math.huge, secret, inaccessible }) do
				assert(addon.API.OpenPlayerLocationMap(invalid) == false)
			end
			restricted = true
			assert(addon.API.OpenPlayerLocationMap(85) == false)
			restricted = false
			local forbidden = setmetatable({ IsForbidden = function() return true end }, {
				__index = function() error("forbidden map cannot be inspected") end,
			})
			for _, frame in ipairs({ forbidden, secret, inaccessible }) do
				WorldMapFrame = frame
				assert(addon.API.OpenPlayerLocationMap(85) == false)
			end
			assert(calls == 2, "invalid and restricted map requests must never reach native code")
			WorldMapFrame, decline = map, true
			assert(addon.API.OpenPlayerLocationMap(85) == false, "wrong selected map must fail")
			shown = false
			assert(addon.API.OpenPlayerLocationMap(86) == false, "native decline cannot report success")
			C_Map.OpenWorldMap = function() WorldMapFrame = forbidden end
			assert(addon.API.OpenPlayerLocationMap(85) == false, "post-open map must be revalidated")
			WorldMapFrame = map
			C_Map.OpenWorldMap = function() error("unavailable") end
			assert(addon.API.OpenPlayerLocationMap(85) == false)
			C_Map.OpenWorldMap, WorldMapFrame = nil, nil
			assert(addon.API.OpenPlayerLocationMap(85) == false)
			assert(unsafeCalls == 0, "native failures must never call the Lua opener")
			OpenWorldMap = nil
			addon.IsWorkBlocked, C_Map = originalBlocked, originalMap
		end
		-- Standalone Lua can construct NaN; Forever's arithmetic raises instead.
		-- Keep this boundary check offline so /qt test never attempts 0 / 0.
		local notANumber = 0 / 0
		local levelFixture = setmetatable({ isEnabled = true }, { __index = addon })
		function levelFixture:PublishAnnouncementEvent() error("invalid level must not publish") end
		function levelFixture:PlayLocalCelebrationEmote() error("invalid level must not celebrate") end
		assert(levelFixture:PLAYER_LEVEL_UP("PLAYER_LEVEL_UP", notANumber) == false)
		assert(addon.API.GetQuestLogInfo(7).questID == 12345)
		assert(addon.API.GetQuestLogInfo(7).isComplete == false)
		do
			local oldWaypoint, oldBlocked = C_QuestLog.GetNextWaypoint, addon.IsWorkBlocked
			local value, reads = 101, 0
			C_QuestLog.GetNextWaypoint = function(id) assert(id == 12345); reads = reads + 1; return value, 0.2, 0.3 end
			assert(addon.API.GetQuestNextWaypointMapID(12345) == 101)
			for _, invalid in ipairs({ secret, inaccessible, -1, 0, 0.5, math.huge, 1000001 }) do
				value = invalid; assert(addon.API.GetQuestNextWaypointMapID(12345) == nil)
			end
			local before = reads
			addon.IsWorkBlocked = function() return true end
			assert(addon.API.GetQuestNextWaypointMapID(12345) == nil and reads == before)
			addon.IsWorkBlocked = oldBlocked
			C_QuestLog.GetNextWaypoint = function() error("unavailable") end
			assert(addon.API.GetQuestNextWaypointMapID(12345) == nil)
			C_QuestLog.GetNextWaypoint = nil
			assert(addon.API.GetQuestNextWaypointMapID(12345) == nil)
			C_QuestLog.GetNextWaypoint = oldWaypoint
		end
		do
			local oldLevel, oldColor, oldRestricted = C_QuestLog.GetQuestDifficultyLevel, GetQuestDifficultyColor, addon.IsRuntimeRestricted
			local level, color, reads = 23, { r = 1, g = 0.5, b = 0 }, 0
			C_QuestLog.GetQuestDifficultyLevel = function(id) assert(id == 12345); reads = reads + 1; return level end
			GetQuestDifficultyColor = function(value) assert(value == 23); return color end
			assert(addon.API.GetQuestDifficultyLevel(12345) == 23)
			local copied = addon.API.GetQuestDifficultyColor(23)
			assert(copied.r == 1 and copied.g == 0.5 and copied.b == 0 and copied ~= color)
			for _, invalid in ipairs({ secret, inaccessible, -1, 0, 0.5, math.huge }) do
				level = invalid; assert(addon.API.GetQuestDifficultyLevel(12345) == nil)
				assert(addon.API.GetQuestDifficultyLevel(invalid) == nil)
			end
			for _, invalid in ipairs({ secret, inaccessible, {}, { r = secret, g = 0, b = 0 }, { r = 1, g = 2, b = 0 } }) do
				color = invalid; assert(addon.API.GetQuestDifficultyColor(23) == nil)
			end
			local previousReads = reads
			addon.IsRuntimeRestricted = function() return true end
			assert(addon.API.GetQuestDifficultyLevel(12345) == nil and addon.API.GetQuestDifficultyColor(23) == nil)
			assert(reads == previousReads + 1)
			addon.IsRuntimeRestricted = oldRestricted
			C_QuestLog.GetQuestDifficultyLevel = function() error("unavailable") end
			GetQuestDifficultyColor = function() error("unavailable") end
			assert(addon.API.GetQuestDifficultyLevel(12345) == nil and addon.API.GetQuestDifficultyColor(23) == nil)
			C_QuestLog.GetQuestDifficultyLevel, GetQuestDifficultyColor = nil, nil
			assert(addon.API.GetQuestDifficultyLevel(12345) == nil and addon.API.GetQuestDifficultyColor(23) == nil)
			C_QuestLog.GetQuestDifficultyLevel, GetQuestDifficultyColor = oldLevel, oldColor
		end
		do
			local oldElite, oldTag, oldSize = C_QuestLog.IsEliteQuest, C_QuestLog.GetQuestTagInfo, C_QuestLog.GetSuggestedGroupSize
			local oldRestricted, oldTitle, oldInfo = addon.IsRuntimeRestricted, GetQuestLogTitle, C_QuestLog.GetInfo
			local oldEliteText, oldGroupText = ELITE, GROUP
			local elite, tag, size, calls = true, { tagID = 1 }, 5, 0
			C_QuestLog.IsEliteQuest = function(id) assert(id == 12345); calls = calls + 1; return elite end
			C_QuestLog.GetQuestTagInfo = function() return tag end
			C_QuestLog.GetSuggestedGroupSize = function() return size end
			assert(addon.API.GetQuestGroupRecommended(12345) == true)
			elite = false
			assert(addon.API.GetQuestGroupRecommended(12345) == false, "native false must win over group-size and tag fallback")
			C_QuestLog.IsEliteQuest = nil
			assert(addon.API.GetQuestGroupRecommended(12345) == true, "explicit native group tag is fallback evidence")
			tag = { tagID = 81 }
			assert(addon.API.GetQuestGroupRecommended(12345) == true)
			size = 1; assert(addon.API.GetQuestGroupRecommended(12345) == false)
			size = nil; assert(addon.API.GetQuestGroupRecommended(12345) == nil, "dungeon tag alone does not establish the elite suffix")
			for _, invalid in ipairs({ secret, inaccessible, -1, 0.5, math.huge }) do
				size, tag = invalid, inaccessible
				assert(addon.API.GetQuestGroupRecommended(12345) == nil)
			end
			C_QuestLog.IsEliteQuest = function() return secret end
			assert(addon.API.GetQuestGroupRecommended(12345) == nil)
			C_QuestLog.IsEliteQuest = function() error("unavailable") end
			assert(addon.API.GetQuestGroupRecommended(12345) == nil)
			C_QuestLog.IsEliteQuest, C_QuestLog.GetQuestTagInfo, C_QuestLog.GetSuggestedGroupSize = nil, nil, nil
			assert(addon.API.GetQuestGroupRecommended(12345) == nil)
			ELITE, GROUP = "Localized elite", "Localized group"
			GetQuestLogTitle = function() return "Quest", 25, ELITE, false, false, false, nil, 12345 end
			C_QuestLog.GetInfo = nil
			assert(addon.API.GetQuestLogInfo(7).questGroupRecommended == true)
			GetQuestLogTitle = nil
			C_QuestLog.GetInfo = function() return { title = "Quest", questID = 12345, level = 25, suggestedGroup = 3 } end
			assert(addon.API.GetQuestLogInfo(7).questGroupRecommended == true)
			C_QuestLog.IsEliteQuest = function() return false end
			assert(addon.API.GetQuestLogInfo(7).questGroupRecommended == false)
			local before = calls
			addon.IsRuntimeRestricted = function() return true end
			assert(addon.API.GetQuestGroupRecommended(12345) == false and calls == before)
			addon.IsRuntimeRestricted, GetQuestLogTitle, C_QuestLog.GetInfo = oldRestricted, oldTitle, oldInfo
			C_QuestLog.IsEliteQuest, C_QuestLog.GetQuestTagInfo, C_QuestLog.GetSuggestedGroupSize = oldElite, oldTag, oldSize
			ELITE, GROUP = oldEliteText, oldGroupText
		end
		assert(addon.API.GetQuestLogIndexForQuestID(12345) == 7)
		-- Native tracker completion may differ from the log-row completion flag.
		local oldComplete = C_QuestLog.IsComplete
		local comparison = setmetatable({ API = {
			GetNumQuestLogEntries = function() return 1 end,
			GetQuestLogInfo = function() return addon.API.GetQuestLogInfo(7) end,
			IsQuestComplete = addon.API.IsQuestComplete,
		} }, { __index = addon })
		function comparison:IsWorkBlocked() return false end
		function comparison:GetQuestShareableStatusLabel() return "Yes" end
		for _, complete in ipairs({ true, false }) do
			C_QuestLog.IsComplete = function(id) assert(id == 12345); return complete end
			assert(comparison:BuildQuestCompareEntries()[1].isComplete == complete)
		end
		C_QuestLog.IsComplete = function() return secret end
		assert(comparison:BuildQuestCompareEntries()[1].isComplete == false)
		C_QuestLog.IsComplete = oldComplete
		local originalTitleGetter, originalInfoGetter = GetQuestLogTitle, C_QuestLog.GetInfo
		local completion
		GetQuestLogTitle = function(index)
			assert(index == 7)
			return "Legacy Wolf Hunt", 20, nil, false, false, completion, nil, 12345, nil, nil, true, true, true
		end
		C_QuestLog.GetInfo = nil
		assert(addon.API.GetQuestLogInfo(7).questLevel == 20)
		for _, case in ipairs({ { expected = false }, { value = 1, expected = true }, { value = -1, expected = false } }) do
			completion = case.value
			assert(addon.API.GetQuestLogInfo(7).isComplete == case.expected,
				"legacy completion must distinguish incomplete, completed and failed quests")
		end
		local modernInfo = { title = "Modern Wolf Hunt", questID = 12345, isComplete = false }
		C_QuestLog.GetInfo = function() return modernInfo end
		modernInfo.level = 24
		assert(addon.API.GetQuestLogInfo(7).questLevel == 24, "modern quest level wins when readable")
		modernInfo.level = secret
		assert(addon.API.GetQuestLogInfo(7).questLevel == 20, "inaccessible modern level permits the independent legacy field")
		modernInfo.level = nil
		for _, legacyCompletion in ipairs({ -1, 1 }) do
			completion = legacyCompletion
			local merged = addon.API.GetQuestLogInfo(7)
			assert(merged.isComplete == false, "explicit modern false must remain authoritative")
			assert(merged.title == modernInfo.title and merged.questID == modernInfo.questID)
			assert(merged.isTask == true and merged.isOnMap == true and merged.hasLocalPOI == true,
				"optional legacy quest metadata must remain available")
		end
		modernInfo.isComplete, completion = nil, 1
		assert(addon.API.GetQuestLogInfo(7).isComplete == true, "missing modern completion must allow legacy completion")
		modernInfo.isComplete, completion = true, -1
		assert(addon.API.GetQuestLogInfo(7).isComplete == true, "explicit modern completion must remain authoritative")
		-- Location flags are tri-state, including after modern/legacy merging.
		-- These native tables exist only in this offline process, never /qt test.
		modernInfo.isOnMap, modernInfo.hasLocalPOI = false, false
		local location = addon.API.GetQuestLogInfo(7)
		assert(location.isOnMap == false and location.hasLocalPOI == false,
			"explicit modern location false must override legacy true")
		GetQuestLogTitle = nil
		for _, field in ipairs({ "isOnMap", "hasLocalPOI" }) do
			for _, shape in ipairs({ "missing", "secret", "inaccessible", "invalid", "false", "true" }) do
				local value
				if shape == "secret" then value = secret
				elseif shape == "inaccessible" then value = inaccessible
				elseif shape == "invalid" then value = "unavailable"
				elseif shape == "false" then value = false
				elseif shape == "true" then value = true end
				modernInfo[field] = value
				local row = addon.API.GetQuestLogInfo(7)
				assert(row.questID == 12345 and row.title == "Modern Wolf Hunt")
				local expected
				if shape == "false" then expected = false elseif shape == "true" then expected = true end
				assert(row[field] == expected, "modern location availability: " .. field .. "/" .. shape)
			end
		end
		C_QuestLog.GetInfo = nil
		local legacyOnMap, legacyPOI
		GetQuestLogTitle = function()
			return "Legacy Wolf Hunt", 20, nil, false, false, nil, nil, 12345, nil, nil, legacyOnMap, legacyPOI, true
		end
		for _, shape in ipairs({ "missing", "secret", "inaccessible", "false", "true" }) do
			if shape == "missing" then legacyOnMap = nil
			elseif shape == "secret" then legacyOnMap = secret
			elseif shape == "inaccessible" then legacyOnMap = inaccessible
			else legacyOnMap = shape == "true" end
			legacyPOI = legacyOnMap
			location = addon.API.GetQuestLogInfo(7)
			local expected
			if shape == "false" then expected = false elseif shape == "true" then expected = true end
			assert(location.isOnMap == expected and location.hasLocalPOI == expected,
				"legacy location availability: " .. shape)
		end
		GetQuestLogTitle, C_QuestLog.GetInfo = originalTitleGetter, originalInfoGetter
		do
			local originalObjective, originalRows = GetQuestObjectiveInfo, C_QuestLog.GetQuestObjectives
			local nativeRequired, rowReads = 5, 0
			GetQuestObjectiveInfo = function(id, index, displayComplete)
				assert(id == 12345 and index == 1 and displayComplete == false)
				return objective.text, objective.type, objective.finished, objective.numFulfilled, nativeRequired
			end
			for _, mode in ipairs({ "unavailable", "mismatched", "error" }) do
				C_QuestLog.GetQuestObjectives = mode ~= "unavailable" and function()
					rowReads = rowReads + 1
					if mode == "error" then error("structured data unavailable") end
					return {{ text = "Another stage: 2/8", type = "monster", numFulfilled = 2, numRequired = 8 }}
				end or nil
				local text, kind, done, current, required = addon.API.GetQuestObjectiveInfo(12345, 1, false)
				assert(text == objective.text and kind == "monster" and done == false and current == 2 and required == 5,
					"native fifth counter must survive " .. mode .. " structured data")
			end
			assert(rowReads == 0, "complete native counters must not query unrelated structured rows")
			C_QuestLog.GetQuestObjectives = nil
			local before = inaccessibleReads
			for _, value in ipairs({ secret, inaccessible }) do
				nativeRequired = value
				local _, _, _, current, required = addon.API.GetQuestObjectiveInfo(12345, 1, false)
				assert(current == 2 and required == nil, "unreadable native required counters must be dropped")
			end
			assert(inaccessibleReads == before, "unreadable counters must not be inspected")
			-- Older native APIs can omit the fifth result. Supplement only an exact
			-- structured row; retaining the native return must preserve this fallback.
			nativeRequired = nil
			C_QuestLog.GetQuestObjectives = function() return { objective } end
			local _, _, _, current, required = addon.API.GetQuestObjectiveInfo(12345, 1, false)
			assert(current == 2 and required == 5)
			C_QuestLog.GetQuestObjectives = function()
				return {{ text = "Another stage: 2/8", type = "monster", numFulfilled = 2, numRequired = 8 }}
			end
			local _, _, _, _, mismatchedRequired = addon.API.GetQuestObjectiveInfo(12345, 1, false)
			assert(mismatchedRequired == nil, "mismatched rows cannot supplement missing native counters")
			GetQuestObjectiveInfo, C_QuestLog.GetQuestObjectives = originalObjective, originalRows
		end
		do
			-- A captured index avoids a legacy full-log search even when the core
			-- snapshot is cold. A reordered row must still resolve the actual ID.
			local originalObjective, originalRows, originalLeaderboard =
				GetQuestObjectiveInfo, C_QuestLog.GetQuestObjectives, GetQuestLogLeaderBoard
			local originalInfo, originalCount = addon.API.GetQuestLogInfo, addon.API.GetNumQuestLogEntries
			local snapshots = addon:GetQuestSnapshotStateStore().byQuestID
			local originalSnapshot = snapshots[12345]
			local ok, detail = pcall(function()
				GetQuestObjectiveInfo, C_QuestLog.GetQuestObjectives = nil, nil
				snapshots[12345] = nil
				local position, reads, objectiveReads = 42, 0, 0
				addon.API.GetNumQuestLogEntries = function() return 100 end
				addon.API.GetQuestLogInfo = function(index)
					reads = reads + 1
					return { questID = index == position and 12345 or 50000 + index }
				end
				GetQuestLogLeaderBoard = function(objectiveIndex, index)
					assert(objectiveIndex == 1 and index == position, "legacy objective read used another quest's row")
					objectiveReads = objectiveReads + 1
					return "Legacy wolves", "monster", false
				end
				local text = addon:GetNormalizedQuestObjectiveInfo(12345, 1, false, 42)
				assert(text == "Legacy wolves" and reads == 1 and objectiveReads == 1,
					"a validated hint must avoid the cold core index search")
				position, reads = 84, 0
				text = addon:GetNormalizedQuestObjectiveInfo(12345, 1, false, 42)
				assert(text == "Legacy wolves" and reads == 85 and objectiveReads == 2,
					"a reordered stale hint must search for the correct quest ID")
				for _, invalid in ipairs({ 0, -1, 1.5, secret, inaccessible }) do
					reads = 0
					assert(addon:GetNormalizedQuestObjectiveInfo(12345, 1, false, invalid) == "Legacy wolves")
					assert(reads == 84, "an invalid hint must use the native ID search")
				end
			end)
			GetQuestObjectiveInfo, C_QuestLog.GetQuestObjectives, GetQuestLogLeaderBoard =
				originalObjective, originalRows, originalLeaderboard
			addon.API.GetQuestLogInfo, addon.API.GetNumQuestLogEntries = originalInfo, originalCount
			snapshots[12345] = originalSnapshot
			assert(ok, detail)
		end
		local text, kind, done, count, required = addon.API.GetQuestObjectiveInfo(12345, 1, false)
		assert(text == "Wolves slain: 2/5" and kind == "monster" and done == false and count == 2 and required == 5)
		objective.numRequired = secret
		local _, _, _, _, hiddenRequired = addon.API.GetQuestObjectiveInfo(12345, 1, false)
		assert(hiddenRequired == nil, "secret required count must be dropped")
		objective.numRequired = 5
		assert(addon.API.IsPushableQuest(12345) == true)
		pushable = false
		assert(addon.API.IsPushableQuest(12345) == false)
		pushable = secret
		assert(addon.API.IsPushableQuest(12345) == nil)
		selected, pushable = 1, true
		if classic then assert(addon.API.IsPushableQuest(12345) == nil) end
		objective.numFulfilled = secret
		local _, _, _, hidden = addon.API.GetQuestObjectiveInfo(12345, 1, false)
		assert(hidden == nil, "secret objective count must be dropped")
		local pending = setmetatable({ pendingQuestRemovals = {}, questsCompleted = {}, pendingQuestAcceptances = {}, QueueQuestLogTask = function() end, Debugf = function() end }, { __index = addon })
		if classic then pending:QUEST_ACCEPTED("QUEST_ACCEPTED", 7, 12345) else pending:QUEST_ACCEPTED("QUEST_ACCEPTED", 12345) end
		assert(pending.pendingQuestAcceptances[12345] and not pending.pendingQuestAcceptances[7])

		-- Exercise the real adapters, not injected addon.API replacements. These
		-- globals exist only in this standalone Lua process, never in live tests.
		local taskCalls = 0
		local taskRows = { { questID = 12345 }, { questID = secret }, { questID = -1 }, {} }
		C_TaskQuest = {
			GetQuestsOnMap = function(mapID)
				assert(mapID == 84)
				taskCalls = taskCalls + 1
				return taskRows
			end,
			GetQuestsForPlayerByMapID = function()
				error("modern task API must take precedence")
			end,
		}
		local ids = addon.API.GetTaskQuestsOnMap(84)
		assert(#ids == 1 and ids[1] == 12345, "modern questID rows must survive")
		assert(addon.API.GetTaskQuestsOnMap(secret) == nil)
		assert(addon.API.GetTaskQuestsOnMap(-1) == nil and taskCalls == 1)
		taskRows = secret
		assert(addon.API.GetTaskQuestsOnMap(84) == nil, "secret task table must be rejected")
		taskRows = { secret, { questID = 54321 } }
		ids = addon.API.GetTaskQuestsOnMap(84)
		assert(#ids == 1 and ids[1] == 54321, "secret rows must be skipped")
		C_TaskQuest.GetQuestsOnMap = function() error("task API unavailable") end
		assert(addon.API.GetTaskQuestsOnMap(84) == nil)
		C_TaskQuest = {
			GetQuestsForPlayerByMapID = function(mapID)
				assert(mapID == 84)
				return { { questId = 12345 }, { questId = secret }, { questId = 0 } }
			end,
		}
		ids = addon.API.GetTaskQuestsOnMap(84)
		assert(#ids == 1 and ids[1] == 12345, "legacy questId rows must still work")
		C_TaskQuest = {}
		assert(addon.API.GetTaskQuestsOnMap(84) == nil)
		C_TaskQuest = nil
		assert(addon.API.GetTaskQuestsOnMap(84) == nil)

		local modernEmotes, legacyEmotes = 0, 0
		C_ChatInfo = { PerformEmote = function(token, target)
			assert(token == "CHEER" and target == "MyPlayer")
			modernEmotes = modernEmotes + 1
		end }
		DoEmote = nil -- Current clients can disable deprecated compatibility globals.
		assert(addon.API.DoEmote("CHEER", "MyPlayer") == true and modernEmotes == 1)
		DoEmote = function(token, target)
			assert(token == "CHEER" and target == "MyPlayer")
			legacyEmotes = legacyEmotes + 1
		end
		assert(addon.API.DoEmote("CHEER", "MyPlayer") == true)
		assert(modernEmotes == 2 and legacyEmotes == 0, "prefer modern emotes")
		C_ChatInfo.PerformEmote = function() error("emote unavailable") end
		assert(addon.API.DoEmote("CHEER", "MyPlayer") == false and legacyEmotes == 0)
		C_ChatInfo = nil
		assert(addon.API.DoEmote("CHEER", "MyPlayer") == true and legacyEmotes == 1)
		DoEmote = nil
		assert(addon.API.DoEmote("CHEER", "MyPlayer") == false)

		-- Local and received celebrations share this native dispatch boundary.
		local oldSpeed = GetUnitSpeed
		local sentToken, sentTarget, sentCount = nil, nil, 0
		C_ChatInfo = { PerformEmote = function(token, target)
			sentToken, sentTarget, sentCount = token, target, sentCount + 1
		end }
		GetUnitSpeed = function(unit) assert(unit == "player"); return 7 end
		local moving = {
			THANK = true, APPLAUD = true, CHEER = true, SALUTE = true, SMILE = true, DRINK = true,
			CLAP = true, COMMEND = true, CONGRATULATE = true, HAPPY = true, HIGHFIVE = true, PRAISE = true,
			PROUD = true, VICTORY = true,
		}
		for _, token in ipairs({ "bow", "CURTSEY", "dance" }) do
			local before = sentCount
			assert(addon.API.DoEmote(token, "party1"))
			assert(moving[sentToken] and sentTarget == "party1" and sentCount == before + 1)
		end
		for _, optional in ipairs({ "chicken", "smirk", "sexy", "roar" }) do
			assert(addon.API.DoEmote(optional, "party1") == false)
			assert(addon.API.DoEmote(optional, "party1", { [optional] = false }) and sentToken == optional:upper())
		end
		assert(addon.API.DoEmote("victory", "MyPlayer") and sentToken == "VICTORY")
		GetUnitSpeed = function() return 0 end
		assert(addon.API.DoEmote("bow", "MyPlayer") and sentToken == "BOW")
		assert(addon.API.DoEmote("dance", "MyPlayer") and sentToken == "DANCE")
		assert(addon.API.DoEmote("strut", "MyPlayer") == false)
		assert(addon.API.DoEmote(secret, "MyPlayer") == false)
		GetUnitSpeed, C_ChatInfo = oldSpeed, nil

		do
			local oldRace, oldInfo, oldClasses = UnitRace, C_CreatureInfo, LOCALIZED_CLASS_NAMES_MALE
			UnitRace = function() return "Zwerg", "Dwarf", 3 end
			assert(addon.API.GetPlayerRaceID() == 3)
			C_CreatureInfo = { GetRaceInfo = function(id) assert(id == 3) return { raceName = "Dwarf" } end }
			LOCALIZED_CLASS_NAMES_MALE = { MAGE = "Mage" }
			assert(addon.API.GetLocalizedRaceName(3) == "Dwarf")
			assert(addon.API.GetLocalizedClassName("MAGE") == "Mage")
			for _, value in ipairs({ secret, inaccessible, false, 0, -1, 1.5, 100001 }) do
				UnitRace = function() return "Zwerg", "Dwarf", value end
				assert(addon.API.GetPlayerRaceID() == nil)
				assert(addon.API.GetLocalizedRaceName(value) == nil)
			end
			for _, value in ipairs({ secret, inaccessible, false, 42 }) do
				C_CreatureInfo = { GetRaceInfo = function() return value end }
				assert(addon.API.GetLocalizedRaceName(3) == nil)
				C_CreatureInfo = { GetRaceInfo = function() return { raceName = value } end }
				LOCALIZED_CLASS_NAMES_MALE = { MAGE = value }
				assert(addon.API.GetLocalizedRaceName(3) == nil)
				assert(addon.API.GetLocalizedClassName("MAGE") == nil)
			end
			C_CreatureInfo, LOCALIZED_CLASS_NAMES_MALE = inaccessible, inaccessible
			assert(addon.API.GetLocalizedRaceName(3) == nil)
			assert(addon.API.GetLocalizedClassName("MAGE") == nil)
			C_CreatureInfo, LOCALIZED_CLASS_NAMES_MALE = nil, nil
			assert(addon.API.GetLocalizedRaceName(3) == nil)
			assert(addon.API.GetLocalizedClassName("MAGE") == nil)
			UnitRace = function() error("unavailable") end
			assert(addon.API.GetPlayerRaceID() == nil)
			assert(inaccessibleReads == 0)
			UnitRace, C_CreatureInfo, LOCALIZED_CLASS_NAMES_MALE = oldRace, oldInfo, oldClasses
		end
		local className, classFile = "Priest", "PRIEST"
		UnitClass = function() return className, classFile end
		local safeName, safeFile = addon.API.UnitClass("player")
		assert(safeName == "Priest" and safeFile == "PRIEST")
		className, classFile = secret, inaccessible
		safeName, safeFile = addon.API.UnitClass("player")
		assert(safeName == nil and safeFile == nil)
		className, classFile = 42, false
		safeName, safeFile = addon.API.UnitClass("player")
		assert(safeName == nil and safeFile == nil)
		UnitFullName = function() return className, classFile end
		safeName, safeFile = addon.API.UnitFullName("player")
		assert(safeName == nil and safeFile == nil, "names must be strings")
		className, classFile = secret, inaccessible
		safeName, safeFile = addon.API.UnitFullName("player")
		assert(safeName == nil and safeFile == nil)
		className, classFile = "Torres Sky", "Realm"
		safeName, safeFile = addon.API.UnitFullName("player")
		assert(safeName == "Torres Sky" and safeFile == "Realm")
		local taskTitle = "World Quest"
		C_TaskQuest = { GetQuestInfoByQuestID = function() return taskTitle end }
		assert(addon.API.GetTaskQuestInfoByQuestID(12345).questTitle == "World Quest")
		for _, value in ipairs({ secret, inaccessible, 42, "" }) do
			taskTitle = value
			assert(addon.API.GetTaskQuestInfoByQuestID(12345).questTitle == nil)
		end

		RAID_CLASS_COLORS = { PRIEST = { colorStr = "ffffffff" } }
		CUSTOM_CLASS_COLORS = { PRIEST = { colorStr = "ff123456" } }
		assert(addon:GetClassColorCode("PRIEST") == "|cff123456")
		CUSTOM_CLASS_COLORS = inaccessible
		assert(addon:GetClassColorCode("PRIEST") == "|cffffffff")
		CUSTOM_CLASS_COLORS = { PRIEST = inaccessible }
		assert(addon:GetClassColorCode("PRIEST") == "|cffffffff")
		CUSTOM_CLASS_COLORS = { PRIEST = { colorStr = inaccessible } }
		assert(addon:GetClassColorCode("PRIEST") == "|cffffffff")
		CUSTOM_CLASS_COLORS.PRIEST.colorStr = "not a color"
		assert(addon:GetClassColorCode("PRIEST") == "|cffffffff")
		assert(addon:GetClassColorCode(secret) == "|cffffffff")
		assert(addon:GetClassColorCode(inaccessible) == "|cffffffff")

		local waypointAddon = setmetatable({ API = { IsAddOnLoaded = function() return true end } }, { __index = addon })
		TomTom = inaccessible
		assert(waypointAddon:CreateTomTomWaypoint(84, 25, 50) == false)
		TomTom = { AddWaypoint = inaccessible }
		assert(waypointAddon:CreateTomTomWaypoint(84, 25, 50) == false)
		local waypointCalls = 0
		TomTom = { AddWaypoint = function(owner, mapID, x, y, options)
			assert(owner == TomTom and mapID == 84 and x == 0.25 and y == 0.5)
			assert(options.from == "QuestTogether/ping")
				waypointCalls = waypointCalls + 1
				return { mapID, x, y }
		end }
		assert(waypointAddon:CreateTomTomWaypoint(84, 25, 50) == true and waypointCalls == 1)
		TomTom = nil
		assert(waypointAddon:CreateTomTomWaypoint(84, 25, 50) == false)
		QuestieLoader = { _modules = { QuestieTooltips = { GetTooltip = inaccessible } } }
		assert(addon:GetQuestieQuestObjectiveTooltipLines("Creature-0-0-0-0-12345-0000000000") == nil)
		QuestieLoader = inaccessible
		assert(addon:GetQuestieQuestObjectiveTooltipLines("Creature-0-0-0-0-12345-0000000000") == nil)
			local questieRows = { "|cffffffffWolf Hunt|r", "8/8 Wolves slain", inaccessible, "0/4 Eggs collected" }
			QuestieLoader = { _modules = { QuestieTooltips = { GetTooltip = function(key)
				assert(key == "m_12345")
				return questieRows
			end } } }
			local questieLines = addon:GetQuestieQuestObjectiveTooltipLines("Creature-0-0-0-0-12345-0000000000")
			assert(questieLines[1].leftText == "Wolf Hunt" and questieLines.hasIncompleteQuestData == true,
				"Questie must retain the incomplete-data signal after copying readable text")
			local questTextCache = addon:GetNameplateStateStore().textCache
			local originalQuestTextCache = addon:DeepCopy(questTextCache)
			local tracker = addon:GetPlayerTracker()
			local originalTrackedQuest = tracker[12345]
			-- A shared objective label is not a title. Model the owned quest whose
			-- readable title may reopen the later raw block after unavailable data.
			tracker[12345] = { title = "Wolf Hunt" }
			wipe(questTextCache)
			questTextCache["Wolf Hunt"] = true
			local relevant, complete, readable = addon:EvaluateTooltipQuestObjectiveLines(questieLines)
			assert(relevant == false and complete == false and readable == false,
				"unreadable Questie rows must break quest blocks and cannot certify completion")
			questieRows = { "|cffffffffWolf Hunt|r", "8/8 Wolves slain", inaccessible, "Wolf Hunt", "2/8 Wolves slain" }
			questieLines = addon:GetQuestieQuestObjectiveTooltipLines("Creature-0-0-0-0-12345-0000000000")
			assert(addon:EvaluateTooltipQuestObjectiveLines(questieLines) == true,
				"a separately identified readable quest block may still establish positive evidence")
			tracker[12345] = originalTrackedQuest
			wipe(questTextCache)
			for text, known in pairs(originalQuestTextCache) do questTextCache[text] = known end
		-- Offline-only foreign-frame contracts: never modify WorldMapFrame in live tests.
		WorldMapFrame = nil
		assert(addon.API.IsWorldMapVisible() == false)
		WorldMapFrame = { IsShown = function() return true end }
		assert(addon.API.IsWorldMapVisible() == true)
		WorldMapFrame.IsShown = function() return false end
		assert(addon.API.IsWorldMapVisible() == false)
			WorldMapFrame.IsForbidden = function() return true end
			local forbiddenVisibilityReads = 0
			WorldMapFrame.IsShown = function()
				forbiddenVisibilityReads = forbiddenVisibilityReads + 1
				error("forbidden map must not be read")
			end
			assert(addon.API.IsWorldMapVisible() == true)
			assert(forbiddenVisibilityReads == 0, "pcall must not hide forbidden map reads")
		WorldMapFrame = inaccessible
		assert(addon.API.IsWorldMapVisible() == true)
		WorldMapFrame = { IsShown = function() return secret end }
		assert(addon.API.IsWorldMapVisible() == true)
		WorldMapFrame = { IsShown = function() error("visibility unavailable") end }
		assert(addon.API.IsWorldMapVisible() == true)
		WorldMapFrame = nil
		-- Exercise real HUD adapters only in this standalone process. Live tests
		-- inject addon-owned wrappers and never replace these client globals.
		local originalAddOns, originalLoader, originalPanel, originalManager = C_AddOns, LoadAddOn, ShowUIPanel, EditModeManagerFrame
		local loads, legacyLoads, shows = 0, 0, 0
		local manager = {
			IsForbidden = function() return false end,
			IsProtected = function() return false, false end,
			IsShown = function(self) return self.shown == true end,
			CanEnterEditMode = function() return true end,
			EnterEditMode = function() error("internal entry must be owned by native OnShow") end,
		}
		local loadedValue = true
		C_AddOns = { LoadAddOn = function(name)
			assert(name == "Blizzard_EditMode")
			loads = loads + 1
			EditModeManagerFrame = manager
			return loadedValue
		end }
		LoadAddOn = function(name)
			assert(name == "Blizzard_EditMode")
			legacyLoads = legacyLoads + 1
			return true
		end
		ShowUIPanel = function(frame)
			assert(frame == manager)
			shows = shows + 1
			frame.shown = true -- Native ShowUIPanel returns no success boolean.
		end
		EditModeManagerFrame = nil
		local hud = setmetatable({ IsRuntimeRestrictionTypeActive = function() return false end }, { __index = addon })
		assert(hud:OpenHudEditMode() and manager.shown and loads == 1 and shows == 1 and legacyLoads == 0)
		loadedValue = secret
		assert(addon.API.LoadEditMode() == false, "secret load results must not become success")
		C_AddOns.LoadAddOn = function() error("load unavailable") end
		assert(addon.API.LoadEditMode() == false and legacyLoads == 0, "failed modern load must not invoke another loader")
		C_AddOns = nil
		assert(addon.API.LoadEditMode() and legacyLoads == 1)
		LoadAddOn = nil
		assert(addon.API.LoadEditMode() == false)
		ShowUIPanel = function() error("panel unavailable") end
		assert(addon.API.ShowUIPanel(manager) == false)
		manager.IsForbidden = function() return true end
		ShowUIPanel = function() shows = shows + 1 end
		assert(addon.API.ShowUIPanel(manager) == false and shows == 1,
			"forbidden manager must not reach ShowUIPanel")
		EditModeManagerFrame = inaccessible
		assert(hud:OpenHudEditMode() == false, "inaccessible manager must not reach its methods")
		C_AddOns, LoadAddOn, ShowUIPanel, EditModeManagerFrame = originalAddOns, originalLoader, originalPanel, originalManager
		-- Native Retail/Forever enums: Chat=5, Inactive=0, Activating=1, Active=2.
		-- Exercise the real reader and report only in this standalone process;
		-- live tests must never replace the restriction API or Blizzard enums.
		local originalRestrictionTypes, originalRestrictedActions = Enum.AddOnRestrictionType, C_RestrictedActions
		Enum.AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4, Chat = 5 }
		local diagnostic = setmetatable({
			runtimeStateStore = nil, debugLogLines = {}, db = { profile = {}, global = {} },
			API = { InCombatLockdown = function() return false end, IsWorldMapVisible = function() return false end },
			GetOption = function() return false end,
			GetPlayerTracker = function() return {} end,
		}, { __index = addon })
		local chatQueries = 0
		for _, case in ipairs({
			{ state = 0, expected = false }, { state = 1, expected = true }, { state = 2, expected = true },
			{ expected = true }, { throws = true, expected = true },
			{ state = secret, expected = true }, { state = inaccessible, expected = true },
		}) do
			C_RestrictedActions = { GetAddOnRestrictionState = function(kind)
				if kind == 5 then
					chatQueries = chatQueries + 1
					if case.throws then error("chat restriction unavailable") end
					return case.state
				end
				return 0
			end }
			chatQueries = 0
			assert(diagnostic:IsRuntimeRestrictionTypeActive("CHAT") == case.expected)
			assert(chatQueries == 1, "Chat must query its native enum instead of returning the unsupported-type fallback")
			assert(diagnostic.runtimeRestrictionTypes.chat == nil and diagnostic:IsRuntimeRestricted() == false,
				"Chat restriction reporting must not block unrelated UI or quest work")
			chatQueries = 0
			local report = diagnostic:BuildDiagnosticReport()
			assert(report:find("restriction.chat=" .. tostring(case.expected), 1, true))
			assert(chatQueries == 1, "the actual diagnostic report must read Chat state")
		end
		chatQueries = 0
		Enum.AddOnRestrictionType.Chat = nil
		assert(diagnostic:IsRuntimeRestrictionTypeActive("chat") == false and chatQueries == 0)
		Enum.AddOnRestrictionType.Chat = 5
		C_RestrictedActions = {}
		assert(diagnostic:IsRuntimeRestrictionTypeActive("chat") == false)
		C_RestrictedActions = nil
		assert(diagnostic:IsRuntimeRestrictionTypeActive("chat") == false)
		Enum.AddOnRestrictionType, C_RestrictedActions = originalRestrictionTypes, originalRestrictedActions
		-- SetUserWaypoint returns boolean wasSet (Retail/Forever generated API).
		-- Exercise the real adapter without replacing any global in live tests.
		local originalMap, originalPoint, originalTrack = C_Map, UiMapPoint, C_SuperTrack
		local native = { mode = "accept", point = { uiMapID = 7 }, tracks = 0, writes = 0, canSet = true }
		UiMapPoint = { CreateFromCoordinates = function(mapID, x, y) return { uiMapID = mapID, x = x, y = y } end }
		C_Map = {
			CanSetUserWaypointOnMap = function() return native.canSet end,
			SetUserWaypoint = function(point)
				native.writes = native.writes + 1
				if native.mode == "throw" then error("native waypoint rejected") end
				if native.mode == "secret" then return secret end
				if native.mode == "inaccessible" then return inaccessible end
				if native.mode == "missing" then return nil end
				if native.mode == "reject" then return false end
				native.point = point
				return true
			end,
		}
		C_SuperTrack = { SetSuperTrackedUserWaypoint = function() native.tracks = native.tracks + 1 end }
		local waypoint = setmetatable({ runtimeStateStore = nil, isEnabled = true, IsWorkBlocked = function() return false end }, { __index = addon })
		for _, mode in ipairs({ "accept", "reject", "throw", "secret", "inaccessible", "missing" }) do
			native.mode, native.point, native.tracks, native.writes = mode, { uiMapID = 7 }, 0, 0
			assert(waypoint:CreateBlizzardWaypoint(84, 25, 50) == (mode == "accept"), mode)
			assert(native.writes == 1 and native.tracks == (mode == "accept" and 1 or 0), mode)
			assert(native.point.uiMapID == (mode == "accept" and 84 or 7), "rejection must retain but never track the old pin")
			assert(waypoint:GetRuntimeWorkStateStore().pendingWaypointIntent == nil)
		end
		native.canSet, native.writes = secret, 0
		assert(waypoint:CreateBlizzardWaypoint(84, 25, 50) == false and native.writes == 0)
		native.canSet, C_Map.SetUserWaypoint = true, nil
		assert(waypoint:CreateBlizzardWaypoint(84, 25, 50) == false and native.tracks == 0)
		C_Map, UiMapPoint, C_SuperTrack = originalMap, originalPoint, originalTrack
		do
			local savedClass, savedColors, savedCustom = UnitClass, RAID_CLASS_COLORS, CUSTOM_CLASS_COLORS
			local savedEnabled = addon.isEnabled
			local ok, err = pcall(function()
				local class = "MAGE"
				UnitClass = function(unit) assert(unit == "player"); return "Mage", class end
				local color = { r = 0.25, g = 0.5, b = 1 }
				RAID_CLASS_COLORS = { MAGE = color }
				CUSTOM_CLASS_COLORS = setmetatable({}, { __index = function() error("custom palette must not be read") end })
				addon.isEnabled = false
				local read = addon.API.GetPlayerNameplatePreviewClassColor
				local r, g, b = read()
				assert(r == 0.25 and g == 0.5 and b == 1, "disabled QT settings still use the native class palette")
				for _, value in ipairs({ secret, inaccessible, false, "", "Mage", "MAGE MAGE" }) do
					class = value
					assert(read() == nil, "invalid classes must not index a shared palette")
				end
				class = "MAGE"
				for _, value in ipairs({ secret, inaccessible, false }) do
					RAID_CLASS_COLORS.MAGE = value
					assert(read() == nil)
				end
				RAID_CLASS_COLORS.MAGE = color
				for _, key in ipairs({ "r", "g", "b" }) do
					local saved = color[key]
					for _, value in ipairs({ secret, inaccessible, false, -0.1, 1.1, math.huge, 0 / 0 }) do
						color[key] = value
						assert(read() == nil, "invalid color components must not escape")
					end
					color[key] = nil
					assert(read() == nil)
					color[key] = saved
				end
				local reads = inaccessibleReads
				RAID_CLASS_COLORS = inaccessible
				assert(read() == nil and inaccessibleReads == reads)
				RAID_CLASS_COLORS = nil
				assert(read() == nil)
				RAID_CLASS_COLORS = { MAGE = color }
				UnitClass = function() error("class unavailable") end
				assert(read() == nil)
				UnitClass = nil
				assert(read() == nil)
			end)
			UnitClass, RAID_CLASS_COLORS, CUSTOM_CLASS_COLORS = savedClass, savedColors, savedCustom
			addon.isEnabled = savedEnabled
			assert(ok, err)
		end
		do
			-- Native settings links hand only a category ID and localized label to
			-- Blizzard; they never edit the setting or depend on QT runtime enablement.
			local savedSettings, savedLabel = Settings, UNIT_NAMEPLATES_FRIENDLY_PLAYER_SHOW_ONLY_NAME
			local savedBlocked, savedEnabled = addon.IsWorkBlocked, addon.isEnabled
			local ok, err = pcall(function()
				local blocked, opened = false, nil
				addon.IsWorkBlocked = function(_, kind)
					assert(kind == "foreign_frame_mutation")
					return blocked
				end
				addon.isEnabled = false
				UNIT_NAMEPLATES_FRIENDLY_PLAYER_SHOW_ONLY_NAME = "Only show names"
				local native = {
					NAMEPLATE_OPTIONS_CATEGORY_ID = 37,
					OpenToCategory = function(id, label) opened = { id, label } end,
				}
				Settings = native
				local open = addon.API.OpenNativeFriendlyNameplateSettings
				assert(open() and opened[1] == 37 and opened[2] == UNIT_NAMEPLATES_FRIENDLY_PLAYER_SHOW_ONLY_NAME)
				blocked, opened = true, nil
				assert(not open() and opened == nil, "restricted settings navigation must do nothing")
				blocked = false
				for _, value in ipairs({ secret, inaccessible, "" }) do
					UNIT_NAMEPLATES_FRIENDLY_PLAYER_SHOW_ONLY_NAME, opened = value, nil
					assert(open() and opened[1] == 37 and opened[2] == nil)
				end
				for _, value in ipairs({ secret, inaccessible, false, 0, -1, 1.5, math.huge, 0 / 0 }) do
					native.NAMEPLATE_OPTIONS_CATEGORY_ID, opened = value, nil
					assert(not open() and opened == nil, "invalid category must not cross the native boundary")
				end
				native.NAMEPLATE_OPTIONS_CATEGORY_ID = nil
				assert(not open())
				native.NAMEPLATE_OPTIONS_CATEGORY_ID = 37
				for _, value in ipairs({ secret, inaccessible, false }) do
					native.OpenToCategory = value
					assert(not open())
				end
				native.OpenToCategory = function() error("settings unavailable") end
				assert(not open(), "native failure must remain local to the link")
				local reads = inaccessibleReads
				Settings = inaccessible
				assert(not open() and inaccessibleReads == reads)
				Settings = nil
				assert(not open())
			end)
			Settings, UNIT_NAMEPLATES_FRIENDLY_PLAYER_SHOW_ONLY_NAME = savedSettings, savedLabel
			addon.IsWorkBlocked, addon.isEnabled = savedBlocked, savedEnabled
			assert(ok, err)
		end
		-- New QoL adapters use native public queries without collapsing unknown
		-- or restricted values into negative character-completion evidence.
		do
			local savedLog, savedSettings, savedMenu = C_QuestLog, Settings, Menu
			local savedFocus, savedRestricted, savedBlocked = GetCurrentKeyBoardFocus, addon.IsRuntimeRestricted, addon.IsWorkBlocked
			local blocked, active, repeatable, completed = false, false, false, false
			addon.IsRuntimeRestricted = function() return blocked end
			addon.IsWorkBlocked = function() return blocked end
			C_QuestLog = {
				IsOnQuest = function() return active end,
				IsRepeatableQuest = function() return repeatable end,
				IsQuestFlaggedCompleted = function() return completed end,
				IsQuestFlaggedCompletedOnAccount = function() error("account completion is not character completion") end,
			}
			local read = addon.API.GetCharacterQuestHistoryStatus
			assert(read(12345) == "incomplete")
			completed = true; assert(read(12345) == "completed")
			repeatable = true; assert(read(12345) == "repeatable")
			active = true; assert(read(12345) == "active")
			active, repeatable = false, false
			for _, value in ipairs({ secret, inaccessible, "false" }) do
				completed = value; assert(read(12345) == "unknown")
			end
			completed = nil; assert(read(12345) == "unknown")
			completed, blocked = true, true; assert(read(12345) == "completed")
			blocked = false
			C_QuestLog = inaccessible; assert(read(12345) == "unknown")
			C_QuestLog = {}; assert(read(12345) == "unknown")
			assert(read(-1) == "unknown")
			assert(read(1.5) == "unknown" and read(0) == "unknown" and read(1000000001) == "unknown")
			local opened
			Settings = { KEYBINDINGS_CATEGORY_ID = 22, OpenToCategory = function(id, header) opened = { id, header } end }
			assert(addon.API.OpenKeyBindings() and opened[1] == 22 and opened[2] == "QuestTogether")
			blocked, opened = true, nil
			assert(not addon.API.OpenKeyBindings() and opened == nil)
			blocked = false
			local ownFrame = { IsForbidden = function() return false end, IsProtected = function() return false end }
			local editFocus, menuOpen
			GetCurrentKeyBoardFocus = function() return editFocus end
			Menu = { GetManager = function() return { IsAnyMenuOpen = function() return menuOpen == true end } end }
			assert(not addon.API.IsPartyQuestKeyboardInputBlocked(ownFrame))
			menuOpen = true; assert(addon.API.IsPartyQuestKeyboardInputBlocked(ownFrame))
			menuOpen, editFocus = false, ownFrame; assert(addon.API.IsPartyQuestKeyboardInputBlocked(ownFrame))
			C_QuestLog, Settings, Menu = savedLog, savedSettings, savedMenu
			GetCurrentKeyBoardFocus, addon.IsRuntimeRestricted, addon.IsWorkBlocked = savedFocus, savedRestricted, savedBlocked
		end
		do
			-- Offline native contracts: readable combat progress never changes
			-- selection and unknown/secret observations cannot become progress.
			local savedLog, savedTitle, savedCount = C_QuestLog, GetQuestLogTitle, GetNumQuestLeaderBoards
			local savedObjective, savedPercent, savedCombat = GetQuestObjectiveInfo, GetQuestProgressBarPercent, InCombatLockdown
			local savedBlocked = addon.IsWorkBlocked
			local ok, err = pcall(function()
				local blocked, count = false, 1
				local rows = { { text = "Wolves slain: 3/5", type = "monster", finished = false, numFulfilled = 3, numRequired = 5 } }
				InCombatLockdown = function() return true end
				addon.IsWorkBlocked = function(_, kind)
					if kind == "quest_progress_read" or kind == "quest_snapshot_refresh" then return blocked end
					return true
				end
				GetQuestLogTitle, GetQuestObjectiveInfo = nil, nil
				C_QuestLog = {
					GetInfo = function(index) return { questID = index == 7 and 12345 or 54321, title = "Wolf Hunt" } end,
					GetNumQuestLogEntries = function() return 7 end,
					GetQuestObjectives = function(id) assert(id == 12345); return rows end,
					IsComplete = function() return false end,
					ReadyForTurnIn = function() return false end,
				}
				GetNumQuestLeaderBoards = function() return count end
				local observed = addon:GetReadableQuestProgress(12345)
				assert(observed and observed.objectives[1].current == 3 and observed.isReadyForTurnIn == false)
				GetNumQuestLeaderBoards = nil
				assert(addon:GetReadableQuestProgress(12345).objectives[1].required == 5, "native objective array supplies missing legacy count")
				GetNumQuestLeaderBoards = function() return count end
				for _, value in ipairs({ secret, inaccessible, -1, 101, 1.5 }) do
					count = value; assert(addon:GetReadableQuestProgress(12345) == nil)
				end
				count = nil; assert(addon:GetReadableQuestProgress(12345) == nil)
				count = 1
				rows[1].text = secret; assert(addon:GetReadableQuestProgress(12345) == nil)
				rows[1].text, rows[1].type = "Area explored", "progressbar"
				GetQuestProgressBarPercent = function() return secret end
				assert(addon:GetReadableQuestProgress(12345).objectives[1].current == nil)
				GetQuestProgressBarPercent = function() return 63 end
				assert(addon:GetReadableQuestProgress(12345).objectives[1].current == 63)
				rows = inaccessible; assert(addon:GetReadableQuestProgress(12345) == nil)
				blocked = true
				C_QuestLog.GetInfo = function() error("blocked reads must not reach native API") end
				assert(addon:GetReadableQuestProgress(12345) == nil)
			end)
			C_QuestLog, GetQuestLogTitle, GetNumQuestLeaderBoards = savedLog, savedTitle, savedCount
			GetQuestObjectiveInfo, GetQuestProgressBarPercent, InCombatLockdown = savedObjective, savedPercent, savedCombat
			addon.IsWorkBlocked = savedBlocked
			assert(ok, err)
		end
		print("Offline " .. client .. " quest API contract checks passed.")
	end
end
