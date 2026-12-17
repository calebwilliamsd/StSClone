"""Render the picture for every campaign card.

Usage:
  blender -b --factory-startup -P art/blender/card_library.py -- <output dir> [card id ...]

Each card names a few motifs from card_motifs.py with their settings. The
character chooses the palette and the card type chooses the light, so cards
read as one set while each picture stays its own. Output is <card id>.jpg.
The fifteen cards drawn by card_art.py are not listed here. The four sets at the
end draw the cards of the Bell, Crucible, Orrery and Chrysalis rebuild.
"""
import os
import sys

sys.path.append(os.path.dirname(__file__))
import bpy  # noqa: E402

import lib  # noqa: E402
import card_art  # noqa: E402
from card_motifs import *  # noqa: E402,F401,F403
from card_motifs import Scene, set_stage  # noqa: E402

WIDTH, HEIGHT = 640, 454


def k(motif, **settings):
    return motif, settings


def b(kind, *parts): return "bell", kind, parts
def g(kind, *parts): return "glass", kind, parts
def t(kind, *parts): return "moth", kind, parts
def r(kind, *parts): return "star", kind, parts
def n(kind, *parts): return "neutral", kind, parts
def c(kind, *parts): return "curse", kind, parts


BELLKEEPER = {
    "steadyRinging": b("p", k(bell, waves=True), k(rays, n=10)),
    "rustFlake": c("s", k(burst, mat="copper", n=9, size=.3), k(smoke, color="#5a3a2c", n=8)),
    "dross": c("s", k(coals, glow=.12, spread=1.1), k(smoke, n=12)),
    "cathedralSweep": b("a", wall, k(slash, size=1.6, angle=.1, at=(.2, -.6, 1.1)), k(hammer, head=(.9, -.5, 1.3), d=(-1, 0, -.2), big=1.2)),
    "tollTwice": b("a", k(bells, n=2, swing=.5), sparks),
    "bitterOil": b("s", flask, k(spores, n=30), k(smoke, color="#44583a", n=6)),
    "redSparks": b("s", anvil, k(ingot, mat="red_glow"), k(sparks, at=(0, -.2, 1.3), n=46, spread=1.4, mat="red_glow")),
    "wedgeStrike": b("a", k(wall, gap=False), k(chisel, tip=(.3, -.1, 1.1)), sparks),
    "backwash": b("p", k(shield, mat="copper", size=1.05), k(burst, mat="copper", n=10, spread=1.6)),
    "moltenGasket": b("s", k(rings, n=1, first=.8, mat="ember"), k(gears, n=1, at=(-.5, .4, 1.2)), k(sparks, mat="ember")),
    "castoffMantle": b("s", k(mantle, sway=.18), k(motes, n=14)),
    "sootFilter": b("s", k(lantern, mat="soft", size=1.1), k(smoke, color="#3a363e", n=18, spread=1.3)),
    "rivercoat": b("p", k(hero, size=1.05), k(burst, mat="copper", n=14, spread=1.7), k(rings, n=3, first=1.0, at=(0, .8, 1.3))),
    "bankTheEmbers": b("s", k(coals, n=40, glow=.6), k(motes, mat="ember", n=20)),
    "verdigrisPoultice": b("s", crucible),
    "quietTheRoom": b("s", pack, k(burst, mat="copper", n=8, at=(0, -.4, 1.0), spread=1.4)),
    "breachPlate": b("s", k(shield, mat="steel", turn=.35), k(burst, mat="iron", n=10, at=(.6, -.4, 1.2))),
    "bellowsRam": b("a", furnace, k(hammer, head=(.2, -.7, 1.2), d=(-1, 0, -.1), big=1.4)),
    "ashLedger": b("s", k(book, mat="leather"), k(smoke, color="#6a6468", n=8, at=(0, .4, 1.9))),
    "temperedBearing": b("p", k(rings, n=2, first=.75, step=.3, mat="brass"), k(gears, n=1, at=(-.5, .2, 1.2)), rays),
    "cinderMaul": b("a", k(hammer, head=(.1, -.2, 1.3), big=1.6, mat="coal"), k(flames, at=(.1, 0, 1.2), height=.9), k(sparks, mat="ember")),
    "spareCasting": b("s", k(bells, n=3, swing=.05), k(burst, mat="copper", n=5)),
    "shearPin": b("a", wrench, k(slash, angle=-.5), sparks),
    "patchedHull": b("s", planks, k(shield, mat="copper", size=.5, at=(.3, -.2, 1.2), boss=False)),
    "scrapHammer": b("a", k(hammer, mat="copper", big=1.3), k(burst, mat="iron", n=14, at=(.4, 0, 1))),
    "filingsHopper": b("p", k(gears, n=4), k(burst, mat="copper", n=16, at=(0, -.5, .7), size=.1)),
    "breakersRhythm": b("p", k(hero, at=(-.5, .2, 0), turn=.3), k(rings, n=4, at=(.7, .2, 1.3), first=.3)),
    "meltDown": b("s", k(crucible, pour=False), k(burst, mat="copper", n=7, at=(-.4, 0, 2.0), spread=.6), k(flames, at=(-.45, 0, .05), height=.8)),
    "deepToll": b("a", k(bell, r=1.2, h=1.9, at=(0, .5, .1), waves=True), k(rings, n=3, mat="red_glow", first=1.5)),
    "honedCopper": b("p", k(knife, mat="copper"), k(knife, mat="copper", angle=-.7), rays),
    "swungBell": b("a", k(bell, tilt=.6, at=(.1, 0, .5)), k(slash, size=1.5, angle=.8)),
    "bracedBeam": b("s", wall, k(planks, n=3)),
    "checkTheRopes": b("s", ropes, k(motes, n=10)),
    "windTheWorks": b("s", k(gears, n=3, key=True)),
    "longWatch": b("p", k(hero, at=(-.6, .2, 0), turn=.4), k(lantern, at=(.9, 0, .5), size=.9)),
    "fullPeal": b("a", k(bells, n=6, swing=.6), k(rings, n=4, mat="hot")),
    "greatBell": b("a", k(bell, r=1.35, h=2.1, at=(0, .6, 0)), k(hammer, head=(-.9, -.8, 1.2)), sparks),
    "clockworkHeart": b("p", heart, k(rays, n=12)),
    "hairlineTap": b("a", k(bell, crack=True), k(chisel, tip=(-.1, -.6, 1.2))),
    "splitTheSeam": b("a", k(bell, crack=True, r=1.1, h=1.8), k(slash, angle=1.2, size=1.0)),
    "shoreUp": b("s", k(wall, gap=False), k(planks, n=2)),
    "widenTheFault": b("s", wall, k(rays, at=(0, .2, 1.2), n=12, length=1.5, mat="hot", inner=.2)),
    "groundShock": b("a", k(hammer, head=(0, -.2, .6), d=(-.4, 0, 1), big=1.4), k(rings, n=4, at=(0, -.1, .2), tilt=0, mat="hot"), k(burst, mat="stone", n=14, at=(0, 0, .6), size=.22)),
    "rubbleWall": b("p", k(wall, gap=False), k(burst, mat="stone", n=12, at=(0, -.5, .4), size=.3)),
    "bringItDown": b("a", wall, k(burst, mat="stone", n=20, size=.28), k(slash, angle=1.4, size=1.4)),
    "endlessTremor": b("p", k(rings, n=7, at=(0, 0, .25), tilt=0, first=.3, step=.22), k(burst, mat="stone", n=12, at=(0, 0, 1.0), size=.2)),
    "changeRinger": b("a", k(hero, at=(-.5, .1, 0), turn=-.3), k(bell, at=(.9, .3, .9), r=.5, h=.85, tilt=.5)),
    "ropeSally": b("s", k(ropes, n=2), k(bell, at=(0, .7, 1.3), r=.55, h=.9)),
    "tenorStrike": b("a", k(bell, r=.95, h=1.7, waves=True), k(hammer, head=(-1.0, -.5, 1.1), big=.8)),
    "callChange": b("s", k(bells, n=4), k(gusts, n=3)),
    "roundOfBells": b("a", k(bells, n=5, swing=.5), k(slash, size=1.7, angle=.2, width=.08)),
    "plainHunt": b("s", k(bells, n=6, swing=.15), k(ropes, n=2)),
    "grandsire": b("a", k(bell, r=1.0, h=1.7, mat="gold"), k(rays, n=20), k(rings, n=2, mat="hot", first=1.3)),
    "quarterPeal": b("s", k(clock, r=.8, at=(0, .7, 1.1)), k(bells, n=4, swing=.3)),
    "mutedClapper": b("s", k(mantle, mat="red", sway=.1, at=(0, .3, -.2)), k(motes, n=12)),
    "openingRound": b("a", k(bells, n=3, swing=.6), k(sparks, at=(0, 0, 1.5))),
    "swarfShield": b("s", k(shield, mat="copper"), k(burst, mat="copper", n=24, size=.09, spread=1.5)),
    "shatterToll": b("a", k(bell, crack=True, waves=True), k(burst, mat="bronze", n=14)),
    "rewindTheFrame": b("s", k(clock, hour=-.8), k(gears, n=2, at=(0, .5, 1.1))),
    "foundersBell": b("a", k(crucible, pour=False), k(bell, at=(.8, .2, .2), mat="gold", r=.8, h=1.3), k(sparks, mat="ember")),
    "lastChange": b("s", k(bell, r=1.0, h=1.6, crack=True, at=(0, .4, .3)), k(candle, at=(-1.2, -.3, 0), h=.7), k(candle, at=(1.2, -.3, 0), h=.9)),
}

