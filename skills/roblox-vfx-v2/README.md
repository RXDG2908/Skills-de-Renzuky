# roblox-vfx-v2

Source: https://github.com/1nird/roblox-vfx-v2 (`skills/roblox-vfx`), commit `b2a2a1d`, copied 2026-12-21.
License: rxz free licence (`LICENSE.txt`): use it in any project, including commercial Roblox games; **do not sell the skill**; keep the licence file with copies.
Upstream's own README is `UPSTREAM-README.md`. The skill files are unchanged. The skill's own name is `roblox-vfx`.

Builds effects outside Studio in a browser simulator (`python sim/serve.py`), with generated textures and Blender meshes, then exports a Studio kit.

Notes
- Needs Python with numpy, scipy and Pillow; Blender for meshes. The simulator page loads three.js and fonts from public CDNs.
- First use: copy `LOCAL.template.md` to `LOCAL.md` and fill in your paths. Do not commit `LOCAL.md`.
- Audited by reading, not run.
