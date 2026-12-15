"""Build the Glasswright, Mothbinder and Starreader.

Usage:
  blender -b --factory-startup -P art/blender/heroes.py -- <godot models dir> [preview dir] [name]

They share the Bellkeeper's rig contract: a Body node holding LeftArm,
RightArm and Head pivots. The Glasswright adds a Crucible, the Mothbinder a
Mantle and the Starreader an Astrolabe, because the combat stage lights or
moves those parts.
"""
import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import lib  # noqa: E402
from characters import G, GR, finish, glathe, gtube, preview  # noqa: E402

TAU = math.tau
FACING = (math.pi / 2, 0, 0)  # Turns a ring to face the camera.


def squash(obj, depth, width=1.0):
    obj.scale = (width, depth, 1.0)
    return obj


def shell(name, profile, mat, body, depth, thickness=0.024, smooth=1, **kw):
    """An open, thick cloth or plate surface."""
    obj = squash(glathe(name, profile, mat, body, closed_top=False, closed_bottom=False, **kw), depth)
    lib.solidify(obj, thickness)
    if smooth:
        lib.subdivide(obj, smooth)
    return obj


def facing_ring(name, radius, thickness, mat, parent, at, turn=0.0):
    ring = lib.torus(name, radius, thickness, mat, None, G(*at), FACING, segments=40)
    ring.rotation_euler = (math.pi / 2, 0, turn)
    bpy.context.view_layer.update()
    world = ring.matrix_world.copy()
    ring.parent = parent
    ring.matrix_world = world
    return ring


def boots(body, mat, cuff, sole, spread=0.2, tall=0.34):
    for side in (-1, 1):
        step = 0.14 if side == -1 else -0.10
        x = side * spread * 1.08
        boot = glathe("Boot%d" % side, [(0.125, 0.0), (0.132, 0.05), (0.118, 0.15), (0.10, tall * 0.8), (0.112, tall)],
                      mat, body, (x, 0.0, step + 0.02), segments=20)
        boot.scale = (1.0, 1.4, 1.0)
        lib.subdivide(boot, 1)
        lib.box("Sole%d" % side, (0.25, 0.40, 0.045), sole, body, G(x, 0.025, step + 0.04), bevel=0.02)
        lib.torus("BootCuff%d" % side, 0.112, 0.02, cuff, body, G(x, tall, step + 0.02))


def hand(name, at, mat, parent, curl=1.0):
    """A closed hand: a palm, four curled fingers and a thumb."""
    x, y, z = at
    lib.sphere(name, 0.062, mat, parent, G(x, y, z), scale=(0.95, 1.0, 1.1))
    for index in range(4):
        height = y + 0.042 - index * 0.028
        gtube("%sFinger%d" % (name, index), [(x - 0.035 * curl, height, z + 0.035), (x, height, z + 0.076),
                                             (x + 0.04 * curl, height, z + 0.055)], [0.017, 0.018, 0.014], mat, parent, 8)
    gtube(name + "Thumb", [(x - 0.03 * curl, y + 0.05, z), (x + 0.02 * curl, y + 0.072, z + 0.05)], [0.02, 0.015], mat, parent, 8)


def bands(name, grip, axis, spots, radius, mat, parent, half=0.024):
    for t in spots:
        a = grip + axis * t
        gtube("%s%.2f" % (name, t), [tuple(a - axis * half), tuple(a + axis * half)], [radius, radius], mat, parent, 16)


def flip(points, side):
    return points if side == 1 else [(-x, y) for x, y in reversed(points)]


# ---------------------------------------------------------------------------

