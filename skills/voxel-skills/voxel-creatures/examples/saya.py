"""Saya: the sheath of katana.py, same curve and same height, so both line up when the blade is inside."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from katana import GUARD, TIP, curve, strip


def build(Model):
    m = Model('Saya', {
        'lacquer': (112, 22, 26), 'dark': (66, 26, 32), 'light': (176, 42, 32), 'brass': (222, 134, 46), 'brassdark': (150, 78, 34),
        'cord': (238, 150, 70), 'lava': (255, 92, 20)}, glow=['lava'])
    m.bone('Saya', (0, 0, GUARD), (0, 0, GUARD + 2))
    z0 = GUARD + 0.22
    m.plate(strip(-0.23, 0.24, z0, TIP + 0.1), 0.24, 'lacquer', 'Saya')
    m.plate(strip(-0.17, 0.18, z0, TIP + 0.14), 0.32, 'lacquer', 'Saya')
    m.plate(strip(-0.15, 0.16, z0 - 0.05, z0 + 0.5), 0.2, 'dark', 'Saya', kind='cut')      # the mouth
    for z, h, col in ((z0 + 0.09, 0.18, 'brass'), (z0 + 1.0, 0.12, 'brassdark'), (TIP - 0.02, 0.34, 'brass')):
        m.plate(strip(-0.26, 0.27, z - h / 2, z + h / 2, n=3), 0.36, col, 'Saya')
    m.plate(strip(-0.15, 0.16, z0 - 0.05, z0 + 0.3), 0.2, 'dark', 'Saya', kind='cut')
    for i in range(3):                                                        # cord wound around it
        z = z0 + 0.5 + i * 0.13
        m.plate(strip(-0.28, 0.29, z, z + 0.08, n=2), 0.4, 'cord', 'Saya', minq='normal')
    for y in (-0.165, 0.165):                                                 # a flame running down each side
        for i in range(12):
            z = z0 + 1.35 + i * 0.27
            c = curve(z) + (0.07 if i % 2 else -0.07)
            m.tube([(c, y, z), (curve(z + 0.27) + (-0.07 if i % 2 else 0.07), y, z + 0.27)], (0.04, 0.04), 'lava', 'Saya', minq='normal')
    m.blotches('lacquer', 'dark', size=0.5, amount=0.2)
    m.edges('lacquer', 'light', amount=0.4)
    m.underside('brass', 'brassdark')
    m.effect_point('Core', (0, 0, z0), (0, 0, -1), 'Saya')
    return m
