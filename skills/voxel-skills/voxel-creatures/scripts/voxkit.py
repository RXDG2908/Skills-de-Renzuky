"""voxkit: voxel creature / object engine for Blender 4.2+ (tested on 5.3). 1 Blender unit = 1 Roblox stud.

A model is described ONCE with solid shapes measured in studs (ellipsoids, boxes, tapered tubes, plates). The engine
fills them with cubes; the quality level only decides how many cubes fit along the longest side. Every cube shows
exactly one stud of textures/studs.png. Each cube follows one bone (rigid skin).

Axes: the model faces -Y, +Z is up, +X is its LEFT side. Shapes added later win over earlier ones.
mirror=True also adds the copy at -X, on the bone with _L swapped to _R.
"""
import bpy
import math
import os
import numpy as np
from mathutils import Vector, Matrix, Euler

V = Vector
HERE = os.path.dirname(os.path.abspath(__file__))
STUD_PNG = os.path.join(os.path.dirname(HERE), 'textures', 'studs.png')
MAX_TRIS = 18000            # per mesh; Roblox refuses meshes over 20,000

# cubes along the longest side of the model
QUALITY = {'low': 24, 'normal': 40, 'medium': 64, 'high': 100, 'ultra': 180}
RANK = {k: i for i, k in enumerate(QUALITY)}
ALIASES = {'bajo': 'low', 'baja': 'low', 'medio': 'medium', 'media': 'medium', 'alto': 'high', 'alta': 'high'}


def quality(name):
    q = ALIASES.get(str(name).lower(), str(name).lower())
    if q not in QUALITY:
        raise SystemExit('unknown quality %r: use %s' % (name, ', '.join(QUALITY)))
    return q


def swap_side(n):
    if n and n.endswith('_L'):
        return n[:-2] + '_R'
    if n and n.endswith('_R'):
        return n[:-2] + '_L'
    return n


def _rot(rot):
    if rot is None:
        return np.eye(3)
    return np.array(Euler([math.radians(a) for a in rot], 'XYZ').to_matrix())


# ---------- shapes: each has bounds() and inside(P, vs) ----------
class Ell:
    def __init__(s, c, r, rot):
        s.c, s.r, s.R = np.array(c, float), np.array(r, float), _rot(rot)

    def bounds(s, vs):
        e = np.sqrt(((s.R * np.maximum(s.r, 0.71 * vs)) ** 2).sum(1))
        return s.c - e, s.c + e

    def inside(s, P, vs):
        q = (P - s.c) @ s.R
        return ((q / np.maximum(s.r, 0.71 * vs)) ** 2).sum(1) <= 1


class Box:
    """Box with an optional taper of its +Z end and rounded corners."""
    def __init__(s, c, size, rot, taper, round_):
        s.c, s.h, s.R = np.array(c, float), np.array(size, float) / 2, _rot(rot)
        s.t, s.rd = taper, round_

    def bounds(s, vs):
        e = np.abs(s.R) @ (np.maximum(s.h, 0.55 * vs) * [max(1, s.t[0]), max(1, s.t[1]), 1])
        return s.c - e, s.c + e

    def inside(s, P, vs):
        q = (P - s.c) @ s.R
        h = np.maximum(s.h, 0.55 * vs)
        f = np.clip((q[:, 2] + h[2]) / (2 * h[2]), 0, 1)
        hx = np.maximum(h[0] * (1 + (s.t[0] - 1) * f), 0.55 * vs)
        hy = np.maximum(h[1] * (1 + (s.t[1] - 1) * f), 0.55 * vs)
        d = np.stack([np.abs(q[:, 0]) - hx, np.abs(q[:, 1]) - hy, np.abs(q[:, 2]) - h[2]], 1)
        if s.rd <= 0:
            return (d <= 1e-6).all(1)
        rd = min(s.rd, h.min())
        return np.sqrt((np.maximum(d + rd, 0) ** 2).sum(1)) <= rd


