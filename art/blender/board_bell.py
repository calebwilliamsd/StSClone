"""Render the Bellkeeper's Bell for the combat screen's hero panel.

Usage:
  /home/claude/bpyenv/bin/python art/blender/board_bell.py -- <output dir> [part ...]

Parts (each a transparent PNG, painted like the card pictures):
  bell_frame   the belfry: posts, beam and the sill with three empty Peal sockets (464x336)
  bell_bell    the bell itself on its yoke, same framing, so Godot can swing it (464x336)
  bell_lit     the same bell warmed from inside, shown when the Bell is about to ring (464x336)
  bell_peal_brass, bell_peal_silver, bell_peal_gold   the Peal tokens (96x96)

The frame and bell share one camera, so the layers line up pixel for pixel. The script
prints the pixel positions Godot needs (socket centres and the bell's hanging point).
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
from card_motifs import Scene, ball, box, ring, tube, flat, soften  # noqa: E402

WIDE, TALL = 464, 336
TOKEN = 96
PIVOT = (0.0, 0.0, 2.34)
SOCKETS = [(-0.78, -0.36, 0.30), (0.0, -0.36, 0.25), (0.78, -0.36, 0.30)]
TONES = {
    # metal colour, roughness, enamel glow colour, glow edge
    "brass": ("#c8693a", 0.32, "#ff7a3a", "#e0300c"),
    "silver": ("#dfe6ee", 0.18, "#7ff0e0", "#20b8a8"),
    "gold": ("#f2c24a", 0.2, "#ffe07a", "#ff9e14"),
}


def scene_setup(width, height, samples):
    lib.render_settings(width, height, samples)
    scene = bpy.context.scene
    scene.render.film_transparent = True
    scene.view_settings.look = "None"
    scene.view_settings.view_transform = "Khronos PBR Neutral"
    scene.view_settings.exposure = -0.1
    image = scene.render.image_settings
    image.file_format = "PNG"
    image.color_mode = "RGBA"
    image.color_depth = "8"


def paint(size):
    """card_art.painterly(), but it keeps the render's own alpha so the piece sits on the panel."""
    scene = bpy.context.scene
    tree = bpy.data.node_groups.new("Paint", "CompositorNodeTree")
    scene.compositing_node_group = tree
    tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    source = tree.nodes.new("CompositorNodeRLayers")
    glare = tree.nodes.new("CompositorNodeGlare")
    for name, value in (("Type", "Bloom"), ("Threshold", 0.95), ("Strength", 0.3), ("Size", 0.5), ("Saturation", 1.0)):
        if name in glare.inputs:
            glare.inputs[name].default_value = value
    kuwahara = tree.nodes.new("CompositorNodeKuwahara")
    for name, value in (("Size", size), ("Uniformity", 4), ("Sharpness", 0.7), ("Eccentricity", 1.0)):
        if name in kuwahara.inputs:
            kuwahara.inputs[name].default_value = value
    keep = tree.nodes.new("CompositorNodeSetAlpha")
    keep.inputs["Type"].default_value = "Replace Alpha"
    output = tree.nodes.new("NodeGroupOutput")
    tree.links.new(source.outputs["Image"], glare.inputs["Image"])
    tree.links.new(glare.outputs["Image"], kuwahara.inputs["Image"])
    tree.links.new(kuwahara.outputs["Image"], keep.inputs["Image"])
    tree.links.new(source.outputs["Alpha"], keep.inputs["Alpha"])
    tree.links.new(keep.outputs["Image"], output.inputs[0])


def lights(target=(0, 0, 1.2)):
    lib.world_color("#1a1622", 0.3)
    lib.light("AREA", (2.8, -3.8, 3.6), 820, "#ffe0bc", 3.0, target)
    lib.light("AREA", (-3.6, -2.0, 2.2), 520, "#9ad6ff", 3.0, target)
    lib.light("AREA", (-1.2, 2.2, 3.4), 420, "#ffb060", 2.5, (0, 0, 1.6))
    lib.light("AREA", (0.0, -3.0, -0.6), 120, "#ffe6c0", 3.0, (0, 0, 0.6))


