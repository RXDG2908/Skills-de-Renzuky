"""Voxel model + effects: preview in the dark, and export with the Roblox effect and animation scripts.

    blender -b --factory-startup -P build_vfx.py -- design.py --quality ultra --element ice --style mix [--anims all] [--export] [--out DIR]

--element   fire ice void lightning poison holy water nature blood (Spanish names work too), see presets.py
--style     soft (glows, mist, spinning blades), cubes (studded cubes) or mix (both); suave, cubos, mezcla work too
--anims     as in voxel-creatures/scripts/build.py
The design may define VFX = {...} with any preset value to change it (for example VFX = {'shards': 20}).
Needs the voxel-creatures skill next to this one.
"""
import json
import math
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(os.path.dirname(HERE), 'textures')
BASE = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'voxel-creatures', 'scripts')
if not os.path.isdir(BASE):
    raise SystemExit('the voxel-creatures skill is missing: ' + BASE)
sys.path[:0] = [HERE, BASE]
import build as B
import voxkit as vk
from presets import ALIASES, PRESETS, STYLES

VIEW = np.array([0.66, -0.70, 0.26])                 # the soft particles of the preview face the three-quarter camera


def cubes(name, pos, size, color, rng, spin=True):
    """Loose studded cubes as one glowing mesh: every side shows one stud."""
    n = len(pos)
    if not n:
        return
    c = np.array([(x, y, z) for z in (-.5, .5) for y in (-.5, .5) for x in (-.5, .5)])
    quads = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (3, 2, 6, 7), (2, 0, 4, 6), (1, 3, 7, 5)]
    q = rng.normal(size=(n, 4)) if spin else np.tile([1.0, 0, 0, 0], (n, 1))
    q /= np.linalg.norm(q, axis=1)[:, None]
    w, x, y, z = q.T
    R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]).transpose(2, 0, 1)
    v = np.einsum('nij,kj->nki', R, c) * np.asarray(size).reshape(-1, 1, 1) + np.asarray(pos)[:, None]
    me = bpy.data.meshes.new(name)
    me.from_pydata(v.reshape(-1, 3).tolist(), [], [tuple(i * 8 + k for k in f) for i in range(n) for f in quads])
    uv = me.uv_layers.new()
    uv.data.foreach_set('uv', np.tile(np.array([0, 0, .25, 0, .25, .25, 0, .25]), n * 6))
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    b = next(k for k in nt.nodes if k.type == 'BSDF_PRINCIPLED')
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(vk.STUD_PNG, check_existing=True)
    mul = nt.nodes.new('ShaderNodeVectorMath')
    mul.operation = 'MULTIPLY'
    mul.inputs[1].default_value = linear(color)
    nt.links.new(tex.outputs[0], mul.inputs[0])
    nt.links.new(mul.outputs[0], b.inputs['Base Color'])
    nt.links.new(mul.outputs[0], b.inputs['Emission Color'])
    b.inputs['Emission Strength'].default_value = 1.3
    add_mesh(me, mat)


def linear(color):
    return [(k / 255) ** 2.2 for k in color]


def add_mesh(me, mat):
    me.materials.append(mat)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(me.name, me))


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-6)


