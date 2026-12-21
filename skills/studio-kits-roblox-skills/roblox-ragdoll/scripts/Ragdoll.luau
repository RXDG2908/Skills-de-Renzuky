--!strict
-- Ragdolls that work on the new avatar joints (AnimationConstraint) and on old Motor6D rigs, R15 and R6.
--
-- Server:         Ragdoll.start(character, 3)      falls over, gets up after 3 seconds
-- LocalScript:    Ragdoll.client()                 once, so players' own characters go limp properly

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ATTRIBUTE = "Ragdolled"

-- cone, lowest twist, highest twist. The same limits Roblox puts on its own avatars.
local LIMITS: { [string]: { number } } = {
	Neck = { 45, -40, 40 }, Waist = { 20, -40, 20 },
	Shoulder = { 110, -85, 85 }, Elbow = { 20, 5, 120 }, Wrist = { 30, -10, 10 },
	Hip = { 40, -5, 80 }, Knee = { 5, -120, -5 }, Ankle = { 10, -10, 10 },
}
-- R6 joints are turned differently, so they get one loose limit.
local LOOSE = { 60, -45, 45 }

type Doll = {
	humanoid: Humanoid, root: BasePart, made: { Instance }, joints: { any }, collide: { [BasePart]: boolean },
	token: {}, gone: RBXScriptConnection, auto: boolean,
}
local dolls: { [Model]: Doll } = {}

local Ragdoll = {}

local function limitsFor(name: string): { number }
	for key, limits in LIMITS do
		if name:gsub("^Left", ""):gsub("^Right", "") == key then
			return limits
		end
	end
	return LOOSE
end

local function isRoot(joint: Instance): boolean
	return joint.Name == "Root" or joint.Name == "RootJoint"
end

-- Old rigs have no sockets, so they get some while they are limp.
local function addSocket(joint: Motor6D, made: { Instance })
	local part0, part1 = joint.Part0, joint.Part1
	if not part0 or not part1 then
		return
	end
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Name, a1.Name = "RagdollAttachment", "RagdollAttachment"
	a0.CFrame, a1.CFrame = joint.C0, joint.C1
	a0.Parent, a1.Parent = part0, part1
	local limits = limitsFor(joint.Name)
	local socket = Instance.new("BallSocketConstraint")
	socket.Name = "RagdollSocket"
	socket.Attachment0, socket.Attachment1 = a0, a1
	socket.LimitsEnabled, socket.TwistLimitsEnabled = true, true
	socket.UpperAngle, socket.TwistLowerAngle, socket.TwistUpperAngle = limits[1], limits[2], limits[3]
	socket.Parent = part1
	local pass = Instance.new("NoCollisionConstraint")
	pass.Part0, pass.Part1 = part0, part1
	pass.Parent = part1
	table.insert(made, a0)
	table.insert(made, a1)
	table.insert(made, socket)
	table.insert(made, pass)
end

local function setLimp(humanoid: Humanoid, limp: boolean)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, not limp)
	if humanoid.Health > 0 then
		humanoid:ChangeState(if limp then Enum.HumanoidStateType.Physics else Enum.HumanoidStateType.GettingUp)
	end
end

-- Roblox hands NPCs to the device of a player nearby, and that device ignores the server when it says "get up".
-- So the server takes the NPC for as long as it is limp. Returns whether Roblox was choosing the owner.
local function own(root: BasePart): boolean
	if not root:CanSetNetworkOwnership() then
		return false
	end
	local auto = root:GetNetworkOwnershipAuto()
	root:SetNetworkOwner(nil)
	return auto
end

function Ragdoll.isActive(character: Model): boolean
	return character:GetAttribute(ATTRIBUTE) == true
end

-- Makes a character go limp. With seconds it gets up by itself. push is a speed in studs per second.
function Ragdoll.start(character: Model, seconds: number?, push: Vector3?)
	if RunService:IsClient() and not RunService:IsServer() then
		error("Call Ragdoll.start on the server, so everyone sees it", 2)
	end
	local doll = dolls[character]
	if not doll then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or not root:IsA("BasePart") then
			return
		end
		local new: Doll = {
			humanoid = humanoid, root = root, made = {}, joints = {}, collide = {}, token = {}, auto = false,
			gone = character.Destroying:Connect(function()
				dolls[character] = nil
			end),
		}
		doll = new
		dolls[character] = doll
		local npc = not Players:GetPlayerFromCharacter(character)
		if npc then
			doll.auto = own(root)
		end
		for _, inst in character:GetDescendants() do
			-- The joint to the HumanoidRootPart stays, so the character gets up where it lies.
			if inst:IsA("AnimationConstraint") and inst.Enabled and not isRoot(inst) then
				table.insert(doll.joints, inst)
			elseif inst:IsA("Motor6D") and inst.Enabled and not isRoot(inst) and inst:FindFirstAncestorOfClass("Tool") == nil then
				addSocket(inst, doll.made)
				table.insert(doll.joints, inst)
			elseif inst:IsA("BasePart") and inst.Parent == character then
				doll.collide[inst] = inst.CanCollide
			end
		end
		for _, joint in doll.joints do
			joint.Enabled = false
		end
		for part in doll.collide do
			part.CanCollide = part ~= root
		end
		character:SetAttribute(ATTRIBUTE, true)
		if npc then
			setLimp(humanoid, true)
		end
	end
	if push then
		for part in doll.collide do
			part:ApplyImpulse(push * part:GetMass())
		end
	end
	local token = {}
	doll.token = token
	if seconds then
		task.delay(seconds, function()
			if dolls[character] == doll and doll.token == token then
				Ragdoll.stop(character)
			end
		end)
	end
end

function Ragdoll.stop(character: Model)
	local doll = dolls[character]
	-- The dead stay down.
	if not doll or doll.humanoid.Health <= 0 then
		return
	end
	dolls[character] = nil
	doll.gone:Disconnect()
	for part, collide in doll.collide do
		part.CanCollide = collide
	end
	for _, joint in doll.joints do
		joint.Enabled = true
	end
	for _, inst in doll.made do
		inst:Destroy()
	end
	character:SetAttribute(ATTRIBUTE, nil)
	if not Players:GetPlayerFromCharacter(character) then
		own(doll.root)
		setLimp(doll.humanoid, false)
		if doll.auto then
			-- Once it stands, Roblox can choose again.
			task.delay(1, function()
				if not dolls[character] and doll.root.Parent and doll.root:CanSetNetworkOwnership() then
					doll.root:SetNetworkOwnershipAuto()
				end
			end)
		end
	end
end

-- Goes limp instead of falling apart when it dies. Call it once for every new character.
function Ragdoll.onDeath(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.BreakJointsOnDeath = false
	humanoid.Died:Once(function()
		Ragdoll.start(character)
	end)
end

-- A player's device controls its own character, so the Humanoid has to be told there.
function Ragdoll.client()
	local player = Players.LocalPlayer
	local function watch(character: Model)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		local function apply()
			local limp = Ragdoll.isActive(character)
			if limp or humanoid:GetState() == Enum.HumanoidStateType.Physics then
				setLimp(humanoid, limp)
			end
		end
		character:GetAttributeChangedSignal(ATTRIBUTE):Connect(apply)
		apply()
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

return Ragdoll
