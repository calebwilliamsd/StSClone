"""Render the vertical slice's card illustrations.

Usage:
  blender -b --factory-startup -P art/blender/card_art.py -- <output dir> [card id ...]

Each card is a small lit diorama built from the same primitives as the
characters, rendered in Cycles and passed through a Kuwahara filter for a
painted finish. Output files are <card id>.png at 712x504.
"""
import math
import os
import random
import sys

sys.path.append(os.path.dirname(__file__))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import lib  # noqa: E402
from characters import bell  # noqa: E402

WIDTH, HEIGHT = 712, 504
MOODS = {
    "attack": ("#2a0f0c", "#ff9a5a", "#ff5a3a"),
    "skill": ("#0b1d22", "#9fe8ff", "#3fc7b0"),
    "power": ("#211806", "#ffd88a", "#ffb02e"),
}


def mats():
    return {
        "bronze": lib.material("Bronze", "#b07a4c", 0.35, 0.9),
        "brass": lib.material("Brass", "#d9b46e", 0.3, 0.95),
        "copper": lib.material("Copper", "#c9774a", 0.38, 0.9),
        "iron": lib.material("Iron", "#4a4f58", 0.5, 0.85),
        "steel": lib.material("Steel", "#9aa3ad", 0.3, 0.9),
        "wood": lib.material("Wood", "#6b4a2e", 0.75),
        "dark_wood": lib.material("DarkWood", "#3d2a1c", 0.8),
        "leather": lib.material("Leather", "#5a3a2c", 0.7),
        "cloth": lib.material("ClothBlue", "#2f5d7a", 0.9),
        "stone": lib.material("Stone", "#5d6270", 0.9),
        "ember": lib.material("EmberGlow", "#ffb35a", 0.4, 0.0, "#ff8a2a", 18.0),
        "spark": lib.material("Spark", "#fff1c8", 0.3, 0.0, "#ffd27a", 40.0),
        "teal_glow": lib.material("TealGlow", "#6ff0d8", 0.3, 0.0, "#4fe0c8", 14.0),
        "blue_glow": lib.material("BlueGlow", "#8fd0ff", 0.3, 0.0, "#6fb8ff", 10.0),
        "red_glow": lib.material("RedGlow", "#ff6a4a", 0.3, 0.0, "#ff3a1a", 14.0),
        "gold_glow": lib.material("GoldGlow", "#ffd27a", 0.3, 0.0, "#ffc040", 16.0),
    }


def stage(kind, camera_location=(0, -4.2, 1.4), target=(0, 0, 1.0), lens=50, key=(3, -3, 4)):
    background, key_color, accent = MOODS[kind]
    lib.world_color(background, 0.15)
    backdrop = lib.material("Backdrop", background, 0.95)
    wall = lib.box("Wall", (14, 0.4, 9), backdrop, None, (0, 4.0, 2.5), bevel=0)
    lib.displace(wall, 0.25, 0.8)
    floor = lib.box("Floor", (14, 10, 0.2), lib.material("FloorStone", "#2a2730", 0.9), None, (0, 0, -0.1), bevel=0)
    lib.light("SPOT", (0.4, 0.5, 1.2), 2500, accent, 1.5, (0.6, 3.8, 2.0), spot_size=1.3)
    cam = lib.camera(Vector(camera_location), Vector(target), lens)
    lib.light("AREA", key, 1400, key_color, 2.5, target)
    lib.light("AREA", (-3.5, 1.5, 2.5), 900, accent, 3.0, target)
    lib.light("AREA", (0.5, 3.0, 4.5), 600, "#ffffff", 2.0, target)
    return cam


def sparks(m, center, count=24, spread=1.2, seed=1, material="spark"):
    random.seed(seed)
    center = Vector(center)
    for i in range(count):
        direction = Vector((random.uniform(-1, 1), random.uniform(-0.6, 0.4), random.uniform(-0.3, 1))).normalized()
        start = center + direction * random.uniform(0.1, spread)
        lib.tube("Spark%d" % i, [tuple(start), tuple(start + direction * random.uniform(0.08, 0.25))],
                 [0.012, 0.004], m[material], None, segments=5)


