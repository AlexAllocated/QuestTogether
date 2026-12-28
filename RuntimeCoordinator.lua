-- The single host driver knows about time, budgets and lifetimes. Features
-- own their subscriptions and decide whether a deadline needs another turn.
local QT = _G.QuestTogether
local definitions = {}
function QT:RegisterFeature(definition)
	if definition.stop then
		local start=definition.start
		definition.start=function(scope,host)
			scope:Own(function() definition.stop(host) end)
			start(scope,host)
		end
	end
	definitions[#definitions+1] = definition
end

function QT:GetFeature(name)
	local state = rawget(self, "runtimeCoordinatorState")
	local runtime = state and state.runtime
	if runtime and not runtime.stopped then return runtime.features[name] end
end

function QT:FeatureChanged(name, topic)
	local scope = self:GetFeature(name)
	if scope then scope:Changed(topic) end
end

function QT:WakeFeature(feature, key, at)
	local scope = self:GetFeature(feature)
	local run = scope and scope.effects[key]
	if run then scope:At(key, at or 0, run) end
end

-- An interval is a reconciliation bound for an external source. A function
-- returns the next absolute deadline, or nil to wait exclusively for a signal.
function QT:WatchFeature(scope, key, interval, active, initial)
	local state = self.runtimeCoordinatorState
	local function run(f, now)
		if rawget(self,"runtimeCoordinatorState") ~= state or not self.isEnabled then return end
		local shouldRun = not active or active(self)
		if shouldRun then
			local profile = self.API.ProfileMilliseconds
			local started = profile and profile()
			self[key](self)
			if started then
				local duration = math.max(0, profile()-started)
				local session = rawget(self,"diagnosticSession")
				if session and session.sample and session.phase=="running" then
					local steps = session.sample.steps
					steps[key] = math.max(steps[key] or 0, duration)
				end
				if duration > (state.metrics.maxStepMilliseconds or 0) then
					state.metrics.maxStepMilliseconds, state.metrics.slowestStep = duration,key
				end
			end
		end
		if rawget(self,"runtimeCoordinatorState") ~= state then return end
		local at
		if type(interval)=="function" then at=interval(self,now)
		elseif interval then at=now+interval end
		if at then f:At(key,at,run) end
	end
	scope.effects = scope.effects or {}
	scope.effects[key] = run
	if initial ~= false then scope:At(key,self.API.GetTime()+(initial or 0),run) end
	return run
end

function QT:GetRuntimeCoordinatorMetrics()
	local state = rawget(self,"runtimeCoordinatorState")
	return state and state.metrics or {}
end

function QT:CreateRuntimeCoordinatorFrame()
	return CreateFrame("Frame")
end

function QT:InitializeRuntimeCoordinator()
	if not self.isEnabled or not self.hasLoggedIn then return false end
	local previous = rawget(self,"runtimeCoordinatorState")
	if previous and previous.runtime then previous.runtime:Stop() end
	self:InitializeDeveloperAnnouncements()
	local frame = rawget(self,"runtimeCoordinatorFrame") or self:CreateRuntimeCoordinatorFrame()
	if not self.LibChev.CanMutateOwnedRegion(frame) then return false end
	self.runtimeCoordinatorFrame = frame
	local state = { metrics={}, last=self.API.GetTime() }
	self.runtimeCoordinatorState = state
	local function current() return rawget(self,"runtimeCoordinatorState")==state and self.isEnabled end
	local function update(_,delta)
		if not current() then return end
		local runtime = state.runtime
		local now = self.API.GetTime()
		-- First paint can share the initialization timestamp. Honor the
		-- elapsed frame even if the native clock is still on that sample.
		if state.last == now and delta and delta>=.2 then now=now+delta end
		state.last=now
		local session = rawget(self,"diagnosticSession")
		if session and session.sample and session.phase=="running" then
			local elapsed = self:SafeToNumber(delta) or 0
			local sample = session.sample
			sample.frames,sample.max = sample.frames+1,math.max(sample.max,elapsed)
			if elapsed>=.05 then sample.slow=sample.slow+1 end
		end
		if not runtime or not runtime:NextDue() or runtime:NextDue()>now then return end
		local profile=self.API.ProfileMilliseconds
		local start=profile and profile()
		runtime:Flush(now)
		state.metrics.budgetYields = runtime.yields
		if start then state.metrics.maxFrameMilliseconds=math.max(state.metrics.maxFrameMilliseconds or 0,profile()-start) end
	end
	local function arm(at)
		if not current() then return end
		if at and not state.awake then frame:SetScript("OnUpdate",update); state.awake=true
		elseif not at and state.awake then frame:SetScript("OnUpdate",nil); state.awake=nil end
	end
	state.runtime = self.LibChev.NewRuntime({
		now=self.API.GetTime, wake=arm, budget=2,
		profile=function() return self.API.ProfileMilliseconds and self.API.ProfileMilliseconds() end,
		error=function(feature,err,key)
			state.metrics.interruptedStep = type(key)=="string" and key or feature
			state.metrics.interruptions = (state.metrics.interruptions or 0)+1
			self:RecordDiagnosticError(feature,err)
			-- A transient API error must not permanently disarm a recurring owner.
			if current() and type(key)=="string" then self:WakeFeature(feature,key,self.API.GetTime()+1) end
		end,
	},definitions,self)
	return true
end

function QT:ResetRuntimeCoordinator()
	local state = rawget(self, "runtimeCoordinatorState")
	if state and state.runtime then state.runtime:Stop() end
	if not state or not state.runtime then
		-- A partial enable can own native resources before the host is armed.
		for i=#definitions,1,-1 do
			local stop=definitions[i].stop
			if stop then stop(self) end
		end
	end
	self.runtimeCoordinatorState = nil
	local frame = rawget(self, "runtimeCoordinatorFrame")
	if frame and self.LibChev.CanMutateOwnedRegion(frame) then
		frame:SetScript("OnUpdate", nil)
	end
end
