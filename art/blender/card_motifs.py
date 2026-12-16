"""Reusable subjects and effects for the card pictures in card_library.py.

Every motif takes a Scene, which holds the card's palette, its own random
source and the shared materials, plus a few settings. Shapes are original and
built from the helpers in lib.py.
"""
import math
import os
import random

import bpy
from mathutils import Vector

import lib
import card_art
from card_art import bell_at, chain, gear, shard

MODELS = os.path.join(os.path.dirname(__file__), "..", "..", "godot", "assets", "slice", "models")
# background, key light, accent light
PALETTES = {
    "bell": {"a": ("#2c100b", "#ffb27a", "#ff5a2a"), "s": ("#0b2024", "#b8ecff", "#2fbfa4"), "p": ("#251a06", "#ffe0a0", "#ffae2e")},
    "glass": {"a": ("#2a0c1c", "#ffc08a", "#ff3f7a"), "s": ("#08202e", "#d0f4ff", "#33b8f0"), "p": ("#2a1508", "#ffe2b0", "#ff8a30")},
    "moth": {"a": ("#260c1e", "#ffc4a8", "#e0405c"), "s": ("#15200f", "#e6f4c0", "#8fc04a"), "p": ("#20102c", "#ffdcf0", "#b86af0")},
    "star": {"a": ("#150c30", "#ffd0c0", "#f0508c"), "s": ("#081334", "#d4e0ff", "#4a7cff"), "p": ("#1c0e38", "#ffe8c0", "#a070ff")},
    "neutral": {"a": ("#2a160a", "#ffd0a0", "#e8742e"), "s": ("#16201e", "#dcece0", "#6fae96"), "p": ("#26200c", "#fff0c8", "#d8b040")},
    "curse": {"a": ("#120c18", "#c8b8d8", "#7a4a9a"), "s": ("#120c18", "#c8b8d8", "#7a4a9a"), "p": ("#120c18", "#c8b8d8", "#7a4a9a")},
}
GLOW = {"bell": "#ffa040", "glass": "#60e8ff", "moth": "#c8f070", "star": "#b8a0ff", "neutral": "#ffc060", "curse": "#a070d0"}
HERO = {"bell": "bellkeeper", "glass": "glasswright", "moth": "mothbinder", "star": "starreader"}


class Scene:
    """Palette, random source and materials for one picture."""

    def __init__(self, card_id, who, kind):
        self.rng = random.Random(card_id)
        self.who, self.kind = who, kind
        self.back, self.key, self.accent = PALETTES[who][kind]
        self.count = 0
        self.m = card_art.mats()
        glow = GLOW[who]
        plain = {
            "glow": (glow, 0.4, 0.0, glow, 2.6), "hot": (self.accent, 0.4, 0.0, self.accent, 3.6), "soft": (glow, 0.5, 0.0, glow, 1.1),
            "ember": ("#ff9a3a", 0.5, 0.0, "#ff6a14", 4.2), "gold_glow": ("#ffd070", 0.5, 0.0, "#ffb030", 3.6), "spark": ("#fff1c8", 0.3, 0.0, "#ffdf9a", 7.0),
            "blue_glow": ("#8fd0ff", 0.3, 0.0, "#4aa4ff", 3.0), "red_glow": ("#ff6a4a", 0.3, 0.0, "#ff3018", 4.0), "teal_glow": ("#6ff0d8", 0.3, 0.0, "#30dcc0", 3.0),
            "silk": ("#e9e0cf", 0.45), "paper": ("#d8c6a0", 0.9), "ink": ("#1d1a22", 0.8), "red": ("#8c2f2f", 0.85),
            "green": ("#3f6b4a", 0.85), "violet": ("#5a3f7d", 0.8), "night": ("#22305c", 0.8), "gold": ("#e8b84e", 0.22, 1.0),
            "silver": ("#ccd4e0", 0.2, 1.0), "coal": ("#17151a", 0.95), "bone": ("#d9cdb4", 0.7), "brick": ("#7a4634", 0.9),
        }
        for name, settings in plain.items():
            mat = self.m[name] = lib.material("Card" + name, *settings)
            if len(settings) == 5:
                embers(mat, {"ember": "#ffa31f", "gold_glow": "#ffc838"}.get(name, settings[3]), {"ember": "#f03a00", "gold_glow": "#ff8a0a"}.get(name), 4.0 if name == "spark" else 2.3)
        for name, color in (("glass", "#9fe4f0"), ("amber", "#ffb050"), ("rose", "#f06090"), ("verdant", "#7fd06a"), ("indigo", "#6070f0")):
            mat = lib.material("Clear" + name, color, 0.08, 0.0, color, 0.35)
            bsdf = mat.node_tree.nodes.get("Principled BSDF")
            bsdf.inputs["Transmission Weight"].default_value = 0.72
            bsdf.inputs["IOR"].default_value = 1.3
            self.m[name] = mat

    def name(self, base):
        self.count += 1
        return "%s%d" % (base, self.count)

    def u(self, low, high):
        return self.rng.uniform(low, high)


def embers(mat, color, edge, strength):
    """A glow with a pale heart and a deep edge, so fire and light keep their colour."""
    tree = mat.node_tree
    shader = tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (0, 0, 0, 1)
    shader.inputs["Specular IOR Level"].default_value = 0
    facing, ramp = tree.nodes.new("ShaderNodeLayerWeight"), tree.nodes.new("ShaderNodeValToRGB")
    facing.inputs["Blend"].default_value = .45
    heart = lib.srgb(color)
    rim = lib.srgb(edge) if edge else tuple(v * v for v in heart)
    ramp.color_ramp.elements[0].color = (*(min(1, v + .03) for v in heart), 1)
    ramp.color_ramp.elements[1].position = .62
    ramp.color_ramp.elements[1].color = (*rim, 1)
    tree.links.new(facing.outputs["Facing"], ramp.inputs[0])
    tree.links.new(ramp.outputs[0], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = strength


def set_stage(s):
    side = s.u(-.9, .9)
    card_art.MOODS["card"] = (s.back, s.key, s.accent)
    card_art.stage("card", (side, -s.u(4.6, 5.2), s.u(1.2, 1.9)), (0, 0, 1.15), 48, (3 if side <= 0 else -3, -3, 4))
    # Mottle the backdrop with drifting colour, so it reads as painted depth and not a flat wall.
    tree = bpy.data.materials["Backdrop"].node_tree
    noise, ramp = tree.nodes.new("ShaderNodeTexNoise"), tree.nodes.new("ShaderNodeValToRGB")
    place = tree.nodes.new("ShaderNodeTexCoord")
    noise.inputs["Scale"].default_value = .55
    noise.inputs["Detail"].default_value = 5
    noise.inputs["Distortion"].default_value = 1.6
    dark, light = lib.srgb(s.back), lib.srgb(s.accent)
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = .36, .72
    ramp.color_ramp.elements[0].color = (*(v * .45 for v in dark), 1)
    ramp.color_ramp.elements[1].color = (*(a * .8 + b * .17 for a, b in zip(dark, light)), 1)
    tree.links.new(place.outputs["Object"], noise.inputs["Vector"])
    tree.links.new(noise.outputs[0], ramp.inputs[0])
    tree.links.new(ramp.outputs[0], tree.nodes["Principled BSDF"].inputs["Base Color"])


def soften(outline, steps=5):
    """Round a hand-placed outline with a closed Catmull-Rom curve."""
    out, count = [], len(outline)
    for i in range(count):
        a, b, c, d = (outline[(i + o) % count] for o in (-1, 0, 1, 2))
        for q in range(steps):
            v = q / steps
            out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * v + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * v * v
                                   + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * v ** 3) for j in (0, 1)))
    return out


