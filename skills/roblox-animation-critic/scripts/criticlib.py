"""Core of the rxz animation critic.

One critic, three inputs:

* the Blender pose spec (``keyframes`` / ``bones``) that
  ``roblox-animation``'s ``anim_render.py`` renders;
* the engine-native spec (``keys`` / ``pose``) that
  ``rxz Animation + Cutscenes`` builds into a ``KeyframeSequence``;
* the frames, a folder or a video, which are what the viewer sees.

Every finding is a number and a time. The rules are in ``references/rubric.md``
and each threshold here exists because it caught a real fault in a real clip.

The critic reviews timing and joint motion from the spec, and silhouette,
balance and one-frame pops from the frames. It does not decide whether the
action is the right action. That is the artist's call, and the contact sheet is
the evidence.
"""
from __future__ import annotations

import copy
import json
import math
import re
import statistics
import subprocess
import tempfile
from pathlib import Path

EPS = 1e-6

IDENT = ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))

# Scores are a rule check, not a taste check.
PENALTY = {"critical": 22, "warning": 7, "info": 2}
PASS_SCORE = 85
REVISE_SCORE = 60

# Thresholds. Keep every one of these in references/rubric.md.
SNAP_DT = 0.12          # a return to guard shorter than this is a snap
SNAP_DELTA = 30.0       # ...when it moves a joint this far
STIFF_CORE_DT = 0.10    # a segment this long...
STIFF_CORE_LIMB = 45.0  # ...with a limb moving this far...
STIFF_CORE_FROZEN = 0.60  # ...and this share of the core holding still
POP_WARN = 2400.0       # deg/s; a real punch elbows at ~2100, so this is the scream line
POP_FAIL = 3200.0       # deg/s
SUPPORT_RANGE = 4.0     # deg a support leg must move between coil and contact
LEAN_RANGE = 5.0        # deg the torso must lean between coil and contact
OVEREXTEND = 170.0      # deg, a joint past this is probably authored wrong
LOOP_WARN = 8.0
LOOP_FAIL = 15.0
FRAME_STIFF_HEAD = 0.012   # share of frame width the head may drift
FRAME_STIFF_WIDTH = 0.12   # share of width the silhouette must change
FRAME_POP_BODY = 0.050     # share of body height, one frame
FRAME_POP_BODY_FAIL = 0.070
FRAME_POP_IOU = 0.72
FRAME_IOU_FAIL = 0.40
FRAME_COUNT_MIN = 5       # a clip shorter than this is a still or a cut

CORE = {"LowerTorso", "UpperTorso", "Head", "Torso"}
ROOT_JOINTS = {"HumanoidRootPart"}
ARM_JOINTS = {
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
}
LEG_JOINTS = {
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
}

STRIKE_WORDS = (
    "punch", "kick", "cross", "jab", "hook", "roundhouse", "uppercut",
    "slash", "swing", "attack", "strike", "hit", "slam", "cast", "throw",
    "melee", "combat", "shoot", "shot", "smash", "swipe", "lunge",
)

# ---------------------------------------------------------------------------
# matrices and easing (same maths as roblox-animation's animlib)
# ---------------------------------------------------------------------------


def matmul(a, b):
    return tuple(
        tuple(a[i][0] * b[0][j] + a[i][1] * b[1][j] + a[i][2] * b[2][j] for j in range(3))
        for i in range(3)
    )


def matvec(m, v):
    return (
        m[0][0] * v[0] + m[0][1] * v[1] + m[0][2] * v[2],
        m[1][0] * v[0] + m[1][1] * v[1] + m[1][2] * v[2],
        m[2][0] * v[0] + m[2][1] * v[1] + m[2][2] * v[2],
    )


def matadd(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def euler_matrix(rx, ry, rz):
    """Degrees, applied Z then Y then X: R = Rz * Ry * Rx (CFrame.Angles)."""
    rx, ry, rz = math.radians(rx), math.radians(ry), math.radians(rz)
    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)
    mx = ((1.0, 0.0, 0.0), (0.0, cx, -sx), (0.0, sx, cx))
    my = ((cy, 0.0, sy), (0.0, 1.0, 0.0), (-sy, 0.0, cy))
    mz = ((cz, -sz, 0.0), (sz, cz, 0.0), (0.0, 0.0, 1.0))
    return matmul(matmul(mz, my), mx)


def matrix_to_euler(m):
    """Inverse of euler_matrix(), in degrees, with a gimbal-safe branch."""
    sy = max(-1.0, min(1.0, -m[2][0]))
    ry = math.asin(sy)
    if abs(math.cos(ry)) > 1e-6:
        rx = math.atan2(m[2][1], m[2][2])
        rz = math.atan2(m[1][0], m[0][0])
    else:
        rx = 0.0
        rz = math.atan2(-m[0][1], m[1][1])
    return [math.degrees(rx), math.degrees(ry), math.degrees(rz)]


def quat_from_matrix(m):
    tr = m[0][0] + m[1][1] + m[2][2]
    if tr > 0.0:
        s = math.sqrt(tr + 1.0) * 2.0
        w = 0.25 * s
        x = (m[2][1] - m[1][2]) / s
        y = (m[0][2] - m[2][0]) / s
        z = (m[1][0] - m[0][1]) / s
    elif m[0][0] > m[1][1] and m[0][0] > m[2][2]:
        s = math.sqrt(1.0 + m[0][0] - m[1][1] - m[2][2]) * 2.0
        w = (m[2][1] - m[1][2]) / s
        x = 0.25 * s
        y = (m[0][1] + m[1][0]) / s
        z = (m[0][2] + m[2][0]) / s
    elif m[1][1] > m[2][2]:
        s = math.sqrt(1.0 + m[1][1] - m[0][0] - m[2][2]) * 2.0
        w = (m[0][2] - m[2][0]) / s
        x = (m[0][1] + m[1][0]) / s
        y = 0.25 * s
        z = (m[1][2] + m[2][1]) / s
    else:
        s = math.sqrt(1.0 + m[2][2] - m[0][0] - m[1][1]) * 2.0
        w = (m[1][0] - m[0][1]) / s
        x = (m[0][2] + m[2][0]) / s
        y = (m[1][2] + m[2][1]) / s
        z = 0.25 * s
    n = math.sqrt(w * w + x * x + y * y + z * z) or 1.0
    return (w / n, x / n, y / n, z / n)


def matrix_from_quat(q):
    w, x, y, z = q
    return (
        (1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y)),
        (2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x)),
        (2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y)),
    )


def slerp(a, b, t):
    """Shortest-arc slerp between two rotation matrices, as the engine does."""
    qa, qb = quat_from_matrix(a), quat_from_matrix(b)
    dot = sum(qa[i] * qb[i] for i in range(4))
    if dot < 0.0:
        qb = tuple(-v for v in qb)
        dot = -dot
    if dot > 0.9995:
        out = tuple(qa[i] + (qb[i] - qa[i]) * t for i in range(4))
        n = math.sqrt(sum(v * v for v in out)) or 1.0
        return matrix_from_quat(tuple(v / n for v in out))
    theta = math.acos(max(-1.0, min(1.0, dot)))
    sin_theta = math.sin(theta) or 1.0
    wa = math.sin((1.0 - t) * theta) / sin_theta
    wb = math.sin(t * theta) / sin_theta
    q = tuple(qa[i] * wa + qb[i] * wb for i in range(4))
    n = math.sqrt(sum(v * v for v in q)) or 1.0
    return matrix_from_quat(tuple(v / n for v in q))


def angle_between(a, b):
    qa, qb = quat_from_matrix(a), quat_from_matrix(b)
    dot = abs(sum(qa[i] * qb[i] for i in range(4)))
    return math.degrees(2.0 * math.acos(max(-1.0, min(1.0, dot))))


def ease_value(kind, t):
    """Spec-side easing. 'in' accelerates, whatever the engine calls it."""
    t = max(0.0, min(1.0, t))
    kind = EASE_ALIASES.get(str(kind).lower(), "inout")
    if kind == "linear":
        return t
    if kind == "constant":
        return 0.0 if t < 1.0 else 1.0
    if kind == "in":
        return t * t * t
    if kind == "out":
        return 1.0 - (1.0 - t) ** 3
    if kind == "inout":
        return 4.0 * t ** 3 if t < 0.5 else 1.0 - ((-2.0 * t + 2.0) ** 3) / 2.0
    if kind == "smooth":
        return t * t * (3.0 - 2.0 * t)
    if kind == "elastic":
        if t in (0.0, 1.0):
            return t
        return 2 ** (-10 * t) * math.sin((t * 10 - 0.75) * (2 * math.pi / 3)) + 1.0
    if kind == "bounce":
        n1, d1 = 7.5625, 2.75
        if t < 1 / d1:
            return n1 * t * t
        if t < 2 / d1:
            t -= 1.5 / d1
            return n1 * t * t + 0.75
        if t < 2.5 / d1:
            t -= 2.25 / d1
            return n1 * t * t + 0.9375
        t -= 2.625 / d1
        return n1 * t * t + 0.984375
    return t