def shard(name, mat, location, size, rotation, seed):
    random.seed(seed)
    outline = [(0, size * 1.6), (size * 0.5, size * 0.3), (size * 0.25, -size * 0.9), (-size * 0.35, -size * 0.6), (-size * 0.45, size * 0.4)]
    return lib.plate(name, outline, size * 0.25, mat, None, location, rotation, bevel=size * 0.05)


def chain(m, top, bottom, links=8, mat="iron", size=0.07):
    top, bottom = Vector(top), Vector(bottom)
    for i in range(links):
        point = top.lerp(bottom, i / max(1, links - 1))
        lib.torus("Link%d" % i, size, size * 0.28, m[mat], None, tuple(point),
                  (math.pi / 2, 0, (i % 2) * math.pi / 2), segments=14, sides=6)


def gear(name, mat, location, radius, teeth, rotation=(math.pi / 2, 0, 0), depth=0.12):
    disc = lib.cylinder(name, radius, depth, mat, None, location, rotation, segments=48)
    for i in range(teeth):
        angle = math.tau * i / teeth
        local = Vector((math.cos(angle) * (radius + 0.05), 0.0, math.sin(angle) * (radius + 0.05)))
        tooth = lib.box(name + "Tooth%d" % i, (0.09, depth, 0.1), mat, None, (0, 0, 0), (0, -angle, 0), bevel=0.01)
        tooth.location = Vector(location) + local
        tooth.rotation_euler = (0, -angle, 0)
    lib.cylinder(name + "Hub", radius * 0.3, depth * 1.4, mat, None, location, rotation, segments=24)
    return disc


def bell_at(m, location, radius=0.7, height=1.1, tilt=(0, 0, 0), material="bronze"):
    # bell() works in Godot axes; convert a Blender location back.
    x, y, z = location
    shell = bell("Bell", radius, height, m[material], None, (x, z, -y), tilt, segments=48)
    if tilt == (0, 0, 0):
        lib.torus("BellLip", radius * 1.04, radius * 0.04, m["brass"], None, (x, y, z + height * 0.05))
        lib.torus("BellBand", radius * 0.72, radius * 0.025, m["brass"], None, (x, y, z + height * 0.62))
        lib.torus("BellLoop", radius * 0.16, radius * 0.05, m["iron"], None, (x, y, z + height * 1.05), (math.pi / 2, 0, 0))
    return shell


def hammer(m, head, direction, length=1.6):
    head = Vector(head)
    direction = Vector(direction).normalized()
    lib.tube("Haft", [tuple(head - direction * length), tuple(head)], [0.05, 0.045], m["leather"], None, 10)
    bell_at(m, tuple(head), 0.24, 0.45, (math.pi / 2, 0, 0.3), "copper")
    lib.torus("Lip", 0.24, 0.035, m["brass"], None, tuple(head + Vector((0.06, -0.2, 0.0))), (math.pi / 2, 0, 0.3))


# --- Scenes ----------------------------------------------------------------

def scene_bellHammer(m):
    stage("attack", (0.4, -4.0, 1.6), (0, 0, 1.1), 55)
    bell_at(m, (0.75, 0.6, 0.35), 0.85, 1.4)
    hammer(m, (-0.35, -0.3, 1.35), (-1, -0.2, -0.6))
    sparks(m, (0.15, -0.1, 1.2), 34, 1.1)
    lib.light("POINT", (0.1, -0.4, 1.2), 300, "#ffb35a", 0.2)


