"""Build the great bosses and elites: gates, engines, presses and a judge.

Usage:
  blender -b --factory-startup -P art/blender/titans.py -- <godot models dir> [preview dir] [name ...]

Named parts (GateSeals/Seal*/Crystal, Flywheel, Crucible, SpillLip, Evidence)
sit where the code-built models had them, because the stage drives them by name.
"""
import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import lib  # noqa: E402
from bosses import fist  # noqa: E402
from brutes import ember_mat  # noqa: E402
from characters import G, GR, bell, finish, glathe, gtube, preview  # noqa: E402
from foes import arm, rig, rivets  # noqa: E402
from folk import robe  # noqa: E402
from heroes import facing_ring, shell, squash  # noqa: E402
from wardens import disc  # noqa: E402

TAU = math.tau


def heavy_legs(body, spread, hip, joint, cover, trim, foot, r=0.19):
    """Armoured columns with knee plates and broad, toed feet."""
    for side in (-1, 1):
        step = side * -0.07
        x = side * spread
        gtube("Thigh%d" % side, [(side * spread * 0.72, hip, -0.05), (x, hip * 0.55, 0.04 + step * 0.5)], [r * 1.12, r * 0.90], joint, body, 20)
        gtube("Shin%d" % side, [(x, hip * 0.55, 0.04 + step * 0.5), (x * 1.02, 0.20, step)], [r * 0.95, r * 1.10], cover, body, 20)
        lib.torus("Ankle%d" % side, r * 1.10, 0.028, trim, body, G(x * 1.02, 0.27, step), segments=28)
        lib.plate("Knee%d" % side, [(-r * 0.80, r * 0.6), (0, r * 1.05), (r * 0.80, r * 0.6), (r * 0.68, -r * 0.6), (0, -r * 1.15), (-r * 0.68, -r * 0.6)], 0.085, cover, body,
                  G(x, hip * 0.55, 0.06 + step * 0.5 + r * 0.92), GR(-0.10, side * 0.12, 0), bevel=0.028)
        lib.sphere("KneeStud%d" % side, r * 0.28, trim, body, G(x, hip * 0.56, 0.115 + step * 0.5 + r * 0.92), scale=(1, 0.6, 1))
        lib.box("Foot%d" % side, (r * 2.25, r * 3.0, 0.17), foot, body, G(x * 1.04, 0.088, step + 0.08), bevel=0.055)
        for toe in range(3):
            lib.box("Toe%d_%d" % (side, toe), (r * 0.62, 0.14, 0.12), trim, body, G(x * 1.04 + (toe - 1) * r * 0.70, 0.066, step + 0.08 + r * 1.5), bevel=0.035)


