"""Bake the supplied CMU 09_01 performance into the Godot operator's frame.

    python pipeline/motion/capture.py [--check]

Uses only NumPy and the standard library. The measured source is unmodified.
The data used in this project was obtained from mocap.cs.cmu.edu. The database
was created with funding from NSF EIA-0196217.
"""
import argparse
import hashlib
from math import cos, sin, radians
from pathlib import Path

import numpy as np

SOURCE = Path(__file__).resolve().parent
TARGET = SOURCE.parents[1] / "game" / "cast" / "op_run.gd"
FRAMES = 88
FPS = 120
LEG = .448 + .442
# The original game's work/runclip.js stores 88 x 12 values at six decimal
# places for its 80.3 cm leg. Preserve the numeric reference independently
# of whitespace, line endings and JavaScript syntax.
ORIGINAL_LEG = .803
ORIGINAL_CHANNELS = "ae7d944f74662e509d80de7b6cd5ff2fa42ad71c0ad6728d9248189413b6491d"
# Indices in the untrimmed clip (zero-based), measured at forefoot contact.
STRIKES = (41, 85)


def rotate(axes, angles):
    result = np.eye(3)
    for key, degrees in zip(axes, angles):
        c, s = cos(radians(float(degrees))), sin(radians(float(degrees)))
        a, b = {"x": (1, 2), "y": (2, 0), "z": (0, 1)}[key[-1].lower()]
        turn = np.eye(3)
        turn[a, a], turn[b, b] = c, c
        turn[b, a], turn[a, b] = s, -s
        result = turn @ result
    return result


def load():
    raw = (SOURCE / "09.asf").read_text(encoding="ascii")
    body, hierarchy = raw.split(":hierarchy")
    assert "order TX TY TZ RX RY RZ" in body and "axis XYZ" in body
    bones = {}
    for joint in body.split(":bonedata")[1].split("begin")[1:]:
        props = {line[0]: line[1:] for line in map(str.split, joint.splitlines()) if line}
        assert props["axis"][-1] == "XYZ"
        axes = rotate("xyz", props["axis"])
        offset = np.array(props["direction"], dtype=float) * float(props["length"][0])
        bones[props["name"][0]] = axes, offset, props.get("dof", [])
    parents = {}
    for line in hierarchy.splitlines():
        if not line.strip():
            continue
        joint, *children = line.split()
        for child in children:
            parents[child] = joint
    assert set(bones) == set(parents)
    clip = []
    for line in (SOURCE / "run01.amc").read_text(encoding="ascii").splitlines():
        if line.startswith(("#", ":")) or not line.strip():
            continue
        if line.strip().isdigit():
            assert int(line) == len(clip) + 1
            clip.append({})
        else:
            name, *values = line.split()
            clip[-1][name] = np.array(values, dtype=float)
    assert len(clip) == 148
    positions = []
    heads = []
    for sample in clip:
        root = sample["root"]
        pos = {"root": root[:3]}
        orientation = {"root": rotate("xyz", root[3:])}
        # The ASF lists parents before children. Each axis is the joint's
        # own rest basis, including the non-zero arm and thigh axes.
        for joint, parent in parents.items():
            axes, offset, dofs = bones[joint]
            turn = rotate(dofs, sample[joint] if dofs else ())
            orientation[joint] = orientation[parent] @ axes @ turn @ axes.T
            pos[joint] = pos[parent] + orientation[joint] @ offset
        positions.append(pos)
        heads.append(orientation["head"])
    points = {key: np.stack([p[key] for p in positions]) for key in pos}
    trend = np.polyfit(np.arange(len(positions)), points["root"][:, [0, 2]], 1)[0]
    forward = np.array([trend[0], 0., trend[1]]) / np.linalg.norm(trend)
    up = np.array([0., 1., 0.])
    align = np.array([np.cross(forward, up), up, -forward])
    scale = LEG / np.mean([sum(np.linalg.norm(bones[side + k][1])
                               for k in ("femur", "tibia")) for side in "lr"])
    return {key: v @ align.T * scale for key, v in points.items()}, align @ np.stack(heads)


def unit(v):
    return v / np.linalg.norm(v, axis=-1, keepdims=True)


