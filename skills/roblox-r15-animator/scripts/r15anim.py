# Blocky R15 pose spec -> preview frames (+GIF with ffmpeg) + Studio Luau that builds a KeyframeSequence.
# No add-on, no rig file: the classic blocky R15 joint table is built in.
#   blender -b --factory-startup -P r15anim.py -- <spec.py> <outdir> [--no-render]
# All math is in Roblox space (x right, y up, -z forward), converted to Blender only for rendering.
import bpy, math, os, sys, shutil, subprocess, runpy
from mathutils import Matrix, Vector

# joint: part, parent, C0 position, C1 position, part size  (parents listed first)
RIG = [
    ("LowerTorso", "HumanoidRootPart", (0, -1, 0), (0, -0.2, 0), (2, 0.4, 1)),
    ("UpperTorso", "LowerTorso", (0, 0.2, 0), (0, -0.8, 0), (2, 1.6, 1)),
    ("Head", "UpperTorso", (0, 0.8, 0), (0, -0.586, 0), (1.2, 1.2, 1.2)),
    ("LeftUpperArm", "UpperTorso", (-1, 0.563, 0), (0.5, 0.394, 0), (1, 1.17, 1)),
    ("LeftLowerArm", "LeftUpperArm", (0, -0.334, 0), (0, 0.259, 0), (1, 1.05, 1)),
    ("LeftHand", "LeftLowerArm", (0, -0.501, 0), (0, 0.125, 0), (1, 0.3, 1)),
    ("RightUpperArm", "UpperTorso", (1, 0.563, 0), (-0.5, 0.394, 0), (1, 1.17, 1)),
    ("RightLowerArm", "RightUpperArm", (0, -0.334, 0), (0, 0.259, 0), (1, 1.05, 1)),
    ("RightHand", "RightLowerArm", (0, -0.501, 0), (0, 0.125, 0), (1, 0.3, 1)),
    ("LeftUpperLeg", "LowerTorso", (-0.5, -0.2, 0), (0, 0.421, 0), (1, 1.22, 1)),
    ("LeftLowerLeg", "LeftUpperLeg", (0, -0.401, 0), (0, 0.379, 0), (1, 1.19, 1)),
    ("LeftFoot", "LeftLowerLeg", (0, -0.547, 0), (0, 0.102, 0), (1, 0.3, 1)),
    ("RightUpperLeg", "LowerTorso", (0.5, -0.2, 0), (0, 0.421, 0), (1, 1.22, 1)),
    ("RightLowerLeg", "RightUpperLeg", (0, -0.401, 0), (0, 0.379, 0), (1, 1.19, 1)),
    ("RightFoot", "RightLowerLeg", (0, -0.547, 0), (0, 0.102, 0), (1, 0.3, 1)),
]
J = {r[0]: (r[1], Vector(r[2]), Vector(r[3]), r[4]) for r in RIG}
LIMBS = {"LArm": ("LeftUpperArm", "LeftLowerArm", "LeftHand", -1), "RArm": ("RightUpperArm", "RightLowerArm", "RightHand", -1),
         "LFoot": ("LeftUpperLeg", "LeftLowerLeg", "LeftFoot", 1), "RFoot": ("RightUpperLeg", "RightLowerLeg", "RightFoot", 1)}


def yxz(rx, ry, rz):  # CFrame.fromEulerAnglesYXZ, degrees
    r = math.radians
    return Matrix.Rotation(r(ry), 3, "Y") @ Matrix.Rotation(r(rx), 3, "X") @ Matrix.Rotation(r(rz), 3, "Z")


def place(rot, pos):
    m = rot.to_4x4()
    m.translation = pos
    return m


# height of HumanoidRootPart so the rest pose stands on y = 0
def _rest():
    pos = {"HumanoidRootPart": Vector((0, 0, 0))}
    for n, p, c0, c1, _ in RIG:
        pos[n] = pos[p] + Vector(c0) - Vector(c1)
    return pos


