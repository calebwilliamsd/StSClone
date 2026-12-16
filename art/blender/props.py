"""Build the furniture and growths that dress the fight rooms.

Usage:
  blender -b --factory-startup -P art/blender/props.py -- <godot models dir> [preview dir] [name ...]

Each prop stands on y=0 around its own centre, and its root holds one Body.
"""
import math
import os
import random
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector  # noqa: E402

import lib  # noqa: E402
from characters import G, GR, finish, glathe, gtube, preview  # noqa: E402

TAU = math.tau


def stand(name):
    root = lib.empty(name)
    return root, lib.empty("Body", root)


def rock(body, mat, name, at, size, seed):
    stone = lib.sphere(name, 1.0, mat, body, G(*at), GR(0.2 * seed, 0.9 * seed, 0.1), scale=size, segments=18, rings=12)
    lib.displace(stone, 0.22, 0.7, seed)
    return stone


def prop_rocks(_):
    root, body = stand("Rocks")
    stone = lib.material("Stone", "#66787a", 0.9)
    moss = lib.material("Kelp", "#42704c", 0.9)
    shell = lib.material("Barnacle", "#d8d0b6", 0.85)
    rock(body, stone, "Big", (0.0, 0.12, 0.0), (0.30, 0.24, 0.22), 1)
    rock(body, stone, "Mid", (0.25, 0.08, 0.10), (0.18, 0.15, 0.13), 4)
    rock(body, stone, "Small", (-0.24, 0.06, 0.12), (0.14, 0.12, 0.10), 7)
    lib.sphere("Moss", 1.0, moss, body, G(-0.03, 0.22, -0.02), scale=(0.22, 0.17, 0.12), segments=16, rings=8)
    for index in range(5):
        a = index * 1.3
        glathe("Limpet%d" % index, [(0.036, 0.0), (0.024, 0.024), (0.008, 0.036)], shell, body, (math.sin(a) * 0.25, 0.12 + 0.02 * index, abs(math.cos(a)) * 0.16 + 0.04), (0.8, 0, -math.sin(a) * 0.7), segments=10)
    return root


def prop_kelp(_):
    root, body = stand("KelpTuft")
    dark = lib.material("Kelp", "#3f7a4c", 0.8)
    pale = lib.material("KelpTip", "#7fae5e", 0.75)
    rng = random.Random(5)
    for index in range(7):
        a = index * TAU / 7
        tall = rng.uniform(0.85, 1.65)
        x, z = math.sin(a) * 0.12, math.cos(a) * 0.12
        line = [(x + 0.11 * math.sin(a + k * 1.5), tall * k / 5, z + 0.07 * math.cos(a * 2 + k * 1.3)) for k in range(6)]
        gtube("Stem%d" % index, line, [0.022, 0.021, 0.018, 0.015, 0.011, 0.003], dark, body, 8)
        for leaf in range(2, 6):
            at = line[leaf]
            turn = a + leaf * 2.1
            gtube("Leaf%d_%d" % (index, leaf), [at, (at[0] + math.sin(turn) * 0.10, at[1] + 0.07, at[2] + math.cos(turn) * 0.10), (at[0] + math.sin(turn) * 0.17, at[1] + 0.02, at[2] + math.cos(turn) * 0.17)], [0.010, 0.032, 0.002], pale if leaf == 5 else dark, body, 7)
    return root


def prop_coral(_):
    root, body = stand("CoralFan")
    red = lib.material("Coral", "#d0664f", 0.7)
    tip = lib.material("CoralTip", "#f2b39a", 0.6)
    stone = lib.material("Stone", "#5d6b68", 0.9)
    rock(body, stone, "Bed", (0, 0.05, 0), (0.26, 0.20, 0.11), 3)
    rng = random.Random(9)
    count = [0]

    def branch(at, angle, length, radius, depth):
        end = at + Vector((math.sin(angle) * length, math.cos(angle) * length, rng.uniform(-0.05, 0.05)))
        mid = at.lerp(end, 0.5) + Vector((rng.uniform(-0.02, 0.02), 0, 0))
        count[0] += 1
        gtube("Branch%d" % count[0], [tuple(at), tuple(mid), tuple(end)], [radius, radius * 0.88, radius * 0.74], red, body, 9)
        if depth == 0:
            lib.sphere("Tip%d" % count[0], radius * 1.1, tip, body, G(*end), segments=10, rings=7)
            return
        for side in (-1, 1):
            branch(end, angle + side * rng.uniform(0.30, 0.58), length * rng.uniform(0.66, 0.84), radius * 0.76, depth - 1)

    for start in (-0.45, 0.05, 0.5):
        branch(Vector((start * 0.22, 0.08, 0)), start, 0.24, 0.040, 3)
    return root


