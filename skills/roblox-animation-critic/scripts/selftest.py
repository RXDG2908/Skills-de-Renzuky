"""The shipped examples, asserted. No frames needed.

    py scripts/selftest.py

Checks the rules the release was built on: the draft fails with the four named
faults, the shipped fixed spec passes, the engine punch passes, the fix pass
turns the draft into a pass and keeps the schema, and a loop seam is caught and
fixed. Exit 0 only if every check passes.
"""
from __future__ import annotations

import copy
import json
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import criticlib as C  # noqa: E402
import fix as F  # noqa: E402


def codes(review):
    return {f["code"] for f in review["findings"]}


def check(name, ok, detail=""):
    print(f"{'PASS' if ok else 'FAIL'}  {name}" + (f"  {detail}" if detail else ""))
    return ok


def main():
    ok = True
    tmp = Path(tempfile.mkdtemp(prefix="critic-selftest-"))
    try:
        draft = C.load_clip(ROOT / "examples" / "roundhouse_draft.json")
        rev = C.review(draft)
        need = {"STIFF_CORE", "TIM_SNAP_BACK", "TIM_LINEAR", "STIFF_SUPPORT", "POSE_GUARD_DOWN"}
        found = codes(rev)
        ok &= check("draft fails on the reel's five faults", need <= found,
                    f"score {rev['score']} {rev['verdict']} missing {sorted(need - found)}")
        ok &= check("draft is NOT READY", rev["verdict"] == "NOT READY", rev["verdict"])

        fixed = C.load_clip(ROOT / "examples" / "roundhouse_fixed.json")
        frev = C.review(fixed)
        ok &= check("the shipped fixed spec passes", frev["verdict"] == "PASS",
                    f"score {frev['score']} {frev['verdict']}")
        ok &= check("the fixed spec has no criticals", frev["counts"]["critical"] == 0)

        punch = C.load_clip(ROOT / "examples" / "punch.json")
        prev = C.review(punch)
        ok &= check("the engine punch passes", prev["verdict"] == "PASS",
                    f"score {prev['score']} {prev['verdict']}")

        # a passing clip must not be rewritten, even by a fixer pass
        passing = tmp / "punch.json"
        passing.write_text(json.dumps(punch["raw"]), encoding="utf-8")
        target = tmp / "should_not_exist.json"
        rc = F.main([str(passing), "--out", str(target)])
        ok &= check("fix does not rewrite a passing clip", rc == 0 and not target.exists())

        # a two-key strike is a cut, not a clip
        jab = {
            "name": "quick jab", "fps": 30, "duration": 0.05,
            "keys": [
                {"t": 0.0, "ease": "linear", "pose": {
                    "RightUpperArm": [0, 0, 0], "RightLowerArm": [0, 0, 0],
                    "UpperTorso": [0, 0, 0], "Head": [0, 0, 0]}},
                {"t": 0.05, "ease": "linear", "pose": {
                    "RightUpperArm": [-80, 0, 0], "RightLowerArm": [-5, 0, 0],
                    "UpperTorso": [0, 0, 0], "Head": [0, 0, 0]}},
            ],
        }
        jp = tmp / "jab.json"
        jp.write_text(json.dumps(jab), encoding="utf-8")
        jrev = C.review(C.load_clip(jp))
        ok &= check("a two-key strike is rejected", "TIM_TOO_FEW_KEYS" in codes(jrev) and jrev["verdict"] != "PASS",
                    f"score {jrev['score']} {jrev['verdict']}")

        # a one-frame render is a still, not an animation
        try:
            from PIL import Image, ImageDraw
            im = Image.new("RGB", (64, 64), (114, 119, 129))
            ImageDraw.Draw(im).rectangle((24, 8, 42, 56), fill=(36, 38, 44))
            im.save(tmp / "f_000.png")
            from critic import frame_only_review
            fd = C.analyze_frames(tmp)
            still = frame_only_review(fd, "still")
            ok &= check("a one-frame render is rejected",
                        "FRAME_COUNT" in codes(still) and still["verdict"] != "PASS",
                        f"{fd['count']} frame, score {still['score']}")
        except ImportError:
            print("SKIP  a one-frame render is rejected (Pillow not installed)")

        # sampling a long folder must keep the source frame's time, not the sample's
        try:
            from PIL import Image, ImageDraw
            longdir = tmp / "long"
            longdir.mkdir()
            for k in range(130):
                im = Image.new("RGB", (64, 64), (114, 119, 129))
                ImageDraw.Draw(im).rectangle((10, 8, 28, 56), fill=(36, 38, 44))
                im.save(longdir / f"f_{k:03d}.png")
            ld = C.analyze_frames(longdir, fps=30)
            ok &= check("long folder keeps source time",
                        ld["count"] == 120 and ld["rows"][-1]["index"] == 129
                        and abs(ld["rows"][-1]["t"] - 129 / 30) < 1e-6,
                        f"{ld['count']} samples, last f{ld['rows'][-1]['index']} at {ld['rows'][-1]['t']:.2f}s")
            ok &= check("a long still is critical, not a pass",
                        any(f["code"] == "STILL_CLIP" and f["severity"] == "critical" for f in ld["findings"]))
        except ImportError:
            print("SKIP  long folder keeps source time (Pillow not installed)")

        # the support fix must work on the engine-native spec, not only Blender
        ek = {"schema": "product", "joints": ["LeftUpperLeg", "LeftLowerLeg", "LeftFoot"],
              "keys": [
                  {"t": 0.0, "pose": {"LeftUpperLeg": [0, 0, 0], "LeftLowerLeg": [0, 0, 0], "LeftFoot": [0, 0, 0]}},
                  {"t": 0.3, "pose": {"LeftUpperLeg": [0, 0, 0], "LeftLowerLeg": [0, 0, 0], "LeftFoot": [0, 0, 0]}},
              ]}
        sch = []
        F.fix_support(ek, [{"code": "STIFF_SUPPORT", "side": "Left", "t": 0.0}], sch)
        ok &= check("support fix works on the engine spec",
                    bool(sch) and any(c["joint"] == "LeftLowerLeg" for c in sch), f"{len(sch)} changes")

        work = copy.deepcopy(draft)
        changes = F.apply_fixes(work, C.review(work)["findings"])
        after = C.review(work)
        ok &= check("fix changes something", bool(changes), f"{len(changes)} changes")
        ok &= check("fix reaches PASS", after["verdict"] == "PASS",
                    f"{rev['score']} -> {after['score']}")
        ok &= check("fix keeps the time it needed", work["duration"] >= 0.95,
                    f"{work['duration']:.2f}s")
        out = F.export_clip(work, rev, after)
        got = json.loads(json.dumps(out))
        ok &= check("export stays in the Blender schema",
                    "keyframes" in got and all("bones" in k for k in got["keyframes"]))
        ok &= check("export marks the critic pass",
                    got.get("_critic", {}).get("after") == after["score"])
        (tmp / "fixed.json").write_text(json.dumps(got), encoding="utf-8")
        reloaded = C.load_clip(tmp / "fixed.json")
        ok &= check("the exported file reads back", C.review(reloaded)["verdict"] == "PASS")

        loop = {
            "name": "loop seam probe", "fps": 30, "duration": 0.4, "loop": True,
            "keys": [
                {"t": 0.0, "ease": "inout", "pose": {"UpperTorso": [0, 0, 0], "Head": [0, 0, 0]}},
                {"t": 0.2, "ease": "inout", "pose": {"UpperTorso": [0, 30, 0], "Head": [0, -10, 0]}},
                {"t": 0.4, "ease": "inout", "pose": {"UpperTorso": [0, -12, 0], "Head": [0, 6, 0]}},
            ],
        }
        p = tmp / "loop.json"
        p.write_text(json.dumps(loop), encoding="utf-8")
        lp = C.load_clip(p)
        lrev = C.review(lp)
        ok &= check("loop seam is caught", "TRANS_LOOP_SEAM" in codes(lrev))
        lchanges = F.apply_fixes(lp, lrev["findings"])
        lfixed = C.review(lp)
        ok &= check("loop seam is fixed", "TRANS_LOOP_SEAM" not in codes(lfixed) and bool(lchanges))

        print()
        print(f"{'ALL CHECKS PASS' if ok else 'SOME CHECKS FAILED'}  ({len(changes)} draft fixes)")
    finally:
        import shutil
        shutil.rmtree(tmp, ignore_errors=True)
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
