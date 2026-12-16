"""Build the casting crew, the tide patrol, serpents, harps and other oddities.

Usage:
  blender -b --factory-startup -P art/blender/oddities.py -- <godot models dir> [preview dir] [name ...]

Named parts (RivetFace, DraftCage/Rotor, LampCore, Spine, Mirror, Strings,
Resonator, Core, Spark) sit where the code-built models had them, because the
stage drives them by name.
"""
import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import lib  # noqa: E402
from bosses import fist  # noqa: E402
from brutes import ember_mat  # noqa: E402
from characters import G, GR, bell, finish, glathe, gtube, preview  # noqa: E402
from foes import arm, rig, rivets  # noqa: E402
from folk import robe  # noqa: E402
from heroes import facing_ring, shell, squash  # noqa: E402
from titans import heavy_legs  # noqa: E402
from wardens import disc  # noqa: E402

TAU = math.tau


def along(direction):
    return Vector(G(*direction)).to_track_quat("Z", "Y").to_euler()


def driver(out_dir):
    """The slag driver: a foundry wrestler with a riveting maul."""
    oxide = lib.material("Copper", "#b0603f", 0.6, 0.45)
    iron = lib.material("Iron", "#46414e", 0.5, 0.8)
    brass = lib.material("Brass", "#d9a35c", 0.36, 0.85)
    cloth = lib.material("Wine", "#6f3040", 0.9)
    hide = lib.material("Leather", "#5c3a2e", 0.85)
    void = lib.material("DarkLeather", "#1d1a22", 0.9)
    fire = ember_mat()
    root, body, head, left, right = rig("SlagDriver", (0, 1.80, 0.02), (0.49, 1.56, 0.0))
    heavy_legs(body, 0.30, 0.90, hide, iron, brass, iron, 0.165)
    torso = squash(glathe("Torso", [(0.34, 0.78), (0.44, 0.98), (0.56, 1.30), (0.60, 1.52), (0.48, 1.72), (0.24, 1.84), (0.001, 1.86)], hide, body, segments=38), 0.70)
    lib.subdivide(torso, 1)
    plate = [(-0.42, 0.30), (-0.16, 0.36), (0.16, 0.36), (0.42, 0.30), (0.44, 0.02), (0.27, -0.26), (0.0, -0.33), (-0.27, -0.26), (-0.44, 0.02)]
    lib.plate("PlateTrim", plate, 0.09, brass, body, G(0, 1.38, 0.355), GR(0.06, 0, 0), bevel=0.028)
    lib.plate("Plate", [(x * 0.90, y * 0.90) for x, y in plate], 0.09, oxide, body, G(0, 1.38, 0.380), GR(0.06, 0, 0), bevel=0.024)
    for index in range(5):
        x = (index - 2) * 0.120
        lib.box("Vent%d" % index, (0.052, 0.04, 0.25 - abs(index - 2) * 0.035), fire, body, G(x, 1.42, 0.425), GR(0.06, 0, 0), bevel=0.012)
        lib.box("VentLip%d" % index, (0.020, 0.06, 0.29 - abs(index - 2) * 0.035), iron, body, G(x + 0.040, 1.42, 0.432), GR(0.06, 0, 0), bevel=0.006)
    rivets("PlateStud", [(x * 0.84, 1.38 + y * 0.84, 0.428 - y * 0.06) for x, y in plate], 0.024, brass, body)
    lib.torus("Belt", 0.425, 0.052, iron, body, G(0, 0.96, 0), segments=44).scale = (1, 0.74, 1.3)
    disc("Buckle", 0.100, 0.05, brass, body, (0, 0.96, 0.345))
    disc("BuckleFire", 0.054, 0.02, fire, body, (0, 0.96, 0.375), 0.005, 20)
    for index, (x, w, low) in enumerate(((-0.20, 0.18, 0.52), (0.0, 0.22, 0.42), (0.20, 0.18, 0.50))):
        lib.plate("Apron%d" % index, [(-w * 0.5, 0.0), (w * 0.5, 0.0), (w * 0.56, low - 0.82), (0.02, low - 0.90), (-w * 0.56, low - 0.84)], 0.026, cloth, body, G(x, 0.90, 0.330 - abs(x) * 0.22), (0.06, 0, x * 1.2), bevel=0.010)

    skull = squash(glathe("Helm", [(0.20, 1.74), (0.245, 1.86), (0.255, 2.00), (0.21, 2.12), (0.10, 2.19), (0.001, 2.20)], iron, head, (0, 0, 0.05), segments=32), 1.02)
    lib.subdivide(skull, 1)
    lib.plate("Faceplate", [(-0.19, 0.13), (0.0, 0.17), (0.19, 0.13), (0.185, -0.06), (0.09, -0.19), (0.0, -0.21), (-0.09, -0.19), (-0.185, -0.06)], 0.10, brass, head, G(0, 1.945, 0.255), bevel=0.032)
    lib.box("Slit", (0.30, 0.03, 0.058), void, head, G(0, 1.985, 0.303), bevel=0.010)
    for side in (-1, 1):
        lib.box("Eye%d" % side, (0.088, 0.03, 0.026), fire, head, G(side * 0.078, 1.985, 0.312), GR(0, 0, -side * 0.16), bevel=0.006)
        gtube("Tusk%d" % side, [(side * 0.10, 1.80, 0.29), (side * 0.135, 1.77, 0.37), (side * 0.125, 1.86, 0.415)], [0.030, 0.024, 0.003], iron, head, 10)
    for index in range(4):
        lib.box("Breath%d" % index, (0.016, 0.02, 0.075), void, head, G((index - 1.5) * 0.042, 1.84, 0.303), bevel=0.0)
    brim = glathe("Brim", [(0.245, 2.055), (0.335, 2.045), (0.340, 2.070), (0.245, 2.105)], oxide, head, (0, 0, 0.05), (0.10, 0, -0.04), segments=40)
    gtube("Stack", [(0.06, 2.17, 0.0), (0.06, 2.32, -0.02)], [0.062, 0.056], iron, head, 16)
    lib.torus("StackLip", 0.060, 0.018, brass, head, G(0.06, 2.325, -0.02), segments=20)
    lib.sphere("StackFire", 0.052, fire, head, G(0.06, 2.325, -0.02), scale=(1, 1, 0.4))

    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        for layer in range(2):
            cap = glathe("%sCap%d" % (tag, layer), [(0.255 - layer * 0.045, 0.0), (0.240 - layer * 0.045, 0.08), (0.16 - layer * 0.03, 0.16), (0.001, 0.19)], oxide if layer == 0 else brass, pivot,
                         (side * (0.62 - layer * 0.03), 1.50 + layer * 0.085, 0.0), (0, 0, -side * 0.45), segments=32, closed_bottom=False)
            lib.solidify(cap, 0.028)
        elbow = (side * 0.74, 1.20, 0.10)
        wrist = (side * 0.72, 0.98, 0.36) if side == 1 else (side * 0.70, 1.06, 0.40)
        arm(tag, pivot, (side * 0.56, 1.50, 0.0), elbow, wrist, (0.170, 0.135, 0.140), hide, iron)
        lib.torus(tag + "Cuff", 0.146, 0.028, brass, pivot, G(*wrist), along((0, -0.3, 1)), segments=28)
        fist(tag, pivot, (side * 0.71, wrist[1] - 0.06, wrist[2] + 0.06), 1.25, hide, side)
    lib.plate("Buckler", [(-0.20, 0.26), (0.20, 0.26), (0.26, 0.04), (0.16, -0.24), (0.0, -0.31), (-0.16, -0.24), (-0.26, 0.04)], 0.08, brass, left, G(0.77, 1.03, 0.525), (0, 0, 0.15), bevel=0.026)
    lib.plate("BucklerFace", [(-0.165, 0.215), (0.165, 0.215), (0.21, 0.03), (0.13, -0.20), (0.0, -0.255), (-0.13, -0.20), (-0.21, 0.03)], 0.09, oxide, left, G(0.772, 1.03, 0.532), (0, 0, 0.15), bevel=0.020)
    disc("BucklerBoss", 0.075, 0.06, iron, left, (0.78, 1.04, 0.585), 0.02)
    # A maul held out level; its face is the hot rivet die.
    gtube("Haft", [(-0.64, 0.70, 0.36), (-0.70, 1.00, 0.46), (-0.90, 1.35, 0.62)], [0.044, 0.048, 0.048], void, right, 14)
    centre = Vector((-0.93, 1.36, 0.66))
    for name, r, z0, z1, mat in (("Maul", 0.175, -0.20, 0.17, iron), ("MaulFront", 0.205, 0.13, 0.24, brass), ("MaulBack", 0.190, -0.28, -0.18, oxide), ("MaulFace", 0.125, 0.235, 0.265, fire)):
        lib.cylinder(name, r, z1 - z0, mat, right, G(centre.x, centre.y, centre.z + (z0 + z1) * 0.5), (math.pi / 2, 0, 0), segments=8 if name == "Maul" else 24, bevel=0.018)
    lib.empty("RivetFace", right, G(centre.x, centre.y, centre.z + 0.28))
    finish(root, os.path.join(out_dir, "driver.glb"))
    return root


