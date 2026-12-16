"""Render the Starreader's Orrery board piece and its tokens.

Usage:
  /home/claude/bpyenv/bin/python art/blender/board_orrery.py -- <output dir> [picture ...]

The piece is a brass orrery on a dark wooden plinth: a glowing sun on a column,
three orbit tracks and three brass cups where the face-up cards sit. The planets
themselves are separate tokens (one per card type) so the game can move them
between cups. Everything is seen through an orthographic camera, so the orbit
tracks are exact ellipses; render() prints where the sun and cups land in panel
pixels for board_orrery.gd.

Pictures (transparent PNG, painted with the same Kuwahara finish as the cards):
  orrery_base.png           464x360  the orrery itself
  orrery_planet_<kind>.png   96x96   attack, skill, power, other (status or curse)
  orrery_star_lit.png        64x64   a lit Constellation star
  orrery_star_dim.png        64x64   an unlit star, pale so the game can tint it
  orrery_eclipse.png        192x192  a dark disc with a gold corona
  orrery_top.png             96x96   the brass ring that marks the top card
"""
import math
import os
import sys

sys.path.append(os.path.dirname(__file__))
import bpy  # noqa: E402
from bpy_extras.object_utils import world_to_camera_view  # noqa: E402
from mathutils import Vector  # noqa: E402

import lib  # noqa: E402
import card_art  # noqa: E402
from card_motifs import Scene, ball, ring, tube, spin, rays, star  # noqa: E402

# Panel size of the piece (the art is rendered at twice this).
PANEL = (232, 180)
ELEVATION = math.radians(30)
ORTHO = 2.62
SUN = Vector((0, 0, 1.02))
TRACKS = (.58, .9, 1.2)
# Cups for the face-up cards, top card first: (track, angle in degrees; -90 faces the viewer).
CUPS = ((2, -154), (1, -90), (2, -26))


def finish(path, size, paint=7, bloom=.35, exposure=-.2):
    """Render with a transparent background, bloom and the painted filter, keeping the alpha crisp."""
    scene = bpy.context.scene
    lib.render_settings(size[0], size[1], 64)
    scene.render.film_transparent = True
    scene.view_settings.look = "None"
    scene.view_settings.view_transform = "Khronos PBR Neutral"
    scene.view_settings.exposure = exposure
    tree = bpy.data.node_groups.new("Paint", "CompositorNodeTree")
    scene.compositing_node_group = tree
    tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    source = tree.nodes.new("CompositorNodeRLayers")
    glare = tree.nodes.new("CompositorNodeGlare")
    for name, value in (("Type", "Bloom"), ("Threshold", .9), ("Strength", bloom), ("Size", .5), ("Saturation", 1.0)):
        if name in glare.inputs:
            glare.inputs[name].default_value = value
    kuwahara = tree.nodes.new("CompositorNodeKuwahara")
    for name, value in (("Size", paint), ("Uniformity", 4), ("Sharpness", .6), ("Eccentricity", 1.0)):
        if name in kuwahara.inputs:
            kuwahara.inputs[name].default_value = value
    alpha = tree.nodes.new("CompositorNodeSetAlpha")
    if "Type" in alpha.inputs:
        alpha.inputs["Type"].default_value = "Replace Alpha"
    elif hasattr(alpha, "mode"):
        alpha.mode = "REPLACE_ALPHA"
    output = tree.nodes.new("NodeGroupOutput")
    tree.links.new(source.outputs["Image"], glare.inputs["Image"])
    tree.links.new(glare.outputs["Image"], kuwahara.inputs["Image"])
    tree.links.new(kuwahara.outputs["Image"], alpha.inputs["Image"])
    tree.links.new(source.outputs["Alpha"], alpha.inputs["Alpha"])
    tree.links.new(alpha.outputs["Image"], output.inputs[0])
    image = scene.render.image_settings
    image.file_format = "PNG"
    image.color_mode = "RGBA"
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def ortho_camera(target, scale, elevation=ELEVATION):
    look = Vector((0, math.cos(elevation), -math.sin(elevation)))
    cam = lib.camera(tuple(Vector(target) - look * 12), tuple(target), 50)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = scale
    cam.data.clip_end = 40
    return cam


def on_track(track, degrees, z=None):
    r, a = TRACKS[track], math.radians(degrees)
    return Vector((math.cos(a) * r, math.sin(a) * r, SUN.z if z is None else z))


def panel_point(cam, point):
    p = world_to_camera_view(bpy.context.scene, cam, Vector(point))
    return round(p.x * PANEL[0], 1), round((1 - p.y) * PANEL[1], 1)