REST = _rest()
HRP_Y = -(REST["LeftFoot"].y - J["LeftFoot"][3][1] / 2)


def basis(y_axis, x_hint):
    y = y_axis.normalized()
    x = (x_hint - y * x_hint.dot(y)).normalized()
    return Matrix((x, y, x.cross(y))).transposed()


def solve_limb(world, key, target, pole):
    """two-bone IK. Returns (upper rot, lower rot, clamped)."""
    up, lo, end, sign = LIMBS[key]
    parent, c0, c1, _ = J[up]
    c0l, c1l = J[lo][1], J[lo][2]
    c0e = J[end][1]
    pm = world[parent]
    joint = pm @ c0
    pivot_local = Vector((0, c1.y, c1.z))  # a point on the limb block's own axis
    l1 = (c0l - pivot_local).length
    l2 = (c0e - c1l).length
    rot = pm.to_3x3()
    for _ in range(8):  # the shoulder pivot sits beside the arm block, so iterate
        pivot = joint + rot @ (pivot_local - c1)
        d = target - pivot
        dist = max(abs(l1 - l2) + 0.02, min(d.length, (l1 + l2) * 0.999))
        dn = d.normalized()
        pl = pole - dn * pole.dot(dn)
        if pl.length < 1e-4:
            pl = Vector((0, 0, -sign)) - dn * Vector((0, 0, -sign)).dot(dn)
        pl.normalize()
        a = math.acos(max(-1, min(1, (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist))))
        mid = pivot + dn * (math.cos(a) * l1) + pl * (math.sin(a) * l1)
        tip = pivot + dn * dist
        upper = (mid - pivot).normalized()
        hinge = upper.cross(pl * sign)
        rot = basis(-upper, hinge)
    lower = basis(-(tip - mid).normalized(), hinge)
    return rot, lower, (target - tip).length


def solve(pose):
    """pose -> (world matrices, joint Transforms, reach errors)"""
    world = {"HumanoidRootPart": place(Matrix.Identity(3), Vector((0, HRP_Y, 0)))}
    trans, ik, miss = {}, {}, {}
    hrp = world["HumanoidRootPart"]
    for name, parent, *_unused in RIG:
        _p, c0, c1, _s2 = J[name]
        for key, (up, lo, end, _s) in LIMBS.items():
            if name == up and key in pose:
                s = pose[key]
                if key.endswith("Arm"):
                    target, pole = hrp @ Vector(s[0]), Vector(s[1])
                    ru, rl, err = solve_limb(world, key, target, pole)
                else:
                    x, fwd, yaw, lift, toe = s
                    rest_y = REST[end].y + J[end][2].y
                    target = hrp @ Vector((x, rest_y + lift, -fwd))
                    ru, rl, err = solve_limb(world, key, target, Matrix.Rotation(math.radians(yaw), 3, "Y") @ Vector((0, 0, -1)))
                    ik[end] = Matrix.Rotation(math.radians(yaw), 3, "Y") @ Matrix.Rotation(math.radians(toe), 3, "X")
                ik[up], ik[lo] = ru, rl
                miss[key] = err
        joint = world[parent] @ place(Matrix.Identity(3), c0)
        if name in ik:
            t = place(joint.to_3x3().inverted() @ ik[name], Vector())
        else:
            v = pose.get(name, (0, 0, 0))
            t = place(yxz(*v[:3]), Vector(v[3:6]) if len(v) > 3 else Vector())
        trans[name] = t
        world[name] = joint @ t @ place(Matrix.Identity(3), c1).inverted()
    return world, trans, miss


def ease(u, mode):
    return {"linear": u, "in": u * u * u, "out": 1 - (1 - u) ** 3}.get(mode, u * u * (3 - 2 * u))


def blend(a, b, u):
    if isinstance(a, (int, float)):
        return a + (b - a) * u
    return [blend(x, y, u) for x, y in zip(a, b)]


