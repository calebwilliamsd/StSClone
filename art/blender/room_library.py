"""Render the wide pictures for rooms and endings, and the character portraits.

Usage: blender -b --factory-startup -P art/blender/room_library.py -- <outdir> [names...]
Uses the same motifs, light and paint filter as the cards in card_library.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy

import card_library as cl
import card_motifs as cm
from card_library import k

ROOMS = {
    "rest0": ("bell", "a", (k(cm.campfire), k(cm.hero, at=(-1.7, .2, 0), turn=.5), k(cm.pack, at=(1.8, .5, 0)), k(cm.lantern, at=(2.9, .3, .6), size=.7))),
    "rest1": ("glass", "p", (k(cm.furnace), k(cm.coals, n=40, spread=2.2), k(cm.pack, at=(-2.1, .2, 0)))),
    "rest2": ("star", "s", (k(cm.campfire), k(cm.bells, n=5), k(cm.sky, n=60), k(cm.pack, at=(-2.0, .3, 0)))),
    "shop0": ("bell", "s", (k(cm.lantern, at=(-2.4, 0, .8)), k(cm.flask, at=(-1.2, 0, .35)), k(cm.goblet), k(cm.flask, mat="amber", at=(1.3, .1, .35)), k(cm.pack, at=(2.6, .3, 0)))),
    "shop1": ("glass", "a", (k(cm.flask, mat="rose", at=(-2.2, 0, .35)), k(cm.flask, mat="amber", at=(-.8, .1, .35)), k(cm.flask, mat="verdant", at=(.7, 0, .35)), k(cm.lantern, at=(2.2, 0, .8)))),
    "shop2": ("neutral", "p", (k(cm.candle, at=(-2.3, 0, 0)), k(cm.hourglass), k(cm.flask, mat="indigo", at=(-1.2, .1, .35)), k(cm.lantern, at=(2.0, 0, .8)))),
    "treasure": ("neutral", "p", (k(cm.pack, at=(0, .2, 0)), k(cm.rays, n=26, mat="gold_glow"), k(cm.sparks, n=50, spread=2.4), k(cm.star, at=(-1.9, 0, .6), r=.4), k(cm.star, at=(1.9, 0, .6), r=.4))),
    "reward": ("bell", "p", (k(cm.banner), k(cm.shield, at=(-1.9, -.1, 1.1)), k(cm.knife, at=(1.9, -.2, 1.2)), k(cm.sparks, n=40, spread=2.4))),
    "boss_reward": ("bell", "p", (k(cm.gates), k(cm.rays, n=30, mat="gold_glow"), k(cm.sparks, n=50, spread=2.6))),
    "act_break": ("star", "s", (k(cm.road), k(cm.lantern, at=(1.9, 0, .8)), k(cm.sky, n=70))),
    "trial": ("curse", "p", (k(cm.gates), k(cm.smoke, n=16, spread=2.2), k(cm.lantern, at=(-2.2, 0, .8), mat="red_glow"))),
    "victory": ("star", "p", (k(cm.sun, r=.8), k(cm.bells, n=5), k(cm.rays, n=34, mat="gold_glow"))),
    "dead": ("curse", "s", (k(cm.bell, crack=True, tilt=.5, at=(.2, .2, .2)), k(cm.smoke, n=16, spread=2.4), k(cm.coals, n=26, spread=2.0))),
    "event0": ("bell", "s", (k(cm.anchor), k(cm.ropes), k(cm.lantern, at=(-2.2, 0, .8)))),
    "event1": ("bell", "a", (k(cm.gears), k(cm.furnace), k(cm.sparks, n=40, spread=2.4))),
    "event2": ("star", "p", (k(cm.book), k(cm.candle, at=(-1.9, 0, 0)), k(cm.sky))),
    "event3": ("moth", "s", (k(cm.mushrooms, n=9), k(cm.small_moths, n=12), k(cm.spores, n=80))),
    "event4": ("glass", "s", (k(cm.basin), k(cm.droplet, at=(0, 0, 2.0), r=.22), k(cm.lantern, at=(2.1, 0, .8), mat="blue_glow"))),
    "event5": ("neutral", "s", (k(cm.waystone), k(cm.road), k(cm.lantern, at=(1.9, 0, .8)))),
    "event6": ("star", "a", (k(cm.clock), k(cm.gears), k(cm.candle, at=(2.1, 0, 0)))),
    "event7": ("bell", "p", (k(cm.bells, n=7), k(cm.ropes), k(cm.rays, n=20))),
    "event8": ("moth", "p", (k(cm.loom), k(cm.small_moths, n=9), k(cm.lantern, at=(2.3, 0, .8)))),
    "event9": ("curse", "p", (k(cm.seal), k(cm.candle, at=(-1.8, 0, 0)), k(cm.candle, at=(1.8, .2, 0), h=.8), k(cm.smoke, n=8, spread=2))),
}
for _name in ("bell", "glass", "moth", "star"):
    ROOMS["portrait_" + cm.HERO[_name]] = (_name, "s", (k(cm.hero, size=1.25, turn=.15),))


# The title picture: the four characters at the right, under the great bell.
TITLE = [(-.1, .25, .5, "glass", .95), (2.5, .35, -.45, "moth", .95), (.72, -.35, .2, "bell", 1.02), (1.72, -.3, -.2, "star", 1.02)]


def party(s):
    owner = s.who
    for x, y, turn, who, size in TITLE:
        s.who = who
        cm.hero(s, at=(x, y, 0), turn=turn, size=size)
    s.who = owner


ROOMS["title"] = ("star", "p", (k(cm.bell, at=(1.2, 1.5, 2.1), r=1.15, h=1.75), k(cm.rays, at=(1.2, 2.0, 2.9), n=34, length=3.2, inner=1.7, mat="gold_glow"), k(party), k(cm.sparks, at=(1.2, .6, 1.4), n=34, spread=3.0)))


def framing(portrait, lens=19):
    """The card stage, with a lens that suits a wide strip or a tall portrait."""
    def build(s):
        cm.set_stage(s)
        camera = bpy.context.scene.camera
        camera.data.lens = 88 if portrait else lens
        for name in ("Wall", "Floor"):
            bpy.data.objects[name].scale.x *= 1.8
        camera.data.shift_y = 0 if portrait or lens == 19 else .1
        if portrait:
            camera.location = (0, -5.0, 2.6)
            camera.rotation_euler = (1.5, 0, 0)
    return build


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(args[0], exist_ok=True)
    cl.CARDS.update(ROOMS)
    for name in (args[1:] or list(ROOMS)):
        cl.WIDTH, cl.HEIGHT = (360, 440) if name.startswith("portrait") else (1920, 1200) if name == "title" else (1400, 350)
        cl.set_stage = framing(name.startswith("portrait"), 24 if name == "title" else 19)
        try:
            cl.render(name, args[0])
        except Exception as error:
            print("ROOM FAILED", name, repr(error))


if __name__ == "__main__":
    main()
