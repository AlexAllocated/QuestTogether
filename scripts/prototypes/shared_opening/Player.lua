-- Private QA window for the shared opening scene. Loaded only in the prototype.
local addonName, P = ...
local scene = P.sharedOpening
local prefix = "Interface\\AddOns\\" .. addonName .. (addonName == "QuestTogetherDev" and "\\SharedOpening\\" or "\\")
local duration = #scene.camera / 60
local window, screen, layers, fixed, parts, selected, handle, pending, started, last, title
local readyDeadline
local regionCache = {}
local function endAudio()
    if handle then StopSound(handle); handle = nil end
end

local function addTexture(parent, name)
    local r = parent:CreateTexture(nil, "ARTWORK")
    if r.SetSnapToPixelGrid then r:SetSnapToPixelGrid(false); r:SetTexelSnappingBias(0) end
    if r.SetBlockingLoadsRequested then r:SetBlockingLoadsRequested(true) end
    r:SetTexture(prefix .. "Art\\" .. name .. ".blp")
    r:Hide()
    return r
end

local function uv(r,v)
    r:SetTexCoord(v[7],v[8],v[9],v[10])
    r:SetAlpha(v[11])
end

local function still(r,v)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT",screen,"TOPLEFT",v[3],-v[4])
    r:SetSize(v[5],v[6])
    uv(r,v)
    r:Show()
end

local function position(r,v,cam)
    -- The approved product plate surrounds the native HUD with drop-shadow space.
    local dx = ((12+(124+3*(v[3]+v[5]/2))*783/1785)/807-.5)*cam[4]
    local dy = ((12+(159+3*(v[4]+v[6]/2))*317/723)/341-.5)*cam[5]
    local co,si = math.cos(cam[6]),math.sin(cam[6])
    r:ClearAllPoints()
    r:SetPoint("CENTER",screen,"TOPLEFT",cam[2]+co*dx+si*dy,-cam[3]+si*dx-co*dy)
    r:SetSize(v[5]*3*783/1785*cam[4]/807,v[6]*3*317/723*cam[5]/341)
    uv(r,v)
    r:SetRotation(cam[6])
    r:Show()
end

local function compile(locale)
    local language = scene.locales[locale]
    if parts then
        for _,region in ipairs(parts.regions) do region:Hide() end
    end
    local regions, sightings, frames = {}, {}, {}
    local function slot(layer,name,n)
        local key=layer.."/"..name.."/"..n
        local r=regionCache[key]
        if not r then r=addTexture(layers[layer],name); regionCache[key]=r end
        if not sightings[key] then regions[#regions+1]=r; sightings[key]=true end
        return r
    end
    for phase,rows in pairs(scene.poses) do
        local list,counts={},{}
        local function item(v)
            local name=language[v[2]] or v[2]
            local key=v[1].."/"..name
            counts[key]=(counts[key] or 0)+1
            list[#list+1]={slot(v[1],name,counts[key]),v}
        end
        for _,v in ipairs(rows) do item(v) end
        for _,v in ipairs(scene.geometry[language.geo][phase]) do item(v) end
        item(language.headers[scene.broken[phase]==1 and 1 or 2])
        frames[phase]=list
    end
    parts={regions=regions,frames=frames}
    if fixed then for _,r in pairs(fixed) do r:Hide() end end
    fixed={set=slot(0,scene.background[2],1),copy=slot(0,language.copy[2],1),channel=slot(0,language.channel[2],1)}
    still(fixed.set,scene.background);still(fixed.copy,language.copy);still(fixed.channel,language.channel)
    title:SetText("ChocolateBars  |  "..locale)
end

local function paint(index)
    if index==last then return end
    local cam=scene.camera[index]
    if not last or cam[1]~=scene.camera[last][1] then
        for _,r in ipairs(parts.regions) do if r~=fixed.set and r~=fixed.copy and r~=fixed.channel then r:Hide() end end
    end
    for _,pair in ipairs(parts.frames[cam[1]]) do position(pair[1],pair[2],cam) end
    fixed.channel:SetShown(cam[7]==1)
    last=index
end

local function restart()
    endAudio()
    last=nil;started=nil;pending=true
    readyDeadline=GetTime()+2
    paint(1)
end

local function advance()
    if pending then
        for _,r in ipairs(parts.regions) do
            if GetTime()<readyDeadline and r.IsObjectLoaded and not r:IsObjectLoaded() then return end
        end
        pending=false
        local ok,id=PlaySoundFile(prefix.."Audio\\"..selected..".ogg","Master")
        handle=ok and id or nil
        started=GetTime()
    end
    if started then
        local seconds=GetTime()-started
        paint(math.min(#scene.camera,1+math.floor(seconds*60)))
        if seconds>=duration then started=nil;endAudio() end
    end
end

local function create()
    window=CreateFrame("Frame","QuestTogetherSharedPeelPreview",UIParent,"BackdropTemplate")
    window:SetFrameStrata("DIALOG");window:SetSize(980,770);window:SetPoint("CENTER")
    window:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"});window:SetBackdropColor(.09,.055,.06,.98)
    screen=CreateFrame("Frame",nil,window);screen:SetSize(960,720);screen:SetPoint("BOTTOM",0,10)
    layers={}
    for i=0,9 do
        local layer=CreateFrame("Frame",nil,screen)
        layer:SetAllPoints(screen);layer:SetFrameLevel(screen:GetFrameLevel()+i+1);layers[i]=layer
    end
    title=window:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    title:SetPoint("TOPLEFT",14,-12)
    local replay=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    replay:SetSize(90,26);replay:SetPoint("TOPRIGHT",-44,-7);replay:SetText("Replay");replay:SetScript("OnClick",restart)
    local close=CreateFrame("Button",nil,window,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT");close:SetScript("OnClick",function() window:Hide() end)
    window:SetScript("OnHide",function() pending=false;started=nil;endAudio() end)
    window:SetScript("OnUpdate",advance)
    table.insert(UISpecialFrames,window:GetName())
end

SLASH_QTSHAREDPEEL1="/qtpeel"
SlashCmdList.QTSHAREDPEEL=function(input)
    local locale=(input or ""):match("^%s*(%S*)")
    if locale=="" then locale=GetLocale();if not scene.locales[locale] then locale="enUS" end end
    if not scene.locales[locale] then
        print("Use /qtpeel with enUS, deDE, esES, esMX, frFR, itIT, koKR, ptBR, ruRU, zhCN or zhTW.")
        return
    end
    if not window then create() end
    window:SetScale(math.min(.85,UIParent:GetWidth()*.90/980,UIParent:GetHeight()*.90/770))
    if locale~=selected then selected=locale;compile(locale) end
    window:Show();restart()
end
