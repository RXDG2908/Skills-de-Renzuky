"""Draws textures/studs.png: the 4x4 stud sheet, 512 px, seamless. Run: blender -b -P make_texture.py

Proportions measured on the user's reference: each stud fills 58% of its cell, rounded corners, a soft grey "L" of
shade (about 0.55) inside the left and bottom sides, a faint line on the top and right sides, pure white elsewhere.
"""
import os
import sys
import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import voxkit as vk

N = 128
x, y = np.meshgrid((np.arange(N) + 0.5) / N - 0.5, (np.arange(N) + 0.5) / N - 0.5)   # y up, like Blender images
HALF, R = 0.29, 0.085


def rounded(px, py, half, r):
    qx, qy = np.abs(px) - half + r, np.abs(py) - half + r
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


d = rounded(x, y, HALF, R)
img = np.ones((N, N))
img -= 0.07 * np.exp(-(d / 0.012) ** 2)                                  # faint outline
cx, cy = -HALF + 0.052, -HALF + 0.052                                    # centre line of the L
left = np.hypot(x - cx, np.maximum(np.maximum(cy - y, y - 0.20), 0))
bottom = np.hypot(y - cy, np.maximum(np.maximum(cx - x, x - 0.20), 0))
shade = np.clip((0.072 - np.minimum(left, bottom)) / 0.045, 0, 1)
shade = shade * shade * (3 - 2 * shade) * (d < 0.004)
img -= 0.45 * shade
img = np.tile(np.clip(img, 0, 1), (4, 4))
rgba = np.dstack([img, img, img, np.ones_like(img)])
print('wrote', vk.write_png(rgba, vk.STUD_PNG), 'mean', img.mean().round(3))
