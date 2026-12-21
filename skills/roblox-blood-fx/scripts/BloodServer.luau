-- BloodServer: ModuleScript in ServerScriptService.
-- Call BloodServer.hit() only from server code, after the hit was validated.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RANGE = 150 -- studs; players further away are not told
local MIN_INTERVAL = 0.08 -- seconds between bursts on the same victim
local FULL_DAMAGE = 50 -- damage that gives the strongest burst

local remote = ReplicatedStorage:FindFirstChild("BloodFxEvent")
if not remote then
	remote = Instance.new("UnreliableRemoteEvent")
	remote.Name = "BloodFxEvent"
	remote.Parent = ReplicatedStorage
end

local lastBurst = setmetatable({}, { __mode = "k" })

local BloodServer = {}

function BloodServer.hit(victim, position, direction, damage)
	if ReplicatedStorage:GetAttribute("BloodMax") == "Off" then
		return
	end

	local now = os.clock()
	if lastBurst[victim] and now - lastBurst[victim] < MIN_INTERVAL then
		return
	end
	lastBurst[victim] = now

	local intensity = math.clamp(damage / FULL_DAMAGE, 0.2, 1)
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - position).Magnitude <= RANGE then
			remote:FireClient(player, victim, position, direction, intensity)
		end
	end
end

return BloodServer
