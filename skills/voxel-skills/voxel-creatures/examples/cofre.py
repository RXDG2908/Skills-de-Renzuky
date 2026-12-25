"""Cofre: a royal treasure chest. Object example: few solid masses, one moving part (Lid), no head or legs."""
import math

ANIM = {'closed': {'Lid': (-38, 0, 0)}}          # modelled open; this turns it shut until the attribute Open is true


def build(Model):
    m = Model('Cofre', {
        'main': (138, 78, 40), 'dark': (96, 52, 30), 'light': (178, 110, 58), 'gold': (244, 184, 48), 'golddark': (190, 124, 30),
        'gem': (255, 70, 110), 'coin': (255, 222, 96)}, glow=['gem', 'coin'])
    m.bone('Base', (0, 0, 0), (0, 0, 2))
    m.bone('Lid', (0, 1.9, 3), (0, -1.9, 3.4), 'Base')                        # the hinge is at the back edge
    open_ = math.radians(38)

    def lid(y, z):
        """Point of the closed lid, turned open around the hinge."""
        y, z = y - 1.9, z - 3
        return 1.9 + y * math.cos(open_) + z * math.sin(open_), 3 - y * math.sin(open_) + z * math.cos(open_)

    m.box((0, 0, 1.55), (6, 4, 2.9), 'main', 'Base', round=0.15)
    m.box((0, 0, 2.7), (5.2, 3.2, 1.2), 'dark', 'Base', kind='cut')
    m.ell((0, 0, 2.3), (2.5, 1.5, 0.85), 'coin', 'Base')
    m.ell((1.2, -0.5, 2.9), 0.4, 'gem', 'Base')
    for i in range(9):                                                        # the arched lid, slab by slab
        a = math.pi * (i + 0.5) / 9
        y, z = lid(2 * math.cos(a), 3 + 1.5 * math.sin(a))
        m.box((0, y, z), (6, 0.85, 0.5), 'main', 'Lid', rot=(math.degrees(math.atan2(1.5 * math.cos(a), -2 * math.sin(a))) - 38 + 180, 0, 0))
        for x in (-2.75, 2.75):
            m.box((x, y, z), (0.6, 0.95, 0.75), 'gold', 'Lid', rot=(math.degrees(math.atan2(1.5 * math.cos(a), -2 * math.sin(a))) - 38 + 180, 0, 0))
    for x in (-2.8, 2.8):
        m.plate([(x, *lid(2, 3)), (x, *lid(1.4, 4.1)), (x, *lid(0, 4.5)), (x, *lid(-1.4, 4.1)), (x, *lid(-2, 3))], 0.4, 'dark', 'Lid')
        for y in (-1.85, 1.85):
            m.box((x, y, 1.5), (0.7, 0.6, 3), 'gold', 'Base')
            m.box((x, y, 0.25), (0.95, 0.85, 0.5), 'golddark', 'Base')
    m.box((0, -2, 0.3), (6, 0.35, 0.5), 'gold', 'Base')
    m.box((0, -2.05, 2.2), (1.3, 0.5, 1.3), 'gold', 'Base', round=0.2)
    m.box((0, -2.3, 2.2), (0.6, 0.35, 0.6), 'gem', 'Base')
    m.stripes('main', 'dark', axis=2, period=0.75, width=0.2, wobble=0, minq='normal')
    m.blotches('main', 'light', size=0.9, amount=0.22)
    m.underside('gold', 'golddark')
    m.effect_point('Core', (0, 0, 3.2), (0, 0, 1), 'Base')
    return m
