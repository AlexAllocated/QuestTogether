-- SPDX-License-Identifier: GPL-3.0-only
-- The soundtrack owns the clock. Each shot places printed sprites from fixed
-- texture sheets, so sliding a wrapper never changes a visible texture's file.
local _, namespace = ...
local Addon = _G.QuestTogether
local picture = namespace.commercialPicture
local directory = "Interface\\AddOns\\QuestTogether\\Media\\LoginAnnouncements\\Regional\\"
local digits = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local values = {}
for index = 1, #digits do values[digits:byte(index)] = index - 1 end

local function number(code, offset, count)
	local value = 0
	for i = offset, offset + count - 1 do value = value * 64 + values[code:byte(i)] end
	return value
end

local function tile(view, id)
	local part = view.tiles[id]
	if part then return part end
	local code, i = picture.tiles, 1 + (id - 1) * 10
	local page = number(code, i, 2)
	local u, v = number(code, i + 2, 2), number(code, i + 4, 2)
	local w, h = number(code, i + 6, 1), number(code, i + 7, 1)
	local sheet = picture.pages[page]
	part = {page, u/sheet[2], (u+w)/sheet[2], v/sheet[3], (v+h)/sheet[3],
		w, h, number(code, i + 8, 1), number(code, i + 9, 1)}
	view.tiles[id] = part
	return part
end

local function sprite(view, id)
	local image = view.images[id]
	if image then return image end
	local code = picture.images[id]
	local w, h = number(code, 1, 2), number(code, 3, 2)
	local cols = math.ceil(w / picture.cell)
	image = {width=w, height=h}
	for pos = 5, #code, 3 do
		local partID = number(code, pos, 3)
		if partID ~= 0 then
			local part = tile(view, partID)
			local cell = (pos - 5) / 3
			image[#image + 1] = {part, (cell % cols) * picture.cell + part[8],
				math.floor(cell / cols) * picture.cell + part[9]}
		end
	end
	view.images[id] = image
	return image
end

local function texture(addon, parent, name, layer, sublevel)
	local r = addon:CallOwnedUI(parent, "CreateTexture", nil, layer, nil, sublevel)
	if r.SetSnapToPixelGrid then addon:CallOwnedUI(r, "SetSnapToPixelGrid", false) end
	if r.SetTexelSnappingBias then addon:CallOwnedUI(r, "SetTexelSnappingBias", 0) end
	if r.SetBlockingLoadsRequested then addon:CallOwnedUI(r, "SetBlockingLoadsRequested", true) end
	addon:CallOwnedUI(r, "SetTexture", directory .. name .. ".blp")
	return r
end

local function slotFor(addon, view, index)
	local slot = view.slots[index]
	if not slot then
		local frame = addon:CreateOwnedUIFrame(addon.CreateReleaseNotesUIFrame, "Frame", view.canvas)
		addon:CallOwnedUI(frame, "SetFrameLevel", view.level + index)
		addon:CallOwnedUI(frame, "SetSize", 1, 1)
		slot = {frame=frame, pools={}, active={}}
		view.slots[index] = slot
	end
	return slot
end

