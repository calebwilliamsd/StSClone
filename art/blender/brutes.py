"""Build the large, strange and four-legged enemies.

Usage:
  blender -b --factory-startup -P art/blender/brutes.py -- <godot models dir> [preview dir] [name ...]

Sizes, props and named parts (Flame, Hoard, Grab, Lamp) match the code-built
models these replace, so the stage can light and move them the same way.
"""
import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import lib  # noqa: E402
from characters import G, GR, bell, finish, glathe, gtube, preview  # noqa: E402
from foes import arm, rig, rivets  # noqa: E402
from folk import gaunt_face, hood, robe  # noqa: E402
from heroes import bands, facing_ring, flip, hand, shell, squash  # noqa: E402

TAU = math.tau


def ember_mat():
    return lib.material("FireGlow", "#ffac55", 0.3, 0.0, "#ff6a1c", 5.0)


def boots(body, mat, sole, spread, size=1.0):
    for side in (-1, 1):
        step = side * 0.06
        boot = lib.sphere("Boot%d" % side, 0.135 * size, mat, body, G(side * spread, 0.085 * size, 0.07 + step), scale=(0.85, 1.45, 0.68))
        lib.box("Sole%d" % side, (0.23 * size, 0.40 * size, 0.045), sole, body, G(side * spread, 0.023, 0.07 + step), bevel=0.018)
        lib.sphere("Toe%d" % side, 0.09 * size, sole, body, G(side * spread, 0.075 * size, 0.205 * size + step + 0.02), scale=(1.1, 0.75, 0.8))


def thick_legs(body, mat, spread, hip, top, shin):
    for side in (-1, 1):
        step = side * 0.06
        gtube("Leg%d" % side, [(side * spread * 0.8, hip, 0), (side * spread, hip * 0.52, 0.04 + step * 0.5), (side * spread, 0.12, step)], [top, (top + shin) * 0.5, shin], mat, body, 18)


def bricks(prefix, body, courses, brick, dark, depth, count, skip=None, height=0.11, parent=None):
    for row, (radius, y) in enumerate(courses):
        for index in range(count):
            angle = TAU * (index + (0.5 if row % 2 else 0.0)) / count
            if skip is not None and skip(angle, y):
                continue
            jut = 1.0 + 0.012 * (((row * 7 + index * 5) % 5) - 2)
            x, z = math.sin(angle) * radius * jut, math.cos(angle) * radius * depth * jut
            lib.box("%s%d_%d" % (prefix, row, index), (TAU * radius / count * 0.92, 0.11, height), brick if (row * 3 + index * 7) % 4 else dark, parent or body,
                    G(x, y, z), (0, 0, angle), bevel=0.020, segments=2)


def colossus(out_dir):
    """A beehive kiln that stood up."""
    brick = lib.material("Brick", "#a8573c", 0.88)
    brick_dark = lib.material("BrickDark", "#63342b", 0.92)
    soot = lib.material("DarkStone", "#332b2b", 0.95)
    iron = lib.material("Iron", "#4c4548", 0.5, 0.8)
    copper = lib.material("Copper", "#b9744a", 0.4, 0.8)
    fire = ember_mat()
    root, body, head, left, right = rig("KilnColossus", (0, 1.84, 0), (0.64, 1.62, 0.0))
    for side in (-1, 1):
        gtube("Leg%d" % side, [(side * 0.25, 0.66, 0), (side * 0.30, 0.36, 0.03), (side * 0.31, 0.16, 0.04)], [0.20, 0.175, 0.19], soot, body, 18)
        lib.torus("LegBand%d" % side, 0.19, 0.026, iron, body, G(side * 0.30, 0.38, 0.03))
        lib.box("Foot%d" % side, (0.40, 0.52, 0.19), brick, body, G(side * 0.32, 0.10, 0.09), bevel=0.05)
        for toe in range(3):
            lib.box("Toe%d_%d" % (side, toe), (0.11, 0.12, 0.13), brick_dark, body, G(side * 0.32 + (toe - 1) * 0.125, 0.07, 0.36), bevel=0.03)
    rows = [(0.47, 0.64), (0.555, 0.775), (0.61, 0.91), (0.635, 1.045), (0.635, 1.18), (0.615, 1.315), (0.565, 1.45), (0.49, 1.585), (0.39, 1.71)]
    # A burning core shows through the joints between the bricks.
    squash(glathe("Core", [(0.38, 0.58)] + [(r - 0.052, y) for r, y in rows] + [(0.25, 1.80)], fire, body, segments=32), 0.86)
    bricks("Brick", body, rows, brick, brick_dark, 0.86, 13, lambda a, y: math.cos(a) > 0.89 and 0.85 < y < 1.40, 0.117)
    for radius, y in ((0.668, 0.985), (0.600, 1.525)):
        lib.torus("Hoop%.2f" % y, radius, 0.032, iron, body, G(0, y, 0), segments=48).scale = (1, 0.88, 1)
    # The firing door.
    lib.plate("DoorFrame", [(-0.28, -0.27), (0.28, -0.27), (0.28, 0.10), (0.20, 0.24), (0.0, 0.31), (-0.20, 0.24), (-0.28, 0.10)], 0.13, iron, body, G(0, 1.12, 0.535), bevel=0.03)
    lib.plate("DoorFire", [(-0.205, -0.20), (0.205, -0.20), (0.205, 0.08), (0.145, 0.18), (0.0, 0.235), (-0.145, 0.18), (-0.205, 0.08)], 0.06, fire, body, G(0, 1.12, 0.590), bevel=0.02)
    for index in range(5):
        x = (index - 2) * 0.088
        gtube("Bar%d" % index, [(x, 0.90, 0.635), (x, 1.335 - abs(x) * 0.42, 0.635)], [0.021, 0.021], iron, body, 10)
    gtube("CrossBar", [(-0.22, 1.12, 0.640), (0.22, 1.12, 0.640)], [0.017, 0.017], iron, body, 10)
    rivets("DoorRivet", [(x, y, 0.610) for x in (-0.245, 0.245) for y in (0.89, 1.07, 1.23)], 0.026, copper, body)
    lib.box("Hearth", (0.62, 0.20, 0.07), iron, body, G(0, 0.825, 0.585), bevel=0.02)

    glathe("HeadCore", [(0.22, 1.80), (0.25, 1.92), (0.235, 2.06), (0.15, 2.18), (0.001, 2.22)], fire, head, segments=26)
    head_rows = [(0.285, 1.86), (0.292, 1.965), (0.268, 2.07), (0.205, 2.17)]
    bricks("HeadBrick", body, head_rows, brick, brick_dark, 1.0, 9, lambda a, y: math.cos(a) > 0.74 and 1.90 < y < 2.02, 0.092, head)
    lib.box("Lintel", (0.38, 0.12, 0.065), iron, head, G(0, 2.065, 0.275), GR(0.18, 0, 0), bevel=0.02)
    for side in (-1, 1):
        lib.box("Eye%d" % side, (0.105, 0.05, 0.045), fire, head, G(side * 0.078, 1.985, 0.292), GR(0, 0, -side * 0.22), bevel=0.012)
    lib.box("EyeVoid", (0.31, 0.09, 0.105), soot, head, G(0, 1.972, 0.235), bevel=0.02)
    for index in range(4):
        lib.box("Tooth%d" % index, (0.048, 0.06, 0.065 if index % 2 else 0.05), brick_dark, head, G((index - 1.5) * 0.062, 1.885, 0.318), bevel=0.012)
    glathe("Chimney", [(0.105, 2.18), (0.095, 2.34), (0.135, 2.36), (0.135, 2.41), (0.095, 2.41)], brick_dark, head, segments=20, closed_top=False)
    lib.sphere("ChimneyGlow", 0.098, fire, head, G(0, 2.39, 0), scale=(1, 1, 0.32))

    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        lib.sphere(tag + "Shoulder", 0.235, brick_dark, pivot, G(side * 0.66, 1.62, 0), scale=(1, 1.05, 0.95))
        for index in range(5):
            angle = -1.2 + index * 0.6
            lib.box("%sCap%d" % (tag, index), (0.155, 0.17, 0.085), brick, pivot, G(side * (0.68 + 0.09 * math.cos(angle)), 1.80 - 0.02 * abs(index - 2), math.sin(angle) * 0.19),
                    GR(0, 0, -side * 0.30), bevel=0.022)
        elbow, wrist = (side * 0.80, 1.28, 0.06), (side * 0.80, 1.00, 0.16)
        gtube(tag + "Upper", [(side * 0.68, 1.60, 0), elbow], [0.175, 0.145], soot, pivot, 18)
        lib.sphere(tag + "Deltoid", 0.175 * 1.04, soot, pivot, G(*(side * 0.68, 1.60, 0)))
        lib.torus(tag + "ElbowFire", 0.142, 0.024, fire, pivot, G(*elbow), GR(0.3, 0, side * 0.1))
        gtube(tag + "Lower", [(side * 0.80, 1.25, 0.07), wrist], [0.155, 0.19], brick_dark, pivot, 18)
        for y, z in ((1.19, 0.095), (1.05, 0.145)):
            lib.torus("%sBand%.2f" % (tag, y), 0.186 if y < 1.1 else 0.168, 0.024, iron, pivot, G(side * 0.80, y, z), GR(0.35, 0, 0))
        lib.box(tag + "Fist", (0.34, 0.33, 0.29), brick, pivot, G(side * 0.80, 0.83, 0.20), bevel=0.06)
        for knuckle in range(4):
            lib.box("%sKnuckle%d" % (tag, knuckle), (0.072, 0.10, 0.15), brick_dark, pivot, G(side * 0.80 + (knuckle - 1.5) * 0.081, 0.80, 0.375), bevel=0.02)
        lib.box(tag + "FistGlow", (0.26, 0.02, 0.018), fire, pivot, G(side * 0.80, 0.905, 0.367), bevel=0.006)
    finish(root, os.path.join(out_dir, "colossus.glb"))
    return root


