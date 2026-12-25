-- Sound of one model. Runs on each player's computer and follows the same attributes as VoxelAnim and VoxelVFX, so the
-- server only sets attributes. Extra ones: SFX = false mutes it, SfxVolume = 0..2 turns it down or up.
-- BANK is data: every event is a list of layers that sound together. Change the sound there, not in the code below.
--   id (or ids: one at random)  rms: measured loudness  level: loudness wanted in dB (-12 loud, -20 normal, -32 background)
--   at: seconds after the event  from: second of the file to start at  len: seconds to play  fin, fout: fades
--   pitch, vary: speed and its random change  loop  on: Mouth, Core, Feet or a bone name  voice: goes through the voice chain
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

--@BANK@
local model = script.Parent
local count = -1
while count ~= #model:GetDescendants() or not model:FindFirstChildWhichIsA("BasePart", true) do
	count = #model:GetDescendants()
	task.wait(0.3)
end
local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
local H = BANK.height * model:GetScale()
local FAR = H * BANK.reach

-- 3D sound needs a listener; most new places have one already
task.delay(1, function()
	if Workspace.CurrentCamera and not game:FindFirstChildWhichIsA("AudioListener", true) then
		local ear = Instance.new("AudioListener")
		ear.Parent = Workspace.CurrentCamera
		local out = Instance.new("AudioDeviceOutput")
		out.Parent = SoundService
		local wire = Instance.new("Wire")
		wire.SourceInstance, wire.TargetInstance, wire.Parent = ear, out, ear
	end
end)

-- ---------- where it sounds from: sources -> (voice chain) -> gain -> limiter -> emitter ----------
-- An emitter alone is heard by one ear only as soon as it is 25 degrees to a side (measured), wrong for something big.
-- So part of the sound also goes straight to both ears: most of it up close (`wide`), none far away.
local made: { Instance } = {}
local function new(class: string, parent: Instance, props: { [string]: any }?): any
	local i = Instance.new(class)
	for k, v in props or {} do
		(i :: any)[k] = v
	end
	i.Parent = parent
	return i
end
local function wire(a: Instance, b: Instance)
	new("Wire", b, { SourceInstance = a, TargetInstance = b })
end

local folder = new("Folder", script, { Name = "Sounds" })
local buses, wides = {}, {}
local function bus(place: string, voice: boolean): Instance
	local key = place .. (if voice then "_voice" else "")
	if buses[key] then
		return buses[key]
	end
	local at = model:FindFirstChild("FX_" .. place, true) or model:FindFirstChild(place, true) or root
	if place == "Feet" then
		at = new("Attachment", root, { Name = "SfxFeet", Position = Vector3.new(0, H * 0.03, 0) })
		table.insert(made, at)
	end
	local emitter = new("AudioEmitter", at, { Name = "Sfx" .. key })
	table.insert(made, emitter)
	-- full volume up to 1.5 times its height, gone at `reach` times
	emitter:SetDistanceAttenuation({ [0] = 0.6, [H * 1.5] = 0.6, [H * 4] = 0.4, [H * 9] = 0.16, [FAR] = 0 })
	local limiter = new("AudioLimiter", folder, { MaxLevel = -3, Release = 0.12 })
	wire(limiter, emitter)
	local both = new("AudioFader", folder, { Name = "Wide", Volume = 0 })
	wire(limiter, both)
	table.insert(wides, { fader = both, at = at })
	local gain = new("AudioFader", folder, { Name = "Gain", Volume = BANK.gain or 1 })
	wire(gain, limiter)
	local enter = gain
	if voice then
		local v = BANK.voice or {}
		local room = new("AudioReverb", folder, { DecayTime = v.decay or 1.8, WetLevel = v.wet or -13, DryLevel = 0 })
		wire(room, gain)
		enter = new("AudioEqualizer", folder, { LowGain = v.low or 3, MidGain = v.mid or 0, HighGain = v.high or -2 })
		wire(enter, room)
	end
	buses[key] = enter
	return enter
end

-- ---------- layers ----------
-- every file of a layer is a voice of its own: a new step takes a free one and the last step rings out, never cut short
local events: { [string]: { any } } = {}
for name, layers in BANK.events do
	events[name] = {}
	for _, d in layers do
		local L = { d = d, voices = {}, last = nil, asked = -1, vol = 10 ^ (d.level / 20) / d.rms }
		for _, id in d.ids or { d.id } do
			local p = new("AudioPlayer", folder, { Name = name, Asset = "rbxassetid://" .. id, Volume = 0, Looping = d.loop == true })
			if d.loop and d.from and d.len then
				p.LoopRegion = NumberRange.new(d.from, d.from + d.len)
			end
			wire(p, bus(d.on or "Core", d.voice == true))
			table.insert(L.voices, { player = p, born = -1 })
		end
		table.insert(events[name], L)
	end
end

