--!nonstrict
-- Two shop remotes to check that RemoteFuzz works: one with no checks (it should be found),
-- one with proper checks (it should not). Test place only. Put it next to FuzzWatch in ServerScriptService:
--
--	require(script.Parent.FuzzDemo).setup()
--
-- Each player gets leaderstats Cash = 100. The remotes are WeakBuy and GuardedBuy in ReplicatedStorage, and
-- both take (itemName, amount).

local FuzzDemo = {}

local PRICES = { Sword = 50, Shield = 30 }

function FuzzDemo.setup()
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local FuzzWatch = require(script.Parent.FuzzWatch)

	local function giveStats(player)
		if player:FindFirstChild("leaderstats") then
			return
		end
		local stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		local cash = Instance.new("NumberValue")
		cash.Name = "Cash"
		cash.Value = 100
		cash.Parent = stats
		stats.Parent = player
	end
	Players.PlayerAdded:Connect(giveStats)
	for _, player in Players:GetPlayers() do
		giveStats(player)
	end

	-- No checks at all. A negative amount pays the player, NaN breaks the cash, a missing item raises an error.
	local weak = Instance.new("RemoteEvent")
	weak.Name = "WeakBuy"
	weak.Parent = ReplicatedStorage
	weak.OnServerEvent:Connect(function(player, item, amount)
		local price = PRICES[item]
		player.leaderstats.Cash.Value -= price * amount
	end)

	-- Types, whole numbers, range, enough cash, and a pause between calls.
	local guarded = Instance.new("RemoteEvent")
	guarded.Name = "GuardedBuy"
	guarded.Parent = ReplicatedStorage
	local last = {}
	guarded.OnServerEvent:Connect(function(player, item, amount)
		if os.clock() - (last[player] or 0) < 0.1 then
			return
		end
		last[player] = os.clock()
		if type(item) ~= "string" or PRICES[item] == nil then
			return
		end
		if type(amount) ~= "number" or amount ~= amount or amount % 1 ~= 0 or amount < 1 or amount > 10 then
			return
		end
		local cost = PRICES[item] * amount
		local cash = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Cash")
		if cash and cash.Value >= cost then
			cash.Value -= cost
		end
	end)

	return FuzzWatch.start({
		beforeGroup = function(player)
			local cash = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Cash")
			if cash then
				cash.Value = 100
			end
		end,
	})
end

return FuzzDemo
