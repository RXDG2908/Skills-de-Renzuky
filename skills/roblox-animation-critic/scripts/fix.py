"""Fix the measurable faults the critic found, then re-review.

    py scripts/fix.py clip.json --out clip_fixed.json
    py scripts/fix.py clip.json --frames out/ --out clip_fixed.json --passes 2

This is a conservative auto-pass, not a director. It retimes a snap, adds the
missing recovery and easing, puts the guard back at the contact, bends a locked
support leg and gives a frozen torso a small lead. It never invents a new move,
never changes the clip's name and never hides a red gate: if the pass does not
raise the score, the original is kept.

Render the result and review the frames before you call it done. The spec can
pass every rule and still be the wrong action.
"""
from __future__ import annotations

import argparse
import copy
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import criticlib as C  # noqa: E402


def display(clip, joint):
    return clip.get("bone_names", {}).get(joint, joint)


def get_rot(key, joint):
    return list(key["pose"].get(joint, [0.0, 0.0, 0.0]))


def set_rot(clip, key, joint, axis, value, changes, why):
    old = get_rot(key, joint)
    before = old[axis]
    value = max(-180.0, min(180.0, float(value)))
    if abs(value - before) < 0.1:
        return
    old[axis] = value
    key["pose"][joint] = old
    changes.append({
        "why": why,
        "t": round(key["t"], 3),
        "joint": display(clip, joint),
        "axis": "XYZ"[axis],
        "before": round(before, 1),
        "after": round(value, 1),
    })


def blend_pose(a, b, u):
    joints = set(a) | set(b)
    return {j: [a.get(j, [0.0, 0.0, 0.0])[i] * (1.0 - u) + b.get(j, [0.0, 0.0, 0.0])[i] * u
                for i in range(3)] for j in joints}


def nearest_key(keys, t):
    return min(keys, key=lambda k: abs(k["t"] - t))


def fix_recovery(clip, findings, changes):
    keys = clip["keys"]
    if len(keys) < 2 or clip["loop"]:
        return
    codes = {f["code"] for f in findings}
    if not ({"TIM_SNAP_BACK", "TRANS_LAST_KEY"} & codes):
        return
    last_dt = keys[-1]["t"] - keys[-2]["t"]
    last_delta = max(C.angle_between(
        C.euler_matrix(*keys[-2]["pose"].get(j, [0, 0, 0])),
        C.euler_matrix(*keys[-1]["pose"].get(j, [0, 0, 0])),
    ) for j in clip["joints"])
    if last_dt >= 0.12 and last_delta < 30:
        return
    extend = 0.20 if last_delta > 120 else 0.16
    old_end = keys[-1]["t"]
    new_end = old_end + extend
    mid_t = keys[-2]["t"] + (new_end - keys[-2]["t"]) * 0.5
    smooth = "smooth" if clip["schema"] == "blender" else "inout"
    mid = {
        "t": mid_t,
        "ease": "inout",
        "ease_raw": smooth,
        "pose": blend_pose(keys[-2]["pose"], keys[-1]["pose"], 0.55),
        "root": [keys[-2]["root"][i] * 0.45 + keys[-1]["root"][i] * 0.55 for i in range(3)],
        "src": None,
        "note": "critic recovery",
    }
    keys[-1]["t"] = new_end
    keys[-1]["ease"] = "inout"
    keys[-1]["ease_raw"] = smooth
    keys.insert(len(keys) - 1, mid)
    clip["duration"] = new_end
    changes.append({
        "why": "recovery: the contact was returning to guard in "
               f"{last_dt * clip['fps']:.1f} frames",
        "t": round(mid_t, 3),
        "joint": "-",
        "axis": "-",
        "before": f"end {old_end:.2f}s",
        "after": f"end {new_end:.2f}s + key at {mid_t:.2f}s",
    })


def find_contact_t(clip):
    """The key furthest from the guard, ignoring the final return key."""
    keys = clip["keys"]
    if len(keys) <= 2:
        return keys[-1]["t"]
    best = (0.0, len(keys) - 2)
    for i in range(1, len(keys) - 1):
        delta = max((C.angle_between(
            C.euler_matrix(*keys[0]["pose"].get(j, [0, 0, 0])),
            C.euler_matrix(*keys[i]["pose"].get(j, [0, 0, 0])),
        ) for j in clip["joints"]), default=0.0)
        if delta > best[0]:
            best = (delta, i)
    return keys[best[1]]["t"]


