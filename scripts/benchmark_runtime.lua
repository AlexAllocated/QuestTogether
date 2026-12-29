-- QuestTogether offline performance audit, tested on v10.11.0.
-- Run this from the repository root with lua5.1 and LuaBitOp.
-- Never load it from WoW. Each invocation runs in an isolated process.
-- The sensitivity modes modify only the in-memory offline fixture.
-- See benchmark_runtime.sh for representative invocations. "count" times are observer-heavy.
-- The profile clock is simulated in budget and budgetdetail modes only.
assert(({network=true,pins=true,queue=true,focus=true,flare=true,parked=true,closed=true})[arg[1]],
       "Choose a benchmark from benchmark_runtime.sh")
local opts = arg
arg={".","bootstrap"}
local qt,check=assert(loadfile("scripts/test.lua"))()
arg=opts
assert(bit or bit32)
local clock=os.clock
local function printf(...) print(string.format(...)) end
local function bench(label,action,count)
  local t={}
  for i=1,5 do
    collectgarbage("collect")
    local start=clock()
    for j=1,count do action(j) end
    t[i]=1e6*(clock()-start)/count
  end
  table.sort(t)
  collectgarbage("collect")
  collectgarbage("stop")
  local mem=collectgarbage("count")
  for j=1,math.min(count,100) do action(j) end
  local kb=(collectgarbage("count")-mem)/math.min(count,100)
  collectgarbage("restart")
  printf("%-32s %9.2f us/call  %.2f KiB/call", label,t[3],kb)