def sprites(kind, pos, size, color, rng, along=None, flat=False, alpha=1.0):
    """Soft particles: our own pictures, glowing. along = where their top points, flat = lying on the floor."""
    pos = np.atleast_2d(pos).astype(float)
    n = len(pos)
    if not n:
        return
    k = np.broadcast_to(np.asarray(size, float), (n,)).reshape(-1, 1) / 2
    if flat:
        a = rng.random(n) * 2 * math.pi
        v = np.stack([np.cos(a), np.sin(a), a * 0], 1)
        u = np.stack([-np.sin(a), np.cos(a), a * 0], 1)
    else:
        v = unit(rng.normal(size=(n, 3)) if along is None else np.array(along, float))
        u = unit(np.cross(v, VIEW))
        if along is None:
            v = unit(np.cross(VIEW, u))
    q = np.stack([pos - u * k - v * k, pos + u * k - v * k, pos + u * k + v * k, pos - u * k + v * k], 1)
    me = bpy.data.meshes.new('soft_' + kind)
    me.from_pydata(q.reshape(-1, 3).tolist(), [], [tuple(range(i * 4, i * 4 + 4)) for i in range(n)])
    path = os.path.join(TEX, kind + '.png')
    own = os.path.exists(path)                       # a kind without a picture of ours is a plain soft dot
    corner = rng.integers(2, size=(n, 1, 2)) * 0.5 if own else np.zeros((n, 1, 2))
    uv = me.uv_layers.new()
    uv.data.foreach_set('uv', (corner + np.array([(0, 0), (1, 0), (1, 1), (0, 1)]) * (0.5 if own else 1.0)).ravel())
    mat = bpy.data.materials.new('soft_' + kind)
    mat.use_nodes = True
    if hasattr(mat, 'surface_render_method'):
        mat.surface_render_method = 'BLENDED'
    nt = mat.node_tree
    nt.nodes.clear()
    out, mix, clear, emit, fade = (nt.nodes.new('ShaderNode' + t) for t in ('OutputMaterial', 'MixShader', 'BsdfTransparent', 'Emission', 'Math'))
    emit.inputs[0].default_value = linear(color) + [1]
    emit.inputs[1].default_value = 1.4
    fade.operation = 'MULTIPLY'
    fade.inputs[1].default_value = alpha
    if own:
        tex = nt.nodes.new('ShaderNodeTexImage')
        tex.image = bpy.data.images.load(path, check_existing=True)
        nt.links.new(tex.outputs[1], fade.inputs[0])
    else:
        co, sub, ball = (nt.nodes.new('ShaderNode' + t) for t in ('TexCoord', 'Mapping', 'TexGradient'))
        sub.inputs['Location'].default_value = (-1, -1, 0)
        sub.inputs['Scale'].default_value = (2, 2, 2)
        ball.gradient_type = 'QUADRATIC_SPHERE'
        nt.links.new(co.outputs['UV'], sub.inputs[0])
        nt.links.new(sub.outputs[0], ball.inputs[0])
        nt.links.new(ball.outputs[1], fade.inputs[0])
    nt.links.new(fade.outputs[0], mix.inputs[0])
    nt.links.new(clear.outputs[0], mix.inputs[1])
    nt.links.new(emit.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])
    add_mesh(me, mat)


def cracks(mid, reach, height, color, rng):
    """The ground torn open under the creature when the breath starts."""
    v = []
    for i in range(9):
        a, p = i / 9 * 2 * math.pi, np.array([mid[0], mid[1], 0.1])
        for j in range(4):
            b = a + rng.uniform(-.55, .55)
            d = np.array([math.cos(b), math.sin(b), 0])
            side = np.array([-d[1], d[0], 0]) * height * 0.017 * (1.15 - j / 4)
            q = p + d * reach / 4 * rng.uniform(.7, 1.2)
            v += [p - side, q - side, q + side, p + side]
            p = q
    me = bpy.data.meshes.new('cracks')
    me.from_pydata([tuple(k) for k in v], [], [tuple(range(i, i + 4)) for i in range(0, len(v), 4)])
    mat = bpy.data.materials.new('cracks')
    mat.use_nodes = True
    b = next(k for k in mat.node_tree.nodes if k.type == 'BSDF_PRINCIPLED')
    b.inputs['Emission Color'].default_value = linear(color) + [1]
    b.inputs['Emission Strength'].default_value = 2.5
    add_mesh(me, mat)


def glow_light(pos, color, power, radius=1.0):
    li = bpy.data.lights.new('FX', 'POINT')
    li.color, li.energy, li.shadow_soft_size = linear(color), power, radius
    o = bpy.data.objects.new('FX', li)
    o.location = pos
    bpy.context.scene.collection.objects.link(o)


def grain(m, height):
    """Size of one effect cube: a cube of the model, but never too small to see."""
    return max(m.vs, height * 0.016)