def grained(name, light, dark, scale=3.0, stretch=(1, 1, 1), roughness=0.72, bump=0.25):
    """Wood with a wavy grain and a little bump, so beams read as carved oak and not plastic."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    tree = mat.node_tree
    bsdf = tree.nodes["Principled BSDF"]
    coords = tree.nodes.new("ShaderNodeTexCoord")
    mapping = tree.nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = stretch
    wave = tree.nodes.new("ShaderNodeTexWave")
    wave.inputs["Scale"].default_value = scale
    wave.inputs["Distortion"].default_value = 6.0
    wave.inputs["Detail"].default_value = 3.0
    ramp = tree.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*lib.srgb(dark), 1)
    ramp.color_ramp.elements[1].color = (*lib.srgb(light), 1)
    bumper = tree.nodes.new("ShaderNodeBump")
    bumper.inputs["Strength"].default_value = bump
    tree.links.new(coords.outputs["Object"], mapping.inputs["Vector"])
    tree.links.new(mapping.outputs["Vector"], wave.inputs["Vector"])
    tree.links.new(wave.outputs["Factor"], ramp.inputs[0])
    tree.links.new(ramp.outputs[0], bsdf.inputs["Base Color"])
    tree.links.new(wave.outputs["Factor"], bumper.inputs["Height"])
    tree.links.new(bumper.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def masonry(name):
    """Dark violet stone blocks like the combat room's walls."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    tree = mat.node_tree
    bsdf = tree.nodes["Principled BSDF"]
    coords = tree.nodes.new("ShaderNodeTexCoord")
    brick = tree.nodes.new("ShaderNodeTexBrick")
    brick.inputs["Color1"].default_value = (*lib.srgb("#3c3350"), 1)
    brick.inputs["Color2"].default_value = (*lib.srgb("#2a2438"), 1)
    brick.inputs["Mortar"].default_value = (*lib.srgb("#120f18"), 1)
    brick.inputs["Scale"].default_value = 1.5
    brick.inputs["Mortar Size"].default_value = 0.025
    brick.inputs["Brick Width"].default_value = 0.6
    brick.inputs["Row Height"].default_value = 0.3
    noise = tree.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 6.0
    mix = tree.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs[0].default_value = 0.45
    bumper = tree.nodes.new("ShaderNodeBump")
    bumper.inputs["Strength"].default_value = 0.6
    upright = tree.nodes.new("ShaderNodeMapping")
    upright.inputs["Rotation"].default_value = (math.pi / 2, 0, 0)
    tree.links.new(coords.outputs["Object"], upright.inputs["Vector"])
    tree.links.new(upright.outputs["Vector"], brick.inputs["Vector"])
    tree.links.new(coords.outputs["Object"], noise.inputs["Vector"])
    tree.links.new(brick.outputs["Color"], mix.inputs[6])
    tree.links.new(noise.outputs["Color"], mix.inputs[7])
    tree.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    tree.links.new(brick.outputs["Factor"], bumper.inputs["Height"])
    tree.links.new(bumper.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.92
    return mat


def main_camera():
    return lib.camera(Vector((0.0, -6.4, 1.32)), Vector((0.0, 0.0, 1.32)), 50)


def pixel(cam, point, width, height):
    x, y, _ = world_to_camera_view(bpy.context.scene, cam, Vector(point))
    return round(x * width, 1), round((1.0 - y) * height, 1)


# --- The belfry --------------------------------------------------------------

def frame(s):
    m = s.m
    m["oak"] = grained("Oak", "#7c5534", "#4a2e1c", 2.5, (1, 1, 0.25))
    m["oak_dark"] = grained("OakDark", "#5a3a24", "#2e1c12", 2.5, (0.25, 1, 1))
    m["oak_beam"] = grained("OakBeam", "#7c5534", "#4a2e1c", 2.5, (0.25, 1, 1))
    m["socket"] = lib.material("Socket", "#2c2018", 0.45, 0.85)
    m["patina"] = lib.material("Patina", "#47423a", 0.42, 0.8)
    m["wall"] = masonry("Wall")
    # The back wall of the belfry, so the bell hangs in an opening and not on the panel.
    wall = box(s, (3.36, 0.2, 2.4), "wall", (0, 0.55, 1.25), bevel=0.0)
    lib.displace(wall, 0.02, 0.3)
    for side in (-1, 1):
        x = side * 1.78
        post = box(s, (0.26, 0.26, 2.9), "oak", (x, 0.1, 1.07), bevel=0.04)
        lib.displace(post, 0.012, 0.15)
        # Iron straps and rivets.
        for z in (2.2, 0.55):
            box(s, (0.3, 0.3, 0.09), "iron", (x, 0.1, z), bevel=0.015)
            for dx in (-0.08, 0.08):
                ball(s, 0.025, "brass", (x + dx, -0.06, z), segments=10)
        # Knee braces from the post to the beam.
        tube(s, [(x, 0.1, 1.86), (x - side * 0.5, 0.1, 2.38)], 0.075, "oak_dark", 6)
        # Stone footing.
        box(s, (0.46, 0.46, 0.3), "stone", (x, 0.1, -0.33), bevel=0.05)
    beam = box(s, (4.1, 0.3, 0.3), "oak_beam", (0, 0.1, 2.58), bevel=0.05)
    lib.displace(beam, 0.01, 0.15)
    box(s, (4.3, 0.42, 0.1), "oak_dark", (0, 0.1, 2.78), bevel=0.03)
    for x in (-1.2, -0.6, 0.6, 1.2):
        ball(s, 0.03, "brass", (x, -0.07, 2.58), segments=10)
    # The bearing the bell hangs from.
    box(s, (0.34, 0.36, 0.14), "iron", (PIVOT[0], 0.0, 2.42), bevel=0.03)
    ring(s, 0.07, 0.025, "brass", (PIVOT[0], -0.19, PIVOT[2]))
    # The sill with the three Peal sockets.
    sill = box(s, (3.3, 0.5, 0.36), "oak_beam", (0, 0.0, 0.22), bevel=0.05)
    lib.displace(sill, 0.008, 0.2)
    plate_outline = soften([(-1.22, -0.2), (1.22, -0.2), (1.3, 0.12), (1.0, 0.44), (0, 0.38), (-1.0, 0.44), (-1.3, 0.12)], 6)
    flat(s, plate_outline, 0.05, "patina", (0, -0.27, 0.02), bevel=0.015)
    for x, y, z in SOCKETS:
        lib.lathe(s.name("Cup"), [(0.2, 0.0), (0.17, -0.04), (0.1, -0.07), (0.001, -0.075)], m["socket"], None, 32,
                  (x, y - 0.02, z), (math.pi / 2, 0, 0))
        ring(s, 0.215, 0.035, "brass", (x, y - 0.03, z))
        for a in range(8):
            angle = math.tau * a / 8 + math.pi / 8
            ball(s, 0.018, "gold", (x + math.cos(angle) * 0.29, y - 0.02, z + math.sin(angle) * 0.29), segments=8)


# --- The bell ----------------------------------------------------------------

def bell(s, lit=False):
    m = s.m
    bronze = lib.material("BellBronze", "#b98250", 0.34, 0.92)
    if lit:
        bsdf = bronze.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Emission Color"].default_value = (*lib.srgb("#ff8a20"), 1.0)
        bsdf.inputs["Emission Strength"].default_value = 0.5
    m["bell_bronze"] = bronze
    m["oak_dark"] = lib.material("OakDark", "#4e3220", 0.75)
    px, py, pz = PIVOT
    # Yoke and straps.
    box(s, (0.72, 0.3, 0.16), "oak_dark", (px, py, pz - 0.04), bevel=0.04)
    for side in (-1, 1):
        box(s, (0.05, 0.32, 0.34), "iron", (px + side * 0.17, py, pz - 0.2), bevel=0.01)
    radius, height = 0.66, 1.2
    mouth = pz - 0.18 - height
    card_art.bell_at({**m, "bell": bronze}, (px, py, mouth), radius, height, (0, 0, 0), "bell")
    # Raised mouldings on the waist and a band of small studs.
    for q, r, w in ((0.33, 0.86, 0.022), (0.38, 0.84, 0.016), (0.8, 0.69, 0.02)):
        ring(s, radius * r, radius * w, "gold" if q < 0.5 else "brass", (px, py, mouth + height * q), (0, 0, 0))
    for a in range(14):
        angle = -math.pi * 0.5 + (a - 6.5) * 0.19
        ball(s, 0.022, "gold", (px + math.cos(angle) * radius * 0.82, py + math.sin(angle) * radius * 0.82, mouth + height * 0.355), segments=8)
    # Clapper.
    tube(s, [(px, py, mouth + height * 0.85), (px, py, mouth + 0.02)], 0.035, "iron", 8)
    ball(s, 0.12, "iron", (px, py, mouth - 0.04), segments=16)
    if lit:
        warm = lib.material("BellHeart", "#ffcf80", 0.4, 0.0, "#ffa040", 9.0)
        m["bell_heart"] = warm
        ball(s, 0.07, "bell_heart", (px, py - 0.25, mouth + 0.1), segments=12)
        lib.light("POINT", (px, py, mouth + 0.3), 420, "#ff9a30", 0.25)
        lib.light("POINT", (px, py - 1.0, mouth - 0.25), 40, "#ffa040", 0.4)


def render_main(part, out_dir):
    lib.reset_scene()
    s = Scene("board_bell", "bell", "p")
    lights()
    cam = main_camera()
    if part == "bell_frame":
        frame(s)
    else:
        bell(s, lit=part == "bell_lit")
    scene_setup(WIDE, TALL, 128)
    paint(6)
    bpy.context.scene.render.filepath = os.path.join(out_dir, part + ".png")
    bpy.ops.render.render(write_still=True)
    print("PIVOT px", pixel(cam, PIVOT, WIDE, TALL))
    for index, point in enumerate(SOCKETS):
        print("SOCKET%d px" % index, pixel(cam, point, WIDE, TALL))
    print("MOUTH px", pixel(cam, (PIVOT[0], PIVOT[1], PIVOT[2] - 1.38), WIDE, TALL))


# --- Peal tokens ---------------------------------------------------------------

def bell_outline(scale):
    half = [(0.0, 0.62), (0.16, 0.6), (0.27, 0.48), (0.3, 0.2), (0.36, -0.12), (0.5, -0.3), (0.52, -0.4)]
    points = [(x * scale, z * scale) for x, z in half]
    return points + [(-x, z) for x, z in reversed(points)]


def render_token(tone, out_dir):
    lib.reset_scene()
    s = Scene("board_bell_" + tone, "bell", "p")
    color, rough, glow, edge = TONES[tone]
    metal = lib.material("Token" + tone, color, rough, 1.0)
    enamel = lib.material("Enamel" + tone, glow, 0.3, 0.0, glow, 3.0)
    from card_motifs import embers
    embers(enamel, glow, edge, 2.6)
    s.m["metal"], s.m["enamel"] = metal, enamel
    lib.world_color("#20180f", 0.6)
    lib.light("AREA", (1.5, -3.0, 2.2), 260, "#fff0dc", 2.0, (0, 0, 0))
    lib.light("AREA", (-2.4, -1.5, -1.0), 120, glow, 2.0, (0, 0, 0))
    lib.light("AREA", (0, 2.0, 1.0), 120, "#ffffff", 2.0, (0, 0, 0))
    cam_data = bpy.data.cameras.new("TokenCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 1.22
    cam = bpy.data.objects.new("TokenCam", cam_data)
    bpy.context.scene.collection.objects.link(cam)
    cam.location = (0, -5, 0)
    lib.look_at(cam, (0, 0, 0))
    bpy.context.scene.camera = cam
    # A medallion: metal disc, a glowing enamel ring, a raised bell in the middle.
    lib.cylinder("Disc", 0.47, 0.12, metal, None, (0, 0, 0), (math.pi / 2, 0, 0), segments=48, bevel=0.03)
    lib.torus("Rim", 0.47, 0.045, metal, None, (0, -0.06, 0), (math.pi / 2, 0, 0), 48, 10)
    lib.torus("Enamel", 0.36, 0.05, enamel, None, (0, -0.07, 0), (math.pi / 2, 0, 0), 48, 10)
    lib.plate("Relief", bell_outline(0.42), 0.08, metal, None, (0, -0.09, 0.0), bevel=0.02)
    ball(s, 0.045, "metal", (0, -0.12, -0.21), segments=12)
    ball(s, 0.03, "metal", (0, -0.12, 0.3), segments=10)
    scene_setup(TOKEN * 2, TOKEN * 2, 64)
    paint(2)
    path = os.path.join(out_dir, "bell_peal_%s.png" % tone)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    # Render at twice the size, then shrink for clean edges.
    image = bpy.data.images.load(path)
    image.scale(TOKEN, TOKEN)
    image.save()


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out_dir = args[0]
    os.makedirs(out_dir, exist_ok=True)
    parts = args[1:] or ["bell_frame", "bell_bell", "bell_lit", "bell_peal_brass", "bell_peal_silver", "bell_peal_gold"]
    for part in parts:
        if part.startswith("bell_peal_"):
            render_token(part[len("bell_peal_"):], out_dir)
        else:
            render_main(part, out_dir)
        print("PART OK", part, flush=True)


if __name__ == "__main__":
    main()
