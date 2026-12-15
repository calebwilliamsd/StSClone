"""Build the robed, coated and drowned people of the Belfry and the Tideworks.

Usage:
  blender -b --factory-startup -P art/blender/folk.py -- <godot models dir> [preview dir] [name ...]

Each keeps the silhouette, size and props of the code-built model it
replaces. Faces sit forward of open hoods so they stay readable on stage.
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
from heroes import bands, facing_ring, flip, hand, shell, squash  # noqa: E402

TAU = math.tau


def hood(head, mat, y, size=1.0, tall=0.0, lean=0.0, trim=None):
    """An open cowl around a dark hollow. `y` is the height of the chin."""
    rows = [(0.185, -0.07), (0.215, 0.08), (0.205, 0.23), (0.150, 0.36 + tall * 0.3), (0.065, 0.45 + tall * 0.75), (0.001, 0.48 + tall)]
    cowl = glathe("Hood", [(r * size, y + h * size) for r, h in rows], mat, head, (0, 0, -0.02), segments=36, arc=TAU * 0.74,
                  rotation=(0, math.pi, 0), closed_bottom=False)
    for vertex in cowl.data.vertices:
        lift = max(0.0, vertex.co.z - (y + 0.30))
        vertex.co.y -= lift * lean
    squash(cowl, 1.06)
    lib.solidify(cowl, 0.028)
    lib.subdivide(cowl, 1)
    dark = lib.material("DarkLeather", "#0e1018", 0.95)
    lib.sphere("HoodShade", 0.172 * size, dark, head, G(0, y + 0.15 * size, -0.02), scale=(1, 0.92, 1.2))
    if trim is not None:
        points = []
        for index in range(13):
            angle = math.pi * (index / 12.0)
            points.append((math.cos(angle) * 0.163 * size, y + (-0.02 + 0.30 * math.sin(angle) ** 0.8) * size, (0.135 - 0.02 * math.sin(angle)) * size))
        gtube("HoodTrim", points, [0.012] * 13, trim, head, 8)


def gaunt_face(head, mat, dark, glow, y, size=1.0, z=0.10, mouth=True):
    """Brow, cheekbones, a narrow jaw and lit eyes."""
    lib.sphere("Face", 0.118 * size, mat, head, G(0, y + 0.145 * size, z - 0.045), scale=(0.92, 0.78, 1.2))
    lib.sphere("Jaw", 0.075 * size, mat, head, G(0, y + 0.035 * size, z - 0.015), scale=(0.95, 0.75, 1.0))
    gtube("Nose", [(0, y + 0.175 * size, z + 0.045 * size), (0, y + 0.115 * size, z + 0.072 * size), (0, y + 0.100 * size, z + 0.050 * size)],
          [0.011 * size, 0.018 * size, 0.012 * size], mat, head, 8)
    gtube("BrowRidge", [(-0.085 * size, y + 0.185 * size, z + 0.018), (0, y + 0.198 * size, z + 0.046 * size), (0.085 * size, y + 0.185 * size, z + 0.018)],
          [0.014, 0.019, 0.014], mat, head, 8)
    for side in (-1, 1):
        lib.sphere("Socket%d" % side, 0.036 * size, dark, head, G(side * 0.046 * size, y + 0.152 * size, z + 0.030 * size), scale=(1.05, 0.6, 0.8))
        lib.sphere("Eye%d" % side, 0.021 * size, glow, head, G(side * 0.046 * size, y + 0.152 * size, z + 0.048 * size), scale=(1.25, 0.6, 0.8))
        lib.sphere("Cheek%d" % side, 0.034 * size, mat, head, G(side * 0.066 * size, y + 0.095 * size, z + 0.012), scale=(1, 0.7, 0.7))
    if mouth:
        gtube("Mouth", [(-0.035 * size, y + 0.052 * size, z + 0.040 * size), (0, y + 0.058 * size, z + 0.052 * size), (0.035 * size, y + 0.052 * size, z + 0.040 * size)],
              [0.004, 0.007, 0.004], dark, head, 6)


def robe(body, outer, inner, rows, folds, depth=0.84, gap=0.0, name="Robe", tatter=0.0):
    low = rows[0][1]
    high = rows[-1][1]

    def wobble(angle, height):
        t = (high - height) / max(0.001, high - low)
        return math.sin(angle * folds) * 0.036 * t + (tatter * math.sin(angle * 23.0) if t > 0.95 else 0.0)
    arc = TAU * (1.0 - gap)
    shell(name, rows, outer, body, depth, 0.026, segments=60, wobble=wobble, arc=arc, rotation=(0, math.pi if gap else 0, 0))


def mourner(out_dir, variant):
    cloth = lib.material("Plum" if variant == 0 else ("Midnight" if variant == 1 else "Cloth"), ["#4d475f", "#363a54", "#6f6a60"][variant], 0.92)
    under = lib.material("Cloth", ["#242031", "#1b1d2c", "#37342e"][variant], 0.95)
    trim = lib.material("GoldSilk", "#9c8a66", 0.6)
    skin = lib.material("Parchment", "#cfc5b6", 0.8)
    bronze = lib.material("Brass", "#c09350", 0.35, 0.85)
    dark = lib.material("DarkLeather", "#12111a", 0.95)
    tear = lib.material("TearGlow", "#d3e6ff", 0.2, 0.0, "#7fb2ff", 5.0)
    root, body, head, left, right = rig(["HollowMourner", "VeiledMourner", "AshenMourner"][variant], (0, 1.70, 0.03), (0.27, 1.54, 0.02))
    robe(body, cloth, None, [(0.43, 0.0), (0.37, 0.35), (0.30, 0.80), (0.26, 1.12)], 11)
    robe(body, under, None, [(0.385, 0.02), (0.30, 0.60), (0.22, 1.10)], 7, name="UnderRobe")
    torso = squash(glathe("Torso", [(0.25, 1.06), (0.275, 1.25), (0.31, 1.44), (0.27, 1.58), (0.13, 1.69)], cloth, body, segments=30), 0.80)
    lib.subdivide(torso, 1)
    robe(body, cloth, None, [(0.39, 1.22), (0.345, 1.42), (0.15, 1.69)], 12, 0.80, name="Shoulders")
    shell("HemBand", [(0.435, 0.02), (0.425, 0.085)], trim, body, 0.84, 0.034, 0, segments=60, wobble=lambda a, h: math.sin(a * 11) * 0.036)
    # A knotted cord with ends that swing to the knee.
    cord = lib.torus("Cord", 0.272, 0.017, trim, body, G(0, 1.06, 0), segments=36)
    cord.scale = (1, 0.84, 1)
    lib.sphere("Knot", 0.034, trim, body, G(0.07, 1.055, 0.228))
    for index, (x, low) in enumerate(((0.045, 0.60), (0.105, 0.50))):
        gtube("CordEnd%d" % index, [(0.07, 1.05, 0.235), (x, (1.05 + low) * 0.5, 0.285), (x + 0.01, low, 0.325)], [0.012, 0.012, 0.012], trim, body, 8)
        gtube("Tassel%d" % index, [(x + 0.01, low, 0.325), (x + 0.01, low - 0.07, 0.332)], [0.018, 0.027], trim, body, 8)
    if variant == 1:
        # A veil falls from a circlet to the chest.
        gaunt_face(head, skin, dark, tear, 1.70, 1.0, 0.085)
        shell("Veil", [(0.225, 1.40), (0.195, 1.62), (0.185, 1.84), (0.175, 1.97)], under, head, 1.0, 0.014, segments=40, arc=TAU * 0.78, rotation=(0, math.pi, 0),
              wobble=lambda a, h: math.sin(a * 12) * 0.016 * (2.0 - h) * 1.6)
        lib.sphere("VeilCap", 0.178, under, head, G(0, 1.955, 0), scale=(1, 1, 0.62))
        lib.torus("Circlet", 0.182, 0.014, bronze, head, G(0, 1.955, 0), segments=36)
        for index in range(5):
            angle = (index - 2) * 0.36
            lib.sphere("CircletBead%d" % index, 0.019, tear if index == 2 else bronze, head, G(math.sin(angle) * 0.19, 1.958, math.cos(angle) * 0.19))
    else:
        gaunt_face(head, skin, dark, tear, 1.70, 1.0, 0.10)
        hood(head, cloth, 1.68, 1.0, 0.16 + variant * 0.06, 0.4, trim)
    for side in (-1, 1):
        gtube("TearLine%d" % side, [(side * 0.046, 1.835, 0.152), (side * 0.052, 1.775, 0.142), (side * 0.048, 1.715, 0.120)], [0.007, 0.006, 0.002], tear, head, 6)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = Vector((side * 0.35, 1.24, 0.06)), Vector((side * 0.335, 1.06, 0.24))
        gtube(tag + "Upper", [(side * 0.27, 1.54, 0.02), tuple(elbow)], [0.105, 0.085], cloth, pivot)
        lib.sphere(tag + "Deltoid", 0.105 * 1.04, cloth, pivot, G(*(side * 0.27, 1.54, 0.02)))
        gtube(tag + "Sleeve", [tuple(elbow), tuple(elbow.lerp(wrist, 0.5)), tuple(wrist + Vector((0, -0.02, 0.01)))], [0.085, 0.105, 0.135], cloth, pivot, 22)
        lib.torus(tag + "Cuff", 0.132, 0.013, trim, pivot, G(*(wrist + Vector((0, -0.02, 0.01)))), GR(math.pi / 2 - 0.8, 0, 0))
        hand(tag + "Hand", (side * 0.335, 1.035, 0.295), skin, pivot, -side)
    gtube("BellGrip", [(-0.335, 1.09, 0.33), (-0.335, 0.93, 0.33)], [0.016, 0.016], dark, right, 8)
    bell("HandBell", 0.115, 0.19, bronze, right, (-0.335, 0.73, 0.33))
    lib.sphere("Clapper", 0.030, dark, right, G(-0.335, 0.725, 0.33))
    finish(root, os.path.join(out_dir, "mourner%d.glb" % variant))
    return root


def verger(out_dir):
    cloth = lib.material("Cloth", "#77736e", 0.93)
    under = lib.material("DarkStone", "#2c2a2c", 0.95)
    trim = lib.material("Brass", "#b1904f", 0.4, 0.8)
    skin = lib.material("Parchment", "#cbc2b2", 0.75)
    dark = lib.material("DarkLeather", "#141216", 0.95)
    ember = lib.material("FireGlow", "#ffc27a", 0.3, 0.0, "#ff8a2e", 5.0)
    root, body, head, left, right = rig("SilentVerger", (0, 1.86, 0.0), (0.33, 1.62, 0.0))
    robe(body, cloth, None, [(0.47, 0.0), (0.385, 0.55), (0.30, 1.10), (0.27, 1.24)], 8)
    torso = squash(glathe("Torso", [(0.262, 1.18), (0.29, 1.36), (0.33, 1.54), (0.29, 1.68), (0.14, 1.80)], cloth, body, segments=30), 0.78)
    lib.subdivide(torso, 1)
    robe(body, under, None, [(0.405, 1.36), (0.36, 1.54), (0.15, 1.80)], 14, 0.80, name="Mozzetta")
    shell("MozzettaTrim", [(0.412, 1.355), (0.398, 1.392)], trim, body, 0.80, 0.03, 0, segments=60, wobble=lambda a, h: math.sin(a * 14) * 0.036)
    # A long stole, stitched with small bells.
    for side in (-1, 1):
        lib.plate("Stole%d" % side, flip([(-0.005, 0.0), (0.105, 0.0), (0.135, -1.05), (0.06, -1.12), (-0.005, -1.05)], side), 0.02, trim if side == 1 else under, body,
                  G(side * 0.022, 1.36, 0.262), GR(-0.135, 0, side * 0.03), bevel=0.006)
        for index in range(4):
            y = 1.18 - index * 0.24
            lib.sphere("StoleBell%d_%d" % (side, index), 0.022, trim if side == -1 else under, body, G(side * (0.078 + index * 0.012), y, 0.293 + index * 0.033))
    row = [(0, 1.60 - index * 0.10, 0.272 - abs(index - 1) * 0.006) for index in range(3)]
    rivets("Button", row, 0.016, trim, body)
    # The mouth is shut behind a riveted plate.
    gaunt_face(head, skin, dark, ember, 1.86, 1.05, 0.105, mouth=False)
    lib.plate("MouthPlate", [(-0.085, 0.045), (0.085, 0.045), (0.072, -0.03), (0.0, -0.065), (-0.072, -0.03)], 0.028, trim, head, G(0, 1.925, 0.140), GR(0.12, 0, 0), bevel=0.010)
    rivets("PlateRivet", [(x, y, 0.172) for x in (-0.055, 0.055) for y in (1.953, 1.915)], 0.010, dark, head)
    for index in range(3):
        lib.box("PlateSlot%d" % index, (0.008, 0.02, 0.045), dark, head, G((index - 1) * 0.026, 1.925, 0.166), bevel=0.002)
    hood(head, cloth, 1.84, 1.02, 0.02, 0.0, trim)
    arm("Left", left, (0.34, 1.62, 0.0), (0.45, 1.34, 0.04), (0.44, 1.14, 0.20), [0.105, 0.085, 0.078], cloth, cloth)
    arm("Right", right, (-0.34, 1.62, 0.0), (-0.47, 1.34, 0.05), (-0.46, 1.14, 0.22), [0.105, 0.085, 0.078], cloth, cloth)
    for side, pivot, z in ((1, left, 0.20), (-1, right, 0.22)):
        lib.torus("Cuff%d" % side, 0.092, 0.018, trim, pivot, G(side * 0.45, 1.16, z - 0.02), GR(math.pi / 2 - 0.7, 0, 0))
        hand("Hand%d" % side, (side * 0.445, 1.11, z + 0.055), dark, pivot, -side)
    gtube("Staff", [(0.44, 0.10, 0.28), (0.44, 2.22, 0.28)], [0.024, 0.026], under, left, 12)
    bands("StaffBand", Vector((0.44, 1.1, 0.28)), Vector((0, 1, 0)), (-0.95, -0.2, 0.2, 0.85, 1.02), 0.037, trim, left)
    facing_ring("StaffHoop", 0.17, 0.017, trim, left, (0.44, 2.39, 0.28))
    bell("MuffledBell", 0.095, 0.15, trim, left, (0.44, 2.29, 0.28))
    for index in range(3):
        lib.torus("Muffle%d" % index, 0.088 - index * 0.012, 0.018, cloth, left, G(0.44, 2.315 + index * 0.028, 0.28), GR(0.1 * (index - 1), 0, 0.12))
    for index in range(9):
        facing_ring("CenserChain%d" % index, 0.017, 0.005, trim, right, (-0.46, 1.04 - index * 0.032, 0.30), 0.0 if index % 2 else 1.4)
    glathe("CenserLid", [(0.105, 0.685), (0.095, 0.725), (0.05, 0.765), (0.02, 0.80)], trim, right, (-0.46, 0, 0.30), segments=24)
    glathe("CenserBowl", [(0.02, 0.50), (0.07, 0.52), (0.11, 0.58), (0.105, 0.635)], trim, right, (-0.46, 0, 0.30), segments=24)
    lib.sphere("CenserCoal", 0.098, ember, right, G(-0.46, 0.658, 0.30), scale=(1, 1, 0.42))
    for index in range(8):
        angle = index * TAU / 8
        x, z = -0.46 + math.cos(angle) * 0.103, 0.30 + math.sin(angle) * 0.103
        gtube("CenserRib%d" % index, [(x, 0.63, z), (x, 0.69, z)], [0.010, 0.010], trim, right, 6)
    finish(root, os.path.join(out_dir, "verger.glb"))
    return root


def anchor_prop(root, iron, rust, x):
    prop = lib.empty("Anchor", root, G(x, 0, 0.1))
    gtube("Shank", [(x, 0.14, 0.1), (x, 1.54, 0.1)], [0.070, 0.052], iron, prop, 12)
    gtube("Stock", [(x - 0.32, 1.38, 0.1), (x, 1.39, 0.1), (x + 0.32, 1.38, 0.1)], [0.036, 0.048, 0.036], rust, prop, 12)
    for side in (-1, 1):
        lib.sphere("StockBall%d" % side, 0.055, iron, prop, G(x + side * 0.33, 1.38, 0.1))
        gtube("Fluke%d" % side, [(x, 0.15, 0.1), (x + side * 0.22, 0.19, 0.1), (x + side * 0.40, 0.38, 0.1), (x + side * 0.47, 0.58, 0.1)], [0.072, 0.065, 0.052, 0.018], iron, prop, 12)
        lib.plate("Palm%d" % side, flip([(-0.11, -0.05), (0.05, -0.10), (0.10, 0.15), (-0.02, 0.06)], side), 0.04, rust, prop, G(x + side * 0.41, 0.42, 0.08), GR(0, 0, side * 0.1), bevel=0.012)
    facing_ring("Shackle", 0.085, 0.023, iron, prop, (x, 1.625, 0.1))
    return prop


def anchorite(out_dir):
    habit = lib.material("Cloth", "#566a60", 0.93)
    under = lib.material("Midnight", "#1f2b28", 0.95)
    weed = lib.material("Kelp", "#5c8a44", 0.85)
    iron = lib.material("Iron", "#4d4a49", 0.5, 0.8)
    rust = lib.material("Copper", "#8a5238", 0.75, 0.4)
    skin = lib.material("Parchment", "#a9c0b4", 0.7)
    dark = lib.material("DarkLeather", "#0d1514", 0.95)
    glow = lib.material("SeaGlow", "#c6fff2", 0.2, 0.0, "#4fe0c6", 5.0)
    shells = lib.material("Barnacle", "#c8c3ae", 0.9)
    root, body, head, left, right = rig("DrownedAnchorite", (0, 1.82, 0.02), (0.37, 1.56, 0.0))
    robe(body, habit, None, [(0.52, 0.0), (0.43, 0.45), (0.35, 0.92), (0.33, 1.02)], 10, 0.86, tatter=0.02)
    robe(body, under, None, [(0.47, 0.02), (0.36, 0.6), (0.27, 1.0)], 7, 0.86, name="UnderHabit")
    torso = squash(glathe("Torso", [(0.32, 0.94), (0.345, 1.15), (0.385, 1.42), (0.34, 1.60), (0.16, 1.76)], habit, body, segments=30), 0.80)
    lib.subdivide(torso, 1)
    robe(body, under, None, [(0.455, 1.26), (0.41, 1.46), (0.17, 1.76)], 9, 0.82, name="Scapular", tatter=0.03)
    for index in range(13):
        angle = index * TAU / 13
        s, c = math.sin(angle), math.cos(angle)
        low = 0.72 + (index % 4) * 0.10
        gtube("Weed%d" % index, [(s * 0.40, 1.50, c * 0.33), (s * 0.455, 1.24, c * 0.385), (s * 0.44 + 0.02, (low + 1.2) * 0.5, c * 0.375), (s * 0.47, low, c * 0.40)],
              [0.022, 0.028, 0.022, 0.003], weed, body, 8)
    # Two turns of heavy chain at the waist.
    for turn in range(2):
        for index in range(20):
            angle = index * TAU / 20
            at = (math.sin(angle) * (0.355 + turn * 0.006), 0.98 + turn * 0.075 + 0.02 * math.sin(angle + turn), math.cos(angle) * (0.30 + turn * 0.005))
            lib.torus("Belt%d_%d" % (turn, index), 0.042, 0.0135, iron, body, G(*at), (0 if index % 2 else math.pi / 2, 0, angle), segments=14, sides=6)
    lib.box("Padlock", (0.12, 0.06, 0.12), rust, body, G(0.06, 0.93, 0.335), bevel=0.02)
    for index, at in enumerate(((-0.22, 1.50, 0.26), (-0.16, 1.44, 0.30), (0.26, 1.46, 0.25), (-0.33, 0.38, 0.28), (-0.26, 0.31, 0.34), (0.30, 0.50, 0.27))):
        glathe("Shell%d" % index, [(0.036, 0.0), (0.022, 0.035), (0.013, 0.036), (0.008, 0.012)], shells, body, at, (math.pi / 2 - 0.4, 0, math.atan2(at[0], at[2])), segments=10)
    gaunt_face(head, skin, dark, glow, 1.82, 1.1, 0.11)
    for index in range(7):
        x = (index - 3) * 0.026
        gtube("Beard%d" % index, [(x, 1.87, 0.145 - abs(x) * 0.5), (x * 1.5, 1.76, 0.19), (x * 1.8 + 0.01, 1.60 + abs(x) * 1.2, 0.235)], [0.020, 0.023, 0.003], weed, head, 8)
    hood(head, habit, 1.80, 1.06, 0.0, 0.0, weed)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = Vector((side * 0.50, 1.22, 0.04)), Vector((side * 0.51, 1.00, 0.19))
        gtube(tag + "Upper", [(side * 0.37, 1.56, 0), tuple(elbow)], [0.12, 0.095], habit, pivot)
        lib.sphere(tag + "Deltoid", 0.12 * 1.04, habit, pivot, G(*(side * 0.37, 1.56, 0)))
        gtube(tag + "Sleeve", [tuple(elbow), tuple(elbow.lerp(wrist, 0.5)), tuple(wrist)], [0.095, 0.12, 0.155], habit, pivot, 22)
        hand(tag + "Hand", (side * 0.515, 0.93, 0.235), skin, pivot, -side)
        for index in range(3):
            gtube("%sDrip%d" % (tag, index), [(side * 0.51 + (index - 1) * 0.10, 0.96, 0.18), (side * 0.51 + (index - 1) * 0.11, 0.76 + index * 0.03, 0.19)], [0.017, 0.002], weed, pivot, 6)
    anchor_prop(root, iron, rust, -0.85)
    for index in range(9):
        t = index / 8.0
        at = (-0.80 + 0.46 * t, 1.30 - math.sin(t * math.pi) * 0.30 - 0.3 * t, 0.10 + 0.16 * t)
        facing_ring("Run%d" % index, 0.040, 0.013, iron, root, at, 0.2 if index % 2 else 1.35)
    finish(root, os.path.join(out_dir, "anchorite.glb"))
    return root


def watchman(out_dir):
    coat = lib.material("Ink", "#46506a", 0.9)
    coat_dark = lib.material("Midnight", "#1f2431", 0.94)
    leather = lib.material("Leather", "#5d412e", 0.8)
    brass = lib.material("Brass", "#c79d55", 0.35, 0.85)
    skin = lib.material("Parchment", "#c4baab", 0.75)
    dark = lib.material("DarkLeather", "#121219", 0.95)
    flame = lib.material("FireGlow", "#ffdf9c", 0.3, 0.0, "#ffab3e", 5.0)
    root, body, head, left, right = rig("BelfryWatchman", (0, 1.90, 0.02), (0.31, 1.68, 0.0))
    for side in (-1, 1):
        boot = glathe("Boot%d" % side, [(0.10, 0.0), (0.105, 0.06), (0.085, 0.16), (0.085, 0.44), (0.105, 0.50)], leather, body, (side * 0.145, 0, 0.04 + side * 0.04), segments=20)
        boot.scale = (1, 1.35, 1)
        lib.subdivide(boot, 1)
        lib.torus("BootStrap%d" % side, 0.095, 0.012, brass, body, G(side * 0.145, 0.40, 0.04 + side * 0.04)).scale = (1, 1.3, 1)
    # A long coat that opens at the knee.
    robe(body, coat, None, [(0.43, 0.30), (0.365, 0.60), (0.285, 0.98), (0.275, 1.10)], 7, 0.82, gap=0.10, name="CoatSkirt")
    robe(body, coat_dark, None, [(0.33, 0.42), (0.26, 1.0)], 5, 0.80, name="Lining")
    torso = squash(glathe("Torso", [(0.262, 1.00), (0.275, 1.20), (0.325, 1.50), (0.315, 1.64), (0.20, 1.78)], coat, body, segments=30), 0.76)
    lib.subdivide(torso, 1)
    robe(body, coat_dark, None, [(0.425, 1.38), (0.375, 1.56), (0.17, 1.80)], 6, 0.80, name="Capelet")
    for index in range(5):
        for side in (-1, 1):
            lib.sphere("Button%d_%d" % (side, index), 0.020, brass, body, G(side * (0.072 + index * 0.006), 1.10 + index * 0.075, 0.228 + index * 0.012), scale=(1, 0.6, 1))
    shell("Belt", [(0.284, 1.00), (0.286, 1.075)], leather, body, 0.80, 0.032, 0, segments=36)
    lib.box("Buckle", (0.10, 0.04, 0.09), brass, body, G(0, 1.037, 0.245), bevel=0.014)
    gtube("Baldric", [(0.25, 1.70, 0.06), (0.10, 1.48, 0.268), (-0.12, 1.22, 0.245), (-0.26, 1.05, 0.08)], [0.024] * 4, leather, body, 8)
    facing_ring("KeyHoop", 0.085, 0.010, brass, body, (-0.20, 0.92, 0.225))
    collar = shell("Collar", [(0.185, 1.74), (0.215, 1.86), (0.232, 1.99)], coat, body, 0.96, 0.024, segments=36, arc=TAU * 0.78, rotation=(0, math.pi, 0))
    gaunt_face(head, skin, dark, flame, 1.90, 1.05, 0.10)
    # One eye never shuts; a patch covers the other.
    lib.sphere("OpenEye", 0.033, flame, head, G(0.048, 2.060, 0.152), scale=(1.1, 0.6, 1.0))
    facing_ring("Monocle", 0.043, 0.008, brass, head, (0.048, 2.060, 0.160))
    lib.plate("Patch", [(-0.042, 0.03), (0.042, 0.03), (0.035, -0.025), (0.0, -0.042), (-0.035, -0.025)], 0.014, dark, head, G(-0.048, 2.062, 0.148), GR(0, -0.25, 0), bevel=0.005)
    gtube("PatchCord", [(-0.12, 2.10, 0.08), (-0.048, 2.092, 0.155), (0.06, 2.130, 0.135)], [0.006] * 3, dark, head, 6)
    for side in (-1, 1):
        gtube("Moustache%d" % side, [(0, 1.982, 0.158), (side * 0.05, 1.968, 0.150), (side * 0.10, 1.925, 0.115)], [0.013, 0.017, 0.003], coat_dark, head, 8)
    brim = squash(glathe("HatBrim", [(0.12, 2.165), (0.25, 2.15), (0.325, 2.155), (0.325, 2.172), (0.25, 2.172), (0.12, 2.19)], coat_dark, head, segments=44,
                         closed_top=False, closed_bottom=False, wobble=lambda a, h: math.sin(a * 2 + 1.5) * 0.022), 1.0)
    lib.subdivide(brim, 1)
    crown = glathe("HatCrown", [(0.155, 2.165), (0.150, 2.26), (0.162, 2.38), (0.150, 2.40), (0.001, 2.375)], coat_dark, head, segments=32, closed_bottom=False)
    lib.add_bevel(crown, 0.008, 2)
    lib.torus("HatBand", 0.157, 0.018, leather, head, G(0, 2.205, 0), segments=36)
    lib.box("HatBuckle", (0.06, 0.02, 0.05), brass, head, G(0, 2.205, 0.175), bevel=0.010)
    arm("Left", left, (0.32, 1.67, 0.0), (0.49, 1.62, 0.14), (0.53, 1.84, 0.25), [0.098, 0.078, 0.068], coat, coat)
    hand("LeftHand", (0.535, 1.885, 0.275), leather, left, -1.0)
    # The lantern.
    gtube("LanternBail", [(0.535, 1.87, 0.34), (0.535, 1.80, 0.34)], [0.010, 0.010], brass, left, 8)
    facing_ring("LanternRing", 0.045, 0.009, brass, left, (0.535, 1.765, 0.34))
    glathe("LanternCap", [(0.115, 1.655), (0.105, 1.675), (0.055, 1.72), (0.018, 1.735)], brass, left, (0.535, 0, 0.34), segments=24)
    glathe("LanternBase", [(0.095, 1.40), (0.115, 1.415), (0.110, 1.445)], brass, left, (0.535, 0, 0.34), segments=24)
    gtube("LanternFlame", [(0.535, 1.45, 0.34), (0.535, 1.51, 0.34), (0.535, 1.645, 0.34)], [0.045, 0.066, 0.010], flame, left, 14)
    for index in range(6):
        angle = index * TAU / 6
        x, z = 0.535 + math.cos(angle) * 0.098, 0.34 + math.sin(angle) * 0.098
        gtube("LanternBar%d" % index, [(x, 1.44, z), (x, 1.66, z)], [0.010, 0.010], brass, left, 6)
    arm("Right", right, (-0.32, 1.67, 0.0), (-0.42, 1.38, 0.04), (-0.425, 1.19, 0.17), [0.098, 0.078, 0.068], coat, coat)
    for side, pivot, at, tilt in ((1, left, (0.525, 1.80, 0.23), 0.5), (-1, right, (-0.425, 1.21, 0.15), 0.75)):
        lib.torus("Cuff%d" % side, 0.083, 0.018, brass, pivot, G(*at), GR(math.pi / 2 - tilt, 0, 0))
    hand("RightHand", (-0.425, 1.155, 0.215), leather, right)
    gtube("Pole", [(-0.43, 0.10, 0.245), (-0.43, 2.30, 0.245)], [0.020, 0.022], leather, right, 12)
    bands("PoleBand", Vector((-0.43, 1.1, 0.245)), Vector((0, 1, 0)), (-0.97, -0.16, 0.16, 0.9, 1.16), 0.032, brass, right)
    gtube("PoleHook", [(-0.43, 2.28, 0.245), (-0.44, 2.43, 0.245), (-0.54, 2.50, 0.245), (-0.62, 2.43, 0.245), (-0.60, 2.35, 0.245)], [0.022, 0.024, 0.022, 0.017, 0.003], brass, right, 12)
    gtube("PoleSpike", [(-0.43, 2.36, 0.245), (-0.425, 2.58, 0.245)], [0.022, 0.002], brass, right, 10)
    finish(root, os.path.join(out_dir, "watchman.glb"))
    return root



def crewman(out_dir, variant):
    cloth = lib.material("Cloth", ["#4e6d62", "#6a6049"][variant], 0.93)
    trousers = lib.material("Midnight", ["#2a3838", "#33302a"][variant], 0.95)
    stripe = lib.material("Parchment", "#b9b8a2", 0.9)
    skin = lib.material("Skin", "#93aca0", 0.65)
    weed = lib.material("Kelp", "#4f8048", 0.85)
    rope = lib.material("GoldSilk", "#8d7852", 0.9)
    iron = lib.material("Iron", "#6f675f", 0.5, 0.75)
    dark = lib.material("DarkLeather", "#101614", 0.95)
    wood = lib.material("Leather", "#5d4731", 0.85)
    shells = lib.material("Barnacle", "#cdc8b2", 0.9)
    glow = lib.material("SeaGlow", "#c6fff2", 0.2, 0.0, "#4fe0c6", 5.0)
    root, body, head, left, right = rig(["DrownedDeckhand", "DrownedBosun"][variant], (0, 1.56, 0.02), (0.30, 1.42, 0.0))
    for side in (-1, 1):
        step = side * 0.07
        gtube("Leg%d" % side, [(side * 0.115, 0.84, 0), (side * 0.145, 0.44, 0.04 + step * 0.5), (side * 0.150, 0.20, step)], [0.118, 0.095, 0.105], trousers, body)
        gtube("Shin%d" % side, [(side * 0.150, 0.24, step), (side * 0.152, 0.07, step)], [0.052, 0.045], skin, body)
        foot = lib.sphere("Foot%d" % side, 0.085, skin if side == 1 else dark, body, G(side * 0.155, 0.04, step + 0.055), scale=(0.8, 1.55, 0.5))
        for index in range(5):
            angle = index * TAU / 5
            gtube("Rag%d_%d" % (side, index), [(side * 0.150 + math.sin(angle) * 0.095, 0.23, step + math.cos(angle) * 0.095),
                                               (side * 0.150 + math.sin(angle) * 0.105, 0.14 - 0.03 * (index % 2), step + math.cos(angle) * 0.105)], [0.034, 0.003], trousers, body, 6)
    shirt = squash(glathe("Shirt", [(0.235, 0.74), (0.225, 0.86), (0.245, 1.02), (0.295, 1.28), (0.275, 1.42), (0.14, 1.54)], stripe, body, segments=30), 0.74)
    lib.subdivide(shirt, 1)
    for index in range(5):
        ring = lib.torus("Stripe%d" % index, [0.226, 0.238, 0.262, 0.288, 0.292][index] + 0.004, 0.017, cloth, body, G(0, 0.92 + index * 0.095, 0), segments=36)
        ring.scale = (1, 0.74, 1)
    shell("Jacket", [(0.295, 0.70), (0.265, 0.92), (0.325, 1.28), (0.30, 1.43), (0.15, 1.55)], cloth, body, 0.80, 0.026, segments=44, arc=TAU * 0.70, rotation=(0, math.pi, 0),
          wobble=lambda a, h: (0.02 * math.sin(a * 17) if h < 0.75 else 0.0))
    belt = lib.torus("RopeBelt", 0.245, 0.023, rope, body, G(0, 0.81, 0), segments=36)
    belt.scale = (1, 0.80, 1)
    gtube("RopeEnd", [(0.05, 0.80, 0.205), (0.06, 0.64, 0.225), (0.045, 0.52, 0.235)], [0.016, 0.016, 0.022], rope, body, 8)
    for index in range(6):
        x = -0.25 + index * 0.10
        low = 0.92 + (index * 7 % 4) * 0.07
        gtube("Weed%d" % index, [(x, 1.45, 0.12), (x * 1.15, 1.30, 0.235), (x * 1.05, (low + 1.3) * 0.5, 0.245), (x * 1.15, low, 0.255)], [0.018, 0.024, 0.019, 0.003], weed, body, 8)
    for index, at in enumerate(((0.22, 1.20, 0.19), (0.27, 1.13, 0.15), (0.19, 1.11, 0.22), (-0.24, 0.96, 0.15))):
        glathe("Shell%d" % index, [(0.032, 0.0), (0.020, 0.032), (0.011, 0.033), (0.007, 0.010)], shells, body, at, (math.pi / 2 - 0.2, 0, math.atan2(at[0], at[2])), segments=10)
    gtube("Neck", [(0, 1.48, 0), (0, 1.62, 0.01)], [0.065, 0.06], skin, head)
    gaunt_face(head, skin, dark, glow, 1.56, 1.08, 0.085)
    lib.sphere("Skull", 0.132, skin, head, G(0, 1.75, -0.005), scale=(0.95, 1.0, 1.05))
    if variant == 0:
        cap = glathe("Cap", [(0.150, 1.78), (0.152, 1.83), (0.135, 1.91), (0.075, 1.965), (0.001, 1.975)], cloth, head, (0, 0, -0.005), segments=30, closed_bottom=False)
        lib.subdivide(cap, 1)
        lib.torus("CapRoll", 0.150, 0.027, cloth, head, G(0, 1.795, -0.005), segments=34)
        lib.sphere("CapKnot", 0.035, weed, head, G(0.03, 1.985, -0.02))
    else:
        scarf = glathe("Bandana", [(0.142, 1.78), (0.145, 1.84), (0.115, 1.91), (0.055, 1.945), (0.001, 1.95)], lib.material("Wine", "#7c3440", 0.9), head, (0, 0, -0.005), segments=30, closed_bottom=False)
        lib.subdivide(scarf, 1)
        for side in (-1, 1):
            gtube("ScarfTail%d" % side, [(0, 1.80, -0.14), (side * 0.05, 1.72, -0.20), (side * 0.07, 1.60, -0.21)], [0.026, 0.032, 0.004], lib.material("Wine", "#7c3440", 0.9), head, 8)
        facing_ring("EarRing", 0.026, 0.006, rope, head, (0.135, 1.645, 0.03), 1.2)
    for index in range(5):
        x = (index - 2) * 0.034
        gtube("Strand%d" % index, [(x, 1.60, 0.115 - abs(x) * 0.6), (x * 1.5, 1.52, 0.145), (x * 1.6, 1.43 + abs(x), 0.17)], [0.014, 0.016, 0.003], weed, head, 7)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.385, 1.15, 0.03), (side * 0.385, 0.95, 0.15)
        gtube(tag + "Sleeve", [(side * 0.29, 1.43, 0), (side * 0.36, 1.24, 0.02), (side * 0.385, 1.13, 0.035)], [0.098, 0.088, 0.100], cloth, pivot)
        gtube(tag + "Fore", [elbow, wrist], [0.060, 0.046], skin, pivot)
        hand(tag + "Hand", (side * 0.385, 0.92, 0.185), skin, pivot, -side)
    if variant == 0:
        gtube("Boathook", [(-0.385, 0.46, 0.235), (-0.385, 1.84, 0.235)], [0.021, 0.023], wood, right, 12)
        bands("HookBand", Vector((-0.385, 1.0, 0.235)), Vector((0, 1, 0)), (0.70, 0.80), 0.034, iron, right)
        gtube("HookSpike", [(-0.385, 1.82, 0.235), (-0.385, 2.06, 0.235)], [0.026, 0.002], iron, right, 10)
        gtube("HookCurl", [(-0.385, 1.85, 0.235), (-0.385, 1.93, 0.31), (-0.385, 1.89, 0.39), (-0.385, 1.81, 0.38)], [0.022, 0.022, 0.017, 0.003], iron, right, 10)
    else:
        for index in range(9):
            facing_ring("Chain%d" % index, 0.038, 0.0125, iron, right, (-0.385, 0.87 - index * 0.058, 0.235 + 0.01 * math.sin(index)), 0.1 if index % 2 else 1.4)
        lib.sphere("Shot", 0.105, iron, right, G(-0.385, 0.285, 0.24))
        rivets("ShotSpike", [(-0.385 + 0.1 * math.cos(a), 0.285 + 0.1 * math.sin(a), 0.24) for a in (0.3, 1.2, 2.2, 3.3, 4.2, 5.3)], 0.022, iron, right)
    finish(root, os.path.join(out_dir, "crewman%d.glb" % variant))
    return root


def captain(out_dir):
    coat = lib.material("Ink", "#3f5282", 0.88)
    coat_dark = lib.material("Midnight", "#1a2238", 0.94)
    trim = lib.material("Brass", "#cda55c", 0.38, 0.8)
    skin = lib.material("Skin", "#93aca0", 0.65)
    steel = lib.material("Steel", "#c0cace", 0.28, 0.9)
    weed = lib.material("Kelp", "#4f8048", 0.85)
    dark = lib.material("DarkLeather", "#101216", 0.95)
    cloth = lib.material("Parchment", "#c3bda6", 0.9)
    shells = lib.material("Barnacle", "#cdc8b2", 0.9)
    glow = lib.material("SeaGlow", "#c6fff2", 0.2, 0.0, "#4fe0c6", 5.0)
    root, body, head, left, right = rig("WreckCaptain", (0, 1.90, 0.02), (0.38, 1.76, 0.0))
    for side in (-1, 1):
        step = side * 0.08
        boot = glathe("Boot%d" % side, [(0.105, 0.0), (0.11, 0.07), (0.088, 0.18), (0.10, 0.56), (0.135, 0.64)], dark, body, (side * 0.165, 0, 0.03 + step), segments=22)
        boot.scale = (1, 1.3, 1)
        lib.subdivide(boot, 1)
        gtube("Thigh%d" % side, [(side * 0.14, 1.02, 0), (side * 0.165, 0.60, 0.02 + step * 0.6)], [0.135, 0.105], cloth, body)
    robe(body, coat, None, [(0.47, 0.38), (0.39, 0.72), (0.30, 1.08), (0.295, 1.16)], 7, 0.84, gap=0.22, name="CoatTails", tatter=0.02)
    torso = squash(glathe("Waistcoat", [(0.275, 1.00), (0.285, 1.20), (0.35, 1.54), (0.335, 1.70), (0.16, 1.86)], cloth, body, segments=30), 0.76)
    lib.subdivide(torso, 1)
    shell("Coat", [(0.305, 1.02), (0.315, 1.22), (0.385, 1.54), (0.365, 1.71), (0.17, 1.87)], coat, body, 0.80, 0.030, segments=48, arc=TAU * 0.76, rotation=(0, math.pi, 0))
    for side in (-1, 1):
        lib.plate("Lapel%d" % side, flip([(0.0, 0.25), (0.0, -0.36), (0.07, -0.34), (0.165, 0.06), (0.12, 0.28)], side), 0.03, coat_dark, body, G(side * 0.105, 1.50, 0.262), GR(0.02, side * 0.30, side * 0.05), bevel=0.012)
        for index in range(4):
            lib.sphere("Button%d_%d" % (side, index), 0.024, trim, body, G(side * (0.150 + index * 0.022), 1.24 + index * 0.125, 0.287 - index * 0.002), scale=(1, 0.6, 1))
        lib.sphere("Epaulette%d" % side, 0.135, trim, body, G(side * 0.375, 1.80, 0), scale=(1.1, 1.0, 0.36))
        for index in range(9):
            angle = -1.5 + index * 0.375
            x, z = side * (0.385 + math.cos(angle) * 0.125), math.sin(angle) * 0.125
            gtube("Fringe%d_%d" % (side, index), [(x, 1.79, z), (x + side * 0.015, 1.70, z * 1.05)], [0.015, 0.011], trim, body, 6)
    shell("Sash", [(0.315, 1.02), (0.312, 1.12)], lib.material("Wine", "#8a3a48", 0.85), body, 0.82, 0.034, 0, segments=40)
    lib.box("Buckle", (0.12, 0.04, 0.11), trim, body, G(0, 1.07, 0.272), bevel=0.016)
    lib.plate("Cravat", [(-0.06, 0.0), (0.06, 0.0), (0.085, -0.22), (0.0, -0.28), (-0.085, -0.22)], 0.03, cloth, body, G(0, 1.83, 0.185), GR(-0.22, 0, 0), bevel=0.012)
    for index, at in enumerate(((-0.28, 1.60, 0.22), (-0.33, 1.53, 0.18), (-0.25, 1.52, 0.255), (0.35, 0.60, 0.30), (0.29, 0.52, 0.35))):
        glathe("Shell%d" % index, [(0.036, 0.0), (0.022, 0.036), (0.013, 0.037), (0.008, 0.012)], shells, body, at, (math.pi / 2 - 0.2, 0, math.atan2(at[0], at[2])), segments=10)
    for index in range(4):
        x = (-0.34, -0.22, 0.24, 0.36)[index]
        gtube("Weed%d" % index, [(x, 1.80, 0.06), (x * 1.05, 1.62, 0.26), (x * 1.05, 1.34 + index % 2 * 0.1, 0.27)], [0.018, 0.024, 0.003], weed, body, 8)
    gtube("Neck", [(0, 1.80, 0), (0, 1.98, 0.01)], [0.075, 0.07], skin, head)
    gaunt_face(head, skin, dark, glow, 1.90, 1.18, 0.10)
    lib.sphere("Skull", 0.142, skin, head, G(0, 2.10, -0.01), scale=(0.95, 1.0, 1.05))
    for index in range(11):
        x = (index - 5) * 0.022
        gtube("Beard%d" % index, [(x, 1.965, 0.145 - abs(x) * 0.55), (x * 1.5, 1.85, 0.20 - abs(x) * 0.3), (x * 1.6 + 0.012 * math.sin(index), 1.66 + abs(x) * 1.1, 0.245)], [0.020, 0.024, 0.003], weed, head, 8)
    # A tricorn with a braided edge.
    corner = lambda a: 0.5 + 0.5 * math.cos(3 * (a - math.pi / 2))
    brim = glathe("TricornBrim", [(0.15, 2.215), (0.24, 2.205), (0.285, 2.235), (0.292, 2.262)], coat_dark, head, segments=60, closed_top=False, closed_bottom=False,
                  wobble=lambda a, h: (h - 2.2) * 2.2 * (corner(a) - 0.45))
    for vertex in brim.data.vertices:
        angle = math.atan2(-vertex.co.y, vertex.co.x)
        if vertex.co.z > 2.22:
            vertex.co.z += 0.10 * (1.0 - corner(angle))
    lib.solidify(brim, 0.022)
    lib.subdivide(brim, 1)
    edge = []
    for index in range(49):
        angle = TAU * index / 48
        r = 0.292 + 0.062 * 2.2 * (corner(angle) - 0.45)
        edge.append((math.cos(angle) * r, 2.268 + 0.10 * (1.0 - corner(angle)), math.sin(angle) * r))
    gtube("TricornBraid", edge, [0.013] * 49, trim, head, 8)
    crown = glathe("TricornCrown", [(0.160, 2.205), (0.155, 2.30), (0.115, 2.375), (0.001, 2.395)], coat_dark, head, segments=32, closed_bottom=False)
    lib.subdivide(crown, 1)
    lib.sphere("Cockade", 0.045, trim, head, G(0.10, 2.315, 0.20), scale=(1, 0.5, 1))
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        elbow, wrist = (side * 0.49, 1.44, 0.03), (side * 0.485, 1.22, 0.16)
        arm(tag, pivot, (side * 0.38, 1.76, 0), elbow, wrist, [0.115, 0.09, 0.09], coat, coat)
        gtube(tag + "Cuff", [(side * 0.487, 1.28, 0.125), (side * 0.484, 1.20, 0.172)], [0.108, 0.118], coat_dark, pivot, 22)
        lib.torus(tag + "CuffBraid", 0.116, 0.012, trim, pivot, G(side * 0.484, 1.20, 0.172), GR(math.pi / 2 - 0.55, 0, 0))
        hand(tag + "Hand", (side * 0.482, 1.135, 0.215), skin, pivot, -side)
    gtube("LampBail", [(0.482, 1.11, 0.27), (0.482, 1.02, 0.27)], [0.010, 0.010], steel, left, 8)
    bell("LampBell", 0.112, 0.20, trim, left, (0.482, 0.82, 0.27))
    lamp = lib.empty("CallLamp", left, G(0.482, 0.84, 0.27))
    lib.sphere("LampGlow", 0.072, glow, lamp, G(0.482, 0.835, 0.27))
    grip = Vector((-0.482, 1.135, 0.265))
    gtube("Grip", [(-0.482, 1.07, 0.20), (-0.482, 1.18, 0.32)], [0.024, 0.024], dark, right, 10)
    gtube("Guard", [(-0.482, 1.05, 0.19), (-0.482, 1.02, 0.30), (-0.482, 1.10, 0.39), (-0.482, 1.20, 0.35)], [0.013, 0.018, 0.018, 0.020], trim, right, 10)
    spine = [(-0.485, 1.20, 0.345), (-0.505, 1.48, 0.53), (-0.535, 1.74, 0.64), (-0.575, 1.98, 0.66)]
    gtube("Blade", spine, [0.040, 0.048, 0.044, 0.003], steel, right, 10)
    finish(root, os.path.join(out_dir, "captain.glb"))
    return root


BUILDERS = {
    "mourner0": lambda out: mourner(out, 0), "mourner1": lambda out: mourner(out, 1), "mourner2": lambda out: mourner(out, 2),
    "verger": verger, "anchorite": anchorite, "watchman": watchman,
    "crewman0": lambda out: crewman(out, 0), "crewman1": lambda out: crewman(out, 1), "captain": captain,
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
            preview(root, os.path.join(preview_dir, name + ".png"), 2.4)


if __name__ == "__main__":
    main()