def lockwarden(out_dir):
    """A gatehouse in armour: two lit locks on its chest, a portcullis for a fist."""
    stone = lib.material("Stone", "#77858c", 0.85)
    enamel = lib.material("Teal", "#3f807e", 0.6, 0.25)
    iron = lib.material("Iron", "#3c414c", 0.5, 0.8)
    brass = lib.material("Brass", "#d8a962", 0.36, 0.85)
    void = lib.material("DarkLeather", "#131b22", 0.9)
    amber = lib.material("VisorGlow", "#ffd79a", 0.2, 0.0, "#ffa23c", 5.0)
    glass = lib.material("SealGlow", "#3fb8c8", 0.2, 0.0, "#0f6f88", 2.6)
    core = lib.material("SealHeart", "#f2fff0", 0.2, 0.0, "#c8ffe8", 5.0)
    root, body, head, left, right = rig("Lockwarden", (0, 2.40, 0), (0.51, 2.12, 0.0))
    heavy_legs(body, 0.33, 1.12, iron, enamel, brass, stone, 0.185)
    squash(glathe("Waist", [(0.30, 0.94), (0.36, 1.06), (0.33, 1.24), (0.40, 1.40)], iron, body, segments=32), 0.76)
    for index in range(7):
        a = (index - 3) * 0.50
        s, c = math.sin(a), math.cos(a)
        lib.plate("Tasset%d" % index, [(-0.10, 0.16), (0.10, 0.16), (0.12, -0.10), (0.0, -0.20), (-0.12, -0.10)], 0.045, enamel if index % 2 else stone, body, G(s * 0.42, 1.02, c * 0.34), (-0.20, 0, a), bevel=0.018)
        lib.sphere("TassetStud%d" % index, 0.026, brass, body, G(s * 0.425, 1.11, c * 0.345), segments=10, rings=6)
    lib.torus("Belt", 0.385, 0.040, brass, body, G(0, 1.20, 0), segments=44).scale = (1, 0.80, 1)
    chest = squash(glathe("Chest", [(0.38, 1.30), (0.47, 1.52), (0.56, 1.86), (0.58, 2.08), (0.46, 2.26), (0.22, 2.36), (0.001, 2.38)], stone, body, segments=40), 0.62)
    lib.subdivide(chest, 1)
    # The lock plate, a keyhole between the two seals and a toothed lower edge.
    form = [(-0.46, 0.38), (-0.20, 0.45), (0.20, 0.45), (0.46, 0.38), (0.43, -0.12), (0.24, -0.38), (0.0, -0.46), (-0.24, -0.38), (-0.43, -0.12)]
    lib.plate("LockTrim", form, 0.11, brass, body, G(0, 1.72, 0.315), bevel=0.035)
    lib.plate("LockPlate", [(x * 0.90, y * 0.90) for x, y in form], 0.11, enamel, body, G(0, 1.72, 0.345), bevel=0.028)
    disc("KeyholeRim", 0.072, 0.05, brass, body, (0, 1.505, 0.405))
    disc("Keyhole", 0.034, 0.02, void, body, (0, 1.518, 0.433), 0.0, 20)
    lib.plate("KeyholeSlot", [(-0.016, 0.02), (0.016, 0.02), (0.026, -0.055), (-0.026, -0.055)], 0.02, void, body, G(0, 1.490, 0.434), bevel=0.0)
    rivets("PlateStud", [(x * 0.83, 1.72 + y * 0.83, 0.402) for x, y in form], 0.026, brass, body)
    lib.box("CrossBolt", (0.15, 0.07, 0.34), iron, body, G(0, 1.82, 0.395), bevel=0.02)
    for y in (1.72, 1.92):
        lib.box("BoltClamp%.2f" % y, (0.20, 0.09, 0.05), brass, body, G(0, y, 0.40), bevel=0.014)
    seals = lib.empty("GateSeals", body, (0, 0, 0))
    for slot in range(2):
        x = (slot * 2 - 1) * 0.232
        at = (x, 1.765, 0.425)
        holder = lib.empty("Seal%d" % slot, seals, G(*at))
        facing_ring("Socket%d" % slot, 0.152, 0.034, brass, holder, (x, 1.765, 0.415))
        disc("SocketBed%d" % slot, 0.145, 0.05, void, holder, (x, 1.765, 0.395), 0.0)
        for index in range(6):
            a = index * TAU / 6 + 0.3
            lib.box("Claw%d_%d" % (slot, index), (0.040, 0.06, 0.060), iron, holder, G(x + math.sin(a) * 0.150, 1.765 + math.cos(a) * 0.150, 0.440), (0, a, 0), bevel=0.012)
        crystal = lib.empty("Crystal", holder, G(x, 1.765, 0.44))
        lib.lathe("Gem%d" % slot, [(0.118, -0.02), (0.122, 0.02), (0.078, 0.065), (0.001, 0.072)], glass, crystal, 8, G(x, 1.765, 0.435), (math.pi / 2, 0, 0), smooth_shade=False)
        lib.plate("Rune%d" % slot, [(0, 0.080), (0.030, 0.0), (0, -0.080), (-0.030, 0.0)], 0.02, core, crystal, G(x, 1.765, 0.508), bevel=0.004)
    glathe("Gorget", [(0.30, 2.22), (0.27, 2.33), (0.23, 2.42)], brass, body, segments=36, closed_top=False).scale = (1, 0.88, 1)

    helm = squash(glathe("Helm", [(0.17, 2.36), (0.225, 2.46), (0.25, 2.64), (0.235, 2.80), (0.15, 2.93), (0.001, 2.97)], iron, head, segments=34), 1.05)
    lib.subdivide(helm, 1)
    lib.plate("Visor", [(-0.20, 0.20), (0.0, 0.26), (0.20, 0.20), (0.205, 0.02), (0.11, -0.19), (0.0, -0.25), (-0.11, -0.19), (-0.205, 0.02)], 0.10, enamel, head, G(0, 2.62, 0.205), bevel=0.035)
    for side in (-1, 1):
        lib.plate("EyeSlot%d" % side, [(-0.075, -0.022), (0.072, -0.004), (0.075, 0.026), (-0.075, 0.016)] if side == 1 else [(-0.072, -0.004), (0.075, -0.022), (0.075, 0.016), (-0.075, 0.026)], 0.02, amber, head, G(side * 0.095, 2.66, 0.262), bevel=0.004)
        # A lock key's bow rises from each temple.
        gtube("Horn%d" % side, [(side * 0.21, 2.74, 0.02), (side * 0.36, 2.84, 0.02), (side * 0.40, 3.02, 0.03), (side * 0.31, 3.17, 0.05)], [0.062, 0.052, 0.040, 0.006], brass, head, 14)
        lib.torus("HornBand%d" % side, 0.058, 0.015, iron, head, G(side * 0.36, 2.84, 0.02), GR(0, 0, -side * 0.8), segments=20)
    lib.box("Nasal", (0.050, 0.05, 0.32), brass, head, G(0, 2.625, 0.272), bevel=0.016)
    for index in range(5):
        lib.box("Breath%d" % index, (0.014, 0.02, 0.085), void, head, G((index - 2) * 0.036, 2.475, 0.262), bevel=0.0)
    lib.plate("Comb", [(-0.22, 0.0), (0.16, 0.0), (0.17, 0.09), (0.02, 0.17), (-0.20, 0.11)], 0.05, brass, head, G(0, 2.91, 0.0), (0, 0, -math.pi / 2), bevel=0.016)

    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        for layer in range(3):
            cap = glathe("%sPauldron%d" % (tag, layer), [(0.275 - layer * 0.035, 0.0), (0.265 - layer * 0.035, 0.08), (0.19 - layer * 0.03, 0.17), (0.001, 0.205)], [enamel, stone, brass][layer], pivot,
                         (side * (0.66 - layer * 0.035), 2.06 + layer * 0.085, 0.0), (0, 0, -side * 0.42), segments=32, closed_bottom=False)
            lib.solidify(cap, 0.03)
        elbow, wrist = (side * 0.77, 1.70, 0.08), (side * 0.75, 1.36, 0.32)
        arm(tag, pivot, (side * 0.60, 2.04, 0.0), elbow, wrist, (0.165, 0.135, 0.130), iron, stone)
        lib.torus(tag + "Vambrace", 0.145, 0.026, brass, pivot, G(side * 0.76, 1.54, 0.20), GR(0.9, 0, 0), segments=28)
        fist(tag, pivot, (side * 0.745, 1.30, 0.37), 1.20, iron, side)
    # Left: a tower shield with a brass rib. Right: the portcullis ram.
    shield = [(-0.24, 0.40), (0.0, 0.48), (0.24, 0.40), (0.26, -0.12), (0.15, -0.40), (0.0, -0.53), (-0.15, -0.40), (-0.26, -0.12)]
    lib.plate("ShieldTrim", shield, 0.070, brass, left, G(0.78, 1.42, 0.515), (0, 0, 0.16), bevel=0.022)
    lib.plate("Shield", [(x * 0.88, y * 0.90) for x, y in shield], 0.080, stone, left, G(0.783, 1.42, 0.530), (0, 0, 0.16), bevel=0.022)
    lib.box("ShieldRib", (0.055, 0.04, 0.82), brass, left, G(0.79, 1.40, 0.580), (0, 0, 0.16), bevel=0.014)
    facing_ring("ShieldBoss", 0.095, 0.026, brass, left, (0.79, 1.50, 0.590), 0.16)
    disc("ShieldGem", 0.060, 0.04, glass, left, (0.79, 1.50, 0.590), 0.01, 24)
    x0, y0, z0 = -0.80, 1.36, 0.545
    for index in range(5):
        x = x0 + (index - 2) * 0.138
        gtube("Bar%d" % index, [(x, y0 + 0.50, z0), (x, y0 - 0.46, z0)], [0.036, 0.036], iron, right, 12)
        gtube("Spike%d" % index, [(x, y0 - 0.44, z0), (x, y0 - 0.50, z0), (x, y0 - 0.68 - 0.04 * (index % 2), z0)], [0.052, 0.046, 0.003], brass, right, 10)
    for y in (0.44, 0.14, -0.16, -0.42):
        lib.box("Rail%.2f" % y, (0.72, 0.085, 0.085), enamel if abs(y) > 0.3 else iron, right, G(x0, y0 + y, z0), bevel=0.022)
        rivets("RailStud%.2f_" % y, [(x0 + (i - 2) * 0.138, y0 + y, z0 + 0.048) for i in range(5)], 0.024, brass, right)
    finish(root, os.path.join(out_dir, "lockwarden.glb"))
    return root