def materials(s):
    m = s.m
    m["walnut"] = lib.material("Walnut", "#4a2c1c", .55)
    m["walnut_dark"] = lib.material("WalnutDark", "#2a1810", .6)
    m["enamel"] = lib.material("Enamel", "#121638", .55, 0, "#22307a", .1)
    m["brass_bright"] = lib.material("BrassBright", "#f0c870", .22, 1.0)
    m["moonstone"] = lib.material("Moonstone", "#d8dcef", .6, 0, "#aeb8ff", .6)
    # The sun: a hot core whose rim falls to deep orange, like the cards' embers.
    sun = lib.material("OrrerySun", "#2a1200", .6, 0, "#ffa020", 2.2)
    tree = sun.node_tree
    shader = tree.nodes["Principled BSDF"]
    facing, ramp = tree.nodes.new("ShaderNodeLayerWeight"), tree.nodes.new("ShaderNodeValToRGB")
    facing.inputs["Blend"].default_value = .4
    ramp.color_ramp.elements[0].color = (*lib.srgb("#ffa828"), 1)
    ramp.color_ramp.elements[1].position = .6
    ramp.color_ramp.elements[1].color = (*lib.srgb("#e8580c"), 1)
    tree.links.new(facing.outputs["Facing"], ramp.inputs[0])
    tree.links.new(ramp.outputs[0], shader.inputs["Emission Color"])
    m["sun"] = sun


def render_base(out):
    lib.reset_scene()
    s = Scene("orrery_board", "star", "p")
    materials(s)
    # The camera is aimed below the sun so the sun sits in the upper half and the plinth fits.
    cam = ortho_camera(SUN + Vector((0, 0, -.32)), ORTHO)
    bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = PANEL[0] * 2, PANEL[1] * 2
    lib.world_color("#141028", .4)

    # Plinth: a turned walnut drum with a brass band and an enamel top set with gold stars.
    spin(s, [(0, 0), (.47, 0), (.49, .04), (.44, .08), (.39, .11), (.37, .2), (.41, .24), (.41, .28), (0, .28)], "walnut", sides=64)
    ring(s, .405, .018, "brass", (0, 0, .265), (0, 0, 0), 64)
    ring(s, .468, .015, "brass", (0, 0, .05), (0, 0, 0), 64)
    lib.cylinder("Enamel", .38, .02, s.m["enamel"], None, (0, 0, .285), segments=64)
    for i in range(10):
        a = math.tau * i / 10
        star(s, (math.cos(a) * .31, math.sin(a) * .31, .298), .03, 4 if i % 2 else 5, "gold", .01, .4, a)
    # Column with turned knots, rising to a hub just under the sun.
    spin(s, [(.1, .28), (.08, .36), (.045, .42), (.04, .6), (.065, .63), (.04, .66), (.035, .82), (.07, .84), (.07, .88), (0, .9)], "brass", sides=32)
    ball(s, .055, "brass_bright", (0, 0, .63))
    # Spokes from the hub out to the tracks, leaving the cups clear.
    for degrees in (38, 142, -122, -58):
        a = math.radians(degrees)
        tip = Vector((math.cos(a) * TRACKS[2], math.sin(a) * TRACKS[2], SUN.z))
        tube(s, [(0, 0, .86), tip * .3 + Vector((0, 0, .65)), tip], [.016, .012, .01], "brass", 8)
    # Orbit tracks, with small brass studs on the outer one.
    for index, r in enumerate(TRACKS):
        ring(s, r, .02 if index == 2 else .016, "brass", tuple(SUN), (0, 0, 0), 96)
    for i in range(24):
        a = math.tau * i / 24
        ball(s, .018, "brass_bright", (math.cos(a) * TRACKS[2], math.sin(a) * TRACKS[2], SUN.z + .01), segments=8)
    # A small moon rides the inner track, behind the sun.
    moon_at = on_track(0, 128)
    ball(s, .075, "moonstone", tuple(moon_at), segments=24)
    tube(s, [(0, 0, .86), moon_at + Vector((0, 0, -.08)), moon_at], [.008, .008, .006], "brass", 6)
    # Cups where the face-up cards sit, each on a short stem from its track.
    for track, degrees in CUPS:
        at = on_track(track, degrees)
        spin(s, [(.0, -.05), (.05, -.05), (.1, -.01), (.11, .0), (.09, .0), (.0, -.03)], "brass_bright", at=tuple(at), sides=32)
        ring(s, .105, .012, "brass", tuple(at), (0, 0, 0), 32)
    # The sun, its armillary band and a short corona.
    ball(s, .2, "sun", tuple(SUN), segments=48)
    ring(s, .29, .012, "brass_bright", tuple(SUN), (math.radians(70), 0, math.radians(30)), 64)
    ring(s, .29, .012, "brass_bright", tuple(SUN), (math.radians(70), 0, math.radians(-30)), 64)
    look = Vector((0, math.cos(ELEVATION), -math.sin(ELEVATION)))
    side, up = Vector((1, 0, 0)), Vector((0, math.sin(ELEVATION), math.cos(ELEVATION)))
    for i in range(16):
        a = math.tau * i / 16 + .1
        d = side * math.cos(a) + up * math.sin(a)
        reach = .44 if i % 2 == 0 else .35
        tube(s, [SUN - look * .05 + d * .25, SUN - look * .05 + d * reach], [.022, .002], "gold_glow", 6)
    lib.light("POINT", tuple(SUN + Vector((0, -.1, 0))), 160, "#ffc060", .25)

    # Lights: warm key from the upper left, a violet rim from behind, a cool fill from the right.
    lib.light("AREA", (-2.6, -3.2, 3.6), 900, "#ffe2b8", 3.0, (0, 0, .8))
    lib.light("AREA", (2.4, 2.8, 2.8), 1100, "#9070ff", 2.5, (0, 0, .8))
    lib.light("AREA", (3.0, -2.0, 1.2), 350, "#8fb8ff", 2.0, (0, 0, .6))

    bpy.context.view_layer.update()
    print("SUN", panel_point(cam, SUN))
    for index, r in enumerate(TRACKS):
        centre = panel_point(cam, SUN)
        right, front = panel_point(cam, on_track(index, 0)), panel_point(cam, on_track(index, -90))
        print("TRACK %d rx %.1f ry %.1f centre %s" % (index, right[0] - centre[0], front[1] - centre[1], centre))
    for track, degrees in CUPS:
        print("CUP", track, degrees, panel_point(cam, on_track(track, degrees)))
    print("PLINTH FRONT", panel_point(cam, (0, -.6, .1)))
    finish(os.path.join(out, "orrery_base.png"), (PANEL[0] * 2, PANEL[1] * 2))


