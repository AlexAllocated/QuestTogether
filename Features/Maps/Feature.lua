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
		a:WatchFeature(f,"RefreshQuestTogetherMapControl",.2,nil,.2)
		a:WatchFeature(f,"RefreshPartyWaypointPins",.2,nil,.2)
		a:WatchFeature(f,"RefreshPlayerLocationPins",.2,nil,.2)
		a:WatchFeature(f,"RefreshPartyMapPins",.2,nil,.2)
		a:WatchFeature(f,"UpdatePartyMapHover",.2,function(host) return host.partyMapPinState end,.2)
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
			if host.locationPinState then return now+.05 end
		end)
	end,
	stop = function(a)
		if a.HidePartyMapPins then a:HidePartyMapPins() end
		a:HideQuestTogetherMapControl()
		if a.HidePlayerLocationPins then a:HidePlayerLocationPins() end
	end,
})