EASE_ALIASES = {
    "linear": "linear", "constant": "constant", "step": "constant",
    "in": "in", "easein": "in", "ease-in": "in",
    "out": "out", "easeout": "out", "ease-out": "out",
    "inout": "inout", "in-out": "inout", "easeinout": "inout",
    "smooth": "smooth", "smoothstep": "smooth", "bezier": "smooth",
    "elastic": "elastic", "bounce": "bounce",
}

# ---------------------------------------------------------------------------
# the skeleton (R15, nominal, feet on y = 0)
# ---------------------------------------------------------------------------

R15 = {
    "HumanoidRootPart": (None, (0.0, 2.20, 0.0)),
    "LowerTorso": ("HumanoidRootPart", (0.0, 0.00, 0.0)),
    "UpperTorso": ("LowerTorso", (0.0, 0.45, 0.0)),
    "Head": ("UpperTorso", (0.0, 0.95, 0.0)),
    "LeftUpperArm": ("UpperTorso", (0.55, 0.65, 0.0)),
    "LeftLowerArm": ("LeftUpperArm", (0.0, -0.70, 0.0)),
    "LeftHand": ("LeftLowerArm", (0.0, -0.70, 0.0)),
    "RightUpperArm": ("UpperTorso", (-0.55, 0.65, 0.0)),
    "RightLowerArm": ("RightUpperArm", (0.0, -0.70, 0.0)),
    "RightHand": ("RightLowerArm", (0.0, -0.70, 0.0)),
    "LeftUpperLeg": ("LowerTorso", (0.25, -0.15, 0.0)),
    "LeftLowerLeg": ("LeftUpperLeg", (0.0, -0.90, 0.0)),
    "LeftFoot": ("LeftLowerLeg", (0.0, -0.90, 0.0)),
    "RightUpperLeg": ("LowerTorso", (-0.25, -0.15, 0.0)),
    "RightLowerLeg": ("RightUpperLeg", (0.0, -0.90, 0.0)),
    "RightFoot": ("RightLowerLeg", (0.0, -0.90, 0.0)),
}

SOLE_DROP = 0.25

BLENDER_BONES = {
    "TORSO": "LowerTorso",
    "Torso": "LowerTorso",
    "LowerTorso": "LowerTorso",
    "UpTorso": "UpperTorso",
    "UpperTorso": "UpperTorso",
    "HEAD": "Head",
    "Head": "Head",
    "ROOT": "HumanoidRootPart",
    "Root": "HumanoidRootPart",
    "HumanoidRootPart": "HumanoidRootPart",
    "FK_UpperArm.L": "LeftUpperArm",
    "FK_LowerArm.L": "LeftLowerArm",
    "FK_Hand.L": "LeftHand",
    "FK_UpperArm.R": "RightUpperArm",
    "FK_LowerArm.R": "RightLowerArm",
    "FK_Hand.R": "RightHand",
    "LeftUpperArm": "LeftUpperArm",
    "LeftLowerArm": "LeftLowerArm",
    "LeftHand": "LeftHand",
    "RightUpperArm": "RightUpperArm",
    "RightLowerArm": "RightLowerArm",
    "RightHand": "RightHand",
    "FK_UpperLeg.L": "LeftUpperLeg",
    "FK_LowerLeg.L": "LeftLowerLeg",
    "FK_Foot.L": "LeftFoot",
    "FK_UpperLeg.R": "RightUpperLeg",
    "FK_LowerLeg.R": "RightLowerLeg",
    "FK_Foot.R": "RightFoot",
    "LeftUpperLeg": "LeftUpperLeg",
    "LeftLowerLeg": "LeftLowerLeg",
    "LeftFoot": "LeftFoot",
    "RightUpperLeg": "RightUpperLeg",
    "RightLowerLeg": "RightLowerLeg",
    "RightFoot": "RightFoot",
}

# ---------------------------------------------------------------------------
# loading specs
# ---------------------------------------------------------------------------


def _num(value, default=0.0):
    try:
        return float(value)
    except (TypeError, ValueError):
        return default


def _vec(value):
    if isinstance(value, dict):
        return [_num(value.get("x", 0.0)), _num(value.get("y", 0.0)), _num(value.get("z", 0.0))]
    if isinstance(value, (list, tuple)) and len(value) >= 3:
        return [_num(value[0]), _num(value[1]), _num(value[2])]
    return [0.0, 0.0, 0.0]


def canonical_bone(name):
    if name in BLENDER_BONES:
        return BLENDER_BONES[name]
    low = str(name).strip().lower()
    for k, v in BLENDER_BONES.items():
        if k.lower() == low:
            return v
    return None


def load_clip(path):
    """Load a spec, an .rbxmx, a frame folder or a video into one shape."""
    p = Path(path)
    if p.is_dir():
        raise ValueError("a frame folder is frames, not a spec; pass it with --frames")
    suffix = p.suffix.lower()
    if suffix in (".rbxmx", ".rbxm"):
        return load_rbxmx(p)
    if suffix not in (".json",):
        raise ValueError(f"unknown spec type {p.suffix!r}; use .json, .rbxmx, a frame folder or a video")
    data = json.loads(p.read_text(encoding="utf-8"))
    if "keyframes" in data:
        return clip_from_blender(data, p)
    if "keys" in data:
        return clip_from_product(data, p)
    raise ValueError("spec has neither 'keyframes' (Blender) nor 'keys' (engine) — not an animation spec")


def clip_from_blender(data, path):
    raw_keys = list(data.get("keyframes") or [])
    keys = []
    bone_names = {}
    root_bone = None
    for raw in raw_keys:
        bones = raw.get("bones") or {}
        pose = {}
        root = [0.0, 0.0, 0.0]
        for name, value in bones.items():
            joint = canonical_bone(name)
            if joint is None:
                continue
            bone_names.setdefault(joint, name)
            if not isinstance(value, dict):
                continue
            if "rot" in value:
                pose[joint] = _vec(value["rot"])
            if joint == "HumanoidRootPart" and "loc" in value:
                root = _vec(value["loc"])
                root_bone = name
        keys.append({
            "t": _num(raw.get("t", 0.0)),
            "ease": _ease(raw.get("ease", "inout")),
            "ease_raw": str(raw.get("ease", "inout")),
            "pose": pose,
            "root": root,
            "src": raw,
            "note": str(raw.get("_note", "")),
        })
    if not keys:
        raise ValueError("no keyframes in spec")
    keys.sort(key=lambda k: k["t"])
    last = keys[-1]["t"]
    duration = _num(data.get("duration", last), last) or last
    fps = int(_num(data.get("fps", 30), 30)) or 30
    if fps < 1 or fps > 240:
        fps = 30
    joints = sorted({j for k in keys for j in k["pose"]})
    return {
        "path": str(path),
        "schema": "blender",
        "raw": data,
        "name": str(data.get("name") or path.stem),
        "fps": fps,
        "duration": max(duration, last),
        "loop": bool(data.get("loop", False)),
        "keys": keys,
        "joints": joints,
        "bone_names": bone_names,
        "root_bone": root_bone,
        "intent": " ".join(str(data.get(k, "")) for k in ("intent", "_intent", "_design", "_calib")),
        "kind": "spec",
    }


def clip_from_product(data, path):
    raw_keys = list(data.get("keys") or [])
    keys = []
    for raw in raw_keys:
        pose = {}
        for joint, value in (raw.get("pose") or {}).items():
            j = canonical_bone(joint) or (joint if joint in R15 else None)
            if j:
                pose[j] = _vec(value)
        keys.append({
            "t": _num(raw.get("t", 0.0)),
            "ease": _ease(raw.get("ease", "inout")),
            "ease_raw": str(raw.get("ease", "inout")),
            "pose": pose,
            "root": _vec(raw.get("root", [0.0, 0.0, 0.0])),
            "src": raw,
            "note": str(raw.get("_note", "")),
        })
    if not keys:
        raise ValueError("no keys in spec")
    keys.sort(key=lambda k: k["t"])
    last = keys[-1]["t"]
    duration = _num(data.get("duration", last), last) or last
    fps = int(_num(data.get("fps", 30), 30)) or 30
    if fps < 1 or fps > 240:
        fps = 30
    joints = sorted({j for k in keys for j in k["pose"]})
    return {
        "path": str(path),
        "schema": "product",
        "raw": data,
        "name": str(data.get("name") or path.stem),
        "fps": fps,
        "duration": max(duration, last),
        "loop": bool(data.get("loop", False)),
        "keys": keys,
        "joints": joints,
        "bone_names": {j: j for j in joints},
        "root_bone": "HumanoidRootPart",
        "intent": " ".join(str(data.get(k, "")) for k in ("intent", "_intent", "_design")),
        "rig": str(data.get("rig", "R15")),
        "grounded": bool(data.get("grounded", True)),
        "locomotion": bool(data.get("locomotion", False)),
        "kind": "spec",
    }