def arc(x, z, radius, start, stop, steps, y=0.0):
    return [(x + math.cos(start + (stop - start) * i / steps) * radius, y, z + math.sin(start + (stop - start) * i / steps) * radius) for i in range(steps + 1)]


def tube(s, points, radii, mat, sides=8):
    if not isinstance(radii, list):
        radii = [radii] * len(points)
    return lib.tube(s.name("Tube"), [tuple(p) for p in points], radii, s.m[mat], None, sides)


def box(s, size, mat, at, turn=(0, 0, 0), bevel=.03):
    return lib.box(s.name("Box"), size, s.m[mat], None, at, turn, bevel=bevel)


def ball(s, radius, mat, at, scale=(1, 1, 1), turn=(0, 0, 0), segments=24):
    return lib.sphere(s.name("Ball"), radius, s.m[mat], None, at, turn, scale, segments, segments // 2 + 2)


def spin(s, profile, mat, at=(0, 0, 0), sides=40, **extra):
    return lib.lathe(s.name("Spin"), profile, s.m[mat], None, sides, at, **extra)


def ring(s, major, minor, mat, at, turn=(math.pi / 2, 0, 0), segments=48):
    return lib.torus(s.name("Ring"), major, minor, s.m[mat], None, at, turn, segments, 8)


def flat(s, outline, depth, mat, at, turn=(0, 0, 0), bevel=.02):
    return lib.plate(s.name("Flat"), outline, depth, s.m[mat], None, at, turn, bevel=bevel)


def glint(at, energy, color, size=.3):
    lib.light("POINT", at, energy, color, size)


# --- Effects ---------------------------------------------------------------

def sparks(s, at=(0, -.3, 1.2), n=26, spread=1.2, mat="spark"):
    for _ in range(n):
        d = Vector((s.u(-1, 1), s.u(-.6, .4), s.u(-.4, 1))).normalized()
        a = Vector(at) + d * s.u(.1, spread)
        tube(s, [a, a + d * s.u(.08, .28)], [.013, .004], mat, 5)


def motes(s, n=26, mat="glow", size=.022, low=.2, high=2.4):
    for _ in range(n):
        ball(s, s.u(.4, 1.2) * size, mat, (s.u(-1.8, 1.8), s.u(-.9, .8), s.u(low, high)), segments=8)


def rays(s, at=(0, .9, 1.2), n=14, length=1.9, mat="soft", inner=.5):
    for i in range(n):
        a = math.tau * i / n + s.u(-.05, .05)
        d = Vector((math.cos(a), 0, math.sin(a)))
        tube(s, [Vector(at) + d * inner, Vector(at) + d * length * (1.0 if i % 2 == 0 else .7)], [.03, .002], mat, 6)


def rings(s, at=(0, .3, 1.2), n=4, first=.6, step=.28, mat="glow", tilt=math.pi / 2):
    for i in range(n):
        ring(s, first + i * step, max(.008, .02 - i * .003), mat, at, (tilt, 0, 0), 64)


def slash(s, at=(0, -.6, 1.2), size=1.3, angle=.6, mat="hot", width=.16):
    outer = [(math.cos(t) * size, math.sin(t) * size) for t in [-1.15 + 2.3 * i / 20 for i in range(21)]]
    inner = []
    for i in range(21):
        t = 1.15 - 2.3 * i / 20
        pinch = width * math.cos(t / 1.15 * math.pi / 2) + .002
        inner.append((math.cos(t) * size * (1 - pinch), math.sin(t) * size * (1 - pinch)))
    x, y, z = at
    flat(s, outer + inner, .015, mat, (x - math.cos(angle) * size * .8, y, z + math.sin(angle) * size * .8), (0, angle, 0), 0)


def burst(s, n=12, mat="glass", at=(0, 0, 1.2), spread=1.2, size=.17):
    for _ in range(n):
        d = Vector((s.u(-1, 1), s.u(-.7, .3), s.u(-.8, 1))).normalized() * s.u(.45, 1) * spread
        shard(s.name("Bit"), s.m[mat], tuple(Vector(at) + d), s.u(.5, 1.1) * size, (s.u(0, 3), s.u(0, 3), s.u(0, 3)), s.rng.randint(0, 9999))


def flames(s, at=(0, 0, .1), n=9, height=1.0, spread=.5, mat=None):
    x, y, z = at
    for i in range(n):
        h, r = height * s.u(.5, 1.1), height * s.u(.1, .18)
        px, py, lean = x + s.u(-spread, spread), y + s.u(-.2, .2), s.u(-.18, .18)
        pts = [(px + lean * q * q + .05 * math.sin(q * 6 + i), py, z + h * q) for q in [v / 13 for v in range(14)]]
        tube(s, pts, [r * (1.9 * (q + .08) ** .5 * (1 - q) ** 1.25) + .003 for q in [v / 13 for v in range(14)]], mat or ("ember" if i % 3 else "gold_glow"), 12)
    glint((x, y - .3, z + height * .6), 260 * height, "#ff9a40")


def smoke(s, at=(0, .2, 1.4), n=14, color="#6a6270", spread=.8, size=.3):
    """Soft puffs that thin out towards their edges and overlap into one cloud."""
    name = "smoke" + color
    if name not in s.m:
        mat = s.m[name] = lib.material("Smoke" + color, color, 1.0)
        tree = mat.node_tree
        shader = tree.nodes["Principled BSDF"]
        facing, ramp = tree.nodes.new("ShaderNodeLayerWeight"), tree.nodes.new("ShaderNodeValToRGB")
        facing.inputs["Blend"].default_value = .5
        ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = .12, .78
        ramp.color_ramp.elements[0].color = (.42, .42, .42, 1)
        ramp.color_ramp.elements[1].color = (0, 0, 0, 1)
        tree.links.new(facing.outputs["Facing"], ramp.inputs[0])
        tree.links.new(ramp.outputs[0], shader.inputs["Alpha"])
        shader.inputs["Specular IOR Level"].default_value = 0
        shader.inputs["Emission Color"].default_value = (*lib.srgb(color), 1)
        shader.inputs["Emission Strength"].default_value = .25
    for _ in range(n * 3):
        where = (at[0] + s.u(-spread, spread) * 1.1, at[1] + s.u(-.4, .4), at[2] + s.u(-spread, spread) * .65)
        ball(s, size * s.u(.8, 2.0), name, where, (1.2, 1, .85), (0, s.u(-.4, .4), 0), 24)


def bolts(s, n=3, mat="spark"):
    for i in range(n):
        x = -1.1 + i * 2.2 / (n - 1) if n > 1 else 0
        pts, z = [], 2.8
        while z > .1:
            pts.append((x + s.u(-.25, .25), -.1, z))
            z -= s.u(.25, .45)
        tube(s, pts, [.05 - .035 * q / len(pts) for q in range(len(pts))], mat, 6)
    glint((0, -.6, 1.6), 380, "#cfe0ff")


def gusts(s, n=6, mat="silk"):
    for i in range(n):
        z, r = .5 + i * .32, s.u(.22, .4)
        pts = [(-2 + q * .28, -.1, z + .1 * math.sin(q * .6 + i)) for q in range(10)]
        cx, cz = pts[-1][0], pts[-1][2] + r
        pts += [(cx + math.sin(a) * r * (1 - a / 9), -.1, cz - math.cos(a) * r * (1 - a / 9)) for a in [q * .45 for q in range(1, 12)]]
        tube(s, pts, [.012 + .03 * math.sin(math.pi * q / len(pts)) for q in range(len(pts))], mat, 6)


def mark(s, mat="hot"):
    for a in (.75, -.75):
        box(s, (1.5, .05, .15), mat, (0, -.35, 1.2), (0, a, 0))


# --- Metal and bells -------------------------------------------------------

def bell(s, at=(0, .3, .35), r=.85, h=1.4, tilt=0.0, mat="bronze", crack=False, waves=False):
    bell_at(s.m, at, r, h, (0, 0, tilt), mat)
    x, y, z = at
    if crack:
        tube(s, [(x - .1 + s.u(-.12, .12), y - r * (1.05 - q * .42), z + h * q) for q in (.12, .3, .5, .7, .85)], [.02, .04, .045, .035, .01], "ember")
    if waves:
        rings(s, (x, y, z + h * .5), 4, r * 1.2, .3)


def bells(s, n=5, mat="bronze", swing=.35):
    box(s, (3.8, .2, .2), "dark_wood", (0, .4, 2.45))
    for i in range(n):
        x = (i - (n - 1) / 2) * 2.9 / n
        r = .34 - abs(i - n / 2) * .02 if n > 3 else .5
        tilt = math.sin(i * 1.7 + s.u(0, 2)) * swing
        tube(s, [(x, .4, 2.4), (x - math.sin(tilt) * .3, .3, 1.95)], .02, "leather", 6)
        bell_at(s.m, (x, .3, (1.1 if i % 2 else 1.3) if n > 3 else .95), r, r * 1.7, (0, 0, tilt), mat if i % 2 else "brass")


def hammer(s, head=(-.3, -.3, 1.4), d=(-1, -.2, -.6), big=1.0, mat="iron"):
    head, d = Vector(head), Vector(d).normalized()
    tube(s, [head + d * 1.7, head], [.06 * big, .05 * big], "wood", 10)
    angle = math.atan2(d.x, d.z) + math.pi / 2
    box(s, (.75 * big, .4 * big, .4 * big), mat, tuple(head), (0, angle, 0), .05)
    for o in (-.28, .28):
        side = Vector((math.cos(angle), 0, -math.sin(angle))) * o * big
        box(s, (.08 * big, .44 * big, .44 * big), "brass", tuple(head + side), (0, angle, 0), .02)


def gears(s, n=3, at=(0, .2, 1.2), key=False):
    spots = [(.5, .15, 0, .75, 18), (-.62, 0, .42, .48, 12), (-.5, .25, -.62, .4, 10), (1.2, -.1, .75, .32, 9)]
    shift = s.rng.randint(0, 3)
    for i, (x, y, z, r, teeth) in enumerate(spots[:n]):
        gear(s.name("Gear"), s.m[("brass", "copper", "steel", "bronze")[(i + shift) % 4]], (at[0] + x, at[1] + y, at[2] + z), r, teeth)
    if key:
        tube(s, [(-.1, -.2, 1.2), (-.1, -1.0, 1.2)], .06, "gold", 10)
        for o in (-.2, .2):
            ring(s, .2, .05, "gold", (-.1 + o, -1.05, 1.2))


def shield(s, at=(0, -.1, 1.2), size=1.0, mat="iron", trim="brass", turn=0.0, boss=True):
    o = [(-.75 + 1.5 * i / 12, .78 - .1 * abs(math.sin(i / 12 * math.tau))) for i in range(13)]
    o += [(.75 * math.cos(math.pi * i / 16), .62 - 1.6 * math.sin(math.pi * i / 16)) for i in range(1, 16)]
    x, y, z = at
    flat(s, [(a * size * 1.09, c * size * 1.09) for a, c in o], .1, trim, at, (0, 0, turn))
    flat(s, [(a * size, c * size) for a, c in o], .16, mat, (x, y - .03, z), (0, 0, turn))
    if boss:
        ball(s, .2 * size, trim, (x, y - .12, z + .1 * size), (1, .6, 1))


def wall(s, kind="stone", gap=True):
    for row in range(6):
        for col in range(6):
            x = -2.2 + col * .85 + (row % 2) * .42
            if gap and abs(x) < .5 and row in (2, 3):
                continue
            box(s, (.8, .5, .38), kind, (x, .5 + s.u(-.06, .06), .2 + row * .42), bevel=.04)
    if gap:
        glint((0, 1.2, 1.2), 700, s.accent, .4)


def planks(s, n=6, bands=True):
    for i in range(n):
        box(s, (2.9 / n - .03, .14, 2.1 + s.u(-.15, .15)), "wood" if i % 2 else "dark_wood", (-1.45 + (i + .5) * 2.9 / n, .1, 1.15), (0, s.u(-.02, .02), 0))
    for z in (.55, 1.75) if bands else ():
        box(s, (3.1, .1, .16), "iron", (0, -.02, z))
        for i in range(n):
            ball(s, .05, "brass", (-1.45 + (i + .5) * 2.9 / n, -.08, z), segments=10)


def ropes(s, n=4):
    for i in range(n):
        x = -1.2 + i * 2.4 / max(1, n - 1)
        pts = [(x + .06 * math.sin(q * .9 + i), .1 * math.cos(q * .9 + i), 2.9 - q * .2) for q in range(14)]
        tube(s, pts, .06, "paper" if i % 2 else "leather")
        lib.cylinder(s.name("Sally"), .13, .55, s.m["red" if i % 2 else "cloth"], None, pts[7], bevel=.04)


def crucible(s, pour=True, mat="ember"):
    tilt = (0, .55 if pour else 0, 0)
    spin(s, [(.2, 0), (.5, .1), (.62, .5), (.56, .85), (.62, .95)], "iron", (-.45, .1, 1.1 if pour else .5), rotation=tilt, closed_top=False)
    lib.cylinder(s.name("Melt"), .54, .06, s.m[mat], None, (.02, .1, 1.82) if pour else (-.45, .1, 1.36), tilt)
    if pour:
        tube(s, [(.45, .05, 1.72), (.68, .03, 1.4), (.74, 0, .9), (.75, 0, .25)], [.1, .08, .07, .09], mat, 12)
        box(s, (1.0, .7, .35), "coal", (.75, 0, .12), bevel=.05)
        box(s, (.8, .5, .03), mat, (.75, 0, .31), bevel=.01)
        glint((.7, -.5, .9), 380, "#ff8a30")


def anvil(s):
    for size, z in (((1.5, .55, .35), .95), ((.6, .4, .5), .55), ((1.1, .6, .22), .2)):
        box(s, size, "iron", (0, 0, z), bevel=.05)
    spin(s, [(.24, 0), (.18, .35), (.02, .8)], "iron", (.7, 0, .98), 20, rotation=(0, math.pi / 2, 0))


def ingot(s, mat="ember", at=(0, -.05, 1.2)):
    box(s, (.9, .22, .16), mat, at, (0, 0, .1))
    glint((at[0], at[1] - .5, at[2] + .3), 260, "#ff8a30", .2)


def wrench(s):
    tube(s, [(-1.2, -.1, .6), (1.0, -.1, 1.8)], .09, "steel", 12)
    lib.cylinder(s.name("Cap"), .2, .18, s.m["brass"], None, (1.05, -.1, 1.83), (0, 1.07, 0), 6)


def mantle(s, mat="cloth", sway=.12, at=(0, .2, .1)):
    o = spin(s, [(.95, 0), (.85, .5), (.62, 1.1), (.38, 1.65), (.26, 1.85), (.34, 2.05)], mat, at, 60, closed_top=False, closed_bottom=False,
             wobble=lambda a, h: math.sin(a * 9 + h * 1.5) * sway * max(.1, (1.6 - h) / 1.6))
    lib.solidify(o, .03)
    ring(s, .28, .05, "brass", (at[0], at[1], at[2] + 1.85), (0, 0, 0))


def heart(s, mat="brass"):
    o = []
    for i in range(48):
        a = math.tau * i / 48
        o.append((.88 * math.sin(a) ** 3, .055 * (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a))))
    flat(s, o, .4, mat, (0, .1, 1.25), bevel=.08)
    gear("HeartGear", s.m["copper"], (-.15, -.16, 1.3), .4, 12)
    gear("HeartGear2", s.m["steel"], (.4, -.16, 1.5), .22, 8)
    ball(s, .14, "hot", (-.15, -.3, 1.3))