def preview(m, objs, fx):
    """One frozen moment of the same motion the Roblox script plays."""
    rng = np.random.default_rng(4)
    hard, soft = fx['style'] != 'soft', fx['style'] != 'cubes'
    share = 0.6 if hard and soft else 1
    lo, hi = vk.bounds(objs)
    mid, height = (lo + hi) / 2, hi[2]
    vs = grain(m, height)
    n = int(fx['rate'] * fx['life'])
    pick = rng.integers(len(m.skin_points), size=n)
    age = rng.random(n) * fx['life']
    nrm = unit(m.skin_normals[pick] + rng.normal(size=(n, 3)) * 0.5)
    travel = (1 - np.exp(-fx['drag'] * age)) / fx['drag']
    p = m.skin_points[pick] + nrm * (fx['speed'] * min(1, height / 12) * travel)[:, None]
    p[:, 2] = np.maximum(p[:, 2] + fx['rise'] * min(1, height / 12) * age ** 2 / 2, 0.2)
    left = 1 - age / fx['life'] * 0.8
    part = np.minimum((age / fx['life'] * 3).astype(int), 2)
    for k in range(3):
        w = np.flatnonzero(part == k)
        if hard:
            c = w[:int(len(w) * share)]
            cubes('aura%d' % k, p[c], vs * fx['size'] * left[c], fx['colors'][k], rng)
        if soft:
            c = w[int(len(w) * (1 - 0.4 * share)):]
            sprites(fx['motif'], p[c], height * 0.055 * left[c], fx['colors'][k], rng)
            sprites('glow', p[c[::4]], height * 0.2, fx['colors'][k], rng, alpha=0.12)
    # orbit
    k = fx['shards'] if hard else max(3, math.ceil(fx['shards'] / 3))
    a = np.arange(k) / k * 2 * math.pi
    R = 0.56 * max(hi[0] - lo[0], hi[1] - lo[1], height * 0.6)
    shard = np.stack([mid[0] + R * np.cos(a), mid[1] + R * np.sin(a), height * (0.45 + fx['bob'] * np.sin(a * 3))], 1)
    if hard:
        cubes('shards', shard, np.where(np.arange(k) % 3 == 0, 1.0, 0.6) * height * 0.045, fx['colors'][1], rng)
    else:
        sprites('glow', shard, height * 0.09, fx['colors'][0], rng)
    # ground ring
    if soft:
        a = rng.random(16) * 2 * math.pi
        sprites('glow', np.stack([mid[0] + R * 0.8 * np.cos(a), mid[1] + R * 0.8 * np.sin(a), a * 0 + height * 0.15], 1),
                height * 0.3, fx['colors'][1], rng, alpha=0.1)
    if hard:
        k = fx['ring'] * 3
        a, up = rng.random(k) * 2 * math.pi, rng.random(k)
        cubes('ring', np.stack([mid[0] + R * 0.8 * np.cos(a), mid[1] + R * 0.8 * np.sin(a), up * height * 0.3 + 0.2], 1),
              vs * 1.4 * (1 - up * 0.8), fx['colors'][2], rng)
    glow_light((mid[0], mid[1], height * 1.15), fx['colors'][1], height ** 2 * 18, 2)


def breath(m, objs, fx):
    if 'Mouth' not in m.fx:
        return False
    rng = np.random.default_rng(9)
    hard, soft = fx['style'] != 'soft', fx['style'] != 'cubes'
    lo, hi = vk.bounds(objs)
    mid, W, height = (lo + hi) / 2, max(hi[0] - lo[0], hi[1] - lo[1]), hi[2]
    pos, d, _ = m.fx['Mouth']
    b = fx['breath']
    n = 260
    t = rng.random(n) ** 0.7 * 0.75
    side = rng.normal(size=(n, 3)) * math.tan(math.radians(b['spread'])) * 0.5
    v = (np.array(d) + side) * b['speed'] * (height / 25)
    p = np.array(pos) + v * t[:, None]
    p[:, 2] = np.maximum(p[:, 2] + b['drop'] * t ** 2 / 2, 0.3)
    f = t / 0.75
    s = grain(m, height) * (1.2 + 3.2 * f)
    k3 = np.minimum((f * 3 + rng.random(n) * 0.6).astype(int), 2)
    for k in range(3):
        w = np.flatnonzero(k3 == k)
        if hard:
            c = w[::2] if soft else w
            cubes('breath%d' % k, p[c], s[c], fx['colors'][k], rng)
        if soft:
            c = w[1::3]
            sprites(fx['motif'], p[c], height * 0.13, fx['colors'][k], rng, along=v[c])
            sprites('glow', p[c], height * 0.2, fx['colors'][k], rng, alpha=0.3)
    if soft:
        sprites('blade', [(mid[0], mid[1], height * z) for z in (.2, .3, .38)], [W * .95, W * 1.15, W * .85], fx['colors'][1], rng, flat=True, alpha=.8)
    sprites('ring', (mid[0], mid[1], 0.2), W * 1.5, fx['colors'][1], rng, flat=True, alpha=.8)
    cracks(mid, W * 0.75, height, fx['colors'][1], rng)
    glow_light(np.array(pos) + np.array(d) * 4, fx['colors'][1], height ** 2 * 14)
    return True


