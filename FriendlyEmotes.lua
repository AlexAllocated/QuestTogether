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

local function Pick(pool, random, accessible)
	if not accessible(random) or type(random) ~= "function" then return nil end
	local ok, choice = pcall(random, 1, #pool)
	if not ok or not accessible(choice) or type(choice) ~= "number"
		or choice < 1 or choice > #pool or choice % 1 ~= 0 then return nil end
	return pool[choice]
end

QT.FriendlyEmotes = {
	Contains = function(token)
		return type(token) == "string" and entries[token] ~= nil
	end,
	GetTokens = function()
		local copy = {}
		for i, token in ipairs(tokens) do copy[i] = token end
		return copy
	end,
	Pick = function(random, accessible)
		return Pick(tokens, random, accessible)
	end,
	Resolve = function(token, getSpeed, random, accessible)
		if not accessible(token) or type(token) ~= "string" or not entries[token] then
			return nil, "invalid_arguments"
		end
		if entries[token][2] ~= false then return token end
		local ok, speed
		if accessible(getSpeed) and type(getSpeed) == "function" then
			ok, speed = pcall(getSpeed, "player")
		end
		if ok and accessible(speed) and type(speed) == "number" and speed == 0 then return token end
		-- Reroll before sending, never retry an emote with uncertain delivery.
		local replacement = Pick(moving, random, accessible)
		if not replacement then return nil, "random_unavailable" end
		return replacement
	end,
}
