"""Build the bosses and elites of the Kilnward and the Mute Belfry.

Usage:
  blender -b --factory-startup -P art/blender/bosses.py -- <godot models dir> [preview dir] [name ...]

Named parts (Mantle/Layer0-2, LadleMouth, Halo, BellMouth, Weight) sit where
the code-built models had them, because the stage drives them by name.
"""
import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import lib  # noqa: E402
from brutes import boots, bricks, ember_mat, thick_legs  # noqa: E402
from characters import G, GR, bell, finish, glathe, gtube, preview  # noqa: E402
from foes import arm, rig, rivets  # noqa: E402
from folk import gaunt_face, hood, robe  # noqa: E402
from heroes import bands, facing_ring, flip, hand, shell, squash  # noqa: E402

TAU = math.tau


def fist(tag, pivot, at, size, mat, side):
    x, y, z = at
    lib.sphere(tag + "Fist", 0.115 * size, mat, pivot, G(x, y, z), scale=(0.95, 1.0, 1.1))
    for finger in range(4):
        h = y + (0.055 - finger * 0.038) * size
        gtube("%sKnuckle%d" % (tag, finger), [(x + side * 0.05 * size, h, z + 0.03 * size), (x + side * 0.01 * size, h, z + 0.115 * size), (x - side * 0.055 * size, h, z + 0.085 * size)],
              [0.026 * size, 0.029 * size, 0.023 * size], mat, pivot, 8)


def cantor(out_dir):
    """A walking furnace organ. Its chimneys are its pipes."""
    brick = lib.material("Brick", "#a65c44", 0.88)
    brick_dark = lib.material("BrickDark", "#5b333a", 0.92)
    coal = lib.material("DarkStone", "#2d2833", 0.9)
    iron = lib.material("Iron", "#4b4a55", 0.5, 0.8)
    copper = lib.material("Copper", "#d0865a", 0.4, 0.8)
    bronze = lib.material("Bronze", "#9a6e58", 0.45, 0.7)
    fire = ember_mat()
    root, body, head, left, right = rig("FurnaceCantor", (0, 2.52, 0), (0.64, 2.15, 0.06))
    for side in (-1, 1):
        step = 0.13 if side == -1 else -0.08
        x = side * 0.50
        gtube("Thigh%d" % side, [(side * 0.40, 1.05, -0.05), (x, 0.62, step * 0.5 + 0.05)], [0.27, 0.215], coal, body, 20)
        gtube("Shin%d" % side, [(x, 0.62, step * 0.5 + 0.05), (x * 1.04, 0.22, step)], [0.21, 0.23], brick_dark, body, 20)
        for y in (0.60, 0.36):
            lib.torus("LegBand%d_%.2f" % (side, y), 0.232, 0.030, copper, body, G(x * 1.02, y, step * 0.8 + 0.02))
        lib.plate("Greave%d" % side, [(-0.15, 0.17), (0.15, 0.17), (0.17, -0.02), (0.10, -0.18), (-0.10, -0.18), (-0.17, -0.02)], 0.07, bronze, body, G(x * 1.02, 0.46, step + 0.20), GR(-0.08, side * 0.1, 0), bevel=0.024)
        lib.box("Foot%d" % side, (0.50, 0.66, 0.20), brick, body, G(x * 1.06, 0.105, step + 0.10), bevel=0.06)
        for toe in range(3):
            lib.box("Toe%d_%d" % (side, toe), (0.135, 0.14, 0.14), iron, body, G(x * 1.06 + (toe - 1) * 0.155, 0.075, step + 0.43), bevel=0.04)
    rows = [(0.66, 0.96), (0.755, 1.09), (0.80, 1.22), (0.825, 1.35), (0.835, 1.48), (0.835, 1.61), (0.83, 1.74), (0.82, 1.87), (0.80, 2.00), (0.765, 2.13), (0.71, 2.26), (0.63, 2.39)]
    squash(glathe("Core", [(0.50, 0.84)] + [(r - 0.060, y) for r, y in rows] + [(0.42, 2.52), (0.001, 2.54)], coal, body, segments=36), 0.70)
    bricks("Brick", body, rows, brick, brick_dark, 0.70, 15, lambda a, y: math.cos(a) > 0.76 and 1.16 < y < 2.08, 0.115)
    for radius, y in ((0.775, 1.02), (0.750, 2.20)):
        lib.torus("Hoop%.2f" % y, radius, 0.045, bronze, body, G(0, y, 0), segments=56).scale = (1, 0.73, 1)
        for index in range(9):
            angle = (index - 4) * 0.36
            lib.sphere("HoopStud%.2f_%d" % (y, index), 0.032, copper, body, G(math.sin(angle) * (radius + 0.035), y, math.cos(angle) * (radius + 0.035) * 0.73))
    # The mouth: a copper arch around a firebox with organ-pipe bars.
    arch = [(-0.50, -0.46), (0.50, -0.46), (0.50, 0.14), (0.40, 0.34), (0.21, 0.47), (0.0, 0.52), (-0.21, 0.47), (-0.40, 0.34), (-0.50, 0.14)]
    lib.plate("Arch", arch, 0.20, copper, body, G(0, 1.60, 0.545), bevel=0.04)
    lib.plate("Firebox", [(x * 0.80, y * 0.80) for x, y in arch], 0.08, fire, body, G(0, 1.60, 0.625), bevel=0.02)
    for index in range(7):
        x = (index - 3) * 0.118
        top = 1.60 + 0.40 - abs(x) * abs(x) * 1.6
        gtube("Pipe%d" % index, [(x, 1.215, 0.675), (x, top, 0.675)], [0.033, 0.033], iron, body, 12)
        gtube("PipeFoot%d" % index, [(x, 1.20, 0.675), (x, 1.28, 0.675)], [0.044, 0.036], copper, body, 12)
    gtube("PipeRail", [(-0.40, 1.50, 0.695), (0.40, 1.50, 0.695)], [0.026, 0.026], bronze, body, 12)
    lib.box("Jaw", (1.06, 0.26, 0.12), iron, body, G(0, 1.115, 0.605), bevel=0.035)
    for index in range(6):
        lib.sphere("Coal%d" % index, 0.062, fire if index % 2 else coal, body, G((index - 2.5) * 0.145, 1.195, 0.67), scale=(1.1, 0.8, 0.8))
    rivets("ArchRivet", [(x * 0.90, 1.60 + y * 0.90, 0.655) for x, y in arch[2:]], 0.028, bronze, body)
    # Brow and eyes set above the arch.
    lib.box("EyeVoid", (0.56, 0.16, 0.14), coal, body, G(0, 2.262, 0.485), GR(-0.22, 0, 0), bevel=0.03)
    for side in (-1, 1):
        lib.box("Eye%d" % side, (0.185, 0.05, 0.058), fire, body, G(side * 0.135, 2.262, 0.565), GR(-0.22, 0, -side * 0.24), bevel=0.018)
        lib.box("Brow%d" % side, (0.31, 0.15, 0.085), iron, body, G(side * 0.155, 2.338, 0.555), GR(-0.22, 0, -side * 0.24), bevel=0.028)

    # Five organ pipes, each a chimney with a lit speaking mouth.
    for index, (x, z, top, lean, r) in enumerate(((-0.50, -0.10, 3.10, -0.10, 0.105), (-0.25, -0.18, 3.42, -0.05, 0.125), (0.02, -0.20, 3.60, 0.0, 0.135), (0.28, -0.17, 3.34, 0.05, 0.120), (0.51, -0.08, 3.04, 0.10, 0.105))):
        foot = Vector((x, 2.34, z))
        cap = Vector((x + lean, top, z - 0.05))
        gtube("Chimney%d" % index, [tuple(foot), tuple(cap)], [r * 1.12, r], bronze if index % 2 else copper, head, 24)
        for t in (0.22, 0.60):
            at = foot.lerp(cap, t)
            lib.torus("ChimneyBand%d_%.1f" % (index, t), r * 1.10, 0.018, iron, head, G(*at), GR(0, 0, lean * 0.8))
        gtube("ChimneyLip%d" % index, [tuple(cap - Vector((0, 0.10, 0))), tuple(cap), tuple(cap + Vector((0, 0.05, 0)))], [r * 1.02, r * 1.38, r * 1.38], iron, head, 24)
        lib.sphere("ChimneyFire%d" % index, r * 1.20, fire, head, G(cap.x, cap.y + 0.048, cap.z), scale=(1, 1, 0.22))
        mouth = foot.lerp(cap, 0.40)
        lib.plate("Speak%d" % index, [(-r * 0.55, -0.055), (r * 0.55, -0.055), (r * 0.40, 0.04), (0.0, 0.10), (-r * 0.40, 0.04)], 0.05, fire, head, G(mouth.x, mouth.y, mouth.z + r * 0.96), bevel=0.010)
        lib.box("SpeakLip%d" % index, (r * 1.35, 0.06, 0.030), iron, head, G(mouth.x, mouth.y - 0.070, mouth.z + r * 1.02), bevel=0.010)

    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        lib.sphere(tag + "Shoulder", 0.30, brick_dark, pivot, G(side * 0.76, 2.15, 0.04), scale=(1, 1.0, 0.95))
        cap = glathe(tag + "Cap", [(0.335, 2.16), (0.315, 2.29), (0.22, 2.41), (0.10, 2.455), (0.001, 2.46)], bronze, pivot, (side * 0.78, 0, 0.04), segments=32, closed_bottom=False)
        lib.solidify(cap, 0.04)
        lib.torus(tag + "CapRim", 0.335, 0.032, copper, pivot, G(side * 0.78, 2.17, 0.04), segments=36)
        elbow, wrist = (side * 1.03, 1.80, 0.07), (side * 1.07, 1.50, 0.27)
        gtube(tag + "Upper", [(side * 0.82, 2.08, 0.05), elbow], [0.215, 0.175], coal, pivot, 20)
        lib.torus(tag + "ElbowFire", 0.175, 0.028, fire, pivot, G(*elbow), GR(0.3, 0, side * 0.25))
        gtube(tag + "Lower", [(side * 1.035, 1.77, 0.08), wrist], [0.19, 0.225], bronze, pivot, 22)
        lib.torus(tag + "WristBand", 0.228, 0.030, copper, pivot, G(*wrist), GR(0.6, 0, 0))
    # Left: a bellows glove. Right: a great censer-hammer.
    lib.box("Glove", (0.46, 0.44, 0.36), brick, left, G(1.07, 1.32, 0.35), GR(0.25, 0, 0), bevel=0.08)
    for index in range(4):
        lib.box("GloveFinger%d" % index, (0.098, 0.15, 0.22), iron, left, G(1.07 + (index - 1.5) * 0.112, 1.27, 0.585), GR(0.25, 0, 0), bevel=0.03)
    lib.box("GloveSeam", (0.38, 0.03, 0.028), fire, left, G(1.07, 1.425, 0.565), bevel=0.008)
    fist("Right", right, (-1.07, 1.35, 0.34), 1.7, coal, -1)
    gtube("HammerShaft", [(-1.07, 1.80, 0.26), (-1.07, 1.35, 0.42), (-1.07, 0.76, 0.62)], [0.052, 0.055, 0.058], iron, right, 14)
    glathe("HammerHead", [(0.001, 0.42), (0.14, 0.44), (0.25, 0.54), (0.275, 0.68), (0.22, 0.82), (0.10, 0.90), (0.001, 0.91)], copper, right, (-1.07, 0, 0.63), segments=28)
    for index in range(8):
        angle = index * TAU / 8
        lib.box("HammerVent%d" % index, (0.075, 0.05, 0.20), fire, right, G(-1.07 + math.sin(angle) * 0.245, 0.655, 0.63 + math.cos(angle) * 0.245), (0, 0, angle), bevel=0.014)
    for y in (0.515, 0.80):
        lib.torus("HammerBand%.2f" % y, 0.245, 0.026, iron, right, G(-1.07, y, 0.63), segments=36)
    finish(root, os.path.join(out_dir, "cantor.glb"))
    return root