class Tube:
    """Tapered capsule from a to b."""
    def __init__(s, a, b, r0, r1):
        s.a, s.b, s.r0, s.r1 = np.array(a, float), np.array(b, float), r0, r1

    def bounds(s, vs):
        m = max(s.r0, s.r1, 0.75 * vs)
        return np.minimum(s.a, s.b) - m, np.maximum(s.a, s.b) + m

    def inside(s, P, vs):
        d = s.b - s.a
        L = max(d @ d, 1e-9)
        t = np.clip((P - s.a) @ d / L, 0, 1)
        r = np.maximum(s.r0 + (s.r1 - s.r0) * t, 0.75 * vs)
        return ((P - s.a - t[:, None] * d) ** 2).sum(1) <= r * r


class Plate:
    """Flat convex or concave polygon with thickness: membranes, fins, crests."""
    def __init__(s, pts, thick):
        s.p = np.array(pts, float)
        s.th = thick
        s.c = s.p.mean(0)
        n = sum(np.cross(s.p[i] - s.c, s.p[(i + 1) % len(s.p)] - s.c) for i in range(len(s.p)))
        s.n = n / max(np.linalg.norm(n), 1e-9)
        u = s.p[1] - s.p[0]
        s.u = u / np.linalg.norm(u)
        s.v = np.cross(s.n, s.u)
        s.poly = np.stack([(s.p - s.c) @ s.u, (s.p - s.c) @ s.v], 1)

    def bounds(s, vs):
        m = max(s.th / 2, 0.75 * vs)
        return s.p.min(0) - m, s.p.max(0) + m

    def inside(s, P, vs):
        # 0.87 * cube = half a cube diagonal: the thinnest plate that can never have holes at any angle
        half = max(s.th / 2, 0.5 * vs * np.abs(s.n).sum() + 1e-6)
        d = P - s.c
        ok = np.abs(d @ s.n) <= half
        x, y = d @ s.u, d @ s.v
        odd = np.zeros(len(P), bool)
        k = len(s.poly)
        for i in range(k):
            (x0, y0), (x1, y1) = s.poly[i], s.poly[(i + 1) % k]
            if y0 == y1:
                continue
            odd ^= ((y0 > y) != (y1 > y)) & (x < (x1 - x0) * (y - y0) / (y1 - y0) + x0)
        return ok & odd


def noise3(P, cell, seed=0):
    """Smooth value noise in 0..1; cell = size of a blob in studs."""
    q = P / cell + 1000.0
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = np.zeros(len(P))
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                out += w * hash3(i + [dx, dy, dz], seed)
    return out


def hash3(i, seed=0):
    h = (i[:, 0] * 73856093) ^ (i[:, 1] * 19349663) ^ (i[:, 2] * 83492791) ^ (seed * 2654435761 % (1 << 31))
    h = (h ^ (h >> 13)) * 1274126177 & 0xFFFFFFFF
    h = (h ^ (h >> 16)) * 2246822519 & 0xFFFFFFFF
    return ((h ^ (h >> 13)) & 0xFFFFFF) / float(0x1000000)


BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32