NEUTRAL = {
    "siltKnot": c("s", k(ropes, n=3), k(smoke, color="#4a4438", n=14, at=(0, -.1, .6), spread=1.2)),
    "neutralWaypostLantern": n("s", k(lantern, size=1.1, at=(0, 0, .5))),
    "neutralTrailRations": n("s", pack, k(flask, at=(1.1, -.3, 0), mat="amber")),
    "neutralRidgeLine": n("a", road, k(slash, size=1.7, angle=.15, width=.1)),
    "neutralBulwarkLash": n("a", k(shield, mat="steel", at=(-.3, 0, 1.2)), k(slash, at=(.4, -.6, 1.2))),
    "neutralTravelingForge": n("s", anvil, ingot, k(sparks, mat="ember")),
    "neutralSignalFire": n("a", campfire, k(smoke, at=(0, .6, 2.3), color="#5a4640")),
    "neutralAnchorPin": n("a", anchor),
    "neutralCouriersFold": n("s", k(tiles, n=3), seal),
    "neutralPassageWedge": n("s", k(planks, n=5), k(chisel, tip=(.2, -.2, .9))),
    "neutralCrossingToll": n("a", k(star, mat="gold", points=16, inner=.92, r=.7), slash),
    "neutralCoalMark": n("a", k(mark, mat="ember"), k(coals, spread=1.2)),
    "neutralCampBeacon": n("p", campfire, k(rays, n=12, at=(0, .8, 1.0), mat="gold_glow")),
    "neutralCloudbrace": n("s", k(smoke, color="#b8c4c8", n=26, spread=1.4, size=.4), k(shield, mat="silver", size=.7, at=(0, -.6, 1.2))),
    "neutralSplinterArc": n("a", k(burst, mat="wood", n=18), k(slash, size=1.5)),
    "neutralFuseCoil": n("s", spool, k(sparks, at=(1.2, -.6, .9), n=18, spread=.5)),
    "neutralForkedGust": n("a", gusts, k(slash, size=1.1)),
    "neutralStormmark": n("s", k(bolts, n=2), k(mark, mat="blue_glow")),
    "neutralSparksplitter": n("a", k(knife, angle=0, at=(0, -.3, .8)), bolts, sparks),
    "neutralInkknife": n("a", k(tiles, n=5), k(knife, mat="steel", angle=.9, at=(-.4, -.7, 1.0))),
    "neutralBriarScreen": n("s", k(thorns, n=7)),
    "neutralHookline": n("s", hook, k(motes, n=10)),
    "neutralRepriseStrike": n("a", slash, k(slash, size=1.0, angle=-.6, at=(0, -.7, 1.2), mat="glow"), k(knife, angle=.4)),
    "neutralShelterRoll": n("s", k(pack, at=(-.5, 0, 0)), k(mantle, mat="green", at=(.8, .4, 0))),
    "neutralNightwatchStandard": n("p", banner, k(motes, n=12)),
    "neutralLastLight": n("a", k(candle, h=.5, at=(0, -.2, .3)), k(slash, size=1.5, width=.1, mat="gold_glow")),
    "neutralPackframe": n("s", pack),
    "neutralWaystone": n("p", waystone, k(rays, at=(0, .9, 1.3))),
    "neutralFallowWard": n("s", k(mushrooms, mat="green", n=8), k(shield, mat="wood", size=.7, at=(0, -.6, 1.3))),
    "neutralRivetBurst": n("a", shield, k(burst, mat="brass", n=22, size=.1, spread=1.7), sparks),
    "neutralPilgrimsFlask": n("s", k(flask, mat="amber"), k(motes, n=12)),
}

GLASSWRIGHT = {
    "glassShard": g("a", k(burst, n=3, size=.5, spread=.5), k(burst, n=8)),
    "glassScore": g("a", pane, k(slash, angle=.8, size=1.1, width=.06), k(chisel, tip=(.4, -.5, 1.5))),
    "glassApron": g("s", k(mantle, mat="leather", sway=.06), k(motes, n=14, mat="ember")),
    "glassKilnTap": g("a", furnace, k(hammer, head=(-.3, -.8, 1.0), big=.8)),
    "glassBafflePlate": g("s", k(shield, mat="steel", trim="copper"), k(flames, at=(0, .7, .2), height=1.6, spread=1.2)),
    "glassStokeSleeve": g("s", mitts, k(coals, at=(0, .2, .1))),
    "glassFurnaceJet": g("a", furnace, k(comet, head=(.9, -1.2, 1.0), d=(-1, 1.4, .1), r=.3, mat="ember")),
    "glassBrightSeam": g("s", k(pane, lead=True), k(rays, at=(0, -.2, 1.2), n=10, length=1.2, inner=.1, mat="spark")),
    "glassQuenchSeal": g("s", basin, k(shield, mat="glass", size=.6, at=(0, -.9, 1.1))),
    "glassColdSpare": g("s", k(pane, n=3), k(motes, mat="blue_glow")),
    "glassAnneal": g("p", k(coals, glow=.8, n=40), k(droplet, at=(0, -.1, 1.2), r=.4), rays),
    "glassPolish": g("s", k(lens, beam=False), k(mantle, mat="silk", at=(1.2, .6, -.4))),
    "glassRefractory": g("p", k(wall, kind="brick"), k(flames, at=(0, .5, .9), height=1.0, spread=.3)),
    "glassKilnFan": g("a", k(flames, n=14, spread=1.5, height=1.3), k(slash, size=1.5, angle=.2, mat="ember")),
    "glassSlagbloom": g("a", k(flower, mat="ember", petals=8), k(coals, n=20), k(sparks, mat="ember")),
    "glassQuickGlaze": g("p", k(pane, n=4, size=(1.4, 1.6)), rays),
    "glassThermalBond": g("s", k(droplet, at=(-.45, 0, 1.2), r=.45), k(droplet, at=(.45, 0, 1.2), r=.45, mat="rose"), k(rings, n=2, at=(0, -.2, 1.2))),
    "glassTemperedRim": g("a", goblet, k(slash, at=(0, -.6, 1.8), size=.9, angle=.1)),
    "glassDeadlight": g("a", k(lens, r=.9), k(burst, n=8, at=(.9, -.4, 1.2))),
    "glassUndercut": g("s", k(pane, at=(0, .2, 1.4)), k(chisel, tip=(.1, -.2, .6)), k(burst, n=6, at=(.3, -.4, .5), spread=.7)),
    "glassFilament": g("a", k(needle, mat="glass"), k(needle, a=(-1.4, -.2, 1.6), b=(1.4, -.4, .8), mat="amber")),
    "glassAfterglow": g("s", k(punty, r=.6), k(rays, at=(.3, .8, 1.25))),
    "glassUmbrella": g("s", umbrella),
    "glassRivetLens": g("a", k(lens, mat="amber"), k(burst, mat="brass", n=12, size=.09)),
    "glassSetMold": g("p", crucible, k(droplet, mat="glass", at=(-1.3, -.3, .6), r=.3)),
    "glassFlueDraft": g("s", k(gusts, n=6, mat="ember"), k(smoke, n=8)),
    "glassCinderEtch": g("a", k(pane, mat="amber"), k(mark, mat="ember"), k(sparks, mat="ember")),
    "glassBasin": g("s", basin),
    "glassPrismEdge": g("a", prism, k(slash, size=1.5, width=.07, mat="spark")),
    "glassThroughdraft": g("s", furnace, k(gusts, n=4)),
    "glassSunFurnace": g("p", k(sun, at=(0, .8, 1.25), r=.6), k(burst, n=10, mat="amber", spread=1.6)),
    "glassHeatSink": g("s", k(gears, n=1, at=(-.5, .5, 1.4)), basin),
    "glassWaterline": g("s", k(flask, mat="glass"), k(flames, height=.6, spread=.6, at=(0, -.2, 0))),
    "glassKilnReserve": g("p", furnace, k(coals, at=(0, -.7, .05), n=16)),
    "glassRunningBead": g("a", k(droplet, r=.28, at=(.8, -.3, 1.1)), k(droplet, r=.22, at=(0, -.2, 1.5), mat="rose"), k(droplet, r=.16, at=(-.7, 0, 1.8), mat="glass"), k(slash, width=.05, size=1.5)),
    "glassBellowsPin": g("s", k(hero, at=(-.5, .1, 0), turn=.3), k(coals, at=(.9, -.2, .1), spread=.5, n=16)),
    "glassPrismQuake": g("a", prism, k(burst, n=14, spread=1.6), k(rings, n=3, at=(0, 0, .2), tilt=0)),
    "glassColdChisel": g("a", k(chisel, mat="glass"), k(burst, n=10, at=(.4, -.1, .9), spread=.8), k(motes, mat="blue_glow")),
    "glassColdStart": g("s", k(coals, glow=0, n=30), k(motes, mat="blue_glow", n=30)),
    "glassRadiantShard": g("a", k(punty, r=.65, at=(.4, -.3, 1.25)), k(sparks, mat="ember")),
    "glassCoolingRack": g("p", k(tiles, n=5, mat="glass"), k(gusts, n=3), k(slab, size=(3, .5, .12), mat="iron", at=(0, 0, .4), turn=0)),
    "glassRekindle": g("s", campfire, k(motes, mat="ember", n=30)),
    "glassFrostedScreen": g("s", k(pane, lead=True, size=(2.2, 1.8)), k(motes, mat="silk", n=50)),
    "glassFlashover": g("a", k(flames, at=(0, .7, .1), n=26, spread=1.9, height=2.2), k(hero, at=(0, -.2, 0), size=.8)),
    "glassSparkShower": g("p", k(sparks, at=(0, -.2, 2.0), n=90, spread=2.0), k(punty, r=.35, at=(0, 0, 1.9))),
    "glassEmberFlick": g("a", k(comet, mat="ember", r=.16, n=8), k(sparks, mat="ember", at=(.7, -.2, 1))),
    "glassCracklingEdge": g("a", k(knife, mat="amber", angle=.6), k(bolts, n=1, mat="ember"), k(sparks, mat="ember")),
    "glassKilnMitts": g("s", mitts, k(flames, at=(0, .6, .1), height=1.1, spread=1.1)),
    "glassSootVeil": g("s", k(smoke, color="#2c2830", n=26, spread=1.4, size=.4), k(motes, mat="ember", n=20)),
    "glassSlowChar": g("s", k(coals, glow=.3), k(candle, h=1.0, at=(0, -.1, .2), lit=False)),
    "glassDrawFlame": g("a", k(flames, n=12, spread=.3, height=2.0), k(slash, mat="ember", size=1.4)),
    "glassEverlit": g("p", furnace, k(candle, at=(-1.5, -.6, 0), h=.8), k(candle, at=(1.5, -.6, 0), h=.8)),
    "glassBlowback": g("a", k(burst, n=26, spread=1.8, size=.2), k(rays, n=20, mat="hot", at=(0, .2, 1.2), inner=.2)),
    "glassLeadEdge": g("a", k(knife, mat="iron", angle=-.6), k(pane, lead=True, at=(.2, .5, 1.2))),
    "glassThickPane": g("s", slab),
    "glassShatter": g("a", k(pane, crack=True), k(burst, n=16, at=(0, -.5, 1.2))),
    "glassDoublePane": g("s", k(pane, n=2)),
    "glassClearView": g("s", k(pane, size=(2.0, 1.7), turn=0), k(sun, at=(0, 1.2, 1.2), r=.35)),
    "glassLeadLine": g("p", k(pane, lead=True, mat="indigo"), rays),
    "glassGreatPane": g("s", k(pane, lead=True, size=(2.7, 2.1), mat="amber"), k(hero, at=(-1.0, -.9, 0), size=.6)),
    "glassRoseWindow": g("p", rose),
    "glassMoltenLip": g("a", k(goblet, mat="amber"), k(droplet, r=.15, at=(.5, -.2, 1.6)), k(sparks, mat="ember")),
    "glassGatheringRod": g("s", k(punty, r=.4)),
    "glassHotPunty": g("a", k(punty, r=.45, at=(.8, -.6, 1.4)), k(slash, mat="ember", size=1.5, width=.09)),
    "glassBankedCoals": g("s", k(coals, n=44, glow=.5, spread=1.1)),
    "glassOverflow": g("a", crucible, k(flames, at=(.8, -.3, .2), n=6, height=.7), k(burst, mat="ember", n=8, at=(.8, -.3, .6), spread=.8, size=.08)),
    "glassCrucibleWall": g("s", k(wall, kind="brick", gap=False), k(crucible, pour=False)),
    "glassCrownGlass": g("a", k(rings, n=6, first=.2, step=.16, mat="amber"), k(slash, size=1.5), k(punty, r=.2, at=(0, -.1, 1.2))),
    "glassFullGather": g("s", k(punty, r=.8, at=(.3, 0, 1.25)), k(rays, at=(.3, 1.0, 1.25), n=16)),
    "glassBulwarkLens": g("s", k(shield, mat="glass", trim="steel")),
    "glassHotSlab": g("a", anvil, ingot, k(hammer, head=(-.3, -.2, 1.9), big=.9, d=(-1, 0, .2))),
    "glassMarver": g("s", k(slab, size=(2.8, 1.2, .2), mat="steel", at=(0, 0, .6), turn=0), k(punty, r=.38, at=(.2, -.1, 1.05))),
    "glassStressCrack": g("a", k(pane, crack=True, size=(2.4, 1.9)), k(sparks, at=(.1, -.2, 1.2), n=14)),
    "glassAnnealingOven": g("s", furnace, k(droplet, mat="glass", at=(0, -.4, .8), r=.25)),
    "glassLehr": g("a", furnace, k(knife, mat="amber", angle=1.2, at=(-.8, -.8, 1.0))),
    "glassToughenedPane": g("s", k(pane, n=3, size=(1.8, 1.8)), k(shield, mat="silver", size=.55, at=(0, -.5, 1.2))),
}