def _ease(value):
    return EASE_ALIASES.get(str(value).strip().lower(), "inout")


_EASING_STYLE = {0: "linear", 1: "constant", 2: "elastic", 3: "inout", 4: "bounce", 5: "inout"}
_EASING_DIR = {0: "out", 1: "in", 2: "inout"}  # engine In decelerates; Out accelerates


def load_rbxmx(path):
    """Read a real KeyframeSequence .rbxmx into the engine spec shape."""
    import xml.etree.ElementTree as ET
    root = ET.fromstring(Path(path).read_text(encoding="utf-8"))
    seq = root.find(".//Item[@class='KeyframeSequence']")
    if seq is None:
        raise ValueError("no KeyframeSequence in the file")
    name = ""
    loop = False
    for prop in seq.findall("./Properties/*"):
        if prop.get("name") == "Name":
            name = prop.text or ""
        elif prop.get("name") == "Loop":
            loop = (prop.text or "").strip().lower() == "true"
    keys = []
    for frame in seq.findall("./Item[@class='Keyframe']"):
        t = 0.0
        ease = "inout"
        for prop in frame.findall("./Properties/*"):
            if prop.get("name") == "Time":
                t = _num(prop.text)
        pose = {}
        root_vec = [0.0, 0.0, 0.0]
        for item in frame.findall("./Item[@class='Pose']"):
            pose_name = ""
            values = {}
            style = 5
            direction = 2
            for prop in item.findall("./Properties/*"):
                if prop.tag == "CoordinateFrame":
                    for child in prop:
                        values[child.tag] = _num(child.text)
                    continue
                tag = prop.get("name") or prop.tag
                if tag == "Name":
                    pose_name = prop.text or ""
                elif tag in ("X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22"):
                    values[tag] = _num(prop.text)
                elif tag == "EasingStyle":
                    style = int(_num(prop.text, 5))
                elif tag == "EasingDirection":
                    direction = int(_num(prop.text, 2))
            if not pose_name:
                continue
            m = (
                (values.get("R00", 1.0), values.get("R01", 0.0), values.get("R02", 0.0)),
                (values.get("R10", 0.0), values.get("R11", 1.0), values.get("R12", 0.0)),
                (values.get("R20", 0.0), values.get("R21", 0.0), values.get("R22", 1.0)),
            )
            joint = canonical_bone(pose_name) or (pose_name if pose_name in R15 else None)
            if joint:
                pose[joint] = matrix_to_euler(m)
            if pose_name == "HumanoidRootPart":
                root_vec = [values.get("X", 0.0), values.get("Y", 0.0), values.get("Z", 0.0)]
        ease = _EASING_STYLE.get(style, "inout")
        if style in (3, 5):
            # Cubic (3) and CubicV2 (5) both carry a direction. Reading Cubic as
            # linear marked a real Studio punch TIM_LINEAR.
            ease = _EASING_DIR.get(direction, "inout")
        elif style == 0:
            ease = "linear"
        keys.append({
            "t": t, "ease": ease, "ease_raw": ease, "pose": pose,
            "root": root_vec, "src": None, "note": "",
        })
    if not keys:
        raise ValueError("no Keyframe items in the sequence")
    keys.sort(key=lambda k: k["t"])
    duration = keys[-1]["t"]
    joints = sorted({j for k in keys for j in k["pose"]})
    return {
        "path": str(path),
        "schema": "rbxmx",
        "raw": None,
        "name": name or Path(path).stem,
        "fps": 30,
        "duration": duration,
        "loop": loop,
        "keys": keys,
        "joints": joints,
        "bone_names": {j: j for j in joints},
        "root_bone": "HumanoidRootPart",
        "intent": "",
        "rig": "R15",
        "grounded": True,
        "locomotion": False,
        "kind": "spec",
    }


# ---------------------------------------------------------------------------
# sampling
# ---------------------------------------------------------------------------


def _rot_for_key(key, joints):
    return {j: euler_matrix(*key["pose"].get(j, (0.0, 0.0, 0.0))) for j in joints}


def key_rotations(clip):
    return [_rot_for_key(k, clip["joints"]) for k in clip["keys"]]


def sample_rotations(clip, t):
    keys = clip["keys"]
    joints = clip["joints"]
    if not keys:
        return {j: IDENT for j in joints}
    if t <= keys[0]["t"]:
        return _rot_for_key(keys[0], joints)
    if t >= keys[-1]["t"]:
        return _rot_for_key(keys[-1], joints)
    for i in range(len(keys) - 1):
        k0, k1 = keys[i], keys[i + 1]
        if k0["t"] <= t <= k1["t"]:
            span = k1["t"] - k0["t"]
            u = 0.0 if span <= EPS else (t - k0["t"]) / span
            e = ease_value(k1["ease"], u)
            a = _rot_for_key(k0, joints)
            b = _rot_for_key(k1, joints)
            return {j: slerp(a[j], b[j], e) for j in joints}
    return _rot_for_key(keys[-1], joints)


def sample_root(clip, t):
    keys = clip["keys"]
    if not keys:
        return (0.0, 0.0, 0.0)
    if t <= keys[0]["t"]:
        return tuple(keys[0]["root"])
    if t >= keys[-1]["t"]:
        return tuple(keys[-1]["root"])
    for i in range(len(keys) - 1):
        k0, k1 = keys[i], keys[i + 1]
        if k0["t"] <= t <= k1["t"]:
            span = k1["t"] - k0["t"]
            u = 0.0 if span <= EPS else (t - k0["t"]) / span
            e = ease_value(k1["ease"], u)
            return tuple(k0["root"][j] + (k1["root"][j] - k0["root"][j]) * e for j in range(3))
    return tuple(keys[-1]["root"])


def frame_count(clip):
    n = int(round(clip["duration"] * clip["fps"]))
    if clip["loop"]:
        n = max(n, 2)
    else:
        n = max(n + 1, 2)
    return n


def sample_clip(clip):
    n = frame_count(clip)
    frames = []
    prev = None
    for i in range(n):
        t = min(i / clip["fps"], clip["duration"])
        rots = sample_rotations(clip, t)
        speed = {}
        if prev is None:
            speed = {j: 0.0 for j in clip["joints"]}
        else:
            speed = {j: angle_between(prev[j], rots[j]) * clip["fps"] for j in clip["joints"]}
        frames.append({
            "frame": i, "t": t, "rots": rots, "speed": speed,
            "root": sample_root(clip, t),
            "max_speed": max(speed.values(), default=0.0),
        })
        prev = rots
    return frames


def world_of(rig, rots, root=(0.0, 0.0, 0.0)):
    out = {}
    for part, (parent, offset) in rig.items():
        local = rots.get(part, IDENT)
        if parent is None:
            out[part] = (local, tuple(float(offset[i]) + float(root[i]) for i in range(3)))
        else:
            pr, pt = out.get(parent, (IDENT, (0.0, 0.0, 0.0)))
            out[part] = (matmul(pr, local), matadd(matvec(pr, offset), pt))
    return out


def soles(world):
    out = {}
    for foot in ("LeftFoot", "RightFoot"):
        if foot not in world:
            continue
        rot, pos = world[foot]
        out[foot] = matadd(pos, matvec(rot, (0.0, -SOLE_DROP, 0.0)))
    return out


# ---------------------------------------------------------------------------
# findings and the review
# ---------------------------------------------------------------------------


def finding(code, severity, category, message, fix="", t=None, frame=None,
            joint=None, measured=None, limit=None, **extra):
    item = {
        "code": code,
        "severity": severity,
        "category": category,
        "message": message,
        "fix": fix,
    }
    if t is not None:
        item["t"] = round(float(t), 3)
    if frame is not None:
        item["frame"] = int(frame)
    if joint:
        item["joint"] = joint
    if measured is not None:
        item["measured"] = measured
    if limit is not None:
        item["limit"] = limit
    item.update(extra)
    return item


def is_strike(clip):
    text = " ".join([
        clip.get("name", ""),
        clip.get("intent", ""),
        " ".join(k.get("note", "") for k in clip["keys"]),
    ]).lower()
    return any(w in text for w in STRIKE_WORDS)


def max_axis_range(keys, joint):
    vals = [k["pose"].get(joint) for k in keys if joint in k["pose"]]
    if not vals:
        return None
    return max(max(v[i] for v in vals) - min(v[i] for v in vals) for i in range(3))


