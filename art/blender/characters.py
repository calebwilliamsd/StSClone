"""Build the vertical slice's Bellkeeper and Drowned Carillon.

Usage:
  blender -b --factory-startup -P art/blender/characters.py -- <godot models dir> [preview dir]

Positions are written in Godot coordinates (x right, y up, z toward the
character's front) through G(), so the rig pivots match combat_stage.gd.
Each character exports as one glTF with a Body node holding LeftArm,
RightArm, Head and Mantle pivots, the names the combat poses animate.
"""
import math
import os
import random
import sys

sys.path.append(os.path.dirname(__file__))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import lib  # noqa: E402


def G(x, y, z):
    return (x, -z, y)


def GR(x, y, z):
    """Rotation in Godot axes, applied as Blender Euler angles."""
    return (x, -z, y)


def gtube(name, points, radii, mat, parent, segments=14):
    return lib.tube(name, [G(*p) for p in points], radii, mat, parent, segments)


def glathe(name, profile, mat, parent, at=(0, 0, 0), rotation=(0, 0, 0), **kw):
    """Profile is (radius, height) about the Godot Y axis, placed at `at`."""
    obj = lib.lathe(name, profile, mat, None, location=G(*at), **kw)
    obj.rotation_euler = GR(*rotation)
    if parent is not None:
        bpy.context.view_layer.update()
        world = obj.matrix_world.copy()
        obj.parent = parent
        obj.matrix_world = world
    return obj


def bell_profile(radius, height, lip=0.12):
    """A church-bell silhouette, mouth at height 0, crown at `height`."""
    points = [
        (radius * 1.00, 0.0), (radius * 1.06, height * 0.05), (radius * 0.98, height * 0.12),
        (radius * 0.84, height * 0.28), (radius * 0.74, height * 0.50), (radius * 0.70, height * 0.70),
        (radius * 0.66, height * 0.84), (radius * 0.6, height * 0.92), (radius * 0.44, height * 0.975),
        (radius * 0.22, height * 0.997), (radius * 0.0001, height * 1.0)
    ]
    inner = [(r * (1.0 - lip), h * 0.92) for r, h in reversed(points[1:-1])]
    return points + [(0.0001, height * 0.9)] if False else points, inner


def bell(name, radius, height, mat, parent, at, rotation=(0, 0, 0), segments=40, inner_mat=None):
    outer, _ = bell_profile(radius, height)
    shell = glathe(name, outer, mat, parent, at, rotation, segments=segments, closed_bottom=False)
    lib.solidify(shell, radius * 0.09)
    lib.subdivide(shell, 1)
    return shell


# ---------------------------------------------------------------------------

