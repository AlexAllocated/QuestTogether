-- SPDX-License-Identifier: GPL-3.0-only
local QT = _G.QuestTogether

-- One catalog for gratitude, quest completion, level-ups and peer reactions.
-- true/false records tested movement behavior; nil remains unverified and usable.
local catalog = {
	{ "thank", true }, { "bow", false }, { "applaud", true }, { "cheer", true },
	{ "salute", true }, { "smile", true }, { "curtsey", false }, { "drink", true },
	{ "clap", true }, { "commend", true }, { "congratulate", true }, { "dance", false },
	{ "happy", true }, { "highfive", true }, { "praise", true },
	{ "proud", true }, { "roar", true }, { "sexy", true }, { "smirk", true }, { "victory", true },
	{ "chicken", true }, -- /strut is an alias, not a second native token.
}
local tokens, moving, entries = {}, {}, {}
for _, entry in ipairs(catalog) do
	local token = entry[1]
	tokens[#tokens + 1], entries[token] = token, entry
	if entry[2] == true then moving[#moving + 1] = token end
end

-- The existing feature switches also identify the five independent pools.
local contexts = {
	"emoteOnQuestCompletion", "emoteOnNearbyPlayerQuestCompletion",
	"emoteOnLevelUp", "emoteOnNearbyPlayerLevelUp", "autoThankBuffs",
}

local function Pick(pool, random, accessible, excluded)
	if excluded then
		local allowed = {}
		for _, token in ipairs(pool) do
			if not excluded[token] then allowed[#allowed + 1] = token end
		end
		if #allowed == 0 then return nil, "empty_pool" end
		pool = allowed
	end
	if not accessible(random) or type(random) ~= "function" then return nil end
	local ok, choice = pcall(random, 1, #pool)
	if not ok or not accessible(choice) or type(choice) ~= "number"
		or choice < 1 or choice > #pool or choice % 1 ~= 0 then return nil end
	return pool[choice]
end

QT.FriendlyEmotes = {
	Contexts = contexts,
	-- Only persist opt-outs. Rebuild from known keys at the settings boundary.
	ValidateExclusions = function(addon, value)
		if type(value) ~= "table" or not addon:CanAccessTable(value) then return nil end
		local clean = {}
		for _, key in ipairs(contexts) do
			local blocked = value[key]
			if not addon:CanAccessValue(blocked) then return nil end
			if blocked ~= nil then
				if type(blocked) ~= "table" or not addon:CanAccessTable(blocked) then return nil end
				for _, token in ipairs(tokens) do
					if not addon:CanAccessValue(blocked[token]) then return nil end
					if blocked[token] == true then
						clean[key] = clean[key] or {}
						clean[key][token] = true
					end
				end
			end
		end
		return clean
	end,
	Exclusions = function(addon, key)
		local settings = addon:GetOption("emoteExclusions")
		if type(settings) == "table" then return settings[key] end
	end,
	StationaryOnly = function(token)
		return entries[token] and entries[token][2] == false
	end,
	Contains = function(token)
		return type(token) == "string" and entries[token] ~= nil
	end,
	GetTokens = function()
		local copy = {}
		for i, token in ipairs(tokens) do copy[i] = token end
		return copy
	end,
	Pick = function(random, accessible, excluded)
		return Pick(tokens, random, accessible, excluded)
	end,
	Resolve = function(token, getSpeed, random, accessible, excluded)
		if not accessible(token) or type(token) ~= "string" or not entries[token] then
			return nil, "invalid_arguments"
		end
		if excluded and excluded[token] then return nil, "excluded" end
		if entries[token][2] ~= false then return token end
		local ok, speed
		if accessible(getSpeed) and type(getSpeed) == "function" then
			ok, speed = pcall(getSpeed, "player")
		end
		if ok and accessible(speed) and type(speed) == "number" and speed == 0 then return token end
		-- Reroll before sending, never retry an emote with uncertain delivery.
		local replacement, reason = Pick(moving, random, accessible, excluded)
		if not replacement then return nil, reason or "random_unavailable" end
		return replacement
	end,
}
