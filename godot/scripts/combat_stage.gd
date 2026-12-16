extends SubViewportContainer

const Models = preload("res://scripts/stage_models.gd")
const SliceModels = preload("res://scripts/slice/slice_models.gd")
const CampaignModels = preload("res://scripts/campaign_models.gd")
const Campaign = preload("res://scripts/campaign.gd")
const EndgameModel = preload("res://scripts/endgame_model.gd")
const GlasswrightModel = preload("res://scripts/glasswright_model.gd")
const MothbinderModel = preload("res://scripts/mothbinder_model.gd")
const StarreaderModel = preload("res://scripts/starreader_model.gd")
const SluiceheartModel = preload("res://scripts/sluiceheart_model.gd")
const KilnMatronModel = preload("res://scripts/kiln_matron_model.gd")
const MourningHarpModel = preload("res://scripts/mourning_harp_model.gd")
const SaltcoilModels = preload("res://scripts/saltcoil_models.gd")
const DrossSaintModel = preload("res://scripts/dross_saint_model.gd")
const LastWitnessModel = preload("res://scripts/last_witness_model.gd")
const TideglassPatrolModels = preload("res://scripts/tideglass_patrol_models.gd")
const LockwardenModel = preload("res://scripts/lockwarden_model.gd")
const CastingCrewModels = preload("res://scripts/casting_crew_models.gd")
const KnellEchoesModels = preload("res://scripts/knell_echoes_models.gd")
const HushAbbessModel = preload("res://scripts/hush_abbess_model.gd")
const BrineLeechesModels = preload("res://scripts/brine_leeches_models.gd")
const KilnSappersModels = preload("res://scripts/kiln_sappers_models.gd")
const VesperThievesModels = preload("res://scripts/vesper_thieves_models.gd")
const MimicPoolModels = preload("res://scripts/mimic_pool_models.gd")
const SlagHoundsModels = preload("res://scripts/slag_hounds_models.gd")
const LanternWakeModels = preload("res://scripts/lantern_wake_models.gd")
const ReefShellbacksModels = preload("res://scripts/reef_shellbacks_models.gd")
const EmberHusksModels = preload("res://scripts/ember_husks_models.gd")
const DirgeMournersModels = preload("res://scripts/dirge_mourners_models.gd")
const WreckCrewModels = preload("res://scripts/wreck_crew_models.gd")
const BellowsTwinsModels = preload("res://scripts/bellows_twins_models.gd")
const TowerClockModels = preload("res://scripts/tower_clock_models.gd")
const BarnacleHulkModels = preload("res://scripts/barnacle_hulk_models.gd")
const RefluxSmelterModels = preload("res://scripts/reflux_smelter_models.gd")
const SilentVergerModels = preload("res://scripts/silent_verger_models.gd")
const DrownedAnchoriteModels = preload("res://scripts/drowned_anchorite_models.gd")
const KilnColossusModels = preload("res://scripts/kiln_colossus_models.gd")
const SlashShader = preload("res://shaders/slash.gdshader")
const WardShader = preload("res://shaders/ward.gdshader")
const BelfryWatchmanModels = preload("res://scripts/belfry_watchman_models.gd")
const SlagwrightModel = preload("res://scripts/slagwright_model.gd")
const Characters = preload("res://scripts/characters.gd")
const StoneShader = preload("res://shaders/vault_stone.gdshader")
const EMBER := Color("#ffaf47")
const GLASS_LIGHT := Color("#71e6e2")
const SILK_LIGHT := Color("#f2c485")
const SIPHON_LIGHT := Color("#cf9bff")
const POISON_LIGHT := Color("#b1d978")
const OMEN_LIGHT := Color("#bba6ff")
const CAPTION_SPACING := 0.32
const CAPTION_SLOTS := 5
const THREAD_LIGHT := Color("#93eed2")
const FLOOD_LIGHT := Color("#6ee3ff")
const GLAZE_LIGHT := Color("#f7cea4")
const HARP_LIGHT := Color("#c3acff")
const BRINE_LIGHT := Color("#87f1df")
const SLAG_LIGHT := Color("#ff8852")
const ATTACK_EVIDENCE_LIGHT := Color("#ffd279")
const SKILL_EVIDENCE_LIGHT := Color("#8ce3e2")
const TIDEGLASS_LIGHT := Color("#82d4e4")
const FEN_LANTERN_LIGHT := Color("#f3ba70")
const GATEFALL_LIGHT := Color("#efb467")
const SEAL_LIGHT := Color("#92dce1")
const RIVET_LIGHT := Color("#ff9857")
const DRAFT_LIGHT := Color("#b6f0d6")
const ECHO_LIGHT := Color("#c9b4ff")
const REQUIEM_LIGHT := Color("#f3dfae")
const LEECH_LIGHT := Color("#ff7f6e")
const FUSE_LIGHT := Color("#ffb45c")
const PILFER_LIGHT := Color("#8ec5ff")
const PILFER_LEAD := 0.45
const PACK_LIGHT := Color("#ff7a2a")
const LULL_LIGHT := Color("#c9b7ff")
const SHELL_LIGHT := Color("#e8cf96")
const GRIEF_LIGHT := Color("#9fb8ff")
const MUSTER_LIGHT := Color("#7fe0d0")
const STOKE_LIGHT := Color("#ffa04a")
const MIDNIGHT_LIGHT := Color("#ffe6a0")
const ACCRETE_LIGHT := Color("#e8e2d0")
const REFLUX_LIGHT := Color("#cfe6ee")
const CENSER_SMOKE := Color("#b9b4ac")
const MOORING_GLOW := Color("#7fe0d0")
const MOLTEN_GLOW := Color("#ff7a2a")
const VIGIL_LIGHT := Color("#ffd27a")
const HOUND_SPOTS := [Vector3(1.35, 0.018, 0.20), Vector3(2.60, 0.018, -0.22), Vector3(3.80, 0.018, -0.62)]
const MIMIC_COLORS := {"attack": Color("#ff6a52"), "skill": Color("#6fb6ff"), "power": Color("#ffd36a"), "": Color("#b8c4c8")}
const MANTLE_LIGHT := Color("#ff8a3c")
const SLAG_CAST_LIGHT := Color("#ffb15e")
const POTION_TINTS := {
	"brassleafCordial": Color("#ffc261"), "cinderSalts": SLAG_LIGHT,
	"glassrootTonic": GLASS_LIGHT, "hushExtract": Color("#b79aeb"),
	"seambreakSolvent": Color("#8fe3cd"), "verdigrisOil": POISON_LIGHT,
	"smokeVial": Color("#b9b2c4"), "tarnishDraught": Color("#d9a35a"), "ironwoodSap": Color("#c98b4f"),
	"quickwickOil": Color("#f3d27a"), "brineFlask": Color("#7fd0e6"), "scorchPowder": SLAG_LIGHT,
	"thunderJar": Color("#9fc4ff"), "copperTincture": Color("#e0915a"), "dawnmilk": Color("#fff1cf"),
	"leechSalve": POISON_LIGHT, "rustBloom": Color("#c8643c"), "ironrootTea": Color("#b07a3e"),
	"rattlingBomb": SLAG_LIGHT, "shellwax": Color("#e8d9a8"), "quietInk": Color("#6f7fd8"),
	"bitterNettle": POISON_LIGHT, "hearthsalt": Color("#ff9e6b"), "cracklewine": Color("#c77fb3"),
	"pewterDraught": Color("#aeb7c2"), "emberwine": Color("#ff7a4a"), "bellowsTonic": Color("#e3a861"),
	"glassflyVenom": POISON_LIGHT, "ashenPhial": SLAG_LIGHT, "wardensBalm": Color("#9fe0b0"),
	"brokenSeal": Color("#8fe3cd"), "fogInk": Color("#8a93b8")
}
const AREA_POTIONS := ["cinderSalts", "smokeVial", "tarnishDraught", "scorchPowder", "thunderJar",
	"rattlingBomb", "cracklewine", "ashenPhial"]
const MOTION := 0.38
const IMPACT_TIME := 0.20
const HIT_SPACING := 0.25

var viewport: SubViewport
var world: Node3D
var camera: Camera3D
var impact_light: OmniLight3D
var fill_light: OmniLight3D
var rim_light: OmniLight3D
var vault_environment: Environment
var region_details: Node3D
var torch_lights: Array[OmniLight3D] = []
var flames: Array[MeshInstance3D] = []
var hero: Node3D
var hero_character := Characters.BELLKEEPER
var crucible_light: OmniLight3D
var omen_light: OmniLight3D
var omen_count := 0
var live_captions: Array = []
var sluiceheart: Node3D
var reservoir_light: OmniLight3D
var pressure_charges := 0
var glaze_tiles: Node3D
var resolved_glaze := 0
var harp_strings: Node3D
var harp_light: OmniLight3D
var aftertone_charges := 0
var sounding_link: MeshInstance3D
var brine_light: OmniLight3D
var press_light: OmniLight3D
var patrol_lantern: Node3D
var patrol_lamp_core: Node3D
var patrol_lamp_light: OmniLight3D
var lockwarden: Node3D
var lockwarden_crystals: Array[Node3D] = []
var lockwarden_seals: Array = []
var lockwarden_seals_ready := false
var lockwarden_light: OmniLight3D
var casting_driver: Node3D
var casting_skimmer: Node3D
var draft_rotor: Node3D
var draft_intake: Node3D
var draft_light: OmniLight3D
var draft_spent := 0
var echo_toller: Node3D
var echo_shade: Node3D
var echo_resonator: Node3D
var echo_light: OmniLight3D
var echo_copying := false
var hush_abbess: Node3D
var abbess_halo: Node3D
var auras: Array[CPUParticles3D] = []
var smoke_mesh: QuadMesh
var abbess_light: OmniLight3D
var requiem_progress := -1.0
var brine_leech: Node3D
var leech_neck: Node3D
var leech_light: OmniLight3D
var leech_feeding := false
var slag_bomb: Node3D
var bomb_core: Node3D
var bomb_spark: Node3D
var bomb_light: OmniLight3D
var fuse_turns := 0
var bomb_spark_rest := 0.0
var pilferer: Node3D
var pilfer_hoard: Node3D
var pilfer_light: OmniLight3D
var pilfer_ready := false
var brine_mimic: Node3D
var mimic_mirror: MeshInstance3D
var mimic_light: OmniLight3D
var mimic_glow: StandardMaterial3D
var mimic_copy := ""
var lull_lantern: Node3D
var belfry_clock: Node3D
var lull_flame: Node3D
var lull_ready := false
var slagwright: Node3D
var mantle_layers: Array[Node3D] = []
var slag_mantle := 0
var slag_mantle_ready := false
var mantle_light: OmniLight3D
var verdict_pans: Array[Node3D] = []
var opponents: Array[Node3D] = []
var actor_motion: Dictionary = {}
var home: Dictionary = {}
var target_marks: Array[MeshInstance3D] = []
var effects: Node3D
var reduced_motion := false
var elapsed := 0.0
var presentation_revision := 0
var cinematic := false
var behind_interface := false
var atmosphere_added := false
var slice_models := SliceModels.available()
var camera_home: Transform3D
var contact_material: StandardMaterial3D
var flame_shader: Shader
var molten_shader: Shader
var molten := {}
var frame_fov := 34.0
var flashes: Dictionary = {}
var shake_trauma := 0.0
var dolly := 0.0

func _ready() -> void:
	stretch = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var grading := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	vec3 scene = texture(TEXTURE, UV).rgb;
	vec2 axis = (UV - vec2(0.5, 0.51)) * vec2(2.0, 1.6);
	float vignette = 1.0 - smoothstep(0.52, 1.23, length(axis)) * 0.40;
	scene = mix(vec3(dot(scene, vec3(0.299, 0.587, 0.114))), scene, 1.16);
	scene = mix(scene, scene * scene * (3.0 - 2.0 * scene), 0.42);
	COLOR = vec4(scene * vignette, 1.0);
}
"""
	grading.shader = shader
	material = grading
	viewport = SubViewport.new()
	viewport.size = Vector2i(1120, 440)
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	world = Node3D.new()
	viewport.add_child(world)
	_build_environment()

func _material(color: Color, metallic := 0.0, light := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.76 - metallic * 0.24
	if light > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = light
	else:
		Models.dress(material)
	return material

# Backdrop walls are laid in blocks, and glowing beds of slag or water move.
func _backdrop_surface(dimensions: Vector3, material: Material) -> Material:
	var plain := material as StandardMaterial3D
	var wide := dimensions.x > 2.6 and dimensions.y > 1.0
	if plain == null:
		if not wide or (material as ShaderMaterial).shader != StoneShader:
			return material
		var laid: ShaderMaterial = material.duplicate()
		laid.set_shader_parameter("courses", 1.0)
		return laid
	var spread := dimensions.x * maxf(dimensions.y, dimensions.z)
	if plain.emission_enabled:
		return _molten_surface(plain.albedo_color, plain.emission_energy_multiplier) if spread > 0.22 else material
	if wide:
		return _stone(plain.albedo_color.to_html(false), 0.34, 1.0)
	return material

func _molten_surface(color: Color, light: float) -> ShaderMaterial:
	if molten_shader == null:
		molten_shader = Shader.new()
		molten_shader.code = """
shader_type spatial;
uniform vec4 tint : source_color;
uniform float light = 1.0;
uniform float clock = 0.0;
varying vec3 spot;
varying vec3 side;
void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
vec2 corner(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 4375.5); }
float web(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float first = 8.0;
	float second = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = 0.5 + 0.38 * sin(clock * 0.7 + 6.28 * corner(i + g));
			float d = length(g + o - f);
			if (d < first) { second = first; first = d; } else if (d < second) { second = d; }
		}
	}
	return second - first;
}
void fragment() {
	vec2 p = abs(side.y) > 0.6 ? spot.xz : (abs(side.z) > 0.6 ? spot.xy : spot.zy);
	float edge = 1.0 - smoothstep(0.0, 0.32, web(p * 2.4));
	float fine = 1.0 - smoothstep(0.0, 0.25, web(p * 5.1 + 3.7));
	float heat = 0.34 + 0.75 * edge + 0.22 * fine;
	ALBEDO = tint.rgb * 0.35;
	ROUGHNESS = 0.25;
	EMISSION = mix(tint.rgb * mix(tint.rgb, vec3(0.75), 0.5), tint.rgb, clamp(heat, 0.0, 1.0)) * heat * light * 0.95;
}
"""
	var key := color.to_html() + str(light)
	if not molten.has(key):
		var surface := ShaderMaterial.new()
		surface.shader = molten_shader
		surface.set_shader_parameter("tint", color)
		surface.set_shader_parameter("light", light)
		molten[key] = surface
	return molten[key]

func _stone(tint: String, contrast := 0.26, courses := 0.0) -> ShaderMaterial:
	var stone := ShaderMaterial.new()
	stone.shader = StoneShader
	stone.set_shader_parameter("stone_tint", Color(tint))
	stone.set_shader_parameter("contrast", contrast)
	stone.set_shader_parameter("courses", courses)
	return stone

func _place(parent: Node3D, mesh: Mesh, material: Material, location: Vector3,
		orientation := Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = location
	instance.rotation = orientation
	parent.add_child(instance)
	return instance

func _box(parent: Node3D, dimensions: Vector3, point: Vector3, material: Material,
		orientation := Vector3.ZERO) -> MeshInstance3D:
	if parent == region_details:
		material = _backdrop_surface(dimensions, material)
	return _place(parent, Models.rounded_box(dimensions, 0.16), material, point, orientation)

func _column(parent: Node3D, base: float, top: float, height: float, point: Vector3,
		material: Material, sides := 10) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = base
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides if sides < 8 else maxi(28, sides)
	return _place(parent, mesh, material, point)

func _flame_quad() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.95, 1.35)
	return quad

# A licking flame drawn on a card that always faces the camera.
func _flame_material(phase: float) -> ShaderMaterial:
	if flame_shader == null:
		flame_shader = Shader.new()
		flame_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float phase = 0.0;
uniform float clock = 0.0;
float cell(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.5); }
float smoke(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell(i), cell(i + vec2(1, 0)), f.x), mix(cell(i + vec2(0, 1)), cell(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], MODEL_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = clock + phase;
	float rough = smoke(vec2(p.x * 2.6 + phase, p.y * 3.2 - t * 2.4)) * 0.65 + smoke(vec2(p.x * 6.0, p.y * 7.0 - t * 4.1)) * 0.35;
	p.x += (rough - 0.5) * 0.75 * p.y;
	float body = (1.0 - p.y) * 0.62 * smoothstep(-0.02, 0.22, p.y);
	float heat = smoothstep(0.0, 1.0, 1.0 - abs(p.x) / max(body, 0.001)) * smoothstep(1.0, 0.35, p.y + (1.0 - rough) * 0.45);
	vec3 tint = mix(vec3(0.95, 0.16, 0.03), vec3(1.0, 0.56, 0.12), smoothstep(0.08, 0.45, heat));
	tint = mix(tint, vec3(1.0, 0.92, 0.62), smoothstep(0.45, 0.95, heat));
	ALBEDO = tint * 1.35;
	ALPHA = clamp(heat * 1.7, 0.0, 1.0);
}
"""
	var fire := ShaderMaterial.new()
	fire.shader = flame_shader
	fire.set_shader_parameter("phase", phase)
	return fire

func _ring(parent: Node3D, radius: float, thickness: float, point: Vector3,
		material: Material, tilt := 0.0) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius + thickness
	mesh.rings = 36
	mesh.ring_segments = 8
	return _place(parent, mesh, material, point, Vector3(tilt, 0, 0))

func _lamp(point: Vector3, color: Color, energy: float, radius: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = point
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = radius
	world.add_child(lamp)
	return lamp

func _build_environment() -> void:
	var atmosphere := Environment.new()
	atmosphere.background_mode = Environment.BG_COLOR
	atmosphere.background_color = Color("#171524")
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("#9d9ccd")
	atmosphere.ambient_light_energy = 0.39
	atmosphere.fog_enabled = true
	atmosphere.fog_light_color = Color("#2b253c")
	atmosphere.fog_density = 0.034
	atmosphere.glow_enabled = true
	atmosphere.glow_intensity = 0.5
	atmosphere.glow_bloom = 0.06
	atmosphere.glow_hdr_threshold = 0.95
	atmosphere.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	atmosphere.tonemap_exposure = 1.06
	var scenery := WorldEnvironment.new()
	scenery.environment = atmosphere
	vault_environment = atmosphere
	world.add_child(scenery)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -33, 0)
	sun.light_color = Color("#ffdaaa")
	sun.light_energy = 1.21
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 27
	world.add_child(sun)
	fill_light = _lamp(Vector3(-4.8, 3.5, -1.4), Color("#72a8ff"), 2.3, 11)
	rim_light = _lamp(Vector3(4.6, 3.4, 0), Color("#ffab59"), 2.45, 10)
	impact_light = _lamp(Vector3.ZERO, EMBER, 0.0, 5.0)

	camera = Camera3D.new()
	camera.position = Vector3(0, 3.35, 8.9)
	camera.fov = 34.0
	camera.far = 46.0
	world.add_child(camera)
	camera.look_at(Vector3(0, 1.50, -0.25))
	camera_home = camera.transform
	camera.make_current()

	var slate := _stone("#3d4051", 0.27)
	var deep_stone := _stone("#303142", 0.28)
	var gild := _material(Color("#ae8456"), 0.47)
	var floor_palette := [
		_stone("#444457"), _stone("#383c4e"), _stone("#494958"),
		_stone("#39394a"), _stone("#45404a")]
	var patina := _material(Color("#34505c"), 0.45)
	var ash := _stone("#33324a", 0.42, 1.0)
	var coal := _material(Color("#ff783a"), 0.0, 1.5)
	_box(world, Vector3(50, 0.24, 44), Vector3(0, -0.31, -8), deep_stone)
	for row in range(-8, 4):
		for col in range(-8, 9):
			var p := Vector3(float(col) * 1.22 + (0.61 if row % 2 else 0.0), -0.12, row * 1.25)
			var tile_color: Material = floor_palette[posmod(col * 7 + row * 11, floor_palette.size())]
			_box(world, Vector3(1.20, 0.19, 1.22), p, tile_color)
	_column(world, 4.74, 4.58, 0.29, Vector3(0, -0.16, 0), deep_stone, 16)
	_column(world, 4.59, 4.48, 0.10, Vector3(0, -0.048, 0), slate, 16)
	_ring(world, 4.22, 0.024, Vector3(0, 0.018, 0), gild)
	_ring(world, 3.95, 0.012, Vector3(0, 0.018, 0), gild)
	_ring(world, 1.12, 0.018, Vector3(0, 0.014, 0), patina)
	for index in range(24):
		var angle := TAU * index / 24.0
		var point := Vector3(cos(angle) * 4.09, 0.02, sin(angle) * 4.09)
		_box(world, Vector3(0.26, 0.014, 0.045), point, gild, Vector3(0, -angle, 0))
		if index % 3 == 0:
			_box(world, Vector3(0.13, 0.012, 0.14), point * 0.90, gild, Vector3(0, -angle + PI * 0.25, 0))
	for axis in [-1, 1]:
		for band in [0.34, 0.69]:
			var inlay := _ring(world, band, 0.009, Vector3(axis * 0.77, 0.015, 0), gild)
			inlay.scale = Vector3(1.0, 1.0, 1.78)

	for side in [-1, 1]:
		_box(world, Vector3(0.88, 9.0, 27.0), Vector3(side * 8.7, 3.72, -6.5), ash)
		for row in range(5):
			var point := Vector3(side * (5.7 + row * 0.44), 0, -1.8 - row * 3.25)
			var shaft := deep_stone if row > 1 else slate
			_box(world, Vector3(1.55, 0.35, 1.5), point + Vector3.UP * 0.16, deep_stone)
			_column(world, 0.60, 0.44, 5.45, point + Vector3.UP * 2.9, shaft, 8)
			for height in [0.57, 1.03, 4.8, 5.35]:
				_column(world, 0.66, 0.66, 0.13, point + Vector3.UP * height, patina, 8)
			_box(world, Vector3(1.45, 0.3, 1.4), point + Vector3.UP * 5.6, deep_stone)
			if row < 3:
				var wall_x: float = side * 8.16
				_box(world, Vector3(0.18, 3.6, 2.4), Vector3(wall_x, 3.7, point.z - 1.5), deep_stone)
				_box(world, Vector3(0.22, 0.06, 2.45), Vector3(wall_x, 5.48, point.z - 1.5), gild)
				_box(world, Vector3(0.22, 0.08, 2.45), Vector3(wall_x, 1.91, point.z - 1.5), gild)
		var torch := Vector3(side * 5.05, 0, -0.28)
		_column(world, 0.42, 0.21, 1.01, torch + Vector3.UP * 0.48, patina, 8)
		_column(world, 0.17, 0.45, 0.28, torch + Vector3.UP * 1.02, gild, 10)
		_column(world, 0.31, 0.12, 0.18, torch + Vector3.UP * 1.19, coal, 9)
		var flame := _place(world, _flame_quad(), _flame_material(side * 3.7), torch + Vector3(0, 1.78, 0.06))
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flames.append(flame)
		torch_lights.append(_lamp(torch + Vector3.UP * 1.55, EMBER, 1.8, 6.5))

	# Repeated vaulted frames and a lit apse separate the middle and far planes.
	for depth in [-6.4, -10.4, -14.4]:
		for side in [-1, 1]:
			_box(world, Vector3(0.58, 3.4, 0.72), Vector3(side * 3.55, 1.65, depth), ash)
		for index in range(13):
			var angle := PI * (index + 0.5) / 13.0
			var stone := slate if index % 2 == 0 else deep_stone
			_box(world, Vector3(0.58, 0.96, 0.73),
				Vector3(cos(angle) * 3.55, 3.23 + sin(angle) * 3.10, depth),
				stone, Vector3(0, 0, angle))
	_box(world, Vector3(16.0, 8.0, 0.72), Vector3(0, 3.3, -17.5), ash)
	_build_oculus(gild, patina)
	_lamp(Vector3(0, 3.5, -15), Color("#ca7d46"), 4.5, 11)
	effects = Node3D.new()
	world.add_child(effects)
	region_details = Node3D.new()
	world.add_child(region_details)
	_add_atmosphere()

func _show_region(encounter: String) -> void:
	for detail in region_details.get_children():
		region_details.remove_child(detail)
		detail.queue_free()
	fill_light.light_color = Color("#72a8ff")
	rim_light.light_color = Color("#ffab59")
	vault_environment.fog_light_color = Color("#2b253c")
	if encounter == Campaign.KILN_MATRON:
		_show_glazing_kiln()
	elif encounter == Campaign.DROSS_SAINT:
		_show_casting_floor()
	elif encounter == Campaign.SALTCOIL:
		_show_saltwater_lock()
	elif encounter == Campaign.TIDEGLASS_PATROL:
		_show_patrol_shoal()
	elif encounter == Campaign.LOCKWARDEN:
		_show_lock_gate()
	elif encounter == Campaign.CASTING_CREW:
		_show_casting_beds()
	elif encounter == Campaign.KNELL_ECHOES:
		_show_rope_loft()
	elif encounter == Campaign.HUSH_ABBESS:
		_show_muffled_chapel()
	elif encounter == Campaign.BRINE_LEECHES:
		_show_salvage_pool()
	elif encounter == Campaign.KILN_SAPPERS:
		_show_sapper_trench()
	elif encounter == Campaign.VESPER_THIEVES:
		_show_vesper_nave()
	elif encounter == Campaign.MIMIC_POOL:
		_show_mimic_pool()
	elif encounter == Campaign.SLAG_HOUNDS:
		_show_slag_run()
	elif encounter == Campaign.LANTERN_WAKE:
		_show_wake_crypt()
	elif encounter == Campaign.REEF_SHELLBACKS:
		_show_reef_shelf()
	elif encounter == Campaign.EMBER_HUSKS:
		_show_husk_yard()
	elif encounter == Campaign.DIRGE_MOURNERS:
		_show_dirge_aisle()
	elif encounter == Campaign.WRECK_CREW:
		_show_wreck_hold()
	elif encounter == Campaign.BELLOWS_TWINS:
		_show_bellows_forge()
	elif encounter == Campaign.TOWER_CLOCK:
		_show_clock_loft()
	elif encounter == Campaign.BARNACLE_HULK:
		_show_breaker_yard()
	elif encounter == Campaign.REFLUX_SMELTER:
		_show_glass_works()
	elif encounter == Campaign.SILENT_VERGER:
		_show_quiet_chapel()
	elif encounter == Campaign.DROWNED_ANCHORITE:
		_show_sunken_mooring()
	elif encounter == Campaign.KILN_COLOSSUS:
		_show_kiln_mouth()
	elif encounter == Campaign.BELFRY_WATCHMAN:
		_show_watch_gallery()
	elif encounter == Campaign.SLAGWRIGHT:
		_show_slag_foundry()
	elif encounter == Campaign.MOURNING_HARP:
		_show_mourning_chantry()
	elif encounter == Campaign.LAST_WITNESS:
		_show_tribunal()
	elif encounter.begins_with("kiln_") or encounter == "furnace_cantor":
		fill_light.light_color = Color("#df714f")
		rim_light.light_color = Color("#ffbc78")
		vault_environment.fog_light_color = Color("#4a2b36")
		var coal := _material(Color("#c95035"), 0.16, 0.93)
		var iron := _material(Color("#3d2e38"), 0.42)
		for side in [-1, 1]:
			for depth in [-7.2, -4.0]:
				var position := Vector3(side * 4.35, 0.05, depth)
				_box(region_details, Vector3(0.86, 0.45, 2.88), position, iron)
				_box(region_details, Vector3(0.65, 0.025, 2.64), position + Vector3.UP * 0.24, coal)
	elif encounter == Campaign.SLUICEHEART:
		_show_sluice_chamber()
	elif encounter.begins_with("hollow_"):
		fill_light.light_color = Color("#70c6c5")
		rim_light.light_color = Color("#ac9aff")
		vault_environment.fog_light_color = Color("#282643")
		var iron := _material(Color("#475166"), 0.44)
		for side in [-1, 1]:
			for link in range(12):
				_ring(region_details, 0.14, 0.024, Vector3(side * 4.18, 2.1 + link * 0.21, -4.9),
					iron, PI * (0.50 if link % 2 else 0.35))
		if encounter == Campaign.DUET_ENCOUNTER:
			_show_weaving_loft()
	elif encounter == Campaign.TRIAL_ENCOUNTER:
		_show_underworks()

func _show_tribunal() -> void:
	fill_light.light_color = Color("#8ca2c8")
	rim_light.light_color = Color("#ead5a5")
	vault_environment.fog_light_color = Color("#2d354a")
	var slate := _stone("#525b70", 0.52)
	var ivory := _material(Color("#b9a586"), 0.40)
	var bronze := _material(Color("#66666a"), 0.63)
	var gild := _material(Color("#f2d591"), 0.28, 0.53)
	for index in range(3):
		var level := float(index) * 0.26
		_box(region_details, Vector3(5.4 - index * 0.53, 0.26, 1.61 - index * 0.19),
			Vector3(0, 0.14 + level, -6.35 - index * 0.07), slate)
		_box(region_details, Vector3(5.24 - index * 0.53, 0.045, 0.09),
			Vector3(0, 0.28 + level, -5.57 - index * 0.17), ivory)
	for side in [-1, 1]:
		var x: float = side * 3.86
		for depth in [-4.7, -6.05]:
			_box(region_details, Vector3(1.08, 0.40, 0.78), Vector3(x, 0.20, depth), slate)
			_box(region_details, Vector3(1.12, 0.13, 0.72), Vector3(x, 0.49, depth), ivory)
			_box(region_details, Vector3(1.12, 0.47, 0.17), Vector3(x, 0.77, depth - 0.32), bronze)
		var hanging := Vector3(side * 2.17, 2.06, -7.02)
		_box(region_details, Vector3(0.062, 2.64, 0.10), hanging + Vector3.UP * 1.32, bronze)
		_column(region_details, 0.37, 0.24, 0.56, hanging, slate, 6)
		_ring(region_details, 0.31, 0.034, hanging + Vector3.UP * 0.05, ivory)
		_column(region_details, 0.10, 0.09, 0.29, hanging + Vector3.BACK * 0.29, gild, 6)
		var lamp := _lamp(hanging + Vector3.BACK * 0.42, Color("#e5cfa7"), 1.85, 5.2)
		lamp.reparent(region_details)

func _show_casting_floor() -> void:
	fill_light.light_color = Color("#ba8faa")
	rim_light.light_color = Color("#ffa772")
	vault_environment.fog_light_color = Color("#432c39")
	var stone := _stone("#604944", 0.52)
	var iron := _material(Color("#4a3636"), 0.63)
	var bronze := _material(Color("#a7754b"), 0.58)
	var melt := _material(Color("#db5431"), 0.20, 0.95)
	for side in [-1, 1]:
		var x: float = side * 3.75
		_box(region_details, Vector3(0.95, 0.28, 2.25), Vector3(x, 0.16, -5.43), stone)
		_box(region_details, Vector3(0.68, 0.12, 1.96), Vector3(x, 0.31, -5.43), iron)
		_box(region_details, Vector3(0.41, 0.03, 1.65), Vector3(x, 0.38, -5.43), melt)
		for slat in range(6):
			_box(region_details, Vector3(0.76, 0.11, 0.08), Vector3(x, 0.47, -6.25 + 0.34 * slat), bronze)
		var gutter := _lamp(Vector3(x, 0.63, -5.0), SLAG_LIGHT, 2.2, 3.7)
		gutter.reparent(region_details)
		for index in range(3):
			var height := 1.15 + index * 0.27
			var hanger := Vector3(side * (1.24 + index * 0.61), height, -6.87)
			_box(region_details, Vector3(0.07, 3.95 - height, 0.08),
				Vector3(hanger.x, (height + 3.95) * 0.5, hanger.z), iron)
			_box(region_details, Vector3(0.41, 0.28, 0.40), hanger, bronze, Vector3(0.0, 0.0, side * 0.36))
	_box(region_details, Vector3(5.6, 0.21, 0.35), Vector3(0, 3.98, -6.87), stone)
	var furnace := _lamp(Vector3(0, 1.0, -6.4), Color("#ff6e50"), 3.7, 6.8)
	furnace.reparent(region_details)

