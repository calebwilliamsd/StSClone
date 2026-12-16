"""Render the Mothbinder's Chrysalis board piece.

Usage:
  /home/claude/bpyenv/bin/python art/blender/board_chrysalis.py -- <output dir> [picture ...]

Pictures (transparent PNGs):
  chrysalis_branch.png      464x336  a twisted branch on a moonlit wash, three silk threads hanging
  chrysalis_<form>.png      96x144   a hanging cocoon: fresh, quick, heavy, ghost, dream
  chrysalis_silk.png        96x96    a skein of silk on a little spool (the Silk counter)
  chrysalis_moth.png        96x96    a pale moth seen from above (flies out of a hatching cocoon)

The branch is drawn through an orthographic camera at 50 px per unit in the 232x168 panel
slot (100 px per unit in the file), so the thread ends land on exact panel points:
x = 50, 116, 182 and y = 50. board_chrysalis.gd hangs the cocoons from those points.
"""
import math
import os
import random
import sys

sys.path.append(os.path.dirname(__file__))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import lib  # noqa: E402
import card_art  # noqa: E402
from card_motifs import Scene, embers, soften, flat, tube, ball, spin, ring  # noqa: E402

# Panel slot 232x168 at 50 px a unit: x from -2.32 to 2.32, z from -1.68 to 1.68.
UNIT = 50.0
SPOTS_X = (50, 116, 182)
SPOT_Y = 50


def panel_to_world(px, py):
    return (px / UNIT - 2.32, 1.68 - py / UNIT)


