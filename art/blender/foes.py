"""Build the enemies met most often on the way through each act.

Usage:
  blender -b --factory-startup -P art/blender/foes.py -- <godot models dir> [preview dir] [name ...]

Every rig keeps the stage contract: Body holds LeftArm and RightArm pivots,
and Head where the figure has a neck. Sizes follow the code-built models
they replace, so camera framing and target circles stay correct.
"""
import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import lib  # noqa: E402
from characters import G, GR, bell, finish, glathe, gtube, preview  # noqa: E402
from heroes import bands, facing_ring, flip, hand, shell, squash  # noqa: E402

TAU = math.tau


def rig(name, head_at=None, shoulder=(0.35, 1.5, 0.0)):
    root = lib.empty(name)
    body = lib.empty("Body", root)
    head = lib.empty("Head", body, G(*head_at)) if head_at else None
    x, y, z = shoulder
    left = lib.empty("LeftArm", body, G(x, y, z))
    right = lib.empty("RightArm", body, G(-x, y, z))
    return root, body, head, left, right


def rivets(name, points, size, mat, parent):
    for index, point in enumerate(points):
        lib.sphere("%s%d" % (name, index), size, mat, parent, G(*point), segments=10, rings=6)


def arm(tag, parent, shoulder, elbow, wrist, radii, upper, lower):
    gtube(tag + "Upper", [shoulder, elbow], radii[:2], upper, parent, 16)
    lib.sphere(tag + "Deltoid", radii[0] * 1.04, upper, parent, G(*shoulder))
    lib.sphere(tag + "Joint", radii[1] * 1.08, lower, parent, G(*elbow))
    gtube(tag + "Lower", [elbow, wrist], radii[1:], lower, parent, 16)


# ---------------------------------------------------------------------------
# Tideworks