func _show_saltwater_lock() -> void:
	fill_light.light_color = Color("#6ac2cb")
	rim_light.light_color = Color("#d1dba1")
	vault_environment.fog_light_color = Color("#263a4b")
	var stone := _stone("#45565d", 0.53)
	var deep := _material(Color("#19313d"), 0.32)
	var copper := _material(Color("#758d78"), 0.58)
	var water := _material(Color("#3aadb5"), 0.46, 0.32)
	var beacon := _material(Color("#83ebcc"), 0.12, 0.83)
	_box(region_details, Vector3(5.6, 0.24, 1.64), Vector3(0, 0.14, -6.45), stone)
	_box(region_details, Vector3(4.9, 0.055, 1.27), Vector3(0, 0.285, -6.47), deep)
	for side in [-1, 1]:
		var x: float = 3.84 * side
		_box(region_details, Vector3(0.94, 0.27, 1.44), Vector3(x, 0.15, -4.58), stone)
		_column(region_details, 0.19, 0.28, 1.59, Vector3(x, 1.10, -4.58), copper, 8)
		_ring(region_details, 0.32, 0.046, Vector3(x, 1.85, -4.58), copper, PI * 0.5)
		_column(region_details, 0.13, 0.13, 0.27, Vector3(x, 1.83, -4.55), beacon, 6)
		var lamp := _lamp(Vector3(x, 1.83, -4.42), BRINE_LIGHT, 1.92, 4.4)
		lamp.reparent(region_details)
	for index in range(7):
		var x := float(index - 3) * 0.62
		_box(region_details, Vector3(0.12, 1.90, 0.16), Vector3(x, 1.24, -6.85), copper)
		_box(region_details, Vector3(0.34, 0.024, 0.84), Vector3(x, 0.32, -6.34), water)
	_box(region_details, Vector3(4.88, 0.18, 0.23), Vector3(0, 2.14, -6.84), copper)
	_box(region_details, Vector3(4.28, 0.085, 0.12), Vector3(0, 1.13, -6.82), copper)
	var backlight := _lamp(Vector3(0, 0.62, -7.1), Color("#6edcca"), 4.8, 8.2)
	backlight.reparent(region_details)

func _show_patrol_shoal() -> void:
	fill_light.light_color = Color("#79c7d2")
	rim_light.light_color = Color("#e4ba82")
	vault_environment.fog_light_color = Color("#263b47")
	var stone := _stone("#3d5964", 0.51)
	var seawater := _material(Color("#277387"), 0.37, 0.23)
	var glass := _material(Color("#6bc4d1"), 0.27, 0.16)
	var bronze := _material(Color("#907b61"), 0.49, 0.48)
	# Three offset channels mark the patrol path while leaving the near floor
	# clear for the two shadow-casting rigs and their target circles.
	for row in range(3):
		var z := -1.55 - row * 1.21
		_box(region_details, Vector3(6.10, 0.080, 0.78), Vector3(1.05, 0.015, z), stone)
		_box(region_details, Vector3(5.73, 0.025, 0.53), Vector3(1.05, 0.067, z), seawater)
		for tile in range(5):
			var x := -1.19 + tile * 1.12 + (0.43 if row % 2 else 0.0)
			_box(region_details, Vector3(0.40, 0.018, 0.16),
				Vector3(x, 0.084, z + 0.10), glass,
				Vector3(0, 0, (tile % 3 - 1) * 0.16))
	for side in [-1, 1]:
		var x: float = side * 4.16
		_box(region_details, Vector3(0.47, 0.18, 2.05), Vector3(x, 0.09, -3.30), stone)
		_column(region_details, 0.18, 0.22, 1.32, Vector3(x, 0.76, -5.28), bronze, 7)
		_ring(region_details, 0.26, 0.036, Vector3(x, 1.45, -5.28), bronze, PI * 0.5)

func _show_lock_gate() -> void:
	fill_light.light_color = Color("#8bbdc7")
	rim_light.light_color = Color("#ffc68d")
	vault_environment.fog_light_color = Color("#28393e")
	var stone := _stone("#46575d", 0.61)
	var iron := _material(Color("#3c4246"), 0.52)
	var brass := _material(Color("#a0815e"), 0.58)
	var channel := _material(Color("#245766"), 0.30, 0.18)
	var glint := _material(Color("#4b8f9b"), 0.21, 0.65)
	for side in [-1, 1]:
		var frame_x: float = side * 3.74
		_box(region_details, Vector3(0.61, 0.20, 4.80), Vector3(frame_x, 0.071, -3.54), stone)
		_box(region_details, Vector3(0.35, 0.058, 4.65), Vector3(frame_x, 0.19, -3.54), channel)
		for plate in range(7):
			var depth := -1.56 - plate * 0.68
			_box(region_details, Vector3(0.43, 0.025, 0.085), Vector3(frame_x, 0.222, depth),
				brass if plate % 2 else iron)
		_box(region_details, Vector3(0.76, 0.31, 0.68), Vector3(frame_x, 0.27, -6.13), stone)
		_box(region_details, Vector3(0.13, 2.34, 0.24), Vector3(frame_x - side * 0.31, 1.42, -6.11), iron)
		var pulley := Vector3(frame_x, 2.45, -6.08)
		_ring(region_details, 0.38, 0.050, pulley, brass, PI * 0.5)
		_box(region_details, Vector3(0.13, 0.13, 0.19), pulley, brass)
		for cord in [-1, 1]:
			var cord_x: float = frame_x + cord * 0.245
			_box(region_details, Vector3(0.027, 1.58, 0.03), Vector3(cord_x, 1.58, -6.07), brass)
		_box(region_details, Vector3(0.48, 0.52, 0.26), Vector3(frame_x, 0.88, -6.05), iron)
		_box(region_details, Vector3(0.30, 0.096, 0.31), Vector3(frame_x, 0.94, -6.04), glint)
		var guide_lamp := _lamp(Vector3(frame_x, 0.52, -5.76), Color("#5cadaf"), 2.6, 4.4)
		guide_lamp.reparent(region_details)
	_box(region_details, Vector3(5.26, 0.15, 0.64), Vector3(0, 0.068, -5.85), channel)
	_box(region_details, Vector3(5.16, 0.029, 0.06), Vector3(0, 0.151, -5.64), glint)

func _show_watch_gallery() -> void:
	fill_light.light_color = Color("#6a7090")
	rim_light.light_color = Color("#ffe8b8")
	vault_environment.fog_light_color = Color("#14161e")
	var stone := _stone("#40424c", 0.30)
	var wood := _material(Color("#3a2a20"), 0.0, 0.0)
	var night := _material(Color("#1a2240"), 0.0, 0.4)
	# A watch gallery high in the tower: a night-dark arched window, a railing,
	# a stool and a row of hour candles burnt to different heights.
	_box(region_details, Vector3(6.4, 2.8, 0.5), Vector3(0.3, 1.4, -6.0), stone)
	_box(region_details, Vector3(1.4, 1.8, 0.05), Vector3(0.3, 1.6, -5.72), night)
	_box(region_details, Vector3(5.0, 0.08, 0.08), Vector3(0.3, 1.0, -5.3), wood)
	for post in range(6):
		_box(region_details, Vector3(0.06, 1.0, 0.06), Vector3(-2.2 + post * 1.0, 0.5, -5.3), wood)
	_box(region_details, Vector3(0.4, 0.5, 0.4), Vector3(-2.4, 0.25, -4.8), wood)
	var glow := _lamp(Vector3(0.3, 1.8, -5.5), Color("#8090c0"), 0.8, 4.0)
	glow.reparent(region_details)

func _show_kiln_mouth() -> void:
	fill_light.light_color = Color("#c07a4a")
	rim_light.light_color = Color("#ffd8a8")
	vault_environment.fog_light_color = Color("#2e1a10")
	var brick := _stone("#6a3a28", 0.30)
	var molten := _material(Color("#ff7a2a"), 0.0, 2.2)
	var iron := _material(Color("#3f3d3b"), 0.7, 0.0)
	# The open mouth of a great kiln: a brick arch around a glowing firebox,
	# stacks of fired bricks and an iron rake leaning against the wall.
	_box(region_details, Vector3(6.4, 2.8, 0.6), Vector3(0.3, 1.4, -6.0), brick)
	_box(region_details, Vector3(1.6, 1.2, 0.05), Vector3(0.3, 0.8, -5.68), molten)
	_box(region_details, Vector3(2.0, 0.3, 0.3), Vector3(0.3, 1.55, -5.6), brick)
	for stack in range(3):
		_box(region_details, Vector3(0.6, 0.4 + stack * 0.2, 0.4), Vector3(-2.4 + stack * 0.7, 0.2 + stack * 0.1, -5.2), brick)
	_box(region_details, Vector3(0.05, 2.0, 0.05), Vector3(2.6, 1.0, -5.5), iron, Vector3(0, 0, 0.25))
	var glow := _lamp(Vector3(0.3, 0.9, -5.2), Color("#ff7a2a"), 1.6, 4.5)
	glow.reparent(region_details)

func _show_sunken_mooring() -> void:
	fill_light.light_color = Color("#6f9a96")
	rim_light.light_color = Color("#d8f0ea")
	vault_environment.fog_light_color = Color("#16262a")
	var stone := _stone("#3e4a4c", 0.30)
	var iron := _material(Color("#3f3d3b"), 0.7, 0.0)
	var water := _material(Color("#1f4a4c"), 0.2, 0.2)
	# A flooded mooring basin: a quay wall with iron bollards and rings,
	# slack chains dropping into still green water.
	_box(region_details, Vector3(6.4, 2.4, 0.6), Vector3(0.3, 1.2, -6.0), stone)
	for bollard in range(4):
		_box(region_details, Vector3(0.3, 0.5, 0.3), Vector3(-2.0 + bollard * 1.5, 2.65, -5.9), iron)
		_box(region_details, Vector3(0.05, 1.6, 0.05), Vector3(-2.0 + bollard * 1.5, 1.6, -5.6), iron, Vector3(0, 0, 0.12 * ((bollard % 2) * 2 - 1)))
	_box(region_details, Vector3(5.0, 0.04, 1.2), Vector3(0.3, 0.03, -5.0), water)

func _show_quiet_chapel() -> void:
	fill_light.light_color = Color("#8f8aa0")
	rim_light.light_color = Color("#e6dcc8")
	vault_environment.fog_light_color = Color("#24222a")
	var stone := _stone("#4a4850", 0.30)
	var wood := _material(Color("#3a2a20"), 0.0, 0.0)
	var wax := _material(Color("#efe4cc"), 0.0, 0.3)
	# A side chapel: a screen of dark pews, a row of unlit votive candles and
	# a bell hung shrouded in cloth so it cannot ring.
	_box(region_details, Vector3(6.0, 2.8, 0.5), Vector3(0.3, 1.4, -6.0), stone)
	for pew in range(3):
		_box(region_details, Vector3(2.2, 0.5, 0.18), Vector3(-1.6 + pew * 1.9, 0.25, -5.0), wood)
	for candle in range(9):
		_box(region_details, Vector3(0.06, 0.18 + (candle % 3) * 0.06, 0.06), Vector3(-1.2 + candle * 0.3, 0.98, -5.6), wax)
	_box(region_details, Vector3(4.0, 0.08, 0.3), Vector3(0.0, 0.86, -5.6), wood)
	var shroud := _material(Color("#6a6460"), 0.0, 0.0)
	_box(region_details, Vector3(0.9, 1.0, 0.9), Vector3(2.4, 2.4, -5.4), shroud)

func _show_glass_works() -> void:
	fill_light.light_color = Color("#b88a66")
	rim_light.light_color = Color("#e8f2f4")
	vault_environment.fog_light_color = Color("#2e2018")
	var stone := _stone("#5a4a40", 0.30)
	var glass := _material(Color("#cfe6ee"), 0.4, 0.4)
	var melt := _material(Color("#ff8a3c"), 0.0, 2.0)
	# A glassworks: a cooling rack of mirrored panes beside a sunken pouring trough.
	_box(region_details, Vector3(6.4, 2.6, 0.5), Vector3(0.3, 1.3, -6.0), stone)
	for pane in range(8):
		_box(region_details, Vector3(0.5, 0.8, 0.03), Vector3(-2.2 + pane * 0.6, 1.3 + (pane % 2) * 0.2, -5.6), glass, Vector3(0, 0.25 * ((pane % 3) - 1), 0))
	_box(region_details, Vector3(3.0, 0.06, 0.4), Vector3(0.6, 0.05, -4.6), melt)
	var glow := _lamp(Vector3(0.6, 0.5, -4.6), Color("#ff8a3c"), 1.4, 4.0)
	glow.reparent(region_details)

func _show_breaker_yard() -> void:
	fill_light.light_color = Color("#6f9ea4")
	rim_light.light_color = Color("#d6f0ec")
	vault_environment.fog_light_color = Color("#1a2e30")
	var plate := _material(Color("#3f5a5c"), 0.6)
	var rust := _material(Color("#7a4a2c"), 0.3)
	var water := _material(Color("#1f4f58"), 0.2, 0.4)
	# A ship-breaking yard at low tide: a stripped hull section, chains and pooled water.
	_box(region_details, Vector3(6.6, 0.05, 2.4), Vector3(0.3, 0.03, -4.8), water)
	_box(region_details, Vector3(3.8, 2.0, 0.2), Vector3(-0.6, 1.0, -5.9), plate, Vector3(0, 0.1, 0.04))
	for rivet in range(10):
		_box(region_details, Vector3(0.08, 0.08, 0.06), Vector3(-2.3 + rivet * 0.38, 1.7, -5.78), rust)
	for link in range(9):
		_box(region_details, Vector3(0.07, 0.16, 0.07), Vector3(2.0, 2.4 - link * 0.18, -5.2), rust)
	_column(region_details, 0.5, 0.5, 0.18, Vector3(2.2, 0.09, -4.4), rust, 10)
	var glow := _lamp(Vector3(0.3, 0.6, -4.8), Color("#7fd8d0"), 1.3, 4.0)
	glow.reparent(region_details)

func _show_clock_loft() -> void:
	fill_light.light_color = Color("#9a96b0")
	rim_light.light_color = Color("#f0e8d8")
	vault_environment.fog_light_color = Color("#24222c")
	var wood := _material(Color("#3a2e26"), 0.05)
	var brass := _material(Color("#b08a52"), 0.3, 0.8)
	var glass := _material(Color("#8f8468"), 0.1, 0.35)
	# A clock loft: the back of a great dial, gear trains and a long drive shaft.
	var dial := Vector3(0.3, 1.75, -6.0)
	_column(region_details, 1.5, 1.5, 0.10, dial, glass, 48).rotation.x = PI * 0.5
	_ring(region_details, 1.52, 0.09, dial, brass, PI * 0.5)
	_ring(region_details, 1.05, 0.025, dial + Vector3(0, 0, 0.07), wood, PI * 0.5)
	for hour in range(12):
		var turn := hour * TAU / 12.0
		_box(region_details, Vector3(0.07, 0.30, 0.04), dial + Vector3(sin(turn) * 1.25, cos(turn) * 1.25, 0.07),
			wood, Vector3(0, 0, -turn))
	_box(region_details, Vector3(0.09, 1.0, 0.04), dial + Vector3(0.20, 0.42, 0.10), wood, Vector3(0, 0, -0.45))
	_box(region_details, Vector3(0.11, 0.7, 0.04), dial + Vector3(-0.26, 0.15, 0.10), wood, Vector3(0, 0, 1.05))
	for gear in range(4):
		var at := Vector3(-2.2 + gear * 1.5, 0.9 + (gear % 2) * 0.6, -5.4)
		if _prop("gear", at, 0.0, 0.85 + (gear % 2) * 0.4) == null:
			_ring(region_details, 0.32 + (gear % 2) * 0.12, 0.05, at, brass)
	_box(region_details, Vector3(5.6, 0.08, 0.08), Vector3(0.3, 2.1, -5.3), brass)
	for post in range(5):
		_box(region_details, Vector3(0.14, 2.4, 0.14), Vector3(-2.4 + post * 1.35, 1.2, -5.6), wood)
	var glow := _lamp(Vector3(0.3, 1.8, -5.6), MIDNIGHT_LIGHT, 1.2, 4.5)
	glow.reparent(region_details)

func _show_bellows_forge() -> void:
	fill_light.light_color = Color("#c08a5a")
	rim_light.light_color = Color("#ffe2c0")
	vault_environment.fog_light_color = Color("#34200f")
	var stone := _stone("#5a4a40", 0.30)
	var iron := _material(Color("#4a4540"), 0.4, 0.7)
	var coal := _material(Color("#ff7a2a"), 0.0, 2.0)
	# A great forge hearth with a cold chain hoist and an anvil between the twins' stalls.
	_box(region_details, Vector3(6.4, 2.6, 0.5), Vector3(0.3, 1.3, -6.0), stone)
	_box(region_details, Vector3(2.4, 1.0, 1.0), Vector3(0.3, 0.5, -5.2), stone)
	_box(region_details, Vector3(2.0, 0.06, 0.7), Vector3(0.3, 1.03, -5.2), coal)
	_box(region_details, Vector3(0.6, 0.35, 0.3), Vector3(-2.0, 0.42, -4.6), iron)
	_box(region_details, Vector3(0.3, 0.3, 0.25), Vector3(-2.0, 0.12, -4.6), iron)
	for link in range(8):
		_box(region_details, Vector3(0.05, 0.14, 0.05), Vector3(2.3, 2.5 - link * 0.16, -5.0), iron)
	var glow := _lamp(Vector3(0.3, 1.4, -5.0), STOKE_LIGHT, 1.6, 4.5)
	glow.reparent(region_details)

func _show_wreck_hold() -> void:
	fill_light.light_color = Color("#5f9aa0")
	rim_light.light_color = Color("#cfeee8")
	vault_environment.fog_light_color = Color("#16282c")
	var timber := _material(Color("#3b2e22"), 0.05)
	var water := _material(Color("#1f4f58"), 0.2, 0.4)
	var rope := _material(Color("#8a7650"), 0.0)
	# A flooded ship's hold: curved ribs, a sunken deck and a hanging ship's bell.
	_box(region_details, Vector3(6.6, 0.05, 2.4), Vector3(0.3, 0.03, -4.8), water)
	for rib in range(7):
		var x := -2.6 + rib * 0.95
		_box(region_details, Vector3(0.16, 2.6, 0.16), Vector3(x, 1.2, -5.6), timber, Vector3(0, 0, 0.10 * (1 if x < 0.3 else -1)))
	_box(region_details, Vector3(6.4, 0.16, 0.16), Vector3(0.3, 2.45, -5.6), timber)
	_box(region_details, Vector3(2.2, 0.10, 0.9), Vector3(-1.6, 0.25, -4.4), timber, Vector3(0, 0.2, 0.12))
	_box(region_details, Vector3(0.03, 0.6, 0.03), Vector3(1.6, 2.1, -5.2), rope)
	_column(region_details, 0.26, 0.12, 0.34, Vector3(1.6, 1.65, -5.2), _material(Color("#9a7a3e"), 0.3, 0.7), 12)
	var glow := _lamp(Vector3(0.3, 0.5, -4.8), MUSTER_LIGHT, 1.3, 4.0)
	glow.reparent(region_details)

func _show_dirge_aisle() -> void:
	fill_light.light_color = Color("#8a90b8")
	rim_light.light_color = Color("#dce2ff")
	vault_environment.fog_light_color = Color("#262a3c")
	var stone := _stone("#4a4a56", 0.30)
	var wood := _material(Color("#3a2c26"), 0.05)
	var cloth := _material(Color("#1e1c24"), 0.0)
	var wax := _material(Color("#e4d8bc"), 0.0, 0.3)
	# A funeral aisle: a black-draped bell on a low frame between rows of mourning candles.
	_box(region_details, Vector3(6.4, 2.6, 0.4), Vector3(0.3, 1.3, -6.0), stone)
	_box(region_details, Vector3(1.6, 0.12, 0.12), Vector3(0.3, 2.0, -5.0), wood)
	for side in [-1, 1]:
		_box(region_details, Vector3(0.12, 2.0, 0.12), Vector3(0.3 + side * 0.75, 1.0, -5.0), wood)
	_column(region_details, 0.48, 0.22, 0.8, Vector3(0.3, 1.5, -5.0), cloth, 14)
	for row in range(2):
		for slot in range(6):
			var at := Vector3(-2.4 + slot * 0.55 + (3.2 if slot >= 3 else 0.0), 0.0, -4.6 + row * 0.4)
			_box(region_details, Vector3(0.06, 0.24 + (slot % 2) * 0.1, 0.06), at + Vector3(0, 0.14, 0), wax)
	var glow := _lamp(Vector3(0.3, 0.6, -4.6), GRIEF_LIGHT, 1.2, 4.0)
	glow.reparent(region_details)

func _show_husk_yard() -> void:
	fill_light.light_color = Color("#c48058")
	rim_light.light_color = Color("#ffd0a0")
	vault_environment.fog_light_color = Color("#3a2418")
	var brick := _stone("#55382c", 0.30)
	var clay := _material(Color("#7a5a46"), 0.0)
	var coal := _material(Color("#ff7a30"), 0.0, 1.6)
	# A drying yard before a beehive kiln: rows of unfired clay husks and a coal bed.
	_box(region_details, Vector3(6.4, 2.4, 0.4), Vector3(0.3, 1.2, -6.0), brick)
	_box(region_details, Vector3(1.0, 1.2, 0.42), Vector3(0.3, 0.6, -5.8), coal)
	for row in range(2):
		for slot in range(5):
			var at := Vector3(-2.4 + slot * 1.25 + row * 0.6, 0.0, -5.0 + row * 0.5)
			_column(region_details, 0.16, 0.20, 0.7 - row * 0.15, at + Vector3(0, 0.35 - row * 0.07, 0), clay, 8)
	_box(region_details, Vector3(2.0, 0.08, 0.8), Vector3(0.3, 0.05, -4.2), coal)
	var glow := _lamp(Vector3(0.3, 0.8, -5.2), Color("#ff9a50"), 1.8, 4.5)
	glow.reparent(region_details)

func _show_reef_shelf() -> void:
	fill_light.light_color = Color("#6fa6ae")
	rim_light.light_color = Color("#d6f4f0")
	vault_environment.fog_light_color = Color("#1e3438")
	var stone := _stone("#4a5a58", 0.30)
	var coral := _material(Color("#c8664f"), 0.0, 0.15)
	var shell := _material(Color("#a28f6e"), 0.1)
	var water := _material(Color("#2a6670"), 0.2, 0.4)
	# A flooded reef shelf: a breached sea wall, coral growth and shed shells.
	_box(region_details, Vector3(6.4, 2.2, 0.4), Vector3(0.3, 1.1, -6.0), stone)
	_box(region_details, Vector3(6.6, 0.05, 2.2), Vector3(0.3, 0.03, -4.8), water)
	for branch in range(9):
		var x := -2.6 + branch * 0.65
		if _prop("coral", Vector3(x, 0.0, -5.5 + (branch % 2) * 0.35), 0.5 * ((branch % 3) - 1), 0.85 + (branch % 3) * 0.35) == null:
			_box(region_details, Vector3(0.07, 0.5 + (branch % 3) * 0.25, 0.07), Vector3(x, 0.35, -5.5), coral,
				Vector3(0, 0, 0.15 * ((branch % 3) - 1)))
	for piece in range(4):
		if _prop("shells", Vector3(-2.4 + piece * 1.6, 0.0, -4.2 - (piece % 2) * 0.4), piece * 0.9, 1.2) == null:
			_column(region_details, 0.34, 0.08, 0.20, Vector3(-2.4 + piece * 1.6, 0.10, -4.2 - (piece % 2) * 0.4), shell, 8)
	var glow := _lamp(Vector3(0.3, 0.6, -5.0), Color("#7fd8d0"), 1.4, 4.0)
	glow.reparent(region_details)

func _show_wake_crypt() -> void:
	fill_light.light_color = Color("#8a86b0")
	rim_light.light_color = Color("#e0d8ff")
	vault_environment.fog_light_color = Color("#262236")
	var stone := _stone("#4c4a56", 0.30)
	var wood := _material(Color("#40302a"), 0.05)
	var cloth := _material(Color("#2a2730"), 0.0)
	var wax := _material(Color("#e8dcc0"), 0.0, 0.3)
	# A wake: a draped bier between two candle stands, with burial niches behind.
	_box(region_details, Vector3(6.4, 2.6, 0.4), Vector3(0.3, 1.3, -6.0), stone)
	for niche in range(5):
		_box(region_details, Vector3(0.8, 0.42, 0.2), Vector3(-2.0 + niche * 1.1, 1.5 + (niche % 2) * 0.6, -5.78), cloth)
	if _prop("bier", Vector3(0.3, 0.0, -4.6)) == null:
		_box(region_details, Vector3(2.2, 0.5, 0.9), Vector3(0.3, 0.45, -4.6), wood)
		_box(region_details, Vector3(2.4, 0.12, 1.1), Vector3(0.3, 0.74, -4.6), cloth)
	for side in [-1, 1]:
		var at := Vector3(0.3 + side * 1.7, 0.0, -4.6)
		if _prop("candelabra_lit", at, 0.0, 0.9) == null:
			_box(region_details, Vector3(0.06, 1.2, 0.06), at + Vector3(0, 0.6, 0), wood)
			for candle in range(3):
				_box(region_details, Vector3(0.06, 0.2, 0.06), at + Vector3((candle - 1) * 0.12, 1.3, 0), wax)
		var glow := _lamp(at + Vector3(0, 1.5, 0), LULL_LIGHT, 0.9, 3.0)
		glow.reparent(region_details)

func _show_slag_run() -> void:
	fill_light.light_color = Color("#c27a52")
	rim_light.light_color = Color("#ffc890")
	vault_environment.fog_light_color = Color("#3a241a")
	var brick := _stone("#4e3a32", 0.30)
	var slag := _material(PACK_LIGHT, 0.0, 1.8)
	var crust := _material(Color("#2c2320"), 0.1)
	# A tapping floor: slag runs from a kiln mouth along stone channels past cooling heaps.
	_box(region_details, Vector3(6.4, 2.2, 0.4), Vector3(0.3, 1.1, -5.9), brick)
	_box(region_details, Vector3(1.2, 0.9, 0.42), Vector3(0.3, 0.6, -5.7), slag)
	for run in range(2):
		var x := -0.6 + run * 1.8
		_box(region_details, Vector3(0.36, 0.08, 2.4), Vector3(x, 0.04, -4.4), brick)
		_box(region_details, Vector3(0.20, 0.09, 2.3), Vector3(x, 0.05, -4.4), slag)
	for heap in range(4):
		var at := Vector3(-2.8 + heap * 1.9, 0.0, -4.6 + (heap % 2) * 0.5)
		if _prop("slag", at, heap * 1.4, 1.1) == null:
			_column(region_details, 0.42, 0.10, 0.36, at + Vector3(0, 0.18, 0), crust, 9)
	var glow := _lamp(Vector3(0.3, 0.9, -5.2), PACK_LIGHT, 1.8, 4.5)
	glow.reparent(region_details)

func _show_mimic_pool() -> void:
	fill_light.light_color = Color("#79aab4")
	rim_light.light_color = Color("#d4f2f4")
	vault_environment.fog_light_color = Color("#20363c")
	var stone := _stone("#4b5a5c", 0.30)
	var brine := _material(Color("#2a6b72"), 0.15, 0.6)
	var glass := _material(Color("#a9d6dc"), 0.5, 0.4)
	var kelp := _material(Color("#3b6b44"), 0.0)
	# A tidal pool ringed with stones, with mirror-bright shards set into its rim.
	_column(region_details, 2.6, 2.6, 0.06, Vector3(0.3, 0.03, -4.8), _molten_surface(brine.albedo_color, 0.6), 48)
	for rock in range(14):
		var angle := float(rock) * TAU / 14.0
		var at := Vector3(0.3 + cos(angle) * 2.7, 0.0, -4.8 + sin(angle) * 1.2)
		if _prop("rocks", at, -angle, 0.95 + (rock % 3) * 0.2) == null:
			_box(region_details, Vector3(0.5, 0.26 + (rock % 3) * 0.1, 0.4), at + Vector3(0, 0.14, 0), stone,
				Vector3(0, angle, 0.1 * ((rock % 3) - 1)))
		if rock % 3 == 0:
			if _prop("shards", at + Vector3(0, 0.10, -0.12), angle, 1.1) == null:
				_box(region_details, Vector3(0.05, 0.4, 0.22), at + Vector3(0, 0.46, 0), glass, Vector3(0, angle, 0.2))
	for strand in range(6):
		var x := -2.2 + strand * 0.9
		if _prop("kelp", Vector3(x, 0.0, -6.3), strand * 1.9, 0.9 + (strand % 2) * 0.25) == null:
			_box(region_details, Vector3(0.05, 1.1 + (strand % 2) * 0.4, 0.05), Vector3(x, 0.6, -6.0), kelp,
				Vector3(0, 0, 0.1 * ((strand % 3) - 1)))
	var glow := _lamp(Vector3(0.3, 0.6, -4.8), Color("#6fd8d0"), 1.6, 4.0)
	glow.reparent(region_details)

func _show_vesper_nave() -> void:
	fill_light.light_color = Color("#8f9ac8")
	rim_light.light_color = Color("#cfd9ff")
	vault_environment.fog_light_color = Color("#2c3048")
	var wood := _material(Color("#3e3029"), 0.05)
	var wax := _material(Color("#ded5bd"), 0.0, 0.2)
	var iron := _material(Color("#4a4b52"), 0.6)
	var ember := _material(Color("#ffc27a"), 0.0, 2.0)
	# A dim vesper nave: two rows of pews, a stand of snuffed candles and one still lit.
	for row in range(3):
		for side in [-1, 1]:
			var at := Vector3(side * 2.2 + 0.3, 0.0, -3.6 - row * 0.8)
			if _prop("pew", at) == null:
				_box(region_details, Vector3(1.6, 0.42, 0.34), at + Vector3(0, 0.21, 0), wood)
				_box(region_details, Vector3(1.6, 0.56, 0.06), at + Vector3(0, 0.70, -0.16), wood)
	var stand := Vector3(0.3, 0.0, -5.6)
	if _prop("candelabra", stand, 0.0, 1.15) == null:
		_column(region_details, 0.05, 0.05, 1.4, stand + Vector3(0, 0.7, 0), iron, 8)
		_box(region_details, Vector3(1.6, 0.05, 0.30), stand + Vector3(0, 1.4, 0), iron)
		for candle in range(7):
			var at := stand + Vector3(-0.7 + candle * 0.23, 1.52 + (candle % 3) * 0.05, 0)
			_column(region_details, 0.035, 0.035, 0.20 + (candle % 3) * 0.10, at, wax, 8)
			if candle == 3:
				_box(region_details, Vector3(0.03, 0.07, 0.03), at + Vector3(0, 0.18 + 0.05, 0), ember)
	var glow := _lamp(stand + Vector3(0, 1.9, 0.4), Color("#ffc27a"), 1.4, 3.4)
	glow.reparent(region_details)

func _show_sapper_trench() -> void:
	fill_light.light_color = Color("#c08a62")
	rim_light.light_color = Color("#ffd2a0")
	vault_environment.fog_light_color = Color("#3c2a22")
	var brick := _stone("#5a3f33", 0.30)
	var timber := _material(Color("#4a362a"), 0.05)
	var iron := _material(Color("#4c4846"), 0.6)
	var ember := _material(FUSE_LIGHT, 0.0, 1.6)
	# A breached kiln wall shored with timbers, with powder kegs and a fuse spool.
	_box(region_details, Vector3(6.0, 2.4, 0.4), Vector3(0.3, 1.2, -5.8), brick)
	_box(region_details, Vector3(1.4, 1.1, 0.42), Vector3(-0.4, 1.3, -5.6), ember)
	for prop in range(4):
		var x := -2.2 + prop * 1.4
		_box(region_details, Vector3(0.18, 2.6, 0.18), Vector3(x, 1.3, -5.3), timber, Vector3(0, 0, 0.08 * (prop - 1.5)))
	_box(region_details, Vector3(6.2, 0.20, 0.22), Vector3(0.3, 2.55, -5.3), timber)
	for keg in range(3):
		var at := Vector3(-2.8 + keg * 0.55, 0.0, -4.2 + (keg % 2) * 0.3)
		if _prop("keg", at, keg * 2.0) == null:
			_column(region_details, 0.22, 0.20, 0.5, at + Vector3(0, 0.25, 0), timber, 12)
			_ring(region_details, 0.23, 0.02, at + Vector3(0, 0.12, 0), iron)
			_ring(region_details, 0.23, 0.02, at + Vector3(0, 0.38, 0), iron)
	_column(region_details, 0.30, 0.30, 0.20, Vector3(3.2, 0.3, -4.0), timber, 14)
	var glow := _lamp(Vector3(-0.4, 1.4, -5.2), FUSE_LIGHT, 1.8, 4.0)
	glow.reparent(region_details)