def prop_shards(_):
    root, body = stand("MirrorShards")
    glass = lib.material("Glass", "#b9e2e8", 0.06, 0.5, "#3f8c9a", 0.6)
    stone = lib.material("Stone", "#5b6c6f", 0.9)
    rock(body, stone, "Bed", (0, 0.04, 0), (0.24, 0.17, 0.10), 2)
    for index, (x, z, h, lean) in enumerate(((0, 0, 0.62, 0.05), (-0.11, 0.05, 0.40, 0.38), (0.12, 0.03, 0.46, -0.34), (0.02, 0.11, 0.28, 0.1), (-0.04, -0.09, 0.36, 0.22))):
        lib.lathe("Shard%d" % index, [(0.030, 0.0), (0.060, h * 0.62), (0.001, h)], glass, body, 5, G(x, 0.05, z), GR(0.1, index, lean), smooth_shade=False)
    return root


def prop_pew(_):
    root, body = stand("Pew")
    wood = lib.material("Bark", "#6a4c38", 0.8)
    dark = lib.material("Leather", "#4a3428", 0.85)
    brass = lib.material("Brass", "#b98d52", 0.4, 0.8)
    for side in (-1, 1):
        x = side * 0.78
        lib.plate("End%d" % side, [(-0.26, 0.0), (0.22, 0.0), (0.24, 0.12), (0.17, 0.42), (0.23, 0.56), (0.12, 0.64), (-0.06, 0.60), (-0.12, 0.96), (-0.20, 1.06), (-0.28, 0.94)], 0.085, wood, body, G(x, 0, 0), GR(0, -math.pi / 2, 0), bevel=0.022)
        lib.sphere("Finial%d" % side, 0.058, brass, body, G(x, 1.09, -0.20))
        lib.torus("Rosette%d" % side, 0.065, 0.014, brass, body, G(x, 0.30, 0.0), GR(0, 0, math.pi / 2), segments=20)
    lib.box("Seat", (1.56, 0.44, 0.06), wood, body, G(0, 0.44, 0.0), bevel=0.018)
    for index in range(7):
        lib.box("Slat%d" % index, (0.17, 0.045, 0.46), dark if index % 2 else wood, body, G((index - 3) * 0.212, 0.72, -0.185), GR(-0.10, 0, 0), bevel=0.014)
    lib.box("Rail", (1.60, 0.09, 0.085), wood, body, G(0, 0.965, -0.215), bevel=0.028)
    lib.box("Kneeler", (1.50, 0.10, 0.05), dark, body, G(0, 0.13, 0.13), bevel=0.016)
    return root


def candle(body, name, at, height, wax, fire, wick, lit):
    glathe(name, [(0.034, 0.0), (0.030, height * 0.5), (0.028, height), (0.020, height + 0.006), (0.001, height - 0.006)], wax, body, at, segments=14, wobble=lambda a, h: 0.004 * math.sin(a * 5))
    gtube(name + "Drip", [(at[0] + 0.025, at[1] + height, at[2] + 0.016), (at[0] + 0.036, at[1] + height * 0.6, at[2] + 0.018), (at[0] + 0.034, at[1] + height * 0.35, at[2] + 0.016)], [0.009, 0.011, 0.004], wax, body, 7)
    gtube(name + "Wick", [(at[0], at[1] + height - 0.01, at[2]), (at[0] + 0.005, at[1] + height + 0.035, at[2])], [0.005, 0.004], wick, body, 6)
    if lit:
        glathe(name + "Flame", [(0.001, 0.0), (0.021, 0.026), (0.014, 0.06), (0.001, 0.115)], fire, body, (at[0], at[1] + height + 0.014, at[2]), segments=12)


def candelabra(root, body, lit):
    iron = lib.material("Iron", "#4b4a54", 0.5, 0.8)
    brass = lib.material("Brass", "#c39859", 0.38, 0.85)
    wax = lib.material("Parchment", "#eee2c4", 0.6)
    wick = lib.material("DarkLeather", "#1c1616", 0.9)
    fire = lib.material("Flame", "#fff0c0", 0.2, 0.0, "#ffb04a", 5.0)
    for index in range(3):
        a = index * TAU / 3
        gtube("Foot%d" % index, [(0, 0.20, 0), (math.sin(a) * 0.14, 0.14, math.cos(a) * 0.14), (math.sin(a) * 0.26, 0.03, math.cos(a) * 0.26)], [0.034, 0.026, 0.030], iron, body, 9)
    gtube("Stem", [(0, 0.16, 0), (0, 0.8, 0), (0, 1.42, 0)], [0.028, 0.022, 0.026], iron, body, 12)
    for y in (0.36, 0.84, 1.24):
        lib.sphere("Knop%.2f" % y, 0.048, brass, body, G(0, y, 0), scale=(1, 1, 0.75))
    for index in range(7):
        step = index - 3
        x = step * 0.215
        top = 1.46 - 0.035 * abs(step) + (0.10 if step == 0 else 0.0)
        if step:
            gtube("Arm%d" % index, [(0, 1.02 + 0.05 * abs(step), 0), (x * 0.65, 0.98 + 0.06 * abs(step), 0), (x, 1.20, 0), (x, top, 0)], [0.018, 0.018, 0.016, 0.014], iron, body, 9)
        glathe("Cup%d" % index, [(0.014, -0.03), (0.055, 0.0), (0.062, 0.016), (0.030, 0.012)], brass, body, (x, top, 0), segments=18)
        candle(body, "Candle%d" % index, (x, top + 0.012, 0), 0.17 + 0.06 * ((index * 2) % 3), wax, fire, wick, index in lit)
    return root