def beadle(out_dir, glass=False):
    """A bell-headed verger in corroded plate. The glass one guards the crypt."""
    cloth = lib.material("Cloth", "#4a4565" if glass else "#38504c", 0.92)
    cloth_dark = lib.material("Midnight", "#242238" if glass else "#1f2c2c", 0.95)
    shell_mat = lib.material("Steel" if glass else "Bronze", "#8a88b4" if glass else "#8f7a58", 0.48, 0.65)
    plate = lib.material("Glass" if glass else "Copper", "#a493dc" if glass else "#b8744c", 0.2 if glass else 0.45, 0.2 if glass else 0.7,
                         "#4b3a86" if glass else None, 0.9 if glass else 0.0)
    iron = lib.material("Iron", "#3b404c", 0.55, 0.75)
    dark = lib.material("DarkLeather", "#17181f", 0.9)
    light = lib.material("EyeGlow", "#e7c4ff" if glass else "#e2f29a", 0.2, 0.0, "#b878ff" if glass else "#b9dd5a", 5.0)
    name = "GlassSexton" if glass else "CorrodedBeadle"
    root, body, head, left, right = rig(name, (0, 1.72, 0.0), (0.35, 1.48, 0.0))

    for side in (-1, 1):
        toe = 0.18 if side == 1 else -0.07
        x = side * 0.205
        gtube("Leg%d" % side, [(x, 0.86, -0.04), (x * 1.1, 0.48, toe * 0.5 + 0.02), (x * 1.18, 0.14, toe)], [0.13, 0.105, 0.085], cloth_dark, body)
        boot = glathe("Boot%d" % side, [(0.135, 0.0), (0.14, 0.06), (0.115, 0.16), (0.095, 0.30), (0.11, 0.34)], shell_mat, body, (x * 1.18, 0, toe + 0.03), segments=20)
        boot.scale = (1.0, 1.42, 1.0)
        lib.subdivide(boot, 1)
        lib.sphere("Knee%d" % side, 0.09, plate, body, G(x * 1.1, 0.50, toe * 0.5 + 0.10), scale=(1, 0.6, 1.1))
    shell("Skirt", [(0.40, 0.42), (0.35, 0.66), (0.265, 0.95)], cloth, body, 0.72, 0.026, segments=44,
          wobble=lambda a, h: math.sin(a * 9) * 0.030 * (1.0 - h) + (0.018 if math.sin(a * 23) > 0.6 and h < 0.5 else 0.0))
    chest = squash(glathe("Chest", [(0.26, 0.90), (0.28, 1.10), (0.36, 1.36), (0.36, 1.52), (0.27, 1.66), (0.14, 1.72)], cloth, body, segments=28), 0.72)
    lib.subdivide(chest, 1)
    # A breastplate hung on straps, split by a lit seam.
    lib.plate("Breast", [(-0.23, 0.17), (0.23, 0.17), (0.25, -0.02), (0.13, -0.22), (0.0, -0.27), (-0.13, -0.22), (-0.25, -0.02)], 0.06, shell_mat, body,
              G(0, 1.37, 0.215), GR(-0.10, 0, 0), bevel=0.025)
    lib.plate("BreastInset", [(-0.13, 0.085), (0.13, 0.085), (0.14, -0.01), (0.0, -0.13), (-0.14, -0.01)], 0.03, plate, body, G(0, 1.385, 0.275), GR(-0.10, 0, 0), bevel=0.012)
    lib.box("Seam", (0.19, 0.034, 0.03), light, body, G(0, 1.395, 0.305), bevel=0.010)
    rivets("BreastRivet", [(-0.19, 1.50, 0.270), (0.19, 1.50, 0.270), (-0.205, 1.35, 0.282), (0.205, 1.35, 0.282)], 0.018, iron, body)
    for side in (-1, 1):
        gtube("Strap%d" % side, [(side * 0.16, 1.54, 0.25), (side * 0.20, 1.68, 0.10), (side * 0.15, 1.55, -0.22)], [0.022, 0.022, 0.022], dark, body, 8)
    belt = shell("Belt", [(0.285, 0.90), (0.287, 0.98)], dark, body, 0.76, 0.034, 0, segments=32)
    facing_ring("KeyRing", 0.075, 0.011, plate, body, (0.17, 0.82, 0.235))
    for index, lean in enumerate((-0.04, 0.02, 0.07)):
        gtube("Key%d" % index, [(0.17 + lean * 0.5, 0.75, 0.245), (0.17 + lean, 0.60 + index * 0.02, 0.255)], [0.009, 0.009], iron, body, 6)
        lib.box("KeyBit%d" % index, (0.035, 0.012, 0.028), iron, body, G(0.185 + lean, 0.615 + index * 0.02, 0.255), bevel=0.003)
    lib.plate("Tabard", [(-0.10, 0.0), (0.10, 0.0), (0.125, -0.40), (0.04, -0.36), (0.0, -0.47), (-0.06, -0.38), (-0.115, -0.43)], 0.02, plate if glass else cloth_dark,
              body, G(-0.04, 0.92, 0.232), GR(-0.17, 0, 0.03), bevel=0.006)

    # The head is a small bell with an eye slot cut across it.
    gtube("Neck", [(0, 1.62, 0), (0, 1.82, 0)], [0.10, 0.09], dark, head)
    dome = glathe("BellHelm", [(0.265, 1.78), (0.250, 1.83), (0.215, 1.95), (0.205, 2.08), (0.175, 2.22), (0.10, 2.315), (0.001, 2.345)], shell_mat, head, segments=36, closed_bottom=False)
    lib.solidify(dome, 0.03)
    lib.subdivide(dome, 1)
    lib.torus("HelmLip", 0.262, 0.023, plate, head, G(0, 1.79, 0), segments=40)
    lib.torus("HelmBand", 0.205, 0.013, plate, head, G(0, 2.13, 0), segments=36)
    lib.box("SlotFrame", (0.28, 0.09, 0.115), iron, head, G(0, 1.995, 0.175), bevel=0.028)
    lib.box("Slot", (0.225, 0.07, 0.062), dark, head, G(0, 1.995, 0.205), bevel=0.018)
    for side in (-1, 1):
        lib.sphere("Eye%d" % side, 0.026, light, head, G(side * 0.058, 1.995, 0.238), scale=(1.35, 0.6, 0.75))
    facing_ring("HelmLoop", 0.052, 0.015, plate, head, (0, 2.385, 0))
    for index, (x, y) in enumerate(((-0.16, 1.90), (0.12, 2.20), (0.17, 1.88))):
        lib.sphere("Growth%d" % index, 0.035, plate, head, G(x, y, 0.145 if y < 2.0 else 0.10), scale=(1, 0.6, 1))

    arm("Left", left, (0.35, 1.50, 0.0), (0.53, 1.20, 0.05), (0.56, 1.00, 0.25), [0.135, 0.095, 0.080], cloth, cloth_dark)
    arm("Right", right, (-0.35, 1.50, 0.0), (-0.50, 1.20, 0.05), (-0.59, 1.05, 0.27), [0.135, 0.095, 0.080], cloth, cloth_dark)
    for side, pivot in ((1, left), (-1, right)):
        for layer in range(2):
            lib.sphere("Shoulder%d_%d" % (side, layer), 0.175 - layer * 0.02, shell_mat if layer == 0 else plate, pivot, G(side * (0.385 + layer * 0.045), 1.535 - layer * 0.08, 0.0),
                       GR(0, 0, -side * (0.45 + layer * 0.2)), scale=(1.05, 1.0, 0.55))
        hand("Hand%d" % side, (side * 0.575, 0.985 if side == 1 else 1.04, 0.30), iron, pivot, -side)
    if glass:
        facing_ring("Wreath", 0.20, 0.018, shell_mat, left, (0.56, 1.02, 0.39), 0.2)
        for index in range(6):
            angle = index * TAU / 6
            gtube("WreathSpike%d" % index, [(0.56 + math.cos(angle) * 0.20, 1.02 + math.sin(angle) * 0.20, 0.39),
                                            (0.56 + math.cos(angle) * 0.30, 1.02 + math.sin(angle) * 0.30, 0.41)], [0.030, 0.003], plate, left, 6)
        lib.sphere("WreathCore", 0.085, plate, left, G(0.56, 1.02, 0.38), scale=(1, 0.45, 1))
    else:
        lib.plate("Shield", [(-0.15, 0.20), (0.15, 0.20), (0.17, 0.0), (0.09, -0.21), (0.0, -0.26), (-0.09, -0.21), (-0.17, 0.0)], 0.05, plate, left,
                  G(0.575, 1.03, 0.36), GR(0.10, 0.25, -0.05), bevel=0.022)
        lib.sphere("ShieldBoss", 0.065, shell_mat, left, G(0.59, 1.04, 0.41), scale=(1, 0.6, 1))

    # The processional staff.
    base, tip = Vector((-0.57, 0.25, 0.27)), Vector((-0.70, 2.06, 0.42))
    axis = (tip - base).normalized()
    gtube("Staff", [tuple(base), tuple(tip)], [0.026, 0.030], iron, right, 12)
    bands("StaffBand", base, axis, (0.04, 0.55, 1.0, 1.55), 0.040, plate, right)
    if glass:
        facing_ring("StaffRing", 0.15, 0.020, shell_mat, right, (-0.71, 2.16, 0.43))
        gtube("StaffShard", [(-0.71, 2.00, 0.43), (-0.71, 2.16, 0.43), (-0.71, 2.36, 0.43)], [0.010, 0.052, 0.003], light, right, 6)
    else:
        mallet = Vector((-0.71, 2.10, 0.42))
        gtube("Mallet", [(-0.71, 2.10, 0.20), (-0.71, 2.10, 0.26), (-0.71, 2.10, 0.58), (-0.71, 2.10, 0.64)], [0.085, 0.115, 0.115, 0.085], shell_mat, right, 20)
        for z in (0.28, 0.56):
            lib.torus("MalletBand%.2f" % z, 0.117, 0.013, plate, right, G(-0.71, 2.10, z), (math.pi / 2, 0, 0)).rotation_euler = (math.pi / 2, 0, 0)
    finish(root, os.path.join(out_dir, ("sexton" if glass else "beadle") + ".glb"))
    return root


