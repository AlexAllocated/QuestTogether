-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether
QT:RegisterFeature({
	name = "Maps", depends = { "Locations", "Party", "Settings" },
	start = function(f, a)
		local function invalidate()
			a:WakeFeature("Maps","RefreshPlayerLocationPins")
			a:WakeFeature("Maps","RefreshPartyMapPins")
		end
		f:On("Locations","position",invalidate)
		f:On("Party","roster",invalidate)
		f:On("Settings","visibility",invalidate)
		-- The native map can be opened by other addons. One visibility
		-- observation wakes the surfaces on either edge, including cleanup.
		local publish = f:Store("visible", not a.API.IsWorldMapVisible or a.API.IsWorldMapVisible() == true)
		local open = f:Select("Maps", "visible")
		local function poll(host)
			publish(not host.API.IsWorldMapVisible or host.API.IsWorldMapVisible() == true)
			return open() or host.mapDataControlState and host.mapDataControlState.shown
		end
		local function active(host, now)
			if open() or host.partyMapPinState and host.partyMapPinState.context then return now + .2 end
		end
		local function grouped(host, now)
			if #(host.partyMemberOrder or {}) > 1 then return now + .2 end
		end
		f:On("Maps", "visible", invalidate)
		f:On("Party", "roster", function() a:WakeFeature("Maps", "RefreshPartyWaypointPins") end)
		a:WatchFeature(f, "RefreshQuestTogetherMapControl", .2, poll, .2)
		a:WatchFeature(f, "RefreshPartyWaypointPins", grouped, nil, .2)
		a:WatchFeature(f, "RefreshPlayerLocationPins", function(host, now)
			local model = host.playerLocationState
			return now + ((open() or model and next(model.peers) or host.locationPinState) and .2 or 1)
		end, nil, .2)
		a:WatchFeature(f, "RefreshPartyMapPins", active, nil, .2)
		a:WatchFeature(f, "UpdatePartyMapHover", active, function(host)
			return host.partyMapPinState and host.partyMapPinState.context
		end, .2)
		f:On("Maps", "visible", function() a:WakeFeature("Maps", "UpdatePartyMapHover") end)
		a:WatchFeature(f,"RefreshWorldMapOverlayGeometry",function(host,now)
			local state=host.mapOverlayFocusState
			if state and next(state.surfaces) then return now end
		end)
		a:WatchFeature(f,"RetireUnavailablePartyMapPins",function(host,now)
			if host.partyMapPinState and host.partyMapPinState.context then return now end
		end)
		a:WatchFeature(f,"RefreshMinimapLocationGeometry",function(host,now)
			local s=host.locationPinState
			local surface=s and s.surfaces.minimap
			if surface and not surface.retired and surface.pins[1] and surface.pins[1].name then return now end
		end)
		a:WatchFeature(f,"UpdatePlayerLocationHover",function(host,now)
			local s = host.locationPinState
			local map = s and s.surfaces.map
			if s and s.locationHover or host.gamepadMap and (host.gamepadMap.cursor
				or map and not map.retired and map.pins[1] and (map.pins[1].name or map.pins[1].cluster)) then
				return now+.05
			end
		end)
	end,
	stop = function(a)
		if a.HidePartyMapPins then a:HidePartyMapPins() end
		a:HideQuestTogetherMapControl()
		if a.HidePlayerLocationPins then a:HidePlayerLocationPins() end
	end,
})