MOTHBINDER = {
    "mothNick": t("a", k(knife, mat="silver", angle=.5, length=1.2), k(slash, size=1.1)),
    "mothGuard": t("s", k(moth, fold=.8, size=1.1)),
    "mothStitch": t("a", stitches, needle),
    "mothScreen": t("s", silk),
    "mothPinwheel": t("a", k(star, points=8, mat="violet", inner=.35, r=1.1), k(rings, n=2, first=1.1, mat="hot"), k(small_moths, n=4)),
    "mothMote": t("s", k(spores, n=90), k(moth, size=.5)),
    "mothSeamRipper": t("a", stitches, scissors),
    "mothCutLacing": t("s", web, k(scissors, angle=.2)),
    "mothSlipstitch": t("s", k(stitches, n=9, mat="silk"), k(spool, at=(1.1, -.5, .6))),
    "mothTack": t("a", k(needle, a=(-.3, -.6, 2.2), b=(.2, -.1, .8)), k(stitches, n=4)),
    "mothCrossweave": t("s", k(web, r=1.5), k(silk, n=1, mat="green")),
    "mothAwl": t("a", k(chisel, tip=(.5, -.4, .9), handle="red"), k(slash, width=.05)),
    "mothDarningLunge": t("a", k(hero, at=(-.4, .2, 0), turn=-.5, lean=.25), k(needle, a=(-.2, -.6, 1.0), b=(1.7, -.7, 1.5))),
    "mothGossamerGuard": t("s", web, k(shield, mat="silk", size=.7)),
    "mothLongStitch": t("a", k(needle, a=(-1.8, -.5, 1.0), b=(1.6, -.4, 1.3)), k(stitches, n=11)),
    "mothLooseThread": t("a", spool, k(slash, size=1.2)),
    "mothGatheredSilk": t("s", k(mantle, mat="silk", sway=.2), k(motes, n=16)),
    "mothNest": t("s", web, k(cocoon, size=.6, at=(-.4, -.2, 1.1)), k(cocoon, size=.5, at=(.4, -.2, 1.3))),
    "mothRavel": t("s", k(spool, at=(-.8, 0, .9)), k(cocoon, at=(.8, 0, 1.2), size=.7)),
    "mothFanlash": t("a", k(tiles, n=9, mat="violet"), k(slash, size=1.6, angle=1.5)),
    "mothSilkenRhythm": t("p", k(gusts, n=7), k(moth, size=.7)),
    "mothWeaversCount": t("p", loom),
    "mothHammerKnot": t("a", k(hammer, big=1.2, mat="bone"), k(web, at=(.5, .2, 1.1), r=1.0), sparks),
    "mothTension": t("p", k(web, r=1.7, mat="glow"), k(needle, thread=False)),
    "mothUnspool": t("s", k(spool, at=(-.7, 0, .9)), k(spool, at=(.7, .2, 1.1)), k(gusts, n=3)),
    "mothDarkVeil": t("s", k(mantle, mat="ink", sway=.16), k(small_moths, n=4)),
    "mothDustfall": t("s", k(spores, n=110, at=(0, 0, 1.6)), k(small_moths, n=3)),
    "mothBriarPiercer": t("a", thorns, needle),
    "mothDuskCut": t("a", k(moon, r=.7, at=(.4, 1.2, 1.5)), k(slash, size=1.5), k(knife, mat="silver", angle=.9)),
    "mothMuffledStep": t("s", k(hero, at=(.2, .2, 0), turn=.6), k(smoke, at=(0, -.2, .3), n=18, color="#8a8478", spread=1.3, size=.25)),
    "mothPowderedNeedle": t("a", needle, k(spores, n=50, at=(1.0, -.2, 1.7), spread=.8)),
    "mothDustShawl": t("s", k(mantle, mat="green"), spores),
    "mothRisingCloud": t("a", k(smoke, color="#a8a080", n=24, spread=1.2, size=.35, at=(0, .3, 1.0)), k(small_moths, n=9)),
    "mothBlightBarb": t("a", k(thorns, n=3), k(knife, mat="verdant", angle=.6), k(spores, n=24)),
    "mothSporeQuilt": t("s", k(silk, n=2, mat="green"), k(mushrooms, n=4)),
    "mothPuffball": t("s", puffball, k(spores, n=90, at=(0, 0, 1.8), spread=1.1)),
    "mothPollen": t("a", k(flower, mat="violet"), k(needle, a=(-1.5, -.7, 1.9), b=(.2, -.5, 1.2)), k(spores, n=30, mat="gold_glow")),
    "mothSporefall": t("s", mushrooms, k(spores, n=90, at=(0, 0, 1.7))),
    "mothSporeRelay": t("s", k(mushrooms, n=9), k(rings, n=3, at=(0, 0, .2), tilt=0)),
    "mothHatching": t("a", k(cocoon, split=True), k(small_moths, n=5), rays),
    "mothThickDust": t("s", k(smoke, color="#8f8a6a", n=34, spread=1.6, size=.42), k(moth, size=.45, at=(0, -.7, 1.3))),
    "mothWingbeat": t("s", k(moth, size=1.2), k(gusts, n=4)),
    "mothSmotheringDust": t("s", k(smoke, color="#565a44", n=34, spread=1.6, size=.42), k(spores, n=50, at=(0, -.6, 1.2))),
    "mothRotLure": t("s", k(lantern, mat="teal_glow"), k(small_moths, n=7)),
    "mothMildewShroud": t("s", k(mantle, mat="green", sway=.2), k(mushrooms, n=4)),
    "mothCreepingRot": t("a", k(thorns, n=4), k(mushrooms, n=8, mat="violet"), k(spores, n=30)),
    "mothHungryBrood": t("p", k(mushrooms, n=10, mat="green"), rays, k(spores, n=40)),
    "mothEclipseWings": t("s", k(moon, eclipse=True), k(moth, at=(0, -.2, 1.3), mat="ink")),
    "mothDrainLamp": t("a", k(lantern, mat="red_glow"), k(moth, size=.6, at=(.8, -.5, 1.3)), k(gusts, n=2, mat="red_glow")),
    "mothGreatFlight": t("a", k(small_moths, n=16), k(moth, size=.9)),
    "mothGlitteringDust": t("p", k(moth, size=1.1, mat="silk"), k(sparks, n=70, spread=1.9)),
    "mothBloomburst": t("a", k(flower, mat="green", petals=10), k(burst, mat="verdant", n=16, spread=1.6), k(spores, n=40)),
    "mothDeepRot": t("s", k(mushrooms, n=12, mat="ink"), k(smoke, n=12, color="#3c4a30")),
    "mothSnapThread": t("a", k(web, r=1.5), k(slash, size=1.4), k(sparks, n=14)),
    "mothSoftLanding": t("s", k(silk, n=2), k(moth, size=.6, at=(0, -.6, 1.5))),
    "mothFlicker": t("s", k(candle, h=.8), k(small_moths, n=5)),
    "mothPupalShell": t("s", k(cocoon, size=1.15, mat="leather", glow=False)),
    "mothGauzeJab": t("a", k(hero, at=(-.6, .2, 0), turn=-.4), k(slash, at=(.7, -.6, 1.3), size=.9), k(gusts, n=2)),
    "mothFoilWings": t("s", k(moth, mat="silver", size=1.15)),
    "mothBalm": t("s", flask, k(small_moths, n=3)),
    "mothMolting": t("s", k(cocoon, split=True, size=1.1, mat="bone")),
    "mothLastCocoon": t("s", k(cocoon, size=1.2, mat="soft"), k(motes, n=40)),
    "mothWideLoom": t("p", loom, k(cocoon, size=.5, at=(.9, -.5, 1.2))),
    "mothImago": t("a", k(moth, size=1.35, mat="red"), k(rays, n=22, mat="hot")),
    "mothFinalMolt": t("s", k(cocoon, split=True, at=(0, .4, 1.1)), k(moth, size=.9, mat="silk", at=(0, -.3, 1.7))),
    "mothNightDust": t("s", k(moon, r=.55, at=(-.7, 1.2, 1.8)), k(spores, n=90, mat="silk")),
    "mothAshVeil": t("s", k(silk, n=3, mat="ink"), k(motes, mat="silk", n=40)),
    "mothLampSnuffer": t("a", k(candle, lit=False, h=.9, at=(.3, 0, .1)), k(slash, at=(.2, -.5, 1.4), size=1.0)),
    "mothWidowcut": t("a", k(scissors, angle=0), k(web, r=1.6), k(slash, size=1.5, width=.07)),
    "mothSwarm": t("s", k(small_moths, n=18)),
    "mothSealedHem": t("s", k(silk, n=1, mat="paper"), needle, k(stitches, n=5)),
    "mothDrift": t("s", k(small_moths, n=8), k(gusts, n=4), k(cocoon, size=.6, at=(1.1, 0, 1.4))),
    "mothWitherLash": t("a", k(thorns, n=3), k(slash, size=1.6), k(spores, n=30)),
    "mothDustCloak": t("p", k(hero, size=1.05), k(spores, n=90)),
    "mothNursery": t("p", k(cocoon, size=.6, at=(-1, .1, 1.3)), k(cocoon, size=.75, at=(0, -.1, 1.1)), k(cocoon, size=.6, at=(1, .1, 1.4))),
    "mothLantern": t("p", loom, k(clock, r=.5, at=(0, -.3, 1.5))),
}

