-- SPDX-License-Identifier: GPL-3.0-only
-- Read the same data as GameTooltip:SetQuestPartyProgress without creating or
-- modifying a Blizzard tooltip. Native text stays separate from QT peer facts.
local QT = _G.QuestTogether
function QT:CreatePartyQuestNativeAdapter(native)
	local addon = self
	local function Field(row, key)
		local value = row[key]
		if not addon:CanAccessValue(value) then return nil end
		if value ~= nil then return value end
		local args = row.args
		if not addon:CanAccessTable(args) then return nil end
		for i = 1, math.min(#args, 32) do
			local arg = args[i]
			if addon:CanAccessTable(arg) and addon:CanAccessValue(arg.field) and arg.field == key then
				for _, kind in ipairs({ "stringVal", "intVal", "floatVal", "boolVal" }) do
					value = arg[kind]
					if not addon:CanAccessValue(value) then return nil end
					if value ~= nil then return value end
				end
			end
		end
	end
	local function Text(value)
		if not addon:CanAccessValue(value) or type(value) ~= "string" or #value > 4096 then return nil end
		value = addon:CleanQuestCompareObjectiveText(value)
		return value ~= "" and value or nil
	end
	local function Read(id)
		id = addon:NormalizeQuestID(id)
		if not id or addon:IsWorkBlocked("quest_progress_read") then return nil end
		local getter, types = native.GetQuestPartyProgress, native.LineTypes
		if not addon:CanAccessValue(getter) or type(getter) ~= "function" or not addon:CanAccessTable(types)
			or not addon:CanAccessValue(types.QuestPlayer) or type(types.QuestPlayer) ~= "number" then return nil end
		local data = getter(id, true, true)
		if not addon:CanAccessTable(data) or not addon:CanAccessTable(data.lines) or #data.lines > 256 then return nil end
		local blocks, current = {}, nil
		for i = 1, #data.lines do
			local line = data.lines[i]
			if not addon:CanAccessTable(line) then current = nil
			else
				local kind, text = Field(line, "type"), Text(Field(line, "leftText"))
				if kind == types.QuestPlayer then
					current = text and { name = text, lines = {} } or nil
					if current then blocks[#blocks + 1] = current end
				elseif kind == nil or kind == types.QuestTitle then current = nil
				elseif current and text then
					local right = Text(Field(line, "rightText"))
					current.lines[#current.lines + 1] = right and (text .. "  " .. right) or text
				end
			end
		end
		return blocks
	end
	return function(id)
		local ok, result = pcall(Read, id)
		if not ok then addon:RecordDiagnosticError("party_quest_native", result); return nil end
		return result
	end
end
QT.API.GetNativePartyQuestProgress = QT:CreatePartyQuestNativeAdapter({
	GetQuestPartyProgress = QT:CanAccessTable(C_TooltipInfo) and C_TooltipInfo.GetQuestPartyProgress,
	LineTypes = QT:CanAccessTable(Enum) and Enum.TooltipDataLineType,
})
