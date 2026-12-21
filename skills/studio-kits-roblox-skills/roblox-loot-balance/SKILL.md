---
name: roblox-loot-balance
description: Designs and balances loot, rewards and prices in Roblox games by simulating thousands of runs. Use when adding loot tables, spawn chances, rarities, rewards or prices, or when the economy feels too generous, too stingy or too random.
---

# Loot and economy balance

## Steps

1. Ask for the target in plain words: what should one run be worth, and how long should the first upgrade take?
2. Describe the place with `scripts/LootBudget.luau`: items with values and weights, spots, room limits, minimum and maximum.
3. Simulate before you change the game:

```lua
print(LootBudget.report(LootBudget.simulate(house, 2000)))
```

4. Change one number at a time and compare with the same seed.
5. Look at the spread, not just the average. If the best tenth of runs is worth five times the worst, the rest feels like bad luck.
6. Check the time to each upgrade: price divided by earnings per minute.

## Traps

- A place that contains more than a player can carry is worth what they can carry.
- With more players, the same loot is shared. Simulate one player and a full team.
- Two systems that spawn loot separately add up. Include both.
- An item that is worth a lot and always there becomes the only thing anyone takes.
- Check that the spot is free and big enough before placing an item. Overlapping loot looks broken.
- Random items sold for Robux need their odds shown, and some countries don't allow them. Read Roblox's current rules.

## Done when

- The report matches the target, and you gave the user the average, the usual range and the time to the first upgrade.