def skimmer(out_dir):
    """A hovering porcelain vent-spirit with a fan where its heart should be."""
    ivory = lib.material("Ceramic", "#d6ded2", 0.45)
    glaze = lib.material("Indigo", "#547a88", 0.45, 0.1)
    iron = lib.material("Iron", "#39434f", 0.5, 0.75)
    brass = lib.material("Brass", "#c79c68", 0.38, 0.8)
    void = lib.material("DarkLeather", "#131b22", 0.95)
    light = lib.material("DraftGlow", "#a8f4e4", 0.2, 0.0, "#2bb8a8", 3.5)
    root, body, head, left, right = rig("DraftSkimmer", (0, 2.10, 0), (0.36, 1.77, -0.02))
    squash(glathe("Trunk", [(0.001, 0.50), (0.07, 0.56), (0.15, 0.78), (0.22, 1.08), (0.33, 1.40), (0.37, 1.66), (0.28, 1.88), (0.13, 2.00)], iron, body, (0, 0, -0.06), segments=34), 0.80)
    # Ranks of porcelain feathers make a floating skirt.
    for row, (count, top, low, r) in enumerate(((11, 1.12, 0.46, 0.30), (9, 1.36, 0.86, 0.33))):
        for index in range(count):
            a = (index + 0.5 * row) * TAU / count
            s, c = math.sin(a), math.cos(a)
            long = top - low - 0.10 * (index % 2)
            lib.plate("Vane%d_%d" % (row, index), [(-0.055, 0.0), (0.055, 0.0), (0.080, -long * 0.45), (0.0, -long), (-0.080, -long * 0.45)], 0.024, ivory if (index + row) % 2 == 0 else glaze, body,
                      G(s * r, top, c * r * 0.82 - 0.04), (0.20, 0, a), bevel=0.009)
            lib.sphere("VaneStud%d_%d" % (row, index), 0.021, brass, body, G(s * (r + 0.012), top - 0.04, c * (r + 0.012) * 0.82 - 0.03), segments=10, rings=6)
    lib.torus("Waist", 0.315, 0.030, brass, body, G(0, 1.385, -0.05), segments=40).scale = (1, 0.82, 1)
    cage = lib.empty("DraftCage", body, G(0, 1.60, 0.16))
    disc("CageRim", 0.305, 0.16, brass, cage, (0, 1.60, 0.20), 0.035, 48)
    disc("CageVoid", 0.250, 0.04, void, cage, (0, 1.60, 0.275), 0.0, 48)
    rotor = lib.empty("Rotor", cage, G(0, 1.60, 0.32))
    for blade in range(6):
        a = blade * TAU / 6
        lib.plate("Blade%d" % blade, [(-0.022, 0.04), (0.022, 0.04), (0.075, 0.18), (0.030, 0.225), (-0.045, 0.20)], 0.016, glaze if blade % 2 else light, rotor, G(0, 1.60, 0.318), (0, a, 0), bevel=0.004)
    disc("RotorHub", 0.062, 0.07, brass, rotor, (0, 1.60, 0.335), 0.016, 24)
    facing_ring("Guard", 0.185, 0.009, iron, cage, (0, 1.60, 0.365))
    for index in range(6):
        a = (index + 0.5) * TAU / 6
        gtube("GuardBar%d" % index, [(math.sin(a) * 0.04, 1.60 + math.cos(a) * 0.04, 0.378), (math.sin(a) * 0.275, 1.60 + math.cos(a) * 0.275, 0.300)], [0.009, 0.011], iron, cage, 7)
    lib.empty("Intake", cage, G(0, 1.60, 0.40))
    skull = glathe("Cowl", [(0.15, 1.94), (0.235, 2.04), (0.255, 2.20), (0.21, 2.38), (0.12, 2.56), (0.05, 2.74), (0.001, 2.84)], ivory, head, (0, 0, -0.05), segments=34)
    lib.subdivide(skull, 1)
    lib.plate("Mask", [(-0.16, 0.12), (0.0, 0.16), (0.16, 0.12), (0.15, -0.04), (0.06, -0.19), (0.0, -0.24), (-0.06, -0.19), (-0.15, -0.04)], 0.08, iron, head, G(0, 2.19, 0.190), bevel=0.028)
    for side in (-1, 1):
        lib.plate("Eye%d" % side, [(-0.048, -0.010), (0.044, -0.020), (0.050, 0.012), (-0.040, 0.022)] if side == 1 else [(-0.044, -0.020), (0.048, -0.010), (0.040, 0.022), (-0.050, 0.012)], 0.02, light, head, G(side * 0.072, 2.225, 0.236), bevel=0.004)
        lib.plate("Crest%d" % side, [(-0.03, 0.0), (0.05, 0.0), (0.09, 0.22), (0.02, 0.40), (-0.02, 0.22)] if side == 1 else [(-0.05, 0.0), (0.03, 0.0), (0.02, 0.22), (-0.02, 0.40), (-0.09, 0.22)], 0.024, glaze, head, G(side * 0.19, 2.28, -0.02), (0.1, side * 0.45, 0), bevel=0.008)
        lib.plate("Shoulder%d" % side, [(-0.15, 0.13), (0.12, 0.16), (0.19, -0.02), (0.04, -0.17), (-0.13, -0.10)] if side == 1 else [(-0.12, 0.16), (0.15, 0.13), (0.13, -0.10), (-0.04, -0.17), (-0.19, -0.02)], 0.05, ivory, body, G(side * 0.33, 1.86, 0.10), (-0.35, 0, side * 0.4), bevel=0.018)
        # Intake horns curl over the shoulders.
        gtube("Horn%d" % side, [(side * 0.22, 1.72, -0.18), (side * 0.44, 1.92, -0.20), (side * 0.50, 2.16, -0.10), (side * 0.44, 2.32, 0.02)], [0.060, 0.066, 0.072, 0.098], brass, body, 16)
        lib.sphere("HornVoid%d" % side, 0.080, void, body, G(side * 0.436, 2.335, 0.030), scale=(1, 1, 0.35))
    gtube("Beak", [(0, 2.19, 0.225), (0, 2.10, 0.265), (0, 2.01, 0.235)], [0.016, 0.026, 0.004], brass, head, 10)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.57, 1.48, 0.06), (side * 0.60, 1.27, 0.32)
        arm(tag, pivot, (side * 0.38, 1.75, -0.02), elbow, wrist, (0.080, 0.060, 0.050), glaze, ivory)
        lib.torus(tag + "Cuff", 0.062, 0.018, brass, pivot, G(*wrist), along((0, -0.5, 1)), segments=20)
        lib.sphere(tag + "Palm", 0.066, brass, pivot, G(side * 0.605, 1.23, 0.36))
        for finger in range(4):
            spread = (finger - 1.5) * 0.045
            gtube("%sFinger%d" % (tag, finger), [(side * 0.605 + spread, 1.215, 0.395), (side * 0.605 + spread * 1.7, 1.17, 0.48), (side * 0.605 + spread * 1.9, 1.07, 0.50)], [0.022, 0.018, 0.003], ivory, pivot, 8)
    finish(root, os.path.join(out_dir, "skimmer.glb"))
    return root