func _show_salvage_pool() -> void:
	fill_light.light_color = Color("#7fb2a6")
	rim_light.light_color = Color("#c9efe2")
	vault_environment.fog_light_color = Color("#22383a")
	var iron := _material(Color("#4a5257"), 0.6)
	var rust := _material(Color("#8a4f34"), 0.35)
	var brine := _material(Color("#2f6f6a"), 0.1, 0.5)
	var kelp := _material(Color("#3c6a3d"), 0.0)
	# A flooded salvage pit: a brine channel, a sunken hull rib cage and hanging chains.
	_box(region_details, Vector3(5.6, 0.06, 1.1), Vector3(0.3, 0.03, -4.6), brine)
	for rib in range(5):
		var at := Vector3(-2.0 + rib * 1.0, 0.0, -5.4)
		_box(region_details, Vector3(0.16, 2.2 - abs(rib - 2) * 0.3, 0.18), at + Vector3(0, 1.1 - abs(rib - 2) * 0.15, 0), rust,
			Vector3(0, 0, (rib - 2) * 0.12))
	_box(region_details, Vector3(4.6, 0.18, 0.22), Vector3(0.0, 2.05, -5.4), rust)
	for chain in range(4):
		var x := -1.6 + chain * 1.1
		for link in range(6):
			_ring(region_details, 0.07, 0.02, Vector3(x, 3.6 - link * 0.16, -4.9), iron, PI * 0.5 * (link % 2))
	for strand in range(7):
		var x := -2.6 + strand * 0.85
		if _prop("kelp", Vector3(x, 0.0, -4.2 - (strand % 2) * 0.6), strand * 1.7, 0.6 + (strand % 3) * 0.2) == null:
			_box(region_details, Vector3(0.05, 0.9 + (strand % 3) * 0.3, 0.05), Vector3(x, 0.5, -4.2 - (strand % 2) * 0.6), kelp,
				Vector3(0, 0, 0.12 * ((strand % 3) - 1)))
	var glow := _lamp(Vector3(0.3, 0.5, -4.4), Color("#5fd1bd"), 1.6, 4.2)
	glow.reparent(region_details)

func _show_muffled_chapel() -> void:
	fill_light.light_color = Color("#b9a98c")
	rim_light.light_color = Color("#e9dcc0")
	vault_environment.fog_light_color = Color("#3b3540")
	var slate := _stone("#4a4652", 0.34)
	var linen := _material(Color("#cfc6b4"), 0.0)
	var bronze := _material(Color("#a5845c"), 0.55)
	var wax := _material(Color("#efe4c6"), 0.0, 0.25)
	var flame := _material(REQUIEM_LIGHT, 0.0, 2.4)
	# A choir screen of slate with bells hung behind it, each bound in linen.
	_box(region_details, Vector3(6.2, 1.1, 0.34), Vector3(0.4, 0.55, -5.4), slate)
	for index in range(5):
		var at := Vector3(-1.9 + index * 1.15, 2.6 + (index % 2) * 0.35, -5.7)
		_column(region_details, 0.02, 0.02, 1.2, at + Vector3(0, 0.95, 0), bronze, 6)
		_column(region_details, 0.36, 0.18, 0.62, at, bronze, 14)
		_column(region_details, 0.38, 0.30, 0.34, at + Vector3(0, -0.06, 0), linen, 14)
	# Banks of votive candles on either side of the floor.
	for side in [-1, 1]:
		var base := Vector3(side * 3.3 + 0.4, 0.0, -3.4)
		_box(region_details, Vector3(1.2, 0.36, 0.6), base + Vector3(0, 0.18, 0), slate)
		for candle in range(5):
			var at := base + Vector3(-0.45 + candle * 0.22, 0.48 + (candle % 2) * 0.08, 0.0)
			_column(region_details, 0.045, 0.045, 0.22 + (candle % 2) * 0.16, at, wax, 8)
			_box(region_details, Vector3(0.03, 0.07, 0.03), at + Vector3(0, 0.16 + (candle % 2) * 0.08, 0), flame)
		var glow := _lamp(base + Vector3(0, 1.0, 0.3), REQUIEM_LIGHT, 1.8, 3.6)
		glow.reparent(region_details)

func _show_rope_loft() -> void:
	fill_light.light_color = Color("#9a8fd0")
	rim_light.light_color = Color("#d7c8ff")
	vault_environment.fog_light_color = Color("#3a3550")
	var slate := _stone("#47475a", 0.38)
	var timber := _material(Color("#4e3b33"), 0.05)
	var rope := _material(Color("#b39a74"), 0.0)
	var bronze := _material(Color("#a98863"), 0.55)
	var cloth := _material(Color("#6d6185"), 0.0)
	var lilac := _material(ECHO_LIGHT, 0.0, 0.9)
	# A ringing loft: a timber frame overhead with bellropes falling to the floor.
	_box(region_details, Vector3(6.4, 0.24, 0.30), Vector3(0.3, 4.15, -3.6), timber)
	_box(region_details, Vector3(6.4, 0.24, 0.30), Vector3(0.3, 4.15, -5.4), timber)
	for post in [-2.7, 3.3]:
		_box(region_details, Vector3(0.30, 4.2, 0.30), Vector3(post, 2.05, -3.6), timber)
	for index in range(7):
		var x := -2.2 + index * 0.82
		var z := -3.6 - (index % 2) * 1.8
		var length := 2.6 + (index % 3) * 0.35
		_column(region_details, 0.028, 0.028, length, Vector3(x, 4.05 - length * 0.5, z), rope, 6)
		# A striped sally near the bottom of each rope, as in a ringing chamber.
		_column(region_details, 0.062, 0.062, 0.42, Vector3(x, 4.05 - length + 0.55, z), cloth, 8)
		_ring(region_details, 0.07, 0.012, Vector3(x, 4.05 - length + 0.35, z), bronze)
	# Two bells muffled in cloth rest on a slate plinth at the back.
	_box(region_details, Vector3(3.2, 0.42, 1.1), Vector3(3.6, 0.21, -5.2), slate)
	for offset in [-0.75, 0.75]:
		var at := Vector3(3.6 + offset, 0.95, -5.2)
		_column(region_details, 0.52, 0.30, 0.92, at, bronze, 14)
		_column(region_details, 0.55, 0.40, 0.52, at + Vector3(0, -0.12, 0), cloth, 14)
		_ring(region_details, 0.48, 0.03, at + Vector3(0, 0.18, 0), lilac)
	var glow := _lamp(Vector3(3.6, 1.6, -4.6), ECHO_LIGHT, 2.2, 4.4)
	glow.reparent(region_details)
	var cool := _lamp(Vector3(-2.4, 2.8, -4.4), Color("#8fa0e8"), 1.6, 4.8)
	cool.reparent(region_details)
	_box(region_details, Vector3(5.4, 0.10, 0.46), Vector3(0.3, 0.05, -5.0), slate)

func _show_casting_beds() -> void:
	fill_light.light_color = Color("#df947d")
	rim_light.light_color = Color("#abdbc2")
	vault_environment.fog_light_color = Color("#453343")
	var firebrick := _stone("#4c3c45", 0.46)
	var iron := _material(Color("#47404d"), 0.45)
	var bronze := _material(Color("#8b725d"), 0.37)
	var seam := _material(Color("#e97441"), 0.12, 0.78)
	var clay := _stone("#758080", 0.31)
	var cool_glaze := _material(Color("#7cb1ab"), 0.25, 0.18)
	# Casting beds sit behind the fighters with the open grates recessed into stone.
	for row in range(2):
		var z := -3.25 - row * 2.05
		_box(region_details, Vector3(2.36, 0.38, 1.18), Vector3(-3.31, 0.15, z), firebrick)
		_box(region_details, Vector3(2.07, 0.062, 0.91), Vector3(-3.31, 0.37, z), iron)
		for slot in range(5):
			var x := -4.07 + slot * 0.38
			_box(region_details, Vector3(0.24, 0.021, 0.71), Vector3(x, 0.411, z), seam)
			_box(region_details, Vector3(0.27, 0.055, 0.094), Vector3(x, 0.415, z + 0.19), bronze)
			_box(region_details, Vector3(0.27, 0.055, 0.094), Vector3(x, 0.415, z - 0.20), bronze)
		var heat := _lamp(Vector3(-3.09, 0.82, z), Color("#ff855a"), 3.2, 3.7)
		heat.reparent(region_details)
	# Cooling vessels and a high brass vent fill a second plane on the opposite side.
	_box(region_details, Vector3(1.45, 0.31, 3.14), Vector3(4.10, 0.115, -4.56), firebrick)
	for vessel in range(3):
		var p := Vector3(4.08, 0.58, -3.38 - vessel * 1.04)
		_column(region_details, 0.31, 0.38, 0.63, p, clay, 9)
		_ring(region_details, 0.36, 0.047, p + Vector3.UP * 0.29, bronze)
		_ring(region_details, 0.33, 0.023, p - Vector3.UP * 0.11, cool_glaze)
		_column(region_details, 0.28, 0.30, 0.035, p + Vector3.UP * 0.32, cool_glaze)
	_column(region_details, 0.31, 0.30, 3.25, Vector3(4.19, 1.69, -6.63), iron, 8)
	for height in [0.55, 1.40, 2.20, 3.25]:
		_ring(region_details, 0.31, 0.070, Vector3(4.19, height, -6.63), bronze)
	var vent := _lamp(Vector3(3.70, 1.56, -5.35), Color("#75bdc5"), 2.45, 4.8)
	vent.reparent(region_details)
	_box(region_details, Vector3(5.43, 0.11, 0.50), Vector3(0.28, 0.058, -5.17), iron)
	_box(region_details, Vector3(5.36, 0.026, 0.072), Vector3(0.28, 0.125, -5.36), bronze)
	for link in range(13):
		_box(region_details, Vector3(0.06, 0.023, 0.47),
			Vector3(-2.25 + link * 0.42, 0.127, -5.17), bronze, Vector3(0, 0.16, 0))

func _show_slag_foundry() -> void:
	fill_light.light_color = Color("#e48a5c")
	rim_light.light_color = Color("#ffcf8f")
	vault_environment.fog_light_color = Color("#3f2a2c")
	var firebrick := _stone("#53403f", 0.43)
	var iron := _material(Color("#3c3540"), 0.46)
	var copper := _material(Color("#a2694a"), 0.40)
	var slag := _material(Color("#ff7a37"), 0.12, 1.05)
	var crust := _stone("#5f5552", 0.58)
	# A sunken pouring channel crosses behind the fighters and feeds two molds.
	_box(region_details, Vector3(6.2, 0.16, 0.74), Vector3(0.1, 0.06, -4.55), firebrick)
	_box(region_details, Vector3(5.9, 0.03, 0.38), Vector3(0.1, 0.15, -4.55), slag)
	for crust_index in range(9):
		var x := -2.6 + crust_index * 0.67
		_box(region_details, Vector3(0.36, 0.05, 0.30), Vector3(x, 0.17, -4.55 + (crust_index % 2) * 0.08),
			crust, Vector3(0, crust_index * 0.41, 0))
	for side in [-1, 1]:
		var mold := Vector3(side * 3.55, 0.0, -3.3)
		_box(region_details, Vector3(1.24, 0.46, 1.24), mold + Vector3.UP * 0.23, firebrick)
		_box(region_details, Vector3(0.86, 0.035, 0.86), mold + Vector3.UP * 0.47, slag)
		_ring(region_details, 0.55, 0.05, mold + Vector3.UP * 0.49, copper)
		var glow := _lamp(mold + Vector3.UP * 0.95, Color("#ff7b42"), 2.7, 3.6)
		glow.reparent(region_details)
		# A suspended crucible on chains above each mold.
		var hang := Vector3(side * 3.2, 3.05, -5.9)
		_column(region_details, 0.42, 0.30, 0.56, hang, iron, 9)
		_ring(region_details, 0.44, 0.045, hang + Vector3.UP * 0.28, copper)
		for chain in [-1, 1]:
			_box(region_details, Vector3(0.03, 1.8, 0.03), hang + Vector3(chain * 0.32, 1.15, 0), copper)
	var spill := _lamp(Vector3(0.0, 0.55, -4.45), Color("#ff8f4a"), 2.2, 5.2)
	spill.reparent(region_details)

func _show_mourning_chantry() -> void:
	fill_light.light_color = Color("#8f93db")
	rim_light.light_color = Color("#c6b6ff")
	vault_environment.fog_light_color = Color("#302b4a")
	var slate := _stone("#575569", 0.60)
	var silver := _material(Color("#a69cb6"), 0.50)
	var candle := _material(Color("#f6c9a1"), 0.12, 1.2)
	var strings := _material(Color("#a8a0d5"), 0.31, 0.27)
	for side in [-1, 1]:
		var x: float = side * 3.96
		_box(region_details, Vector3(0.83, 0.24, 1.43), Vector3(x, 0.13, -4.65), slate)
		_column(region_details, 0.32, 0.41, 0.53, Vector3(x, 0.48, -4.65), slate, 8)
		_ring(region_details, 0.38, 0.036, Vector3(x, 0.77, -4.65), silver)
		for index in range(3):
			var y := 0.82 + 0.13 * float(index % 2)
			var point := Vector3(x + (index - 1) * 0.17, y, -4.64 - index * 0.09)
			_column(region_details, 0.050, 0.042, y - 0.68, point, candle, 6)
		var ember_light := _lamp(Vector3(x, 1.0, -4.55), Color("#ffbf9d"), 1.5, 2.9)
		ember_light.reparent(region_details)
		for index in range(5):
			var rib_x: float = side * (1.25 + index * 0.38)
			var foot := 1.05 + index * 0.34
			_box(region_details, Vector3(0.024, 4.65 - foot, 0.024),
				Vector3(rib_x, (foot + 4.65) * 0.5, -6.75), strings)
			_box(region_details, Vector3(0.11, 0.22, 0.12), Vector3(rib_x, foot, -6.75), silver,
				Vector3(0.0, 0.0, PI * 0.25))
	var choir_light := _lamp(Vector3(0.5, 2.4, -6.05), HARP_LIGHT, 2.8, 7.0)
	choir_light.reparent(region_details)

func _show_glazing_kiln() -> void:
	fill_light.light_color = Color("#d98879")
	rim_light.light_color = Color("#ffdda0")
	vault_environment.fog_light_color = Color("#45313c")
	var brick := _stone("#5e4749", 0.56)
	var dark := _material(Color("#33232b"), 0.35)
	var gold := _material(Color("#a47a55"), 0.62)
	var heat := _material(Color("#de5935"), 0.15, 0.92)
	var porcelain := _material(Color("#c4a89a"), 0.18)
	var mouth := Vector3(0, 1.82, -6.35)
	_box(region_details, Vector3(4.60, 0.28, 1.65), Vector3(0, 0.14, -6.40), brick)
	for index in range(15):
		var angle := -0.23 + (PI + 0.46) * (float(index) + 0.5) / 15.0
		var offset := Vector3(cos(angle) * 2.00, sin(angle) * 1.63, 0)
		_box(region_details, Vector3(0.70, 0.38, 0.63), mouth + offset, brick, Vector3(0, 0, angle))
	for side in [-1, 1]:
		var x: float = side * 3.96
		for depth in [-5.35, -7.17]:
			_box(region_details, Vector3(0.73, 0.19, 1.17), Vector3(x, 0.09, depth), brick)
			_column(region_details, 0.29, 0.41, 0.63, Vector3(x, 0.47, depth), porcelain, 10)
			_ring(region_details, 0.40, 0.034, Vector3(x, 0.77, depth), gold)
			_column(region_details, 0.33, 0.31, 0.035, Vector3(x, 0.81, depth), heat, 12)
		_box(region_details, Vector3(0.38, 1.45, 0.61), Vector3(side * 1.93, 0.96, -6.35), dark)
	for index in range(5):
		var vent_x := float(index - 2) * 0.53
		_box(region_details, Vector3(0.26, 0.28, 0.10), Vector3(vent_x, 0.49, -6.62), heat)
		_box(region_details, Vector3(0.44, 0.12, 0.16), Vector3(vent_x, 0.68, -6.58), gold)
	var lamp := _lamp(Vector3(0, 0.65, -6.10), Color("#ff8759"), 4.4, 8.8)
	lamp.reparent(region_details)

func _show_sluice_chamber() -> void:
	fill_light.light_color = Color("#54b2d5")
	rim_light.light_color = Color("#b9dfbf")
	vault_environment.fog_light_color = Color("#233948")
	var stone := _stone("#384e53", 0.55)
	var iron := _material(Color("#2b3d45"), 0.52)
	var brass := _material(Color("#a88b63"), 0.63)
	var water := _material(Color("#175b6c"), 0.29, 0.32)
	water.roughness = 0.24
	var surface := _material(Color("#72c6d2"), 0.25, 0.57)
	for side in [-1, 1]:
		var x: float = side * 4.05
		_box(region_details, Vector3(0.94, 0.12, 10.2), Vector3(x, 0.012, -4.45), water)
		for edge in [-1, 1]:
			_box(region_details, Vector3(0.18, 0.15, 10.32), Vector3(x + edge * 0.51, 0.06, -4.45), stone)
		for current in range(8):
			var off := (float(current % 3) - 1.0) * 0.22
			_box(region_details, Vector3(0.035, 0.014, 0.74), Vector3(x + off, 0.078, -0.5 - current * 1.18), surface)
		var post: float = side * 2.66
		_box(region_details, Vector3(0.42, 3.18, 0.49), Vector3(post, 1.54, -6.18), stone)
		_box(region_details, Vector3(0.56, 0.20, 0.60), Vector3(post, 2.90, -6.18), brass)
	for i in range(11):
		var theta := PI * (i + 0.5) / 11.0
		_box(region_details, Vector3(0.66, 0.52, 0.44),
			Vector3(cos(theta) * 2.66, 2.92 + sin(theta) * 1.72, -6.18), stone,
			Vector3(0, 0, theta - PI * 0.5))
	for tooth in range(7):
		var x := (float(tooth) - 3.0) * 0.56
		_box(region_details, Vector3(0.112, 1.65 + (1.0 - absf(x) / 2.0) * 0.74, 0.17),
			Vector3(x, 2.52, -6.50), iron)
	_box(region_details, Vector3(4.42, 0.16, 0.30), Vector3(0, 2.48, -6.36), brass)
	var lamp := _lamp(Vector3(0.1, 1.06, -6.9), FLOOD_LIGHT, 3.7, 8.4)
	lamp.reparent(region_details)

func _show_weaving_loft() -> void:
	var slate := _stone("#414d56", 0.52)
	var brass := _material(Color("#a9906d"), 0.55)
	var cord := _material(Color("#81aaa1"), 0.28, 0.17)
	var filament := _material(Color("#90dbc0"), 0.20, 0.55)
	for side in [-1, 1]:
		var x: float = side * 3.56
		_box(region_details, Vector3(0.55, 0.38, 0.85), Vector3(x, 0.17, -4.4), slate)
		_box(region_details, Vector3(0.29, 3.18, 0.36), Vector3(x, 1.86, -4.4), slate)
		_box(region_details, Vector3(0.39, 0.15, 0.46), Vector3(x, 2.15, -4.4), brass)
		_box(region_details, Vector3(0.37, 0.18, 0.47), Vector3(x, 3.42, -4.4), brass)
	for beam in [Vector3(3.22, 3.52, -4.4), Vector3(2.74, 3.17, -6.35)]:
		_box(region_details, Vector3(1.2, 0.17, 0.24), Vector3(-2.68, beam.y, beam.z), brass)
		_box(region_details, Vector3(1.2, 0.17, 0.24), Vector3(2.68, beam.y, beam.z), brass)
		for side in [-1, 1]:
			for i in range(5):
				var span := float(i - 2) * 0.19
				var high := Vector3(side * (beam.x + span), beam.y, beam.z)
				var low := Vector3(side * (beam.x - 0.33 - span * 0.3), 0.82 + absf(span), beam.z + 0.2)
				var thread := _column(region_details, 0.012, 0.009, high.distance_to(low),
					high.lerp(low, 0.5), filament if i == 2 else cord, 6)
				thread.quaternion = Quaternion(Vector3.UP, (high - low).normalized())
	var light := _lamp(Vector3(0, 1.44, -5.4), Color("#8de0c7"), 2.25, 7.2)
	light.reparent(region_details)

func _show_underworks() -> void:
	fill_light.light_color = Color("#89c9a2")
	rim_light.light_color = Color("#e0bf7d")
	vault_environment.fog_light_color = Color("#24352f")
	var casing := _material(Color("#242d33"), 0.63)
	var gold := _material(Color("#bfa173"), 0.57)
	var seams := _material(Color("#7edaad"), 0.19, 0.87)
	for side in [-1, 1]:
		var x: float = side * 4.4
		_box(region_details, Vector3(0.67, 0.20, 10.6), Vector3(x, 0.02, -4.4), casing)
		_box(region_details, Vector3(0.085, 0.026, 10.3), Vector3(x, 0.13, -4.4), seams)
		for depth in [-6.0, -10.3]:
			_box(region_details, Vector3(0.74, 3.12, 0.76), Vector3(x, 1.55, depth), casing)
			_box(region_details, Vector3(0.86, 0.17, 0.87), Vector3(x, 3.14, depth), gold)
			_box(region_details, Vector3(0.095, 1.02, 0.04), Vector3(x, 2.08, depth + 0.39), seams)
		_box(region_details, Vector3(0.26, 0.32, 6.0), Vector3(x, 3.1, -8.0), gold)
	var gate := Vector3(0.0, 2.87, -12.6)
	_ring(region_details, 1.58, 0.095, gate, gold, PI * 0.5)
	_ring(region_details, 1.44, 0.034, gate + Vector3.BACK * 0.10, seams, PI * 0.5)
	for spoke in range(8):
		var angle := spoke * TAU / 8.0
		var direction := Vector3(cos(angle), sin(angle), 0)
		_box(region_details, Vector3(1.09, 0.082, 0.15), gate + direction * 0.84,
			casing, Vector3(0, 0, angle))

func _build_oculus(gild: Material, frame: Material) -> void:
	var center := Vector3(0, 3.62, -16.91)
	_ring(world, 2.03, 0.09, center, frame, PI * 0.5)
	_ring(world, 1.86, 0.034, center + Vector3.FORWARD * -0.06, gild, PI * 0.5)
	var metals := [
		_material(Color("#764846"), 0.24, 0.56),
		_material(Color("#412f4e"), 0.18, 0.36),
		_material(Color("#30535b"), 0.16, 0.48),
		_material(Color("#a2673f"), 0.16, 0.63)]
	for index in range(12):
		var angle := index * TAU / 12.0
		var centerline := angle + TAU / 24.0
		var panel := SurfaceTool.new()
		panel.begin(Mesh.PRIMITIVE_TRIANGLES)
		panel.set_normal(Vector3.BACK)
		for vertex in [Vector3.ZERO, Vector3(cos(angle), sin(angle), 0) * 1.82,
				Vector3(cos(angle + TAU / 12.0), sin(angle + TAU / 12.0), 0) * 1.82]:
			panel.add_vertex(vertex)
		var glass: StandardMaterial3D = metals[(index * 3 + index / 3) % metals.size()]
		glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		_place(world, panel.commit(), glass, center)
		var spoke := center + Vector3(cos(centerline), sin(centerline), 0) * 0.91
		_box(world, Vector3(1.80, 0.033, 0.035), spoke + Vector3.BACK * 0.02,
			gild, Vector3(0, 0, centerline))
	_ring(world, 0.69, 0.033, center + Vector3.BACK * 0.035, frame, PI * 0.5)
	_ring(world, 0.32, 0.07, center + Vector3.BACK * 0.08, gild, PI * 0.5)