def glasswright(out_dir):
    ivory = lib.material("Ceramic", "#e6dac2", 0.42)
    ivory_dark = lib.material("CeramicDark", "#a99c86", 0.6)
    wine = lib.material("Wine", "#7a2c44", 0.86)
    wine_dark = lib.material("WineDark", "#3c1c2c", 0.92)
    leather = lib.material("Leather", "#4a3029", 0.8)
    dark = lib.material("DarkLeather", "#231d22", 0.85)
    silver = lib.material("Steel", "#8fa3a8", 0.32, 0.9)
    iron = lib.material("Iron", "#3a424c", 0.5, 0.8)
    brass = lib.material("Brass", "#d9b46e", 0.34, 0.92)
    visor = lib.material("GlassGlow", "#7df0ea", 0.15, 0.0, "#4fe0dc", 5.0)
    glass = lib.material("Glass", "#62c7cc", 0.1, 0.1, "#1c6f78", 1.2)
    molten = lib.material("Molten", "#ffb06a", 0.3, 0.0, "#ff7a2c", 6.0)

    root = lib.empty("Glasswright")
    body = lib.empty("Body", root)
    boots(body, dark, ivory_dark, iron, 0.21, 0.32)
    for side in (-1, 1):
        step = 0.14 if side == -1 else -0.10
        x = side * 0.21
        gtube("Leg%d" % side, [(side * 0.14, 1.0, 0.0), (x, 0.60, step * 0.6 + 0.03), (x * 1.08, 0.26, step)],
              [0.155, 0.12, 0.10], wine_dark, body)
        lib.plate("Greave%d" % side, [(-0.08, 0.15), (0.08, 0.15), (0.095, 0.02), (0.05, -0.16), (-0.05, -0.16), (-0.095, 0.02)],
                  0.05, ivory, body, G(x * 1.06, 0.40, step * 0.9 + 0.115), GR(-0.06, 0, 0), bevel=0.02)
        lib.sphere("Knee%d" % side, 0.088, ivory, body, G(x, 0.61, step * 0.6 + 0.10), scale=(1, 0.62, 0.95))
        lib.torus("KneeBand%d" % side, 0.118, 0.014, brass, body, G(x, 0.61, step * 0.6 + 0.03))

    torso = squash(glathe("Undercoat", [(0.23, 0.86), (0.28, 0.98), (0.285, 1.12), (0.34, 1.36), (0.35, 1.52),
                                        (0.29, 1.68), (0.17, 1.79)], wine_dark, body, segments=28), 0.76)
    lib.subdivide(torso, 1)
    # Overlapping fired-clay plates ride on the chest.
    shell("Cuirass", [(0.305, 1.20), (0.365, 1.36), (0.375, 1.52), (0.31, 1.67), (0.22, 1.745)], ivory, body, 0.80, 0.035,
          segments=36, arc=TAU * 0.62)
    for index, (height, radius) in enumerate([(1.20, 0.305), (1.11, 0.298), (1.02, 0.292)]):
        band = shell("Fauld%d" % index, [(radius + 0.022, height - 0.105), (radius + 0.008, height)],
                     ivory if index % 2 == 0 else ivory_dark, body, 0.80, 0.022, 0, segments=32)
        lib.add_bevel(band, 0.006, 2)
    # Cracks mended with glowing glass.
    gtube("Mend", [(-0.20, 1.64, 0.235), (-0.10, 1.54, 0.297), (-0.13, 1.45, 0.307), (-0.02, 1.36, 0.315), (-0.06, 1.27, 0.288)],
          [0.006, 0.011, 0.010, 0.011, 0.006], visor, body, 6)
    gtube("MendBranch", [(-0.13, 1.45, 0.307), (-0.23, 1.40, 0.262)], [0.009, 0.004], visor, body, 6)
    # A heavy split apron with a scorched hem.
    for side, width, low in ((-1, 0.205, 0.40), (1, 0.165, 0.52)):
        drop = 0.98 - low
        lift = 0.018 if side == 1 else 0.0
        outline = [(-width, 0.0), (width, 0.0), (width * 1.16, -drop * 0.6), (width * 0.92, -drop),
                   (width * 0.1, -drop - 0.05), (-width * 1.06, -drop + 0.03)]
        lib.plate("Apron%d" % side, outline, 0.03, wine, body, G(side * 0.10, 0.97, 0.262 + lift),
                  GR(-0.10, side * 0.16, side * 0.03), bevel=0.012)
        lib.plate("ApronHem%d" % side, [(-width, 0.02), (width, 0.0), (width * 0.94, -0.06), (-width * 0.98, -0.05)], 0.036,
                  leather, body, G(side * 0.10, low + 0.10, 0.345 + lift), GR(-0.10, side * 0.16, side * 0.03), bevel=0.01)
    shell("CoatTail", [(0.29, 1.0), (0.36, 0.74), (0.41, 0.46)], wine, body, 0.8, 0.025, segments=36, arc=TAU * 0.52,
          rotation=(0, math.pi, 0), wobble=lambda a, h: math.sin(a * 10) * 0.028 * (1.05 - h))
    shell("Belt", [(0.318, 0.93), (0.322, 1.0)], leather, body, 0.82, 0.03, 0, segments=32)
    lib.box("Buckle", (0.14, 0.045, 0.11), silver, body, G(0.0, 0.965, 0.285), bevel=0.018)
    for index, x in enumerate((-0.23, -0.175, -0.12)):
        z = 0.272 + index * 0.008
        gtube("Tool%d" % index, [(x, 1.02, z), (x - 0.012, 0.80, z + 0.023)], [0.011, 0.015], brass if index == 1 else silver, body, 8)

    # Shoulder plates like stacked kiln tiles.
    for side in (-1, 1):
        for layer in range(3):
            at = G(side * (0.37 + layer * 0.042), 1.665 - layer * 0.075, 0.0)
            turn = GR(0, 0, -side * (0.30 + layer * 0.2))
            lib.sphere("Pauldron%d_%d" % (side, layer), 0.185 - layer * 0.018, ivory if layer != 1 else ivory_dark, body,
                       at, turn, scale=(1.12, 1.05, 0.52))
            rim = lib.torus("PauldronRim%d_%d" % (side, layer), 0.180 - layer * 0.017, 0.011, brass, body, at, turn)
            rim.scale = (1.12, 1.05, 1.0)
    shell("KilnCollar", [(0.20, 1.70), (0.275, 1.79), (0.262, 1.90), (0.235, 1.93)], ivory, body, 0.9, 0.03, segments=32,
          arc=TAU * 0.80, rotation=(0, math.pi, 0))

    crucible = lib.empty("Crucible", body, G(0.39, 0.98, 0.12))
    pot = glathe("CruciblePot", [(0.055, 0.80), (0.105, 0.84), (0.118, 0.94), (0.098, 1.02), (0.112, 1.05)], iron, crucible,
                 (0.39, 0.0, 0.12), segments=24, closed_top=False)
    lib.subdivide(pot, 1)
    lib.sphere("CrucibleGlass", 0.094, molten, crucible, G(0.39, 1.018, 0.12), scale=(1, 1, 0.4))
    lib.torus("CrucibleBand", 0.118, 0.013, brass, crucible, G(0.39, 0.94, 0.12))
    # Rods of raw glass carried across the back.
    for index, lean in enumerate((-0.30, -0.17, -0.04)):
        gtube("Rod%d" % index, [(0.17 + lean * 0.2, 1.08, -0.31), (lean - 0.02, 2.10 + index * 0.07, -0.35)], [0.019, 0.013], glass, body, 8)
    lib.box("RodStrap", (0.30, 0.06, 0.06), leather, body, G(0.0, 1.50, -0.31), GR(0, 0, -0.3), bevel=0.02)

    head = lib.empty("Head", body, G(0.0, 1.93, 0.01))
    gtube("Neck", [(0, 1.74, 0), (0, 1.98, 0.01)], [0.10, 0.095], dark, head)
    helm = squash(glathe("Helm", [(0.135, 1.90), (0.178, 1.97), (0.196, 2.10), (0.185, 2.22), (0.135, 2.315), (0.06, 2.36), (0.001, 2.372)],
                         ivory, head, segments=32), 1.06)
    lib.subdivide(helm, 1)
    lib.plate("FacePlate", [(-0.125, 0.06), (0.125, 0.06), (0.135, -0.03), (0.075, -0.155), (0.0, -0.185), (-0.075, -0.155), (-0.135, -0.03)],
              0.05, ivory_dark, head, G(0, 2.06, 0.182), GR(0.07, 0, 0), bevel=0.02)
    for index in range(3):
        lib.box("Vent%d" % index, (0.085 - index * 0.018, 0.02, 0.011), dark, head, G(0, 1.985 - index * 0.028, 0.213), bevel=0.003)
    lib.box("VisorFrame", (0.335, 0.10, 0.09), silver, head, G(0, 2.135, 0.168), bevel=0.03)
    lib.box("Visor", (0.285, 0.052, 0.045), visor, head, G(0, 2.137, 0.203), bevel=0.02)
    lib.plate("Crest", [(-0.18, -0.02), (-0.08, 0.035), (0.08, 0.035), (0.19, -0.03), (0.15, 0.10), (0.02, 0.165), (-0.13, 0.10)], 0.035,
              brass, head, G(0, 2.325, 0.0), GR(0, math.pi / 2, 0), bevel=0.012)
    for side in (-1, 1):
        gtube("HelmHinge%d" % side, [(side * 0.175, 2.135, 0.06), (side * 0.215, 2.135, 0.06)], [0.042, 0.036], brass, head, 14)
        gtube("HelmHorn%d" % side, [(side * 0.15, 2.25, -0.03), (side * 0.235, 2.33, -0.06), (side * 0.245, 2.45, -0.085)],
              [0.032, 0.024, 0.006], glass, head, 10)

    left = lib.empty("LeftArm", body, G(0.36, 1.60, -0.015))
    right = lib.empty("RightArm", body, G(-0.36, 1.61, 0.02))
    for tag, arm, shoulder, elbow, wrist in (
            ("Left", left, (0.36, 1.60, -0.015), (0.455, 1.32, 0.03), (0.50, 1.18, 0.22)),
            ("Right", right, (-0.36, 1.61, 0.02), (-0.49, 1.34, 0.07), (-0.54, 1.16, 0.25))):
        gtube(tag + "Upper", [shoulder, elbow], [0.115, 0.095], wine, arm)
        gtube(tag + "Fore", [elbow, wrist], [0.09, 0.075], wine_dark, arm)
        lib.sphere(tag + "Elbow", 0.085, ivory, arm, G(elbow[0] * 1.02, elbow[1] - 0.02, elbow[2] - 0.03), scale=(1, 1, 0.9))
        for t, r in ((0.35, 0.102), (0.70, 0.09)):
            a = Vector(elbow).lerp(Vector(wrist), t)
            lib.torus("%sPlate%.2f" % (tag, t), r, 0.028, ivory, arm, G(*a), GR(math.pi / 2 - 0.6, 0, 0))
    hand("LeftHand", (0.51, 1.16, 0.28), dark, left, -1.0)
    # A disc of thick glass serves as a shield.
    glathe("GlassShield", [(0.001, -0.02), (0.225, -0.018), (0.25, 0.0), (0.225, 0.02), (0.12, 0.045), (0.001, 0.05)], glass, left,
           (0.55, 1.19, 0.37), (math.pi / 2, 0.35, 0), segments=40)
    facing_ring("ShieldFrame", 0.25, 0.024, silver, left, (0.55, 1.19, 0.37), 0.35)
    facing_ring("ShieldInner", 0.12, 0.010, brass, left, (0.56, 1.19, 0.42), 0.35)
    for index in range(4):
        angle = index * math.pi / 2 + 0.4
        lib.sphere("ShieldStud%d" % index, 0.03, brass, left,
                   G(0.55 + math.cos(angle) * 0.235, 1.19 + math.sin(angle) * 0.25, 0.385 - math.cos(angle) * 0.085))

    hand("RightHand", (-0.545, 1.14, 0.29), dark, right)
    grip = Vector((-0.545, 1.14, 0.325))
    axis = Vector((-0.36, 0.92, 0.10)).normalized()
    # A blowpipe with a blade of cooling glass at its end.
    gtube("Pipe", [tuple(grip - axis * 0.44), tuple(grip + axis * 0.74)], [0.022, 0.026], iron, right, 12)
    bands("PipeBand", grip, axis, (-0.40, -0.12, 0.14, 0.66), 0.036, brass, right)
    gather = grip + axis * 0.78
    gtube("Gather", [tuple(gather - axis * 0.05), tuple(gather + axis * 0.04), tuple(gather + axis * 0.16), tuple(gather + axis * 0.27)],
          [0.035, 0.092, 0.078, 0.04], molten, right, 20)
    gtube("Blade", [tuple(gather + axis * 0.20), tuple(gather + axis * 0.33 + Vector((0.03, 0, 0.02))),
                    tuple(gather + axis * 0.50 + Vector((0.10, 0, 0.02)))], [0.066, 0.045, 0.004], glass, right, 10)
    finish(root, os.path.join(out_dir, "glasswright.glb"))
    return root


