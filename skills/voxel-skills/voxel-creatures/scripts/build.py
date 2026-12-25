"""Build, check, render and export one voxel model, headless.

    blender -b --factory-startup -P build.py -- design.py --quality ultra [options]

    --quality Q    low | normal | medium | high | ultra (bajo, medio, alto also work). Required.
    --compare      render the same design at all five qualities into <Name>_qualities.png, then stop
    --pose         add a test pose (every joint bent) to the sheet
    --export       write <Name>.fbx and <Name>_setup.luau
    --anims LIST   with --export: all, none (default) or a comma list of idle,walk,run,fly,breath,roar,slam,bite,
                   or float (weapons and pickups: hovers and turns; "all" leaves it out)
    --out DIR      default: out/<Name>_<quality> next to the design file

The design file defines build(Model) and returns the Model. Read references/api.md.
"""
import importlib.util
import json
import math
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import voxkit as vk

LAST_VFX = {}              # the VFX table of the last design loaded (voxel-creatures-vfx reads it)


ANIMS = ('idle', 'walk', 'run', 'fly', 'breath', 'roar', 'slam', 'bite', 'float')
LAST_ANIM = {}             # the ANIM table of the last design loaded


def options(extra=()):
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    if not a:
        raise SystemExit(__doc__)
    o = dict(design=os.path.abspath(a[0]), quality=None, out=None, compare=False, pose=False, export=False, anims=None)
    o.update({k: None for k in extra})
    i = 1
    while i < len(a):
        k = a[i].lstrip('-')
        if k not in o:
            raise SystemExit('unknown option ' + a[i])
        if k in ('compare', 'pose', 'export'):
            o[k] = True
        else:
            i += 1
            o[k] = a[i]
        i += 1
    if not o['quality'] and not o['compare']:
        raise SystemExit('--quality is missing: ask the user which one (low, normal, medium, high, ultra)')
    a = (o['anims'] or 'none').lower()
    o['anims'] = list(ANIMS[:-1]) if a in ('all', 'todas') else [] if a in ('none', 'ninguna') else a.split(',')
    if set(o['anims']) - set(ANIMS):
        raise SystemExit('--anims takes all, none or some of: ' + ','.join(ANIMS))
    return o


def clean():
    for coll in (bpy.data.objects, bpy.data.meshes, bpy.data.armatures, bpy.data.lights, bpy.data.cameras, bpy.data.materials):
        for x in list(coll):
            coll.remove(x)


def load(path, q):
    spec = importlib.util.spec_from_file_location('design', path)
    mod = importlib.util.module_from_spec(spec)
    sys.path.insert(0, os.path.dirname(path))
    spec.loader.exec_module(mod)

    class Model(vk.Model):
        def __init__(self, *a, **k):
            super().__init__(*a, **k)
            self.q = q
    LAST_VFX.clear()
    LAST_VFX.update(getattr(mod, 'VFX', {}))
    LAST_ANIM.clear()
    LAST_ANIM.update(getattr(mod, 'ANIM', {}))
    return mod.build(Model)


def make(path, q, dark=False):
    clean()
    vk.review_scene(dark)
    m = load(path, q)
    rig, objs = m.finalize()
    return m, rig, objs


def head_focus(m):
    heads = [n for n in m.bones if n.startswith('Head')]
    if not heads:
        return None
    h, t, _ = m.bones[max(heads, key=lambda n: m.bones[n][0].z)]
    return (h + t) / 2, max((t - h).length * 1.15, 1.5)


def report(m, objs):
    r = m.report
    lo, hi = vk.bounds(objs)
    L = ['%s, quality %s' % (m.name, m.q),
         'cubes %d (%d on the surface), each %.3f studs wide' % (r['cubes'], r['surface_cubes'], r['cube']),
         'triangles %d in %d meshes, bones %d' % (r['tris'], len(objs), r['bones']),
         'size in studs: %.1f wide, %.1f long, %.1f tall' % tuple(hi - lo),
         'loose groups of cubes: %d' % len(r['loose'])]
    L += ['  LOOSE %d cubes around %s' % g for g in r['loose'][:12]]
    if r['tris'] > 120000:
        L.append('HEAVY: over 120,000 triangles. Fine for one boss, not for a crowd: simplify patterns or drop a level')
    elif r['tris'] > 40000:
        L.append('a showpiece: one at a time. For a game with fights use high')
    L.append('meshes: ' + ', '.join('%s %d' % t for t in sorted(r['tris_by_mesh'].items(), key=lambda t: -t[1])))
    return L


def luau_table(v):
    if isinstance(v, dict):
        return '{ ' + ', '.join('%s = %s' % (k, luau_table(x)) for k, x in v.items()) + ' }' if v else '{}'
    if isinstance(v, (list, tuple)):
        return '{ ' + ', '.join(luau_table(x) for x in v) + ' }'
    return json.dumps(v)


def install(name, source):
    """Luau that puts a client script with this source inside the model, replacing an older one."""
    return ('do\n\tlocal old = model:FindFirstChild("%s")\n\tif old then\n\t\told:Destroy()\n\tend\n'
            '\tlocal new = Instance.new("Script")\n\tnew.Name = "%s"\n\tnew.RunContext = Enum.RunContext.Client\n'
            '\tnew.Source = [==[\n%s]==]\n\tnew.Parent = model\nend\n' % (name, name, source))