def analyze_clip(clip):
    """All spec-side checks. Returns findings and the numbers behind them."""
    findings = []
    keys = clip["keys"]
    joints = clip["joints"]
    fps = clip["fps"]
    duration = clip["duration"]
    rots = key_rotations(clip)
    frames = sample_clip(clip)
    strike = is_strike(clip)

    # A pose is not a clip. A strike needs guard, contact and recovery; a
    # two-key cut is the exact case the reeler ships by accident.
    if len(keys) < 2:
        findings.append(finding(
            "TIM_TOO_FEW_KEYS", "critical", "timing",
            f"the clip has {len(keys)} key(s); an animation needs at least a start and a pose",
            "add the missing keys; a one-pose clip is a still",
            measured=f"{len(keys)} keys", limit=">= 2",
        ))
    elif strike and len(keys) < 3:
        findings.append(finding(
            "TIM_TOO_FEW_KEYS", "critical", "timing",
            f"the strike has {len(keys)} keys; it needs a guard, a contact and a recovery",
            "add the missing beat; a strike is not a two-pose cut",
            measured=f"{len(keys)} keys", limit=">= 3 for a strike",
        ))
    if duration < 0.10 - EPS:
        findings.append(finding(
            "TIM_TOO_SHORT", "critical", "timing",
            f"the clip is {duration * 1000:.0f} ms long; too short for a 30 fps read",
            "give the move at least 0.10 s, or fold it into a larger clip",
            measured=f"{duration * 1000:.0f} ms", limit=">= 100 ms",
        ))

    core_joints = [j for j in joints if j in CORE]
    limb_joints = [j for j in joints if j not in CORE and j not in ROOT_JOINTS]

    segments = []
    for i in range(1, len(keys)):
        dt = keys[i]["t"] - keys[i - 1]["t"]
        deltas = {j: angle_between(rots[i - 1][j], rots[i][j]) for j in joints}
        limb_delta = max((deltas[j] for j in limb_joints), default=0.0)
        frozen = [j for j in core_joints if deltas.get(j, 0.0) < 3.0]
        seg_frames = [f for f in frames if keys[i - 1]["t"] < f["t"] <= keys[i]["t"] + EPS]
        max_frame_speed = max(
            (f["speed"].get(j, 0.0) for f in seg_frames for j in limb_joints),
            default=0.0,
        )
        worst_joint = max(limb_joints, key=lambda j: deltas.get(j, 0.0), default="")
        segments.append({
            "index": i - 1,
            "t0": keys[i - 1]["t"], "t1": keys[i]["t"], "dt": dt,
            "ease": keys[i]["ease"], "ease_raw": keys[i].get("ease_raw", keys[i]["ease"]),
            "deltas": deltas, "limb_delta": limb_delta,
            "limb_joint": worst_joint, "max_frame_speed": max_frame_speed,
            "frozen_core": frozen, "n_core": len(core_joints),
        })

    main_joint = ""
    main_delta = 0.0
    for j in limbs_or_all(limb_joints, joints):
        r = max_axis_range(keys, j)
        if r is not None and r > main_delta:
            main_joint, main_delta = j, r
    side = "Right" if "Right" in main_joint else ("Left" if "Left" in main_joint else "")

    peak_frame = max(frames, key=lambda f: max((f["speed"].get(j, 0.0) for j in limb_joints), default=0.0))
    peak_t = peak_frame["t"]
    peak_joint = max(limb_joints, key=lambda j: peak_frame["speed"].get(j, 0.0), default="")
    peak_speed = peak_frame["speed"].get(peak_joint, 0.0)
    # The action peak ignores the last 15% of the clip. Otherwise a two-frame
    # snap back to guard wins every "fastest" test and hides the guard/pose
    # checks, which must look at the contact, not the return.
    action_limit = duration - max(0.10, duration * 0.15)
    action_frames = [f for f in frames if f["t"] <= action_limit + EPS] or [peak_frame]
    action_frame = max(action_frames, key=lambda f: max((f["speed"].get(j, 0.0) for j in limb_joints), default=0.0))
    action_t = action_frame["t"]
    action_joint = max(limb_joints, key=lambda j: action_frame["speed"].get(j, 0.0), default="")
    action_speed = action_frame["speed"].get(action_joint, 0.0)
    # the fast band is CONTIGUOUS around the action peak; taking every fast
    # frame in the clip would include the whole windup and call it a contact.
    contact_window = 0.0
    if action_speed > 0:
        ai = action_frame["frame"]
        lo = hi = ai
        while lo > 0 and frames[lo - 1]["speed"].get(action_joint, 0.0) >= 0.60 * action_speed:
            lo -= 1
        while hi < len(frames) - 1 and frames[hi + 1]["speed"].get(action_joint, 0.0) >= 0.60 * action_speed:
            hi += 1
        contact_window = frames[hi]["t"] - frames[lo]["t"]

    first_last = max((angle_between(rots[0][j], rots[-1][j]) for j in joints), default=0.0)

    stats = {
        "duration": round(duration, 3), "fps": fps, "keys": len(keys),
        "frames": len(frames), "joints": len(joints), "strike": strike,
        "main_joint": main_joint, "main_range": round(main_delta, 1),
        "peak_t": round(peak_t, 3), "peak_joint": peak_joint,
        "peak_speed": round(peak_speed, 1),
        "action_peak_t": round(action_t, 3), "action_peak_joint": action_joint,
        "action_peak_speed": round(action_speed, 1),
        "contact_window": round(contact_window, 3),
        "first_last_delta": round(first_last, 1),
        "segments": [{k: v for k, v in s.items() if k not in ("deltas",)} for s in segments],
    }

    # ---- timing ---------------------------------------------------------
    if len(segments) >= 2:
        linear = [s for s in segments if s["ease"] == "linear"]
        if len(linear) == len(segments):
            findings.append(finding(
                "TIM_LINEAR", "warning", "timing",
                f"all {len(segments)} segments are linear; every pose arrives at the same speed "
                f"and the strike does not snap",
                "give the contact segment 'out' and the segment before it 'in'",
                measured="linear", limit="mixed ease",
            ))
        elif len(linear) >= max(2, math.ceil(len(segments) * 0.6)):
            findings.append(finding(
                "TIM_MOSTLY_LINEAR", "info", "timing",
                f"{len(linear)} of {len(segments)} segments are linear",
                "ease the contact and the recovery",
                measured=f"{len(linear)}/{len(segments)}", limit="<60%",
            ))
        dts = [s["dt"] for s in segments if s["dt"] > EPS]
        if len(dts) >= 4 and not clip.get("locomotion", False):
            mean = sum(dts) / len(dts)
            cv = (statistics.pstdev(dts) / mean) if mean else 0.0
            if cv < 0.10:
                findings.append(finding(
                    "TIM_METRONOME", "warning", "timing",
                    f"the {len(dts)} segments are almost equal in length (spread {cv*100:.0f}%); "
                    f"the clip has no fast or slow beat",
                    "shorten the contact segment and give the anticipation and recovery more time",
                    measured=f"{cv*100:.0f}% spread", limit="12%",
                ))
        if len(keys) >= 2:
            last_dt = keys[-1]["t"] - keys[-2]["t"]
            last_delta = max((angle_between(rots[-2][j], rots[-1][j]) for j in joints), default=0.0)
            if last_dt < 0.04 and last_delta > 20:
                findings.append(finding(
                    "TRANS_LAST_KEY", "critical", "transition",
                    f"the last key is {last_dt*fps:.1f} frames after the one before it and moves "
                    f"{last_delta:.0f} deg; the final pose is a teleport",
                    "move the last key one or two frames later, or drop it and hold the pose",
                    t=keys[-1]["t"], frame=int(round(keys[-1]["t"] * fps)),
                    measured=f"{last_dt*fps:.1f} frames", limit="2 frames",
                ))
            elif strike and last_dt < SNAP_DT and last_delta > SNAP_DELTA and first_last < 8.0:
                findings.append(finding(
                    "TIM_SNAP_BACK", "critical", "timing",
                    f"the clip returns to its guard {last_dt*1000:.0f} ms after the contact at "
                    f"{keys[-2]['t']:.2f}s ({last_dt*fps:.1f} frames, {last_delta:.0f} deg); "
                    f"the strike has no follow-through",
                    "add a recovery key and move the guard 0.15 s later; keep the last pose equal to the first",
                    t=keys[-2]["t"], frame=int(round(keys[-2]["t"] * fps)),
                    joint=main_joint, measured=f"{last_dt*fps:.1f} frames",
                    limit=">= 0.12 s",
                ))
        if strike and len(keys) >= 3:
            first_span = keys[1]["t"] - keys[0]["t"]
            if first_span < 0.06 and duration >= 0.3:
                findings.append(finding(
                    "TIM_NO_ANTICIPATION", "warning", "timing",
                    f"the first move takes {first_span*1000:.0f} ms; the anticipation is skipped",
                    "coil away from the target for 3-5 frames before the contact",
                    t=keys[1]["t"], measured=f"{first_span*1000:.0f} ms", limit=">= 60 ms",
                ))

    # ---- stiffness ------------------------------------------------------
    for s in segments:
        if (s["dt"] >= STIFF_CORE_DT and s["limb_delta"] >= STIFF_CORE_LIMB
                and s["n_core"] and len(s["frozen_core"]) >= math.ceil(s["n_core"] * STIFF_CORE_FROZEN)):
            severity = "critical" if s["dt"] >= 0.20 else "warning"
            names = ", ".join(s["frozen_core"])
            findings.append(finding(
                "STIFF_CORE", severity, "stiffness",
                f"{len(s['frozen_core'])} of {s['n_core']} core joints ({names}) hold still for "
                f"{s['dt']:.2f} s while {s['limb_joint']} travels {s['limb_delta']:.0f} deg; "
                f"the body reads as one block",
                "add lean and counter-twist to the torso over the strike, then let the head follow",
                t=s["t0"], frame=int(round(s["t0"] * fps)), joint=s["limb_joint"],
                measured=f"{len(s['frozen_core'])}/{s['n_core']} frozen",
                limit=f"< {math.ceil(s['n_core'] * STIFF_CORE_FROZEN)} of {s['n_core']}",
                seg=s["index"],
            ))

    core_range = max((max_axis_range(keys, j) or 0.0 for j in core_joints), default=0.0)
    limb_range = max((max_axis_range(keys, j) or 0.0 for j in limb_joints), default=0.0)
    if core_range < 6.0 and limb_range > 60.0:
        findings.append(finding(
            "STIFF_BODY", "critical", "stiffness",
            f"the torso and head move at most {core_range:.1f} deg while a limb travels "
            f"{limb_range:.0f} deg; the body does not react to its own action",
            "lean the upper body into the move and counter-rotate the head",
            measured=f"{core_range:.1f} deg core", limit=">= 6 deg",
        ))

    if strike and main_joint in LEG_JOINTS and side and len(keys) >= 3:
        support = "Left" if side == "Right" else "Right"
        peak_idx = min((i for i, k in enumerate(keys) if k["t"] >= action_t - 1e-6),
                       default=len(keys) - 1)
        start = min(1, peak_idx)
        support_range = 0.0
        for joint in (f"{support}UpperLeg", f"{support}LowerLeg", f"{support}Foot"):
            r = max_axis_range(keys[start:peak_idx + 1], joint)
            if r is not None:
                support_range = max(support_range, r)
        lean_joint = "UpperTorso" if "UpperTorso" in joints else ("LowerTorso" if "LowerTorso" in joints else "")
        lean_range = max_axis_range(keys[start:peak_idx + 1], lean_joint) if lean_joint else 0.0
        if support_range < SUPPORT_RANGE and (lean_range or 0.0) < LEAN_RANGE:
            findings.append(finding(
                "STIFF_SUPPORT", "warning", "stiffness",
                f"the support leg ({support}) moves {support_range:.1f} deg and the torso leans "
                f"{lean_range or 0.0:.1f} deg from the coil to the contact; the whole body balances "
                f"on one straight leg",
                "bend the support knee 5-8 deg and counter-rotate its ankle to keep the sole flat",
                t=keys[start]["t"], joint=f"{support}UpperLeg",
                measured=f"support {support_range:.1f} deg, lean {lean_range or 0.0:.1f} deg",
                limit=">= 4 / 5 deg", side=support,
            ))

    # ---- pose -----------------------------------------------------------
    if strike and action_speed > 0 and joints:
        # the pose to judge is the destination of the peak segment: the contact,
        # not the chamber the motion accelerates out of.
        guard_key = next((k for k in keys if k["t"] >= action_t - 1e-6), keys[-1])
        upper = [guard_key["pose"].get(j, [0.0, 0.0, 0.0])[0]
                 for j in ("LeftUpperArm", "RightUpperArm") if j in joints]
        lower = [guard_key["pose"].get(j, [0.0, 0.0, 0.0])[0]
                 for j in ("LeftLowerArm", "RightLowerArm") if j in joints]
        if len(upper) == 2 and len(lower) == 2 and all(abs(v) <= 18 for v in upper) and all(abs(v) <= 25 for v in lower):
            findings.append(finding(
                "POSE_GUARD_DOWN", "warning", "pose",
                f"at the contact ({guard_key['t']:.2f}s) both arms hang near 0 deg "
                f"(upper {upper[0]:.0f}/{upper[1]:.0f}, lower {lower[0]:.0f}/{lower[1]:.0f}); "
                f"the guard is dropped",
                "copy the guard arms from the first key into the contact, or keep one fist at the chin",
                t=guard_key["t"], frame=int(round(guard_key["t"] * fps)),
                measured=f"upper {upper[0]:.0f}/{upper[1]:.0f}, lower {lower[0]:.0f}/{lower[1]:.0f}",
                limit="both arms near 0",
            ))

    for k in keys:
        for j, v in k["pose"].items():
            if max(abs(x) for x in v) > OVEREXTEND:
                findings.append(finding(
                    "POSE_OVEREXTEND", "warning", "pose",
                    f"{j} is at {max(abs(x) for x in v):.0f} deg at {k['t']:.2f}s; past the usable range",
                    "pull the joint back toward 150 deg or move the arc to another axis",
                    t=k["t"], joint=j, measured=f"{max(abs(x) for x in v):.0f} deg",
                    limit=f"<= {OVEREXTEND:.0f} deg",
                ))
                break

    # ---- transitions ----------------------------------------------------
    for s in segments:
        if s["max_frame_speed"] > POP_FAIL:
            findings.append(finding(
                "TRANS_POP", "critical", "transition",
                f"{s['limb_joint']} moves {s['limb_delta']:.0f} deg in {s['dt']:.2f} s "
                f"(peak {s['max_frame_speed']:.0f} deg/s); the pose pops in one or two frames",
                "spread the segment over more frames, or add a breakdown key halfway",
                t=s["t0"], frame=int(round(s["t0"] * fps)), joint=s["limb_joint"],
                measured=f"{s['max_frame_speed']:.0f} deg/s", limit=f"< {POP_FAIL:.0f}",
            ))
        elif s["max_frame_speed"] > POP_WARN:
            findings.append(finding(
                "TRANS_FAST", "warning", "transition",
                f"{s['limb_joint']} peaks at {s['max_frame_speed']:.0f} deg/s in this segment "
                f"({s['dt']:.2f} s); fast, and on a heavy move it can read as a snap",
                "check the contact sheet; if it pops, add 1-2 frames",
                t=s["t0"], joint=s["limb_joint"],
                measured=f"{s['max_frame_speed']:.0f} deg/s", limit=f"< {POP_WARN:.0f}",
            ))
        if all(v < 1.0 for v in s["deltas"].values()):
            findings.append(finding(
                "TRANS_DUPLICATE", "info", "transition",
                f"the key at {s['t1']:.2f}s is identical to the one before it; it adds no pose",
                "remove it or change the pose",
                t=s["t1"],
            ))

    if clip["loop"] and len(keys) >= 2:
        if first_last > LOOP_FAIL:
            findings.append(finding(
                "TRANS_LOOP_SEAM", "critical", "transition",
                f"the loop seam is {first_last:.1f} deg; the first and last poses differ",
                "copy the first pose onto the last key at t = duration",
                t=keys[-1]["t"], measured=f"{first_last:.1f} deg", limit=f"<= {LOOP_FAIL:.0f} deg",
            ))
        elif first_last > LOOP_WARN:
            findings.append(finding(
                "TRANS_LOOP_SEAM", "warning", "transition",
                f"the loop seam is {first_last:.1f} deg",
                "copy the first pose onto the last key",
                t=keys[-1]["t"], measured=f"{first_last:.1f} deg", limit=f"<= {LOOP_WARN:.0f} deg",
            ))

    # ---- the engine-side ground checks (product spec only) -------------
    fk = None
    if clip["schema"] == "product" and clip.get("rig", "R15") == "R15":
        fk = fk_metrics(clip, frames)
        findings.extend(fk["findings"])
        stats["fk"] = {k: v for k, v in fk.items() if k != "findings"}

    return {
        "clip": clip,
        "findings": findings,
        "stats": stats,
        "frames": frames,
        "fk": fk,
    }