def sluiceheart(out_dir):
    """A floodgate that broke loose with the reservoir still inside it."""
    slate = lib.material("Midnight", "#3b555c", 0.8, 0.1)
    gate = lib.material("Teal", "#4e8184", 0.6, 0.3)
    iron = lib.material("Iron", "#39454f", 0.5, 0.8)
    bronze = lib.material("Brass", "#b8935c", 0.4, 0.8)
    copper = lib.material("Copper", "#a5653f", 0.5, 0.7)
    weed = lib.material("Kelp", "#4a8050", 0.85)
    void = lib.material("DarkLeather", "#0f2026", 0.9)
    water = lib.material("DeepWater", "#14708a", 0.15, 0.0, "#06424f", 1.6)
    light = lib.material("SeaGlow", "#6fe6e2", 0.15, 0.0, "#1f9fa8", 4.5)
    root, body, head, left, right = rig("Sluiceheart", (0, 2.66, 0), (0.64, 2.32, -0.02))
    heavy_legs(body, 0.46, 1.02, iron, slate, bronze, gate, 0.225)
    hull = squash(glathe("Hull", [(0.46, 0.72), (0.62, 0.98), (0.70, 1.45), (0.72, 2.05), (0.64, 2.44), (0.42, 2.66), (0.001, 2.72)], slate, body, (0, 0, -0.14), segments=44), 0.64)
    lib.subdivide(hull, 1)
    for y, r in ((0.98, 0.650), (2.40, 0.680)):
        lib.torus("HullBand%.2f" % y, r, 0.040, bronze, body, G(0, y, -0.14), segments=52).scale = (1, 0.66, 1)
    # The sluice: an arched frame, the trapped water and a barred gate.
    arch = [(-0.56, -0.70), (0.56, -0.70), (0.56, 0.42), (0.43, 0.64), (0.22, 0.76), (0.0, 0.80), (-0.22, 0.76), (-0.43, 0.64), (-0.56, 0.42)]
    lib.plate("Frame", arch, 0.19, gate, body, G(0, 1.66, 0.270), bevel=0.045)
    lib.plate("FrameTrim", [(x * 0.89, y * 0.91) for x, y in arch], 0.06, bronze, body, G(0, 1.66, 0.368), bevel=0.018)
    lib.plate("Well", [(x * 0.80, y * 0.84) for x, y in arch], 0.04, void, body, G(0, 1.66, 0.392), bevel=0.0)
    pool = lib.empty("ReservoirGlow", body, (0, 0, 0))
    level = [(-0.43, -0.56), (0.43, -0.56), (0.43, 0.20), (0.30, 0.15), (0.15, 0.21), (0.0, 0.15), (-0.15, 0.21), (-0.30, 0.15), (-0.43, 0.20)]
    lib.plate("Water", level, 0.035, water, pool, G(0, 1.66, 0.412), bevel=0.0)
    gtube("Foam", [(x, 1.66 + y + 0.012, 0.432) for x, y in level[2:]], [0.018] * 7, light, pool, 8)
    for index, (x, y, r) in enumerate(((-0.32, 1.30, 0.036), (0.33, 1.42, 0.028), (-0.26, 1.58, 0.022), (0.36, 1.66, 0.020), (0.30, 1.22, 0.022))):
        lib.sphere("Bubble%d" % index, r, light, pool, G(x, y, 0.434), scale=(1, 0.5, 1), segments=12, rings=8)
    for index in range(5):
        x = (index - 2) * 0.195
        top = 1.66 + 0.63 - abs(x) * abs(x) * 1.2
        gtube("Bar%d" % index, [(x, 1.06, 0.478), (x, top, 0.478)], [0.030, 0.030], iron, body, 12)
        gtube("BarFoot%d" % index, [(x, 1.15, 0.478), (x, 1.04, 0.478), (x, 0.96, 0.478)], [0.046, 0.042, 0.004], bronze, body, 10)
    for y in (1.20, 2.12):
        lib.box("GateRail%.2f" % y, (0.96, 0.07, 0.085), gate, body, G(0, y, 0.490), bevel=0.022)
        rivets("GateStud%.2f_" % y, [((i - 2) * 0.195, y, 0.530) for i in range(5)], 0.024, bronze, body)
    rivets("FrameRivet", [(x * 0.945, 1.66 + y * 0.955, 0.380) for x, y in arch], 0.032, copper, body)
    # A leaking sill, hung with weed.
    lib.box("Sill", (1.22, 0.26, 0.11), bronze, body, G(0, 0.925, 0.355), bevel=0.030)
    for index in range(9):
        x = (index - 4) * 0.135
        low = 0.66 - 0.07 * ((index * 5) % 4) * 0.6
        gtube("Weed%d" % index, [(x, 0.90, 0.490), (x + 0.018, (0.90 + low) * 0.5, 0.515), (x - 0.012, low, 0.490)], [0.026, 0.032, 0.004], weed if index % 3 else light, body, 8)
    # The handwheel that keeps it shut.
    wheel = lib.empty("Flywheel", body, G(0.0, 1.66, 0.62))
    lib.torus("WheelRim", 0.285, 0.036, bronze, wheel, G(0, 1.66, 0.62), (math.pi / 2, 0, 0), segments=44)
    for index in range(6):
        a = index * TAU / 6
        s, c = math.sin(a), math.cos(a)
        gtube("Spoke%d" % index, [(s * 0.05, 1.66 + c * 0.05, 0.62), (s * 0.27, 1.66 + c * 0.27, 0.62)], [0.026, 0.020], copper, wheel, 10)
        lib.sphere("Grip%d" % index, 0.046, bronze, wheel, G(s * 0.335, 1.66 + c * 0.335, 0.62), scale=(1, 1, 1), segments=14, rings=8)
        gtube("GripStem%d" % index, [(s * 0.28, 1.66 + c * 0.28, 0.62), (s * 0.335, 1.66 + c * 0.335, 0.62)], [0.022, 0.022], bronze, wheel, 8)
    disc("Hub", 0.088, 0.12, copper, wheel, (0, 1.66, 0.625), 0.02)
    disc("HubGlow", 0.046, 0.02, light, wheel, (0, 1.66, 0.690), 0.005, 20)
    gtube("Axle", [(0, 1.66, 0.40), (0, 1.66, 0.60)], [0.050, 0.050], iron, body, 12)

    # Head: a valve-house with a pressure-gauge eye under a heavy brow.
    glathe("NeckPipe", [(0.21, 2.62), (0.19, 2.70), (0.22, 2.74)], copper, head, (0, 0, -0.06), segments=28)
    skull = squash(glathe("Skull", [(0.25, 2.70), (0.315, 2.80), (0.325, 2.98), (0.25, 3.12), (0.10, 3.18), (0.001, 3.19)], gate, head, (0, 0, -0.06), segments=34), 0.88)
    lib.subdivide(skull, 1)
    disc("GaugeRim", 0.185, 0.10, bronze, head, (0, 2.92, 0.205), 0.026)
    disc("Gauge", 0.140, 0.05, void, head, (0, 2.92, 0.240), 0.006)
    disc("Iris", 0.084, 0.03, light, head, (0, 2.92, 0.262), 0.008, 28)
    lib.sphere("Pupil", 0.034, void, head, G(0, 2.92, 0.280), scale=(0.7, 0.5, 1.3))
    for index in range(9):
        a = -2.0 + index * 0.5
        lib.box("Tick%d" % index, (0.012, 0.012, 0.030), bronze, head, G(math.sin(a) * 0.115, 2.92 + math.cos(a) * 0.115, 0.268), (0, a, 0), bevel=0.0)
    lib.box("Brow", (0.46, 0.17, 0.085), iron, head, G(0, 3.085, 0.195), GR(0.30, 0, 0), bevel=0.030)
    for index in range(5):
        lib.box("Teeth%d" % index, (0.058, 0.09, 0.085), bronze, head, G((index - 2) * 0.078, 2.715, 0.205), bevel=0.018)
    for side in (-1, 1):
        # Overflow pipes curl back like horns.
        gtube("Pipe%d" % side, [(side * 0.27, 2.94, -0.08), (side * 0.48, 2.98, -0.10), (side * 0.56, 3.14, -0.10), (side * 0.55, 3.30, -0.06)], [0.078, 0.080, 0.078, 0.082], copper, head, 18)
        lib.torus("PipeLip%d" % side, 0.088, 0.024, bronze, head, G(side * 0.55, 3.31, -0.058), GR(0.2, 0, 0), segments=24)
        lib.sphere("PipeWater%d" % side, 0.078, light, head, G(side * 0.55, 3.305, -0.058), scale=(1, 1, 0.30))
        lib.torus("PipeBand%d" % side, 0.088, 0.018, bronze, head, G(side * 0.40, 2.96, -0.095), (0, math.pi / 2, 0), segments=24)
    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        cap = glathe(tag + "Cap", [(0.275, 0.0), (0.262, 0.09), (0.18, 0.18), (0.001, 0.215)], gate, pivot, (side * 0.80, 2.24, -0.02), (0, 0, -side * 0.38), segments=34, closed_bottom=False)
        lib.solidify(cap, 0.035)
        lib.torus(tag + "CapRim", 0.275, 0.030, bronze, pivot, G(side * 0.80, 2.25, -0.02), GR(0, 0, -side * 0.38), segments=36)
        elbow, wrist = (side * 0.93, 1.88, 0.06), (side * 0.91, 1.56, 0.30)
        arm(tag, pivot, (side * 0.74, 2.24, -0.02), elbow, wrist, (0.185, 0.150, 0.150), slate, iron)
        lib.torus(tag + "Elbow", 0.160, 0.024, bronze, pivot, G(*elbow), GR(0.3, 0, side * 0.3), segments=28)
    # Left: a gate leaf held like a shield. Right: a piston ram.
    fist("Left", left, (0.90, 1.50, 0.36), 1.25, iron, 1)
    leaf = [(-0.23, -0.46), (0.23, -0.46), (0.23, 0.28), (0.15, 0.42), (0.0, 0.48), (-0.15, 0.42), (-0.23, 0.28)]
    lib.plate("Leaf", leaf, 0.11, gate, left, G(0.94, 1.50, 0.530), (0, 0, 0.12), bevel=0.030)
    for index in range(3):
        x = 0.94 + (index - 1) * 0.140
        lib.box("LeafRib%d" % index, (0.046, 0.05, 0.78), bronze, left, G(x, 1.46, 0.592 - (index - 1) * 0.016), (0, 0, 0.12), bevel=0.014)
    for y in (1.16, 1.72):
        lib.box("LeafBand%.2f" % y, (0.50, 0.05, 0.075), iron, left, G(0.945, y, 0.600), (0, 0, 0.12), bevel=0.018)
    lib.plate("LeafGlow", [(0, 0.10), (0.045, 0), (0, -0.10), (-0.045, 0)], 0.025, light, left, G(0.95, 1.44, 0.632), (0, 0, 0.12), bevel=0.006)
    gtube("Piston", [(-0.91, 1.60, 0.27), (-0.91, 1.46, 0.42), (-0.91, 1.34, 0.55)], [0.10, 0.095, 0.095], bronze, right, 18)
    ram = glathe("Ram", [(0.13, -0.04), (0.245, 0.02), (0.265, 0.12), (0.255, 0.24), (0.20, 0.30), (0.001, 0.31)], iron, right, (-0.91, 1.36, 0.50), (2.25, 0, 0), segments=32)
    for index in range(6):
        a = index * TAU / 6
        direction = Vector((math.sin(a), math.cos(a) * 0.64, math.cos(a) * 0.76))
        lib.sphere("RamStud%d" % index, 0.046, copper, right, G(*(Vector((-0.91, 1.205, 0.63)) + direction * 0.245)), segments=12, rings=8)
    lib.sphere("RamGlow", 0.085, light, right, G(-0.91, 1.165, 0.745), scale=(1, 0.8, 0.7))
    finish(root, os.path.join(out_dir, "sluiceheart.glb"))
    return root


