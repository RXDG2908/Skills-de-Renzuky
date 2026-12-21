# The kitbash method in depth

`SKILL.md` is the short procedure the AI follows. This document is the deeper reference: why the method works, where the default numbers come from, the full score criteria, the failure-mode table and tool notes. You can also follow the method by hand, without any AI. New to the words used here (socket, pivot, PrimaryPart, triangle budget)? See [GLOSSARY.md](GLOSSARY.md). For a small finished walk-through, see `worked_example.md`.

## Why models come out boxy

A language model that builds a 3D model usually does it in one pass: it picks a few primitives (block, cylinder, sphere), sizes them by guessing, and adds detail until it runs out of steam. That produces three typical problems:

- No design decisions about shape. The default answer to "turret" is "box base, cylinder barrel".
- Proportions are guessed, never measured against the reference.
- More detail is added to fix a weak shape, which only makes a weak shape more expensive.

Polygon count does not fix this. A model with many triangles can still be boxy if its silhouette is wrong. The fix is a process that forces shape decisions first, and forces a visual comparison with the reference after every round.

## Why each step exists

**Concept notes first (SKILL Step 1).** Writing down 3 to 5 silhouette shapes, at least two key ratios, the pivots and the materials turns "make it look like this" into things you can check later. Fewer than 3 silhouette shapes is too vague to compare against; more than 5 buries the dominant ones. Unknowns (the back and underside are rarely visible) are written down as questions or assumptions so a wrong guess is visible instead of hidden.

**One scale (Step 2).** Mixed scales are the most common reason a finished model does not fit the others. 1 unit = 1 stud keeps every model in one world.

**A kit instead of ad-hoc parts (Step 2).** A kit forces shape decisions once, up front, and reuses them. Sockets make parts snap to defined positions instead of "by eye", which is what prevents gaps and floating parts. The variety rule (at least 3 base shapes and 3 business-end parts) exists because one shared base makes every model in a set look the same.

**Blockout before detail (Step 3).** Rework at the blockout stage costs almost nothing; rework after bolts, vents and panels are placed costs everything. So the blockout must pass the comparison (silhouette and proportions scored 4 or higher) before any detail is added.

**One model at a time (hard rule 2).** A flaw in the kit or in the method shows up on model 1. If five were built at once, there are five copies of the flaw. The person reviewing can also give feedback that improves model 2, and batch results tend to converge to one template.

**Side-by-side at 3 angles (Step 5).** Front and side views reveal ratios; the three-quarter view reveals depth and whether the silhouette holds from a normal game camera. Matching at least one angle to the reference makes the comparison fair.

**Technical checks (Step 6).** Overlap of 0.05 to 0.2 studs closes gaps caused by rounding and still stays invisible; overlapping faces must not be coplanar or they flicker (z-fighting). Pivots are tested by rotating once. Decorative Studio parts have CanCollide, CanQuery and CanTouch off so they cost no physics work and cause no invisible bumps.

## Defaults and why

Every number below is a starting default chosen to be a sensible round number. None of them is a measured law or a Roblox engine limit, and the user may change any of them. When a user gives different numbers, theirs win.

| Default | Where used | Reasoning |
|---|---|---|
| Reference image at least about 300 px on the long side | SKILL Step 0 | Below roughly this size a reference shows only a handful of readable features per side, so thin parts, panel lines and materials become guesses. 300 is a round warning level, not a measured cut-off. |
| A Roblox character is about 5 studs tall | Step 0, Step 2 | It gives sizes a human yardstick ("twice the player" is about 10 studs). Real height varies a little with avatar settings. |
| Max 3 fix rounds in total | hard rule 4 | Round 0 = the first comparison and score (free). Each later fix + re-score is one fix round. The 3 fix rounds are counted together over the whole model: a fix round in the blockout and a fix round after detail both count toward the same limit of 3. Round 0 is free so that a model that matches on the first try does not look as if it used up a round. Fix round 1 usually fixes the biggest error, fix round 2 fixes what the first fix disturbed, fix round 3 is a last attempt. If a score is still below 4 after that, the cause is usually missing information (for example a hidden side of the reference), not effort, so the right move is to report and ask. |
| Pass mark 4 of 5 | Step 5 | 3 means "same family but visibly different", which is not a finished match; 4 means only small differences remain. |
| Proportions within 15 percent for a 3, within 5 percent for a 5 | Step 5 | A rule of thumb from side-by-side comparison: differences under about 5 percent are hard to see, differences over about 15 percent are obvious. Not a perceptual law. |
| At most 3 main materials plus 1 accent | Step 1 | A restrained palette looks designed; more colours usually look random. The accent works because it is rare. |
| Overlap 0.05 to 0.2 studs at sockets | Step 6 | Big enough to close rounding gaps, small enough not to change the size or show through. |
| `SKILL.md` stays under 250 lines | the skill files | The skill is loaded into the AI's working context every time it triggers. A short file is read completely and followed more reliably, so the explanations live here instead. |