def bellkeeper(out_dir):
    teal = lib.material("Teal", "#2b7e78", 0.82)
    cloak = lib.material("Cloak", "#1f5653", 0.92)
    cloth = lib.material("Cloth", "#2a3338", 0.95)
    leather = lib.material("Leather", "#5a3a2c", 0.78)
    dark_leather = lib.material("DarkLeather", "#2e2220", 0.8)
    brass = lib.material("Brass", "#d9b46e", 0.34, 0.92)
    copper = lib.material("Copper", "#c47a4f", 0.42, 0.88)
    steel = lib.material("Steel", "#727c86", 0.38, 0.85)
    thread = lib.material("Thread", "#c9b27a", 0.8)
    ember = lib.material("Ember", "#ffcf7a", 0.4, 0.0, "#ffb347", 6.0)

    root = lib.empty("Bellkeeper")
    body = lib.empty("Body", root)

    for side in (-1, 1):
        step = 0.16 if side == -1 else -0.12
        x = side * 0.20
        gtube("Leg%d" % side, [(side * 0.15, 1.0, 0.0), (x, 0.58, step * 0.6 + 0.03), (x * 1.08, 0.17, step)],
              [0.15, 0.115, 0.095], cloth, body)
        boot = glathe("Boot%d" % side, [(0.13, 0.0), (0.135, 0.05), (0.12, 0.16), (0.105, 0.30), (0.11, 0.34)],
                      dark_leather, body, (x * 1.08, 0.0, step + 0.03), segments=20)
        boot.scale = (1.0, 1.35, 1.0)
        lib.subdivide(boot, 1)
        lib.box("BootCuff%d" % side, (0.25, 0.25, 0.06), leather, body, G(x * 1.08, 0.33, step + 0.02), bevel=0.02)
        lib.plate("Knee%d" % side, [(-0.08, 0.07), (0.08, 0.07), (0.1, -0.02), (0.0, -0.1), (-0.1, -0.02)], 0.035,
                  copper, body, G(x, 0.62, step * 0.6 + 0.13), GR(-0.2, 0, 0), bevel=0.01)

    torso = glathe("Coat", [(0.24, 0.84), (0.29, 0.96), (0.30, 1.10), (0.35, 1.36), (0.37, 1.52),
                             (0.31, 1.68), (0.19, 1.80), (0.12, 1.86)], teal, body, segments=28)
    torso.scale = (1.0, 0.74, 1.0)
    lib.subdivide(torso, 2)
    skirt = glathe("CoatSkirt", [(0.30, 1.02), (0.36, 0.80), (0.42, 0.56), (0.45, 0.44)], teal, body,
                   segments=36, arc=math.tau * 0.80, wobble=lambda a, h: math.sin(a * 9) * 0.025 * (1.05 - h),
                   closed_top=False, closed_bottom=False, rotation=(0, math.pi, 0))
    skirt.scale = (1.0, 0.78, 1.0)
    lib.solidify(skirt, 0.025)
    lib.subdivide(skirt, 1)
    belt = glathe("Belt", [(0.315, 0.98), (0.32, 1.06)], leather, body, segments=28, closed_top=False, closed_bottom=False)
    belt.scale = (1.0, 0.8, 1.0)
    lib.solidify(belt, 0.03)
    lib.box("Buckle", (0.15, 0.05, 0.12), brass, body, G(0.0, 1.02, 0.27), bevel=0.015)
    lib.box("BuckleCenter", (0.07, 0.03, 0.05), dark_leather, body, G(0.0, 1.02, 0.295), bevel=0.008)
    gtube("Bandolier", [(-0.30, 1.62, 0.18), (-0.12, 1.42, 0.27), (0.10, 1.20, 0.27), (0.28, 1.02, 0.2)],
          [0.035, 0.035, 0.035, 0.035], leather, body, segments=8)
    for index, (bx, by) in enumerate([(-0.15, 1.40), (0.0, 1.27), (0.15, 1.13)]):
        bell("Charm%d" % index, 0.045, 0.08, brass, body, (bx, by - 0.09, 0.30), segments=16)
    pouch = lib.box("Pouch", (0.14, 0.12, 0.16), leather, body, G(0.27, 0.90, 0.14), (0, 0, 0.2), bevel=0.03)
    # Bell-shaped pauldrons.
    for side in (-1, 1):
        for layer in range(3):
            dome = lib.sphere("Pauldron%d_%d" % (side, layer), 0.17 - layer * 0.025, copper if layer != 1 else brass,
                              body, G(side * (0.36 + layer * 0.03), 1.64 - layer * 0.07, 0.0),
                              GR(0, 0, -side * (0.35 + layer * 0.15)), scale=(1.15, 1.0, 0.55))
        lib.sphere("PauldronRivet%d" % side, 0.025, brass, body, G(side * 0.36, 1.73, 0.1))
    # Cloak.
    mantle = lib.empty("Mantle", body, G(0.0, 1.78, -0.05))
    cape = glathe("Cape", [(0.24, 1.80), (0.36, 1.62), (0.46, 1.20), (0.55, 0.70), (0.60, 0.36)], cloak, mantle,
                  segments=40, arc=math.tau * 0.55, closed_top=False, closed_bottom=False, rotation=(0, math.pi, 0),
                  wobble=lambda a, h: math.sin(a * 11) * 0.03 * max(0.0, 1.5 - h))
    cape.scale = (1.0, 0.72, 1.0)
    lib.solidify(cape, 0.03)
    lib.subdivide(cape, 1)
    collar = glathe("Collar", [(0.20, 1.76), (0.26, 1.86), (0.23, 1.94)], cloak, mantle, segments=28,
                    closed_top=False, closed_bottom=False)
    lib.solidify(collar, 0.03)
    lib.subdivide(collar, 1)
    clasp = lib.sphere("Clasp", 0.05, brass, mantle, G(0.0, 1.80, 0.24), scale=(1, 0.5, 1))

    head = lib.empty("Head", body, G(0.0, 1.95, 0.02))
    hood = glathe("Hood", [(0.17, 1.84), (0.25, 2.0), (0.245, 2.20), (0.18, 2.36), (0.08, 2.50), (0.005, 2.60)],
                  cloak, head, (0.0, 0.0, -0.04), segments=28, arc=math.tau * 0.78, rotation=(0, math.pi, 0),
                  closed_top=True, closed_bottom=False)
    for vertex in hood.data.vertices:
        height = vertex.co.z
        if height > 2.25:
            vertex.co.y += (height - 2.25) ** 2 * 1.8
    lib.solidify(hood, 0.025)
    lib.subdivide(hood, 2)
    face = lib.sphere("Shadow", 0.16, cloth, head, G(0.0, 2.14, 0.02), scale=(1.0, 0.9, 1.15))
    mask = lib.sphere("Mask", 0.15, brass, head, G(0.0, 2.13, 0.11), scale=(0.95, 0.55, 1.2), segments=32, rings=18)
    lib.box("Brow", (0.24, 0.06, 0.045), copper, head, G(0.0, 2.22, 0.185), bevel=0.015)
    gtube("Nose", [(0.0, 2.19, 0.20), (0.0, 2.08, 0.215)], [0.022, 0.03], copper, head, segments=8)
    for side in (-1, 1):
        lib.box("EyeSlit%d" % side, (0.075, 0.02, 0.018), ember, head, G(side * 0.058, 2.165, 0.188),
                GR(0, side * 0.3, side * 0.15), bevel=0.005)
        gtube("Rivet%d" % side, [(side * 0.11, 2.05, 0.15), (side * 0.11, 2.05, 0.17)], [0.014, 0.014], steel, head, 6)
    gtube("Stitch", [(-0.2, 2.2, 0.12), (-0.08, 2.48, 0.06), (0.12, 2.34, 0.1)], [0.008] * 3, thread, head, 5)

    guard = lib.empty("LeftArm", body, G(0.36, 1.60, -0.015))
    gtube("LeftUpper", [(0.36, 1.60, -0.015), (0.44, 1.32, 0.03)], [0.12, 0.10], teal, guard)
    gtube("LeftFore", [(0.44, 1.32, 0.03), (0.50, 1.20, 0.22)], [0.095, 0.08], leather, guard)
    for t in (0.35, 0.75):
        a = Vector((0.44, 1.32, 0.03)).lerp(Vector((0.50, 1.20, 0.22)), t)
        lib.torus("Band%.2f" % t, 0.09, 0.014, brass, guard, G(*a), GR(math.pi / 2 - 0.6, 0, 0))
    lib.sphere("LeftHand", 0.07, dark_leather, guard, G(0.51, 1.18, 0.29))
    buckler = bell("Buckler", 0.25, 0.14, brass, guard, (0.53, 1.22, 0.34), (math.pi / 2, 0.35, 0), segments=36)
    lib.torus("BucklerRing", 0.20, 0.022, copper, guard, G(0.54, 1.22, 0.36), GR(0, 0.35, 0))
    lib.sphere("BucklerBoss", 0.06, copper, guard, G(0.56, 1.22, 0.47), scale=(1, 0.6, 1))

    weapon = lib.empty("RightArm", body, G(-0.36, 1.61, 0.02))
    gtube("RightUpper", [(-0.36, 1.61, 0.02), (-0.50, 1.34, 0.08)], [0.12, 0.10], teal, weapon)
    gtube("RightFore", [(-0.50, 1.34, 0.08), (-0.54, 1.15, 0.26)], [0.095, 0.08], leather, weapon)
    lib.sphere("RightHand", 0.075, dark_leather, weapon, G(-0.54, 1.14, 0.29))
    grip = Vector((-0.54, 1.14, 0.29))
    top = Vector((-0.86, 2.06, 0.36))
    axis = (top - grip).normalized()
    gtube("Haft", [grip - axis * 0.32, top], [0.034, 0.03], leather, weapon, segments=10)
    for t in (-0.25, 0.1, 0.5):
        point = grip + axis * t
        gtube("Wrap%.2f" % t, [point - axis * 0.03, point + axis * 0.03], [0.042, 0.042], brass, weapon, 10)
    # The hammer head is a small bell, mouth forward, with a spike behind.
    head_center = top + axis * 0.05
    hammer = bell("HammerBell", 0.15, 0.30, copper, weapon, tuple(head_center + Vector((0, 0, -0.14))),
                  (math.pi / 2, 0, 0), segments=32)
    lib.torus("HammerLip", 0.15, 0.025, brass, weapon, G(*(head_center + Vector((0, 0, 0.16)))), GR(0, 0, 0))
    gtube("HammerSpike", [tuple(head_center + Vector((0, 0, -0.14))), tuple(head_center + Vector((0, 0, -0.36)))],
          [0.06, 0.01], steel, weapon, segments=10)
    lib.sphere("HammerKnob", 0.05, brass, weapon, G(*(top + axis * 0.17)))

    finish(root, os.path.join(out_dir, "bellkeeper.glb"))
    return root


