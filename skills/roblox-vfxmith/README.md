# roblox-vfxmith

Source: https://github.com/Frxctured/roblox-vfxmith, commit `4c21a57`, copied 2026-12-21. License: MIT (`LICENSE`); see also `THIRD_PARTY.md` and `LICENSES/`.
Upstream's own README is `UPSTREAM-README.md`. Left out: the gallery website (`site/`, `index.html`). Everything else is unchanged.

Six skills: `vfx` (router), `vfx-make`, `vfx-find` (searches 1,927 open-source effects), `vfx-replicate` (experimental), `vfx-study-pack` (checks downloaded packs for backdoors), `vfx-feedback`.

Notes
- `vfx-find` needs `catalog/*.gz`. The library's `.gitignore` keeps `.gz` and images out of git, so on a fresh clone get `catalog/` (and `gallery/`) from the source link above.
- Texture ids and gallery images belong to their creators. For a published game, prefer your own textures.
- `kit/scripts/get_pack.py` downloads a ~410 MB pack; `kit/scripts/rbx_assets.py` uploads to Roblox with your API key. Both are optional: run them only on purpose.
- Audited by reading, not run in Studio.