def anim_script(m, objs, anims):
    """The animation script, with what it cannot see in Roblox: where the limbs end. Blender x, y, z is -x, z, y there."""
    if not anims and not LAST_ANIM:
        return ''
    tips = {k: [round(-t.x, 3), round(t.z, 3), round(t.y, 3)] for k, (h, t, p) in m.bones.items() if 'Lower' in k or 'Shin' in k}
    rig = dict(height=round(float(vk.bounds(objs)[1][2]), 3), on={k: True for k in anims}, tips=tips, closed=LAST_ANIM.get('closed', {}))
    src = open(os.path.join(HERE, 'VoxelAnim.client.luau'), encoding='utf-8').read()
    return install('VoxelAnim', src.replace('--@RIG@', 'local RIG = ' + luau_table(rig)))


def shadow_keys(m):
    """The biggest colours, until they make half of the model: an animated shadow draws every triangle four times more."""
    tris = {}
    for name, n in m.report['tris_by_mesh'].items():
        k = name[len(m.name) + 1:].split('__')[0]
        tris[k] = tris.get(k, 0) + n
    out, total = set(), 0
    for k in sorted(tris, key=lambda k: -tris[k]):
        if total < 0.5 * sum(tris.values()):
            out.add(k)
            total += tris[k]
    return out


def hitbox(m):
    """Size and centre, as seen from the root in Roblox, of the box that collides: the trunk of a creature, all of an object."""
    P = m.skin_points
    if any(b.startswith(('Head', 'Hips', 'Chest')) for b in m.bones):
        lo, hi = np.quantile(P, 0.12, axis=0), np.quantile(P, 0.88, axis=0)
        lo[2] = P[:, 2].min()
    else:
        lo, hi = P.min(0), P.max(0)
    size, c = np.maximum(hi - lo, 0.2), (lo + hi) / 2
    root = m.bones['Root'][0]
    f = lambda v: ', '.join('%.2f' % x for x in v)
    return f((size[0], size[2], size[1])), f((-(c[0] - root.x), c[2] - root.z, c[1] - root.y))


def luau_setup(m, path, extra=''):
    dark = shadow_keys(m)
    rows = ''.join('\t["%s"] = { %d, %d, %d, %s, %s },\n' % (k, *c, 'true' if k in m.glow else 'false', 'true' if k in dark else 'false')
                   for k, c in m.palette.items())
    size, at = hitbox(m)
    src = open(os.path.join(HERE, 'setup_template.luau'), encoding='utf-8').read()
    src = src.replace('@NAME@', m.name).replace('@ROWS@', rows).replace('@EXTRA@', extra).replace('@HITSIZE@', size).replace('@HITPOS@', at)
    src = src.replace('@SOLID@', 'false' if 'float = true' in extra else 'true')
    with open(path, 'w', encoding='utf-8') as f:
        f.write(src)


def main():
    o = options()
    if o['compare']:
        paths = []
        for q in vk.QUALITY:
            m, rig, objs = make(o['design'], q)
            out = o['out'] or os.path.join(os.path.dirname(o['design']), 'out', m.name + '_compare')
            os.makedirs(out, exist_ok=True)
            paths.append(vk.shoot(objs, os.path.join(out, q + '.png'), res=(800, 640)))
            print('\n'.join(report(m, objs)), '\n')
        print('SHEET', vk.sheet(paths, os.path.join(out, m.name + '_qualities.png')))
        return
    q = vk.quality(o['quality'])
    m, rig, objs = make(o['design'], q)
    out = o['out'] or os.path.join(os.path.dirname(o['design']), 'out', '%s_%s' % (m.name, q))
    os.makedirs(out, exist_ok=True)
    f = lambda n: os.path.join(out, '%s_%s.png' % (m.name, n))
    L = report(m, objs)
    shots = [vk.shoot(objs, f(v), v) for v in ('three_quarter', 'front', 'side', 'back')]
    if head_focus(m):
        shots.append(vk.shoot(objs, f('head'), 'hero', focus=head_focus(m)))
    if o['pose']:
        for pb in rig.pose.bones:
            if pb.name != 'Root':
                pb.rotation_mode = 'XYZ'
                pb.rotation_euler = (math.radians(14), 0, 0)
        shots.append(vk.shoot(objs, f('pose')))
        for pb in rig.pose.bones:
            pb.rotation_euler = (0, 0, 0)
        bpy.context.view_layer.update()
    L.append('sheet: ' + vk.sheet(shots, f('sheet')))
    if o['export']:
        m.export(rig, objs, os.path.join(out, m.name + '.fbx'))
        luau_setup(m, os.path.join(out, m.name + '_setup.luau'), anim_script(m, objs, o['anims']))
        L.append('exported %s.fbx and %s_setup.luau' % (m.name, m.name))
    text = '\n'.join(L)
    with open(os.path.join(out, m.name + '_report.txt'), 'w', encoding='utf-8') as fh:
        fh.write(text + '\n')
    print('\n' + text)


if __name__ == '__main__':
    main()