def rook(out_dir, talon=False):
    """A lead-feathered bird grown around a chime."""
    feather = lib.material("Indigo" if talon else "Teal", "#4c6080" if talon else "#5f857e", 0.75)
    feather_dark = lib.material("Midnight", "#26334a" if talon else "#2b423f", 0.85)
    pale = lib.material("GoldSilkLight", "#93acc2" if talon else "#b3c6a8", 0.7)
    bronze = lib.material("Brass", "#c08a56", 0.38, 0.85)
    dark = lib.material("DarkLeather", "#191d25", 0.85)
    light = lib.material("EyeGlow", "#ffce7a" if talon else "#b8ffd8", 0.2, 0.0, "#ff9d2e" if talon else "#5fe0a4", 5.0)
    root = lib.empty("LeadTalon" if talon else "GutterChime")
    body = lib.empty("Body", root)
    left = lib.empty("LeftArm", body, G(0.24, 1.10, -0.06))
    right = lib.empty("RightArm", body, G(-0.24, 1.10, -0.06))
    head = lib.empty("Head", body, G(0, 1.24, 0.14))

    for side in (-1, 1):
        x = side * 0.17
        glathe("Thigh%d" % side, [(0.02, 0.36), (0.085, 0.44), (0.125, 0.58), (0.11, 0.72)], feather_dark, body, (x, 0, -0.02), segments=18)
        gtube("Shank%d" % side, [(x, 0.44, -0.02), (x * 1.06, 0.25, -0.06), (x * 1.12, 0.09, 0.05)], [0.042, 0.032, 0.036], bronze, body, 10)
        for toe in (-1, 0, 1):
            tip = (x * 1.12 + toe * 0.12, 0.022, 0.30 - abs(toe) * 0.04)
            middle = (x * 1.12 + toe * 0.06, 0.075, 0.16)
            gtube("Toe%d_%d" % (side, toe), [(x * 1.12, 0.07, 0.05), middle, tip], [0.034, 0.030, 0.018], bronze, body, 8)
            gtube("Claw%d_%d" % (side, toe), [tip, (tip[0] + toe * 0.02, 0.045, tip[2] + 0.05), (tip[0] + toe * 0.03, 0.004, tip[2] + 0.105)], [0.021, 0.016, 0.002], dark, body, 8)
        gtube("Spur%d" % side, [(x * 1.12, 0.06, 0.03), (x * 1.12, 0.018, -0.15)], [0.026, 0.003], dark, body, 8)
    trunk = glathe("Trunk", [(0.06, 0.42), (0.21, 0.52), (0.305, 0.74), (0.305, 0.95), (0.23, 1.17), (0.14, 1.32)], feather, body, (0, 0, 0.0), segments=28)
    squash(trunk, 1.12)
    lib.subdivide(trunk, 1)
    # Rows of overlapping breast feathers.
    for row in range(6):
        height = 0.60 + row * 0.105
        radius = [0.262, 0.302, 0.318, 0.305, 0.270, 0.222][row]
        count = 7
        for index in range(count):
            angle = (index - (count - 1) / 2 + (0.5 if row % 2 else 0.0)) * 0.30
            x, z = math.sin(angle) * radius, math.cos(angle) * radius * 1.12
            gtube("Breast%d_%d" % (row, index), [(x * 0.94, height + 0.055, z * 0.94), (x * 1.05, height, z * 1.05), (x * 1.09, height - 0.085, z * 1.07)],
                  [0.030, 0.046, 0.004], pale if (row + index) % 3 else feather, body, 8)
    for index in range(5):
        lean = (index - 2) * 0.16
        gtube("Tail%d" % index, [(lean * 0.35, 0.66, -0.22), (lean * 0.8, 0.50, -0.48), (lean * 1.25, 0.34, -0.74)], [0.055, 0.062, 0.006], feather_dark if index % 2 else feather, body, 8)
    # The chime hangs in an open collar of ribs.
    facing_ring("ChimeRing", 0.120, 0.020, bronze, body, (0, 0.86, 0.385))
    bell("Chime", 0.072, 0.11, bronze, body, (0, 0.80, 0.385))
    lib.sphere("ChimeHeart", 0.028, light, body, G(0, 0.79, 0.385))

    skull = glathe("Skull", [(0.135, 1.16), (0.17, 1.27), (0.185, 1.42), (0.165, 1.55), (0.10, 1.645), (0.001, 1.672)], pale, head, (0, 0, 0.16), segments=26)
    squash(skull, 1.12)
    lib.subdivide(skull, 1)
    gtube("BeakUpper", [(0, 1.425, 0.30), (0, 1.425, 0.46), (0, 1.365, 0.60), (0, 1.265, 0.665)], [0.078, 0.066, 0.038, 0.003], bronze, head, 14)
    gtube("BeakLower", [(0, 1.355, 0.30), (0, 1.325, 0.45), (0, 1.285, 0.555)], [0.055, 0.040, 0.004], dark, head, 12)
    for side in (-1, 1):
        lib.sphere("Socket%d" % side, 0.062, dark, head, G(side * 0.130, 1.485, 0.275), scale=(0.7, 0.8, 0.85))
        lib.sphere("Eye%d" % side, 0.040, light, head, G(side * 0.150, 1.488, 0.297), scale=(0.65, 0.8, 0.85))
        gtube("Brow%d" % side, [(side * 0.055, 1.515, 0.365), (side * 0.145, 1.560, 0.300), (side * 0.205, 1.585, 0.18)], [0.018, 0.026, 0.006], feather_dark, head, 8)
    for index in range(5):
        lean = (index - 2) * 0.05
        rise = 0.17 - abs(index - 2) * 0.03 + (0.06 if talon else 0.0)
        gtube("Crest%d" % index, [(lean, 1.60, 0.14), (lean * 1.7, 1.67 + rise * 0.5, 0.04), (lean * 2.4, 1.66 + rise, -0.10)], [0.028, 0.030, 0.003], feather_dark if index % 2 else feather, head, 8)

    for side, wing in ((1, left), (-1, right)):
        gtube("WingArm%d" % side, [(side * 0.22, 1.10, -0.06), (side * 0.46, 1.25, -0.12), (side * 0.76, 1.22, -0.20)], [0.105, 0.085, 0.045], feather, wing, 14)
        # Long flight feathers with a shorter covert row over them.
        for index in range(8):
            t = index / 7.0
            start = Vector((side * (0.28 + t * 0.48), 1.18 + 0.05 * math.sin(t * 3.1), -0.10 - t * 0.10))
            end = start + Vector((side * (0.02 + t * 0.40), -0.60 + t * 0.34, -0.10 - t * 0.06))
            gtube("Flight%d_%d" % (side, index), [tuple(start), tuple(start.lerp(end, 0.6)), tuple(end)], [0.034, 0.048, 0.004], feather_dark if index % 2 else feather, wing, 8)
            short = start.lerp(end, 0.45) + Vector((0, 0.01, 0.04))
            gtube("Covert%d_%d" % (side, index), [tuple(start + Vector((0, 0.03, 0.04))), tuple(start.lerp(short, 0.6) + Vector((0, 0, 0.02))), tuple(short)], [0.034, 0.044, 0.004], pale, wing, 8)
        if talon:
            for index in range(3):
                x = 0.40 + index * 0.14
                gtube("Barb%d_%d" % (side, index), [(side * x, 1.27, -0.08), (side * (x + 0.04), 1.40, -0.03)], [0.026, 0.002], bronze, wing, 8)
    finish(root, os.path.join(out_dir, ("talon" if talon else "rook") + ".glb"))
    return root