# ---------------------------------------------------------------------------

def mothbinder(out_dir):
    plum = lib.material("Plum", "#5d3160", 0.9)
    plum_dark = lib.material("PlumDark", "#2f1b34", 0.94)
    gold = lib.material("GoldSilk", "#cf9a52", 0.62)
    gold_light = lib.material("GoldSilkLight", "#f0cf93", 0.6)
    fur = lib.material("Fur", "#e4d6bf", 1.0)
    silver = lib.material("Steel", "#aeb4b6", 0.35, 0.85)
    silver_dark = lib.material("SilverDark", "#4b4a55", 0.5, 0.7)
    dark = lib.material("DarkLeather", "#1c141f", 0.9)
    eye = lib.material("MothGlow", "#ffe6a8", 0.2, 0.0, "#ffc35c", 5.0)
    thread = lib.material("SilkGlow", "#ffe2a4", 0.4, 0.0, "#f2b45a", 2.6)

    root = lib.empty("Mothbinder")
    body = lib.empty("Body", root)
    boots(body, dark, gold, plum_dark, 0.15, 0.30)
    for side in (-1, 1):
        step = 0.14 if side == -1 else -0.10
        gtube("Leg%d" % side, [(side * 0.11, 0.95, 0.0), (side * 0.16, 0.28, step)], [0.12, 0.08], plum_dark, body)
    shell("Robe", [(0.39, 0.30), (0.33, 0.58), (0.25, 0.86), (0.19, 1.00)], plum, body, 0.82, segments=48, arc=TAU * 0.88,
          rotation=(0, math.pi, 0), wobble=lambda a, h: math.sin(a * 13) * 0.032 * (1.02 - h))
    torso = squash(glathe("Bodice", [(0.18, 0.90), (0.185, 1.02), (0.225, 1.22), (0.285, 1.44), (0.275, 1.58), (0.19, 1.70), (0.10, 1.80)],
                          plum_dark, body, segments=28), 0.76)
    lib.subdivide(torso, 1)
    # Silk wrapping crosses the body like a cocoon.
    for index in range(6):
        wrap = lib.torus("Wrap%d" % index, 0.197 + index * 0.0175, 0.024, gold if index % 2 else gold_light, body,
                         G(0, 0.98 + index * 0.095, 0.0), GR(0.0, 0, 0.24 if index % 2 else -0.24), segments=40)
        wrap.scale = (1.0, 0.80, 1.0)
    lib.sphere("Brooch", 0.052, eye, body, G(0.0, 1.50, 0.232), scale=(0.8, 0.5, 1.2))
    facing_ring("BroochRim", 0.058, 0.013, silver, body, (0.0, 1.50, 0.232))
    for side in (-1, 1):
        lib.plate("Sash%d" % side, [(-0.055, 0.0), (0.055, 0.0), (0.085, -0.50), (0.0, -0.60), (-0.075, -0.48)], 0.02,
                  gold if side == 1 else gold_light, body, G(side * 0.075, 0.95, 0.262 + (0.015 if side == 1 else 0.0)),
                  GR(-0.16, 0, side * 0.08), bevel=0.008)

    mantle = lib.empty("Mantle", body, G(0, 1.66, -0.06))
    # Two pairs of wings form the mantle, each built from three bands of silk.
    upper = [(0.02, 0.10), (0.07, -0.30), (0.26, -0.46), (0.50, -0.40), (0.70, -0.20), (0.80, 0.02), (0.74, 0.20), (0.50, 0.31), (0.22, 0.27)]
    lower = [(0.03, 0.05), (0.03, -0.22), (0.12, -0.52), (0.24, -0.78), (0.32, -0.98), (0.46, -0.74), (0.56, -0.44), (0.50, -0.16), (0.28, 0.02)]

    def shrink(points, amount, cx, cy):
        return [((x - cx) * amount + cx, (y - cy) * amount + cy) for x, y in points]

    for side in (-1, 1):
        turn = GR(0.05, -side * 0.42, 0)
        for tag, amount, mat, lift in (("Wing", 1.0, gold, 0.0), ("Band", 0.80, plum, 0.012), ("Core", 0.58, gold_light, 0.024)):
            lib.plate("Upper%s%d" % (tag, side), flip(shrink(upper, amount, 0.40, -0.05), side), 0.022, mat, mantle,
                      G(0, 1.64, -0.20 + lift), turn, bevel=0.006)
        turn = GR(0.12, -side * 0.30, 0)
        for tag, amount, mat, lift in (("Wing", 1.0, plum, 0.0), ("Band", 0.76, gold, 0.013)):
            lib.plate("Lower%s%d" % (tag, side), flip(shrink(lower, amount, 0.32, -0.42), side), 0.022, mat, mantle,
                      G(0, 1.30, -0.235 + lift), turn, bevel=0.006)
        for radius, mat, lift in ((0.120, dark, 0.0), (0.082, eye, 0.016), (0.042, dark, 0.030)):
            lib.sphere("Eyespot%d_%.3f" % (side, radius), radius, mat, mantle, G(side * 0.44, 1.60, 0.015 + lift),
                       GR(0, -side * 0.42, 0), scale=(1, 0.22, 1.1))
        for index, (tx, ty) in enumerate([(0.72, 0.16), (0.76, -0.06), (0.60, -0.28), (0.38, -0.40)]):
            gtube("Vein%d_%d" % (side, index), [(side * 0.08, 1.60, -0.175), (side * tx * 0.5, 1.62 + ty * 0.5, -0.03),
                                                (side * tx * 0.90, 1.64 + ty * 0.95, 0.14)], [0.010, 0.008, 0.003], thread, mantle, 6)
    # A thick fur ruff.
    for index in range(26):
        angle = TAU * index / 26
        radius = 0.195 + 0.022 * (index % 2)
        x, z = math.sin(angle) * radius, math.cos(angle) * radius * 0.9
        gtube("Ruff%d" % index, [(x * 0.6, 1.75, z * 0.6), (x, 1.745 + 0.014 * (index % 3), z),
                                 (x * 1.34, 1.655 - 0.02 * (index % 2), z * 1.34)], [0.055, 0.052, 0.006], fur, body, 8)

    head = lib.empty("Head", body, G(0, 1.90, 0.01))
    gtube("Neck", [(0, 1.70, 0), (0, 1.94, 0.01)], [0.085, 0.08], dark, head)
    hood = squash(glathe("Hood", [(0.175, 1.82), (0.205, 1.95), (0.20, 2.12), (0.145, 2.26), (0.06, 2.34), (0.001, 2.36)], plum, head,
                         (0, 0, -0.03), segments=32, arc=TAU * 0.76, rotation=(0, math.pi, 0), closed_bottom=False), 1.05)
    lib.solidify(hood, 0.022)
    lib.subdivide(hood, 1)
    lib.sphere("HeadShade", 0.155, dark, head, G(0, 2.07, 0.0), scale=(1, 0.95, 1.15))
    lib.sphere("Mask", 0.150, silver, head, G(0, 2.065, 0.075), scale=(0.92, 0.68, 1.18), segments=36, rings=20)
    gtube("MaskRidge", [(0, 2.235, 0.10), (0, 2.12, 0.185), (0, 1.94, 0.155)], [0.012, 0.018, 0.008], silver_dark, head, 8)
    for side in (-1, 1):
        turn = GR(0, side * 0.45, side * 0.35)
        lib.sphere("EyeSocket%d" % side, 0.062, dark, head, G(side * 0.067, 2.085, 0.143), turn, scale=(1.05, 0.5, 0.82))
        lib.sphere("Eye%d" % side, 0.047, eye, head, G(side * 0.069, 2.085, 0.158), turn, scale=(1.05, 0.5, 0.76))
        # Feathered antennae.
        stem = [(side * 0.06, 2.22, 0.10), (side * 0.15, 2.38, 0.12), (side * 0.27, 2.50, 0.10), (side * 0.40, 2.545, 0.06)]
        gtube("Antenna%d" % side, stem, [0.015, 0.012, 0.009, 0.004], silver, head, 8)
        for index in range(11):
            t = 0.18 + index * 0.076
            segment = min(2, int(t * 3))
            base = Vector(stem[segment]).lerp(Vector(stem[segment + 1]), t * 3 - segment)
            length = 0.085 * math.sin(math.pi * min(1.0, t + 0.08)) + 0.018
            for way in (-1, 1):
                tip = base + Vector((side * (0.35 - way * 0.30) * length, way * length, -0.01))
                gtube("Barb%d_%d_%d" % (side, index, way), [tuple(base), tuple(tip)], [0.0065, 0.002], gold_light, head, 5)

    left = lib.empty("LeftArm", body, G(0.30, 1.60, -0.01))
    right = lib.empty("RightArm", body, G(-0.30, 1.60, -0.01))
    for side, arm in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = Vector((side * 0.44, 1.32, 0.06)), Vector((side * 0.455, 1.14, 0.27))
        lib.sphere(tag + "Puff", 0.125, gold, arm, G(side * 0.315, 1.585, -0.01), scale=(1, 0.95, 1.0))
        gtube(tag + "Upper", [(side * 0.30, 1.60, -0.01), tuple(elbow)], [0.10, 0.078], plum, arm)
        gtube(tag + "Sleeve", [tuple(elbow), tuple(elbow.lerp(wrist, 0.6)), tuple(wrist)], [0.075, 0.095, 0.135], plum, arm, 20)
        lib.torus(tag + "Cuff", 0.128, 0.017, gold_light, arm, G(*wrist), GR(math.pi / 2 - 0.65, 0, 0))
        hand(tag + "Hand", (side * 0.46, 1.135, 0.345), silver_dark, arm, -side)
    # A loop of glowing silk hangs from the fingers.
    facing_ring("SilkLoop", 0.095, 0.010, thread, left, (0.49, 1.15, 0.44), 0.35)
    gtube("SilkTail", [(0.49, 1.06, 0.43), (0.53, 0.90, 0.42), (0.47, 0.76, 0.45), (0.52, 0.62, 0.42)], [0.008, 0.008, 0.007, 0.003], thread, left, 6)
    # The spindle is a long needle with a full bobbin.
    grip = Vector((-0.465, 1.135, 0.385))
    axis = Vector((-0.30, 0.94, 0.12)).normalized()
    gtube("Spindle", [tuple(grip - axis * 0.50), tuple(grip - axis * 0.2), tuple(grip + axis * 0.75), tuple(grip + axis * 1.16)],
          [0.004, 0.022, 0.020, 0.003], silver, right, 12)
    gtube("Bobbin", [tuple(grip + axis * t) for t in (0.37, 0.43, 0.53, 0.63, 0.69)], [0.040, 0.090, 0.110, 0.090, 0.040], gold_light, right, 24)
    bands("Winding", grip, axis, (0.46, 0.53, 0.60), 0.110, thread, right, 0.008)
    bands("Whorl", grip, axis, (0.35, 0.71), 0.125, silver, right, 0.016)
    finish(root, os.path.join(out_dir, "mothbinder.glb"))
    return root