def hulk(out_dir):
    """A wrecked hull that walks, grown over with barnacles."""
    plate = lib.material("Teal", "#527578", 0.6, 0.4)
    plate_dark = lib.material("Midnight", "#1e3034", 0.85)
    rust = lib.material("Copper", "#a1603a", 0.7, 0.5)
    shells = lib.material("Barnacle", "#d6d0bb", 0.9)
    weed = lib.material("Kelp", "#4f8048", 0.85)
    iron = lib.material("Iron", "#4b4f55", 0.5, 0.8)
    glow = lib.material("SeaGlow", "#c6fff2", 0.2, 0.0, "#4fe0c6", 5.0)
    root, body, head, left, right = rig("BarnacleHulk", (0, 1.62, 0.28), (0.62, 1.60, 0.10))
    for side in (-1, 1):
        step = side * 0.08
        gtube("Leg%d" % side, [(side * 0.27, 0.86, 0), (side * 0.40, 0.50, 0.08 + step), (side * 0.35, 0.16, step)], [0.23, 0.17, 0.19], plate_dark, body, 18)
        lib.sphere("KneePlate%d" % side, 0.17, plate, body, G(side * 0.41, 0.53, 0.18 + step), scale=(1, 0.6, 1.1))
        lib.sphere("Foot%d" % side, 0.22, plate, body, G(side * 0.36, 0.10, 0.09 + step), scale=(1, 1.35, 0.55))
        for toe in range(3):
            gtube("Claw%d_%d" % (side, toe), [(side * 0.36 + (toe - 1) * 0.12, 0.09, 0.28 + step), (side * 0.36 + (toe - 1) * 0.15, 0.02, 0.42 + step)], [0.055, 0.008], shells, body, 8)
    core = squash(glathe("Core", [(0.36, 0.72), (0.50, 0.95), (0.575, 1.30), (0.56, 1.60), (0.42, 1.90), (0.20, 2.04), (0.001, 2.07)], plate_dark, body, (0, 0, -0.03), segments=34), 0.90)
    lib.subdivide(core, 1)
    # Curved hull planks with rivets, one of them torn open.
    for row in range(6):
        y = 0.90 + row * 0.185
        radius = [0.50, 0.575, 0.61, 0.60, 0.53, 0.40][row]
        top = [0.575, 0.61, 0.60, 0.53, 0.40, 0.24][row]
        for half in (-1, 1):
            if row == 2 and half == -1:
                continue
            strip = shell("Plank%d_%d" % (row, half), [(radius + 0.018, y), (top + 0.030, y + 0.175)], plate if (row + half) % 3 else rust, body, 0.90, 0.035, 0, segments=26,
                          arc=TAU * 0.47, rotation=(0, half * math.pi * 0.5, 0))
            strip.location.y += 0.03
            for index in range(7):
                angle = half * (math.pi * 0.5) + (index - 3) * 0.44
                lib.sphere("Rivet%d_%d_%d" % (row, half, index), 0.020, iron, body, G(math.sin(angle) * (radius + 0.030), y + 0.035, math.cos(angle) * (radius + 0.030) * 0.90 - 0.03), segments=10, rings=6)
    for index in range(4):
        angle = -0.55 - index * 0.30
        gtube("Rib%d" % index, [(math.sin(angle) * 0.585, 1.26, math.cos(angle) * 0.53 - 0.03), (math.sin(angle) * 0.615, 1.36, math.cos(angle) * 0.555 - 0.03), (math.sin(angle) * 0.60, 1.47, math.cos(angle) * 0.54 - 0.03)],
              [0.020, 0.024, 0.020], rust, body, 8)
    lib.sphere("WoundGlow", 0.095, glow, body, G(-0.40, 1.355, 0.345), scale=(1.5, 0.5, 0.65))
    keel = gtube("Keel", [(0, 0.80, 0.44), (0, 1.20, 0.565), (0, 1.52, 0.535)], [0.035, 0.05, 0.03], rust, body, 10)
    # Barnacles crowd the hump and shoulders.
    for index in range(44):
        angle = index * 2.399
        y = 1.22 + ((index * 37) % 80) / 100.0
        if math.cos(angle) > 0.35 and y < 1.75:
            continue
        radius = 0.63 * math.sqrt(max(0.05, 1.0 - max(0.0, (y - 1.35) / 0.76) ** 2))
        size = 0.6 + ((index * 13) % 10) / 10.0
        at = Vector((math.sin(angle) * radius, y, math.cos(angle) * radius * 0.90 - 0.03))
        tilt = math.pi / 2 - max(0.0, (y - 1.35)) * 1.5
        glathe("Barnacle%d" % index, [(0.052 * size, -0.02), (0.033 * size, 0.055 * size), (0.019 * size, 0.056 * size), (0.012 * size, 0.018 * size)], shells, body, tuple(at), (tilt, 0, angle), segments=10)
    for index in range(9):
        x = (index - 4) * 0.12
        low = 0.62 + ((index * 5) % 4) * 0.08
        gtube("Weed%d" % index, [(x, 0.98, 0.505 - abs(x) * 0.35), (x * 1.1, (low + 0.98) * 0.5, 0.545 - abs(x) * 0.3), (x * 1.05 + 0.02, low, 0.53 - abs(x) * 0.3)], [0.026, 0.034, 0.004], weed, body, 8)

    squash(glathe("Helm", [(0.17, 1.60), (0.225, 1.68), (0.235, 1.80), (0.185, 1.92), (0.08, 1.985), (0.001, 1.995)], plate, head, (0, 0, 0.36), segments=30), 1.05)
    lib.torus("PortRing", 0.112, 0.030, rust, head, G(0, 1.795, 0.585), (math.pi / 2, 0, 0))
    lib.sphere("PortEye", 0.098, glow, head, G(0, 1.795, 0.575), scale=(1, 0.45, 1))
    for index in range(6):
        angle = index * TAU / 6 + 0.3
        lib.sphere("PortBolt%d" % index, 0.018, iron, head, G(math.cos(angle) * 0.112, 1.795 + math.sin(angle) * 0.112, 0.612))
    for index in range(7):
        x = (index - 3) * 0.052
        gtube("Feeler%d" % index, [(x, 1.66, 0.545 - abs(x) * 0.4), (x * 1.3, 1.53, 0.62), (x * 1.5 + 0.015, 1.36 + abs(x) * 0.6, 0.62)], [0.034, 0.028, 0.004], plate_dark, head, 8)
    for side in (-1, 1):
        gtube("Horn%d" % side, [(side * 0.16, 1.90, 0.34), (side * 0.27, 2.02, 0.36), (side * 0.30, 2.15, 0.42)], [0.050, 0.036, 0.004], shells, head, 10)

    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        lib.sphere(tag + "Shoulder", 0.245, plate, pivot, G(side * 0.63, 1.62, 0.08), GR(0, 0, -side * 0.4), scale=(1, 1.05, 0.82))
        lib.torus(tag + "ShoulderRim", 0.225, 0.028, rust, pivot, G(side * 0.665, 1.545, 0.09), GR(0, 0, side * 0.45))
        gtube(tag + "Upper", [(side * 0.64, 1.56, 0.10), (side * 0.80, 1.22, 0.16)], [0.165, 0.135], plate_dark, pivot, 18)
        gtube(tag + "Lower", [(side * 0.80, 1.22, 0.16), (side * 0.78, 0.92, 0.33)], [0.15, 0.165], plate, pivot, 18)
        lib.torus(tag + "Cuff", 0.170, 0.028, rust, pivot, G(side * 0.782, 0.95, 0.31), GR(0.5, 0, 0))
    # The left hand is the crown of an anchor.
    lib.box("AnchorPalm", (0.27, 0.25, 0.25), iron, left, G(0.78, 0.80, 0.37), bevel=0.06)
    for side in (-1, 1):
        gtube("AnchorArm%d" % side, [(0.78, 0.70, 0.42), (0.78 + side * 0.20, 0.64, 0.46), (0.78 + side * 0.34, 0.78, 0.50), (0.78 + side * 0.37, 0.93, 0.50)], [0.085, 0.078, 0.062, 0.010], iron, left, 12)
        lib.plate("AnchorFluke%d" % side, flip([(-0.10, -0.03), (0.06, -0.08), (0.10, 0.14), (-0.03, 0.06)], side), 0.05, rust, left, G(0.78 + side * 0.335, 0.80, 0.505), bevel=0.014)
    # The right hand drags a net.
    hand("NetHand", (-0.78, 0.82, 0.38), plate_dark, right, 1.2)
    lib.sphere("NetFist", 0.125, plate_dark, right, G(-0.78, 0.83, 0.36))
    for index in range(7):
        x = (index - 3) * 0.075
        points = [(-0.78 + x * 0.25, 0.78, 0.43), (-0.78 + x * 0.8, 0.52, 0.45 - abs(x) * 0.2), (-0.78 + x * 1.1, 0.22, 0.43 - abs(x) * 0.2)]
        gtube("Net%d" % index, points, [0.014, 0.014, 0.010], weed, right, 6)
    for row in range(3):
        y = 0.60 - row * 0.15
        wide = 0.11 + row * 0.05
        gtube("NetRow%d" % row, [(-0.78 - wide, y, 0.41), (-0.78, y - 0.03, 0.465), (-0.78 + wide, y, 0.41)], [0.012] * 3, weed, right, 6)
    glathe("NetFloat", [(0.001, 0.12), (0.06, 0.15), (0.075, 0.20), (0.06, 0.25), (0.001, 0.28)], rust, right, (-0.70, 0, 0.45), segments=14)
    finish(root, os.path.join(out_dir, "hulk.glb"))
    return root