def crawler(out_dir):
    """A six-legged tide crab with panes of sea glass grown into its back."""
    silt = lib.material("Midnight", "#32505c", 0.8)
    rim = lib.material("Teal", "#5c909c", 0.5, 0.3)
    glass = lib.material("Glass", "#6fc4d6", 0.12, 0.1, "#1f6f86", 0.8)
    edge = lib.material("Barnacle", "#cfe0d6", 0.6)
    dark = lib.material("DarkLeather", "#14222a", 0.9)
    eye = lib.material("EyeGlow", "#ffe2ac", 0.2, 0.0, "#ffae45", 5.0)
    root, body, head, left, right = rig("TideglassCrawler", (0, 0.82, 0.36), (0.40, 0.78, 0.22))
    for side in (-1, 1):
        for row in range(3):
            z = 0.26 - row * 0.32
            hip, knee, foot = (side * 0.34, 0.62, z), (side * (0.74 + row * 0.03), 0.74, z * 1.35), (side * (0.98 + row * 0.02), 0.02, z * 1.75)
            gtube("Thigh%d_%d" % (side, row), [hip, (side * 0.56, 0.74, z * 1.2), knee], [0.095, 0.080, 0.064], silt, body, 14)
            lib.sphere("Knee%d_%d" % (side, row), 0.080, rim, body, G(*knee))
            gtube("Shin%d_%d" % (side, row), [knee, (side * (0.90 + row * 0.02), 0.42, z * 1.6), foot], [0.062, 0.050, 0.004], rim, body, 12)
            gtube("Spur%d_%d" % (side, row), [knee, (side * (0.82 + row * 0.03), 0.92, z * 1.38)], [0.036, 0.003], edge, body, 8)
    lib.sphere("Belly", 0.46, silt, body, G(0, 0.62, -0.03), scale=(1.0, 1.08, 0.62))
    dome = squash(glathe("Shell", [(0.50, 0.64), (0.60, 0.72), (0.585, 0.88), (0.46, 1.06), (0.26, 1.17), (0.001, 1.20)], rim, body, (0, 0, -0.04), segments=40), 1.04)
    lib.subdivide(dome, 1)
    for index in range(17):
        a = index * TAU / 17
        gtube("ShellSpine%d" % index, [(math.sin(a) * 0.55, 0.72, -0.04 + math.cos(a) * 0.57), (math.sin(a) * 0.68, 0.70, -0.04 + math.cos(a) * 0.70)], [0.048, 0.004], edge, body, 8)
    # Sea-glass shards lean back like a sail.
    for index, (x, z, y, h, lean, w) in enumerate(((0.0, 0.10, 1.12, 0.36, 0.30, 0.15), (-0.24, 0.02, 1.06, 0.30, 0.34, 0.13), (0.24, 0.02, 1.06, 0.31, 0.34, 0.13), (0.0, -0.20, 1.14, 0.48, 0.42, 0.18), (-0.27, -0.26, 1.03, 0.38, 0.46, 0.14), (0.27, -0.26, 1.03, 0.36, 0.46, 0.14), (0.0, -0.44, 1.00, 0.34, 0.65, 0.14))):
        lib.plate("Pane%d" % index, [(-w * 0.8, 0.0), (w * 0.8, 0.0), (w, h * 0.45), (w * 0.35, h), (-w * 0.5, h * 0.82), (-w, h * 0.35)], 0.055, glass, body, G(x, y - 0.06, z), (lean, x * 0.7, -x * 0.5), bevel=0.016)
        lib.box("PaneBed%d" % index, (w * 2.1, 0.11, 0.07), edge, body, G(x, y - 0.035, z), (lean, x * 0.7, -x * 0.5), bevel=0.026)
    lib.sphere("Face", 0.235, silt, head, G(0, 0.78, 0.47), scale=(1.12, 0.80, 0.82))
    lib.plate("Brow", [(-0.27, 0.0), (-0.12, 0.09), (0.12, 0.09), (0.27, 0.0), (0.16, -0.055), (0.0, -0.03), (-0.16, -0.055)], 0.13, rim, head, G(0, 0.90, 0.60), GR(0.35, 0, 0), bevel=0.030)
    for side in (-1, 1):
        lib.sphere("Eye%d" % side, 0.050, eye, head, G(side * 0.112, 0.835, 0.640), scale=(1.2, 0.7, 0.8))
        gtube("Mandible%d" % side, [(side * 0.135, 0.70, 0.60), (side * 0.155, 0.61, 0.70), (side * 0.045, 0.575, 0.755)], [0.044, 0.034, 0.004], edge, head, 10)
        gtube("Feeler%d" % side, [(side * 0.09, 0.93, 0.62), (side * 0.19, 1.16, 0.78), (side * 0.30, 1.22, 0.98)], [0.016, 0.010, 0.003], edge, head, 7)
    for index in range(4):
        gtube("Palp%d" % index, [((index - 1.5) * 0.055, 0.69, 0.645), ((index - 1.5) * 0.048, 0.60, 0.685)], [0.022, 0.005], dark, head, 7)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        size = 1.15 if side == -1 else 0.90
        elbow, wrist = (side * 0.66, 0.72, 0.40), (side * 0.62, 0.60, 0.62)
        arm(tag, pivot, (side * 0.42, 0.76, 0.20), elbow, wrist, (0.110, 0.095, 0.085), silt, rim)
        at = Vector((side * 0.60, 0.58, 0.74))
        lib.sphere(tag + "Claw", 0.170 * size, rim, pivot, G(*at), scale=(0.95, 1.15, 0.80))
        for jaw, (dy, bend) in enumerate(((0.075, 0.03), (-0.065, -0.005))):
            gtube("%sJaw%d" % (tag, jaw), [tuple(at + Vector((0, dy * 0.7, 0.10)) * size), tuple(at + Vector((0, dy * 1.7, 0.24)) * size), tuple(at + Vector((-side * 0.02, bend, 0.42)) * size)], [0.085 * size, 0.062 * size, 0.005], glass if jaw == 0 else edge, pivot, 12)
            for tooth in range(3):
                lib.sphere("%sTooth%d_%d" % (tag, jaw, tooth), 0.019 * size, edge, pivot, G(*(at + Vector((0, dy * 0.95, 0.19 + tooth * 0.055)) * size)), segments=8, rings=6)
    finish(root, os.path.join(out_dir, "crawler.glb"))
    return root


def siltlamp(out_dir):
    """A drowned street lantern that still walks its round."""
    brass = lib.material("Brass", "#cf9d62", 0.36, 0.85)
    copper = lib.material("Copper", "#8f6446", 0.5, 0.7)
    iron = lib.material("Iron", "#414950", 0.5, 0.8)
    rag = lib.material("Cloth", "#6d7163", 0.92)
    rag_dark = lib.material("Midnight", "#33434a", 0.92)
    flame = lib.material("Flame", "#ffe8b4", 0.2, 0.0, "#ffa53a", 5.0)
    void = lib.material("DarkLeather", "#14191e", 0.95)
    root, body, head, left, right = rig("SiltLantern", (0, 2.02, 0), (0.32, 1.74, 0.0))
    for index in range(12):
        a = index * TAU / 12
        s, c = math.sin(a), math.cos(a)
        low = 0.30 + 0.12 * ((index * 5) % 3)
        gtube("Rag%d" % index, [(s * 0.22, 0.92, c * 0.20), (s * 0.31, 0.66, c * 0.29), (s * 0.27, low, c * 0.25)], [0.070, 0.085, 0.004], rag if index % 3 else rag_dark, body, 9)
    glathe("Base", [(0.14, 0.72), (0.27, 0.82), (0.34, 0.90), (0.34, 0.98), (0.27, 1.02)], copper, body, segments=34)
    lib.torus("BaseRim", 0.342, 0.026, brass, body, G(0, 0.94, 0), segments=40)
    for index in range(8):
        a = (index + 0.5) * TAU / 8
        s, c = math.sin(a), math.cos(a)
        gtube("Rib%d" % index, [(s * 0.30, 0.98, c * 0.30), (s * 0.365, 1.24, c * 0.365), (s * 0.355, 1.55, c * 0.355), (s * 0.26, 1.84, c * 0.26)], [0.024, 0.026, 0.025, 0.022], brass if index % 2 else copper, body, 10)
    for y, r in ((1.22, 0.362), (1.58, 0.350)):
        lib.torus("Hoop%.2f" % y, r, 0.014, iron, body, G(0, y, 0), segments=40)
    core = lib.empty("LampCore", body, (0, 0, 0))
    glathe("Wick", [(0.10, 1.00), (0.12, 1.05), (0.07, 1.10), (0.05, 1.16)], iron, core, segments=20)
    glathe("Fire", [(0.04, 1.10), (0.15, 1.20), (0.19, 1.32), (0.14, 1.48), (0.065, 1.64), (0.001, 1.80)], flame, core, (0, 0, 0.02), segments=24, wobble=lambda a, h: 0.016 * math.sin(a * 5 + h * 9))
    # A face of wrought iron in front of the flame.
    for side in (-1, 1):
        gtube("Brow%d" % side, [(side * 0.035, 1.475, 0.372), (side * 0.10, 1.505, 0.372), (side * 0.175, 1.475, 0.340)], [0.014, 0.022, 0.010], void, core, 8)
        lib.sphere("Eye%d" % side, 0.044, void, core, G(side * 0.095, 1.415, 0.352), scale=(1.1, 0.6, 0.8))
    gtube("Grin", [(-0.14, 1.255, 0.345), (-0.07, 1.205, 0.370), (0.0, 1.19, 0.378), (0.07, 1.205, 0.370), (0.14, 1.255, 0.345)], [0.010, 0.020, 0.023, 0.020, 0.010], void, core, 8)
    glathe("Cap", [(0.40, 1.84), (0.39, 1.89), (0.25, 2.00), (0.21, 2.08), (0.13, 2.16), (0.10, 2.26), (0.001, 2.30)], copper, head, segments=8, smooth_shade=False)
    lib.torus("CapRim", 0.385, 0.026, brass, head, G(0, 1.86, 0), segments=40)
    for index in range(8):
        a = (index + 0.5) * TAU / 8
        gtube("CapHorn%d" % index, [(math.sin(a) * 0.36, 1.87, math.cos(a) * 0.36), (math.sin(a) * 0.45, 1.90, math.cos(a) * 0.45), (math.sin(a) * 0.47, 1.99, math.cos(a) * 0.47)], [0.024, 0.020, 0.003], brass, head, 8)
    facing_ring("Handle", 0.095, 0.020, brass, head, (0, 2.385, 0))
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.56, 1.42, 0.06), (side * 0.60, 1.14, 0.28)
        arm(tag, pivot, (side * 0.31, 1.76, 0.0), elbow, wrist, (0.062, 0.054, 0.048), iron, copper)
        sleeve = glathe(tag + "Sleeve", [(0.135, -0.20), (0.11, -0.06), (0.08, 0.06)], rag, pivot, (side * 0.47, 1.56, 0.03), (0, 0, side * 0.62), segments=24, wobble=lambda a, h: 0.014 * math.sin(a * 6), closed_bottom=False)
        lib.torus(tag + "Cuff", 0.060, 0.017, brass, pivot, G(*wrist), along((0, -0.8, 1)), segments=20)
        for finger in range(4):
            spread = (finger - 1.5) * 0.046
            gtube("%sFinger%d" % (tag, finger), [(side * 0.60 + spread * 0.7, 1.10, 0.31), (side * 0.60 + spread * 1.6, 1.02, 0.40), (side * 0.60 + spread * 1.7, 0.88, 0.40)], [0.026, 0.020, 0.003], brass, pivot, 8)
    gtube("Pole", [(-0.60, 0.40, 0.33), (-0.60, 1.10, 0.36), (-0.60, 2.02, 0.40)], [0.024, 0.026, 0.022], iron, right, 12)
    gtube("PoleHook", [(-0.60, 2.00, 0.40), (-0.60, 2.16, 0.43), (-0.60, 2.20, 0.56), (-0.60, 2.08, 0.64), (-0.60, 1.99, 0.58)], [0.026, 0.026, 0.023, 0.018, 0.003], brass, right, 12)
    finish(root, os.path.join(out_dir, "siltlamp.glb"))
    return root