STARREADER = {
    "starStrike": r("a", sky, k(knife, mat="silver", angle=.6), k(slash, size=1.4)),
    "starWard": r("s", sky, k(shield, mat="night", trim="silver")),
    "starRise": r("a", k(needle, a=(0, -.3, .3), b=(0, -.3, 2.5), thread=False, mat="gold"), k(sun, half=True)),
    "starShelter": r("s", sky, k(star, r=.9), k(rings, n=2, first=1.1)),
    "starBreak": r("a", sky, k(rings, n=2, first=.8, mat="gold_glow"), k(slash, angle=1.0), k(burst, mat="gold", n=8)),
    "starRing": r("a", sky, k(rings, n=5, at=(0, 0, 1.1), tilt=.5, first=.5), k(comet, head=(0, 0, 1.0), d=(0, .2, 1))),
    "starAster": r("s", clock, k(gears, n=2, at=(0, .7, 1.2)), k(rings, n=2, first=1.2)),
    "starShatter": r("s", k(sun, half=True), k(burst, mat="indigo", n=16, at=(0, -.4, 1.3))),
    "starMatch": r("s", sky, k(star, at=(-.75, 0, 1.25), r=.6), k(star, at=(.75, 0, 1.25), r=.6, mat="silver"), k(pane, size=(.15, 2), turn=1.2)),
    "starTideClock": r("s", k(clock, at=(0, .6, 1.5)), k(basin, steam=False)),
    "starBlue": r("s", sky, k(hourglass, mat="blue_glow")),
    "starLevee": r("s", sky, k(wall, gap=False), k(motes, mat="spark", n=20)),
    "starLattice": r("p", sky, k(moon, r=.7), k(web, at=(0, -.2, 1.3), mat="silver")),
    "starDew": r("p", book, k(motes, mat="ember", n=30), k(flames, at=(0, .3, .9), n=5, height=.7, spread=.4)),
    "starWash": r("a", sky, k(moon, r=.9, at=(.3, 1.0, 1.5)), k(slash, size=1.5, mat="blue_glow", angle=.3)),
    "starSplit": r("a", k(chart, burn=True), k(slash, angle=-.4)),
    "starNorthPin": r("a", chart, k(needle, a=(-.9, -.8, 2.2), b=(.1, -.1, 1.3), thread=False, mat="gold")),
    "starEclipse": r("a", k(chart, burn=True, r=1.2), k(burst, mat="ember", n=10, size=.08)),
    "starCrownward": r("s", sky, k(star, points=7, at=(0, 0, 1.9), r=.5), k(shield, mat="night", size=.8, at=(0, 0, .9))),
    "starVesper": r("a", k(gears, n=4), slash),
    "starHour": r("s", hourglass, sky),
    "starMeridian": r("p", k(orrery, n=5), k(gears, n=2, at=(0, 1.2, 1.2)), sky),
    "starSignal": r("a", k(gears, n=1, at=(-.5, 0, 1.2)), k(star, r=.45, at=(0, -.3, 1.2)), slash),
    "starCounterglow": r("s", sky, k(sun, at=(-.8, 1.0, 1.3), r=.3), k(shield, mat="silver", size=.8, at=(.4, -.1, 1.2))),
    "starSurveyor": r("a", sextant, slash),
    "starDuskScreen": r("s", key, k(gears, n=2, at=(0, .7, 1.2))),
    "starRechart": r("s", k(chart, links=10), k(gusts, n=2)),
    "starBorrowedNoon": r("s", k(sun, r=.5, at=(0, .6, 1.3)), cup),
    "starFallingArc": r("a", sky, k(comet, head=(.9, -.2, .7)), k(comet, head=(-.2, 0, 1.0), r=.15), k(comet, head=(1.5, .4, 1.4), r=.12)),
    "starOvertake": r("a", k(sun, half=True), k(hero, at=(0, -.3, 0), size=.85, turn=-.4), k(slash, size=1.6, width=.07)),
    "starVigilMantle": r("s", sky, k(mantle, mat="night"), k(motes, mat="spark", n=16)),
    "starParallaxEdge": r("a", sky, k(knife, mat="silver", angle=.5, at=(-.3, -.4, 1)), k(knife, mat="indigo", angle=.5, at=(.3, .1, 1.1))),
    "starPaleWick": r("s", sky, k(candle, h=1.2, at=(0, 0, .2))),
    "starFarSeal": r("s", k(candle, h=.5, at=(-1.1, 0, .4)), k(spool, at=(.5, 0, .9)), sky),
    "starEclipticSweep": r("a", k(chart, burn=True), k(slash, mat="ember", size=1.7, angle=.1)),
    "starAstralVigil": r("p", sky, hero, k(star, points=8, r=1.4, at=(0, 1.2, 1.4), mat="soft", inner=.3)),
    "starPlumbLine": r("a", sky, plumb, k(rings, n=3, at=(0, 0, .4), tilt=0)),
    "starLongComet": r("a", sky, k(comet, n=24, r=.3)),
    "starNightLedger": r("s", book, sky),
    "starTwinDawn": r("s", k(sun, at=(-.8, 1.2, 1.1), r=.36), k(sun, at=(.8, 1.0, 1.4), r=.36)),
    "starBrokenSeal": r("p", k(seal, broken=True), k(rays, at=(0, .3, 1.2))),
    "starOpenSky": r("s", sky, gates, k(sun, r=.4, at=(0, 1.4, 1.3))),
    "starConstellation": r("a", sky, k(chart, links=14, r=1.25), k(rays, n=24, mat="hot")),
    "starSecondDawn": r("p", k(sun, half=True, r=.75), sky),
    "starMorningEdge": r("a", k(sun, half=True), k(knife, mat="gold", angle=1.1, at=(-.6, -.8, 1.2))),
    "starKeptPromise": r("s", sky, k(rings, n=1, at=(-.3, 0, 1.2), first=.55, mat="gold_glow"), k(rings, n=1, at=(.3, -.1, 1.2), first=.55, mat="blue_glow")),
    "starHush": r("s", k(smoke, color="#4c4860", n=20, spread=1.2), k(shield, mat="coal", size=.85, at=(0, -.5, 1.2)), k(motes, mat="ember", n=16)),
    "starReckoning": r("a", sky, k(orrery, n=3), k(slash, size=1.6, at=(.2, -.7, 1.2)), k(slash, size=1.1, angle=-.5, mat="gold_glow")),
    "starDawnkeeper": r("p", k(sun, half=True), k(lantern, at=(0, -.5, .9), size=.8)),
    "starAnsweredCall": r("s", sky, seal, k(star, at=(0, -.5, 2.0), r=.3)),
    "starConjunction": r("p", campfire, k(star, at=(0, .2, 2.0), r=.4, mat="gold_glow"), sky),
    "starFateKept": r("s", k(orrery, n=3), k(rings, n=2, first=1.2, mat="gold_glow")),
    "starFarArrow": r("a", sky, arrow, k(star, r=.3, at=(1.4, .8, 2.1), mat="spark")),
    "starDeepWard": r("s", sky, k(shield, mat="indigo", trim="gold", size=1.1), k(rings, n=3, first=1.1)),
    "starHasten": r("s", k(sun, half=True, r=.5), k(gusts, n=4)),
    "starNightMap": r("s", k(chart, links=12, r=1.2), k(candle, at=(1.5, -.6, 0), h=.6)),
    "starDistantStorm": r("a", k(smoke, color="#3c4468", n=24, spread=1.6, at=(0, .8, 2.0), size=.45), bolts),
    "starLongNight": r("p", sky, k(moon, r=.6, at=(.5, 1.4, 1.9)), k(candle, at=(-.6, -.6, .2), h=.7)),
    "starGreatYear": r("a", sky, k(orrery, n=5), k(slash, size=1.7, width=.08)),
    "starPolestar": r("p", sky, k(star, points=4, inner=.22, r=1.1, mat="spark"), k(rings, n=3, first=1.2)),
    "starSextant": r("a", sextant, sky),
    "starOrrery": r("s", orrery, sky),
    "starLantern": r("s", k(lantern, mat="blue_glow"), sky),
    "starTransit": r("a", k(sun, r=.8, at=(0, 1.0, 1.25)), k(droplet, mat="coal", r=.18, at=(-.2, .3, 1.35)), k(slash, width=.06, size=1.5)),
    "starStarwheel": r("a", sky, k(star, points=8, r=1.1, mat="silver", inner=.5), k(rings, n=2, first=.5, step=.6, mat="gold_glow"), k(slash, size=1.5, width=.08)),
    "starAzimuth": r("s", k(chart, links=4), k(needle, a=(-.9, -.3, .7), b=(.8, -.3, 1.9), thread=False, mat="red")),
    "starGrandCross": r("a", sky, k(star, points=4, inner=.16, r=1.3, mat="hot"), k(star, points=4, inner=.16, r=.8, turn=.785, at=(0, -.1, 1.25))),
    "starZenith": r("s", sky, k(star, at=(0, .4, 2.0), r=.5, mat="gold_glow", points=6), k(hero, at=(0, 0, 0), size=.72)),
    "starLowStar": r("a", k(sun, half=True, r=.1), k(star, r=.5, at=(0, -.6, 1.1), mat="gold_glow"), k(slash, width=.08)),
    "starHarborLamp": r("s", k(lantern, at=(0, 0, .8)), k(rings, n=4, at=(0, 0, .1), tilt=0, first=.9, step=.4, mat="blue_glow"), sky),
    "starSlowMeteor": r("a", sky, k(comet, head=(.5, 0, 1.0), r=.45, mat="ember", n=20), k(burst, mat="stone", n=10, at=(.5, -.4, 1.0), spread=.6)),
    "starLamplighter": r("s", k(hero, at=(-.6, .1, 0), turn=.3), k(lantern, at=(.9, 0, .9), size=.75), sky),
    "starNightTally": r("s", book, k(star, at=(-.5, -.5, 1.7), r=.2), k(star, at=(0, -.5, 1.95), r=.24), k(star, at=(.5, -.5, 1.7), r=.2), sky),
    "starDaybreakVolley": r("a", k(sun, half=True), arrow, k(arrow, a=(-1.6, 0, 1.1), b=(1.1, 0, 2.3)), k(arrow, a=(-1.4, -.5, .1), b=(1.5, -.5, 1.2))),
    "starSkyUnbound": r("s", sky, k(burst, mat="indigo", n=18, spread=1.7), k(star, points=8, mat="gold_glow", inner=.3), k(rays, n=26)),
}