def sample(keys, frame):
    """every key must list the same channels; key "_ease" shapes the segment that ENDS at it"""
    prev = [k for k in keys if k[0] <= frame][-1]
    nxt = next((k for k in keys if k[0] >= frame), prev)
    u = 0 if nxt[0] == prev[0] else ease((frame - prev[0]) / (nxt[0] - prev[0]), nxt[1].get("_ease"))
    return {c: blend(prev[1][c], nxt[1][c], u) for c in prev[1] if c != "_ease"}


def check_spec(clip):
    keys = clip["keys"]
    channels = set(keys[0][1]) - {"_ease"}
    assert keys[0][0] == 0 and keys[-1][0] == clip["end"], "first key must be frame 0, last key must be frame 'end'"
    for f, p in keys:
        assert set(p) - {"_ease"} == channels, "key %d has different channels: %s" % (f, channels ^ (set(p) - {"_ease"}))
        unknown = set(p) - {"_ease"} - set(J) - set(LIMBS)
        assert not unknown, "unknown channel(s): %s" % unknown


def luau(clip, frames):
    rows = []
    for f, trans in enumerate(frames):
        vals = []
        for name, *_ in RIG:
            q = trans[name].to_quaternion()
            vals.append("%.4f,%.4f,%.4f,%.4f" % (q.x, q.y, q.z, q.w))
        p = trans["LowerTorso"].translation
        rows.append("{%.4f,{%.3f,%.3f,%.3f},{%s}}," % (f / 60, p.x, p.y, p.z, ",".join(vals)))
    names = ",".join('"%s"' % r[0] for r in RIG)
    parents = ",".join('["%s"]="%s"' % (r[0], r[1]) for r in RIG)
    marks = ",".join('{%.4f,"%s"}' % (f / 60, n) for f, n in clip.get("markers", []))
    return """-- run in Roblox Studio (Edit mode) command bar or execute_luau
local J = {%s}
local PARENT = {%s}
local MARKS = {%s}
local F = {
%s
}
local folder = game.ReplicatedStorage:FindFirstChild("AnimSrc") or Instance.new("Folder")
folder.Name = "AnimSrc"; folder.Parent = game.ReplicatedStorage
local old = folder:FindFirstChild("%s"); if old then old:Destroy() end
local ks = Instance.new("KeyframeSequence"); ks.Name = "%s"; ks.Loop = %s; ks.Priority = Enum.AnimationPriority.Action
for _, f in ipairs(F) do
	local kf = Instance.new("Keyframe"); kf.Time = f[1]
	local poses = { HumanoidRootPart = Instance.new("Pose") }
	poses.HumanoidRootPart.Name = "HumanoidRootPart"; poses.HumanoidRootPart.Weight = 0; poses.HumanoidRootPart.Parent = kf
	for i, n in ipairs(J) do
		local p, o = Instance.new("Pose"), (i - 1) * 4
		local pos = n == "LowerTorso" and Vector3.new(unpack(f[2])) or Vector3.zero
		p.Name = n; p.EasingStyle = Enum.PoseEasingStyle.Linear
		p.CFrame = CFrame.new(pos.X, pos.Y, pos.Z, f[3][o + 1], f[3][o + 2], f[3][o + 3], f[3][o + 4])
		p.Parent = poses[PARENT[n]]; poses[n] = p
	end
	kf.Parent = ks
end
for _, m in ipairs(MARKS) do
	local best
	for _, kf in ipairs(ks:GetKeyframes()) do
		if not best or math.abs(kf.Time - m[1]) < math.abs(best.Time - m[1]) then best = kf end
	end
	local km = Instance.new("KeyframeMarker"); km.Name = m[2]; km.Parent = best
end
ks.Parent = folder
return ks.Name .. ": " .. #ks:GetKeyframes() .. " keyframes"
""" % (names, parents, marks, "\n".join(rows), clip["name"], clip["name"], "true" if clip.get("loop") else "false")


B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox -> Blender