# --- Glass and fire --------------------------------------------------------

def pane(s, n=1, mat="glass", crack=False, at=(0, 0, 1.2), size=(1.7, 1.7), lead=False, turn=.25):
    w, h = size
    for i in range(n):
        x, y, z = at[0] + (i - (n - 1) / 2) * .35, at[1] + i * .45, at[2]
        box(s, (w, .07, h), mat if i == 0 else s.rng.choice(["glass", "amber", "indigo"]), (x, y, z), (0, 0, turn))
        for dz in (h / 2, -h / 2):
            box(s, (w + .1, .12, .08), "iron", (x, y, z + dz), (0, 0, turn))
    if lead:
        for q in (-1, 0, 1):
            box(s, (.05, .12, h), "iron", (at[0] + q * w * .3 * math.cos(turn), at[1] - .02 + q * w * .3 * math.sin(turn), at[2]), (0, q * .35, turn), .01)
            box(s, (w, .12, .05), "iron", (at[0], at[1] - .02, at[2] + q * h * .28), (0, 0, turn), .01)
    if crack:
        c = Vector((at[0] + .1, at[1] - .12, at[2] + .05))
        for i in range(9):
            a = math.tau * i / 9 + s.u(-.2, .2)
            e = a + s.u(-.3, .3)
            tube(s, [c, c + Vector((math.cos(a) * .35, 0, math.sin(a) * .35)), c + Vector((math.cos(e) * .8, 0, math.sin(e) * .8))], [.02, .014, .004], "spark", 5)


