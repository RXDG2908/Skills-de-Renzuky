---
name: roblox-kitbash
description: Use only for Roblox models and props (turret, weapon, vehicle, machine, prop) built in Roblox Studio, or in Blender when the target is Roblox, from a concept image or a description. Also use when the user complains that AI-built Roblox models look boxy ("box plus cylinder"), have wrong proportions, or float apart. Builds from a reusable parts kit, blocks out proportions before detail, builds one model at a time, and checks each result side by side against the reference. Do not use for general 3D modelling that is not meant for Roblox, and do not use for scripting, UI, terrain or large map layout.
---

# Roblox kitbash workflow

Version: 0.2 (after internal tests)

Goal: models that match the user's concept and look built, not "box plus cylinder". The fix is process, not polygon count: a shared parts kit, proportions before detail, one model at a time, and a visual comparison against the reference after every round.

This file is the procedure. The reasoning, the defaults and the failure-mode table live in `references/METHOD.md`; the other files are listed under "Quick references" at the end.

## When to use
- Use for: Roblox models and props (turret, weapon, vehicle, machine, prop) in Roblox Studio, or in Blender when the result is meant for Roblox.
- Do not use for: general 3D modelling that is not meant for Roblox (for example "make a low-poly sword for my Unity game"), scripting, UI, terrain or large map layout.

## Hard rules
1. Never start detail before the proportion blockout has been compared with the reference.
2. Build ONE model at a time. After it is finished, stop and report. Do not start the next model until the user says so.
3. Build from kit parts. If a needed part is missing, propose it, show it, and continue only after the user says OK. Exception: if the user said "no questions" or "go ahead, no approvals", add it, show it, and list it as new in the report.
4. Every model gets a side-by-side check against the reference at 3 angles. Round 0 = the first comparison and score (free). Each later fix + re-score is one fix round. Max 3 fix rounds in total (blockout and detail fix rounds are counted together), then report what still fails.
5. Never upload, publish or delete anything, and never overwrite an original. Before you edit anything that already exists, make a backup first:
   - Roblox Studio: duplicate the model (Ctrl+D) and move the copy into ServerStorage under a name like `Backup_<Model>_<date>`, or use File > Save to File As and save a copy under a new name.
   - Blender: save a numbered copy of the .blend before editing (File > Save As, `name_v002.blend`) and never overwrite exports.
   - Plain files (kit JSON, scripts, notes): copy them into a `_backup` folder.
   Build new models in a new Model, file or folder.
6. If no reference exists, write a short text spec and ask the user to confirm it before building.
7. If you cannot render or take screenshots, ask the user for reference images and screenshots of your result. Write "not checked" for every item you could not check visually and say which checks you skipped. Never claim a comparison you did not make.

## Step 0: Intake (ask only what is missing)
- What is it, what is it for, and how big (studs, or a size relative to a Roblox character, which is about 5 studs tall)?
- Reference: image(s) or text. Which angle does the image show? If the image is smaller than about 300 px on its long side, say so and ask for a larger one.
- Tool: Roblox Studio (Parts, MeshParts, Unions) or Blender (then export a mesh). Pick what the user already uses.
- Budget: pick the size class below, then write the class, your planned count and the class maximum in the chat. These are starting defaults, not measured laws; use the user's numbers if given. Reasons for each number are in `references/METHOD.md`.

| Size class | Studio parts | Mesh triangles | Why this limit |
|---|---|---|---|
| Small prop (longest side under about 8 studs) | 5 to 20 | up to 1,000 | At normal camera distance finer detail is not visible, and many copies add up. |
| Medium: turret, weapon, machine (about 8 to 20 studs) | 20 to 60 | 1,000 to 5,000 | Room for layered panels on the focal part, still reviewable part by part. |
| Large: vehicle, hero piece (over about 20 studs) | 60 to 150 | 5,000 to 15,000 | More than this is hard to review in one pass and costly when copied. |
| Character / animal / organic (any size) | 20 to 60 | 1,500 to 5,000 | Rounded forms need more masses (head, body, limbs, tail, ears) and more triangles per mass than hard-surface props, or they stay boxy. |
- Pick the class by what the model is: characters, animals and other organic shapes use the last row whatever their length; hard-surface props use the first three by longest side.
- If the user's brief gives its own part or triangle budget, the brief overrides the table; say so in the report.
- If you cannot render or take screenshots, follow hard rule 7 from the start: ask for images, state which checks you cannot do, and never claim a comparison you did not make.