def crown(out_dir):
    """An empty crown that wears a body of mourning silk."""
    silk = lib.material("Indigo", "#525e82", 0.92)
    silk_dark = lib.material("Midnight", "#1e243e", 0.95)
    enamel = lib.material("Plum", "#8785b4", 0.5, 0.3)
    silver = lib.material("Silver", "#c9ccdc", 0.4, 0.3)
    ash = lib.material("Iron", "#5c5e78", 0.5, 0.7)
    void = lib.material("DarkLeather", "#0a0d1c", 0.9)
    ghost = lib.material("ColdGlow", "#d3f0ff", 0.2, 0.0, "#62b6ff", 5.0)
    root, body, head, left, right = rig("HollowCrown", (0, 2.30, 0), (0.53, 1.99, -0.03))
    # Silk that hangs in long points and never reaches the floor.
    robe(body, silk_dark, None, [(0.16, 0.42), (0.34, 0.95), (0.33, 1.40)], 6, 0.72, name="Under")
    for layer, (count, radius, low) in enumerate(((14, 0.40, 0.28), (11, 0.46, 0.66))):
        for index in range(count):
            angle = index * TAU / count + layer * 0.25
            s, c = math.sin(angle), math.cos(angle)
            drop = low + 0.16 * ((index * 5) % 3) * 0.5 + (0.10 if abs(s) > 0.8 else 0.0)
            gtube("Strip%d_%d" % (layer, index), [(s * radius * 0.78, 1.50, c * radius * 0.54), (s * radius * 1.0, 1.10, c * radius * 0.74), (s * radius * 1.12, (1.1 + drop) * 0.5, c * radius * 0.84), (s * radius * 0.96, drop, c * radius * 0.74)],
                  [0.080, 0.105, 0.085, 0.003], silk if (index + layer) % 3 else silk_dark, body, 8)
    torso = squash(glathe("Torso", [(0.28, 1.30), (0.32, 1.52), (0.46, 1.84), (0.52, 2.02), (0.40, 2.17), (0.16, 2.26), (0.001, 2.27)], silk, body, segments=34), 0.58)
    lib.subdivide(torso, 1)
    lib.plate("Breast", [(-0.44, 0.40), (-0.16, 0.26), (0.0, 0.30), (0.16, 0.26), (0.44, 0.40), (0.34, -0.02), (0.14, -0.30), (0.0, -0.44), (-0.14, -0.30), (-0.34, -0.02)], 0.07, enamel, body, G(0, 1.70, 0.272), GR(0.08, 0, 0), bevel=0.028)
    lib.plate("BreastTrim", [(-0.30, 0.22), (-0.12, 0.14), (0.0, 0.17), (0.12, 0.14), (0.30, 0.22), (0.23, -0.04), (0.0, -0.31), (-0.23, -0.04)], 0.035, silver, body, G(0, 1.70, 0.318), GR(0.08, 0, 0), bevel=0.014)
    facing_ring("HeartRing", 0.100, 0.018, silver, body, (0, 1.70, 0.365))
    gtube("HeartShard", [(0, 1.59, 0.365), (0, 1.70, 0.385), (0, 1.81, 0.365)], [0.004, 0.044, 0.004], ghost, body, 6)
    for index in range(5):
        x = (index - 2) * 0.135
        top = 1.42 - abs(x) * 0.15
        low = 0.62 + abs(index - 2) * 0.17
        lib.plate("Tabard%d" % index, [(-0.055, 0.0), (0.055, 0.0), (0.050, low - top + 0.12), (0.0, low - top), (-0.050, low - top + 0.12)], 0.022, enamel if index % 2 == 0 else silver, body, G(x, top, 0.335 - abs(x) * 0.25), GR(-0.06, x * 1.1, x * 0.28), bevel=0.008)
    shell("Belt", [(0.315, 1.36), (0.325, 1.45)], silver, body, 0.78, 0.034, 0, segments=40)

    # The crown itself: an open ring with blades, worn by nothing.
    centre = (0.0, 2.60, 0.06)
    for radius, width, mat, z in ((0.475, 0.085, ash, 0.04), (0.475, 0.045, enamel, 0.115), (0.395, 0.020, silver, 0.10), (0.555, 0.020, silver, 0.10)):
        facing_ring("Ring%.3f_%.3f" % (radius, width), radius, width, mat, head, (0, 2.60, z))
    for index in range(9):
        angle = math.pi / 2 + (index - 4) * 0.42
        rise = [0.20, 0.30, 0.38, 0.47, 0.62, 0.47, 0.38, 0.30, 0.20][index]
        c, s = math.cos(angle), math.sin(angle)
        base = Vector((c * 0.50, 2.60 + s * 0.50, 0.075))
        tip = Vector((c * (0.55 + rise), 2.60 + s * (0.55 + rise), 0.02))
        blade = gtube("Blade%d" % index, [tuple(base), tuple(base.lerp(tip, 0.30)), tuple(base.lerp(tip, 0.72)), tuple(tip)], [0.085, 0.098, 0.052, 0.002], enamel if index % 2 else ash, head, 4)
        gtube("BladeEdge%d" % index, [tuple(base + Vector((0, 0, 0.075))), tuple(base.lerp(tip, 0.35) + Vector((0, 0, 0.088))), tuple(tip)], [0.012, 0.016, 0.002], silver, head, 6)
        lib.sphere("Stone%d" % index, 0.030 if index != 4 else 0.048, ghost, head, G(c * 0.475, 2.60 + s * 0.475, 0.165), scale=(1, 0.6, 1.2))
    for index in range(5):
        angle = -math.pi / 2 + (index - 2) * 0.40
        lib.sphere("LowStud%d" % index, 0.026, silver, head, G(math.cos(angle) * 0.475, 2.60 + math.sin(angle) * 0.475, 0.165))
    # A broken mask hangs in the gap on threads of light.
    lib.plate("Mask", [(-0.14, 0.12), (-0.05, 0.17), (0.06, 0.16), (0.14, 0.11), (0.135, -0.04), (0.06, -0.18), (0.0, -0.23), (-0.075, -0.16), (-0.145, -0.03)], 0.05, silver, head, G(0, 2.60, 0.10), bevel=0.020)
    for side in (-1, 1):
        lib.box("EyeVoid%d" % side, (0.095, 0.03, 0.050), void, head, G(side * 0.066, 2.632, 0.128), GR(0, 0, side * 0.15), bevel=0.014)
        lib.box("Eye%d" % side, (0.070, 0.02, 0.022), ghost, head, G(side * 0.066, 2.632, 0.146), GR(0, 0, side * 0.15), bevel=0.007)
        for y in (2.70, 2.53):
            gtube("Thread%d_%.1f" % (side, y), [(side * 0.12, y if y > 2.6 else 2.55, 0.10), (side * 0.37, 2.60 + (y - 2.60) * 1.9, 0.09)], [0.007, 0.007], ghost, head, 6)
    gtube("MaskCrack", [(0.03, 2.76, 0.128), (0.01, 2.68, 0.131), (0.05, 2.60, 0.131), (0.015, 2.50, 0.130)], [0.004, 0.010, 0.008, 0.003], ghost, head, 6)
    gtube("Spine", [(0, 2.20, -0.02), (0, 2.16, 0.02), (0, 2.11, 0.05)], [0.09, 0.12, 0.14], ash, body, 14)

    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        for layer in range(3):
            lib.plate("%sPauldron%d" % (tag, layer), flip([(-0.18, -0.12), (0.10, -0.16), (0.27 + layer * 0.02, 0.07), (0.38 - layer * 0.09, 0.30 - layer * 0.11), (0.06, 0.16), (-0.16, 0.12)], side), 0.16 - layer * 0.02, enamel if layer % 2 == 0 else silver, pivot,
                      G(side * (0.66 + layer * 0.02), 2.06 - layer * 0.095, 0.04 + layer * 0.025), GR(0, side * 0.35, 0), bevel=0.028)
        elbow, wrist = Vector((side * 0.88, 1.66, 0.09)), Vector((side * 0.98, 1.42, 0.32))
        gtube(tag + "Upper", [(side * 0.60, 1.98, -0.02), tuple(elbow)], [0.15, 0.095], silk_dark, pivot, 18)
        facing_ring(tag + "ElbowRing", 0.115, 0.022, silver, pivot, tuple(elbow))
        gtube(tag + "Lower", [tuple(elbow), tuple(elbow.lerp(wrist, 0.5)), tuple(wrist)], [0.088, 0.105, 0.072], enamel, pivot, 18)
        lib.sphere(tag + "Palm", 0.085, ash, pivot, G(*(wrist + Vector((0, -0.04, 0.04)))), scale=(1.1, 0.8, 1.1))
        lib.sphere(tag + "PalmGlow", 0.034, ghost, pivot, G(*(wrist + Vector((0, -0.03, 0.115)))), scale=(1, 0.5, 1))
        for finger in range(5):
            lean = (finger - 2) * 0.052
            start = wrist + Vector((lean * 0.9, -0.07, 0.06))
            gtube("%sClaw%d" % (tag, finger), [tuple(start), tuple(start + Vector((lean * 0.8, -0.15 + abs(lean) * 0.4, 0.085))), tuple(start + Vector((lean * 0.9, -0.33 + abs(lean), 0.06)))], [0.030, 0.024, 0.002], silver, pivot, 8)
        for index in range(4):
            x = side * (0.66 + index * 0.075)
            gtube("%sSleeve%d" % (tag, index), [(x, 1.90 - index * 0.075, -0.02), (x + side * 0.03, 1.62 - index * 0.06, -0.07), (x + side * 0.01, 1.24 + 0.06 * (index % 2), -0.06)], [0.055, 0.068, 0.003], silk if index % 2 else silk_dark, pivot, 8)
    finish(root, os.path.join(out_dir, "crown.glb"))
    return root