def saltcoil(out_dir):
    """A sea serpent standing in its own coils, with a spine of live brine."""
    hide = lib.material("Teal", "#3f8279", 0.4, 0.15)
    hide_dark = lib.material("Midnight", "#1f3f44", 0.5)
    belly = lib.material("Parchment", "#cbbd92", 0.55)
    copper = lib.material("Copper", "#b27149", 0.45, 0.7)
    brass = lib.material("Brass", "#d2ab68", 0.36, 0.85)
    bone = lib.material("Barnacle", "#ebe3cc", 0.5)
    void = lib.material("DarkLeather", "#0f1c20", 0.8)
    brine = lib.material("BrineGlow", "#79ecd8", 0.15, 0.0, "#1fae9a", 4.0)
    root, body, head, left, right = rig("Saltcoil", (0.10, 2.66, 0.0), (0.46, 1.86, -0.04))
    line, radii = [], []
    for step in range(30):
        t = step / 29.0
        a = 2.4 - t * TAU * 1.35
        r = 0.80 - 0.42 * t
        line.append((math.sin(a) * r, 0.07 + 0.40 * t ** 1.5, math.cos(a) * r - 0.22))
        radii.append(0.02 + 0.205 * min(1.0, t * 1.6))
    line += [(-0.14, 0.72, -0.20), (0.10, 0.98, -0.16), (0.22, 1.28, -0.16), (0.12, 1.60, -0.16), (-0.08, 1.90, -0.18), (-0.14, 2.20, -0.20), (-0.04, 2.48, -0.18), (0.08, 2.70, -0.08), (0.12, 2.80, 0.06)]
    radii += [0.245, 0.262, 0.270, 0.275, 0.272, 0.240, 0.205, 0.180, 0.170]
    lib.subdivide(gtube("Serpent", line, radii, hide, body, 26), 1)
    for step in range(8, len(line) - 1, 2):
        at, ahead = Vector(line[step]), Vector(line[step + 1]) - Vector(line[step - 1])
        lib.torus("Band%d" % step, radii[step] * 1.0, 0.018, hide_dark, body, G(*at), along(ahead), segments=32)
        if step > 10:
            up = Vector((0, 1, 0)) if step < 29 else Vector((0, 0.35, -1)).normalized()
            base = at + up * radii[step] * 0.85
            gtube("Fin%d" % step, [tuple(base), tuple(base + up * 0.17 + Vector((0, 0.05, 0)))], [0.048, 0.004], copper, body, 8)
    for index in range(15):
        t = 30.2 + index * 0.45
        low = int(t)
        at = Vector(line[low]).lerp(Vector(line[low + 1]), t - low)
        r = radii[low]
        lib.sphere("Scute%d" % index, 0.5, belly, body, G(at.x, at.y, at.z + r * 0.72), scale=(r * 1.45, 0.17, 0.155), segments=22, rings=8)
    # The brine spine runs down the front in its own cage.
    spine = lib.empty("Spine", body, G(0, 1.53, 0))
    nodes = [(0.12, 0.96, 0.20), (0.24, 1.26, 0.22), (0.15, 1.58, 0.23), (-0.06, 1.88, 0.20), (-0.13, 2.18, 0.14)]
    gtube("BrineLine", nodes, [0.030, 0.040, 0.042, 0.040, 0.028], brine, spine, 12)
    for index, at in enumerate(nodes):
        lib.lathe("BrineKnot%d" % index, [(0.001, -0.085), (0.056, 0.0), (0.001, 0.085)], brine, spine, 6, G(at[0], at[1], at[2] + 0.03), smooth_shade=False)
        for side in (-1, 1):
            gtube("Rib%d_%d" % (index, side), [(at[0] + side * 0.07, at[1], at[2] + 0.035), (at[0] + side * 0.20, at[1] + 0.03, at[2] - 0.02), (at[0] + side * 0.275, at[1] + 0.05, at[2] - 0.16)], [0.014, 0.022, 0.012], brass, spine, 8)

    skull = lib.sphere("Skull", 0.225, hide, head, G(0.12, 2.92, 0.12), scale=(0.95, 1.12, 0.92))
    lib.subdivide(skull, 1)
    gtube("Snout", [(0.12, 2.93, 0.22), (0.12, 2.89, 0.44), (0.12, 2.85, 0.62), (0.12, 2.835, 0.68)], [0.175, 0.125, 0.095, 0.055], hide, head, 22)
    gtube("Jaw", [(0.12, 2.80, 0.18), (0.12, 2.715, 0.40), (0.12, 2.690, 0.58)], [0.125, 0.085, 0.045], belly, head, 18)
    gtube("Maw", [(0.12, 2.83, 0.30), (0.12, 2.775, 0.50), (0.12, 2.765, 0.60)], [0.110, 0.070, 0.040], void, head, 14)
    for side in (-1, 1):
        for tooth in range(4):
            z = 0.38 + tooth * 0.075
            gtube("Fang%d_%d" % (side, tooth), [(0.12 + side * (0.098 - tooth * 0.012), 2.825, z), (0.12 + side * (0.092 - tooth * 0.012), 2.735 - (0.04 if tooth == 3 else 0.0), z + 0.012)], [0.018, 0.002], bone, head, 7)
        lib.sphere("Socket%d" % side, 0.066, void, head, G(0.12 + side * 0.135, 2.975, 0.265))
        lib.sphere("Eye%d" % side, 0.044, brine, head, G(0.12 + side * 0.148, 2.975, 0.295))
        gtube("Brow%d" % side, [(0.12 + side * 0.055, 2.985, 0.395), (0.12 + side * 0.145, 3.055, 0.290), (0.12 + side * 0.205, 3.070, 0.130)], [0.022, 0.036, 0.018], copper, head, 10)
        gtube("Horn%d" % side, [(0.12 + side * 0.13, 3.05, 0.04), (0.12 + side * 0.24, 3.24, -0.08), (0.12 + side * 0.25, 3.46, -0.10)], [0.054, 0.040, 0.004], bone, head, 12)
        # Frilled gills open like a ruff.
        for ray in range(4):
            a = 0.35 - ray * 0.50
            tip = (0.12 + side * (0.20 + 0.36 * math.cos(a)), 2.86 + 0.36 * math.sin(a), -0.06 - 0.03 * ray)
            gtube("FrillRay%d_%d" % (side, ray), [(0.12 + side * 0.17, 2.87, 0.04), tip], [0.022, 0.006], copper, head, 8)
        web = [(0.0, 0.05), (0.18, 0.12), (0.345, 0.125), (0.31, 0.02), (0.36, -0.05), (0.27, -0.12), (0.28, -0.22), (0.18, -0.20), (0.14, -0.33), (0.06, -0.22), (0.0, -0.08)]
        web = web if side == 1 else [(-x, y) for x, y in reversed(web)]
        lib.plate("Frill%d" % side, web, 0.016, brine if False else belly, head, G(0.12 + side * 0.17, 2.86, -0.02), (0, 0, side * 0.12), bevel=0.004)
        gtube("Nostril%d" % side, [(0.12 + side * 0.035, 2.905, 0.630), (0.12 + side * 0.050, 2.915, 0.655)], [0.012, 0.014], void, head, 7)
        gtube("Barbel%d" % side, [(0.12 + side * 0.07, 2.71, 0.52), (0.12 + side * 0.15, 2.55, 0.60), (0.12 + side * 0.13, 2.38, 0.55)], [0.016, 0.012, 0.003], copper, head, 7)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        root_at = (side * 0.18 + (-0.04), 1.88, -0.06)
        elbow, wrist = (side * 0.62, 1.60, 0.06), (side * 0.70, 1.40, 0.32)
        arm(tag, pivot, root_at, elbow, wrist, (0.135, 0.098, 0.080), hide, hide)
        gtube(tag + "ElbowFin", [(side * 0.64, 1.62, 0.0), (side * 0.82, 1.74, -0.10)], [0.050, 0.004], copper, pivot, 8)
        lib.torus(tag + "Bangle", 0.092, 0.022, brass, pivot, G(side * 0.68, 1.45, 0.25), along((0.1, -0.6, 1)), segments=24)
        lib.sphere(tag + "Palm", 0.092, hide_dark, pivot, G(side * 0.71, 1.36, 0.37))
        for finger in range(4):
            spread = (finger - 1.5) * 0.065
            gtube("%sTalon%d" % (tag, finger), [(side * 0.71 + spread, 1.34, 0.42), (side * 0.71 + spread * 1.6, 1.30, 0.53), (side * 0.71 + spread * 1.6, 1.17, 0.56)], [0.034, 0.026, 0.003], bone, pivot, 9)
    finish(root, os.path.join(out_dir, "saltcoil.glb"))
    return root


