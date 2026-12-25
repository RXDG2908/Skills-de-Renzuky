# Into Roblox Studio

1. Import `<Name>.fbx`. It creates permanent assets on the user's account, so have their go-ahead. Two ways:
   - **Claude does it** through the Studio MCP: load the Roblox skill `rbx-import-asset` and follow it. It needs a
     published place (private is fine), the scopes `asset:read` and `asset:write`, and an upload folder the user approved
     in Assistant Settings > MCP Permissions. `get_permissions` tells what is missing. Keep the rig, and scale the model
     to the height in `<Name>_report.txt`: those sizes are already studs, do not divide by 0.28.
   - **The user does it:** File > Import 3D, keep it rigged, insert into the Workspace.
2. Run `<Name>_setup.luau`: paste it into the Command Bar and press Enter, or run it through the Studio MCP
   (`execute_luau`, Edit mode) if Claude is connected. It tints the stud texture with the palette and makes the
   glowing colours emit light with the studs still visible.
3. Look at it in Studio (`screen_capture`) and compare with the sheet before calling it finished.

How it works: one MeshPart per colour (`<Name>_<colour>`, or `__1`, `__2` when a colour passes 18,000 triangles; Roblox's
limit is 20,000). UVs give each cube one stud of the 4x4 sheet, drawn by a `SurfaceAppearance`.

| problem | fix |
|---|---|
| "No stud texture came with the model" | upload `textures/studs.png`, put its id in `STUDS` at the top of the setup |
| grey or white parts | the setup was not run, or the model or its parts were renamed |
| it faces backwards | rotate the Model 180 degrees; it is built facing -Y in Blender |
| studs look blurry from far away | normal: ultra cubes are smaller than a pixel at that distance. Use a lower quality |
| slow | one Ultra at a time; Alto for a boss in a fight, low or normal for crowds. See "Keep it light" in `SKILL.md` |
| players walk through it, or bump into air | resize or delete `Hitbox`, the invisible box that collides |

Ready-made animations: `animation.md`. For your own, set the attribute `Animate` to false and use the Animation Editor like
with any rig: every cube follows one bone. `Model:ScaleTo()` scales cubes and studs
together.
