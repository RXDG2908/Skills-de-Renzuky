# Studio and Blender walkthrough for beginners

A click-by-click guide for people who have never built anything in Roblox Studio. Part 1 is Roblox Studio, Part 2 is the same ideas in Blender by hand, and the last section is for script-driven (headless) Blender. It covers the few things the kitbash method needs: making parts, sizing them, grouping them into a model, naming them after your kit, taking screenshots for the 3-angle check, and keeping a backup.

Menu and button names change between Studio versions. Anything I am not certain about is marked "(menu names may differ by Studio version)". If a name does not match, look at the tooltip or use Studio's search box. I have not recorded screenshots for this guide yet.

Words you do not know? See `GLOSSARY.md` (in the same folder as this file).

Tip: practise in a new, empty place first (File > New > Baseplate), not in your real game.

## Part 1: Build a model by hand

### 1. Open the right windows

Open the View tab and make sure **Explorer** and **Properties** are switched on (menu names may differ by Studio version). Explorer shows the list of everything in your place. Properties shows the settings of whatever you have selected.

### 2. Create a Part

1. Click the **Home** tab.
2. Click **Part** (the small cube icon). A grey block appears in the world and in Explorer under `Workspace`.
3. Click the little arrow under the Part button if you want a Sphere, Wedge or Cylinder instead (menu names may differ by Studio version).

### 3. Set Size and Position

1. Click the part in the 3D view or in Explorer.
2. In **Properties**, find **Size** (under Data or Part). Type three numbers for X, Y and Z, for example `6, 1.2, 6`. These are studs. A Roblox character is about 5 studs tall.
3. Find **Position** and type X, Y, Z. Y is up. For a part sitting on the baseplate, Y is half of its height (a 1.2 tall part sits at Y = 0.6).
4. Your kit table lists the size and the socket positions. Use those numbers.

### 4. Turn Anchored on

With the part selected, tick **Anchored** in Properties. An anchored part stays where it is. Without this, the part falls when you press Play and your model falls apart.

### 5. Name parts after the kit table

1. Click the part in Explorer, press **F2** (or right-click > Rename), and type the name from your kit table, for example `base_crate`.
2. Use the exact names from the kit. The AI and you will both refer to parts by name.

### 6. Turn off collisions for decorative parts

For parts that are only looks (most blockout parts), untick these three in Properties, under Behavior or Collision (menu names may differ by Studio version):

- **CanCollide** off: players and objects pass through it.
- **CanQuery** off: raycasts (invisible laser checks used by scripts) ignore it.
- **CanTouch** off: it does not fire Touched events.

Leave them on only for parts that must be solid, such as a floor the player walks on. Select several parts at once (hold Ctrl and click each one) to change them together.

### 7. Group the parts into a Model

1. Select all parts of your model (Ctrl+click in Explorer, or drag a box in the 3D view).
2. Press **Ctrl+G** (or right-click > Group).
3. A **Model** appears in Explorer. Press F2 and name it, for example `CrateTurret`.

### 8. Set the PrimaryPart (the pivot)

The PrimaryPart is the part Roblox uses as the model's anchor point when you move or rotate the whole model by script.

1. Click the **Model** in Explorer.
2. In Properties, find **PrimaryPart**. It says `nil` or is empty.
3. Click that field, then click the part you want as the pivot in Explorer (for a turret, the rotating ring such as `swivel_ring`) (menu names may differ by Studio version: in some versions you click the field and then pick from a list).
4. The field now shows the part's name.

### 9. Check the model from 3 angles and take screenshots

The method compares your model with the reference from front, side and three-quarter views.

1. Select the model and press **F** to focus the camera on it.
2. Move the camera: hold the right mouse button and drag to look around; use **W A S D** to fly; **Q** and **E** go down and up; mouse wheel zooms.
3. Face the model from the front, then the side, then a corner (about 45 degrees, slightly from above).
4. Take a screenshot at each angle:
   - Windows: press **Win + Shift + S**, drag a box around the 3D view, and the image is copied. Paste it into a chat with **Ctrl + V**, or open Paint and save it.
   - Mac: **Shift + Cmd + 4**.
   - Studio can also take its own screenshot from the View or Home tab (look for a camera icon or "Screenshot") (menu names may differ by Studio version).
5. Attach the three images in your chat with the AI (drag the files into the chat box, use the paperclip or attach button, or paste with Ctrl + V; it depends on your app). Put them next to your reference images (front, side and top views of the reference, and your result at the same angles and zoom) so the AI can compare.

### 10. Make a backup in ServerStorage

1. Select the model in Explorer and press **Ctrl+D** to duplicate it.
2. Drag the duplicate onto **ServerStorage** in Explorer (if you cannot see it, it is a top-level item in the Explorer list).
3. Rename the copy, for example `CrateTurret_backup_1`.
4. Do this before every big change. Nothing in ServerStorage shows up in the world, so it will not get in the way.
5. Also use **File > Save As** to keep a separate file of the place.