# ---------------------------------------------------------------------------
# Kilnward

def kiln_worker(out_dir, guard=False, vent=False):
    """A walking brick stove with a tin head."""
    brick = lib.material("Brick", "#a8573f", 0.88)
    brick_dark = lib.material("BrickDark", "#6b3a33", 0.92)
    tin = lib.material("Steel", "#8b7a72", 0.42, 0.8)
    copper = lib.material("Copper", "#c27a4c", 0.4, 0.8)
    iron = lib.material("Iron", "#37323a", 0.55, 0.75)
    leather = lib.material("Leather", "#51352c", 0.85)
    fire = lib.material("FireGlow", "#ffb55a", 0.3, 0.0, "#ff7320", 5.0)
    key = "kiln_worker" + ("_guard" if guard else "") + ("_vent" if vent else "")
    root, body, head, left, right = rig("KilnWorker", (0, 1.46, 0), (0.37, 1.32, 0.02))
    for side in (-1, 1):
        gtube("Leg%d" % side, [(side * 0.17, 0.66, 0), (side * 0.23, 0.40, 0.05), (side * 0.26, 0.14, 0.09)], [0.115, 0.085, 0.085], iron, body)
        for t in (0.46, 0.34, 0.24):
            lib.torus("Pleat%d_%.2f" % (side, t), 0.096, 0.020, tin, body, G(side * (0.17 + (0.66 - t) * 0.16), t, 0.02 + (0.66 - t) * 0.13))
        lib.box("Foot%d" % side, (0.27, 0.40, 0.15), brick, body, G(side * 0.265, 0.085, 0.16), bevel=0.04)
        lib.box("ToeCap%d" % side, (0.24, 0.10, 0.11), copper, body, G(side * 0.265, 0.07, 0.34), bevel=0.035)
    # Courses of brick, each a little out of line.
    courses = [(0.315, 0.60), (0.375, 0.715), (0.41, 0.83), (0.425, 0.945), (0.42, 1.06), (0.40, 1.175), (0.355, 1.29)]
    core = squash(glathe("Core", [(0.28, 0.54)] + [(r - 0.022, h + 0.05) for r, h in courses] + [(0.24, 1.42)], brick_dark, body, segments=30), 0.80)
    for row, (radius, height) in enumerate(courses):
        count = 11
        for index in range(count):
            angle = TAU * (index + (0.5 if row % 2 else 0.0)) / count
            if math.cos(angle) > 0.62 and 0.80 < height < 1.22:
                continue
            x, z = math.sin(angle) * radius, math.cos(angle) * radius * 0.80
            width = TAU * radius / count * 0.90
            jut = 0.010 * (((row * 7 + index * 5) % 5) - 2)
            block = lib.box("Brick%d_%d" % (row, index), (width, 0.085, 0.098), brick if (row * 3 + index * 7) % 4 else brick_dark, body,
                            G(x * (1.0 + jut), height, z * (1.0 + jut)), (0, 0, angle), bevel=0.016, segments=2)
    lib.torus("Rim", 0.315, 0.035, copper, body, G(0, 1.385, 0)).scale = (1, 0.80, 1)
    # The firebox door.
    lib.box("FireFrame", (0.50, 0.11, 0.40), iron, body, G(0, 1.015, 0.315), bevel=0.04)
    lib.box("FireBed", (0.385, 0.06, 0.285), fire, body, G(0, 1.015, 0.350), bevel=0.02)
    for index in range(5):
        gtube("Grate%d" % index, [((index - 2) * 0.082, 0.865, 0.388), ((index - 2) * 0.082, 1.165, 0.388)], [0.015, 0.015], iron, body, 8)
    lib.box("Sill", (0.46, 0.12, 0.045), copper, body, G(0, 0.825, 0.36), bevel=0.016)
    rivets("FrameRivet", [(x, y, 0.378) for x in (-0.222, 0.222) for y in (0.86, 1.17)], 0.019, copper, body)
    lib.plate("Apron", [(-0.20, 0.0), (0.20, 0.0), (0.24, -0.30), (0.10, -0.36), (-0.05, -0.31), (-0.22, -0.34)], 0.03, leather, body, G(0, 0.80, 0.318), GR(-0.10, 0, 0), bevel=0.01)

    gtube("Collar", [(0, 1.38, 0), (0, 1.50, 0)], [0.17, 0.15], iron, head)
    can = glathe("TinHead", [(0.195, 1.47), (0.215, 1.50), (0.215, 1.72), (0.195, 1.80), (0.11, 1.875), (0.001, 1.895)], tin, head, segments=32)
    lib.subdivide(can, 1)
    for height in (1.505, 1.745):
        lib.torus("HeadBand%.2f" % height, 0.218, 0.014, copper, head, G(0, height, 0), segments=36)
    lib.box("VisorFrame", (0.29, 0.085, 0.115), iron, head, G(0, 1.635, 0.188), bevel=0.028)
    for side in (-1, 1):
        lib.box("Eye%d" % side, (0.088, 0.03, 0.034), fire, head, G(side * 0.062, 1.64, 0.230), GR(0, 0, -side * 0.18), bevel=0.010)
        gtube("Ear%d" % side, [(side * 0.20, 1.62, 0), (side * 0.262, 1.62, 0)], [0.055, 0.045], copper, head, 14)
    for index in range(3):
        lib.box("Teeth%d" % index, (0.028, 0.02, 0.045), iron, head, G((index - 1) * 0.050, 1.545, 0.212), bevel=0.004)
    if vent:
        for side, top in ((-1, 2.10), (1, 1.90)):
            gtube("Flue%d" % side, [(side * 0.24, 1.20, -0.24), (side * 0.33, 1.56, -0.31), (side * 0.38, top, -0.29)], [0.075, 0.07, 0.068], tin, body, 16)
            for height in (1.42, top - 0.14):
                lib.torus("FlueBand%d_%.2f" % (side, height), 0.083, 0.015, copper, body, G(side * (0.30 + (height - 1.42) * 0.12), height, -0.30))
            glathe("FlueCap%d" % side, [(0.070, top - 0.05), (0.115, top), (0.115, top + 0.035), (0.080, top + 0.035)], copper, body, (side * 0.385, 0, -0.29), segments=20, closed_top=False)
            lib.sphere("FlueGlow%d" % side, 0.078, fire, body, G(side * 0.385, top + 0.02, -0.29), scale=(1, 1, 0.35))
    else:
        glathe("HeadFlue", [(0.052, 1.86), (0.052, 1.99), (0.082, 2.01), (0.082, 2.04), (0.055, 2.04)], copper, head, (0.05, 0, -0.05), segments=18)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.53, 1.05, 0.02), (side * 0.585, 0.885, 0.19)
        lib.sphere(tag + "Shoulder", 0.145, brick, pivot, G(side * 0.40, 1.335, 0.02), scale=(1, 1, 0.92))
        lib.torus(tag + "ShoulderBand", 0.135, 0.016, copper, pivot, G(side * 0.425, 1.285, 0.02), GR(0, 0, side * 0.5))
        arm(tag, pivot, (side * 0.40, 1.33, 0.02), elbow, wrist, [0.095, 0.075, 0.07], iron, tin)
        lib.box(tag + "Mitt", (0.17, 0.17, 0.17), leather, pivot, G(side * 0.59, 0.865, 0.235), GR(0.5, 0, 0), bevel=0.055)
    if guard:
        lib.plate("Door", flip([(-0.23, -0.30), (0.21, -0.30), (0.23, 0.22), (0.10, 0.34), (-0.12, 0.34), (-0.23, 0.22)], 1), 0.065, iron, left,
                  G(0.61, 0.95, 0.335), GR(0, 0.22, 0.03), bevel=0.022)
        for height in (0.76, 1.13):
            lib.box("DoorStrap%.2f" % height, (0.43, 0.03, 0.055), copper, left, G(0.625, height, 0.405), GR(0, 0.22, 0.03), bevel=0.010)
        lib.box("DoorSlot", (0.22, 0.035, 0.07), fire, left, G(0.625, 0.955, 0.402), GR(0, 0.22, 0.03), bevel=0.012)
    else:
        for index in range(3):
            gtube("Tong%d" % index, [(0.60, 0.80, 0.27), (0.60 + (index - 1) * 0.05, 0.68, 0.33), (0.60 + (index - 1) * 0.02, 0.58, 0.37)], [0.024, 0.022, 0.010], iron, left, 8)
    grip = Vector((-0.59, 0.865, 0.28))
    gtube("Haft", [tuple(grip - Vector((0, 0.26, 0.03))), tuple(grip + Vector((-0.02, 0.50, 0.06)))], [0.026, 0.026], leather, right, 12)
    top = grip + Vector((-0.02, 0.52, 0.06))
    gtube("Hammer", [tuple(top + Vector((0, 0, -0.17))), tuple(top + Vector((0, 0, -0.13))), tuple(top + Vector((0, 0, 0.13))), tuple(top + Vector((0, 0, 0.17)))],
          [0.072, 0.095, 0.095, 0.072], iron, right, 8)
    lib.box("HammerGlow", (0.10, 0.03, 0.10), fire, right, G(top.x, top.y, top.z + 0.170), bevel=0.012)
    finish(root, os.path.join(out_dir, key + ".glb"))
    return root