def token_stage(scale, key="#fff0dc"):
    lib.world_color("#101020", .3)
    cam = ortho_camera((0, 0, 0), scale, 0)
    lib.light("AREA", (-2.5, -3.0, 2.5), 700, key, 2.5, (0, 0, 0))
    lib.light("AREA", (2.5, 2.0, 1.5), 500, "#9a80ff", 2.0, (0, 0, 0))
    return cam


PLANETS = {
    # kind: (light, dark, glow)
    "attack": ("#ff7a5a", "#a8241c", "#ff5030"),
    "skill": ("#7ff0dc", "#127a78", "#30e0c8"),
    "power": ("#ffe08a", "#c07a1a", "#ffc040"),
    "other": ("#b0a4c8", "#4a4060", "#8a7ab0"),
}


def planet_material(kind):
    light, dark, glow = PLANETS[kind]
    mat = lib.material("Planet" + kind, light, .55)
    tree = mat.node_tree
    shader = tree.nodes["Principled BSDF"]
    place, wave, noise, ramp = (tree.nodes.new(n) for n in ("ShaderNodeTexCoord", "ShaderNodeTexWave", "ShaderNodeTexNoise", "ShaderNodeValToRGB"))
    wave.wave_type = "BANDS"
    wave.bands_direction = "Z"
    wave.inputs["Scale"].default_value = 1.6
    wave.inputs["Distortion"].default_value = 2.2
    wave.inputs["Detail"].default_value = 3.0
    noise.inputs["Scale"].default_value = 1.4
    tree.links.new(place.outputs["Object"], noise.inputs["Vector"])
    tree.links.new(noise.outputs["Color"], wave.inputs["Vector"])
    ramp.color_ramp.elements[0].color = (*lib.srgb(dark), 1)
    ramp.color_ramp.elements[1].color = (*lib.srgb(light), 1)
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = .25, .8
    tree.links.new(wave.outputs["Fac"], ramp.inputs[0])
    tree.links.new(ramp.outputs[0], shader.inputs["Base Color"])
    # A glowing atmosphere at the rim keeps the colour readable on a dark panel.
    facing = tree.nodes.new("ShaderNodeLayerWeight")
    facing.inputs["Blend"].default_value = .25
    tree.links.new(facing.outputs["Fresnel"], shader.inputs["Emission Strength"])
    shader.inputs["Emission Color"].default_value = (*lib.srgb(glow), 1)
    return mat


