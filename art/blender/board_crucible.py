"""Render the Glasswright's Crucible board piece and its token pictures.

Usage:
  /home/claude/bpyenv/bin/python art/blender/board_crucible.py -- <output dir> [part ...]

The piece is a brick glass furnace seen from the front. Its arched mouth glows with a
crucible of molten glass inside; ten firebricks ring the arch as the Heat gauge; three
stained-glass lancets above the arch are the furnace's red, blue and gold tints; and a
small rack beside it holds the blowpipes whose gathers are the Fuses left.

The base picture shows everything cold. Each token picture is the same scene rendered
with one part lit and every other object held out, cropped to that part, so it sits
exactly over the base picture in Godot. The crops' places are printed at the end as a
GDScript table for scripts/board_crucible.gd.

Parts: base, heat (the ten arch bricks), panes, gathers, blast, flare. With no parts
given, all of them are rendered. The mouth's glow as Heat builds is drawn in Godot.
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
import card_motifs as cm  # noqa: E402

WIDTH, HEIGHT = 464, 336
SAMPLES = 64
PREFIX = "crucible_"

# The arch of the furnace mouth: its centre, inner and outer radius, and the sill.
ARCH_Z = 0.80
ARCH_IN = 0.46
ARCH_OUT = 0.76
SILL = 0.34
FACE_Y = -0.62  # front face of the brick facade
HEAT_STEPS = 10
# Lit arch bricks warm from deep orange at the first step to white-hot at the last.
HEAT_COLORS = ["#ff5a14", "#ff6618", "#ff741c", "#ff8420", "#ff9426", "#ffa42e", "#ffb43a", "#ffc44c", "#ffd468", "#fff0b8"]
HEAT_EDGES = ["#b01e00", "#b82400", "#c02a00", "#c83200", "#d03c00", "#d84800", "#e05400", "#e86200", "#f07000", "#ff9a30"]
PANES = (("red", -0.40, "#ff1e14", "#7a0c10"), ("blue", 0.0, "#2a78ff", "#0a1f5a"), ("gold", 0.40, "#ffae10", "#6a4208"))
GATHERS = [(1.60, 1.22), (1.86, 1.30), (2.12, 1.22)]


# --- Materials ------------------------------------------------------------

def brick_material(name, light, dark, mortar, scale=4.2, bump=0.35, soot=(0.9, 2.4)):
    """Fired brick laid in courses on the XZ plane, with sunken mortar, sooted darker towards the top."""
    mat = lib.material(name, light, 0.92)
    tree = mat.node_tree
    nodes, links = tree.nodes, tree.links
    shader = nodes["Principled BSDF"]
    coords = nodes.new("ShaderNodeTexCoord")
    mapping = nodes.new("ShaderNodeMapping")
    mapping.inputs["Rotation"].default_value = (math.pi / 2, 0, 0)
    bricks = nodes.new("ShaderNodeTexBrick")
    bricks.inputs["Color1"].default_value = (*lib.srgb(light), 1)
    bricks.inputs["Color2"].default_value = (*lib.srgb(dark), 1)
    bricks.inputs["Mortar"].default_value = (*lib.srgb(mortar), 1)
    bricks.inputs["Scale"].default_value = scale
    bricks.inputs["Mortar Size"].default_value = 0.018
    bricks.inputs["Brick Width"].default_value = 0.5
    bricks.inputs["Row Height"].default_value = 0.22
    bricks.offset = 0.5
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 9.0
    mix = nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 0.35
    bumper = nodes.new("ShaderNodeBump")
    bumper.inputs["Strength"].default_value = bump
    links.new(coords.outputs["Object"], mapping.inputs["Vector"])
    links.new(mapping.outputs["Vector"], bricks.inputs["Vector"])
    links.new(mapping.outputs["Vector"], noise.inputs["Vector"])
    links.new(bricks.outputs["Color"], mix.inputs["A"])
    links.new(noise.outputs["Color"], mix.inputs["B"])
    split = nodes.new("ShaderNodeSeparateXYZ")
    rise = nodes.new("ShaderNodeMapRange")
    rise.inputs["From Min"].default_value, rise.inputs["From Max"].default_value = soot
    rise.inputs["To Min"].default_value, rise.inputs["To Max"].default_value = 0.0, 0.78
    sooted = nodes.new("ShaderNodeMix")
    sooted.data_type = "RGBA"
    sooted.blend_type = "MIX"
    sooted.inputs["B"].default_value = (*lib.srgb("#1c1210"), 1)
    links.new(coords.outputs["Object"], split.inputs["Vector"])
    links.new(split.outputs["Z"], rise.inputs["Value"])
    links.new(rise.outputs["Result"], sooted.inputs["Factor"])
    links.new(mix.outputs["Result"], sooted.inputs["A"])
    links.new(sooted.outputs["Result"], shader.inputs["Base Color"])
    links.new(bricks.outputs["Fac"], bumper.inputs["Height"])
    links.new(bumper.outputs["Normal"], shader.inputs["Normal"])
    return mat


def glass_material(name, color, dark, lit):
    """Stained glass broken into irregular quarries by a Voronoi pattern."""
    mat = lib.material(name, dark, 0.25)
    tree = mat.node_tree
    nodes, links = tree.nodes, tree.links
    shader = nodes["Principled BSDF"]
    coords = nodes.new("ShaderNodeTexCoord")
    mapping = nodes.new("ShaderNodeMapping")
    mapping.inputs["Rotation"].default_value = (math.pi / 2, 0, 0)
    cells = nodes.new("ShaderNodeTexVoronoi")
    cells.inputs["Scale"].default_value = 15.0
    ramp = nodes.new("ShaderNodeValToRGB")
    base = lib.srgb(color)
    if lit:
        ramp.color_ramp.elements[0].color = (*(v * 0.45 for v in base), 1)
        ramp.color_ramp.elements[1].color = (*(min(1.0, v * 1.05 + 0.04) for v in base), 1)
    else:
        deep = lib.srgb(dark)
        ramp.color_ramp.elements[0].color = (*(v * 0.18 for v in deep), 1)
        ramp.color_ramp.elements[1].color = (*(v * 0.5 for v in deep), 1)
    links.new(coords.outputs["Object"], mapping.inputs["Vector"])
    links.new(mapping.outputs["Vector"], cells.inputs["Vector"])
    links.new(cells.outputs["Color"], ramp.inputs[0])
    links.new(ramp.outputs[0], shader.inputs["Base Color"])
    links.new(ramp.outputs[0], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = 0.62 if lit else 0.06
    return mat


def glow_material(name, heart, edge, strength):
    mat = lib.material(name, heart, 0.5, 0.0, heart, strength)
    cm.embers(mat, heart, edge, strength)
    return mat


def back_glow(name, strength):
    """The furnace's inner wall: white-hot behind the pot, red towards the edges."""
    mat = lib.material(name, "#000000", 1.0)
    tree = mat.node_tree
    nodes, links = tree.nodes, tree.links
    shader = nodes["Principled BSDF"]
    coords = nodes.new("ShaderNodeTexCoord")
    gradient = nodes.new("ShaderNodeTexGradient")
    gradient.gradient_type = "SPHERICAL"
    mapping = nodes.new("ShaderNodeMapping")
    mapping.inputs["Rotation"].default_value = (math.pi / 2, 0, 0)
    mapping.inputs["Scale"].default_value = (2.0, 2.0, 2.0)
    mapping.inputs["Location"].default_value = (0, -0.25, 0)
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*lib.srgb("#5a0800"), 1)
    ramp.color_ramp.elements[1].position = 0.85
    ramp.color_ramp.elements[1].color = (*lib.srgb("#fff2b0"), 1)
    middle = ramp.color_ramp.elements.new(0.45)
    middle.color = (*lib.srgb("#ff6a10"), 1)
    links.new(coords.outputs["Object"], mapping.inputs["Vector"])
    links.new(mapping.outputs["Vector"], gradient.inputs["Vector"])
    links.new(gradient.outputs["Fac"], ramp.inputs[0])
    links.new(ramp.outputs[0], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = strength
    return mat


# --- Shapes ---------------------------------------------------------------

def arch_outline(half, spring, top_radius=None, sill=0.0, steps=24):
    """A doorway: straight sides from the sill up to `spring`, then a round top."""
    radius = half if top_radius is None else top_radius
    points = [(half, sill)]
    for i in range(steps + 1):
        a = math.pi * i / steps
        points.append((math.cos(a) * radius, spring + math.sin(a) * radius))
    points.append((-half, sill))
    return points


def lancet(width, height, steps=8):
    """A tall window with a pointed top; `height` is where the point starts, the bottom centre is the origin."""
    half = width / 2
    radius = width * 0.9
    centre = half - radius  # the right side's arc is centred left of the middle, so the two arcs meet in a point
    apex = math.acos(-centre / radius)
    right = [(centre + math.cos(apex * i / steps) * radius, height + math.sin(apex * i / steps) * radius) for i in range(steps + 1)]
    left = [(-x, z) for x, z in reversed(right[:-1])]
    return [(half, 0.0)] + right + left + [(-half, 0.0)]


def sector(r0, r1, a0, a1, steps=6):
    outer = [(math.cos(a0 + (a1 - a0) * i / steps) * r1, math.sin(a0 + (a1 - a0) * i / steps) * r1) for i in range(steps + 1)]
    inner = [(math.cos(a1 - (a1 - a0) * i / steps) * r0, math.sin(a1 - (a1 - a0) * i / steps) * r0) for i in range(steps + 1)]
    return outer + inner


class Board:
    """Builds the furnace, remembers which objects make each token, and renders."""

    def __init__(self):
        lib.reset_scene()
        self.s = cm.Scene("crucible_board", "glass", "p")
        m = self.s.m
        m["fire_brick"] = brick_material("FireBrick", "#9c4c32", "#7a3626", "#22130f", 3.3, 0.35, (0.7, 2.6))
        m["dome_brick"] = brick_material("DomeBrick", "#7a3c2a", "#5a2a20", "#1a110e", 2.8, 0.25, (0.6, 2.7))
        m["sill_stone"] = lib.material("SillStone", "#45414a", 0.85)
        m["soot"] = lib.material("SootBrick", "#2b201e", 0.9)
        m["iron_dark"] = lib.material("IronDark", "#2d2f36", 0.55, 0.8)
        m["clay"] = lib.material("CrucibleClay", "#6a4030", 0.8)
        m["cold_tip"] = lib.material("ColdTip", "#3a3438", 0.5, 0.7)
        m["back"] = back_glow("InnerWall", 4.0)
        m["melt"] = glow_material("Melt", "#ffb648", "#ff5a10", 6.0)
        m["gather"] = glow_material("Gather", "#ffb040", "#e04806", 1.25)
        skin = m["gather_skin"] = lib.material("GatherSkin", "#ffffff", 0.08)
        skin_shader = skin.node_tree.nodes["Principled BSDF"]
        skin_shader.inputs["Transmission Weight"].default_value = 1.0
        skin_shader.inputs["IOR"].default_value = 1.45
        for index in range(HEAT_STEPS):
            m["heat%d" % index] = glow_material("Heat%d" % index, HEAT_COLORS[index], HEAT_EDGES[index], 1.0 + index * 0.06)
        for tint, _x, color, dark in PANES:
            m["pane_" + tint] = glass_material("Pane" + tint, color, dark, False)
            m["pane_lit_" + tint] = glass_material("PaneLit" + tint, color, dark, True)
        self.parts = {}
        self.swap = {}  # object -> material used when its part is lit
        self.floor = None
        self.build()

    def add(self, part, obj, lit=None):
        self.parts.setdefault(part, []).append(obj)
        if lit is not None:
            self.swap[obj] = self.s.m[lit]
        return obj

    def build(self):
        s, m = self.s, self.s.m
        # Ground: catches the furnace's shadow on the transparent picture.
        self.floor = lib.box("Floor", (14, 10, 0.1), lib.material("Catcher", "#808080"), None, (0, 0, -0.05), bevel=0)
        self.floor.is_shadow_catcher = True
        # Plinth and the brick beehive behind the facade.
        lib.box("Plinth", (2.75, 2.0, 0.2), m["sill_stone"], None, (0, 0.45, 0.1), bevel=0.05)
        dome = cm.spin(s, [(1.12, 0.2), (1.14, 1.0), (1.1, 1.45), (0.98, 1.9), (0.74, 2.3), (0.42, 2.58), (0.0, 2.68)],
                       "dome_brick", (0, 0.88, 0), 64)
        lib.add_bevel(dome, 0.02)
        # Chimney collar on top.
        cm.spin(s, [(0.28, 2.5), (0.3, 2.8), (0.36, 2.84), (0.36, 2.92), (0.24, 2.92)], "iron_dark", (0, 0.88, 0), 32)
        # The facade: a brick wall with a round top and the mouth cut through it.
        facade = lib.plate("Facade", arch_outline(1.08, 1.55, sill=0.2), 0.36, m["fire_brick"], None, (0, -0.44, 0), bevel=0.03)
        cutter = lib.plate("Cutter", arch_outline(ARCH_IN, ARCH_Z, sill=SILL), 1.2, None, None, (0, -0.44, 0), bevel=0)
        cutter.hide_render = True
        cutter.hide_viewport = True
        cut = facade.modifiers.new("Mouth", "BOOLEAN")
        cut.operation = "DIFFERENCE"
        cut.object = cutter
        facade.modifiers.move(len(facade.modifiers) - 1, 0)
        # Iron band along the facade's rim and a stone sill under the mouth.
        rim = [(math.cos(math.pi * i / 30) * 1.1, 1.55 + math.sin(math.pi * i / 30) * 1.1) for i in range(31)]
        cm.tube(s, [(x, FACE_Y - 0.02, z) for x, z in rim], 0.045, "iron_dark", 8)
        lib.box("Sill", (1.2, 0.5, 0.08), m["sill_stone"], None, (0, -0.55, SILL - 0.02), bevel=0.02)
        # Inside the mouth: the glowing wall, a clay crucible of molten glass and a few tongues of flame.
        lib.plate("InnerWall", arch_outline(ARCH_IN + 0.1, ARCH_Z, sill=SILL - 0.05), 0.04, m["back"], None, (0, -0.24, 0), bevel=0)
        pot = cm.spin(s, [(0.12, 0.0), (0.2, 0.05), (0.25, 0.2), (0.24, 0.32), (0.27, 0.35), (0.25, 0.36)], "clay",
                      (0.0, -0.36, SILL), 40, closed_top=False)
        lib.solidify(pot, 0.025)
        lib.cylinder("Melt", 0.235, 0.03, m["melt"], None, (0.0, -0.36, SILL + 0.31))
        cm.flames(s, (0, -0.3, SILL + 0.18), 7, 0.55, 0.3)
        lib.light("POINT", (0, -0.5, 0.75), 120, "#ff8030", 0.3)
        # The ten arch bricks of the Heat gauge, filling from the left foot over the top to the right foot.
        gap = math.radians(1.6)
        for index in range(HEAT_STEPS):
            a1 = math.pi - math.pi * index / HEAT_STEPS
            a0 = math.pi - math.pi * (index + 1) / HEAT_STEPS
            outline = [(x, z + ARCH_Z) for x, z in sector(ARCH_IN, ARCH_OUT, a0 + gap / 2, a1 - gap / 2)]
            stone = lib.plate("Heat%d" % index, outline, 0.12, m["soot"], None, (0, FACE_Y - 0.06, 0), bevel=0.018)
            self.add("heat%d" % index, stone, "heat%d" % index)
        # Three lancet windows above the arch: the furnace's tints.
        for tint, x, _color, _dark in PANES:
            z = 1.66
            frame = lib.plate("Frame" + tint, [(px * 1.0, pz) for px, pz in lancet(0.34, 0.36)], 0.04, m["iron_dark"], None,
                              (x, FACE_Y - 0.01, z - 0.04), bevel=0.01)
            frame.scale = (1.0, 1.0, 1.0)
            glass = lib.plate("Glass" + tint, lancet(0.26, 0.33), 0.03, m["pane_" + tint], None, (x, FACE_Y - 0.035, z), bevel=0.004)
            leads = [lib.box("LeadV" + tint, (0.022, 0.03, 0.5), m["iron_dark"], None, (x, FACE_Y - 0.055, z + 0.25), bevel=0.004)]
            for dz in (0.13, 0.3):
                leads.append(lib.box("LeadH" + tint, (0.27, 0.03, 0.022), m["iron_dark"], None, (x, FACE_Y - 0.055, z + dz), bevel=0.004))
            # A sill under each window.
            leads.append(lib.box("PaneSill" + tint, (0.4, 0.09, 0.045), m["sill_stone"], None, (x, FACE_Y - 0.05, z - 0.06), bevel=0.012))
            self.add("pane_" + tint, glass, "pane_lit_" + tint)
            for obj in [frame] + leads:
                self.add("pane_" + tint, obj)
        # The blowpipe rack beside the furnace: its gathers are the Fuses left.
        lib.box("RackFoot", (0.9, 0.42, 0.12), m["dark_wood"], None, (1.86, -0.25, 0.06), bevel=0.03)
        lib.box("RackRail", (0.9, 0.08, 0.08), m["iron_dark"], None, (1.86, -0.18, 0.86), bevel=0.02)
        for side in (-1, 1):
            lib.box("RackPost", (0.07, 0.07, 0.86), m["iron_dark"], None, (1.86 + side * 0.4, -0.18, 0.47), bevel=0.015)
        for index, (x, top) in enumerate(GATHERS):
            cm.tube(s, [(x, -0.27, 0.12), (x + 0.01, -0.22, top - 0.1)], [0.026, 0.022], "steel", 10)
            tip = lib.sphere("Tip%d" % index, 0.05, m["cold_tip"], None, (x + 0.01, -0.22, top - 0.08), segments=16, rings=10)
            # A gather of molten glass: a glowing core under a thin skin that catches the light.
            inner = lib.sphere("GatherCore%d" % index, 0.15, m["gather"], None, (x + 0.01, -0.22, top), scale=(1, 1, 1.1), segments=32, rings=16)
            outer = lib.sphere("Gather%d" % index, 0.158, m["gather_skin"], None, (x + 0.01, -0.235, top), scale=(1, 1, 1.1), segments=32, rings=16)
            for obj in (inner, outer):
                obj.hide_render = True
                self.add("gather%d" % index, obj)
            self.add("gather%d" % index, tip)
        # A punty and a pair of jacks leaning on the left of the facade, for the workshop.
        cm.tube(s, [(-1.42, -0.6, 0.05), (-1.18, -0.5, 1.55)], [0.03, 0.025], "steel", 10)
        cm.tube(s, [(-1.52, -0.66, 0.05), (-1.34, -0.55, 1.2)], [0.035, 0.03], "wood", 10)
        # Lights: warm key from the front left, a cool rim from behind on the right, and a soft fill.
        lib.light("AREA", (-3.4, -3.0, 4.2), 1300, "#ffd2a0", 2.5, (0, 0, 1.2))
        lib.light("AREA", (3.0, 2.4, 3.4), 750, "#8fd4ff", 2.0, (0.3, 0, 1.4))
        lib.light("AREA", (2.5, -4.5, 1.2), 110, "#ffe8d0", 4.0, (0, 0, 1.0))
        # The mouth's own glow warming the sill and the bricks around it.
        lib.light("AREA", (0, -1.2, 0.45), 45, "#ff6a1a", 0.6, (0, -0.6, 0.5))
        lib.world_color("#140c0a", 0.25)
        self.camera = lib.camera(Vector((1.55, -6.1, 1.95)), Vector((0.38, 0, 1.3)), 50)

    # --- Rendering --------------------------------------------------------

    def setup(self):
        lib.render_settings(WIDTH, HEIGHT, SAMPLES)
        scene = bpy.context.scene
        scene.render.film_transparent = True
        scene.view_settings.look = "None"
        scene.view_settings.view_transform = "Khronos PBR Neutral"
        scene.view_settings.exposure = -0.1
        image = scene.render.image_settings
        image.file_format = "PNG"
        image.color_mode = "RGBA"
        image.color_depth = "8"
        card_art.painterly()
        tree = scene.compositing_node_group
        source = next(node for node in tree.nodes if node.bl_idname == "CompositorNodeRLayers")
        paint = next(node for node in tree.nodes if node.bl_idname == "CompositorNodeKuwahara")
        output = next(node for node in tree.nodes if node.bl_idname == "NodeGroupOutput")
        # Keep the render's own alpha so the paint filter does not smear the edges into the background.
        alpha = tree.nodes.new("CompositorNodeSetAlpha")
        if "Type" in alpha.inputs:
            alpha.inputs["Type"].default_value = "Replace Alpha"
        else:
            alpha.mode = "REPLACE_ALPHA"
        tree.links.new(paint.outputs["Image"], alpha.inputs["Image"])
        tree.links.new(source.outputs["Alpha"], alpha.inputs["Alpha"])
        tree.links.new(alpha.outputs["Image"], output.inputs[0])

    def pixel_box(self, objects, pad=6):
        scene = bpy.context.scene
        depsgraph = bpy.context.evaluated_depsgraph_get()
        xs, ys = [], []
        for obj in objects:
            evaluated = obj.evaluated_get(depsgraph)
            mesh = evaluated.to_mesh()
            for vertex in mesh.vertices:
                point = world_to_camera_view(scene, self.camera, evaluated.matrix_world @ vertex.co)
                xs.append(point.x * WIDTH)
                ys.append((1 - point.y) * HEIGHT)
            evaluated.to_mesh_clear()
        x0, y0 = max(0, int(math.floor(min(xs))) - pad), max(0, int(math.floor(min(ys))) - pad)
        x1, y1 = min(WIDTH, int(math.ceil(max(xs))) + pad), min(HEIGHT, int(math.ceil(max(ys))) + pad)
        return x0, y0, x1, y1

    def pixel_point(self, point):
        bpy.context.view_layer.update()
        projected = world_to_camera_view(bpy.context.scene, self.camera, Vector(point))
        return projected.x * WIDTH, (1 - projected.y) * HEIGHT

    def render(self, path, box=None):
        render = bpy.context.scene.render
        render.use_border = box is not None
        render.use_crop_to_border = box is not None
        if box is not None:
            x0, y0, x1, y1 = box
            render.border_min_x, render.border_max_x = x0 / WIDTH, x1 / WIDTH
            render.border_min_y, render.border_max_y = 1 - y1 / HEIGHT, 1 - y0 / HEIGHT
        render.filepath = path
        bpy.ops.render.render(write_still=True)

    def lit_render(self, path, objects, materials, shown=()):
        """Renders only `objects` (with `materials` swapped in), every other object held out."""
        keep = set(objects)
        saved = {}
        for obj in bpy.data.objects:
            if obj.type != "MESH" or obj is self.floor:
                continue
            saved[obj] = (obj.is_holdout, obj.hide_render, obj.active_material)
            obj.is_holdout = obj not in keep
            if obj in shown:
                obj.hide_render = False
            if obj in materials:
                obj.active_material = materials[obj]
        self.floor.visible_camera = False
        box = self.pixel_box(objects)
        self.render(path, box)
        for obj, (held, hidden, mat) in saved.items():
            obj.is_holdout, obj.hide_render = held, hidden
            obj.active_material = mat
        self.floor.visible_camera = True
        return box


def blast(path):
    """A round burst of flame and sparks for the Crucible's vent."""
    lib.reset_scene()
    s = cm.Scene("crucible_blast", "glass", "a")
    m = s.m
    core = glow_material("BlastCore", "#ffd27a", "#ff6a10", 1.6)
    fire = glow_material("BlastFire", "#ff8a24", "#c02800", 1.2)
    m["blast_core"], m["blast_fire"] = core, fire
    cm.ball(s, 0.42, "blast_core", (0, 0, 0), segments=40)
    for i in range(22):
        a = math.tau * i / 22 + s.u(-0.08, 0.08)
        length = s.u(0.75, 1.25) if i % 2 == 0 else s.u(0.5, 0.8)
        d = Vector((math.cos(a), 0, math.sin(a)))
        side = Vector((-d.z, 0, d.x))
        pts = [d * (0.2 + length * q) + side * 0.07 * math.sin(q * 5 + i) for q in [v / 10 for v in range(11)]]
        radii = [0.16 * (1 - q) ** 1.2 + 0.006 for q in [v / 10 for v in range(11)]]
        cm.tube(s, pts, radii, "blast_fire" if i % 3 else "blast_core", 10)
    for _ in range(40):
        a = s.u(0, math.tau)
        d = Vector((math.cos(a), s.u(-0.2, 0.2), math.sin(a)))
        start = d * s.u(0.9, 1.35)
        cm.tube(s, [start, start + d * s.u(0.1, 0.22)], [0.018, 0.004], "spark", 5)
    lib.world_color("#000000", 0.0)
    lib.camera(Vector((0, -6.0, 0)), Vector((0, 0, 0)), 50)
    finish_single(path, 288)


def flare(path):
    """A white-hot four-pointed glint for a Fuse and for a new tint."""
    lib.reset_scene()
    s = cm.Scene("crucible_flare", "glass", "p")
    s.m["flare"] = glow_material("Flare", "#ffffff", "#ffe2b0", 3.0)
    cm.ball(s, 0.16, "flare", (0, 0, 0), segments=32)
    for i in range(8):
        a = math.tau * i / 8 + math.pi / 4
        length = 1.3 if i % 2 == 0 else 0.6
        d = Vector((math.cos(a), 0, math.sin(a)))
        cm.tube(s, [d * 0.05, d * length], [0.09 if i % 2 == 0 else 0.06, 0.004], "flare", 10)
    lib.world_color("#000000", 0.0)
    lib.camera(Vector((0, -6.0, 0)), Vector((0, 0, 0)), 50)
    finish_single(path, 160)


def finish_single(path, side):
    lib.render_settings(side, side, 48)
    scene = bpy.context.scene
    scene.render.film_transparent = True
    scene.view_settings.look = "None"
    scene.view_settings.view_transform = "Khronos PBR Neutral"
    image = scene.render.image_settings
    image.file_format = "PNG"
    image.color_mode = "RGBA"
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out = args[0]
    wanted = set(args[1:]) or {"base", "heat", "panes", "gathers", "blast", "flare"}
    os.makedirs(out, exist_ok=True)
    table = {}
    points = {}
    if wanted & {"base", "heat", "panes", "gathers"}:
        board = Board()
        board.setup()
        points["mouth"] = board.pixel_point((0, -0.4, SILL + 0.34))
        points["arch"] = board.pixel_point((0, FACE_Y - 0.06, ARCH_Z))
        points["panes"] = board.pixel_point((0, FACE_Y, 1.86))
        points["rack"] = board.pixel_point((GATHERS[1][0], -0.22, GATHERS[1][1]))
        if "base" in wanted:
            board.render(os.path.join(out, PREFIX + "base.png"))
        if "heat" in wanted:
            for index in range(HEAT_STEPS):
                part = board.parts["heat%d" % index]
                table["heat%d" % index] = board.lit_render(os.path.join(out, PREFIX + "heat%d.png" % index), part, board.swap)
        if "panes" in wanted:
            for tint, _x, _c, _d in PANES:
                part = board.parts["pane_" + tint]
                table["pane_" + tint] = board.lit_render(os.path.join(out, PREFIX + "pane_%s.png" % tint), part, board.swap)
        if "gathers" in wanted:
            for index in range(len(GATHERS)):
                part = board.parts["gather%d" % index]
                table["gather%d" % index] = board.lit_render(os.path.join(out, PREFIX + "gather%d.png" % index), part, {}, shown=part)
    if "blast" in wanted:
        blast(os.path.join(out, PREFIX + "blast.png"))
    if "flare" in wanted:
        flare(os.path.join(out, PREFIX + "flare.png"))
    print("GDSCRIPT TABLE")
    for name, (x0, y0, x1, y1) in sorted(table.items()):
        print('\t"%s": Rect2(%d, %d, %d, %d),' % (name, x0, y0, x1 - x0, y1 - y0))
    for name, (x, y) in sorted(points.items()):
        print('\t"%s": Vector2(%d, %d),' % (name, round(x), round(y)))


if __name__ == "__main__":
    main()
