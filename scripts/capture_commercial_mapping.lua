-- Run in the ChocolateBars checkout. Sample its left-wrap peel in deck coordinates.
local env = dofile("tests/runtime.lua")
local H, driver = {}
for file in io.lines("chocolatebars.toc") do
	if file:match("%.lua$") then assert(loadfile(file))("chocolatebars", H) end
	if file == "WrapperPeel.lua" then driver = env.frames[#env.frames] end
end
ChocolateBarsDB = {layout = "left", barArtwork = "wrapped", wrapSide = "left"}
env.event("ADDON_LOADED", "chocolatebars")
env.event("PLAYER_LOGIN")
H.selectTheme("mint")
assert(H.apply())
local view
for v in pairs(H.editMode.handles) do
	if v.root:IsShown() and v.displayLayer == 1 then view = v end
end
assert(view and view.wrappedLeft and not view.wrappedRight)
env.event("LOADING_SCREEN_DISABLED")
env.event("PLAYER_ENTERING_WORLD", true, false)
local last
for tick = 1, 240 do
	if not driver.scripts.OnUpdate then break end
	driver.scripts.OnUpdate(driver, .034375)
	local p = view.peeling
	if p and last ~= p.index then
		assert(not p.removing)
		last = p.index
		print("frame", last)
		local fx, fy = p.frame.point[4], -p.frame.point[5]
		local function emit(kind, texture, x, y, w, h)
			if not texture:IsShown() then return end
			local path = (texture.tex:match("Media\\(.+)$") or assert(texture.tex:match("([^\\]+)$"))):gsub("\\","/"):gsub("%.[^.]+$", "")
			local uv = texture.texCoord or {0, 1, 0, 1}
			print("pose", last, 0, kind, path, "-", fx+x, fy+y, w, h,
				uv[1], uv[2], uv[3], uv[4], texture:GetAlpha())
		end
		for i = 1, p.used do
			local strip = p.strips[i]
			emit("stock", strip, strip.point[4], -strip.point[5], strip.width, strip.height)
			local ink = strip.ink
			if ink:IsShown() then emit("ink", ink, ink.point[4], -ink.point[5], ink.width, ink.height) end
		end
		emit("foil", p.foil, 0, 0, p.frame:GetWidth(), p.frame:GetHeight())
	end
end
assert(last == 47, "incomplete Mint Chocolate peel")