def hound(out_dir, variant):
    crust = lib.material("Crust%d" % variant, ["#544449", "#644a3e", "#4b4a50"][variant], 0.92)
    cinder = lib.material("DarkStone", "#2b2325", 0.95)
    tooth = lib.material("Parchment", "#e0d2b0", 0.7)
    iron = lib.material("Iron", "#57504f", 0.5, 0.8)
    fire = ember_mat()
    root, body, head, left, right = rig("SlagHound", (0, 1.10, 0.46), (0.20, 0.90, 0.40))
    # The trunk runs front to back, deep in the chest and narrow at the waist.
    trunk = gtube("Trunk", [(0, 0.84, -0.60), (0, 0.90, -0.42), (0, 0.93, -0.12), (0, 0.94, 0.18), (0, 0.97, 0.42), (0, 1.01, 0.58)], [0.10, 0.205, 0.195, 0.265, 0.27, 0.16], crust, body, 26)
    lib.subdivide(trunk, 1)
    lib.displace(trunk, 0.035, 0.22, variant + 3)
    gtube("Neck", [(0, 1.00, 0.44), (0, 1.12, 0.62)], [0.21, 0.155], crust, body, 20)
    for index in range(9):
        z = -0.50 + index * 0.125
        rise = [0.10, 0.13, 0.16, 0.19, 0.22, 0.24, 0.25, 0.22, 0.17][index] + 0.03 * ((index + variant) % 2)
        base = 1.05 + 0.10 * math.sin(max(0.0, (z + 0.2)) * 2.2)
        gtube("Spine%d" % index, [(0, base, z), (0, base + rise * 0.55, z - 0.04), (0, base + rise, z - 0.12)], [0.062, 0.042, 0.003], cinder, body, 7)
        lib.sphere("SpineGlow%d" % index, 0.054, fire, body, G(0, base + 0.025, z + 0.035), scale=(1.35, 0.8, 0.45))
    for side in (-1, 1):
        for index in range(5):
            z = -0.14 + index * 0.13
            gtube("RibGlow%d_%d" % (side, index), [(side * 0.15, 1.10, z), (side * (0.225 + index * 0.011), 0.97, z + 0.02), (side * 0.205, 0.80, z + 0.005)], [0.004, 0.013, 0.003], fire, body, 6)
        # Haunches and hind legs.
        lib.sphere("Haunch%d" % side, 0.175, crust, body, G(side * 0.155, 0.80, -0.44), scale=(0.72, 1.0, 1.2))
        gtube("Hind%d" % side, [(side * 0.19, 0.74, -0.42), (side * 0.215, 0.50, -0.38), (side * 0.215, 0.30, -0.64), (side * 0.215, 0.07, -0.56)], [0.105, 0.078, 0.048, 0.050], crust, body, 14)
        lib.sphere("HockGlow%d" % side, 0.050, fire, body, G(side * 0.215, 0.305, -0.63), scale=(1.05, 0.8, 0.9))
        lib.sphere("HindPaw%d" % side, 0.085, cinder, body, G(side * 0.215, 0.045, -0.50), scale=(0.9, 1.4, 0.55))
        for claw in range(3):
            x = side * 0.215 + (claw - 1) * 0.045
            gtube("HindClaw%d_%d" % (side, claw), [(x, 0.05, -0.42), (x, 0.008, -0.33)], [0.020, 0.002], tooth, body, 6)
    gtube("Tail", [(0, 0.92, -0.58), (0, 1.08, -0.78), (0.02, 1.30, -0.86), (0.0, 1.48, -0.80)], [0.060, 0.045, 0.035, 0.018], cinder, body, 10)
    gtube("TailFlame", [(0.0, 1.44, -0.81), (0.01, 1.54, -0.78), (0.0, 1.68, -0.80)], [0.030, 0.050, 0.003], fire, body, 10)
    collar = lib.torus("Collar", 0.205, 0.026, iron, body, G(0, 1.06, 0.53), GR(1.0, 0, 0))
    for index in range(7):
        angle = (index - 3) * 0.55 - math.pi / 2
        at = Vector((math.cos(angle) * 0.215, 1.06 + math.sin(angle) * 0.18, 0.53 - math.sin(angle) * 0.11))
        out = Vector((math.cos(angle), math.sin(angle), 0.25)).normalized()
        gtube("CollarSpike%d" % index, [tuple(at), tuple(at + out * 0.085)], [0.026, 0.002], iron, body, 7)

    skull = gtube("Skull", [(0, 1.16, 0.54), (0, 1.22, 0.64), (0, 1.205, 0.76), (0, 1.145, 0.90), (0, 1.105, 1.04), (0, 1.095, 1.09)], [0.11, 0.160, 0.145, 0.098, 0.080, 0.050], crust, head, 22)
    lib.subdivide(skull, 1)
    gtube("JawBone", [(0, 1.08, 0.66), (0, 0.995, 0.82), (0, 0.965, 0.99), (0, 0.985, 1.035)], [0.090, 0.066, 0.052, 0.020], cinder, head, 16)
    lib.sphere("Throat", 0.072, fire, head, G(0, 1.055, 0.83), scale=(0.95, 2.0, 0.55))
    lib.sphere("Nose", 0.034, cinder, head, G(0, 1.130, 1.105), scale=(1.15, 0.8, 0.85))
    for side in (-1, 1):
        for fang in range(5):
            z = 0.84 + fang * 0.052
            drop = 0.075 if fang in (0, 4) else 0.042
            x = side * (0.070 - fang * 0.006)
            gtube("Fang%d_%d" % (side, fang), [(x, 1.090, z), (x, 1.085 - drop, z + 0.008)], [0.014, 0.002], tooth, head, 6)
            if fang % 2:
                gtube("LowFang%d_%d" % (side, fang), [(x * 0.82, 1.005, z), (x * 0.86, 1.058, z)], [0.012, 0.002], tooth, head, 6)
        lib.sphere("Socket%d" % side, 0.046, cinder, head, G(side * 0.104, 1.250, 0.780), scale=(0.7, 1.1, 0.85))
        lib.sphere("Eye%d" % side, 0.030, fire, head, G(side * 0.120, 1.250, 0.800), scale=(0.6, 1.2, 0.75))
        gtube("Brow%d" % side, [(side * 0.050, 1.270, 0.87), (side * 0.118, 1.300, 0.79), (side * 0.145, 1.315, 0.68)], [0.020, 0.030, 0.010], cinder, head, 8)
        ear = [(side * 0.10, 1.31, 0.62), (side * 0.155, 1.42, 0.56), (side * (0.17 + 0.03 * variant), 1.55 - 0.05 * variant, 0.46)]
        gtube("Ear%d" % side, ear, [0.055, 0.046, 0.003], crust, head, 8)
        pivot = left if side == 1 else right
        gtube("Fore%d" % side, [(side * 0.18, 0.94, 0.40), (side * 0.215, 0.62, 0.36), (side * 0.205, 0.34, 0.48), (side * 0.205, 0.08, 0.47)], [0.125, 0.080, 0.056, 0.052], crust, pivot, 14)
        lib.sphere("ElbowGlow%d" % side, 0.058, fire, pivot, G(side * 0.212, 0.49, 0.415), scale=(1.12, 0.9, 0.55))
        lib.sphere("Paw%d" % side, 0.092, cinder, pivot, G(side * 0.205, 0.05, 0.53), scale=(0.95, 1.4, 0.55))
        for claw in range(3):
            x = side * 0.205 + (claw - 1) * 0.050
            gtube("Claw%d_%d" % (side, claw), [(x, 0.055, 0.62), (x, 0.008, 0.72)], [0.022, 0.002], tooth, pivot, 6)
    finish(root, os.path.join(out_dir, "hound%d.glb" % variant))
    return root