### Budget by model size

One table is used everywhere (both `SKILL.md` files, this document and `parts_kit_example.json`). Choose the size class, write the planned count in the chat, and report planned versus used. Hard-surface props are classed by their longest side; characters, animals and other organic shapes use the last row whatever their length. If the user's brief gives its own part or triangle budget, the brief overrides the table; say so in the report.

| Size class | Studio parts | Mesh triangles | Why this limit |
|---|---|---|---|
| Small prop (longest side under about 8 studs) | 5 to 20 | up to 1,000 | At normal camera distance finer detail is not visible, and many copies add up. |
| Medium: turret, weapon, machine (about 8 to 20 studs) | 20 to 60 | 1,000 to 5,000 | Room for layered panels on the focal part, still reviewable part by part. |
| Large: vehicle, hero piece (over about 20 studs) | 60 to 150 | 5,000 to 15,000 | More than this is hard to review in one pass and costly when copied. |
| Character / animal / organic (any size) | 20 to 60 | 1,500 to 5,000 | Rounded forms need more masses (head, body, limbs, tail, ears) and more triangles per mass than hard-surface props, or they stay boxy. |

Why these thresholds:
- **Small prop, 5 to 20 parts, up to 1,000 triangles.** A small object seen at normal camera distance cannot show more detail than this, and a prop is usually copied many times, so cost multiplies.
- **Medium, 20 to 60 parts, 1,000 to 5,000 triangles.** Enough for layered panels, collars and vents on the focal part, while a person can still review each part in a contact sheet or a part list.
- **Large, 60 to 150 parts, 5,000 to 15,000 triangles.** Hero pieces and vehicles justify more, but above this one pass can no longer be reviewed properly, and heavy models hurt weaker devices when many are placed.
- **Character / animal / organic, 20 to 60 parts, 1,500 to 5,000 triangles.** Internal test builds of a sitting animal model needed about 2,000 to 2,600 triangles and 13 to 50 parts, which does not fit the small prop row. Rounded forms need more masses (head, body, limbs, tail, ears) and more triangles per mass than hard-surface props before they stop looking boxy. These are starting defaults; the brief wins if it gives other numbers.
- **The 8 and 20 stud boundaries** are round numbers: 8 studs is roughly one and a half characters, 20 studs is a small building.
- Put roughly half of the budget on the focal part, a third on the mid body, the rest on the base.

## Score criteria (1 to 5)

Used every round. Score each of the five items at each of the three angles; the lowest score counts. A score you did not check visually is written "not checked", never a number. For "Proportions", the percentage is the difference from the target ratio written in the concept notes.

| Item | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Silhouette | Filled in black, it reads as a different object | Same category, 3 or more clear outline differences | 1 to 2 clear outline differences (shape missing, extra or wrong) | Only small differences (corner rounding, slightly thick or thin) | Outline matches, nothing visible at normal size |
| Proportions (worst key ratio from Step 1, percent difference from the target) | More than 30 percent off | 16 to 30 percent off | Within 15 percent | Within 10 percent | Within 5 percent |
| Key shapes (Step 1 list) | Half or more missing | 2 missing or wrong | 1 missing or clearly wrong | All present, 1 hard to recognise | All present and recognisable |
| Detail density | Flat everywhere, or equally busy everywhere | Detail mostly on the wrong parts (base busier than the focal part) | Detail spread evenly, focal part not richer than the base | Focal part richer than the base, but one large flat face or one over-busy hidden area | Dense on the focal part, calm on base and hidden areas, same places as the reference |
| Materials and colours | Different materials, or more than 4 colours | Mostly different materials, or 4 colours with no clear accent | Similar materials, accent in the wrong place or too large | Same materials, accent slightly off in size or place | Same materials, 3 plus 1 accent, accent in the same place |