# ---------------------------------------------------------------------------

def carillon(out_dir):
    random.seed(11)
    bronze = lib.material("Bronze", "#b07a4c", 0.38, 0.9)
    patina = lib.material("Patina", "#4f8f80", 0.7, 0.3)
    stone = lib.material("Stone", "#6c7480", 0.92)
    dark_stone = lib.material("DarkStone", "#3a3f4a", 0.94)
    iron = lib.material("Iron", "#3b3f48", 0.55, 0.8)
    brass = lib.material("Brass", "#d9b46e", 0.34, 0.92)
    kelp = lib.material("Kelp", "#2e4a2a", 0.7)
    shell = lib.material("Barnacle", "#c9c2b0", 0.85)
    amber = lib.material("Amber", "#ffb35a", 0.4, 0.0, "#ff8c2a", 9.0)
    void = lib.material("Void", "#0d0f14", 0.95)

    root = lib.empty("DrownedCarillon")
    body = lib.empty("Body", root)

    for side in (-1, 1):
        toe = 0.12 if side == -1 else -0.12
        foot = lib.box("Foot%d" % side, (0.62, 0.78, 0.36), stone, body, G(side * 0.55, 0.18, toe + 0.08),
                       GR(0, side * 0.12, 0), bevel=0.08)
        lib.displace(foot, 0.03, 0.25)
        lib.box("Toe%d" % side, (0.5, 0.24, 0.2), dark_stone, body, G(side * 0.55, 0.1, toe + 0.48), bevel=0.06)
        gtube("Thigh%d" % side, [(side * 0.40, 1.25, -0.05), (side * 0.52, 0.72, toe * 0.6), (side * 0.55, 0.34, toe)],
              [0.24, 0.21, 0.19], iron, body)
        lib.torus("KneeBand%d" % side, 0.22, 0.04, brass, body, G(side * 0.52, 0.72, toe * 0.6), GR(0, 0, 0))
        knee = lib.box("KneePlate%d" % side, (0.32, 0.12, 0.34), stone, body, G(side * 0.52, 0.72, toe * 0.6 + 0.2),
                       GR(-0.15, 0, 0), bevel=0.04)

    # The torso is a great cracked bell, mouth down, hanging from the shoulders.
    outer, _ = bell_profile(0.86, 1.55)
    torso_profile = [(r, 1.02 + h) for r, h in outer]
    torso = glathe("BellBody", torso_profile, bronze, body, segments=56, closed_bottom=False)
    torso.scale = (1.0, 0.86, 1.0)
    lib.solidify(torso, 0.07)
    lib.subdivide(torso, 1)
    lib.displace(torso, 0.025, 0.35)
    glow = lib.material("DeepGlow", "#1f6f6a", 0.5, 0.0, "#3fd0b8", 2.5)
    interior = glathe("BellMouth", [(0.80, 1.06), (0.5, 1.4), (0.001, 1.75)], glow, body, segments=32)
    interior.scale = (1.0, 0.86, 1.0)
    for height, radius in ((1.10, 0.90), (1.24, 0.84), (2.22, 0.57)):
        ring = lib.torus("Band%.2f" % height, radius, 0.035, brass, body, G(0, height, 0))
        ring.scale = (1.0, 0.86, 1.0)
    # A glowing crack zigzags down the front.
    crack = [(0.05, 2.30, 0.50), (-0.06, 2.05, 0.58), (0.08, 1.85, 0.64), (-0.03, 1.62, 0.70), (0.10, 1.40, 0.77),
             (0.02, 1.18, 0.83)]
    gtube("Crack", crack, [0.018, 0.03, 0.035, 0.03, 0.03, 0.02], amber, body, segments=8)
    gtube("CrackBranch", [(0.08, 1.85, 0.64), (0.22, 1.74, 0.62), (0.30, 1.60, 0.62)], [0.025, 0.02, 0.012], amber, body, 8)
    # Relief plaque on the bell front.
    lib.plate("Plaque", [(-0.16, -0.12), (0.16, -0.12), (0.2, 0.05), (0.0, 0.2), (-0.2, 0.05)], 0.04, brass, body,
              G(-0.30, 1.95, 0.56), GR(0.12, -0.35, 0))
    # Barnacles and hanging kelp sell the drowning.
    for index in range(26):
        angle = random.uniform(math.pi * 0.15, math.pi * 1.6)
        height = random.uniform(1.08, 1.6)
        radius = 0.86 - (height - 1.02) * 0.2
        point = (math.cos(angle) * radius, height, math.sin(angle) * radius * 0.86)
        glathe("Barnacle%d" % index, [(0.05, 0.0), (0.04, 0.04), (0.018, 0.06)], shell, body, point,
               (random.uniform(-0.5, 0.5), 0, random.uniform(-0.5, 0.5)), segments=8, closed_top=False)
    for index in range(9):
        angle = math.pi * (0.1 + index * 0.18)
        start = Vector((math.cos(angle) * 0.86, 1.06, math.sin(angle) * 0.74))
        points = [tuple(start + Vector((math.sin(k * 1.7 + index) * 0.04, -k * 0.09, 0.0))) for k in range(6)]
        gtube("Kelp%d" % index, points, [0.025, 0.03, 0.028, 0.022, 0.015, 0.006], kelp, body, segments=6)

    # Head: a small belfry with an arched opening and a burning eye.
    head = lib.empty("Head", body, G(0.0, 2.63, 0.0))
    lib.box("Neck", (0.34, 0.34, 0.2), iron, head, G(0, 2.56, 0), bevel=0.04)
    tower = lib.box("Tower", (0.58, 0.52, 0.52), stone, head, G(0, 2.88, 0), bevel=0.05)
    lib.displace(tower, 0.015, 0.2)
    lib.box("Arch", (0.36, 0.06, 0.26), void, head, G(0, 2.90, 0.25), bevel=0.06)
    lib.box("Eye", (0.30, 0.04, 0.06), amber, head, G(0, 2.92, 0.265), bevel=0.02)
    for side in (-1, 1):
        lib.box("Pillar%d" % side, (0.09, 0.6, 0.56), dark_stone, head, G(side * 0.30, 2.88, 0), bevel=0.02)
        lib.box("SideArch%d" % side, (0.06, 0.22, 0.26), void, head, G(side * 0.30, 2.90, 0), bevel=0.04)
        lib.box("SideEye%d" % side, (0.04, 0.16, 0.05), amber, head, G(side * 0.32, 2.92, 0), bevel=0.015)
    lib.box("Cornice", (0.68, 0.62, 0.07), dark_stone, head, G(0, 2.62, 0), bevel=0.02)
    roof = glathe("Roof", [(0.48, 3.12), (0.36, 3.26), (0.0001, 3.62)], patina, head, segments=4,
                  rotation=(0, math.pi / 4, 0), smooth_shade=False)
    lib.add_bevel(roof, 0.02, 2)
    lib.box("RoofBase", (0.66, 0.6, 0.08), brass, head, G(0, 3.13, 0), bevel=0.02)
    gtube("Finial", [(0, 3.6, 0), (0, 3.85, 0)], [0.025, 0.012], brass, head, 8)
    lib.sphere("FinialOrb", 0.05, brass, head, G(0, 3.66, 0))
    bell("LittleBell", 0.1, 0.16, bronze, head, (0, 2.76, 0.0), segments=20)

    # Left arm carries the offset shield.
    left = lib.empty("LeftArm", body, G(0.56, 2.25, 0.02))
    lib.sphere("LeftShoulder", 0.22, iron, left, G(0.62, 2.26, 0.0))
    pad = lib.box("LeftPad", (0.5, 0.56, 0.22), stone, left, G(0.70, 2.42, 0.0), GR(0, 0, -0.45), bevel=0.06)
    lib.displace(pad, 0.02, 0.2)
    lib.box("LeftPadTrim", (0.52, 0.58, 0.05), brass, left, G(0.66, 2.33, 0.0), GR(0, 0, -0.45), bevel=0.015)
    gtube("LeftUpper", [(0.66, 2.2, 0.0), (0.86, 1.72, 0.12), (0.92, 1.42, 0.40)], [0.17, 0.15, 0.13], iron, left)
    lib.torus("LeftCuff", 0.15, 0.03, brass, left, G(0.86, 1.72, 0.12), GR(0.3, 0, 0))
    shield = lib.plate("Shield", [(-0.34, 0.52), (0.34, 0.52), (0.46, 0.2), (0.4, -0.3), (0.0, -0.62), (-0.4, -0.3), (-0.46, 0.2)],
                       0.10, bronze, left, G(1.0, 1.55, 0.58), GR(0.05, -0.55, 0.06), bevel=0.03)
    lib.displace(shield, 0.012, 0.2)
    lib.plate("ShieldFace", [(-0.27, 0.42), (0.27, 0.42), (0.36, 0.16), (0.31, -0.24), (0.0, -0.5), (-0.31, -0.24), (-0.36, 0.16)],
              0.04, patina, left, G(1.03, 1.55, 0.63), GR(0.05, -0.55, 0.06), bevel=0.015)
    gtube("ShieldRune", [(0.93, 1.32, 0.71), (1.03, 1.72, 0.66), (1.13, 1.36, 0.60)], [0.022, 0.022, 0.022], brass, left, 6)

    # Right arm swings a clapper mace.
    right = lib.empty("RightArm", body, G(-0.58, 2.24, -0.035))
    lib.sphere("RightShoulder", 0.22, iron, right, G(-0.64, 2.26, 0.0))
    pad = lib.box("RightPad", (0.5, 0.56, 0.22), stone, right, G(-0.72, 2.42, 0.0), GR(0, 0, 0.45), bevel=0.06)
    lib.displace(pad, 0.02, 0.2)
    lib.box("RightPadTrim", (0.52, 0.58, 0.05), brass, right, G(-0.68, 2.33, 0.0), GR(0, 0, 0.45), bevel=0.015)
    gtube("RightUpper", [(-0.68, 2.2, 0.0), (-0.88, 1.72, 0.08), (-0.94, 1.36, 0.28)], [0.17, 0.15, 0.13], iron, right)
    lib.sphere("RightFist", 0.15, dark_stone, right, G(-0.95, 1.30, 0.32))
    gtube("Clapper", [(-0.95, 1.42, 0.32), (-0.97, 0.62, 0.42)], [0.06, 0.05], iron, right, 12)
    lib.sphere("ClapperBall", 0.24, bronze, right, G(-0.98, 0.52, 0.44))
    lib.torus("ClapperRing", 0.16, 0.04, brass, right, G(-0.97, 0.80, 0.40), GR(0, 0, 0))
    for index in range(5):
        lib.torus("Chain%d" % index, 0.05, 0.014, iron, right, G(-0.80, 2.05 - index * 0.09, 0.30),
                  GR(0, (index % 2) * math.pi / 2, 0), segments=12, sides=6)

    finish(root, os.path.join(out_dir, "carillon.glb"))
    return root


def finish(root, path):
    lib.apply_all(root)
    lib.bake_vertex_occlusion(root)
    lib.export_glb(root, path)


def preview(root, path, distance):
    bpy.context.view_layer.update()
    target = Vector((0, 0, distance * 0.45))
    lib.camera(Vector((distance * 1.1, -distance * 2.3, distance * 0.75)), target, 50)
    lib.light("AREA", (3, -4, 5), 900, "#ffe2c0", 3, target)
    lib.light("AREA", (-4, -2, 3), 300, "#8fb2ff", 3, target)
    lib.light("AREA", (0, 4, 4), 700, "#ffb070", 2, target)
    lib.world_color("#1d1a26", 0.6)
    lib.render_settings(720, 900, 48)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out_dir = args[0]
    preview_dir = args[1] if len(args) > 1 else ""
    os.makedirs(out_dir, exist_ok=True)
    lib.reset_scene()
    root = bellkeeper(out_dir)
    if preview_dir:
        preview(root, os.path.join(preview_dir, "bellkeeper.png"), 2.4)
    lib.reset_scene()
    root = carillon(out_dir)
    if preview_dir:
        preview(root, os.path.join(preview_dir, "carillon.png"), 3.6)


if __name__ == "__main__":
    main()
