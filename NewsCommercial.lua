-- The approved 30 fps edit is choreographed on QT-owned regions. One clock
-- drives all shots against the original music and sound-effects mix.
local Addon = _G.QuestTogether
local art = Addon.newsCommercialArt
local media = "Interface\\AddOns\\QuestTogether\\Media\\LoginAnnouncements\\Snap"
local commercial = "Interface\\AddOns\\QuestTogether\\Media\\LoginAnnouncements\\Commercial"
local audio = Addon.newsCommercialAudio
local audioPrefix = commercial .. "Audio\\" .. audio.prefix
local music = audioPrefix .. "CommercialScore.ogg"
local layers = { "Base", "Shift", "Ctrl", "Alt" }
local beatSeconds = 60 / 128
local introFrames = audio.introFrames
local totalFrames = introFrames + audio.filmFrames
local duration = totalFrames / 30
local L = Addon.Translate
local joins = { 2.58, 11.62, 13.82 }
local focus = art.snapFocus

local function smooth(value)
	value = math.min(1, math.max(0, value))
	return value * value * (3 - 2 * value)
end

local function sprite(addon, parent, layer, order, file, coords)
	local region = addon:CallOwnedUI(parent, "CreateTexture", nil, layer, nil, order)
	if type(addon:GetAccessibleFrameMember(region, "SetSnapToPixelGrid")) == "function" then
		addon:CallOwnedUI(region, "SetSnapToPixelGrid", false)
		addon:CallOwnedUI(region, "SetTexelSnappingBias", 0)
	end
	if file then addon:CallOwnedUI(region, "SetTexture", media .. file) end
	if coords then addon:CallOwnedUI(region, "SetTexCoord", unpack(coords)) end
	return region
end

local function place(addon, canvas, region, x, y, width, height)
	if region.sceneX ~= x or region.sceneY ~= y then
		addon:CallOwnedUI(region, "SetPoint", "TOPLEFT", canvas, "TOPLEFT", x, -y)
		region.sceneX, region.sceneY = x, y
	end
	if region.sceneWidth ~= width or region.sceneHeight ~= height then
		addon:CallOwnedUI(region, "SetSize", width, height)
		region.sceneWidth, region.sceneHeight = width, height
	end
end

local function visible(addon, region, show)
	if region.sceneVisible ~= show then
		addon:CallOwnedUI(region, show and "Show" or "Hide")
		region.sceneVisible = show
	end
end

local function atlasSprite(addon, region, prefix, uv)
	if region.cell == uv then return end
	local path = commercial .. prefix .. uv[1] .. ".blp"
	if region.sheetPath ~= path then
		addon:CallOwnedUI(region, "SetTexture", path)
		region.sheetPath = path
	end
	addon:CallOwnedUI(region, "SetTexCoord", uv[2], uv[3], uv[4], uv[5])
	region.cell = uv
end

