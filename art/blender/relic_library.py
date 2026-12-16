"""Render a small cut-out picture for every relic from the card motif library.

Usage: blender -b --factory-startup -P art/blender/relic_library.py -- <outdir> <list file> [ids...]
The list file holds one "id|Name" line per relic. A relic's subject comes from
the words in its name; its metals and colors come from its id, so two bells do
not look alike. The figure is cropped, fitted and given a dark outline.
"""
import math
import os
import random
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np

import lib
import card_motifs as cm
from card_motifs import arc, ball, box, flat, ring, soften, spin, tube

SIZE = 112
METALS = ["bronze", "brass", "copper", "iron", "steel", "gold", "silver"]
GLASSES = ["glass", "amber", "rose", "verdant", "indigo"]
CLOTHS = ["red", "green", "violet", "night", "cloth", "leather"]
GLOWS = ["ember", "teal_glow", "blue_glow", "gold_glow", "red_glow"]


def coin(s, metal, gem, fabric, glow):
    lib.cylinder(s.name("Coin"), .85, .16, s.m["gold"], None, (0, 0, 1.2), (math.pi / 2, 0, .35), bevel=.04)
    ring(s, .68, .04, "brass", (.03, -.09, 1.2), (math.pi / 2, 0, .35))
    cm.star(s, at=(.04, -.12, 1.2), r=.42, points=4 + s.rng.randrange(4), mat=metal, depth=.1, turn=.2)


def pouch(s, metal, gem, fabric, glow):
    spin(s, [(.2, 0), (.75, .15), (.85, .6), (.55, 1.1), (.26, 1.35), (.45, 1.7), (.4, 1.72)], fabric, (0, 0, .35), 14)
    ring(s, .3, .06, "gold", (0, 0, 1.68), (0, 0, 0), 24)
    for side in (-1, 1):
        tube(s, [(0, -.3, 1.68), (side * .3, -.45, 1.4), (side * .35, -.6, 1.1)], .035, "gold")
    ball(s, .13, glow, (0, -.85, 1.0))


def gloves(s, metal, gem, fabric, glow):
    cm.tube(s, [(0, 0, .3), (0, 0, .9)], [.42, .34], metal, 16)
    ball(s, .48, fabric, (0, 0, 1.25), (.95, .5, 1.05))
    for i, (x, tall) in enumerate(((-.33, .5), (-.11, .64), (.11, .6), (.32, .45))):
        tube(s, [(x, 0, 1.5), (x * 1.15, -.03, 1.65 + tall)], [.13, .09], fabric, 10)
    tube(s, [(.35, 0, 1.15), (.75, -.1, 1.6)], [.15, .1], fabric, 10)
    ball(s, .13, glow, (0, -.28, 1.2))


def band(s, metal, gem, fabric, glow):
    ring(s, .62, .13, metal, (0, 0, 1.0), (math.pi / 2, 0, .5))
    lib.sphere(s.name("Gem"), .33, s.m[gem], None, (0, -.03, 1.78), (0, 0, 0), (1, .8, .8), 8, 5)
    ring(s, .27, .06, "gold", (0, -.03, 1.64), (0, 0, 0), 20)


def stone(s, metal, gem, fabric, glow):
    lib.displace(ball(s, .8, "stone", (0, 0, 1.2), (1.15, .7, .85)), .1, .7)
    ring(s, .3, .035, glow, (0, -.56, 1.25), (math.pi / 2, 0, 0), 24)
    tube(s, [(-.15, -.58, 1.1), (.0, -.6, 1.42), (.16, -.58, 1.12)], .03, glow)


def bead(s, metal, gem, fabric, glow):
    ball(s, .6, gem, (0, 0, 1.2))
    ball(s, .25, glow, (0, 0, 1.2))
    for z in (.62, 1.78):
        ring(s, .22, .08, metal, (0, 0, z), (0, 0, 0), 24)
    tube(s, [(0, 0, 1.8), (-.15, 0, 2.2), (.2, 0, 2.5)], .04, fabric)
    tube(s, [(0, 0, .6), (.1, 0, .2)], [.08, .01], metal)