def rose(s):
    ring(s, 1.05, .09, "iron", (0, 0, 1.2))
    ring(s, .35, .06, "iron", (0, -.02, 1.2))
    for i in range(10):
        a = math.tau * i / 10
        o = [(math.cos(a + d) * q, math.sin(a + d) * q) for q, d in ((.36, -.28), (1.0, -.29), (1.04, 0), (1.0, .29), (.36, .28))]
        flat(s, o, .05, ("rose", "amber", "glass", "indigo", "verdant")[i % 5], (0, 0, 1.2), bevel=0)
        c, e = math.cos(a + .314), math.sin(a + .314)
        tube(s, [(c * .35, -.03, 1.2 + e * .35), (c * 1.04, -.03, 1.2 + e * 1.04)], .035, "iron", 6)
    ball(s, .3, "amber", (0, 0, 1.2), (1, .3, 1))
    lib.light("AREA", (0, 1.6, 1.2), 900, "#fff0d0", 2.0, (0, 0, 1.2))


def lens(s, mat="glass", beam=True, at=(0, 0, 1.25), r=.75):
    x, y, z = at
    ball(s, r, mat, at, (1, .28, 1), segments=40)
    ring(s, r * 1.02, .08, "brass", at)
    tube(s, [(x, y, z - r), (x, y, z - r - .8)], [.07, .09], "brass", 12)
    for i in range(5) if beam else ():
        tube(s, [(x + .1, y - .25, z + (i - 2) * .1), (x + 2.0, y - .7, z + (i - 2) * .42)], [.03, .012], "hot" if i % 2 else "glow", 6)


def prism(s, at=(0, 0, 1.2)):
    flat(s, [(-.75, -.6), (.75, -.6), (0, .75)], .7, "glass", at, (0, 0, .25), .03)
    tube(s, [(-2.2, -.3, 1.0), (-.4, -.36, 1.2)], .03, "spark")
    for i, c in enumerate(("#ff4a4a", "#ffa040", "#fff060", "#60f080", "#50a0ff", "#b060ff")):
        s.m["spec%d" % i] = lib.material("Spec%d" % i, c, .4, 0, c, 8.0)
        tube(s, [(.35, -.38, 1.2), (2.2, -.7, 1.65 - i * .22)], [.018, .035], "spec%d" % i, 6)


def furnace(s, mat="ember"):
    for side in (-1, 1):
        box(s, (.6, .9, 2.2), "brick", (side * .95, .4, 1.05), bevel=.06)
    box(s, (2.7, 1.0, .5), "brick", (0, .4, 2.2), bevel=.06)
    box(s, (2.6, 1.0, .3), "stone", (0, .35, .1), bevel=.05)
    box(s, (1.3, .1, 1.7), mat, (0, .85, 1.1), bevel=0)
    ring(s, .66, .08, "iron", (0, -.08, 1.35))
    flames(s, (0, .35, .25), 8, 1.1, .45)


def coals(s, n=26, glow=.45, at=(0, 0, .25), spread=.9):
    for _ in range(n):
        where = (at[0] + s.u(-spread, spread), at[1] + s.u(-.5, .4), at[2] + s.u(0, .35))
        lib.displace(ball(s, s.u(.12, .24), "ember" if s.u(0, 1) < glow else "coal", where, (1, .8, .75), (s.u(0, 3), s.u(0, 3), 0), 8), .05, .2)
    glint((at[0], at[1] - .6, at[2] + .5), 260, "#ff8a3a")


def punty(s, mat="amber", at=(.3, -.1, 1.25), r=.5, hot=True):
    tube(s, [(-2.0, -.3, .55), (at[0] - r * .7, at[1], at[2] - r * .3)], [.05, .045], "steel", 10)
    ball(s, r, "ember" if hot else mat, at, (1.25, 1, .95), (0, .35, 0), 36)
    ball(s, r * 1.12, mat, at, (1.28, 1, .97), (0, .35, 0), 36)
    if hot:
        glint((at[0], at[1] - 1, at[2] + .4), 320, "#ff9a40")


def basin(s, mat="blue_glow", steam=True):
    spin(s, [(.35, 0), (.5, .12), (.95, .5), (1.05, .75), (.98, .75), (.85, .5)], "copper", (0, 0, .35), 48, closed_top=False)
    lib.cylinder(s.name("Water"), .93, .03, s.m[mat], None, (0, 0, .98))
    if steam:
        smoke(s, (0, .3, 1.9), 12, "#b8c8d0", .6, .22)