def fix_ease(clip, findings, changes, contact_t):
    keys = clip["keys"]
    if len(keys) < 2:
        return
    codes = {f["code"] for f in findings}
    if not ({"TIM_LINEAR", "TIM_MOSTLY_LINEAR"} & codes):
        return
    contact = next((i for i, k in enumerate(keys) if abs(k["t"] - contact_t) <= 0.01), len(keys) - 1)
    smooth = "smooth" if clip["schema"] == "blender" else "inout"
    for i, key in enumerate(keys):
        if i == 0:
            new = "out"
        elif i == contact:
            new = "out"
        elif i == contact - 1:
            new = "in"
        else:
            new = smooth
        if key["ease"] == new:
            continue
        changes.append({
            "why": "ease: the contact needs an accelerate/decelerate shape",
            "t": round(key["t"], 3), "joint": "ease", "axis": "-",
            "before": key["ease"], "after": new,
        })
        key["ease"] = new
        key["ease_raw"] = new


def fix_stiff(clip, findings, changes):
    for f in findings:
        if f["code"] != "STIFF_CORE" or "seg" not in f:
            continue
        keys = clip["keys"]
        contact = min(f["seg"] + 1, len(keys) - 1)
        prev = max(0, contact - 1)
        nxt = min(len(keys) - 1, contact + 1)
        main = f.get("joint", "")
        side = "Right" if "Right" in main else ("Left" if "Left" in main else "")
        torso = "UpperTorso" if "UpperTorso" in clip["joints"] else "LowerTorso"
        if torso not in clip["joints"]:
            continue
        is_leg = "Leg" in main
        if is_leg:
            lean = 8.0 if side else 6.0
            twist = 6.0 if side == "Right" else -6.0
            head_x, head_y = -2.0, -3.0
        else:
            lean = -4.0
            twist = -8.0 if side == "Right" else 8.0
            head_x, head_y = 2.0, -4.0
        contact_pose = keys[contact]["pose"]
        prev_pose = keys[prev]["pose"]
        moved_x = abs(contact_pose.get(torso, [0, 0, 0])[0] - prev_pose.get(torso, [0, 0, 0])[0])
        moved_y = abs(contact_pose.get(torso, [0, 0, 0])[1] - prev_pose.get(torso, [0, 0, 0])[1])
        for idx, u in ((prev, 0.25), (contact, 1.0), (nxt, 0.40)):
            if moved_x < 4.0:
                set_rot(clip, keys[idx], torso, 0, get_rot(keys[idx], torso)[0] + lean * u,
                        changes, "stiff: add torso lean over the strike")
            if moved_y < 4.0:
                set_rot(clip, keys[idx], torso, 1, get_rot(keys[idx], torso)[1] + twist * u,
                        changes, "stiff: add counter-twist over the strike")
            set_rot(clip, keys[idx], "Head", 0, get_rot(keys[idx], "Head")[0] + head_x * u,
                    changes, "stiff: let the head follow the torso")
            set_rot(clip, keys[idx], "Head", 1, get_rot(keys[idx], "Head")[1] + head_y * u,
                    changes, "stiff: let the head counter the twist")


def fix_guard(clip, findings, changes):
    for f in findings:
        if f["code"] != "POSE_GUARD_DOWN":
            continue
        keys = clip["keys"]
        contact = nearest_key(keys, f["t"])
        guard = None
        for key in keys:
            upper = [key["pose"].get(j, [0, 0, 0])[0] for j in ("LeftUpperArm", "RightUpperArm")]
            lower = [key["pose"].get(j, [0, 0, 0])[0] for j in ("LeftLowerArm", "RightLowerArm")]
            if len(upper) == 2 and all(v < -20 for v in upper) and all(v < -40 for v in lower):
                guard = key
                break
        for side in ("Left", "Right"):
            for joint in (f"{side}UpperArm", f"{side}LowerArm"):
                if joint not in clip["joints"]:
                    continue
                current = get_rot(contact, joint)
                if guard is not None:
                    src = get_rot(guard, joint)
                elif "UpperArm" in joint:
                    src = [-35.0, 0.0, 20.0 if side == "Left" else -20.0]
                else:
                    src = [-70.0, 0.0, 0.0]
                for axis in range(3):
                    if abs(current[axis] - src[axis]) > 0.1:
                        set_rot(clip, contact, joint, axis, src[axis], changes,
                                "guard: put the first key's guard back at the contact")


