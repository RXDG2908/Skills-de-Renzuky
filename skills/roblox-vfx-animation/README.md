# roblox-vfx-animation

Source: https://github.com/KanzeroG/roblox-vfx-animation, commit `47fb36e`, copied 2026-12-21. License: MIT (`LICENSE`, `CREDITS.md`, `third_party/`).
Upstream's own README is `UPSTREAM-README.md`. Left out: `docs/` (showcase media). Everything else is unchanged.

VFX plus R6/R15/creature animation, with effects synced to animation markers, hitstop, flipbooks and a prefab pack.

Notes
- `assets/VfxPack.rbxm` was parsed without opening it: no Script, LocalScript or ModuleScript inside.
- `scripts/upload.mjs` uploads to Roblox with your Open Cloud key (uploads are permanent); `scripts/codex-layer.mjs` needs the Codex CLI. Both are optional.
- `adnvli/vfxskill` is a variant of this same skill, so it was not added.
- Audited by reading, not run in Studio.