def limbs_or_all(limb_joints, joints):
    return limb_joints or joints


def fk_metrics(clip, frames):
    """Feet, balance and knee direction for the engine-native R15 skeleton."""
    findings = []
    data = []
    for f in frames:
        world = world_of(R15, f["rots"], f["root"])
        sole = soles(world)
        data.append({"frame": f["frame"], "t": f["t"], "world": world, "soles": sole, "speed": f["max_speed"]})

    feet = ("LeftFoot", "RightFoot")
    lowest = min((pos[1], foot, d["frame"]) for d in data for foot, pos in d["soles"].items())
    highest = max(pos[1] for d in data for pos in d["soles"].values())

    runs = {foot: [] for foot in feet}
    open_runs = {foot: [] for foot in feet}
    for d in data:
        for foot in feet:
            if d["soles"][foot][1] <= 0.06:
                open_runs[foot].append((d["frame"], d["t"], d["soles"][foot]))
            elif open_runs[foot]:
                runs[foot].append(open_runs[foot])
                open_runs[foot] = []
    for foot in feet:
        if open_runs[foot]:
            runs[foot].append(open_runs[foot])

    contact = {}
    max_travel = 0.0
    for foot in feet:
        travels = [math.hypot(run[0][2][0] - run[-1][2][0], run[0][2][2] - run[-1][2][2]) for run in runs[foot]]
        peak = max(travels, default=0.0)
        max_travel = max(max_travel, peak)
        contact[foot] = {
            "runs": len(runs[foot]),
            "longest": round(max((len(r) for r in runs[foot]), default=0) / clip["fps"], 2),
            "travel": round(peak, 3),
        }

    if lowest[0] < -0.06:
        findings.append(finding(
            "POSE_FLOOR", "critical", "pose",
            f"{lowest[1]} goes {abs(lowest[0]):.2f} studs through the floor at frame {lowest[2]}",
            "raise the root or straighten the support leg until the lowest sole is 0.00",
            frame=lowest[2], joint=lowest[1], measured=f"{lowest[0]:+.2f} studs", limit=">= -0.06",
        ))
    elif clip.get("grounded", True) and lowest[0] > 0.10:
        findings.append(finding(
            "POSE_FLOATING", "warning", "pose",
            f"the lowest sole is {lowest[0]:.2f} studs above the ground for the whole clip",
            "drop the root until a sole touches at 0.00",
            frame=lowest[2], measured=f"{lowest[0]:+.2f} studs", limit="<= 0.10",
        ))
    if not clip.get("locomotion", False) and max_travel > 0.25:
        findings.append(finding(
            "POSE_SLIDE", "warning", "pose",
            f"a planted foot slides {max_travel:.2f} studs; the character glides",
            "counter-rotate the support ankle or reduce the hip twist",
            measured=f"{max_travel:.2f} studs", limit="<= 0.25",
        ))

    # knee direction: a knee bends the shin BACK from the thigh, never forward.
    # Locomotion cycles and low lifts are excluded: a run's trailing shin is not
    # an inverted knee, and a false red here costs more than the check is worth.
    knee_bad = []
    if not clip.get("locomotion", False):
        for d in data:
            world = d["world"]
            for side in ("Left", "Right"):
                hip = world[f"{side}UpperLeg"][1]
                knee = world[f"{side}LowerLeg"][1]
                ankle = world[f"{side}Foot"][1]
                thigh = (knee[0] - hip[0], knee[1] - hip[1], knee[2] - hip[2])
                shin = (ankle[0] - knee[0], ankle[1] - knee[1], ankle[2] - knee[2])
                lt = math.sqrt(sum(v * v for v in thigh)) or 1.0
                ls = math.sqrt(sum(v * v for v in shin)) or 1.0
                dot = max(-1.0, min(1.0, sum(thigh[i] * shin[i] for i in range(3)) / (lt * ls)))
                bend = math.degrees(math.acos(dot))
                lift = math.degrees(math.acos(max(-1.0, min(1.0, -thigh[1] / lt))))
                if bend < 20 or lift < 55:
                    continue
                t = (thigh[0] / lt, thigh[1] / lt, thigh[2] / lt)
                dot_s = sum(shin[i] * t[i] for i in range(3)) / ls
                dev = (shin[0] / ls - t[0] * dot_s, shin[1] / ls - t[1] * dot_s, shin[2] / ls - t[2] * dot_s)
                fwd = (0.0, 0.0, -1.0)
                fd = sum(fwd[i] * t[i] for i in range(3))
                f = (fwd[0] - t[0] * fd, fwd[1] - t[1] * fd, fwd[2] - t[2] * fd)
                lf = math.sqrt(sum(v * v for v in f)) or 1.0
                f = (f[0] / lf, f[1] / lf, f[2] / lf)
                forward_dev = sum(dev[i] * f[i] for i in range(3))
                if forward_dev > 0.25:
                    knee_bad.append((bend, side, d["frame"], d["t"], lift))
    if knee_bad:
        bend, side, frame, t, lift = max(knee_bad)
        findings.append(finding(
            "POSE_KNEE", "warning", "pose",
            f"{side} knee bends {bend:.0f} deg the wrong way at frame {frame} "
            f"(thigh lifted {lift:.0f} deg)",
            "flip the shin to bend behind the thigh, then counter-rotate the foot",
            t=t, frame=frame, joint=f"{side}LowerLeg",
            measured=f"{bend:.0f} deg forward", limit="bend backward",
        ))

    # balance: hold the centre of mass over the feet; a strike may leave it briefly
    weights = {
        "LowerTorso": 0.30, "UpperTorso": 0.25, "Head": 0.15,
        "LeftUpperArm": 0.05, "RightUpperArm": 0.05,
        "LeftUpperLeg": 0.08, "RightUpperLeg": 0.08,
        "LeftLowerLeg": 0.02, "RightLowerLeg": 0.02,
    }
    worst = None
    for d in data:
        if d["speed"] > 80:
            continue
        planted = [p for foot, p in d["soles"].items() if p[1] <= 0.12]
        if not planted:
            continue
        x0, x1 = min(p[0] for p in planted), max(p[0] for p in planted)
        z0, z1 = min(p[2] for p in planted), max(p[2] for p in planted)
        if len(planted) == 1:
            x0, x1, z0, z1 = x0 - 0.25, x1 + 0.25, z0 - 0.25, z1 + 0.25
        else:
            x0, x1, z0, z1 = x0 - 0.12, x1 + 0.12, z0 - 0.12, z1 + 0.12
        cx = sum(d["world"][j][1][0] * w for j, w in weights.items()) / sum(weights.values())
        cz = sum(d["world"][j][1][2] * w for j, w in weights.items()) / sum(weights.values())
        dx = max(x0 - cx, cx - x1, 0.0)
        dz = max(z0 - cz, cz - z1, 0.0)
        out = math.hypot(dx, dz)
        if out > 0.45 and (worst is None or out > worst[0]):
            worst = (out, d["frame"], d["t"])
    if worst:
        findings.append(finding(
            "POSE_BALANCE", "warning", "pose",
            f"the centre of mass is {worst[0]:.2f} studs outside the feet at frame {worst[1]} "
            f"while the pose holds",
            "widen the stance, lean the torso back over the support, or lift the foot sooner",
            frame=worst[1], t=worst[2], measured=f"{worst[0]:.2f} studs", limit="<= 0.45",
        ))

    return {
        "lowest_sole": round(lowest[0], 3),
        "lowest_foot": lowest[1],
        "lowest_frame": lowest[2],
        "highest_sole": round(highest, 3),
        "contact": contact,
        "max_travel": round(max_travel, 3),
        "findings": findings,
    }