def scene_closeShutters(m):
    stage("skill", (1.6, -5.6, 1.8), (0, 0, 1.2), 45)
    for part, size, where in (("Lintel", (2.8, 0.5, 0.35), (0, 0.05, 2.5)), ("Sill", (2.8, 0.6, 0.3), (0, 0.05, -0.05)),
                              ("JambL", (0.35, 0.5, 2.6), (-1.25, 0.05, 1.2)), ("JambR", (0.35, 0.5, 2.6), (1.25, 0.05, 1.2))):
        lib.box(part, size, m["stone"], None, where, bevel=0.04)
    for side in (-1, 1):
        panel = lib.box("Shutter%d" % side, (0.95, 0.1, 2.3), m["wood"], None, (side * 0.52, 0, 1.2), (0, 0, side * 0.32), bevel=0.02)
        for row in (0.35, 1.2, 2.05):
            lib.box("Band%d%.1f" % (side, row), (1.0, 0.13, 0.09), m["iron"], None, (side * 0.52, -0.02, row), (0, 0, side * 0.32), bevel=0.01)
        for plank in range(4):
            lib.box("Plank%d%d" % (side, plank), (0.02, 0.12, 2.25), m["dark_wood"], None,
                    (side * (0.12 + plank * 0.24), -0.05 + side * plank * 0.05, 1.2), (0, 0, side * 0.32), bevel=0)
    lib.box("GapGlow", (0.12, 0.05, 2.2), m["blue_glow"], None, (0, 0.6, 1.2), bevel=0)
    lib.light("POINT", (0, 1.0, 1.2), 900, "#8fd0ff", 0.5)


def scene_hookAndBrace(m):
    stage("attack", (0.6, -5.6, 1.7), (0, 0, 1.3), 45)
    points = [(-0.2 + 0.55 * math.cos(a), 0, 1.0 + 0.55 * math.sin(a)) for a in [math.pi * (1.05 + i * 0.12) for i in range(9)]]
    points = [(-0.75, 0, 2.6), (-0.75, 0, 1.0)] + [(-0.2 + 0.55 * math.cos(math.pi + i * 0.4), 0, 1.0 + 0.55 * math.sin(math.pi + i * 0.4)) for i in range(1, 8)]
    lib.tube("Hook", points, [0.13, 0.13, 0.13, 0.12, 0.11, 0.1, 0.085, 0.06, 0.025], m["steel"], None, 14)
    chain(m, (-0.75, 0, 4.0), (-0.75, 0, 2.7), 9)
    shield = bell_at(m, (0.75, -0.6, 0.9), 0.75, 0.38, (math.pi / 2 - 0.3, 0.0, 0.5), "brass")
    lib.torus("ShieldRing", 0.62, 0.04, m["copper"], None, (0.8, -0.85, 0.9), (1.3, 0, -0.5))
    sparks(m, (0.2, -0.3, 1.0), 14, 0.5, 3)


def scene_hushCloth(m):
    stage("skill", (0.3, -4.4, 1.5), (0, 0, 1.0), 50)
    bell_at(m, (0, 0.4, 0.15), 0.8, 1.35)
    drape = lib.lathe("Cloth", [(0.98, 0.05), (0.96, 0.4), (0.82, 0.9), (0.62, 1.35), (0.25, 1.62), (0.02, 1.7)], m["cloth"], None,
                      48, (0, 0.4, 0), wobble=lambda a, h: math.sin(a * 9 + h * 2) * 0.05 * (1.8 - h))
    lib.solidify(drape, 0.03)
    lib.subdivide(drape, 2)
    lib.light("SPOT", (0.5, -1.5, 3.8), 900, "#bfe6ff", 0.4, (0, 0.4, 1.0), spot_size=0.9)
    for i in range(14):
        random.seed(i)
        lib.sphere("Mote%d" % i, 0.02, m["blue_glow"], None, (random.uniform(-1.5, 1.5), random.uniform(-0.5, 0.5), random.uniform(0.3, 2.4)))


def scene_markTheSeam(m):
    stage("skill", (0.2, -3.0, 1.4), (0, 0.5, 1.2), 45)
    bell_at(m, (0, 0.5, 0.0), 1.4, 2.2)
    crack = [(-0.35, -0.42, 2.0), (-0.15, -0.55, 1.6), (-0.3, -0.62, 1.2), (-0.05, -0.68, 0.8), (-0.2, -0.75, 0.4)]
    lib.tube("Crack", crack, [0.02, 0.035, 0.04, 0.03, 0.015], m["ember"], None, 8)
    for angle in (0.7, -0.7):
        lib.box("Mark%.1f" % angle, (0.55, 0.03, 0.07), m["teal_glow"], None, (0.35, -0.63, 1.35), (0, angle, 0), bevel=0.01)
    lib.cylinder("Chalk", 0.04, 0.4, lib.material("Chalk", "#e8e2d0", 0.9), None, (0.9, -0.9, 1.1), (0.4, 0.9, 0.2))