def render_planet(out, kind):
    lib.reset_scene()
    s = Scene("orrery_planet_" + kind, "star", "p")
    token_stage(2.7)
    mat = planet_material(kind)
    body = lib.sphere("Planet", .92, mat, None, (0, 0, 0), (.35, .2, 0), segments=48, rings=24)
    if kind == "other":
        lib.displace(body, .06, .25)
    if kind == "power":
        # A tilted ring, so the Power planet reads by shape as well as colour.
        disc = lib.lathe("PlanetRing", [(1.12, 0), (1.3, 0)], s.m["gold"], None, 64, (0, 0, 0), (math.radians(16), math.radians(-20), 0),
                         closed_top=False, closed_bottom=False)
        lib.solidify(disc, .03)
    if kind == "skill":
        ball(s, .16, "silver", (.95, -.4, .72), segments=20)
    if kind == "attack":
        # A small comet trail streaming off the back, so Attack reads by shape too.
        for i in range(5):
            y = .55 - i * .18
            tube(s, [(-.55, .6, y), (-1.3, .8, y + .15)], [.08, .005], "red_glow", 6)
    finish(os.path.join(out, "orrery_planet_%s.png" % kind), (96, 96), paint=3, bloom=.25)


def render_star(out, lit):
    lib.reset_scene()
    s = Scene("orrery_star", "star", "p")
    token_stage(2.3)
    if lit:
        star(s, (0, 0, 0), .95, 5, "gold_glow", .2, .45, 0)
        for i in range(4):
            a = math.pi / 4 + i * math.pi / 2
            tube(s, [(math.cos(a) * .5, -.1, math.sin(a) * .5), (math.cos(a) * 1.1, -.1, math.sin(a) * 1.1)], [.04, .002], "spark", 6)
    else:
        s.m["pale"] = lib.material("PaleStar", "#e8ecf8", .35, .6, "#ffffff", .5)
        star(s, (0, 0, 0), .85, 5, "pale", .16, .45, 0)
    finish(os.path.join(out, "orrery_star_%s.png" % ("lit" if lit else "dim")), (64, 64), paint=2, bloom=.3 if lit else .1)


def render_eclipse(out):
    lib.reset_scene()
    s = Scene("orrery_eclipse", "star", "p")
    token_stage(3.2)
    s.m["corona"] = lib.material("Corona", "#ffd07a", .3, 0, "#ffb030", 6.0)
    lib.sphere("Disc", .78, s.m["coal"], None, (0, -.3, 0), (0, 0, 0), (1, .2, 1), 64, 32)
    ring(s, .82, .06, "corona", (0, 0, 0), (math.pi / 2, 0, 0), 96)
    for i in range(24):
        a = math.tau * i / 24 + .05
        reach = 1.45 if i % 2 == 0 else 1.15
        tube(s, [(math.cos(a) * .86, .1, math.sin(a) * .86), (math.cos(a) * reach, .1, math.sin(a) * reach)], [.05, .002], "gold_glow", 6)
    finish(os.path.join(out, "orrery_eclipse.png"), (192, 192), paint=4, bloom=.45)


def render_top(out):
    lib.reset_scene()
    s = Scene("orrery_top", "star", "p")
    token_stage(2.6)
    ring(s, 1.02, .07, "brass", (0, 0, 0), (math.pi / 2, 0, 0), 96)
    ring(s, .9, .02, "gold_glow", (0, -.02, 0), (math.pi / 2, 0, 0), 96)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        ball(s, .07, "gold", (math.cos(a) * 1.02, -.06, math.sin(a) * 1.02), segments=12)
    star(s, (0, -.1, 1.12), .2, 5, "gold_glow", .06, .45, 0)
    finish(os.path.join(out, "orrery_top.png"), (96, 96), paint=2, bloom=.3)


JOBS = {
    "base": render_base,
    "planet_attack": lambda out: render_planet(out, "attack"),
    "planet_skill": lambda out: render_planet(out, "skill"),
    "planet_power": lambda out: render_planet(out, "power"),
    "planet_other": lambda out: render_planet(out, "other"),
    "star_lit": lambda out: render_star(out, True),
    "star_dim": lambda out: render_star(out, False),
    "eclipse": render_eclipse,
    "top": render_top,
}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    out = args[0]
    os.makedirs(out, exist_ok=True)
    for name in (args[1:] or list(JOBS)):
        JOBS[name](out)
        print("RENDERED", name, flush=True)


if __name__ == "__main__":
    main()