local function createUnwrapTiles(addon, canvas, reveal, layer)
	local function tile(order, sheet)
		local region = sprite(addon, canvas, order < 8 and "ARTWORK" or "OVERLAY", order < 8 and order or order - 8)
		region.sheetPath = commercial .. reveal.prefix .. sheet .. ".blp"
		addon:CallOwnedUI(region, "SetTexture", region.sheetPath)
		visible(addon, region, false)
		return region
	end
	local function staticSheet(id)
		return reveal.cells[reveal.placements[id][1]][1]
	end
	local tiles = {tile(2, staticSheet(reveal.stock[layer]))}
	for _, slot in ipairs(reveal.slots) do
		tiles[#tiles + 1] = tile(slot[1], slot[2])
	end
	tiles[#tiles + 1] = tile(9, staticSheet(reveal.header[layer]))
	return tiles
end

local function drawUnwrap(addon, canvas, reveal, tiles, layer, pose, x, y, scale)
	local function paint(region, id)
		visible(addon, region, id ~= nil and id ~= 0)
		if not id or id == 0 then return end
		local placement = reveal.placements[id]
		atlasSprite(addon, region, reveal.prefix, reveal.cells[placement[1]])
		place(addon, canvas, region, x + placement[2] * scale, y + placement[3] * scale,
			placement[4] * scale, placement[5] * scale)
		if region.unwrapAlpha ~= placement[6] then
			addon:CallOwnedUI(region, "SetAlpha", placement[6])
			region.unwrapAlpha = placement[6]
		end
	end
	local intact = pose and pose < reveal.fracture
	local frame = reveal.poses[pose]
	paint(tiles[1], intact and reveal.stock[layer] or nil)
	for slot = 1, #reveal.slots do paint(tiles[slot + 1], frame and frame[slot]) end
	paint(tiles[#tiles], intact and reveal.header[layer] or nil)
end

local function drawSnaps(addon, stage, beat, revealPose)
	local shift = smooth((beat - .48) / (joins[1] - .48))
	local ctrl = smooth((beat - 9.54) / (joins[2] - 9.54))
	local alt = smooth((beat - 11.98) / (joins[3] - 11.98))
	local unit = .424 - .049 * ctrl - .057 * alt
	local left = 151 + ((1280 - (1016 + (1 + ctrl + alt) * 720) * unit) / 2 - 151) * shift
	local top = 424 - 277.5 * unit
	local xs, ys = stage.xs, stage.ys
	xs[1], ys[1] = left, top
	xs[2], ys[2] = left + 720 * unit + 250 * (1 - shift), top + 37 * (1 - shift)
	xs[3], ys[3] = left + 1440 * unit + 675 * (1 - ctrl), top + 74 * (1 - ctrl) + 18 * math.sin(ctrl * math.pi)
	xs[4], ys[4] = left + 2160 * unit + 688 * (1 - alt), top - 72 * (1 - alt) - 13 * math.sin(alt * math.pi)

	local dock = 1
	while joins[dock] and beat >= joins[dock] do dock = dock + 1 end
	local cue = #focus
	while beat < focus[cue][1] and cue > 1 do cue = cue - 1 end
	local active, prior = focus[cue][2], focus[math.max(1, cue - 1)][2]
	local remaining = math.max(0, 1 - (beat - focus[cue][1]) * beatSeconds / .20) ^ 2
	local shown = beat >= 11.98 and 4 or beat >= 9.54 and 3 or 2
	local canvas, tabX, tabY = stage.snapCanvas, stage.tabX, stage.tabY
	for index, bar in ipairs(stage.bars) do
		visible(addon, bar, index <= shown and (revealPose == nil or revealPose >= art.unwrap.fracture))
		if index <= shown then
			local pose = art.poses[dock][layers[index]]
			local plate = art.sprites[pose[1]]
			if bar.plate ~= plate then
				if bar.sheet ~= plate[1] then
					addon:CallOwnedUI(bar, "SetTexture", media .. "Layers" .. plate[1] .. ".blp")
					bar.sheet = plate[1]
				end
				addon:CallOwnedUI(bar, "SetTexCoord", plate[2], plate[3], plate[4], plate[5])
				bar.plate = plate
			end
			place(addon, canvas, bar, xs[index] + pose[2] * unit, ys[index] + pose[3] * unit, plate[6] * unit, plate[7] * unit)
			tabX[index], tabY[index] = xs[index] + pose[4] * unit, ys[index] + pose[5] * unit
		end
	end
	if stage.unwrapPose ~= revealPose then
		for layer = 1, 2 do
			drawUnwrap(addon, canvas, art.unwrap, stage.unwrapTiles[layer], layer, revealPose, xs[layer], ys[layer], 4 * unit)
		end
		stage.unwrapPose = revealPose
	end
	visible(addon, stage.glow, revealPose == nil)
	visible(addon, stage.tab, revealPose == nil)
	local glow = art.glow
	local x = xs[active] + (xs[prior] - xs[active]) * remaining
	local y = ys[active] + (ys[prior] - ys[active]) * remaining
	place(addon, canvas, stage.glow, x + glow[1] * unit, y + glow[2] * unit, glow[3] * unit, glow[4] * unit)
	local pulse = .5 + .5 * math.cos(beat * beatSeconds * math.pi / glow[7])
	addon:CallOwnedUI(stage.glow, "SetAlpha", glow[6] + (glow[5] - glow[6]) * pulse)
	place(addon, canvas, stage.tab, tabX[active] + (tabX[prior] - tabX[active]) * remaining,
		tabY[active] + (tabY[prior] - tabY[active]) * remaining, 68 * unit, 88 * unit)
	for index, badge in ipairs(stage.badges) do
		visible(addon, badge, revealPose == nil)
		if revealPose == nil then
			local alpha = smooth(beat / .48)
			if badge.entranceAlpha ~= alpha then
				addon:CallOwnedUI(badge, "SetAlpha", alpha)
				badge.entranceAlpha = alpha
			end
		end
		local held = index + 1 == active
		if badge.held ~= held then
			addon:CallOwnedUI(badge, "SetTexCoord", unpack(art.props[layers[index + 1] .. (held and "Down" or "Up")]))
			place(addon, canvas, badge, 518 + (index - 1) * 83, held and 650 or 646, 77, 46)
			badge.held = held
		end
	end
	local sinceJoin = dock > 1 and (beat - joins[dock - 1]) / .66 or 1
	visible(addon, stage.flash, sinceJoin < 1)
	if sinceJoin < 1 then
		local size = 50 * (1 + .24 * sinceJoin)
		place(addon, canvas, stage.flash, xs[dock] + 130 * unit - size / 2, ys[dock] - 157 * unit - size / 2, size, size)
		addon:CallOwnedUI(stage.flash, "SetAlpha", 1 - sinceJoin)
	end
	for index, star in ipairs(stage.glints) do
		local size = (index == 1 and 22 or 28) * (.80 + .20 * math.cos((beat + .65 * (index - 1)) * math.pi))
		place(addon, canvas, star, (index == 1 and 133 or 1182) - size / 2,
			(index == 1 and 263 or 563) - size / 2, size, size)
	end
end

local function childCanvas(addon, parent)
	local child = addon:CreateOwnedUIFrame(addon.CreateReleaseNotesUIFrame, "Frame", parent)
	addon:CallOwnedUI(child, "SetAllPoints", parent)
	return child
end

local function centered(addon, canvas, region, x, y, width, height, angle)
	place(addon, canvas, region, x - width / 2, y - height / 2, width, height)
	angle = angle or 0
	if region.angle ~= angle then
		addon:CallOwnedUI(region, "SetRotation", angle)
		region.angle = angle
	end
end

local function object(addon, stage, region, key, x, y, scale, angle)
	atlasSprite(addon, region, "Props", art.objects[art.objectIDs[key]])
	local size = art.sizes[key]
	scale = scale or 1
	centered(addon, stage.productCanvas, region, x, y, size[1] * scale, size[2] * scale, angle)
	visible(addon, region, true)
end

local function easeOut(value)
	return 1 - (1 - math.max(0, math.min(1, value))) ^ 3
end

local function title(addon, stage, key, lift)
	local center = art.headings[key]
	object(addon, stage, stage.headline, key, center[1], center[2] + lift)
end

local function drawOpening(addon, stage, beat)
	local changed = beat >= 5.6
	title(addon, stage, changed and "keyboardTitle" or "openingTitle",
		11 * (1 - easeOut((changed and beat - 5.6 or beat) / .6)))
	local age = (beat - 3) * beatSeconds
	local pose = age < 0 and 1 or math.min(#art.peel, 2 + math.floor(age / .034375))
	local scale = (783 + 14 * math.sin(beat * .23)) / 783
	local w, h = 807 * scale, (math.floor(783 * 518 / 1280 + .5) + 24) * scale
	local cx, cy = 904 + 76 * (1 - easeOut(beat / 1.1)), 362 + 6 * math.cos(beat * .44)
	local angle = math.rad(2 - 2.8 * smooth((beat - 2.5) / 6))
	local c, s = math.cos(angle), math.sin(angle)
	for i, tile in ipairs(stage.peelTiles) do
		local cell = art.peel[pose][i]
		visible(addon, tile, cell ~= 0)
		if cell ~= 0 then
			atlasSprite(addon, tile, "Props", art.objects[cell])
			local dx = (((i-1) % 8 + .5) / 8 - .5) * w
			local dy = ((math.floor((i-1) / 8) + .5) / 4 - .5) * h
			centered(addon, stage.peelCanvas, tile, cx + c * dx + s * dy, cy - s * dx + c * dy, w/8, h/4, angle)
		end
	end
end

local function drawMapping(addon, stage, t, frame)
	local cues = art.mappingFocus
	local cue = #cues
	while cue > 1 and t < cues[cue][1] do cue = cue - 1 end
	local shifted = cues[cue][2] == 2
	atlasSprite(addon, stage.backdrop, "Set", art.sets[art.setIDs[shifted and "shift" or "drop"]])
	local heading = cue == 1 and "dropTitle" or cue == 2 and "shiftTitle" or "twoHealsTitle"
	local headingAge = t - cues[math.min(cue, 3)][1]
	title(addon, stage, heading, cue == 1 and 0 or 8 * (1 - easeOut(headingAge / .55)))
	local peel = art.mapPeel
	local key = frame < peel.drop and "base-empty" or shifted and "shift-heal" or "base-heal"
	local pose = peel.frames[1 + math.max(0, frame - peel.start - peel.tear + 1)]
	if stage.mapPose ~= pose then
		local width, height = unpack(art.sizes["base-empty"])
		for i, tile in ipairs(stage.mapTiles) do
			local cell = pose and pose[i]
			visible(addon, tile, cell ~= nil and cell ~= 0)
			if cell and cell ~= 0 then
				local x, y, w, h = unpack(peel.rects[i])
				atlasSprite(addon, tile, "MapPeel", peel.cells[cell])
				place(addon, stage.productCanvas, tile, 899-width/2+x, 380-height/2+y, w, h)
			end
		end
		stage.mapPose = pose
	end
	if pose then visible(addon, stage.product, false)
	else object(addon, stage, stage.product, key, 899, 380) end
	local tx = 899 + 549 * (art.keyF[1] - .5)
	local ty = 380 + (art.sizes[key][2] - 24) * (art.keyF[2] - .5)
	local dragging = frame >= peel.dragStart and frame < peel.drop
	visible(addon, stage.dragIcon, dragging)
	visible(addon, stage.cursor, frame >= peel.dragStart and frame < peel.cursorEnd)
	if dragging then
		local q = smooth((frame-peel.dragStart)/(peel.drop-peel.dragStart))
		local x, y = 95+(tx-95)*q, 471+(ty-471)*q-94*math.sin(math.pi*q)
		object(addon, stage, stage.dragIcon, "rejuvenation", x, y)
		object(addon, stage, stage.cursor, "cursor", x+26.5, y+28)
	elseif frame >= peel.drop and frame < peel.cursorEnd then
		local q = smooth((frame-peel.drop)/(peel.cursorEnd-peel.drop))
		object(addon, stage, stage.cursor, "cursor", tx+29.5+20*q, ty+31+24*q)
	end
	local age = cue == 1 and (frame - peel.drop) / (30 * beatSeconds) or t - cues[cue][1]
	local phase = age / .78
	visible(addon, stage.rays, phase >= 0 and phase < 1)
	if phase >= 0 and phase < 1 then
		object(addon, stage, stage.rays, "rays", tx, ty, 1 + .25 * phase)
		addon:CallOwnedUI(stage.rays, "SetAlpha", 1 - phase)
	end
end

local shots = {
	{0,"opening"}, {12,"drop"}, {24,"snap"}, {44,"pad"},
	{50,"buttercups","peanutbutter-pack"}, {52.54,"float","cherry-pack"},
	{54.86,"wired","espresso-pack"}, {56.95,"campfire","smores-pack"}, {59.3,"endcard"},
}
local sparks = {
	{{1,.914,.769}, {748,156,19},{1150,218,12},{1075,545,20},{638,515,10}},
	{{.937,.984,.851}, {1202,151,13},{625,564,11},{1109,647,10}},
	false,
	{{.984,.843,.718}, {670,180,13},{1190,158,22},{751,570,12}},
	{{.345,.192,.180}, {208,274,16},{1068,410,20},{976,192,10}},
	{{.408,.137,.231}, {208,274,16},{1068,410,20},{976,192,10}},
	{{.180,.263,.271}, {208,274,16},{1068,410,20},{976,192,10}},
	{{.325,.204,.169}, {208,274,16},{1068,410,20},{976,192,10}},
	{{.663,.376,.345}, {98,207,17},{492,170,12},{143,575,15},{1138,460,10}},
}

local function drawSwipe(addon, stage, filmFrame)
	local slice = art.swipeFrames[filmFrame]
	visible(addon, stage.wipe, slice ~= nil)
	if not slice then return end

	local outgoingID, left, right, bandID = unpack(slice)
	visible(addon, stage.outgoing, right < 1280)
	if right < 1280 then
		-- Overlap the printed tear by one pixel to keep the joint closed at
		-- fractional UI scales. The UV crop preserves the outgoing composition.
		local x = bandID > 0 and math.max(0, right - 1) or right
		local uv = art.sets[outgoingID]
		atlasSprite(addon, stage.outgoing, "Set", uv)
		addon:CallOwnedUI(stage.outgoing, "SetTexCoord", uv[2] + (uv[3] - uv[2]) * x / 1280, uv[3], uv[4], uv[5])
		place(addon, stage.wipe, stage.outgoing, x, 0, 1280 - x, 720)
	end
	visible(addon, stage.tear, bandID > 0)
	if bandID > 0 then
		atlasSprite(addon, stage.tear, "Swipe", art.swipeSprites[bandID])
		place(addon, stage.wipe, stage.tear, left, 0, right - left, 720)
	end
end

local function drawRefills(addon, stage, pose)
	local ending, x, y, w, h, thumbX, thumbW, shiftY, shiftAlpha, ctrlY, ctrlAlpha = unpack(pose)
	local function member(index, key, left, top, width, alpha, available)
		local region = stage.padMembers[index]
		local fraction = available and math.max(0, math.min(1, available / width)) or 1
		visible(addon, region, alpha > 0 and fraction > 0)
		if alpha == 0 or fraction == 0 then return end
		local cell = art.objects[art.objectIDs[key]]
		local changed = region.cell ~= cell
		atlasSprite(addon, region, "Props", cell)
		if region.refillCrop ~= fraction or changed then
			addon:CallOwnedUI(region, "SetTexCoord", cell[2], cell[2] + (cell[3]-cell[2])*fraction, cell[4], cell[5])
			region.refillCrop = fraction
		end
		place(addon, stage.productCanvas, region, left, top, width*fraction, h)
		if region.refillAlpha ~= alpha then
			addon:CallOwnedUI(region, "SetAlpha", alpha)
			region.refillAlpha = alpha
		end
	end
	member(1, ending == 1 and "padBaseEnd" or "padBaseMiddle", x, y, w, 1)
	member(2, ending == 2 and "padShiftEnd" or "padShiftMiddle", x+w, shiftY, w, shiftAlpha, thumbX-x-w)
	member(3, "padCtrlEnd", x+2*w, ctrlY, w, ctrlAlpha, thumbX-x-2*w)
	member(4, "padThumb", thumbX, y, thumbW, 1)
end

local function drawTartarus(addon, stage, beat, tick)
	local reveal = art.padUnwrap
	local pose = reveal.timeline[tick + 1]
	local cx = 912 + 37 * (1 - easeOut(beat / .8))
	local anchor = reveal.anchor
	local scale = 616 / anchor[3]
	local x = cx - (anchor[1] + anchor[3] / 2) * scale
	local y = 365 - (anchor[2] + anchor[4] / 2) * scale
	local dockPose = art.padDocks.track[tick - art.padDocks.start + 1]
	if dockPose then
		drawRefills(addon, stage, dockPose)
	else
		for _, part in ipairs(stage.padMembers) do visible(addon, part, false) end
	end
	if pose and pose >= reveal.fracture then
		object(addon, stage, stage.product, "tartarus", cx, 365)
	else
		visible(addon, stage.product, false)
	end
	if stage.padPose ~= pose or stage.padX ~= x then
		drawUnwrap(addon, stage.productCanvas, reveal, stage.padTiles, 1, pose, x, y, scale)
		stage.padPose, stage.padX = pose, x
	end
	local q = easeOut((tick - art.padDocks.pointer) / 9)
	local tx, ty = unpack(art.padDocks.tip)
	visible(addon, stage.pointerStem, q > 0)
	visible(addon, stage.pointerBend, q > .5)
	visible(addon, stage.thumbCaption, q >= .85)
	if q > 0 then
		place(addon, stage.productCanvas, stage.pointerStem, tx-1, ty, 2, 25 * math.min(1, q*2))
	end
	if q > .5 then
		local progress = q*2 - 1
		centered(addon, stage.productCanvas, stage.pointerBend, tx-15.5*progress,
			ty+25+13*progress, math.sqrt(31^2+26^2)*progress, 2, math.atan(26/31))
	end
	if q >= .85 then object(addon, stage, stage.thumbCaption, "thumbCaption", tx-66, ty+38.5) end
end

local function draw(addon, stage, seconds)
	local frame = math.floor(seconds * 30 + .5)
	local revealTick = frame - art.unwrap.start
	local revealPose = art.unwrap.timeline[revealTick + 1]
	local storyFrame = frame
	if revealPose ~= nil then
		storyFrame = art.unwrap.start
	elseif revealTick >= art.unwrap.duration then
		storyFrame = frame - art.unwrap.duration
	end
	local padTick = storyFrame - art.padUnwrap.start
	if storyFrame >= 704 + art.padDocks.extra then
		storyFrame = storyFrame - art.padDocks.extra
	elseif storyFrame >= 704 then
		storyFrame = 703  -- Stay on the Tartarus set through both refill arrivals.
	end
	local beat = revealPose ~= nil and 24 or storyFrame / 30 / beatSeconds
	local i = #shots
	while i > 1 and beat < shots[i][1] do i = i - 1 end
	local shot = shots[i]
	local t = beat - shot[1]
	if stage.shot ~= i then
		if stage.shot == 2 then
			for _, tile in ipairs(stage.mapTiles) do visible(addon, tile, false) end
			stage.mapPose = nil
		end
		if stage.shot == 4 then
			for _, tile in ipairs(stage.padTiles) do visible(addon, tile, false) end
			stage.padPose, stage.padX = nil, nil
		end
		visible(addon, stage.snapCanvas, i == 3)
		visible(addon, stage.productCanvas, i ~= 3)
		visible(addon, stage.peelCanvas, i == 1)
		for _, prop in ipairs(stage.foreground) do visible(addon, prop, false) end
		stage.shot = i
	end
	if i == 3 then
		drawSnaps(addon, stage, t, revealPose)
	else
		local set = shot[2]
		if i == 1 and beat >= 5.6 then set = "keyboard" end
		if i ~= 2 then atlasSprite(addon, stage.backdrop, "Set", art.sets[art.setIDs[set]]) end
		if i == 1 then drawOpening(addon, stage, beat)
		elseif i == 2 then drawMapping(addon, stage, t, frame)
		elseif i == 4 then
			drawTartarus(addon, stage, t, padTick)
		elseif i < 9 then
			object(addon, stage, stage.product, shot[3], 635+100*(1-easeOut(t/.72)), 370+5*math.sin(t),
				1, math.rad(2.4*math.sin(t*.58+.7*(i-5))))
		else
			object(addon, stage, stage.product, "emblem", 310, 364, 1+9*math.exp(-1.6*t)*math.sin(4*t)/218,
				math.rad(-3+6*math.exp(-2*t)))
		end
		local stars = sparks[i]
		local pulse = i <= 4 and beat or t
		for j, star in ipairs(stage.stars) do
			local point = stars[j+1]
			visible(addon, star, point ~= nil)
			if point then
				if star.tint ~= stars then
					addon:CallOwnedUI(star, "SetVertexColor", unpack(stars[1]))
					star.tint = stars
				end
				local radius = point[3]*(.8+.2*math.cos((pulse+.65*(j-1))*math.pi))
				object(addon, stage, star, "glint", point[1], point[2], radius/30, .14*math.sin(.4*pulse+j-1))
			end
		end
	end
	drawSwipe(addon, stage, frame)
end

local function setupFilm(addon, stage)
	local canvas = childCanvas(addon, stage.canvas)
	stage.productCanvas = canvas
	stage.padTiles = createUnwrapTiles(addon, canvas, art.padUnwrap, 1)
	stage.backdrop = sprite(addon, canvas, "BACKGROUND", 0)
	addon:CallOwnedUI(stage.backdrop, "SetAllPoints", canvas)
	stage.product = sprite(addon, canvas, "ARTWORK", 0)
	stage.mapTiles = {}
	for i = 1, #art.mapPeel.rects do
		stage.mapTiles[i] = sprite(addon, canvas, "ARTWORK", 0)
		visible(addon, stage.mapTiles[i], false)
	end
	stage.headline = sprite(addon, canvas, "ARTWORK", 1)
	stage.dragIcon = sprite(addon, canvas, "ARTWORK", 2)
	stage.cursor = sprite(addon, canvas, "ARTWORK", 3)
	stage.thumbCaption = sprite(addon, canvas, "ARTWORK", 4)
	stage.rays = sprite(addon, canvas, "ARTWORK", 4)
	stage.pointerStem = sprite(addon, canvas, "ARTWORK", 4)
	stage.pointerBend = sprite(addon, canvas, "ARTWORK", 4)
	for _, line in ipairs({stage.pointerStem, stage.pointerBend}) do
		addon:CallOwnedUI(line, "SetColorTexture", 1, 241/255, 210/255, 1)
	end
	stage.foreground = {stage.product, stage.headline, stage.dragIcon, stage.cursor, stage.thumbCaption, stage.rays, stage.pointerStem, stage.pointerBend}
	stage.padMembers = {}
	for i = 1, 4 do
		local member = sprite(addon, canvas, "ARTWORK", i-1)
		stage.padMembers[i] = member
		stage.foreground[#stage.foreground+1] = member
	end
	stage.stars = {}
	for j=1,4 do stage.stars[j] = sprite(addon, canvas, "OVERLAY", 0) end
	stage.peelCanvas = childCanvas(addon, canvas)
	stage.peelTiles = {}
	for j=1,32 do stage.peelTiles[j] = sprite(addon, stage.peelCanvas, "ARTWORK", 0) end
	stage.wipe = childCanvas(addon, stage.canvas)
	addon:CallOwnedUI(stage.wipe, "SetFrameLevel", addon:CallOwnedUI(stage.peelCanvas, "GetFrameLevel") + 1)
	stage.outgoing = sprite(addon, stage.wipe, "ARTWORK", 0)
	stage.tear = sprite(addon, stage.wipe, "OVERLAY", 0)
end

local function introLine(addon, card, text, y, scale)
	local anchor = addon:CreateOwnedUIFrame(addon.CreateReleaseNotesUIFrame, "Frame", card)
	addon:CallOwnedUI(anchor, "SetPoint", "TOPLEFT", card, "TOPLEFT", 100, -y)
	addon:CallOwnedUI(anchor, "SetSize", 1080, 56)
	local label = addon:CallOwnedUI(anchor, "CreateFontString", nil, "OVERLAY", "GameFontNormalLarge")
	addon:CallOwnedUI(label, "SetPoint", "CENTER", anchor, "CENTER", 0, 0)
	addon:CallOwnedUI(label, "SetScale", scale)
	addon:CallOwnedUI(label, "SetWidth", 1080 / scale)
	addon:CallOwnedUI(label, "SetJustifyH", "CENTER")
	addon:CallOwnedUI(label, "SetTextColor", .18, .19, .18)
	addon:CallOwnedUI(label, "SetShadowColor", 0, 0, 0, 0)
	addon:CallOwnedUI(label, "SetText", text)
end

local function createIntro(addon, stage)
	local card = childCanvas(addon, stage.canvas)
	addon:CallOwnedUI(card, "SetFrameLevel", addon:CallOwnedUI(stage.wipe, "GetFrameLevel") + 1)
	local paper = sprite(addon, card, "BACKGROUND", 0)
	addon:CallOwnedUI(paper, "SetTexture", commercial .. "Intro.blp")
	addon:CallOwnedUI(paper, "SetAllPoints", card)
	introLine(addon, card, L("From the author of"), 70, 1.55)
	introLine(addon, card, L("Meet ChocolateBars, my new action bar addon."), 447, 1.85)
	stage.intro = card
end

local function silence(addon, stage)
	if stage.soundHandle then
		addon.API.StopAudioFile(stage.soundHandle)
		stage.soundHandle = nil
	end
	stage.audioTick, stage.audioWaitSince, stage.lastAudioPoll = nil, nil, nil
end

local function stop(addon, stage)
	silence(addon, stage)
	stage.startedAt, stage.playing = nil, false
	if addon:CanMutateOwnedUI(stage, true) then stage:SetScript("OnUpdate", nil) end
end

local function setPosition(addon, stage, seconds)
	stage.position = math.min(duration, math.max(0, seconds))
	stage.ended = stage.position >= duration
	local frame = math.min(totalFrames - 1, math.floor(stage.position * 30))
	if stage.filmFrame ~= frame then
		stage.filmFrame = frame
		if frame < introFrames then
			-- Keep the opening shot ready underneath the credit for the dissolve.
			if not stage.intro.sceneVisible then draw(addon, stage, 0) end
			visible(addon, stage.intro, true)
			addon:CallOwnedUI(stage.intro, "SetAlpha", 1 - smooth(frame / introFrames))
		else
			visible(addon, stage.intro, false)
			draw(addon, stage, (frame - introFrames) / 30)
		end
	end
end

local function sync(stage)
	if stage.syncControls then stage.syncControls() end
end

local function start(addon, stage)
	stage.playing, stage.startedAt = true, nil
	if not stage.muted then stage.audioTick = math.ceil(stage.position * 4) end
	addon:CallOwnedUI(stage, "SetScript", "OnUpdate", stage.advance)
	sync(stage)
end

local function clock(addon)
	return (addon.API.GetPreciseTime or addon.API.GetTime)()
end

local function playbackPosition(addon, stage)
	local now = clock(addon)
	if stage.audioWaitSince then
		local playing = addon.API.IsAudioFilePlaying(stage.soundHandle)
		if playing == false and now - stage.audioWaitSince < 1 then
			stage.lastAudioPoll = now
			return stage.position
		end
		-- The sound may already be running after a long render stall. Anchor to
		-- the last observation before it started, rather than replaying that gap.
		local onset = stage.lastAudioPoll or stage.audioWaitSince
		stage.startedAt = onset - stage.position
		stage.audioWaitSince, stage.lastAudioPoll = nil, nil
	end
	stage.startedAt = stage.startedAt or now - stage.position
	local seconds = math.max(0, now - stage.startedAt)
	local tick = math.floor(seconds * 4 + .000001)
	if seconds >= duration or not stage.audioTick or tick < stage.audioTick then return seconds end

	silence(addon, stage)
	local path = tick == 0 and music or audioPrefix .. string.format("%03d.ogg", tick)
	local played, handle = addon.API.PlayAudioFile(path)
	if not played then return seconds end
	stage.soundHandle = handle
	-- Use the actual start of the chosen clip as the picture's time reference.
	-- A late UI update or a slow PlaySoundFile call must not leave the film ahead.
	local dispatchedAt = clock(addon)
	local clipStart = tick / 4
	stage.startedAt = dispatchedAt - clipStart
	if handle and addon.API.IsAudioFilePlaying and addon.API.IsAudioFilePlaying(handle) == false then
		stage.audioWaitSince, stage.startedAt = dispatchedAt, nil
	end
	if tick % 16 ~= 0 then stage.audioTick = tick - tick % 16 + 16 end
	return clipStart
end

function Addon:CreateNewsCommercial(parent)
	local stage = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Button", parent)
	self:CallOwnedUI(stage, "SetClipsChildren", true)
	local canvas = self:CreateOwnedUIFrame(self.CreateReleaseNotesUIFrame, "Frame", stage)
	self:CallOwnedUI(canvas, "SetPoint", "TOPLEFT", stage, "TOPLEFT", 0, 0)
	self:CallOwnedUI(canvas, "SetSize", 1280, 720)
	stage.canvas = canvas
	stage.duration, stage.position = duration, 0
	stage.snapCanvas = childCanvas(self, canvas)
	local background = sprite(self, stage.snapCanvas, "BACKGROUND", 0, "Stage.blp")
	self:CallOwnedUI(background, "SetAllPoints", stage.snapCanvas)
	stage.bars, stage.badges, stage.glints = {}, {}, {}
	stage.unwrapTiles = {createUnwrapTiles(self, stage.snapCanvas, art.unwrap, 1), createUnwrapTiles(self, stage.snapCanvas, art.unwrap, 2)}
	stage.xs, stage.ys, stage.tabX, stage.tabY = {}, {}, {}, {}
	for index = 1, 4 do stage.bars[index] = sprite(self, stage.snapCanvas, "ARTWORK", index - 1) end
	stage.glow = sprite(self, stage.snapCanvas, "ARTWORK", 5, "Glow.blp")
	stage.tab = sprite(self, stage.snapCanvas, "OVERLAY", 0, "Props.blp", art.props.tab)
	stage.flash = sprite(self, stage.snapCanvas, "OVERLAY", 1, "Props.blp", art.props.flash)
	for index = 1, 3 do stage.badges[index] = sprite(self, stage.snapCanvas, "OVERLAY", 0, "Props.blp") end
	for index = 1, 2 do stage.glints[index] = sprite(self, stage.snapCanvas, "ARTWORK", 4, "Props.blp", art.props.glint) end
	self:CallOwnedUI(stage, "SetScript", "OnHide", function()
		stop(self, stage)
		stage.scrubbing, stage.resumeAfterScrub = false, false
	end)
	setupFilm(self, stage)
	createIntro(self, stage)
	self:CallOwnedUI(stage, "SetScript", "OnClick", function()
		if stage.ended and self:CanMutateOwnedUI(stage) then self:PlayNewsCommercial(stage) end
	end)
	stage.advance = function()
		if not self:CanMutateOwnedUI(canvas) then stop(self, stage); return end
		setPosition(self, stage, playbackPosition(self, stage))
		if stage.ended then stop(self, stage) end
		sync(stage)
	end
	return stage
end

function Addon:CueNewsCommercial(stage)
	stop(self, stage)
	stage.scrubbing, stage.resumeAfterScrub = false, false
	setPosition(self, stage, 0)
	sync(stage)
end

function Addon:PlayNewsCommercial(stage)
	self:CueNewsCommercial(stage)
	start(self, stage)
end

function Addon:ToggleNewsCommercialPlayback(stage)
	if stage.scrubbing then return end
	if stage.playing then
		if stage.startedAt then setPosition(self, stage, clock(self) - stage.startedAt) end
		stop(self, stage)
		sync(stage)
	elseif stage.ended then
		self:PlayNewsCommercial(stage)
	else
		start(self, stage)
	end
end

function Addon:SeekNewsCommercial(stage, seconds)
	local playing = stage.playing
	stop(self, stage)
	setPosition(self, stage, seconds)
	if playing and not stage.ended then start(self, stage) else sync(stage) end
end

function Addon:SetNewsCommercialScrubbing(stage, active)
	if active then
		if stage.scrubbing then return end
		stage.resumeAfterScrub = stage.playing
		if stage.playing then self:ToggleNewsCommercialPlayback(stage) end
		stage.scrubbing = true
	else
		if not stage.scrubbing then return end
		stage.scrubbing = false
		if stage.resumeAfterScrub and not stage.ended then start(self, stage) end
		stage.resumeAfterScrub = false
	end
	sync(stage)
end

function Addon:ToggleNewsCommercialMute(stage)
	stage.muted = not stage.muted
	silence(self, stage)
	if not stage.muted and stage.playing then
		local position = stage.startedAt and clock(self) - stage.startedAt or stage.position
		stage.audioTick = math.ceil(math.max(0, position) * 4)
	end
	sync(stage)
end