# ---------------------------------------------------------------------------
# frames
# ---------------------------------------------------------------------------


def _pil():
    try:
        from PIL import Image, ImageDraw, ImageFont
    except ImportError as exc:  # pragma: no cover - message is the feature
        raise SystemExit(
            "frame review needs Pillow:  py -m pip install pillow\n"
            "(spec-only review works without it)"
        ) from exc
    return Image, ImageDraw, ImageFont


def _natural(name):
    text = Path(name).name
    return [int(t) if t.isdigit() else t.lower() for t in re.split(r"(\d+)", text)]


def image_files(folder):
    p = Path(folder)
    if not p.is_dir():
        raise ValueError(f"not a frame folder: {folder}")
    exts = {".png", ".jpg", ".jpeg", ".webp"}
    files = [f for f in p.iterdir() if f.suffix.lower() in exts]
    if not files:
        raise ValueError(f"no images in {folder}")
    return sorted(files, key=_natural)


def parse_bg(value):
    if value is None or str(value).lower() in ("auto", ""):
        return None
    text = str(value).strip().lower()
    if text in ("alpha", "none"):
        return "alpha"
    text = text.lstrip("#")
    if len(text) == 3:
        text = "".join(c * 2 for c in text)
    if len(text) != 6:
        raise ValueError(f"bad background colour {value!r}; use #RRGGBB or auto")
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