def coil(s, metal, gem, fabric, glow):
    tube(s, [(math.cos(i * .55) * .5, math.sin(i * .55) * .5, .4 + i * .028) for i in range(62)], .075, metal)
    ball(s, .2, glow, (0, 0, 1.25), (1, 1, 2.4))


def horn(s, metal, gem, fabric, glow):
    path = arc(0, 1.9, 1.05, math.pi * 1.02, math.pi * 1.78, 14)
    tube(s, path, [.08 + .022 * i for i in range(15)], "bone", 16)
    for i in (2, 8, 14):
        x, y, z = path[i]
        ball(s, .12 + .022 * i, metal, (x, y, z), (1, 1, .45), (0, -math.pi * (.1 + .05 * i), 0))


def tongs(s, metal, gem, fabric, glow):
    for side in (-1, 1):
        tube(s, [(side * .5, 0, .25), (-side * .04, 0, 1.35), (-side * .42, 0, 1.95), (-side * .1, 0, 2.3)], [.08, .1, .09, .05], metal, 10)
    ball(s, .13, "brass", (0, -.1, 1.28))
    ball(s, .2, glow, (0, 0, 2.28))


def mask(s, metal, gem, fabric, glow):
    ball(s, .8, "bone", (0, 0, 1.25), (.85, .4, 1.1))
    for side in (-1, 1):
        ball(s, .2, "ink", (side * .3, -.27, 1.4), (1, .4, .6), (0, side * .3, 0))
    tube(s, [(-.3, -.27, .85), (0, -.3, .75), (.3, -.27, .88)], .04, "red")
    ring(s, .15, .04, metal, (0, -.28, 1.85), (math.pi / 2, 0, 0), 20)


def spoon(s, metal, gem, fabric, glow):
    ball(s, .45, metal, (-.4, 0, .75), (.8, .35, 1.0), (0, -.5, 0))
    ball(s, .34, glow, (-.4, -.12, .77), (.8, .2, 1.0), (0, -.5, 0))
    tube(s, [(-.2, 0, 1.1), (.75, 0, 2.5)], [.07, .1], metal, 10)


def jar(s, metal, gem, fabric, glow):
    spin(s, [(.5, 0), (.62, .1), (.64, .95), (.45, 1.15), (.45, 1.3)], gem, (0, 0, .4), 32)
    spin(s, [(.48, 0), (.5, .2), (.1, .3)], "wood", (0, 0, 1.68), 24)
    ball(s, .38, glow, (0, 0, .85), (1.1, 1.1, .7))
    ring(s, .5, .05, fabric, (0, 0, 1.62), (0, 0, 0), 24)


def crown(s, metal, gem, fabric, glow):
    ring(s, .75, .12, "gold", (0, 0, .95), (-.25, 0, 0))
    for i in range(7):
        a = i * math.tau / 7 - math.pi / 2
        x, y = math.cos(a) * .75, math.sin(a) * .75
        tube(s, [(x, y, .95 + y * .2), (x * 1.1, y * 1.1, 1.6 + y * .2)], [.14, .02], "gold", 8)
        ball(s, .08, glow, (x * 1.12, y * 1.12, 1.66 + y * .2))


def eye(s, metal, gem, fabric, glow):
    ball(s, .72, "bone", (0, 0, 1.25))
    ball(s, .38, gem, (0, -.46, 1.25), (1, .6, 1))
    ball(s, .17, "ink", (0, -.66, 1.25), (1, .5, 1))
    ring(s, .85, .08, metal, (0, 0, 1.25))


def feather(s, metal, gem, fabric, glow):
    flat(s, soften([(0, .9), (.35, .35), (.3, -.5), (0, -.9), (-.3, -.4), (-.32, .4)]), .06, fabric, (.1, 0, 1.5), (0, .4, 0))
    tube(s, [(-.65, -.08, .3), (0, -.1, 1.3), (.55, -.1, 2.35)], [.03, .045, .01], "bone")
    ball(s, .12, metal, (-.45, -.08, .65))


