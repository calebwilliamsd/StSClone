"""Shared helpers for Bellwrought's Blender build scripts.

Every model and card illustration is built from code so it can be rebuilt
exactly. Run the scripts with Blender 5.3 in background mode; see README.md.
"""
import math
import bmesh
import bpy
from mathutils import Matrix, Vector


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, color, roughness=0.6, metallic=0.0, emission=None, strength=0.0):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*srgb(color), 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = (*srgb(emission), 1.0)
        bsdf.inputs["Emission Strength"].default_value = strength
    mat.diffuse_color = (*srgb(color), 1.0)
    return mat


def srgb(hex_color):
    hex_color = hex_color.lstrip("#")
    values = [int(hex_color[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in values)


def empty(name, parent=None, location=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(obj)
    obj.empty_display_size = 0.2
    if parent is not None:
        obj.parent = parent
        obj.location = parent.matrix_world.inverted() @ Vector(location)
    else:
        obj.location = location
    bpy.context.view_layer.update()
    return obj


def _link(name, mesh, mat, parent):
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    if parent is not None:
        obj.parent = parent
        obj.matrix_parent_inverse = parent.matrix_world.inverted()
    return obj


def lathe(name, profile, mat, parent=None, segments=32, location=(0, 0, 0), rotation=(0, 0, 0),
          scale=(1, 1, 1), arc=math.tau, wobble=None, closed_top=True, closed_bottom=True, smooth_shade=True):
    """Revolve (radius, height) pairs about Z. wobble(angle, height) adds radius."""
    bm = bmesh.new()
    full = abs(arc - math.tau) < 1e-6
    count = segments if full else segments + 1
    rings = []
    for radius, height in profile:
        ring = []
        for i in range(count):
            angle = arc * i / segments - (0 if full else arc * 0.5) - math.pi * 0.5
            r = radius + (wobble(angle, height) if wobble else 0.0)
            ring.append(bm.verts.new((math.cos(angle) * r, math.sin(angle) * r, height)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for i in range(segments):
            j = (i + 1) % count
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if full and closed_bottom and profile[0][0] > 1e-4:
        bm.faces.new(list(reversed(rings[0])))
    if full and closed_top and profile[-1][0] > 1e-4:
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = _link(name, mesh, mat, None)
    if smooth_shade:
        smooth(obj)
    obj.location = location
    obj.rotation_euler = rotation
    obj.scale = scale
    if parent is not None:
        bpy.context.view_layer.update()
        world = obj.matrix_world.copy()
        obj.parent = parent
        obj.matrix_world = world
    return obj


def box(name, size, mat, parent=None, location=(0, 0, 0), rotation=(0, 0, 0), bevel=0.02, segments=3):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    bm.to_mesh(mesh)
    bm.free()
    obj = _place(name, mesh, mat, parent, location, rotation)
    if bevel > 0:
        add_bevel(obj, bevel, segments)
    return obj


def cylinder(name, radius, depth, mat, parent=None, location=(0, 0, 0), rotation=(0, 0, 0),
             segments=24, bevel=0.01, radius_top=None):
    top = radius if radius_top is None else radius_top
    obj = lathe(name, [(radius, -depth / 2), (top, depth / 2)], mat, None, segments)
    _reparent(obj, parent, location, rotation)
    if bevel > 0:
        add_bevel(obj, bevel, 2)
    return obj


def sphere(name, radius, mat, parent=None, location=(0, 0, 0), rotation=(0, 0, 0), scale=(1, 1, 1),
           segments=24, rings=14):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings, radius=radius)
    bm.to_mesh(mesh)
    bm.free()
    obj = _place(name, mesh, mat, parent, location, rotation)
    obj.scale = scale
    smooth(obj)
    return obj


def tube(name, points, radii, mat, parent=None, segments=12):
    """A smooth tube through 3D points, with a radius per point."""
    bm = bmesh.new()
    rings = []
    for index, point in enumerate(points):
        point = Vector(point)
        ahead = Vector(points[min(index + 1, len(points) - 1)]) - Vector(points[max(index - 1, 0)])
        ahead.normalize()
        side = ahead.cross(Vector((0, 0, 1)))
        if side.length < 1e-3:
            side = ahead.cross(Vector((1, 0, 0)))
        side.normalize()
        up = side.cross(ahead)
        ring = []
        for i in range(segments):
            angle = math.tau * i / segments
            offset = (side * math.cos(angle) + up * math.sin(angle)) * radii[index]
            ring.append(bm.verts.new(point + offset))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for i in range(segments):
            j = (i + 1) % segments
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = _link(name, mesh, mat, None)
    if parent is not None:
        obj.parent = parent
        obj.matrix_parent_inverse = parent.matrix_world.inverted()
    smooth(obj)
    return obj


def torus(name, major, minor, mat, parent=None, location=(0, 0, 0), rotation=(0, 0, 0), segments=32, sides=10):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    for i in range(segments):
        u = math.tau * i / segments
        ring = []
        for j in range(sides):
            v = math.tau * j / sides
            r = major + math.cos(v) * minor
            ring.append(bm.verts.new((math.cos(u) * r, math.sin(u) * r, math.sin(v) * minor)))
        rings.append(ring)
    for i in range(segments):
        a, b = rings[i], rings[(i + 1) % segments]
        for j in range(sides):
            k = (j + 1) % sides
            bm.faces.new((a[j], b[j], b[k], a[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = _place(name, mesh, mat, parent, location, rotation)
    smooth(obj)
    return obj


def plate(name, outline, thickness, mat, parent=None, location=(0, 0, 0), rotation=(0, 0, 0), bevel=0.01):
    """Extrude a 2D outline in the XZ plane by thickness along Y."""
    bm = bmesh.new()
    front = [bm.verts.new((x, -thickness / 2, z)) for x, z in outline]
    back = [bm.verts.new((x, thickness / 2, z)) for x, z in outline]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    count = len(outline)
    for i in range(count):
        j = (i + 1) % count
        bm.faces.new((front[i], back[i], back[j], front[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = _place(name, mesh, mat, parent, location, rotation)
    if bevel > 0:
        add_bevel(obj, bevel, 2)
    return obj


def _place(name, mesh, mat, parent, location, rotation):
    obj = _link(name, mesh, mat, None)
    _reparent(obj, parent, location, rotation)
    return obj


def _reparent(obj, parent, location, rotation):
    obj.location = location
    obj.rotation_euler = rotation
    if parent is not None:
        bpy.context.view_layer.update()
        world = obj.matrix_world.copy()
        obj.parent = parent
        obj.matrix_world = world


def add_bevel(obj, width, segments=3):
    modifier = obj.modifiers.new("Bevel", "BEVEL")
    modifier.width = width
    modifier.segments = segments
    modifier.limit_method = "ANGLE"
    modifier.angle_limit = math.radians(40)
    modifier.harden_normals = False
    smooth(obj)
    return modifier


def subdivide(obj, levels=2):
    modifier = obj.modifiers.new("Subdivision", "SUBSURF")
    modifier.levels = levels
    modifier.render_levels = levels
    smooth(obj)
    return modifier


def solidify(obj, thickness):
    modifier = obj.modifiers.new("Solidify", "SOLIDIFY")
    modifier.thickness = thickness
    modifier.offset = 0
    return modifier


def displace(obj, strength, scale=0.6, seed=0):
    texture = bpy.data.textures.new(obj.name + "Noise", "CLOUDS")
    texture.noise_scale = scale
    texture.noise_depth = 2
    modifier = obj.modifiers.new("Displace", "DISPLACE")
    modifier.texture = texture
    modifier.strength = strength
    modifier.mid_level = 0.5
    return modifier


def smooth(obj):
    for polygon in obj.data.polygons:
        polygon.use_smooth = True


def mirror_x(objects_builder):
    for side in (-1, 1):
        objects_builder(side)


def apply_all(root):
    """Apply modifiers on every mesh under root so glTF and renders match."""
    for obj in [root] + list(root.children_recursive):
        if obj.type != "MESH" or not obj.modifiers:
            continue
        bpy.context.view_layer.objects.active = obj
        for modifier in list(obj.modifiers):
            _apply(obj, modifier)


def _apply(obj, modifier):
    with bpy.context.temp_override(object=obj, active_object=obj, selected_objects=[obj]):
        bpy.ops.object.modifier_apply(modifier=modifier.name)


def bake_vertex_occlusion(root, darkness=0.55):
    """Store a cavity-based shade in a COLOR_0 attribute (white where open)."""
    for obj in [root] + list(root.children_recursive):
        if obj.type != "MESH":
            continue
        mesh = obj.data
        if "Col" not in mesh.color_attributes:
            mesh.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        with bpy.context.temp_override(object=obj, active_object=obj, selected_objects=[obj], selected_editable_objects=[obj]):
            bpy.context.view_layer.objects.active = obj
            mesh.color_attributes.active_color = mesh.color_attributes["Col"]
            for loop_color in mesh.color_attributes["Col"].data:
                loop_color.color = (1, 1, 1, 1)
            bpy.ops.object.mode_set(mode="VERTEX_PAINT")
            bpy.ops.paint.vertex_color_dirt(blur_strength=1.0, blur_iterations=2, clean_angle=math.pi,
                                            dirt_angle=0.0, dirt_only=False, normalize=True)
            bpy.ops.object.mode_set(mode="OBJECT")
        data = mesh.color_attributes["Col"].data
        for item in data:
            shade = item.color[0]
            value = 1.0 - (1.0 - shade) * darkness
            item.color = (value, value, value, 1.0)


def export_glb(root, path):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in [root] + list(root.children_recursive):
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False)


def look_at(obj, target):
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def camera(location, target, lens=50.0):
    data = bpy.data.cameras.new("Camera")
    data.lens = lens
    obj = bpy.data.objects.new("Camera", data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = location
    look_at(obj, target)
    bpy.context.scene.camera = obj
    return obj


def light(kind, location, energy, color="#ffffff", size=0.5, target=None, spot_size=None):
    data = bpy.data.lights.new(kind + "Light", kind)
    data.energy = energy
    data.color = srgb(color)
    if hasattr(data, "shadow_soft_size"):
        data.shadow_soft_size = size
    if kind == "AREA":
        data.size = size
    if spot_size is not None:
        data.spot_size = spot_size
    obj = bpy.data.objects.new(kind + "Light", data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = location
    if target is not None:
        look_at(obj, target)
    return obj


def world_color(hex_color, strength=1.0):
    world = bpy.data.worlds.new("World")
    world.use_nodes = True
    background = world.node_tree.nodes["Background"]
    background.inputs[0].default_value = (*srgb(hex_color), 1.0)
    background.inputs[1].default_value = strength
    bpy.context.scene.world = world


def render_settings(width, height, samples=64, engine="CYCLES"):
    scene = bpy.context.scene
    scene.render.engine = engine
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Punchy"
    if engine == "CYCLES":
        scene.cycles.samples = samples
        scene.cycles.use_denoising = True
        preferences = bpy.context.preferences.addons["cycles"].preferences
        for backend in ("OPTIX", "CUDA"):
            try:
                preferences.compute_device_type = backend
                preferences.get_devices()
                for device in preferences.devices:
                    device.use = True
                scene.cycles.device = "GPU"
                break
            except Exception:
                continue