# Bellkeeper cards built around the Bell.
BELLKEEPER_BELL = {
    "clapperStrike": b("a", k(bell, at=(.35, .4, .4), r=.8, h=1.3, tilt=-.3), k(hammer, head=(-.55, -.5, 1.0), d=(-1, -.1, -.3), big=.7, mat="bronze"), k(sparks, at=(-.2, -.4, 1.0), n=20)),
    "tollGuard": b("s", k(shield, mat="bronze", trim="brass", boss=False), k(bell, at=(0, -.5, .85), r=.3, h=.5, mat="brass"), k(motes, n=10, mat="teal_glow")),
    "hammerOn": b("a", k(bell, at=(.2, .7, 0), r=1.0, h=1.5, mat="copper"), k(hammer, head=(.1, -.4, 1.5), d=(-1, -.1, -.8), big=1.5, mat="steel"), k(sparks, at=(.2, -.3, 1.0), n=40, spread=1.5)),
    "ringOut": b("a", k(bell, at=(0, .5, .6), r=.7, h=1.1, mat="brass"), k(rings, n=5, at=(0, .3, 1.15), first=1.1, step=.25, mat="hot"), k(slash, angle=-.3, size=1.4, width=.1, mat="gold_glow")),
    "shatteredToll": b("a", k(bell, crack=True, tilt=-.5, at=(-.3, .3, .3), mat="iron"), k(burst, mat="iron", n=18, at=(.5, -.2, 1.1), spread=1.4, size=.2), k(slash, angle=1.0, at=(.3, -.7, 1.3), size=1.2, mat="red_glow")),
    "pealSweep": b("a", k(bells, n=4, swing=.7, mat="copper"), k(gusts, n=5, mat="hot")),
    "trebleCall": b("a", k(bell, at=(.5, .2, 1.4), r=.4, h=.65, tilt=.4, mat="silver"), k(rings, n=3, at=(.5, .1, 1.7), first=.3, step=.18, mat="blue_glow"), k(slash, at=(-.4, -.6, 1.0), size=1.0, angle=-.8, mat="glow", width=.08)),
    "hallowedWard": b("s", k(shield, mat="silver", trim="gold", size=1.15), k(rays, at=(0, .6, 1.3), n=18, length=2.0, mat="gold_glow", inner=.9), k(motes, n=16, mat="gold_glow")),
    "bellRope": b("s", k(ropes, n=3), k(shield, mat="wood", trim="leather", size=.6, at=(.6, -.6, .9), boss=False), k(motes, n=12)),
    "vigilWard": b("s", k(lantern, at=(-.8, 0, .5), size=.8, mat="blue_glow", case="brass"), k(shield, mat="steel", trim="silver", size=.75, at=(.55, -.3, 1.1), turn=-.2), k(sky, n=30)),
    "graceNote": b("s", k(bell, at=(0, .3, .5), r=.6, h=1.0, mat="silver"), k(star, at=(.9, -.3, 1.9), r=.3, mat="gold_glow", points=4), k(motes, n=20, mat="teal_glow")),
    "overtone": b("s", k(rings, n=6, first=.4, step=.22, mat="teal_glow", at=(0, .2, 1.3)), k(bell, at=(0, .6, .9), r=.35, h=.6, mat="brass"), k(motes, n=14, mat="spark", size=.015)),
    "bronzeBell": b("a", k(bell, r=1.0, h=1.6, at=(.2, .4, .2)), k(shield, mat="silver", size=.5, at=(-.95, -.5, 1.0), boss=False), k(slash, at=(.5, -.7, 1.3), size=1.0, angle=.9, mat="hot")),
    "brazenPeal": b("p", k(bells, n=3, mat="brass", swing=.2), k(rays, at=(0, .9, 1.4), n=16, mat="hot"), k(sparks, at=(0, -.2, 1.3), n=24, mat="gold_glow")),
    "carillonRush": b("a", k(bells, n=7, swing=.8, mat="gold"), k(slash, at=(-.6, -.7, .9), size=.8, angle=.6), k(slash, at=(0, -.7, 1.15), size=.8, angle=.6), k(slash, at=(.6, -.7, 1.4), size=.8, angle=.6)),
    "brazenWake": b("a", k(tiles, n=1, mat="paper"), k(flames, at=(0, -.2, .55), n=8, height=1.1, spread=.4), k(hammer, head=(.8, -.5, 1.6), d=(1, -.1, .4), big=.9, mat="brass")),
    "ringingBlow": b("a", k(bell, at=(.6, .5, .3), r=.9, h=1.4, mat="brass", waves=True), k(hammer, head=(-.2, -.3, 1.3), d=(-1, -.1, .5), big=1.2, mat="bronze"), k(burst, mat="spark", n=10, at=(.1, -.3, 1.2), size=.1)),
    "knell": b("a", k(bell, at=(0, .5, .8), r=.75, h=1.2, mat="iron"), k(smoke, color="#3a3040", n=10, at=(0, .6, .5), spread=1.3), k(motes, n=18, mat="red_glow")),
    "echoShield": b("s", k(shield, mat="silver", trim="teal_glow"), k(rings, n=5, first=1.1, step=.2, mat="teal_glow", at=(0, .3, 1.2)), k(motes, n=12, mat="spark", size=.015)),
    "sanctuaryToll": b("p", k(bell, at=(0, .5, .9), r=.6, h=1.0, mat="silver"), k(candle, at=(-1.0, -.3, 0), h=.8), k(candle, at=(1.0, -.3, 0), h=.6), k(rays, at=(0, .9, 1.4), n=16, mat="gold_glow")),
    "silentHours": b("p", k(clock, at=(0, .4, 1.3), r=.9, hour=-1.2), k(moon, at=(1.0, .9, 2.2), r=.4), k(shield, mat="silver", size=.45, at=(-.95, -.5, .7), boss=False)),
    "votive": b("s", k(candle, at=(0, 0, 0), h=.9, mat="bone"), k(candle, at=(-.6, .3, 0), h=.6), k(candle, at=(.6, .3, 0), h=.75), k(bell, at=(0, .9, 1.6), r=.35, h=.55, mat="gold")),
    "tuningFork": b("s", k(knife, mat="silver", angle=.12, at=(-.2, -.3, .8), grip="steel", length=1.6), k(knife, mat="silver", angle=-.12, at=(.2, -.3, .8), grip="steel", length=1.6), k(rings, n=4, at=(0, -.2, 2.0), first=.25, step=.15, mat="blue_glow")),
    "hymn": b("p", k(book, mat="red"), k(rays, at=(0, .6, 1.6), n=14, mat="gold_glow"), k(motes, n=16, mat="gold_glow", low=1.0)),
    "counterpoint": b("s", k(bell, at=(-.7, .3, .5), r=.55, h=.9, tilt=.35, mat="brass"), k(bell, at=(.7, .3, .5), r=.55, h=.9, tilt=-.35, mat="gold"), k(rings, n=3, at=(0, .1, 1.3), first=.3, step=.2, mat="hot")),
    "changeRinging": b("s", k(bells, n=5, swing=.5, mat="copper"), k(arrow, a=(-1.6, -.4, .5), b=(1.4, -.4, .6), mat="teal_glow"), k(arrow, a=(1.6, -.5, .3), b=(-1.4, -.5, .25), mat="hot")),
    "clangor": b("a", k(tiles, n=5, mat="paper"), k(flames, at=(0, -.2, .1), n=12, height=1.4, spread=1.2), k(sparks, at=(0, -.4, 1.4), n=30, mat="ember")),
    "vesper": b("p", k(sun, at=(0, 1.2, .6), r=.5, half=True), k(bell, at=(0, .2, 1.3), r=.45, h=.75, mat="silver"), k(motes, n=18, mat="teal_glow")),
    "crescendo": b("p", k(bell, at=(-1.1, .3, .9), r=.3, h=.5, mat="brass"), k(bell, at=(-.35, .3, .7), r=.45, h=.75, mat="brass"), k(bell, at=(.7, .4, .35), r=.7, h=1.15, mat="gold"), k(rays, at=(.7, .9, 1.0), n=12, mat="hot")),
    "bourdonStrike": b("a", k(bell, r=1.5, h=2.4, at=(0, .9, -.1), mat="brass"), k(hammer, head=(.7, -.6, 1.0), d=(1, -.1, -.5), big=1.5, mat="bronze"), k(rings, n=4, at=(0, 0, .15), tilt=0, first=.6, step=.35, mat="ember")),
    "consecrate": b("p", k(shield, mat="gold", trim="silver", size=.9, boss=False), k(flames, at=(0, .4, .05), n=10, height=1.3, spread=1.3, mat="gold_glow"), k(star, at=(0, -.35, 1.3), r=.35, points=8, mat="spark", inner=.5)),
    "grandCarillon": b("s", k(bells, n=8, swing=.4, mat="gold"), k(rings, n=2, at=(-.7, .1, 1.6), first=.5, mat="gold_glow"), k(rings, n=2, at=(.7, .1, 1.6), first=.5, mat="gold_glow")),
}