def scale(s, metal, gem, fabric, glow):
    tube(s, [(0, 0, .3), (0, 0, 2.2)], [.09, .06], metal, 12)
    tube(s, [(-.95, 0, 1.95), (0, 0, 2.1), (.95, 0, 2.2)], .05, metal)
    lib.cylinder(s.name("Foot"), .45, .12, s.m[metal], None, (0, 0, .3), bevel=.03)
    for x, z in ((-.95, 1.95), (.95, 2.2)):
        for side in (-1, 1):
            tube(s, [(x, 0, z), (x + side * .35, 0, z - .8)], .018, "brass")
        spin(s, [(.02, 0), (.3, .06), (.42, .2), (.4, .2)], "brass", (x, 0, z - .95), 24)


def mirror(s, metal, gem, fabric, glow):
    ball(s, .6, "silver", (0, -.02, 1.55), (.9, .12, 1.15))
    ring(s, .62, .1, metal, (0, 0, 1.55), (math.pi / 2, 0, 0))
    tube(s, [(0, 0, .95), (0, 0, .2)], [.1, .13], metal, 12)
    ball(s, .12, glow, (0, -.06, 2.25))


def scroll(s, metal, gem, fabric, glow):
    box(s, (1.2, .05, 1.45), "paper", (0, 0, 1.25), (0, .08, 0), .01)
    for z in (.5, 2.0):
        lib.cylinder(s.name("Roll"), .13, 1.45, s.m["paper"], None, (0, -.04, z), (0, math.pi / 2 + .08, 0), bevel=.02)
    for i in range(4):
        tube(s, [(-.42, -.05, 1.7 - i * .24), (.42 - .2 * (i % 2), -.05, 1.67 - i * .24)], .025, "ink")
    ball(s, .16, "red", (.35, -.1, .72), (1, .4, 1))


def pillow(s, metal, gem, fabric, glow):
    for i in range(3):
        box(s, (1.5 - i * .12, .8, .34), [fabric, "silk", fabric][i], (0, 0, .7 + i * .36), (.1, 0, .2), .16)
    for x in (-.45, 0, .45):
        ball(s, .06, "gold", (x, -.42, 1.06))


def nail(s, metal, gem, fabric, glow):
    tube(s, [(-.55, 0, .35), (.4, 0, 1.95)], [.02, .1], metal, 8)
    lib.cylinder(s.name("Head"), .3, .12, s.m[metal], None, (.44, 0, 2.02), (0, .54, 0), bevel=.03)
    ball(s, .1, glow, (.5, 0, 2.12))


def prongs(s, metal, gem, fabric, glow):
    tube(s, [(0, 0, .2), (0, 0, 1.1)], [.08, .1], metal, 12)
    for side in (-1, 1):
        tube(s, [(0, 0, 1.1), (side * .3, 0, 1.3), (side * .32, 0, 2.4)], [.1, .1, .08], metal, 12)
    cm.rings(s, at=(0, .1, 2.0), n=2, first=.6, step=.2, mat=glow)


def top(s, metal, gem, fabric, glow):
    spin(s, [(.02, 0), (.15, .2), (.75, .85), (.7, 1.1), (.12, 1.2), (.1, 1.7), (.02, 1.75)], fabric, (0, 0, .4), 32)
    ring(s, .74, .05, "gold", (0, 0, 1.32), (0, 0, 0))
    ball(s, .14, glow, (0, 0, 2.15))


def crook(s, metal, gem, fabric, glow):
    tube(s, [(-.2, 0, .1), (-.2, 0, 1.7)] + arc(.18, 1.75, .38, math.pi, -.6, 12), .085, "wood", 12)
    ring(s, .12, .05, metal, (-.2, 0, 1.4), (0, 0, 0), 20)


