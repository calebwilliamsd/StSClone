"""Build the clock, kiln, bellows and reef enemies.

Usage:
  blender -b --factory-startup -P art/blender/wardens.py -- <godot models dir> [preview dir] [name ...]

Named parts (Hands, Pendulum, GlazeTiles/Tile1-3, Neck, Mouth) sit where the
code-built models had them, because the stage drives them by name.
"""
import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import lib  # noqa: E402
from bosses import fist  # noqa: E402
from brutes import boots, bricks, ember_mat, thick_legs  # noqa: E402
from characters import G, GR, bell, finish, glathe, gtube, preview  # noqa: E402
from foes import arm, rig, rivets  # noqa: E402
from heroes import facing_ring, shell, squash  # noqa: E402

TAU = math.tau


def disc(name, radius, depth, mat, parent, at, bevel=0.012, segments=40):
    """A round plate that faces forward."""
    return lib.cylinder(name, radius, depth, mat, parent, G(*at), (math.pi / 2, 0, 0), segments=segments, bevel=bevel)


def clock(out_dir):
    """A belfry that walks, with its striking hammers for hands."""
    stone = lib.material("Stone", "#8c8592", 0.9)
    stone_dark = lib.material("DarkStone", "#4a4656", 0.92)
    slate = lib.material("Midnight", "#34324a", 0.8)
    iron = lib.material("Iron", "#43424c", 0.5, 0.8)
    brass = lib.material("Brass", "#c79a55", 0.35, 0.85)
    face = lib.material("Parchment", "#d8ceb2", 0.6)
    void = lib.material("DarkLeather", "#14121c", 0.95)
    glow = lib.material("LampGlow", "#ffe2a0", 0.2, 0.0, "#ffb84e", 5.0)
    root, body, head, left, right = rig("BelfryClock", (0, 2.06, 0), (0.46, 1.86, 0.02))
    for side in (-1, 1):
        step = side * 0.07
        for block, (y, w, h) in enumerate(((0.66, 0.27, 0.22), (0.43, 0.29, 0.22), (0.22, 0.31, 0.18))):
            lib.box("Leg%d_%d" % (side, block), (w, w * 1.15, h), stone if block % 2 else stone_dark, body, G(side * (0.23 + block * 0.02), y, step * block * 0.5), (0, 0, side * 0.05 * block), bevel=0.03)
        lib.box("Foot%d" % side, (0.37, 0.52, 0.14), stone, body, G(side * 0.28, 0.07, step + 0.06), bevel=0.04)
        lib.torus("KneeBand%d" % side, 0.195, 0.022, iron, body, G(side * 0.25, 0.545, step * 0.5), segments=24)
    # Courses of masonry with proud corner stones.
    lib.box("Shaft", (0.66, 0.52, 1.16), stone_dark, body, G(0, 1.37, 0), bevel=0.02)
    for row in range(7):
        y = 0.86 + row * 0.165
        for side in (-1, 1):
            deep = 0.24 if row % 2 else 0.17
            for z in (-1, 1):
                lib.box("Quoin%d_%d_%d" % (row, side, z), (deep, 0.15, 0.148), stone, body, G(side * (0.365 - deep * 0.5 + 0.015), y, z * 0.235), bevel=0.022)
            lib.box("Side%d_%d" % (row, side), (0.06, 0.28, 0.148), stone if row % 2 else stone_dark, body, G(side * 0.345, y, 0), bevel=0.018)
    for y, w, h, mat in ((0.79, 0.84, 0.09, stone), (1.97, 0.86, 0.07, stone), (2.04, 0.94, 0.07, slate)):
        lib.box("Cornice%.2f" % y, (w, w * 0.80, h), mat, body, G(0, y, 0), bevel=0.025)
    # The pendulum case: an arched opening with a lit back.
    arch = [(-0.17, -0.42), (0.17, -0.42), (0.17, 0.24), (0.12, 0.35), (0.0, 0.41), (-0.12, 0.35), (-0.17, 0.24)]
    lib.plate("CaseFrame", [(x * 1.28, y * 1.11) for x, y in arch], 0.09, brass, body, G(0, 1.36, 0.265), bevel=0.02)
    lib.plate("CaseVoid", arch, 0.06, void, body, G(0, 1.36, 0.290), bevel=0.008)
    for index in range(3):
        lib.cylinder("Weight%d" % index, 0.026, 0.16 + index * 0.03, brass, body, G((index - 1) * 0.095, 1.10 - (index % 2) * 0.06, 0.318), segments=14)
        gtube("WeightChain%d" % index, [((index - 1) * 0.095, 1.18, 0.318), ((index - 1) * 0.095, 1.68, 0.318)], [0.005, 0.005], iron, body, 6)
    pendulum = lib.empty("Pendulum", body, G(0, 1.68, 0.345))
    gtube("Rod", [(0, 1.68, 0.345), (0, 1.14, 0.345)], [0.011, 0.011], brass, pendulum, 8)
    disc("Bob", 0.085, 0.030, brass, pendulum, (0, 1.10, 0.350))
    disc("BobEye", 0.034, 0.016, glow, pendulum, (0, 1.10, 0.370), 0.004, 20)

    lib.box("HeadBlock", (0.80, 0.60, 0.68), stone_dark, head, G(0, 2.42, 0), bevel=0.04)
    for side in (-1, 1):
        for row in range(4):
            deep = 0.15 if row % 2 else 0.10
            lib.box("HeadQuoin%d_%d" % (side, row), (deep, 0.14, 0.150), stone, head, G(side * (0.415 - deep * 0.5), 2.165 + row * 0.168, 0.265), bevel=0.02)
        # Side louvres where the sound gets out.
        for index in range(4):
            lib.box("Louvre%d_%d" % (side, index), (0.05, 0.34, 0.035), slate, head, G(side * 0.415, 2.28 + index * 0.085, -0.02), (0, side * 0.5, 0), bevel=0.008)
    disc("DialRim", 0.335, 0.10, brass, head, (0, 2.42, 0.315), 0.025, 48)
    disc("Dial", 0.288, 0.06, face, head, (0, 2.42, 0.345), 0.008, 48)
    facing_ring("DialLine", 0.185, 0.007, iron, head, (0, 2.42, 0.377))
    for hour in range(12):
        angle = hour * TAU / 12
        long = hour % 3 == 0
        lib.box("Hour%d" % hour, (0.030 if long else 0.017, 0.012, 0.070 if long else 0.045), iron, head, G(math.sin(angle) * 0.238, 2.42 + math.cos(angle) * 0.238, 0.379), (0, angle, 0), bevel=0.004)
    # Two slanted eye slits and a cracked smile in the plaster.
    for side in (-1, 1):
        lib.plate("Eye%d" % side, [(-0.058, -0.004), (0.050, -0.026), (0.058, 0.006), (-0.050, 0.030)] if side == 1 else [(-0.050, -0.026), (0.058, -0.004), (0.050, 0.030), (-0.058, 0.006)],
                  0.016, glow, head, G(side * 0.098, 2.465, 0.381), bevel=0.003)
    gtube("Crack", [(-0.13, 2.30, 0.378), (-0.06, 2.32, 0.378), (0.01, 2.285, 0.378), (0.07, 2.315, 0.378), (0.14, 2.29, 0.378)], [0.004, 0.008, 0.009, 0.008, 0.004], void, head, 6)
    hands = lib.empty("Hands", head, G(0, 2.42, 0.395))
    lib.plate("Long", [(-0.016, -0.05), (0.016, -0.05), (0.024, 0.13), (0.0, 0.225), (-0.024, 0.13)], 0.014, iron, hands, G(0, 2.42, 0.397), bevel=0.004)
    lib.plate("Short", [(-0.016, -0.04), (0.016, -0.04), (0.026, 0.08), (0.0, 0.145), (-0.026, 0.08)], 0.014, iron, hands, G(0, 2.42, 0.408), (0, math.pi / 2, 0), bevel=0.004)
    disc("Boss", 0.030, 0.030, brass, hands, (0, 2.42, 0.412), 0.006, 18)
    lib.box("Eave", (0.98, 0.78, 0.07), stone, head, G(0, 2.79, 0), bevel=0.025)
    for x in (-1, 1):
        for z in (-1, 1):
            gtube("Post%d_%d" % (x, z), [(x * 0.30, 2.80, z * 0.23), (x * 0.30, 3.14, z * 0.23)], [0.040, 0.034], stone, head, 12)
            gtube("Finial%d_%d" % (x, z), [(x * 0.43, 2.81, z * 0.33), (x * 0.43, 2.92, z * 0.33), (x * 0.43, 3.02, z * 0.33)], [0.045, 0.030, 0.003], slate, head, 8)
    bell("LanternBell", 0.155, 0.23, brass, head, (0, 2.85, 0))
    lib.sphere("Clapper", 0.035, glow, head, G(0, 2.845, 0))
    spire = lib.lathe("Spire", [(0.50, 3.12), (0.46, 3.17), (0.30, 3.32), (0.13, 3.58), (0.001, 3.86)], slate, head, 4, rotation=(0, 0, math.pi / 4), smooth_shade=False)
    spire.scale = (1, 0.86, 1)
    lib.box("SpireBase", (0.76, 0.62, 0.055), stone, head, G(0, 3.135, 0), bevel=0.02)
    gtube("Vane", [(0, 3.80, 0), (0, 4.03, 0)], [0.012, 0.008], brass, head, 8)
    lib.sphere("VaneBall", 0.035, brass, head, G(0, 3.88, 0))
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        disc(tag + "Gear", 0.185, 0.07, brass, pivot, (side * 0.50, 1.86, 0.02))
        for tooth in range(10):
            angle = tooth * TAU / 10
            lib.box("%sTooth%d" % (tag, tooth), (0.055, 0.065, 0.055), brass, pivot, G(side * 0.50 + math.sin(angle) * 0.200, 1.86 + math.cos(angle) * 0.200, 0.02), (0, angle, 0), bevel=0.01)
        disc(tag + "GearHub", 0.075, 0.11, iron, pivot, (side * 0.50, 1.86, 0.02))
        elbow, wrist = (side * 0.66, 1.47, 0.08), (side * 0.62, 1.12, 0.26)
        arm(tag, pivot, (side * 0.54, 1.82, 0.02), elbow, wrist, (0.075, 0.066, 0.060), iron, iron)
        lib.torus(tag + "Cuff", 0.072, 0.020, brass, pivot, G(*wrist), GR(0.5, 0, 0), segments=20)
        gtube(tag + "Haft", [(side * 0.62, 1.20, 0.22), (side * 0.60, 0.94, 0.34)], [0.040, 0.040], brass, pivot, 12)
        lib.cylinder(tag + "Maul", 0.125, 0.38, iron, pivot, G(side * 0.60, 0.88, 0.37), (math.pi / 2, 0, 0), segments=8, bevel=0.028)
        for z in (0.205, 0.535):
            disc("%sMaulBand%.2f" % (tag, z), 0.138, 0.045, brass, pivot, (side * 0.60, 0.88, z), 0.012, 24)
    finish(root, os.path.join(out_dir, "clock.glb"))
    return root