def sapper(out_dir):
    coat = lib.material("Leather", "#7a5640", 0.85)
    apron = lib.material("DarkLeather", "#34292a", 0.9)
    cloth = lib.material("Cloth", "#5c5048", 0.95)
    iron = lib.material("Iron", "#6a6262", 0.5, 0.8)
    brass = lib.material("Brass", "#c1914f", 0.38, 0.85)
    cord = lib.material("GoldSilk", "#c09c62", 0.9)
    red = lib.material("Wine", "#9a3b34", 0.8)
    wood = lib.material("Bark", "#7a5a3c", 0.85)
    fire = ember_mat()
    root, body, head, left, right = rig("KilnSapper", (0, 1.64, 0.0), (0.34, 1.52, 0.0))
    boots(body, apron, iron, 0.18)
    thick_legs(body, cloth, 0.18, 0.92, 0.15, 0.10)
    for side in (-1, 1):
        lib.sphere("KneePad%d" % side, 0.092, iron, body, G(side * 0.18, 0.50, 0.12 + side * 0.03), scale=(1, 0.6, 1.1))
    trunk = squash(glathe("Trunk", [(0.27, 0.80), (0.29, 0.95), (0.30, 1.12), (0.365, 1.38), (0.345, 1.54), (0.18, 1.67)], coat, body, segments=30), 0.76)
    lib.subdivide(trunk, 1)
    shell("CoatTail", [(0.36, 0.60), (0.30, 0.92)], coat, body, 0.80, 0.03, segments=40, arc=TAU * 0.68, rotation=(0, math.pi, 0), wobble=lambda a, h: math.sin(a * 8) * 0.02)
    lib.plate("ApronTop", [(-0.17, 0.0), (0.17, 0.0), (0.22, -0.42), (-0.22, -0.42)], 0.03, apron, body, G(0, 1.48, 0.285), GR(0.10, 0, 0), bevel=0.012)
    lib.plate("ApronSkirt", [(-0.23, 0.0), (0.23, 0.0), (0.26, -0.40), (0.10, -0.46), (-0.08, -0.41), (-0.25, -0.44)], 0.03, apron, body, G(0, 1.00, 0.262), GR(-0.14, 0, 0), bevel=0.012)
    shell("Belt", [(0.30, 0.98), (0.302, 1.06)], iron, body, 0.80, 0.034, 0, segments=36)
    # A bandolier of fused charges.
    for index in range(5):
        t = index / 4.0
        x, y = 0.23 - 0.46 * t, 1.50 - 0.36 * t
        z = 0.318 - abs(t - 0.5) * 0.12
        gtube("Charge%d" % index, [(x, y - 0.065, z), (x, y + 0.065, z)], [0.033, 0.033], red, body, 12)
        gtube("ChargeCap%d" % index, [(x, y + 0.055, z), (x, y + 0.082, z)], [0.035, 0.030], brass, body, 12)
        gtube("ChargeFuse%d" % index, [(x, y + 0.08, z), (x + 0.02, y + 0.12, z + 0.02)], [0.008, 0.006], cord, body, 6)
    gtube("Strap", [(0.30, 1.60, 0.10), (0.05, 1.36, 0.30), (-0.28, 1.08, 0.18)], [0.030] * 3, coat, body, 8)
    for index in range(3):
        lib.torus("Coil%d" % index, 0.165 - index * 0.008, 0.023, cord, body, G(0.31, 1.60 + index * 0.034, -0.01), GR(0.12, 0, -0.30))
    # A gas hood with two round lenses and a filter.
    squash(glathe("HoodSkull", [(0.16, 1.64), (0.20, 1.73), (0.215, 1.87), (0.185, 2.01), (0.10, 2.10), (0.001, 2.125)], cloth, head, segments=30), 1.04)
    shell("HoodSkirt", [(0.27, 1.57), (0.205, 1.70)], cloth, head, 0.95, 0.024, segments=36, wobble=lambda a, h: math.sin(a * 9) * 0.014)
    lib.sphere("Mask", 0.135, apron, head, G(0, 1.83, 0.135), scale=(1.12, 0.75, 1.1))
    for side in (-1, 1):
        lib.torus("LensRing%d" % side, 0.064, 0.018, brass, head, G(side * 0.080, 1.895, 0.228), (math.pi / 2, 0, side * 0.22))
        lib.sphere("Lens%d" % side, 0.058, fire, head, G(side * 0.080, 1.895, 0.220), scale=(1, 0.45, 1))
        gtube("HoodStrap%d" % side, [(side * 0.14, 1.90, 0.20), (side * 0.212, 1.91, 0.06), (side * 0.19, 1.92, -0.12)], [0.016] * 3, apron, head, 8)
    gtube("Filter", [(0, 1.775, 0.22), (0, 1.745, 0.31)], [0.062, 0.068], iron, head, 18)
    lib.sphere("FilterFace", 0.050, apron, head, G(0, 1.742, 0.318), scale=(1, 0.4, 1))
    lib.sphere("Lamp", 0.050, brass, head, G(0, 2.06, 0.155), scale=(1, 0.8, 1))
    lib.sphere("LampGlow", 0.036, fire, head, G(0, 2.065, 0.190), scale=(1, 0.5, 1))
    arm("Left", left, (0.35, 1.52, 0.0), (0.47, 1.22, 0.06), (0.45, 1.00, 0.24), [0.122, 0.095, 0.085], coat, coat)
    arm("Right", right, (-0.35, 1.52, 0.0), (-0.47, 1.22, 0.06), (-0.49, 1.00, 0.25), [0.122, 0.095, 0.085], coat, coat)
    for side, pivot in ((1, left), (-1, right)):
        x = 0.45 if side == 1 else -0.49
        gtube("Gauntlet%d" % side, [(x, 1.06, 0.19), (x, 0.97, 0.265)], [0.105, 0.085], apron, pivot, 16)
        hand("Hand%d" % side, (x, 0.945, 0.305), apron, pivot, -side)
    lib.sphere("Grenade", 0.095, iron, left, G(0.45, 0.90, 0.40))
    gtube("GrenadeNeck", [(0.45, 0.98, 0.40), (0.45, 1.02, 0.40)], [0.035, 0.030], brass, left, 12)
    gtube("GrenadeFuse", [(0.45, 1.01, 0.40), (0.47, 1.08, 0.42)], [0.010, 0.008], cord, left, 6)
    lib.sphere("GrenadeSpark", 0.022, fire, left, G(0.472, 1.092, 0.425))
    gtube("Haft", [(-0.49, 0.66, 0.30), (-0.49, 1.56, 0.40)], [0.026, 0.028], wood, right, 12)
    gtube("PickA", [(-0.49, 1.50, 0.395), (-0.49, 1.53, 0.56), (-0.49, 1.44, 0.72)], [0.048, 0.042, 0.004], iron, right, 10)
    gtube("PickB", [(-0.49, 1.50, 0.395), (-0.49, 1.50, 0.25), (-0.49, 1.46, 0.15)], [0.048, 0.045, 0.030], iron, right, 10)
    finish(root, os.path.join(out_dir, "sapper.glb"))
    return root