def droplet(s, mat="amber", at=(0, 0, 1.2), r=.5):
    spin(s, [(.02, 0), (r * .7, r * .25), (r, r * .9), (r * .75, r * 1.6), (r * .3, r * 2.3), (.01, r * 2.9)], mat, (at[0], at[1], at[2] - r))


def chisel(s, tip=(.1, -.2, 1.1), mat="steel", handle="wood"):
    a, d = Vector(tip), Vector((-.75, -.15, .65)).normalized()
    tube(s, [a, a + d * .12, a + d * .8], [.008, .1, .085], mat)
    tube(s, [a + d * .8, a + d * 1.05, a + d * 1.5], [.1, .14, .11], handle, 12)


def mitts(s):
    for side in (-1, 1):
        ball(s, .42, "leather", (side * .55, -.1, 1.25), (.85, .5, 1.15), (0, side * .2, 0))
        ball(s, .18, "leather", (side * .18, -.2, 1.25), (.8, .8, 1.6), (0, -side * .6, 0))
        lib.cylinder(s.name("Cuff"), .4, .4, s.m["red"], None, (side * .62, -.1, .72), (0, side * .2, 0), bevel=.05, radius_top=.33)


def umbrella(s, mat="glass"):
    spin(s, [(1.25, 0), (1.1, .3), (.75, .62), (.3, .82), (.02, .88)], mat, (0, 0, 1.35), 8, closed_bottom=False, smooth_shade=False)
    tube(s, [(0, 0, 2.35), (0, 0, .35), (.1, 0, .15), (.28, 0, .22)], .04, "brass")
    for _ in range(18):
        x = s.u(-1.8, 1.8)
        tube(s, [(x, -.4, s.u(2.0, 2.6)), (x - .08, -.4, s.u(1.5, 1.9))], [.012, .004], "spark", 5)


def goblet(s, mat="rose"):
    spin(s, [(.5, 0), (.45, .06), (.07, .14), (.06, .7), (.3, .9), (.55, 1.3), (.52, 1.75), (.48, 1.75), (.48, 1.32), (.2, .95)], mat, (0, 0, .2), 48, closed_top=False)


def slab(s, size=(1.6, .55, 1.8), mat="glass", at=(0, 0, 1.1), turn=.4):
    box(s, size, mat, at, (0, 0, turn), .05)


# --- Cloth, moths and rot --------------------------------------------------

def moth(s, at=(0, 0, 1.25), size=1.0, mat="violet", trim="glow", turn=0.0, fold=0.0):
    x, y, z = at
    for side in (-1, 1):
        spread = side * (.25 + fold) + turn
        c, e = math.cos(spread), math.sin(spread)
        for outline in ([(0, .1), (.35, .62), (.95, .95), (1.25, .75), (1.1, .25), (.6, -.05), (0, -.08)],
                        [(0, -.02), (.55, -.1), (.85, -.4), (.7, -.85), (.4, -.95), (.12, -.5)]):
            pts = [(side * a * size, b * size) for a, b in soften(outline)]
            flat(s, pts if side > 0 else pts[::-1], .03 * size, mat, at, (0, 0, spread), .008)
        for a, b, r in ((.8, .55, .17), (.52, -.5, .12)):
            where = (x + side * a * size * c, y + side * a * size * e - .05, z + b * size)
            ball(s, r * size, trim, where, (1, .2, 1), segments=16)
            ring(s, r * 1.35 * size, .02 * size, "silk", where, segments=24)
        tube(s, [(x + side * .04, y - .05, z + .28 * size), (x + side * .2 * size, y - .15, z + .55 * size), (x + side * .42 * size, y - .15, z + .7 * size)], [.02, .015, .006], "silk", 6)
    ball(s, .16 * size, "bone", (x, y - .05, z + .1 * size), (1, 1, 1.5))
    ball(s, .13 * size, "leather", (x, y - .05, z - .3 * size), (1, 1, 2.2))


def small_moths(s, n=6, mat="silk"):
    for _ in range(n):
        moth(s, (s.u(-1.6, 1.6), s.u(-.5, .7), s.u(.5, 2.2)), s.u(.16, .32), mat, "glow", s.u(-.8, .8), s.u(0, .9))


def cocoon(s, at=(0, 0, 1.2), size=1.0, mat="silk", split=False, glow=True):
    x, y, z = at
    spin(s, [(.05, -.85), (.3, -.65), (.48, -.2), (.46, .25), (.28, .65), (.06, .9)], mat, at, 48, scale=(size,) * 3, wobble=lambda a, h: .025 * math.sin(h * 38 + a * 2))
    tube(s, [(x, y, z + .85 * size), (x + .05, y, 2.9)], [.03, .04], mat)
    if split:
        tube(s, [(x + .03, y - .3 * size, z + .55 * size), (x - .05, y - .47 * size, z + .1 * size), (x + .04, y - .44 * size, z - .35 * size)], [.01, .09, .01], "glow", 10)
    if glow:
        glint((x, y - .9, z), 120, GLOW[s.who])


def needle(s, a=(-1.5, -.4, .5), b=(1.3, -.2, 1.9), thread=True, mat="silver"):
    a, b = Vector(a), Vector(b)
    tube(s, [a, a.lerp(b, .15), a.lerp(b, .85), b], [.035, .05, .035, .003], mat, 12)
    ring(s, .09, .025, mat, tuple(a), segments=20)
    if thread:
        tube(s, [a + Vector((-.1 * q + .25 * math.sin(q * .8), .02 * q, .16 * q * math.sin(q * .5 + 1))) for q in range(12)], .018, "glow", 6)


def stitches(s, n=7, mat="glow"):
    box(s, (3.2, .08, 2.0), "violet", (0, .15, 1.15), (0, 0, .08))
    for i in range(n):
        x, z = -1.25 + i * 2.5 / (n - 1), 1.15 + .12 * math.sin(i)
        tube(s, [(x - .13, -.02, z - .15), (x, -.1, z), (x + .13, -.02, z + .17)], [.02, .03, .02], mat, 6)


def cloth(s, size, mat, at, folds=3.0, deep=.12, hang=.0, pinned=False):
    """A sheet with soft running folds. A pinned sheet stays flat at its left edge, like a flag."""
    across, down = 48, 24
    phase = s.u(0, 6)
    points, faces = [], []
    for row in range(down + 1):
        v = row / down
        for col in range(across + 1):
            h = col / across
            loose = min(1.0, h * 2.5) if pinned else 1.0
            wave = math.sin(h * folds * math.tau + phase + v * 1.6) + .35 * math.sin(h * folds * 2.3 * math.tau + v * 3)
            x = (h - .5) * size[0]
            z = (.5 - v) * size[1] - hang * math.sin(h * math.pi) * (.4 + v) + .03 * wave * loose
            points.append((x, wave * deep * loose * (.35 + .65 * v), z))
    for row in range(down):
        for col in range(across):
            a = row * (across + 1) + col
            faces.append((a, a + 1, a + across + 2, a + across + 1))
    mesh = bpy.data.meshes.new(s.name("Cloth"))
    mesh.from_pydata(points, [], faces)
    for face in mesh.polygons:
        face.use_smooth = True
    mesh.materials.append(s.m[mat])
    o = bpy.data.objects.new(mesh.name, mesh)
    o.location = at
    bpy.context.collection.objects.link(o)
    lib.solidify(o, .02)
    return o