def bellows(out_dir, variant):
    """A forge bellows on four iron legs that breathes fire or ash."""
    wood = lib.material("Bark", ["#86502f", "#5c5560"][variant], 0.8)
    wood_dark = lib.material("DarkLeather", ["#4a2a1e", "#33303c"][variant], 0.88)
    hide = lib.material("Leather", ["#a14a30", "#6f6878"][variant], 0.85)
    hide_dark = lib.material("Wine", ["#5c2420", "#3e3a4a"][variant], 0.9)
    iron = lib.material("Iron", "#4b4850", 0.5, 0.8)
    brass = lib.material("Brass" if variant == 0 else "Steel", ["#d09a4e", "#9a98a8"][variant], 0.36, 0.8)
    fire = ember_mat() if variant == 0 else lib.material("AshGlow", "#fff0d8", 0.3, 0.0, "#ffc98a", 4.0)
    root, body, head, left, right = rig(["EmberBellows", "AshBellows"][variant], (0, 1.12, 0.46), (0.36, 1.00, 0.36))
    for side in (-1, 1):
        gtube("Hind%d" % side, [(side * 0.32, 0.74, -0.34), (side * 0.46, 0.46, -0.50), (side * 0.40, 0.10, -0.40)], [0.085, 0.060, 0.050], iron, body, 14)
        lib.sphere("HindKnee%d" % side, 0.078, brass, body, G(side * 0.46, 0.46, -0.50))
        lib.sphere("HindFoot%d" % side, 0.105, iron, body, G(side * 0.40, 0.06, -0.36), scale=(1, 1.4, 0.6))
    # A teardrop pair of boards with a pleated bag between them.
    outline = [(0.0, 0.66), (0.15, 0.62), (0.30, 0.40), (0.43, 0.10), (0.46, -0.20), (0.38, -0.46), (0.18, -0.60), (0.0, -0.63), (-0.18, -0.60), (-0.38, -0.46), (-0.46, -0.20), (-0.43, 0.10), (-0.30, 0.40), (-0.15, 0.62)]

    def board(name, y, tilt, mat, scale, thick):
        # Outline y is depth (+Z front); laid flat it needs a quarter turn.
        return lib.plate(name, [(x * scale, z * scale) for x, z in outline], thick, mat, body, G(0, y, 0), (math.pi / 2 - tilt, 0, 0), bevel=0.025)
    board("LowBoard", 0.74, 0.0, wood, 1.0, 0.085)
    board("LowTrim", 0.69, 0.0, wood_dark, 0.90, 0.05)
    for index in range(7):
        t = index / 6.0
        board("Pleat%d" % index, 0.815 + t * 0.62, t * 0.17, hide if index % 2 == 0 else hide_dark, (0.93 if index % 2 == 0 else 0.74) - 0.02 * t, 0.105)
    board("TopBoard", 1.52, 0.19, wood, 1.02, 0.085)
    board("TopTrim", 1.57, 0.19, wood_dark, 0.72, 0.05)
    for side in (-1, 1):
        gtube("Strap%d" % side, [(side * 0.24, 1.45, 0.46), (side * 0.30, 1.585, 0.02), (side * 0.26, 1.64, -0.48)], [0.024, 0.026, 0.024], brass, body, 10)
        rivets("StrapStud%d_" % side, [(side * 0.275, 1.545, 0.25), (side * 0.31, 1.615, -0.05), (side * 0.29, 1.665, -0.32)], 0.030, brass, body)
    # The coal hopper rides on its back like a saddle.
    lib.box("Hopper", (0.50, 0.42, 0.22), iron, body, G(0, 1.75, -0.16), GR(0.19, 0, 0), bevel=0.04)
    lib.box("HopperRim", (0.57, 0.49, 0.055), brass, body, G(0, 1.865, -0.14), GR(0.19, 0, 0), bevel=0.02)
    for index in range(9):
        lib.sphere("Coal%d" % index, 0.085 - (index % 3) * 0.012, fire if index % 2 == 0 else wood_dark, body, G((index % 3 - 1) * 0.145, 1.90 + (0.05 if index == 4 else 0.0), -0.27 + (index // 3) * 0.115), segments=8, rings=5)
    for index in range(3):
        lib.box("HopperVent%d" % index, (0.075, 0.03, 0.10), fire, body, G((index - 1) * 0.14, 1.705, 0.062), GR(0.19, 0, 0), bevel=0.01)
    # Snout, brass collar and a pair of hot eyes under iron lids.
    glathe("Collar", [(0.001, -0.02), (0.235, 0.0), (0.245, 0.08), (0.17, 0.17), (0.13, 0.20)], iron, head, (0, 1.10, 0.46), (math.pi / 2, 0, 0), segments=28)
    gtube("Snout", [(0, 1.10, 0.58), (0, 1.07, 0.80), (0, 1.00, 1.04), (0, 0.985, 1.12)], [0.145, 0.095, 0.066, 0.096], iron, head, 22)
    for at, r in (((0, 1.085, 0.70), 0.130), ((0, 1.03, 0.94), 0.086)):
        lib.torus("SnoutBand%.2f" % at[2], r, 0.021, brass, head, G(*at), (math.pi / 2 - 0.2, 0, 0), segments=28)
    lib.sphere("Breath", 0.072, fire, head, G(0, 0.985, 1.115), scale=(1, 0.5, 1))
    for side in (-1, 1):
        lib.sphere("EyeSocket%d" % side, 0.082, wood_dark, head, G(side * 0.135, 1.265, 0.535))
        lib.sphere("Eye%d" % side, 0.052, fire, head, G(side * 0.140, 1.262, 0.585))
        lib.box("Lid%d" % side, (0.17, 0.13, 0.04), iron, head, G(side * 0.137, 1.325, 0.565), GR(0.25, 0, -side * 0.32), bevel=0.014)
        gtube("Horn%d" % side, [(side * 0.20, 1.33, 0.48), (side * 0.36, 1.44, 0.44), (side * 0.42, 1.60, 0.50)], [0.045, 0.034, 0.005], brass, head, 10)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.56, 0.66, 0.44), (side * 0.47, 0.22, 0.60)
        arm(tag, pivot, (side * 0.37, 0.96, 0.34), elbow, wrist, (0.095, 0.072, 0.066), wood, iron)
        lib.torus(tag + "Band", 0.078, 0.020, brass, pivot, G(side * 0.53, 0.50, 0.50), GR(0.35, 0, side * 0.2), segments=20)
        lib.sphere(tag + "Hoof", 0.125, iron, pivot, G(side * 0.46, 0.085, 0.64), scale=(1, 1.35, 0.68))
        for toe in (-1, 1):
            gtube("%sToe%d" % (tag, toe), [(side * 0.46 + toe * 0.06, 0.08, 0.76), (side * 0.46 + toe * 0.075, 0.02, 0.88)], [0.046, 0.008], brass, pivot, 8)
    finish(root, os.path.join(out_dir, "bellows%d.glb" % variant))
    return root


def matron(out_dir):
    """A porcelain matriarch around an open kiln. Three glazed plates guard it."""
    ivory = lib.material("Ceramic", "#e6d9c4", 0.4)
    ivory_dark = lib.material("CeramicDark", "#a8927f", 0.6)
    blush = lib.material("Parchment", "#cf9f98", 0.5)
    wine = lib.material("Wine", "#7d3140", 0.82)
    wine_dark = lib.material("BrickDark", "#471f2c", 0.9)
    gold = lib.material("Brass", "#d8ac62", 0.35, 0.8)
    iron = lib.material("Iron", "#49424c", 0.5, 0.75)
    void = lib.material("DarkLeather", "#1d1218", 0.95)
    fire = ember_mat()
    root, body, head, left, right = rig("KilnMatron", (0, 2.46, 0), (0.47, 2.20, 0.0))
    # A bell skirt of overlapping porcelain petals, cracked with heat.
    shell("SkirtCore", [(0.60, 0.06), (0.53, 0.35), (0.41, 0.80), (0.30, 1.16)], wine_dark, body, 0.86, 0.03, segments=48)
    for row, (count, low, high, r_low, r_high, mat) in enumerate(((14, 0.03, 0.56, 0.68, 0.53, ivory), (12, 0.40, 0.90, 0.575, 0.43, wine), (10, 0.74, 1.20, 0.46, 0.33, ivory))):
        for index in range(count):
            angle = (index + (0.5 if row % 2 else 0)) * TAU / count
            s, c = math.sin(angle), math.cos(angle)
            width = TAU * r_low / count * 0.50
            lean = math.atan2(r_low - r_high, high - low)
            mid = (r_low + r_high) * 0.5
            half = (high - low) * 0.5
            lib.plate("Petal%d_%d" % (row, index), [(-width * 0.72, half), (width * 0.72, half), (width, -half * 0.35), (width * 0.62, -half * 0.82), (0, -half), (-width * 0.62, -half * 0.82), (-width, -half * 0.35)],
                      0.035, mat if row != 0 or index % 3 else ivory_dark, body, G(s * mid, (low + high) * 0.5, c * mid * 0.86), (-lean, 0, angle), bevel=0.014)
            lib.sphere("PetalStud%d_%d" % (row, index), 0.021, gold, body, G(s * (r_high + 0.055), high - 0.07, c * (r_high + 0.055) * 0.86), segments=10, rings=6)
    lib.torus("SkirtGlow", 0.60, 0.020, fire, body, G(0, 0.045, 0), segments=48).scale = (1, 0.86, 1)
    lib.torus("Waist", 0.335, 0.045, gold, body, G(0, 1.19, 0), segments=40).scale = (1, 0.84, 1)
    # The kiln chest, open at the front onto the fire.
    squash(glathe("Chest", [(0.30, 1.16), (0.40, 1.36), (0.475, 1.70), (0.485, 2.00), (0.40, 2.22), (0.20, 2.36), (0.001, 2.38)], wine, body, segments=40), 0.66)
    chest = [(-0.36, -0.50), (0.36, -0.50), (0.45, 0.10), (0.37, 0.38), (0.0, 0.47), (-0.37, 0.38), (-0.45, 0.10)]
    lib.plate("ChestFrame", chest, 0.12, iron, body, G(0, 1.72, 0.245), bevel=0.035)
    lib.plate("ChestVoid", [(x * 0.90, y * 0.90) for x, y in chest], 0.05, void, body, G(0, 1.72, 0.300), bevel=0.01)
    for index, seam in enumerate((((-0.30, 1.33), (-0.14, 1.62), (-0.26, 1.98)), ((0.02, 1.30), (0.10, 1.70), (-0.02, 2.08)), ((0.29, 1.34), (0.20, 1.66), (0.31, 1.98)), ((-0.14, 1.62), (0.10, 1.70), (0.20, 1.66)))):
        gtube("Fissure%d" % index, [(x, y, 0.328) for x, y in seam], [0.020, 0.032, 0.016], fire, body, 8)
    for y, w in ((1.225, 0.33), (2.12, 0.36)):
        gtube("Rail%.2f" % y, [(-w, y, 0.315), (0, y - 0.012, 0.345), (w, y, 0.315)], [0.026, 0.030, 0.026], gold, body, 12)
    tiles = lib.empty("GlazeTiles", body, (0, 0, 0))
    for index in range(3):
        tile = lib.empty("Tile%d" % (index + 1), tiles, (0, 0, 0))
        x = (index - 1) * 0.262
        y = 1.71 + (0.05 if index == 1 else -0.02)
        turn = (index - 1) * 0.20
        z = 0.385 if index == 1 else 0.355
        form = [(-0.095, 0.37), (0.095, 0.37), (0.128, 0.18), (0.112, -0.28), (0.0, -0.40), (-0.112, -0.28), (-0.128, 0.18)]
        lib.plate("Edge%d" % index, [(px * 1.07, py * 1.035) for px, py in form], 0.040, gold, tile, G(x, y, z - 0.008), (0, 0, turn), bevel=0.012)
        lib.plate("Glaze%d" % index, form, 0.052, blush if index == 1 else ivory, tile, G(x, y, z), (0, 0, turn), bevel=0.018)
        n = Vector((math.sin(turn), 0, math.cos(turn)))
        at = Vector((x, y, z)) + n * 0.032
        # A painted flame in gold with a lit heart.
        lib.plate("Motif%d" % index, [(0, 0.15), (0.050, 0.02), (0.030, -0.09), (0, -0.13), (-0.030, -0.09), (-0.050, 0.02)], 0.014, gold, tile, G(*at), (0, 0, turn), bevel=0.004)
        lib.plate("Heart%d" % index, [(0, 0.055), (0.020, 0.0), (0, -0.055), (-0.020, 0.0)], 0.014, fire, tile, G(*(at + n * 0.010)), (0, 0, turn), bevel=0.003)
    glathe("Ruff", [(0.17, 2.33), (0.29, 2.39), (0.31, 2.42), (0.16, 2.43)], ivory, body, segments=40, wobble=lambda a, h: 0.022 * math.sin(a * 14) if h > 2.35 else 0.0)

    glathe("Neck", [(0.105, 2.36), (0.085, 2.46), (0.10, 2.54)], iron, head, segments=20)
    lib.sphere("Skull", 0.205, wine_dark, head, G(0, 2.70, -0.03), scale=(0.95, 0.95, 1.15))
    mask = lib.sphere("Mask", 0.192, ivory, head, G(0, 2.69, 0.045), scale=(0.90, 0.80, 1.24), segments=36, rings=24)
    lib.subdivide(mask, 1)
    for side in (-1, 1):
        lib.plate("Socket%d" % side, [(-0.058, -0.004), (0.0, -0.024), (0.056, -0.002), (0.0, 0.017)], 0.02, void, head, G(side * 0.072, 2.715, 0.196), (0, side * -0.10, side * 0.36), bevel=0.004)
        lib.sphere("Eye%d" % side, 0.016, fire, head, G(side * 0.070, 2.713, 0.206), scale=(1.8, 0.6, 0.6))
        gtube("Brow%d" % side, [(side * 0.022, 2.755, 0.205), (side * 0.075, 2.782, 0.192), (side * 0.132, 2.762, 0.150)], [0.005, 0.009, 0.003], gold, head, 8)
        lib.sphere("Rouge%d" % side, 0.026, blush, head, G(side * 0.098, 2.655, 0.168), scale=(1, 0.5, 1))
        gtube("Tear%d" % side, [(side * 0.072, 2.69, 0.203), (side * 0.076, 2.62, 0.190)], [0.006, 0.003], gold, head, 6)
        lib.sphere("Earring%d" % side, 0.036, gold, head, G(side * 0.186, 2.585, 0.03), scale=(0.8, 0.8, 1.3))
    gtube("Nose", [(0, 2.725, 0.200), (0, 2.665, 0.222), (0, 2.650, 0.205)], [0.009, 0.015, 0.008], ivory, head, 8)
    lib.sphere("Lips", 0.026, wine, head, G(0, 2.588, 0.183), scale=(1.1, 0.5, 0.55))
    # A scalloped porcelain halo behind the mask.
    for index in range(9):
        angle = (index - 4) * 0.31
        long = 0.40 - abs(index - 4) * 0.012
        s, c = math.sin(angle), math.cos(angle)
        mid = 0.20 + long * 0.5
        lib.plate("Leaf%d" % index, [(-0.050, -long * 0.5), (0.050, -long * 0.5), (0.094, long * 0.18), (0.076, long * 0.40), (0.0, long * 0.5), (-0.076, long * 0.40), (-0.094, long * 0.18)],
                  0.030, ivory, head, G(s * mid, 2.72 + c * mid, -0.12 - 0.02 * (index % 2)), (0.10, angle, 0), bevel=0.012)
        gtube("LeafRib%d" % index, [(s * 0.22, 2.72 + c * 0.22, -0.095), (s * (mid + long * 0.34), 2.72 + c * (mid + long * 0.34), -0.095 - 0.012)], [0.014, 0.005], gold, head, 8)
        lib.sphere("LeafTip%d" % index, 0.027, fire if index % 2 == 0 else gold, head, G(s * (0.22 + long), 2.72 + c * (0.22 + long), -0.15), segments=12, rings=8)
    glathe("Tiara", [(0.185, 2.84), (0.200, 2.87), (0.175, 2.92)], gold, head, (0, 0, -0.02), segments=36)

    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        puff = glathe(tag + "Puff", [(0.10, -0.20), (0.20, -0.10), (0.225, 0.02), (0.17, 0.13), (0.001, 0.17)], wine, pivot, (side * 0.56, 2.16, 0.0), (0, 0, side * 0.30), segments=32, wobble=lambda a, h: 0.012 * math.sin(a * 10))
        lib.subdivide(puff, 1)
        for index in range(3):
            lib.plate("%sPauldron%d" % (tag, index), [(-0.10, 0.07), (0.10, 0.07), (0.125, -0.03), (0.0, -0.11), (-0.125, -0.03)], 0.028, ivory, pivot,
                      G(side * (0.66 + 0.03 * index), 2.27 - index * 0.085, 0.10 - index * 0.02), (-0.5, side * 0.35, side * 0.85), bevel=0.011)
        elbow, wrist = (side * 0.76, 1.80, 0.08), (side * 0.70, 1.47, 0.30)
        arm(tag, pivot, (side * 0.60, 2.10, 0.0), elbow, wrist, (0.090, 0.074, 0.062), iron, ivory)
        lib.torus(tag + "ElbowFire", 0.076, 0.017, fire, pivot, G(*elbow), GR(0.4, 0, side * 0.2), segments=20)
        lib.torus(tag + "Bracelet", 0.072, 0.019, gold, pivot, G(side * 0.715, 1.54, 0.25), GR(0.8, 0, 0), segments=20)
        fist(tag, pivot, (side * 0.69, 1.42, 0.34), 0.80, ivory, side)
    # Left: an open porcelain fan. Right: a glazing needle with a molten tip.
    for index in range(7):
        angle = (index - 3) * 0.30 + 0.12
        s, c = math.sin(angle), math.cos(angle)
        lib.plate("Fan%d" % index, [(-0.016, 0.02), (0.016, 0.02), (0.082, 0.40), (0.052, 0.49), (0.0, 0.46), (-0.052, 0.49), (-0.082, 0.40)], 0.020, ivory if index % 2 == 0 else blush, left,
                  G(0.69, 1.42, 0.425 + 0.006 * (index % 2)), (0.12, angle, 0), bevel=0.006)
        gtube("FanRib%d" % index, [(0.69, 1.42, 0.445), (0.69 + s * 0.43, 1.42 + c * 0.43, 0.392)], [0.010, 0.006], gold, left, 6)
    lib.sphere("FanPin", 0.035, gold, left, G(0.69, 1.42, 0.455))
    gtube("Needle", [(-0.69, 1.72, 0.28), (-0.69, 1.42, 0.40), (-0.69, 0.86, 0.60)], [0.020, 0.030, 0.036], gold, right, 14)
    facing_ring("NeedleEye", 0.055, 0.014, gold, right, (-0.69, 1.775, 0.265))
    glathe("NeedleCup", [(0.040, -0.06), (0.092, 0.0), (0.098, 0.08), (0.050, 0.14)], ivory, right, (-0.69, 0.80, 0.625), (-0.35, 0, 0), segments=24)
    gtube("NeedleTip", [(-0.69, 0.80, 0.625), (-0.69, 0.66, 0.675), (-0.69, 0.46, 0.745)], [0.062, 0.044, 0.003], fire, right, 14)
    finish(root, os.path.join(out_dir, "matron.glb"))
    return root


def shellback(out_dir):
    """A squat reef tortoise on two legs, carrying its own garden."""
    hide = lib.material("Skin", "#5f8378", 0.75)
    hide_dark = lib.material("Midnight", "#2c4643", 0.85)
    belly = lib.material("Parchment", "#b9b08a", 0.8)
    shell_mat = lib.material("Bark", "#9a7b54", 0.65)
    shell_rim = lib.material("Barnacle", "#d8c9a2", 0.75)
    coral = lib.material("Coral", "#dd6f5e", 0.7)
    coral_pale = lib.material("CoralPale", "#eba876", 0.7)
    dark = lib.material("DarkLeather", "#141d1e", 0.9)
    glow = lib.material("EyeGlow", "#ffe39a", 0.2, 0.0, "#ffbc45", 5.0)
    root, body, head, left, right = rig("Shellback", (0, 1.26, 0.30), (0.46, 1.26, 0.08))
    for side in (-1, 1):
        step = side * 0.07
        gtube("Leg%d" % side, [(side * 0.24, 0.66, 0.0), (side * 0.32, 0.38, 0.10 + step), (side * 0.30, 0.12, 0.06 + step)], [0.195, 0.165, 0.150], hide, body, 18)
        lib.sphere("Foot%d" % side, 0.185, hide_dark, body, G(side * 0.31, 0.085, 0.13 + step), scale=(1, 1.35, 0.55))
        for toe in range(3):
            x = side * 0.31 + (toe - 1) * 0.105
            gtube("Toe%d_%d" % (side, toe), [(x, 0.075, 0.30 + step), (x * 1.02, 0.02, 0.42 + step)], [0.048, 0.008], shell_rim, body, 8)
    squash(glathe("Trunk", [(0.22, 0.46), (0.40, 0.62), (0.46, 0.92), (0.40, 1.20), (0.24, 1.38), (0.001, 1.42)], hide, body, (0, 0, 0.02), segments=32), 0.84)
    for index, (y, w) in enumerate(((0.63, 0.27), (0.79, 0.34), (0.95, 0.36), (1.11, 0.31))):
        lib.sphere("Scute%d" % index, 0.5, belly, body, G(0, y, 0.275), scale=(w * 1.5, 0.26, 0.165), segments=26, rings=10)
    # The shell: a leaning dome with hexagonal plates and a rim of knobs.
    centre, tilt = Vector((0, 1.16, -0.16)), -0.42

    def on_shell(theta, phi, lift=0.0):
        r = Vector((0.70 + lift, 0.64 + lift, 0.66 + lift))
        p = Vector((math.sin(theta) * math.sin(phi) * r.x, math.cos(phi) * r.y, math.cos(theta) * math.sin(phi) * r.z))
        return centre + Vector((p.x, p.y * math.cos(tilt) - p.z * math.sin(tilt), p.y * math.sin(tilt) + p.z * math.cos(tilt)))
    dome = glathe("Dome", [(0.70, -0.10), (0.715, 0.0), (0.665, 0.22), (0.53, 0.42), (0.29, 0.585), (0.001, 0.64)], shell_mat, body, tuple(centre), (tilt, 0, 0), segments=44)
    squash(dome, 0.94)
    plates = [(0, 0.0, 0.215)] + [(i * TAU / 6, 0.62, 0.195) for i in range(6)] + [((i + 0.5) * TAU / 11, 1.12, 0.165) for i in range(11)]
    for index, (theta, phi, size) in enumerate(plates):
        at = on_shell(theta, phi, 0.005)
        out = (on_shell(theta, phi, 0.2) - at).normalized()
        turn = Vector(G(*out)).to_track_quat("Z", "Y").to_euler()
        lib.lathe("Plate%d" % index, [(size, -0.03), (size * 0.94, 0.025), (size * 0.60, 0.055), (size * 0.18, 0.095), (0.001, 0.10)], shell_rim if index % 4 == 0 else shell_mat, body, 6, G(*at), turn, smooth_shade=False)
    for index in range(18):
        at = on_shell(index * TAU / 18, math.pi / 2 + 0.12, 0.015)
        lib.sphere("Rim%d" % index, 0.080, shell_rim, body, G(*at), scale=(1, 1, 0.85), segments=14, rings=8)
    # Coral grows in three clumps on the crest.
    for clump, (theta, phi, size) in enumerate(((0.5, 0.18, 1.0), (-1.4, 0.55, 0.8), (1.9, 0.62, 0.75))):
        base = on_shell(theta, phi, 0.04)
        for branch in range(5):
            angle = branch * TAU / 5 + clump
            lean = Vector((math.sin(angle) * 0.13, 0.0, math.cos(angle) * 0.13)) * size
            mid = base + lean * 0.7 + Vector((0, 0.13 * size, 0))
            tip = base + lean * 1.25 + Vector((0, (0.28 + 0.05 * (branch % 3)) * size, 0))
            gtube("Coral%d_%d" % (clump, branch), [tuple(base), tuple(mid), tuple(tip)], [0.042 * size, 0.034 * size, 0.026 * size], coral if clump != 1 else coral_pale, body, 8)
            lib.sphere("CoralTip%d_%d" % (clump, branch), 0.036 * size, coral_pale if clump != 1 else coral, body, G(*tip), segments=10, rings=6)
            side_tip = mid + Vector((math.sin(angle + 1.2) * 0.10, 0.09, math.cos(angle + 1.2) * 0.10)) * size
            gtube("CoralFork%d_%d" % (clump, branch), [tuple(mid), tuple(side_tip)], [0.026 * size, 0.018 * size], coral if clump != 1 else coral_pale, body, 7)

    gtube("Neck", [(0, 1.18, 0.22), (0, 1.27, 0.38), (0, 1.36, 0.46)], [0.185, 0.150, 0.135], hide, head, 18)
    skull = lib.sphere("Skull", 0.185, hide, head, G(0, 1.42, 0.52), scale=(0.98, 1.12, 0.88))
    lib.subdivide(skull, 1)
    gtube("BeakTop", [(0, 1.44, 0.62), (0, 1.425, 0.74), (0, 1.345, 0.80)], [0.115, 0.075, 0.010], shell_rim, head, 16)
    gtube("BeakLow", [(0, 1.335, 0.60), (0, 1.325, 0.69), (0, 1.335, 0.74)], [0.095, 0.060, 0.012], shell_rim, head, 14)
    gtube("MouthLine", [(-0.11, 1.385, 0.62), (0, 1.375, 0.735), (0.11, 1.385, 0.62)], [0.008, 0.010, 0.008], dark, head, 8)
    for side in (-1, 1):
        lib.sphere("Socket%d" % side, 0.056, dark, head, G(side * 0.118, 1.485, 0.612))
        lib.sphere("Eye%d" % side, 0.037, glow, head, G(side * 0.126, 1.485, 0.640))
        lib.box("Brow%d" % side, (0.15, 0.13, 0.05), hide_dark, head, G(side * 0.112, 1.545, 0.605), GR(0.12, 0, -side * 0.34), bevel=0.02)
    for index in range(3):
        gtube("Crest%d" % index, [(0, 1.56 - index * 0.02, 0.52 - index * 0.09), (0, 1.66 - index * 0.04, 0.46 - index * 0.10)], [0.042, 0.004], coral, head, 8)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.68, 0.94, 0.20), (side * 0.60, 0.66, 0.42)
        arm(tag, pivot, (side * 0.47, 1.22, 0.10), elbow, wrist, (0.155, 0.135, 0.150), hide, hide)
        for index in range(3):
            t = index / 2.0
            at = Vector(elbow).lerp(Vector(wrist), 0.05 + t * 0.8)
            lib.sphere("%sGuard%d" % (tag, index), 0.155, shell_mat if index % 2 else shell_rim, pivot, G(at.x + side * 0.065, at.y + 0.045, at.z + 0.035), scale=(0.85, 1.0, 0.62))
        lib.sphere(tag + "Fist", 0.165, hide_dark, pivot, G(side * 0.58, 0.57, 0.49), scale=(1, 1.05, 0.95))
        for claw in range(3):
            x = side * 0.58 + (claw - 1) * 0.095
            gtube("%sClaw%d" % (tag, claw), [(x, 0.56, 0.60), (x, 0.50, 0.71), (x, 0.40, 0.73)], [0.048, 0.036, 0.004], shell_rim, pivot, 8)
    finish(root, os.path.join(out_dir, "shellback.glb"))
    return root


def darter(out_dir):
    """A needle-nosed reef fish that stands on its coiled tail."""
    scales = lib.material("Teal", "#2f8fae", 0.4, 0.2)
    scales_dark = lib.material("Indigo", "#1c4c68", 0.5, 0.2)
    belly = lib.material("Ceramic", "#e2ead8", 0.5)
    fin = lib.material("GoldSilk", "#f0a53c", 0.55)
    dark = lib.material("DarkLeather", "#0c1418", 0.4)
    glow = lib.material("EyeGlow", "#f7ffd0", 0.2, 0.0, "#ffd65a", 4.0)
    root, body, head, left, right = rig("ReefDarter", (0, 1.42, 0.06), (0.15, 1.16, 0.08))
    coil = []
    for index in range(15):
        t = index / 14.0
        angle = -0.6 + t * TAU * 0.92
        r = 0.36 - 0.20 * t
        coil.append((math.sin(angle) * r, 0.055 + 0.17 * t * t, math.cos(angle) * r - 0.14))
    spine = coil + [(0.015, 0.40, -0.10), (0.0, 0.62, -0.03), (0.0, 0.88, 0.02), (0.0, 1.14, 0.04), (0.0, 1.34, 0.05), (0.0, 1.46, 0.08)]
    radii = [0.022 + 0.066 * (i / 14.0) for i in range(15)] + [0.118, 0.152, 0.178, 0.175, 0.145, 0.125]
    lib.subdivide(gtube("Spine", spine, radii, scales, body, 22), 1)
    gtube("Belly", [(0.0, 0.46, 0.00), (0, 0.66, 0.075), (0, 0.90, 0.125), (0, 1.14, 0.135), (0, 1.34, 0.115)], [0.045, 0.105, 0.130, 0.120, 0.070], belly, body, 18)
    for index in range(7):
        y = 0.54 + index * 0.115
        lib.torus("Stripe%d" % index, [0.145, 0.162, 0.175, 0.180, 0.179, 0.170, 0.152][index], 0.013, scales_dark, body, G(0, y, -0.052 + min(index, 4) * 0.022), GR(0.10, 0, 0), segments=30)
    # A tall back sail and a forked tail.
    lib.plate("Sail", [(-0.02, 0.40), (0.12, 0.54), (0.16, 0.42), (0.25, 0.40), (0.24, 0.24), (0.32, 0.16), (0.26, 0.02), (0.29, -0.10), (0.19, -0.18), (0.16, -0.32), (0.04, -0.36)], 0.020, fin, body, G(0, 1.04, -0.11), (0, 0, -math.pi / 2), bevel=0.006)
    for index in range(5):
        y = 0.80 + index * 0.135
        gtube("SailRay%d" % index, [(0, y, -0.11), (0, y + 0.045, -0.35 + abs(index - 2) * 0.035)], [0.015, 0.006], scales_dark, body, 7)
    tail = coil[0]
    for side in (-1, 1):
        lib.plate("Tail%d" % side, [(0.0, -0.03), (0.16, 0.05 * side + 0.04), (0.30, 0.15 * side + 0.03), (0.20, -0.02 * side), (0.02, 0.03)] if side == 1 else [(0.0, 0.03), (0.02, -0.03), (0.22, -0.035), (0.30, -0.05), (0.16, 0.05)], 0.018, fin, body, G(tail[0], 0.09, tail[2]), (0, 0, 2.5), bevel=0.005)
    skull = lib.sphere("Skull", 0.165, scales, head, G(0, 1.54, 0.11), scale=(0.86, 1.18, 0.92))
    lib.subdivide(skull, 1)
    gtube("Chin", [(0, 1.44, 0.07), (0, 1.455, 0.22), (0, 1.485, 0.34)], [0.085, 0.074, 0.030], belly, head, 16)
    gtube("Needle", [(0, 1.535, 0.24), (0, 1.520, 0.42), (0, 1.492, 0.84)], [0.082, 0.038, 0.004], scales_dark, head, 14)
    gtube("LowNeedle", [(0, 1.490, 0.25), (0, 1.485, 0.42), (0, 1.468, 0.66)], [0.055, 0.022, 0.003], belly, head, 10)
    for side in (-1, 1):
        lib.sphere("EyeRim%d" % side, 0.064, fin, head, G(side * 0.112, 1.582, 0.175), scale=(0.7, 1, 1))
        lib.sphere("Eye%d" % side, 0.052, glow, head, G(side * 0.128, 1.582, 0.182), scale=(0.7, 1, 1))
        lib.sphere("Pupil%d" % side, 0.026, dark, head, G(side * 0.158, 1.582, 0.196), scale=(0.6, 1, 1))
        for gill in range(3):
            gtube("Gill%d_%d" % (side, gill), [(side * 0.120, 1.52, 0.035 - gill * 0.038), (side * 0.135, 1.46, 0.025 - gill * 0.038), (side * 0.112, 1.40, 0.035 - gill * 0.038)], [0.004, 0.009, 0.004], scales_dark, head, 6)
    for index in range(5):
        a = -0.5 + index * 0.34
        gtube("CrestRay%d" % index, [(0, 1.66, 0.08 - index * 0.035), (0, 1.80 - index * 0.012 + 0.02 * (index % 2), 0.03 - index * 0.085)], [0.020, 0.005], fin, head, 7)
    lib.plate("CrestWeb", [(-0.06, 0.0), (0.12, -0.04), (0.30, 0.02), (0.14, 0.10), (-0.02, 0.12)], 0.012, fin, head, G(0, 1.665, 0.06), (0, 0, -math.pi / 2), bevel=0.003)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        lib.sphere(tag + "Root", 0.060, scales_dark, pivot, G(side * 0.150, 1.14, 0.10))
        for ray in range(5):
            angle = -0.15 - ray * 0.30
            tip = (side * (0.17 + math.cos(angle) * 0.36), 1.14 + math.sin(angle) * 0.36 + 0.05, 0.18 + ray * 0.018)
            gtube("%sRay%d" % (tag, ray), [(side * 0.16, 1.14, 0.11), tip], [0.017, 0.006], scales_dark, pivot, 7)
        web = [(0.0, 0.02), (0.37, 0.00), (0.34, -0.10), (0.36, -0.14), (0.29, -0.20), (0.28, -0.26), (0.19, -0.26), (0.14, -0.31), (0.08, -0.24), (0.0, -0.06)]
        web = web if side == 1 else [(-x, y) for x, y in reversed(web)]
        lib.plate(tag + "Web", web, 0.012, fin, pivot, G(side * 0.16, 1.17, 0.145), (0, 0, side * 0.16), bevel=0.003)
    finish(root, os.path.join(out_dir, "darter.glb"))
    return root


def leech(out_dir):
    """A coiled lamprey the size of a man, banded with rust."""
    hide = lib.material("Teal", "#4d7a70", 0.35, 0.1)
    hide_dark = lib.material("Midnight", "#233c3a", 0.45)
    belly = lib.material("Parchment", "#c2b190", 0.5)
    rust = lib.material("Copper", "#a35c38", 0.6, 0.5)
    tooth = lib.material("Barnacle", "#efe6cf", 0.4)
    maw = lib.material("Wine", "#5b1a26", 0.4)
    throat = lib.material("DarkLeather", "#1a070c", 0.8)
    gill = lib.material("GillGlow", "#ffb0a0", 0.3, 0.0, "#ff5a48", 4.5)
    root, body, _head, left, right = rig("BrineLeech", None, (0.22, 0.46, 0.50))
    coil, radii = [], []
    for step in range(34):
        t = step / 33.0
        angle = 0.2 + t * TAU * 1.40
        radius = 0.66 - t * 0.30
        coil.append((math.cos(angle) * radius, 0.06 + 0.16 * min(1.0, t * 2.0) + max(0.0, t - 0.55) * 0.42, math.sin(angle) * radius - 0.12))
        radii.append(0.03 + 0.185 * min(1.0, t * 1.9))
    # Meet the base of the neck.
    coil += [(0.10, 0.36, 0.22), (0.0, 0.30, 0.46)]
    radii += [0.22, 0.225]
    lib.subdivide(gtube("Coil", coil, radii, hide, body, 24), 1)
    for step in range(6, 33, 3):
        at, ahead = Vector(coil[step]), Vector(coil[step + 1])
        turn = Vector(G(*(ahead - at))).to_track_quat("Z", "Y").to_euler()
        lib.torus("CoilBand%d" % step, radii[step] * 1.0, 0.017, hide_dark, body, G(*at), turn, segments=30)
    for step in (12, 21):
        at, ahead = Vector(coil[step]), Vector(coil[step + 1])
        turn = Vector(G(*(ahead - at))).to_track_quat("Z", "Y").to_euler()
        lib.cylinder("Shackle%d" % step, radii[step] * 1.07, 0.085, rust, body, G(*at), turn, segments=30, bevel=0.015)
    for step in range(9, 30, 2):
        at = coil[step]
        gtube("Ridge%d" % step, [(at[0], at[1] + radii[step] * 0.9, at[2]), (at[0] * 1.06, at[1] + radii[step] + 0.075, at[2] * 1.06)], [0.030, 0.004], rust, body, 7)
    neck = lib.empty("Neck", body, G(0, 0.22, 0.48))
    line = [(0, 0.20, 0.46), (0, 0.44, 0.52), (0, 0.70, 0.49), (0, 0.96, 0.50), (0, 1.18, 0.56), (0, 1.34, 0.68), (0, 1.40, 0.80)]
    sizes = [0.215, 0.225, 0.215, 0.205, 0.205, 0.225, 0.255]
    lib.subdivide(gtube("Throat", line, sizes, hide, neck, 26), 1)
    for index in range(7):
        t = 0.6 + index * 0.62
        low = int(t)
        at = Vector(line[low]).lerp(Vector(line[low + 1]), t - low)
        r = sizes[low]
        lib.sphere("BellyPlate%d" % index, 0.5, belly, neck, G(at.x, at.y - 0.02, at.z + r * 0.80), GR(-0.10 - index * 0.06, 0, 0), scale=(0.30, 0.13, 0.135), segments=22, rings=8)
        lib.torus("NeckBand%d" % index, r * 1.01, 0.014, hide_dark, neck, G(*at), GR(0.05 + index * 0.085, 0, 0), segments=32)
    for side in (-1, 1):
        for slit in range(4):
            y = 0.72 + slit * 0.115
            z = 0.50 + 0.018 * slit
            gtube("Gill%d_%d" % (side, slit), [(side * 0.185, y + 0.015, z + 0.085), (side * 0.212, y, z), (side * 0.190, y + 0.015, z - 0.085)], [0.005, 0.019, 0.005], gill, neck, 8)
        for eye in range(3):
            lib.sphere("Eye%d_%d" % (side, eye), 0.030 - eye * 0.005, gill, neck, G(side * (0.165 + eye * 0.028), 1.565 - eye * 0.062, 0.745 - eye * 0.075))
    for index in range(5):
        gtube("Spine%d" % index, [(0, 0.60 + index * 0.17, 0.30 + index * 0.020), (0, 0.72 + index * 0.17, 0.17 + index * 0.035)], [0.036, 0.004], rust, neck, 8)
    # The round mouth, with three rings of teeth that slope inward.
    aim = (0.0, -0.06, 1.0)
    turn = Vector(G(*aim)).to_track_quat("Z", "Y").to_euler()
    at = Vector((0, 1.405, 0.84))
    lib.torus("Lip", 0.222, 0.058, maw, neck, G(*at), turn, segments=40, sides=14)
    lib.cylinder("Gullet", 0.215, 0.05, throat, neck, G(at.x, at.y, at.z - 0.025), turn, segments=36, bevel=0.0)
    lib.torus("InnerLip", 0.118, 0.030, maw, neck, G(at.x, at.y, at.z - 0.005), turn, segments=32)
    for ring, (count, r, size) in enumerate(((16, 0.212, 0.092), (11, 0.140, 0.072), (6, 0.072, 0.050))):
        for index in range(count):
            a = index * TAU / count + ring * 0.2
            out = Vector((math.cos(a), math.sin(a), 0))
            foot = at + out * r + Vector((0, 0, 0.030))
            tip = at + out * (r - size * 0.85) + Vector((0, 0, 0.030 + size * 0.60))
            gtube("Fang%d_%d" % (ring, index), [tuple(foot), tuple(tip)], [size * 0.24, 0.003], tooth, neck, 7)
    lib.empty("Mouth", neck, G(0, 1.40, 0.92))
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        web = [(0.0, 0.10), (0.16, 0.17), (0.34, 0.12), (0.29, 0.02), (0.31, -0.08), (0.20, -0.09), (0.16, -0.18), (0.06, -0.12), (0.0, -0.10)]
        web = web if side == 1 else [(-x, y) for x, y in reversed(web)]
        lib.plate(tag + "Fin", web, 0.022, rust, pivot, G(side * 0.19, 0.50, 0.50), (0, 0, side * -0.35), bevel=0.007)
        for ray in range(3):
            gtube("%sFinRay%d" % (tag, ray), [(side * 0.18, 0.50, 0.515), (side * (0.46 - ray * 0.05), 0.61 - ray * 0.10, 0.42)], [0.018, 0.006], hide_dark, pivot, 7)
    finish(root, os.path.join(out_dir, "leech.glb"))
    return root


def drudge(out_dir):
    """A salvage diver who never came up."""
    canvas = lib.material("Cloth", "#8c8460", 0.9)
    canvas_dark = lib.material("Leather", "#5b5440", 0.92)
    brass = lib.material("Brass", "#c2934c", 0.36, 0.85)
    copper = lib.material("Copper", "#b06f45", 0.45, 0.75)
    iron = lib.material("Iron", "#4c555c", 0.5, 0.8)
    kelp = lib.material("Kelp", "#4a7a42", 0.85)
    shells = lib.material("Barnacle", "#d3ccb2", 0.85)
    void = lib.material("DarkLeather", "#16191a", 0.9)
    glass = lib.material("SeaGlow", "#b8fff0", 0.15, 0.0, "#46d8bd", 3.5)
    root, body, head, left, right = rig("WrackDrudge", (0, 1.66, 0.02), (0.42, 1.50, 0.0))
    for side in (-1, 1):
        step = side * 0.07
        gtube("Leg%d" % side, [(side * 0.17, 0.86, 0), (side * 0.235, 0.62, 0.05 + step * 0.4), (side * 0.235, 0.42, 0.03 + step), (side * 0.24, 0.22, step)], [0.205, 0.185, 0.165, 0.150], canvas, body, 20)
        for y, r in ((0.52, 0.185), (0.34, 0.170)):
            lib.torus("Wrinkle%d_%.2f" % (side, y), r, 0.022, canvas_dark, body, G(side * 0.238, y, 0.03 + step * 0.8), GR(0.1, 0, side * 0.1), segments=24)
        boot = lib.sphere("Boot%d" % side, 0.175, iron, body, G(side * 0.245, 0.13, 0.08 + step), scale=(0.90, 1.35, 0.80))
        lib.box("Sole%d" % side, (0.30, 0.50, 0.085), iron, body, G(side * 0.245, 0.045, 0.08 + step), bevel=0.035)
        lib.sphere("ToeCap%d" % side, 0.130, brass, body, G(side * 0.245, 0.115, 0.235 + step), scale=(1.1, 0.80, 0.72))
        lib.torus("BootStrap%d" % side, 0.158, 0.020, brass, body, G(side * 0.243, 0.245, step + 0.01), segments=24)
    suit = squash(glathe("Suit", [(0.30, 0.72), (0.40, 0.84), (0.455, 1.06), (0.475, 1.28), (0.42, 1.48), (0.30, 1.60), (0.001, 1.64)], canvas, body, segments=36, wobble=lambda a, h: 0.010 * math.sin(a * 7 + h * 14)), 0.82)
    lib.subdivide(suit, 1)
    # Breastplate with a bolted collar, a hose and a weight belt.
    glathe("Corselet", [(0.46, 1.40), (0.44, 1.50), (0.34, 1.60), (0.275, 1.65), (0.26, 1.70)], copper, body, segments=40, closed_top=False, closed_bottom=False).scale = (1, 0.86, 1)
    lib.torus("CorseletRim", 0.462, 0.026, brass, body, G(0, 1.40, 0), segments=44).scale = (1, 0.86, 1)
    for index in range(12):
        a = index * TAU / 12
        lib.sphere("Bolt%d" % index, 0.030, brass, body, G(math.sin(a) * 0.425, 1.535, math.cos(a) * 0.365), segments=10, rings=6)
    lib.plate("Badge", [(-0.10, 0.07), (0.10, 0.07), (0.08, -0.05), (0.0, -0.11), (-0.08, -0.05)], 0.03, brass, body, G(0, 1.285, 0.395), GR(0.02, 0, 0), bevel=0.01)
    disc("BadgeGlass", 0.036, 0.02, glass, body, (0, 1.275, 0.415), 0.004, 20)
    belt = lib.torus("Belt", 0.418, 0.036, canvas_dark, body, G(0, 0.89, 0), segments=44)
    belt.scale = (1, 0.82, 1.5)
    for index in range(7):
        a = (index - 3) * 0.48
        lib.box("Weight%d" % index, (0.135, 0.085, 0.17), iron, body, G(math.sin(a) * 0.455, 0.875, math.cos(a) * 0.380), (0, 0, a), bevel=0.025)
    lib.cylinder("Tank", 0.155, 0.62, copper, body, G(0, 1.24, -0.46), segments=28, bevel=0.05)
    for y in (1.06, 1.42):
        lib.torus("TankBand%.2f" % y, 0.160, 0.018, iron, body, G(0, y, -0.46), segments=28)
    gtube("Hose", [(0.06, 1.55, -0.50), (0.30, 1.74, -0.46), (0.44, 1.86, -0.18), (0.36, 1.90, 0.02), (0.28, 1.90, 0.06)], [0.036] * 5, void, body, 12)
    for index in range(9):
        a = 0.5 + index * 0.78
        s, c = math.sin(a), math.cos(a)
        gtube("Weed%d" % index, [(s * 0.42, 1.43, c * 0.36), (s * 0.50, 1.20, c * 0.44), (s * 0.49, 1.02 - 0.08 * (index % 3), c * 0.45)], [0.026, 0.032, 0.004], kelp, body, 7)

    helmet = glathe("Helmet", [(0.245, 1.67), (0.29, 1.75), (0.325, 1.89), (0.325, 2.02), (0.27, 2.17), (0.15, 2.265), (0.001, 2.29)], brass, head, segments=40)
    lib.subdivide(helmet, 1)
    lib.torus("NeckRing", 0.275, 0.034, copper, head, G(0, 1.70, 0), segments=40)
    for index in range(10):
        a = index * TAU / 10
        lib.sphere("NeckBolt%d" % index, 0.024, iron, head, G(math.sin(a) * 0.300, 1.712, math.cos(a) * 0.300), segments=8, rings=6)
    disc("WindowFrame", 0.195, 0.10, copper, head, (0, 1.94, 0.305), 0.02)
    disc("Window", 0.148, 0.05, glass, head, (0, 1.94, 0.342), 0.008)
    # A skull presses against the glass.
    lib.sphere("SkullBrow", 0.082, void, head, G(0, 1.975, 0.352), scale=(1.0, 0.25, 0.80))
    lib.sphere("SkullJaw", 0.050, void, head, G(0, 1.895, 0.354), scale=(1.0, 0.25, 0.9))
    for side in (-1, 1):
        lib.sphere("Eye%d" % side, 0.021, glass, head, G(side * 0.034, 1.968, 0.374), scale=(1, 0.5, 1))
    for index in range(3):
        x = (index - 1) * 0.095
        gtube("Guard%d" % index, [(x, 1.94 - math.sqrt(max(0.0, 0.17 ** 2 - x * x)), 0.365), (x, 1.94, 0.402), (x, 1.94 + math.sqrt(max(0.0, 0.17 ** 2 - x * x)), 0.365)], [0.012] * 3, brass, head, 8)
    for index in range(8):
        a = index * TAU / 8 + 0.2
        lib.sphere("WindowBolt%d" % index, 0.020, iron, head, G(math.sin(a) * 0.172, 1.94 + math.cos(a) * 0.172, 0.362), segments=8, rings=6)
    for side in (-1, 1):
        glathe("Port%d" % side, [(0.105, 0.0), (0.105, 0.06), (0.080, 0.07), (0.001, 0.07)], copper, head, (side * 0.285, 1.95, 0.04), (0, 0, -side * math.pi / 2), segments=24)
        lib.sphere("PortGlass%d" % side, 0.066, glass, head, G(side * 0.348, 1.95, 0.04), scale=(0.35, 1, 1))
    glathe("TopValve", [(0.065, 2.26), (0.065, 2.31), (0.095, 2.32), (0.095, 2.36), (0.04, 2.38)], copper, head, segments=20)
    for index, (x, y, z, r) in enumerate(((0.17, 2.14, 0.20, 0.045), (0.22, 2.08, 0.20, 0.032), (0.12, 2.19, 0.18, 0.030), (-0.24, 1.80, 0.20, 0.034))):
        glathe("Limpet%d" % index, [(r * 1.2, 0.0), (r * 0.8, r * 0.9), (r * 0.35, r * 1.2)], shells, head, (x, y, z), (0.8, 0, -x * 3.0), segments=10)

    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.62, 1.10, 0.10), (side * 0.56, 0.84, 0.34)
        arm(tag, pivot, (side * 0.43, 1.44, 0.0), elbow, wrist, (0.165, 0.142, 0.120), canvas, canvas)
        for t, r in ((0.45, 0.160), (0.80, 0.148)):
            at = Vector((side * 0.43, 1.44, 0.0)).lerp(Vector(elbow), t)
            lib.torus("%sWrinkle%.2f" % (tag, t), r, 0.018, canvas_dark, pivot, G(*at), GR(0.2, 0, side * 0.45), segments=24)
        lib.torus(tag + "Cuff", 0.124, 0.028, brass, pivot, G(*wrist), GR(0.80, 0, 0), segments=24)
        fist(tag, pivot, (side * 0.55, 0.77, 0.41), 1.05, canvas_dark, side)
    # Left: a dented lamp. Right: a boarding grapnel.
    gtube("LampHandle", [(0.49, 0.72, 0.46), (0.55, 0.66, 0.48), (0.61, 0.72, 0.46)], [0.012] * 3, iron, left, 8)
    lib.cylinder("LampGlass", 0.072, 0.17, glass, left, G(0.55, 0.53, 0.48), segments=20)
    for y in (0.635, 0.425):
        lib.cylinder("LampCap%.2f" % y, 0.098, 0.045, brass, left, G(0.55, y, 0.48), segments=24)
    for index in range(4):
        a = index * TAU / 4 + 0.4
        gtube("LampBar%d" % index, [(0.55 + math.sin(a) * 0.084, 0.43, 0.48 + math.cos(a) * 0.084), (0.55 + math.sin(a) * 0.084, 0.63, 0.48 + math.cos(a) * 0.084)], [0.010, 0.010], iron, left, 7)
    gtube("Shaft", [(-0.55, 0.22, 0.30), (-0.55, 0.77, 0.46), (-0.55, 1.66, 0.72)], [0.032, 0.034, 0.030], canvas_dark, right, 14)
    top = Vector((-0.55, 1.70, 0.73))
    lib.sphere("HookBoss", 0.062, iron, right, G(*top))
    for tine in range(4):
        a = tine * TAU / 4 + 0.5
        out = Vector((math.cos(a), 0, math.sin(a)))
        points = [top, top + out * 0.11 + Vector((0, 0.10, 0)), top + out * 0.23 + Vector((0, 0.05, 0)), top + out * 0.27 + Vector((0, -0.07, 0)), top + out * 0.22 + Vector((0, -0.17, 0))]
        gtube("Tine%d" % tine, [tuple(p) for p in points], [0.034, 0.034, 0.030, 0.024, 0.003], iron, right, 10)
    for index in range(4):
        lib.torus("Lashing%d" % index, 0.038, 0.011, shells, right, G(-0.55, 1.46 + index * 0.028, 0.660 + index * 0.008), GR(0.28, 0, 0), segments=16)
    finish(root, os.path.join(out_dir, "drudge.glb"))
    return root


BUILDERS = {
    "clock": clock, "bellows0": lambda out: bellows(out, 0), "bellows1": lambda out: bellows(out, 1), "matron": matron,
    "shellback": shellback, "darter": darter, "leech": leech, "drudge": drudge,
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
