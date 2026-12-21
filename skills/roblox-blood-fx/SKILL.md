---
name: roblox-blood-fx
description: Stylized blood effects for Roblox combat - hit bursts, droplets, floor and wall splats that fade, an in-game off switch and mobile limits - kept inside Roblox content maturity rules. Use when a Roblox game needs blood, sangre, salpicaduras, gore, bleeding, wound or hit splatter VFX, or when choosing the maturity label for a violent game.
---

# Roblox blood effects

The server confirms the hit, each client draws the blood. Blood never decides damage.

## 1. Choose the level first

Roblox rates blood by realism and amount. Rules change: open the
[official page](https://create.roblox.com/docs/production/promotion/content-maturity) before release.

| Look | Label it points to (read 2026-12-21) |
|---|---|
| Light unrealistic blood | Minimal |
| Heavy unrealistic blood | Mild |
| Light realistic blood | Moderate |
| Heavy realistic blood | Restricted (age-verified 18+) |

- Other content (violence, fear, language) can raise the label. The owner answers the questionnaire truthfully.
- Realistic or excessive blood can be moderated **whatever the label says**.
- Default to **unrealistic**: flat color, round drops, no wounds, no organs, no dismemberment.
  If the user asks for realistic gore, tell them the label and audience cost before building it.
- Do not upload painted blood-splat textures by default: creators report rejections. Tint a plain
  white round texture, or use parts as this kit does. Uploads are moderated on the owner's account.

## 2. Install

1. `scripts/BloodServer.luau` -> ModuleScript `BloodServer` in ServerScriptService.
2. `scripts/BloodFx.luau` -> ModuleScript `BloodFx` in ReplicatedStorage.
3. In a LocalScript in StarterPlayerScripts: `require(game.ReplicatedStorage.BloodFx).start()`
4. In the server damage code, **after** the hit is validated and damage applied:

```luau
BloodServer.hit(victimModel, hitPosition, (hitPosition - attackerRoot.Position), damage)
```

Never let a client ask for blood through a remote: exploiters would spam it on everybody.

## 3. Settings

- `ReplicatedStorage:SetAttribute("BloodMax", "Low")` on the server caps the whole game: `Off`, `Low`, `Full`.
- `player:SetAttribute("BloodLevel", "Off")` on that player's client is their own choice. The lower one wins.
- Add a visible Blood option (Off / Low / Full) to the settings menu, and save it with the player data.
- `BloodFx.Color` changes the look: dark red, black ink, green for monsters, or bright confetti colors.
- With blood off, the hit must still read: keep the flash, sound and hitstop.

## 4. Make it feel good

- Spray along the attack direction, not in a ball. Scale it with damage: a jab is a few drops.
- Fire on the contact frame, together with hitstop, sound and camera kick.
- Do not make it glow (`LightEmission` 0). Neon red reads as pink or fire.
- Heavy hits only: a floor splat. Splats on every tick of poison are noise.

Pair with, in this library: `roblox-combat-tools`, `roblox-hit-check` (validated hits),
`roblox-ragdoll` (deaths), `roblox-game-feel` (hitstop, shake), `roblox-audio`.

## 5. Budgets built into the kit

| Limit | Low, or touch device | Full |
|---|---|---|
| Particles per hit | up to 10 | up to 28 |
| Splats per hit | 1 | up to 4 |
| Splats alive | 20 | 60 |

Also: 150-stud range, 12 pooled emitters, one burst per victim every 0.08 s. These numbers are
starting points: profile on a real phone and tune.

## 6. Traps

- Splats land only on anchored parts and terrain. On a moving platform they would float.
- Splat parts have `CanCollide`, `CanTouch` and `CanQuery` off, so they never block bullets.
- Create splats on the client. On the server they replicate to everyone and cost bandwidth.
- `UnreliableRemoteEvent` may drop a burst. That is fine for blood, never for damage.
- With streaming on, the victim may be `nil` on a client. The kit handles it; custom code must too.

## Done when

- Two clients see the same hit; the player with blood `Off` sees none, but still feels the hit.
- 50 quick hits leave no more splats than the limit, and they all fade.
- No errors in Output after a victim dies or leaves mid-burst.
- The maturity questionnaire matches what the game shows at `BloodMax`.
