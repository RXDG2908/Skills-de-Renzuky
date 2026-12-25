# Design file API

```python
VFX = {'shards': 16}                 # optional: changes to the effect preset (voxel-creatures-vfx)
ANIM = {'closed': {'Lid': (-38, 0, 0)}}   # optional: how lids and doors turn shut, see animation.md

def build(Model):
    m = Model('Name', {'main': (44, 104, 176), 'glow': (110, 244, 255)}, glow=['glow'])
    ...
    return m
```

`Name` has no spaces. Units are studs. The model faces -Y, +Z is up, +X is its left. Feet at z = 0.
`m.q` is the quality being built (`'low'` ... `'ultra'`), for designs that need to count or simplify something.

## Bones
- `m.bone(name, head, tail, parent='Root', mirror=False)`: parents first. Left bones end in `_L`; `mirror=True` makes `_R`.
- `m.effect_point(name, pos, direction, bone)`: where effects start and shoot. `Mouth` drives the breath, `Core` the light.

## Shapes (the last one added wins where they overlap)
Common arguments: `col`, `bone`, `mirror`, `minq` (lowest quality that gets it) and, except on `effect_point`, `kind`:
`'solid'` adds cubes, `'paint'` only recolours cubes already there, `'cut'` removes them.

- `m.ell(centre, (rx, ry, rz), col, bone, rot)`: ellipsoid. Torsos, muscles, bellies.
- `m.box(centre, (x, y, z), col, bone, rot, taper=(1, 1), round=0)`: full size; `taper` scales the top; `round` is a radius.
- `m.tube(points, radii, col, bone)`: limbs, necks, tails, horns, teeth. One radius per point or `(first, last)`;
  a last radius of 0 makes a point. `bone` may be a list with one bone per segment.
- `m.plate(points, thickness, col, bone)`: flat polygon, points in order. Wings, fins, crests. It never has holes.
- `m.curve(start, direction, length, (bx, by, bz), n)`: points of an arc to feed to `tube` (curved horns, tails).

`rot` is (x, y, z) in degrees. Mirrored copies flip it for you.

## Patterns (only visible cubes; run in the order written)
`src` is a colour or a list. All take `minq`; `pattern`, `blotches`, `veins` and `edges` also take `skip` (bones to leave alone).

- `m.blotches(src, dst, size, amount, seed)`: soft patches covering `amount` of the surface.
- `m.gradient(src, dst, axis, start, end)`: dithered pixel-art fade along x=0, y=1, z=2.
- `m.stripes(src, dst, axis, period, width, wobble)`: `width` is a part of the period.
- `m.veins(src, dst, size, width, seed)`: glowing cracks. Change `seed` if they cross a bad place or bunch up.
- `m.edges(src, dst, amount)`: lighter upper edges. `m.underside(src, dst)`: darker undersides.
- `m.pattern(src, dst, test)`: your own. `test(c)` gets `c.P` (positions), `c.N` (which way the cube looks), `c.I` (cube
  indices), `c.open` (open sides) as numpy arrays and returns a mask.