def prop_candelabra(_):
    return candelabra(*stand("Candelabra"), lit=(3,))


def prop_candelabra_lit(_):
    return candelabra(*stand("CandelabraLit"), lit=range(7))


def prop_keg(_):
    root, body = stand("PowderKeg")
    wood = lib.material("Bark", "#7a5338", 0.8)
    dark = lib.material("Leather", "#52382a", 0.85)
    iron = lib.material("Iron", "#4a4850", 0.5, 0.8)
    cord = lib.material("GoldSilk", "#b98f58", 0.85)
    for index in range(14):
        a = index * TAU / 14
        s, c = math.sin(a), math.cos(a)
        gtube("Stave%d" % index, [(s * 0.185, 0.0, c * 0.185), (s * 0.235, 0.27, c * 0.235), (s * 0.185, 0.54, c * 0.185)], [0.046, 0.057, 0.046], wood if index % 3 else dark, body, 7)
    lib.cylinder("Lid", 0.19, 0.05, dark, body, G(0, 0.50, 0), segments=28, bevel=0.01)
    for y, r in ((0.09, 0.252), (0.19, 0.282), (0.35, 0.282), (0.45, 0.252)):
        lib.torus("Hoop%.2f" % y, r, 0.014, iron, body, G(0, y, 0), segments=32)
    gtube("Fuse", [(0.04, 0.52, 0.02), (0.06, 0.64, 0.05), (0.16, 0.70, 0.10), (0.24, 0.62, 0.18)], [0.015, 0.014, 0.013, 0.012], cord, body, 8)
    return root


def prop_bier(_):
    root, body = stand("Bier")
    stone = lib.material("Stone", "#5f5b6c", 0.9)
    wood = lib.material("Bark", "#5a3f34", 0.75)
    cloth = lib.material("Plum", "#463a5e", 0.9)
    brass = lib.material("Brass", "#c29a5c", 0.38, 0.85)
    for side in (-1, 1):
        glathe("Plinth%d" % side, [(0.34, 0.0), (0.34, 0.08), (0.26, 0.14), (0.24, 0.36), (0.32, 0.43), (0.32, 0.47)], stone, body, (side * 0.78, 0, 0), segments=8, smooth_shade=False)
    # A tapered coffin with a ridged lid, shoulders to the left.
    for name, grow, low, deep, mat in (("Coffin", 1.0, 0.47, 0.30, wood), ("Lip", 1.05, 0.75, 0.05, brass), ("Lid", 1.0, 0.79, 0.09, wood), ("LidTop", 0.78, 0.87, 0.05, wood)):
        shape = [(-1.10, -0.20), (-0.62, -0.34), (1.10, -0.19), (1.10, 0.19), (-0.62, 0.34), (-1.10, 0.20)]
        slab = lib.plate(name, [(x * grow if abs(grow - 1.0) < 0.1 else x * 0.90, y * grow) for x, y in shape], deep, mat, body, G(0, low + deep * 0.5, 0), GR(-math.pi / 2, 0, 0), bevel=0.020)
    runner = [(0.44, 0.40), (0.36, 0.78), (0.20, 0.945), (-0.20, 0.945), (-0.36, 0.78), (-0.44, 0.40)]
    for z, y, high, tilt in ((0.385, 0.60, 0.46, 0.12), (-0.385, 0.60, 0.46, -0.12)):
        lib.plate("Drape%s" % ("F" if z > 0 else "B"), [(-0.36, high * 0.5), (0.36, high * 0.5), (0.37, -high * 0.42), (0.18, -high * 0.5), (0.0, -high * 0.64), (-0.18, -high * 0.5), (-0.37, -high * 0.42)], 0.022, cloth, body, G(0.05, y, z), GR(tilt * -1, 0, 0), bevel=0.008)
    lib.box("DrapeTop", (0.72, 0.74, 0.03), cloth, body, G(0.05, 0.935, 0), bevel=0.012)
    lib.torus("Wreath", 0.15, 0.036, brass, body, G(0.05, 0.965, 0), segments=32)
    return root