def fix_support(clip, findings, changes):
    if clip["schema"] not in ("blender", "product"):
        return
    for f in findings:
        if f["code"] != "STIFF_SUPPORT":
            continue
        side = f.get("side")
        if side not in ("Left", "Right"):
            continue
        keys = clip["keys"]
        start = next((i for i, k in enumerate(keys) if k["t"] >= f.get("t", 0.0) - 1e-6), 0)
        end = min(start + 1, len(keys) - 1)
        for i in range(start, end + 1):
            key = keys[i]
            lower = f"{side}LowerLeg"
            foot = f"{side}Foot"
            if lower not in clip["joints"]:
                continue
            lv = get_rot(key, lower)
            if abs(lv[0]) < 3.0:
                set_rot(clip, key, lower, 0, lv[0] + 6.0, changes,
                        "support: bend the locked knee")
            upper = get_rot(key, f"{side}UpperLeg")
            lv = get_rot(key, lower)
            want = max(-70.0, min(70.0, -(upper[0] + lv[0])))
            set_rot(clip, key, foot, 0, want, changes,
                    "support: counter-rotate the ankle so the sole stays flat")


def fix_loop(clip, findings, changes):
    if not clip["loop"] or len(clip["keys"]) < 2:
        return
    if not any(f["code"] == "TRANS_LOOP_SEAM" for f in findings):
        return
    first, last = clip["keys"][0], clip["keys"][-1]
    last["pose"] = copy.deepcopy(first["pose"])
    last["root"] = list(first["root"])
    last["t"] = clip["duration"]
    changes.append({
        "why": "loop: make the last pose equal the first",
        "t": round(clip["duration"], 3), "joint": "all", "axis": "-",
        "before": "different", "after": "copy of t=0",
    })


def apply_fixes(clip, findings):
    changes = []
    contact_t = find_contact_t(clip)
    fix_recovery(clip, findings, changes)
    fix_ease(clip, findings, changes, contact_t)
    fix_stiff(clip, findings, changes)
    fix_guard(clip, findings, changes)
    fix_support(clip, findings, changes)
    fix_loop(clip, findings, changes)
    if clip["keys"]:
        clip["duration"] = max(clip["duration"], clip["keys"][-1]["t"])
    return changes


def export_clip(clip, before, after):
    """Write the fixed keys back into the same schema, keeping unknown fields."""
    raw = copy.deepcopy(clip["raw"])
    if raw is None:
        raise SystemExit("this spec came from .rbxmx; fix the source spec, not the baked file")
    schema = clip["schema"]
    arr_name = "keyframes" if schema == "blender" else "keys"
    arr = raw.get(arr_name) or []
    out = []
    for key in clip["keys"]:
        if key.get("src"):
            d = copy.deepcopy(key["src"])
        else:
            d = {"t": 0.0}
            if key.get("note"):
                d["_note"] = key["note"]
        d["t"] = round(key["t"], 4)
        d["ease"] = key.get("ease_raw", key["ease"])
        if schema == "blender":
            bones = d.setdefault("bones", {})
            for joint in clip["joints"]:
                if joint == "HumanoidRootPart":
                    continue
                bone = clip.get("bone_names", {}).get(joint)
                if not bone:
                    continue
                bones[bone] = {"rot": [round(v, 3) for v in get_rot(key, joint)]}
            root_bone = clip.get("root_bone") or "ROOT"
            if any(abs(v) > 1e-6 for v in key["root"]) or root_bone in bones:
                bones[root_bone] = {"loc": [round(v, 4) for v in key["root"]]}
            d["bones"] = bones
        else:
            pose = d.setdefault("pose", {})
            for joint in clip["joints"]:
                pose[joint] = [round(v, 3) for v in get_rot(key, joint)]
            d["pose"] = pose
            d["root"] = [round(v, 4) for v in key["root"]]
        out.append(d)
    raw[arr_name] = out
    raw["duration"] = round(clip["duration"], 4)
    raw["_critic"] = {
        "before": before["score"],
        "after": after["score"],
        "verdict": after["verdict"],
    }
    return raw


def report_markdown(name, before, after, changes, note):
    lines = [
        f"# Critic fix — {name}",
        "",
        f"**{before['score']} / 100 · {before['verdict']}  →  {after['score']} / 100 · {after['verdict']}**",
        "",
    ]
    if changes:
        lines += ["## Changes", "", "| t | Joint | Axis | Before | After | Why |", "|---|---|---|---|---|---|"]
        for c in changes:
            lines.append(f"| {c['t']} | {c['joint']} | {c['axis']} | {c['before']} | {c['after']} | {c['why']} |")
    else:
        lines.append("No auto-fix was applied; the open findings need a manual change.")
    lines.append("")
    remaining = after["findings"]
    if remaining:
        lines += ["## Still open", "", "| Severity | Code | At | What |", "|---|---|---|---|"]
        for f in remaining:
            at = f"{f.get('t', '')}"
            if "frame" in f:
                at += f" f{f['frame']}"
            lines.append(f"| {f['severity'].upper()} | `{f['code']}` | {at.strip()} | {f['message']} |")
        lines.append("")
    lines += ["## Not verified", "", note, ""]
    return "\n".join(lines)