def tender(out_dir):
    leather = lib.material("Leather", "#7c5239", 0.85)
    cloth = lib.material("Cloth", "#63594f", 0.95)
    dark = lib.material("DarkLeather", "#33282a", 0.9)
    iron = lib.material("Iron", "#6b6564", 0.5, 0.8)
    copper = lib.material("Copper", "#c27a4c", 0.42, 0.8)
    fire = ember_mat()
    root, body, head, left, right = rig("KilnTender", (0, 2.00, 0), (0.48, 1.86, 0.0))
    boots(body, dark, iron, 0.23, 1.15)
    thick_legs(body, cloth, 0.23, 1.00, 0.19, 0.14)
    trunk = squash(glathe("Trunk", [(0.38, 0.86), (0.45, 1.06), (0.475, 1.28), (0.485, 1.56), (0.46, 1.80), (0.26, 2.00)], cloth, body, segments=34), 0.74)
    lib.subdivide(trunk, 1)
    lib.plate("ApronTop", [(-0.25, 0.0), (0.25, 0.0), (0.35, -0.66), (-0.35, -0.66)], 0.04, leather, body, G(0, 1.80, 0.365), GR(0.02, 0, 0), bevel=0.015)
    lib.plate("ApronSkirt", [(-0.35, 0.0), (0.35, 0.0), (0.39, -0.58), (0.20, -0.65), (0.02, -0.60), (-0.18, -0.66), (-0.38, -0.60)], 0.04, leather, body, G(0, 1.14, 0.368), GR(-0.06, 0, 0), bevel=0.015)
    lib.plate("ApronPocket", [(-0.16, 0.0), (0.16, 0.0), (0.15, -0.19), (-0.15, -0.19)], 0.035, dark, body, G(0.06, 0.98, 0.405), GR(-0.06, 0, 0.03), bevel=0.012)
    gtube("PocketTool", [(0.00, 0.94, 0.43), (0.00, 1.10, 0.43)], [0.018, 0.022], iron, body, 8)
    gtube("PocketTool2", [(0.10, 0.94, 0.43), (0.11, 1.07, 0.43)], [0.016, 0.028], copper, body, 8)
    shell("Belt", [(0.475, 1.12), (0.477, 1.21)], dark, body, 0.77, 0.04, 0, segments=40)
    lib.box("Buckle", (0.15, 0.05, 0.12), copper, body, G(0, 1.165, 0.415), bevel=0.02)
    for index, (x, y) in enumerate(((-0.17, 1.62), (0.12, 1.45), (0.20, 1.70), (-0.08, 1.36))):
        lib.sphere("Scorch%d" % index, 0.022, fire, body, G(x, y, 0.392), scale=(1.4, 0.35, 0.8))
    # A riveted welding hood over a leather cowl.
    shell("Cowl", [(0.40, 1.83), (0.30, 1.97), (0.225, 2.10)], leather, head, 0.86, 0.032, segments=40, wobble=lambda a, h: math.sin(a * 9) * 0.018)
    squash(glathe("HoodTop", [(0.215, 2.02), (0.238, 2.16), (0.232, 2.30), (0.165, 2.42), (0.06, 2.475), (0.001, 2.48)], leather, head, segments=30), 1.02)
    lib.plate("FacePlate", [(-0.17, 0.14), (0.17, 0.14), (0.185, -0.02), (0.11, -0.20), (0.0, -0.24), (-0.11, -0.20), (-0.185, -0.02)], 0.07, iron, head, G(0, 2.22, 0.215), GR(0.06, 0, 0), bevel=0.028)
    lib.box("VisorFrame", (0.29, 0.05, 0.105), dark, head, G(0, 2.265, 0.258), bevel=0.02)
    lib.box("Visor", (0.235, 0.03, 0.052), fire, head, G(0, 2.265, 0.280), bevel=0.012)
    for index in range(3):
        for side in (-1, 1):
            lib.box("Vent%d_%d" % (side, index), (0.060, 0.02, 0.013), dark, head, G(side * 0.045, 2.155 - index * 0.035, 0.258 - index * 0.004), GR(0, 0, side * 0.3), bevel=0.004)
    rivets("FaceRivet", [(x, y, 0.262) for x, y in ((-0.148, 2.33), (0.148, 2.33), (-0.15, 2.185), (0.15, 2.185))], 0.016, copper, head)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.62, 1.45, 0.07), (side * 0.61, 1.14, 0.22)
        arm(tag, pivot, (side * 0.49, 1.84, 0), elbow, wrist, [0.165, 0.125, 0.10], cloth, cloth)
        gtube(tag + "Gauntlet", [(side * 0.615, 1.30, 0.14), (side * 0.61, 1.08, 0.245)], [0.148, 0.105], leather, pivot, 18)
        lib.torus(tag + "GauntletRim", 0.146, 0.016, dark, pivot, G(side * 0.615, 1.30, 0.14), GR(0.45, 0, 0))
        lib.sphere(tag + "Mitt", 0.112, leather, pivot, G(side * 0.61, 1.03, 0.275), scale=(0.95, 1.05, 1.1))
        for finger in range(4):
            y = 1.085 - finger * 0.037
            gtube("%sFinger%d" % (tag, finger), [(side * 0.66, y, 0.30), (side * 0.62, y, 0.385), (side * 0.555, y, 0.355)], [0.026, 0.028, 0.022], leather, pivot, 8)
    gtube("RakeShaft", [(-0.61, 1.72, 0.16), (-0.61, 1.06, 0.325), (-0.61, 0.32, 0.50)], [0.026, 0.028, 0.026], iron, right, 12)
    gtube("RakeNeck", [(-0.61, 0.36, 0.49), (-0.61, 0.26, 0.515)], [0.045, 0.045], copper, right, 12)
    lib.box("RakeHead", (0.48, 0.08, 0.07), iron, right, G(-0.61, 0.25, 0.52), bevel=0.02)
    for index in range(5):
        x = -0.61 + (index - 2) * 0.10
        gtube("RakeTooth%d" % index, [(x, 0.24, 0.53), (x, 0.13, 0.555), (x, 0.06, 0.60)], [0.024, 0.021, 0.006], iron, right, 8)
        lib.sphere("RakeHeat%d" % index, 0.018, fire, right, G(x, 0.075, 0.592))
    finish(root, os.path.join(out_dir, "tender.glb"))
    return root


def lantern(out_dir):
    shroud = lib.material("Plum", "#6f6688", 0.92)
    hem = lib.material("Midnight", "#2c2940", 0.95)
    brass = lib.material("Brass", "#c29a55", 0.35, 0.85)
    pale = lib.material("Parchment", "#ddd3c2", 0.75)
    dark = lib.material("DarkLeather", "#131120", 0.95)
    flame_mat = lib.material("FireGlow", "#ffe0a0", 0.3, 0.0, "#ffb04a", 5.0)
    root, body, head, left, right = rig("LullLantern", (0, 1.70, 0), (0.26, 1.54, 0.04))
    robe(body, shroud, None, [(0.50, 0.34), (0.44, 0.62), (0.34, 1.02), (0.27, 1.30)], 10, 0.90, tatter=0.04)
    robe(body, hem, None, [(0.40, 0.24), (0.32, 0.80), (0.22, 1.25)], 7, 0.90, name="Under", tatter=0.05)
    for index in range(12):
        angle = index * TAU / 12 + 0.1
        s, c = math.sin(angle), math.cos(angle)
        low = 0.10 + 0.05 * ((index * 5) % 4)
        gtube("Tatter%d" % index, [(s * 0.43, 0.44, c * 0.385), (s * 0.49, 0.28, c * 0.44), (s * 0.45 + 0.03, low, c * 0.41)], [0.070, 0.052, 0.003], shroud if index % 3 else hem, body, 8)
    trunk = squash(glathe("Trunk", [(0.26, 1.24), (0.285, 1.42), (0.25, 1.58), (0.12, 1.69)], shroud, body, segments=28), 0.84)
    lib.subdivide(trunk, 1)
    robe(body, hem, None, [(0.385, 1.26), (0.33, 1.46), (0.14, 1.70)], 11, 0.84, name="Mantle1", tatter=0.03)
    lib.box("Clasp", (0.09, 0.04, 0.11), brass, body, G(0, 1.555, 0.225), bevel=0.02)
    for side in (-1, 1):
        gtube("ClaspChain%d" % side, [(side * 0.04, 1.56, 0.235), (side * 0.13, 1.49, 0.258), (side * 0.22, 1.56, 0.175)], [0.010] * 3, brass, body, 6)
    # The lantern that stands where a head should be.
    glathe("Base", [(0.10, 1.66), (0.215, 1.70), (0.235, 1.735), (0.215, 1.77), (0.16, 1.78)], brass, head, segments=32)
    for index in range(6):
        angle = index * TAU / 6 + TAU / 12
        s, c = math.sin(angle), math.cos(angle)
        gtube("Cage%d" % index, [(s * 0.195, 1.76, c * 0.195), (s * 0.225, 1.94, c * 0.225), (s * 0.165, 2.14, c * 0.165)], [0.016, 0.017, 0.016], brass, head, 8)
    lib.torus("CageBelt", 0.224, 0.010, brass, head, G(0, 1.94, 0), segments=40)
    glathe("Cap", [(0.235, 2.125), (0.245, 2.15), (0.19, 2.19), (0.145, 2.27), (0.075, 2.33), (0.05, 2.36), (0.065, 2.39), (0.001, 2.42)], brass, head, segments=32)
    for index in range(6):
        angle = index * TAU / 6
        lib.sphere("CapVent%d" % index, 0.022, dark, head, G(math.sin(angle) * 0.170, 2.225, math.cos(angle) * 0.170))
    facing_ring("TopRing", 0.062, 0.013, brass, head, (0, 2.475, 0))
    # A faint pale mask floats behind the front bars.
    for side in (-1, 1):
        lib.sphere("Eye%d" % side, 0.030, dark, head, G(side * 0.058, 1.995, 0.145), scale=(1.1, 0.5, 1.35))
    lib.sphere("Mouth", 0.024, dark, head, G(0, 1.895, 0.155), scale=(1.0, 0.5, 1.5))
    flame = lib.empty("Flame", body, G(0, 1.92, 0))
    gtube("FlameCore", [(0, 1.79, 0), (0, 1.865, 0), (0.008, 1.97, 0), (0, 2.12, 0)], [0.060, 0.125, 0.095, 0.004], flame_mat, flame, 18)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = Vector((side * 0.38, 1.28, 0.10)), Vector((side * 0.42, 1.08, 0.24))
        gtube(tag + "Upper", [(side * 0.25, 1.54, 0.03), tuple(elbow)], [0.10, 0.08], shroud, pivot)
        lib.sphere(tag + "Deltoid", 0.10 * 1.04, shroud, pivot, G(*(side * 0.25, 1.54, 0.03)))
        gtube(tag + "Sleeve", [tuple(elbow), tuple(elbow.lerp(wrist, 0.5)), tuple(wrist)], [0.08, 0.10, 0.135], shroud, pivot, 20)
        lib.sphere(tag + "SleeveShade", 0.120, dark, pivot, G(*(wrist + Vector((0, 0.01, -0.005)))), GR(0.65, 0, 0), scale=(1, 1, 0.2))
        for finger in range(4):
            x = wrist.x + (finger - 1.5) * 0.034
            gtube("%sFinger%d" % (tag, finger), [(x, wrist.y, wrist.z), (x + (finger - 1.5) * 0.014, wrist.y - 0.13, wrist.z + 0.06), (x + (finger - 1.5) * 0.010, wrist.y - 0.27, wrist.z + 0.06)], [0.016, 0.014, 0.003], pale, pivot, 8)
    finish(root, os.path.join(out_dir, "lantern.glb"))
    return root