def frame_mask(path, bg=None, max_width=320):
    """Return a mask and geometry for one frame, at a reduced size."""
    Image, _, _ = _pil()
    im = Image.open(path)
    has_alpha = im.mode in ("RGBA", "LA") or (im.mode == "P" and "transparency" in im.info)
    im = im.convert("RGBA")
    orig_w, orig_h = im.size
    scale = min(1.0, max_width / max(1, orig_w))
    if scale < 1.0:
        im = im.resize((max(1, int(orig_w * scale)), max(1, int(orig_h * scale))), Image.BILINEAR)
    w, h = im.size
    px = im.load()

    if bg == "alpha" or (bg is None and has_alpha):
        alpha = [px[x, y][3] for y in range(h) for x in range(w)]
        if max(alpha) > 16 and min(alpha) < 200:
            mask = bytearray(1 if px[x, y][3] > 8 else 0 for y in range(h) for x in range(w))
        else:
            bg = None
            mask = None
    else:
        mask = None

    if mask is None:
        if bg is None:
            corners = [px[1, 1], px[w - 2, 1], px[1, h - 2], px[w - 2, h - 2]]
            bg = tuple(sum(c[i] for c in corners) // 4 for i in range(3))
        mask = bytearray(w * h)
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a <= 8:
                    continue
                if abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2]) > 38:
                    mask[y * w + x] = 1

    xs, ys = [], []
    for y in range(h):
        row = y * w
        for x in range(w):
            if mask[row + x]:
                xs.append(x)
                ys.append(y)
    if not xs:
        raise ValueError(f"no character pixels in {path}; set --bg #RRGGBB")

    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    area = len(xs)
    cx = sum(xs) / area
    cy = sum(ys) / area
    cut = y0 + max(1, (y1 - y0) * 0.22)
    head = [x for x, y in zip(xs, ys) if y <= cut]
    head_x = sum(head) / len(head) if head else cx
    return {
        "mask": mask, "w": w, "h": h, "scale": scale,
        "orig_w": orig_w, "orig_h": orig_h,
        "bbox": (x0, y0, x1, y1), "area": area,
        "cx": cx, "cy": cy, "head_x": head_x,
        "width": x1 - x0 + 1, "height": y1 - y0 + 1,
        "head_pixels": len(head),
    }


def iou(a, b):
    inter = uni = 0
    for x, y in zip(a, b):
        if x or y:
            uni += 1
            if x and y:
                inter += 1
    return inter / uni if uni else 0.0


def analyze_frames(folder, fps=30, bg=None, max_frames=120):
    all_files = image_files(folder)
    indices = list(range(len(all_files)))
    if len(all_files) > max_frames:
        step = (len(all_files) - 1) / (max_frames - 1)
        indices = [int(round(i * step)) for i in range(max_frames)]
    rows = []
    prev = None
    for sample, src_i in enumerate(indices):
        f = all_files[src_i]
        m = frame_mask(f, bg)
        row = {k: v for k, v in m.items() if k != "mask"}
        row["file"] = f.name
        row["index"] = src_i
        row["sample"] = sample
        row["t"] = src_i / fps if src_i else 0.0
        if prev is not None:
            row["iou"] = round(iou(prev["mask"], m["mask"]), 3)
            row["jump"] = round(math.hypot(m["cx"] - prev["cx"], m["cy"] - prev["cy"]), 2)
            row["dhead"] = round(m["head_x"] - prev["head_x"], 2)
        else:
            row["iou"] = 1.0
            row["jump"] = 0.0
            row["dhead"] = 0.0
        rows.append(row)
        prev = m

    findings = []
    n = len(rows)
    body_h = statistics.median([r["height"] for r in rows]) or 1.0
    jumps = [r["jump"] for r in rows[1:]] or [0.0]
    median_jump = statistics.median(jumps)
    width = rows[0]["orig_w"]
    scale = rows[0]["scale"] or 1.0

    if n < FRAME_COUNT_MIN:
        findings.append(finding(
            "FRAME_COUNT", "critical", "transition",
            f"only {n} frame(s); a clip needs at least {FRAME_COUNT_MIN} frames to review",
            "render the full clip at 30 fps, not a still",
            measured=f"{n} frames", limit=f">= {FRAME_COUNT_MIN}",
        ))

    # a pop is a one-frame jump that dwarfs its neighbours and changes the silhouette
    worst_pop = None
    for i in range(1, n):
        r = rows[i]
        if r["jump"] >= FRAME_POP_BODY * body_h and r["jump"] > 3.0 * max(median_jump, 0.8) and r["iou"] < FRAME_POP_IOU:
            if worst_pop is None or r["jump"] > worst_pop[0]:
                worst_pop = (r["jump"], i, r["t"], r["iou"])
    if worst_pop:
        jump, i, t, overlap = worst_pop
        severity = "critical" if (jump >= FRAME_POP_BODY_FAIL * body_h or overlap < FRAME_IOU_FAIL) else "warning"
        findings.append(finding(
            "FRAME_POP", severity, "transition",
            f"frame {rows[i]['index']} jumps {jump:.0f} px ({jump/body_h*100:.1f}% of body height) in one frame, "
            f"with only {overlap*100:.0f}% overlap with the frame before; the pose pops",
            "find the key on either side of this frame and spread the change over 2-3 frames",
            frame=rows[i]["index"], t=t, measured=f"{jump:.0f} px / IoU {overlap:.2f}",
            limit=f"< {FRAME_POP_BODY*body_h:.0f} px & {FRAME_POP_IOU}",
        ))

    # a frozen body: the head axis holds while the silhouette changes a lot.
    # Prefer the tightest such run over the longest: a whole-clip window that
    # includes the snap is true but says less than the 15 frames where it holds.
    candidates = []
    for start in range(0, max(1, n - 5)):
        for end in range(start + 5, n):
            window = rows[start:end + 1]
            hx = (max(r["head_x"] for r in window) - min(r["head_x"] for r in window)) / scale
            wd = (max(r["width"] for r in window) - min(r["width"] for r in window)) / scale
            if hx <= FRAME_STIFF_HEAD * width and wd >= FRAME_STIFF_WIDTH * width:
                candidates.append((start, end, hx, wd))
    best = max(candidates, key=lambda c: (c[1] - c[0] + 1) / (1.0 + c[2]), default=None)
    if best:
        start, end, hx, wd = best
        findings.append(finding(
            "STIFF_FRAMES", "critical" if (end - start) >= 7 else "warning", "stiffness",
            f"the head axis moves {hx:.1f} px across frames {rows[start]['index']}-{rows[end]['index']} "
            f"while the silhouette changes {wd:.0f} px; the body holds one block and only the limb moves",
            "move the torso and head over this run; onion-skin these frames and find the still joint",
            frame=rows[start]["index"], t=rows[start]["t"], measured=f"head {hx:.1f} px, width {wd:.0f} px",
            limit=f"head > {FRAME_STIFF_HEAD*width:.0f} px",
            frames=[rows[start]["index"], rows[end]["index"]],
        ))

    travel = sum(max(0.0, r["jump"]) for r in rows[1:]) / scale
    if n >= 5 and travel < rows[0]["orig_h"] * 0.01 and (max(r["width"] for r in rows) - min(r["width"] for r in rows)) / scale < width * 0.05:
        findings.append(finding(
            "STILL_CLIP", "critical", "stiffness",
            f"the whole clip moves {travel:.0f} px; it is a still pose, not an animation",
            "check the render actually sampled the animation",
            measured=f"{travel:.0f} px travel", limit="moving pose",
        ))

    return {
        "folder": str(folder),
        "count": n,
        "fps": fps,
        "width": width,
        "height": rows[0]["orig_h"],
        "body_height": round(body_h, 1),
        "rows": rows,
        "findings": findings,
        "median_jump": round(median_jump, 2),
        "travel": round(travel, 0),
    }


def video_frames(path, fps=30, workdir=None):
    """Extract a video into a temp frame folder; returns (folder, tempdir)."""
    target = Path(workdir or tempfile.mkdtemp(prefix="critic-video-"))
    target.mkdir(parents=True, exist_ok=True)
    cmd = ["ffmpeg", "-v", "error", "-y", "-i", str(path), "-vf", f"fps={fps}",
           str(target / "f_%04d.jpg")]
    try:
        subprocess.run(cmd, check=True)
    except FileNotFoundError as exc:
        raise SystemExit("video review needs ffmpeg on PATH") from exc
    except subprocess.CalledProcessError as exc:
        raise SystemExit(f"ffmpeg could not read {path}") from exc
    return str(target), str(target)


# ---------------------------------------------------------------------------
# scoring, report and sheet
# ---------------------------------------------------------------------------


def review(clip, frame_data=None):
    spec = analyze_clip(clip)
    findings = list(spec["findings"])
    if frame_data:
        findings.extend(frame_data["findings"])
    severity = {"critical": 0, "warning": 1, "info": 2}
    findings.sort(key=lambda f: (severity.get(f["severity"], 9), f.get("t", 0.0), f["code"]))
    counts = {
        "critical": sum(1 for f in findings if f["severity"] == "critical"),
        "warning": sum(1 for f in findings if f["severity"] == "warning"),
        "info": sum(1 for f in findings if f["severity"] == "info"),
    }
    score = max(0, 100 - sum(PENALTY[f["severity"]] for f in findings))
    categories = {}
    for cat in ("stiffness", "pose", "timing", "transition"):
        mine = [f for f in findings if f["category"] == cat]
        if any(f["severity"] == "critical" for f in mine):
            categories[cat] = "FAIL"
        elif any(f["severity"] == "warning" for f in mine):
            categories[cat] = "NOTE"
        else:
            categories[cat] = "OK"
    if counts["critical"] >= 2 or score < REVISE_SCORE:
        verdict = "NOT READY"
    elif counts["critical"] or score < PASS_SCORE:
        verdict = "REVISE"
    else:
        verdict = "PASS"
    notes = []
    if clip["schema"] == "rbxmx":
        notes.append("read from .rbxmx; the critic judges the shipped KeyframeSequence")
    if not frame_data:
        notes.append("no frames: silhouette, balance and one-frame pops were not checked; render and re-run with --frames")
    if clip["schema"] != "product":
        notes.append("pose limits (floor, slide, knee) are checked only on the engine-native R15 spec")
    if not spec["stats"]["strike"]:
        notes.append("not recognised as a strike; strike-only checks (guard, snap-back, support) were skipped")
    return {
        "input": clip["path"],
        "name": clip["name"],
        "schema": clip["schema"],
        "score": score,
        "verdict": verdict,
        "counts": counts,
        "categories": categories,
        "findings": findings,
        "stats": spec["stats"],
        "fk": spec["fk"],
        "frames": frame_data,
        "notes": notes,
    }