def setup(width, height, ortho, samples=48, center=(0, 0)):
    scene = bpy.context.scene
    lib.render_settings(width, height, samples)
    scene.render.film_transparent = True
    image = scene.render.image_settings
    image.file_format = "PNG"
    image.color_mode = "RGBA"
    image.color_depth = "8"
    scene.view_settings.look = "None"
    scene.view_settings.view_transform = "Khronos PBR Neutral"
    scene.view_settings.exposure = -.15
    data = bpy.data.cameras.new("Camera")
    data.type = "ORTHO"
    data.ortho_scale = ortho
    cam = bpy.data.objects.new("Camera", data)
    bpy.context.scene.collection.objects.link(cam)
    cam.location = (center[0], -10, center[1])
    cam.rotation_euler = (math.pi / 2, 0, 0)
    scene.camera = cam
    world = bpy.data.worlds.new("World")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (*lib.srgb("#1a1430"), 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = .35
    scene.world = world


def lights(center=(0, 0), scale=1.0, key="#ffe6c8", rim="#b88cff"):
    cx, cz = center
    lib.light("AREA", (cx - 3 * scale, -4 * scale, cz + 3.5 * scale), 900 * scale * scale, key, 3 * scale, Vector((cx, 0, cz)))
    lib.light("AREA", (cx + 3.5 * scale, 1.5 * scale, cz + 1 * scale), 700 * scale * scale, rim, 2.5 * scale, Vector((cx, 0, cz)))
    lib.light("AREA", (cx, -3 * scale, cz - 3 * scale), 220 * scale * scale, "#8fa8ff", 3 * scale, Vector((cx, 0, cz)))


def paint(size=6):
    """The card pictures' painted finish (Kuwahara), keeping the render's own alpha."""
    scene = bpy.context.scene
    tree = bpy.data.node_groups.new("Paint", "CompositorNodeTree")
    scene.compositing_node_group = tree
    tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    render = tree.nodes.new("CompositorNodeRLayers")
    glare = tree.nodes.new("CompositorNodeGlare")
    for name, value in (("Type", "Bloom"), ("Threshold", .85), ("Strength", .35), ("Size", .5), ("Saturation", 1.0)):
        if name in glare.inputs:
            glare.inputs[name].default_value = value
    kuwahara = tree.nodes.new("CompositorNodeKuwahara")
    for name, value in (("Size", size), ("Uniformity", 4), ("Sharpness", 0.6), ("Eccentricity", 1.0)):
        if name in kuwahara.inputs:
            kuwahara.inputs[name].default_value = value
    alpha = tree.nodes.new("CompositorNodeSetAlpha")
    if "Type" in alpha.inputs:
        alpha.inputs["Type"].default_value = "Replace Alpha"
    output = tree.nodes.new("NodeGroupOutput")
    tree.links.new(render.outputs["Image"], glare.inputs["Image"])
    tree.links.new(glare.outputs["Image"], kuwahara.inputs["Image"])
    tree.links.new(kuwahara.outputs["Image"], alpha.inputs["Image"])
    tree.links.new(render.outputs["Alpha"], alpha.inputs["Alpha"])
    tree.links.new(alpha.outputs["Image"], output.inputs[0])


def shoot(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def wash_material(name, inner, outer, center_alpha=.85, mottle=True, stretch=(1.0, 1.0)):
    """An emissive plane that fades to clear at its edges, like a painted vignette."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    tree = mat.node_tree
    tree.nodes.clear()
    out = tree.nodes.new("ShaderNodeOutputMaterial")
    mix = tree.nodes.new("ShaderNodeMixShader")
    clear = tree.nodes.new("ShaderNodeBsdfTransparent")
    glow = tree.nodes.new("ShaderNodeEmission")
    glow.inputs["Strength"].default_value = 1.0
    coords = tree.nodes.new("ShaderNodeTexCoord")
    squash = tree.nodes.new("ShaderNodeVectorMath")
    squash.operation = "MULTIPLY"
    squash.inputs[1].default_value = (1 / stretch[0], 1.0, 1 / stretch[1])
    length = tree.nodes.new("ShaderNodeVectorMath")
    length.operation = "LENGTH"
    fade = tree.nodes.new("ShaderNodeValToRGB")
    fade.color_ramp.interpolation = "EASE"
    fade.color_ramp.elements[0].position = 0.0
    fade.color_ramp.elements[0].color = (center_alpha,) * 3 + (1,)
    fade.color_ramp.elements[1].position = 1.0
    fade.color_ramp.elements[1].color = (0, 0, 0, 1)
    tree.links.new(coords.outputs["Object"], squash.inputs[0])
    tree.links.new(squash.outputs[0], length.inputs[0])
    tree.links.new(length.outputs["Value"], fade.inputs[0])
    tint = tree.nodes.new("ShaderNodeValToRGB")
    tint.color_ramp.elements[0].color = (*lib.srgb(inner), 1)
    tint.color_ramp.elements[1].color = (*lib.srgb(outer), 1)
    if mottle:
        noise = tree.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = .9
        noise.inputs["Detail"].default_value = 5
        noise.inputs["Distortion"].default_value = 1.4
        tree.links.new(coords.outputs["Object"], noise.inputs["Vector"])
        blend = tree.nodes.new("ShaderNodeMath")
        blend.operation = "MULTIPLY_ADD"
        blend.inputs[1].default_value = .55
        tree.links.new(length.outputs["Value"], blend.inputs[0])
        tree.links.new(noise.outputs[0], blend.inputs[2])
        scaled = tree.nodes.new("ShaderNodeMath")
        scaled.operation = "MULTIPLY"
        scaled.inputs[1].default_value = .7
        tree.links.new(noise.outputs[0], scaled.inputs[0])
        tree.links.new(blend.outputs[0], tint.inputs[0])
    else:
        tree.links.new(length.outputs["Value"], tint.inputs[0])
    tree.links.new(tint.outputs[0], glow.inputs["Color"])
    tree.links.new(fade.outputs[0], mix.inputs[0])
    tree.links.new(clear.outputs[0], mix.inputs[1])
    tree.links.new(glow.outputs[0], mix.inputs[2])
    tree.links.new(mix.outputs[0], out.inputs["Surface"])
    return mat


def plane(name, mat, at, size):
    obj = lib.box(name, (size[0], .01, size[1]), mat, None, at, bevel=0)
    return obj


def materials(s):
    m = s.m
    m["bark"] = lib.material("Bark", "#3e2c24", .85)
    m["bark_light"] = lib.material("BarkLight", "#6a5040", .8)
    m["bark_dark"] = lib.material("BarkDark", "#2a1e1a", .9)
    m["leaf_vein"] = lib.material("LeafVein", "#a8c070", .7)
    m["moss"] = lib.material("Moss", "#5f7a3a", .9)
    m["leaf"] = lib.material("Leaf", "#58783e", .65)
    m["leaf_dry"] = lib.material("LeafDry", "#a0703e", .7)
    m["thread"] = lib.material("Thread", "#f4ecdc", .4, 0.0, "#f4e8d0", .6)
    return m


# --- The branch --------------------------------------------------------------

def limb_y(px):
    """Panel y of the limb's centre line at panel x: in from the top-left corner, a slow sag, a lifted tip."""
    rise = max(0.0, (26 - px) / 38) ** 1.6
    return 29 + 3.2 * math.sin(px * .028 + .4) - 6 * max(0.0, (px - 150) / 80) ** 1.4 - 34 * rise


def limb_radius(t):
    return .2 * (1 - t) ** 1.2 + .045 + .012 * math.sin(t * 29)


def branch(s):
    rng = random.Random(11)
    points, radii = [], []
    for i in range(41):
        t = i / 40
        px = -16 + t * 244
        x, z = panel_to_world(px, limb_y(px))
        points.append((x, .25, z))
        radii.append(limb_radius(t))
    limb = tube(s, points, radii, "bark", 16)
    lib.subdivide(limb, 1)
    lib.displace(limb, .03, .1, 3)
    # Twisted grain: thin strands winding slowly round the limb.
    for phase, mat, width in ((0.0, "bark_light", .26), (2.1, "bark", .3), (4.2, "bark_dark", .22)):
        strand, sr = [], []
        for i in range(140):
            t = i / 139
            k = t * 40
            a, b = int(k), min(int(k) + 1, 40)
            f = k - a
            centre = Vector(points[a]).lerp(Vector(points[b]), f)
            r = radii[a] * (1 - f) + radii[b] * f
            twist = t * math.tau * 2.6 + phase + .5 * math.sin(t * 11)
            strand.append((centre.x, centre.y - math.sin(twist) * r * .85, centre.z + math.cos(twist) * r * .85))
            sr.append(r * width * (.7 + .3 * math.sin(t * 17 + phase)) + .006)
        tube(s, strand, sr, mat, 8)
    # Twigs with leaves: one rising off the top, one at the tip, one hanging below the left end.
    for px, ex, ey, leaves in ((82, 98, 6, 3), (150, 166, 4, 2), (214, 232, 6, 3), (24, 14, 46, 2)):
        a, b = panel_to_world(px, limb_y(px)), panel_to_world(ex, ey)
        mid = ((a[0] + b[0]) / 2 + .06, (a[1] + b[1]) / 2 + .04)
        tube(s, [(a[0], .3, a[1]), (mid[0], .32, mid[1]), (b[0], .34, b[1])], [.05, .03, .012], "bark", 8)
        for q in range(leaves):
            angle = math.atan2(b[1] - a[1], b[0] - a[0]) + rng.uniform(-1.0, 1.0)
            leaf(s, (b[0] + rng.uniform(-.12, .06), .22 - q * .02, b[1] + rng.uniform(-.08, .08)), rng.uniform(.26, .36), angle,
                 "leaf_dry" if q == leaves - 1 and px > 200 else "leaf")
    # A little moss along the top of the limb.
    for px in (6, 40, 64, 128, 176):
        x, z = panel_to_world(px, limb_y(px) - 6)
        for _ in range(4):
            ball(s, rng.uniform(.03, .05), "moss", (x + rng.uniform(-.12, .12), .1, z + rng.uniform(-.02, .04)), (1.2, 1, .6), segments=10)


def leaf(s, at, size, angle, mat):
    """A leaf in the picture plane, pointing along `angle`, with a pale midrib."""
    outline = soften([(0, 0), (.3, .2), (.75, .2), (1.0, 0), (.75, -.17), (.3, -.18)], 4)
    pts = [(a * size, b * size) for a, b in outline]
    flat(s, pts, .015, mat, at, (0, -angle, 0), .006)
    rib = [(at[0] + math.cos(angle) * size * q / 6, at[1] - .015, at[2] + math.sin(angle) * size * q / 6) for q in range(6)]
    tube(s, rib, [.008, .007, .006, .005, .004, .002], "leaf_vein", 4)


def threads(s):
    """A silk thread from the limb down to each hanging spot, with a knot of silk at the end."""
    for px in SPOTS_X:
        t = (px + 16) / 244
        under = limb_y(px) + limb_radius(t) * UNIT * .7
        top = panel_to_world(px + 1.5, under)
        end = panel_to_world(px, SPOT_Y)
        tube(s, [(top[0], -.05, top[1]), ((top[0] + end[0]) / 2 + .01, -.1, (top[1] + end[1]) / 2), (end[0], -.1, end[1] + .03)], [.02, .014, .014], "thread", 6)
        # A small wad of silk where the thread holds the bark.
        for dx, dz, r in ((0, 0, .032), (-.03, .015, .022), (.03, .01, .02)):
            ball(s, r, "silk", (top[0] + dx, .02, top[1] + dz + .03), (1.3, 1, .8), segments=12)
        ball(s, .03, "thread", (end[0], -.1, end[1] + .01), (1, 1, 1.4), segments=10)


def backdrop(s):
    wash = wash_material("Wash", "#8a6cc0", "#1c1838", .8, True, (2.5, 1.65))
    plane("Wash", wash, (0, 3.0, -.2), (5.2, 3.8))
    # A pale moonlit glow behind the hanging spots.
    glow = wash_material("Moonlit", "#d8c4f4", "#5a4090", .22, True, (1.8, .95))
    plane("Moonlit", glow, (0, 2.8, -.15), (4.4, 2.4))
    rng = random.Random(5)
    for _ in range(10):
        px, py = rng.uniform(14, 218), rng.uniform(60, 160)
        a = panel_to_world(px, py)
        ball(s, rng.uniform(.012, .022), "soft", (a[0], -.3, a[1]), segments=8)


def render_branch(out):
    lib.reset_scene()
    s = Scene("chrysalis_branch", "moth", "s")
    materials(s)
    setup(464, 336, 4.64, 56)
    lights()
    # A cool light from behind and above, so the dark bark keeps a lit edge against the wash.
    lib.light("AREA", (0, 3.5, 3.5), 500, "#c8a8ff", 4, Vector((0, 0, 1.1)))
    backdrop(s)
    branch(s)
    threads(s)
    paint(5)
    shoot(os.path.join(out, "chrysalis_branch.png"))


# --- Cocoons -----------------------------------------------------------------

FORMS = {
    # body colour, roughness, glow colour, glow strength, size, plumpness, loose threads
    "fresh": ("#efe6d4", .5, None, 0, .78, 1.0, True),
    "quick": ("#cfe88a", .45, "#c8f070", .9, .9, .92, False),
    "heavy": ("#d49a40", .4, "#ffb840", .7, 1.0, 1.32, False),
    "ghost": ("#8e9ce0", .25, "#7a8ce8", .5, 1.0, 1.05, False),
    "dream": ("#24163a", .6, "#ff4a8a", 2.4, .97, 1.12, False),
}


def cocoon_profile(size, plump):
    """(radius, height) pairs: a long oval, fuller near the top, tapering to a blunt tail below."""
    points = []
    for i in range(49):
        t = i / 48
        h = -.95 + t * 1.87
        r = .44 * plump * math.sin(math.pi * t) ** .6 * (.78 + .3 * t) * (1 - .35 * max(0.0, t - .84) / .16)
        points.append((max(.01, r) * size, h * size))
    return points


def profile_radius(profile, h):
    for (r0, h0), (r1, h1) in zip(profile, profile[1:]):
        if h0 <= h <= h1:
            return r0 + (r1 - r0) * (h - h0) / (h1 - h0)
    return 0.0


def silk_bump(mat, strength):
    """Fine wound-silk ridges in the surface, the way a real cocoon is laid down in strands."""
    tree = mat.node_tree
    bsdf = tree.nodes.get("Principled BSDF")
    wave = tree.nodes.new("ShaderNodeTexWave")
    wave.wave_type = "BANDS"
    wave.bands_direction = "Z"
    wave.inputs["Scale"].default_value = 9.0
    wave.inputs["Distortion"].default_value = 7.0
    wave.inputs["Detail"].default_value = 3.0
    noise = tree.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 18.0
    mix = tree.nodes.new("ShaderNodeMath")
    mix.operation = "MULTIPLY_ADD"
    mix.inputs[1].default_value = .6
    tree.links.new(wave.outputs["Fac"], mix.inputs[0])
    tree.links.new(noise.outputs["Fac"], mix.inputs[2])
    bump = tree.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = .35 * strength / 2
    bump.inputs["Distance"].default_value = .02
    tree.links.new(mix.outputs[0], bump.inputs["Height"])
    tree.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    if "Sheen Weight" in bsdf.inputs:
        bsdf.inputs["Sheen Weight"].default_value = .6


def cocoon_body(s, form):
    color, rough, glow, strength, size, plump, loose = FORMS[form]
    if form == "ghost":
        mat = lib.material("Ghost", color, rough, 0.0, glow, strength)
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Coat Weight"].default_value = .8
    elif form == "dream":
        mat = lib.material("Body" + form, color, rough)
    else:
        mat = lib.material("Body" + form, color, rough, 0.0, glow, strength * .25 if glow else 0)
    s.m["body"] = mat
    band = lib.material("Band" + form, "#6a4a8a" if form == "dream" else color, rough + .1, 0.0,
                        None if form == "dream" else glow, strength * .6 if glow and form != "dream" else 0)
    s.m["band"] = band
    # Hangs from z = 1.0 (the thread knot); the body runs down to about z = -0.95.
    profile = cocoon_profile(size, plump)
    body = spin(s, profile, "body", (0, 0, 0), 64, wobble=lambda a, h: .012 * math.sin(h * 26 + a * 3) + .008 * math.sin(a * 7))
    silk_bump(mat, 1.6 if form != "heavy" else 2.2)
    top = .92 * size
    tube(s, [(0, 0, top - .04), (.01, 0, 1.3)], [.03, .02], "thread", 6)
    # Silk wound round the body in a loose helix.
    turns, coils = 4.5 if form != "heavy" else 6, []
    radii = []
    for i in range(160):
        t = i / 159
        h = -.82 * size + t * 1.6 * size
        r = profile_radius(profile, h)
        a = t * turns * math.tau
        r += .006
        coils.append((math.cos(a) * r, math.sin(a) * r, h))
        radii.append(.016 if form != "heavy" else .024)
    tube(s, coils, radii, "band", 6)
    if loose:
        rng = random.Random(3)
        for q in range(3):
            pts = []
            for i in range(24):
                t = i / 23
                a = t * math.tau * 1.3 + q * 2.1
                r = .5 * size + .12 * math.sin(t * 9 + q)
                pts.append((math.cos(a) * r, math.sin(a) * r * .6 - .2, -.5 * size + t * 1.1 * size + rng.uniform(-.02, .02)))
            tube(s, pts, .008, "thread", 5)
    if form == "ghost":
        # A moth already formed, glowing through the silk: a soft see-through shape just in front of the body.
        inner = lib.material("GhostMoth", "#f4f8ff", .4, 0.0, "#dceaff", 4.0)
        s.m["ghost_moth"] = inner
        mix = inner.node_tree.nodes.get("Principled BSDF")
        mix.inputs["Alpha"].default_value = .5
        front = -max(r for r, _ in profile) - .02
        for side in (-1, 1):
            for outline in ([(0, .05), (.25, .4), (.55, .55), (.62, .38), (.5, .1), (0, -.05)],
                            [(0, -.05), (.35, -.08), (.42, -.3), (.25, -.5), (0, -.35)]):
                pts = [(side * a * size * .6, b * size * .78 + .06) for a, b in soften(outline, 4)]
                flat(s, pts if side > 0 else pts[::-1], .01, "ghost_moth", (0, front, 0), (0, 0, 0), .003)
        ball(s, .05 * size, "ghost_moth", (0, front, -.02 * size), (1, .6, 2.4), segments=12)
    if form == "dream":
        # Veins of stolen light under a dark shell.
        vein = lib.material("DreamVein", "#ff5a9a", .4, 0.0, "#ff3a7a", 9.0)
        s.m["vein"] = vein
        rng = random.Random(9)
        for q in range(6):
            a0 = -1.5 + q * .55 + rng.uniform(-.1, .1)
            pts, rs = [], []
            for i in range(14):
                t = i / 13
                hh = (-.7 + t * 1.25 + rng.uniform(-.02, .02)) * size
                a = a0 + .35 * math.sin(t * 5 + q * 1.3)
                rr = profile_radius(profile, hh) + .004
                pts.append((math.sin(a) * rr, -math.cos(a) * rr, hh))
                rs.append(.004 + .014 * math.sin(math.pi * t))
            tube(s, pts, rs, "vein", 5)
    if glow and form != "ghost":
        lib.light("POINT", (0, -1.2, 0), 25 * strength, glow, .4)
    return body


def render_cocoon(form, out):
    lib.reset_scene()
    s = Scene("chrysalis_" + form, "moth", "s")
    materials(s)
    # 96x144 at 2:3; the frame spans x -0.9..0.9 and z -1.45..1.25 (the thread reaches the top edge).
    setup(96, 144, 2.7, 160, (0, -.1))
    lights((0, 0), .6, "#fff0dc", "#c09cff" if form != "dream" else "#ff6aa0")
    cocoon_body(s, form)
    paint(2)
    shoot(os.path.join(out, "chrysalis_%s.png" % form))


# --- Small pictures ------------------------------------------------------------

def render_silk(out):
    lib.reset_scene()
    s = Scene("chrysalis_silk", "moth", "s")
    materials(s)
    setup(96, 96, 1.9, 96)
    lights((0, 0), .55)
    # An upright spool tipped towards the viewer, so both wooden ends read as discs.
    tip = .42

    def at(z):
        return (0, -math.sin(tip) * z, math.cos(tip) * z)
    for dz in (-.55, .55):
        lib.cylinder(s.name("End"), .58, .14, s.m["wood"], None, at(dz), (tip, 0, 0), bevel=.04)
    lib.cylinder(s.name("Core"), .2, 1.1, s.m["dark_wood"], None, at(0), (tip, 0, 0), bevel=0)
    skein = lib.material("Skein", "#f4ead8", .45, 0.0, "#ffeed8", .45)
    s.m["skein"] = skein
    silk_bump(skein, 1.2)
    for i in range(14):
        h = -.44 + i * .068
        ring(s, .4 + .02 * math.sin(i * 1.7), .062, "skein", at(h), (tip, 0, 0), 32)
    lead = [(.42 + .1 * math.sin(q * .5) + .02 * q, -.25 - .01 * q, -.05 - .055 * q) for q in range(17)]
    tube(s, lead, [.026 - .001 * q for q in range(17)], "skein", 6)
    lib.light("POINT", (-.4, -1.2, .4), 30, "#ffe0c0", .4)
    paint(2)
    shoot(os.path.join(out, "chrysalis_silk.png"))


def render_moth(out):
    lib.reset_scene()
    s = Scene("chrysalis_moth", "moth", "s")
    materials(s)
    setup(96, 96, 2.6, 40)
    lights((0, 0), .6, "#fff4e0", "#c8f070")
    wing = lib.material("MothWing", "#f0e8f8", .5, 0.0, "#e8f8c0", .8)
    s.m["wing"] = wing
    for side in (-1, 1):
        for outline in ([(0, .1), (.35, .62), (.95, .95), (1.2, .7), (1.05, .25), (.6, -.05), (0, -.08)],
                        [(0, -.02), (.55, -.1), (.85, -.4), (.7, -.85), (.4, -.95), (.12, -.5)]):
            pts = [(side * a, b) for a, b in soften(outline)]
            flat(s, pts if side > 0 else pts[::-1], .03, "wing", (0, 0, 0), (0, 0, 0), .008)
        for a, b, r in ((.75, .5, .15), (.5, -.5, .1)):
            ball(s, r, "glow", (side * a, -.05, b), (1, .2, 1), segments=16)
        tube(s, [(side * .04, -.05, .28), (side * .2, -.1, .6), (side * .45, -.1, .78)], [.025, .018, .008], "silk", 6)
    ball(s, .15, "bone", (0, -.05, .12), (1, 1, 1.4))
    ball(s, .12, "leather", (0, -.05, -.3), (1, 1, 2.4))
    paint(2)
    shoot(os.path.join(out, "chrysalis_moth.png"))


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out = args[0]
    os.makedirs(out, exist_ok=True)
    wanted = args[1:] or ["branch", "fresh", "quick", "heavy", "ghost", "dream", "silk", "moth"]
    for name in wanted:
        if name == "branch":
            render_branch(out)
        elif name in FORMS:
            render_cocoon(name, out)
        elif name == "silk":
            render_silk(out)
        elif name == "moth":
            render_moth(out)
        print("BOARD OK", name, flush=True)


if __name__ == "__main__":
    main()
