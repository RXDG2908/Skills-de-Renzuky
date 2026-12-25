# Right cross, orthodox stance. Frames at 60 fps.
# Arm: [wrist target (x right, y up, -z forward, from HumanoidRootPart), elbow direction]
# Foot: [x, forward, yaw (+ = turn left), lift, toe pitch]
# Torso ry+ = turn left (that drives the right shoulder forward)

def pose(hips, chest, head, rarm, larm, lfoot, rfoot, ease=None, clav=0):
    p = {"LowerTorso": hips, "UpperTorso": chest, "Head": head, "RArm": rarm, "LArm": larm,
         "LFoot": lfoot, "RFoot": rfoot, "RightHand": [0, clav, 0], "LeftHand": [0, 0, 0]}
    if ease:
        p["_ease"] = ease
    return p


L = [-0.75, 0.6, 10, 0, 0]
R = [0.8, -0.65, -30, 0, 0]
GUARD = pose([-6, -20, 0, 0, -0.35, 0], [-6, -8, 0], [4, 26, 0],
             [[0.75, 0.55, -1.15], [0.6, -1, 0.3]], [[-0.55, 0.7, -1.5], [-0.6, -1, 0.2]], L, R)
BREATH = pose([-7, -20, 0, 0, -0.41, 0], [-8, -8, 0], [5, 26, 0],
              [[0.75, 0.48, -1.12], [0.6, -1, 0.3]], [[-0.55, 0.62, -1.47], [-0.6, -1, 0.2]], L, R)
LOAD = pose([-4, -38, -3, 0.12, -0.55, 0.2], [-4, -18, -3], [3, 52, 2],
            [[1.25, 0.45, -0.35], [1, -0.4, 0.8]], [[-0.4, 0.75, -1.7], [-0.6, -1, 0.2]], L, [0.8, -0.65, -30, 0, 0])
# hips and chest lead, the arm is still on its way: this offset is the overlap
DRIVE = pose([-10, 14, 2, -0.05, -0.55, -0.2], [-8, 14, 2], [8, -20, -1],
             [[0.8, 0.7, -1.7], [1, -0.2, 0.5]], [[-0.55, 0.65, -1.3], [-0.65, -1, 0.3]], L, [0.8, -0.55, -5, 0.07, -20], ease="linear")
HIT = pose([-14, 30, 4, -0.1, -0.5, -0.45], [-10, 24, 4], [12, -48, -4],
           [[0.2, 0.85, -3.05], [1, 0.1, 0.1]], [[-0.65, 0.55, -1.0], [-0.7, -1, 0.3]], L, [0.8, -0.5, 15, 0.12, -35], ease="out")
OVER = pose([-16, 36, 5, -0.12, -0.53, -0.52], [-11, 28, 5], [13, -56, -5],
            [[-0.1, 0.75, -3.1], [1, 0.1, 0.1]], [[-0.68, 0.5, -0.9], [-0.7, -1, 0.3]], L, [0.8, -0.45, 20, 0.15, -40], ease="out")
BACK = pose([-8, -8, 1, 0, -0.4, -0.1], [-7, 2, 1], [6, 8, 0],
            [[0.85, 0.5, -1.5], [0.7, -1, 0.3]], [[-0.6, 0.6, -1.3], [-0.6, -1, 0.3]], L, [0.8, -0.63, -25, 0, -5])

CLIP = {
    "name": "PunchCross", "end": 70, "loop": False,
    "keys": [(0, GUARD), (8, BREATH), (18, LOAD), (21, LOAD), (26, DRIVE), (32, HIT), (37, OVER), (42, OVER), (54, BACK), (70, GUARD)],
    "markers": [(21, "SwingStart"), (32, "Hit"), (42, "SwingEnd"), (54, "ComboOpen")],
}