def anchor(out_dir):
    """The tide anchor that the serpent is chained to."""
    iron = lib.material("Iron", "#4c5d62", 0.5, 0.8)
    rust = lib.material("Copper", "#9a6244", 0.6, 0.55)
    brass = lib.material("Brass", "#cfa56a", 0.36, 0.85)
    shells = lib.material("Barnacle", "#d8d0b6", 0.85)
    weed = lib.material("Kelp", "#4b8058", 0.85)
    void = lib.material("DarkLeather", "#101c20", 0.9)
    brine = lib.material("BrineGlow", "#79ecd8", 0.15, 0.0, "#1fae9a", 4.0)
    root, body, head, left, right = rig("TideAnchor", (0, 1.18, 0), (0.24, 0.46, -0.04))
    for index in range(9):
        a = index * TAU / 9
        lib.sphere("Rubble%d" % index, 0.135 + 0.03 * (index % 3), iron if index % 2 else shells, body, G(math.sin(a) * 0.27, 0.07, math.cos(a) * 0.25 - 0.04), scale=(1, 1, 0.66), segments=8, rings=6)
    gtube("Shank", [(0, 0.06, -0.04), (0, 0.60, -0.04), (0, 1.24, -0.04)], [0.135, 0.105, 0.088], iron, body, 8)
    for y, r in ((0.60, 0.125), (0.86, 0.116)):
        lib.torus("Band%.2f" % y, r, 0.026, rust, body, G(0, y, -0.04), segments=24)
    gtube("Stock", [(-0.42, 1.04, -0.04), (0, 1.07, -0.04), (0.42, 1.04, -0.04)], [0.050, 0.072, 0.050], rust, body, 14)
    for side in (-1, 1):
        lib.sphere("StockKnob%d" % side, 0.082, brass, body, G(side * 0.44, 1.04, -0.04))
    for index in range(6):
        a = index * 1.1
        gtube("Weed%d" % index, [(math.sin(a) * 0.10, 0.98 - index * 0.04, -0.04 + math.cos(a) * 0.10), (math.sin(a) * 0.19, 0.74, math.cos(a) * 0.19 - 0.04), (math.sin(a) * 0.17, 0.46 - 0.03 * index, math.cos(a) * 0.17 - 0.04)], [0.018, 0.026, 0.003], weed, body, 7)
    disc("LensRim", 0.165, 0.13, brass, head, (0, 1.28, 0.02), 0.03)
    disc("LensBed", 0.122, 0.04, void, head, (0, 1.28, 0.075), 0.0)
    lib.sphere("Lens", 0.098, brine, head, G(0, 1.28, 0.080), scale=(1, 0.5, 1))
    lib.plate("Pupil", [(0, 0.075), (0.020, 0), (0, -0.075), (-0.020, 0)], 0.02, void, head, G(0, 1.28, 0.132), bevel=0.004)
    lib.box("Lid", (0.34, 0.14, 0.05), iron, head, G(0, 1.395, 0.055), GR(0.3, 0, 0), bevel=0.02)
    facing_ring("Shackle", 0.130, 0.034, rust, head, (0, 1.555, -0.04))
    for index in range(3):
        ring = lib.torus("Link%d" % index, 0.062, 0.018, iron, head, G(-0.10 - index * 0.095, 1.62 - index * 0.025, 0.0 + index * 0.02), (math.pi / 2, 0, index * 1.4 + 0.4), segments=18, sides=8)
        ring.scale = (1.3, 0.85, 1)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        gtube(tag + "Arm", [(0, 0.20, -0.02), (side * 0.22, 0.17, 0.02), (side * 0.40, 0.32, 0.05), (side * 0.47, 0.54, 0.08)], [0.105, 0.098, 0.082, 0.060], iron, pivot, 14)
        fluke = [(0.0, 0.24), (0.13, -0.02), (0.05, -0.05), (0.0, -0.15), (-0.05, -0.05), (-0.13, -0.02)]
        lib.plate(tag + "Fluke", fluke, 0.075, rust, pivot, G(side * 0.475, 0.58, 0.10), (0, side * -0.12, side * 0.45), bevel=0.024)
        lib.plate(tag + "FlukeRune", [(0, 0.13), (0.022, 0.03), (0, -0.05), (-0.022, 0.03)], 0.02, brine, pivot, G(side * 0.490, 0.58, 0.146), (0, side * -0.12, side * 0.45), bevel=0.004)
        for index in range(3):
            r = 0.042 - index * 0.008
            glathe("%sLimpet%d" % (tag, index), [(r * 1.3, 0.0), (r * 0.8, r), (r * 0.35, r * 1.3)], shells, pivot, (side * (0.20 + index * 0.085), 0.25 + index * 0.055, 0.085), (0.9, 0, 0), segments=10)
    finish(root, os.path.join(out_dir, "anchor.glb"))
    return root


def smelter(out_dir):
    """A crucible on claw feet that wears its carrying yoke as a head."""
    clay = lib.material("Clay0", "#9a6a4e", 0.9)
    clay_dark = lib.material("Clay1", "#5d3d31", 0.92)
    iron = lib.material("Iron", "#49454c", 0.5, 0.8)
    brass = lib.material("Brass", "#cf9c56", 0.36, 0.85)
    glass = lib.material("Glass", "#9fd2dc", 0.1, 0.1, "#2f7f90", 0.8)
    void = lib.material("DarkLeather", "#1c1514", 0.95)
    fire = ember_mat()
    hot = lib.material("HotGlow", "#fff0b8", 0.2, 0.0, "#ffc04a", 5.5)
    root, body, head, left, right = rig("RefluxSmelter", (0, 1.86, 0), (0.70, 1.84, 0.0))
    for index in range(3):
        a = index * TAU / 3 + math.pi
        s, c = math.sin(a), math.cos(a)
        gtube("Leg%d" % index, [(s * 0.30, 0.82, c * 0.30), (s * 0.52, 0.56, c * 0.52), (s * 0.42, 0.14, c * 0.42)], [0.105, 0.082, 0.066], iron, body, 14)
        lib.sphere("Knee%d" % index, 0.095, brass, body, G(s * 0.52, 0.56, c * 0.52))
        for toe in range(3):
            b = a + (toe - 1) * 0.55
            gtube("Claw%d_%d" % (index, toe), [(s * 0.42, 0.10, c * 0.42), (s * 0.42 + math.sin(b) * 0.13, 0.075, c * 0.42 + math.cos(b) * 0.13), (s * 0.42 + math.sin(b) * 0.22, 0.01, c * 0.42 + math.cos(b) * 0.22)], [0.060, 0.044, 0.004], brass, body, 9)
    pot = glathe("Pot", [(0.001, 0.60), (0.22, 0.62), (0.42, 0.76), (0.56, 1.02), (0.60, 1.28), (0.575, 1.48), (0.60, 1.58), (0.66, 1.64), (0.65, 1.70), (0.57, 1.71), (0.54, 1.62), (0.001, 1.60)], clay, body, segments=48)
    for y, r in ((0.84, 0.485), (1.50, 0.590)):
        lib.torus("Hoop%.2f" % y, r, 0.034, iron, body, G(0, y, 0), segments=48)
        rivets("HoopStud%.2f_" % y, [(math.sin(i * TAU / 14) * (r + 0.030), y, math.cos(i * TAU / 14) * (r + 0.030)) for i in range(14)], 0.026, brass, body)
    lib.cylinder("Melt", 0.555, 0.03, fire, body, G(0, 1.655, 0), segments=44, bevel=0.0)
    for index in range(8):
        a = index * 2.4
        r = 0.12 + 0.05 * (index % 5) + 0.10 * (index % 2)
        lib.sphere("Bubble%d" % index, 0.052 + 0.014 * (index % 3), hot, body, G(math.sin(a) * r * 1.5, 1.672, math.cos(a) * r * 1.5), scale=(1, 1, 0.62), segments=14, rings=8)
    # A fire-cracked face in the clay: two eyes and a grate of a mouth.
    for side in (-1, 1):
        lib.plate("EyeVoid%d" % side, [(-0.115, -0.015), (0.0, -0.060), (0.110, -0.030), (0.095, 0.040), (-0.06, 0.055)] if side == -1 else [(-0.110, -0.030), (0.0, -0.060), (0.115, -0.015), (0.06, 0.055), (-0.095, 0.040)], 0.06, void, body, G(side * 0.195, 1.315, 0.560), (0.02, 0, side * 0.34), bevel=0.010)
        lib.sphere("Eye%d" % side, 0.046, hot, body, G(side * 0.190, 1.308, 0.585), scale=(1.25, 0.6, 0.75))
        gtube("Brow%d" % side, [(side * 0.055, 1.335, 0.610), (side * 0.19, 1.405, 0.585), (side * 0.325, 1.395, 0.505)], [0.026, 0.040, 0.018], clay_dark, body, 10)
    mouth = [(-0.23, 0.04), (-0.12, 0.075), (0.12, 0.075), (0.23, 0.04), (0.17, -0.075), (0.0, -0.115), (-0.17, -0.075)]
    lib.plate("Mouth", mouth, 0.09, iron, body, G(0, 1.065, 0.555), GR(-0.22, 0, 0), bevel=0.022)
    lib.plate("MouthFire", [(x * 0.82, y * 0.74) for x, y in mouth], 0.04, fire, body, G(0, 1.062, 0.592), GR(-0.22, 0, 0), bevel=0.006)
    for index in range(5):
        lib.box("Tooth%d" % index, (0.026, 0.04, 0.16 - abs(index - 2) * 0.022), iron, body, G((index - 2) * 0.072, 1.060, 0.612), GR(-0.22, 0, 0), bevel=0.008)
    for index in range(7):
        a = [0.95, 1.5, 2.1, -0.95, -1.5, -2.1, math.pi][index]
        y = 1.10 + 0.17 * (index % 3)
        r = 0.585
        lib.plate("Shard%d" % index, [(-0.07, -0.09), (0.05, -0.11), (0.085, 0.03), (0.01, 0.12), (-0.06, 0.07)], 0.05, glass, body, G(math.sin(a) * r, y, math.cos(a) * r), (0.1, 0.3 * (index % 3 - 1), a), bevel=0.012)
    for index, (x, low) in enumerate(((-0.34, 1.36), (0.36, 1.30), (0.08, 1.48))):
        z = math.sqrt(max(0.0, 0.64 ** 2 - x * x))
        gtube("Spill%d" % index, [(x, 1.70, z - 0.03), (x, 1.62, z + 0.035), (x, (1.6 + low) * 0.5, z - 0.005), (x, low, z - 0.035)], [0.050, 0.052, 0.036, 0.026], fire, body, 10)
    gtube("Yoke", [(-0.78, 1.86, 0), (-0.40, 2.00, 0), (0, 2.07, 0), (0.40, 2.00, 0), (0.78, 1.86, 0)], [0.052, 0.062, 0.072, 0.062, 0.052], iron, head, 14)
    for side in (-1, 1):
        lib.sphere("YokeKnob%d" % side, 0.088, brass, head, G(side * 0.80, 1.855, 0))
        lib.torus("YokeBand%d" % side, 0.072, 0.018, brass, head, G(side * 0.36, 2.015, 0), along((1, -side * 0.3, 0)), segments=22)
    facing_ring("YokeRing", 0.115, 0.032, brass, head, (0, 2.20, 0))
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        arm(tag, pivot, (side * 0.80, 1.84, 0.0), (side * 0.92, 1.46, 0.10), (side * 0.84, 1.16, 0.34), (0.072, 0.064, 0.054), iron, iron)
        lib.torus(tag + "Elbow", 0.068, 0.018, brass, pivot, G(side * 0.92, 1.46, 0.10), GR(0.3, 0, side * 0.3), segments=20)
        disc(tag + "Joint", 0.085, 0.10, brass, pivot, (side * 0.84, 1.14, 0.36), 0.02, 24)
        for jaw in (-1, 1):
            gtube("%sTong%d" % (tag, jaw), [(side * 0.84, 1.14, 0.38), (side * 0.84 + jaw * 0.13, 1.02, 0.46), (side * 0.84 + jaw * 0.12, 0.88, 0.54), (side * 0.84 + jaw * 0.025, 0.80, 0.58)], [0.040, 0.036, 0.032, 0.014], iron, pivot, 10)
        if side == -1:
            lib.sphere("Ingot", 0.075, hot, pivot, G(side * 0.84, 0.86, 0.555), segments=8, rings=6)
    finish(root, os.path.join(out_dir, "smelter.glb"))
    return root