def silk(s, n=3, mat="silk"):
    for i in range(n):
        o = cloth(s, (4.4, 1.3), mat if i % 2 == 0 else "violet", (s.u(-.2, .2), .7 - i * .45, 1.85 - i * .5), 2.4 + i * .5, .16, .25)
        o.rotation_euler = (0, s.u(-.12, .12), 0)


def web(s, at=(0, .1, 1.2), r=1.3, mat="silk", n=10):
    def spot(angle, reach):
        return at[0] + math.cos(angle) * reach, at[1], at[2] + math.sin(angle) * reach
    for i in range(n):
        a, b = math.tau * i / n, math.tau * (i + 1) / n
        tube(s, [at, spot(a, r)], [.014, .01], mat, 5)
        for q in range(1, 6):
            tube(s, [spot(a, r * q / 6), spot((a + b) / 2, r * q / 6 * .88), spot(b, r * q / 6)], .009, mat, 4)


def spool(s, at=(0, 0, .9), loose=True):
    x, y, z = at
    for dz in (-.5, .5):
        lib.cylinder(s.name("End"), .5, .12, s.m["wood"], None, (x, y, z + dz), bevel=.03)
    for i in range(12):
        ring(s, .33 + .02 * (i % 2), .045, "soft", (x, y, z - .4 + i * .072), (s.u(-.06, .06), 0, 0), 32)
    if loose:
        tube(s, [(x + .33 * math.cos(q * .3) + q * .07, y - .4 - .02 * q, z - .2 + .25 * math.sin(q * .55)) for q in range(18)], .022, "hot", 6)


def loom(s):
    for x in (-1.3, 1.3):
        box(s, (.14, .2, 2.3), "wood", (x, .1, 1.15))
    for z in (.35, 2.15):
        box(s, (2.9, .16, .14), "wood", (0, .1, z))
    for i in range(26):
        tube(s, [(-1.15 + i * .092, 0, 2.1), (-1.15 + i * .092, 0, .4)], .011, "silk", 5)
    for i in range(9):
        box(s, (2.35, .06, .07), ("violet", "red", "green", "soft")[i % 4], (0, -.02, .48 + i * .085), bevel=.02)


def scissors(s, at=(0, -.3, 1.25), angle=.5):
    a = Vector(at)
    for side in (-1, 1):
        d = Vector((math.sin(side * .32 + angle), 0, math.cos(side * .32 + angle)))
        tube(s, [a, a + d * .5, a + d * 1.1], [.09, .07, .006], "steel")
        tube(s, [a, a - d * .55], [.06, .05], "brass")
        ring(s, .2, .045, "brass", tuple(a - d * .73), segments=24)


def mushrooms(s, n=6, mat="red"):
    for _ in range(n):
        x, y, h, r = s.u(-1.4, 1.4), s.u(-.5, .6), s.u(.35, 1.3), s.u(.22, .5)
        tube(s, [(x, y, 0), (x + s.u(-.08, .08), y, h)], [.1, .07], "bone", 10)
        spin(s, [(r, 0), (r * .95, r * .25), (r * .6, r * .6), (.02, r * .75)], mat, (x, y, h - .05), 28)
        for _ in range(4):
            a = s.u(0, 6)
            ball(s, .04, "glow", (x + math.cos(a) * r * .6, y + math.sin(a) * r * .6, h + r * .5), segments=8)


def spores(s, n=60, mat="glow", at=(0, 0, 1.2), spread=1.4):
    for _ in range(n):
        d = Vector((s.u(-1, 1), s.u(-.6, .4), s.u(-.7, .9)))
        ball(s, s.u(.012, .05), mat if s.u(0, 1) < .6 else "silk", tuple(Vector(at) + d * spread), segments=8)


def thorns(s, n=5):
    for i in range(n):
        pts = [(-1.6 + i * 3.2 / n + .25 * math.sin(q * .9 + i), .15 * math.cos(q + i), q * .28) for q in range(10)]
        tube(s, pts, [.07 - q * .004 for q in range(10)], "green")
        for q in range(1, 9):
            spin(s, [(.05, 0), (.004, .22)], "bone", pts[q], 6, rotation=(0, (-1) ** q * 1.2, s.u(0, 6)))


def flower(s, mat="red", at=(0, 0, 1.25), petals=9):
    for layer in range(2):
        for i in range(petals):
            a, r = math.tau * (i + layer * .5) / petals, .55 - layer * .18
            ball(s, .3, mat, (at[0] + math.cos(a) * r, at[1] - layer * .14, at[2] + math.sin(a) * r), (1.2, .22, .55), (0, -a, 0), 16)
    ball(s, .22, "hot", (at[0], at[1] - .25, at[2]))


def puffball(s):
    ball(s, .75, "bone", (0, 0, .75), (1, 1, .9))


# --- Sky and instruments ---------------------------------------------------

def star(s, at=(0, 0, 1.25), r=.8, points=5, mat="gold", depth=.16, inner=.42, turn=0.0):
    o = []
    for i in range(points * 2):
        a, q = math.pi / 2 + turn + math.pi * i / points, r * (1 if i % 2 == 0 else inner)
        o.append((math.cos(a) * q, math.sin(a) * q))
    flat(s, o, depth, mat, at)


def sky(s, n=46):
    for _ in range(n):
        ball(s, s.u(.008, .03), "spark", (s.u(-3.2, 3.2), s.u(2.0, 3.4), s.u(.2, 4)), segments=6)


def chart(s, at=(0, .3, 1.25), r=1.1, links=7, burn=False):
    x, y, z = at
    lib.cylinder(s.name("Disc"), r, .06, s.m["night"], None, at, (math.pi / 2, 0, 0), 64)
    ring(s, r, .05, "gold", at)
    for q in (.35, .68):
        ring(s, r * q, .008, "gold", (x, y - .05, z))
    pts = sorted((x + math.cos(a) * q, y - .08, z + math.sin(a) * q) for a, q in [(s.u(0, 6.28), s.u(.15, .9) * r) for _ in range(links)])
    for a, b in zip(pts, pts[1:]):
        tube(s, [a, b], .012, "soft", 5)
    for p in pts:
        ball(s, s.u(.035, .075), "spark", p, segments=10)
    if burn:
        flames(s, (x + .3, y - .35, .1), 9, 1.2, .9)


def orrery(s, n=4, at=(0, 0, 1.2)):
    ball(s, .26, "gold_glow", at)
    for i in range(n):
        r, tilt, a = .5 + i * .26, -.33 + i * .08, s.u(0, 6.28)
        ring(s, r, .016, "brass", at, (tilt, 0, 0), 64)
        p = Vector(at) + Vector((math.cos(a) * r, math.sin(a) * r * math.cos(tilt), math.sin(a) * r * math.sin(tilt)))
        ball(s, s.u(.07, .15), ("copper", "teal_glow", "silver", "red_glow", "indigo")[i % 5], tuple(p))
    tube(s, [(0, 0, .2), (0, 0, 1.0)], [.1, .05], "brass", 12)
    lib.cylinder(s.name("Base"), .5, .14, s.m["brass"], None, (0, 0, .1), bevel=.04)