def bloom(path):
    """Soft halo around bright pixels, like Roblox's BloomEffect (preview only)."""
    a = vk.read_png(path)
    rgb = a[..., :3]
    hot = rgb * np.clip((rgb.max(2, keepdims=True) - 0.62) / 0.3, 0, 1)
    h, w = hot.shape[:2]
    fy, fx = np.fft.fftfreq(h)[:, None], np.fft.rfftfreq(w)[None]
    halo = 0
    for sig, k in ((4, 0.30), (18, 0.45)):
        g = np.exp(-2 * (math.pi * sig) ** 2 * (fx ** 2 + fy ** 2))
        halo = halo + k * np.stack([np.fft.irfft2(np.fft.rfft2(hot[..., c]) * g, (h, w)) for c in range(3)], 2)
    a[..., :3] = 1 - (1 - np.clip(rgb, 0, 1)) * (1 - np.clip(halo, 0, 1))
    return vk.write_png(a, path)


def main():
    o = B.options(extra=('element', 'style'))
    el = ALIASES.get(str(o['element']).lower(), str(o['element']).lower())
    if el not in PRESETS:
        raise SystemExit('--element must be one of: ' + ', '.join(PRESETS))
    style = STYLES.get(str(o['style']).lower())
    if not style:
        raise SystemExit('--style is missing: ask the user which one (soft, cubes, mix)')
    q = vk.quality(o['quality'])
    m, rig, objs = B.make(o['design'], q, dark=True)
    fx = json.loads(json.dumps(PRESETS[el]))
    fx.update(B.LAST_VFX, style=style)
    out = o['out'] or os.path.join(os.path.dirname(o['design']), 'out', '%s_%s_%s_%s' % (m.name, q, el, style))
    os.makedirs(out, exist_ok=True)
    f = lambda n: os.path.join(out, '%s_vfx_%s.png' % (m.name, n))
    lo, hi = vk.bounds(objs)
    preview(m, objs, fx)
    shots = [bloom(vk.shoot(objs, f(v), v, grow=1.12)) for v in ('three_quarter', 'front')]
    if breath(m, objs, fx):
        far = ((lo + hi) / 2 + np.array(m.fx['Mouth'][1]) * (hi[2] * 0.4), float((hi - lo).max()) * 0.9)
        shots += [bloom(vk.shoot(objs, f('breath'), 'three_quarter', focus=far)), bloom(vk.shoot(objs, f('breath_side'), 'side', focus=far))]
    L = B.report(m, objs) + ['element %s, style %s, animations: %s' % (el, style, ', '.join(o['anims']) or 'none'),
                             'sheet: ' + vk.sheet(shots, f('sheet'), cols=2)]
    if o['export']:
        ids = json.load(open(os.path.join(TEX, 'ids.json'), encoding='utf-8'))
        need = ['ring'] if style == 'cubes' else [k for k in ('blade', 'wisp', 'ring', fx['motif']) if k in ids]
        missing = [k for k in dict.fromkeys(need) if not ids[k]]
        if missing:
            L.append('NOT UPLOADED, a stock Roblox picture stands in for: %s. See "Our own particles" in SKILL.md' % ', '.join(missing))
        cfg = dict(fx, tex={k: ids[k] for k in need if ids[k]}, cube=round(float(grain(m, hi[2])), 4),
                   width=round(float(max(hi[0] - lo[0], hi[1] - lo[1])), 2), height=round(float(hi[2]), 2))
        src = open(os.path.join(HERE, 'VoxelVFX.client.luau'), encoding='utf-8').read().replace('--@CONFIG@', 'local FX = ' + B.luau_table(cfg))
        m.export(rig, objs, os.path.join(out, m.name + '.fbx'))
        B.luau_setup(m, os.path.join(out, m.name + '_setup.luau'), B.anim_script(m, objs, o['anims']) + B.install('VoxelVFX', src))
        L.append('exported %s.fbx and %s_setup.luau (installs effects and animations too)' % (m.name, m.name))
    text = '\n'.join(L)
    with open(os.path.join(out, m.name + '_report.txt'), 'w', encoding='utf-8') as fh:
        fh.write(text + '\n')
    print('\n' + text)


main()