def bearer(out_dir):
    coat = lib.material("Ink", "#4a4660", 0.9)
    coat_dark = lib.material("Midnight", "#1f1d2c", 0.95)
    wood = lib.material("Bark", "#7b5638", 0.8)
    iron = lib.material("Iron", "#6b6868", 0.5, 0.8)
    skin = lib.material("Parchment", "#c3b3a3", 0.75)
    dark = lib.material("DarkLeather", "#121019", 0.95)
    brass = lib.material("Brass", "#b8914e", 0.38, 0.85)
    glow = lib.material("ColdGlow", "#cfe2ff", 0.2, 0.0, "#7fa8ff", 5.0)
    root, body, head, left, right = rig("PallBearer", (0, 2.10, 0.04), (0.52, 1.96, 0.0))
    boots(body, dark, iron, 0.23, 1.2)
    thick_legs(body, coat_dark, 0.23, 1.06, 0.19, 0.14)
    trunk = squash(glathe("Trunk", [(0.38, 0.96), (0.42, 1.20), (0.475, 1.50), (0.535, 1.80), (0.49, 1.98), (0.24, 2.12)], coat, body, segments=34), 0.72)
    lib.subdivide(trunk, 1)
    robe(body, coat, None, [(0.50, 0.46), (0.44, 0.80), (0.40, 1.12)], 7, 0.78, gap=0.16, name="Tails")
    for side in (-1, 1):
        lib.plate("Lapel%d" % side, flip([(0.0, 0.30), (0.0, -0.46), (0.08, -0.42), (0.21, 0.10), (0.15, 0.34)], side), 0.035, coat_dark, body, G(side * 0.035, 1.70, 0.372), GR(-0.04, side * 0.22, 0), bevel=0.014)
        for index in range(4):
            lib.sphere("Button%d_%d" % (side, index), 0.026, brass, body, G(side * 0.11, 1.10 + index * 0.115, 0.335 + index * 0.012), scale=(1, 0.6, 1))
    lib.plate("Shirt", [(-0.09, 0.0), (0.09, 0.0), (0.0, -0.40)], 0.03, skin, body, G(0, 1.98, 0.352), GR(-0.04, 0, 0), bevel=0.008)
    shell("Belt", [(0.40, 1.04), (0.402, 1.13)], dark, body, 0.77, 0.04, 0, segments=40)
    lib.box("Buckle", (0.14, 0.05, 0.11), brass, body, G(0, 1.085, 0.335), bevel=0.018)
    # A coffin is strapped to its back, taller than its shoulders.
    outline = [(-0.20, 0.98), (0.20, 0.98), (0.40, 0.52), (0.27, -0.78), (-0.27, -0.78), (-0.40, 0.52)]
    lib.plate("Coffin", outline, 0.24, wood, body, G(0, 1.52, -0.50), GR(-0.10, 0, 0), bevel=0.02)
    lib.plate("CoffinLid", [(x * 0.86, y * 0.90) for x, y in outline], 0.05, coat_dark, body, G(0, 1.535, -0.655), GR(-0.10, 0, 0), bevel=0.014)
    for y, half in ((1.18, 0.35), (1.90, 0.40)):
        lib.box("CoffinStrap%.2f" % y, (half * 2 + 0.04, 0.30, 0.07), iron, body, G(0, y, -0.50 - (y - 1.52) * 0.10), GR(-0.10, 0, 0), bevel=0.015)
    for side in (-1, 1):
        gtube("Harness%d" % side, [(side * 0.28, 2.02, -0.30), (side * 0.30, 2.05, 0.10), (side * 0.30, 1.62, 0.365), (side * 0.36, 1.15, 0.22)], [0.034] * 4, dark, body, 8)
    gaunt_face(head, skin, dark, glow, 2.10, 1.30, 0.12)
    lib.sphere("Skull", 0.165, skin, head, G(0, 2.33, 0.0), scale=(0.95, 1.0, 1.05))
    gtube("Neck", [(0, 2.02, 0), (0, 2.20, 0.02)], [0.115, 0.10], skin, head)
    shell("Collar", [(0.17, 2.02), (0.21, 2.15), (0.225, 2.23)], coat, head, 1.0, 0.028, segments=36, arc=TAU * 0.80, rotation=(0, math.pi, 0))
    # A mourning veil hangs from the back of a flat hat.
    shell("Veil", [(0.31, 2.00), (0.245, 2.20), (0.225, 2.42)], coat_dark, head, 1.0, 0.014, segments=40, arc=TAU * 0.60, rotation=(0, math.pi, 0), wobble=lambda a, h: math.sin(a * 11) * 0.018 * (2.5 - h) * 2)
    brim = glathe("Brim", [(0.16, 2.435), (0.30, 2.42), (0.385, 2.425), (0.385, 2.445), (0.30, 2.448), (0.16, 2.46)], coat_dark, head, segments=48, closed_top=False, closed_bottom=False,
                  wobble=lambda a, h: math.sin(a * 2 + 1.0) * 0.014)
    glathe("Crown", [(0.195, 2.43), (0.188, 2.55), (0.200, 2.68), (0.185, 2.70), (0.001, 2.685)], coat_dark, head, segments=34, closed_bottom=False)
    lib.torus("HatBand", 0.198, 0.023, coat, head, G(0, 2.475, 0), segments=40)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.66, 1.52, 0.07), (side * 0.64, 1.20, 0.23)
        arm(tag, pivot, (side * 0.52, 1.94, 0), elbow, wrist, [0.17, 0.125, 0.11], coat, coat)
        gtube(tag + "Cuff", [(side * 0.643, 1.27, 0.195), (side * 0.638, 1.17, 0.245)], [0.128, 0.135], coat_dark, pivot, 18)
        lib.sphere(tag + "Fist", 0.115, skin, pivot, G(side * 0.64, 1.09, 0.29), scale=(0.95, 1.0, 1.1))
        for finger in range(4):
            y = 1.145 - finger * 0.038
            gtube("%sFinger%d" % (tag, finger), [(side * 0.69, y, 0.32), (side * 0.65, y, 0.405), (side * 0.585, y, 0.375)], [0.026, 0.029, 0.023], skin, pivot, 8)
    gtube("BierPole", [(-0.64, 2.02, 0.22), (-0.64, 1.09, 0.355), (-0.64, 0.14, 0.49)], [0.038, 0.042, 0.038], wood, right, 14)
    for a, b in (((-0.64, 2.06, 0.215), (-0.64, 1.88, 0.24)), ((-0.64, 0.32, 0.465), (-0.64, 0.08, 0.50))):
        gtube("Shoe%.1f" % a[1], [a, b], [0.058, 0.062], iron, right, 14)
    gtube("PoleSpike", [(-0.64, 2.05, 0.216), (-0.64, 2.24, 0.188)], [0.045, 0.003], iron, right, 10)
    bell("KnellBell", 0.085, 0.13, brass, left, (0.64, 0.80, 0.34))
    gtube("KnellCord", [(0.64, 1.04, 0.34), (0.64, 0.92, 0.34)], [0.010, 0.010], dark, left, 6)
    finish(root, os.path.join(out_dir, "bearer.glb"))
    return root


