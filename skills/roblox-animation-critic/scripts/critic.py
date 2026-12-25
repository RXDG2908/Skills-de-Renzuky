"""Review one animation against the critic's rules.

    py scripts/critic.py review clip.json
    py scripts/critic.py review clip.json --frames out/ --out review/
    py scripts/critic.py review out/ --fps 30
    py scripts/critic.py review take.mp4 --fps 30

Exit code is 0 only on PASS, so a build can gate on it. The report is a table
of numbers and a contact sheet; the verdict is not a substitute for looking.
"""
from __future__ import annotations

import argparse
import json
import shutil
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import criticlib as C  # noqa: E402

VIDEO = {".mp4", ".mov", ".webm", ".mkv", ".avi", ".m4v"}


def frame_only_review(frame_data, name):
    findings = frame_data["findings"]
    counts = {
        "critical": sum(1 for f in findings if f["severity"] == "critical"),
        "warning": sum(1 for f in findings if f["severity"] == "warning"),
        "info": sum(1 for f in findings if f["severity"] == "info"),
    }
    score = max(0, 100 - sum(C.PENALTY[f["severity"]] for f in findings))
    categories = {}
    for cat in ("stiffness", "pose", "timing", "transition"):
        mine = [f for f in findings if f["category"] == cat]
        categories[cat] = ("FAIL" if any(f["severity"] == "critical" for f in mine)
                           else "NOTE" if any(f["severity"] == "warning" for f in mine) else "OK")
    verdict = ("NOT READY" if counts["critical"] >= 2 or score < C.REVISE_SCORE
               else "REVISE" if counts["critical"] or score < C.PASS_SCORE else "PASS")
    return {
        "input": frame_data["folder"],
        "name": name,
        "schema": "frames",
        "score": score,
        "verdict": verdict,
        "counts": counts,
        "categories": categories,
        "findings": findings,
        "stats": {
            "duration": frame_data["rows"][-1]["t"] if frame_data["rows"] else 0.0,
            "fps": frame_data["fps"],
            "keys": 0,
            "frames": frame_data["count"],
        },
        "fk": None,
        "frames": frame_data,
        "notes": [
            "frames only: timing and joint travel are not checked; pass the spec too for the full review",
            "silhouette checks assume one character on a near-plain background; set --bg if the auto mask looks wrong",
        ],
    }


def main(argv=None):
    ap = argparse.ArgumentParser(description="Review a Roblox animation, frame by frame.")
    sub = ap.add_subparsers(dest="cmd", required=True)

    rev = sub.add_parser("review", help="review a spec, a frame folder or a video")
    rev.add_argument("input", help="spec .json / .rbxmx, frame folder, or video")
    rev.add_argument("--frames", help="rendered frame folder (adds silhouette checks)")
    rev.add_argument("--out", help="where review.json, report.md and critic_sheet.png go")
    rev.add_argument("--bg", help="background colour (#RRGGBB), 'alpha', or 'auto' (default)")
    rev.add_argument("--fps", type=float, help="frame rate for a folder/video (default 30)")
    rev.add_argument("--no-sheet", action="store_true", help="skip the contact sheet")
    rev.add_argument("--json", action="store_true", help="print the review JSON only")

    args = ap.parse_args(argv)
    src = Path(args.input)
    out = Path(args.out) if args.out else src.parent / "critic-review"

    temp = None
    frame_folder = args.frames
    name = src.stem
    clip = None
    fps = args.fps or 30

    try:
        if src.is_dir():
            frame_folder = str(src)
            name = src.name
        elif src.suffix.lower() in VIDEO:
            fps = args.fps or 30
            frame_folder, temp = C.video_frames(src, fps)
            name = src.stem
        else:
            clip = C.load_clip(src)
            name = clip["name"]
            fps = clip["fps"]

        if clip is not None:
            frame_data = None
            if frame_folder:
                frame_data = C.analyze_frames(frame_folder, fps=args.fps or clip["fps"], bg=args.bg)
            data = C.review(clip, frame_data)
        else:
            if not frame_folder:
                raise SystemExit("no frames to review")
            frame_data = C.analyze_frames(frame_folder, fps=fps, bg=args.bg)
            data = frame_only_review(frame_data, name)

        sheet = None
        if data.get("frames") and not args.no_sheet:
            sheet = C.write_sheet(data["frames"], data, out / "critic_sheet.png")
        C.write_review(data, out, sheet)

        if args.json:
            payload = dict(data)
            if payload.get("frames"):
                payload["frames"] = {k: v for k, v in payload["frames"].items() if k != "findings"}
            print(json.dumps(payload, indent=2))
        else:
            C.print_review(data)
            print(f"out: {out / 'report.md'}" + (f"  {Path(sheet).name}" if sheet else ""))

        return 0 if data["verdict"] == "PASS" else 1
    finally:
        if temp:
            shutil.rmtree(temp, ignore_errors=True)


if __name__ == "__main__":
    raise SystemExit(main())