def veilwright(out_dir):
    cloth = lib.material("Teal", "#527078", 0.9)
    deep = lib.material("Midnight", "#1c2b38", 0.95)
    pale = lib.material("Parchment", "#bcd2c8", 0.75)
    frame = lib.material("Patina", "#86aaa8", 0.45, 0.6)
    dark = lib.material("DarkLeather", "#0d151c", 0.95)
    jade = lib.material("JadeGlow", "#d2fff0", 0.2, 0.0, "#4fe8b8", 5.0)
    root, body, head, left, right = rig("Veilwright", (0, 1.72, 0), (0.28, 1.58, 0.02))
    robe(body, cloth, None, [(0.17, 0.26), (0.30, 0.62), (0.27, 1.00), (0.23, 1.28)], 8, 0.82, tatter=0.02)
    for index in range(11):
        angle = index * TAU / 11
        s, c = math.sin(angle), math.cos(angle)
        low = 0.12 + 0.07 * ((index * 4) % 3)
        gtube("Veil%d" % index, [(s * 0.22, 1.20, c * 0.185), (s * 0.31, 0.80, c * 0.26), (s * 0.28, 0.44, c * 0.235), (s * 0.15, low, c * 0.13)], [0.048, 0.066, 0.054, 0.003], deep if index % 2 else cloth, body, 8)
    torso = squash(glathe("Torso", [(0.215, 1.18), (0.235, 1.36), (0.275, 1.54), (0.22, 1.68), (0.10, 1.76)], cloth, body, segments=28), 0.80)
    lib.subdivide(torso, 1)
    lib.plate("Stole", [(-0.14, 0.24), (0.0, 0.30), (0.14, 0.24), (0.12, -0.40), (0.0, -0.58), (-0.12, -0.40)], 0.022, deep, body, G(0, 1.30, 0.222), GR(-0.07, 0, 0), bevel=0.008)
    for side in (-1, 1):
        gtube("Lace%d" % side, [(side * 0.12, 1.50, 0.235), (-side * 0.06, 1.34, 0.255), (side * 0.05, 1.18, 0.262), (-side * 0.04, 1.02, 0.268)], [0.009] * 4, jade, body, 6)
    gtube("Gem", [(0, 1.26, 0.268), (0, 1.345, 0.285), (0, 1.43, 0.262)], [0.003, 0.044, 0.003], jade, body, 4)
    # The loom she carries on her back.
    for side in (-1, 1):
        gtube("LoomPost%d" % side, [(side * 0.40, 0.62, -0.19), (side * 0.49, 1.25, -0.20), (side * 0.46, 1.82, -0.20), (side * 0.26, 2.12, -0.19), (0, 2.22, -0.18)], [0.026, 0.034, 0.032, 0.028, 0.024], frame, body, 12)
        for index in range(5):
            lib.sphere("Peg%d_%d" % (side, index), 0.026, pale, body, G(side * (0.475 - abs(index - 2) * 0.012), 0.92 + index * 0.18, -0.150))
        gtube("Finial%d" % side, [(side * 0.40, 0.64, -0.19), (side * 0.43, 0.48, -0.17), (side * 0.36, 0.42, -0.15)], [0.026, 0.024, 0.004], frame, body, 10)
    for y, half in ((0.86, 0.43), (1.72, 0.47)):
        gtube("LoomBar%.1f" % y, [(-half, y, -0.19), (half, y, -0.19)], [0.022, 0.022], frame, body, 10)
    for index in range(13):
        x = (index - 6) * 0.066
        gtube("Warp%d" % index, [(x, 1.72, -0.175), (x * 0.93, 0.86, -0.175)], [0.0055, 0.0055], jade if index % 3 == 0 else pale, body, 5)
    lib.plate("Weft", [(-0.36, 0.0), (0.36, 0.0), (0.34, -0.16), (0.12, -0.20), (-0.10, -0.15), (-0.35, -0.19)], 0.014, cloth, body, G(0, 1.69, -0.168), bevel=0.004)
    lib.sphere("LoomMoon", 0.052, jade, body, G(0, 2.14, -0.165), scale=(1, 0.5, 1))
    # A smooth mask without a mouth.
    lib.sphere("MaskBack", 0.125, dark, head, G(0, 1.86, 0.02), scale=(1, 0.95, 1.25))
    mask = lib.sphere("Mask", 0.115, pale, head, G(0, 1.855, 0.085), scale=(0.92, 0.62, 1.28))
    for side in (-1, 1):
        lib.box("EyeVoid%d" % side, (0.066, 0.03, 0.030), dark, head, G(side * 0.048, 1.885, 0.142), GR(0, side * 0.3, side * 0.22), bevel=0.010)
        lib.box("Eye%d" % side, (0.050, 0.02, 0.013), jade, head, G(side * 0.048, 1.885, 0.157), GR(0, side * 0.3, side * 0.22), bevel=0.005)
    gtube("MaskLine", [(0, 1.955, 0.142), (0, 1.86, 0.160), (0, 1.755, 0.138)], [0.005, 0.007, 0.003], jade, head, 6)
    hood(head, deep, 1.70, 0.98, 0.03, 0.1, frame)
    for side in (-1, 1):
        gtube("HoodPin%d" % side, [(side * 0.13, 2.02, 0.10), (side * 0.25, 2.14, 0.04), (side * 0.31, 2.28, -0.02)], [0.017, 0.015, 0.002], frame, head, 8)
    arm("Left", left, (0.28, 1.58, 0.02), (0.41, 1.36, 0.10), (0.48, 1.24, 0.28), [0.090, 0.068, 0.055], cloth, cloth)
    arm("Right", right, (-0.28, 1.58, 0.02), (-0.40, 1.36, 0.10), (-0.45, 1.27, 0.28), [0.090, 0.068, 0.055], cloth, cloth)
    for side, pivot, x in ((1, left, 0.485), (-1, right, -0.455)):
        gtube("Cuff%d" % side, [(x * 0.96, 1.28, 0.22), (x, 1.22, 0.31)], [0.074, 0.098], deep, pivot, 18)
        for index in range(3):
            gtube("CuffVeil%d_%d" % (side, index), [(x * 0.95 + (index - 1) * 0.05, 1.25, 0.22), (x * 0.95 + (index - 1) * 0.06, 1.04, 0.20), (x * 0.95 + (index - 1) * 0.05, 0.84 + 0.05 * index, 0.22)], [0.030, 0.036, 0.003], cloth, pivot, 8)
        hand("Hand%d" % side, (x, 1.225, 0.355), pale, pivot, -side)
    facing_ring("Hoop", 0.125, 0.014, frame, left, (0.50, 1.23, 0.44))
    facing_ring("HoopGlow", 0.085, 0.007, jade, left, (0.50, 1.23, 0.44))
    for index in range(6):
        angle = index * math.pi / 6
        c, s = math.cos(angle) * 0.115, math.sin(angle) * 0.115
        gtube("HoopThread%d" % index, [(0.50 - c, 1.23 - s, 0.44), (0.50 + c, 1.23 + s, 0.44)], [0.0045, 0.0045], jade, left, 5)
    gtube("Needle", [(-0.455, 0.98, 0.42), (-0.455, 1.24, 0.42), (-0.455, 1.74, 0.42)], [0.003, 0.018, 0.012], frame, right, 10)
    facing_ring("NeedleEye", 0.036, 0.010, frame, right, (-0.455, 1.775, 0.42))
    gtube("NeedleThread", [(-0.455, 1.775, 0.43), (-0.54, 1.60, 0.46), (-0.50, 1.40, 0.47), (-0.58, 1.16, 0.44)], [0.006] * 4, jade, right, 5)
    finish(root, os.path.join(out_dir, "veilwright.glb"))
    return root