def mimic(out_dir):
    """A hermit crab that polished its shell into a mirror."""
    shell_mat = lib.material("Teal", "#4f7a8c", 0.4, 0.3)
    shell_dark = lib.material("Midnight", "#294450", 0.6)
    flesh = lib.material("Skin", "#cf7d67", 0.6)
    flesh_dark = lib.material("Coral", "#94473f", 0.7)
    barnacle = lib.material("Barnacle", "#ddd5bd", 0.8)
    brass = lib.material("Brass", "#cba467", 0.36, 0.85)
    dark = lib.material("DarkLeather", "#101a1e", 0.6)
    eye = lib.material("EyeGlow", "#fff6d2", 0.2, 0.0, "#ffdc7a", 4.0)
    root, body, head, left, right = rig("BrineMimic", (0, 0.66, 0.40), (0.46, 0.58, 0.36))
    for side in (-1, 1):
        for row in range(3):
            z = 0.34 - row * 0.36
            knee, foot = (side * (0.80 + row * 0.03), 0.66, z * 1.35), (side * (1.00 + row * 0.02), 0.01, z * 1.75)
            gtube("Thigh%d_%d" % (side, row), [(side * 0.38, 0.40, z), (side * 0.62, 0.60, z * 1.2), knee], [0.085, 0.076, 0.060], flesh, body, 14)
            lib.sphere("Knee%d_%d" % (side, row), 0.070, flesh_dark, body, G(*knee))
            gtube("Shin%d_%d" % (side, row), [knee, (side * (0.93 + row * 0.02), 0.36, z * 1.6), foot], [0.058, 0.046, 0.004], flesh_dark, body, 12)
    lib.sphere("Belly", 0.46, flesh_dark, body, G(0, 0.42, 0.0), scale=(1.05, 1.05, 0.52))
    # A fat whorled shell with a spire that leans to one side.
    whorls = [((0.0, 0.66, -0.06), 0.62, 0.50), ((0.06, 1.00, -0.14), 0.47, 0.34), ((0.12, 1.25, -0.20), 0.33, 0.25), ((0.17, 1.43, -0.24), 0.21, 0.18), ((0.20, 1.56, -0.27), 0.12, 0.13)]
    for index, (at, r, h) in enumerate(whorls):
        whorl = lib.sphere("Whorl%d" % index, 1.0, shell_mat if index % 2 == 0 else shell_dark, body, G(*at), GR(-0.22, 0, -0.16), scale=(r * 1.08, r, h * 0.82), segments=36, rings=20)
        for knob in range(11 - index * 2):
            a = knob * TAU / (11 - index * 2)
            base = Vector(at) + Vector((math.sin(a) * r * 1.02, 0.02, math.cos(a) * r * 0.95))
            if index == 0 and math.cos(a) > 0.80:
                continue
            gtube("Knob%d_%d" % (index, knob), [tuple(base), tuple(base + Vector((math.sin(a) * 0.12, 0.09, math.cos(a) * 0.12)) * (1.0 - index * 0.14))], [0.066 - index * 0.010, 0.006], barnacle, body, 8)
    lib.lathe("SpireTip", [(0.08, 0.0), (0.04, 0.10), (0.001, 0.20)], barnacle, body, 12, G(0.215, 1.62, -0.285), (0.1, 0.18, 0))
    # The polished mirror plate in a frame of barnacles.
    tilt = 0.25
    mirror = lib.empty("Mirror", body, G(0, 0.80, 0.575))
    mirror.rotation_euler = (math.pi / 2 - tilt, 0, 0)
    bpy.context.view_layer.update()
    up = Vector((0, math.cos(tilt), -math.sin(tilt)))
    lib.torus("MirrorRim", 0.222, 0.034, brass, mirror, G(0, 0.80, 0.575), (math.pi / 2 - tilt, 0, 0), segments=44)
    lib.cylinder("MirrorBed", 0.215, 0.05, dark, mirror, G(0, 0.793, 0.545), (math.pi / 2 - tilt, 0, 0), segments=36, bevel=0.0)
    for index in range(12):
        a = index * TAU / 12
        at = Vector((math.sin(a) * 0.272, 0.80, 0.560)) + up * math.cos(a) * 0.272
        lib.sphere("MirrorShell%d" % index, 0.042 + 0.010 * (index % 3), barnacle, mirror, G(*at), segments=10, rings=7)
    lib.sphere("Face", 0.200, flesh, head, G(0, 0.45, 0.52), scale=(1.15, 0.85, 0.70))
    for side in (-1, 1):
        gtube("Stalk%d" % side, [(side * 0.12, 0.50, 0.60), (side * 0.31, 0.70, 0.74), (side * 0.36, 0.92, 0.78)], [0.042, 0.034, 0.036], flesh, head, 10)
        lib.sphere("Eye%d" % side, 0.080, eye, head, G(side * 0.365, 0.975, 0.79))
        lib.sphere("Pupil%d" % side, 0.036, dark, head, G(side * 0.362, 0.975, 0.852), scale=(0.75, 0.5, 1.25))
        lib.sphere("Lid%d" % side, 0.086, flesh_dark, head, G(side * 0.365, 1.000, 0.775), scale=(1.05, 1.0, 0.72))
        gtube("Mandible%d" % side, [(side * 0.10, 0.40, 0.66), (side * 0.12, 0.32, 0.75), (side * 0.035, 0.28, 0.78)], [0.040, 0.030, 0.004], barnacle, head, 9)
        gtube("Feeler%d" % side, [(side * 0.06, 0.52, 0.66), (side * 0.16, 0.54, 0.92), (side * 0.34, 0.44, 1.08)], [0.014, 0.010, 0.003], flesh_dark, head, 7)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        size = 1.35 if side == 1 else 0.95
        arm(tag, pivot, (side * 0.46, 0.48, 0.34), (side * 0.74, 0.52, 0.52), (side * 0.70, 0.50, 0.72), (0.095, 0.088, 0.080), flesh, flesh)
        at = Vector((side * 0.68, 0.50, 0.82))
        lib.sphere(tag + "Claw", 0.165 * size, flesh, pivot, G(*at), scale=(0.90, 1.10, 0.90))
        for jaw, dy in enumerate((0.085, -0.070)):
            gtube("%sJaw%d" % (tag, jaw), [tuple(at + Vector((0, dy * 0.7, 0.09)) * size), tuple(at + Vector((0, dy * 1.7, 0.22)) * size), tuple(at + Vector((-side * 0.02, dy * 0.25, 0.37)) * size)], [0.088 * size, 0.062 * size, 0.006], flesh if jaw == 0 else flesh_dark, pivot, 12)
            for tooth in range(3):
                lib.sphere("%sTooth%d_%d" % (tag, jaw, tooth), 0.020 * size, barnacle, pivot, G(*(at + Vector((0, dy * 0.90, 0.17 + tooth * 0.05)) * size)), segments=8, rings=6)
    finish(root, os.path.join(out_dir, "mimic.glb"))
    return root