def engine(out_dir):
    """The Still Engine: a tower of black iron around a stopped green heart."""
    iron = lib.material("Iron", "#39454a", 0.5, 0.8)
    black = lib.material("Midnight", "#1f2a2e", 0.7, 0.4)
    ash = lib.material("DarkStone", "#59625c", 0.9)
    brass = lib.material("Brass", "#b89a66", 0.4, 0.85)
    void = lib.material("DarkLeather", "#0b1416", 0.9)
    jade = lib.material("JadeGlow", "#3fdc9c", 0.15, 0.0, "#0fae68", 4.5)
    jade_deep = lib.material("JadeDeep", "#14805c", 0.15, 0.0, "#064a30", 1.5)
    ember = ember_mat()
    root, body, head, left, right = rig("StillEngine", (0, 2.68, 0), (0.63, 2.36, -0.06))
    for side in (-1, 1):
        x = side * 0.60
        gtube("Leg%d" % side, [(side * 0.44, 1.02, -0.12), (x * 1.12, 0.66, 0.0), (x, 0.26, -0.02)], [0.20, 0.155, 0.165], iron, body, 20)
        lib.sphere("Knee%d" % side, 0.195, ash, body, G(x * 1.12, 0.66, 0.02))
        lib.torus("KneeRing%d" % side, 0.198, 0.024, brass, body, G(x * 1.12, 0.66, 0.02), GR(0, 0, side * 0.2), segments=28)
        glathe("Foot%d" % side, [(0.315, 0.0), (0.325, 0.07), (0.25, 0.17), (0.19, 0.32)], ash, body, (x, 0, 0.02), segments=8, smooth_shade=False)
        for toe in range(3):
            a = (toe - 1) * 0.62
            lib.box("Toe%d_%d" % (side, toe), (0.13, 0.17, 0.12), iron, body, G(x + math.sin(a) * 0.33, 0.065, 0.02 + math.cos(a) * 0.34), (0, 0, a), bevel=0.035)
    gtube("Tail", [(0, 1.00, -0.34), (0, 0.50, -0.58), (0, 0.10, -0.62)], [0.19, 0.15, 0.20], iron, body, 18)
    tower = squash(glathe("Tower", [(0.40, 0.66), (0.56, 0.84), (0.60, 1.20), (0.585, 1.90), (0.52, 2.36), (0.36, 2.66), (0.001, 2.72)], black, body, (0, 0, -0.16), segments=40), 0.80)
    for y, r in ((0.82, 0.585), (2.32, 0.565)):
        lib.torus("TowerBand%.2f" % y, r, 0.048, iron, body, G(0, y, -0.16), segments=48).scale = (1, 0.82, 1)
        rivets("TowerRivet%.2f_" % y, [(math.sin((i - 4) * 0.36) * (r + 0.04), y, -0.16 + math.cos((i - 4) * 0.36) * (r + 0.04) * 0.82) for i in range(9)], 0.028, brass, body)
    for side in (-1, 1):
        for rib in range(3):
            a = side * (1.05 + rib * 0.42)
            gtube("Rib%d_%d" % (side, rib), [(math.sin(a) * 0.60, 0.92, -0.16 + math.cos(a) * 0.50), (math.sin(a) * 0.645, 1.50, -0.16 + math.cos(a) * 0.525), (math.sin(a) * 0.585, 2.24, -0.16 + math.cos(a) * 0.48)], [0.036, 0.046, 0.034], iron, body, 12)
    # A window of still light, ringed by the wheel.
    disc("CavityRim", 0.57, 0.16, iron, body, (0, 1.53, 0.295), 0.04, 56)
    disc("CavityGold", 0.505, 0.06, brass, body, (0, 1.53, 0.370), 0.015, 56)
    disc("Cavity", 0.465, 0.04, void, body, (0, 1.53, 0.395), 0.0, 56)
    for index in range(12):
        a = index * TAU / 12
        lib.box("Hour%d" % index, (0.022, 0.02, 0.085 if index % 3 == 0 else 0.05), jade if index % 3 == 0 else brass, body, G(math.sin(a) * 0.405, 1.53 + math.cos(a) * 0.405, 0.418), (0, a, 0), bevel=0.004)
    wheel = lib.empty("Flywheel", body, G(0, 1.53, 0.50))
    lib.torus("WheelRim", 0.330, 0.034, brass, wheel, G(0, 1.53, 0.50), (math.pi / 2, 0, 0), segments=48)
    for index in range(12):
        a = index * TAU / 12
        lib.box("Cog%d" % index, (0.060, 0.060, 0.060), brass, wheel, G(math.sin(a) * 0.378, 1.53 + math.cos(a) * 0.378, 0.50), (0, a, 0), bevel=0.012)
    lib.torus("WheelGlow", 0.250, 0.015, jade, wheel, G(0, 1.53, 0.505), (math.pi / 2, 0, 0), segments=44)
    for index in range(5):
        a = index * TAU / 5
        s, c = math.sin(a), math.cos(a)
        gtube("Spoke%d" % index, [(s * 0.07, 1.53 + c * 0.07, 0.50), (s * 0.20 + c * 0.03, 1.53 + c * 0.20 - s * 0.03, 0.50), (s * 0.32, 1.53 + c * 0.32, 0.50)], [0.032, 0.022, 0.026], iron, wheel, 10)
    disc("Hub", 0.105, 0.10, iron, wheel, (0, 1.53, 0.505), 0.02, 28)
    # The stopped heart: a cut emerald in brass claws.
    gem = lib.lathe("Heart", [(0.001, -0.11), (0.085, -0.02), (0.085, 0.02), (0.001, 0.11)], jade, body, 6, G(0, 1.53, 0.605), smooth_shade=False)
    for side in (-1, 1):
        gtube("Claw%d" % side, [(side * 0.06, 1.53, 0.54), (side * 0.12, 1.53, 0.60), (side * 0.07, 1.53, 0.655)], [0.020, 0.022, 0.008], brass, body, 8)
    for index in range(5):
        x = (index - 2) * 0.12
        lib.box("Vent%d" % index, (0.072, 0.05, 0.085), jade_deep if index % 2 else ember, body, G(x, 0.955 + abs(index - 2) * 0.012, 0.335 - abs(index - 2) * 0.022), bevel=0.014)

    # Head: an iron mask hung between two tuning-fork horns.
    glathe("Neck", [(0.23, 2.62), (0.19, 2.72), (0.17, 2.80)], iron, head, (0, 0, -0.04), segments=26)
    skull = lib.sphere("Skull", 0.235, black, head, G(0, 2.94, 0.0), scale=(0.95, 1.0, 1.10))
    lib.plate("Mask", [(-0.20, 0.17), (-0.09, 0.22), (0.09, 0.22), (0.20, 0.17), (0.185, -0.04), (0.10, -0.22), (0.0, -0.29), (-0.10, -0.22), (-0.185, -0.04)], 0.11, iron, head, G(0, 2.93, 0.195), bevel=0.040)
    for side in (-1, 1):
        lib.plate("Socket%d" % side, [(-0.066, -0.012), (0.056, -0.028), (0.066, 0.018), (-0.056, 0.034)] if side == 1 else [(-0.056, -0.028), (0.066, -0.012), (0.056, 0.034), (-0.066, 0.018)], 0.02, void, head, G(side * 0.088, 2.965, 0.252), bevel=0.003)
        lib.box("Eye%d" % side, (0.085, 0.02, 0.020), jade, head, G(side * 0.088, 2.968, 0.262), GR(0, 0, side * 0.18), bevel=0.005)
        gtube("Tear%d" % side, [(side * 0.095, 2.935, 0.256), (side * 0.090, 2.82, 0.250)], [0.010, 0.003], jade, head, 6)
        gtube("Fork%d" % side, [(side * 0.16, 3.06, 0.0), (side * 0.30, 3.14, -0.01), (side * 0.325, 3.30, 0.0), (side * 0.30, 3.66, 0.03)], [0.066, 0.064, 0.056, 0.044], brass, head, 16)
        glathe("ForkTip%d" % side, [(0.050, 0.0), (0.066, 0.04), (0.052, 0.11), (0.001, 0.19)], jade, head, (side * 0.30, 3.64, 0.03), segments=6, smooth_shade=False)
        for y in (3.30, 3.48):
            lib.torus("ForkBand%d_%.2f" % (side, y), 0.060, 0.015, iron, head, G(side * (0.325 if y < 3.4 else 0.312), y, 0.008), segments=20)
    lib.box("Crest", (0.055, 0.06, 0.30), brass, head, G(0, 3.03, 0.262), bevel=0.018)
    for index in range(4):
        lib.box("Grille%d" % index, (0.018, 0.02, 0.085), void, head, G((index - 1.5) * 0.044, 2.765, 0.253), bevel=0.0)

    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        disc(tag + "Gear", 0.235, 0.12, iron, pivot, (side * 0.74, 2.34, 0.0), 0.03)
        for tooth in range(10):
            a = tooth * TAU / 10
            lib.box("%sTooth%d" % (tag, tooth), (0.075, 0.10, 0.065), brass, pivot, G(side * 0.74 + math.sin(a) * 0.252, 2.34 + math.cos(a) * 0.252, 0.0), (0, a, 0), bevel=0.014)
        disc(tag + "GearHub", 0.12, 0.17, brass, pivot, (side * 0.74, 2.34, 0.0), 0.025)
        disc(tag + "GearGlow", 0.056, 0.03, jade, pivot, (side * 0.74, 2.34, 0.090), 0.006, 20)
        elbow, wrist = (side * 0.99, 1.88, 0.06), (side * 0.97, 1.50, 0.30)
        arm(tag, pivot, (side * 0.80, 2.24, -0.02), elbow, wrist, (0.150, 0.130, 0.150), black, iron)
        lib.torus(tag + "Elbow", 0.142, 0.026, brass, pivot, G(*elbow), GR(0.3, 0, side * 0.3), segments=28)
        fist(tag, pivot, (side * 0.965, 1.43, 0.36), 1.25, iron, side)
    # Left: a pane of stopped time. Right: the striker.
    pane = [(-0.19, -0.40), (0.19, -0.40), (0.25, 0.0), (0.19, 0.40), (-0.19, 0.40), (-0.25, 0.0)]
    lib.plate("PaneFrame", pane, 0.10, brass, left, G(1.00, 1.46, 0.540), (0, 0, 0.12), bevel=0.028)
    lib.plate("Pane", [(x * 0.80, y * 0.86) for x, y in pane], 0.11, jade_deep, left, G(1.002, 1.46, 0.542), (0, 0, 0.12), bevel=0.010)
    for index, (a, long) in enumerate(((0.0, 0.25), (2.0, 0.17))):
        gtube("PaneHand%d" % index, [(1.005, 1.46, 0.610), (1.005 + math.sin(a) * long, 1.46 + math.cos(a) * long, 0.605)], [0.016, 0.005], iron, left, 8)
    disc("PanePin", 0.034, 0.04, brass, left, (1.005, 1.46, 0.610), 0.008, 18)
    gtube("Haft", [(-0.965, 1.78, 0.24), (-0.965, 1.43, 0.42), (-0.965, 0.86, 0.66)], [0.044, 0.052, 0.056], brass, right, 16)
    glathe("Striker", [(0.001, -0.30), (0.15, -0.26), (0.25, -0.12), (0.265, 0.02), (0.20, 0.14), (0.085, 0.21), (0.001, 0.22)], iron, right, (-0.965, 0.82, 0.68), (-0.40, 0, 0), segments=30)
    lib.torus("StrikerBand", 0.262, 0.028, brass, right, G(-0.965, 0.80, 0.69), GR(-0.40, 0, 0), segments=36)
    for index in range(6):
        a = index * TAU / 6
        lib.box("StrikerVent%d" % index, (0.05, 0.05, 0.11), ember, right, G(-0.965 + math.sin(a) * 0.215, 0.69 + 0.08 * math.cos(a), 0.72 + math.cos(a) * 0.205), (0, 0, a), bevel=0.012)
    finish(root, os.path.join(out_dir, "engine.glb"))
    return root