func set_encounter(encounter: String, enemies: Array, hero_alive := true,
		character := Characters.BELLKEEPER) -> void:
	presentation_revision += 1
	impact_light.light_energy = 0.0
	for effect in effects.get_children():
		effect.queue_free()
	for tween in actor_motion.values():
		if tween.is_valid():
			tween.kill()
	actor_motion.clear()
	home.clear()
	if is_instance_valid(hero):
		hero.queue_free()
	for fade in flashes.values():
		if fade.is_valid():
			fade.kill()
	flashes.clear()
	for actor in opponents:
		actor.queue_free()
	opponents.clear()
	for mark in target_marks:
		mark.queue_free()
	target_marks.clear()
	_show_region(encounter)
	hero_character = character
	var glasswright := character == Characters.GLASSWRIGHT
	var hero_height := 2.25
	match character:
		Characters.GLASSWRIGHT:
			hero = SliceModels.glasswright() if slice_models and SliceModels.has("glasswright") else GlasswrightModel.glasswright()
			hero_height = 2.35
		Characters.MOTHBINDER:
			hero = SliceModels.mothbinder() if slice_models and SliceModels.has("mothbinder") else MothbinderModel.mothbinder()
			hero_height = 2.50
		Characters.STARREADER:
			hero = SliceModels.starreader() if slice_models and SliceModels.has("starreader") else StarreaderModel.starreader()
			hero_height = 2.50
		_:
			hero = SliceModels.bellkeeper() if slice_models else Models.bellkeeper()
	hero.set_meta("combat_name", Characters.profile(character).name)
	_setup_actor(hero, Vector3(-2.62, 0.018, 0.28), 0.72, hero_height)
	crucible_light = null
	omen_light = null
	omen_count = 0
	sluiceheart = null
	reservoir_light = null
	pressure_charges = 0
	glaze_tiles = null
	resolved_glaze = 0
	harp_strings = null
	harp_light = null
	aftertone_charges = 0
	if is_instance_valid(sounding_link):
		sounding_link.queue_free()
	sounding_link = null
	brine_light = null
	press_light = null
	patrol_lantern = null
	patrol_lamp_core = null
	patrol_lamp_light = null
	lockwarden = null
	lockwarden_crystals.clear()
	lockwarden_seals = []
	lockwarden_seals_ready = false
	lockwarden_light = null
	casting_driver = null
	casting_skimmer = null
	draft_rotor = null
	draft_intake = null
	draft_light = null
	draft_spent = 0
	echo_toller = null
	echo_shade = null
	echo_resonator = null
	echo_light = null
	echo_copying = false
	hush_abbess = null
	abbess_halo = null
	auras.clear()
	abbess_light = null
	requiem_progress = -1.0
	brine_leech = null
	leech_neck = null
	leech_light = null
	leech_feeding = false
	slag_bomb = null
	bomb_core = null
	bomb_spark = null
	pilferer = null
	pilfer_hoard = null
	pilfer_light = null
	pilfer_ready = false
	brine_mimic = null
	mimic_mirror = null
	mimic_light = null
	mimic_glow = null
	mimic_copy = ""
	lull_lantern = null
	belfry_clock = null
	lull_flame = null
	lull_ready = false
	bomb_light = null
	fuse_turns = 0
	slagwright = null
	mantle_layers.clear()
	slag_mantle = 0
	slag_mantle_ready = false
	mantle_light = null
	verdict_pans.clear()
	if glasswright:
		crucible_light = OmniLight3D.new()
		crucible_light.light_color = GLASS_LIGHT
		crucible_light.light_energy = 0.0
		crucible_light.omni_range = 2.2
		hero.get_node("Body/Crucible").add_child(crucible_light)
	elif character == Characters.STARREADER:
		omen_light = OmniLight3D.new()
		omen_light.light_color = OMEN_LIGHT
		omen_light.light_energy = 0.10
		omen_light.omni_range = 2.1
		hero.get_node("Body/Astrolabe").add_child(omen_light)
	for index in range(enemies.size()):
		var name: String = enemies[index].name
		var is_carillon := encounter in ["carillon", "carillon_trial"]
		var is_engine := encounter == Campaign.TRIAL_ENCOUNTER
		var is_sluiceheart := encounter == Campaign.SLUICEHEART
		var is_matron := encounter == Campaign.KILN_MATRON
		var is_harp := encounter == Campaign.MOURNING_HARP
		var is_witness := encounter == Campaign.LAST_WITNESS
		var is_press := encounter == Campaign.DROSS_SAINT
		var is_saltcoil := encounter == Campaign.SALTCOIL and index == 0
		var is_anchor := encounter == Campaign.SALTCOIL and index == 1
		var is_crawler := encounter == Campaign.TIDEGLASS_PATROL and index == 0
		var is_lantern := encounter == Campaign.TIDEGLASS_PATROL and index == 1
		var is_lockwarden := encounter == Campaign.LOCKWARDEN
		var is_driver := encounter == Campaign.CASTING_CREW and index == 0
		var is_skimmer := encounter == Campaign.CASTING_CREW and index == 1
		var is_toller := encounter == Campaign.KNELL_ECHOES and index == 0
		var is_shade := encounter == Campaign.KNELL_ECHOES and index == 1
		var is_abbess := encounter == Campaign.HUSH_ABBESS
		var is_leech := encounter == Campaign.BRINE_LEECHES and index == 0
		var is_drudge := encounter == Campaign.BRINE_LEECHES and index == 1
		var is_sapper := encounter == Campaign.KILN_SAPPERS and index == 0
		var is_bomb := encounter == Campaign.KILN_SAPPERS and index == 1
		var is_pilferer := encounter == Campaign.VESPER_THIEVES and index == 0
		var is_brute := encounter == Campaign.VESPER_THIEVES and index == 1
		var is_mimic := encounter == Campaign.MIMIC_POOL and index == 0
		var is_hound := encounter == Campaign.SLAG_HOUNDS
		var is_lull := encounter == Campaign.LANTERN_WAKE and index == 0
		var is_shellback := encounter == Campaign.REEF_SHELLBACKS and index == 0
		var is_husk := encounter == Campaign.EMBER_HUSKS and index < 2
		var is_mourner := encounter == Campaign.DIRGE_MOURNERS
		var is_crewman := encounter == Campaign.WRECK_CREW and index < 2
		var is_bellows := encounter == Campaign.BELLOWS_TWINS
		var is_clock := encounter == Campaign.TOWER_CLOCK
		var is_hulk := encounter == Campaign.BARNACLE_HULK
		var is_smelter := encounter == Campaign.REFLUX_SMELTER
		var is_verger := encounter == Campaign.SILENT_VERGER
		var is_anchorite := encounter == Campaign.DROWNED_ANCHORITE
		var is_colossus := encounter == Campaign.KILN_COLOSSUS
		var is_watchman := encounter == Campaign.BELFRY_WATCHMAN
		var is_captain := encounter == Campaign.WRECK_CREW and index == 2
		var is_tender := encounter == Campaign.EMBER_HUSKS and index == 2
		var is_darter := encounter == Campaign.REEF_SHELLBACKS and index == 1
		var is_bearer := encounter == Campaign.LANTERN_WAKE and index == 1
		var is_lurker := encounter == Campaign.MIMIC_POOL and index == 1
		var is_slagwright := encounter == Campaign.SLAGWRIGHT
		var is_boss := is_carillon or is_engine or is_sluiceheart or is_matron or is_harp or is_saltcoil or is_press or is_witness \
			or encounter in ["furnace_cantor", "hollow_crown"]
		var unit: Node3D = (SliceModels.carillon() if slice_models else Models.carillon()) if is_carillon else _campaign_model(name)
		if is_engine:
			unit = _sculpted("engine", "StillEngine")
			if unit == null:
				unit = EndgameModel.still_engine()
		elif is_sluiceheart:
			unit = _sculpted("sluiceheart", "Sluiceheart")
			if unit == null:
				unit = SluiceheartModel.sluiceheart()
		elif is_matron:
			unit = _sculpted("matron", "KilnMatron")
			if unit == null:
				unit = KilnMatronModel.kiln_matron()
		elif is_harp:
			unit = _sculpted("harp", "MourningHarp")
			if unit == null:
				unit = MourningHarpModel.mourning_harp()
		elif is_witness:
			unit = _sculpted("witness", "LastWitness")
			if unit == null:
				unit = LastWitnessModel.last_witness()
		elif is_press:
			unit = _sculpted("dross", "DrossSaint")
			if unit == null:
				unit = DrossSaintModel.dross_saint()
		elif is_saltcoil:
			unit = _sculpted("saltcoil", "Saltcoil")
			if unit == null:
				unit = SaltcoilModels.saltcoil()
		elif is_anchor:
			unit = _sculpted("anchor", "TideAnchor")
			if unit == null:
				unit = SaltcoilModels.tide_anchor()
		elif is_crawler:
			unit = _sculpted("crawler", "TideglassCrawler")
			if unit == null:
				unit = TideglassPatrolModels.crawler()
		elif is_lantern:
			unit = _sculpted("siltlamp", "SiltLantern")
			if unit == null:
				unit = TideglassPatrolModels.lantern()
		elif is_lockwarden:
			unit = _sculpted("lockwarden", "Lockwarden")
			if unit == null:
				unit = LockwardenModel.lockwarden()
			lockwarden = unit
		elif is_driver:
			unit = _sculpted("driver", "SlagDriver")
			if unit == null:
				unit = CastingCrewModels.driver()
			casting_driver = unit
		elif is_skimmer:
			unit = _sculpted("skimmer", "DraftSkimmer")
			if unit == null:
				unit = CastingCrewModels.skimmer()
			casting_skimmer = unit
		elif is_mourner:
			unit = _sculpted("mourner%d" % (index % 3), ["HollowMourner", "VeiledMourner", "AshenMourner"][index % 3])
			if unit == null:
				unit = DirgeMournersModels.mourner(index)
		elif is_watchman:
			unit = _sculpted("watchman", "BelfryWatchman")
			if unit == null:
				unit = BelfryWatchmanModels.watchman()
		elif is_colossus:
			unit = _sculpted("colossus", "KilnColossus")
			if unit == null:
				unit = KilnColossusModels.colossus()
		elif is_anchorite:
			unit = _sculpted("anchorite", "DrownedAnchorite")
			if unit == null:
				unit = DrownedAnchoriteModels.anchorite()
		elif is_verger:
			unit = _sculpted("verger", "SilentVerger")
			if unit == null:
				unit = SilentVergerModels.verger()
		elif is_smelter:
			unit = _sculpted("smelter", "RefluxSmelter")
			if unit == null:
				unit = RefluxSmelterModels.smelter()
		elif is_hulk:
			unit = _sculpted("hulk", "BarnacleHulk")
			if unit == null:
				unit = BarnacleHulkModels.hulk()
		elif is_clock:
			unit = _sculpted("clock", "BelfryClock")
			if unit == null:
				unit = TowerClockModels.clock()
			belfry_clock = unit
		elif is_bellows:
			unit = _sculpted("bellows%d" % (index % 2), ["EmberBellows", "AshBellows"][index % 2])
			if unit == null:
				unit = BellowsTwinsModels.bellows(index)
		elif is_crewman:
			unit = _sculpted("crewman%d" % (index % 2), ["DrownedDeckhand", "DrownedBosun"][index % 2])
			if unit == null:
				unit = WreckCrewModels.crewman(index)
		elif is_captain:
			unit = _sculpted("captain", "WreckCaptain")
			if unit == null:
				unit = WreckCrewModels.captain()
		elif is_husk:
			unit = _sculpted("husk%d" % (index % 2), ["EmberHusk", "CinderHusk"][index % 2])
			if unit == null:
				unit = EmberHusksModels.husk(index)
		elif is_tender:
			unit = _sculpted("tender", "KilnTender")
			if unit == null:
				unit = EmberHusksModels.tender()
		elif is_shellback:
			unit = _sculpted("shellback", "Shellback")
			if unit == null:
				unit = ReefShellbacksModels.shellback()
		elif is_darter:
			unit = _sculpted("darter", "ReefDarter")
			if unit == null:
				unit = ReefShellbacksModels.darter()
		elif is_lull:
			unit = _sculpted("lantern", "LullLantern")
			if unit == null:
				unit = LanternWakeModels.lantern()
			lull_lantern = unit
			lull_flame = unit.find_child("Flame", true, false) as Node3D
		elif is_bearer:
			unit = _sculpted("bearer", "PallBearer")
			if unit == null:
				unit = LanternWakeModels.bearer()
		elif is_hound:
			unit = _sculpted("hound%d" % (index % 3), "SlagHound")
			if unit == null:
				unit = SlagHoundsModels.hound(index)
		elif is_mimic:
			unit = _sculpted("mimic", "BrineMimic")
			if unit == null:
				unit = MimicPoolModels.mimic()
			brine_mimic = unit
		elif is_lurker:
			unit = _sculpted("lurker", "KelpLurker")
			if unit == null:
				unit = MimicPoolModels.lurker()
		elif is_pilferer:
			unit = _sculpted("pilferer", "CandlePilferer")
			if unit == null:
				unit = VesperThievesModels.pilferer()
			pilferer = unit
		elif is_brute:
			unit = _sculpted("brute", "ClapperBrute")
			if unit == null:
				unit = VesperThievesModels.brute()
		elif is_sapper:
			unit = _sculpted("sapper", "KilnSapper")
			if unit == null:
				unit = KilnSappersModels.sapper()
		elif is_bomb:
			unit = _sculpted("bomb", "SlagBomb")
			if unit == null:
				unit = KilnSappersModels.bomb()
			slag_bomb = unit
		elif is_leech:
			unit = _sculpted("leech", "BrineLeech")
			if unit == null:
				unit = BrineLeechesModels.leech()
			brine_leech = unit
		elif is_drudge:
			unit = _sculpted("drudge", "WrackDrudge")
			if unit == null:
				unit = BrineLeechesModels.drudge()
		elif is_abbess:
			unit = _sculpted("abbess", "HushAbbess")
			if unit == null:
				unit = HushAbbessModel.abbess()
			hush_abbess = unit
		elif is_toller:
			unit = _sculpted("toller", "RopeToller")
			if unit == null:
				unit = KnellEchoesModels.toller()
			echo_toller = unit
		elif is_shade:
			unit = _sculpted("shade", "EchoShade")
			if unit == null:
				unit = KnellEchoesModels.shade()
			echo_shade = unit
		elif is_slagwright:
			unit = _sculpted("slagwright", "Slagwright")
			if unit == null:
				unit = SlagwrightModel.slagwright()
			slagwright = unit
		elif unit == null:
			unit = SliceModels.lesser_enemy(name) if slice_models else null
			if unit == null:
				unit = Models.lesser_enemy(name)
		unit.set_meta("combat_name", enemies[index].name)
		var x := 2.47 if enemies.size() == 1 else 1.75 + index * 1.67
		var height := 3.70 if is_engine else (3.13 if is_boss else 1.78)
		var depth := -0.05 - index * 0.56
		if is_saltcoil:
			x = 1.29
			depth = -0.12
		elif is_anchor:
			x = 3.70
			depth = 0.10
			height = 1.65
		if encounter == Campaign.DUET_ENCOUNTER:
			height = 2.30 if name == "Knellbearer" else 2.15
		elif is_crawler:
			x = 1.68
			depth = 0.08
			height = 1.42
		elif is_lantern:
			x = 3.42
			depth = -0.58
			height = 2.43
		elif is_lockwarden:
			x = 2.37
			depth = -0.10
			height = 2.98
		elif is_driver:
			x = 1.49
			depth = 0.12
			height = 2.19
		elif is_skimmer:
			x = 3.60
			depth = -0.48
			height = 2.72
		elif is_watchman:
			x = 2.42
			depth = -0.10
			height = 2.45
		elif is_colossus:
			x = 2.42
			depth = -0.10
			height = 2.50
		elif is_anchorite:
			x = 2.62
			depth = -0.10
			height = 2.30
		elif is_verger:
			x = 2.42
			depth = -0.10
			height = 2.40
		elif is_smelter:
			x = 2.42
			depth = -0.10
			height = 2.20
		elif is_hulk:
			x = 2.42
			depth = -0.10
			height = 2.30
		elif is_clock:
			x = 2.42
			depth = -0.10
			height = 3.30
		elif is_bellows:
			x = [1.75, 3.45][index]
			depth = [0.10, -0.46][index]
			height = 2.00
		elif is_crewman or is_captain:
			x = HOUND_SPOTS[index].x
			depth = HOUND_SPOTS[index].z
			height = 2.95 if is_captain else 2.05
		elif is_mourner:
			x = HOUND_SPOTS[index].x
			depth = HOUND_SPOTS[index].z
			height = 2.45
		elif is_husk or is_tender:
			x = HOUND_SPOTS[index].x
			depth = HOUND_SPOTS[index].z
			height = 2.75 if is_tender else 2.10
		elif is_shellback:
			x = 1.70
			depth = 0.10
			height = 2.45
		elif is_darter:
			x = 3.45
			depth = -0.46
			height = 2.30
		elif is_lull:
			x = 1.60
			depth = 0.10
			height = 2.55
		elif is_bearer:
			x = 3.50
			depth = -0.46
			height = 2.90
		elif is_hound:
			x = HOUND_SPOTS[index].x
			depth = HOUND_SPOTS[index].z
			height = 2.35
		elif is_mimic:
			x = 1.70
			depth = 0.10
			height = 2.05
		elif is_lurker:
			x = 3.45
			depth = -0.46
			height = 2.55
		elif is_pilferer:
			x = 1.60
			depth = 0.10
			height = 2.50
		elif is_brute:
			x = 3.50
			depth = -0.46
			height = 2.60
		elif is_sapper:
			x = 1.55
			depth = 0.10
			height = 2.10
		elif is_bomb:
			x = 3.45
			depth = -0.46
			height = 1.70
		elif is_leech:
			x = 1.75
			depth = 0.10
			height = 2.05
		elif is_drudge:
			x = 3.50
			depth = -0.46
			height = 2.36
		elif is_abbess:
			x = 2.42
			depth = -0.10
			height = 3.12
		elif is_toller:
			x = 1.55
			depth = 0.10
			height = 2.62
		elif is_shade:
			x = 3.55
			depth = -0.50
			height = 2.38
		elif is_slagwright:
			x = 2.42
			depth = -0.08
			height = 2.86
		_setup_actor(unit, Vector3(x, 0.018, depth), -0.64, height)
		if is_mimic:
			var mirror := unit.find_child("Mirror", true, false) as Node3D
			mimic_glow = _material(MIMIC_COLORS[""], 0.0, 1.4)
			var disc := CylinderMesh.new()
			disc.top_radius = 0.19
			disc.bottom_radius = 0.19
			disc.height = 0.02
			disc.radial_segments = 20
			mimic_mirror = MeshInstance3D.new()
			mimic_mirror.mesh = disc
			mimic_mirror.material_override = mimic_glow
			mirror.add_child(mimic_mirror)
			mimic_light = OmniLight3D.new()
			mimic_light.light_color = MIMIC_COLORS[""]
			mimic_light.light_energy = 0.8
			mimic_light.omni_range = 2.2
			mimic_light.position = Vector3(0, 0.3, 0)
			mirror.add_child(mimic_light)
		if is_pilferer:
			pilfer_hoard = unit.find_child("Hoard", true, false) as Node3D
			pilfer_light = OmniLight3D.new()
			pilfer_light.light_color = PILFER_LIGHT
			pilfer_light.light_energy = 0.0
			pilfer_light.omni_range = 2.0
			pilfer_hoard.add_child(pilfer_light)
		if is_bomb:
			bomb_core = unit.find_child("Core", true, false) as Node3D
			bomb_spark = unit.find_child("Spark", true, false) as Node3D
			bomb_spark_rest = bomb_spark.position.y
			bomb_light = OmniLight3D.new()
			bomb_light.light_color = FUSE_LIGHT
			bomb_light.light_energy = 0.6
			bomb_light.omni_range = 2.4
			bomb_spark.add_child(bomb_light)
		if is_leech:
			leech_neck = unit.find_child("Neck", true, false) as Node3D
			leech_light = OmniLight3D.new()
			leech_light.light_color = LEECH_LIGHT
			leech_light.light_energy = 0.0
			leech_light.omni_range = 2.2
			leech_light.position = Vector3(0, 0.6, 0.2)
			leech_neck.add_child(leech_light)
		if is_abbess:
			abbess_halo = unit.find_child("Halo", true, false) as Node3D
			abbess_light = OmniLight3D.new()
			abbess_light.light_color = REQUIEM_LIGHT
			abbess_light.light_energy = 0.0
			abbess_light.omni_range = 2.8
			abbess_halo.add_child(abbess_light)
		if is_shade:
			echo_resonator = unit.get_node("Body/Resonator")
			echo_light = OmniLight3D.new()
			echo_light.light_color = ECHO_LIGHT
			echo_light.light_energy = 0.4
			echo_light.omni_range = 2.6
			echo_resonator.add_child(echo_light)
		if is_skimmer:
			draft_rotor = unit.get_node("Body/DraftCage/Rotor")
			draft_intake = unit.get_node("Body/DraftCage/Intake")
			draft_light = OmniLight3D.new()
			draft_light.light_color = DRAFT_LIGHT
			draft_light.light_energy = 0.25
			draft_light.omni_range = 2.5
			draft_intake.add_child(draft_light)
		if is_slagwright:
			var mantle := unit.get_node("Body/Mantle")
			for layer in mantle.get_children():
				mantle_layers.append(layer as Node3D)
				(layer as Node3D).hide()
			mantle_light = OmniLight3D.new()
			mantle_light.light_color = MANTLE_LIGHT
			mantle_light.light_energy = 0.0
			mantle_light.omni_range = 2.6
			mantle_light.position = Vector3(0, 1.62, 0.78)
			mantle.add_child(mantle_light)
		if is_lockwarden:
			var sockets := unit.get_node("Body/GateSeals")
			for socket in sockets.get_children():
				lockwarden_crystals.append(socket.get_node("Crystal") as Node3D)
			lockwarden_light = OmniLight3D.new()
			lockwarden_light.light_color = SEAL_LIGHT
			lockwarden_light.light_energy = 1.4
			lockwarden_light.omni_range = 2.4
			lockwarden_light.position = Vector3(0, 1.86, 0.72)
			sockets.add_child(lockwarden_light)
		if is_lantern:
			patrol_lantern = unit
			patrol_lamp_core = unit.get_node("Body/LampCore") as Node3D
			patrol_lamp_light = OmniLight3D.new()
			patrol_lamp_light.light_color = FEN_LANTERN_LIGHT
			patrol_lamp_light.light_energy = 1.56
			patrol_lamp_light.omni_range = 3.0
			patrol_lamp_light.position = Vector3(0, 1.44, 0.23)
			patrol_lamp_core.add_child(patrol_lamp_light)
		if is_sluiceheart:
			sluiceheart = unit
			reservoir_light = OmniLight3D.new()
			reservoir_light.light_color = FLOOD_LIGHT
			reservoir_light.omni_range = 3.4
			reservoir_light.position = Vector3(0.0, 1.73, 0.74)
			unit.get_node("Body").add_child(reservoir_light)
		if is_matron:
			glaze_tiles = unit.get_node("Body/GlazeTiles") as Node3D
			resolved_glaze = enemies[index].get("glaze", {}).get("layers", 0)
			_set_glaze(resolved_glaze)
		if is_harp:
			harp_strings = unit.get_node("Body/Strings") as Node3D
			harp_light = OmniLight3D.new()
			harp_light.light_color = HARP_LIGHT
			harp_light.omni_range = 3.1
			harp_light.position = Vector3(0.0, 1.84, 0.52)
			unit.get_node("Body").add_child(harp_light)
		if is_anchor:
			brine_light = OmniLight3D.new()
			brine_light.light_color = BRINE_LIGHT
			brine_light.omni_range = 3.1
			brine_light.position = Vector3(0, 1.06, 0.44)
			unit.get_node("Body").add_child(brine_light)
		if is_press:
			press_light = OmniLight3D.new()
			press_light.light_color = SLAG_LIGHT
			press_light.omni_range = 3.2
			press_light.position = Vector3(0, 0.12, 0.33)
			unit.get_node("Body/Crucible").add_child(press_light)
		if is_witness:
			for arm in ["LeftArm", "RightArm"]:
				var pan := unit.get_node("Body/%s/Evidence" % arm) as Node3D
				var pan_light := OmniLight3D.new()
				pan_light.light_color = ATTACK_EVIDENCE_LIGHT if arm == "LeftArm" else SKILL_EVIDENCE_LIGHT
				pan_light.light_energy = 1.3
				pan_light.omni_range = 2.1
				pan_light.position = Vector3(0, 0.17, 0.36)
				pan.add_child(pan_light)
				pan.hide()
				verdict_pans.append(pan)
		opponents.append(unit)
		var mark := _ring(world, 0.95 if is_boss or is_lockwarden or is_slagwright else (0.69 if is_crawler else 0.58), 0.032,
			unit.position + Vector3.UP * 0.045, _material(Color("#ffe8ab"), 0.0, 1.1))
		mark.hide()
		target_marks.append(mark)
	if encounter == Campaign.SALTCOIL:
		sounding_link = _box(world, Vector3.ONE, Vector3.ZERO, _material(BRINE_LIGHT, 0.05, 1.28))
		sounding_link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sounding_link.hide()
	var motion_before := reduced_motion
	reduced_motion = true
	if not hero_alive:
		home[hero].defeated = true
		_play_pose(hero, "death")
	for index in range(enemies.size()):
		if enemies[index].hp <= 0:
			home[opponents[index]].defeated = true
			_play_pose(opponents[index], "death")
	reduced_motion = motion_before

func set_hero_heat(heat: int) -> void:
	if is_instance_valid(crucible_light):
		crucible_light.light_energy = 0.13 * clampi(heat, 0, Characters.HEAT_LIMIT)

func set_hero_omens(count: int) -> void:
	omen_count = count
	if is_instance_valid(omen_light):
		omen_light.light_energy = 0.10 + 0.27 * mini(3, count)

func set_backpressure(intent: Variant) -> void:
	if not is_instance_valid(reservoir_light):
		return
	pressure_charges = int(intent.charges) if intent != null and intent.kind == "backpressure" else 0
	reservoir_light.light_energy = 0.38 + pressure_charges * 0.47 if intent != null else 0.0

func set_lockwarden_seals(seals: Array) -> void:
	if lockwarden_crystals.is_empty():
		return
	lockwarden_seals = seals
	# The HUD receives resolved state before present() schedules per-hit swaps.
	# On initialization and reduced motion there are no pending hit effects.
	if not lockwarden_seals_ready or reduced_motion:
		lockwarden_seals_ready = true
		_show_intact_seals(seals)

func _show_intact_seals(intact: Array) -> void:
	for slot in range(lockwarden_crystals.size()):
		lockwarden_crystals[slot].visible = intact.has(Campaign.LOCKWARDEN_SEALS[slot])
	_update_seal_light()

func _update_seal_light() -> void:
	if is_instance_valid(lockwarden_light):
		lockwarden_light.light_energy = 0.68 * lockwarden_crystals.filter(func(crystal): return crystal.visible).size()

func set_targeting(active: bool) -> void:
	for index in range(target_marks.size()):
		target_marks[index].visible = active and not home[opponents[index]].defeated

func set_slag_mantle(layers: int) -> void:
	if mantle_layers.is_empty():
		return
	slag_mantle = layers
	# Like the gate seals, per-hit changes are scheduled by present(). Show the
	# resolved state directly on initialization and with reduced motion.
	if not slag_mantle_ready or reduced_motion:
		slag_mantle_ready = true
		_show_mantle(layers)

func _show_mantle(layers: int) -> void:
	for index in range(mantle_layers.size()):
		mantle_layers[index].visible = index < layers
		mantle_layers[index].scale = Vector3.ONE
	if is_instance_valid(mantle_light):
		mantle_light.light_energy = 0.95 * mini(layers, mantle_layers.size())

# Whether the Lantern is about to Lull the player.
func set_lull(intent: Variant) -> void:
	lull_ready = intent != null and intent.kind == "lull"

# What the Mimic is copying: "attack", "skill", "power" or "" (nothing yet).
func set_mimic(intent: Variant) -> void:
	mimic_copy = str(intent.mimic) if intent != null and intent.has("mimic") else ""

# Whether the Pilferer is about to take Block; its sack glows while it would.
func set_pilfer(intent: Variant) -> void:
	pilfer_ready = intent != null and intent.kind == "pilfer" and int(intent.taken) > 0

# Turns left on the Slag Bomb's fuse; 0 when it is about to detonate or gone.
func set_fuse(intent: Variant) -> void:
	if intent == null:
		fuse_turns = -1
	elif intent.kind == "fuse":
		fuse_turns = int(intent.amount)
	else:
		fuse_turns = 0

# Whether the Leech's pending bite would heal it; its gills glow while it would feed.
func set_leech(intent: Variant) -> void:
	leech_feeding = intent != null and intent.kind == "leech" and int(intent.heal) > 0

# Progress toward silencing a pending Requiem, from 0 to 1; -1 when none is pending.
func set_requiem(intent: Variant) -> void:
	if intent == null or intent.kind != "requiem":
		requiem_progress = -1.0
	else:
		requiem_progress = 1.0 if intent.silenced else float(intent.lost) / float(intent.silence)

func set_echo(intent: Variant) -> void:
	echo_copying = intent != null and intent.kind == "echo" and intent.echoing

func set_casting_draft(intent: Variant) -> void:
	draft_spent = int(intent.spent) if intent != null and intent.kind == "draft_guard" else 0

func _set_glaze(layers: int) -> void:
	if not is_instance_valid(glaze_tiles):
		return
	for index in range(glaze_tiles.get_child_count()):
		(glaze_tiles.get_child(index) as Node3D).visible = index < layers

func set_aftertone(intent: Variant) -> void:
	aftertone_charges = int(intent.charges) if intent != null and intent.kind == "aftertone" else 0

func set_sounding(enemies: Array) -> void:
	if not is_instance_valid(sounding_link):
		return
	var intent: Variant = enemies[0].intent
	var linked: bool = intent != null and intent.kind == "sounding" and intent.linked
	sounding_link.visible = linked
	brine_light.light_energy = 1.35 if linked else (0.40 if enemies[1].hp > 0 else 0.0)
	if not linked:
		(opponents[0].get_node("Body/Spine") as Node3D).rotation.y = 0.0

func set_verdict(enemy: Dictionary) -> void:
	if verdict_pans.is_empty():
		return
	var intent: Variant = enemy.intent
	var evidence: int = intent.evidence if intent != null and intent.kind == "verdict" else 0
	if reduced_motion and intent != null and intent.kind != "verdict" and enemy.block > 0:
		evidence = CombatRules.FULL_VERDICT_EVIDENCE
	for index in range(verdict_pans.size()):
		verdict_pans[index].visible = (evidence & (1 << index)) != 0

func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	for cloud in auras:
		if is_instance_valid(cloud):
			cloud.emitting = not enabled
			cloud.visible = not enabled
	if not enabled:
		return
	presentation_revision += 1
	impact_light.light_energy = 0.0
	_set_glaze(resolved_glaze)
	_show_intact_seals(lockwarden_seals)
	for effect in effects.get_children():
		effect.hide()
		effect.queue_free()
	for actor in home:
		if actor_motion.has(actor) and actor_motion[actor].is_valid():
			actor_motion[actor].kill()
		var baseline: Dictionary = home[actor]
		var body := actor.get_node("Body") as Node3D
		body.position = baseline.body
		body.rotation = baseline.body_rotation
		(body.get_node("LeftArm") as Node3D).rotation = baseline.left
		(body.get_node("RightArm") as Node3D).rotation = baseline.right
		var head := body.get_node_or_null("Head") as Node3D
		if head != null:
			head.rotation = baseline.head
		var mantle: Node3D = baseline.mantle
		if mantle != null:
			mantle.rotation.z = 0.0
		var astrolabe: Node3D = baseline.astrolabe
		if astrolabe != null:
			astrolabe.rotation.y = 0.0
		actor.position = baseline.position
		baseline.dead = false
		if baseline.defeated:
			_play_pose(actor, "death")
	if is_instance_valid(patrol_lamp_core):
		patrol_lamp_core.rotation.y = 0.0
		patrol_lamp_light.light_energy = 0.0 if home[patrol_lantern].defeated else 1.56
	if not mantle_layers.is_empty():
		_show_mantle(slag_mantle)
	if is_instance_valid(abbess_halo):
		abbess_halo.rotation.y = 0.0
	if is_instance_valid(leech_neck):
		leech_neck.rotation = Vector3.ZERO
	if is_instance_valid(bomb_spark):
		bomb_spark.position.y = bomb_spark_rest
	if is_instance_valid(pilfer_hoard):
		pilfer_hoard.rotation = Vector3.ZERO
	if is_instance_valid(echo_resonator):
		echo_light.light_energy = 0.0 if home[echo_shade].defeated else (1.3 if echo_copying else 0.4)
	if is_instance_valid(draft_rotor):
		draft_rotor.rotation.z = 0.0
		draft_light.light_energy = 0.0 if home[casting_skimmer].defeated else 0.25 + 0.57 * draft_spent

func _sculpted(file: String, rig_name: String) -> Node3D:
	return SliceModels.foe(file, rig_name) if slice_models else null

# Stands a Blender-built prop in the room. Returns null without one, so the room keeps its plain shapes.
func _prop(file: String, at: Vector3, turn := 0.0, size := 1.0) -> Node3D:
	var piece := _sculpted("prop_" + file, file.to_pascal_case())
	if piece != null:
		region_details.add_child(piece)
		piece.position = at
		piece.rotation.y = turn
		piece.scale = Vector3.ONE * size
	return piece

func _campaign_model(enemy_name: String) -> Node3D:
	var sculpted: Node3D = SliceModels.campaign_foe(enemy_name) if slice_models else null
	return sculpted if sculpted != null else CampaignModels.model(enemy_name)

func _setup_actor(actor: Node3D, point: Vector3, facing: float, height: float) -> void:
	actor.position = point
	actor.rotation.y = facing
	# Twins are renamed when they join the scene, so the rig is read first.
	var rig := String(actor.name)
	world.add_child(actor)
	_ground_shadow(actor, height)
	var torso := actor.get_node("Body") as Node3D
	var left := torso.get_node("LeftArm") as Node3D
	var right := torso.get_node("RightArm") as Node3D
	var head := torso.get_node_or_null("Head") as Node3D
	home[actor] = {
		"position": point, "height": height, "body": torso.position, "body_rotation": torso.rotation,
		"left": left.rotation, "right": right.rotation,
		"head": head.rotation if head != null else Vector3.ZERO,
		"mantle": torso.get_node_or_null("Mantle"),
		"astrolabe": torso.get_node_or_null("Astrolabe"),
		"flywheel": torso.get_node_or_null("Flywheel"), "dead": false, "defeated": false, "idle": 1.0,
		"gait": GAITS.get(rig, "walker")}
	_add_aura(actor, rig, height)

# A soft dark pool under the feet settles each figure on the floor.
func _ground_shadow(actor: Node3D, height: float) -> void:
	if contact_material == null:
		var falloff := Gradient.new()
		falloff.colors = PackedColorArray([Color(0.02, 0.015, 0.04, 0.78), Color(0.02, 0.015, 0.04, 0.42), Color(0.02, 0.015, 0.04, 0.0)])
		falloff.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		var pool := GradientTexture2D.new()
		pool.gradient = falloff
		pool.fill = GradientTexture2D.FILL_RADIAL
		pool.fill_from = Vector2(0.5, 0.5)
		pool.fill_to = Vector2(1.0, 0.5)
		contact_material = StandardMaterial3D.new()
		contact_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		contact_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		contact_material.albedo_texture = pool
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.5, 1.2) * clampf(height / 2.2, 0.55, 1.7)
	var shadow := _place(actor, plane, contact_material, Vector3(0, 0.012, 0))
	shadow.name = "ContactShadow"
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# The vertical slice frames the full window, shakes on heavy hits and opens
# with a slow dolly toward the arena.
func use_cinematic_frame() -> void:
	cinematic = true
	camera.position = Vector3(0.0, 2.75, 10.2)
	camera.fov = 37.0
	camera.look_at(Vector3(0.0, 1.32, -0.3))
	camera_home = camera.transform
	viewport.msaa_3d = Viewport.MSAA_4X
	vault_environment.glow_enabled = true
	vault_environment.glow_intensity = 0.55
	vault_environment.glow_bloom = 0.08
	vault_environment.glow_hdr_threshold = 0.9
	vault_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vault_environment.tonemap_exposure = 1.08
	_add_atmosphere()

## Frames the fight behind a full-screen interface: feet stay above the hand
## and the tallest head stays below the top bar with room for its planned move.
func use_battle_frame() -> void:
	use_cinematic_frame()
	behind_interface = true

const FEET_AT := 0.625
const HEAD_AT := 0.262

func _fit_battle_frame() -> Transform3D:
	var tallest := 2.5
	var widest := 3.2
	for actor in home:
		if is_instance_valid(actor):
			tallest = maxf(tallest, float(home[actor].height))
			widest = maxf(widest, absf(home[actor].position.x) + 0.8)
	var foot := camera_home.affine_inverse() * Vector3(0.0, 0.0, 0.2)
	var aspect := size.x / maxf(size.y, 1.0)
	var tall := maxf(tallest / (FEET_AT - HEAD_AT), widest * 2.0 / maxf(aspect, 0.5))
	camera.fov = clampf(rad_to_deg(2.0 * atan(tall * 0.5 / -foot.z)), 20.0, 60.0)
	return camera_home.translated_local(Vector3(0.0, foot.y + (FEET_AT - 0.5) * tall, 0.0))

func _add_atmosphere() -> void:
	if atmosphere_added:
		return
	atmosphere_added = true
	# Drifting embers and dust, and soft light shafts from the oculus.
	for spec in [[Color(1.0, 0.62, 0.3), 70, 0.035], [Color(0.55, 0.85, 0.8), 50, 0.025]]:
		var motes := CPUParticles3D.new()
		motes.amount = spec[1]
		motes.lifetime = 9.0
		motes.preprocess = 9.0
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		motes.emission_box_extents = Vector3(6.5, 2.2, 3.0)
		motes.position = Vector3(0.0, 2.0, -0.5)
		motes.direction = Vector3(0.2, 1.0, 0.0)
		motes.spread = 40.0
		motes.gravity = Vector3.ZERO
		motes.initial_velocity_min = 0.05
		motes.initial_velocity_max = 0.25
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * spec[2] * 2.2
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.albedo_color = spec[0]
		var dot := GradientTexture2D.new()
		dot.fill = GradientTexture2D.FILL_RADIAL
		dot.fill_from = Vector2(0.5, 0.5)
		dot.fill_to = Vector2(1.0, 0.5)
		var soft := Gradient.new()
		soft.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		dot.gradient = soft
		glow.albedo_texture = dot
		glow.emission_enabled = true
		glow.emission = spec[0]
		glow.emission_energy_multiplier = 3.0
		quad.material = glow
		motes.mesh = quad
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		fade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		motes.color_ramp = fade
		world.add_child(motes)
	var shaft_shader := Shader.new()
	shaft_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.55, 1.0);
