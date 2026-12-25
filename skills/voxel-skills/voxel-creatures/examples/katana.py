"""Katana: a lava katana for first person. Thin curved blade, glowing edge, sun guard. Its sheath is saya.py."""
import math

GUARD, TIP = 1.5, 6.6                         # heights of the guard and of the point of the blade


def curve(z):
    """How far the blade leans back (to -X) at this height: the edge is on the outside, +X."""
    t = max(0, (z - GUARD) / (TIP - GUARD))
    return -0.6 * t ** 1.8


def strip(a, b, z0, z1, n=14, end=None):
    """Outline of a ribbon that follows the curve, from a to b across the blade."""
    zs = [z0 + (z1 - z0) * i / n for i in range(n + 1)]
    left = [(curve(z) + a, 0, z) for z in zs]
    right = [(curve(z) + b, 0, z) for z in zs]
    return left + ([end] if end else []) + right[::-1]


def build(Model):
    m = Model('Katana', {
        'obsidian': (74, 52, 56), 'dark': (54, 36, 42), 'red': (188, 40, 24), 'wrap': (128, 24, 26), 'skin': (238, 150, 70),
        'brass': (222, 134, 46), 'brassdark': (150, 78, 34), 'lava': (255, 92, 20), 'hot': (255, 190, 62)}, glow=['lava', 'hot'])
    m.bone('Sword', (0, 0, 0), (0, 0, 2))
    c = curve(TIP - 0.5)
    m.plate([(c - 0.16, 0, TIP - 0.5), (c + 0.21, 0, TIP - 0.5), (curve(TIP) - 0.06, 0, TIP)], 0.13, 'lava', 'Sword')      # the point, all lava
    # blade: red spine, obsidian body, lava edge, white-hot line where they meet
    m.plate(strip(-0.14, 0.17, GUARD, TIP - 0.5), 0.13, 'obsidian', 'Sword')
    m.plate(strip(-0.16, -0.08, GUARD, TIP - 0.5), 0.17, 'red', 'Sword')
    m.plate(strip(0.06, 0.21, GUARD + 0.2, TIP - 0.5), 0.14, 'lava', 'Sword')
    m.plate(strip(0.03, 0.07, GUARD + 0.2, TIP - 0.5), 0.17, 'hot', 'Sword')
    for i in range(9):                                                        # flames licking in from the edge
        z = 1.95 + i * 0.46
        c = curve(z)
        m.plate([(c + 0.08, 0, z - 0.12), (c - 0.04, 0, z + 0.16), (c + 0.08, 0, z + 0.1)], 0.16, 'lava', 'Sword', minq='high')
    # collar and sun guard
    m.box((0, 0, GUARD + 0.1), (0.42, 0.22, 0.24), 'brass', 'Sword', round=0.04)
    disc = [(0.36 * math.cos(a), 0.36 * math.sin(a), GUARD) for a in (i * math.pi / 12 for i in range(24))]
    m.plate(disc, 0.13, 'brassdark', 'Sword')
    for i in range(8):
        a = i * math.pi / 4
        r = 0.56 if i % 2 == 0 else 0.48
        m.plate([(0.3 * math.cos(a - .3), 0.3 * math.sin(a - .3), GUARD), (r * math.cos(a + .12), r * math.sin(a + .12), GUARD),
                 (0.3 * math.cos(a + .3), 0.3 * math.sin(a + .3), GUARD)], 0.13, 'brass', 'Sword')
    m.tube([(0.24 * math.cos(a), 0.24 * math.sin(a), GUARD + 0.06) for a in (i * math.pi / 8 for i in range(17))], (0.045, 0.045), 'lava', 'Sword', minq='normal')
    # handle: pale skin under crossed wrap, so diamonds show
    m.tube([(0, 0, 0.1), (0, 0, GUARD - 0.05)], (0.15, 0.15), 'skin', 'Sword')
    for s in (-1, 1):
        for turn in range(2):
            pts = [(0.15 * math.cos(s * a + turn * math.pi), 0.15 * math.sin(s * a + turn * math.pi), 0.12 + 1.3 * a / (5 * math.pi))
                   for a in (k * math.pi / 8 for k in range(41))]
            m.tube(pts, (0.062, 0.062), 'wrap', 'Sword')
    m.box((0, 0, 0.07), (0.4, 0.36, 0.2), 'brass', 'Sword', round=0.06)
    m.ell((0, 0, 0.0), (0.1, 0.1, 0.07), 'lava', 'Sword')
    m.box((0, 0, GUARD - 0.1), (0.38, 0.34, 0.12), 'brass', 'Sword', round=0.04)
    m.veins('obsidian', 'lava', size=0.34, width=0.1, seed=3, minq='high')
    m.blotches('obsidian', 'dark', size=0.2, amount=0.3)
    m.underside('brass', 'brassdark')
    m.effect_point('Core', (curve(3.6), 0, 3.6), (0, 0, 1), 'Sword')
    return m