def wheel(s, metal, gem, fabric, glow):
    ring(s, .85, .13, "wood", (0, 0, 1.25))
    ring(s, .22, .1, metal, (0, 0, 1.25))
    for i in range(8):
        a = i * math.tau / 8
        tube(s, [(0, 0, 1.25), (math.cos(a) * 1.05, 0, 1.25 + math.sin(a) * 1.05)], .05, metal)


def ribbon(s, metal, gem, fabric, glow):
    for side in (-1, 1):
        tube(s, arc(side * .42, 1.65, .36, 0, math.tau, 16), .1, fabric, 8)
        flat(s, [(-.14, .5), (.14, .5), (.18, -.6), (0, -.42), (-.18, -.6)], .06, fabric, (side * .35, 0, .85), (0, -side * .35, 0))
    ball(s, .2, metal, (0, -.1, 1.5))


def locket(s, metal, gem, fabric, glow):
    tube(s, arc(0, 1.7, .75, -.35, math.pi + .35, 18), .035, metal)
    ball(s, .5, gem, (0, 0, 1.0), (.85, .5, 1))
    ring(s, .46, .08, metal, (0, 0, 1.0), (math.pi / 2, 0, 0))
    ball(s, .17, glow, (0, -.2, 1.0))


def blade_ring(s, metal, gem, fabric, glow):
    box(s, (1.5, .5, .4), "stone", (0, 0, .8), (0, -.15, .2), .06)
    cm.knife(s, at=(0, -.2, 1.5), angle=1.1, length=1.3)


def abacus(s, metal, gem, fabric, glow):
    for x in (-.8, .8):
        box(s, (.12, .16, 1.6), "wood", (x, 0, 1.2))
    for i in range(4):
        z = .6 + i * .4
        tube(s, [(-.8, 0, z), (.8, 0, z)], .025, "brass")
        for j in range(4):
            ball(s, .13, [fabric, gem, glow, metal][i], (-.55 + j * .27 + s.u(-.02, .05) + (.2 if j > 1 else 0), 0, z), (.7, 1, 1))


# Plain motifs take their own settings; the rest take the relic's materials.
def M(motif, **settings):
    return lambda s, metal, gem, fabric, glow: motif(s, **{key: (value(metal, gem, fabric, glow) if callable(value) else value) for key, value in settings.items()})


METAL = lambda metal, gem, fabric, glow: metal
GEM = lambda metal, gem, fabric, glow: gem
FABRIC = lambda metal, gem, fabric, glow: fabric
GLOW = lambda metal, gem, fabric, glow: glow

