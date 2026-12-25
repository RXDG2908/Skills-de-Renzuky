-- Measures many sounds at once, in silence. Paste in execute_luau with datamodel_type Client while the game is in Play.
-- Put the ids here, at most 40 at a time:
local IDS = { --@IDS@
}
local LISTEN = 8 -- seconds of each sound to measure
local LOW, HIGH = 180, 2500 -- Hz: below LOW is weight, above HIGH is air and bite

local RunService = game:GetService("RunService")
local folder = Instance.new("Folder")
folder.Name = "SfxMeasure"
folder.Parent = game:GetService("SoundService")

local rows = {}
for _, id in IDS do
	local player = Instance.new("AudioPlayer")
	player.Asset = "rbxassetid://" .. id
	player.Volume = 1
	player.Parent = folder
	local analyzer = Instance.new("AudioAnalyzer")
	analyzer.Parent = folder
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance, wire.Parent = player, analyzer, analyzer
	table.insert(rows, { id = id, player = player, analyzer = analyzer, rms = {}, peak = 0, low = 0, high = 0, all = 0 })
end
local limit = os.clock() + 12
while os.clock() < limit do
	local waiting = false
	for _, r in rows do
		waiting = waiting or not r.player.IsReady
	end
	if not waiting then
		break
	end
	task.wait(0.1)
end
for _, r in rows do
	r.player:Play()
end
local frame, t0 = 0, os.clock()
while os.clock() - t0 < LISTEN do
	RunService.Heartbeat:Wait()
	frame += 1
	for i, r in rows do
		local at = r.player.TimePosition
		if not r.player.IsPlaying and #r.rms > 0 then
			continue
		end
		table.insert(r.rms, { at, r.analyzer.RmsLevel })
		r.peak = math.max(r.peak, r.analyzer.PeakLevel)
		if (frame + i) % 4 == 0 then
			local s = r.analyzer:GetSpectrum()
			for b, v in s do
				local hz, e = (b - 0.5) * 24000 / #s, v * v
				r.all += e
				if hz < LOW then
					r.low += e
				elseif hz > HIGH then
					r.high += e
				end
			end
		end
	end
end

local out = { "id,seconds,peak,rms,start,loudest_at,low%,high%,shape (12 slices, 0-9)" }
for _, r in rows do
	local length = r.player.TimeLength
	if not r.player.IsReady or length == 0 then
		table.insert(out, r.id .. ",DOES NOT LOAD")
		continue
	end
	local top, topAt, sum, n, start = 0, 0, 0, 0, nil
	for _, s in r.rms do
		if s[2] > top then
			top, topAt = s[2], s[1]
		end
	end
	local slices, span = table.create(12, 0), math.min(length, LISTEN)
	for _, s in r.rms do
		if s[2] > top * 0.1 then
			sum, n, start = sum + s[2] ^ 2, n + 1, start or s[1]
		end
		local k = math.clamp(math.floor(s[1] / span * 12) + 1, 1, 12)
		slices[k] = math.max(slices[k], s[2])
	end
	local shape = ""
	for _, v in slices do
		shape ..= tostring(math.floor(v / math.max(top, 1e-6) * 9 + 0.5))
	end
	table.insert(out, string.format("%s,%.2f,%.2f,%.3f,%.2f,%.2f,%d,%d,%s", r.id, length, r.peak, math.sqrt(sum / math.max(n, 1)),
		start or 0, topAt, r.low / math.max(r.all, 1e-9) * 100, r.high / math.max(r.all, 1e-9) * 100, shape))
end
folder:Destroy()
return table.concat(out, "\n")