# ---------------------------------------------------------------------------

def starreader(out_dir):
    ink = lib.material("Ink", "#2b3c68", 0.9)
    indigo = lib.material("Indigo", "#4c5d98", 0.86)
    midnight = lib.material("Midnight", "#161e38", 0.94)
    lining = lib.material("Lining", "#7a4f86", 0.8)
    brass = lib.material("Brass", "#d9b46e", 0.34, 0.92)
    silver = lib.material("Steel", "#c2c8d4", 0.3, 0.88)
    leather = lib.material("Leather", "#4d3a35", 0.8)
    dark = lib.material("DarkLeather", "#161826", 0.9)
    parchment = lib.material("Parchment", "#d8c8a2", 0.95)
    star = lib.material("StarGlow", "#d9ccff", 0.2, 0.0, "#a48cff", 5.5)
    stitch = lib.material("StitchGlow", "#e8d7a6", 0.4, 0.0, "#d9b25c", 2.2)

    root = lib.empty("Starreader")
    body = lib.empty("Body", root)
    boots(body, dark, brass, leather, 0.16, 0.30)
    fold = lambda a, h: math.sin(a * 11) * 0.028 * (1.06 - h)
    shell("RobeSkirt", [(0.385, 0.15), (0.335, 0.46), (0.27, 0.80), (0.21, 1.04)], ink, body, 0.84, segments=52, wobble=fold)
    shell("RobeHem", [(0.388, 0.15), (0.378, 0.21)], brass, body, 0.84, 0.034, 0, segments=52, wobble=fold)
    shell("Overrobe", [(0.43, 0.30), (0.375, 0.52), (0.30, 0.84), (0.235, 1.10)], indigo, body, 0.84, 0.026, segments=48, arc=TAU * 0.70,
          rotation=(0, math.pi, 0), wobble=lambda a, h: math.sin(a * 9) * 0.03 * (1.1 - h))
    torso = squash(glathe("Torso", [(0.225, 0.98), (0.235, 1.10), (0.285, 1.34), (0.315, 1.52), (0.27, 1.67), (0.15, 1.79)], ink, body,
                          segments=28), 0.76)
    lib.subdivide(torso, 1)
    for side in (-1, 1):
        lib.plate("Lapel%d" % side, flip([(-0.02, 0.30), (-0.02, -0.34), (0.05, -0.32), (0.15, 0.05), (0.10, 0.33)], side), 0.03, indigo, body,
                  G(side * 0.075, 1.38, 0.232), GR(0.05, side * 0.30, side * 0.04), bevel=0.012)
        gtube("LapelTrim%d" % side, [(side * 0.055, 1.70, 0.205), (side * 0.062, 1.40, 0.266), (side * 0.075, 1.06, 0.222)], [0.010] * 3, brass, body, 8)
    shell("Belt", [(0.248, 1.02), (0.25, 1.095)], leather, body, 0.84, 0.03, 0, segments=32)
    facing_ring("BuckleRing", 0.062, 0.015, brass, body, (0, 1.057, 0.238))
    lib.sphere("BuckleStar", 0.034, star, body, G(0, 1.057, 0.238), scale=(1, 0.6, 1))
    # A constellation stitched down the front of the robe.
    points = [(-0.17, 0.86, 0.252), (-0.05, 0.76, 0.293), (-0.13, 0.60, 0.318), (0.03, 0.50, 0.338), (0.14, 0.62, 0.308), (0.06, 0.34, 0.352)]
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 4), (3, 5)):
        gtube("Stitch%d%d" % (a, b), [points[a], points[b]], [0.007, 0.007], stitch, body, 6)
    for index, point in enumerate(points):
        lib.sphere("Knot%d" % index, 0.022 + 0.007 * (index % 2), star if index % 2 else stitch, body, G(*point), scale=(1, 0.6, 1))
    # Scroll cases hang on the hip.
    for index, (x, tilt) in enumerate(((0.285, 0.35), (0.335, 0.22))):
        top = Vector((x - tilt * 0.12, 1.12, 0.02 + index * 0.07))
        low = Vector((x + tilt * 0.22, 0.76, 0.05 + index * 0.07))
        gtube("Scroll%d" % index, [tuple(top), tuple(low)], [0.040, 0.040], parchment if index == 0 else leather, body, 16)
        for t in (0.04, 0.96):
            lib.sphere("ScrollCap%d_%.2f" % (index, t), 0.046, brass, body, G(*top.lerp(low, t)), scale=(1, 1, 0.6))
    drape = lambda a, h: math.sin(a * 10) * 0.04 * max(0.0, 1.8 - h)
    shell("Capelet", [(0.465, 1.37), (0.40, 1.55), (0.27, 1.71), (0.15, 1.80)], midnight, body, 0.80, segments=48, wobble=drape)
    shell("CapeletTrim", [(0.470, 1.365), (0.456, 1.405)], brass, body, 0.80, 0.034, 0, segments=48, wobble=drape)
    shell("Collar", [(0.145, 1.76), (0.20, 1.85), (0.235, 1.99)], lining, body, 0.95, 0.022, segments=32, arc=TAU * 0.70, rotation=(0, math.pi, 0))

    head = lib.empty("Head", body, G(0, 1.94, 0))
    gtube("Neck", [(0, 1.74, 0), (0, 1.98, 0.0)], [0.085, 0.08], dark, head)
    lib.sphere("HeadShade", 0.155, dark, head, G(0, 2.10, -0.01), scale=(1, 1, 1.15))
    lib.sphere("FaceMask", 0.150, silver, head, G(0, 2.085, 0.052), scale=(0.95, 0.72, 1.18), segments=36, rings=20)
    lib.box("VisorSlot", (0.245, 0.062, 0.05), dark, head, G(0, 2.12, 0.138), bevel=0.022)
    lib.box("Visor", (0.205, 0.04, 0.026), star, head, G(0, 2.12, 0.157), bevel=0.011)
    gtube("MaskLine", [(0, 2.08, 0.163), (0, 1.97, 0.137)], [0.008, 0.004], brass, head, 6)
    # A broad, pointed astronomer's hat with a star charm.
    brim = squash(glathe("HatBrim", [(0.16, 2.215), (0.26, 2.205), (0.385, 2.165), (0.40, 2.175), (0.26, 2.232), (0.16, 2.25)], ink, head,
                         segments=44, closed_top=False, closed_bottom=False, wobble=lambda a, h: math.sin(a * 2 + 0.6) * 0.018), 0.98)
    lib.subdivide(brim, 1)
    lib.torus("BrimEdge", 0.395, 0.012, brass, head, G(0, 2.170, 0), segments=48)
    crown = glathe("HatCrown", [(0.178, 2.215), (0.17, 2.30), (0.128, 2.44), (0.085, 2.58), (0.045, 2.71), (0.001, 2.80)], ink, head,
                   segments=28, closed_bottom=False)
    for vertex in crown.data.vertices:
        lift = max(0.0, vertex.co.z - 2.40)
        vertex.co.y += lift ** 2 * 1.35
        vertex.co.x += lift ** 2 * 0.50
    lib.subdivide(crown, 1)
    lib.torus("HatBand", 0.180, 0.022, lining, head, G(0, 2.255, 0), segments=36)
    for index in range(5):
        angle = -0.9 + index * 0.45
        lib.sphere("HatStar%d" % index, 0.032 if index == 2 else 0.019, star if index == 2 else brass, head,
                   G(math.sin(angle) * 0.20, 2.258, math.cos(angle) * 0.20))
    gtube("CharmThread", [(0.08, 2.79, -0.215), (0.105, 2.66, -0.25)], [0.005, 0.005], brass, head, 6)
    lib.sphere("Charm", 0.030, star, head, G(0.105, 2.635, -0.25))

    left = lib.empty("LeftArm", body, G(0.33, 1.58, -0.02))
    right = lib.empty("RightArm", body, G(-0.33, 1.58, -0.02))
    for side, arm in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = Vector((side * 0.45, 1.30, 0.05)), Vector((side * 0.455, 1.14, 0.27))
        gtube(tag + "Upper", [(side * 0.33, 1.58, -0.02), tuple(elbow)], [0.105, 0.085], ink, arm)
        gtube(tag + "Sleeve", [tuple(elbow), tuple(elbow.lerp(wrist, 0.55)), tuple(wrist)], [0.085, 0.115, 0.155], indigo, arm, 22)
        lib.torus(tag + "Cuff", 0.150, 0.016, brass, arm, G(*wrist), GR(math.pi / 2 - 0.63, 0, 0))
        hand(tag + "Hand", (side * 0.46, 1.12, 0.35), silver, arm, -side)
    # An open book of charts rests on the left hand.
    for way in (-1, 1):
        lib.box("Cover%d" % way, (0.19, 0.27, 0.018), lining, left, G(0.49 + way * 0.094, 1.225, 0.40), GR(0.35, 0, way * 0.22), bevel=0.007)
        lib.box("Pages%d" % way, (0.17, 0.245, 0.03), parchment, left, G(0.49 + way * 0.088, 1.247, 0.402), GR(0.35, 0, way * 0.22), bevel=0.008)
    lib.sphere("BookStar", 0.032, star, left, G(0.49, 1.38, 0.42))
    for index in range(3):
        angle = index * TAU / 3
        lib.sphere("BookMote%d" % index, 0.013, stitch, left,
                   G(0.49 + math.cos(angle) * 0.085, 1.37 + 0.035 * math.sin(angle * 2), 0.42 + math.sin(angle) * 0.085))
    # A tall staff carries a crescent around a captured star.
    grip = Vector((-0.465, 1.12, 0.39))
    axis = Vector((-0.16, 0.98, 0.03)).normalized()
    gtube("Staff", [tuple(grip - axis * 1.02), tuple(grip + axis * 0.90)], [0.020, 0.024], leather, right, 12)
    bands("StaffBand", grip, axis, (-1.0, -0.14, 0.14, 0.62, 0.88), 0.034, brass, right)
    crest = grip + axis * 1.08
    arc = []
    for index in range(15):
        angle = -math.pi / 2 - 2.35 + 4.7 * index / 14
        arc.append(tuple(crest + Vector((math.cos(angle) * 0.185, math.sin(angle) * 0.185, 0))))
    gtube("Crescent", arc, [0.004 + 0.032 * math.sin(math.pi * index / 14) for index in range(15)], silver, right, 14)
    lib.sphere("StaffStar", 0.072, star, right, G(*crest))
    for index in range(4):
        angle = index * math.pi / 2
        tip = crest + Vector((math.cos(angle) * 0.135, math.sin(angle) * 0.135, 0))
        gtube("StaffRay%d" % index, [tuple(crest), tuple(tip)], [0.034, 0.002], star, right, 8)

    center = (0.44, 2.12, -0.26)
    astrolabe = lib.empty("Astrolabe", body, G(*center))
    gtube("Mount", [(0.20, 1.66, -0.20), (0.36, 1.80, -0.27), (0.44, 1.87, -0.26)], [0.032, 0.026, 0.022], brass, body, 10)
    for index, (radius, turn) in enumerate(((0.235, (0.0, 0.0, 0.0)), (0.205, (1.1, 0.0, 0.5)), (0.17, (0.5, 0.0, -1.0)))):
        lib.torus("Orbit%d" % index, radius, 0.0115, brass if index != 1 else silver, astrolabe, G(*center), GR(*turn), segments=44)
    facing_ring("Meridian", 0.235, 0.0115, brass, astrolabe, center, 0.3)
    lib.sphere("Sun", 0.062, star, astrolabe, G(*center))
    lib.sphere("Planet0", 0.030, brass, astrolabe, G(0.675, 2.12, -0.26))
    lib.sphere("Planet1", 0.024, lining, astrolabe, G(0.36, 2.20, -0.09))
    finish(root, os.path.join(out_dir, "starreader.glb"))
    return root


BUILDERS = {"glasswright": glasswright, "mothbinder": mothbinder, "starreader": starreader}


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out_dir = args[0]
    preview_dir = args[1] if len(args) > 1 else ""
    names = args[2:] or list(BUILDERS)
    os.makedirs(out_dir, exist_ok=True)
    for name in names:
        lib.reset_scene()
        root = BUILDERS[name](out_dir)
        if preview_dir:
            preview(root, os.path.join(preview_dir, name + ".png"), 2.4)


if __name__ == "__main__":
    main()