# The first matching line wins, so specific words come before general ones.
SUBJECTS = [
    # Version 138 refit relics whose names would otherwise reach the wrong subject.
    ("night bloom|pressed violet", M(cm.flower, mat=FABRIC)), ("belfry rope", M(cm.ropes, n=3)),
    ("astrolabe", M(cm.sextant)), ("gimbal", band), ("smoked glass", mirror),
    ("tamping rod", M(cm.chisel, mat=METAL)), ("balance beam", M(cm.plumb)), ("balm", M(cm.flask, mat=GEM)),
    ("bellrope|toll rope|rope ladder|surveyor", M(cm.ropes, n=3)), ("bellows", M(cm.furnace, mat=GLOW)),
    ("mirror kiln|slow kiln|kiln mouth|overheated core", M(cm.furnace, mat=GLOW)), ("crucible|ladle", M(cm.crucible, mat=GLOW)),
    ("bell|chime|clapper|gong", M(cm.bell, mat=METAL)), ("tongue", M(cm.bell, mat=METAL, crack=True)),
    ("pyre clock|clock|hour$|borrowed|calendar|metronome|pendulum|time table|tide table", M(cm.clock)), ("hourglass", M(cm.hourglass, mat=GLOW)),
    ("lantern|lamp$|lamplighter", M(cm.lantern, mat=GLOW, case=METAL)), ("candle|wick$|trimmer|tallow seal", M(cm.candle)),
    ("crown|circlet|halo", crown), ("ledger|book|almanac|log$", M(cm.book, mat=FABRIC)), ("chart|map", M(cm.chart)),
    ("note|paper|post|stencil|tablet|engraving|card|due$|tithe", scroll), ("coin|pips", coin), ("purse|pouch|satchel|sachet|bundle|bandolier|pocket|ballast kit", pouch),
    ("pack|bedding|kit$|crate|roll$", M(cm.pack)), ("glove|palm|hand$|knuckles", gloves), ("thimble", M(cm.cup, mat=METAL)),
    ("tongs", tongs), ("hammer", M(cm.hammer, mat=METAL)), ("anvil", M(cm.anvil)), ("anchor|keel$|mooring", M(cm.anchor)),
    ("crook", crook), ("hook|clasp", M(cm.hook)), ("chisel|bar$|wedge|crowbar|spur", M(cm.chisel, mat=METAL)),
    ("needle|spindle$|pin$", M(cm.needle)), ("nail", nail), ("spool|bobbin|thread|shuttle|spindle", M(cm.spool)), ("loom", M(cm.loom)),
    ("knife|whet$|grindstone|whetstone kit|scabbard", blade_ring), ("ring$|signet", band), ("grinder|whetstone|knot|cord", band),
    ("shield|ward$|plate$|guard|crest|splint|shell|lid|breakwater", M(cm.shield, mat=METAL)), ("barnacle|thornback", M(cm.shield, mat="stone")),
    ("thorn|root", M(cm.thorns)), ("bloom|flower|laurel|poppy", M(cm.flower, mat=FABRIC)), ("pollen|dust|silt", jar), ("moth|chrysalis|brood", M(cm.cocoon)), ("wing|changeling", M(cm.small_moths)),
    ("purse|quiver", M(cm.arrow)), ("lens|loupe|watch glass|drift glass|sight|night glass|eclipse glass", M(cm.lens, beam=False, mat=GEM)), ("eye|shadow|envy", eye),
    ("prism|shard|squall", M(cm.prism)), ("mirror", mirror), ("glass heart|heart|soul|oath|lung|blood", M(cm.heart, mat=GEM)),
    ("locket|charm", locket), ("bead", bead), ("spring|coil|ratchet", coil), ("gear|wheel|valve|gauge|ratchet|fuse|turnkey", M(cm.gears, n=3)),
    ("key|lock|latch", M(cm.key, mat=METAL)), ("seal|stamp|mold", M(cm.seal, mat=FABRIC)), ("compass|vane|sextant", M(cm.sextant)),
    ("horn", horn), ("fork", prongs), ("mask|collector|hermit|keeper", mask), ("spoon|helping", spoon), ("jar|stopper|salve|cork|syrup|lye", jar), ("flask|oil|drip|quickwater", M(cm.flask, mat=GEM)),
    ("quilt|pillow|nightcap|vest|sheep|cloth|lining|net$", pillow), ("banner|pennant|standard|veil", M(cm.banner, mat=FABRIC)),
    ("mantle|cloak|apron|sash|oilcloth|skin", M(cm.mantle, mat=FABRIC)), ("ribbon|belt", ribbon), ("quill|feather", feather), ("scale", scale),
    ("top$", top), ("abacus|count$|tally|box", abacus), ("prow|plank|stick|pole|oarlock|crate|spillway|undertow|breath|slack|tide", wheel),
    ("sounding|weight|plumb|fulcrum", M(cm.plumb)), ("ember|flint|censer|hearth|cinder", M(cm.campfire)), ("stone|cairn|brick|chalk|slate", stone),
    ("chain|link", M(cm.seal, mat=FABRIC)), ("echo|kiss|rampart", horn), ("mark", coin),
]
SPARE = [coin, bead, locket, band, jar, coil]


def subject_for(relic_id, name):
    for words, motif in SUBJECTS:
        if re.search(words, name.lower()):
            return motif
    print("SPARE SUBJECT", name)
    return random.Random(relic_id).choice(SPARE)