def husk(out_dir, variant=0):
    """A cracked clay shell around a live coal."""
    clay = lib.material("Clay%d" % variant, ["#8a6148", "#6c5246"][variant], 0.92)
    soot = lib.material("DarkStone", "#2b2220", 0.95)
    ember = lib.material("FireGlow", "#ffac55", 0.3, 0.0, "#ff6a1c", 5.0)
    root, body, head, left, right = rig("EmberHusk" if variant == 0 else "CinderHusk", (0, 1.66, 0), (0.38, 1.54, 0.0))
    for side in (-1, 1):
        step = side * 0.06
        gtube("Leg%d" % side, [(side * 0.15, 0.86, 0), (side * 0.19, 0.48, 0.05 + step), (side * 0.19, 0.06, step)], [0.135, 0.092, 0.075], clay, body)
        lib.torus("KneeCrack%d" % side, 0.088, 0.010, ember, body, G(side * 0.19, 0.49, 0.05 + step), GR(0.2, 0, 0.2))
        foot = lib.sphere("Foot%d" % side, 0.12, soot, body, G(side * 0.195, 0.05, 0.06 + step), scale=(0.85, 1.35, 0.5))
    trunk = squash(glathe("Trunk", [(0.20, 0.78), (0.29, 0.90), (0.355, 1.14), (0.365, 1.36), (0.32, 1.54), (0.20, 1.66)], clay, body, segments=32), 0.80)
    lib.subdivide(trunk, 1)
    lib.displace(trunk, 0.035, 0.35, variant + 2)
    # The broken chest, its rim made of shards.
    lib.sphere("Hollow", 0.185, soot, body, G(0.02, 1.26, 0.175), scale=(1, 0.70, 1.15))
    lib.sphere("Coal", 0.120, ember, body, G(0.02, 1.24, 0.235), scale=(1, 0.75, 1.1))
    for index in range(11):
        angle = TAU * index / 11 + variant * 0.3
        reach = 0.205 + 0.03 * ((index * 5) % 3)
        x, y = 0.02 + math.cos(angle) * reach, 1.26 + math.sin(angle) * reach * 1.15
        lib.plate("Shard%d" % index, [(-0.055, -0.03), (0.05, -0.045), (0.035, 0.05), (-0.02, 0.08)], 0.035, clay, body,
                  G(x, y, 0.262 - abs(x) * 0.22), GR(-0.25 * math.sin(angle), 0.5 * math.cos(angle), angle - math.pi / 2), bevel=0.008)
    for index in range(7):
        angle = -1.25 + index * 0.42
        low = 0.90 + 0.09 * ((index * 3 + variant) % 4)
        pts = []
        for step in range(4):
            a = angle + 0.10 * (step % 2)
            h = low + step * 0.075
            r = 0.315 + 0.05 * min(1.0, max(0.0, (h - 0.9) / 0.3))
            pts.append((math.sin(a) * r * 1.03, h, math.cos(a) * r * 0.84))
        gtube("Crack%d" % index, pts, [0.004, 0.011, 0.009, 0.003], ember, body, 6)
    gtube("Neck", [(0, 1.60, 0), (0, 1.74, 0.01)], [0.085, 0.08], soot, head)
    skull = glathe("Skull", [(0.10, 1.665), (0.155, 1.72), (0.178, 1.84), (0.165, 1.95), (0.105, 2.035), (0.001, 2.06)], clay, head, (0, 0, 0.015), segments=28)
    lib.subdivide(skull, 1)
    lib.displace(skull, 0.018, 0.25, variant + 5)
    for side in (-1, 1):
        lib.sphere("Socket%d" % side, 0.055, soot, head, G(side * 0.068, 1.862, 0.150), scale=(1.05, 0.6, 0.85))
        lib.sphere("Eye%d" % side, 0.034, ember, head, G(side * 0.068, 1.860, 0.176), scale=(1.15, 0.6, 0.85))
    for index in range(6):
        x = (index - 2.5) * 0.034
        gtube("Maw%d" % index, [(x, 1.782 - abs(x) * 0.25, 0.188 - abs(x) * 0.42), (x + 0.012, 1.735 + abs(x) * 0.2, 0.178 - abs(x) * 0.42)], [0.009, 0.003], ember, head, 6)
    for side in (-1, 1):
        lib.plate("Brow%d" % side, flip([(0.0, -0.01), (0.11, 0.015), (0.10, 0.055), (0.01, 0.035)], side), 0.03, clay, head,
                  G(side * 0.012, 1.895, 0.168), GR(-0.15, side * 0.45, -side * 0.12), bevel=0.008)
    # A ragged skirt of broken pot hangs from the waist.
    for index in range(9):
        angle = TAU * index / 9 + 0.35
        drop = 0.22 + 0.07 * ((index * 4 + variant) % 3)
        lib.plate("Sherd%d" % index, [(-0.115, 0.03), (0.115, 0.03), (0.10, -drop * 0.7), (0.02, -drop), (-0.08, -drop * 0.8)], 0.035, clay if index % 3 else soot, body,
                  G(math.sin(angle) * 0.285, 0.95, math.cos(angle) * 0.225), GR(0.22, angle, 0), bevel=0.01)
    gtube("SkullCrack", [(0.03, 2.05, 0.05), (0.06, 1.98, 0.135), (0.035, 1.935, 0.163)], [0.004, 0.011, 0.004], ember, head, 6)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.48, 1.16, 0.06), (side * 0.50, 0.86, 0.20)
        lib.sphere(tag + "Shoulder", 0.125, clay, pivot, G(side * 0.40, 1.54, 0.0))
        gtube(tag + "Upper", [(side * 0.39, 1.53, 0), elbow], [0.10, 0.072], clay, pivot)
        lib.sphere(tag + "Elbow", 0.066, ember, pivot, G(*elbow))
        gtube(tag + "Lower", [(side * 0.483, 1.11, 0.08), wrist], [0.084, 0.066], clay, pivot)
        for finger in range(4):
            spread = (finger - 1.5) * 0.034
            gtube("%sClaw%d" % (tag, finger), [(wrist[0] + spread * 0.6, wrist[1], wrist[2]), (wrist[0] + spread * 1.3, wrist[1] - 0.10, wrist[2] + 0.045),
                                               (wrist[0] + spread * 1.2, wrist[1] - 0.19, wrist[2] + 0.095)], [0.030, 0.024, 0.004], soot, pivot, 8)
    finish(root, os.path.join(out_dir, "husk%d.glb" % variant))
    return root