def moon(s, at=(0, .8, 1.3), r=.85, eclipse=False):
    if eclipse:
        ball(s, r * 1.05, "hot", (at[0], at[1] + .3, at[2]), (1, .1, 1), segments=48)
        ball(s, r, "coal", at, (1, .4, 1), segments=48)
        rays(s, (at[0], at[1] + .4, at[2]), 22, r * 1.9, "soft", r)
        return
    s.m["moon"] = lib.material("MoonRock", "#e8e4d4", .9, 0, "#cfd8ff", .5)
    lib.displace(ball(s, r, "moon", at, segments=64), .06, .3)


def sun(s, at=(0, 1.0, 1.0), r=.6, half=False):
    ball(s, r, "gold_glow", at, (1, .3, 1), segments=48)
    rays(s, at, 20, max(r * 2.6, 1.0), "gold_glow", r * 1.15)
    for i in range(3) if half else ():
        s.m["hill%d" % i] = lib.material("Hill%d" % i, ("#2a2440", "#352c50", "#181428")[i], .95)
        o = box(s, (5, .5, .9), "hill%d" % i, (s.u(-.4, .4), .6 - i * .4, .1 - i * .12), (0, s.u(-.06, .06), 0), .1)
        lib.subdivide(o, 3)
        lib.displace(o, .25, .8)


def comet(s, head=(.7, -.1, 1.0), d=(-1, .3, .75), n=14, r=.24, mat="spark"):
    head, d = Vector(head), Vector(d).normalized()
    ball(s, r, mat, tuple(head))
    side = d.cross(Vector((0, 1, 0)))
    side = side.normalized() if side.length > .01 else Vector((1, 0, 0))
    for i in range(n):
        o = side * s.u(-.2, .2)
        tube(s, [head + o * .5, head + d * s.u(.8, 2.4) + o * 2], [r * .45, .004], "glow" if i % 2 else "hot", 6)


def clock(s, at=(0, .2, 1.25), r=1.0, hour=.6):
    x, y, z = at
    lib.cylinder(s.name("Dial"), r, .14, s.m["bone"], None, at, (math.pi / 2, 0, 0), 64)
    ring(s, r, .09, "brass", at)
    for i in range(12):
        a = math.tau * i / 12
        box(s, (.05, .04, .16), "ink", (x + math.sin(a) * r * .82, y - .09, z + math.cos(a) * r * .82), (0, a, 0), .005)
    for a, q, w in ((hour, .5, .045), (hour * 3.7 + 1, .75, .03)):
        tube(s, [(x, y - .13, z), (x + math.sin(a) * r * q, y - .13, z + math.cos(a) * r * q)], [w, w * .4], "ink")
    ball(s, .07, "gold", (x, y - .14, z))


def hourglass(s, mat="glow"):
    spin(s, [(.5, 0), (.52, .3), (.06, .85), (.52, 1.4), (.5, 1.7)], "glass", (0, 0, .35))
    for z in (.3, 2.08):
        lib.cylinder(s.name("Cap"), .66, .12, s.m["brass"], None, (0, 0, z), bevel=.03)
    for i in range(3):
        a = math.tau * i / 3 + .4
        tube(s, [(math.cos(a) * .6, math.sin(a) * .6, .3), (math.cos(a) * .6, math.sin(a) * .6, 2.08)], .04, "brass")
    spin(s, [(.46, 0), (.3, .2), (.01, .42)], mat, (0, 0, .42), 30)
    tube(s, [(0, 0, 1.2), (0, 0, .7)], .015, mat, 6)


def sextant(s):
    tube(s, [(x, 0, z) for x, _, z in arc(0, 1.75, 1.25, -math.pi * .83, -math.pi * .17, 16)], .06, "brass")
    for x, z in ((-1.05, 1.1), (.15, .52), (1.05, 1.1)):
        tube(s, [(0, -.04, 2.1), (x, -.04, z)], .045, "gold")
    tube(s, [(-.9, -.25, 1.65), (.35, -.25, 1.65)], [.11, .15], "copper", 16)
    ball(s, .13, "glow", (.37, -.25, 1.65), (.4, 1, 1))


def key(s, mat="gold"):
    tube(s, [(-.7, -.2, 1.2), (1.1, -.2, 1.2)], .08, mat, 12)
    for x, z in ((-1.0, 1.38), (-1.0, 1.02), (-1.28, 1.2)):
        ring(s, .19, .06, mat, (x, -.2, z))
    for i, h in enumerate((.35, .22, .3)):
        box(s, (.12, .1, h), mat, (.7 + i * .16, -.2, 1.2 - h / 2), bevel=.01)


def seal(s, broken=False, mat="red"):
    box(s, (2.3, .06, 1.5), "paper", (0, .1, 1.2), (0, .05, 0))
    for z in (.45, 1.95):
        lib.cylinder(s.name("Roll"), .13, 2.5, s.m["paper"], None, (0, 0, z), (0, math.pi / 2 + .05, 0))
    if not broken:
        lib.cylinder(s.name("Seal"), .42, .14, s.m[mat], None, (0, -.06, 1.2), (math.pi / 2, 0, 0), 32, .04)
        star(s, (0, -.16, 1.2), .24, 6, "gold", .04)
        return
    for side in (-1, 1):
        o = [(side * abs(math.sin(math.pi * i / 12)) * .42, math.cos(math.pi * i / 12) * .42) for i in range(13)]
        flat(s, o if side < 0 else o[::-1], .12, mat, (side * .17, -.08, 1.2), (0, side * .18, 0))


def book(s, mat="night"):
    for side in (-1, 1):
        turn = (.75, side * -.16, 0)
        box(s, (1.15, 1.5, .08), mat, (side * .58, 0, .75), turn)
        box(s, (1.05, 1.38, .16), "paper", (side * .56, -.04, .84), turn)
        for i in range(6):
            box(s, (.7, .02, .02), "soft" if i % 3 == 0 else "ink", (side * .55, -.44 + i * .12, .62 + i * .115), turn, 0)


def lantern(s, at=(0, 0, .75), size=1.0, mat="gold_glow", case="iron"):
    x, y, z = at
    for dz in (0, 1.0):
        lib.cylinder(s.name("Plate"), .42 * size, .1 * size, s.m[case], None, (x, y, z + dz * size), segments=6, bevel=.02)
    for i in range(6):
        a = math.tau * i / 6
        c, e = x + math.cos(a) * .36 * size, y + math.sin(a) * .36 * size
        tube(s, [(c, e, z), (c, e, z + size)], .03 * size, case, 6)
    spin(s, [(.5, 0), (.3, .2), (.06, .42)], case, (x, y, z + 1.04 * size), 6, scale=(size,) * 3, smooth_shade=False)
    ball(s, .17 * size, mat, (x, y, z + .45 * size), (1, 1, 1.5))
    ring(s, .12 * size, .03 * size, case, (x, y, z + 1.55 * size), segments=20)
    chain(s.m, (x, y, 3.4), (x, y, z + 1.65 * size), 9, "iron", .06)
    glint((x, y - .6 * size, z + .5 * size), 220 * size, "#ffc060", .2)


