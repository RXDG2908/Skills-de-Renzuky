--!strict
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Motion = {}

-- Properties that move something. With Reduce Motion on they are set at once;
-- fades and color changes still tween.
local MOVES: { [string]: boolean } = {
	AnchorPoint = true,
	CanvasPosition = true,
	Position = true,
	Rotation = true,
	Scale = true,
	Size = true,
}

function Motion.reduced(): boolean
	return GuiService.ReducedMotionEnabled
end

function Motion.to(
	instance: Instance,
	duration: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?,
	onDone: (() -> ())?
): Tween?
	local tweened: { [string]: any } = {}
	local hasTween = false
	local reduced = Motion.reduced()

	for property, value in goal do
		if duration <= 0 or (reduced and MOVES[property]) then
			(instance :: any)[property] = value
		else
			tweened[property] = value
			hasTween = true
		end
	end

	if not hasTween then
		if onDone then
			task.defer(onDone)
		end
		return nil
	end

	local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	local tween = TweenService:Create(instance, info, tweened)

	if onDone then
		-- A replaced tween reports Cancelled, and its follow-up must not run.
		tween.Completed:Once(function(state: Enum.PlaybackState)
			if state == Enum.PlaybackState.Completed then
				onDone()
			end
		end)
	end

	tween:Play()
	return tween
end

-- Rolls a number from one value to another. Returns a function that stops it.
function Motion.countTo(from: number, to: number, duration: number, onStep: (value: number) -> ()): () -> ()
	if duration <= 0 or Motion.reduced() then
		onStep(to)
		return function() end
	end

	local elapsed = 0
	local connection: RBXScriptConnection
	-- slop-ignore CL-03: runs only while a roll-up is in progress, then disconnects
	connection = RunService.Heartbeat:Connect(function(delta: number)
		elapsed += delta
		local alpha = math.min(elapsed / duration, 1)
		local eased = 1 - (1 - alpha) ^ 2
		onStep(if alpha >= 1 then to else from + (to - from) * eased)
		if alpha >= 1 then
			connection:Disconnect()
		end
	end)

	return function()
		connection:Disconnect()
	end
end

return Motion