# ---------------------------------------------------------------------------
# Mute Belfry

def retainer(out_dir, guard=False, regent=False):
    """A hollow court robe held up by chains."""
    slate = lib.material("Indigo", "#5c6286", 0.86)
    slate_dark = lib.material("Midnight", "#262a44", 0.94)
    patina = lib.material("Bronze", "#6f8a86", 0.5, 0.6)
    silver = lib.material("Steel", "#aab2c4", 0.35, 0.85)
    dark = lib.material("DarkLeather", "#0e1020", 0.95)
    cold = lib.material("ColdGlow", "#b6fff6", 0.2, 0.0, "#4fd8d0", 5.0)
    key = "retainer" + ("_regent" if regent else ("_guard" if guard else ""))
    root, body, head, left, right = rig("HollowRetainer", (0, 1.46, 0), (0.33, 1.32, 0.0))
    tatter = lambda a, h: math.sin(a * 8) * 0.035 * (1.1 - h) + (0.02 * math.sin(a * 21) if h < 0.3 else 0.0)
    shell("Robe", [(0.40, 0.06), (0.385, 0.30), (0.30, 0.66), (0.235, 0.94)], slate, body, 0.80, 0.026, segments=56, wobble=tatter)
    lib.sphere("RobeShade", 0.34, dark, body, G(0, 0.16, 0), scale=(1, 0.78, 0.25))
    shell("OverRobe", [(0.445, 0.34), (0.37, 0.64), (0.27, 0.98)], slate_dark, body, 0.82, 0.026, segments=48, arc=TAU * 0.72, rotation=(0, math.pi, 0), wobble=tatter)
    chest = squash(glathe("Chest", [(0.23, 0.90), (0.26, 1.05), (0.335, 1.26), (0.30, 1.42), (0.17, 1.52)], slate, body, segments=28), 0.74)
    lib.subdivide(chest, 1)
    shell("Yoke", [(0.43, 1.22), (0.35, 1.38), (0.17, 1.52)], slate_dark, body, 0.76, 0.028, segments=44, wobble=lambda a, h: math.sin(a * 12) * 0.02 * (1.5 - h) * 3)
    shell("YokeTrim", [(0.437, 1.215), (0.422, 1.255)], silver, body, 0.76, 0.028, 0, segments=44, wobble=lambda a, h: math.sin(a * 12) * 0.02 * (1.5 - h) * 3)
    # A void behind the ribs, ringed with light.
    lib.sphere("Void", 0.125, dark, body, G(0, 1.04, 0.165), scale=(1, 0.55, 1.15))
    facing_ring("VoidRing", 0.118, 0.018, silver, body, (0, 1.04, 0.222))
    facing_ring("VoidGlow", 0.080, 0.011, cold, body, (0, 1.04, 0.235))
    lib.sphere("VoidSpark", 0.026, cold, body, G(0, 1.04, 0.235))
    for side in (-1, 1):
        for link in range(7):
            at = (side * (0.145 + 0.026 * link), 0.92 - link * 0.085, 0.212 + link * 0.017)
            ring = facing_ring("Chain%d_%d" % (side, link), 0.036, 0.0105, patina, body, at, 0.0 if link % 2 else 1.25)
        bell("ChainBell%d" % side, 0.058, 0.085, patina, body, (side * 0.325, 0.265, 0.325))
    lib.plate("Stole", [(-0.075, 0.0), (0.075, 0.0), (0.095, -0.52), (0.0, -0.62), (-0.095, -0.52)], 0.018, slate_dark, body, G(0, 0.88, 0.215), GR(-0.20, 0, 0), bevel=0.006)
    lib.box("StoleMark", (0.018, 0.014, 0.22), silver, body, G(0, 0.62, 0.292), GR(-0.20, 0, 0), bevel=0.005)

    hood = squash(glathe("Hood", [(0.185, 1.47), (0.215, 1.60), (0.205, 1.76), (0.15, 1.90), (0.07, 1.98), (0.001, 2.00)], slate_dark, head, (0, 0, -0.02), segments=34,
                         arc=TAU * 0.74, rotation=(0, math.pi, 0), closed_bottom=False), 1.05)
    lib.solidify(hood, 0.026)
    lib.subdivide(hood, 1)
    lib.sphere("FaceVoid", 0.165, dark, head, G(0, 1.69, -0.005), scale=(1, 0.95, 1.2))
    mask = lib.plate("Mask", [(-0.10, 0.11), (0.10, 0.11), (0.115, 0.0), (0.06, -0.14), (0.0, -0.18), (-0.06, -0.14), (-0.115, 0.0)], 0.035, silver, head,
                     G(0, 1.70, 0.135), GR(0.03, 0, 0), bevel=0.015)
    for side in (-1, 1):
        lib.box("EyeSlit%d" % side, (0.072, 0.02, 0.024), cold, head, G(side * 0.050, 1.725, 0.174), GR(0, 0, side * 0.20), bevel=0.008)
        gtube("Tear%d" % side, [(side * 0.052, 1.705, 0.177), (side * 0.050, 1.62, 0.172)], [0.006, 0.002], cold, head, 6)
    lib.box("MouthBar", (0.07, 0.016, 0.012), dark, head, G(0, 1.605, 0.172), bevel=0.004)
    if regent:
        lib.torus("CrownBase", 0.178, 0.022, silver, head, G(0, 1.90, -0.01), segments=36)
        for index in range(7):
            angle = (index - 3) * 0.62
            x, z = math.sin(angle) * 0.178, math.cos(angle) * 0.178 - 0.01
            rise = 0.30 - abs(index - 3) * 0.045
            gtube("CrownSpike%d" % index, [(x, 1.90, z), (x * 1.12, 1.90 + rise * 0.6, z * 1.10), (x * 1.22, 1.90 + rise, z * 1.16)], [0.034, 0.022, 0.003], silver, head, 8)
        lib.sphere("CrownStone", 0.034, cold, head, G(0, 1.925, 0.180))
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = Vector((side * 0.53, 1.10, 0.04)), Vector((side * 0.58, 0.90, 0.20))
        gtube(tag + "Upper", [(side * 0.33, 1.33, 0.0), tuple(elbow)], [0.12, 0.09], slate, pivot)
        lib.sphere(tag + "Deltoid", 0.12 * 1.04, slate, pivot, G(*(side * 0.33, 1.33, 0.0)))
        gtube(tag + "Sleeve", [tuple(elbow), tuple(elbow.lerp(wrist, 0.5)), tuple(wrist)], [0.09, 0.115, 0.15], slate, pivot, 22)
        lib.torus(tag + "Cuff", 0.146, 0.015, silver, pivot, G(*wrist), GR(math.pi / 2 - 0.9, 0, 0))
        lib.sphere(tag + "SleeveShade", 0.135, dark, pivot, G(*(wrist + Vector((0, 0.008, -0.006)))), GR(math.pi / 2 - 0.9, 0, 0), scale=(1, 1, 0.15))
        if side == 1 and (guard or regent):
            facing_ring("Ward", 0.185, 0.026, patina, pivot, (0.60, 0.95, 0.33), 0.2)
            facing_ring("WardInner", 0.095, 0.014, cold, pivot, (0.605, 0.95, 0.335), 0.2)
            for index in range(8):
                angle = index * TAU / 8
                gtube("WardSpoke%d" % index, [(0.60 + math.cos(angle) * 0.095, 0.95 + math.sin(angle) * 0.095, 0.333),
                                              (0.60 + math.cos(angle) * 0.185, 0.95 + math.sin(angle) * 0.185, 0.33)], [0.009, 0.013], silver, pivot, 6)
            hand(tag + "Hand", (0.585, 0.88, 0.255), silver, pivot, -1.0)
        else:
            for finger in range(4):
                spread = (finger - 1.5) * 0.036
                gtube("%sFinger%d" % (tag, finger), [(wrist.x + spread * 0.7, wrist.y - 0.01, wrist.z), (wrist.x + spread * 1.5, wrist.y - 0.12, wrist.z + 0.07),
                                                     (wrist.x + spread * 1.3, wrist.y - 0.25, wrist.z + 0.10)], [0.022, 0.018, 0.003], silver, pivot, 8)
    finish(root, os.path.join(out_dir, key + ".glb"))
    return root


BUILDERS = {
    "beadle": lambda out: beadle(out), "sexton": lambda out: beadle(out, True),
    "rook": lambda out: rook(out), "talon": lambda out: rook(out, True),
    "kiln_worker": lambda out: kiln_worker(out), "kiln_worker_guard": lambda out: kiln_worker(out, True),
    "kiln_worker_vent": lambda out: kiln_worker(out, False, True), "kiln_worker_guard_vent": lambda out: kiln_worker(out, True, True),
    "husk0": lambda out: husk(out, 0), "husk1": lambda out: husk(out, 1),
    "retainer": lambda out: retainer(out), "retainer_guard": lambda out: retainer(out, True),
    "retainer_regent": lambda out: retainer(out, True, True),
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
            preview(root, os.path.join(preview_dir, name + ".png"), 2.2)


if __name__ == "__main__":
    main()