## Step 1: Read the concept
Write exactly this, in the chat, before touching the tool:
- Silhouette: the 3 to 5 shapes that make it recognisable (for example "long barrel, wide shield plate, small round base").
- Dominance and key ratios: which part is biggest and at least two numbers (for example barrel length is about 2.5 times base width).
- Moving parts and pivots: what rotates, slides or opens.
- Materials and colours: at most 3 main materials plus 1 accent.
- Anything unclear (for example the back or underside): list as questions or write down your assumption.

## Step 2: Units and parts kit
- Fix the scale: 1 unit = 1 stud. In Blender, decide how many Blender units equal one stud and keep it for every model.
- Check whether a kit already exists (for example `kit/parts_kit.json` or a Folder named `Kit` in the Studio file). If yes, reuse it. If not, create one from the template `references/parts_kit_example.json`.
- Every kit part has: a name, a size in studs, an origin (pivot) at its logical attachment point, named sockets (where other parts attach), a budget (parts or triangles) and a material slot.
- Variety: at least 3 different base or body shapes (for example box, upright cylinder, wedge or chamfered part), 3 different "business end" parts (barrel, blade, nozzle, wheel), plus small parts (bolts, vents, panels, cables, caps).
- Show the kit as a contact sheet or a row of parts, 5 to 8 at a time. Adding a part later follows hard rule 3.
- In Studio, `references/STUDIO_WALKTHROUGH.md` is a click-by-click guide to making the kit parts, sockets and PrimaryPart by hand. This is the default path.
- In Blender, including headless script-driven builds (details and bpy snippets: `references/METHOD.md`, section "Blender / script-driven building"):
  - Kit part = a named mesh object with its origin at its pivot and the custom property `KitPart` set to the kit part name.
  - Socket = an Empty named `socket_<partname>_<n>`, parented to the part.
  - The kit manifest (kit JSON) lists the part types. `parts_used` = the number of objects whose `KitPart` property is set (or whose name has the kit prefix); do not count Empties, cameras or lights.
## Step 3: Proportion blockout
- Assemble the model from kit parts at low detail only: the big masses in the right sizes and places. In Studio, place them by hand (see `references/STUDIO_WALKTHROUGH.md`). Optional, untested: `references/build_kit_parts.luau` can build the blockout from a kit table; offer it only if the user wants it, tell them to try it in an empty place first and keep a backup, and do not run it as the default path.
- In Blender, create each part from the kit by script, give it its origin at the pivot, and place it by moving that origin to the socket's world position (plus a 0.05 to 0.2 overlap). Without a GUI, render front, side and top check views with an orthographic camera script (`references/STUDIO_WALKTHROUGH.md`, section "Blender: script-driven check views and export").
- Take screenshots from 3 angles: front, side, and one three-quarter view (or the same angle as the reference).
- Compare with the reference using the Step 5 scoring. Silhouette and proportions must score 4 or higher before any detail is added.

## Step 4: Detail from the kit
- Add detail in this order: secondary masses (housings, plates), then mechanical detail (hinges, rails, vents, bolts), then surface (bevels, panel lines, wear, accent colour).
- Spend most of the budget on the focal part (the thing the eye goes to) and least on the base or hidden areas.
- No large flat empty surface: add a panel line, inset, rib or vent.
- Thin things stay thin (rails, handles, barrels, frames). Do not inflate everything.
- Hard edges get a small bevel (Blender) or a thinner overlapping part (Studio).
- Moving parts are separate objects or parts with the pivot at the joint. Name them clearly.

## Step 5: Side-by-side check (every round)
Produce a comparison: reference on one side, your render or screenshot from the matching angle on the other. Also check the other two angles against the reference. Score each item 1 to 5 for each angle and write the scores down; the lowest score of the three counts. If you could not check an item visually, write "not checked" instead of a number.

