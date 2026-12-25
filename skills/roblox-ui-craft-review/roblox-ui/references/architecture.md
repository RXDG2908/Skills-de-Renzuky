# UI architecture and security

## Shape

```text
ReplicatedStorage
  UIKit/            Theme, Layers, Button, Window, Toast, Motion, Format
  Shared/Config     item names, in-game prices (read by both sides)
  Remotes/
StarterPlayer/StarterPlayerScripts
  UI.client.luau    one entry point
  Screens/          Hud, Shop, Inventory, Settings (one module each)
ServerScriptService
  Services/         the only code that changes money, items and progress
```

If the project already has a structure or a framework, follow it.

## State flows one way

```text
server data -> attributes / values / remote events -> client state -> UI
player input -> remote (intent only) -> server validates -> new server data
```

UI renders from state. It does not keep the truth in its own labels: never parse `label.Text` to learn the balance.

```luau
local player = game:GetService("Players").LocalPlayer

local function renderCoins()
	coinsLabel.Text = Format.abbreviate(player:GetAttribute("Coins") or 0)
end

player:GetAttributeChangedSignal("Coins"):Connect(renderCoins)
renderCoins() -- the value may already be there
```

## Lifetimes

- Build once, show and hide after.
- Every connection has an owner that disconnects it. Destroying an instance disconnects its own signals, but not connections your code made to services or to other objects.
- Keep a list of connections per screen and clear it in `destroy`.
- `ResetOnSpawn = false` for persistent UI.
- With streaming on, wait for world parts a UI adorns, and handle them streaming out.

## Remotes

The client sends **what the player wants**, never **what it costs or gives**.

```luau
-- Server
local lastCall: { [Player]: number } = {}

purchaseRemote.OnServerInvoke = function(player: Player, itemId: unknown): (boolean, string)
	if type(itemId) ~= "string" then
		return false, "bad_request"
	end

	local now = os.clock()
	if now - (lastCall[player] or 0) < 0.25 then
		return false, "slow_down"
	end
	lastCall[player] = now

	local item = ShopConfig.items[itemId] -- the server's price, not the client's
	if not item then
		return false, "unknown_item"
	end

	-- Check and spend with no yield in between, or two requests can both pass.
	return Wallet.tryBuy(player, itemId, item.price)
end

Players.PlayerRemoving:Connect(function(player)
	lastCall[player] = nil
end)
```

Check every argument's type, range and size; check the player is allowed to do it now (distance, round state, ownership); rate limit.

## Robux purchases

- The client may open a prompt; it never grants anything.
- Developer products are granted only in the server's `MarketplaceService.ProcessReceipt`, which returns `PurchaseGranted` only after the grant is saved. One `ProcessReceipt` per game.
- Passes: check `UserOwnsGamePassAsync` on the server.
- Prices in UI come from `GetProductInfoAsync`.
- Use `PolicyService` before showing paid random items, and show odds.

## Text from players

- Anything one player typed that another will see is filtered on the server (`TextService:FilterStringAsync`) or sent through `TextChatService`.
- In `RichText`, escape it:

```luau
local function escapeRichText(text: string): string
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"):gsub("'", "&apos;"))
end
```

## Do not

- Put game rules in UI scripts.
- Use `_G` to talk between screens; require a module or use a signal.
- Hide a security check by hiding a button. An exploiter can fire the remote directly.
