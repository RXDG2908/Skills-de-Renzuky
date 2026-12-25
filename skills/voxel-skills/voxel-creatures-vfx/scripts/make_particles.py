"""Draws our own particle textures (pure maths, nothing borrowed). Only needed again to change a shape.

    blender -b --factory-startup -P make_particles.py -- [OUT_DIR]        default: ../textures

White with alpha, so Roblox tints them with the colours of the element. Each PNG is a 2x2 flipbook (4 variants, one
picked per particle), 1024 px, and sheet.png shows them all on a dark background.
"""
import math
import os
import struct
import sys
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
N = 512
y, x = np.mgrid[0:N, 0:N]
X, Y = (x + .5) / N * 2 - 1, 1 - (y + .5) / N * 2          # -1..1, Y up
R, A = np.hypot(X, Y), np.arctan2(Y, X)


def step(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def gauss(d, s):
    return np.exp(-(d / s) ** 2)


def noise(px, py, seed):
    """Smooth value noise, about 0..1, any input arrays."""
    rng = np.random.default_rng(seed)
    g = rng.random((64, 64))
    ix, iy = np.floor(px).astype(int), np.floor(py).astype(int)
    fx, fy = px - ix, py - iy
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    q = lambda i, j: g[(ix + i) % 64, (iy + j) % 64]
    return (q(0, 0) * (1 - fx) + q(1, 0) * fx) * (1 - fy) + (q(0, 1) * (1 - fx) + q(1, 1) * fx) * fy


def seg(px, py, a, b):
    """Distance to a segment and the position along it."""
    d = np.subtract(b, a)
    t = np.clip(((px - a[0]) * d[0] + (py - a[1]) * d[1]) / (d @ d), 0, 1)
    return np.hypot(px - a[0] - d[0] * t, py - a[1] - d[1] * t), t


def blade(i):
    """A crescent cut around the centre of the picture, so that spinning it slices around whatever is inside."""
    span, edge = (1.25, 1.0, 1.5, 0.8)[i], (0.90, 0.86, 0.92, 0.84)[i]
    u = np.abs(A) / span
    taper = np.clip(1 - u ** 2, 0, 1)
    width = (0.30, 0.22, 0.36, 0.26)[i] * taper ** 1.3 + 1e-4
    inner = (edge - R) / width                              # 0 at the sharp edge, 1 at the soft inside
    body = np.clip(1 - inner, 0, 1) ** 1.7 * step(-0.02, 0.0, edge - R)
    streak = 0.35 + 0.65 * noise(R * 46, A * 2.2 + 9, i)
    hot = gauss(edge - 0.012 - R, 0.013) * step(0, .25, taper)
    second = gauss(edge - 0.10 - 0.10 * taper - R, 0.007) * step(.35, .8, taper) * 0.6
    return np.where(u < 1, np.clip(body * streak * 0.85 + hot + second, 0, 1), 0)


def shard(i):
    """A faceted splinter, point up."""
    w, top, bot = (0.20, 0.26, 0.15, 0.22)[i], (0.92, 0.80, 0.95, 0.88)[i], (0.80, 0.62, 0.9, 0.5)[i]
    mid = (-0.2, 0.0, -0.35, 0.1)[i]
    half = np.where(Y > mid, w * np.clip((top - Y) / (top - mid), 0, 1), w * np.clip((Y + bot) / (mid + bot), 0, 1))
    ridge = 0.35 * half * (1 if i % 2 else -1)
    d = half - np.abs(X)
    face = np.where(X > ridge, 0.42, 0.78) + 0.12 * np.where(Y > mid, 1, -1)
    edge = gauss(d, 0.014) + 0.8 * gauss(X - ridge, 0.009)
    halo = 0.16 * gauss(np.maximum(-d, 0), 0.10) * step(1, .7, np.abs(Y))
    return np.clip(np.where(d > 0, face + edge, 0) * step(0, 0.008, d) + halo, 0, 1)


def wisp(i):
    """Curling strands of energy."""
    out = np.zeros_like(X)
    rng = np.random.default_rng(20 + i)
    for k in range(6):
        ph, am, fr, off = rng.random() * 6.28, 0.10 + 0.22 * rng.random(), 1.6 + 2.4 * rng.random(), (rng.random() - .5) * 0.5
        c = off * (1 - Y * Y) + am * np.sin(Y * fr + ph) * (1.1 - Y) * 0.6
        w = 0.010 + 0.03 * np.clip(1 - np.abs(Y + 0.2), 0, 1) ** 2 * (0.5 + rng.random())
        fade = step(-0.95, -0.4, Y) * step(0.95, 0.1 + 0.5 * rng.random(), Y)
        out += (gauss(X - c, w) * 0.8 + gauss(X - c, w * 5) * 0.16) * fade
    return np.clip(out, 0, 1) * step(1, .8, np.abs(X))


def ring(i):
    """A torn shock ring: hard front, rays trailing inwards."""
    e = 0.86 + 0.035 * (noise(np.cos(A) * 4 + 20, np.sin(A) * 4 + 20, 30 + i) - .5)
    rays = noise((A + math.pi) * 64 / (2 * math.pi), R * 2.5, 40 + i)
    tail = np.clip(1 - (e - R) / (0.16 + 0.34 * rays), 0, 1) ** 2.4 * step(-0.01, 0.005, e - R)
    return np.clip(gauss(e - 0.015 - R, 0.016) * (0.55 + 0.6 * rays) + tail * 0.55, 0, 1)


def flame(i):
    yy = (Y + 0.9) / 1.75
    wob = (noise(Y * 3 + 5, np.full_like(Y, i * 3.0 + 2), 50) - .5) * 0.5 * np.clip(yy, 0, 1)
    half = 0.46 * np.clip(yy, 0, 1) ** 0.45 * np.clip(1 - yy, 0, 1) ** 0.85 * 1.5
    d = half - np.abs(X - wob) - 0.16 * noise(X * 5 + 8, Y * 4 - i * 5 + 30, 51 + i) * np.clip(yy, 0, 1)
    core = step(0, 0.22, d)
    return np.clip(step(0, 0.05, d) * 0.45 + core * 0.6, 0, 1)


def bolt(i):
    rng = np.random.default_rng(60 + i)
    out = np.zeros_like(X)

    def run(p, ang, length, w, depth):
        nonlocal out
        for _ in range(7 if depth == 0 else 4):
            a = ang + rng.normal() * 0.6 - (p[0] * 1.4 if depth == 0 else 0)      # the trunk is pulled back to the middle
            q = (p[0] + math.cos(a) * length, p[1] + math.sin(a) * length)
            d, _t = seg(X, Y, p, q)
            out = np.maximum(out, np.clip(gauss(d, w) + 0.22 * gauss(d, w * 6), 0, 1))
            if depth == 0 and rng.random() < 0.6:
                run(q, a + rng.choice([-1, 1]) * 0.9, length * 0.6, w * 0.6, 1)
            p, w = q, w * 0.9
    run((rng.normal() * 0.1, 0.88), -math.pi / 2, 0.27, 0.020, 0)
    return out * step(1, .86, np.maximum(np.abs(X), np.abs(Y)))


def drop(i):
    s = (1.0, 0.75, 0.6, 0.85)[i]
    yy = (Y / s + 0.75) / 1.5
    half = 0.40 * s * np.sqrt(np.clip(yy * 4, 0, 1)) * np.clip(1 - yy, 0, 1) ** 0.9
    d = half - np.abs(X)
    shine = gauss(np.hypot((X + 0.10 * s) * 1.6, Y + 0.38 * s), 0.07 * s)
    return np.clip(step(0, 0.02, d) * (0.40 + 0.5 * gauss(d, 0.05)) + shine, 0, 1) * (yy > 0)


def leaf(i):
    b = (0.15, -0.2, 0.3, -0.05)[i]
    xx = X - b * (1 - Y * Y)
    half = (0.40, 0.30, 0.34, 0.46)[i] * np.clip(1 - np.abs(Y / 0.9) ** 1.7, 0, 1) * (1 - 0.3 * Y)
    d = half - np.abs(xx)
    vein = gauss(xx, 0.012) + 0.5 * gauss(((Y - np.abs(xx) * 0.9) * 5 + 20) % 1 - .5, 0.07)
    return np.clip(step(0, 0.02, d) * (0.80 - 0.45 * vein + 0.25 * gauss(d, 0.03)), 0, 1)


SHAPES = {f.__name__: f for f in (blade, shard, wisp, ring, flame, bolt, drop, leaf)}


def save(path, rgba):
    h, w = rgba.shape[:2]
    raw = b''.join(b'\0' + rgba[r].tobytes() for r in range(h))
    chunk = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
                + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


def main():
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    out = a[0] if a else os.path.join(os.path.dirname(HERE), 'textures')
    os.makedirs(out, exist_ok=True)
    guard = step(1.0, 0.95, np.maximum(np.abs(X), np.abs(Y)))          # nothing may touch the border of its cell
    tiles = []
    for name, f in SHAPES.items():
        c = [np.clip(f(i), 0, 1) * guard for i in range(4)]
        al = np.block([[c[0], c[1]], [c[2], c[3]]])
        px = np.full(al.shape + (4,), 255, np.uint8)
        px[..., 3] = (al * 255 + .5).astype(np.uint8)
        save(os.path.join(out, name + '.png'), px)
        tiles.append(al[::2, ::2])
    row = lambda t: np.concatenate(t, 1)
    s = np.concatenate([row(tiles[:4]), row(tiles[4:])], 0)[..., None]
    col = np.array([20, 24, 38]) * (1 - s) + np.array([170, 236, 255]) * s
    save(os.path.join(out, 'sheet.png'), np.concatenate([col, np.full_like(s, 255)], 2).astype(np.uint8))
    print('wrote', ', '.join(SHAPES), 'to', out)


main()