Be honest in the scores. Name at least one weak point per round. A model that scores 5 everywhere in every round usually means the comparison was not really done.

## Kit design

A kit is a set of named, reusable parts. Each part has:

| Field | Meaning |
|---|---|
| name | Stable identifier, for example `barrel_thin` |
| size | In studs, X Y Z |
| origin | Where the pivot is, usually the attachment point or the rotation axis |
| sockets | Named points where other parts attach, with what they accept |
| budget | Parts (Studio) or triangles (mesh) that one copy of this kit part costs |
| material | One of the model's material slots |

Typical categories: bases, joints and rings, head shells, focal parts (barrels, blades, nozzles, wheels), panels (flat, angled, layered) and small detail (bolts, vents, hinges, cables, caps, lights).

**Adding a part later.** The default is `approval_mode: "ask"`: propose the new part, show it, and continue only after the user says OK. If the user said "no questions" or "go ahead, no approvals", the mode is `"no_questions"`: add it, show it, and list it as new in the report. `parts_kit_example.json` stores the mode so the choice is explicit instead of assumed.

**Showing the kit.** Contact sheets of 5 to 8 parts at a time are quick to approve or reject; more than that and parts are approved without being looked at.

See `parts_kit_example.json` (the kit template) and the filled-in kit table in `worked_example.md`; both are in the same folder as this file when you use the skill.

## Backups per tool

The skill never deletes or overwrites an original. How to back up depends on the tool:

- **Roblox Studio.** Select the model, duplicate it (Ctrl+D), rename the copy `Backup_<Model>_<date>` and move it into ServerStorage so it is not part of the visible build. Alternatively use File > Save to File As and save a copy under a new name before the first edit.
- **Blender.** Before editing, File > Save As with a numbered name such as `name_v002.blend` and keep working in the newest number. Give every export its own file name; never overwrite an earlier export.
- **Plain files** (kit JSON, scripts, notes). Copy the file into a `_backup` folder next to it before changing it. Backup folders should be listed in `.gitignore` so they are not committed.

## Common failure modes

| Symptom | Likely cause | Fix |
|---|---|---|
| Floating parts, gaps | No sockets, parts placed by eye | Place at socket positions, overlap 0.05 to 0.2 studs |
| Everything is a box or cylinder | No shape vocabulary in the kit | Add wedges, chamfered or rounded parts, layered panels, tapered sections |
| Wrong proportions | Blockout comparison skipped | Return to the blockout, measure ratios, resize masses |
| Detail before shape | Bolts added on a model that does not match | Delete the detail, fix the silhouette, add detail again |
| All models look the same | One base and one template reused | Make 3 or more bases and vary ratios and accents |
| Flat and plasticky | One colour, no breakup | 3 materials plus 1 accent, panel lines, edge wear, small bevels |
| Everything chunky | Thin parts inflated | Rails, handles and barrels get thin; measure against the reference |
| Too many parts, no better | Budget spent on hidden or base areas | Move budget to the focal part and head |
| Model never finished | Batch building | One model, report, stop |
| Scores always 5 | Comparison not really done | Use the 3-angle table and name at least one weak point per round |
| Part count over the plan | Detail added in fix round 2 or 3 without counting | Count after every round, report planned versus used, cut hidden detail first |
| Part count too high in Blender | Empties, cameras or lights counted as parts | Count only mesh objects whose `KitPart` property is set |

## Working with Roblox Studio or Blender

**Studio.** Build with Parts, Wedges, CornerWedges, Cylinders and Unions. Note that a Roblox cylinder lies along the X axis by default, so rotate it if it should stand upright. Use `Model` grouping with a PrimaryPart. For static props anchor everything; welds depend on your use. Keep decorative parts non-collidable. A click-by-click guide is in `STUDIO_WALKTHROUGH.md`, in the same folder as this file. There is also an optional, untested script, `build_kit_parts.luau`, that builds blockout parts from a kit table; if you use it, try it in an empty place first and keep a backup.