def capture(check_original=False):
    q, heads = load()
    hips = (q["rhipjoint"] + q["lhipjoint"]) * .5
    line = q["rhipjoint"] - q["lhipjoint"]
    chest = q["rclavicle"] - q["lclavicle"]
    spine = q["thorax"] - q["root"]
    t = np.arange(len(hips))
    # Only remove the measured travel line, preserving pelvis sway and surge.
    local = hips.copy()
    for k in (0, 2):
        local[:, k] -= np.polyval(np.polyfit(t, hips[:, k], 1), t)
    gaze = heads[:, :, 2]
    pitch = np.arcsin(gaze[:, 1])
    yaw = np.arctan2(-gaze[:, 0], -gaze[:, 2])
    roll = np.arctan2(-heads[:, 1, 0], heads[:, 1, 1])
    channels = []
    for side, sign in (("r", 1), ("l", -1)):
        mirror = np.array([sign, 1, 1])
        shoulder, elbow, wrist, hip, knee, ankle, ball = (
            q[side + k] for k in ("clavicle", "humerus", "radius", "hipjoint",
                                  "femur", "tibia", "foot"))
        boot = ball - ankle
        waist = np.column_stack([np.arctan2(boot[:, 1], -boot[:, 2]),
                                 sign * np.arctan2(-line[:, 2], line[:, 0]),
                                 sign * np.arctan2(line[:, 1], line[:, 0])])
        torso = np.column_stack([np.arctan2(spine[:, 2], spine[:, 1]),
                                 sign * np.arctan2(-chest[:, 2], chest[:, 0]),
                                 sign * np.arctan2(chest[:, 1], chest[:, 0])])
        head = np.column_stack([pitch - pitch.mean(), sign * yaw, sign * roll])
        upper = elbow - shoulder
        fore = wrist - elbow
        arm_angles = np.column_stack([np.arctan2(-upper[:, 2], -upper[:, 1]),
                                      np.arctan2(-fore[:, 2], -fore[:, 1]), np.zeros(len(t))])
        ankle_path = np.column_stack([(ankle - hips)[:, 2], ankle[:, 1],
                                     sign * (ankle - hips)[:, 0]])
        channels.append(np.stack([local * mirror, waist, torso, head,
                                  unit(upper) * mirror, unit(fore) * mirror,
                                  unit(knee - hip) * mirror, unit(ankle - knee) * mirror,
                                  ankle_path, arm_angles], axis=1))
    # Keep the original runclip's bilateral timing and raised-cosine seam.
    # Pool mirrored limb vectors in 3D before normalisation, avoiding Euler wraps.
    fade = np.sin(np.minimum(1., np.minimum(t, len(t) - 1 - t) / 31.) * np.pi / 2.) ** 2
    rows = np.zeros((FRAMES, 10, 3))
    weight = np.zeros(FRAMES)
    for at, data in zip(STRIKES, channels):
        index = (t - at) % FRAMES
        np.add.at(rows, index, data * fade[:, None, None])
        np.add.at(weight, index, fade)
    rows /= weight[:, None, None]
    for _ in range(3):
        rows = .5 * rows + .25 * (np.roll(rows, 1, axis=0) + np.roll(rows, -1, axis=0))
    mirrored = np.roll(rows, FRAMES // 2, axis=0)
    rows[:, 0] = .5 * (rows[:, 0] + mirrored[:, 0] * [-1, 1, 1])
    rows[:, 1:4, 1:] = .5 * (rows[:, 1:4, 1:] - mirrored[:, 1:4, 1:])
    rows[:, 2:4, 0] = .5 * (rows[:, 2:4, 0] + mirrored[:, 2:4, 0])
    if check_original:
        ankle = rows[:, 8] * (ORIGINAL_LEG / LEG)
        old = np.column_stack([rows[:, 0, 1] * (ORIGINAL_LEG / LEG), ankle[:, :2],
                               rows[:, 1, 0], rows[:, 9, :2], rows[:, 2, [1, 2, 0]],
                               rows[:, 1, 1:], ankle[:, 2]])
        digest = hashlib.sha256(np.rint(old * 1e6).astype("<i4").tobytes()).hexdigest()
        if digest != ORIGINAL_CHANNELS:
            raise SystemExit("Original 88 x 12 reference differs: " + digest)
        print("Matched all 1056 values of the original runclip at six decimal places")
    rows[:, 4:8] = unit(rows[:, 4:8])
    # Preserve the old clip's exact sagittal arm timing alongside the new
    # measured lateral component. Project back onto a unit sphere.
    for k in (4, 5):
        length = np.linalg.norm(rows[:, k, 1:], axis=1)
        angle = rows[:, 9, k - 4]
        rows[:, k, 1] = -length * np.cos(angle)
        rows[:, k, 2] = -length * np.sin(angle)
    return rows[:, :8], -np.diff(q["root"][:, 2]).mean() * FPS


def bake(check_original=False):
    rows, speed = capture(check_original)
    output = [
        "## CMU Graphics Lab 09_01, 120 Hz, metres, radians, Y up, forward -Z.",
        "## Regenerate with pipeline/motion/capture.py. Frame 0 is right contact.",
        "## Pelvis, boot pitch + pelvis yaw/roll, chest, gaze, upper arm,",
        "## forearm, thigh and shin. Unit vectors are mirrored for the left side.",
        "extends RefCounted", "",
        f"const SPEED:={speed:.6f}",
        "const SAMPLES:=[",
    ]
    for frame in rows:
        values = ["Vector3(" + ",".join(f"{x:.6f}" for x in v) + ")" for v in frame]
        output.append("\t[" + ",".join(values) + "],")
    return ("\n".join(output) + "\n]\n").encode("ascii")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Verify without rewriting")
    args = parser.parse_args()
    contents = bake(args.check)
    if args.check:
        if TARGET.read_bytes() != contents:
            raise SystemExit("Motion clip differs from the supplied performance")
    else:
        TARGET.write_bytes(contents)
    print(TARGET.name, FRAMES, "samples", len(contents), "bytes", hashlib.sha256(contents).hexdigest())