local function maskFor(addon, slot)
	if not slot.mask then
		slot.mask = addon:CallOwnedUI(slot.frame, "CreateMaskTexture", nil, "ARTWORK")
		addon:CallOwnedUI(slot.mask, "SetTexture", directory .. "TearMask.blp", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		addon:CallOwnedUI(slot.mask, "SetSize", 2304, 720)
	end
	return slot.mask
end

local function paintSlot(addon, view, index, op, masked, edge)
	local slot = slotFor(addon, view, index)
	local id = view.roles[op[1]]
	local image = sprite(view, id)
	local scale = op[4] / image.width
	local aspect = op[5] / (image.height * scale)
	local angle, alpha = op[6] or 0, op[7] or 1
	local red, green, blue = op[8] or 1, op[9] or 1, op[10] or 1
	local frame = slot.frame
	if not slot.shown then addon:CallOwnedUI(frame, "Show"); slot.shown = true end
	if slot.scale ~= scale then addon:CallOwnedUI(frame, "SetScale", scale) end
	local cx, cy = (op[2] + op[4]/2)/scale, -(op[3] + op[5]/2)/scale
	if slot.cx ~= cx or slot.cy ~= cy then
		addon:CallOwnedUI(frame, "SetPoint", "CENTER", view.canvas, "TOPLEFT", cx, cy)
	end
	if slot.alpha ~= alpha then addon:CallOwnedUI(frame, "SetAlpha", alpha) end
	slot.scale, slot.cx, slot.cy, slot.alpha = scale, cx, cy, alpha
	if masked then
		local mask = maskFor(addon, slot)
		addon:CallOwnedUI(mask, "SetPoint", "TOPLEFT", view.canvas, "TOPLEFT", edge - 1250, 0)
	end
	if slot.id == id and slot.angle == angle and slot.aspect == aspect and slot.masked == masked
		and slot.red == red and slot.green == green and slot.blue == blue then return end
	local co, si = math.cos(angle), math.sin(angle)
	local counts, old, active = {}, slot.active, {}
	for _, chunk in ipairs(image) do
		local part, x, y = chunk[1], chunk[2], chunk[3]
		local page = part[1]
		local key = masked and -page or page
		local pool = slot.pools[key]
		if not pool then pool = {}; slot.pools[key] = pool end
		local n = (counts[key] or 0) + 1
		counts[key] = n
		local state = pool[n]
		if not state then
			local r = texture(addon, frame, picture.pages[page][1], "ARTWORK", 0)
			if masked then addon:CallOwnedUI(r, "AddMaskTexture", slot.mask) end
			state = {region=r}
			pool[n] = state
		end
		local region = state.region
		local dx = x + part[6]/2 - image.width/2
		local dy = (y + part[7]/2 - image.height/2) * aspect
		local rx, ry = co*dx + si*dy, si*dx - co*dy
		local w, h = part[6], part[7]*aspect
		if rx ~= state.x or ry ~= state.y then
			addon:CallOwnedUI(region, "SetPoint", "CENTER", frame, "CENTER", rx, ry)
			state.x, state.y = rx, ry
		end
		if w ~= state.w or h ~= state.h then
			addon:CallOwnedUI(region, "SetSize", w, h)
			state.w, state.h = w, h
		end
		if part ~= state.part then
			addon:CallOwnedUI(region, "SetTexCoord", part[2], part[3], part[4], part[5])
		end
		if state.angle ~= angle or (part ~= state.part and angle ~= 0) then
			addon:CallOwnedUI(region, "SetRotation", angle)
		end
		state.angle, state.part = angle, part
		if red ~= state.red or green ~= state.green or blue ~= state.blue then
			addon:CallOwnedUI(region, "SetVertexColor", red, green, blue)
			state.red, state.green, state.blue = red, green, blue
		end
		if not old[region] then addon:CallOwnedUI(region, "Show") end
		old[region], active[region] = nil, true
	end
	for region in pairs(old) do addon:CallOwnedUI(region, "Hide") end
	slot.active, slot.id, slot.aspect, slot.angle, slot.masked = active, id, aspect, angle, masked
	slot.red, slot.green, slot.blue = red, green, blue
end

function Addon:CreateCommercialPicture(stage)
	local canvas = stage.canvas
	local level = self:CallOwnedUI(canvas, "GetFrameLevel")
	local view = {canvas=canvas, level=level, slots={}, images={}, tiles={}, loaders={}}
	stage.picture = view
	local fx = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Frame", canvas)
	self:CallOwnedUI(fx, "SetAllPoints", canvas)
	self:CallOwnedUI(fx, "SetFrameLevel", level + 12)
	stage.pictureTop = level + 12
	view.edge = texture(self, fx, "TearEdge", "ARTWORK", 0)
	self:CallOwnedUI(view.edge, "SetSize", 2304, 720)
	self:CallOwnedUI(view.edge, "Hide")
	return fx
end

function Addon:SetCommercialPictureLocale(stage, locale)
	local view = stage.picture
	locale = picture.roles[locale] and locale or "enUS"
	if view.locale == locale then return end
	view.roles, view.locale, view.cursor = picture.roles[locale], locale, nil
	stage.pictureReady, stage.filmFrame = false, nil
	for _, slot in ipairs(view.slots) do slot.id = nil end
	view.pages = picture.localePages[locale]
	for _, page in ipairs(view.pages) do
		if not view.loaders[page] then
			local r = texture(self, view.canvas, picture.pages[page][1], "BACKGROUND", 0)
			self:CallOwnedUI(r, "SetPoint", "TOPLEFT", view.canvas, "TOPLEFT")
			self:CallOwnedUI(r, "SetSize", 1, 1)
			self:CallOwnedUI(r, "SetAlpha", 0)
			view.loaders[page] = r
		end
	end
	self:DrawCommercialPicture(stage, math.min(picture.frames - 1, math.floor(stage.position * picture.fps)))
end

function Addon:IsCommercialPictureReady(stage)
	if stage.pictureReady then return true end
	local view = stage.picture
	for _, page in ipairs(view.pages) do
		local r = view.loaders[page]
		if r.IsObjectLoaded and not self:CallOwnedUI(r, "IsObjectLoaded") then return false end
	end
	stage.pictureReady = true
	return true
end

function Addon:DrawCommercialPicture(stage, frame)
	local view, sequence = stage.picture, picture.timeline
	stage.filmFrame = frame
	local i = view.cursor
	if i and sequence[i][1] <= frame and (not sequence[i+1] or sequence[i+1][1] > frame) then return end
	if i and sequence[i+1] and sequence[i+1][1] <= frame and (not sequence[i+2] or sequence[i+2][1] > frame) then
		i = i+1
	else
		local lo, hi = 1, #sequence
		while lo < hi do
			local mid = math.floor((lo + hi + 1)/2)
			if sequence[mid][1] <= frame then lo = mid else hi = mid-1 end
		end
		i = lo
	end
	view.cursor = i
	local shot = sequence[i]
	local edge = shot[2]
	for n=3,#shot do paintSlot(self, view, n-2, shot[n], edge ~= 0 and n==4, edge) end
	for n=#shot-1,#view.slots do
		local slot = view.slots[n]
		if slot.shown then self:CallOwnedUI(slot.frame, "Hide"); slot.shown = false end
	end
	if edge ~= 0 then
		self:CallOwnedUI(view.edge, "SetPoint", "TOPLEFT", view.canvas, "TOPLEFT", edge - 1250, 0)
		self:CallOwnedUI(view.edge, "Show")
	elseif view.wiping then self:CallOwnedUI(view.edge, "Hide") end
	view.wiping = edge ~= 0
end