def knellbearer(out_dir):
    iron = lib.material("Iron", "#535e6d", 0.48, 0.8)
    slate = lib.material("Steel", "#8593a1", 0.4, 0.75)
    dark = lib.material("DarkLeather", "#1b212b", 0.92)
    cloth = lib.material("Ink", "#3b4866", 0.92)
    bronze = lib.material("Bronze", "#a88a5e", 0.42, 0.75)
    brass = lib.material("Brass", "#cfac6a", 0.35, 0.85)
    amber = ember_mat()
    root, body, head, left, right = rig("Knellbearer", (0, 1.92, 0), (0.42, 1.66, 0.01))
    for side in (-1, 1):
        step = side * 0.07
        x = side * 0.20
        gtube("Leg%d" % side, [(side * 0.15, 0.92, 0), (x, 0.52, 0.04 + step * 0.5), (x * 1.03, 0.14, step)], [0.155, 0.115, 0.095], dark, body)
        gtube("Greave%d" % side, [(x, 0.46, 0.035 + step * 0.7), (x * 1.03, 0.12, step)], [0.130, 0.120], iron, body, 18)
        lib.sphere("Knee%d" % side, 0.112, slate, body, G(x, 0.53, 0.105 + step * 0.5), scale=(1, 0.65, 1.1))
        gtube("KneeSpike%d" % side, [(x, 0.55, 0.16 + step * 0.5), (x, 0.60, 0.24 + step * 0.5)], [0.045, 0.004], slate, body, 8)
        lib.sphere("Sabaton%d" % side, 0.135, iron, body, G(x * 1.05, 0.07, 0.08 + step), scale=(0.9, 1.5, 0.58))
        for index in range(3):
            lib.torus("SabatonRib%d_%d" % (side, index), 0.108 - index * 0.016, 0.013, slate, body, G(x * 1.05, 0.055, 0.08 + index * 0.06 + step), GR(math.pi / 2 - 0.3, 0, 0))
    # Tassets over a split war-skirt.
    robe(body, cloth, None, [(0.42, 0.42), (0.35, 0.72), (0.30, 1.00)], 8, 0.80, gap=0.12, name="Skirt")
    for index in range(6):
        angle = (index - 2.5) * 0.62
        lib.plate("Tasset%d" % index, [(-0.115, 0.0), (0.115, 0.0), (0.13, -0.20), (0.0, -0.29), (-0.13, -0.20)], 0.045, slate if index % 2 else iron, body, G(math.sin(angle) * 0.345, 0.985, math.cos(angle) * 0.275), GR(-0.20, angle, 0), bevel=0.018)
    trunk = squash(glathe("Trunk", [(0.29, 0.90), (0.285, 1.08), (0.36, 1.34), (0.395, 1.56), (0.33, 1.75), (0.16, 1.86)], iron, body, segments=32), 0.76)
    lib.subdivide(trunk, 1)
    shell("Belt", [(0.302, 0.97), (0.300, 1.06)], bronze, body, 0.80, 0.04, 0, segments=38)
    lib.plate("Breast", [(-0.30, 0.24), (0.30, 0.24), (0.31, -0.02), (0.18, -0.26), (0.0, -0.37), (-0.18, -0.26), (-0.31, -0.02)], 0.09, slate, body, G(0, 1.50, 0.272), GR(-0.06, 0, 0), bevel=0.035)
    gtube("BreastRidge", [(0, 1.73, 0.315), (0, 1.48, 0.345), (0, 1.18, 0.318)], [0.012, 0.026, 0.008], iron, body, 8)
    bell("CrestBell", 0.105, 0.17, brass, body, (0, 1.40, 0.335))
    lib.sphere("CrestGlow", 0.046, amber, body, G(0, 1.395, 0.365))
    rivets("BreastRivet", [(x, y, 0.325) for x, y in ((-0.25, 1.69), (0.25, 1.69), (-0.26, 1.50), (0.26, 1.50))], 0.020, brass, body)
    # A visored helm with a bronze comb.
    gtube("Gorget", [(0, 1.78, 0), (0, 1.96, 0.01)], [0.185, 0.155], iron, body, 22)
    helm = squash(glathe("Helm", [(0.165, 1.92), (0.198, 2.00), (0.205, 2.14), (0.175, 2.27), (0.10, 2.345), (0.001, 2.365)], iron, head, segments=32), 1.06)
    lib.subdivide(helm, 1)
    lib.plate("Visor", [(-0.155, 0.10), (0.155, 0.10), (0.165, 0.0), (0.09, -0.15), (0.0, -0.21), (-0.09, -0.15), (-0.165, 0.0)], 0.08, slate, head, G(0, 2.085, 0.172), GR(0.06, 0, 0), bevel=0.032)
    lib.box("SlitVoid", (0.30, 0.05, 0.055), dark, head, G(0, 2.125, 0.213), bevel=0.014)
    for side in (-1, 1):
        lib.box("Eye%d" % side, (0.085, 0.02, 0.026), amber, head, G(side * 0.072, 2.125, 0.238), GR(0, 0, -side * 0.12), bevel=0.008)
        for index in range(3):
            lib.box("Breath%d_%d" % (side, index), (0.012, 0.02, 0.050), dark, head, G(side * (0.030 + index * 0.028), 2.005 - index * -0.008, 0.222), bevel=0.003)
        gtube("HelmWing%d" % side, [(side * 0.19, 2.12, 0.02), (side * 0.29, 2.24, -0.03), (side * 0.30, 2.42, -0.09)], [0.050, 0.046, 0.003], bronze, head, 8)
    for index in range(7):
        angle = 0.75 - index * 0.36
        at = Vector((0, 2.12 + math.cos(angle) * 0.235, math.sin(angle) * 0.225))
        out = Vector((0, math.cos(angle), math.sin(angle)))
        gtube("Comb%d" % index, [tuple(at), tuple(at + out * 0.065), tuple(at + out * 0.135 + Vector((0, 0, -0.03)))], [0.036, 0.032, 0.004], bronze, head, 8)
    # One great pauldron on the shield side, a smaller one on the striking side.
    for side, pivot, size in ((1, left, 1.0), (-1, right, 0.80)):
        tag = "Left" if side == 1 else "Right"
        for layer in range(3):
            lame = glathe("%sPauldron%d" % (tag, layer), [(0.215 * size, -0.02), (0.20 * size, 0.09 * size), (0.12 * size, 0.185 * size), (0.001, 0.215 * size)], [slate, iron, bronze][layer], pivot, (side * (0.455 + layer * 0.045), 1.70 - layer * 0.075, 0.0), (0, 0, -side * (0.35 + layer * 0.22)), segments=26, closed_bottom=False)
            lib.solidify(lame, 0.03)
        arm(tag, pivot, (side * 0.43, 1.66, 0.01), (side * 0.56, 1.36, 0.06), (side * 0.50, 1.16, 0.25), [0.135, 0.105, 0.085], dark, dark)
        gtube(tag + "Vambrace", [(side * 0.55, 1.33, 0.085), (side * 0.505, 1.17, 0.235)], [0.118, 0.105], iron, pivot, 18)
        lib.torus(tag + "VambraceBand", 0.112, 0.016, brass, pivot, G(side * 0.505, 1.18, 0.228), GR(0.75, 0, 0))
        lib.sphere(tag + "Elbow", 0.105, slate, pivot, G(side * 0.575, 1.36, 0.03))
        fist(tag, pivot, (side * 0.495, 1.09, 0.31), 0.95, iron, side)
    # The shield is half of a split bell.
    outline = [(math.sin(a) * 0.25, 0.30 - 0.0) for a in (0,)]
    lib.plate("Shield", [(-0.10, 0.34), (0.10, 0.34), (0.19, 0.22), (0.21, -0.08), (0.30, -0.34), (-0.30, -0.34), (-0.21, -0.08), (-0.19, 0.22)], 0.06, bronze, left, G(0.52, 1.07, 0.43), GR(0, 0.22, 0.02), bevel=0.026)
    lib.plate("ShieldFace", [(-0.06, 0.26), (0.06, 0.26), (0.12, 0.16), (0.14, -0.10), (0.18, -0.25), (-0.18, -0.25), (-0.14, -0.10), (-0.12, 0.16)], 0.03, iron, left, G(0.527, 1.07, 0.468), GR(0, 0.22, 0.02), bevel=0.012)
    gtube("ShieldMark", [(0.53, 0.90, 0.49), (0.53, 1.06, 0.50), (0.53, 1.24, 0.49)], [0.004, 0.030, 0.004], amber, left, 4)
    # A clapper mace, heavy as a church bell's tongue.
    gtube("MaceShaft", [(-0.495, 1.42, 0.28), (-0.495, 1.09, 0.37), (-0.495, 0.66, 0.46)], [0.026, 0.030, 0.036], bronze, right, 14)
    glathe("MaceHead", [(0.001, 0.32), (0.10, 0.345), (0.165, 0.43), (0.175, 0.52), (0.12, 0.62), (0.06, 0.69), (0.04, 0.72)], bronze, right, (-0.495, 0, 0.47), segments=26)
    for index in range(6):
        angle = index * TAU / 6
        s, c = math.sin(angle), math.cos(angle)
        gtube("MaceFlange%d" % index, [(-0.495 + s * 0.15, 0.62, 0.47 + c * 0.15), (-0.495 + s * 0.225, 0.50, 0.47 + c * 0.225), (-0.495 + s * 0.15, 0.38, 0.47 + c * 0.15)], [0.016, 0.036, 0.010], slate, right, 6)
    lib.torus("MaceGlow", 0.172, 0.016, amber, right, G(-0.495, 0.475, 0.47), segments=34)
    finish(root, os.path.join(out_dir, "knellbearer.glb"))
    return root