def scene_tearTheClapper(m):
    stage("skill", (0.3, -4.2, 1.4), (0, 0, 1.2), 50)
    bell_at(m, (0.2, 0.6, 1.0), 0.9, 1.4, (0.0, 0.0, 0.0))
    lib.tube("Clapper", [(0.0, -0.1, 1.9), (-0.45, -0.4, 1.0)], [0.06, 0.05], m["iron"], None, 10)
    lib.sphere("ClapperBall", 0.22, m["iron"], None, (-0.5, -0.43, 0.85))
    for i in range(7):
        random.seed(10 + i)
        shard("Splinter%d" % i, m["copper"], (random.uniform(-1.2, 1.0), random.uniform(-0.9, -0.2), random.uniform(0.5, 2.2)),
              random.uniform(0.08, 0.16), (random.uniform(0, 3), random.uniform(0, 3), random.uniform(0, 3)), i)
    sparks(m, (-0.1, -0.2, 1.8), 18, 0.8, 5)


def scene_woundUp(m):
    stage("skill", (0.2, -4.0, 1.4), (0, 0, 1.1), 50)
    gear("BigGear", m["brass"], (0.55, 0.3, 1.1), 0.8, 18)
    gear("SmallGear", m["copper"], (-0.55, 0.0, 1.55), 0.45, 11)
    coil = [(math.cos(t) * (0.15 + t * 0.045), -0.3, 0.75 + math.sin(t) * (0.15 + t * 0.045)) for t in [i * 0.25 for i in range(40)]]
    lib.tube("Spring", [(x - 0.6, y, z) for x, y, z in coil], [0.03] * len(coil), m["steel"], None, 8)
    lib.tube("KeyStem", [(-0.6, -0.3, 0.75), (-0.6, -1.0, 0.75)], [0.05, 0.05], m["brass"], None, 10)
    lib.torus("KeyBow", 0.22, 0.05, m["brass"], None, (-0.6, -1.1, 0.75), (math.pi / 2, 0, 0))
    lib.light("POINT", (0.0, -0.6, 1.2), 400, "#ffb35a", 0.3)
    sparks(m, (0.0, -0.3, 1.2), 10, 0.9, 7, "ember")


def scene_forkedClapper(m):
    stage("attack", (0.2, -4.2, 1.5), (0, 0, 1.2), 50)
    bell_at(m, (0.8, 0.6, 0.4), 0.85, 1.35)
    lib.tube("Haft", [(-1.6, -0.6, 0.4), (-0.3, -0.2, 1.3)], [0.05, 0.045], m["iron"], None, 10)
    for prong in (-1, 1):
        lib.tube("Prong%d" % prong, [(-0.3, -0.2, 1.3), (0.0, -0.2 + prong * 0.05, 1.45 + prong * 0.25), (0.25, -0.2, 1.5 + prong * 0.32)],
                 [0.045, 0.04, 0.03], m["steel"], None, 10)
        lib.sphere("Tip%d" % prong, 0.09, m["steel"], None, (0.27, -0.2, 1.5 + prong * 0.32))
    for i in range(4):
        arc = lib.torus("Arc%d" % i, 1.0 + i * 0.18, 0.012, m["gold_glow"], None, (-0.6, -0.2, 0.6), (math.pi / 2, 0, 0))
    sparks(m, (0.35, -0.1, 1.4), 26, 0.8, 9)