def finish(raw, target):
    """Crop to the figure, fit it in the square, add a dark outline and save."""
    image = bpy.data.images.load(raw)
    width, height = image.size
    pixels = np.array(image.pixels[:], dtype=np.float32).reshape(height, width, 4)
    bpy.data.images.remove(image)
    rows, cols = np.where(pixels[..., 3] > .25)
    assert len(rows) > 50, "nothing in view"
    top, bottom, left, right = rows.min(), rows.max(), cols.min(), cols.max()
    span = max(bottom - top, right - left) + 1
    inner = SIZE - 12
    big = 3
    step = span / (inner * big)
    cy, cx = (top + bottom) / 2, (left + right) / 2
    grid = (np.arange(SIZE * big) - SIZE * big / 2 + .5) * step
    yy, xx = np.clip(cy + grid, 0, height - 1), np.clip(cx + grid, 0, width - 1)
    inside = ((np.abs(cy + grid - cy) <= span / 2 + 2)[:, None] * (np.abs(cx + grid - cx) <= span / 2 + 2)[None, :])
    cut = pixels[yy.astype(int)[:, None], xx.astype(int)[None, :]] * inside[..., None]
    cut[..., :3] *= cut[..., 3:]
    small = cut.reshape(SIZE, big, SIZE, big, 4).mean((1, 3))
    alpha = small[..., 3]
    outline = np.zeros_like(alpha)
    reach = 4
    for dy in range(-reach, reach + 1):
        for dx in range(-reach, reach + 1):
            far = math.hypot(dx, dy)
            if far <= reach + .5:
                weight = min(1.0, reach + .5 - far + .25)
                outline = np.maximum(outline, np.roll(np.roll(alpha, dy, 0), dx, 1) * weight)
    solid = alpha + outline * (1 - alpha)
    color = small[..., :3] * 1.12 + np.array([.05, .032, .025]) * (outline * (1 - alpha))[..., None]
    out = np.zeros((SIZE, SIZE, 4), dtype=np.float32)
    out[..., :3] = np.clip(color / np.maximum(solid, 1e-4)[..., None], 0, 1)
    out[..., 3] = solid
    result = bpy.data.images.new("Icon", SIZE, SIZE, alpha=True)
    result.pixels = out.ravel()
    result.filepath_raw = target
    result.file_format = "PNG"
    result.save()
    bpy.data.images.remove(result)


def render(relic_id, name, out_dir):
    lib.reset_scene()
    pick = random.Random("relic " + relic_id)
    who = pick.choice(["bell", "glass", "moth", "star", "neutral"])
    s = cm.Scene(relic_id, who, "p")
    cm.set_stage(s)
    for backing in ("Wall", "Floor"):
        bpy.data.objects[backing].hide_render = True
    lib.light("AREA", (.5, -5, 3.2), 500, "#fff0dd", 3.0, (0, 0, 1.2))
    subject_for(relic_id, name)(s, pick.choice(METALS), pick.choice(GLASSES), pick.choice(CLOTHS), pick.choice(GLOWS))
    # Long chains would shrink the figure, so they are left out.
    for part in bpy.data.objects:
        if part.name.startswith("Link"):
            part.hide_render = True
    lib.render_settings(288, 288, 40)
    scene = bpy.context.scene
    scene.camera.location = (pick.uniform(-.7, .7), -6.6, 1.9)
    scene.camera.data.lens = 50
    scene.render.film_transparent = True
    scene.view_settings.look = "None"
    scene.view_settings.view_transform = "Khronos PBR Neutral"
    scene.view_settings.exposure = -.15
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    raw = os.path.join(out_dir, relic_id + "_raw.png")
    scene.render.filepath = raw
    bpy.ops.render.render(write_still=True)
    finish(raw, os.path.join(out_dir, relic_id + ".png"))
    os.remove(raw)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(args[0], exist_ok=True)
    names = dict(line.strip().split("|") for line in open(args[1], encoding="utf-8") if "|" in line)
    for relic_id in (args[2:] or list(names)):
        try:
            render(relic_id, names[relic_id], args[0])
        except Exception as error:
            print("RELIC FAILED", relic_id, repr(error))


if __name__ == "__main__":
    main()
