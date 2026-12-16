extends RefCounted
## Loads the Blender-built characters and gives them the character shader. The
## glTF files come from characters.py, heroes.py, foes.py, folk.py,
## brutes.py, bosses.py, wardens.py, titans.py and oddities.py in art/blender.

const CharacterShader = preload("res://shaders/slice_character.gdshader")
const MODEL_DIRECTORY := "res://assets/slice/models/"

# Shader settings by Blender material name.
const LOOKS := {
	"Teal": {"grime": 0.45, "rim": 0.3},
	"Cloak": {"grime": 0.5, "rim": 0.35},
	"Cloth": {"grime": 0.4},
	"Leather": {"grime": 0.55},
	"DarkLeather": {"grime": 0.5},
	"Brass": {"grime": 0.35, "rim": 0.45},
	"Copper": {"grime": 0.4, "patina": 0.45, "patina_height": 1.2},
	"Steel": {"grime": 0.4},
	"Bronze": {"grime": 0.45, "patina": 0.6, "patina_height": 1.45},
	"Patina": {"grime": 0.5},
	"Stone": {"grime": 0.7, "scale": 2.4},
	"DarkStone": {"grime": 0.65, "scale": 2.4},
	"Iron": {"grime": 0.5, "patina": 0.35, "patina_height": 1.0},
	"Kelp": {"grime": 0.3},
	"Barnacle": {"grime": 0.5},
	"Ceramic": {"grime": 0.38, "rim": 0.4},
	"CeramicDark": {"grime": 0.5},
	"Wine": {"grime": 0.42, "rim": 0.35},
	"Glass": {"grime": 0.1, "rim": 0.9},
	"Plum": {"grime": 0.4, "rim": 0.4},
	"GoldSilk": {"grime": 0.35, "rim": 0.4},
	"GoldSilkLight": {"grime": 0.3, "rim": 0.3},
	"Fur": {"grime": 0.3, "rim": 0.5, "scale": 3.0},
	"Ink": {"grime": 0.4, "rim": 0.4},
	"Indigo": {"grime": 0.4, "rim": 0.4},
	"Midnight": {"grime": 0.35, "rim": 0.45},
	"Parchment": {"grime": 0.5, "scale": 3.0},
	"Brick": {"grime": 0.6, "scale": 2.6},
	"BrickDark": {"grime": 0.6, "scale": 2.6},
	"Clay0": {"grime": 0.7, "scale": 2.6},
	"Clay1": {"grime": 0.7, "scale": 2.6},
	"Crust0": {"grime": 0.7, "scale": 2.6},
	"Crust1": {"grime": 0.7, "scale": 2.6},
	"Crust2": {"grime": 0.7, "scale": 2.6},
	"Bark": {"grime": 0.6, "scale": 2.2},
	"Skin": {"grime": 0.35, "rim": 0.3}
}

static var _grime: NoiseTexture2D

static func bellkeeper() -> Node3D:
	return _load("bellkeeper.glb", "Bellkeeper")

static func carillon() -> Node3D:
	return _load("carillon.glb", "DrownedCarillon")

static func glasswright() -> Node3D:
	return _load("glasswright.glb", "Glasswright")

static func mothbinder() -> Node3D:
	return _load("mothbinder.glb", "Mothbinder")

static func starreader() -> Node3D:
	return _load("starreader.glb", "Starreader")

# Campaign enemies by name. Anything without a Blender model keeps its code-built one.
const FOES := {
	"Furnace Cantor": "cantor", "Hollow Crown": "crown", "Knellbearer": "knellbearer", "Veilwright": "veilwright",
	"Cinder Porter": "kiln_worker", "Ash Mendicant": "kiln_worker", "Kiln Warden": "kiln_worker_guard",
	"Vent Canticle": "kiln_worker_vent", "Crucible Deacon": "kiln_worker_guard_vent",
	"Latch Wraith": "retainer", "Mute Pilgrim": "retainer", "Bell-Clasp": "retainer_guard",
	"Knell Effigy": "retainer_guard", "Chain Regent": "retainer_regent"
}

static func foe(file: String, rig_name: String) -> Node3D:
	return _load(file + ".glb", rig_name) if has(file) else null

