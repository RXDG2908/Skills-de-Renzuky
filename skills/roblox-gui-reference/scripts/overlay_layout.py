"""
overlay_layout.py - visual check of the built Roblox UI against the reference mockup, and a measuring grid.

1) GRID (measure the mockup before writing ui_spec.json):
    python overlay_layout.py grid --ref refs/desktop.png --out work/desktop_grid.png [--step 0.05]
   Draws labelled gridlines every 5% (minor lines every 1%) so element edges can be read as fractions 0..1.

2) OVERLAY (after every build step):
    python overlay_layout.py overlay --ref refs/desktop.png --rects work/rects.json --spec work/ui_spec.json --out work/overlay.png
   rects.json = the JSON returned by  require(CoreGui._GuiTools).rects("<root>")  (save it with the Write tool).
   Draws on top of the reference:  GREEN = where the spec says each element should be,
                                   MAGENTA = where the built element actually is (from Studio),
   with a per-element edge error. Every magenta box must sit exactly on its green box.

3) DIFF (when you have a screenshot file of the built UI at the reference resolution):
    python overlay_layout.py diff --ref refs/desktop.png --shot work/shot.png --out work/diff.png
   4 panels: reference | build | absolute difference (bright = different) | 50% blend.
"""
import argparse
import json
import sys

import numpy as np
from PIL import Image, ImageDraw


def load(p):
    return Image.open(p).convert("RGB")


def cmd_grid(a):
    im = load(a.ref)
    W, H = im.size
    d = ImageDraw.Draw(im, "RGBA")
    minor = 0.01
    k = 0
    while k <= 1.0001:
        x, y = int(k * (W - 1)), int(k * (H - 1))
        major = abs((k / a.step) - round(k / a.step)) < 1e-6
        col = (255, 0, 80, 200) if major else (255, 255, 0, 60)
        d.line([(x, 0), (x, H)], fill=col, width=2 if major else 1)
        d.line([(0, y), (W, y)], fill=col, width=2 if major else 1)
        if major:
            d.rectangle([x + 2, 2, x + 34, 14], fill=(0, 0, 0, 170))
            d.text((x + 3, 2), f"{k:.2f}", fill=(255, 255, 255, 255))
            d.rectangle([2, y + 2, 34, y + 14], fill=(0, 0, 0, 170))
            d.text((3, y + 2), f"{k:.2f}", fill=(255, 255, 255, 255))
        k = round(k + minor, 4)
    im.save(a.out)
    print("wrote", a.out, f"({W}x{H})")


def cmd_overlay(a):
    im = load(a.ref)
    W, H = im.size
    d = ImageDraw.Draw(im, "RGBA")
    want = {}
    if a.spec:
        with open(a.spec, encoding="utf-8") as f:
            spec = json.load(f)
        for e in spec.get("elements", []):
            if e.get("bbox"):
                want[e["path"]] = e["bbox"]
    with open(a.rects, encoding="utf-8") as f:
        rects = json.load(f)
    got = {e["path"]: e["r"] for e in rects.get("elements", [])}
    rows = []
    for path, b in want.items():
        d.rectangle([b[0] * W, b[1] * H, b[2] * W, b[3] * H], outline=(0, 230, 80, 255), width=3)
    for path, r in got.items():
        if want and path not in want and not a.all:
            continue
        d.rectangle([r[0] * W, r[1] * H, r[2] * W, r[3] * H], outline=(255, 0, 255, 255), width=2)
        name = path.split(".")[-1]
        label = name
        if path in want:
            err = max(abs(r[i] - want[path][i]) for i in range(4))
            label = f"{name} {err * 100:.1f}%"
            rows.append((err, path))
        d.rectangle([r[0] * W, r[1] * H - 12, r[0] * W + 7 * len(label) + 4, r[1] * H], fill=(0, 0, 0, 180))
        d.text((r[0] * W + 2, r[1] * H - 12), label, fill=(255, 255, 255, 255))
    for path in want:
        if path not in got:
            rows.append((1.0, path + "  (NOT FOUND / NOT VISIBLE in rects.json)"))
    im.save(a.out)
    rows.sort(reverse=True)
    print("wrote", a.out)
    for err, path in rows:
        print(f"{err * 100:6.2f}%  {path}")
    tol = a.tol
    bad = [r for r in rows if r[0] > tol]
    print(f"{len(bad)} of {len(rows)} spec elements off by more than {tol * 100:.1f}% of the screen")
    return 1 if bad else 0


def cmd_diff(a):
    ref, shot = load(a.ref), load(a.shot)
    shot = shot.resize(ref.size, Image.LANCZOS)
    r, s = np.asarray(ref).astype(np.float32), np.asarray(shot).astype(np.float32)
    diff = np.abs(r - s).mean(-1)
    dimg = Image.fromarray(np.clip(diff * 3, 0, 255).astype(np.uint8)).convert("RGB")
    blend = Image.fromarray(((r + s) / 2).astype(np.uint8))
    W, H = ref.size
    sheet = Image.new("RGB", (W * 2, H * 2), (20, 20, 20))
    for i, p in enumerate([ref, shot, dimg, blend]):
        sheet.paste(p, ((i % 2) * W, (i // 2) * H))
    sheet.save(a.out)
    print("wrote", a.out, f"mean abs diff {diff.mean():.1f}/255; pixels differing >40: {(diff > 40).mean() * 100:.1f}%")


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    g = sub.add_parser("grid")
    g.add_argument("--ref", required=True)
    g.add_argument("--out", required=True)
    g.add_argument("--step", type=float, default=0.05)
    o = sub.add_parser("overlay")
    o.add_argument("--ref", required=True)
    o.add_argument("--rects", required=True)
    o.add_argument("--spec", default=None)
    o.add_argument("--out", required=True)
    o.add_argument("--tol", type=float, default=0.01)
    o.add_argument("--all", action="store_true", help="also draw built elements that are not in the spec")
    df = sub.add_parser("diff")
    df.add_argument("--ref", required=True)
    df.add_argument("--shot", required=True)
    df.add_argument("--out", required=True)
    a = ap.parse_args()
    return {"grid": cmd_grid, "overlay": cmd_overlay, "diff": cmd_diff}[a.cmd](a) or 0


if __name__ == "__main__":
    sys.exit(main())