def scene_hangingWeight(m):
    stage("attack", (0.0, -5.4, 1.6), (0, 0, 1.9), 45)
    chain(m, (0, 0, 4.2), (0, 0, 2.55), 12, "iron", 0.08)
    lib.lathe("Weight", [(0.2, 0.0), (0.55, 0.12), (0.62, 0.55), (0.5, 0.95), (0.18, 1.1), (0.1, 1.2)], m["iron"], None, 40, (0, 0, 1.25))
    lib.torus("WeightBand", 0.6, 0.04, m["brass"], None, (0, 0, 1.6))
    for i in range(9):
        x = -0.55 + i * 0.14
        lib.box("Streak%d" % i, (0.012, 0.012, 0.9 + (i % 3) * 0.3), lib.material("Streak", "#ffe0b0", 0.5, 0.0, "#ffd0a0", 3.0), None,
                (x, -0.2, 2.9 + (i % 2) * 0.2), bevel=0)
    for i in range(16):
        random.seed(30 + i)
        lib.sphere("Dust%d" % i, random.uniform(0.04, 0.1), lib.material("Dust", "#8a7a6a", 1.0), None,
                   (random.uniform(-1.4, 1.4), random.uniform(-0.5, 0.3), random.uniform(0.0, 0.5)))


def scene_ringTheFault(m):
    stage("attack", (0.2, -4.2, 1.4), (0, 0, 1.2), 50)
    bell_at(m, (0, 0.4, 0.3), 0.85, 1.4)
    for i in range(4):
        lib.torus("Wave%d" % i, 1.05 + i * 0.35, 0.02 - i * 0.003, m["red_glow"], None, (0, 0.4, 1.0), (math.pi / 2, 0, 0), segments=64)
    lib.tube("Fault", [(0.1, -0.45, 1.6), (-0.05, -0.55, 1.2), (0.12, -0.62, 0.8)], [0.02, 0.035, 0.02], m["ember"], None, 8)


def scene_crownTheClapper(m):
    stage("power", (0.0, -4.6, 1.0), (0, 0, 1.0), 45)
    lib.tube("Clapper", [(0, 0, 0.2), (0, 0, 1.3)], [0.07, 0.06], m["iron"], None, 10)
    lib.sphere("Ball", 0.32, m["iron"], None, (0, 0, 0.2))
    crown = lib.lathe("Crown", [(0.32, 1.55), (0.34, 1.75)], m["brass"], None, 32, closed_top=False, closed_bottom=False)
    lib.solidify(crown, 0.03)
    for i in range(7):
        angle = math.tau * i / 7
        tip = lib.lathe("Point%d" % i, [(0.06, 0.0), (0.001, 0.22)], m["brass"], None, 8,
                        (math.cos(angle) * 0.33, math.sin(angle) * 0.33, 1.73))
        lib.sphere("Jewel%d" % i, 0.035, m["red_glow"], None, (math.cos(angle) * 0.35, math.sin(angle) * 0.35, 1.65))
    for i in range(3):
        lib.torus("Aura%d" % i, 0.5 + i * 0.25, 0.015, m["gold_glow"], None, (0, 0, 1.0 + i * 0.25))
    lib.light("POINT", (0, -0.5, 1.6), 500, "#ffcf7a", 0.3)


def scene_copperSplinter(m):
    stage("attack", (0.0, -3.0, 1.2), (0, 0, 1.2), 55)
    shard("Main", m["copper"], (0, 0, 1.2), 0.55, (0.3, 0.6, 0.4), 1)
    for i in range(5):
        random.seed(50 + i)
        shard("Small%d" % i, m["copper"], (random.uniform(-1.1, 1.1), random.uniform(-0.3, 0.3), random.uniform(0.6, 1.9)),
              random.uniform(0.08, 0.15), (random.uniform(0, 3), random.uniform(0, 3), random.uniform(0, 3)), 60 + i)
    sparks(m, (0, -0.2, 1.2), 22, 1.0, 11)


def scene_ratchetStep(m):
    stage("attack", (0.6, -5.2, 1.9), (0, 0, 1.5), 45)
    gear("Ratchet", m["steel"], (0.1, 0.2, 1.1), 0.85, 16)
    lib.box("Pawl", (0.9, 0.12, 0.16), m["brass"], None, (-0.85, -0.05, 1.85), (0, 0.5, 0), bevel=0.03)
    lib.box("Boot", (0.5, 0.9, 0.35), m["leather"], None, (-0.2, -0.6, 2.35), (0.2, 0.3, 0), bevel=0.08)
    sparks(m, (-0.5, -0.2, 1.7), 16, 0.6, 13)