def pilferer(out_dir):
    coat = lib.material("Indigo", "#6a6590", 0.9)
    lining = lib.material("Midnight", "#242238", 0.95)
    patch = lib.material("Leather", "#8a6546", 0.9)
    brass = lib.material("Brass", "#c79f58", 0.36, 0.85)
    sack = lib.material("Cloth", "#8c7c62", 0.95)
    skin = lib.material("Parchment", "#b7b2b8", 0.8)
    dark = lib.material("DarkLeather", "#121020", 0.95)
    glow = lib.material("ColdGlow", "#d5e8ff", 0.2, 0.0, "#6fb0ff", 5.0)
    root, body, head, left, right = rig("CandlePilferer", (0, 1.58, 0.02), (0.27, 1.48, 0.0))
    for side in (-1, 1):
        step = side * 0.09
        gtube("Leg%d" % side, [(side * 0.10, 0.88, 0), (side * 0.16, 0.48, 0.10 + step), (side * 0.14, 0.10, step)], [0.095, 0.068, 0.055], lining, body)
        for index in range(3):
            lib.torus("Wrap%d_%d" % (side, index), 0.064, 0.011, sack, body, G(side * 0.145, 0.18 + index * 0.065, 0.02 + step), GR(0.1 * index, 0, 0.1))
        gtube("Shoe%d" % side, [(side * 0.14, 0.055, -0.07 + step), (side * 0.14, 0.055, 0.08 + step), (side * 0.15, 0.06, 0.20 + step), (side * 0.15, 0.13, 0.27 + step)], [0.045, 0.062, 0.042, 0.008], patch, body, 12)
    robe(body, coat, None, [(0.37, 0.42), (0.30, 0.72), (0.235, 1.02), (0.23, 1.10)], 8, 0.84, gap=0.16, tatter=0.035, name="CoatTails")
    trunk = squash(glathe("Trunk", [(0.215, 0.92), (0.225, 1.10), (0.275, 1.36), (0.24, 1.50), (0.11, 1.60)], coat, body, segments=28), 0.80)
    lib.subdivide(trunk, 1)
    shell("Belt", [(0.236, 1.00), (0.238, 1.06)], patch, body, 0.84, 0.028, 0, segments=34)
    lib.box("Buckle", (0.08, 0.035, 0.075), brass, body, G(0, 1.03, 0.212), bevel=0.012)
    # Stolen candles hang from the belt.
    for index in range(4):
        x = (-0.19, -0.13, 0.12, 0.18)[index]
        z = 0.205 - abs(x) * 0.5 + 0.04
        gtube("Candle%d" % index, [(x, 1.00, z), (x, 0.85 - 0.03 * (index % 2), z + 0.02)], [0.022, 0.022], skin, body, 10)
        gtube("Wick%d" % index, [(x, 0.85 - 0.03 * (index % 2), z + 0.02), (x, 0.82 - 0.03 * (index % 2), z + 0.022)], [0.005, 0.004], dark, body, 6)
    for index, (x, y, turn) in enumerate(((0.13, 1.34, 0.25), (-0.12, 1.20, -0.3))):
        lib.plate("Patch%d" % index, [(-0.06, -0.055), (0.055, -0.065), (0.065, 0.05), (-0.05, 0.06)], 0.018, patch, body, G(x, y, 0.208 + (y - 1.2) * 0.05), GR(0, x * 1.6, turn), bevel=0.006)
    shell("Scarf", [(0.19, 1.50), (0.20, 1.56), (0.165, 1.63)], patch, body, 0.95, 0.04, segments=32, wobble=lambda a, h: math.sin(a * 5) * 0.012)
    gtube("ScarfTail", [(0.10, 1.54, 0.16), (0.17, 1.40, 0.23), (0.15, 1.22, 0.265)], [0.040, 0.048, 0.020], patch, body, 8)
    gaunt_face(head, skin, dark, glow, 1.58, 0.98, 0.115)
    gtube("LongNose", [(0, 1.745, 0.16), (0, 1.705, 0.235), (0, 1.665, 0.265)], [0.020, 0.023, 0.006], skin, head, 8)
    hood(head, coat, 1.58, 1.0, 0.18, 0.9, patch)
    arm("Left", left, (0.27, 1.48, 0.0), (0.39, 1.18, 0.04), (0.45, 0.92, 0.13), [0.090, 0.066, 0.058], coat, coat)
    hand("LeftHand", (0.46, 0.86, 0.155), skin, left, -1.0)
    bag = glathe("Sack", [(0.001, 0.42), (0.10, 0.43), (0.175, 0.51), (0.185, 0.61), (0.13, 0.72), (0.055, 0.785), (0.075, 0.84)], sack, left, (0.48, 0, 0.16), segments=26,
                 wobble=lambda a, h: math.sin(a * 6) * 0.010)
    lib.torus("SackTie", 0.062, 0.015, brass, left, G(0.48, 0.782, 0.16))
    hoard = lib.empty("Hoard", left, G(0.48, 0.60, 0.32))
    for index in range(5):
        x = (index - 2) * 0.045
        rise = 0.085 - abs(index - 2) * 0.016
        gtube("Shard%d" % index, [(0.48 + x * 0.6, 0.555, 0.325), (0.48 + x, 0.60, 0.345), (0.48 + x * 1.5, 0.60 + rise, 0.345)], [0.010, 0.023, 0.002], glow, hoard, 6)
    arm("Right", right, (-0.27, 1.48, 0.0), (-0.39, 1.20, 0.08), (-0.42, 0.97, 0.26), [0.090, 0.066, 0.058], coat, coat)
    for side, pivot, at in ((1, left, (0.445, 0.945, 0.12)), (-1, right, (-0.415, 1.00, 0.235))):
        lib.torus("Cuff%d" % side, 0.072, 0.017, patch, pivot, G(*at), GR(0.6, 0, side * 0.2))
    hand("RightHand", (-0.42, 0.93, 0.31), skin, right)
    gtube("Snuffer", [(-0.46, 0.60, 0.24), (-0.42, 0.93, 0.345), (-0.32, 1.74, 0.42)], [0.015, 0.018, 0.014], brass, right, 12)
    gtube("SnufferArm", [(-0.32, 1.73, 0.42), (-0.31, 1.84, 0.43), (-0.25, 1.89, 0.46), (-0.18, 1.86, 0.48)], [0.014, 0.013, 0.012, 0.010], brass, right, 10)
    bell("SnufferCup", 0.062, 0.12, brass, right, (-0.17, 1.735, 0.485))
    lib.empty("Grab", right, G(-0.32, 1.78, 0.42))
    finish(root, os.path.join(out_dir, "pilferer.glb"))
    return root


def brute(out_dir):
    hide = lib.material("Skin", "#a07a62", 0.75)
    hide_dark = lib.material("Cloth", "#574a52", 0.95)
    apron = lib.material("Leather", "#5f4434", 0.88)
    dark = lib.material("DarkLeather", "#1e1a22", 0.92)
    iron = lib.material("Iron", "#676970", 0.48, 0.8)
    bronze = lib.material("Bronze", "#b58c54", 0.42, 0.75)
    rope = lib.material("GoldSilk", "#b89a6c", 0.9)
    eye = ember_mat()
    root, body, head, left, right = rig("ClapperBrute", (0, 1.84, 0.04), (0.62, 1.66, 0.0))
    boots(body, dark, iron, 0.29, 1.4)
    thick_legs(body, hide_dark, 0.29, 0.94, 0.235, 0.17)
    trunk = squash(glathe("Trunk", [(0.40, 0.80), (0.50, 1.00), (0.53, 1.20), (0.60, 1.48), (0.58, 1.70), (0.38, 1.88), (0.18, 1.95)], hide, body, segments=36), 0.76)
    lib.subdivide(trunk, 1)
    for side in (-1, 1):
        gtube("ApronStrap%d" % side, [(side * 0.22, 1.52, 0.475), (side * 0.27, 1.72, 0.42), (side * 0.28, 1.88, 0.16), (side * 0.24, 1.86, -0.20)], [0.030] * 4, dark, body, 8)
    lib.plate("ApronTop", [(-0.25, 0.0), (0.25, 0.0), (0.38, -0.48), (-0.38, -0.48)], 0.045, apron, body, G(0, 1.55, 0.475), GR(0.04, 0, 0), bevel=0.016)
    lib.plate("ApronSkirt", [(-0.38, 0.0), (0.38, 0.0), (0.42, -0.50), (0.22, -0.60), (0.04, -0.54), (-0.16, -0.62), (-0.40, -0.52)], 0.045, apron, body, G(0, 1.08, 0.462), GR(-0.03, 0, 0), bevel=0.016)
    for index in range(4):
        gtube("Stitch%d" % index, [(0.06 + index * 0.045, 1.36 - index * 0.055, 0.505), (0.10 + index * 0.045, 1.40 - index * 0.055, 0.505)], [0.008, 0.008], rope, body, 6)
    for index in range(3):
        lib.torus("RopeBelt%d" % index, 0.522, 0.026, rope, body, G(0, 1.02 + index * 0.046, 0), GR(0.02 * (index - 1), 0, 0.03), segments=48).scale = (1, 0.80, 1)
    gtube("RopeEnd", [(-0.30, 1.04, 0.40), (-0.33, 0.82, 0.45), (-0.30, 0.64, 0.46)], [0.026, 0.026, 0.038], rope, body, 8)
    # A cracked church bell jammed down over its head.
    dome = glathe("BellHelm", [(0.325, 1.85), (0.305, 1.91), (0.255, 2.04), (0.235, 2.20), (0.19, 2.32), (0.09, 2.385), (0.001, 2.395)], bronze, head, (0, 0, 0.04), segments=40, closed_bottom=False)
    lib.solidify(dome, 0.035)
    lib.subdivide(dome, 1)
    for radius, y in ((0.322, 1.865), (0.250, 2.085), (0.228, 2.225)):
        lib.torus("HelmRing%.2f" % y, radius, 0.018, bronze, head, G(0, y, 0.04), segments=44)
    lib.box("SlotFrame", (0.34, 0.10, 0.105), iron, head, G(0, 2.005, 0.275), bevel=0.028)
    lib.box("Slot", (0.28, 0.06, 0.055), dark, head, G(0, 2.005, 0.308), bevel=0.016)
    for side in (-1, 1):
        lib.sphere("Eye%d" % side, 0.026, eye, head, G(side * 0.068, 2.005, 0.336), scale=(1.4, 0.6, 0.8))
    gtube("HelmCrack", [(0.10, 2.34, 0.16), (0.14, 2.24, 0.225), (0.10, 2.17, 0.265), (0.15, 2.09, 0.265)], [0.005, 0.012, 0.010, 0.003], dark, head, 6)
    facing_ring("HelmLoop", 0.070, 0.022, iron, head, (0, 2.45, 0.04))
    lib.sphere("Chin", 0.15, hide, head, G(0, 1.86, 0.10), scale=(1.1, 0.9, 0.8))
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.80, 1.26, 0.12), (side * 0.82, 0.96, 0.29)
        lib.sphere(tag + "Shoulder", 0.225, hide, pivot, G(side * 0.62, 1.66, 0), scale=(1, 1, 1))
        arm(tag, pivot, (side * 0.64, 1.64, 0), elbow, wrist, [0.195, 0.155, 0.125], hide, hide)
        for index in range(6):
            t = 0.20 + index * 0.13
            at = Vector(elbow).lerp(Vector(wrist), t)
            lib.torus("%sWrap%d" % (tag, index), 0.158 - index * 0.004, 0.021, rope, pivot, G(*at), GR(0.5 + 0.08 * (index % 2), 0, 0.06))
        lib.sphere(tag + "Fist", 0.155, hide, pivot, G(side * 0.82, 0.83, 0.36), scale=(0.95, 1.0, 1.05))
        for finger in range(4):
            y = 0.905 - finger * 0.053
            gtube("%sFinger%d" % (tag, finger), [(side * 0.90, y, 0.40), (side * 0.84, y, 0.515), (side * 0.74, y, 0.475)], [0.036, 0.040, 0.030], hide, pivot, 8)
    lib.solidify(glathe("Pauldron", [(0.285, 1.66), (0.25, 1.80), (0.12, 1.91), (0.001, 1.935)], iron, right, (-0.64, 0, 0), segments=32, closed_bottom=False), 0.03)
    for index in range(6):
        facing_ring("Link%d" % index, 0.050, 0.0165, iron, right, (-0.82, 0.70 - index * 0.074, 0.40 + index * 0.012), 0.1 if index % 2 else 1.4)
    glathe("Clapper", [(0.001, 0.02), (0.11, 0.045), (0.165, 0.12), (0.15, 0.20), (0.075, 0.275), (0.045, 0.33)], iron, right, (-0.82, 0, 0.47), segments=26)
    lib.torus("ClapperBand", 0.166, 0.018, bronze, right, G(-0.82, 0.13, 0.47))
    finish(root, os.path.join(out_dir, "brute.glb"))
    return root