| Item | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Silhouette | Filled in black, it reads as a different object | Same category, 3 or more clear outline differences | 1 to 2 clear outline differences (shape missing, extra or wrong) | Only small differences (corner rounding, slightly thick or thin) | Outline matches, nothing visible at normal size |
| Proportions (worst key ratio from Step 1, percent difference from the target) | More than 30 percent off | 16 to 30 percent off | Within 15 percent | Within 10 percent | Within 5 percent |
| Key shapes (Step 1 list) | Half or more missing | 2 missing or wrong | 1 missing or clearly wrong | All present, 1 hard to recognise | All present and recognisable |
| Detail density | Flat everywhere, or equally busy everywhere | Detail mostly on the wrong parts (base busier than the focal part) | Detail spread evenly, focal part not richer than the base | Focal part richer than the base, but one large flat face or one over-busy hidden area | Dense on the focal part, calm on base and hidden areas, same places as the reference |
| Materials and colours | Different materials, or more than 4 colours | Mostly different materials, or 4 colours with no clear accent | Similar materials, accent in the wrong place or too large | Same materials, accent slightly off in size or place | Same materials, 3 plus 1 accent, accent in the same place |

Anything below 4 is fixed before you show the user. After a fix, re-compare. Round 0 = the first comparison and score (free); each later fix + re-score is one fix round. Stop after 3 fix rounds in total (blockout and detail fix rounds are counted together) and report honestly which scores are still below 4 and why. Name at least one weak point per round; scores that are always 5 mean the comparison was not really done.

## Step 6: Technical checks
- Connectivity: no floating parts. Every part touches or overlaps a neighbour at its socket (overlap 0.05 to 0.2 studs is fine; gaps are not; do not make overlapping faces coplanar).
- Studio: anchor the model, set a PrimaryPart at the logical pivot, group as a Model, turn off CanCollide/CanQuery/CanTouch for decorative parts, keep one Material per area.
- Blender: apply scale and rotation, fix normals, remove hidden faces and loose vertices, origin at the logical pivot, separate objects only where parts move.
- Blender export: run `bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)` on each mesh, then export with modifiers applied, for example `bpy.ops.export_scene.gltf(filepath=..., use_selection=True, export_apply=True)` (check against your Blender version). Count parts from the `KitPart` property and triangles from the evaluated meshes.
- Budget: count parts or triangles and report planned versus used and the class maximum. Say plainly if you are over the plan or over the maximum.
- Naming: `Model_Part` style names, no `Part.001`.

## Step 7: Report
Reply with a short block:
- What was built, tool used, final counts (parts or triangles) against the plan.
- Which budget applied (the size-class table, or the brief's own numbers, which override the table) and how many fix rounds were used (round 0 is free).
- The comparison image or screenshots and the final scores.
- New parts added to the kit.
- What still does not match, if anything, and which checks were "not checked".
- "Ready for the next model when you are."

## Final checklist
- [ ] Concept notes written (silhouette, ratios, pivots, materials)
- [ ] Built from kit parts; new parts approved by the user (or listed in the report if the user said "no questions")
- [ ] Backup made before editing anything existing; nothing uploaded, published or deleted
- [ ] Blockout compared before detail
- [ ] 3-angle side-by-side done, all scores 4 or higher (or honest report, with "not checked" where applicable)
- [ ] No floating parts, budget met or overage reported, pivots correct
- [ ] Stopped after one model

If something looks wrong (boxy, floating, all models alike, too many colours), check the failure-mode table in `references/METHOD.md`.

## Quick references
All files are in the `references/` folder next to this file.
- `METHOD.md`: why the method works, the defaults and their reasons, score criteria, failure modes, backups per tool, Blender / script-driven building.
- `GLOSSARY.md`: stud, socket, pivot, PrimaryPart, blockout and other words.
- `worked_example.md`: a complete small walk-through with kit table, scores and report.
- `model_brief_example.md`: a brief the user can paste to start a model.
- `parts_kit_example.json`: kit template, including the budget table and the approval mode.
- `STUDIO_WALKTHROUGH.md`: click-by-click Roblox Studio guide, plus Blender notes and a headless check-view and export script.
- `build_kit_parts.luau`: optional, untested Luau script that builds blockout parts from a kit table (empty place first, keep a backup).