def harp(out_dir):
    """The Mourning Harp: a veiled figure bent into the frame it plays."""
    slate = lib.material("Plum", "#352e4c", 0.85)
    slate_dark = lib.material("Midnight", "#262338", 0.92)
    bone = lib.material("Ceramic", "#8f8170", 0.6)
    pewter = lib.material("Iron", "#4d4c5e", 0.45, 0.75)
    gold = lib.material("Brass", "#b99562", 0.38, 0.8)
    void = lib.material("DarkLeather", "#12101a", 0.95)
    lilac = lib.material("StringGlow", "#b483d8", 0.2, 0.0, "#6a2fa0", 3.0)
    bright = lib.material("ColdGlow", "#e9ccff", 0.2, 0.0, "#b070f0", 4.5)
    root, body, head, left, right = rig("MourningHarp", (-0.38, 2.50, 0), (0.46, 2.14, -0.08))
    right.location = Vector(G(-0.66, 2.02, -0.06))
    bpy.context.view_layer.update()
    # Torn skirts under the sound-box.
    for index in range(13):
        a = index * TAU / 13
        s, c = math.sin(a), math.cos(a)
        low = 0.22 + 0.13 * ((index * 5) % 3)
        gtube("Skirt%d" % index, [(-0.22 + s * 0.28, 1.06, c * 0.22 - 0.08), (-0.20 + s * 0.42, 0.74, c * 0.33 - 0.08), (-0.18 + s * 0.38, low, c * 0.30 - 0.08)], [0.095, 0.118, 0.004], slate if index % 3 else slate_dark, body, 9)
    # The frame: sound-box, pillar and a neck that curls over like a mourner's back.
    gtube("SoundBox", [(-0.50, 0.94, -0.08), (-0.62, 1.40, -0.10), (-0.70, 1.92, -0.12), (-0.66, 2.36, -0.14)], [0.235, 0.225, 0.180, 0.130], slate, body, 22)
    gtube("SoundTrim", [(-0.40, 0.98, 0.125), (-0.50, 1.40, 0.115), (-0.58, 1.92, 0.055), (-0.57, 2.34, -0.015)], [0.026, 0.028, 0.026, 0.020], gold, body, 10)
    gtube("Neck", [(-0.66, 2.34, -0.14), (-0.64, 2.78, -0.15), (-0.42, 3.10, -0.14), (-0.06, 3.20, -0.12), (0.26, 3.04, -0.11), (0.48, 2.86, -0.10), (0.64, 2.96, -0.10), (0.66, 3.12, -0.10), (0.54, 3.18, -0.10)], [0.128, 0.112, 0.102, 0.094, 0.082, 0.078, 0.066, 0.050, 0.020], bone, body, 18)
    gtube("NeckTrim", [(-0.68, 2.80, -0.05), (-0.43, 3.17, -0.04), (-0.05, 3.275, -0.03), (0.28, 3.11, -0.025), (0.47, 2.925, -0.02)], [0.018, 0.020, 0.020, 0.018, 0.014], gold, body, 8)
    gtube("Pillar", [(0.46, 2.88, -0.10), (0.52, 2.20, -0.08), (0.52, 1.50, -0.06), (0.46, 0.96, -0.05)], [0.076, 0.070, 0.074, 0.096], pewter, body, 18)
    for y, x in ((2.56, 0.495), (1.80, 0.525), (1.24, 0.495)):
        lib.torus("PillarBand%.2f" % y, 0.086, 0.020, gold, body, G(x, y, -0.07), segments=24)
    gtube("Foot", [(-0.56, 0.96, -0.06), (0.0, 0.90, -0.02), (0.50, 0.98, -0.05)], [0.170, 0.125, 0.105], bone, body, 18)
    for index in range(4):
        y = 1.16 + index * 0.22
        x = -0.53 - index * 0.030
        disc("Sound%d" % index, 0.062 - index * 0.006, 0.04, gold, body, (x - 0.10, y, 0.105 - index * 0.016), 0.010, 24)
        disc("SoundHole%d" % index, 0.040 - index * 0.004, 0.02, lilac, body, (x - 0.10, y, 0.130 - index * 0.016), 0.0, 20)
    strings = lib.empty("Strings", body, G(0, 1.86, 0))
    for index in range(10):
        x = -0.34 + index * 0.082
        top = 3.09 - abs(x + 0.06) * 0.46
        low = 1.00 + index * 0.004
        mat = bright if index in (2, 5, 8) else lilac
        gtube("String%d" % index, [(x - 0.03, top, 0.02), (x + 0.02, low, 0.06)], [0.011 if mat is bright else 0.0075] * 2, mat, strings, 7)
        gtube("Peg%d" % index, [(x - 0.03, top + 0.02, -0.06), (x - 0.03, top + 0.02, 0.045)], [0.019, 0.016], gold, body, 8)
        lib.sphere("Pin%d" % index, 0.020, gold, body, G(x + 0.02, low - 0.01, 0.070), segments=8, rings=6)
    # The mourner's head, bowed under a veil on the sound-box side.
    lib.sphere("Skull", 0.150, bone, head, G(-0.40, 2.62, 0.10), GR(0.25, 0, 0), scale=(0.92, 0.95, 1.22))
    veil = glathe("Veil", [(0.275, 2.20), (0.245, 2.40), (0.205, 2.62), (0.165, 2.78), (0.08, 2.88), (0.001, 2.90)], slate, head, (-0.42, 0, 0.02), (0, math.pi, 0), segments=40, arc=TAU * 0.72, closed_bottom=False, wobble=lambda a, h: 0.018 * math.sin(a * 9) * max(0.0, 2.7 - h) * 2)
    lib.solidify(veil, 0.022)
    lib.subdivide(veil, 1)
    for side in (-1, 1):
        lib.sphere("Socket%d" % side, 0.040, void, head, G(-0.40 + side * 0.056, 2.630, 0.212), scale=(1.1, 0.6, 0.8))
        lib.sphere("Eye%d" % side, 0.016, bright, head, G(-0.40 + side * 0.056, 2.622, 0.236), scale=(1.6, 0.6, 0.7))
        gtube("Tear%d" % side, [(-0.40 + side * 0.058, 2.60, 0.234), (-0.40 + side * 0.062, 2.47, 0.222)], [0.010, 0.003], bright, head, 6)
    gtube("Nose", [(-0.40, 2.62, 0.236), (-0.40, 2.555, 0.258), (-0.40, 2.540, 0.236)], [0.008, 0.015, 0.008], bone, head, 8)
    gtube("Lips", [(-0.44, 2.485, 0.222), (-0.40, 2.495, 0.232), (-0.36, 2.485, 0.222)], [0.004, 0.008, 0.004], void, head, 6)
    glathe("Circlet", [(0.185, 2.735), (0.198, 2.760), (0.180, 2.785)], gold, head, (-0.415, 0, 0.03), segments=32)
    for side, pivot, base in ((1, left, (0.48, 2.12, -0.06)), (-1, right, (-0.70, 1.98, -0.05))):
        tag = "Left" if side == 1 else "Right"
        elbow = (base[0] + side * 0.24, base[1] - 0.34, 0.10)
        wrist = (base[0] + side * 0.20, base[1] - 0.64, 0.34)
        arm(tag, pivot, base, elbow, wrist, (0.095, 0.075, 0.056), slate, bone)
        sleeve = glathe(tag + "Sleeve", [(0.19, -0.26), (0.15, -0.08), (0.10, 0.10)], slate, pivot, ((base[0] + elbow[0]) * 0.5, (base[1] + elbow[1]) * 0.5, 0.02), (0, 0, side * 0.55), segments=28, closed_bottom=False, wobble=lambda a, h: 0.014 * math.sin(a * 7))
        lib.torus(tag + "Bangle", 0.066, 0.016, gold, pivot, G(*wrist), along((0, -0.7, 1)), segments=20)
        at = Vector(wrist) + Vector((0, -0.05, 0.05))
        lib.sphere(tag + "Palm", 0.062, bone, pivot, G(*at))
        for finger in range(4):
            spread = (finger - 1.5) * 0.036
            gtube("%sFinger%d" % (tag, finger), [tuple(at + Vector((spread, -0.02, 0.03))), tuple(at + Vector((spread * 1.9, -0.07, 0.13))), tuple(at + Vector((spread * 2.1, -0.19, 0.17)))], [0.020, 0.016, 0.003], bone, pivot, 8)
    # Right hand swings a mourning bell.
    top = Vector((-0.90, 1.28, 0.41))
    gtube("BellCord", [tuple(top), tuple(top - Vector((0, 0.16, -0.02)))], [0.014, 0.014], gold, right, 8)
    bell("HandBell", 0.135, 0.22, pewter, right, (-0.90, 0.90, 0.43))
    lib.torus("HandBellRim", 0.142, 0.017, gold, right, G(-0.90, 0.912, 0.43), segments=30)
    lib.sphere("HandClapper", 0.038, bright, right, G(-0.90, 0.885, 0.43))
    finish(root, os.path.join(out_dir, "harp.glb"))
    return root