# Glasswright cards built around the Crucible.
GLASSWRIGHT_CRUCIBLE = {
    "blowpipe": g("a", k(punty, r=.32, at=(1.0, -.3, 1.55)), k(gusts, n=3, mat="ember"), k(burst, n=7, mat="amber", at=(1.3, -.4, 1.7), spread=.6, size=.12)),
    "glaze": g("s", k(shield, mat="amber", trim="copper", size=.9), k(droplet, mat="glass", at=(.6, -.7, 1.85), r=.18), k(motes, mat="ember", n=12)),
    "gatherBatch": g("s", k(crucible, pour=False), k(punty, r=.3, at=(-.3, -.3, 1.75)), k(motes, mat="gold_glow", n=18)),
    "roughCast": g("a", k(slab, size=(1.8, .6, 1.1), mat="amber", turn=.7, at=(0, 0, .8)), k(burst, n=18, mat="amber", spread=1.5, size=.22, at=(0, -.2, 1.3)), k(slash, angle=-.4, size=1.4)),
    "culletWall": g("s", k(wall, kind="brick", gap=False), k(burst, n=26, mat="glass", at=(0, -.6, .45), spread=1.4, size=.2), k(burst, n=10, mat="rose", at=(.4, -.7, .4), spread=1.0, size=.16)),
    "pontilTap": g("a", k(punty, r=.42, at=(0, -.1, 1.2), hot=False, mat="glass"), k(hammer, head=(.6, -.4, 1.9), big=.6), k(sparks, at=(.3, -.4, 1.55), n=18)),
    "redPane": g("a", k(pane, mat="rose", turn=-.3), k(slash, mat="red_glow", angle=-.5, size=1.4), k(motes, mat="red_glow", n=14)),
    "bluePane": g("s", k(pane, mat="indigo", lead=True, turn=.4), k(rings, mat="blue_glow", n=3, at=(0, .4, 1.2), first=1.1, step=.2)),
    "giltPane": g("s", k(pane, mat="amber", size=(1.5, 1.9), turn=-.15), k(rays, mat="gold_glow", at=(0, .6, 1.2), n=12), k(motes, mat="gold_glow", n=20)),
    "bellows": g("s", k(gusts, n=5, mat="ember"), k(coals, n=30, glow=.8, at=(.7, .1, .2), spread=.7), k(flames, at=(.7, .2, .3), height=.8, spread=.45)),
    "flux": g("s", k(basin, mat="teal_glow", steam=False), k(motes, mat="silk", n=60, low=1.1, high=2.6), k(shield, mat="glass", trim="steel", size=.45, at=(1.2, -.6, 1.6))),
    "kilnSpark": g("a", furnace, k(sparks, at=(0, -.6, 1.3), n=70, spread=2.0, mat="ember")),
    "emberGlass": g("a", k(droplet, mat="amber", r=.4, at=(0, -.3, 1.25)), k(flames, at=(0, .4, .1), n=8, spread=1.0, height=.8), k(slash, mat="ember", angle=.9, size=1.2)),
    "glassHammer": g("a", anvil, k(hammer, head=(0, -.2, 1.6), d=(-1, 0, .4), big=1.3, mat="glass"), k(burst, n=14, at=(0, -.3, 1.1), spread=1.3, mat="glass")),
    "secondFiring": g("s", k(furnace, mat="gold_glow"), k(rings, n=2, at=(0, -.15, 1.35), first=.4, step=.16, mat="ember"), k(motes, mat="ember", n=16)),
    "makersMark": g("a", k(seal, mat="amber"), k(chisel, tip=(.35, -.35, 1.35)), k(sparks, at=(.3, -.4, 1.3), mat="gold_glow", n=20)),
    "temperedHand": g("p", k(hero, at=(0, .1, 0), size=.95, turn=-.25), k(rings, n=3, mat="ember", at=(0, .5, 1.3), first=.9), k(motes, mat="ember", n=24)),
    "leadline": g("s", k(pane, n=3, lead=True, mat="rose", size=(1.2, 1.6)), k(rays, mat="glow", at=(0, 1.2, 1.2), n=10)),
    "prismCut": g("a", k(prism, at=(-.3, 0, 1.2)), k(knife, mat="glass", angle=-.6, at=(.4, -.6, 1.4)), k(burst, n=6, mat="indigo", at=(.7, -.4, 1.5), spread=.7, size=.12)),
    "deepStain": g("p", k(flask, mat="indigo", at=(-.55, 0, .35)), k(flask, mat="rose", at=(.6, .2, .35)), k(rays, mat="hot", at=(0, .9, 1.3), n=18)),
    "slackTub": g("s", basin, k(ingot, mat="ember", at=(.2, -.1, 1.2)), k(smoke, color="#c8d4dc", n=6, at=(-.3, .5, 2.1), spread=.7, size=.16)),
    "thermalShock": g("a", k(pane, crack=True, mat="indigo", turn=-.2), k(flames, at=(-.8, 0, .1), height=1.2, spread=.4), k(motes, mat="blue_glow", n=24)),
    "emberBed": g("p", k(coals, n=50, glow=.9, spread=1.5, at=(0, 0, .2)), k(flames, n=10, spread=1.4, height=.6, mat="ember"), k(rays, mat="ember", at=(0, .9, 1.5), n=16)),
    "lingeringGlow": g("p", k(crucible, pour=False, mat="gold_glow"), k(smoke, color="#4a3a40", n=10, at=(-.4, .3, 2.0)), k(shield, mat="amber", trim="brass", size=.5, at=(1.0, -.6, 1.3))),
    "coolingBath": g("s", k(basin, mat="blue_glow", steam=False), k(droplet, mat="glass", at=(0, -.1, 1.55), r=.28), k(rings, mat="blue_glow", n=3, at=(0, 0, 1.0), tilt=0, first=.3, step=.2)),
    "firebrick": g("s", k(wall, kind="brick", gap=True), k(flames, at=(0, .2, .1), n=14, spread=1.3, height=1.5), k(shield, mat="copper", trim="iron", size=.65, at=(0, -.7, 1.1))),
    "magnumOpus": g("p", k(goblet, mat="amber"), k(rays, mat="gold_glow", at=(0, .9, 1.2), n=22, length=2.2), k(motes, mat="gold_glow", n=30)),
    "millefiori": g("s", k(flower, mat="rose", petals=12), k(rings, n=5, first=.25, step=.15, mat="teal_glow", at=(0, -.1, 1.25)), k(burst, n=10, mat="verdant", spread=1.5, size=.12)),
    "oculus": g("p", k(lens, r=.9, beam=False), k(droplet, mat="rose", r=.2, at=(-.55, -.5, .95)), k(droplet, mat="indigo", r=.2, at=(0, -.5, .95)), k(droplet, mat="amber", r=.2, at=(.55, -.5, .95))),
    "kaleidoscope": g("a", k(burst, n=26, mat="rose", spread=1.7, size=.15), k(burst, n=20, mat="indigo", spread=1.4, size=.15), k(burst, n=16, mat="amber", spread=1.1, size=.15), k(rays, mat="hot", n=16)),
    "annealedSkin": g("p", k(hero, at=(-.6, .3, 0), size=.85, turn=.3), k(slab, size=(.9, .1, 1.7), mat="amber", at=(.85, -.6, 1.05), turn=-.3), k(motes, mat="ember", n=20)),
    "furnaceHeart": g("p", k(furnace, mat="red_glow"), k(heart, mat="copper"), k(sparks, at=(0, -.4, 1.4), n=30, mat="ember")),
}