def abbess(out_dir):
    habit = lib.material("Plum", "#534a6c", 0.93)
    under = lib.material("Midnight", "#211e33", 0.95)
    linen = lib.material("Parchment", "#d5cbb8", 0.9)
    bronze = lib.material("Brass", "#c59a58", 0.36, 0.85)
    silver = lib.material("Silver", "#d3d6e4", 0.4, 0.3)
    dark = lib.material("DarkLeather", "#12101c", 0.95)
    glow = lib.material("CandleGlow", "#fff3cf", 0.2, 0.0, "#ffd27c", 5.0)
    root, body, head, left, right = rig("HushAbbess", (0, 2.16, 0), (0.44, 1.98, 0.0))
    # A habit that flares like the sound bow of a bell.
    robe(body, habit, None, [(0.82, 0.02), (0.76, 0.16), (0.61, 0.58), (0.49, 1.05), (0.40, 1.42)], 13, 0.84)
    robe(body, under, None, [(0.76, 0.03), (0.55, 0.60), (0.36, 1.40)], 9, 0.84, name="Under")
    shell("Hem", [(0.838, 0.03), (0.812, 0.13)], linen, body, 0.84, 0.032, 0, segments=72, wobble=lambda a, h: math.sin(a * 13) * 0.036)
    shell("HemBand", [(0.728, 0.275), (0.712, 0.325)], bronze, body, 0.84, 0.030, 0, segments=72, wobble=lambda a, h: math.sin(a * 13) * 0.030)
    torso = squash(glathe("Torso", [(0.385, 1.34), (0.375, 1.58), (0.43, 1.86), (0.42, 2.02), (0.26, 2.17), (0.14, 2.23)], habit, body, segments=34), 0.78)
    lib.subdivide(torso, 1)
    robe(body, under, None, [(0.56, 1.66), (0.50, 1.88), (0.22, 2.20)], 15, 0.80, name="Cape")
    shell("CapeTrim", [(0.578, 1.648), (0.556, 1.700)], linen, body, 0.80, 0.030, 0, segments=72, wobble=lambda a, h: math.sin(a * 15) * 0.036)
    lib.torus("Girdle", 0.395, 0.027, bronze, body, G(0, 1.40, 0), segments=48).scale = (1, 0.82, 1)
    # The scapular, with a sealed mouth sewn on it.
    lib.plate("Scapular", [(-0.155, 0.0), (0.155, 0.0), (0.175, -0.40), (-0.175, -0.40)], 0.026, linen, body, G(0, 1.80, 0.415), GR(0.06, 0, 0), bevel=0.008)
    lib.plate("ScapularLow", [(-0.175, 0.0), (0.175, 0.0), (0.235, -1.12), (0.0, -1.20), (-0.235, -1.12)], 0.026, linen, body, G(0, 1.38, 0.375), GR(-0.235, 0, 0), bevel=0.008)
    for row in range(5):
        y = 1.18 - row * 0.20
        lib.box("Stitch%d" % row, (0.22 + row * 0.02, 0.014, 0.014), bronze, body, G(0, y, 0.435 + row * 0.047), GR(-0.235, 0, 0), bevel=0.004)
    facing_ring("Seal", 0.088, 0.013, bronze, body, (0, 1.63, 0.448))
    gtube("SealedLips", [(-0.065, 1.63, 0.450), (0, 1.618, 0.462), (0.065, 1.63, 0.450)], [0.006, 0.013, 0.006], dark, body, 8)
    for index in range(4):
        x = (index - 1.5) * 0.034
        gtube("Suture%d" % index, [(x, 1.605, 0.466), (x, 1.655, 0.464)], [0.005, 0.005], dark, body, 5)
    for side in (-1, 1):
        for bead in range(9):
            t = bead / 8.0
            lib.sphere("Bead%d_%d" % (side, bead), 0.024, bronze, body, G(side * (0.22 + 0.05 * math.sin(t * 3.0)), 1.36 - t * 0.52, 0.335 + t * 0.135))
        bell("GirdleBell%d" % side, 0.055, 0.085, bronze, body, (side * 0.225, 0.73, 0.49))
    # A wimple, a silver mask and a high horned veil.
    squash(glathe("Wimple", [(0.21, 2.10), (0.195, 2.22), (0.185, 2.42), (0.16, 2.58), (0.08, 2.66), (0.001, 2.67)], linen, head, (0, 0, 0.01), segments=32), 1.02)
    lib.plate("Mask", [(-0.118, 0.14), (0.0, 0.165), (0.118, 0.14), (0.125, 0.0), (0.072, -0.15), (0.0, -0.20), (-0.072, -0.15), (-0.125, 0.0)], 0.06, silver, head, G(0, 2.43, 0.185), GR(0.04, 0, 0), bevel=0.026)
    gtube("MaskNose", [(0, 2.475, 0.222), (0, 2.405, 0.245), (0, 2.385, 0.225)], [0.010, 0.017, 0.008], silver, head, 8)
    for side in (-1, 1):
        gtube("Lid%d" % side, [(side * 0.022, 2.470, 0.222), (side * 0.060, 2.458, 0.230), (side * 0.098, 2.472, 0.208)], [0.007, 0.016, 0.005], dark, head, 8)
        gtube("Eye%d" % side, [(side * 0.030, 2.462, 0.232), (side * 0.060, 2.452, 0.241), (side * 0.090, 2.464, 0.222)], [0.003, 0.0085, 0.003], glow, head, 6)
        gtube("Tear%d" % side, [(side * 0.060, 2.445, 0.236), (side * 0.064, 2.35, 0.226)], [0.006, 0.002], glow, head, 6)
        # The veil's wings.
        wing = [(side * 0.12, 2.60, 0.06), (side * 0.30, 2.76, 0.0), (side * 0.46, 2.80, -0.07), (side * 0.56, 2.70, -0.12)]
        gtube("Wing%d" % side, wing, [0.105, 0.125, 0.085, 0.006], habit, head, 12)
        gtube("WingTrim%d" % side, [(x, y + 0.02, z + 0.085 - i * 0.02) for i, (x, y, z) in enumerate(wing)], [0.014, 0.016, 0.014, 0.004], linen, head, 8)
    for index in range(3):
        gtube("MaskSeal%d" % index, [((index - 1) * 0.026, 2.300, 0.224), ((index - 1) * 0.026, 2.345, 0.228)], [0.005, 0.005], dark, head, 5)
    shell("Veil", [(0.36, 1.78), (0.28, 2.10), (0.235, 2.42), (0.20, 2.62)], habit, head, 1.0, 0.022, segments=44, arc=TAU * 0.66, rotation=(0, math.pi, 0), wobble=lambda a, h: math.sin(a * 11) * 0.022 * (2.7 - h))
    lib.sphere("VeilCap", 0.205, habit, head, G(0, 2.60, -0.02), scale=(1, 1, 0.62))
    halo = lib.empty("Halo", head, G(0, 3.06, -0.10))
    lib.torus("HaloRing", 0.37, 0.018, silver, halo, G(0, 3.06, -0.10), segments=56)
    lib.torus("HaloInner", 0.30, 0.008, glow, halo, G(0, 3.06, -0.10), segments=56)
    for index in range(8):
        angle = index * TAU / 8
        s, c = math.sin(angle), math.cos(angle)
        gtube("HaloHook%d" % index, [(s * 0.37, 3.06, c * 0.37 - 0.10), (s * 0.37, 3.00, c * 0.37 - 0.10)], [0.008, 0.008], silver, halo, 6)
        bell("HaloBell%d" % index, 0.052, 0.085, bronze, halo, (s * 0.37, 2.915, c * 0.37 - 0.10), segments=20)
        lib.torus("HaloWrap%d" % index, 0.048, 0.013, linen, halo, G(s * 0.37, 2.95, c * 0.37 - 0.10), GR(0.2, 0, 0.1), segments=16, sides=6)
        gtube("HaloRay%d" % index, [(s * 0.385, 3.06, c * 0.385 - 0.10), (s * 0.46, 3.10, c * 0.46 - 0.10)], [0.014, 0.002], silver, halo, 6)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow = Vector((side * 0.66, 1.62, 0.12))
        wrist = Vector((0.64, 1.36, 0.34)) if side == 1 else Vector((-0.72, 1.46, 0.46))
        gtube(tag + "Upper", [(side * 0.44, 1.98, 0.0), tuple(elbow)], [0.155, 0.12], habit, pivot, 20)
        lib.sphere(tag + "Deltoid", 0.16, habit, pivot, G(side * 0.44, 1.98, 0.0))
        gtube(tag + "Sleeve", [tuple(elbow), tuple(elbow.lerp(wrist, 0.5)), tuple(wrist)], [0.12, 0.15, 0.205], habit, pivot, 24)
        lib.torus(tag + "Cuff", 0.203, 0.018, linen, pivot, G(*wrist), GR(0.85, 0, 0))
        lib.sphere(tag + "Shade", 0.185, dark, pivot, G(*(wrist + Vector((0, 0.012, -0.012)))), GR(0.85, 0, 0), scale=(1, 1, 0.16))
    # The left hand is raised for silence.
    gtube("Forearm", [(0.64, 1.36, 0.33), (0.64, 1.46, 0.46)], [0.055, 0.045], silver, left, 12)
    lib.sphere("Palm", 0.066, silver, left, G(0.64, 1.53, 0.49), scale=(1, 0.45, 1.15))
    for finger in range(4):
        x = 0.64 + (finger - 1.5) * 0.034
        gtube("Finger%d" % finger, [(x, 1.57, 0.49), (x + (finger - 1.5) * 0.008, 1.66 + (0.02 if finger in (1, 2) else 0.0), 0.49), (x + (finger - 1.5) * 0.010, 1.73 + (0.03 if finger in (1, 2) else 0.0), 0.485)], [0.018, 0.015, 0.006], silver, left, 8)
    gtube("Thumb", [(0.58, 1.51, 0.50), (0.545, 1.57, 0.51), (0.535, 1.62, 0.51)], [0.018, 0.015, 0.006], silver, left, 8)
    # The great handbell, bound in cloth so it cannot ring.
    fist("Right", right, (-0.72, 1.39, 0.50), 0.75, silver, -1)
    gtube("BellHandle", [(-0.72, 1.48, 0.52), (-0.72, 1.22, 0.52)], [0.030, 0.034], dark, right, 12)
    bell("GreatBell", 0.315, 0.46, bronze, right, (-0.72, 0.80, 0.52))
    for index, (y, radius) in enumerate(((0.885, 0.308), (0.985, 0.262), (1.075, 0.240))):
        lib.torus("BellWrap%d" % index, radius, 0.026, linen, right, G(-0.72, y, 0.52), GR(0.10 * (index - 1), 0, 0.08 * (1 - index)), segments=40)
    gtube("WrapTail", [(-0.52, 0.94, 0.72), (-0.48, 0.80, 0.77), (-0.50, 0.62, 0.76)], [0.026, 0.034, 0.008], linen, right, 8)
    lib.empty("BellMouth", right, G(-0.72, 0.82, 0.52))
    finish(root, os.path.join(out_dir, "abbess.glb"))
    return root