static func campaign_foe(enemy_name: String) -> Node3D:
	if not FOES.has(enemy_name):
		return null
	var file: String = FOES[enemy_name]
	var rig_name := enemy_name.replace(" ", "")
	if file.begins_with("kiln"):
		rig_name = "KilnWorker"
	elif file.begins_with("retainer"):
		rig_name = "HollowRetainer"
	return foe(file, rig_name)

static func lesser_enemy(variant_name: String) -> Node3D:
	var variant := variant_name.to_lower()
	if "talon" in variant or "chime" in variant:
		var bird := foe("talon" if "talon" in variant else "rook", "LeadTalon" if "talon" in variant else "GutterChime")
		if bird != null and "talon" in variant:
			bird.scale = Vector3.ONE * 1.13
		return bird
	var glass := "sexton" in variant or "glass" in variant or "elite" in variant
	return foe("sexton" if glass else "beadle", "GlassSexton" if glass else "CorrodedBeadle")

static func has(character: String) -> bool:
	return ResourceLoader.exists(MODEL_DIRECTORY + character + ".glb")

static func available() -> bool:
	return ResourceLoader.exists(MODEL_DIRECTORY + "bellkeeper.glb") and ResourceLoader.exists(MODEL_DIRECTORY + "carillon.glb")

static func _load(file: String, rig_name: String) -> Node3D:
	var scene: Node = (load(MODEL_DIRECTORY + file) as PackedScene).instantiate()
	var body: Node3D = scene.find_child("Body", true, false)
	var root := Node3D.new()
	root.name = rig_name
	body.get_parent().remove_child(body)
	_release(body)
	root.add_child(body)
	scene.free()
	_restyle(body)
	return root

# The imported scene root goes away, so nothing may still name it as owner.
static func _release(node: Node) -> void:
	node.owner = null
	# Blender numbers repeated names (Evidence, Evidence.001); the stage looks parts up by the plain one.
	var label := String(node.name)
	if label.length() > 4 and label.right(3).is_valid_int() and label[-4] in ["_", "."]:
		node.name = label.left(-4)
	for child in node.get_children():
		_release(child)

static func _noise() -> NoiseTexture2D:
	if _grime == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.012
		noise.fractal_octaves = 5
		_grime = NoiseTexture2D.new()
		_grime.width = 512
		_grime.height = 512
		_grime.seamless = true
		_grime.noise = noise
		_grime.generate_mipmaps = true
	return _grime

static func _restyle(node: Node) -> void:
	if node is MeshInstance3D:
		var instance := node as MeshInstance3D
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for surface in range(instance.mesh.get_surface_count() if instance.mesh != null else 0):
			var source := instance.mesh.surface_get_material(surface) as BaseMaterial3D
			if source == null:
				continue
			instance.set_surface_override_material(surface, _material_for(source))
	for child in node.get_children():
		_restyle(child)

static var _cache := {}

static func _material_for(source: BaseMaterial3D) -> ShaderMaterial:
	var key := "%s|%s|%s" % [source.resource_name, source.albedo_color.to_html(), source.emission_enabled]
	if _cache.has(key):
		return _cache[key]
	var look: Dictionary = LOOKS.get(source.resource_name, {})
	var material := ShaderMaterial.new()
	material.shader = CharacterShader
	material.set_shader_parameter("albedo", source.albedo_color)
	material.set_shader_parameter("roughness", source.roughness)
	material.set_shader_parameter("metallic", source.metallic)
	if source.emission_enabled:
		material.set_shader_parameter("emission_color", source.emission)
		material.set_shader_parameter("emission_energy", 2.6)
		material.set_shader_parameter("grime_strength", 0.0)
		material.set_shader_parameter("rim_strength", 0.0)
	else:
		material.set_shader_parameter("grime_strength", look.get("grime", 0.4))
		material.set_shader_parameter("rim_strength", look.get("rim", 0.25))
	material.set_shader_parameter("grime", _noise())
	material.set_shader_parameter("grime_scale", look.get("scale", 1.6))
	material.set_shader_parameter("patina_strength", look.get("patina", 0.0))
	material.set_shader_parameter("patina_height", look.get("patina_height", 1.6))
	_cache[key] = material
	return material