# Starreader cards built around the Orrery.
STARREADER_ORRERY = {
    "orrStarshot": r("a", sky, k(comet, head=(.7, -.4, 1.7), d=(-1, .2, -.55), n=12, r=.15), k(star, points=4, inner=.25, r=.32, at=(.75, -.45, 1.72), mat="spark")),
    "orrVeil": r("s", k(moon, r=.55, at=(0, 1.2, 2.0)), k(cloth, size=(2.6, 1.3), mat="night", at=(0, .2, 1.0), folds=2.5, deep=.14, hang=.2), k(motes, mat="blue_glow", n=16)),
    "orrTwinComet": r("a", sky, k(comet, head=(.8, -.2, 1.6), d=(-1, .3, .35), r=.2), k(comet, head=(.3, -.35, .8), d=(-1, .3, .35), r=.18, mat="gold_glow")),
    "orrLevelHorizon": r("s", k(sun, half=True, r=.45, at=(0, 1.1, .8)), k(needle, a=(-1.7, -.5, 1.35), b=(1.7, -.5, 1.35), thread=False, mat="silver"), k(motes, mat="blue_glow", n=14, low=1.5, high=2.6)),
    "orrCorona": r("a", k(sun, r=.6, at=(0, 1.0, 1.4)), k(rays, n=30, length=2.4, mat="hot", at=(0, .6, 1.4), inner=.8), k(sparks, n=40, spread=1.8, mat="gold_glow", at=(0, -.2, 1.3))),
    "orrMoonstep": r("s", k(moon, r=.45, at=(-.9, .9, 2.0)), k(tiles, n=5, mat="paper"), k(arrow, a=(1.3, -.5, 2.2), b=(1.3, -.5, .4), mat="blue_glow")),
    "orrSextant": r("s", sextant, k(chart, at=(0, .9, 1.4), r=1.5, links=6), k(motes, mat="gold_glow", n=12)),
    "orrFallingStar": r("a", sky, k(star, r=.5, at=(.3, -.4, .95), mat="gold_glow", turn=.3), k(rays, at=(.3, -.3, .95), n=12, length=1.3, mat="hot", inner=.55), k(burst, mat="stone", n=12, at=(.3, -.4, .4), spread=.9)),
    "orrCometTail": r("a", sky, k(comet, head=(-.9, -.3, 1.8), d=(1, .2, -.2), n=22, r=.2, mat="gold_glow"), k(slash, angle=-.3, mat="blue_glow", size=1.4)),
    "orrStarCompass": r("s", k(star, points=4, inner=.2, r=1.0, mat="silver"), k(rings, n=2, at=(0, .1, 1.25), first=1.05, step=.15, mat="gold_glow"), k(needle, a=(0, -.4, .6), b=(0, -.4, 1.95), thread=False, mat="red")),
    "orrStarMap": r("s", k(chart, links=9), k(star, r=.22, at=(-1.3, -.3, 2.1), mat="red_glow"), k(star, r=.22, at=(1.3, -.3, 2.1), mat="blue_glow"), k(star, r=.22, at=(1.3, -.3, .5), mat="teal_glow")),
    "orrGuidedShot": r("a", k(chart, links=5, r=1.2, at=(0, .6, 1.4)), k(arrow, a=(-1.5, -.4, .7), b=(1.0, -.5, 1.9), mat="gold_glow"), k(star, r=.25, at=(1.3, -.5, 2.05), mat="spark")),
    "orrNightWatch": r("s", sky, k(moon, r=.4, at=(1.0, 1.0, 2.2)), k(shield, mat="night", trim="gold", size=.85, at=(-.3, -.1, 1.1)), k(lantern, at=(1.0, -.3, .3), size=.6, mat="gold_glow")),
    "orrMeteorRain": r("a", sky, k(comet, head=(-.6, -.2, 1.4), d=(-.6, .2, 1), r=.15, n=9), k(comet, head=(.5, -.3, .9), d=(-.6, .2, 1), r=.17, n=9, mat="ember"), k(burst, mat="stone", n=14, at=(0, -.3, .4), spread=1.3)),
    "orrAlignment": r("s", k(needle, a=(-1.6, -.1, 1.25), b=(1.6, -.1, 1.25), thread=False, mat="gold"), k(star, r=.3, at=(-1.0, -.2, 1.25), mat="silver"), k(star, r=.4, at=(0, -.2, 1.25), mat="gold_glow"), k(star, r=.3, at=(1.0, -.2, 1.25), mat="blue_glow")),
    "orrSyzygy": r("a", k(sun, r=.4, at=(-1.0, 1.0, 1.5)), k(moon, r=.45, at=(.3, .6, 1.3)), k(slash, angle=0.05, mat="hot", size=1.5, at=(0, -.6, 1.3))),
    "orrTotality": r("s", k(moon, eclipse=True, r=.9, at=(0, .8, 1.4)), k(motes, mat="spark", n=22)),
    "orrUmbra": r("p", k(moon, eclipse=True, r=.5, at=(0, 1.0, 1.95)), k(shield, mat="night", trim="silver", size=.75, at=(0, -.4, 1.0)), k(smoke, color="#2a2048", n=10, spread=1.6, at=(0, 1.4, .8))),
    "orrChartedCourse": r("s", road, k(chart, links=6, r=.7, at=(0, .8, 2.0)), k(arrow, a=(-1.2, -.6, .5), b=(.7, -.3, 1.1), mat="gold_glow")),
    "orrAstrolabe": r("p", k(clock, r=.9, hour=2.0), k(rings, n=3, tilt=.8, at=(0, .1, 1.25), first=1.05, step=.18, mat="gold_glow"), k(star, points=6, r=.3, mat="gold_glow", at=(0, -.25, 1.25))),
    "orrMoonpull": r("s", k(moon, r=.7, at=(.6, 1.1, 1.9)), k(tiles, n=1, mat="paper"), k(rings, n=3, at=(0, -.2, 1.35), first=.8, step=.25, mat="blue_glow")),
    "orrNightCourier": r("s", k(pack, at=(-.5, 0, 0)), k(moon, r=.35, at=(1.0, 1.0, 2.2)), k(gusts, n=3, mat="silk"), sky),
    "orrRetrograde": r("a", k(rings, n=2, tilt=1.2, first=.9, at=(.2, 0, 1.2), mat="gold_glow"), k(comet, head=(-.8, -.2, 1.4), d=(1, .2, .3), r=.2, mat="red_glow"), k(slash, angle=-.8, mat="hot")),
    "orrAugury": r("a", k(chart, links=10, r=1.0, at=(0, .4, 1.5)), k(candle, at=(-1.3, -.5, 0), h=.8), k(candle, at=(1.3, -.5, 0), h=.6), k(slash, size=1.2, at=(0, -.7, 1.3), angle=.9)),
    "orrHoroscope": r("s", k(chart, links=6, r=1.0, at=(0, .5, 1.75)), k(tiles, n=1, mat="paper"), k(star, r=.22, at=(0, -.3, 1.35), mat="gold_glow")),
    "orrSkyAtlas": r("p", k(book, mat="night"), k(chart, links=8, r=.7, at=(0, .6, 2.0)), k(motes, mat="spark", n=18)),
    "orrConjunction": r("a", k(star, r=.5, at=(-.4, 0, 1.3), mat="gold_glow"), k(star, r=.5, at=(.4, -.05, 1.3), mat="blue_glow", turn=.6), k(burst, mat="indigo", n=14, spread=1.7), k(rays, n=18, at=(0, .3, 1.3), mat="hot")),
    "orrTotalEclipse": r("p", k(moon, eclipse=True, r=1.0, at=(0, .8, 1.4)), k(rings, n=3, first=1.3, step=.2, mat="gold_glow", at=(0, .6, 1.4)), sky),
    "orrBlackSun": r("p", k(sun, r=.75, at=(0, 1.0, 1.3)), k(ball, radius=.6, mat="coal", at=(0, .5, 1.3)), k(burst, mat="red_glow", n=16, spread=1.8, at=(0, -.2, 1.2))),
    "orrFarSight": r("p", k(lens, mat="glass", at=(-.5, 0, 1.3)), sky, k(star, r=.3, at=(1.4, .6, 2.1), mat="spark", points=6)),
    "orrDoubleStar": r("s", k(star, r=.55, at=(-.5, 0, 1.5), mat="gold_glow"), k(star, r=.4, at=(.55, -.2, 1.0), mat="blue_glow", turn=.3), k(rings, n=1, first=1.0, tilt=1.1, mat="soft", at=(0, 0, 1.25)), sky),
    "orrZodiac": r("p", k(star, points=12, r=1.2, inner=.8, mat="gold", at=(0, .25, 1.3)), k(chart, r=.8, links=6, at=(0, .1, 1.3)), k(rays, n=24, mat="soft", at=(0, .45, 1.3), length=2.2, inner=1.2)),
    "orrGrandDesign": r("s", k(chart, links=16, r=1.3), k(rings, n=3, first=1.4, step=.12, mat="gold_glow", at=(0, .35, 1.25)), k(star, points=8, r=.3, at=(0, -.1, 1.25), mat="spark"), sky),
}