def main(argv=None):
    ap = argparse.ArgumentParser(description="Fix the faults the critic can measure.")
    ap.add_argument("spec")
    ap.add_argument("--out", help="write the fixed spec here (default: <name>.fixed.json)")
    ap.add_argument("--out-dir", help="where fix.report.md and the fixed review go")
    ap.add_argument("--frames", help="the pre-fix render, for the baseline review")
    ap.add_argument("--bg", help="background colour for the frame review")
    ap.add_argument("--passes", type=int, default=2)
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)

    src = Path(args.spec)
    clip = C.load_clip(src)
    if clip["schema"] == "rbxmx" or clip.get("raw") is None:
        print("fix: .rbxmx is read-only; fix the source spec and rebuild the sequence", file=sys.stderr)
        return 2

    baseline_frames = C.analyze_frames(args.frames, fps=clip["fps"], bg=args.bg) if args.frames else None
    frame_before = C.review(clip, baseline_frames) if baseline_frames else None
    # The fix changes the spec, not the render: the before/after comparison is
    # spec-only. A frames+spec baseline is reported separately and never mixed
    # into the headline as if the new render had been reviewed.
    before = C.review(clip)
    if frame_before is not None:
        print(f"fix: {clip['name']}  frames+spec {frame_before['score']}/100 {frame_before['verdict']}  |  "
              f"spec only {before['score']}/100 {before['verdict']}")
    if before["verdict"] == "PASS":
        if frame_before is not None and frame_before["verdict"] != "PASS":
            print("  the spec passes; the render does not. Fix the pose or the render, not the threshold.")
            return 1
        print("  already passes the spec checks; nothing written")
        return 0

    work = copy.deepcopy(clip)
    review = before
    history = []
    for _ in range(max(1, args.passes)):
        trial = copy.deepcopy(work)
        changes = apply_fixes(trial, review["findings"])
        if not changes:
            break
        after = C.review(trial)
        if after["score"] <= review["score"]:
            # the pass did not help; keep the last good state and stop
            break
        history.extend(changes)
        work, review = trial, after
        if after["verdict"] == "PASS":
            break

    out = Path(args.out) if args.out else src.with_name(src.stem + ".fixed.json")
    out_dir = Path(args.out_dir) if args.out_dir else out.parent / "critic-fix"
    out_dir.mkdir(parents=True, exist_ok=True)

    if history:
        fixed = export_clip(work, before, review)
        out.write_text(json.dumps(fixed, indent=1), encoding="utf-8")
        C.write_review(review, out_dir / "review_fixed")

    note = ("The spec is fixed, not the render. Render it with the animation skill, then run\n"
            "`py scripts/critic.py review <fixed.json> --frames <new frames>` and look at the sheet.\n"
            "If the render fails the frame checks, the fix was in the wrong place: change the pose, not the threshold.")
    if frame_before is not None:
        note = (f"The before/after scores above are spec-only. The pre-fix render scored "
                f"{frame_before['score']}/100 ({frame_before['verdict']}); it was not re-reviewed "
                f"because the fix does not render.\n" + note)
    (out_dir / "fix.report.md").write_text(
        report_markdown(clip["name"], before, review, history, note), encoding="utf-8")

    if args.json:
        print(json.dumps({
            "before": {"score": before["score"], "verdict": before["verdict"]},
            "after": {"score": review["score"], "verdict": review["verdict"]},
            "frames_before": ({"score": frame_before["score"], "verdict": frame_before["verdict"]}
                              if frame_before is not None else None),
            "changes": history,
            "out": str(out) if history else None,
        }, indent=2))
    else:
        print(f"fix: {clip['name']}")
        print(f"  before (spec): {before['score']}/100  {before['verdict']}")
        print(f"  after  (spec): {review['score']}/100  {review['verdict']}")
        for c in history:
            print(f"  {c['t']:>6.2f}s {c['joint']:<20} {c['axis']} {c['before']!s:>7} -> {c['after']}   {c['why']}")
        if history:
            print(f"  wrote: {out}")
        else:
            print("  no auto-fix changes; no spec written")
        print(f"  report: {out_dir / 'fix.report.md'}")
        if review["verdict"] != "PASS":
            print("  still open:")
            for f in review["findings"]:
                print(f"    {f['severity'].upper():<8} {f['code']:<15} {f['message']}")
        print("  not verified: render the fixed spec and review the frames")
    return 0 if review["verdict"] == "PASS" else 1


if __name__ == "__main__":
    raise SystemExit(main())
