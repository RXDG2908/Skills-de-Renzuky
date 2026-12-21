--!strict
-- Drive: turns a list of points into a believable drive. Corners become curves, the car keeps to its lane, slows for
-- bends, brakes to a stop, leans and dips.
--
--   local drive = Drive.build(points, { lane = 7, cruise = 45, seed = 3 })
--   local cframe, speed = Drive.sample(drive, secondsSinceStart)
--
-- The same points, options and seed always give the same drive. So the server can send those once, work out when the
-- car arrives (drive.duration), and let each client move its own copy every frame with no network traffic.

local Drive = {}

export type Options = {
	lane: number?, -- studs right of the road centre; negative drives on the left
	startOffset: number?, -- studs right of centre at the start and end (default: lane). Use these to park.
	endOffset: number?,
	blendStart: number?, -- studs taken to move between startOffset, lane and endOffset
	blendEnd: number?,
	cornerRadius: number?,
	cruise: number?, -- top speed, studs per second
	startSpeed: number?,
	acceleration: number?,
	braking: number?,
	grip: number?, -- sideways studs/s^2; lower slows more for bends
	drift: number?, -- how far it wanders inside its lane, so cars don't look like they're on rails
	lean: number?, -- 0 turns body lean and dip off
	seed: number?,
}

export type Profile = {
	positions: { Vector3 },
	headings: { Vector3 },
	speeds: { number },
	times: { number },
	roll: { number },
	pitch: { number },
	duration: number,
	length: number,
}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function roundCorners(points: { Vector3 }, radius: number): { Vector3 }
	local path = { points[1] }
	for i = 2, #points - 1 do
		local corner = points[i]
		local incoming, outgoing = corner - points[i - 1], points[i + 1] - corner
		local lengthIn, lengthOut = incoming.Magnitude, outgoing.Magnitude
		if lengthIn < 0.01 or lengthOut < 0.01 then
			continue
		end
		incoming, outgoing = incoming / lengthIn, outgoing / lengthOut
		local angle = math.acos(math.clamp(incoming:Dot(outgoing), -1, 1))
		if angle < math.rad(15) then
			table.insert(path, corner)
			continue
		end
		local cut = math.min(radius * math.tan(math.min(angle, 3) / 2), lengthIn * 0.45, lengthOut * 0.45)
		local a, b = corner - incoming * cut, corner + outgoing * cut
		for k = 0, 12 do
			local u = k / 12
			table.insert(path, a * (1 - u) ^ 2 + corner * 2 * u * (1 - u) + b * u * u)
		end
	end
	table.insert(path, points[#points])
	return path
end

local function resample(path: { Vector3 }): ({ Vector3 }, { number }, number)
	local points, distances = { path[1] }, { 0 }
	local travelled, nextAt = 0, 1
	for i = 2, #path do
		local a, b = path[i - 1], path[i]
		local length = (b - a).Magnitude
		while length > 0 and nextAt <= travelled + length do
			table.insert(points, a:Lerp(b, (nextAt - travelled) / length))
			table.insert(distances, nextAt)
			nextAt += 1
		end
		travelled += length
	end
	if travelled - distances[#distances] > 0.05 then
		table.insert(points, path[#path])
		table.insert(distances, travelled)
	end
	return points, distances, distances[#distances]
end

local function averaged(values: { number }, width: number): { number }
	local out = {}
	for i = 1, #values do
		local sum, count = 0, 0
		for j = math.max(1, i - width), math.min(#values, i + width) do
			sum += values[j]
			count += 1
		end
		out[i] = sum / count
	end
	return out
end

function Drive.build(points: { Vector3 }, options: Options?): Profile
	local opts: Options = options or {}
	local lane = opts.lane or 0
	local startOffset, endOffset = opts.startOffset or lane, opts.endOffset or lane
	local blendStart, blendEnd = math.max(opts.blendStart or 30, 1), math.max(opts.blendEnd or 45, 1)
	local cruise, grip = opts.cruise or 44, opts.grip or 30
	local acceleration, braking = opts.acceleration or 14, opts.braking or 22
	local drift, lean = opts.drift or 0.6, opts.lean or 1
	local random = Random.new(opts.seed or 1)

	if #points < 2 then
		error("Drive.build needs at least 2 points", 2)
	end
	local centre, distances, length = resample(roundCorners(points, opts.cornerRadius or 18))
	local n = #centre
	if n < 2 then
		error("Drive.build needs points that are apart from each other", 2)
	end
	local function near(list: { Vector3 }, i: number, reach: number): Vector3
		return list[math.min(n, i + reach)] - list[math.max(1, i - reach)]
	end

	-- Side to side: into the lane, a slow drift along it, and out again at the end.
	local phase1, phase2 = random:NextNumber(0, 2 * math.pi), random:NextNumber(0, 2 * math.pi)
	local positions: { Vector3 } = {}
	for i = 1, n do
		local s = distances[i]
		local ahead = flat(near(centre, i, 1))
		local right = if ahead.Magnitude > 0.001 then ahead.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
		local offset = startOffset + (lane - startOffset) * smooth(s / blendStart)
		offset += (endOffset - offset) * smooth((s - (length - blendEnd)) / blendEnd)
		local before, after = flat(centre[i] - centre[math.max(1, i - 2)]), flat(centre[math.min(n, i + 2)] - centre[i])
		local turning = if before.Magnitude > 0.001 and after.Magnitude > 0.001 then before:Angle(after) else 0
		local calm = smooth(s / 40) * smooth((length - s) / 60) * (1 - math.clamp(turning * 12, 0, 1))
		offset += drift * (math.sin(s / 41 + phase1) + 0.5 * math.sin(s / 17 + phase2)) * calm
		positions[i] = centre[i] + right * offset
	end

	-- Heading and how tight each bend is (left is positive).
	local headings: { Vector3 }, bend: { number }, speeds: { number } = {}, {}, {}
	for i = 1, n do
		local heading = near(positions, i, 2)
		headings[i] = if heading.Magnitude > 0.001 then heading.Unit else headings[i - 1] or Vector3.zAxis
	end
	for i = 1, n do
		local a, b = flat(headings[math.max(1, i - 2)]), flat(headings[math.min(n, i + 2)])
		local span = math.max(1, distances[math.min(n, i + 2)] - distances[math.max(1, i - 2)])
		bend[i] = math.asin(math.clamp(a:Cross(b).Y, -1, 1)) / span
		speeds[i] = math.min(cruise, math.sqrt(grip / math.max(math.abs(bend[i]), 1e-4)))
	end

	-- Speed: never faster than it could have sped up to, or could still brake from.
	speeds[1] = math.min(speeds[1], opts.startSpeed or 0)
	for i = 2, n do
		speeds[i] = math.min(speeds[i], math.sqrt(speeds[i - 1] ^ 2 + 2 * acceleration * (distances[i] - distances[i - 1])))
	end
	speeds[n] = 0
	for i = n - 1, 1, -1 do
		speeds[i] = math.min(speeds[i], math.sqrt(speeds[i + 1] ^ 2 + 2 * braking * (distances[i + 1] - distances[i])))
	end

	local times = { 0 }
	for i = 2, n do
		local step = (positions[i] - positions[i - 1]).Magnitude
		times[i] = times[i - 1] + step / math.max((speeds[i] + speeds[i - 1]) / 2, 0.6)
	end

	local roll: { number }, pitch: { number } = {}, {}
	for i = 1, n do
		local a, b = math.max(1, i - 1), math.min(n, i + 1)
		local change = (speeds[b] - speeds[a]) / math.max(times[b] - times[a], 1e-3)
		roll[i] = math.clamp(-speeds[i] ^ 2 * bend[i] * 0.0035, -0.07, 0.07) * lean
		pitch[i] = math.clamp(change * 0.0028, -0.035, 0.03) * lean
	end

	return {
		positions = positions,
		headings = headings,
		speeds = speeds,
		times = times,
		roll = averaged(roll, 6),
		pitch = averaged(pitch, 6),
		duration = times[n],
		length = length,
	}
end

-- Where the car is after some seconds, and how fast it is going. Before the start and after the end it stands still.
-- The CFrame is at road height and looks forwards, so put your model's pivot at the bottom centre of the car.
function Drive.sample(profile: Profile, seconds: number): (CFrame, number)
	local times = profile.times
	local low, high = 1, #times
	local t = math.clamp(seconds, 0, profile.duration)
	while high - low > 1 do
		local middle = (low + high) // 2
		if times[middle] <= t then
			low = middle
		else
			high = middle
		end
	end
	local u = (t - times[low]) / math.max(times[high] - times[low], 1e-6)
	local function between(values: { number }): number
		return values[low] + (values[high] - values[low]) * u
	end
	local position = profile.positions[low]:Lerp(profile.positions[high], u)
	local heading = profile.headings[low]:Lerp(profile.headings[high], u)
	local cframe = CFrame.lookAlong(position, heading) * CFrame.Angles(between(profile.pitch), 0, between(profile.roll))
	local moving = seconds > 0 and seconds < profile.duration
	return cframe, if moving then between(profile.speeds) else 0
end

return Drive