# Mothbinder cards built around the Chrysalis.
MOTHBINDER_CHRYSALIS = {
    "wingJab": t("a", k(moth, size=.8, turn=.6, at=(-.5, 0, 1.3)), k(slash, at=(.6, -.6, 1.3), size=.9, angle=-.4)),
    "silkGuard": t("s", k(shield, mat="silk", trim="silver", size=.9), k(gusts, n=5)),
    "spin": t("s", k(spool, at=(0, 0, .9)), k(rings, n=3, first=.75, tilt=1.2, mat="soft", at=(0, 0, .9)), k(motes, n=14)),
    "flutter": t("a", k(moth, size=.7, fold=.5, at=(-.4, -.1, 1.5)), k(cocoon, size=.5, at=(.9, 0, 1.0)), k(slash, width=.06, size=1.1, angle=1.2)),
    "wingclap": t("a", k(moth, fold=.5, size=1.1, mat="red"), k(burst, mat="rose", n=12, spread=1.5), k(sparks, n=20)),
    "wingScales": t("a", k(moth, size=1.2, mat="bone", trim="hot", at=(0, .4, 1.4)), k(burst, mat="amber", n=22, spread=1.8, size=.12)),
    "cocoonShell": t("s", k(cocoon, size=1.0, mat="bone"), k(rings, n=3, first=.9, mat="glow")),
    "lullaby": t("s", k(moon, r=.6, at=(.8, 1.0, 1.8)), k(cocoon, size=.55, at=(-.5, -.1, 1.1), mat="soft"), k(motes, n=30, mat="silk")),
    "hibernate": t("s", k(cocoon, size=1.2, mat="night", glow=False), k(spores, n=40, mat="blue_glow", at=(0, 0, 1.6))),
    "silkThread": t("s", k(needle, a=(-1.6, -.5, 1.8), b=(1.2, -.4, .7)), k(spool, at=(1.0, .2, .9), loose=False), k(motes, n=20)),
    "nightmareNet": t("s", k(web, r=1.5, mat="violet"), k(smoke, color="#3a2a44", n=10, at=(0, .4, 1.3)), k(small_moths, n=3, mat="ink")),
    "badDream": t("a", k(moon, r=.7, at=(0, 1.0, 1.4)), k(smoke, color="#5a2a4a", n=14, spread=1.2, at=(0, .3, .9)), k(slash, size=1.2, angle=.3)),
    "slumberDart": t("a", k(arrow, a=(-1.7, -.3, .8), b=(1.0, -.4, 1.7), mat="teal_glow"), k(shield, mat="silk", size=.5, at=(1.1, .1, 1.0), turn=-.4), k(motes, n=16)),
    "mothCloud": t("a", k(small_moths, n=22, mat="bone"), k(burst, mat="rose", n=10, spread=1.4), k(rays, n=12, mat="hot", at=(0, 1.0, 1.3))),
    "restlessWings": t("p", k(tiles, n=5), k(moth, size=.6, turn=-.4, at=(-.8, -.6, 1.7)), k(gusts, n=3, mat="glow")),
    "earlyMolt": t("s", k(cocoon, split=True, size=.9, at=(-.5, 0, 1.2), mat="paper"), k(clock, r=.55, at=(.9, .3, 1.6), hour=2.0)),
    "paleSwarm": t("p", k(small_moths, n=12, mat="bone"), k(rings, n=3, first=.9, mat="hot", at=(0, .4, 1.3)), k(cocoon, split=True, size=.55, at=(0, 0, 1.0))),
    "deepSleep": t("p", k(moon, r=.9, at=(0, 1.1, 1.5)), k(shield, mat="night", trim="silver", size=.6, at=(0, -.3, 1.0)), k(motes, n=30, mat="blue_glow")),
    "ghostSilk": t("s", k(mantle, mat="glass", sway=.2), k(moth, mat="glass", trim="teal_glow", size=.7, at=(0, -.4, 1.7)), k(motes, n=24, mat="teal_glow")),
    "weightOfSleep": t("a", k(hammer, head=(.2, -.4, 1.4), big=1.4, mat="night"), k(cocoon, size=.5, at=(-.9, .1, 1.2), mat="soft"), k(burst, mat="indigo", n=10)),
    "torpor": t("s", k(candle, lit=False, h=1.0, at=(-.6, -.3, 0)), k(cocoon, size=.85, at=(.6, 0, 1.2), mat="leather", glow=False), k(spores, n=30, mat="soft")),
    "nightTerror": t("a", k(moon, eclipse=True, r=.7, at=(0, 1.0, 1.5)), k(slash, mat="red_glow", size=1.5, angle=1.0), k(small_moths, n=6, mat="ink")),
    "dreamFeast": t("p", k(cup, mat="gold"), k(small_moths, n=7, mat="glass"), k(motes, n=30, mat="soft")),
    "dreamcatcher": t("s", k(rings, n=1, first=1.25, mat="gold", at=(0, .1, 1.2)), k(web, r=1.2, n=8), k(small_moths, n=3, mat="glass")),
    "broodSwell": t("s", k(cocoon, size=.45, at=(-.9, 0, 1.5)), k(cocoon, size=.45, at=(.9, 0, 1.6), mat="bone"), k(spool, at=(0, -.2, .7), loose=False), k(motes, n=18)),
    "moonmoth": t("a", k(moon, r=.8, at=(0, 1.2, 1.6)), k(moth, size=1.0, mat="verdant", trim="teal_glow", at=(0, -.2, 1.2)), k(slash, size=1.2, angle=-.3, mat="teal_glow", width=.08)),
    "longNight": t("p", sky, k(moon, r=.5, at=(1.0, 1.2, 2.0)), k(hourglass, mat="soft")),
    "puppeteer": t("p", k(hero, at=(0, .3, 0), size=.95), k(web, at=(0, 0, 2.2), r=.9, mat="glow"), k(small_moths, n=4)),
    "metamorphosis": t("s", k(cocoon, split=True, size=.7, at=(-.8, 0, 1.0), mat="leather"), k(moth, size=1.0, mat="glass", trim="teal_glow", at=(.4, -.1, 1.4), turn=.3), k(rays, n=18, at=(.4, .9, 1.4))),
    "silkmother": t("p", k(moth, size=1.2, mat="silk", trim="gold_glow", at=(-.2, .3, 1.5)), k(spool, at=(1.2, -.5, .5)), k(motes, n=20, mat="gold_glow")),
    "atlasWing": t("a", k(moth, size=1.5, mat="copper", trim="ember", at=(0, .2, 1.2)), k(slash, size=1.6, angle=.9, mat="gold_glow")),
    "dreamEater": t("p", k(moth, size=1.1, mat="ink", trim="hot"), k(burst, mat="indigo", n=16, spread=1.8), k(motes, n=24)),
    "stolenDream": t("a", k(key, mat="gold"), k(smoke, color="#7a5a8a", n=6, at=(.6, .5, 1.8), spread=.6), k(slash, size=1.0, width=.08)),
}

# The long climb (version 142): cards that spend everything, an extra turn and four curses.
LONG_CLIMB = {
    "neutralEmptyThePurse": n("a", k(burst, mat="gold", n=26, size=.16, spread=1.7), k(slash, size=1.7, angle=.5, width=.14), k(knife, angle=.5, at=(0, -.5, 1.2))),
    "neutralOpenSluices": n("a", gates, k(slash, size=1.8, angle=.05, at=(0, -.6, .9), mat="blue_glow", width=.22), k(gusts, n=7, mat="blue_glow")),
    "neutralEveryPlank": n("s", k(planks, n=9), k(shield, mat="wood", size=.75, at=(.2, -.7, 1.2))),
    "neutralLongDusk": n("s", k(sun, half=True, r=.85), k(hourglass, mat="gold_glow"), road),
    "ringAllNight": b("s", k(moon, at=(-.9, 1.0, 1.9), r=.5), k(bells, n=6, swing=.6), k(rings, n=3, mat="gold_glow")),
    "openEveryDamper": g("a", furnace, k(rays, n=22, at=(0, .3, 1.1), mat="ember", length=2.2), k(coals, n=24, glow=.7, at=(0, -.8, .15)), k(sparks, mat="ember", n=60, spread=1.7)),
    "spinUntilDawn": t("s", k(sun, half=True, r=.75), k(spool, at=(-.6, -.2, .8)), k(cocoon, at=(.85, -.1, 1.25), size=.75), k(small_moths, n=5)),
    "countTheStars": r("s", k(sky, n=120), k(chart, links=11), k(star, at=(.7, -.3, 1.7), r=.35)),
    "coldEmber": c("s", k(coals, n=14, glow=.9, spread=.5), k(smoke, color="#39485a", n=16, at=(0, .1, 1.1))),
    "creepingDoubt": c("s", k(moon, eclipse=True, at=(0, .9, 1.45), r=.75), k(thorns, n=8), k(smoke, color="#54467a", n=6, at=(0, .2, .35), spread=1.5)),
    "thumbSplinter": c("s", k(mitts), k(knife, mat="wood", angle=1.1, at=(.1, -.7, 1.3), length=.9)),
    "owedToll": c("s", k(book, mat="leather"), k(seal, broken=True), k(ropes, n=2)),
}

CARDS = {**BELLKEEPER, **NEUTRAL, **GLASSWRIGHT, **MOTHBINDER, **STARREADER,
         **BELLKEEPER_BELL, **GLASSWRIGHT_CRUCIBLE, **STARREADER_ORRERY, **MOTHBINDER_CHRYSALIS, **LONG_CLIMB}


def bloom():
    """Let bright parts spill light before the paint filter."""
    tree = bpy.context.scene.compositing_node_group
    source = next(node for node in tree.nodes if node.bl_idname == "CompositorNodeRLayers")
    paint = next(node for node in tree.nodes if node.bl_idname == "CompositorNodeKuwahara")
    glare = tree.nodes.new("CompositorNodeGlare")
    for name, value in (("Type", "Bloom"), ("Threshold", .9), ("Strength", .4), ("Size", .6), ("Saturation", 1.0)):
        if name in glare.inputs:
            glare.inputs[name].default_value = value
    tree.links.new(source.outputs["Image"], glare.inputs["Image"])
    tree.links.new(glare.outputs["Image"], paint.inputs["Image"])


def render(card_id, out_dir):
    lib.reset_scene()
    who, kind, parts = CARDS[card_id]
    s = Scene(card_id, who, kind)
    set_stage(s)
    for part in parts:
        motif, settings = part if isinstance(part, tuple) else (part, {})
        motif(s, **settings)
    lib.render_settings(WIDTH, HEIGHT, 72)
    card_art.painterly()
    bloom()
    # This transform keeps fire orange and coloured light saturated.
    bpy.context.scene.view_settings.look = "None"
    bpy.context.scene.view_settings.view_transform = "Khronos PBR Neutral"
    bpy.context.scene.view_settings.exposure = -.25
    image = bpy.context.scene.render.image_settings
    image.file_format = "JPEG"
    image.quality = 90
    image.color_mode = "RGB"
    bpy.context.scene.render.filepath = os.path.join(out_dir, card_id + ".jpg")
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(args[0], exist_ok=True)
    for card_id in (args[1:] or list(CARDS)):
        try:
            render(card_id, args[0])
        except Exception as error:  # Keep going so one mistake does not stop the batch.
            print("CARD FAILED", card_id, repr(error))


if __name__ == "__main__":
    main()
