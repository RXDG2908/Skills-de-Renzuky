"""Glaciar: an ice dragon boss with a crystal crown. Epic example: wings, open jaw, crystals, glowing veins."""


def crystal(m, base, direction, length, r, bone, mirror=False, minq=None):
    """A thick ice shard: pale body, glowing tip."""
    import mathutils
    b, d = mathutils.Vector(base), mathutils.Vector(direction).normalized()
    m.tube([b, b + d * length * 0.65, b + d * length], [r, r * 0.6, 0], 'ice', bone, mirror=mirror, minq=minq)
    m.tube([b + d * length * 0.72, b + d * length], [r * 0.5, 0], 'glow', bone, mirror=mirror, minq=minq)


def build(Model):
    m = Model('Glaciar', {
        'main': (44, 104, 176), 'dark': (30, 66, 128), 'light': (84, 156, 216), 'belly': (190, 222, 238),
        'ice': (150, 214, 246), 'glow': (110, 244, 255), 'membrane': (72, 92, 190), 'claw': (226, 240, 248),
        'mouth': (52, 40, 92)}, glow=['glow'])

    # skeleton
    m.bone('Hips', (0, 6, 8), (0, 3, 8.2))
    m.bone('Chest', (0, 1.5, 8.2), (0, -4, 9), 'Hips')
    m.bone('Neck1', (0, -5, 10), (0, -7.6, 12.6), 'Chest')
    m.bone('Neck2', (0, -7.6, 12.6), (0, -8.8, 16), 'Neck1')
    m.bone('Head', (0, -8.8, 16.4), (0, -14.5, 16.6), 'Neck2')
    m.bone('Jaw', (0, -9.8, 15.2), (0, -14, 13.6), 'Head')
    m.bone('ArmUpper_L', (3.1, -3.8, 8.2), (4.4, -3.2, 4.4), 'Chest', mirror=True)
    m.bone('ArmLower_L', (4.4, -3.2, 4.4), (4.2, -4.6, 1), 'ArmUpper_L', mirror=True)
    m.bone('Thigh_L', (2.8, 6, 8), (4.2, 4.8, 4.6), 'Hips', mirror=True)
    m.bone('Shin_L', (4.2, 4.8, 4.6), (4, 6.2, 1), 'Thigh_L', mirror=True)
    m.bone('Wing1_L', (2.2, -1.6, 11), (7, 0.6, 18), 'Chest', mirror=True)
    m.bone('Wing2_L', (7, 0.6, 18), (12.5, -0.6, 21.5), 'Wing1_L', mirror=True)
    m.bone('Wing3_L', (12.5, -0.6, 21.5), (18, 4, 17), 'Wing2_L', mirror=True)
    tail = [(0, 7.5, 7.6), (0, 11, 5.8), (0, 14.2, 4), (0, 17.2, 3.2), (0, 20, 3.8)]
    for i in range(4):
        m.bone('Tail%d' % (i + 1), tail[i], tail[i + 1], 'Tail%d' % i if i else 'Hips')

    # wings first, so the body covers their roots
    fingers = [(19.5, 3.4, 18.6), (17.6, 6.4, 13), (12.6, 8, 8.6)]
    sh, el, wr, root = (2, -1.4, 11), (7, 0.6, 18), (12.5, -0.6, 21.5), (2.2, 5.4, 9)
    m.plate([el, root, sh], 0.3, 'membrane', 'Wing1_L', mirror=True)
    m.plate([el, (9.6, 4.6, 11.4), (6.4, 6, 8.8), root], 0.3, 'membrane', 'Wing1_L', mirror=True)
    m.plate([el, wr, fingers[2], (9.6, 4.6, 11.4)], 0.3, 'membrane', 'Wing2_L', mirror=True)
    m.plate([wr, fingers[1], (14.2, 5.6, 12.6), fingers[2]], 0.3, 'membrane', 'Wing3_L', mirror=True)
    m.plate([wr, fingers[0], (17.4, 4, 16.6), fingers[1]], 0.3, 'membrane', 'Wing3_L', mirror=True)
    m.tube([sh, el], [1.15, 0.8], 'main', 'Wing1_L', mirror=True)
    m.tube([el, wr], [0.85, 0.6], 'main', 'Wing2_L', mirror=True)
    for f in fingers:
        m.tube([wr, f], [0.5, 0.2], 'dark', 'Wing3_L', mirror=True)
    crystal(m, wr, (0.2, -0.5, 1), 3, 0.6, 'Wing2_L', mirror=True)
    crystal(m, el, (-0.1, 0.2, 1), 2.2, 0.6, 'Wing1_L', mirror=True)

    # tail with an ice mace
    m.tube(tail, [2.5, 1.9, 1.4, 1.05, 0.8], 'main', ['Tail1', 'Tail2', 'Tail3', 'Tail4'])
    for d in ((0, 1, 0.2), (0.9, 0.5, 0.3), (-0.9, 0.5, 0.3), (0, 0.4, 1), (0, 0.5, -0.8)):
        crystal(m, (0, 19.8, 3.9), d, 3.2, 0.85, 'Tail4')

    # torso: three masses
    m.ell((0, 5.2, 7.9), (3.2, 3.8, 3.2), 'main', 'Hips')
    m.ell((0, 1, 7.7), (3, 4.4, 3), 'main', 'Hips')
    m.ell((0, -2.8, 8.6), (3.7, 4.2, 3.9), 'main', 'Chest')

    # neck and head
    m.tube([(0, -4.6, 9.8), (0, -7.6, 12.8), (0, -8.8, 16)], [2.8, 2.1, 1.7], 'main', ['Neck1', 'Neck2'])
    m.box((0, -10, 17), (4, 4.2, 3), 'main', 'Head', round=0.9)
    m.box((0, -13, 16.5), (2.9, 4, 1.8), 'main', 'Head', round=0.5)
    m.box((0, -14.4, 17.3), (2.1, 1.1, 0.6), 'light', 'Head', round=0.2)
    m.box((0, -11.8, 15.4), (2.4, 4.6, 0.6), 'mouth', 'Head')
    m.box((0, -12, 14.15), (2.7, 5, 1), 'dark', 'Jaw', rot=(17, 0, 0), round=0.3)
    m.box((0, -11.8, 14.7), (1.9, 4.2, 0.5), 'mouth', 'Jaw', rot=(17, 0, 0))
    for i, y in enumerate((-14.5, -13.5, -12.5, -11.5)):
        s = 1.15 - 0.15 * i
        m.tube([(1.1, y, 15.7), (1.1, y, 15.7 - s)], [0.28, 0], 'claw', 'Head', mirror=True,
               minq='low' if i == 0 else 'medium')
        m.tube([(0.95, y + 0.4, 13.8 + 0.3 * i), (0.95, y + 0.4, 14.5 + 0.3 * i)], [0.25, 0], 'claw', 'Jaw', mirror=True,
               minq='high' if i else 'medium')
    # eyes: glowing slits under heavy brows that drop towards the nose
    m.box((1.75, -11.6, 18.1), (1.3, 2.7, 0.65), 'dark', 'Head', rot=(16, 0, 8), mirror=True)
    m.box((1.75, -11.6, 17.35), (0.9, 1.3, 0.75), 'glow', 'Head', rot=(0, 0, 12), mirror=True)
    m.tube([(0.65, -14.95, 17.15), (0.65, -14.75, 17.15)], [0.2, 0.2], 'dark', 'Head', mirror=True, minq='high')
    # crystal crown
    crystal(m, (0, -9.6, 18), (0, 0.35, 1), 4.4, 0.85, 'Head')
    crystal(m, (1.2, -9.2, 18), (0.5, 0.6, 1), 4.2, 0.75, 'Head', mirror=True)
    crystal(m, (1.8, -8.8, 17.4), (1, 1, 0.55), 3.6, 0.7, 'Head', mirror=True)
    crystal(m, (1.8, -9.2, 16), (1, 0.8, -0.1), 2.2, 0.5, 'Head', mirror=True, minq='medium')

    # legs, feet, claws
    for up, lo, hip, knee, ankle, toe in (('ArmUpper_L', 'ArmLower_L', (3, -3.6, 8), (4.5, -3, 4.5), (4.2, -4.3, 1.3), -5.2),
                                          ('Thigh_L', 'Shin_L', (2.7, 5.8, 7.8), (4.3, 4.6, 4.6), (4, 6, 1.3), 5)):
        m.tube([hip, knee], [2.1, 1.35], 'main', up, mirror=True)
        m.tube([knee, ankle], [1.35, 1], 'main', lo, mirror=True)
        m.box((ankle[0], toe, 0.7), (2.8, 3, 1.4), 'dark', lo, round=0.4, mirror=True)
        for x in (-0.95, 0, 0.95) if m.q not in ('low', 'normal') else (0,):
            m.tube([(ankle[0] + x, toe - 1.2, 0.65), (ankle[0] + x, toe - 2.6, 0.3)], [0.42, 0], 'claw', lo, mirror=True)
        crystal(m, (knee[0] + 0.6, knee[1], knee[2] + 0.4), (0.8, 0.5, 0.7), 1.9, 0.55, up, mirror=True)

    # crystals along the spine, biggest over the shoulders
    for y, z, s, b in ((-7.6, 14.3, 2, 'Neck2'), (-5.6, 12, 2.7, 'Neck1'), (-3, 11.9, 3.9, 'Chest'), (0, 10.4, 3.3, 'Hips'),
                       (3, 10.3, 3, 'Hips'), (6, 10.3, 2.6, 'Hips'), (9.2, 8.4, 2.1, 'Tail1'), (12.4, 6.1, 1.7, 'Tail2'),
                       (15.6, 4.5, 1.4, 'Tail3')):
        crystal(m, (0, y, z), (0, 0.55, 1), s, 0.28 * s, b)
    crystal(m, (2, -2, 11.3), (0.6, 0.5, 1), 2.6, 0.7, 'Chest', mirror=True, minq='medium')

    # painted surface
    m.pattern('main', 'belly', lambda c: (c.N[:, 2] <= 0) & (abs(c.P[:, 0]) < 1.9 - 0.12 * (c.P[:, 2] - 7).clip(0)) & (c.P[:, 2] > 4.2) & (c.P[:, 2] < 14)
              & (c.P[:, 1] > -8.6) & (c.P[:, 1] < 9) & ((c.N[:, 2] < 0) | (c.N[:, 1] < 0)))
    m.stripes('belly', 'ice', axis=1, period=1.5, width=0.3, wobble=0, minq='medium')
    m.blotches('main', 'dark', size=2.2, amount=0.3)
    m.gradient('membrane', 'light', 2, 12, 3, minq='medium')
    m.gradient('main', 'light', 2, 12, 25)
    m.edges(['main', 'dark'], 'light', 0.6, skip='Head')
    m.veins(['main', 'dark', 'light'], 'glow', size=4.5, width=0.28, seed=11, skip=['Head', 'Jaw', 'Wing1_L', 'Wing1_R', 'Wing2_L', 'Wing2_R'])

    m.effect_point('Mouth', (0, -14.2, 15), (0, -1, -0.15), 'Head')
    m.effect_point('Core', (0, -2.8, 8.6), (0, 0, 1), 'Chest')
    m.effect_point('Tail', (0, 20.6, 4.2), (0, 1, 0), 'Tail4')
    m.effect_point('Wing_L', (12.5, -0.6, 22), (0, 0, 1), 'Wing2_L')
    m.effect_point('Wing_R', (-12.5, -0.6, 22), (0, 0, 1), 'Wing2_R')
    return m