def render(worlds, outdir, name):
    sc = bpy.context.scene
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)

    def box(label, size, color):
        sx, sy, sz = (s / 2 for s in size)
        v = [(x, y, z) for x in (-sx, sx) for y in (-sy, sy) for z in (-sz, sz)]
        f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        me = bpy.data.meshes.new(label)
        me.from_pydata(v, [], f)
        ob = bpy.data.objects.new(label, me)
        ob.color = color
        sc.collection.objects.link(ob)
        return ob

    def color(n):
        if n == "Head" or n.endswith("Hand"):
            return (0.9, 0.6, 0.35, 1)
        if n.startswith("Right"):
            return (0.75, 0.12, 0.1, 1)
        if n.startswith("Left"):
            return (0.1, 0.3, 0.75, 1)
        return (0.35, 0.35, 0.4, 1)

    parts = {r[0]: box(r[0], r[4], color(r[0])) for r in RIG}
    nose = box("nose", (0.7, 0.2, 0.1), (0.02, 0.02, 0.02, 1))
    floor = box("floor", (14, 0.1, 14), (0.08, 0.09, 0.11, 1))
    floor.matrix_world = B @ place(Matrix.Identity(3), Vector((0, -0.06, 0)))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    eye, aim = B @ Vector((12.5, 5, -5.5)), B @ Vector((0, 2.6, -0.8))
    cam.location = eye
    cam.rotation_euler = (aim - eye).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 70
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.color_type = "OBJECT"
    sc.display.shading.show_shadows = True
    sc.render.resolution_x = sc.render.resolution_y = 480
    tmp = os.path.join(outdir, name + "_frames")
    shutil.rmtree(tmp, ignore_errors=True)
    for i, world in enumerate(worlds[::2]):  # 30 fps preview
        for n, ob in parts.items():
            ob.matrix_world = B @ world[n]
        nose.matrix_world = B @ world["Head"] @ place(Matrix.Identity(3), Vector((0, 0.15, -0.62)))
        sc.render.filepath = os.path.join(tmp, "f_%04d.png" % i)
        bpy.ops.render.render(write_still=True)
    gif = os.path.join(outdir, name + ".gif")
    if shutil.which("ffmpeg"):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "30", "-i", os.path.join(tmp, "f_%04d.png"),
                        "-vf", "split[a][b];[a]palettegen[p];[b][p]paletteuse", "-loop", "0", gif], check=True)
        print("GIF:", gif)
    else:
        print("ffmpeg not found: PNG frames kept in", tmp)


def main(argv):
    spec, outdir = argv[0], os.path.abspath(argv[1])
    os.makedirs(outdir, exist_ok=True)
    clip = runpy.run_path(spec)["CLIP"]
    check_spec(clip)
    worlds, frames, worst, gap = [], [], {}, 99.0
    for f in range(clip["end"] + 1):
        world, trans, miss = solve(sample(clip["keys"], f))
        worlds.append(world)
        frames.append(trans)
        for k, v in miss.items():
            worst[k] = max(worst.get(k, (0, 0)), (round(v, 2), f))
        a, b = world["LeftFoot"].translation, world["RightFoot"].translation
        gap = min(gap, math.hypot(a.x - b.x, a.z - b.z))
    step, where = 0, ""
    for i in range(1, len(frames)):
        for n, *_ in RIG:
            d = math.degrees(frames[i - 1][n].to_quaternion().rotation_difference(frames[i][n].to_quaternion()).angle)
            d = min(d, 360 - d)
            if d > step:
                step, where = d, "%s frame %d" % (n, i)
    print("AUDIT frames=%d foot_gap_min=%.2f max_joint_step=%.0fdeg (%s)" % (len(frames), gap, step, where))
    print("AUDIT target miss (studs, frame):", worst)
    with open(os.path.join(outdir, clip["name"] + ".lua"), "w", encoding="utf-8") as fh:
        fh.write(luau(clip, frames))
    if "--no-render" not in argv:
        render(worlds, outdir, clip["name"])


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:])