def candle(s, at=(0, 0, 0), h=1.1, lit=True, mat="silk"):
    x, y, z = at
    spin(s, [(.2, 0), (.17, h * .4), (.16, h)], mat, at, 24, wobble=lambda a, q: .015 * math.sin(a * 5 + q * 9))
    tube(s, [(x, y, z + h), (x + .02, y, z + h + .12)], [.015, .012], "ink", 5)
    if lit:
        spin(s, [(.02, 0), (.085, .1), (.06, .24), (.004, .42)], "gold_glow", (x, y, z + h + .08), 16)
        glint((x, y - .3, z + h + .3), 160, "#ffb050", .15)
    else:
        smoke(s, (x, y, z + h + .6), 6, "#8a8494", .14, .09)


def plumb(s):
    spin(s, [(.02, 0), (.3, .5), (.26, .75), (.08, .85)], "brass", (0, 0, .5), 32)
    tube(s, [(0, 0, 1.35), (0, 0, 3)], .02, "spark", 6)


def gates(s):
    for side in (-1, 1):
        box(s, (1.1, .2, 2.3), "night", (side * 1.35, -.2, 1.15), (0, 0, side * .7))


def cup(s, mat="silver"):
    spin(s, [(.2, 0), (.55, .25), (.7, .6)], mat, (0, 0, .35), closed_top=False)


# --- Travel ----------------------------------------------------------------

def campfire(s):
    for i in range(5):
        a = math.tau * i / 5
        tube(s, [(math.cos(a) * .8, math.sin(a) * .5, .1), (0, 0, .5)], [.12, .09], "wood", 10)
    flames(s, (0, 0, .25), 11, 1.5, .3)


def anchor(s):
    tube(s, [(0, 0, .5), (0, 0, 2.1)], [.11, .08], "iron", 12)
    tube(s, arc(0, 1.2, .85, math.pi + .1, math.tau - .1, 12), [.03] + [.11] * 11 + [.03], "iron", 12)
    box(s, (1.1, .13, .13), "wood", (0, 0, 1.85))
    ring(s, .18, .05, "brass", (0, 0, 2.28), segments=24)
    chain(s.m, (.15, -.1, 2.3), (1.6, -.4, 1.3), 10, "iron", .08)


def hook(s):
    tube(s, [(-.4, 0, 2.6), (-.4, 0, 1.2)] + arc(.1, 1.15, .5, math.pi + .4, math.pi + 2.9, 6), [.1, .1, .1, .1, .09, .08, .07, .05, .01], "steel", 14)
    tube(s, [(-.4, 0, 2.6), (-.9, .3, 3.2)], .04, "paper")


def pack(s, at=(0, 0, 0)):
    x, y, z = at
    box(s, (1.2, .7, 1.35), "leather", (x, y, z + .95), bevel=.16)
    box(s, (1.25, .4, .5), "wood", (x, y - .25, z + 1.5), (.25, 0, 0), .1)
    lib.cylinder(s.name("Roll"), .24, 1.6, s.m["green"], None, (x, y, z + 1.95), (0, math.pi / 2, 0), bevel=.06)
    for dx in (-.35, .35):
        box(s, (.1, .8, 1.2), "dark_wood", (x + dx, y - .02, z + 1.0))
        box(s, (.16, .05, .14), "brass", (x + dx, y - .46, z + 1.25))


def flask(s, mat="verdant", at=(0, 0, .35)):
    spin(s, [(.3, 0), (.6, .25), (.62, .6), (.35, 1.0), (.17, 1.2), (.17, 1.55), (.22, 1.6)], mat, at)
    lib.cylinder(s.name("Cork"), .15, .25, s.m["wood"], None, (at[0], at[1], at[2] + 1.68))
    ring(s, .2, .04, "leather", (at[0], at[1], at[2] + 1.22), (0, 0, 0), 24)


def waystone(s):
    lib.displace(spin(s, [(.6, 0), (.58, .8), (.45, 1.6), (.25, 2.0), (.02, 2.1)], "stone", (0, .1, 0), 7, smooth_shade=False), .08, .5)
    for i in range(4):
        ring(s, .12 + .03 * (i % 2), .02, "glow", (0, -.52 + i * .03, .5 + i * .36), (math.pi / 2 - .1, 0, 0), 5 + i)


def banner(s, mat="red"):
    tube(s, [(-.7, 0, 0), (-.7, 0, 2.8)], [.06, .05], "wood", 10)
    ball(s, .12, "gold", (-.7, 0, 2.6))
    cloth(s, (1.8, 1.2), mat, (.22, 0, 1.75), 1.4, .12, pinned=True)
    star(s, (.2, -.2, 1.75), .36, 8, "gold", .04)


def road(s):
    for i in range(4):
        s.m["ridge%d" % i] = lib.material("Ridge%d" % i, ("#4a3a30", "#5a4638", "#6a5648", "#83705e")[i], .95)
        o = box(s, (6, .6, 1.0 + i * .5), "ridge%d" % i, (s.u(-.5, .5), i * .7, .1 + i * .16), (0, s.u(-.15, .15), 0), .1)
        lib.subdivide(o, 3)
        lib.displace(o, .5, .7)


def knife(s, mat="steel", angle=.7, at=(0, -.3, 1.2), grip="leather", length=1.5):
    a, d = Vector(at), Vector((math.sin(angle), 0, math.cos(angle)))
    side = Vector((d.z, 0, -d.x))
    flat(s, [(-.11, 0), (.11, 0), (.12, length * .7), (0, length), (-.1, length * .75)], .05, mat, at, (0, angle, 0), .015)
    tube(s, [a - side * .26, a + side * .26], .05, "brass")
    tube(s, [a, a - d * .55], [.07, .08], grip, 10)
    ball(s, .1, "brass", tuple(a - d * .6))


def arrow(s, a=(-1.6, -.2, .6), b=(1.3, -.3, 1.8), mat="glow"):
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    side = Vector((d.z, 0, -d.x))
    tube(s, [a, b], .035, "wood")
    tube(s, [b, b + d * .08, b + d * .42], [.03, .13, .004], mat)
    for q in (0, .12, .24):
        for way in (-1, 1):
            tube(s, [a + d * q, a + d * (q - .16) + side * way * .2], [.03, .006], "red", 5)


def tiles(s, n=7, mat="paper"):
    for i in range(n):
        a = (i - (n - 1) / 2) * .22
        box(s, (.75, .03, 1.05), mat if i % 2 else "silk", (math.sin(a) * 1.5, -.05 * i, .35 + math.cos(a) * 1.0), (0, a, 0))


def hero(s, at=(0, .2, 0), size=1.0, turn=0.0, lean=0.0):
    """The character's own game model, scaled to fill the picture."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, HERO[s.who] + ".glb"))
    new = [o for o in bpy.data.objects if o not in before]
    bpy.context.view_layer.update()
    corners = [o.matrix_world @ Vector(c) for o in new if o.type == "MESH" for c in o.bound_box]
    low = [min(c[i] for c in corners) for i in range(3)]
    high = [max(c[i] for c in corners) for i in range(3)]
    middle = Vector(((low[0] + high[0]) / 2, (low[1] + high[1]) / 2, low[2]))
    root = lib.empty(s.name("Figure"))
    for o in new:
        if o.parent is None:
            o.parent = root
            o.location = o.location - middle
    root.scale = (2.4 * size / max(.01, high[2] - low[2]),) * 3
    root.location = at
    root.rotation_euler = (0, lean, turn)