void fragment() {
	float edge = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x);
	float fall = smoothstep(1.0, 0.0, UV.y);
	ALBEDO = tint.rgb;
	ALPHA = edge * fall * 0.09 * (0.8 + 0.2 * sin(TIME * 0.6 + UV.x * 6.0));
}
"""
	for index in range(3):
		var shaft := MeshInstance3D.new()
		var plane := QuadMesh.new()
		plane.size = Vector2(1.3 + index * 0.4, 7.5)
		shaft.mesh = plane
		var material := ShaderMaterial.new()
		material.shader = shaft_shader
		shaft.material_override = material
		shaft.position = Vector3(-0.9 + index * 0.9, 3.4, -2.4 + index * 0.3)
		shaft.rotation = Vector3(0.0, 0.0, 0.32 - index * 0.06)
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(shaft)

func shake(amount: float) -> void:
	if not reduced_motion:
		shake_trauma = minf(1.0, shake_trauma + amount)

func intro_dolly(duration: float) -> void:
	if reduced_motion or not cinematic:
		return
	dolly = 1.0
	create_tween().tween_property(self, "dolly", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func actor_anchor(index: int) -> Dictionary:
	var actor: Node3D = hero if index < 0 else opponents[index]
	if not is_instance_valid(actor):
		return {}
	var body := actor.get_node("Body") as Node3D
	var lift := body.position.y - float(home[actor].body.y)
	return {
		"foot": camera.unproject_position(actor.position),
		"head": camera.unproject_position(actor.position + Vector3.UP * (float(home[actor].height) + lift)),
		"defeated": home[actor].defeated
	}

func _update_cinematic_camera(delta: float) -> void:
	shake_trauma = move_toward(shake_trauma, 0.0, delta * 1.9)
	var jolt := shake_trauma * shake_trauma
	var wobble := Vector3(sin(elapsed * 61.0), sin(elapsed * 53.0 + 1.3), 0.0) * jolt * 0.16
	var tilt := sin(elapsed * 47.0 + 0.7) * jolt * 0.012
	var drift := Vector3(sin(elapsed * 0.31) * 0.06, sin(elapsed * 0.23) * 0.03, 0.0)
	if reduced_motion:
		drift = Vector3.ZERO
	if not cinematic:
		camera.fov = _fitted_fov()
	var frame := _fit_battle_frame() if behind_interface else camera_home
	var transform := frame.translated_local(Vector3(0.0, dolly * 0.9, dolly * 4.2) + wobble + drift)
	camera.transform = transform.rotated_local(Vector3.FORWARD, tilt)

# Moves in on small foes but always keeps every fighter and the tallest head in view.
func _fitted_fov() -> float:
	var aspect := size.x / maxf(size.y, 1.0)
	var tallest := 2.3
	var widest := 3.1
	for actor in home:
		if not is_instance_valid(actor):
			continue
		var spot: Vector3 = home[actor].position
		tallest = maxf(tallest, float(home[actor].height))
		widest = maxf(widest, absf(spot.x) + 0.55 + float(home[actor].height) * 0.14)
	var upright := clampf(remap(tallest, 2.5, 3.5, 25.0, 34.0), 25.0, 34.0)
	var across := rad_to_deg(2.0 * atan(widest / 8.6 / maxf(aspect, 0.5)))
	return clampf(maxf(upright, across), 25.0, 34.0)

# The fighters step into the light as a fight opens.
func enter_fight() -> void:
	if reduced_motion or not is_inside_tree():
		return
	dolly = 0.62
	var glide := create_tween()
	glide.tween_property(self, "dolly", 0.0, 1.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var order := 0
	for actor in [hero] + opponents:
		if home[actor].dead or home[actor].defeated:
			continue
		var side := -1.0 if actor == hero else 1.0
		var rest: Vector3 = home[actor].position
		actor.position = rest + Vector3(side * 1.5, 0.0, -0.35)
		var walk := create_tween()
		actor_motion[actor] = walk
		walk.tween_interval(0.07 * order)
		walk.tween_property(actor, "position", rest, 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		order += 1

func pick_enemy(point: Vector2) -> int:
	var nearest := -1
	var distance := INF
	for index in range(opponents.size()):
		var actor := opponents[index]
		if home[actor].defeated:
			continue
		var center := camera.unproject_position(actor.position + Vector3.UP * home[actor].height * 0.56)
		var bottom := camera.unproject_position(actor.position)
		var radius := maxf(30.0, center.distance_to(bottom) * 0.84)
		var gap := point.distance_to(center)
		if gap < radius and gap < distance:
			nearest = index
			distance = gap
	return nearest

func present(command: Dictionary, events: Array, previous_glaze := 0) -> void:
	if not is_instance_valid(hero):
		return
	# Show consecutive hits in order without delaying the next legal input. A new
	# input can skip pending flourish frames, while already defeated rigs settle.
	presentation_revision += 1
	for actor in home:
		if home[actor].defeated and not home[actor].dead:
			_play_pose(actor, "death")
		elif not home[actor].defeated and home[actor].dead:
			# A mustered crewman whose rise was skipped by new input stands at once.
			_stand_up(actor)
	var revision := presentation_revision
	var wards: Array[Node3D] = []
	var ward_links: Array[Dictionary] = []
	var pressure_cue := {}
	var pressure_strike := {}
	var aftertone := -1
	var sounding := {}
	var undertow := {}
	var gatefall := {}
	var hot_rivet := {}
	var echo := {}
	var requiem := {}
	var draft := {}
	var slag_cast := {}
	var mantle_pour := {}
	var mantle_sheds := 0
	var cast_spent := -1
	var broken_seals := []
	var verdict_strike := ""
	var verdict_guards: Array[Dictionary] = []
	var spills: Array[Dictionary] = []
	var self_deaths: Array[Dictionary] = []
	var pilfer_at := -1
	var pilfer_thief: Node3D = null
	var refire := {}
	resolved_glaze = previous_glaze
	var packets: Array[Dictionary] = []
	var restored_hp := 0
	var tempered := false
	var followed := false
	var omen_set := false
	var omen_releases: Array[int] = []
	var turn_started := false
	var dawn_ward_at := -1
	var recoil_target := -2
	var siphon := {}
	var potion := {}
	for event in events:
		match event.kind:
			"potion":
				if POTION_TINTS.has(event.id):
					potion = event
			"damage":
				var target: Node3D = hero if event.target == -1 else opponents[event.target]
				var source := _actor_named(event.get("source", ""))
				packets.append({"target": target, "source": source, "damage": event.amount,
					"absorbed": event.absorbed, "broken": false, "death": false, "recoil": event.target == recoil_target,
					"poison": event.target >= 0 and event.get("status", "") == "poison",
					"scorch": event.target >= 0 and event.get("status", "") == "scorch", "glazed": event.get("glazed", 0),
					"shelled": event.get("shelled", 0)})
				if not undertow.is_empty() and event.target == -1 and event.get("source", "") == undertow.actor:
					packets[-1]["undertow"] = undertow
					undertow = {}
				if not gatefall.is_empty() and event.target == -1 and source == lockwarden:
					packets[-1]["gatefall"] = gatefall.seals
					gatefall = {}
				if not slag_cast.is_empty() and event.target == -1 and source == slagwright:
					packets[-1]["slag_cast"] = slag_cast.mantle
					slag_cast = {}
				if not requiem.is_empty() and event.target == -1 and event.get("source", "") == requiem.actor:
					packets[-1]["requiem"] = true
					requiem = {}
				if not echo.is_empty() and event.target == -1 and event.get("source", "") == echo.actor:
					packets[-1]["echo"] = echo.echoing
					echo = {}
				if not hot_rivet.is_empty() and event.target == -1 and event.get("source", "") == hot_rivet.actor:
					packets[-1]["hot_rivet"] = true
					hot_rivet = {}
				if aftertone >= 0:
					packets[-1]["aftertone"] = aftertone
					aftertone = -1
				if event.target == -1 and event.get("source", "") == sounding.get("actor", "") and not sounding.is_empty():
					packets[-1]["sounding"] = sounding
					sounding = {}
				if event.target == -1 and not verdict_strike.is_empty() and event.get("source", "") == verdict_strike:
					packets[-1]["verdict"] = true
					verdict_strike = ""
				if event.get("glazed", 0) > 0:
					resolved_glaze -= 1
					packets[-1]["glaze_left"] = resolved_glaze
				recoil_target = -2
			"strip_block":
				packets.append({"target": opponents[event.target], "source": hero, "damage": 0,
					"absorbed": event.amount, "broken": false, "death": false, "recoil": false, "stripped": true})
			"recoil":
				recoil_target = event.target
				if not wards.has(hero):
					wards.append(hero)
			"block":
				var actor := _actor_named(event.actor)
				if actor == hero and turn_started:
					dawn_ward_at = packets.size()
				elif actor != null and actor != pilfer_thief and not wards.has(actor) and event.actor not in draft.get("recipients", []):
					wards.append(actor)
			"ward_link":
				var caster := _actor_named(event.actor)
				var recipient := _actor_named(event.recipient)
				if caster != null and recipient != null:
					wards.erase(recipient)
					ward_links.append({"caster": caster, "recipient": recipient, "amount": event.amount,
						"after_hits": packets.size()})
			"pressure_rise":
				pressure_cue = event
			"backpressure_strike":
				pressure_strike = {"actor": event.actor, "charges": event.charges, "after_hits": packets.size()}
			"aftertone_strike":
				aftertone = event.charges
			"sounding_strike":
				sounding = event
			"undertow_strike":
				undertow = event
			"gatefall_strike":
				gatefall = event
			"hot_rivet_strike":
				hot_rivet = event
			"echo_strike":
				echo = event
			"requiem_strike":
				requiem = event
			"vigil":
				var watching := _actor_named(event.actor)
				if watching != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_vigil.bind(watching, int(event.amount)))
			"molten":
				var cracked := _actor_named(event.actor)
				if cracked != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_molten.bind(cracked, int(event.block), int(event.strength)))
			"moored":
				var chained := _actor_named(event.actor)
				if chained != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_moorings.bind(chained, int(event.amount)))
			"censer":
				var swinging := _actor_named(event.actor)
				if swinging != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_censer.bind(swinging, int(event.amount)))
			"reflux":
				var mirror := _actor_named(event.actor)
				if mirror != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_reflux.bind(mirror, str(event.key), int(event.amount)))
			"accrete":
				var crusted := _actor_named(event.actor)
				if crusted != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_accrete.bind(crusted, int(event.amount)))
			"clock_tick":
				var ticking := _actor_named(event.actor)
				if ticking != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_clock_hour.bind(ticking, int(event.hour), int(event.limit)))
			"midnight":
				var striking := _actor_named(event.actor)
				if striking != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_midnight.bind(striking))
			"stoke":
				var bellows := _actor_named(event.actor)
				if bellows != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_stoke.bind(bellows, int(event.amount)))
			"muster":
				var crewman := _actor_named(event.raised)
				var caller := _actor_named(event.actor)
				if crewman != null and caller != null:
					home[crewman].defeated = false
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_muster.bind(caller, crewman))
			"grief":
				var mourner := _actor_named(event.actor)
				if mourner != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_grief.bind(mourner, int(event.amount)))
			"burst":
				var husk := _actor_named(event.actor)
				if husk != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_detonation.bind(husk))
			"lull":
				var source := _actor_named(event.actor)
				if source != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_lull.bind(source, int(event.amount)))
			"pack_strike":
				var leader := _actor_named(event.actor)
				if leader != null and int(event.pack) > 0:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_pack_howl.bind(leader, int(event.pack)))
			"pilfer":
				var thief := _actor_named(event.actor)
				if thief != null and event.amount > 0:
					# The steal plays as its own beat; later hits wait for it to land.
					pilfer_at = packets.size()
					pilfer_thief = thief
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_pilfer.bind(thief, event.amount))
			"detonate":
				var blast := _actor_named(event.actor)
				if blast != null:
					_schedule_visual(packets.size() * HIT_SPACING, revision, _show_detonation.bind(blast))
			"leech_heal":
				_schedule_visual(packets.size() * HIT_SPACING, revision, _show_leech_heal.bind(event.actor, event.amount))
			"requiem_silenced":
				_schedule_visual(packets.size() * HIT_SPACING, revision, _show_requiem_silenced.bind(event.actor))
			"slag_cast_strike":
				slag_cast = event
				cast_spent = int(event.mantle)
			"pour_mantle":
				mantle_pour = event.merged({"after_hits": packets.size()})
			"mantle_shed":
				if not packets.is_empty() and packets[-1].target == slagwright:
					packets[-1]["mantle_shed"] = event.remaining
					mantle_sheds += 1
			"draft_guard":
				if event.spent > 0:
					draft = event.merged({"after_hits": packets.size()})
			"status":
				if event.key == "scorch" and not packets.is_empty() and packets[-1].target == hero \
						and packets[-1].has("hot_rivet") and event.actor == hero.get_meta("combat_name"):
					packets[-1]["rivet_scorch"] = event.amount
			"gate_seal_break":
				if not packets.is_empty() and packets[-1].target == lockwarden:
					packets[-1]["broken_seals"] = event.seals
					broken_seals.append_array(event.seals)
			"verdict":
				if event.answered:
					var judge := _actor_named(event.actor)
					if judge != null:
						verdict_guards.append({"actor": judge, "after_hits": packets.size()})
				else:
					verdict_strike = event.actor
			"refire":
				resolved_glaze = event.layers
				refire = {"actor": event.actor, "layers": event.layers, "after_hits": packets.size()}
			"spill":
				var caster := _actor_named(event.actor)
				if caster != null:
					spills.append({"caster": caster, "amount": event.amount, "after_hits": packets.size()})
			"heal":
				if _actor_named(event.actor) == hero:
					restored_hp += event.amount
			"temper", "vent":
				tempered = true
			"follow", "thread_reward":
				followed = true
			"turn":
				turn_started = true
			"omen_set", "omen_echo":
				omen_set = true
			"omen_resolve", "dawn_echo":
				if not omen_releases.has(packets.size()):
					omen_releases.append(packets.size())
			"siphon":
				if event.amount > siphon.get("amount", 0):
					siphon = event
			"guard_break":
				if not packets.is_empty():
					packets[-1].broken = true
			"death":
				var actor := _actor_named(event.actor)
				if actor != null:
					home[actor].defeated = true
					if not packets.is_empty() and packets[-1].target == actor:
						packets[-1].death = true
					else:
						# A self-destruction, such as a detonation, is not a hit on the actor.
						self_deaths.append({"actor": actor, "after_hits": packets.size()})
	var thrown: bool = potion.has("target") or potion.get("id", "") in AREA_POTIONS
	if command.type == "potion" and not thrown and restored_hp == 0 and not wards.has(hero):
		wards.append(hero)
	for verdict in verdict_guards:
		wards.erase(verdict.actor)
	for actor in wards:
		_play_pose(actor, "defend")
	if reduced_motion:
		_set_glaze(resolved_glaze)
		_show_intact_seals(lockwarden_seals)
		if not mantle_layers.is_empty():
			_show_mantle(slag_mantle)
		for packet in packets:
			if packet.death:
				_play_pose(packet.target, "death")
		for fallen in self_deaths:
			_play_pose(fallen.actor, "death")
		return
	_set_glaze(previous_glaze)
	# Restore the visible state at the start of this command, including any
	# seals its later hit packets remove. Fast input can cancel older packets.
	_show_intact_seals(lockwarden_seals + broken_seals)
	if not mantle_layers.is_empty():
		# Pour always follows a Cast, which leaves no Mantle; Slag Cast reports
		# the layers it spends; player hits shed layers from the resolved count.
		var start_layers := slag_mantle + mantle_sheds
		if not mantle_pour.is_empty():
			start_layers = 0
		elif cast_spent >= 0:
			start_layers = cast_spent
		_show_mantle(start_layers)
		if not mantle_pour.is_empty():
			_schedule_visual(mantle_pour.after_hits * HIT_SPACING, revision, _pour_mantle.bind(mantle_pour.mantle))
	if not potion.is_empty():
		_present_potion(potion, packets, thrown, revision)
	if restored_hp > 0:
		_show_healing(restored_hp)
	if tempered:
		_show_temper()
	if followed:
		_show_follow()
	if not pressure_cue.is_empty():
		var reservoir := _actor_named(pressure_cue.actor)
		if reservoir != null and not home[reservoir].defeated:
			_show_pressure_buildup(reservoir, pressure_cue.charges, pressure_cue.limit)
	if not pressure_strike.is_empty():
		var source := _actor_named(pressure_strike.actor)
		if source != null:
			_schedule_visual(pressure_strike.after_hits * HIT_SPACING, revision,
				_show_flood_wave.bind(source, pressure_strike.charges))
	if not refire.is_empty():
		var caster := _actor_named(refire.actor)
		if caster != null:
			_schedule_visual(refire.after_hits * HIT_SPACING, revision, _show_refire.bind(caster, refire.layers))
	for fallen in self_deaths:
		# Land the fall just after the hit that the blast delivered.
		_schedule_visual(fallen.after_hits * HIT_SPACING + IMPACT_TIME, revision, _play_pose.bind(fallen.actor, "death"))
	for spill in spills:
		_schedule_visual(spill.after_hits * HIT_SPACING, revision, _show_spill.bind(spill.caster, spill.amount))
	for verdict in verdict_guards:
		_schedule_visual(verdict.after_hits * HIT_SPACING, revision, _show_verdict_guard.bind(verdict.actor))
	for link in ward_links:
		_schedule_visual(link.after_hits * HIT_SPACING, revision,
			_show_ward_link.bind(link.caster, link.recipient, link.amount, revision))
	if not draft.is_empty():
		_schedule_visual(draft.after_hits * HIT_SPACING, revision, _show_draft_guard.bind(draft, revision))
	if omen_set:
		_show_omen(false)
	for packet_index in omen_releases:
		_schedule_visual(packet_index * HIT_SPACING, revision, _show_omen.bind(true))
	if dawn_ward_at >= 0:
		_schedule_visual(dawn_ward_at * HIT_SPACING, revision, _play_pose.bind(hero, "defend"))
	if not siphon.is_empty():
		var caster := _actor_named(siphon.actor)
		if caster != null:
			_show_siphon(caster, siphon.amount)
	for index in range(packets.size()):
		var packet: Dictionary = packets[index]
		var offset := index * HIT_SPACING + (PILFER_LEAD if pilfer_at >= 0 and index >= pilfer_at else 0.0)
		if packet.recoil:
			_schedule_visual(offset, revision, _swing.bind(hero, packet.target))
		elif not thrown and packet.source != null and packet.source != packet.target:
			_schedule_visual(offset, revision, _begin_strike.bind(packet))
		_schedule_visual(offset + IMPACT_TIME, revision, _finish_strike.bind(packet))

func _present_potion(potion: Dictionary, packets: Array[Dictionary], thrown: bool, revision: int) -> void:
	var tint: Color = POTION_TINTS[potion.id]
	if not thrown:
		_show_potion_burst(hero, tint, false)
		return
	_play_pose(hero, "attack")
	if potion.has("target"):
		var target := opponents[potion.target]
		_throw_potion(target, tint)
		_schedule_visual(IMPACT_TIME, revision, _show_potion_burst.bind(target, tint, true))
	else:
		var targets: Array[Node3D] = []
		for packet in packets:
			if packet.target != hero:
				targets.append(packet.target)
		if targets.is_empty():
			# An area debuff deals no damage, so it lands on every standing opponent.
			for opponent in opponents:
				if opponent.visible and not home[opponent].get("defeated", false):
					targets.append(opponent)
		for index in range(targets.size()):
			var target: Node3D = targets[index]
			var offset := index * HIT_SPACING
			_schedule_visual(offset, revision, _throw_potion.bind(target, tint))
			_schedule_visual(offset + IMPACT_TIME, revision, _show_potion_burst.bind(target, tint, true))

func _throw_potion(target: Node3D, tint: Color) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var origin := hero.position + Vector3(0.34, 1.15, 0.42)
	var landing := target.position + Vector3(0.0, home[target].height * 0.48, 0.53)
	var glass := _material(tint, 0.10, 2.1)
	var flask := _column(effect, 0.085, 0.065, 0.22, origin, glass, 6)
	flask.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var run := effect.create_tween().set_parallel()
	run.tween_method(func(progress: float):
		flask.position = origin.lerp(landing, progress) + Vector3.UP * sin(progress * PI) * 0.70,
		0.0, 1.0, IMPACT_TIME)
	run.tween_property(flask, "rotation:z", -TAU * 0.55, IMPACT_TIME)
	run.chain().tween_callback(effect.queue_free)

func _show_potion_burst(actor: Node3D, tint: Color, thrown: bool) -> void:
	var burst := Node3D.new()
	effects.add_child(burst)
	burst.position = actor.position + Vector3(0.0, home[actor].height * 0.46 if thrown else 0.15, 0.36)
	var glow := _material(tint, 0.12, 1.85)
	var motion := burst.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var ring := _ring(burst, 0.59, 0.024, Vector3.ZERO, glow, 0.28 if thrown else 0.0)
	ring.scale = Vector3.ONE * 0.28
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motion.tween_property(ring, "scale", Vector3.ONE * 1.52, 0.37)
	motion.tween_property(ring, "position:y", -0.24 if thrown else 0.91, 0.38)
	for index in range(8):
		var phase := index * TAU / 8.0
		var spoke := Vector3(cos(phase), 0.25 + (index % 3) * 0.19, sin(phase))
		var bead := _box(burst, Vector3(0.07, 0.11, 0.07), spoke * 0.09, glow, Vector3(phase, 0.0, phase))
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		motion.tween_property(bead, "position", spoke * (0.82 if thrown else 0.56), 0.32)
		motion.tween_property(bead, "scale", Vector3.ZERO, 0.32)
	motion.tween_property(glow, "emission_energy_multiplier", 0.0, 0.26).set_delay(0.12)
	motion.chain().tween_callback(burst.queue_free)
	impact_light.position = burst.position
	impact_light.light_color = tint
	impact_light.light_energy = 2.8

func _schedule_visual(delay: float, revision: int, callback: Callable) -> void:
	if delay <= 0.0:
		callback.call()
	else:
		get_tree().create_timer(delay).timeout.connect(func():
			if is_instance_valid(self) and revision == presentation_revision:
				callback.call())

func _begin_strike(packet: Dictionary) -> void:
	var heavy: bool = packet.damage + packet.absorbed >= 12 or home[packet.source].height > 3.0
	var action := "gatefall" if packet.has("gatefall") else ("heavy_attack" if heavy else "attack")
	if packet.has("hot_rivet"):
		action = "rivet_strike"
	if packet.has("slag_cast"):
		action = "slag_cast"
	_play_pose(packet.source, action)
	if packet.has("slag_cast"):
		_show_slag_cast(packet.source, packet.target, packet.slag_cast)
	elif packet.has("gatefall"):
		_show_gatefall(packet.source, packet.target, packet.gatefall)
	elif packet.has("hot_rivet"):
		_show_hot_rivet(packet.source, packet.target)
	elif packet.has("echo"):
		_show_echo(packet.source, packet.target, packet.echo)
	elif packet.has("requiem"):
		_show_requiem(packet.source, packet.target)
	elif packet.has("aftertone"):
		_show_aftertone(packet.source, packet.target, packet.aftertone)
	elif packet.has("sounding"):
		_show_sounding(packet.source, packet.target, packet.sounding)
	elif packet.has("undertow"):
		_show_undertow(packet.source, packet.target, packet.undertow)
	elif packet.has("verdict"):
		_show_verdict_strike(packet.target)
	else:
		_swing(packet.source, packet.target)

func _finish_strike(packet: Dictionary) -> void:
	if packet.has("glaze_left"):
		_set_glaze(packet.glaze_left)
	var pose := "death" if packet.death else ("hit" if packet.damage > 0 or packet.get("stripped", false) else "defend")
	_play_pose(packet.target, pose)
	_impact(packet.target, packet)
	if packet.has("broken_seals"):
		_shatter_gate_seals(packet.broken_seals)
	if packet.has("mantle_shed"):
		_shed_mantle_layer(packet.mantle_shed)

func _actor_named(actor_name: String) -> Node3D:
	if actor_name == hero.get_meta("combat_name", ""):
		return hero
	for actor in opponents:
		if actor.get_meta("combat_name", "") == actor_name:
			return actor
	return null

# How each figure carries itself. Everything not listed here walks on two legs.
const GAITS := {
	"GutterChime": "flyer", "LeadTalon": "flyer", "SlagHound": "beast",
	"HollowCrown": "hover", "Veilwright": "hover", "LullLantern": "hover", "EchoShade": "hover",
	"FurnaceCantor": "heavy", "KilnColossus": "heavy", "BarnacleHulk": "heavy", "ClapperBrute": "heavy",
	"Shellback": "heavy", "WrackDrudge": "heavy", "BelfryClock": "heavy", "EmberBellows": "beast", "AshBellows": "beast", "KilnMatron": "hover",
	"MourningHarp": "hover", "RefluxSmelter": "heavy",
	"Saltcoil": "serpent", "BrineLeech": "serpent", "ReefDarter": "serpent",
	"TideglassCrawler": "scuttler", "BrineMimic": "scuttler",
	"Sluiceheart": "heavy", "StillEngine": "heavy", "DrossSaint": "heavy",
	"KilnTender": "heavy", "PallBearer": "heavy", "RopeToller": "heavy"
}

# A low ring of dust where something heavy comes down.
func _dust(at: Vector3, size: float) -> void:
	if reduced_motion:
		return
	var puff := CPUParticles3D.new()
	puff.position = at + Vector3(0, 0.08, 0.1)
	puff.one_shot = true
	puff.explosiveness = 0.95
	puff.amount = 22
	puff.lifetime = 0.75
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 0.25 * size
	puff.direction = Vector3(0, 0.25, 0)
	puff.spread = 180.0
	puff.flatness = 0.85
	puff.gravity = Vector3(0, 0.35, 0)
	puff.initial_velocity_min = 0.8 * size
	puff.initial_velocity_max = 2.0 * size
	puff.damping_min = 2.0
	puff.damping_max = 3.4
	puff.scale_amount_min = 0.7 * size
	puff.scale_amount_max = 1.5 * size
	puff.mesh = _smoke_quad()
	puff.color_ramp = _smoke_ramp(Color(0.62, 0.55, 0.56, 0.30))
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effects.add_child(puff)
	puff.emitting = true
	puff.finished.connect(puff.queue_free)

func _smoke_ramp(tint: Color) -> Gradient:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	ramp.colors = PackedColorArray([Color(tint, 0.0), tint, Color(tint, 0.0)])
	return ramp

func _smoke_quad() -> QuadMesh:
	if smoke_mesh == null:
		var falloff := Gradient.new()
		falloff.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		falloff.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		var puff := GradientTexture2D.new()
		puff.gradient = falloff
		puff.fill = GradientTexture2D.FILL_RADIAL
		puff.fill_from = Vector2(0.5, 0.5)
		puff.fill_to = Vector2(1.0, 0.5)
		var haze := StandardMaterial3D.new()
		haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		haze.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		haze.vertex_color_use_as_albedo = true
		haze.albedo_texture = puff
		smoke_mesh = QuadMesh.new()
		smoke_mesh.size = Vector2.ONE * 0.34
		smoke_mesh.material = haze
	return smoke_mesh

# Smoke, embers, drips and motes that belong to a figure while it stands.
func _add_aura(actor: Node3D, rig: String, height: float) -> void:
	match rig:
		"FurnaceCantor":
			for x in [-0.60, -0.30, 0.02, 0.33, 0.61]:
				_emit_aura(actor, Vector3(x, 3.55 - absf(x) * 0.8, -0.2), Color(0.66, 0.56, 0.58, 0.42), "smoke")
			_emit_aura(actor, Vector3(0, 3.3, -0.2), EMBER, "embers", 0.55)
		"KilnColossus":
			_emit_aura(actor, Vector3(0, 2.45, 0), Color(0.66, 0.56, 0.56, 0.42), "smoke")
			_emit_aura(actor, Vector3(0, 1.3, 0.5), EMBER, "embers", 0.45)
		"EmberBellows", "AshBellows":
			_emit_aura(actor, Vector3(0, 1.98, -0.16), Color(0.66, 0.58, 0.58, 0.40), "smoke")
			_emit_aura(actor, Vector3(0, 1.94, -0.16), EMBER, "embers", 0.18)
		"DrossSaint":
			_emit_aura(actor, Vector3(0.06, 1.9, 0.45), EMBER, "embers", 0.35)
			_emit_aura(actor, Vector3(0, 2.75, -0.35), Color(0.60, 0.52, 0.56, 0.36), "smoke")
		"Sluiceheart":
			_emit_aura(actor, Vector3(0, 0.90, 0.45), Color("#9fe6dc"), "drips", 0.45)
		"StillEngine":
			_emit_aura(actor, Vector3(0, 1.5, 0.45), Color("#63f0b4"), "motes", 0.6)
		"LastWitness", "MourningHarp":
			_emit_aura(actor, Vector3(0, 0.7, 0), Color("#a9c8ff"), "motes", 0.5)
		"RefluxSmelter":
			_emit_aura(actor, Vector3(0, 1.75, 0), Color(0.66, 0.56, 0.56, 0.40), "smoke", 0.25)
			_emit_aura(actor, Vector3(0, 1.7, 0), EMBER, "embers", 0.45)
		"SlagBomb":
			_emit_aura(actor, Vector3(0.26, 1.66, 0.17), EMBER, "embers", 0.03)
		"KilnMatron":
			_emit_aura(actor, Vector3(0, 1.7, 0.35), EMBER, "embers", 0.35)
		"KilnWorker":
			_emit_aura(actor, Vector3(0.05, 2.05, -0.05), Color(0.66, 0.58, 0.58, 0.36), "smoke")
		"EmberHusk", "CinderHusk", "SlagHound":
			_emit_aura(actor, Vector3(0, height * 0.5, 0), EMBER, "embers", 0.25)
		"DrownedAnchorite", "WreckCaptain", "DrownedDeckhand", "DrownedBosun", "WrackDrudge", "Shellback", "KelpLurker", "BarnacleHulk":
			_emit_aura(actor, Vector3(0, 1.0, 0.1), Color("#9fe6dc"), "drips", 0.34)
		"HollowCrown", "Veilwright", "LullLantern", "EchoShade":
			_emit_aura(actor, Vector3(0, 0.7, 0), Color("#a9c8ff"), "motes", 0.5)

func _wake_aura(actor: Node3D) -> void:
	for cloud in actor.find_children("Aura*", "CPUParticles3D", false, false):
		(cloud as CPUParticles3D).emitting = not reduced_motion

func _emit_aura(actor: Node3D, at: Vector3, tint: Color, kind: String, spread := 0.05) -> void:
	var cloud := CPUParticles3D.new()
	cloud.name = "Aura"
	cloud.position = at
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cloud.emission_sphere_radius = spread
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.direction = Vector3.UP
	cloud.spread = 18.0
	if kind == "smoke":
		cloud.amount = 9
		cloud.lifetime = 2.2
		cloud.gravity = Vector3(0.10, 0.22, 0)
		cloud.initial_velocity_min = 0.22
		cloud.initial_velocity_max = 0.42
		var swell := Curve.new()
		swell.add_point(Vector2(0, 0.35))
		swell.add_point(Vector2(1, 1.0))
		cloud.scale_amount_curve = swell
		cloud.scale_amount_min = 0.9
		cloud.scale_amount_max = 1.7
		cloud.mesh = _smoke_quad()
		cloud.color_ramp = _smoke_ramp(tint)
	else:
		var mote := SphereMesh.new()
		mote.radius = 0.014
		mote.height = 0.044 if kind == "drips" else 0.028
		mote.radial_segments = 6
		mote.rings = 3
		var glow := _material(tint, 0.0, 2.2 if kind != "drips" else 0.5)
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mote.material = glow
		cloud.mesh = mote
		var shrink := Curve.new()
		shrink.add_point(Vector2(0, 0.0))
		shrink.add_point(Vector2(0.15, 1.0))
		shrink.add_point(Vector2(1, 0.0 if kind != "drips" else 0.8))
		cloud.scale_amount_curve = shrink
		cloud.amount = 7 if kind == "drips" else 12
		cloud.lifetime = 0.45 if kind == "drips" else (1.5 if kind == "embers" else 2.8)
		cloud.gravity = Vector3(0, -9.0, 0) if kind == "drips" else Vector3(0.05, 0.5 if kind == "embers" else 0.12, 0)
		cloud.initial_velocity_min = 0.0 if kind == "drips" else 0.10
		cloud.initial_velocity_max = 0.02 if kind == "drips" else 0.35
	cloud.preprocess = cloud.lifetime
	cloud.emitting = not reduced_motion
	cloud.visible = not reduced_motion
	actor.add_child(cloud)
	auras.append(cloud)

func _play_pose(actor: Node3D, action: String) -> void:
	var rest: Dictionary = home[actor]
	if rest.dead:
		return
	if actor_motion.has(actor) and actor_motion[actor].is_valid():
		actor_motion[actor].kill()
	var torso := actor.get_node("Body") as Node3D
	var left := torso.get_node("LeftArm") as Node3D
	var right := torso.get_node("RightArm") as Node3D
	var head := torso.get_node_or_null("Head") as Node3D
	var toward := 1.0 if actor == hero else -1.0
	var glasswright := actor == hero and hero_character == Characters.GLASSWRIGHT
	var mothbinder := actor == hero and hero_character == Characters.MOTHBINDER
	var starreader := actor == hero and hero_character == Characters.STARREADER
	var saltcoil: bool = actor.get_meta("combat_name", "") == Campaign.SALTCOIL_NAME
	var witness: bool = actor.get_meta("combat_name", "") == Campaign.LAST_WITNESS_NAME
	var crawler: bool = actor.get_meta("combat_name", "") == Campaign.TIDEGLASS_CRAWLER_NAME
	var lantern := actor == patrol_lantern
	var warden := actor == lockwarden
	var driver := actor == casting_driver
	var skimmer := actor == casting_skimmer
	var wright := actor == slagwright
	var gait: String = rest.gait
	var leap := 0.0
	var body_pose: Vector3 = rest.body_rotation
	var left_pose: Vector3 = rest.left
	var right_pose: Vector3 = rest.right
	var head_pose: Vector3 = rest.head
	var position_delta := Vector3.ZERO
	var duration := MOTION
	match action:
		"attack", "heavy_attack":
			var reach := 1.07 if action == "heavy_attack" else 0.74
			body_pose.z = toward * -0.26
			body_pose.y += toward * 0.25
			right_pose.x -= 1.52
			right_pose.z += toward * 0.37
			left_pose.x -= 0.43
			head_pose.x -= 0.08
			position_delta = Vector3(toward * reach, 0.0, -0.13)
			if glasswright:
				body_pose.x += 0.17
				right_pose.y -= 0.36
				left_pose.x += 0.22
			elif mothbinder:
				body_pose.y += 0.28
				body_pose.x += 0.20
				right_pose.z += 0.46
				left_pose.y -= 0.52
				position_delta.z = -0.24
				duration = 0.33
			elif starreader:
				body_pose.z = toward * -0.12
				body_pose.y += toward * 0.40
				right_pose.z += toward * 0.65
				left_pose.x -= 0.50
				position_delta.x *= 0.52
			elif gait == "flyer":
				# Spring up, beat the wings back and come down beak first.
				leap = 0.55
				body_pose.x += 0.42
				left_pose = rest.left + Vector3(0.0, -0.35, 0.95)
				right_pose = rest.right + Vector3(0.0, 0.35, -0.95)
				head_pose.x += 0.30
				position_delta.x *= 1.45
			elif gait == "beast":
				# A pounce, with both forelegs reaching.
				leap = 0.46
				body_pose = rest.body_rotation + Vector3(-0.30, 0.0, 0.0)
				left_pose = rest.left + Vector3(-1.05, 0.0, 0.10)
				right_pose = rest.right + Vector3(-0.85, 0.0, -0.10)
				head_pose.x -= 0.22
				position_delta.x *= 1.55
			elif gait == "hover":
				leap = 0.16
				body_pose.z *= 0.45
				body_pose.x += 0.30
				left_pose = rest.left + Vector3(-1.25, 0.0, 0.20)
				right_pose = rest.right + Vector3(-1.35, 0.0, -0.20)
				position_delta.x *= 1.15
			elif gait == "heavy":
				# Both fists come down together.
				body_pose.z *= 0.75
				body_pose.x += 0.34
				left_pose = rest.left + Vector3(-1.05, 0.0, -0.12)
				right_pose = rest.right + Vector3(-1.25, 0.0, 0.12)
				head_pose.x += 0.12
				duration = MOTION * 1.12
			elif saltcoil:
				body_pose.z = 0.36
				body_pose.y -= 0.34
				head_pose.x += 0.36
				right_pose.x += 0.46
				position_delta.y = 0.16
			elif witness:
				left_pose.x -= 0.51
				head_pose.x -= 0.23
				position_delta.x *= 0.48
			elif crawler:
				body_pose.z = toward * -0.10
				body_pose.x -= 0.18
				left_pose.z += 0.43
				right_pose.z -= 0.38
				right_pose.x -= 0.27
				position_delta.x *= 0.68
				position_delta.y = -0.07
				duration = 0.31
			elif lantern:
				body_pose.z = toward * -0.17
				left_pose.x -= 0.78
				right_pose.x -= 0.37
				position_delta.x *= 0.43
				position_delta.y = 0.15
			elif warden:
				body_pose.x += 0.15
				body_pose.y -= 0.25
				right_pose = rest.right + Vector3(-0.97, 0.42, -0.38)
				left_pose = rest.left + Vector3(-0.34, -0.12, 0.17)
				position_delta = Vector3(-0.73, -0.048, 0.03)
			elif wright:
				body_pose += Vector3(0.20, -0.24, 0.10)
				right_pose = rest.right + Vector3(-0.88, 0.30, -0.44)
				left_pose = rest.left + Vector3(-0.70, -0.14, 0.32)
				position_delta = Vector3(-0.68, -0.05, 0.04)
			elif driver:
				body_pose += Vector3(0.22, -0.27, 0.05)
				right_pose = rest.right + Vector3(-1.14, 0.16, -0.52)
				left_pose = rest.left + Vector3(0.17, 0.07, 0.36)
				position_delta = Vector3(-0.75, -0.045, 0.01)
			elif skimmer:
				body_pose += Vector3(0.28, -0.20, 0.18)
				right_pose = rest.right + Vector3(-1.24, 0.21, -0.52)
				left_pose = rest.left + Vector3(-0.63, 0.09, 0.28)
				position_delta = Vector3(-0.43, 0.25, 0.04)
		"gatefall":
			body_pose += Vector3(0.34, -0.33, 0.26)
			left_pose += Vector3(-0.53, -0.14, 0.12)
			right_pose += Vector3(-1.37, 0.23, -0.37)
			head_pose.x -= 0.25
			position_delta = Vector3(-1.12, -0.14, 0.15)
			duration = 0.43
		"slag_cast":
			body_pose += Vector3(0.38, -0.30, 0.22)
			right_pose += Vector3(-1.22, 0.36, -0.62)
			left_pose += Vector3(-0.42, -0.18, 0.26)
			head_pose.x -= 0.20
			position_delta = Vector3(-0.92, -0.12, 0.12)
			duration = 0.46
		"rivet_strike":
			body_pose += Vector3(0.34, -0.25, 0.29)
			right_pose += Vector3(-1.34, 0.28, -0.73)
			left_pose += Vector3(-0.19, -0.16, 0.20)
			head_pose.x -= 0.15
			position_delta = Vector3(-0.77, -0.10, 0.08)
			duration = 0.42
		"defend":
			left_pose.x -= 1.04
			left_pose.z -= toward * 0.09
			right_pose.x -= 0.39
			body_pose.x += 0.12
			head_pose.x -= 0.17
			position_delta.y = -0.15
			if glasswright:
				body_pose.y -= 0.14
				left_pose.z -= 0.37
			elif mothbinder:
				left_pose.z -= 0.43
				right_pose.z += 0.46
				head_pose.x -= 0.12
				position_delta.y -= 0.10
			elif starreader:
				left_pose.x -= 0.38
				right_pose.x -= 0.55
				body_pose.z -= toward * 0.09
			elif saltcoil:
				body_pose.z = -0.18
				head_pose.x -= 0.24
			elif witness:
				left_pose = rest.left + Vector3(-0.39, -0.28, -0.25)
				right_pose = rest.right + Vector3(-0.39, 0.28, 0.25)
				body_pose.z *= 0.2
				position_delta.y -= 0.07
			elif crawler:
				body_pose.x += 0.25
				left_pose.z -= 0.58
				right_pose.z += 0.58
				position_delta.y = -0.12
			elif lantern:
				left_pose.x -= 0.72
				right_pose.x -= 0.76
				body_pose.y += 0.21
				position_delta.y = 0.09
			elif warden:
				body_pose += Vector3(0.14, 0.30, -0.02)
				right_pose = rest.right + Vector3(-0.46, 0.04, -0.73)
				left_pose = rest.left + Vector3(-0.94, -0.18, 0.51)
				head_pose.x += 0.27
				position_delta.y = -0.17
			elif wright:
				body_pose += Vector3(-0.18, 0.22, 0.0)
				left_pose = rest.left + Vector3(-0.98, -0.22, -0.30)
				right_pose = rest.right + Vector3(-0.30, 0.36, -0.20)
				head_pose.x += 0.20
				position_delta.y = -0.14
			elif driver:
				body_pose += Vector3(0.13, 0.26, -0.04)
				left_pose = rest.left + Vector3(-1.16, -0.27, -0.24)
				right_pose = rest.right + Vector3(-0.36, 0.44, -0.37)
				position_delta.y = -0.15
			elif skimmer:
				body_pose.x -= 0.32
				left_pose = rest.left + Vector3(-0.91, -0.12, -0.42)
				right_pose = rest.right + Vector3(-0.91, 0.12, 0.42)
				position_delta.y = 0.07
			if not reduced_motion:
				_ward(actor)
		"hit":
			body_pose.z = toward * 0.31
			body_pose.y -= toward * 0.15
			head_pose.x -= 0.29
			position_delta.x = toward * -0.28
			right_pose.x += 0.51
			if crawler:
				body_pose.x += 0.21
				left_pose.z -= 0.25
			elif lantern:
				body_pose.y -= 0.26
				left_pose.x += 0.45
				position_delta.y = -0.13
			elif warden:
				body_pose += Vector3(-0.25, 0.24, -0.07)
				right_pose.z -= 0.34
				left_pose.y -= 0.25
				position_delta.y = -0.09
			elif wright:
				body_pose += Vector3(-0.22, 0.20, -0.10)
				right_pose.z += 0.30
				left_pose.z -= 0.24
				position_delta.y = -0.10
			elif driver:
				body_pose.x -= 0.25
				left_pose.x += 0.32
				right_pose.z += 0.38
				position_delta.y = -0.12
			elif skimmer:
				body_pose += Vector3(-0.24, 0.28, -0.16)
				left_pose.z -= 0.33
				right_pose.y += 0.33
				position_delta.y = -0.18
		"siphon":
			body_pose.y += toward * 0.26
			body_pose.z = toward * -0.13
			left_pose += Vector3(-1.48, 0.0, 0.35)
			right_pose += Vector3(-1.48, 0.0, -0.35)
			head_pose.x -= 0.16
			position_delta.y = 0.19
			duration = 0.57
		"ward_cast":
			body_pose.y -= 0.33
			body_pose.z += 0.16
			left_pose += Vector3(-0.38, -0.12, -0.42)
			right_pose += Vector3(-1.35, -0.26, -0.31)
			head_pose.y -= 0.30
			position_delta.y = 0.10
			duration = 0.56
			if lantern:
				body_pose.y += 0.27
				left_pose = rest.left + Vector3(-1.01, -0.23, -0.35)
				right_pose = rest.right + Vector3(-1.01, 0.23, 0.35)
				position_delta.y = 0.22
		"draft_cast":
			body_pose += Vector3(-0.27, 0.28, -0.10)
			left_pose += Vector3(-0.82, -0.30, -0.48)
			right_pose += Vector3(-1.04, 0.36, 0.42)
			head_pose.x += 0.23
			position_delta = Vector3(-0.13, 0.21, 0.04)
			duration = 0.61
		"spill":
			body_pose.x += 0.19
			body_pose.z -= 0.26
			left_pose += Vector3(-1.20, -0.31, -0.60)
			right_pose += Vector3(-0.41, 0.16, 0.18)
			head_pose.x -= 0.26
			position_delta = Vector3(-0.22, 0.08, 0.0)
			duration = 0.62
		"death":
			rest.dead = true
			for cloud in actor.find_children("Aura*", "CPUParticles3D", false, false):
				(cloud as CPUParticles3D).emitting = false
			body_pose.z = toward * 1.49
			body_pose.y -= toward * 0.12
			right_pose.z += toward * 0.75
			left_pose.x -= 0.8
			head_pose.x += 0.35
			position_delta = Vector3(-toward * 0.43, 0.04, -0.23)
			duration = 0.62
			if crawler:
				body_pose.z = toward * 0.68
				body_pose.x = -0.19
				left_pose.z -= 0.90
				right_pose.z += 0.90
				position_delta.y = -0.08
			elif lantern:
				body_pose.z = toward * 1.16
				left_pose.x += 0.52
				right_pose.x += 0.52
				position_delta.y = -0.35
			elif warden:
				body_pose = rest.body_rotation + Vector3(-0.31, 0.32, -1.32)
				left_pose += Vector3(0.28, -0.17, -0.52)
				right_pose += Vector3(-0.45, 0.15, 0.65)
				position_delta = Vector3(0.55, 0.11, -0.15)
				duration = 0.73
			elif wright:
				body_pose = rest.body_rotation + Vector3(-0.40, 0.25, -1.36)
				left_pose = rest.left + Vector3(0.36, -0.20, -0.45)
				right_pose = rest.right + Vector3(0.30, 0.12, 0.60)
				position_delta = Vector3(0.42, 0.14, -0.16)
				duration = 0.74
			elif driver:
				body_pose = rest.body_rotation + Vector3(-0.48, 0.11, -1.34)
				left_pose = rest.left + Vector3(0.41, -0.28, -0.33)
				right_pose = rest.right + Vector3(0.44, 0.09, 0.52)
				position_delta = Vector3(0.28, 0.46, -0.18)
			elif skimmer:
				body_pose = rest.body_rotation + Vector3(-0.18, 0.47, -1.47)
				left_pose = rest.left + Vector3(0.21, 0.23, -0.33)
				right_pose = rest.right + Vector3(-0.22, -0.13, 0.44)
				position_delta = Vector3(0.32, 0.42, -0.25)
				duration = 0.72
	if reduced_motion:
		if action == "death":
			actor.position = rest.position + position_delta
			torso.rotation = body_pose
			left.rotation = left_pose
			right.rotation = right_pose
			if head != null:
				head.rotation = head_pose
		return
	var tween := create_tween()
	actor_motion[actor] = tween
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if action in ["gatefall", "rivet_strike", "slag_cast"]:
		tween.tween_property(right, "rotation", rest.right + Vector3(0.59, 0.11, 0.27), 0.065)
		tween.parallel().tween_property(torso, "rotation", rest.body_rotation + Vector3(-0.17, 0.15, -0.10), 0.065)
	elif action in ["attack", "heavy_attack"]:
		var windup := 0.82 if action == "heavy_attack" else 0.50
		# Draw back and coil first so the lunge has somewhere to come from.
		tween.tween_property(right, "rotation", rest.right + Vector3(windup, 0.06, 0.12), 0.085)
		tween.parallel().tween_property(actor, "position", rest.position + Vector3(-toward * (0.24 if action == "heavy_attack" else 0.15), -0.05, 0.0), 0.085)
		tween.parallel().tween_property(torso, "rotation",
			rest.body_rotation + Vector3(0.0, -toward * 0.13, toward * 0.10), 0.085)
		if gait == "heavy":
			tween.parallel().tween_property(right, "rotation", rest.right + Vector3(-2.35, 0.0, 0.10), 0.085)
			tween.parallel().tween_property(left, "rotation", rest.left + Vector3(-2.10, 0.0, -0.10), 0.085)
		elif gait == "flyer":
			tween.parallel().tween_property(left, "rotation", rest.left + Vector3(0.0, 0.0, -0.55), 0.085)
			tween.parallel().tween_property(right, "rotation", rest.right + Vector3(0.0, 0.0, 0.55), 0.085)
	elif action == "death":
		_sparks(rest.position + Vector3(0, float(rest.height) * 0.5, 0.2), EMBER, 46, 2.2, 2.4, 1.5)
		tween.tween_property(torso, "rotation",
			rest.body_rotation + Vector3(0.20, 0.0, toward * 0.22), 0.14)
		tween.parallel().tween_property(actor, "position", rest.position - Vector3.UP * 0.17, 0.14)
	var out_time := duration if action == "death" else duration * 0.34
	tween.tween_property(torso, "rotation", body_pose, out_time)
	tween.parallel().tween_property(left, "rotation", left_pose, out_time)
	tween.parallel().tween_property(right, "rotation", right_pose, out_time)
	tween.parallel().tween_property(actor, "position", rest.position + position_delta, out_time)
	tween.parallel().tween_property(torso, "position", rest.body + Vector3.UP * leap, out_time)
	if gait == "heavy" and action in ["attack", "heavy_attack", "death"]:
		tween.parallel().tween_callback(_dust.bind(rest.position + position_delta, 1.3)).set_delay(out_time)
	if head != null:
		tween.parallel().tween_property(head, "rotation", head_pose, out_time)
	if action == "death":
		# Settle with one small bounce.
		tween.tween_property(actor, "position:y", rest.position.y + position_delta.y + 0.07, 0.07)
		tween.tween_property(actor, "position:y", rest.position.y + position_delta.y, 0.10).set_ease(Tween.EASE_IN)
	else:
		if action in ["defend", "heavy_attack"]:
			tween.tween_interval(0.09)
		elif action == "attack":
			tween.tween_interval(0.05)
		if action == "hit":
			tween.set_trans(Tween.TRANS_BACK)
		else:
			tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(torso, "rotation", rest.body_rotation, duration - out_time)
		tween.parallel().tween_property(left, "rotation", rest.left, duration - out_time)
		tween.parallel().tween_property(right, "rotation", rest.right, duration - out_time)
		tween.parallel().tween_property(actor, "position", rest.position, duration - out_time)
		tween.parallel().tween_property(torso, "position", rest.body, duration - out_time)
		if head != null:
			tween.parallel().tween_property(head, "rotation", rest.head, duration - out_time)

func _swing(source: Node3D, target: Node3D) -> void:
	var pulse := Node3D.new()
	effects.add_child(pulse)
	var start := source.position + Vector3(0, 1.15, 0.18)
	var finish := target.position + Vector3(0, 1.18, 0.2)
	pulse.position = start
	var color := Color("#ffcd72") if source == hero else Color("#fb9d55")
	if source == hero and hero_character == Characters.GLASSWRIGHT:
		color = GLASS_LIGHT
	elif source == hero and hero_character == Characters.MOTHBINDER:
		color = SILK_LIGHT
	elif source == hero and hero_character == Characters.STARREADER:
		color = OMEN_LIGHT
	var direction := 1.0 if source == hero else -1.0
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.1
	var cuts: Array[ShaderMaterial] = []
	for index in range(2):
		var cut := ShaderMaterial.new()
		cut.shader = SlashShader
		cut.set_shader_parameter("tint", color)
		cut.set_shader_parameter("sweep", 0.0)
		cut.set_shader_parameter("seed", float(index) * 3.7)
		var arc := _place(pulse, quad, cut, Vector3(-direction * 0.20 * index, 0.0, 0.5 - 0.05 * index))
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The second cut is smaller and crosses the first.
		arc.scale = Vector3(direction, 1.0 if index == 0 else -1.0, 1.0) * (1.0 - 0.28 * index)
		arc.rotation.z = direction * (-0.35 if index == 0 else 0.5)
		cuts.append(cut)
	pulse.scale = Vector3.ONE * 0.55
	var sweep := func(value: float) -> void:
		for index in range(cuts.size()):
			cuts[index].set_shader_parameter("sweep", maxf(0.0, value - 0.22 * index))
	var dim := func(value: float) -> void:
		for cut in cuts:
			cut.set_shader_parameter("fade", value)
	var tween := pulse.create_tween()
	tween.tween_interval(0.072)
	tween.tween_property(pulse, "position", finish, 0.135).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_method(sweep, 0.1, 0.8, 0.135)
	tween.parallel().tween_property(pulse, "scale", Vector3.ONE * 1.0, 0.135)
	tween.tween_method(sweep, 0.8, 1.5, 0.11)
	tween.parallel().tween_property(pulse, "scale", Vector3.ONE * 1.16, 0.20)
	tween.parallel().tween_method(dim, 1.0, 0.0, 0.17).set_delay(0.03)
	tween.tween_callback(pulse.queue_free)

func _show_verdict_guard(actor: Node3D) -> void:
	if home[actor].dead:
		return
	_play_pose(actor, "defend")
	var effect := Node3D.new()
	effects.add_child(effect)
	effect.position = actor.position + Vector3(0, 0, 0.38)
	var tween := effect.create_tween().set_parallel()
	for index in range(2):
		var color := ATTACK_EVIDENCE_LIGHT if index == 0 else SKILL_EVIDENCE_LIGHT
		var metal := _material(color, 0.24, 1.45)
		var ring := _ring(effect, 0.68, 0.025, Vector3((index * 2 - 1) * 0.52, 0.44, 0), metal, PI * 0.5)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.scale = Vector3.ONE * 0.48
		tween.tween_property(ring, "position:y", 1.42, 0.42)
		tween.tween_property(ring, "scale", Vector3.ONE * 1.12, 0.42)
		tween.tween_property(metal, "emission_energy_multiplier", 0.08, 0.48)
	_float_caption(effect, tween, "VERDICT SATISFIED", SKILL_EVIDENCE_LIGHT, Vector3(0, 2.52, 0.44))
	tween.chain().tween_callback(effect.queue_free)

func _show_verdict_strike(target: Node3D) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	effect.position = target.position + Vector3(0.25, 0, 0.32)
	var glow := _material(ATTACK_EVIDENCE_LIGHT, 0.21, 1.6)
	var weight := Node3D.new()
	effect.add_child(weight)
	weight.position = Vector3(0.22, 3.0, 0)
	weight.rotation.z = -0.15
	var rim := _ring(weight, 0.52, 0.037, Vector3.ZERO, glow)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var seal := _column(weight, 0.36, 0.24, 0.44, Vector3.ZERO, glow, 6)
	seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1, 1]:
		var seam := _box(weight, Vector3(0.047, 1.40, 0.049), Vector3(side * 0.34, 0.75, 0), glow)
		seam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := _lamp(Vector3.ZERO, ATTACK_EVIDENCE_LIGHT, 0.0, 4.1)
	light.reparent(weight, false)
	var tween := weight.create_tween()
	tween.tween_property(light, "light_energy", 3.8, 0.08)
	tween.tween_property(weight, "position", Vector3(0, 0.22, 0), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(weight, "scale", Vector3(1.65, 0.08, 1.65), 0.22)
	tween.parallel().tween_property(light, "light_energy", 0.0, 0.22)
	tween.parallel().tween_property(glow, "emission_energy_multiplier", 0.05, 0.22)
	tween.tween_callback(effect.queue_free)

func _show_aftertone(source: Node3D, target: Node3D, charges: int) -> void:
	var wave := Node3D.new()
	effects.add_child(wave)
	var start := source.position + Vector3(0.0, 1.48, 0.24)
	var finish := target.position + Vector3(0.0, 1.15, 0.26)
	wave.position = start
	var lit := _material(HARP_LIGHT, 0.08, 1.85)
	var accent := _material(Color("#ebe0ff"), 0.06, 1.65)
	var count := 2 + ceili(charges / 2.0)
	for index in range(count):
		var ring := _ring(wave, 0.65, 0.031, Vector3(index * 0.29, 0, -index * 0.05), accent if index == 0 else lit)
		ring.rotation.z = PI * 0.45
		ring.rotation.y = PI * 0.15
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.scale = Vector3.ONE * (0.75 - float(index) * 0.11)
	var cast_light := _lamp(start, HARP_LIGHT, 3.3 + charges * 0.55, 4.6)
	cast_light.reparent(wave)
	var tween := wave.create_tween()
	tween.tween_interval(0.046)
	tween.tween_property(wave, "position", finish, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(wave, "scale", Vector3.ONE * 1.42, 0.16)
	tween.tween_property(wave, "scale", Vector3.ONE * 1.86, 0.16)
	tween.parallel().tween_property(lit, "emission_energy_multiplier", 0.0, 0.16)
	tween.parallel().tween_property(accent, "emission_energy_multiplier", 0.0, 0.16)
	tween.parallel().tween_property(cast_light, "light_energy", 0.0, 0.16)
	tween.tween_callback(wave.queue_free)

func _show_sounding(source: Node3D, target: Node3D, sounding: Dictionary) -> void:
	var splash := Node3D.new()
	effects.add_child(splash)
	var start := source.position + Vector3(0, 1.58, 0.43)
	var finish := target.position + Vector3(0, 0.97, 0.38)
	splash.position = start
	var glow := _material(BRINE_LIGHT if sounding.linked else Color("#6bb8cb"), 0.09, 1.40)
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	var crest := _resonance_arc(splash, glow, -1.0)
	crest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crest.scale = Vector3.ONE * 0.40
	var tween := splash.create_tween()
	if sounding.linked:
		var anchor: Node3D = opponents[sounding.anchor]
		var at := anchor.position + Vector3(0, 1.08, 0.45)
		var charge := _box(effects, Vector3(0.18, 0.18, 0.18), at, glow, Vector3(0.4, 0, 0.55))
		charge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var transfer := charge.create_tween()
		transfer.tween_property(charge, "position", start, 0.10)
		transfer.tween_callback(charge.queue_free)
		tween.tween_interval(0.09)
	else:
		tween.tween_interval(0.04)
	for index in range(6 if sounding.linked else 3):
		var height := float(index % 3) * 0.25 - 0.25
		var position := Vector3(index * 0.13, height, cos(index * 2.4) * 0.36)
		var spray := _box(splash, Vector3(0.22, 0.052, 0.050), position, glow)
		spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cast_light := _lamp(start, BRINE_LIGHT, 4.1 if sounding.linked else 2.2, 4.3)
	cast_light.reparent(splash)
	tween.tween_property(splash, "position", finish, 0.13 if sounding.linked else 0.16)
	tween.parallel().tween_property(crest, "scale", Vector3.ONE * (1.42 if sounding.linked else 0.93), 0.14)
	tween.tween_property(splash, "scale", Vector3.ONE * 0.52, 0.14)
	tween.parallel().tween_property(cast_light, "light_energy", 0.0, 0.14)
	tween.tween_callback(splash.queue_free)

func _resonance_arc(pulse: Node3D, glow: Material, direction: float) -> MeshInstance3D:
	var ribbon := SurfaceTool.new()
	ribbon.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	ribbon.set_normal(Vector3.BACK)
	for segment in range(17):
		var fraction := float(segment) / 16.0
		var angle := lerpf(-1.25, 1.1, fraction)
		var width := 0.18 * pow(sin(PI * fraction), 0.65)
		for radius in [0.69 - width, 0.69]:
			ribbon.add_vertex(Vector3(direction * cos(angle) * radius, sin(angle) * radius,
				0.20 * cos(angle) + fraction * 0.31))
	return _place(pulse, ribbon.commit(), glow, Vector3.ZERO, Vector3(0.0, -direction * 0.52, -direction * 0.33))

func _ward(actor: Node3D) -> void:
	var ward := Node3D.new()
	effects.add_child(ward)
	var height: float = home[actor].height
	var glow := ShaderMaterial.new()
	glow.shader = WardShader
	glow.set_shader_parameter("tint", Color("#74cdec"))
	glow.set_shader_parameter("rise", 0.0)
	var dome := SphereMesh.new()
	dome.radius = 0.5
	dome.height = 1.0
	dome.radial_segments = 40
	dome.rings = 20
	var shell := _place(ward, dome, glow, Vector3(0, height * 0.46, 0))
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.scale = Vector3(height * 0.74, height * 1.14, height * 0.74)
	ward.position = actor.position
	ward.scale = Vector3.ONE * 0.86
	var follow := func(value: float) -> void:
		glow.set_shader_parameter("rise", value)
		if is_instance_valid(actor):
			ward.position = actor.position
	var tween := ward.create_tween().set_parallel()
	tween.tween_property(ward, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_method(follow, 0.0, 1.35, 0.46)
	tween.tween_method(func(value: float): glow.set_shader_parameter("fade", value), 1.0, 0.0, 0.24).set_delay(0.28)
	tween.chain().tween_callback(ward.queue_free)

# Lights the whole figure for a moment when a blow lands.
func _flash(actor: Node3D, color: Color, strength := 0.75) -> void:
	if reduced_motion:
		return
	if flashes.has(actor) and flashes[actor].is_valid():
		flashes[actor].kill()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_color = Color(color, strength)
	var parts := actor.get_node("Body").find_children("*", "MeshInstance3D", true, false)
	for part in parts:
		(part as MeshInstance3D).material_overlay = glow
	var fade := create_tween()
	flashes[actor] = fade
	fade.tween_property(glow, "albedo_color:a", 0.0, 0.20).set_ease(Tween.EASE_IN)
	fade.tween_callback(func():
		for part in parts:
			if is_instance_valid(part):
				(part as MeshInstance3D).material_overlay = null)

# A short burst of glowing particles.
func _sparks(at: Vector3, color: Color, count: int, speed: float, lift := 1.0, life := 0.55) -> void:
	if reduced_motion:
		return
	var burst := CPUParticles3D.new()
	burst.position = at
	burst.one_shot = true
	burst.explosiveness = 0.96
	burst.amount = count
	burst.lifetime = life
	burst.direction = Vector3(0, lift, 0.35)
	burst.spread = 85.0
	burst.gravity = Vector3(0, -5.2 if lift < 2.0 else 0.7, 0)
	burst.initial_velocity_min = speed * 0.35
	burst.initial_velocity_max = speed
	burst.damping_min = 1.0
	burst.damping_max = 2.5
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	burst.scale_amount_curve = shrink
	burst.scale_amount_min = 0.5
	burst.scale_amount_max = 1.3
	var mote := SphereMesh.new()
	mote.radius = 0.028
	mote.height = 0.056
	mote.radial_segments = 6
	mote.rings = 3
	var glow := _material(color.lightened(0.25), 0.0, 3.2)
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote.material = glow
	burst.mesh = mote
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effects.add_child(burst)
	burst.emitting = true
	burst.finished.connect(burst.queue_free)

func _impact(actor: Node3D, result: Dictionary) -> void:
	if reduced_motion:
		return
	var effect := Node3D.new()
	effects.add_child(effect)
	effect.position = actor.position
	var color := Color("#88dafa") if result.damage == 0 and not result.broken else EMBER
	if result.has("sounding"):
		color = BRINE_LIGHT
	if result.has("verdict"):
		color = ATTACK_EVIDENCE_LIGHT
	if result.has("gatefall") and result.damage > 0:
		color = GATEFALL_LIGHT
	if result.has("rivet_scorch"):
		color = RIVET_LIGHT
	if result.has("slag_cast") and result.damage > 0:
		color = SLAG_CAST_LIGHT
	var glazed: bool = result.get("glazed", 0) > 0
	if glazed:
		color = GLAZE_LIGHT
	var shelled: bool = result.get("shelled", 0) > 0
	if shelled:
		color = SHELL_LIGHT
	if result.get("poison", false):
		color = POISON_LIGHT
	elif result.get("scorch", false):
		color = SLAG_LIGHT
	var force := clampf(float(result.damage) / 24.0, 0.0, 1.0)
	_flash(actor, color.lightened(0.3), 0.42 + 0.4 * force if result.damage > 0 else 0.22)
	_sparks(actor.position + Vector3(0, float(home[actor].height) * 0.54, 0.45), color, 12 + int(26 * force), 2.6 + 2.6 * force)
	if not cinematic:
		shake((0.24 + 0.46 * force) if result.damage > 0 else 0.14)
	var material := _material(color, 0.0, 1.2)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a = 0.85
	var wave := _ring(effect, 0.9, 0.018, Vector3.UP * 0.06, material)
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.scale = Vector3.ONE * 0.38
	var tween := effect.create_tween().set_parallel()
	tween.tween_property(wave, "scale", Vector3.ONE * (2.05 if result.broken else 1.43), 0.29)
	tween.tween_property(material, "emission_energy_multiplier", 0.05, 0.28)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.30)
	var origin := Vector3.UP * (float(home[actor].height) * 0.54)
	for i in range(11 if result.broken else 7):
		var angle := i * 2.39996
		var spark := _box(effect, Vector3(0.068, 0.18, 0.065), origin, material, Vector3(0, 0, angle))
		var kick := Vector3(cos(angle) * 0.78, 0.13 + i * 0.052, sin(angle) * 0.78)
		tween.tween_property(spark, "position", origin + kick, 0.29)
		tween.tween_property(spark, "scale", Vector3.ZERO, 0.30)
	var caption := "%d" % result.damage if result.damage > 0 else "%d BLOCK" % result.absorbed
	if glazed:
		caption = "−1 GLAZE" if result.damage == 0 else "%d HP  ·  −1 GLAZE" % result.damage
	if result.get("poison", false):
		caption += " POISON"
	elif result.get("scorch", false):
		caption += " SCORCH"
	if shelled:
		caption += "  ·  SHELL −%d" % result.shelled
	if result.has("rivet_scorch"):
		caption = "%d HP  ·  +%d SCORCH" % [result.damage, result.rivet_scorch]
	if result.get("stripped", false):
		caption = "−%d BLOCK" % result.absorbed
	if result.broken:
		caption = "GUARD BROKEN\n" + caption
	_float_caption(effect, tween, caption, color, origin + Vector3(0, 0.45, 0.66))
	tween.chain().tween_callback(effect.queue_free)
	impact_light.position = actor.position + origin
	impact_light.light_color = color
	impact_light.light_energy = 4.2 if result.broken else 2.4

func _show_healing(amount: int) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	effect.position = hero.position
	var green := Color("#91eab4")
	var glow := _material(green, 0.0, 1.1)
	var tween := effect.create_tween().set_parallel()
	for height in [0.08, 0.45]:
		var ring := _ring(effect, 0.66, 0.025, Vector3.UP * height, glow)
		ring.scale = Vector3.ONE * 0.65
		tween.tween_property(ring, "position:y", height + 0.85, 0.53)
		tween.tween_property(ring, "scale", Vector3.ONE * 1.3, 0.50)
	tween.tween_property(glow, "emission_energy_multiplier", 0.0, 0.48)
	_float_caption(effect, tween, "+%d HP" % amount, green, Vector3(0, 1.61, 0.66))
	tween.chain().tween_callback(effect.queue_free)

func _show_temper() -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	effect.position = hero.position
	var glow := _material(GLASS_LIGHT, 0.08, 1.5)
	var tween := effect.create_tween().set_parallel()
	for height in [0.09, 0.32]:
		var ring := _ring(effect, 0.68, 0.033, Vector3.UP * height, glow)
		ring.scale = Vector3.ONE * 0.35
		tween.tween_property(ring, "scale", Vector3.ONE * 1.68, 0.29)
		tween.tween_property(ring, "position:y", height + 0.62, 0.29)
	tween.tween_property(glow, "emission_energy_multiplier", 0.0, 0.34)
	_float_caption(effect, tween, "TEMPER", GLASS_LIGHT, Vector3(0, 1.7, 0.62))
	tween.chain().tween_callback(effect.queue_free)

func _show_follow() -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	effect.position = hero.position
	var silk := _material(SILK_LIGHT, 0.0, 1.9)
	var tween := effect.create_tween().set_parallel()
	for index in range(3):
		var height := 0.19 + index * 0.22
		var thread := _ring(effect, 0.66, 0.022, Vector3.UP * height, silk, (index - 1) * 0.27)
		thread.rotation.z = index * 0.19 - 0.19
		thread.scale = Vector3.ONE * 1.35
		tween.tween_property(thread, "position:y", height + 0.75, 0.35)
		tween.tween_property(thread, "scale", Vector3.ONE * 0.57, 0.35)
	tween.tween_property(silk, "emission_energy_multiplier", 0.0, 0.41)
	_float_caption(effect, tween, "FOLLOW", SILK_LIGHT, Vector3(0, 1.82, 0.66))
	tween.chain().tween_callback(effect.queue_free)

func _show_omen(released: bool) -> void:
	if home[hero].dead:
		return
	var effect := Node3D.new()
	effects.add_child(effect)
	effect.position = hero.position
	var glow := _material(OMEN_LIGHT, 0.05, 1.7)
	var tween := effect.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	for index in range(3):
		var height := 0.18 + index * 0.14
		var ring := _ring(effect, 0.61 + index * 0.09, 0.024, Vector3.UP * height, glow, index * 0.22)
		ring.rotation.z = index * -0.20
		ring.scale = Vector3.ONE * (0.48 if released else 1.20)
		tween.tween_property(ring, "scale", Vector3.ONE * (1.58 if released else 0.53), 0.48)
		tween.tween_property(ring, "position:y", height + 0.92, 0.48)
	tween.tween_property(glow, "emission_energy_multiplier", 0.0, 0.37).set_delay(0.16)
	var caption := "OMEN RELEASED" if released else "OMEN SET"
	_float_caption(effect, tween, caption, OMEN_LIGHT, Vector3(0, 1.81, 0.63))
	tween.chain().tween_callback(effect.queue_free)

func _show_siphon(caster: Node3D, amount: int) -> void:
	_play_pose(caster, "siphon")
	var effect := Node3D.new()
	effects.add_child(effect)
	var origin := hero.position + Vector3.UP * (float(home[hero].height) * 0.56) + Vector3.BACK * 0.32
	var destination := caster.position + Vector3.UP * (float(home[caster].height) * 0.65) + Vector3.BACK * 0.40
	var glow := _material(SIPHON_LIGHT, 0.10, 2.0)
	var ring := _ring(effect, 0.72, 0.036, origin, glow, PI * 0.5)
	var tween := effect.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(ring, "scale", Vector3.ONE * 0.26, 0.36)
	tween.tween_property(ring, "rotation:y", -0.65, 0.36)
	for index in range(amount):
		var mote := _box(effect, Vector3(0.21, 0.21, 0.13), origin, glow, Vector3(0.15, 0.0, PI * 0.25))
		var delay := index * 0.10
		tween.tween_method(func(progress: float):
			mote.position = origin.lerp(destination, progress)
			mote.position.y += sin(progress * PI) * (0.68 - index * 0.52)
			mote.rotation.z = PI * (0.25 + progress)
			mote.scale = Vector3.ONE * lerpf(1.0, 0.30, progress),
			0.0, 1.0, 0.47).set_delay(delay)
	tween.tween_property(glow, "emission_energy_multiplier", 0.06, 0.18).set_delay(0.45)
	_float_caption(effect, tween, "−%d ENERGY" % amount, SIPHON_LIGHT, origin + Vector3.UP * 0.49)
	tween.chain().tween_callback(effect.queue_free)
	impact_light.position = origin
	impact_light.light_color = SIPHON_LIGHT
	impact_light.light_energy = 2.8

func _show_refire(actor: Node3D, layers: int) -> void:
	_set_glaze(layers)
	if home[actor].dead:
		return
	_play_pose(actor, "defend")
	var effect := Node3D.new()
	effects.add_child(effect)
	var glow := _material(GLAZE_LIGHT, 0.12, 1.45)
	var tween := effect.create_tween().set_parallel()
	for index in range(layers):
		var origin := actor.position + Vector3(0, 0.34 + index * 0.17, 0.22)
		var ring := _ring(effect, 0.89 - index * 0.14, 0.027, origin, glow, -0.22 + index * 0.20)
		tween.tween_property(ring, "position:y", origin.y + 1.05, 0.44).set_delay(index * 0.035)
		tween.tween_property(ring, "scale", Vector3.ONE * 0.28, 0.46)
	_float_caption(effect, tween, "REFIRE  ·  %d GLAZE" % layers, GLAZE_LIGHT, actor.position + Vector3(0, 2.68, 0.66))
	tween.chain().tween_callback(effect.queue_free)
	impact_light.position = actor.position + Vector3.UP * 1.6
	impact_light.light_color = GLAZE_LIGHT
	impact_light.light_energy = 2.9

func _show_spill(actor: Node3D, amount: int) -> void:
	if home[actor].dead:
		return
	_play_pose(actor, "spill")
	var lip := actor.get_node("Body/LeftArm/SpillLip") as Node3D
	_schedule_visual(0.18, presentation_revision, _emit_spill.bind(lip, amount))

func _emit_spill(lip: Node3D, amount: int) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var origin := lip.global_position
	var landing := hero.position + Vector3(0.72, 0.12, 0.33)
	var glow := _material(SLAG_LIGHT, 0.32, 1.7)
	var tween := effect.create_tween().set_parallel()
	for index in range(5 + amount * 2):
		var at := origin + Vector3(0.0, cos(index * 1.35) * 0.12, sin(index * 2.4) * 0.20)
		var target := landing + Vector3(cos(index * 2.4) * 0.54, 0.0, sin(index * 2.4) * 0.42)
		var nugget := _box(effect, Vector3(0.15, 0.12, 0.12), at, glow, Vector3(0.52, index * 0.30, 0.83))
		nugget.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var flight := create_tween().bind_node(effect)
		flight.tween_interval(index * 0.018)
		flight.tween_property(nugget, "position", at.lerp(target, 0.46) + Vector3.UP * 0.74, 0.17)
		flight.tween_property(nugget, "position", target, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		flight.tween_property(nugget, "scale", Vector3.ZERO, 0.18)
	var flash := _ring(effect, 0.31, 0.026, landing, glow)
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.scale = Vector3.ZERO
	tween.tween_property(flash, "scale", Vector3.ONE * 1.82, 0.28).set_delay(0.46)
	tween.tween_property(glow, "emission_energy_multiplier", 0.02, 0.21).set_delay(0.54)
	_float_caption(effect, tween, "+%d DROSS" % amount, SLAG_LIGHT, landing + Vector3(0.0, 1.09, 0.71))
	tween.chain().tween_callback(effect.queue_free)
	impact_light.position = origin
	impact_light.light_color = SLAG_LIGHT
	impact_light.light_energy = 3.7

func _show_pressure_buildup(actor: Node3D, charges: int, limit: int) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var origin := actor.position + Vector3(0, 1.60, 0.76)
	var glow := _material(FLOOD_LIGHT, 0.0, 1.6)
	var tween := effect.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	for index in range(charges):
		var ring := _ring(effect, 0.80 - index * 0.14, 0.024, origin + Vector3.BACK * index * 0.055, glow, PI * 0.5)
		tween.tween_property(ring, "scale", Vector3.ONE * 0.20, 0.48).set_delay(index * 0.035)
	_float_caption(effect, tween, "PRESSURE  %d/%d" % [charges, limit], FLOOD_LIGHT, origin + Vector3.UP * 1.14)
	tween.chain().tween_callback(effect.queue_free)

func _show_flood_wave(source: Node3D, charges: int) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var origin := source.position + Vector3(-0.62, 0.34, 0.40)
	var target := hero.position + Vector3(0.15, 0.44, 0.48)
	var water := _material(FLOOD_LIGHT, 0.0, 1.8)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var tween := effect.create_tween().set_parallel()
	for index in range(2 + charges):
		var wave := _ring(effect, 0.38 + 0.09 * charges, 0.034, origin, water, 0.16 + index * 0.08)
		tween.tween_property(wave, "position", target, 0.22 + index * 0.038).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(wave, "scale", Vector3(1.90, 1.18, 1.14), 0.27 + index * 0.04)
	var foam := Color(FLOOD_LIGHT, 0.0)
	tween.tween_property(water, "albedo_color", foam, 0.26).set_delay(0.15)
	tween.chain().tween_callback(effect.queue_free)
	impact_light.position = origin
	impact_light.light_color = FLOOD_LIGHT
	impact_light.light_energy = 2.5 + charges * 0.32

func _show_gatefall(source: Node3D, target: Node3D, seals: int) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var origin := source.position + Vector3(-0.58, 0.65, 0.37)
	var finish := target.position + Vector3(0.16, 0.82, 0.28)
	effect.position = origin
	var stroke := Node3D.new()
	effect.add_child(stroke)
	var brass := _material(GATEFALL_LIGHT, 0.16, 1.75)
	var pressure := _material(SEAL_LIGHT, 0.12, 1.38)
	var width := 0.62 + 0.22 * seals
	for index in range(4):
		var fraction := float(index) / 3.0
		var bar := _box(stroke, Vector3(0.055, 0.81, 0.065),
			Vector3(0.045, 0.06, (fraction - 0.5) * width), brass, Vector3(0, 0, -0.26))
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for beam in [-1, 1]:
		var bar := _box(stroke, Vector3(0.060, 0.065, width + 0.22),
			Vector3(beam * 0.072, beam * 0.225, 0), brass)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index in range(seals):
		var plane := _box(stroke, Vector3(0.48, 0.03, width * 0.77),
			Vector3(index * 0.23, -0.38, 0), pressure)
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := _lamp(origin, GATEFALL_LIGHT, 2.1 + 0.84 * seals, 3.8)
	light.reparent(stroke)
	var travel := stroke.create_tween()
	travel.tween_interval(0.06)
	travel.tween_property(stroke, "position", finish - origin, IMPACT_TIME - 0.06) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	travel.tween_property(stroke, "scale", Vector3(1.72, 0.075, 1.72), 0.25)
	travel.parallel().tween_property(light, "light_energy", 0.0, 0.21)
	travel.parallel().tween_property(brass, "emission_energy_multiplier", 0.0, 0.14)
	travel.parallel().tween_property(pressure, "emission_energy_multiplier", 0.0, 0.16)
	travel.tween_callback(stroke.hide)
	var label_motion := effect.create_tween().set_parallel()
	_float_caption(effect, label_motion, "GATEFALL", GATEFALL_LIGHT, Vector3(0.02, 1.51, 0.14))
	label_motion.chain().tween_callback(effect.queue_free)

func _shatter_gate_seals(thresholds: Array) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var glass := _material(SEAL_LIGHT, 0.18, 1.72)
	var tween := effect.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var center := Vector3.ZERO
	for threshold in thresholds:
		var slot: int = Campaign.LOCKWARDEN_SEALS.find(threshold)
		var crystal := lockwarden_crystals[slot]
		var origin := crystal.global_position
		center += origin
		crystal.hide()
		var ring := _ring(effect, 0.22, 0.022, origin, glass, PI * 0.5)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(ring, "scale", Vector3.ONE * 2.58, 0.31)
		for index in range(5):
			var angle := index * TAU / 5.0 + slot * 0.63
			var shard := _box(effect, Vector3(0.052, 0.158, 0.062), origin, glass,
				Vector3(0.42, angle, angle + 0.23))
			shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var scatter := Vector3(cos(angle) * 0.45, sin(angle) * 0.52 + 0.19, 0.31)
			tween.tween_property(shard, "position", origin + scatter, 0.41)
			tween.tween_property(shard, "rotation:z", angle + 2.40, 0.36)
			tween.tween_property(shard, "scale", Vector3.ZERO, 0.20).set_delay(0.22)
	_update_seal_light()
	center /= thresholds.size()
	var message := "SEALS BROKEN" if thresholds.size() > 1 else "SEAL BROKEN"
	_float_caption(effect, tween, message, SEAL_LIGHT, center + Vector3(0, 0.75, 0.11))
	var light := _lamp(center, SEAL_LIGHT, 2.2 + 0.62 * thresholds.size(), 2.7)
	light.reparent(effect)
	tween.tween_property(light, "light_energy", 0.0, 0.23)
	tween.tween_property(glass, "emission_energy_multiplier", 0.06, 0.21).set_delay(0.19)
	tween.chain().tween_callback(effect.queue_free)

func _pour_mantle(layers: int) -> void:
	if not is_instance_valid(slagwright) or home[slagwright].dead:
		return
	var effect := Node3D.new()
	effects.add_child(effect)
	var hot := _material(MANTLE_LIGHT, 0.12, 1.6)
	var tween := effect.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for index in range(mini(layers, mantle_layers.size())):
		var layer := mantle_layers[index]
		layer.show()
		layer.scale = Vector3(1.0, 0.05, 1.0)
		tween.tween_property(layer, "scale", Vector3.ONE, 0.24).set_delay(0.09 * index)
		var halo := _ring(effect, 0.70, 0.03, layer.global_position, hot)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(halo, "scale", Vector3.ONE * 1.35, 0.30).set_delay(0.09 * index)
		tween.tween_property(halo, "scale", Vector3.ZERO, 0.12).set_delay(0.30 + 0.09 * index)
	_float_caption(effect, tween, "MANTLE ×%d" % layers, MANTLE_LIGHT,
		slagwright.position + Vector3(0, 2.75, 0.3))
	tween.chain().tween_callback(effect.queue_free)
	if is_instance_valid(mantle_light):
		mantle_light.light_energy = 0.95 * mini(layers, mantle_layers.size())

func _shed_mantle_layer(remaining: int) -> void:
	if remaining < 0 or remaining >= mantle_layers.size():
		return
	var layer := mantle_layers[remaining]
	var origin := layer.global_position + Vector3(0, 0, 0.42)
	layer.hide()
	if is_instance_valid(mantle_light):
		mantle_light.light_energy = 0.95 * remaining
	var effect := Node3D.new()
	effects.add_child(effect)
	var crust := _material(Color("#8a7b72"), 0.7)
	var hot := _material(MANTLE_LIGHT, 0.1, 1.7)
	var tween := effect.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for index in range(6):
		var angle := index * TAU / 6.0 + remaining * 0.4
		var shard := _box(effect, Vector3(0.16, 0.11, 0.05), origin, crust if index % 2 else hot,
			Vector3(0.3, angle, angle))
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fall := Vector3(cos(angle) * 0.55, -0.45 + sin(angle) * 0.25, 0.25)
		tween.tween_property(shard, "position", origin + fall, 0.38)
		tween.tween_property(shard, "scale", Vector3.ZERO, 0.16).set_delay(0.24)
	# A spark arcs back to the Bellkeeper, matching the Scorch the rules apply.
	var spark := _box(effect, Vector3.ONE * 0.12, origin, hot, Vector3(0.4, 0.4, 0.4))
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish := hero.position + Vector3(0.1, 1.25, 0.3)
	tween.tween_method(func(progress: float):
		spark.position = origin.lerp(finish, progress)
		spark.position.y += sin(progress * PI) * 0.6,
		0.0, 1.0, 0.30)
	tween.tween_property(spark, "scale", Vector3.ZERO, 0.08).set_delay(0.30)
	_float_caption(effect, tween, "+1 SCORCH", MANTLE_LIGHT, finish + Vector3.UP * 0.55)
	tween.chain().tween_callback(effect.queue_free)

func _show_slag_cast(source: Node3D, target: Node3D, layers: int) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var mouth := source.get_node("Body/RightArm/LadleMouth") as Node3D
	var from := mouth.global_position
	var to := target.position + Vector3(0.12, 1.05, 0.28)
	var hot := _material(SLAG_CAST_LIGHT, 0.08, 1.8)
	var tween := effect.create_tween().set_parallel()
	var globs := 3 + layers * 2
	for index in range(globs):
		var size := 0.10 + 0.03 * layers
		var glob := _box(effect, Vector3.ONE * size, from, hot, Vector3(index * 0.5, index * 0.3, 0))
		glob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lift := 0.55 + 0.05 * index
		tween.tween_method(func(progress: float):
			glob.position = from.lerp(to, progress)
			glob.position.y += sin(progress * PI) * lift,
			0.0, 1.0, IMPACT_TIME - 0.03).set_delay(index * 0.018)
		tween.tween_property(glob, "scale", Vector3.ZERO, 0.10).set_delay(IMPACT_TIME + index * 0.018)
	# The Mantle the Cast consumed drains from the body as the ladle swings.
	for index in range(mantle_layers.size()):
		if mantle_layers[index].visible:
			tween.tween_property(mantle_layers[index], "scale", Vector3(1.0, 0.05, 1.0), 0.18)
			tween.tween_callback(mantle_layers[index].hide).set_delay(0.18)
	if is_instance_valid(mantle_light):
		tween.tween_property(mantle_light, "light_energy", 0.0, 0.18)
	var label := "SLAG CAST" if layers == 0 else "SLAG CAST  ·  %d MANTLE" % layers
	_float_caption(effect, tween, label, SLAG_CAST_LIGHT, from + Vector3.UP * 0.7)
	tween.chain().tween_callback(effect.queue_free)
	impact_light.position = from
	impact_light.light_color = SLAG_CAST_LIGHT
	impact_light.light_energy = 2.2 + 0.5 * layers

func _show_vigil(watchman: Node3D, amount: int) -> void:
	if not is_instance_valid(watchman) or home[watchman].dead:
		return
	var effect := Node3D.new()
	effects.add_child(effect)
	var light := _material(VIGIL_LIGHT, 0.0, 2.2)
	var tween := effect.create_tween().set_parallel()
	# The raised lantern flares: rings of light pulse outward from its flame.
	var lantern := watchman.position + Vector3(0.22, 1.66, 0.26)
	for index in range(4):
		var ring := _ring(effect, 0.1, 0.025, lantern, light)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.scale = Vector3.ZERO
		tween.tween_property(ring, "scale", Vector3.ONE * (2.0 + index), 0.4).set_delay(index * 0.1)
		tween.tween_property(ring, "scale", Vector3.ZERO, 0.2).set_delay(0.45 + index * 0.1)
	_float_caption(effect, tween, "+%d Strength" % amount, VIGIL_LIGHT, watchman.position + Vector3(0, 2.8, 0))
	tween.chain().tween_callback(effect.queue_free)

func _show_molten(colossus: Node3D, block: int, strength: int) -> void:
	if not is_instance_valid(colossus) or home[colossus].dead:
		return
	var effect := Node3D.new()
	effects.add_child(effect)
	var heat := _material(MOLTEN_GLOW, 0.0, 2.4)
	var tween := effect.create_tween().set_parallel()
	# Molten light floods out through the cracked courses in rising rings.
	for index in range(5):
		var ring := _ring(effect, 0.3, 0.05, colossus.position + Vector3(0, 0.7 + index * 0.3, 0), heat)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.scale = Vector3.ONE * 0.6
		tween.tween_property(ring, "scale", Vector3.ONE * 2.6, 0.45).set_delay(index * 0.06)
		tween.tween_property(ring, "scale", Vector3.ZERO, 0.2).set_delay(0.5 + index * 0.06)
	_float_caption(effect, tween, "+%d Block  +%d Strength" % [block, strength], MOLTEN_GLOW, colossus.position + Vector3(0, 2.9, 0))
	tween.chain().tween_callback(effect.queue_free)

func _show_moorings(anchorite: Node3D, amount: int) -> void:
	if not is_instance_valid(anchorite) or home[anchorite].dead:
		return
	var effect := Node3D.new()
	effects.add_child(effect)
	var shine := _material(MOORING_GLOW, 0.0, 1.8)
	var tween := effect.create_tween().set_parallel()
	# The chain to the anchor pulls taut: a line of glowing links flares and fades.
	var from := anchorite.position + Vector3(-0.85, 1.4, 0.1)
	var to := anchorite.position + Vector3(-0.30, 1.0, 0.1)
	for index in range(6):
		var link := _ring(effect, 0.07, 0.02, from.lerp(to, index / 5.0), shine)
		link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		link.scale = Vector3.ZERO
		tween.tween_property(link, "scale", Vector3.ONE * 1.4, 0.18).set_delay(index * 0.04)
		tween.tween_property(link, "scale", Vector3.ZERO, 0.25).set_delay(0.45 + index * 0.04)
	_float_caption(effect, tween, "%d held" % amount, MOORING_GLOW, anchorite.position + Vector3(0, 2.6, 0))
	tween.chain().tween_callback(effect.queue_free)

func _show_censer(verger: Node3D, amount: int) -> void:
	if not is_instance_valid(verger) or home[verger].dead:
		return
	var effect := Node3D.new()
	effects.add_child(effect)
	var smoke := _material(CENSER_SMOKE, 0.0, 0.6)
	var tween := effect.create_tween().set_parallel()
	# Smoke rings rise from the censer and settle around the Verger as a ward.
	var from := verger.position + Vector3(-0.3, 0.6, 0.4)
	for index in range(4):
		var ring := _ring(effect, 0.12, 0.03, from, smoke)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(ring, "position", verger.position + Vector3(0, 0.6 + index * 0.4, 0), 0.5).set_delay(index * 0.08)
		tween.tween_property(ring, "scale", Vector3.ONE * 4.0, 0.5).set_delay(index * 0.08)
		tween.tween_property(ring, "scale", Vector3.ZERO, 0.15).set_delay(0.55 + index * 0.08)
	_float_caption(effect, tween, "+%d Block" % amount, CENSER_SMOKE, verger.position + Vector3(0, 2.6, 0))
	tween.chain().tween_callback(effect.queue_free)

func _show_reflux(smelter: Node3D, key: String, amount: int) -> void:
	if not is_instance_valid(smelter) or home[smelter].dead or not is_instance_valid(hero):
		return
	var effect := Node3D.new()
	effects.add_child(effect)
	var shine := _material(REFLUX_LIGHT, 0.0, 1.8)
	var tween := effect.create_tween().set_parallel()
	# Glints leave the mirrored shards and fly back to the Bellkeeper.
	var from := smelter.position + Vector3(0, 1.3, 0.4)
	var to := hero.position + Vector3(0, 1.2, 0.2)
	for index in range(5):
		var glint := _ring(effect, 0.06, 0.02, from, shine)
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(glint, "position", to + Vector3(0, (index - 2) * 0.12, 0), 0.35).set_delay(index * 0.05)
		tween.tween_property(glint, "scale", Vector3.ZERO, 0.1).set_delay(0.35 + index * 0.05)
	_float_caption(effect, tween, "%d %s returned" % [amount, key.capitalize()], REFLUX_LIGHT, hero.position + Vector3(0, 2.3, 0))
	tween.chain().tween_callback(effect.queue_free)

func _show_accrete(hulk: Node3D, amount: int) -> void:
	if not is_instance_valid(hulk) or home[hulk].dead:
		return
	var effect := Node3D.new()
	effects.add_child(effect)
	var crust := _material(ACCRETE_LIGHT, 0.0, 0.9)
	var tween := effect.create_tween().set_parallel()
	# Shell flecks snap inward and set over the struck plate.
	for index in range(7):
		var angle := index * TAU / 7.0
		var end := hulk.position + Vector3(cos(angle) * 0.35, 1.2 + (index % 3) * 0.2, 0.3 + sin(angle) * 0.1)
		var fleck := _ring(effect, 0.05, 0.02, end + Vector3(cos(angle) * 0.6, 0.2, 0.3), crust)
		fleck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(fleck, "position", end, 0.25).set_delay(index * 0.02)
		tween.tween_property(fleck, "scale", Vector3.ZERO, 0.2).set_delay(0.3 + index * 0.02)
	_float_caption(effect, tween, "+%d Block" % amount, ACCRETE_LIGHT, hulk.position + Vector3(0, 2.6, 0))
	tween.chain().tween_callback(effect.queue_free)

func _show_clock_hour(clock: Node3D, hour: int, limit: int) -> void:
	if not is_instance_valid(clock) or home[clock].dead:
		return
	var hands := clock.find_child("Hands", true, false) as Node3D
	if hands != null:
		hands.rotation.z = -TAU * float(hour) / float(limit)
	var pendulum := clock.find_child("Pendulum", true, false) as Node3D
	if pendulum != null and not reduced_motion:
		var swing := pendulum.create_tween()
		swing.tween_property(pendulum, "rotation:z", 0.35 * (1 if hour % 2 == 0 else -1), 0.12)
		swing.tween_property(pendulum, "rotation:z", 0.0, 0.2)

func _show_midnight(clock: Node3D) -> void:
	if not is_instance_valid(clock) or home[clock].dead:
		return
	var effect := Node3D.new()
	effects.add_child(effect)
	var chime := _material(MIDNIGHT_LIGHT, 0.0, 2.0)
	var tween := effect.create_tween().set_parallel()
	# Twelve rings peal out of the lantern bell.
	for index in range(4):
		var ring := _ring(effect, 0.3, 0.04, clock.position + Vector3(0, 3.0, 0), chime)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(ring, "scale", Vector3(5, 5, 5), 0.6).set_delay(index * 0.1)
	_float_caption(effect, tween, "Midnight", MIDNIGHT_LIGHT, clock.position + Vector3(0, 3.6, 0))
	tween.chain().tween_callback(effect.queue_free)

func _show_stoke(bellows: Node3D, amount: int) -> void:
	if not is_instance_valid(bellows) or home[bellows].dead:
		return
	_play_pose(bellows, "defend")
	var effect := Node3D.new()
	effects.add_child(effect)
	var ember := _material(STOKE_LIGHT, 0.0, 2.0)
	var tween := effect.create_tween().set_parallel()
	# Sparks gust out of the coal box and settle back into the bag as it heals.
	for index in range(8):
		var angle := index * TAU / 8.0
		var start := bellows.position + Vector3(0, 1.8, 0)
		var spark := _ring(effect, 0.05, 0.02, start, ember)
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(spark, "position", start + Vector3(cos(angle) * 0.6, 0.5, sin(angle) * 0.4), 0.35).set_delay(index * 0.03)
		tween.tween_property(spark, "scale", Vector3.ZERO, 0.15).set_delay(0.35 + index * 0.03)
	_float_caption(effect, tween, "+%d HP" % amount, STOKE_LIGHT, bellows.position + Vector3(0, 2.5, 0))
	tween.chain().tween_callback(effect.queue_free)

func _stand_up(crewman: Node3D) -> void:
	if actor_motion.has(crewman) and actor_motion[crewman].is_valid():
		actor_motion[crewman].kill()
	var baseline: Dictionary = home[crewman]
	var body := crewman.get_node("Body") as Node3D
	body.position = baseline.body
	body.rotation = baseline.body_rotation
	(body.get_node("LeftArm") as Node3D).rotation = baseline.left
	(body.get_node("RightArm") as Node3D).rotation = baseline.right
	var head := body.get_node_or_null("Head") as Node3D
	if head != null:
		head.rotation = baseline.head
	crewman.position = baseline.position
	baseline.dead = false
	_wake_aura(crewman)

func _show_muster(caller: Node3D, crewman: Node3D) -> void:
	if not is_instance_valid(crewman) or home[caller].dead:
		return
	if actor_motion.has(crewman) and actor_motion[crewman].is_valid():
		actor_motion[crewman].kill()
	var baseline: Dictionary = home[crewman]
	var body := crewman.get_node("Body") as Node3D
	body.position = baseline.body
	body.rotation = baseline.body_rotation
	(body.get_node("LeftArm") as Node3D).rotation = baseline.left
	(body.get_node("RightArm") as Node3D).rotation = baseline.right
	var head := body.get_node_or_null("Head") as Node3D
	if head != null:
		head.rotation = baseline.head
	baseline.dead = false
	_wake_aura(crewman)
	_play_pose(caller, "defend")
	if reduced_motion:
		crewman.position = baseline.position
		return
	# The crewman climbs back out of the floodwater in a column of sea light.
	crewman.position = baseline.position - Vector3.UP * 1.3
	var rise := create_tween()
	actor_motion[crewman] = rise
	rise.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rise.tween_property(crewman, "position", baseline.position, 0.75)
	var effect := Node3D.new()
	effects.add_child(effect)
	var sea := _material(MUSTER_LIGHT, 0.0, 1.5)
	var tween := effect.create_tween().set_parallel()
	for index in range(3):
		var ring := _ring(effect, 0.55, 0.03, baseline.position + Vector3(0, 0.05, 0), sea)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(ring, "position", baseline.position + Vector3(0, 1.8, 0), 0.7).set_delay(index * 0.12)
		tween.tween_property(ring, "scale", Vector3(0.3, 0.3, 0.3), 0.7).set_delay(index * 0.12)
	_float_caption(effect, tween, "Raised", MUSTER_LIGHT, baseline.position + Vector3(0, 2.5, 0))
	tween.chain().tween_callback(effect.queue_free)

func _show_grief(mourner: Node3D, amount: int) -> void:
	if not is_instance_valid(mourner) or home[mourner].dead:
		return
	var effect := Node3D.new()
	effects.add_child(effect)
	var sorrow := _material(GRIEF_LIGHT, 0.0, 1.6)
	var tween := effect.create_tween().set_parallel()
	# Pale motes rise around the grieving Mourner as its Strength grows.
	for index in range(6):
		var angle := index * TAU / 6.0
		var start := mourner.position + Vector3(cos(angle) * 0.45, 0.3, sin(angle) * 0.35)
		var mote := _ring(effect, 0.05, 0.02, start, sorrow)
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(mote, "position", start + Vector3(0, 1.7, 0), 0.5).set_delay(index * 0.04)
		tween.tween_property(mote, "scale", Vector3.ZERO, 0.12).set_delay(0.46 + index * 0.04)
	_float_caption(effect, tween, "+%d Strength" % amount, GRIEF_LIGHT, mourner.position + Vector3(0, 2.4, 0))
	tween.chain().tween_callback(effect.queue_free)

func _show_lull(source: Node3D, amount: int) -> void:
	if home[source].dead:
		return
	_play_pose(source, "attack")
	var effect := Node3D.new()
	effects.add_child(effect)
	var haze := _material(LULL_LIGHT, 0.0, 1.2)
	var from := source.position + Vector3(0, 2.0, 0)
	var to := hero.position + Vector3(0, 1.6, 0)
	var tween := effect.create_tween().set_parallel()
	# Slow rings of lantern haze drift onto the Bellkeeper's head.
	for index in range(4):
		var ring := _ring(effect, 0.16 + index * 0.03, 0.02, from, haze)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var delay := index * 0.08
		tween.tween_property(ring, "position", from.lerp(to, 0.5) + Vector3.UP * 0.4, 0.22).set_delay(delay)
		tween.tween_property(ring, "position", to, 0.22).set_delay(delay + 0.22)
		tween.tween_property(ring, "scale", Vector3(2.2, 1.0, 2.2), 0.22).set_delay(delay + 0.22)
		tween.tween_property(ring, "scale", Vector3.ZERO, 0.10).set_delay(delay + 0.44)
	_float_caption(effect, tween, "-%d %s next turn" % [amount, "card" if amount == 1 else "cards"], LULL_LIGHT, to + Vector3.UP * 0.6)
	tween.chain().tween_callback(effect.queue_free)

func _show_pack_howl(leader: Node3D, pack: int) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var molten := _material(PACK_LIGHT, 0.0, 2.0)
	var tween := effect.create_tween().set_parallel()
	# Each other living Hound flares, and the flare runs to the biting Hound.
	for actor in opponents:
		if actor == leader or not is_instance_valid(actor) or home[actor].dead or home[actor].defeated:
			continue
		var start := actor.position + Vector3(0, 0.25, 0)
		var ring := _ring(effect, 0.34, 0.03, start, molten)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(ring, "scale", Vector3(1.6, 1.0, 1.6), 0.22)
		var spark := _ring(effect, 0.08, 0.03, start + Vector3(0, 0.6, 0), molten)
		tween.tween_property(spark, "position", leader.position + Vector3(0, 1.0, 0), 0.26).set_delay(0.06)
		tween.tween_property(spark, "scale", Vector3.ZERO, 0.08).set_delay(0.32)
		tween.tween_property(ring, "scale", Vector3.ZERO, 0.12).set_delay(0.28)
	_float_caption(effect, tween, "Pack +%d" % (pack * 2), PACK_LIGHT, leader.position + Vector3(0, 1.9, 0))
	tween.chain().tween_callback(effect.queue_free)

func _show_pilfer(thief: Node3D, amount: int) -> void:
	if home[thief].dead:
		return
	_play_pose(thief, "attack")
	var effect := Node3D.new()
	effects.add_child(effect)
	var grab := thief.find_child("Grab", true, false) as Node3D
	var from := hero.position + Vector3(0.10, 1.0, 0.30)
	var to := grab.global_position
	var blue := _material(PILFER_LIGHT, 0.08, 1.6)
	var tween := effect.create_tween().set_parallel()
	# Shards of the Bellkeeper's ward are hooked away into the thief's sack.
	for index in range(5):
		var shard := _ring(effect, 0.09, 0.025, from + Vector3(0.0, index * 0.06, 0.0), blue)
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var delay := index * 0.05
		var arc := from.lerp(to, 0.5) + Vector3.UP * 0.6
		tween.tween_property(shard, "position", arc, 0.18).set_delay(delay)
		tween.tween_property(shard, "position", to, 0.18).set_delay(delay + 0.18)
		tween.tween_property(shard, "scale", Vector3.ZERO, 0.08).set_delay(delay + 0.36)
	_float_caption(effect, tween, "-%d Block" % amount, PILFER_LIGHT, from + Vector3.UP * 0.8)
	tween.chain().tween_callback(effect.queue_free)

func _show_detonation(bomb: Node3D) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var center := bomb.position + Vector3(0, 0.8, 0)
	var fire := _material(FUSE_LIGHT, 0.0, 3.0)
	var smoke := _material(Color("#4a4038"), 0.0)
	var tween := effect.create_tween().set_parallel()
	# A fireball swells from the bomb and a shock ring rolls out across the floor.
	for index in range(3):
		var ring := _ring(effect, 0.40, 0.08, center, fire if index < 2 else smoke)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.rotation.x = PI * 0.5 * index
		tween.tween_property(ring, "scale", Vector3.ONE * (2.4 + index * 0.6), 0.42).set_delay(index * 0.05)
		tween.tween_property(ring, "scale", Vector3.ZERO, 0.20).set_delay(0.50 + index * 0.05)
	var shock := _ring(effect, 0.5, 0.05, bomb.position + Vector3.UP * 0.05, fire)
	tween.tween_property(shock, "scale", Vector3.ONE * 4.5, 0.55)
	tween.tween_property(shock, "scale", Vector3.ZERO, 0.15).set_delay(0.55)
	_float_caption(effect, tween, "BOOM", FUSE_LIGHT, center + Vector3.UP * 1.1)
	tween.chain().tween_callback(effect.queue_free)
	impact_light.position = center
	impact_light.light_color = FUSE_LIGHT
	impact_light.light_energy = 6.0
	shake(0.7)

func _show_leech_heal(actor_name: String, amount: int) -> void:
	var leech := _actor_named(actor_name)
	if leech == null or home[leech].dead:
		return
	var effect := Node3D.new()
	effects.add_child(effect)
	var mouth := leech.find_child("Mouth", true, false) as Node3D
	var to := mouth.global_position
	var from := hero.position + Vector3(0.12, 1.1, 0.24)
	var red := _material(LEECH_LIGHT, 0.0, 1.8)
	var tween := effect.create_tween().set_parallel()
	# Drops of drawn blood stream from the Bellkeeper into the Leech's mouth.
	for index in range(6):
		var drop := _ring(effect, 0.06, 0.03, from, red)
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var delay := index * 0.05
		var arc := from.lerp(to, 0.5) + Vector3.UP * 0.5
		tween.tween_property(drop, "position", arc, 0.18).set_delay(delay)
		tween.tween_property(drop, "position", to, 0.18).set_delay(delay + 0.18)
		tween.tween_property(drop, "scale", Vector3.ZERO, 0.08).set_delay(delay + 0.36)
	_float_caption(effect, tween, "+%d HP" % amount, LEECH_LIGHT, to + Vector3.UP * 0.6)
	tween.chain().tween_callback(effect.queue_free)

func _show_requiem(source: Node3D, target: Node3D) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var mouth := source.get_node("Body/RightArm/BellMouth") as Node3D
	var from := mouth.global_position
	var to := target.position + Vector3(0.12, 1.15, 0.24)
	var axis := (to - from).normalized()
	var gold := _material(REQUIEM_LIGHT, 0.0, 2.2)
	var tween := effect.create_tween().set_parallel()
	# Three heavy peals roll out of the bound bell toward the target.
	for index in range(3):
		var ring := _ring(effect, 0.30, 0.035, from, gold)
		ring.quaternion = Quaternion(Vector3.UP, axis)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var delay := index * 0.05
		tween.tween_property(ring, "position", to, IMPACT_TIME - delay).set_delay(delay)
		tween.tween_property(ring, "scale", Vector3.ONE * (2.0 + index * 0.6), IMPACT_TIME - delay).set_delay(delay)
		tween.tween_property(ring, "scale", Vector3.ZERO, 0.12).set_delay(IMPACT_TIME + 0.02)
	tween.chain().tween_callback(effect.queue_free)
	impact_light.position = from
	impact_light.light_color = REQUIEM_LIGHT
	impact_light.light_energy = 3.2
	if not reduced_motion:
		shake(0.35)

func _show_requiem_silenced(actor_name: String) -> void:
	var abbess := _actor_named(actor_name)
	if abbess == null or home[abbess].dead:
		return
	_play_pose(abbess, "hit")
	var effect := Node3D.new()
	effects.add_child(effect)
	var mouth := abbess.get_node("Body/RightArm/BellMouth") as Node3D
	var linen := _material(Color("#e8dfcc"), 0.0, 0.6)
	var tween := effect.create_tween().set_parallel()
	# Linen bands tighten around the bell: the Requiem is choked off.
	for index in range(3):
		var band := _ring(effect, 0.70 - index * 0.08, 0.025, mouth.global_position + Vector3.UP * (0.1 + index * 0.12), linen)
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(band, "scale", Vector3.ONE * 0.45, 0.32).set_delay(index * 0.06)
		tween.tween_property(band, "scale", Vector3.ZERO, 0.16).set_delay(0.5 + index * 0.06)
	_float_caption(effect, tween, "Silenced", REQUIEM_LIGHT, mouth.global_position + Vector3.UP * 1.7)
	tween.chain().tween_callback(effect.queue_free)

func _show_echo(source: Node3D, target: Node3D, copied: bool) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var core := source.get_node("Body/Resonator/Core") as Node3D
	var from := core.global_position
	var to := target.position + Vector3(0.12, 1.2, 0.24)
	var axis := (to - from).normalized()
	var lilac := _material(ECHO_LIGHT, 0.0, 1.9)
	var tween := effect.create_tween().set_parallel()
	# Concentric rings leave the resonator in quick succession, like a repeated peal.
	var count := 3 if copied else 1
	for index in range(count):
		var ring := _ring(effect, 0.16, 0.02, from, lilac)
		ring.quaternion = Quaternion(Vector3.UP, axis)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.scale = Vector3.ONE * 0.4
		var delay := index * 0.045
		tween.tween_property(ring, "position", to, IMPACT_TIME - delay).set_delay(delay)
		tween.tween_property(ring, "scale", Vector3.ONE * (1.6 + index * 0.4), IMPACT_TIME - delay).set_delay(delay)
		tween.tween_property(ring, "scale", Vector3.ZERO, 0.10).set_delay(IMPACT_TIME + 0.02)
	if copied and is_instance_valid(echo_toller) and not home[echo_toller].dead:
		# A faint thread from the Toller shows whose toll is being repeated.
		var origin := echo_toller.position + Vector3(0.0, 1.5, 0.45)
		var thread := _ring(effect, 0.22, 0.015, origin, lilac)
		thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		thread.quaternion = Quaternion(Vector3.UP, (from - origin).normalized())
		tween.tween_property(thread, "position", from, IMPACT_TIME * 0.6)
		tween.tween_property(thread, "scale", Vector3.ZERO, 0.08).set_delay(IMPACT_TIME * 0.6)
	tween.chain().tween_callback(effect.queue_free)
	impact_light.position = from
	impact_light.light_color = ECHO_LIGHT
	impact_light.light_energy = 2.4 if copied else 1.2

func _show_hot_rivet(source: Node3D, target: Node3D) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var face := source.get_node("Body/RightArm/RivetFace") as Node3D
	var from := face.global_position
	var to := target.position + Vector3(0.16, 1.15, 0.26)
	var axis := (to - from).normalized()
	var gold := _material(Color("#ffdc91"), 0.08, 1.72)
	var copper := _material(RIVET_LIGHT, 0.10, 1.18)
	var pin := _column(effect, 0.090, 0.045, 0.38, from, gold, 6)
	pin.quaternion = Quaternion(Vector3.UP, axis)
	pin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var trail := _ring(effect, 0.29, 0.031, from, copper, 0.0)
	trail.quaternion = Quaternion(Vector3.UP, axis)
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tween := effect.create_tween().set_parallel()
	tween.tween_property(pin, "position", to, IMPACT_TIME - 0.05).set_delay(0.05)
	tween.tween_property(trail, "position", to, IMPACT_TIME - 0.02).set_delay(0.02)
	tween.tween_property(trail, "scale", Vector3.ONE * 1.7, 0.20)
	tween.tween_property(pin, "scale", Vector3.ZERO, 0.07).set_delay(IMPACT_TIME)
	tween.tween_property(trail, "scale", Vector3.ZERO, 0.12).set_delay(IMPACT_TIME)
	for index in range(4):
		var fragment := _box(effect, Vector3(0.14, 0.06, 0.07), from, copper,
			Vector3(0.0, 0.0, index * 0.51))
		fragment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var offset := Vector3(0.06, index * 0.12 - 0.30, index * 0.06)
		tween.tween_property(fragment, "position", to + offset, 0.18).set_delay(0.015 * index)
		tween.tween_property(fragment, "scale", Vector3.ZERO, 0.10).set_delay(0.16)
	tween.chain().tween_callback(effect.queue_free)
	impact_light.position = from
	impact_light.light_color = RIVET_LIGHT
	impact_light.light_energy = 2.8

func _show_draft_guard(draft: Dictionary, revision: int) -> void:
	var caster := _actor_named(draft.actor)
	if caster == null or home[caster].dead:
		return
	_play_pose(caster, "draft_cast")
	var intake := draft_intake.global_position
	var origin := hero.position + Vector3.UP * 1.2 + Vector3.BACK * 0.36
	var air := _material(DRAFT_LIGHT, 0.03, 1.35)
	var coal := _material(RIVET_LIGHT, 0.00, 1.7)
	var effect := Node3D.new()
	effects.add_child(effect)
	var tween := effect.create_tween().set_parallel()
	var turn := Quaternion(Vector3.UP, (intake - origin).normalized())
	for index in range(3):
		var rim := _ring(effect, 0.29 + index * 0.08, 0.024, origin, air)
		rim.quaternion = turn
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(rim, "position", intake, 0.27).set_delay(index * 0.038)
		tween.tween_property(rim, "scale", Vector3.ONE * 0.05, 0.29).set_delay(index * 0.038)
	for index in range(int(draft.spent)):
		var mote := _box(effect, Vector3.ONE * 0.13, origin, coal, Vector3(0.24, 0.10, PI * 0.25))
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_method(func(progress: float):
			mote.position = origin.lerp(intake, progress)
			mote.position.y += sin(progress * PI) * (0.54 - index * 0.36),
			0.0, 1.0, 0.28).set_delay(index * 0.07)
		tween.tween_property(mote, "scale", Vector3.ZERO, 0.11).set_delay(0.27 + index * 0.07)
	_float_caption(effect, tween, "−%d SCORCH" % draft.spent, RIVET_LIGHT, origin + Vector3.UP * 0.60)
	_schedule_visual(0.32, revision, _release_casting_draft.bind(draft, revision))
	tween.chain().tween_callback(effect.queue_free)

func _release_casting_draft(draft: Dictionary, revision: int) -> void:
	var origin := draft_intake.global_position
	var effect := Node3D.new()
	effects.add_child(effect)
	var material := _material(DRAFT_LIGHT, 0.05, 1.48)
	var tween := effect.create_tween().set_parallel()
	var halo := _ring(effect, 0.34, 0.033, origin, material, PI * 0.5)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tween.tween_property(halo, "scale", Vector3.ONE * 1.55, 0.22)
	for name in draft.recipients:
		var ally := _actor_named(name)
		if ally == null or home[ally].dead:
			continue
		var finish := ally.position + Vector3(0.0, 1.37, 0.56)
		for shard in range(3):
			var vent := _box(effect, Vector3(0.094, 0.24, 0.062), origin, material,
				Vector3(0.17, 0.0, float(shard - 1) * 0.66))
			vent.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tween.tween_method(func(progress: float):
				vent.position = origin.lerp(finish, progress)
				vent.position.y += sin(progress * PI) * (0.24 + shard * 0.09),
				0.0, 1.0, 0.20)
			tween.tween_property(vent, "scale", Vector3.ZERO, 0.09).set_delay(0.20)
		_schedule_visual(0.22, revision, _ward_link_arrival.bind(ally, draft.amount, DRAFT_LIGHT))
	tween.tween_property(material, "emission_energy_multiplier", 0.05, 0.16).set_delay(0.11)
	tween.chain().tween_callback(effect.queue_free)
	draft_light.light_energy = 2.65

func _show_undertow(source: Node3D, target: Node3D, strike: Dictionary) -> void:
	var effect := Node3D.new()
	effects.add_child(effect)
	var origin := source.position + Vector3(0.0, 0.43, 0.46)
	var destination := target.position + Vector3(0.0, 0.52, 0.48)
	var tide := _material(TIDEGLASS_LIGHT, 0.13, 1.65)
	var crest := _material(FEN_LANTERN_LIGHT, 0.12, 1.25)
	var tween := effect.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	for index in range(3):
		var wave := _ring(effect, 0.31 + index * 0.11, 0.031, origin, tide,
			0.12 + index * 0.13)
		wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wave.scale = Vector3(0.62, 0.75, 0.72)
		tween.tween_property(wave, "position", destination, IMPACT_TIME + index * 0.065)
		tween.tween_property(wave, "scale", Vector3(1.64, 0.72, 1.13), 0.36 + index * 0.05)
	for index in range(mini(5, strike.bonus)):
		var point := origin + Vector3((index - 2) * 0.14, 0.48, -0.04)
		var bead := _box(effect, Vector3(0.10, 0.10, 0.10), point, crest)
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(bead, "position", destination + Vector3((index - 2) * 0.12, 0.16, 0.04),
			IMPACT_TIME + index * 0.04)
	var caption := "UNDERTOW  +%d" % strike.bonus if strike.bonus > 0 else "UNDERTOW"
	_float_caption(effect, tween, caption, FEN_LANTERN_LIGHT if strike.bonus > 0 else TIDEGLASS_LIGHT,
		origin + Vector3(0, 0.76, 0.12))
	tween.tween_property(tide, "emission_energy_multiplier", 0.0, 0.18).set_delay(0.30)
	tween.chain().tween_callback(effect.queue_free)
	impact_light.position = origin
	impact_light.light_color = TIDEGLASS_LIGHT
	impact_light.light_energy = 2.1 + strike.bonus * 0.22

func _show_ward_link(caster: Node3D, recipient: Node3D, amount: int, revision: int) -> void:
	if home[caster].dead or home[recipient].dead:
		return
	_play_pose(caster, "ward_cast")
	var effect := Node3D.new()
	effects.add_child(effect)
	var start := caster.position + Vector3(0, 1.39, 0.22)
	var finish := recipient.position + Vector3(0, 1.12, 0.48)
	var tint: Color = FEN_LANTERN_LIGHT if caster == patrol_lantern else THREAD_LIGHT
	var filament := _material(tint, 0.0, 1.50)
	filament.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var tween := effect.create_tween().set_parallel()
	for line in range(3):
		var previous := start
		for part in range(1, 7):
			var t := float(part) / 6.0
			var point := start.lerp(finish, t) + Vector3(0, sin(PI * t) * (0.15 + line * 0.13), 0)
			var thread := _column(effect, 0.018, 0.013, previous.distance_to(point),
				point.lerp(previous, 0.5), filament, 6)
			thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			thread.quaternion = Quaternion(Vector3.UP, (point - previous).normalized())
			previous = point
	for index in range(3):
		var mote := _box(effect, Vector3.ONE * 0.096, start, _material(THREAD_LIGHT, 0.0, 1.8),
			Vector3(0.3, 0.2, PI * 0.25))
		tween.tween_method(func(t: float):
			mote.position = start.lerp(finish, t) + Vector3.UP * sin(t * PI) * (0.15 + index * 0.13),
			0.0, 1.0, 0.26 + index * 0.025)
	var clear := Color(THREAD_LIGHT, 0.0)
	tween.tween_property(filament, "albedo_color", clear, 0.25).set_delay(0.22)
	_schedule_visual(0.31, revision, _ward_link_arrival.bind(recipient, amount, tint))
	tween.chain().tween_callback(effect.queue_free)

func _ward_link_arrival(recipient: Node3D, amount: int, tint: Color) -> void:
	if home[recipient].dead:
		return
	_play_pose(recipient, "defend")
	var effect := Node3D.new()
	effects.add_child(effect)
	var tween := effect.create_tween().set_parallel()
	_float_caption(effect, tween, "+%d BLOCK" % amount, tint, recipient.position + Vector3(0, 2.14, 0.6))
	impact_light.position = recipient.position + Vector3.UP * 1.0
	impact_light.light_color = tint
	impact_light.light_energy = 2.4
	tween.chain().tween_callback(effect.queue_free)

# Captions all rise at one steady speed, so a new one that starts clear stays clear.
func _separate_caption(caption: Label3D) -> void:
	var showing: Array = []
	for other in live_captions:
		if is_instance_valid(other) and other.is_inside_tree() and other.modulate.a > 0.2:
			showing.append(other)
	live_captions = showing
	if not caption.is_inside_tree():
		return
	var start := caption.global_position
	for slot in range(CAPTION_SLOTS):
		var spot := start + Vector3.UP * CAPTION_SPACING * slot
		var clear := true
		for other in live_captions:
			var gap: Vector3 = other.global_position - spot
			if absf(gap.y) < CAPTION_SPACING * 0.95 and Vector2(gap.x, gap.z).length() < 1.0:
				clear = false
				break
		if clear:
			caption.global_position = spot
			break
	live_captions.append(caption)

func _float_caption(effect: Node3D, tween: Tween, value: String, color: Color, position: Vector3) -> void:
	var caption := Label3D.new()
	caption.text = value
	caption.font_size = 58
	caption.outline_size = 11
	caption.pixel_size = 0.005
	caption.modulate = color.lightened(0.27)
	caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	caption.no_depth_test = true
	caption.position = position
	effect.add_child(caption)
	_separate_caption(caption)
	tween.tween_property(caption, "position", caption.position + Vector3.UP * 0.55, 0.58).set_trans(Tween.TRANS_LINEAR)
	tween.tween_property(caption, "modulate:a", 0.0, 0.51).set_delay(0.11)
	tween.tween_property(caption, "outline_modulate:a", 0.0, 0.51).set_delay(0.11)

func _glance(step: float) -> float:
	return fposmod(sin(step * 12.9898) * 43758.5453, 1.0) * 2.0 - 1.0

func _process(delta: float) -> void:
	if not is_instance_valid(impact_light):
		return
	impact_light.light_energy = move_toward(impact_light.light_energy, 0.0, delta * 19.0)
	elapsed += delta
	_update_cinematic_camera(delta)
	if not reduced_motion:
		for surface in molten.values():
			surface.set_shader_parameter("clock", elapsed)
	for index in range(torch_lights.size()):
		torch_lights[index].light_energy = 1.8 if reduced_motion else 1.8 + sin(elapsed * 8.0 + index) * 0.2
	for index in range(flames.size()):
		var flicker := 0.0 if reduced_motion else sin(elapsed * 8.7 + index * 2.1) * 0.13
		flames[index].scale.y = 1.0 + flicker
		(flames[index].material_override as ShaderMaterial).set_shader_parameter("clock", 0.0 if reduced_motion else elapsed)
	for actor in home:
		var baseline: Dictionary = home[actor]
		var flywheel: Node3D = baseline.flywheel
		if flywheel != null and not reduced_motion and not baseline.defeated:
			var rate := 0.72 + pressure_charges * 0.48 if actor == sluiceheart else 0.72
			flywheel.rotate_z(delta * rate)
		var astrolabe: Node3D = baseline.astrolabe
		if astrolabe != null and not reduced_motion and not baseline.defeated:
			astrolabe.rotate_y(delta * (0.66 + 0.31 * mini(3, omen_count)))
		if baseline.dead or (actor_motion.has(actor) and actor_motion[actor].is_running()):
			baseline.idle = 0.0
			continue
		baseline.idle = move_toward(baseline.idle, 1.0, delta * 2.2)
		var torso := actor.get_node("Body") as Node3D
		var sway: float = 0.0 if reduced_motion else sin(elapsed * 2.1 + baseline.position.x) * baseline.idle
		var shift: float = 0.0 if reduced_motion else sin(elapsed * 0.83 + baseline.position.x * 2.3) * baseline.idle
		var gait: String = baseline.gait
		var drift := sway * (0.11 if gait == "hover" or actor in [patrol_lantern, casting_skimmer, echo_shade] else 0.026)
		torso.position = baseline.body + Vector3(shift * 0.018, drift, 0.0)
		# Breathing, a slow shift of weight and arms that lag behind the chest.
		torso.rotation = baseline.body_rotation + Vector3(sway * 0.010, shift * 0.030, shift * 0.014)
		(torso.get_node("LeftArm") as Node3D).rotation = baseline.left + Vector3(sway * 0.034, 0.0, shift * 0.020)
		(torso.get_node("RightArm") as Node3D).rotation = baseline.right + Vector3(sway * -0.030, 0.0, shift * 0.020)
		if gait == "flyer" and not reduced_motion:
			# Restless wings: a slow settle with a quick flutter every few seconds.
			var beat := fmod(elapsed + baseline.position.x * 1.7, 4.3)
			var flutter: float = sin(beat * 26.0) * 0.30 * maxf(0.0, 1.0 - beat / 0.65) * baseline.idle
			var lift: float = 0.06 * sway + flutter
			(torso.get_node("LeftArm") as Node3D).rotation = baseline.left + Vector3(0.0, 0.0, lift)
			(torso.get_node("RightArm") as Node3D).rotation = baseline.right - Vector3(0.0, 0.0, lift)
		elif gait == "beast" and not reduced_motion:
			# Forelegs stay planted while the chest heaves.
			var pant: float = sin(elapsed * 6.4 + baseline.position.x * 3.0) * baseline.idle
			torso.position = baseline.body + Vector3(0.0, pant * 0.010, 0.0)
			torso.rotation = baseline.body_rotation + Vector3(pant * 0.008, shift * 0.02, 0.0)
			(torso.get_node("LeftArm") as Node3D).rotation = baseline.left - Vector3(pant * 0.008, 0.0, 0.0)
			(torso.get_node("RightArm") as Node3D).rotation = baseline.right - Vector3(pant * 0.008, 0.0, 0.0)
		elif gait == "serpent" and not reduced_motion:
			# The whole length weaves from its coils.
			var weave: float = sin(elapsed * 1.25 + baseline.position.x) * baseline.idle
			var reach: float = sin(elapsed * 2.5 + baseline.position.x) * baseline.idle
			torso.rotation = baseline.body_rotation + Vector3(reach * 0.022, weave * 0.11, weave * 0.050)
		elif gait == "scuttler" and not reduced_motion:
			# Crabs hold still, then skitter a step to one side with their claws up.
			var count := floorf(elapsed * 0.55 + baseline.position.x)
			var part := fposmod(elapsed * 0.55 + baseline.position.x, 1.0)
			var stepping := smoothstep(0.0, 0.22, part)
			var patter: float = absf(sin(part * 60.0)) * (1.0 - stepping)
			torso.position = baseline.body + Vector3(0.0, patter * 0.022, lerpf(_glance(count - 1.0), _glance(count), stepping) * 0.09) * baseline.idle
			torso.rotation.z = baseline.body_rotation.z + patter * 0.018 * baseline.idle
			(torso.get_node("LeftArm") as Node3D).rotation = baseline.left + Vector3(-0.10 * (1.0 - stepping), 0.0, sway * 0.065) * baseline.idle
			(torso.get_node("RightArm") as Node3D).rotation = baseline.right - Vector3(0.10 * (1.0 - stepping), 0.0, sway * 0.065) * baseline.idle
		if actor == lockwarden:
			var ram := torso.get_node("RightArm") as Node3D
			ram.rotation = baseline.right + Vector3(sway * 0.022, 0.0, sway * 0.034)
		elif actor == slagwright:
			var ladle := torso.get_node("RightArm") as Node3D
			ladle.rotation = baseline.right + Vector3(sway * 0.03, 0.0, sway * 0.02)
		elif actor == casting_driver:
			var hammer := torso.get_node("RightArm") as Node3D
			hammer.rotation = baseline.right + Vector3(sway * 0.048, 0.0, sway * 0.025)
		var head := torso.get_node_or_null("Head") as Node3D
		if head != null:
			head.rotation = baseline.head + Vector3(sway * 0.023, sway * 0.027, 0.0)
			if gait == "flyer" and not reduced_motion:
				# Birds look about in quick, held turns.
				var glance := floorf(elapsed * 0.9 + baseline.position.x)
				var turn := lerpf(_glance(glance - 1.0), _glance(glance), smoothstep(0.0, 0.16, fposmod(elapsed * 0.9 + baseline.position.x, 1.0)))
				head.rotation += Vector3(0.0, turn * 0.42, turn * 0.12) * baseline.idle
			elif gait == "beast" and not reduced_motion:
				head.rotation += Vector3(sin(elapsed * 6.4 + baseline.position.x * 3.0) * 0.030, shift * 0.10, 0.0)
			elif gait == "serpent" and not reduced_motion:
				# The head stays level and fixed on its prey while the neck moves.
				head.rotation -= Vector3(0.0, 0.11, 0.050) * sin(elapsed * 1.25 + baseline.position.x) * baseline.idle
		var mantle: Node3D = baseline.mantle
		if mantle != null:
			mantle.rotation.z = sway * 0.042
	if is_instance_valid(harp_strings):
		var harp := harp_strings.get_parent().get_parent() as Node3D
		var active: bool = not home[harp].defeated
		var vibration := 0.0
		if active and not reduced_motion:
			var striking: bool = actor_motion.has(harp) and actor_motion[harp].is_running()
			vibration = sin(elapsed * (41.0 if striking else 18.0)) * (0.034 if striking else 0.004 * aftertone_charges)
		harp_strings.rotation.x = vibration
		var energy := (0.68 + aftertone_charges * 0.26 if active else 0.0)
		harp_light.light_energy = move_toward(harp_light.light_energy, energy, delta * 3.4)
	if is_instance_valid(patrol_lamp_core):
		var active: bool = not home[patrol_lantern].defeated
		patrol_lamp_core.rotation.y = 0.0 if reduced_motion or not active else sin(elapsed * 1.48) * 0.13
		var light_energy := 0.0 if not active else (1.56 if reduced_motion else 1.56 + sin(elapsed * 7.3) * 0.18)
		patrol_lamp_light.light_energy = move_toward(patrol_lamp_light.light_energy,
			light_energy, delta * 4.0)
	if is_instance_valid(lull_flame):
		var lit: bool = not home[lull_lantern].defeated
		var swell := 1.0
		if lit and lull_ready:
			swell = 1.35 if reduced_motion else 1.35 + 0.15 * sin(elapsed * 2.4)
		lull_flame.scale = Vector3.ONE * swell if lit else Vector3.ZERO
	if is_instance_valid(mimic_mirror):
		var living: bool = not home[brine_mimic].defeated
		var tint: Color = MIMIC_COLORS.get(mimic_copy, MIMIC_COLORS[""])
		var blend := 1.0 if reduced_motion else minf(1.0, delta * 5.0)
		mimic_glow.albedo_color = mimic_glow.albedo_color.lerp(tint, blend)
		mimic_glow.emission = mimic_glow.emission.lerp(tint, blend)
		mimic_light.light_color = mimic_light.light_color.lerp(tint, blend)
		mimic_light.light_energy = (1.0 + (0.3 * sin(elapsed * 3.0) if not reduced_motion else 0.0)) if living else 0.0
		mimic_glow.emission_energy_multiplier = 1.4 if living else 0.0
	if is_instance_valid(pilfer_hoard):
		var active: bool = not home[pilferer].defeated
		var target_energy := (1.5 if pilfer_ready else 0.25) if active else 0.0
		pilfer_light.light_energy = target_energy if reduced_motion else move_toward(pilfer_light.light_energy, target_energy, delta * 3.0)
		if active and not reduced_motion:
			pilfer_hoard.rotation.z = sin(elapsed * 2.6) * 0.12
	if is_instance_valid(bomb_core):
		var armed: bool = not home[slag_bomb].defeated and fuse_turns >= 0
		# The core pulses faster and brighter as the fuse burns down.
		var urgency := 0.0 if not armed else (1.0 - float(fuse_turns) / 3.0)
		var pulse := 1.0 if reduced_motion else 0.6 + 0.4 * sin(elapsed * (3.0 + urgency * 9.0))
		var energy := (0.6 + urgency * 2.6) * pulse if armed else 0.0
		bomb_light.light_energy = energy
		if armed and not reduced_motion:
			bomb_spark.position.y = bomb_spark_rest + 0.02 * sin(elapsed * 17.0)
	if is_instance_valid(leech_neck):
		var alive: bool = not home[brine_leech].defeated
		if alive and not reduced_motion:
			leech_neck.rotation.x = sin(elapsed * 1.7) * 0.07
			leech_neck.rotation.z = sin(elapsed * 1.1) * 0.05
		var target_energy := 1.4 if alive and leech_feeding else 0.0
		leech_light.light_energy = target_energy if reduced_motion else move_toward(leech_light.light_energy, target_energy, delta * 3.0)
	if is_instance_valid(abbess_halo):
		var active: bool = not home[hush_abbess].defeated
		var ringing := requiem_progress >= 0.0 and requiem_progress < 1.0
		if active and not reduced_motion:
			abbess_halo.rotate_y(delta * (1.6 * (1.0 - requiem_progress) + 0.3 if ringing else 0.25))
		var energy := 0.0
		if active and ringing:
			energy = 2.2 * (1.0 - requiem_progress) + 0.3
		abbess_light.light_energy = energy if reduced_motion else move_toward(abbess_light.light_energy, energy, delta * 3.0)
	if is_instance_valid(echo_resonator):
		var active: bool = not home[echo_shade].defeated
		if active and not reduced_motion:
			var rate := 1.9 if echo_copying else 0.6
			echo_resonator.get_node("Outer").rotate_y(delta * rate)
			echo_resonator.get_node("Inner").rotate_x(delta * rate * 1.3)
		var energy := (1.3 if echo_copying else 0.4) if active else 0.0
		echo_light.light_energy = energy if reduced_motion else move_toward(echo_light.light_energy, energy, delta * 3.6)
	if is_instance_valid(draft_rotor):
		var active: bool = not home[casting_skimmer].defeated
		if active and not reduced_motion:
			draft_rotor.rotate_z(delta * (0.75 + 0.78 * draft_spent))
		var energy := 0.25 + 0.57 * draft_spent if active else 0.0
		draft_light.light_energy = energy if reduced_motion else move_toward(draft_light.light_energy, energy, delta * 4.2)
	if is_instance_valid(sounding_link) and sounding_link.visible:
		var from: Vector3 = opponents[1].position + Vector3(0, 1.13, 0.56)
		var to: Vector3 = opponents[0].position + Vector3(0, 1.55, 0.57)
		sounding_link.position = (from + to) * 0.5
		sounding_link.look_at(to)
		var width := 0.024 if reduced_motion else 0.026 + 0.008 * sin(elapsed * 10.0)
		sounding_link.scale = Vector3(width, width, from.distance_to(to))
		var spine := opponents[0].get_node("Body/Spine") as Node3D
		spine.rotation.y = 0.0 if reduced_motion else sin(elapsed * 8.0) * 0.045
	if is_instance_valid(press_light):
		var press := press_light.get_parent().get_parent().get_parent() as Node3D
		var energy := 0.0
		if not home[press].defeated:
			energy = 1.12 if reduced_motion else 1.12 + 0.17 * sin(elapsed * 3.2)
		press_light.light_energy = move_toward(press_light.light_energy, energy, delta * 4.0)