end
local function size(t) local n=0;for _ in pairs(t or {}) do n=n+1 end;return n end
local function network()
  local regional=arg[8]=="regional"
  local channelFault=arg[13]=="channel-fault"
  local n,fps,seconds,warm,mode=tonumber(arg[2]) or 12,tonumber(arg[3]) or 60,tonumber(arg[4]) or 12,tonumber(arg[5]) or 45,arg[6] or "base"
  local net=qt:CreateTestNetwork{fps=math.min(10,fps),seed=1537,latency=.08,joinDelay=.3,directoryDelay=.5}
  local peers={}
  for i=1,n do
    local party=arg[7]=="party" and i<=5 and "one" or nil
    local p=net:AddPeer("Crowd"..i..(regional and " Beta" or "-Realm"),{regional=regional,group=party,x=.15+i*.012,y=.18})
    -- Supply the native recovery contract explicitly. Missing native
    -- fixtures must not make warnings count as a successful baseline.
    p.API.CheckChatChannelOrderRecovery=function()
      if channelFault then return false,"pending","recovery" end
      return true,"none"
    end
    p.HandleAnnouncementEvent=function() end
    peers[i]=p
    if party then
      local quests={}
      for id=1,tonumber(arg[9]) or 30 do quests[id]={questID=id,title="Synthetic quest "..id} end
      net:SetQuestLog(p,quests)
      if arg[12]=="mixed" or arg[12]=="one" or arg[12]=="short" then
        function p:ReadQuestCompareObjectives(id)
          local rows={}
          for j=1,(arg[12]~="mixed" and 1 or id%3+1) do
            rows[j]={questId=id,objectiveIndex=j,text=arg[12]=="short" and "1/10 Pelts" or "Collect supplies "..j..": 1/10",kind="item",current=1,required=10,finished=false}
          end
          return rows
        end
      end
    end
    if arg[10]=="private" then p.db.profile.sharingAudience="party" end
    if mode=="budget" or mode=="budgetdetail" then p.API.ProfileMilliseconds=function() return 1000*clock() end end
  end
  for _,p in ipairs(peers) do net:StartPeer(p) end
  net:Advance(warm)
  net.fps=fps
  local samples,totals,calls={},{},{}
  -- Record only the coordinator callback, with nested costs also reported.
  -- Receipt is metered separately. Target functions use at most five results.
  local function wrap(obj,k)
    local f=assert(obj[k],k)
    obj[k]=function(...)
      local start=clock()
      local a,b,c,d,e=f(...)
      local cost=clock()-start
      totals[k]=(totals[k] or 0)+cost
      calls[k]=(calls[k] or 0)+1
      if k=="frame" then samples[#samples+1]=cost end
      return a,b,c,d,e
    end
  end
  local t0=0
  for _,p in ipairs(peers) do
    if mode:find("detail") or mode=="count" then
      for k in string.gmatch(mode:find("detail") and "UpdatePartyQuestProgress UpdatePartyQuestSync UpdateMeshNetwork UpdateMeshPublications UpdateCommTransfers DrainTransport UpdateCommunicationRequests UpdateVIPIdentity UpdateDeveloperAnnouncements" or "IsIgnoredPlayerName CanRecordAddonWhisperAttempt IsAddonWhisperTargetUnavailable NormalizeMemberName CanPublishPlayerLocation GetOption GetFreshPlayerLocation GetNearbyStreamPosition SafeTrimString UsesRegionalPlayerNames", "%S+") do wrap(p,k) end
    end
    wrap(p,"UpdateCommunicationRuntime")
    wrap(p,"OnCommReceived")
    t0=t0+(p:GetTransportMetrics().accepted or 0)
    local frame=p.runtimeCoordinatorFrame.scripts
    local holder={frame=frame.OnUpdate}
    wrap(holder,"frame")
    frame.OnUpdate=holder.frame
  end
  local q,r,x,y,m,j=0,0,0,0,0,0
  collectgarbage("collect")
  for i=1,seconds do
    net:Advance(1)
    -- One state sample per second, outside the coordinator timing.
    for _,p in ipairs(peers) do
      q=q+p:GetTransportMetrics().queuedPackets
      r=r+p:GetMeshPublicationMetrics().retained
      x=x+p:GetCommTransferMetrics().outgoing
      y=y+p:GetCommTransferMetrics().incoming
      m=m+p:GetMeshNetworkMetrics().neighbors
      j=j+#p:GetVisiblePlayerLocations("map")
    end
  end
  local t1,errors=0,0
  local replies,requests,records,ready,qcrs=0,0,0,0,0
  for _,p in ipairs(peers) do
    replies=replies+size(p.communicationState.replies)
    for _,row in pairs(p.communicationState.replies or {}) do if row.operation=="QCRS" then qcrs=qcrs+1 end end
    requests=requests+size(p.communicationState.requests)
    records=records+size(p.partyQuestProgress)
    for _,r in pairs(p.partyQuestProgress or {}) do if r.hasEntry then ready=ready+1 end end
  end
  printf("cached QCRS per client %.1f",qcrs/n)
  printf("per-client end replies=%.1f requests=%.1f records=%.1f with-entry=%.1f",replies/n,requests/n,records/n,ready/n)
  for _,p in ipairs(peers) do t1=t1+(p:GetTransportMetrics().accepted or 0);errors=errors+(p.diagnosticErrorCount or 0) end
  local d=n*seconds
  for _,p in ipairs(peers) do
    if (p.diagnosticErrorCount or 0)>0 then
      assert(p.diagnosticErrorCount==1 and p.diagnosticLastError:find("chat channel ordering",1,true),p.diagnosticLastError)
    end
  end
  assert(errors==(channelFault and n or 0),"unexpected channel warnings: "..errors)
  table.sort(samples)
  assert(#samples==fps*d,"unexpected frame count "..#samples)
  printf("%s  peers=%d fps=%d window=%d+%d  queue=%.1f retained=%.1f out=%.1f in=%.1f neighbors=%.1f dots=%.1f tx/s=%.2f orderWarnings=%d",mode,n,fps,warm,seconds,q/d,r/d,x/d,y/d,m/d,j/d,(t1-t0)/d,errors)
  printf("coordinator ms/s=%.2f  frame CPU us median=%.0f p95=%.0f p99=%.0f max=%.0f",totals.frame*1000/d,samples[math.ceil(#samples*.5)]*1e6,samples[math.ceil(#samples*.95)]*1e6,samples[math.ceil(#samples*.99)]*1e6,samples[#samples]*1e6)
  for k,v in pairs(totals) do if k~="frame" then printf("  %-34s %8.2f ms/s  %8.2f calls/s",k,v*1000/d,calls[k]/d) end end
end
if arg[1]=="network" then network() end
-- Reuse private regression fixtures without changing QT files.
local function findUpvalue(f,key,visited)
  visited=visited or {}
  if visited[f] then return end
  visited[f]=true
  for i=1,100 do
    local name,value=debug.getupvalue(f,i)
    if not name then break end
    if name==key then return value,f,i end
    if type(value)=="function" then
      local v,parent,index=findUpvalue(value,key,visited)
      if parent then return v,parent,index end
    end
  end
end
local function fixture(prefix,key)
  for _,case in ipairs(qt.tests) do
    if case.name:find(prefix,1,true) then return assert(findUpvalue(case.fn,key)) end
  end
  error(prefix)
end
if arg[1]=="pins" then
  local make=fixture("stationary stream rows","ClusterFixture")
  local _,f,i=findUpvalue(make,"activeFixtures")
  assert(debug.setupvalue(f,i,{})=="activeFixtures")
  for _,n in ipairs({0,1,4,12,24}) do
    local a=make(n)
    a.rows.minimap,a.rows.map=a.rows.map,{}
    a.db={profile={showPlayerLocations=true,sharePlayerLocation=true}}
    a.nearbyStreamState={wanted={}}
    function a:GetPlayerFullName() return "Tester-Realm" end
    a.API.IsOnIgnoredList=function() return false end
    a.IsIgnoredPlayerName=qt.IsIgnoredPlayerName
    for j,row in ipairs(a.rows.minimap) do
      row.x,row.y=.45+(j%5)*.02,.45+math.floor(j/5)*.02
    end
    a:RefreshPlayerLocationPins()
    local s=a.locationPinState and a.locationPinState.surfaces.minimap
    local shown=0
    for _,pin in ipairs(s and s.pins or {}) do if pin.name then shown=shown+1 end end
    local tick=function() a:RefreshMinimapLocationGeometry() end
    tick()
    bench("minimap "..shown,tick,math.floor(1800/(n+1))+80)
    if n==4 then
      for _,row in ipairs(a.rows.minimap) do
        a.nearbyStreamState.wanted[row.name]={sample={mapID=1,x=row.x,y=row.y,fromX=row.x,fromY=row.y,at=100,duration=1}}
      end
      bench("4 stationary streams",tick,300)
    end
    if n==12 then
      local counts={}
      for _,k in ipairs({"IsIgnoredPlayerName","NormalizeMemberName","GetOption","GetPlayerFullName"}) do
        local old=a[k]
        a[k]=function(...) counts[k]=(counts[k] or 0)+1;return old(...) end
      end
      tick()
      for k,v in pairs(counts) do print(k,v) end
    end
    assert((a.invalidCalls or 0)==0)
  end
elseif arg[1]=="flare" then
  local make=fixture("FlareUI public rows support","ExternalTrackerFixture")
  for _,n in ipairs({1,6,20,40}) do
    local a,tip=make()
    a.flare=a.testFlareAPI
    for j=2,n do
      for i=1,3 do
        local line=a:CreateTestUIRegion(a,a.content)
        line.questID,line.kind=j+42,i==1 and "title" or "objective"
        line.left,line.top=900,700-(j-1)*45-(i-1)*15
        line:SetSize(240,15)
        if i==1 and j<=6 then a.flareRows[j]={questID=line.questID,line=line,point="TOPRIGHT",x=875,y=line.top,size=22} end
      end
    end
    a:RefreshExternalQuestTrackerRows()
    local rows=#a.questTrackerProviderState.rows
    assert(rows>0)
    bench("Flare rebuilt "..n.." shown "..rows,function() a:RefreshExternalQuestTrackerRows() end,120)
    bench("Flare hover "..n,function() a:GetHoveredTrackerQuestID() end,100)
    if n==20 then
      tip.tooltipOwner=a.root
      local reads=0
      local read=a.RefreshExternalQuestTrackerRows
      function a:RefreshExternalQuestTrackerRows() reads=reads+1;return read(self) end
      tip:Show()
      print("Flare rebuilds per unrelated tooltip",reads)
      bench("Unrelated tooltip",function() tip:Show() end,80)
      tip.tooltipOwner=a.line
      reads=0
      tip:Show()
      print("Flare rebuilds per matching tooltip",reads)
    end
  end
elseif arg[1]=="focus" then
  local make=fixture("native tracker focus dots preserve","Fixture")
  for _,n in ipairs({1,4}) do
    local a=make()
    for i=n+2,5 do a.partyNavigationState.peers[a.partyMemberOrder[i]]=nil end
    a:UpdatePartyQuestFocusIndicators()
    assert(#a.partyFocusIndicatorState.rows==n)
    bench("focus geometry "..n,function() a:RefreshPartyQuestFocusIndicatorGeometry() end,300)
    a:AssertNativeReadOnly()
  end
elseif arg[1]=="queue" then
  for _,regional in ipairs({false,true}) do
    for _,n in ipairs({0,6,12,24}) do
      local net=qt:CreateTestNetwork{fps=60}
      local p=net:AddPeer(regional and "Tester Alpha" or "Tester-Realm",{regional=regional})
      net:StartPeer(p)
      local t=p:GetTransportState()
      for i=1,n do
        local name="Peer"..i..(regional and " Beta" or "-Realm")
        assert(p:QueueTransportWire(string.rep("X",200),{}, {distribution="WHISPER",target=name,meshTraffic=true},{priority="active"}))
      end
      t.meshTokens,t.meshByteTokens,t.tokens,t.byteTokens=0,0,4,1600
      local count=0
      local method=p.CanRecordAddonWhisperAttempt
      p.CanRecordAddonWhisperAttempt=function(...) count=count+1;return method(...) end
      p:DrainTransport()
      p.CanRecordAddonWhisperAttempt=method
      print("eligibility checks",count)
      bench((regional and "regional" or "realm").." blocked mesh "..n,function() p:DrainTransport() end,200)
      t.tokens=0
      bench("all credit exhausted "..n,function() p:DrainTransport() end,200)
      assert(#t.queue==n and #p.sent==0)
    end
  end
end
if arg[1]=="parked" then
  for _,n in ipairs({1,4}) do
    local net=qt:CreateTestNetwork{fps=60}
    local a=net:AddPeer("Tester Example",{group="one",regional=true})
    for i=1,n do net:AddPeer("Peer"..i.." Beta",{regional=true,group="one"}) end
    net:StartPeer(a)
    a:UpdatePartyQuestSync()
    local state=a.partyQuestSyncState
    assert(size(state.members)==n)
    for name,m in pairs(state.members) do
      m.nextRequest,m.supportsObjectives,m.sampledAt,m.state=a.now+30,true,a.now,"ready"
      for id=1,30 do m.entries[id]={questId=id,questTitle="quest"} end
    end
    a:UpdatePartyQuestSync()
    assert(size(a.partyQuestProgress)==n*30)
    for _,r in pairs(a.partyQuestProgress) do
      r.hasEntry,r.entry,r.updatedAt,r.nextRequest,r.state=true,r.partyOwner.entries[r.questId],a.now,a.now+120,"ready"
    end
    local tick=function() a:UpdatePartyQuestProgress() end
    tick()
    local lookups,normalizations=0,0
    local ignore,normalize=a.API.IsOnIgnoredList,a.NormalizeMemberName
    a.API.IsOnIgnoredList=function(...) lookups=lookups+1;return ignore(...) end
    a.NormalizeMemberName=function(...) normalizations=normalizations+1;return normalize(...) end
    tick()
    a.API.IsOnIgnoredList,a.NormalizeMemberName=ignore,nil
    printf("parked %d records, one pass calls Ignore %d, Normalize %d",n*30,lookups,normalizations)
    bench("parked "..n*30,tick,70)
    assert(size(a.partyQuestProgress)==n*30 and not next(a.pendingQuestCompareRequests or {}) and #a.sent==0)
  end
elseif arg[1]=="closed" then
  local make=fixture("stationary stream rows","ClusterFixture")
  local _,f,i=findUpvalue(make,"activeFixtures")
  assert(debug.setupvalue(f,i,{})=="activeFixtures")
  for _,n in ipairs({20,100}) do
    local a=make(n)
    a.geometry.map=nil
    a.db={profile={showPlayerLocations=true,sharePlayerLocation=true}}
    function a:GetPlayerFullName() return "Tester-Realm" end
    a.API.IsOnIgnoredList=function() return false end
    a.GetVisiblePlayerLocations=qt.GetVisiblePlayerLocations
    a.IsIgnoredPlayerName=qt.IsIgnoredPlayerName
    for _,r in pairs(a.playerLocationState.peers) do r.mask=1 end
    local tick=function() a:RefreshPlayerLocationPins() end
    tick()
    assert(#a:GetVisiblePlayerLocations("map")==n and #a:GetVisiblePlayerLocations("minimap")==0)
    bench("map closed, map-only "..n,tick,100)
    assert((a.invalidCalls or 0)==0)
  end
end
check()