def slagwright(out_dir):
    soot = lib.material("DarkStone", "#423941", 0.92)
    iron = lib.material("Iron", "#5b5661", 0.5, 0.8)
    copper = lib.material("Copper", "#c27e54", 0.42, 0.8)
    leather = lib.material("Leather", "#7a4b3a", 0.9)
    skin = lib.material("Clay0", "#8f6a58", 0.85)
    clay = lib.material("Parchment", "#a3968b", 0.85)
    crust = lib.material("Crust1", "#6a5a56", 0.92)
    dark = lib.material("DarkLeather", "#1e191f", 0.95)
    fire = ember_mat()
    root, body, head, left, right = rig("Slagwright", (0, 2.18, 0.05), (0.60, 1.98, 0.02))
    for side in (-1, 1):
        step = -side * 0.05
        gtube("Thigh%d" % side, [(side * 0.25, 1.06, -0.02), (side * 0.42, 0.60, 0.08 + step)], [0.26, 0.20], soot, body, 20)
        gtube("Shin%d" % side, [(side * 0.42, 0.60, 0.08 + step), (side * 0.40, 0.16, step)], [0.185, 0.16], iron, body, 20)
        lib.sphere("KneeCop%d" % side, 0.175, copper, body, G(side * 0.43, 0.62, 0.19 + step), scale=(1, 0.6, 1.05))
        rivets("KneeRivet%d" % side, [(side * 0.43 + x, 0.62 + y, 0.285 + step) for x, y in ((-0.06, 0.06), (0.06, 0.06), (0, -0.07))], 0.018, iron, body)
        lib.sphere("Boot%d" % side, 0.21, dark, body, G(side * 0.41, 0.115, 0.10 + step), scale=(0.95, 1.5, 0.62))
        lib.box("Sole%d" % side, (0.37, 0.62, 0.05), iron, body, G(side * 0.41, 0.026, 0.10 + step), bevel=0.02)
        lib.sphere("ToeCap%d" % side, 0.145, iron, body, G(side * 0.41, 0.10, 0.33 + step), scale=(1.1, 0.75, 0.75))
    trunk = squash(glathe("Trunk", [(0.42, 0.86), (0.52, 1.10), (0.60, 1.40), (0.655, 1.72), (0.62, 1.98), (0.42, 2.17), (0.20, 2.25)], skin, body, (0, 0, -0.03), segments=38), 0.70)
    lib.subdivide(trunk, 1)
    lib.displace(trunk, 0.03, 0.4, 4)
    # The chest grate glows with what he has swallowed.
    lib.torus("GrateRing", 0.245, 0.042, copper, body, G(0.0, 1.71, 0.425), (math.pi / 2, 0, 0), segments=40)
    lib.sphere("GrateFire", 0.225, fire, body, G(0, 1.71, 0.395), scale=(1, 0.28, 1))
    for index in range(5):
        x = (index - 2) * 0.088
        half = math.sqrt(0.235 ** 2 - x * x)
        gtube("GrateBar%d" % index, [(x, 1.71 - half, 0.452), (x, 1.71 + half, 0.452)], [0.021, 0.021], iron, body, 10)
    rivets("GrateRivet", [(math.cos(a) * 0.245, 1.71 + math.sin(a) * 0.245, 0.470) for a in (i * TAU / 8 for i in range(8))], 0.023, iron, body)
    for side in (-1, 1):
        gtube("Brace%d" % side, [(side * 0.19, 1.50, 0.44), (side * 0.36, 1.12, 0.38)], [0.034, 0.034], leather, body, 8)
        gtube("BraceUp%d" % side, [(side * 0.20, 1.90, 0.435), (side * 0.32, 2.12, 0.24), (side * 0.28, 2.14, -0.16)], [0.034, 0.034, 0.030], leather, body, 8)
    lib.plate("Apron", [(-0.42, 0.0), (0.42, 0.0), (0.46, -0.34), (0.40, -0.66), (0.16, -0.78), (-0.02, -0.70), (-0.22, -0.80), (-0.43, -0.64), (-0.47, -0.34)], 0.05, leather, body, G(0, 1.22, 0.418), GR(-0.03, 0, 0), bevel=0.018)
    shell("Belt", [(0.535, 1.13), (0.548, 1.24)], dark, body, 0.76, 0.045, 0, segments=44)
    lib.box("Buckle", (0.18, 0.06, 0.15), copper, body, G(0, 1.185, 0.448), bevel=0.028)
    for index in range(3):
        gtube("Chisel%d" % index, [(0.22 + index * 0.075, 1.22, 0.438 - index * 0.02), (0.22 + index * 0.078, 0.98 - 0.03 * index, 0.462 - index * 0.02)], [0.022, 0.015], iron, body, 8)
    for index, (x, y) in enumerate(((-0.22, 0.84), (0.10, 0.72), (-0.06, 0.95), (0.25, 0.66))):
        lib.sphere("Scorch%d" % index, 0.026, fire, body, G(x, y, 0.465), scale=(1.5, 0.35, 0.8))
    # A leather cowl over a copper jaw.
    squash(glathe("Cowl", [(0.25, 2.14), (0.265, 2.28), (0.272, 2.46), (0.235, 2.62), (0.14, 2.73), (0.001, 2.77)], leather, head, (0, 0, 0.06), segments=32), 1.02)
    shell("CowlSkirt", [(0.40, 2.04), (0.27, 2.24)], leather, head, 0.86, 0.034, segments=44, wobble=lambda a, h: math.sin(a * 9) * 0.022)
    lib.box("SlitFrame", (0.42, 0.12, 0.135), iron, head, G(0, 2.475, 0.285), bevel=0.035)
    lib.box("SlitVoid", (0.35, 0.06, 0.075), dark, head, G(0, 2.475, 0.325), bevel=0.018)
    for side in (-1, 1):
        lib.box("Eye%d" % side, (0.115, 0.03, 0.036), fire, head, G(side * 0.088, 2.475, 0.355), GR(0, 0, -side * 0.14), bevel=0.012)
        gtube("CowlStud%d" % side, [(side * 0.245, 2.475, 0.13), (side * 0.305, 2.475, 0.13)], [0.052, 0.044], copper, head, 14)
        gtube("CowlStrap%d" % side, [(side * 0.21, 2.40, 0.24), (side * 0.28, 2.36, 0.05), (side * 0.22, 2.36, -0.16)], [0.022] * 3, dark, head, 8)
    lib.plate("Jaw", [(-0.20, 0.09), (0.20, 0.09), (0.185, -0.06), (0.10, -0.17), (-0.10, -0.17), (-0.185, -0.06)], 0.12, copper, head, G(0, 2.315, 0.285), GR(0.08, 0, 0), bevel=0.038)
    for index in range(5):
        lib.box("JawSlot%d" % index, (0.026, 0.03, 0.105), dark, head, G((index - 2) * 0.060, 2.30, 0.352), bevel=0.006)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow = (side * 0.80, 1.54, 0.14)
        wrist = (0.79, 1.24, 0.31) if side == 1 else (-0.85, 1.28, 0.40)
        lib.sphere(tag + "Shoulder", 0.255, skin, pivot, G(side * 0.62, 1.97, 0.0))
        arm(tag, pivot, (side * 0.64, 1.95, 0.02), elbow, wrist, [0.22, 0.175, 0.145], skin, skin)
        mid = Vector(elbow).lerp(Vector(wrist), 0.30)
        gtube(tag + "Gauntlet", [tuple(mid), wrist], [0.205, 0.165], leather, pivot, 20)
        lib.torus(tag + "GauntletRim", 0.203, 0.020, dark, pivot, G(*mid), GR(0.6, 0, 0))
        lib.torus(tag + "GauntletBand", 0.172, 0.018, copper, pivot, G(*Vector(elbow).lerp(Vector(wrist), 0.82)), GR(0.6, 0, 0))
        fist(tag, pivot, (wrist[0], wrist[1] - 0.10, wrist[2] + 0.07), 1.35, leather, side)
    for jaw in (-1, 1):
        gtube("Tong%d" % jaw, [(0.79 + jaw * 0.045, 1.34, 0.32), (0.79 + jaw * 0.02, 1.02, 0.43), (0.79 + jaw * 0.10, 0.82, 0.49), (0.79 + jaw * 0.055, 0.64, 0.55)], [0.024, 0.027, 0.025, 0.017], iron, left, 10)
    lib.sphere("TongPin", 0.036, copper, left, G(0.79, 1.02, 0.46))
    lib.box("TongSlag", (0.13, 0.12, 0.10), fire, left, G(0.79, 0.67, 0.55), GR(0.2, 0.3, 0.1), bevel=0.025)
    gtube("LadleShaft", [(-0.83, 1.40, 0.10), (-0.85, 1.20, 0.48), (-0.96, 1.06, 0.98)], [0.034, 0.038, 0.034], iron, right, 14)
    cup = glathe("LadleCup", [(0.001, 0.80), (0.12, 0.81), (0.215, 0.89), (0.262, 1.02), (0.272, 1.10)], clay, right, (-0.98, 0, 1.14), segments=32, closed_top=False)
    lib.solidify(cup, 0.04)
    lib.torus("LadleRim", 0.272, 0.028, iron, right, G(-0.98, 1.10, 1.14), segments=40)
    lib.torus("LadleBelt", 0.246, 0.020, copper, right, G(-0.98, 0.955, 1.14), segments=40)
    lib.sphere("LadleMelt", 0.250, fire, right, G(-0.98, 1.065, 1.14), scale=(1, 1, 0.14))
    for index in range(3):
        angle = 0.4 + index * 0.9
        gtube("Drip%d" % index, [(-0.98 + math.sin(angle) * 0.275, 1.09, 1.14 + math.cos(angle) * 0.275), (-0.98 + math.sin(angle) * 0.285, 0.94 - 0.04 * index, 1.14 + math.cos(angle) * 0.285)], [0.028, 0.012], fire, right, 8)
    lib.empty("LadleMouth", right, G(-0.98, 1.10, 1.14))
    # Three removable rings of slag armour.
    mantle = lib.empty("Mantle", body, G(0, 0, 0))
    for layer, y in enumerate((1.20, 1.58, 1.96)):
        group = lib.empty("Layer%d" % layer, mantle, G(0, y, 0))
        rx, rz = (0.66, 0.50) if layer != 1 else (0.735, 0.555)
        for index in range(6):
            angle = -2.35 + index * 0.94 + layer * 0.16
            if layer == 1 and abs(angle) < 0.42:
                angle = 0.44 if angle >= 0 else -0.44
            at = (math.sin(angle) * rx, y, math.cos(angle) * rz - 0.02)
            tilt = (index % 3 - 1) * 0.10
            outline = [(-0.20, -0.10), (-0.07, -0.165), (0.13, -0.14), (0.215, -0.02), (0.17, 0.12), (0.02, 0.165), (-0.16, 0.125)]
            lib.plate("Slag%d_%d" % (layer, index), outline, 0.11, crust, group, G(*at), GR(0.10, angle, tilt), bevel=0.034)
            out = Vector((math.sin(angle), 0, math.cos(angle)))
            side = Vector((math.cos(angle), 0, -math.sin(angle)))
            centre = Vector(at) + out * 0.058
            gtube("SlagCrack%d_%d" % (layer, index), [tuple(centre - side * 0.14 + Vector((0, 0.03, 0))), tuple(centre - side * 0.04 + Vector((0, -0.035, 0))), tuple(centre + side * 0.05 + Vector((0, 0.045, 0))), tuple(centre + side * 0.14 + Vector((0, -0.02, 0)))],
                  [0.005, 0.017, 0.015, 0.004], fire, group, 6)
    finish(root, os.path.join(out_dir, "slagwright.glb"))
    return root