**Blender.** Model in the agreed scale, use small bevels (1 to 2 segments) on hard edges, separate objects only where parts move, and export with applied transforms. Check the pivot after import in Studio. For headless or script-driven builds see the next section.

Whichever tool you use, the process is the same.

## Blender / script-driven building

Use this when the model is built in Blender, especially headless or by script, where nobody places parts by hand. The method is the same; only the words change. The snippets were run in a small headless test on Blender 5.3 only; operator names and arguments can differ in other versions, so check them against your Blender version.

| Kit idea | In Blender |
|---|---|
| Kit part | A named mesh object (or a collection of mesh objects) with its origin at its pivot and the custom property `KitPart` set to the kit part name, for example `obj["KitPart"] = "leg"`. Several copies of one kit part are several objects. |
| Socket | An Empty named `socket_<partname>_<n>` (for example `socket_torso_1`), parented to the part and placed at the attachment point. |
| Kit manifest | The kit JSON (see `parts_kit_example.json`): the part types with size, origin, sockets, budget and material. It lists types; the scene holds the copies. |
| Parts count (`parts_used`) | The number of mesh objects whose `KitPart` property is set (or whose name starts with the kit prefix). Empties, cameras and lights are not counted. |
| Triangle count | The sum of the triangles of the evaluated meshes (modifiers applied). |
| Placing a part | Move the part's origin to the world position of the target socket, plus an overlap of 0.05 to 0.2 units along the joint. |
| Check views | An orthographic camera, front, side and top, rendered to PNG. Script: `STUDIO_WALKTHROUGH.md`, section "Blender: script-driven check views and export". |
| Export | Apply rotation and scale on every mesh, then export glTF or FBX with modifiers applied. |

```python
import bpy, mathutils

def make_part(kit_name, obj_name, size, pivot=(0, 0, 0)):
    """Box part whose origin is at its pivot. pivot = pivot position relative to the box centre."""
    bpy.ops.mesh.primitive_cube_add(size=1)
    obj = bpy.context.active_object
    obj.name = obj_name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.transform(mathutils.Matrix.Translation(-mathutils.Vector(pivot)))  # shift the mesh so the pivot is the origin
    obj["KitPart"] = kit_name
    return obj

def add_socket(part, n, local_pos):
    e = bpy.data.objects.new(f"socket_{part['KitPart']}_{n}", None)  # an Empty
    bpy.context.scene.collection.objects.link(e)
    e.parent = part
    e.location = local_pos
    return e

def place(part, socket, overlap=(0, 0, 0)):
    bpy.context.view_layer.update()
    part.matrix_world.translation = socket.matrix_world.translation + mathutils.Vector(overlap)

# count parts and triangles
parts = [o for o in bpy.data.objects if o.type == 'MESH' and "KitPart" in o]
dg = bpy.context.evaluated_depsgraph_get()
tris = 0
for o in parts:
    ev = o.evaluated_get(dg)
    me = ev.to_mesh()
    me.calc_loop_triangles()
    tris += len(me.loop_triangles)
    ev.to_mesh_clear()
print("parts_used", len(parts), "triangles", tris)
```

Export (the kit-part meshes only). `export_apply` applies modifiers; the glTF exporter writes the object transforms itself, but applying rotation and scale first keeps pivots and sizes clean when the mesh is imported into Studio.

```python
for o in parts:
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
bpy.ops.object.select_all(action='DESELECT')
for o in parts:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath="model_v001.glb", use_selection=True, export_apply=True)
```

Give every export its own file name (backup rule). Run a script without a GUI with `blender -b model.blend --python script.py`.

## Limits

The method makes models better matched and more consistent. It does not guarantee art-director quality, and the AI's ability to see its own renders depends on the tools it has. When it cannot render or take screenshots, it should ask you for reference images and screenshots of its result, write "not checked" for what it could not verify, state clearly which checks it could not do, and never claim a comparison it did not make.