def scene_latchkey(m):
    stage("attack", (0.0, -3.4, 1.3), (0, 0, 1.2), 50)
    lib.tube("Shaft", [(-0.9, 0, 1.2), (0.7, 0, 1.2)], [0.07, 0.07], m["brass"], None, 12)
    lib.torus("Bow", 0.32, 0.07, m["brass"], None, (-1.2, 0, 1.2), (math.pi / 2, 0, 0))
    for i, height in enumerate((0.3, 0.18, 0.26)):
        lib.box("Bit%d" % i, (0.12, 0.08, height), m["brass"], None, (0.45 + i * 0.13, 0, 1.2 - height / 2), bevel=0.01)
    lib.box("Latch", (0.6, 0.3, 1.0), m["iron"], None, (1.2, 0.4, 1.2), bevel=0.04)
    sparks(m, (0.8, -0.1, 1.2), 14, 0.5, 17)


def scene_rushwork(m):
    stage("skill", (0.0, -4.0, 1.4), (0, 0, 1.2), 50)
    gear("Blur", m["copper"], (0, 0.3, 1.2), 0.9, 20)
    for i in range(6):
        lib.torus("Whirl%d" % i, 0.4 + i * 0.13, 0.01, m["ember"], None, (0, -0.1, 1.2), (math.pi / 2, 0, i * 0.4))
    for i in range(3):
        random.seed(70 + i)
        shard("Bit%d" % i, m["copper"], (random.uniform(-1.2, 1.2), -0.5, random.uniform(0.5, 2.0)), 0.12,
              (random.uniform(0, 3), random.uniform(0, 3), 0.0), 70 + i)
    sparks(m, (0, -0.3, 1.2), 20, 1.2, 19, "ember")


CARDS = {
    "bellHammer": ("attack", scene_bellHammer), "closeShutters": ("skill", scene_closeShutters),
    "hookAndBrace": ("attack", scene_hookAndBrace), "hushCloth": ("skill", scene_hushCloth),
    "markTheSeam": ("skill", scene_markTheSeam), "tearTheClapper": ("skill", scene_tearTheClapper),
    "woundUp": ("skill", scene_woundUp), "forkedClapper": ("attack", scene_forkedClapper),
    "hangingWeight": ("attack", scene_hangingWeight), "ringTheFault": ("attack", scene_ringTheFault),
    "crownTheClapper": ("power", scene_crownTheClapper), "copperSplinter": ("attack", scene_copperSplinter),
    "ratchetStep": ("attack", scene_ratchetStep), "latchkey": ("attack", scene_latchkey),
    "rushwork": ("skill", scene_rushwork),
}


def painterly():
    scene = bpy.context.scene
    tree = bpy.data.node_groups.new("Paint", "CompositorNodeTree")
    scene.compositing_node_group = tree
    tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    render = tree.nodes.new("CompositorNodeRLayers")
    kuwahara = tree.nodes.new("CompositorNodeKuwahara")
    output = tree.nodes.new("NodeGroupOutput")
    for name, value in (("Size", 7), ("Uniformity", 4), ("Sharpness", 0.6), ("Eccentricity", 1.0)):
        if name in kuwahara.inputs:
            kuwahara.inputs[name].default_value = value
    tree.links.new(render.outputs["Image"], kuwahara.inputs["Image"])
    tree.links.new(kuwahara.outputs["Image"], output.inputs[0])


def render_card(card_id, out_dir):
    lib.reset_scene()
    m = mats()
    CARDS[card_id][1](m)
    lib.render_settings(WIDTH, HEIGHT, 96)
    try:
        painterly()
    except Exception as error:  # Render unfiltered if the compositor API differs.
        print("Painterly filter unavailable:", error)
    bpy.context.scene.render.filepath = os.path.join(out_dir, card_id + ".png")
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out_dir = args[0]
    os.makedirs(out_dir, exist_ok=True)
    for card_id in (args[1:] or list(CARDS)):
        render_card(card_id, out_dir)


if __name__ == "__main__":
    main()