def toller(out_dir):
    robe_mat = lib.material("Plum", "#6f5b82", 0.92)
    slate = lib.material("Indigo", "#545b7a", 0.9)
    dark = lib.material("DarkLeather", "#171524", 0.95)
    bronze = lib.material("Bronze", "#b98d57", 0.4, 0.78)
    brass = lib.material("Brass", "#d3ab69", 0.35, 0.85)
    iron = lib.material("Iron", "#4b4c5c", 0.5, 0.8)
    rope = lib.material("GoldSilk", "#b99f77", 0.92)
    glow = lib.material("LilacGlow", "#efe4ff", 0.2, 0.0, "#a884ff", 5.0)
    root, body, head, left, right = rig("RopeToller", (0, 1.96, 0), (0.56, 1.70, -0.02))
    boots(body, dark, iron, 0.28, 1.4)
    thick_legs(body, slate, 0.28, 0.80, 0.20, 0.16)
    robe(body, robe_mat, None, [(0.66, 0.34), (0.58, 0.60), (0.50, 0.92)], 12, 0.84, tatter=0.015)
    shell("Hem", [(0.675, 0.345), (0.655, 0.405)], rope, body, 0.84, 0.03, 0, segments=64, wobble=lambda a, h: math.sin(a * 12) * 0.036)
    # The torso is a real bell, cracked down the front.
    torso = squash(glathe("BellBody", [(0.625, 0.82), (0.645, 0.87), (0.605, 0.95), (0.535, 1.10), (0.485, 1.32), (0.465, 1.56), (0.455, 1.72), (0.40, 1.84), (0.26, 1.93), (0.001, 1.95)], bronze, body, (0, 0, -0.03), segments=48), 0.82)
    lib.subdivide(torso, 1)
    for y, radius in ((0.90, 0.640), (1.03, 0.578), (1.66, 0.470), (1.74, 0.462)):
        lib.torus("BellRing%.2f" % y, radius, 0.020, brass, body, G(0, y, -0.03), segments=56).scale = (1, 0.83, 1)
    for index in range(9):
        angle = (index - 4) * 0.38
        lib.sphere("BellBoss%d" % index, 0.032, brass, body, G(math.sin(angle) * 0.545, 1.115, math.cos(angle) * 0.545 * 0.83 - 0.03))
    gtube("BellCrack", [(0.20, 1.62, 0.335), (0.12, 1.52, 0.372), (0.19, 1.42, 0.362), (0.08, 1.31, 0.392), (0.14, 1.20, 0.400)], [0.005, 0.020, 0.017, 0.019, 0.004], glow, body, 6)
    gtube("BellCrack2", [(0.12, 1.52, 0.372), (0.03, 1.47, 0.382), (-0.01, 1.40, 0.390)], [0.014, 0.011, 0.003], glow, body, 6)
    # Coils of bellrope cross the chest.
    for turn in range(3):
        d = turn * 0.062
        gtube("Rope%d" % turn, [(-0.42, 1.86 - d * 0.4, 0.10), (-0.30, 1.66 - d, 0.315), (-0.02, 1.34 - d, 0.425), (0.28, 1.08 - d, 0.44), (0.50, 0.94 - d * 0.6, 0.26)], [0.034] * 5, rope, body, 10)
    gtube("RopeTail", [(0.46, 0.92, 0.32), (0.52, 0.72, 0.36), (0.49, 0.50, 0.38)], [0.034, 0.034, 0.048], rope, body, 10)
    shell("Mantle1", [(0.56, 1.62), (0.50, 1.80), (0.22, 2.00)], robe_mat, body, 0.82, 0.032, segments=56, arc=TAU * 0.70, rotation=(0, math.pi, 0), wobble=lambda a, h: math.sin(a * 11) * 0.03)
    # Behind the hood's louvres something is listening.
    squash(glathe("HoodShape", [(0.22, 1.90), (0.265, 2.04), (0.262, 2.22), (0.205, 2.40), (0.10, 2.54), (0.001, 2.60)], robe_mat, head, segments=34), 1.02)
    lib.box("LouvreFrame", (0.36, 0.12, 0.34), bronze, head, G(0, 2.17, 0.215), bevel=0.04)
    lib.box("LouvreVoid", (0.275, 0.08, 0.255), dark, head, G(0, 2.17, 0.248), bevel=0.02)
    for index in range(4):
        lib.box("Louvre%d" % index, (0.27, 0.075, 0.014), iron, head, G(0, 2.265 - index * 0.066, 0.278), GR(0.55, 0, 0), bevel=0.004)
    for side in (-1, 1):
        lib.sphere("Eye%d" % side, 0.030, glow, head, G(side * 0.070, 2.200, 0.292), scale=(1.35, 0.5, 0.62))
    gtube("HoodCord", [(-0.22, 1.98, 0.14), (0, 1.90, 0.28), (0.22, 1.98, 0.14)], [0.026] * 3, rope, head, 8)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow = (side * 0.74, 1.34, 0.07)
        wrist = (0.76, 1.06, 0.20) if side == 1 else (-0.78, 1.10, 0.32)
        arm(tag, pivot, (side * 0.56, 1.69, -0.02), elbow, wrist, [0.185, 0.145, 0.115], robe_mat, slate)
        cap = glathe(tag + "Cap", [(0.235, -0.03), (0.245, 0.0), (0.205, 0.10), (0.175, 0.19), (0.08, 0.235), (0.001, 0.24)], bronze, pivot, (side * 0.585, 1.72, -0.02), (0, 0, -side * 0.38), segments=30, closed_bottom=False)
        lib.solidify(cap, 0.03)
        for index in range(4):
            at = Vector(elbow).lerp(Vector(wrist), 0.30 + index * 0.17)
            lib.torus("%sWrap%d" % (tag, index), 0.137 - index * 0.004, 0.020, rope, pivot, G(*at), GR(0.45, 0, 0.05 * (index % 2)))
        fist(tag, pivot, (wrist[0], wrist[1] - 0.08, wrist[2] + 0.05), 1.15, dark, side)
    gtube("BellRope", [(-0.78, 1.20, 0.39), (-0.78, 0.98, 0.42), (-0.83, 0.74, 0.50), (-0.84, 0.56, 0.54)], [0.028, 0.032, 0.030, 0.028], rope, right, 10)
    gtube("RopeSally", [(-0.79, 0.90, 0.445), (-0.825, 0.76, 0.495)], [0.050, 0.050], slate, right, 12)
    bell("WeightBell", 0.185, 0.27, brass, right, (-0.84, 0.26, 0.55))
    lib.sphere("WeightClapper", 0.062, iron, right, G(-0.84, 0.265, 0.55))
    lib.empty("Weight", right, G(-0.84, 0.30, 0.54))
    facing_ring("RopeRing", 0.145, 0.024, rope, left, (0.76, 0.94, 0.36), 0.3)
    facing_ring("RopeRing2", 0.125, 0.024, rope, left, (0.76, 0.91, 0.39), 0.1)
    finish(root, os.path.join(out_dir, "toller.glb"))
    return root


BUILDERS = {
    "cantor": cantor, "crown": crown, "veilwright": veilwright, "knellbearer": knellbearer,
    "abbess": abbess, "slagwright": slagwright, "toller": toller,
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
