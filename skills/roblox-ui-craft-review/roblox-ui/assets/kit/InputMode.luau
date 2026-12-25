--!strict
local UserInputService = game:GetService("UserInputService")

export type Mode = "mouse" | "touch" | "gamepad"

local InputMode = {}

function InputMode.get(): Mode
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Touch then
		return "touch"
	elseif preferred == Enum.PreferredInput.Gamepad or preferred == Enum.PreferredInput.MicroGamepad then
		return "gamepad"
	end
	return "mouse"
end

-- Calls back now and on every change. Disconnect the result when done.
function InputMode.observe(callback: (mode: Mode) -> ()): RBXScriptConnection
	local connection = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		callback(InputMode.get())
	end)
	callback(InputMode.get())
	return connection
end

-- InputMode.pick({ mouse = "Click", touch = "Tap", gamepad = "Press A" })
function InputMode.pick(choices: { mouse: string, touch: string, gamepad: string }): string
	local mode = InputMode.get()
	if mode == "touch" then
		return choices.touch
	elseif mode == "gamepad" then
		return choices.gamepad
	end
	return choices.mouse
end

return InputMode