### 11. Add a new part to the kit

When the model needs a shape that is not in the kit:

1. Ask the AI to propose it (name, size, origin, sockets, material, budget) and wait for your OK. The method says new kit parts need approval.
2. Build it as a Part or small Model by hand (steps 2 to 6).
3. Add one entry for it to your kit file, in the same format as `parts_kit_example.json`.
4. Use the new part in later models, so the kit grows and models stay consistent.

### 12. Optional, untested: let a script build the blockout

`build_kit_parts.luau` (in the same folder as this file) builds a blockout Model from a kit table you write at the top of the file. It is optional and untested: try it in an empty place first and keep a backup of your work. The by-hand steps above are the default path.

1. Open the View tab and turn on **Command Bar** (menu names may differ by Studio version).
2. Edit the kit table at the top of the script copy.
3. Paste the whole script into the command bar and press Enter.
4. One Ctrl+Z removes everything it built.

## Part 2: The same ideas in Blender

Blender works differently, but the method is the same. Keys and menus below are from the standard layout (menu names may differ by Blender version).

1. **Add a shape:** in the 3D view, **Add > Mesh > Cube** (or Cylinder, UV Sphere). Hold the mouse over the 3D view when you press keys.
2. **Set the size:** press **N** to open the side panel, click the **Item** tab, and type **Dimensions** X, Y, Z. Pick one rule for scale and keep it (for example 1 Blender unit = 1 stud).
3. **Apply the scale:** with the object selected, **Ctrl + A > Scale**, so the object's scale reads 1. Many exporters expect that.
4. **Set the origin (pivot):** the little orange dot is the object's origin. Use **Object > Set Origin** (for example "Origin to 3D Cursor", after placing the cursor where you want the pivot, such as the bottom center or the rotation axis).
5. **Rename objects:** double-click the name in the Outliner (top right) or press **F2** in the 3D view. Use the names from the kit table.
6. **Group:** put the parts in one **Collection** (right-click in the Outliner > New Collection) or parent them to an Empty named after the model.
7. **Screenshot for the 3-angle check:**
   - Use the number pad for views: **1** front, **3** right side, then orbit about 45 degrees for the three-quarter view (laptop users: Edit > Preferences > Input > Emulate Numpad).
   - Then use **View > Viewport Render Image** (menu names may differ by Blender version), and in the window that opens use **Image > Save As**. Or use Windows **Win + Shift + S** to grab the viewport.
8. Send the three images to the AI the same way as in Studio (step 9 above).
9. **Back up** with **File > Save As** and a new file name (v1, v2). Blender also keeps a `.blend1` file next to your save, which is a previous version.

The AI cannot upload anything for you. Export the mesh yourself (File > Export > FBX or glTF) and import it into Studio (menu names may differ by version).

### Blender: script-driven check views and export

For headless or script-driven Blender, run a script with `blender -b model.blend --python render_views.py`. This one renders front, side and top check views with an orthographic camera into PNG files next to the .blend (save the file first). It was run in a small headless test on Blender 5.3 only; check it against your Blender version.

```python
import bpy, math
from mathutils import Vector

scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'          # no lights needed
scene.render.resolution_x = scene.render.resolution_y = 800
meshes = [o for o in scene.objects if o.type == 'MESH']
pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector(map(min, zip(*pts)))
hi = Vector(map(max, zip(*pts)))
center, size = (lo + hi) / 2, max(hi - lo)

cam_data = bpy.data.cameras.new("check_cam")
cam_data.type = 'ORTHO'
cam_data.ortho_scale = size * 1.3
cam_data.clip_end = size * 10
cam = bpy.data.objects.new("check_cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam

views = {  # name: (direction from the model centre, camera rotation in degrees)
    "front": ((0, -1, 0), (90, 0, 0)),     # camera looks along +Y
    "side":  ((1, 0, 0), (90, 0, 90)),     # camera looks along -X
    "top":   ((0, 0, 1), (0, 0, 0)),       # camera looks along -Z
}
for name, (direction, rot) in views.items():
    cam.location = center + Vector(direction) * size * 3
    cam.rotation_euler = [math.radians(a) for a in rot]
    scene.render.filepath = bpy.path.abspath(f"//check_{name}.png")   # next to the .blend
    bpy.ops.render.render(write_still=True)
```

For a three-quarter view add one more entry, for example `"three_quarter": ((0.63, -0.63, 0.45), (63, 0, 45))`. Render your result at the same angles as the reference, then compare the PNGs side by side.

Export with applied transforms: select each kit-part mesh, run `bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)`, then `bpy.ops.export_scene.gltf(filepath="model_v001.glb", use_selection=True, export_apply=True)` (`export_apply` applies modifiers). Use a new file name for every export. How to define kit parts, sockets and counts in a script is in `METHOD.md`, section "Blender / script-driven building".