def shade(out_dir):
    """An echo given a shape: a hooded hush around a ringing hollow."""
    veil = lib.material("Plum", "#5d4f94", 0.7)
    deep = lib.material("Midnight", "#2c2450", 0.85)
    silver = lib.material("Silver", "#aeb0c8", 0.35, 0.5)
    void = lib.material("DarkLeather", "#0d0a1a", 0.95)
    glow = lib.material("EchoGlow", "#d2baff", 0.2, 0.0, "#8552e6", 4.0)
    root, body, head, left, right = rig("EchoShade", (0, 1.70, 0), (0.27, 1.58, 0.0))
    robe(body, deep, None, [(0.16, 0.44), (0.28, 0.80), (0.26, 1.24)], 6, 0.80, name="Under")
    for layer, (count, r, low, high, mat) in enumerate(((11, 0.34, 0.24, 1.16, veil), (9, 0.37, 0.56, 1.40, deep))):
        for index in range(count):
            a = (index + 0.5 * layer) * TAU / count
            s, c = math.sin(a), math.cos(a)
            if layer == 1 and c > 0.75:
                continue
            drop = low + 0.12 * ((index * 5) % 3)
            gtube("Wisp%d_%d" % (layer, index), [(s * r * 0.66, high, c * r * 0.56), (s * r, (high + drop) * 0.55, c * r * 0.86), (s * r * 1.08 + 0.05, drop + 0.14, c * r * 0.94), (s * r * 0.9 + 0.10, drop, c * r * 0.8)], [0.062, 0.088, 0.060, 0.003], mat, body, 9)
    squash(glathe("Chest", [(0.23, 1.14), (0.29, 1.36), (0.32, 1.54), (0.22, 1.68), (0.10, 1.74)], veil, body, segments=32), 0.72)
    hollow = (0, 1.22, 0.30)
    disc("Hollow", 0.200, 0.10, void, body, (0, 1.22, 0.205), 0.03, 40)
    res = lib.empty("Resonator", body, G(*hollow))
    outer = lib.empty("Outer", res, G(*hollow))
    lib.torus("OuterRing", 0.222, 0.019, silver, outer, G(*hollow), (math.pi / 2, 0, 0), segments=44)
    for index in range(4):
        a = index * TAU / 4
        lib.sphere("OuterBead%d" % index, 0.034, glow, outer, G(math.sin(a) * 0.222, 1.22 + math.cos(a) * 0.222, 0.30), segments=12, rings=8)
    inner = lib.empty("Inner", res, G(*hollow))
    lib.torus("InnerRing", 0.142, 0.015, silver, inner, G(*hollow), (0, math.pi / 2, 0), segments=36)
    lib.lathe("Note", [(0.001, -0.10), (0.062, 0.0), (0.001, 0.10)], glow, res, 8, G(*hollow), smooth_shade=False)
    lib.empty("Core", res, G(*hollow))
    cowl = glathe("Cowl", [(0.25, 1.62), (0.265, 1.76), (0.245, 1.96), (0.17, 2.16), (0.07, 2.34), (0.001, 2.42)], veil, head, (0, 0, -0.04), (0, math.pi, 0), segments=36, arc=TAU * 0.74, closed_bottom=False)
    for vertex in cowl.data.vertices:
        lift = max(0.0, vertex.co.z - 2.0)
        vertex.co.y -= lift * 0.45
    lib.solidify(cowl, 0.028)
    lib.subdivide(cowl, 1)
    lib.sphere("CowlShade", 0.205, void, head, G(0, 1.88, -0.04), scale=(1, 0.9, 1.2))
    lib.plate("Mask", [(-0.115, 0.13), (0.0, 0.17), (0.115, 0.13), (0.11, -0.03), (0.045, -0.15), (0.0, -0.18), (-0.045, -0.15), (-0.11, -0.03)], 0.05, silver, head, G(0, 1.885, 0.135), bevel=0.020)
    for side in (-1, 1):
        lib.box("Eye%d" % side, (0.066, 0.02, 0.020), glow, head, G(side * 0.052, 1.915, 0.166), GR(0, 0, -side * 0.20), bevel=0.005)
        gtube("Trim%d" % side, [(0.0, 2.12, 0.150), (side * 0.13, 2.04, 0.150), (side * 0.185, 1.88, 0.135), (side * 0.165, 1.68, 0.125)], [0.013, 0.015, 0.015, 0.011], silver, head, 8)
    lib.box("Hush", (0.012, 0.02, 0.085), void, head, G(0, 1.805, 0.164), bevel=0.0)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.46, 1.32, 0.08), (side * 0.48, 1.08, 0.28)
        gtube(tag + "Sleeve", [(side * 0.27, 1.58, 0.0), elbow, (side * 0.485, 1.13, 0.22)], [0.090, 0.098, 0.120], veil, pivot, 18)
        gtube(tag + "SleeveTail", [(side * 0.48, 1.16, 0.16), (side * 0.51, 0.94, 0.14), (side * 0.49, 0.72, 0.17)], [0.092, 0.058, 0.003], deep, pivot, 10)
        for finger in range(4):
            spread = (finger - 1.5) * 0.034
            gtube("%sFinger%d" % (tag, finger), [(side * 0.485 + spread, 1.11, 0.28), (side * 0.485 + spread * 1.8, 1.05, 0.38), (side * 0.485 + spread * 2.0, 0.92, 0.41)], [0.020, 0.015, 0.003], silver, pivot, 8)
    finish(root, os.path.join(out_dir, "shade.glb"))
    return root


def bomb(out_dir):
    """A slag bomb on three stubby legs, grinning at its own fuse."""
    clay = lib.material("Clay0", "#8a5d45", 0.9)
    iron = lib.material("Iron", "#4c4850", 0.5, 0.8)
    brass = lib.material("Brass", "#cb9a56", 0.36, 0.85)
    cord = lib.material("GoldSilk", "#b98f58", 0.85)
    void = lib.material("DarkLeather", "#1b1414", 0.95)
    fire = ember_mat()
    hot = lib.material("HotGlow", "#fff0b8", 0.2, 0.0, "#ffc04a", 5.5)
    root, body, _head, left, right = rig("SlagBomb", None, (0.54, 0.98, 0.0))
    for index in range(3):
        a = index * TAU / 3 + math.pi
        s, c = math.sin(a), math.cos(a)
        gtube("Leg%d" % index, [(s * 0.28, 0.42, c * 0.28), (s * 0.42, 0.24, c * 0.42), (s * 0.40, 0.08, c * 0.40)], [0.085, 0.072, 0.066], iron, body, 12)
        lib.sphere("Foot%d" % index, 0.098, brass, body, G(s * 0.41, 0.055, c * 0.41), scale=(1.1, 1.2, 0.58))
    ball = lib.sphere("Shell", 0.56, clay, body, G(0, 0.78, 0), scale=(1, 1, 0.94), segments=44, rings=28)
    for name, turn in (("BandA", 0.0), ("BandB", math.pi / 2)):
        lib.torus(name, 0.562, 0.036, iron, body, G(0, 0.78, 0), (math.pi / 2, 0, turn + 0.785), segments=52).scale = (1, 1, 1)
    lib.torus("Belt", 0.560, 0.040, iron, body, G(0, 0.58, 0), segments=52).scale = (0.95, 0.95, 1)
    for index in range(12):
        a = index * TAU / 12
        lib.sphere("Stud%d" % index, 0.030, brass, body, G(math.sin(a) * 0.565, 0.58, math.cos(a) * 0.565), segments=10, rings=6)
    core = lib.empty("Core", body, G(0, 0.76, 0))
    grin = [(-0.24, 0.05), (-0.12, 0.0), (0.0, -0.015), (0.12, 0.0), (0.24, 0.05), (0.17, -0.085), (0.0, -0.135), (-0.17, -0.085)]
    lib.plate("Grin", grin, 0.07, fire, core, G(0, 0.775, 0.525), bevel=0.008)
    for index in range(5):
        x = (index - 2) * 0.082
        lib.box("GrinTooth%d" % index, (0.018, 0.05, 0.15), void, core, G(x, 0.735, 0.556), bevel=0.004)
    for side in (-1, 1):
        lib.plate("Eye%d" % side, [(-0.085, -0.02), (0.06, -0.055), (0.085, 0.010), (-0.035, 0.055)] if side == 1 else [(-0.06, -0.055), (0.085, -0.02), (0.035, 0.055), (-0.085, 0.010)], 0.07, hot, core, G(side * 0.165, 0.955, 0.485), (-0.32, side * -0.10, side * 0.30), bevel=0.010)
    for index, a in enumerate((1.35, 1.95, 2.75, -1.35, -1.95, -2.75)):
        points = [(math.sin(a + d) * 0.552, 0.80 + h, math.cos(a + d) * 0.552) for d, h in ((-0.10, 0.17), (0.04, 0.06), (-0.04, -0.03), (0.09, -0.13))]
        gtube("Crack%d" % index, points, [0.008, 0.024, 0.026, 0.006], fire, core, 8)
    glathe("Neck", [(0.19, 1.24), (0.165, 1.30), (0.150, 1.38), (0.18, 1.40), (0.17, 1.44), (0.001, 1.44)], iron, body, segments=28)
    lib.torus("NeckRing", 0.176, 0.024, brass, body, G(0, 1.405, 0), segments=28)
    fuse = lib.empty("Fuse", body, G(0, 1.36, 0))
    rope = [(0, 1.42, 0), (0.03, 1.54, 0.02), (0.11, 1.64, 0.06), (0.21, 1.67, 0.12), (0.26, 1.63, 0.17)]
    gtube("FuseCord", rope, [0.034, 0.032, 0.030, 0.028, 0.026], cord, fuse, 12)
    for index in range(4):
        at = Vector(rope[index]).lerp(Vector(rope[index + 1]), 0.5)
        lib.torus("FuseTwist%d" % index, 0.032, 0.008, clay, fuse, G(*at), along(Vector(rope[index + 1]) - Vector(rope[index])), segments=16)
    spark = lib.empty("Spark", fuse, G(0.26, 1.64, 0.17))
    lib.sphere("SparkBall", 0.044, hot, spark, G(0.265, 1.635, 0.175), segments=14, rings=8)
    for index in range(7):
        a, b = index * 2.4, -0.9 + index * 0.30
        out = Vector((math.cos(b) * math.sin(a), math.sin(b), math.cos(b) * math.cos(a)))
        base = Vector((0.265, 1.635, 0.175))
        gtube("SparkRay%d" % index, [tuple(base + out * 0.03), tuple(base + out * (0.10 + 0.03 * (index % 2)))], [0.014, 0.002], hot, spark, 6)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        gtube(tag + "Lug", [(side * 0.50, 0.98, 0), (side * 0.62, 0.99, 0)], [0.066, 0.052], iron, pivot, 12)
        facing_ring(tag + "Handle", 0.105, 0.027, brass, pivot, (side * 0.665, 0.90, 0.0))
    finish(root, os.path.join(out_dir, "bomb.glb"))
    return root


BUILDERS = {
    "driver": driver, "skimmer": skimmer, "crawler": crawler, "siltlamp": siltlamp, "saltcoil": saltcoil, "anchor": anchor,
    "smelter": smelter, "mimic": mimic, "harp": harp, "shade": shade, "bomb": bomb,
}


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out_dir = args[0]
    preview_dir = args[1] if len(args) > 1 else ""
    os.makedirs(out_dir, exist_ok=True)
    for name in args[2:] or list(BUILDERS):
        lib.reset_scene()
        root = BUILDERS[name](out_dir)
        if preview_dir:
            preview(root, os.path.join(preview_dir, name + ".png"), 2.9)


if __name__ == "__main__":
    main()