def prop_gear(_):
    root, body = stand("Gear")
    brass = lib.material("Brass", "#c2955a", 0.4, 0.85)
    iron = lib.material("Iron", "#47454f", 0.5, 0.8)
    outline = []
    teeth = 16
    for index in range(teeth):
        for shift, radius in ((-0.34, 0.415), (-0.20, 0.50), (0.20, 0.50), (0.34, 0.415)):
            a = (index + shift) * TAU / teeth
            outline.append((math.sin(-a) * radius, math.cos(a) * radius))
    lib.plate("Wheel", outline, 0.075, brass, body, G(0, 0, 0), bevel=0.010)
    lib.torus("Rim", 0.375, 0.030, iron, body, G(0, 0, 0.035), GR(math.pi / 2, 0, 0), segments=40)
    lib.torus("InnerRim", 0.15, 0.026, iron, body, G(0, 0, 0.038), GR(math.pi / 2, 0, 0), segments=28)
    for index in range(6):
        a = index * TAU / 6
        gtube("Spoke%d" % index, [(math.sin(a) * 0.08, math.cos(a) * 0.08, 0.048), (math.sin(a) * 0.36, math.cos(a) * 0.36, 0.042)], [0.032, 0.022], iron, body, 8)
    lib.cylinder("Hub", 0.085, 0.17, iron, body, G(0, 0, 0.02), GR(math.pi / 2, 0, 0), segments=24, bevel=0.02)
    lib.sphere("Pin", 0.044, brass, body, G(0, 0, 0.10))
    return root


def prop_slag(_):
    root, body = stand("SlagHeap")
    crust = lib.material("Crust0", "#4a3a34", 0.95)
    dark = lib.material("Crust1", "#332a29", 0.95)
    hot = lib.material("Ember", "#ffb05a", 0.4, 0.0, "#ff6a1e", 4.0)
    lib.sphere("Glow", 1.0, hot, body, G(0, 0.04, 0), scale=(0.34, 0.31, 0.20), segments=20, rings=10)
    rng = random.Random(3)
    for index in range(15):
        ring = 0 if index < 8 else (1 if index < 13 else 2)
        a = index * 2.4
        r = (0.36, 0.20, 0.05)[ring]
        size = rng.uniform(0.11, 0.17)
        rock(body, crust if index % 2 else dark, "Clinker%d" % index, (math.sin(a) * r, (0.06, 0.20, 0.32)[ring], math.cos(a) * r), (size, size * 0.85, size * 0.72), index + 1)
    return root


def prop_shells(_):
    root, body = stand("ShellHeap")
    pale = lib.material("Barnacle", "#dccfae", 0.6)
    rose = lib.material("Coral", "#c98a78", 0.6)
    stone = lib.material("Stone", "#5f6d68", 0.9)
    rock(body, stone, "Bed", (0.05, 0.02, -0.02), (0.40, 0.28, 0.10), 5)
    for index, (x, z, size, turn) in enumerate(((-0.18, 0.10, 0.22, 0.3), (0.20, 0.06, 0.18, -0.5), (0.02, -0.12, 0.20, 0.1))):
        mat = rose if index == 1 else pale
        for ray in range(9):
            a = (ray - 4) * 0.27 + turn
            gtube("Scallop%d_%d" % (index, ray), [(x, 0.08, z), (x + math.sin(a) * size * 0.6, 0.12 + math.cos(a) * size * 0.75, z - 0.02), (x + math.sin(a) * size, 0.10 + math.cos(a) * size * 1.1, z - 0.07)], [0.012, size * 0.15, size * 0.11], mat, body, 8)
    for index in range(5):
        t = index / 4.0
        lib.sphere("Whelk%d" % index, 0.085 * (1 - t * 0.72), pale if index % 2 == 0 else rose, body, G(0.30 - t * 0.19, 0.10 + t * 0.02, 0.17 + t * 0.03), scale=(0.75, 1, 1), segments=16, rings=10)
    return root


BUILDERS = {
    "prop_rocks": prop_rocks, "prop_kelp": prop_kelp, "prop_coral": prop_coral, "prop_shards": prop_shards, "prop_pew": prop_pew,
    "prop_candelabra": prop_candelabra, "prop_candelabra_lit": prop_candelabra_lit, "prop_keg": prop_keg, "prop_bier": prop_bier,
    "prop_gear": prop_gear, "prop_slag": prop_slag, "prop_shells": prop_shells,
}


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out_dir = args[0]
    preview_dir = args[1] if len(args) > 1 else ""
    for name in args[2:] or list(BUILDERS):
        lib.reset_scene()
        root = BUILDERS[name](None)
        finish(root, os.path.join(out_dir, name + ".glb"))
        if preview_dir:
            preview(root, os.path.join(preview_dir, name + ".png"), 1.6)


if __name__ == "__main__":
    main()
