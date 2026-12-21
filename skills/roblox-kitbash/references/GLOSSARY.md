# Glossary

Short explanations of the words used in this repo. Examples use Roblox Studio and Blender.

**Stud.** The basic Roblox length unit. A default Roblox character is about 5 studs tall. This method uses 1 unit = 1 stud everywhere. In Blender, pick a fixed number of Blender units per stud (for example 1 Blender unit = 1 stud) and keep it for every model.

**Kit (parts kit).** A set of named, reusable parts (bases, rings, head shells, barrels, panels, bolts) that every model is built from. Each part has a size, an origin, sockets, a budget and a material. A kit keeps models consistent and stops the AI from inventing a new box for every model. See `parts_kit_example.json` (in the same folder as this file).

**Socket.** A named attachment point on a part, for example `top_mount` or `barrel_mount`. It says where another part is attached and which parts it accepts. Parts are placed at socket positions instead of by eye, which prevents gaps and floating parts. In Studio a socket is just a position (you can mark it with a small invisible Part or an Attachment); in Blender it is an Empty named `socket_<partname>_<n>`, parented to the part.

**Pivot / origin.** The point a part rotates around and is positioned from. A turret head has its origin on the vertical rotation axis, a barrel has it at the rear end, a door has it on the hinge. A wrong pivot makes parts swing around the wrong point. In Studio this is the part's `Pivot`; in Blender it is the object origin.

**PrimaryPart.** The Studio `Model` property that tells Roblox which part is the "main" part of the model. Moving or rotating the model moves it relative to that part, so it should sit at the logical pivot (for example the bottom center of the base).

**CanCollide / CanQuery / CanTouch.** Three Studio part properties. `CanCollide` decides whether the part physically blocks other things. `CanQuery` decides whether raycasts and spatial queries can hit it. `CanTouch` decides whether touch events fire. Decorative parts (bolts, vents, panel lines) usually have all three turned off, which saves physics work and avoids invisible bumps.

**Triangle budget.** The maximum number of triangles (the faces a mesh is made of) a model may use. For Studio builds made from Parts the budget is counted in parts instead. Both depend on the model's size class (small prop, medium, large). The numbers are starting defaults that the user may change, not Roblox rules or measured laws; see the budget table in `METHOD.md`.

**Size class.** Small prop, medium, large or character / animal / organic. The first three are chosen from the model's longest side (under about 8 studs, about 8 to 20 studs, over about 20 studs); characters, animals and other organic shapes use their own class whatever their length. It decides the part and triangle budget, unless the user's brief gives its own budget, which overrides the table.

**Round.** Round 0 = the first comparison and score (free). Each subsequent fix + re-score is one fix round. The method allows at most 3 fix rounds per model in total; blockout fix rounds and detail fix rounds are counted together.

**KitPart (Blender).** A custom property on a mesh object that marks it as a kit part; its value is the kit part name. The number of objects that have it is `parts_used`.

**Approval mode.** Whether new kit parts need the user's OK first (`ask`, the default) or may be added and listed in the report because the user said "no questions" (`no_questions`).

**Blockout.** A first version made only of the big masses (base, head, barrel) in the right sizes and places, without bolts, vents or cables. If the blockout is wrong, the finished model will be wrong, and fixing it is still cheap at this stage.

**Silhouette.** The outline of the object if you filled it in black. It is what the eye recognises first. The method lists 3 to 5 silhouette shapes before building.

**Focal part.** The part the eye goes to first (barrel, blade, nozzle, wheel). It gets the largest share of the detail budget.

**Accent.** One small bright colour or Neon area used in only one or two places, on top of at most 3 main materials.

**Z-fighting.** Flickering that happens when two surfaces occupy exactly the same plane. Avoid it by letting overlapping parts overlap by 0.05 to 0.2 studs without sharing a face.

**Contact sheet.** One image showing several kit parts side by side so the user can approve or reject them quickly.
