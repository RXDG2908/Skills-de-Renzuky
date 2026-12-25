"""Espada: a molten greatsword. Weapon example: stands on its pommel, one bone, no head or legs."""


def build(Model):
    m = Model('Espada', {
        'steel': (96, 104, 128), 'light': (168, 180, 206), 'dark': (62, 64, 84), 'gold': (236, 168, 52), 'golddark': (176, 108, 34),
        'grip': (116, 52, 40), 'lava': (255, 128, 28)}, glow=['lava'])
    m.bone('Sword', (0, 0, 0), (0, 0, 2))
    m.tube([(0, 0, 0.7), (0, 0, 2.5)], (0.26, 0.2), 'grip', 'Sword')
    m.ell((0, 0, 0.42), (0.42, 0.42, 0.42), 'gold', 'Sword')
    m.box((0, 0, 2.75), (1.1, 0.7, 0.6), 'gold', 'Sword', round=0.1)
    for x in (-1, 1):                                                         # swept guard
        m.tube([(0.4 * x, 0, 2.75), (1.2 * x, 0, 2.85), (1.8 * x, 0, 3.4)], (0.3, 0.24, 0.06), 'gold', 'Sword')
    m.plate([(-0.62, 0, 2.9), (0.62, 0, 2.9), (0.5, 0, 4.2), (0.78, 0, 5.2), (0.56, 0, 7.4), (0, 0, 8.9), (-0.56, 0, 7.4),
             (-0.78, 0, 5.2), (-0.5, 0, 4.2)], 0.24, 'light', 'Sword')
    m.plate([(-0.4, 0, 2.9), (0.4, 0, 2.9), (0.5, 0, 5.2), (0.32, 0, 7.2), (0, 0, 8.2), (-0.32, 0, 7.2), (-0.5, 0, 5.2)], 0.36, 'steel', 'Sword')
    m.plate([(-0.12, 0, 3.1), (0.12, 0, 3.1), (0.16, 0, 5.2), (0, 0, 7.3), (-0.16, 0, 5.2)], 0.46, 'lava', 'Sword')      # molten core
    for y in (-0.3, 0.3):
        m.ell((0, y, 2.75), (0.26, 0.2, 0.26), 'lava', 'Sword')
    m.stripes('grip', 'dark', axis=2, period=0.4, width=0.4, wobble=0, minq='normal')
    m.blotches('steel', 'dark', size=0.5, amount=0.25)
    m.underside('gold', 'golddark')
    m.effect_point('Core', (0, 0, 5), (0, 0, 1), 'Sword')
    return m