def dross(out_dir):
    """The Dross Saint: a slag press in a ruined halo, pouring what it prays."""
    basalt = lib.material("DarkStone", "#4a434d", 0.92)
    slag = lib.material("Crust0", "#6d5560", 0.92)
    copper = lib.material("Copper", "#c07650", 0.45, 0.75)
    brass = lib.material("Brass", "#cfa05e", 0.36, 0.85)
    iron = lib.material("Iron", "#46414b", 0.5, 0.8)
    void = lib.material("DarkLeather", "#1c151d", 0.95)
    fire = ember_mat()
    hot = lib.material("HotGlow", "#fff0b8", 0.2, 0.0, "#ffc04a", 5.5)
    root, body, head, left, right = rig("DrossSaint", (0, 2.62, 0), (0.60, 2.30, -0.06))
    heavy_legs(body, 0.46, 1.04, iron, basalt, brass, slag, 0.220)
    mass = squash(glathe("Mass", [(0.48, 0.74), (0.66, 1.00), (0.735, 1.48), (0.70, 2.04), (0.58, 2.44), (0.36, 2.64), (0.001, 2.70)], basalt, body, (0, 0, -0.14), segments=44), 0.66)
    lib.displace(lib.subdivide(mass, 1) and mass, 0.045, 0.30)
    for y, r in ((1.00, 0.690), (2.38, 0.640)):
        lib.torus("Band%.2f" % y, r, 0.046, copper, body, G(0, y, -0.14), segments=52).scale = (1, 0.68, 1)
        rivets("BandStud%.2f_" % y, [(math.sin((i - 4) * 0.34) * (r + 0.035), y, -0.14 + math.cos((i - 4) * 0.34) * (r + 0.035) * 0.68) for i in range(9)], 0.030, brass, body)
    # The furnace mouth: a copper arch full of molten slag.
    arch = [(-0.46, -0.58), (0.46, -0.58), (0.46, 0.28), (0.34, 0.50), (0.16, 0.61), (0.0, 0.64), (-0.16, 0.61), (-0.34, 0.50), (-0.46, 0.28)]
    lib.plate("Arch", arch, 0.20, copper, body, G(0.06, 1.66, 0.290), bevel=0.045)
    lib.plate("ArchInner", [(x * 0.86, y * 0.88) for x, y in arch], 0.06, iron, body, G(0.06, 1.66, 0.392), bevel=0.018)
    lib.plate("Throat", [(x * 0.76, y * 0.80) for x, y in arch], 0.04, void, body, G(0.06, 1.66, 0.414), bevel=0.0)
    crucible = lib.empty("Crucible", body, G(0.06, 1.63, 0.46))
    pool = [(-0.335, -0.44), (0.335, -0.44), (0.335, 0.16), (0.22, 0.24), (0.10, 0.17), (-0.03, 0.27), (-0.16, 0.18), (-0.26, 0.23), (-0.335, 0.15)]
    lib.plate("Molten", pool, 0.04, fire, crucible, G(0.06, 1.66, 0.434), bevel=0.0)
    gtube("MoltenEdge", [(0.06 + x, 1.66 + y, 0.455) for x, y in pool[2:]], [0.020] * 7, hot, crucible, 8)
    for index, (x, y, w, h, a) in enumerate(((-0.17, -0.22, 0.20, 0.11, 0.3), (0.15, -0.06, 0.17, 0.10, -0.4), (-0.10, 0.02, 0.13, 0.08, -0.2), (0.18, -0.30, 0.16, 0.09, 0.2))):
        lib.plate("Crust%d" % index, [(-w * 0.5, -h * 0.2), (-w * 0.1, -h * 0.5), (w * 0.5, -h * 0.25), (w * 0.38, h * 0.4), (-w * 0.25, h * 0.5)], 0.03, slag, crucible, G(0.06 + x, 1.66 + y, 0.460), (0, a, 0), bevel=0.010)
    # Slag spills over the lip and has hardened down the front.
    lib.box("Lip", (0.98, 0.26, 0.12), iron, body, G(0.06, 1.075, 0.400), bevel=0.035)
    for index in range(7):
        x = 0.06 + (index - 3) * 0.128
        low = 0.80 - 0.09 * ((index * 3) % 4) * 0.7
        gtube("Drip%d" % index, [(x, 1.15, 0.490), (x, 1.02, 0.555), (x + 0.01, (1.0 + low) * 0.5, 0.550), (x, low, 0.535)], [0.048, 0.054, 0.038, 0.026], fire if index in (1, 4) else slag, body, 12)
        lib.sphere("DripEnd%d" % index, 0.042, hot if index in (1, 4) else slag, body, G(x, low - 0.01, 0.535), segments=12, rings=8)
    for index, (a, y, size) in enumerate(((-1.15, 1.95, 0.19), (-0.95, 1.36, 0.16), (1.05, 2.06, 0.17), (1.20, 1.42, 0.20), (-1.35, 1.66, 0.15), (1.45, 1.76, 0.15))):
        lump = lib.sphere("Lump%d" % index, size, slag, body, G(math.sin(a) * 0.70, y, -0.14 + math.cos(a) * 0.46), scale=(1, 0.8, 0.85), segments=8, rings=6)
        gtube("Seam%d" % index, [(math.sin(a) * 0.80 - 0.06, y - size * 0.75, -0.10 + math.cos(a) * 0.55), (math.sin(a) * 0.80, y - size * 0.95, -0.08 + math.cos(a) * 0.56), (math.sin(a) * 0.80 + 0.06, y - size * 0.7, -0.10 + math.cos(a) * 0.55)], [0.006, 0.018, 0.006], fire, body, 7)

    # A cracked halo of gate-metal behind a hooded iron face.
    for index in range(11):
        if index == 8:
            continue
        a = -2.1 + index * 0.42
        s, c = math.sin(a), math.cos(a)
        long = 0.20 if index % 2 == 0 else 0.12
        lib.plate("Ray%d" % index, [(-0.042, 0.0), (0.042, 0.0), (0.030, long * 0.7), (0.0, long), (-0.030, long * 0.7)], 0.035, brass, head, G(s * 0.440, 2.90 + c * 0.440, -0.17), (0, a, 0), bevel=0.010)
    points = []
    for index in range(25):
        a = -2.25 + index * 0.172
        points.append((math.sin(a) * 0.415, 2.90 + math.cos(a) * 0.415, -0.17))
    gtube("Halo", points, [0.040] * 25, copper, head, 14)
    gtube("HaloGlow", [(x * 0.88, 2.90 + (y - 2.90) * 0.88, z + 0.012) for x, y, z in points], [0.014] * 25, fire, head, 8)
    glathe("Cowl", [(0.30, 2.54), (0.315, 2.68), (0.30, 2.88), (0.22, 3.06), (0.08, 3.17), (0.001, 3.19)], basalt, head, (0, 0, -0.05), segments=34)
    lib.plate("Face", [(-0.19, 0.16), (-0.08, 0.23), (0.08, 0.23), (0.19, 0.16), (0.19, -0.04), (0.12, -0.21), (0.0, -0.27), (-0.12, -0.21), (-0.19, -0.04)], 0.12, iron, head, G(0, 2.82, 0.225), bevel=0.045)
    for side in (-1, 1):
        lib.plate("Socket%d" % side, [(-0.062, -0.020), (0.0, -0.034), (0.062, -0.014), (0.048, 0.022), (-0.05, 0.026)], 0.02, void, head, G(side * 0.085, 2.855, 0.288), (0, side * 0.16, 0), bevel=0.003)
        lib.sphere("Eye%d" % side, 0.024, hot, head, G(side * 0.082, 2.848, 0.296), scale=(1.5, 0.5, 0.8))
        # It weeps slag.
        gtube("Tear%d" % side, [(side * 0.085, 2.835, 0.296), (side * 0.092, 2.74, 0.292), (side * 0.086, 2.62 + 0.03 * side, 0.272)], [0.013, 0.017, 0.006], fire, head, 8)
        gtube("CowlTrim%d" % side, [(side * 0.04, 3.13, 0.135), (side * 0.20, 3.02, 0.180), (side * 0.275, 2.84, 0.185), (side * 0.265, 2.62, 0.185)], [0.024, 0.028, 0.028, 0.024], copper, head, 10)
    for index in range(3):
        lib.box("Grille%d" % index, (0.10 - index * 0.018, 0.02, 0.016), void, head, G(0, 2.695 - index * 0.036, 0.287), bevel=0.0)

    for side, pivot in ((1, left), (-1, right)):
        tag = "Left" if side == 1 else "Right"
        boulder = lib.sphere(tag + "Shoulder", 0.285, basalt, pivot, G(side * 0.79, 2.26, -0.05), scale=(1, 1, 0.92), segments=10, rings=8)
        for index in range(3):
            a = side * (0.5 + index * 0.55)
            lib.sphere("%sLump%d" % (tag, index), 0.125, slag, pivot, G(side * 0.79 + math.sin(a) * 0.20, 2.43 - index * 0.06, -0.05 + math.cos(a) * 0.16), segments=8, rings=6)
        lib.torus(tag + "ShoulderFire", 0.245, 0.022, fire, pivot, G(side * 0.84, 2.11, -0.04), GR(0, 0, side * 0.35), segments=32)
        elbow, wrist = (side * 0.95, 1.86, 0.06), (side * 0.93, 1.54, 0.28)
        arm(tag, pivot, (side * 0.80, 2.18, -0.04), elbow, wrist, (0.175, 0.150, 0.155), iron, copper)
        lib.torus(tag + "Elbow", 0.162, 0.026, brass, pivot, G(*elbow), GR(0.3, 0, side * 0.3), segments=28)
    # Left: a ladle of living slag. Right: the pressing shoe.
    fist("Left", left, (0.92, 1.48, 0.33), 1.15, iron, 1)
    bowl = glathe("Ladle", [(0.001, -0.19), (0.14, -0.17), (0.235, -0.07), (0.265, 0.06), (0.275, 0.09)], basalt, left, (0.90, 1.53, 0.60), segments=32, closed_top=False)
    lib.solidify(bowl, 0.03)
    lib.torus("LadleRim", 0.272, 0.028, brass, left, G(0.90, 1.625, 0.60), segments=36)
    lib.cylinder("LadleFire", 0.245, 0.02, fire, left, G(0.90, 1.595, 0.60), segments=32, bevel=0.0)
    for index in range(4):
        a = index * 1.7 + 0.4
        lib.sphere("LadleBubble%d" % index, 0.052 - index * 0.006, hot, left, G(0.90 + math.sin(a) * 0.13, 1.605, 0.60 + math.cos(a) * 0.13), scale=(1, 1, 0.55), segments=12, rings=8)
    gtube("LadleDrip", [(0.90, 1.62, 0.865), (0.90, 1.54, 0.895), (0.90, 1.38, 0.885)], [0.040, 0.034, 0.012], fire, left, 10)
    lib.empty("SpillLip", left, G(0.90, 1.63, 0.80))
    gtube("Piston", [(-0.93, 1.60, 0.25), (-0.93, 1.34, 0.44)], [0.095, 0.095], brass, right, 18)
    lib.box("Shoe", (0.50, 0.40, 0.26), basalt, right, G(-0.93, 1.20, 0.50), GR(-0.20, 0, 0), bevel=0.06)
    lib.box("ShoeBand", (0.53, 0.43, 0.065), copper, right, G(-0.93, 1.235, 0.493), GR(-0.20, 0, 0), bevel=0.018)
    for index in range(4):
        lib.box("ShoeTooth%d" % index, (0.090, 0.12, 0.12), iron, right, G(-0.93 + (index - 1.5) * 0.122, 1.065, 0.640), GR(-0.20, 0, 0), bevel=0.026)
    for index in range(3):
        lib.box("ShoeVent%d" % index, (0.090, 0.03, 0.055), fire, right, G(-0.93 + (index - 1) * 0.135, 1.165, 0.712), GR(-0.20, 0, 0), bevel=0.012)
    finish(root, os.path.join(out_dir, "dross.glb"))
    return root


