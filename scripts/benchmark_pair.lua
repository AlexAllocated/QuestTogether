-- Run from QuestTogether with lua5.1 scripts/benchmark_pair.lua ../chocolatebars.
-- Each fixture supplies its own fake native API. Both vendor trees share this VM.
local root = assert(arg[1], "provide the ChocolateBars checkout")
arg = { ".", "bootstrap" }
local qt = assert(loadfile("scripts/test.lua"))()
local function exercise(fps)
    local net = qt:CreateTestNetwork({ fps=fps, seed=1537, latency=.08 })
    local peer = net:AddPeer("Alpha-Realm", {group="pair"})
    local other = net:AddPeer("Beta-Realm", {group="pair"})
    for _,p in ipairs({peer,other}) do
        net:SetQuestLog(p, {{questID=1,title="Test"}})
        net:StartPeer(p)
    end
    local wow = setmetatable({}, {__index=_G})
    wow._G = wow
    local function cb(path, ...)
        return setfenv(assert(loadfile(root.."/"..path)), wow)(...)
    end
    local env = cb("tests/runtime.lua")
    local H = {}
    for path in io.lines(root.."/chocolatebars.toc") do
        if path:match("%.lua$") then cb(path, "chocolatebars", H) end
    end
    wow.ChocolateBarsDB = {layout="left",wrapperAnimations=false}
    env.event("ADDON_LOADED","chocolatebars")
    env.event("PLAYER_LOGIN")
    env.widgetLayout(H,false)
    H.put("F",1,{kind="spell",id=821})
    assert(H.apply())
    local callbacks = {}
    wow.C_Timer.After = function(_,run) callbacks[#callbacks+1]=run end
    local rt = peer.runtimeCoordinatorState.runtime
    assert(peer.LibChev~=H.LibChev and rt~=H.runtime)
    local function frame()
        net:Step()
        env.advanceTimers(1/fps)
        env.event("SPELL_UPDATE_COOLDOWN")
        env.event("SPELL_UPDATE_USABLE")
        local jobs = callbacks
        callbacks = {}
        for _,run in ipairs(jobs) do run() end
    end
    local samples,total = {},0
    for i=1,fps*2 do frame() end
    collectgarbage("collect")
    for i=1,fps*10 do
        local start=os.clock()
        frame()
        samples[i]=(os.clock()-start)*1000
        total=total+samples[i]
    end
    table.sort(samples)
    collectgarbage("stop")
    local memory=collectgarbage("count")
    for i=1,100 do frame() end
    local allocation=(collectgarbage("count")-memory)/100
    collectgarbage("restart")
    assert(H.runtime.features.HUD.metrics.calls>0 and rt.features.Network.metrics.calls>0)
    assert(#peer.received>0 and #other.received>0)
    local cbRan,qtRan=false,false
    H.defer("HUD","isolation",.1,function() cbRan=true end)
    rt.features.Network:After("isolation",.1,function() qtRan=true end)
    H.stopRuntime()
    env.advanceTimers(.2)
    net:Advance(.2)
    assert(qtRan and not cbRan and not rt.stopped, "cross-addon cancellation")
    peer:ResetRuntimeCoordinator()
    other:ResetRuntimeCoordinator()
    assert(rt.stopped)
    print(("paired fps=%d cpu=%.2fms/s p95=%.3fms p99=%.3fms KiB/frame=%.2f"):format(
        fps,total/10,samples[math.ceil(#samples*.95)],samples[math.ceil(#samples*.99)],allocation))
end
exercise(60)
exercise(144)