class Model:
    def __init__(self, name, palette, glow=()):
        """palette: colour key -> (r, g, b) 0..255. glow: keys that emit light (the studs stay visible on them)."""
        self.name, self.palette, self.glow = name, dict(palette), set(glow)
        self.ops, self.patterns, self.bones, self.order = [], [], {}, []
        self.fx = {}                 # effect points: name -> (position, direction, bone)
        self.report = {}
        self.q = 'normal'            # set by build.py before build() runs; designs may read it
        self.bone('Root', (0, 0, 0), (0, 0, 1), None)

    # ---------- skeleton ----------
    def bone(self, name, head, tail, parent='Root', mirror=False):
        if parent and parent not in self.bones:
            raise KeyError('bone %s: define its parent %s first' % (name, parent))
        self.bones[name] = (V(head), V(tail), parent)
        if name not in self.order:
            self.order.append(name)
        if mirror:
            f = lambda p: (-p[0], p[1], p[2])
            self.bone(swap_side(name), f(head), f(tail), swap_side(parent))
        return name

    def effect_point(self, name, pos, direction=(0, -1, 0), bone='Root'):
        """A place where effects start (Mouth, Hand_L, Core...). Becomes the bone FX_<name>. direction = where it shoots."""
        d = V(direction).normalized()
        self.fx[name] = (V(pos), d, bone)
        self.bone('FX_' + name, pos, V(pos) + d, bone)
        self.bone('FX_' + name + '_Aim', V(pos) + d * 1.5, V(pos) + d * 2.5, 'FX_' + name)   # tells Roblox the direction

    # ---------- shapes ----------
    def _add(self, kind, shape, col, bone, minq):
        if kind != 'cut' and col not in self.palette:
            raise KeyError('unknown colour %r' % col)
        if kind == 'solid' and bone not in self.bones:
            raise KeyError('unknown bone %r' % bone)
        if minq and RANK[self.q] < RANK[quality(minq)]:
            return
        self.ops.append((kind, shape, col, bone))

    @staticmethod
    def _mx(p):
        return (-p[0], p[1], p[2])

    def ell(self, c, r, col='main', bone='Root', rot=None, mirror=False, kind='solid', minq=None):
        """Ellipsoid: centre, radii (rx, ry, rz)."""
        r = (r, r, r) if isinstance(r, (int, float)) else r
        self._add(kind, Ell(c, r, rot), col, bone, minq)
        if mirror:
            self._add(kind, Ell(self._mx(c), r, rot and (rot[0], -rot[1], -rot[2])), col, swap_side(bone), minq)

    def box(self, c, size, col='main', bone='Root', rot=None, taper=(1, 1), round=0, mirror=False, kind='solid', minq=None):
        """Box: centre, full size, rotation in degrees. taper scales its top; round = corner radius in studs."""
        self._add(kind, Box(c, size, rot, taper, round), col, bone, minq)
        if mirror:
            self._add(kind, Box(self._mx(c), size, rot and (rot[0], -rot[1], -rot[2]), taper, round), col, swap_side(bone), minq)

    def tube(self, pts, radii, col='main', bone='Root', mirror=False, kind='solid', minq=None):
        """Limb, neck, tail or horn through pts. radii: one per point, or (first, last). bone: a name or one per segment.
        A last radius of 0 makes a one-cube point."""
        n = len(pts)
        if len(radii) != n:
            a, b = radii[0], radii[-1]
            radii = [a + (b - a) * i / (n - 1) for i in range(n)]
        for i in range(n - 1):
            bn = bone if isinstance(bone, str) else bone[i]
            self._add(kind, Tube(pts[i], pts[i + 1], radii[i], radii[i + 1]), col, bn, minq)
            if mirror:
                self._add(kind, Tube(self._mx(pts[i]), self._mx(pts[i + 1]), radii[i], radii[i + 1]), col, swap_side(bn), minq)

    def plate(self, pts, thick, col='main', bone='Root', mirror=False, kind='solid', minq=None):
        """Flat polygon (points in order) with a thickness: wing membranes, fins, crests."""
        self._add(kind, Plate(pts, thick), col, bone, minq)
        if mirror:
            self._add(kind, Plate([self._mx(p) for p in pts], thick), col, swap_side(bone), minq)

    def curve(self, start, direction, length, bend, n=6):
        """Points of an arc (horns, tails, claws): starts towards direction, turns bend=(rx, ry, rz) degrees in total."""
        p, d = V(start), V(direction).normalized()
        out = [tuple(p)]
        step = Euler([math.radians(a / n) for a in bend], 'XYZ').to_matrix()
        for _ in range(n):
            p = p + d * (length / n)
            out.append(tuple(p))
            d = step @ d
        return out

    # ---------- surface patterns (exposed cubes only, run in order) ----------
    def pattern(self, src, dst, test, minq=None, skip=()):
        """Recolour exposed cubes of colour src (a key or a list) to dst where test(ctx) is True.
        ctx.P = centres in studs, ctx.I = cube indices, ctx.N = summed normals of the open sides, ctx.open = open sides.
        skip = bones left alone (keep busy patterns off the face)."""
        if dst not in self.palette:
            raise KeyError('unknown colour %r' % dst)
        if minq and RANK[self.q] < RANK[quality(minq)]:
            return
        self.patterns.append(([src] if isinstance(src, str) else list(src), dst, test, {skip} if isinstance(skip, str) else set(skip)))

    def blotches(self, src, dst, size=1.2, amount=0.3, seed=1, minq=None, skip=()):
        """Soft patches. amount = part of the surface covered."""
        def test(c):
            n = noise3(c.P, size, seed)
            return n > np.quantile(n, 1 - amount)
        self.pattern(src, dst, test, minq, skip)

    def gradient(self, src, dst, axis, start, end, minq=None):
        """Pixel-art dithered fade: none of dst at start, all dst at end (studs along axis 0, 1 or 2)."""
        def test(c):
            f = (c.P[:, axis] - start) / (end - start)
            return f > BAYER[(c.I[:, 0] + c.I[:, 2]) % 4, (c.I[:, 1] + c.I[:, 2]) % 4]
        self.pattern(src, dst, test, minq)

    def stripes(self, src, dst, axis=1, period=2.0, width=0.35, wobble=0.5, seed=3, minq=None):
        def test(c):
            return ((c.P[:, axis] + wobble * noise3(c.P, 1.5, seed) * 2) / period) % 1 < width
        self.pattern(src, dst, test, minq)

    def veins(self, src, dst, size=4.0, width=0.25, seed=5, minq='medium', skip=()):
        """Thin continuous cracks (lava, energy, ice), width in studs, never thinner than a cube. Below medium quality a cube is wider than a crack, so it is skipped."""
        def test(c):
            n, h = noise3(c.P, size, seed), size * 0.05
            g = np.sqrt(sum((noise3(c.P + np.eye(3)[a] * h, size, seed) - n) ** 2 for a in range(3))) / h
            return (np.abs(n - 0.5) < np.maximum(g, 1e-6) * max(width, self.vs) / 2) & (g > 0.45 / size)
        self.pattern(src, dst, test, minq, skip)

    def edges(self, src, dst, amount=1.0, seed=7, minq='medium', skip=()):
        """Painted bevel: lightens cubes on upper corners and edges."""
        self.pattern(src, dst, lambda c: (c.open >= 3) & (c.N[:, 2] > 0) & (hash3(c.I, seed) < amount), minq, skip)

    def underside(self, src, dst, minq=None):
        """Darkens cubes that only look down."""
        self.pattern(src, dst, lambda c: (c.N[:, 2] < 0) & (c.open <= 2), minq)

    # ---------- cubes ----------
    def voxelize(self):
        n = QUALITY[self.q]
        solids = [o for o in self.ops if o[0] == 'solid']
        if not solids:
            raise SystemExit('the model has no solid shapes')
        lo = np.min([o[1].bounds(0)[0] for o in solids], 0)
        hi = np.max([o[1].bounds(0)[1] for o in solids], 0)
        vs = float((hi - lo).max()) / n
        i0 = np.floor(lo / vs).astype(int) - 2          # x=0 and z=0 always fall on a cube edge: symmetric, flat feet
        dim = np.ceil(hi / vs).astype(int) + 2 - i0
        if lo[2] > -0.5 * vs:
            i0[2], dim[2] = -1, dim[2] + i0[2] + 1      # standing on the floor: no cube below z = 0
        keys = list(self.palette)
        bi = {b: k for k, b in enumerate(self.order)}
        col = np.full(dim, -1, np.int16)
        own = np.full(dim, -1, np.int16)
        layers = {}                                     # bone -> colours of every cube its shapes cover
        cut = np.zeros(dim, bool)
        for kind, shape, c, b in self.ops:
            a, z = shape.bounds(vs)
            p0 = np.clip(np.floor(a / vs).astype(int) - i0 - 1, 0, dim)
            p1 = np.clip(np.ceil(z / vs).astype(int) - i0 + 1, 0, dim)
            p0[2] = max(p0[2], -i0[2]) if lo[2] > -0.5 * vs else p0[2]
            if (p1 <= p0).any():
                continue
            sl = tuple(slice(x, y) for x, y in zip(p0, p1))
            g = np.stack(np.meshgrid(*[np.arange(x, y) for x, y in zip(p0, p1)], indexing='ij'), -1).reshape(-1, 3)
            hit = shape.inside((g + i0 + 0.5) * vs, vs).reshape(p1 - p0)
            if kind == 'solid':
                col[sl][hit] = keys.index(c)
                own[sl][hit] = bi[b]
                layers.setdefault(b, np.full(dim, -1, np.int16))[sl][hit] = keys.index(c)
                cut[sl][hit] = False
            elif kind == 'paint':
                hit &= own[sl] >= 0
                col[sl][hit] = keys.index(c)
            elif kind == 'cut':
                cut[sl][hit] = True
                own[sl][hit] = -1
                col[sl][hit] = -1
                for L in layers.values():
                    L[sl][hit] = -1
        solid = own >= 0
        sides = []
        for ax in range(3):
            for s in (-1, 1):
                sides.append((ax, s, solid & ~np.roll(solid, -s, ax)))
        openn = sum(m.astype(np.int8) for _, _, m in sides)
        skin = np.argwhere(openn > 0)
        t = tuple(skin.T)

        self.vs = vs

        class Ctx:
            pass
        ctx = Ctx()
        ctx.I = skin + i0
        ctx.P = (ctx.I + 0.5) * vs
        ctx.open = openn[t]
        ctx.N = np.zeros((len(skin), 3))
        for ax, s, m in sides:
            ctx.N[:, ax] += s * m[t]
        c_skin = col[t].copy()
        b_skin = own[t]
        for src, dst, test, skip in self.patterns:
            m = np.isin(c_skin, [keys.index(k) for k in src]) & ~np.isin(b_skin, [bi[b] for b in skip]) & test(ctx)
            c_skin[m] = keys.index(dst)
        col[t] = c_skin
        # every bone keeps its own cubes plus the hidden ones its shapes push inside the neighbours (joints stay closed)
        inner = solid & (openn == 0)
        grids = {}
        for b, L in layers.items():
            mine = own == bi[b]
            g = np.where(mine, col, np.where(inner, L, -1))
            if (g >= 0).any():
                grids[b] = g
        self.vs, self.i0, self.skin_points = vs, i0, ctx.P
        self.skin_normals = ctx.N
        self.report.update(cube=vs, cubes=int(solid.sum()), surface_cubes=len(skin), loose=self._loose(solid, i0, vs))
        return grids, keys

    @staticmethod
    def _loose(solid, i0, vs):
        """Groups of cubes not touching the biggest group (faces, edges and corners count as touching)."""
        pts = np.argwhere(solid)
        idx = {tuple(p): k for k, p in enumerate(pts)}
        lab = np.full(len(pts), -1)
        nb = [(x, y, z) for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if (x, y, z) > (0, 0, 0)]
        nb += [(-x, -y, -z) for x, y, z in nb]
        groups = []
        for k in range(len(pts)):
            if lab[k] >= 0:
                continue
            stack, members = [k], []
            lab[k] = len(groups)
            while stack:
                a = stack.pop()
                members.append(a)
                x, y, z = pts[a]
                for d in nb:
                    j = idx.get((x + d[0], y + d[1], z + d[2]))
                    if j is not None and lab[j] < 0:
                        lab[j] = len(groups)
                        stack.append(j)
            groups.append(members)
        groups.sort(key=len, reverse=True)
        return [(len(g), tuple(round(float(v), 1) for v in (pts[g].mean(0) + i0 + 0.5) * vs)) for g in groups[1:]]

    def quads(self, grids):
        """Cubes -> merged rectangles. Returns colour index -> list of (4 corners, 4 uvs, bone)."""
        out = {}
        for b, g in grids.items():
            occ = np.argwhere(g >= 0)
            a, z = occ.min(0) - 1, occ.max(0) + 2
            a = np.maximum(a, 0)
            g = g[tuple(slice(x, y) for x, y in zip(a, z))]
            off = a + self.i0
            for ax in range(3):
                ua, va = [(1, 2), (0, 2), (0, 1)][ax]
                for s in (-1, 1):
                    near = np.roll(g, -s, ax)
                    edge = [slice(None)] * 3
                    edge[ax] = -1 if s > 0 else 0
                    near[tuple(edge)] = -1
                    face = np.where((g >= 0) & (near < 0), g, -1)
                    for k in range(g.shape[ax]):
                        sheet = face.take(k, ax)
                        if (sheet < 0).all():
                            continue
                        self._greedy(sheet.copy(), out, b, ax, s, ua, va, k, off)
        return out

    def _greedy(self, m, out, bone, ax, s, ua, va, k, off):
        W, H = m.shape
        # image right runs to the viewer's right and image up is +Z (or the back, on top), so every stud is lit alike
        flip = (ax == 0 and s < 0) or (ax == 1 and s > 0) or (ax == 2 and s < 0)
        for v in range(H):
            u = 0
            while u < W:
                c = m[u, v]
                if c < 0:
                    u += 1
                    continue
                w = 1
                while u + w < W and m[u + w, v] == c:
                    w += 1
                h = 1
                while v + h < H and (m[u:u + w, v + h] == c).all():
                    h += 1
                m[u:u + w, v:v + h] = -1
                pts, uvs = [], []
                for du, dv in ((0, 0), (w, 0), (w, h), (0, h)):
                    p = [0, 0, 0]
                    p[ax] = (k + off[ax] + (1 if s > 0 else 0)) * self.vs
                    p[ua] = (u + du + off[ua]) * self.vs
                    p[va] = (v + dv + off[va]) * self.vs
                    pts.append(p)
                    uu = (u + off[ua]) % 4 + du
                    uvs.append(((-uu if flip else uu) / 4.0, ((v + off[va]) % 4 + dv) / 4.0))
                if (ax == 1) == (s > 0):              # outward winding
                    pts, uvs = pts[::-1], uvs[::-1]
                out.setdefault(int(c), []).append((pts, uvs, bone))
                u += w

    # ---------- Blender objects ----------
    def finalize(self):
        grids, keys = self.voxelize()
        faces = self.quads(grids)
        main = max(faces, key=lambda c: (keys[c] not in self.glow, len(faces[c])))
        used = {f[2] for fs in faces.values() for f in fs}
        e = 0.01
        self.report['anchored'] = [b for b in self.order if b not in used and b != 'Root']
        for b in self.report['anchored']:              # Roblox drops bones without vertices: give them a tiny triangle pair
            h = self.bones[b][0]
            p = [(h.x - e, h.y, h.z), (h.x + e, h.y, h.z), (h.x, h.y + e, h.z), (h.x, h.y, h.z + e)]
            uv = [(0.9, 0.9)] * 4
            faces[main].append((p, uv, b))
        arm = bpy.data.armatures.new(self.name + '_Rig')
        rig = bpy.data.objects.new(self.name, arm)
        bpy.context.scene.collection.objects.link(rig)
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode='EDIT')
        eb = {}
        for n in self.order:
            h, t, parent = self.bones[n]
            eb[n] = arm.edit_bones.new(n)
            eb[n].head, eb[n].tail = h, t
            if parent:
                eb[n].parent = eb[parent]
        bpy.ops.object.mode_set(mode='OBJECT')
        objs, tris = [], {}
        for c, fs in sorted(faces.items()):
            cap = MAX_TRIS // 2
            for part in range(0, len(fs), cap):
                name = '%s_%s' % (self.name, keys[c]) + ('__%d' % (part // cap + 1) if len(fs) > cap else '')
                objs.append(self._mesh(name, fs[part:part + cap], keys[c], rig))
                tris[name] = 2 * len(fs[part:part + cap])
        self.report.update(tris=sum(tris.values()), tris_by_mesh=tris, bones=len(self.order))
        return rig, objs

    def _mesh(self, name, fs, key, rig):
        me = bpy.data.meshes.new(name)
        verts = np.array([p for f in fs for p in f[0]], np.float32)
        me.from_pydata(verts.tolist(), [], [(i, i + 1, i + 2, i + 3) for i in range(0, len(verts), 4)])
        uvl = me.uv_layers.new(name='UVMap')
        uvl.data.foreach_set('uv', np.array([u for f in fs for u in f[1]], np.float32).ravel())
        me.materials.append(self.material(key))
        me.update()
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        ids = {}
        for i, f in enumerate(fs):
            ids.setdefault(f[2], []).extend(range(i * 4, i * 4 + 4))
        for b in self.order:
            vg = ob.vertex_groups.new(name=b)
            if b in ids:
                vg.add(ids[b], 1.0, 'REPLACE')
        ob.parent = rig
        ob.modifiers.new('Armature', 'ARMATURE').object = rig
        return ob

    def material(self, key, export=False):
        name = '%s_%s%s' % (self.name, key, '_x' if export else '')
        mat = bpy.data.materials.get(name)
        if mat:
            return mat
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        nt = mat.node_tree
        bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
        tex = nt.nodes.new('ShaderNodeTexImage')
        tex.image = bpy.data.images.load(STUD_PNG, check_existing=True)
        bsdf.inputs['Roughness'].default_value = 0.6
        if export:                                     # plain image -> Base Color: what the FBX exporter understands
            nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
            return mat
        mat.use_backface_culling = True
        rgb = [(x / 255 / 12.92 if x / 255 <= 0.04045 else ((x / 255 + 0.055) / 1.055) ** 2.4) for x in self.palette[key]]
        mix = nt.nodes.new('ShaderNodeVectorMath')
        mix.operation = 'MULTIPLY'
        mix.inputs[1].default_value = rgb
        nt.links.new(tex.outputs['Color'], mix.inputs[0])
        nt.links.new(mix.outputs[0], bsdf.inputs['Base Color'])
        if key in self.glow:
            nt.links.new(mix.outputs[0], bsdf.inputs['Emission Color'])
            bsdf.inputs['Emission Strength'].default_value = 1.1
        return mat

    def export(self, rig, objs, path):
        for o in bpy.context.selected_objects:
            o.select_set(False)
        for ob in objs:
            key = ob.name[len(self.name) + 1:].split('__')[0]
            ob.data.materials[0] = self.material(key, export=True)
        for o in [rig] + objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = rig
        bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_scale_options='FBX_SCALE_UNITS',
                                 axis_forward='Z', axis_up='Y', object_types={'MESH', 'ARMATURE'}, mesh_smooth_type='FACE',
                                 use_mesh_modifiers=False, add_leaf_bones=False, bake_anim=False, path_mode='COPY',
                                 embed_textures=True)
        for ob in objs:
            key = ob.name[len(self.name) + 1:].split('__')[0]
            ob.data.materials[0] = self.material(key)


# ---------- review renders ----------
VIEWS = {'front': (0, -1, 0.12), 'side': (1, 0, 0.1), 'three_quarter': (0.75, -0.8, 0.3), 'back': (-0.6, 0.9, 0.35),
         'top': (0, -0.02, 1), 'hero': (0.6, -0.85, 0.1)}


def review_scene(dark=False):
    sc = bpy.context.scene
    for eng in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
        try:
            sc.render.engine = eng
            break
        except TypeError:
            pass
    sc.view_settings.view_transform = 'Standard'
    sc.world = sc.world or bpy.data.worlds.new('World')
    sc.world.use_nodes = True
    bg = next(n for n in sc.world.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs[0].default_value = (0.02, 0.025, 0.05, 1) if dark else (0.42, 0.55, 0.78, 1)
    bg.inputs[1].default_value = 0.9 if dark else 0.55
    for nm, en, rot in (('Key', 1.6 if dark else 3.4, (48, -10, 35)), ('Fill', 0.5 if dark else 0.8, (60, 0, -70)),
                        ('Rim', 1.4 if dark else 0.8, (-55, 0, 20))):
        li = bpy.data.lights.new(nm, 'SUN')
        li.energy, li.angle = en, math.radians(6)
        o = bpy.data.objects.new(nm, li)
        o.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(o)
    me = bpy.data.meshes.new('Floor')
    me.from_pydata([(-900, -900, 0), (900, -900, 0), (900, 900, 0), (-900, 900, 0)], [], [(0, 1, 2, 3)])
    mat = bpy.data.materials.new('Floor')
    mat.use_nodes = True
    b = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = (0.02, 0.022, 0.035, 1) if dark else (0.11, 0.13, 0.18, 1)
    b.inputs['Roughness'].default_value = 0.9
    me.materials.append(mat)
    sc.collection.objects.link(bpy.data.objects.new('Floor', me))


def bounds(objs):
    c = np.array([tuple(o.matrix_world @ V(p)) for o in objs for p in o.bound_box])
    return c.min(0), c.max(0)


def shoot(objs, path, view='three_quarter', res=(960, 720), focus=None, grow=1.0):
    """Renders objs so that their whole box fits the picture (grow > 1 leaves room), or focus=(centre, radius)."""
    sc = bpy.context.scene
    if focus:
        lo, hi = np.array(focus[0]) - focus[1] * 0.6, np.array(focus[0]) + focus[1] * 0.6
    else:
        lo, hi = bounds(objs)
    c = V((lo + hi) / 2)
    cam = bpy.data.objects.get('RevCam')
    if not cam:
        cam = bpy.data.objects.new('RevCam', bpy.data.cameras.new('RevCam'))
        sc.collection.objects.link(cam)
        cam.data.lens, cam.data.clip_end = 55, 5000
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = res
    d = V(VIEWS[view]).normalized()
    q = (-d).to_track_quat('-Z', 'Y')
    right, up = q @ V((1, 0, 0)), q @ V((0, 1, 0))
    tx = 36 / 2 / cam.data.lens * 0.93
    ty = tx * res[1] / res[0]
    dist = 0
    for i in range(8):
        p = V([(hi if i >> a & 1 else lo)[a] for a in range(3)]) - c
        p *= grow
        dist = max(dist, p.dot(d) + abs(p.dot(right)) / tx, p.dot(d) + abs(p.dot(up)) / ty)
    cam.location = c + d * dist
    cam.rotation_euler = q.to_euler()
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path


def read_png(p):
    im = bpy.data.images.load(p)
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)


def write_png(a, p):
    h, w = a.shape[:2]
    im = bpy.data.images.new('tmp', w, h, alpha=False)
    im.pixels.foreach_set(a.astype(np.float32).ravel())
    im.filepath_raw, im.file_format = p, 'PNG'
    im.save()
    bpy.data.images.remove(im)
    return p


def sheet(paths, out, cols=3):
    ims = [read_png(p) for p in paths]
    h, w = ims[0].shape[:2]
    rows = -(-len(ims) // cols)
    a = np.ones((rows * h, min(cols, len(ims)) * w, 4), np.float32) * [0.1, 0.1, 0.12, 1]
    for k, im in enumerate(ims):
        y = (rows - 1 - k // cols) * h
        a[y:y + h, k % cols * w:(k % cols + 1) * w] = im
    return write_png(a, out)