def write_review(data, out_dir, sheet_path=None):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    payload = dict(data)
    if payload.get("frames"):
        payload["frames"] = {k: v for k, v in payload["frames"].items() if k != "findings"}
    (out / "review.json").write_text(json.dumps(payload, indent=2), encoding="utf-8")
    (out / "report.md").write_text(report_markdown(data, sheet_path), encoding="utf-8")
    return out


def report_markdown(data, sheet_path=None):
    lines = []
    lines.append(f"# Critic — {data['name']}")
    lines.append("")
    lines.append(f"**{data['score']} / 100 · {data['verdict']}**  ")
    lines.append(f"`{data['input']}` · {data['schema']} · {data['stats']['duration']:.2f} s · "
                 f"{data['stats']['fps']} fps · {data['stats']['keys']} keys · "
                 f"{data['stats']['frames']} frames sampled")
    lines.append("")
    lines.append("| Check | Status |")
    lines.append("|---|---|")
    for cat, status in data["categories"].items():
        lines.append(f"| {cat} | {status} |")
    lines.append("")
    if sheet_path:
        lines.append(f"![contact sheet]({Path(sheet_path).name})")
        lines.append("")
    lines.append("## Findings")
    lines.append("")
    if not data["findings"]:
        lines.append("No findings. The clip passes the rules, not necessarily the taste test.")
    else:
        lines.append("| # | Severity | Code | At | Measured | Limit | What | Fix |")
        lines.append("|---|---|---|---|---|---|---|---|")
        for i, f in enumerate(data["findings"], 1):
            at = []
            if "t" in f:
                at.append(f"{f['t']:.2f}s")
            if "frame" in f:
                at.append(f"f{f['frame']}")
            lines.append(
                f"| {i} | {f['severity'].upper()} | `{f['code']}` | {' '.join(at)} | "
                f"{f.get('measured', '')} | {f.get('limit', '')} | {f['message']} | {f.get('fix', '')} |"
            )
    lines.append("")
    lines.append("## Numbers")
    lines.append("")
    st = data["stats"]
    if "main_joint" in st:
        lines.append(f"- main joint: `{st['main_joint']}` ({st['main_range']} deg range)")
        lines.append(f"- fastest: `{st['peak_joint']}` at {st['peak_t']:.2f}s, {st['peak_speed']:.0f} deg/s")
        if "action_peak_t" in st:
            lines.append(f"- action peak (before the last 15%): `{st['action_peak_joint']}` at {st['action_peak_t']:.2f}s, {st['action_peak_speed']:.0f} deg/s")
        lines.append(f"- fast band (60% of the action peak): {st['contact_window']:.2f}s")
        lines.append(f"- first to last pose: {st['first_last_delta']:.1f} deg")
    if data.get("frames"):
        fr = data["frames"]
        lines.append(f"- frames: {fr['count']} at {fr['fps']} fps, {fr['width']}x{fr['height']}, "
                     f"median step {fr['median_jump']} px")
    if data.get("fk"):
        fk = data["fk"]
        lines.append(f"- lowest sole: {fk['lowest_sole']:+.2f} studs ({fk['lowest_foot']}, f{fk['lowest_frame']})")
        lines.append(f"- planted-foot travel: {fk['max_travel']:.2f} studs")
    lines.append("")
    if data["notes"]:
        lines.append("## Limits")
        lines.append("")
        for note in data["notes"]:
            lines.append(f"- {note}")
        lines.append("")
    lines.append("## The rule this file stands on")
    lines.append("")
    lines.append("The critic measures what is measurable: timing, joint travel, silhouette, contact. "
                 "It cannot know the action was the right one. Look at the sheet and the clip before "
                 "you call it done. Never lower a threshold to turn a red line green; fix the animation.")
    lines.append("")
    return "\n".join(lines)


def print_review(data):
    st = data["stats"]
    print(f"critic: {data['name']}  {st['duration']:.2f}s  {st['fps']}fps  {st['keys']} keys  [{data['schema']}]")
    if data.get("frames"):
        fr = data["frames"]
        print(f"frames: {fr['count']}  {fr['width']}x{fr['height']}  median step {fr['median_jump']} px")
    print(f"score:  {data['score']}/100  {data['verdict']}")
    for cat, status in data["categories"].items():
        print(f"  {cat:<11} {status}")
    for f in data["findings"]:
        at = ""
        if "t" in f:
            at = f" @{f['t']:.2f}s"
        if "frame" in f:
            at += f" f{f['frame']}"
        print(f"  {f['severity'].upper():<8} {f['code']:<15}{at:<10} {f['message']}")
    if "main_joint" in st:
        print(f"main: {st['main_joint']} {st['main_range']} deg | fastest {st['peak_joint']} "
              f"{st['peak_speed']:.0f} deg/s at {st['peak_t']:.2f}s | fast band {st['contact_window']:.2f}s")
    for note in data["notes"]:
        print(f"note: {note}")


def write_sheet(frame_data, data, out_path, max_tiles=36):
    """A contact sheet with the measured head axis and the flagged frames."""
    Image, ImageDraw, ImageFont = _pil()
    rows = frame_data["rows"]
    if not rows:
        return None
    files = [Path(frame_data["folder"]) / r["file"] for r in rows]
    flagged = {f.get("frame") for f in data["findings"] if f["category"] in ("stiffness", "transition", "pose")}
    stiff = [f for f in data["findings"] if f["code"] == "STIFF_FRAMES"]
    stiff_frames = set()
    for f in stiff:
        a, b = f.get("frames", [f.get("frame", 0), f.get("frame", 0)])
        stiff_frames.update(range(a, b + 1))
    if len(rows) > max_tiles:
        step = (len(rows) - 1) / (max_tiles - 1)
        picks = [int(round(i * step)) for i in range(max_tiles)]
    else:
        picks = list(range(len(rows)))
    cols = 6
    tile_w, tile_h = 190, 175
    header = 70
    sheet = Image.new("RGB", (cols * tile_w, header + math.ceil(len(picks) / cols) * tile_h), (18, 18, 22))
    draw = ImageDraw.Draw(sheet)

    def font(size=14):
        try:
            return ImageFont.load_default(size=size)
        except TypeError:
            return ImageFont.load_default()

    draw.rectangle((0, 0, cols * tile_w, header - 8), fill=(26, 26, 32))
    title = str(data['name'])[:64]
    draw.text((16, 12), f"critic - {title}", fill=(240, 240, 245), font=font(18))
    draw.text((16, 38), f"{data['score']}/100 · {data['verdict']} · {len(data['findings'])} finding(s)",
              fill=(185, 185, 195), font=font(13))

    for k, i in enumerate(picks):
        r = rows[i]
        col, row = k % cols, k // cols
        x = col * tile_w
        y = header + row * tile_h
        try:
            im = Image.open(files[i]).convert("RGB")
        except OSError:
            continue
        scale = min((tile_w - 12) / im.width, (tile_h - 32) / im.height)
        im = im.resize((max(1, int(im.width * scale)), max(1, int(im.height * scale))), Image.LANCZOS)
        sheet.paste(im, (x + 6, y + 6))
        s = im.width / r["w"]
        bx = [r["bbox"][0] * s + x + 6, r["bbox"][1] * s + y + 6,
              r["bbox"][2] * s + x + 6, r["bbox"][3] * s + y + 6]
        draw.rectangle(bx, outline=(80, 220, 140), width=1)
        hx = r["head_x"] * s + x + 6
        draw.line((hx, bx[1], hx, bx[3]), fill=(255, 205, 80), width=1)
        border = (35, 35, 40)
        if r["index"] in flagged or r["index"] in stiff_frames:
            border = (255, 70, 60)
        draw.rectangle((x + 2, y + 2, x + tile_w - 2, y + tile_h - 2), outline=border, width=3 if border == (255, 70, 60) else 1)
        label = f"f{r['index']:02d}  {r['t']:.2f}s"
        if r["index"] in flagged:
            label += "  !"
        draw.text((x + 8, y + tile_h - 24), label, fill=(210, 210, 220), font=font(12))

    out = Path(out_path)
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out, quality=90)
    return str(out)
