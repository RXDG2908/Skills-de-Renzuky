-- Shows every animation and effect of one model in a loop. Delete this script when you have seen enough.
local model = workspace:WaitForChild("@NAME@")

local function once(name: string, seconds: number)
	model:SetAttribute(name, workspace:GetServerTimeNow())
	task.wait(seconds)
end

local function hold(name: string, value: any, off: any, seconds: number)
	model:SetAttribute(name, value)
	task.wait(seconds)
	model:SetAttribute(name, off)
end

while model.Parent do
	task.wait(5) -- idle
	if model:FindFirstChild("Lid", true) or model:FindFirstChild("Door", true) then
		hold("Open", true, false, 4)
		continue
	elseif not model:FindFirstChild("Head", true) then
		hold("Power", true, false, 4)
		continue
	end
	hold("Breath", true, false, 5)
	task.wait(4)
	once("Roar", 4)
	hold("Anim", "Walk", "Auto", 4)
	hold("Anim", "Run", "Auto", 4)
	task.wait(1)
	once("Slam", 4)
	hold("Anim", "Fly", "Auto", 6)
	task.wait(1)
	once("Bite", 2)
	hold("Power", true, false, 4)
end