def lurker(out_dir):
    kelp = lib.material("Kelp", "#5a8c4c", 0.85)
    kelp_dark = lib.material("Teal", "#2f5547", 0.9)
    flesh = lib.material("Midnight", "#24413c", 0.9)
    bone = lib.material("Parchment", "#ddd4ba", 0.75)
    dark = lib.material("DarkLeather", "#0c1512", 0.95)
    glow = lib.material("SeaGlow", "#c6fff2", 0.2, 0.0, "#4fe0c6", 5.0)
    root, body, head, left, right = rig("KelpLurker", (0, 1.96, 0.06), (0.34, 1.82, 0.0))
    for side in (-1, 1):
        step = side * 0.09
        gtube("Leg%d" % side, [(side * 0.13, 0.98, 0), (side * 0.20, 0.54, 0.10 + step), (side * 0.17, 0.10, step)], [0.12, 0.082, 0.060], flesh, body)
        for toe in range(3):
            gtube("Toe%d_%d" % (side, toe), [(side * 0.17, 0.08, 0.01 + step), (side * 0.17 + (toe - 1) * 0.07, 0.05, 0.13 + step), (side * 0.17 + (toe - 1) * 0.10, 0.008, 0.23 + step)], [0.045, 0.030, 0.004], flesh, body, 8)
    trunk = squash(glathe("Trunk", [(0.19, 0.90), (0.20, 1.08), (0.255, 1.36), (0.32, 1.64), (0.28, 1.83), (0.12, 1.96)], flesh, body, segments=28), 0.78)
    lib.subdivide(trunk, 1)
    for side in (-1, 1):
        for index in range(4):
            y = 1.62 - index * 0.105
            gtube("Rib%d_%d" % (side, index), [(side * 0.27, y + 0.05, 0.08), (side * 0.21, y + 0.01, 0.215), (side * 0.06, y - 0.03, 0.262 - index * 0.012)], [0.018, 0.022, 0.012], bone, body, 8)
    lamp = lib.empty("Lamp", body, G(0.0, 1.30, 0.26))
    lib.sphere("LampGlow", 0.082, glow, lamp, G(0, 1.28, 0.255), scale=(0.95, 0.75, 1.15))
    for index in range(3):
        gtube("LampVine%d" % index, [(0.10 * (index - 1), 1.38, 0.25), (0.075 * (index - 1), 1.28, 0.335 - 0.02 * abs(index - 1)), (0.04 * (index - 1), 1.17, 0.265)], [0.012, 0.012, 0.010], kelp, body, 6)
    # Two layers of hanging fronds, longer at the back.
    for layer, (count, radius, low) in enumerate(((17, 0.36, 0.92), (13, 0.31, 0.52))):
        for index in range(count):
            angle = index * TAU / count + layer * 0.2
            s, c = math.sin(angle), math.cos(angle)
            if c > 0.72 and layer == 0:
                continue
            drop = low - 0.14 * (c < 0) + 0.06 * ((index * 7) % 4)
            wave = 0.035 * math.sin(index * 2.1)
            gtube("Frond%d_%d" % (layer, index), [(s * radius * 0.75, 1.88 - layer * 0.5, c * radius * 0.6), (s * radius * 1.08, 1.60 - layer * 0.45, c * radius * 0.86), (s * radius * 1.16 + wave, (1.6 + drop) * 0.5 - layer * 0.2, c * radius * 0.94), (s * radius * 1.10 - wave, drop - 0.25 * (layer == 0), c * radius * 0.92)],
                  [0.030, 0.052, 0.044, 0.004], kelp if (index + layer) % 3 else kelp_dark, body, 8)
            if index % 4 == 0:
                lib.sphere("Bulb%d_%d" % (layer, index), 0.036, kelp, body, G(s * radius * 1.22, 1.45 - layer * 0.40, c * radius * 0.98))
    # A fish-skull face with hanging jaw.
    skull = squash(glathe("Skull", [(0.09, 1.99), (0.145, 2.08), (0.165, 2.20), (0.135, 2.31), (0.06, 2.37), (0.001, 2.38)], bone, head, (0, 0, 0.09), segments=26), 1.15)
    lib.subdivide(skull, 1)
    gtube("Snout", [(0, 2.14, 0.20), (0, 2.09, 0.34), (0, 2.055, 0.42)], [0.095, 0.066, 0.030], bone, head, 16)
    gtube("Jaw", [(0, 2.02, 0.13), (0, 1.945, 0.27), (0, 1.94, 0.37)], [0.070, 0.046, 0.016], bone, head, 12)
    for side in (-1, 1):
        lib.sphere("Socket%d" % side, 0.048, dark, head, G(side * 0.096, 2.195, 0.215), scale=(0.75, 0.9, 1.0))
        lib.sphere("Eye%d" % side, 0.032, glow, head, G(side * 0.108, 2.195, 0.236), scale=(0.7, 0.8, 1.0))
        for index in range(5):
            z = 0.235 + index * 0.038
            x = side * (0.062 - index * 0.009)
            gtube("Tooth%d_%d" % (side, index), [(x, 2.055 - index * 0.006, z), (x, 2.005 - index * 0.004, z + 0.006)], [0.010, 0.001], bone, head, 5)
        gtube("Fin%d" % side, [(side * 0.13, 2.22, 0.06), (side * 0.25, 2.32, -0.02), (side * 0.30, 2.44, -0.10)], [0.040, 0.034, 0.003], kelp, head, 8)
    for index in range(7):
        x = (index - 3) * 0.05
        gtube("Hair%d" % index, [(x, 2.35, 0.05), (x * 1.8, 2.32, -0.12), (x * 2.2, 2.02, -0.20), (x * 2.3, 1.75 - 0.04 * (index % 3), -0.23)], [0.030, 0.042, 0.040, 0.004], kelp if index % 2 else kelp_dark, head, 8)
    arm("Left", left, (0.33, 1.82, 0.0), (0.49, 1.42, 0.08), (0.49, 1.08, 0.20), [0.098, 0.070, 0.055], flesh, flesh)
    for finger in range(4):
        x = 0.49 + (finger - 1.5) * 0.034
        gtube("Finger%d" % finger, [(x, 1.08, 0.20), (x + (finger - 1.5) * 0.020, 0.94, 0.27), (x + (finger - 1.5) * 0.016, 0.79, 0.28)], [0.026, 0.021, 0.003], flesh, left, 8)
    arm("Right", right, (-0.33, 1.82, 0.0), (-0.48, 1.45, 0.10), (-0.52, 1.14, 0.28), [0.098, 0.070, 0.060], flesh, flesh)
    for side, pivot in ((1, left), (-1, right)):
        for index in range(4):
            x = side * (0.40 + index * 0.035)
            gtube("ArmFrond%d_%d" % (side, index), [(x, 1.66 - index * 0.10, 0.04 + index * 0.015), (x + side * 0.05, 1.48 - index * 0.11, 0.04), (x + side * 0.03, 1.28 - index * 0.12, 0.05)], [0.030, 0.036, 0.003], kelp, pivot, 8)
    hand("HookHand", (-0.52, 1.11, 0.31), flesh, right)
    gtube("Hook", [(-0.52, 1.26, 0.30), (-0.52, 1.08, 0.355), (-0.53, 0.76, 0.38), (-0.50, 0.56, 0.48), (-0.45, 0.54, 0.64), (-0.43, 0.66, 0.72)], [0.028, 0.040, 0.038, 0.034, 0.024, 0.003], bone, right, 12)
    finish(root, os.path.join(out_dir, "lurker.glb"))
    return root


BUILDERS = {
    "colossus": colossus, "hulk": hulk,
    "hound0": lambda out: hound(out, 0), "hound1": lambda out: hound(out, 1), "hound2": lambda out: hound(out, 2),
    "sapper": sapper, "tender": tender, "lantern": lantern, "bearer": bearer,
    "pilferer": pilferer, "brute": brute, "lurker": lurker,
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
            preview(root, os.path.join(preview_dir, name + ".png"), 2.5)


if __name__ == "__main__":
    main()