def witness(out_dir):
    """The Last Witness: a robed magistrate whose arms are a balance."""
    robe_mat = lib.material("Teal", "#39707a", 0.9)
    robe_dark = lib.material("Midnight", "#1d3340", 0.95)
    stole = lib.material("Parchment", "#cfc4a6", 0.85)
    bone = lib.material("Ceramic", "#e8dec6", 0.5)
    bronze = lib.material("Brass", "#c09a63", 0.38, 0.85)
    void = lib.material("DarkLeather", "#0c1620", 0.95)
    warm = lib.material("AttackGlow", "#ffd9a4", 0.2, 0.0, "#ff9a3c", 4.5)
    cool = lib.material("SkillGlow", "#c6fff2", 0.2, 0.0, "#45d8ba", 4.5)
    root, body, head, left, right = rig("LastWitness", (0, 2.64, 0), (0.48, 2.56, 0.014))
    # Robes that hang to points above the floor.
    robe(body, robe_dark, None, [(0.20, 0.46), (0.34, 0.95), (0.33, 1.50)], 7, 0.80, name="Under")
    for layer, (count, radius, low, high, mat) in enumerate(((13, 0.44, 0.30, 1.55, robe_mat), (10, 0.47, 0.72, 1.70, robe_dark))):
        for index in range(count):
            a = (index + 0.5 * layer) * TAU / count
            s, c = math.sin(a), math.cos(a)
            drop = low + 0.13 * ((index * 5) % 3)
            gtube("Strip%d_%d" % (layer, index), [(s * radius * 0.70, high, c * radius * 0.56), (s * radius * 0.96, (high + drop) * 0.55, c * radius * 0.78), (s * radius * 1.04, drop + 0.22, c * radius * 0.85), (s * radius * 0.92, drop, c * radius * 0.75)],
                  [0.085, 0.118, 0.090, 0.004], mat, body, 9)
    torso = squash(glathe("Torso", [(0.31, 1.40), (0.36, 1.66), (0.46, 2.06), (0.50, 2.28), (0.38, 2.47), (0.16, 2.57), (0.001, 2.58)], robe_mat, body, segments=38), 0.66)
    lib.subdivide(torso, 1)
    for side in (-1, 1):
        lib.plate("Stole%d" % side, [(-0.075, 0.62), (0.075, 0.62), (0.082, -0.50), (0.0, -0.60), (-0.082, -0.50)], 0.035, stole, body, G(side * 0.165, 1.66, 0.325), (0.045, side * -0.07, side * 0.14), bevel=0.012)
        for index in range(4):
            lib.box("StoleBar%d_%d" % (side, index), (0.115, 0.02, 0.016), bronze, body, G(side * (0.190 - index * 0.012), 1.22 + index * 0.072, 0.362 - index * 0.004), (0.045, 0, side * 0.14), bevel=0.004)
        mantle = glathe("Mantle%d" % side, [(0.235, 0.0), (0.225, 0.08), (0.15, 0.16), (0.001, 0.19)], stole, body, (side * 0.38, 2.28, 0.0), (0, 0, -side * 0.40), segments=30, closed_bottom=False)
        lib.solidify(mantle, 0.03)
        lib.torus("MantleRim%d" % side, 0.236, 0.022, bronze, body, G(side * 0.38, 2.285, 0.0), GR(0, 0, -side * 0.40), segments=32)
    lib.plate("Tablet", [(-0.135, -0.24), (0.135, -0.24), (0.135, 0.14), (0.075, 0.22), (0.0, 0.245), (-0.075, 0.22), (-0.135, 0.14)], 0.07, bone, body, G(0, 1.83, 0.370), GR(0.03, 0, 0), bevel=0.020)
    for index in range(5):
        x = (index - 2) * 0.045
        gtube("Tally%d" % index, [(x, 1.70, 0.412), (x, 1.90, 0.406)], [0.008, 0.008], void, body, 6)
    gtube("TallySlash", [(-0.115, 1.72, 0.418), (0.115, 1.89, 0.412)], [0.009, 0.009], warm, body, 6)
    lib.torus("Belt", 0.352, 0.034, bronze, body, G(0, 1.42, 0), segments=40).scale = (1, 0.78, 1)
    glathe("Collar", [(0.17, 2.50), (0.28, 2.57), (0.30, 2.60), (0.16, 2.61)], stole, body, segments=36)
    # The beam rides across the shoulders, behind the neck.
    gtube("Beam", [(-0.54, 2.63, 0.014), (0.0, 2.67, -0.02), (0.54, 2.63, 0.014)], [0.048, 0.062, 0.048], bronze, body, 16)

    cowl = glathe("Cowl", [(0.24, 2.60), (0.30, 2.72), (0.295, 2.92), (0.21, 3.12), (0.08, 3.27), (0.001, 3.31)], robe_mat, head, (0, 0, -0.06), segments=36, arc=TAU * 0.74, rotation=(0, math.pi, 0), closed_bottom=False)
    lib.solidify(cowl, 0.035)
    lib.subdivide(cowl, 1)
    lib.sphere("CowlShade", 0.235, void, head, G(0, 2.86, -0.05), scale=(1, 0.9, 1.2))
    mask = lib.sphere("Mask", 0.175, bone, head, G(0, 2.85, 0.085), scale=(0.88, 0.70, 1.32), segments=34, rings=22)
    # A blindfold with one lit slit: it only sees what was done.
    band = lib.torus("Blindfold", 0.158, 0.034, robe_dark, head, G(0, 2.90, 0.080), segments=36)
    band.scale = (0.96, 0.78, 1.35)
    lib.box("Slit", (0.16, 0.02, 0.014), cool, head, G(0, 2.902, 0.226), bevel=0.004)
    gtube("Nose", [(0, 2.865, 0.205), (0, 2.80, 0.222), (0, 2.785, 0.204)], [0.009, 0.015, 0.009], bone, head, 8)
    gtube("Mouth", [(-0.042, 2.722, 0.180), (0, 2.728, 0.190), (0.042, 2.722, 0.180)], [0.004, 0.007, 0.004], void, head, 6)
    gtube("Finial", [(0, 3.28, -0.06), (0, 3.36, -0.06), (0, 3.50, -0.06)], [0.030, 0.042, 0.003], bronze, head, 10)
    for side in (-1, 1):
        gtube("CowlTrim%d" % side, [(0.0, 3.17, 0.105), (side * 0.15, 3.05, 0.170), (side * 0.215, 2.88, 0.165), (side * 0.185, 2.67, 0.150)], [0.018, 0.020, 0.020, 0.016], bronze, head, 10)
        gtube("BandTail%d" % side, [(side * 0.06, 2.90, -0.32), (side * 0.12, 2.62, -0.40), (side * 0.10, 2.30, -0.42)], [0.026, 0.036, 0.006], robe_dark, head, 8)

    for side, pivot, light, tag in ((1, left, warm, "Left"), (-1, right, cool, "Right")):
        tip = Vector((side * 0.93, 2.60, 0.014))
        pan = Vector((side * 0.80, 1.64, 0.13))
        gtube(tag + "Beam", [(side * 0.48, 2.63, 0.014), (side * 0.72, 2.655, 0.014), tuple(tip)], [0.052, 0.046, 0.034], bronze, pivot, 14)
        # A bone hand grips the beam from inside a wide sleeve.
        sleeve = glathe(tag + "Sleeve", [(0.16, -0.30), (0.14, -0.10), (0.11, 0.06)], robe_mat, pivot, (side * 0.56, 2.42, 0.10), (0, 0, side * 0.25), segments=26, closed_bottom=False)
        fist(tag, pivot, (side * 0.62, 2.60, 0.075), 0.72, bone, side)
        facing_ring(tag + "TipRing", 0.050, 0.014, bronze, pivot, (tip.x, tip.y - 0.055, 0.014))
        for chain in range(3):
            a = chain * TAU / 3 + 0.5
            end = pan + Vector((math.sin(a) * 0.285, 0.015, math.cos(a) * 0.285))
            start = tip - Vector((0, 0.10, 0))
            for link in range(11):
                at = start.lerp(end, (link + 0.5) / 11)
                ring = lib.torus("%sLink%d_%d" % (tag, chain, link), 0.026, 0.008, bronze, pivot, G(*at), (math.pi / 2, 0, link * 1.57 + a), segments=10, sides=6)
                ring.scale = (0.8, 1.6, 1.0)
        bowl = glathe(tag + "Bowl", [(0.001, -0.22), (0.10, -0.20), (0.22, -0.12), (0.29, 0.0)], bronze, pivot, tuple(pan), segments=34, closed_top=False)
        lib.solidify(bowl, 0.022)
        lib.torus(tag + "BowlRim", 0.290, 0.022, bone, pivot, G(*pan), segments=38)
        gtube(tag + "BowlDrop", [tuple(pan + Vector((0, -0.20, 0))), tuple(pan + Vector((0, -0.28, 0))), tuple(pan + Vector((0, -0.38, 0)))], [0.030, 0.042, 0.003], bone, pivot, 10)
        lib.cylinder(tag + "Bed", 0.262, 0.02, void, pivot, G(pan.x, pan.y - 0.03, pan.z), segments=32, bevel=0.0)
        evidence = lib.empty("Evidence", pivot, G(pan.x, pan.y + 0.02, pan.z + 0.06))
        if side == 1:
            # Attacks weigh as a broken blade.
            lib.plate("Blade", [(-0.045, -0.02), (0.045, -0.02), (0.040, 0.20), (0.010, 0.25), (-0.005, 0.20), (-0.040, 0.23)], 0.028, light, evidence, G(pan.x, pan.y + 0.03, pan.z + 0.04), (0, 0.25, 0), bevel=0.008)
            lib.box("Guard", (0.17, 0.05, 0.035), light, evidence, G(pan.x - 0.012, pan.y + 0.015, pan.z + 0.04), (0, 0.25, 0), bevel=0.012)
        else:
            # Skills weigh as a sealed scroll.
            lib.cylinder("Scroll", 0.050, 0.28, light, evidence, G(pan.x, pan.y + 0.06, pan.z + 0.04), (0, math.pi / 2 - 0.25, 0.2), segments=18)
            lib.cylinder("Scroll2", 0.042, 0.22, light, evidence, G(pan.x + 0.02, pan.y + 0.15, pan.z + 0.02), (0, math.pi / 2 + 0.2, -0.3), segments=18)
    finish(root, os.path.join(out_dir, "witness.glb"))
    return root


BUILDERS = {"lockwarden": lockwarden, "sluiceheart": sluiceheart, "engine": engine, "dross": dross, "witness": witness}


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out_dir = args[0]
    preview_dir = args[1] if len(args) > 1 else ""
    os.makedirs(out_dir, exist_ok=True)
    for name in args[2:] or list(BUILDERS):
        lib.reset_scene()
        root = BUILDERS[name](out_dir)
        if preview_dir:
            preview(root, os.path.join(preview_dir, name + ".png"), 3.2)


if __name__ == "__main__":
    main()