local function play(name: string, loud: number?)
	local now = os.clock()
	for _, L in events[name] or {} do
		local free, oldest = {}, L.voices[1]
		for _, v in L.voices do
			if v.born < 0 and v ~= L.last then
				table.insert(free, v)
			end
			if v.born < oldest.born then
				oldest = v
			end
		end
		local v = free[math.random(math.max(#free, 1))] or oldest
		L.last, L.asked = v, now
		v.born, v.stop, v.started, v.loud = now + (L.d.at or 0), nil, false, loud or 1
	end
end
local function stop(name: string)
	for _, L in events[name] or {} do
		for _, v in L.voices do
			v.stop = v.stop or os.clock()
		end
	end
end

local master = 1
local function run(L: any, v: any, now: number)
	local d, p = L.d, v.player
	if v.born < 0 then
		return
	end
	if now < v.born then
		if v.stop then
			v.born = -1 -- stopped before it began
		end
		return
	end
	if not v.started then
		v.started = true
		p:Stop()
		p.PlaybackSpeed = (d.pitch or 1) * (1 + (math.random() * 2 - 1) * (d.vary or 0.04)) / BANK.size
		p.TimePosition = d.from or 0
		p:Play()
	end
	local t, fout = now - v.born, d.fout or 0.08
	local g = math.clamp(t / math.max(d.fin or 0.01, 0.001), 0, 1)
	if v.stop then
		g *= 1 - (now - v.stop) / fout
	elseif d.len and not d.loop then
		g *= math.clamp((d.len - t) / fout, 0, 1)
	end
	if g <= 0 and t > 0.1 or not p.IsPlaying and t > 0.3 then
		p:Stop()
		p.Volume, v.born = 0, -1
		return
	end
	p.Volume = math.min(3, L.vol * v.loud * master * math.max(0, g))
end

-- ---------- what happens to the model ----------
for attribute, event in { Roar = "roar", Slam = "slam", Bite = "bite", Attack = "attack", Draw = "draw" } do
	model:GetAttributeChangedSignal(attribute):Connect(function()
		if model:GetAttribute(attribute) then
			play(event)
		end
	end)
end
-- VoxelAnim says when a foot lands and when the wings push down
-- two feet that land almost together are one stride: the first is the blow, the second only a touch (run_2, step_2)
local lastFoot = -1
model:GetAttributeChangedSignal("StepCue"):Connect(function()
	local kind = if (model:GetAttribute("StepRun") or 0) > 0.5 and events.run then "run" else "step"
	local now = os.clock()
	if now - lastFoot < (BANK.pair or 0.15) then
		play(kind .. "_2")
	else
		lastFoot = now
		play(kind)
	end
end)
model:GetAttributeChangedSignal("FlapCue"):Connect(function()
	play("flap", model:GetAttribute("FlapLoud") or 1)
end)

local held = { Breath = "breath", Power = "power", Open = "open", Engine = "engine" }
local was: { [string]: boolean } = {}
for attribute in held do
	was[attribute] = model:GetAttribute(attribute) == true
end
local silent, dead, nextCall = true, false, os.clock() + 4

local link = RunService.Heartbeat:Connect(function()
	local now = os.clock()
	local camera = Workspace.CurrentCamera
	local near = model:IsDescendantOf(Workspace)
		and model:GetAttribute("SFX") ~= false
		and camera ~= nil
		and (camera.CFrame.Position - root.Position).Magnitude < FAR
	if not near then
		if not silent then
			silent = true
			for name, layers in events do
				for _, L in layers do
					for _, v in L.voices do
						v.born = -1
						v.player:Stop()
						v.player.Volume = 0
					end
				end
			end
			for attribute in held do
				was[attribute] = false
			end
		end
		return
	end
	if silent then
		silent = false
		play("idle")
	end
	master = model:GetAttribute("SfxVolume") or 1

	local speakers = SoundService:FindFirstChildWhichIsA("AudioDeviceOutput", true)
	for _, w in wides do
		if speakers and not w.wired then
			w.wired = true
			local link_ = Instance.new("Wire")
			link_.SourceInstance, link_.TargetInstance, link_.Parent = w.fader, speakers, w.fader
		end
		local p = if w.at:IsA("Attachment") then w.at.WorldPosition else w.at.Position
		local far = (camera.CFrame.Position - p).Magnitude / H
		w.fader.Volume = (BANK.wide or 0.6) * math.clamp((7 - far) / 5.5, 0, 1) ^ 1.5
	end

	for attribute, event in held do
		local on = model:GetAttribute(attribute) == true
		if on ~= was[attribute] then
			was[attribute] = on
			if on then
				play(event)
				stop(event .. "_end")
			else
				-- cut before the strike: no tail either
				local first = events[event] and events[event][1]
				local held_ = if first then now - (first.asked or now) else 0
				stop(event)
				if held_ > (BANK.hold or 0) then
					play(event .. "_end")
				end
			end
		end
	end
	if model:GetAttribute("Dissolve") and not dead then
		dead = true
		stop("idle")
		stop("breath")
		stop("power")
		play("dissolve")
	elseif not model:GetAttribute("Dissolve") and dead then
		dead = false
		play("idle")
	end
	-- now and then it makes itself heard, never over something louder
	if events.call and now > nextCall and not dead then
		nextCall = now + BANK.every[1] + math.random() * (BANK.every[2] - BANK.every[1])
		if not was.Breath then
			play("call")
		end
	end
	for _, layers in events do
		for _, L in layers do
			for _, v in L.voices do
				run(L, v, now)
			end
		end
	end
end)

script.Destroying:Connect(function()
	link:Disconnect()
	for _, i in made do
		i:Destroy()
	end
end)
