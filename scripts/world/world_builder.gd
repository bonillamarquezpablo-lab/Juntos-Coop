extends Node3D
class_name WorldBuilder

signal checkpoint_activated(checkpoint_id: int, respawn_position: Vector3)
signal item_collected(body: Node3D, item_id: StringName, pickup_id: int)
signal score_pickup_collected(body: Node3D, pickup_id: int, score_value: int)
signal location_discovered(body: Node3D, discovery_id: String)
signal camp_station_entered(body: Node3D, station_id: String)
signal camp_station_exited(body: Node3D, station_id: String)
signal hazard_contact(body: Node3D, damage: int)
signal world_build_progress(stage: String, progress: float)
signal world_build_completed

const DEFAULT_LEVEL_ID: String = "forest_trial_01"
const FOREST_ROOT_BRIDGE_LEVEL_ID: String = "forest_root_bridge"
const MOUNTAIN_WIND_PASS_LEVEL_ID: String = "mountain_wind_pass"
const DEFAULT_LEVEL_SPAWN_POSITION: Vector3 = Vector3(0.0, 0.0, 2.0)
const FOREST_ROOT_BRIDGE_SPAWN_POSITION: Vector3 = Vector3(-230.0, 0.0, -176.0)
const FOREST_ROOT_BRIDGE_FINISH_POSITION: Vector3 = Vector3(-338.0, 0.0, -270.0)
const FOREST_ROOT_BRIDGE_HEART_POSITIONS: Array[Vector3] = [
	Vector3(-220.0, 1.05, -235.0),
	Vector3(-205.0, 1.05, -300.0),
	Vector3(-286.0, 1.05, -222.0)
]
const MOUNTAIN_WIND_PASS_SPAWN_POSITION: Vector3 = Vector3(270.0, 1.2, -305.0)
const MOUNTAIN_WIND_PASS_FINISH_POSITION: Vector3 = Vector3(270.0, 50.2, -520.0)
const MOUNTAIN_WIND_PASS_HEART_POSITIONS: Array[Vector3] = [
	Vector3(267.0, 12.1, -355.0),
	Vector3(273.0, 25.45, -410.0),
	Vector3(267.0, 39.0, -468.0)
]
const DEFAULT_FINISH_POSITION: Vector3 = Vector3(0.0, 0.0, -54.0)
const PAD_POSITIONS: Array[Vector3] = [Vector3(-3.1, 0.0, -11.2), Vector3(3.1, 0.0, -11.2)]
const HEART_POSITIONS: Array[Vector3] = [Vector3(4.0, 0.85, -4.5), Vector3(-4.0, 0.85, -28.0), Vector3(4.2, 0.85, -42.0)]
const SCORE_PICKUP_VALUE: int = 10
const SCORE_PICKUP_POSITIONS: Array[Vector3] = [
	Vector3(0.0, 0.95, 8.0),
	Vector3(0.0, 0.95, -5.0),
	Vector3(-3.2, 0.95, -20.0),
	Vector3(3.8, 1.35, -33.0),
	Vector3(-3.4, 1.45, -38.0),
	Vector3(0.0, 0.95, -48.0),
	Vector3(-52.0, 1.0, -38.0),
	Vector3(-108.0, 1.0, -79.0),
	Vector3(-170.0, 1.0, -125.0),
	Vector3(-218.0, 1.0, -163.0),
	Vector3(270.0, 5.5, -340.0),
	Vector3(270.0, 23.0, -430.0),
	Vector3(270.0, 40.0, -500.0),
	Vector3(95.0, 1.0, 82.0),
	Vector3(190.0, 1.0, 153.0),
	Vector3(275.0, 1.0, 198.0),
	Vector3(-105.0, 1.0, 96.0),
	Vector3(-205.0, 1.0, 195.0),
	Vector3(-292.0, 1.0, 270.0)
]

const DISCOVERY_SITES: Array[Dictionary] = [
	{"id": "camp_compass", "zone_id": "camp", "zone_name": "Campamento central", "title": "La brújula oxidada", "description": "Su aguja señala un sendero que no aparece en los mapas.", "position": Vector3(32.0, 0.0, -12.0)},
	{"id": "camp_fire_stories", "zone_id": "camp", "zone_name": "Campamento central", "title": "Cuentos junto a las brasas", "description": "Alguien dejó grabados nombres de antiguos viajeros.", "position": Vector3(-34.0, 0.0, 34.0)},
	{"id": "camp_south_banner", "zone_id": "camp", "zone_name": "Campamento central", "title": "La bandera rasgada", "description": "El emblema indica que hubo más refugios en esta ruta.", "position": Vector3(32.0, 0.0, 43.0)},
	{"id": "forest_oak_memory", "zone_id": "forest", "zone_name": "Bosque antiguo", "title": "La memoria del roble", "description": "En la corteza aparecen marcas de quienes protegieron el bosque.", "position": Vector3(-270.0, 0.0, -198.0)},
	{"id": "forest_roots_bridge", "zone_id": "forest", "zone_name": "Bosque antiguo", "title": "El puente de raíces", "description": "Las raíces forman un paso hacia una parte más profunda del bosque.", "position": Vector3(-205.0, 0.0, -300.0)},
	{"id": "forest_hidden_spring", "zone_id": "forest", "zone_name": "Bosque antiguo", "title": "El manantial escondido", "description": "Agua limpia brota entre piedras cubiertas de musgo.", "position": Vector3(-338.0, 0.0, -270.0)},
	{"id": "mountain_base_cairn", "zone_id": "mountains", "zone_name": "Montañas", "title": "El primer hito", "description": "Un montículo de piedras marca el comienzo de la ascensión.", "position": Vector3(270.0, 0.5, -300.0)},
	{"id": "mountain_wind_marker", "zone_id": "mountains", "zone_name": "Montañas", "title": "La señal del viento", "description": "Una antigua veleta apunta a una plataforma oculta.", "position": Vector3(270.0, 24.4, -410.0)},
	{"id": "mountain_summit_beacon", "zone_id": "mountains", "zone_name": "Montañas", "title": "La luz de la cumbre", "description": "Desde aquí se distinguen caminos que conectan las cinco regiones.", "position": Vector3(281.0, 50.0, -520.0)},
	{"id": "coast_lighthouse_note", "zone_id": "coast", "zone_name": "Costa", "title": "El cuaderno del farero", "description": "Sus notas hablan de una ruta que solo aparece con la marea baja.", "position": Vector3(348.0, 0.0, 235.0)},
	{"id": "coast_tide_pool", "zone_id": "coast", "zone_name": "Costa", "title": "La poza de las mareas", "description": "Pequeños restos brillantes quedaron atrapados entre las rocas.", "position": Vector3(350.0, 0.0, 150.0)},
	{"id": "coast_wreck", "zone_id": "coast", "zone_name": "Costa", "title": "Restos del naufragio", "description": "Una pieza del barco revela el símbolo de las profundidades.", "position": Vector3(302.0, 0.0, 315.0)},
	{"id": "depths_entrance_rune", "zone_id": "depths", "zone_name": "Profundidades", "title": "La runa de entrada", "description": "La inscripción parece responder a la luz de los cristales.", "position": Vector3(-290.0, 0.0, 205.0)},
	{"id": "depths_crystal_gallery", "zone_id": "depths", "zone_name": "Profundidades", "title": "La galería luminosa", "description": "Los cristales guardan un eco de la historia del mundo.", "position": Vector3(-300.0, 0.0, 286.0)},
	{"id": "depths_hidden_archive", "zone_id": "depths", "zone_name": "Profundidades", "title": "El archivo oculto", "description": "En esta galería aparecen referencias a lugares aún desconocidos.", "position": Vector3(-390.0, 0.0, 350.0)}
]

const MAP_WORLD_SIZE: float = 1200.0
const DAY_CYCLE_SECONDS: float = 1800.0
const ENVIRONMENT_REFRESH_INTERVAL_SECONDS: float = 0.5
const INITIAL_DAY_PHASE: float = 0.36
const FOREST_CENTER: Vector2 = Vector2(-270.0, -220.0)
const MOUNTAIN_CENTER: Vector2 = Vector2(270.0, -300.0)
const COAST_CENTER: Vector2 = Vector2(320.0, 220.0)
const DEPTHS_CENTER: Vector2 = Vector2(-290.0, 275.0)

var gate_body: StaticBody3D
var gate_visual: Node3D
var gate_collision: CollisionShape3D
var moving_bar: AnimatableBody3D
var heart_nodes: Array[MeshInstance3D] = []
var pad_visuals: Array[MeshInstance3D] = []
var pad_materials: Array[StandardMaterial3D] = []
var finish_area: Area3D
var _pad_active: Array[bool] = [false, false]
var _players_at_finish: Dictionary = {}
var checkpoint_areas: Array[Area3D] = []
var _checkpoint_materials: Array[StandardMaterial3D] = []
var _active_checkpoint_id: int = 0
var gate_open: bool = false
var _obstacle_phase: float = 0.0
var _materials: Dictionary = {}
var _ground_texture: Texture2D
var _path_texture: Texture2D
var item_pickups: Dictionary = {}
var score_pickups: Dictionary = {}
# Cache animated child nodes once at construction time. Iterating Dictionary.keys()/values()
# and resolving "Visual" by NodePath every rendered frame allocates temporary arrays
# and performs repeated scene-tree lookups at 90/120 Hz.
var _animated_item_visuals: Array[Node3D] = []
var _animated_score_visuals: Array[Node3D] = []
var _score_visual_phase_offsets: Array[float] = []
var _animated_discovery_crystals: Array[MeshInstance3D] = []
var _discovery_visual_phase_offsets: Array[float] = []
var discovery_areas: Dictionary = {}
var discovery_markers: Dictionary = {}
var discovery_labels: Dictionary = {}
var discovery_crystals: Dictionary = {}
var _discovered_locations: Dictionary = {}
var camp_station_data: Dictionary = {}
var camp_station_areas: Dictionary = {}
var _discovery_animation_clock: float = 0.0
var _pickup_animation_clock: float = 0.0
var _day_cycle_elapsed: float = 0.0
var _environment_update_remaining: float = 0.0
var _sun_light: DirectionalLight3D
var _moon_light: DirectionalLight3D
var _sky_material: ProceduralSkyMaterial
var _environment: Environment
var _coast_reflection_probe: ReflectionProbe
var _campfire_flame: MeshInstance3D
var _campfire_light: OmniLight3D
var _coast_beacon_light: OmniLight3D
var _trial_relief_noise: FastNoiseLite
var _trial_relief_detail_noise: FastNoiseLite
var _reflection_refresh_remaining: float = 120.0
var _world_ready: bool = false
var _active_level_id: String = DEFAULT_LEVEL_ID
var _world_build_progress: float = 0.0
var _world_build_stage: String = "Preparando el mundo…"

func _ready() -> void:
	# Enable the root viewport's HDR framebuffer before the world begins to
	# render. This is the runtime equivalent of rendering/viewport/hdr_2d and
	# makes the Mobile renderer use its full-precision RGBA16F path.
	var root_viewport := get_viewport()
	if is_instance_valid(root_viewport):
		root_viewport.use_hdr_2d = true
	# The world is assembled over multiple rendered frames. This lets the
	# loading screen appear immediately instead of freezing before first draw.
	set_process(false)
	set_physics_process(false)
	call_deferred("_build_level")

func is_world_ready() -> bool:
	return _world_ready

func get_world_build_progress() -> float:
	return _world_build_progress

func get_world_build_stage() -> String:
	return _world_build_stage

func _report_build_progress(stage: String, progress: float) -> void:
	_world_build_stage = stage
	_world_build_progress = clampf(progress, 0.0, 1.0)
	world_build_progress.emit(_world_build_stage, _world_build_progress)

func _process(delta: float) -> void:
	# Decorative collectibles do not participate in physics; animate them at render rate.
	for heart in heart_nodes:
		if is_instance_valid(heart) and heart.visible:
			heart.rotate_y(delta * 1.8)
	for visual: Node3D in _animated_item_visuals:
		if is_instance_valid(visual) and visual.is_visible_in_tree():
			visual.rotate_y(delta * 1.35)
	_pickup_animation_clock += delta
	# The campfire is a shared visual effect. Animate one flame and one
	# non-shadowing light instead of spawning particles or lights every frame.
	if is_instance_valid(_campfire_flame):
		var flame_wave := 0.90 + sin(_pickup_animation_clock * 8.2) * 0.075 + sin(_pickup_animation_clock * 13.7) * 0.035
		_campfire_flame.scale = Vector3(0.64 * flame_wave, flame_wave, 0.64 * flame_wave)
		_campfire_flame.rotation.z = sin(_pickup_animation_clock * 4.6) * 0.075
		_campfire_flame.position.y = 0.78 + sin(_pickup_animation_clock * 7.3) * 0.045
	if is_instance_valid(_campfire_light):
		_campfire_light.light_energy = 0.70 + sin(_pickup_animation_clock * 7.1) * 0.12 + sin(_pickup_animation_clock * 11.3) * 0.05
	if is_instance_valid(_coast_beacon_light):
		_coast_beacon_light.light_energy = 0.74 + sin(_pickup_animation_clock * 1.15) * 0.08

	for index: int in range(_animated_score_visuals.size()):
		var visual := _animated_score_visuals[index]
		if is_instance_valid(visual) and visual.is_visible_in_tree():
			visual.rotate_y(delta * 1.8)
			visual.position.y = 0.14 + sin(_pickup_animation_clock * 2.2 + _score_visual_phase_offsets[index]) * 0.075

	_discovery_animation_clock += delta
	for index: int in range(_animated_discovery_crystals.size()):
		var crystal := _animated_discovery_crystals[index]
		if is_instance_valid(crystal) and crystal.is_visible_in_tree():
			crystal.rotate_y(delta * 0.72)
			crystal.position.y = 1.08 + sin(_discovery_animation_clock * 1.6 + _discovery_visual_phase_offsets[index]) * 0.10

	# Refresh the 30-minute day cycle at 2 Hz. A half-second step is visually
	# imperceptible at this cycle speed, while avoiding repeated procedural-sky
	# and ambient-radiance refreshes ten times per second.
	_day_cycle_elapsed = fposmod(_day_cycle_elapsed + delta, DAY_CYCLE_SECONDS)
	_environment_update_remaining -= delta
	if _environment_update_remaining <= 0.0:
		_environment_update_remaining = ENVIRONMENT_REFRESH_INTERVAL_SECONDS
		_update_day_night()

	if is_instance_valid(_coast_reflection_probe):
		_reflection_refresh_remaining -= delta
		if _reflection_refresh_remaining <= 0.0:
			_reflection_refresh_remaining = 120.0
			_refresh_coast_reflection()

func _physics_process(delta: float) -> void:
	# The swinging obstacle has a collider, so update it on the physics tick
	# instead of writing its transform every rendered frame.
	_advance_swing_obstacle(delta)

func _advance_swing_obstacle(delta: float) -> Vector3:
	_obstacle_phase += maxf(delta, 0.0) * 1.55
	var target_rotation := _swing_pose_for_phase(_obstacle_phase)
	if is_instance_valid(moving_bar):
		# Apply the exact same solved pose to the visual and physical body.
		moving_bar.rotation = target_rotation
	return target_rotation

func _swing_pose_for_phase(phase: float) -> Vector3:
	return Vector3(0.0, sin(phase * 0.62) * 0.08, sin(phase) * 0.46)

func _build_level() -> void:
	_report_build_progress("Preparando los recursos del mundo…", 0.03)
	await get_tree().process_frame
	var ground_material := _unique_material(Color.WHITE, 0.99)
	ground_material.albedo_texture = _build_ground_texture()
	ground_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ground_material.uv1_scale = Vector3(208.0, 208.0, 1.0)
	var path_material := _unique_material(Color.WHITE, 0.94)
	path_material.albedo_texture = _build_path_texture()
	path_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	path_material.uv1_scale = Vector3(38.0, 38.0, 1.0)
	var forest_floor_material := _unique_material(Color.WHITE, 0.98)
	forest_floor_material.albedo_texture = WorldAssetCache.get_surface_texture("forest_floor", Color("#5c764c"), 20261220, 0.48)
	forest_floor_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	forest_floor_material.uv1_scale = Vector3(64.0, 52.0, 1.0)
	var stone_material := _unique_material(Color.WHITE, 0.97)
	stone_material.albedo_texture = WorldAssetCache.get_surface_texture("stone", Color("#9aa3a3"), 20261219, 0.42)
	stone_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	stone_material.uv1_scale = Vector3(2.4, 2.4, 1.0)
	var gold_material := _material(Color("#edbd55"), 0.34, 0.58)
	var gate_material := _material(Color("#79523b"), 0.82)
	var trim_material := _material(Color("#e9d8ad"), 0.48, 0.18)
	var obstacle_material := _material(Color("#d87553"), 0.62)
	var heart_material := _material(Color("#ef6d91"), 0.34)

	# The original cooperative trial is retained inside a much larger continuous world.
	await _build_open_world(ground_material, path_material, forest_floor_material, stone_material)

	# WorldGround is the sole continuous floor collider. MainPath is only a
	# visual material overlay; a second coplanar StaticBody caused ambiguous contacts.
	# Lift the visual overlays slightly above WorldGround to avoid z-fighting;
	# they do not carry collision and do not alter the player support plane.
	_add_box(Vector3(0.0, -0.535, -22.0), Vector3(15.0, 1.0, 58.0), path_material, false, "MainPath")
	# Grass shoulders extend the forest floor beyond the playable path without
	# adding extra collision bodies or narrowing the course.
	_add_box(Vector3(-8.95, -0.535, -22.0), Vector3(3.0, 1.0, 58.0), forest_floor_material, false, "ForestBankLeft")
	_add_box(Vector3(8.95, -0.535, -22.0), Vector3(3.0, 1.0, 58.0), forest_floor_material, false, "ForestBankRight")
	# Start/finish plazas sit on the same continuous world floor and therefore
	# remain visual-only overlays rather than stacked floor colliders.
	_add_box(Vector3(0.0, -0.18, 3.8), Vector3(17.0, 0.28, 8.0), path_material, false, "StartPlaza")
	_add_box(Vector3(0.0, -0.18, -50.5), Vector3(17.0, 0.28, 8.0), path_material, false, "FinishPlaza")

	for side_index: int in range(2):
		var side := -1.0 if side_index == 0 else 1.0
		var rail_name := "SideRailLeft" if side_index == 0 else "SideRailRight"
		_build_side_fence(side, rail_name)
	_build_lantern_caps(gold_material)

	_add_label("JUNTOS", Vector3(0.0, 2.5, 5.2), 1.25, Color("#fff0c8"))
	_add_label("PISAD LOS DOS PULSADORES", Vector3(0.0, 3.2, -8.0), 0.48, Color("#f5e5bb"))
	_add_label("META", Vector3(0.0, 2.6, -53.0), 0.9, Color("#fff0c8"))

	for index: int in range(PAD_POSITIONS.size()):
		var base_color := Color("#edbd55") if index == 0 else Color("#62c8ca")
		var pad_root := _add_box(PAD_POSITIONS[index] + Vector3(0.0, 0.13, 0.0), Vector3(2.35, 0.24, 2.35), _material(base_color, 0.42, 0.04), false, "CoopPad%d" % index)
		var pad_visual := pad_root.get_child(0) as MeshInstance3D
		var pad_material := StandardMaterial3D.new()
		pad_material.albedo_color = base_color
		pad_material.roughness = 0.42
		pad_material.emission_enabled = true
		pad_material.emission = base_color * 0.10
		pad_visual.material_override = pad_material
		pad_visuals.append(pad_visual)
		pad_materials.append(pad_material)
		_add_box(PAD_POSITIONS[index] + Vector3(0.0, 0.03, 0.0), Vector3(2.65, 0.08, 2.65), trim_material, false, "PadTrim%d" % index)

	gate_body = StaticBody3D.new()
	gate_body.name = "CoopGate"
	gate_body.collision_layer = PhysicsLayers.WORLD
	gate_body.collision_mask = PhysicsLayers.WORLD
	gate_body.position = Vector3(0.0, 2.65, -16.5)
	add_child(gate_body)

	# Replace the huge opaque slab with a readable wooden entrance gate.
	# Its leaf is built from spaced slats and rises when both cooperative pads
	# are held; the frame remains in place and the broad collision is disabled.
	var gate_post_mesh := BoxMesh.new()
	gate_post_mesh.size = Vector3(0.54, 5.3, 0.78)
	gate_post_mesh.material = gate_material
	for post_side: int in range(2):
		var side := -1.0 if post_side == 0 else 1.0
		var post := MeshInstance3D.new()
		post.name = "GateFramePostLeft" if post_side == 0 else "GateFramePostRight"
		post.mesh = gate_post_mesh
		post.position = Vector3(side * 6.65, 0.0, 0.0)
		gate_body.add_child(post)
		var foot_mesh := BoxMesh.new()
		foot_mesh.size = Vector3(0.82, 0.24, 1.02)
		foot_mesh.material = trim_material
		var foot := MeshInstance3D.new()
		foot.name = "GatePostFootLeft" if post_side == 0 else "GatePostFootRight"
		foot.mesh = foot_mesh
		foot.position = Vector3(side * 6.65, -2.52, 0.0)
		gate_body.add_child(foot)

	var gate_top_mesh := BoxMesh.new()
	gate_top_mesh.size = Vector3(13.8, 0.48, 0.86)
	gate_top_mesh.material = gate_material
	var gate_top := MeshInstance3D.new()
	gate_top.name = "GateTopBeam"
	gate_top.mesh = gate_top_mesh
	gate_top.position.y = 2.40
	gate_body.add_child(gate_top)

	var gate_trim_mesh := BoxMesh.new()
	gate_trim_mesh.size = Vector3(13.7, 0.10, 0.90)
	gate_trim_mesh.material = gold_material
	var gate_trim := MeshInstance3D.new()
	gate_trim.name = "GateTopTrim"
	gate_trim.mesh = gate_trim_mesh
	gate_trim.position.y = 2.70
	gate_body.add_child(gate_trim)

	gate_visual = Node3D.new()
	gate_visual.name = "GateVisual"
	gate_body.add_child(gate_visual)
	var slat_mesh := BoxMesh.new()
	slat_mesh.size = Vector3(0.30, 4.45, 0.22)
	slat_mesh.material = gate_material
	for slat_index: int in range(13):
		var slat := MeshInstance3D.new()
		slat.name = "GateSlat_%02d" % slat_index
		slat.mesh = slat_mesh
		slat.position = Vector3(-5.95 + float(slat_index) * 0.99, 0.0, -0.18)
		gate_visual.add_child(slat)
	var leaf_rail_mesh := BoxMesh.new()
	leaf_rail_mesh.size = Vector3(13.1, 0.20, 0.34)
	leaf_rail_mesh.material = trim_material
	for rail_index: int in range(2):
		var leaf_rail := MeshInstance3D.new()
		leaf_rail.name = "GateLeafRailTop" if rail_index == 0 else "GateLeafRailBottom"
		leaf_rail.mesh = leaf_rail_mesh
		leaf_rail.position = Vector3(0.0, 2.12 if rail_index == 0 else -2.12, -0.18)
		gate_visual.add_child(leaf_rail)

	gate_collision = CollisionShape3D.new()
	gate_collision.name = "GateBarrierCollision"
	var gate_shape := BoxShape3D.new()
	gate_shape.size = Vector3(13.9, 4.65, 0.58)
	gate_collision.shape = gate_shape
	gate_body.add_child(gate_collision)

	# A compact, framed sign replaces the oversized blank brown slab seen
	# above the entrance. The readable title is part of the sign, not a floating
	# billboard detached from the gate.
	var gate_header := _add_box(
		Vector3(0.0, 5.28, -16.5),
		Vector3(4.8, 0.62, 0.28),
		gate_material,
		false,
		"GateHeader"
	)
	var header_trim_material := _material(Color("#d9b36b"), 0.48, 0.24)
	for trim_index: int in range(2):
		var header_trim := MeshInstance3D.new()
		header_trim.name = "GateHeaderTrimTop" if trim_index == 0 else "GateHeaderTrimBottom"
		var header_trim_mesh := BoxMesh.new()
		header_trim_mesh.size = Vector3(4.94, 0.075, 0.34)
		header_trim_mesh.material = header_trim_material
		header_trim.mesh = header_trim_mesh
		header_trim.position.y = 0.34 if trim_index == 0 else -0.34
		gate_header.add_child(header_trim)
	var header_title := Label3D.new()
	header_title.name = "GateHeaderTitle"
	header_title.text = "JUNTOS"
	header_title.position = Vector3(0.0, 0.0, 0.17)
	header_title.font_size = 34
	header_title.pixel_size = 0.006
	header_title.modulate = Color("#fff0c8")
	header_title.outline_size = 7
	header_title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	gate_header.add_child(header_title)
	_add_label("PUERTA COOPERATIVA", Vector3(0.0, 5.88, -16.5), 0.24, Color("#ffe4aa"))

	_add_box(Vector3(0.0, 0.22, -24.0), Vector3(3.2, 0.44, 2.2), stone_material, true, "LowStepA")
	_add_box(Vector3(3.7, 0.48, -34.0), Vector3(2.4, 0.96, 2.6), stone_material, true, "JumpBlockA")
	_add_box(Vector3(-3.4, 0.78, -38.0), Vector3(2.5, 1.56, 2.6), stone_material, true, "JumpBlockB")
	_add_box(Vector3(0.0, 0.28, -45.0), Vector3(4.2, 0.56, 2.6), stone_material, true, "FinalStep")

	moving_bar = AnimatableBody3D.new()
	moving_bar.name = "SwingObstacle"
	moving_bar.collision_layer = PhysicsLayers.WORLD
	moving_bar.collision_mask = PhysicsLayers.PLAYER
	moving_bar.sync_to_physics = true
	moving_bar.position = Vector3(0.0, 1.1, -28.0)
	add_child(moving_bar)
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = Vector3(10.2, 0.32, 0.42)
	bar_mesh.material = obstacle_material
	var bar_visual := MeshInstance3D.new()
	bar_visual.mesh = bar_mesh
	moving_bar.add_child(bar_visual)
	var bar_collision := CollisionShape3D.new()
	var bar_shape := BoxShape3D.new()
	bar_shape.size = bar_mesh.size
	bar_collision.shape = bar_shape
	moving_bar.add_child(bar_collision)
	var damage_area := Area3D.new()
	damage_area.name = "DamageArea"
	damage_area.collision_layer = 0
	damage_area.collision_mask = PhysicsLayers.PLAYER
	var damage_shape := CollisionShape3D.new()
	var damage_box := BoxShape3D.new()
	damage_box.size = Vector3(9.8, 1.15, 1.35)
	damage_shape.shape = damage_box
	damage_area.add_child(damage_shape)
	damage_area.body_entered.connect(_on_hazard_body_entered)
	moving_bar.add_child(damage_area)

	for index: int in range(HEART_POSITIONS.size()):
		var heart_mesh := SphereMesh.new()
		heart_mesh.radius = 0.28
		heart_mesh.height = 0.56
		heart_mesh.material = heart_material
		var heart := MeshInstance3D.new()
		heart.name = "Collectible%d" % index
		heart.mesh = heart_mesh
		heart.position = HEART_POSITIONS[index]
		add_child(heart)
		heart_nodes.append(heart)

	_add_box(Vector3(0.0, 0.18, -54.0), Vector3(14.0, 0.36, 1.2), gold_material, false, "FinishLine")
	_report_build_progress("Preparando el recorrido cooperativo…", 0.91)
	await get_tree().process_frame
	_build_finish_area()
	_build_checkpoints()
	_build_item_pickups()
	_build_score_pickups()
	_report_build_progress("Afinando iluminación y vegetación…", 0.94)
	await _build_environment()
	_world_ready = true
	set_process(true)
	set_physics_process(true)
	_report_build_progress("¡Todo preparado!", 1.0)
	world_build_completed.emit()

func _build_lantern_caps(material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.19
	mesh.bottom_radius = 0.31
	mesh.height = 0.52
	mesh.radial_segments = 8
	mesh.material = material

	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = 8

	var index := 0
	for side: float in [-1.0, 1.0]:
		for z_position: float in [-4.0, -20.0, -36.0, -49.0]:
			instances.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(side * 7.05, 2.3, z_position)))
			index += 1

	var lanterns := MultiMeshInstance3D.new()
	lanterns.name = "LanternCaps"
	lanterns.multimesh = instances
	lanterns.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lanterns)

	var glass_mesh := SphereMesh.new()
	glass_mesh.radius = 0.15
	glass_mesh.height = 0.30
	glass_mesh.radial_segments = 10
	glass_mesh.rings = 6
	var glass_material := _material(Color("#ffd98b"), 0.30, 0.08)
	glass_material.emission_enabled = true
	glass_material.emission = Color("#ffb84f") * 0.52
	glass_mesh.material = glass_material
	var glass_instances := MultiMesh.new()
	glass_instances.transform_format = MultiMesh.TRANSFORM_3D
	glass_instances.mesh = glass_mesh
	glass_instances.instance_count = 8
	var glass_index := 0
	for side: float in [-1.0, 1.0]:
		for z_position: float in [-4.0, -20.0, -36.0, -49.0]:
			glass_instances.set_instance_transform(glass_index, Transform3D(Basis.IDENTITY, Vector3(side * 7.05, 2.3, z_position)))
			glass_index += 1
	var lantern_glass := MultiMeshInstance3D.new()
	lantern_glass.name = "LanternGlass"
	lantern_glass.multimesh = glass_instances
	lantern_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lantern_glass)

func _build_environment() -> void:
	var light := DirectionalLight3D.new()
	light.name = "Sun"
	light.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	light.light_color = Color("#fff0d6")
	light.light_energy = 0.90
	light.shadow_enabled = true
	# Keep the two-cascade mobile path, but preserve more detail around the
	# player and reduce shadow acne on the low-poly ground and character.
	light.shadow_blur = 0.84
	light.shadow_bias = 0.026
	light.shadow_normal_bias = 1.35
	_sun_light = light
	# Keep the mobile-friendly two-cascade shadow setup, concentrating the
	# useful range around the playable route and softening its far transition.
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	# Keep the established 38 m mobile shadow budget; improve edge softness
	# and nearby contrast instead of expanding the shadow-map coverage.
	# Keep the 38 m total range to protect shadow-map texel density.
	# Give the first cascade a little more of that budget for crisp nearby detail.
	light.directional_shadow_max_distance = 38.0
	light.directional_shadow_split_1 = 0.34
	light.directional_shadow_fade_start = 0.82
	add_child(light)

	# The moon is a low-energy fill light. It deliberately casts no shadows,
	# keeping the mobile renderer to one dynamic shadowed directional light.
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = Color("#9cb8e6")
	moon.light_energy = 0.12
	moon.shadow_enabled = false
	moon.rotation_degrees = Vector3(38.0, 152.0, 0.0)
	add_child(moon)
	_moon_light = moon

	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#477fa5")
	sky_material.sky_horizon_color = Color("#d1e4e3")
	sky_material.ground_bottom_color = Color("#182b22")
	sky_material.ground_horizon_color = Color("#748f67")
	sky_material.sun_angle_max = 16.0
	sky_material.sun_curve = 0.18
	sky.sky_material = sky_material
	environment.sky = sky
	# Sky illumination lifts shadows without flattening the direction of the sun.
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.40
	environment.ambient_light_color = Color("#c2d0c4")
	environment.ambient_light_sky_contribution = 0.52
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.79
	environment.tonemap_white = 1.32
	# HDR output to Android displays is not exposed by Godot 4.7 yet. HDR 2D
	# upgrades the Mobile renderer's internal color buffer to RGBA16F; glow
	# then uses only restrained highlights, while the final Android image
	# continues to be tone-mapped for SDR displays.
	environment.glow_enabled = true
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	# Mobile has a narrower internal luminance range; use the documented
	# 0.9 threshold and 1.5 intensity, with low pyramid weights to keep the
	# visible halo tight around emissive pads, lanterns and water highlights.
	environment.glow_intensity = 0.22
	environment.glow_strength = 0.52
	environment.glow_hdr_threshold = 1.32
	environment.glow_hdr_luminance_cap = 2.6
	environment.glow_hdr_scale = 0.72
	environment.set_glow_level(2, 0.045)
	environment.set_glow_level(3, 0.010)
	environment.set_glow_level(4, 0.0)
	# Use the live procedural sky for reflections outside local probes so
	# highlights track the day/night cycle without per-frame probe captures.
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Low-cost color grading restores definition between sunlit and shaded areas.
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 0.97
	environment.adjustment_contrast = 1.09
	environment.adjustment_saturation = 0.96
	# Depth fog gives the forest a clearer foreground and a softer distant layer.
	# Volumetric fog is intentionally avoided on the Android mobile renderer.
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = sky_material.sky_horizon_color
	environment.fog_density = 0.00085
	environment.fog_depth_begin = 76.0
	environment.fog_depth_end = 560.0
	environment.fog_sky_affect = 0.06
	world_environment.environment = environment
	add_child(world_environment)

	# One local, one-shot probe is reserved for the ocean. The water mesh is
	# isolated on visual layer 2, while the probe captures nearby shoreline
	# geometry from layer 1. It avoids self-reflection and never computes
	# dynamic shadows, keeping the capture cost bounded on mobile GPUs.
	_coast_reflection_probe = ReflectionProbe.new()
	_coast_reflection_probe.name = "CoastReflectionProbe"
	_coast_reflection_probe.position = Vector3(490.0, 6.0, 220.0)
	_coast_reflection_probe.size = Vector3(118.0, 32.0, 118.0)
	_coast_reflection_probe.blend_distance = 12.0
	_coast_reflection_probe.max_distance = 132.0
	_coast_reflection_probe.cull_mask = 1
	_coast_reflection_probe.reflection_mask = 2
	_coast_reflection_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	_coast_reflection_probe.enable_shadows = false
	_coast_reflection_probe.mesh_lod_threshold = 1.15
	add_child(_coast_reflection_probe)
	_reflection_refresh_remaining = 120.0

	_sky_material = sky_material
	_environment = environment
	_update_day_night()
	_report_build_progress("Modelando el valle y sus laderas…", 0.955)
	_build_trial_terrain_relief()
	await get_tree().process_frame
	_report_build_progress("Preparando árboles y copas…", 0.965)
	_build_forest_edges()
	_build_trial_tree_belt()
	_report_build_progress("Generando hierba y viento…", 0.978)
	await _build_grass_banks()
	_report_build_progress("Poblando el valle…", 0.988)
	_build_trial_ground_cover()
	_build_trial_nature_details()
	_build_trial_stone_gateway()
	_report_build_progress("Vegetación y relieve terminados…", 0.995)

func get_day_cycle_phase() -> float:
	return fposmod(_day_cycle_elapsed / DAY_CYCLE_SECONDS + INITIAL_DAY_PHASE, 1.0)

func get_environment_refresh_interval() -> float:
	return ENVIRONMENT_REFRESH_INTERVAL_SECONDS

func _refresh_coast_reflection() -> void:
	if not is_instance_valid(_coast_reflection_probe):
		return
	# UPDATE_ONCE is normally the cheapest probe mode. Nudge its transform
	# very slightly every two minutes so the water reflection follows the
	# slowly changing day/night sky without rendering a cubemap every frame.
	_coast_reflection_probe.position.x += 0.001

func set_day_cycle_phase(normalized_phase: float) -> void:
	# Deterministic phase control supports scripted sequences and regression tests.
	var phase := fposmod(normalized_phase, 1.0)
	_day_cycle_elapsed = fposmod(phase - INITIAL_DAY_PHASE, 1.0) * DAY_CYCLE_SECONDS
	_update_day_night()

func _update_day_night() -> void:
	if not is_instance_valid(_sun_light) or not is_instance_valid(_moon_light):
		return
	if not is_instance_valid(_sky_material) or not is_instance_valid(_environment):
		return

	# Phase 0.25 is sunrise, 0.50 noon, 0.75 sunset and 0.0 midnight.
	var phase := get_day_cycle_phase()
	var solar_angle := (phase - 0.25) * TAU
	var sun_height := sin(solar_angle)
	var sun_altitude := asin(clampf(sun_height, -1.0, 1.0))
	var sun_azimuth := phase * TAU - PI * 0.5
	_sun_light.rotation = Vector3(-sun_altitude, sun_azimuth, 0.0)
	# Invert the sun's pitch and rotate its azimuth by 180 degrees so the
	# lunar fill illuminates from the opposite side during the night.
	_moon_light.rotation = Vector3(-_sun_light.rotation.x, _sun_light.rotation.y + PI, 0.0)

	var daylight := _smooth_transition(-0.16, 0.20, sun_height)
	var night := 1.0 - daylight
	var dusk := 1.0 - _smooth_transition(0.04, 0.48, absf(sun_height))
	_sun_light.light_color = Color("#fff0d6").lerp(Color("#ffad78"), dusk)
	_sun_light.light_energy = 0.90 * daylight
	_sun_light.visible = daylight > 0.005
	_moon_light.light_energy = 0.08 * night
	_moon_light.visible = night > 0.08

	var sky_top := Color("#101d33").lerp(Color("#477fa5"), daylight)
	var sky_horizon := Color("#101a2b").lerp(Color("#d1e4e3"), daylight)
	var ground_bottom := Color("#090f19").lerp(Color("#182b22"), daylight)
	var ground_horizon := Color("#202d3b").lerp(Color("#748f67"), daylight)
	var dusk_mix := dusk * 0.72
	_sky_material.sky_top_color = sky_top.lerp(Color("#46546d"), dusk_mix)
	_sky_material.sky_horizon_color = sky_horizon.lerp(Color("#df875b"), dusk_mix)
	_sky_material.ground_bottom_color = ground_bottom
	_sky_material.ground_horizon_color = ground_horizon.lerp(Color("#765447"), dusk_mix)
	_environment.ambient_light_color = Color("#465b71").lerp(Color("#c2d0c4"), daylight).lerp(Color("#d59a76"), dusk_mix)
	_environment.ambient_light_energy = lerpf(0.17, 0.35, daylight)
	_environment.fog_light_color = _sky_material.sky_horizon_color

func _smooth_transition(edge_start: float, edge_end: float, value: float) -> float:
	var t := clampf((value - edge_start) / (edge_end - edge_start), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _build_grass_banks() -> void:
	# Each MultiMesh instance is a small clump of three crossed, tapered blades
	# rather than a single four-sided spike. The same draw-call count now gives
	# a fuller silhouette and more natural wind response along the path.
	var grass_vertices := PackedVector3Array()
	var grass_normals := PackedVector3Array()
	var grass_uvs := PackedVector2Array()
	var grass_indices := PackedInt32Array()
	var blade_heights: Array[float] = [0.0, 0.15, 0.31, 0.44]
	var blade_widths: Array[float] = [0.052, 0.043, 0.023, 0.0015]
	for blade_index: int in range(3):
		var blade_angle := TAU * float(blade_index) / 3.0
		var blade_direction := Vector3(cos(blade_angle), 0.0, sin(blade_angle))
		var blade_side := Vector3(-blade_direction.z, 0.0, blade_direction.x)
		var blade_normal := blade_side.cross(Vector3.UP).normalized()
		for segment: int in range(3):
			var t0 := float(segment) / 3.0
			var t1 := float(segment + 1) / 3.0
			var bend0 := 0.065 * t0 * t0
			var bend1 := 0.065 * t1 * t1
			var center0 := blade_direction * bend0 + Vector3.UP * blade_heights[segment]
			var center1 := blade_direction * bend1 + Vector3.UP * blade_heights[segment + 1]
			var base_vertex := grass_vertices.size()
			grass_vertices.append(center0 - blade_side * blade_widths[segment])
			grass_vertices.append(center0 + blade_side * blade_widths[segment])
			grass_vertices.append(center1 - blade_side * blade_widths[segment + 1])
			grass_vertices.append(center1 + blade_side * blade_widths[segment + 1])
			for _vertex_index: int in range(4):
				grass_normals.append(blade_normal)
			grass_uvs.append(Vector2(0.0, t0))
			grass_uvs.append(Vector2(1.0, t0))
			grass_uvs.append(Vector2(0.0, t1))
			grass_uvs.append(Vector2(1.0, t1))
			grass_indices.append_array(PackedInt32Array([
				base_vertex, base_vertex + 1, base_vertex + 2,
				base_vertex + 2, base_vertex + 1, base_vertex + 3
			]))
			# Duplicate the back face with inverted normals. Cull-disabled
			# geometry alone still lights its reverse side with the front normal,
			# which made some blades appear almost black from the camera angle.
			var back_vertex := grass_vertices.size()
			grass_vertices.append(center0 + blade_side * blade_widths[segment])
			grass_vertices.append(center0 - blade_side * blade_widths[segment])
			grass_vertices.append(center1 + blade_side * blade_widths[segment + 1])
			grass_vertices.append(center1 - blade_side * blade_widths[segment + 1])
			for _back_vertex_index: int in range(4):
				grass_normals.append(-blade_normal)
			grass_uvs.append(Vector2(0.0, t0))
			grass_uvs.append(Vector2(1.0, t0))
			grass_uvs.append(Vector2(0.0, t1))
			grass_uvs.append(Vector2(1.0, t1))
			grass_indices.append_array(PackedInt32Array([
				back_vertex, back_vertex + 1, back_vertex + 2,
				back_vertex + 2, back_vertex + 1, back_vertex + 3
			]))

	var grass_mesh := ArrayMesh.new()
	var grass_arrays: Array = []
	grass_arrays.resize(Mesh.ARRAY_MAX)
	grass_arrays[Mesh.ARRAY_VERTEX] = grass_vertices
	grass_arrays[Mesh.ARRAY_NORMAL] = grass_normals
	grass_arrays[Mesh.ARRAY_TEX_UV] = grass_uvs
	grass_arrays[Mesh.ARRAY_INDEX] = grass_indices
	grass_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, grass_arrays)

	var grass_shader := Shader.new()
	grass_shader.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float height_mask = clamp(VERTEX.y / 0.44, 0.0, 1.0);
	float phase = TIME * 0.78 + float(INSTANCE_ID) * 0.31;
	float gust = 0.68 + 0.32 * sin(TIME * 0.16 + float(INSTANCE_ID) * 0.025);
	float wind_wave = sin(phase + VERTEX.y * 2.8 + UV.x * 0.7);
	VERTEX.x += wind_wave * 0.050 * gust * height_mask;
	VERTEX.z += cos(phase * 0.73 + VERTEX.y * 2.1) * 0.030 * gust * height_mask;
}
void fragment() {
	float height_mask = clamp(UV.y, 0.0, 1.0);
	float edge_light = smoothstep(0.0, 0.20, min(UV.x, 1.0 - UV.x));
	vec3 lower = vec3(0.16, 0.27, 0.13);
	vec3 upper = vec3(0.43, 0.59, 0.29);
	ALBEDO = mix(lower, upper, height_mask) * COLOR.rgb * (0.94 + edge_light * 0.06);
	ROUGHNESS = 0.96;
}
"""
	var grass_material := ShaderMaterial.new()
	grass_material.shader = grass_shader
	grass_mesh.surface_set_material(0, grass_material)

	var grass_multimesh := MultiMesh.new()
	grass_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	grass_multimesh.use_colors = true
	grass_multimesh.mesh = grass_mesh
	grass_multimesh.instance_count = 2800

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261210
	for index: int in range(grass_multimesh.instance_count):
		if index > 0 and index % 256 == 0:
			await get_tree().process_frame
		var side := -1.0 if index % 2 == 0 else 1.0
		var x_position := rng.randf_range(7.65, 10.28) * side
		var z_position := rng.randf_range(-50.0, 7.5)
		var scale_value := rng.randf_range(0.65, 1.40)
		var angle := rng.randf_range(0.0, TAU)
		var lean := rng.randf_range(-0.10, 0.10)
		var basis := Basis(Vector3.UP, angle).rotated(Vector3.FORWARD, lean).scaled(Vector3(scale_value, scale_value, scale_value))
		grass_multimesh.set_instance_transform(
			index,
			Transform3D(basis, Vector3(x_position, _trial_terrain_height(x_position, z_position) - 0.04, z_position))
		)
		var green_variation := rng.randf_range(0.84, 1.12)
		grass_multimesh.set_instance_color(index, Color(0.96, green_variation, 0.88, 1.0))

	var grass_instance := MultiMeshInstance3D.new()
	grass_instance.name = "GrassBanks"
	grass_instance.multimesh = grass_multimesh
	grass_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass_instance)

func _create_trial_ground_cover_mesh() -> ArrayMesh:
	# Five curved, tapered leaves form a clump of meadow grass/low plants.
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for leaf_index: int in range(5):
		var angle := TAU * float(leaf_index) / 5.0 + float(leaf_index % 2) * 0.28
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-direction.z, 0.0, direction.x)
		var leaf_height := 0.38 + float((leaf_index * 3) % 4) * 0.095
		var leaf_width := 0.075 + float(leaf_index % 3) * 0.012
		var leaf_normal := side.cross(Vector3.UP).normalized()
		for segment: int in range(2):
			var t0 := float(segment) * 0.5
			var t1 := float(segment + 1) * 0.5
			var center0 := direction * (leaf_height * t0 * 0.42) + Vector3.UP * leaf_height * t0
			var center1 := direction * (leaf_height * t1 * 0.42) + Vector3.UP * leaf_height * t1
			var width0 := leaf_width * (1.0 - t0 * 0.72)
			var width1 := maxf(0.002, leaf_width * (1.0 - t1))
			var base_vertex := vertices.size()
			vertices.append(center0 - side * width0)
			vertices.append(center0 + side * width0)
			vertices.append(center1 - side * width1)
			vertices.append(center1 + side * width1)
			for _vertex_index: int in range(4):
				normals.append(leaf_normal)
			uvs.append(Vector2(0.0, t0))
			uvs.append(Vector2(1.0, t0))
			uvs.append(Vector2(0.0, t1))
			uvs.append(Vector2(1.0, t1))
			indices.append_array(PackedInt32Array([
				base_vertex, base_vertex + 1, base_vertex + 2,
				base_vertex + 2, base_vertex + 1, base_vertex + 3
			]))
			var back_vertex := vertices.size()
			vertices.append(center0 + side * width0)
			vertices.append(center0 - side * width0)
			vertices.append(center1 + side * width1)
			vertices.append(center1 - side * width1)
			for _back_index: int in range(4):
				normals.append(-leaf_normal)
			uvs.append(Vector2(0.0, t0))
			uvs.append(Vector2(1.0, t0))
			uvs.append(Vector2(0.0, t1))
			uvs.append(Vector2(1.0, t1))
			indices.append_array(PackedInt32Array([
				back_vertex, back_vertex + 1, back_vertex + 2,
				back_vertex + 2, back_vertex + 1, back_vertex + 3
			]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _trial_terrain_height(x_position: float, z_position: float) -> float:
	# The starter route remains a broad, level corridor. Outside its fence line
	# the ground rises into a shallow valley, with broken ridges and a taller
	# distant escarpment. The same deterministic function positions every prop.
	if absf(x_position) < 8.7 and z_position > -61.5 and z_position < 11.5:
		return 0.06
	var camp_clearance := _smooth_transition(38.0, 70.0, Vector2(x_position, z_position).length())
	var side_weight := _smooth_transition(8.5, 28.0, absf(x_position)) * camp_clearance
	var broad_noise := _trial_relief_noise.get_noise_2d(x_position, z_position) if is_instance_valid(_trial_relief_noise) else 0.0
	var detail_noise := _trial_relief_detail_noise.get_noise_2d(x_position, z_position) if is_instance_valid(_trial_relief_detail_noise) else 0.0
	var side_ridge_near := exp(-pow((absf(x_position) - 36.0) / 17.0, 2.0) - pow((z_position + 34.0) / 35.0, 2.0)) * 5.8
	var side_ridge_far := exp(-pow((absf(x_position) - 64.0) / 24.0, 2.0) - pow((z_position + 104.0) / 46.0, 2.0)) * 8.2
	var rear_weight := _smooth_transition(58.0, 132.0, -z_position)
	var rear_peak := exp(-pow(x_position / 48.0, 2.0) - pow((z_position + 148.0) / 29.0, 2.0)) * 18.0
	var rear_spurs := exp(-pow((absf(x_position) - 74.0) / 25.0, 2.0) - pow((z_position + 139.0) / 43.0, 2.0)) * 9.0
	var side_undulation := broad_noise * 0.92 + detail_noise * 0.30
	var elevation := 0.06 + side_weight * (0.35 + side_ridge_near + side_ridge_far + side_undulation)
	elevation += rear_weight * (rear_peak + rear_spurs)
	return clampf(elevation, 0.06, 23.0)

func _build_trial_terrain_relief() -> void:
	# A single continuous heightfield mesh and one static concave collider give
	# the first expedition real sloping ground outside the protected course.
	# Its central opening leaves the original track and its collision unchanged.
	_trial_relief_noise = FastNoiseLite.new()
	_trial_relief_noise.seed = 20261255
	_trial_relief_noise.frequency = 0.031
	_trial_relief_noise.fractal_octaves = 4
	_trial_relief_noise.fractal_gain = 0.53
	_trial_relief_detail_noise = FastNoiseLite.new()
	_trial_relief_detail_noise.seed = 20261257
	_trial_relief_detail_noise.frequency = 0.115
	_trial_relief_detail_noise.fractal_octaves = 3

	var x_start := -110.0
	var z_start := -175.0
	var x_step := 2.5
	var z_step := 2.5
	var x_cells := 88
	var z_cells := 102
	var row_width := x_cells + 1
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	vertices.resize((x_cells + 1) * (z_cells + 1))
	normals.resize(vertices.size())
	uvs.resize(vertices.size())
	colors.resize(vertices.size())

	for z_index in range(z_cells + 1):
		var z_position := z_start + float(z_index) * z_step
		for x_index in range(x_cells + 1):
			var x_position := x_start + float(x_index) * x_step
			var vertex_index := z_index * row_width + x_index
			var elevation := _trial_terrain_height(x_position, z_position)
			var left_height := _trial_terrain_height(x_position - 1.0, z_position)
			var right_height := _trial_terrain_height(x_position + 1.0, z_position)
			var back_height := _trial_terrain_height(x_position, z_position - 1.0)
			var front_height := _trial_terrain_height(x_position, z_position + 1.0)
			var normal := Vector3(-(right_height - left_height) * 0.5, 1.0, -(front_height - back_height) * 0.5).normalized()
			vertices[vertex_index] = Vector3(x_position, elevation - 0.05, z_position)
			normals[vertex_index] = normal
			uvs[vertex_index] = Vector2(x_position * 0.052, z_position * 0.052)
			var slope := clampf(1.0 - normal.y, 0.0, 1.0)
			var rock_blend := clampf(_smooth_transition(3.0, 10.0, elevation) * 0.70 + slope * 0.62, 0.0, 0.92)
			var meadow_tint := Color(0.88, 0.96, 0.81, 1.0)
			var stone_tint := Color(0.86, 0.83, 0.74, 1.0)
			colors[vertex_index] = meadow_tint.lerp(stone_tint, rock_blend)

	for z_index in range(z_cells):
		var z_position := z_start + (float(z_index) + 0.5) * z_step
		for x_index in range(x_cells):
			var x_position := x_start + (float(x_index) + 0.5) * x_step
			# Do not create coplanar triangles beneath the playable corridor.
			if absf(x_position) < 8.85 and z_position > -61.5 and z_position < 11.5:
				continue
			var a := z_index * row_width + x_index
			var b := a + 1
			var c := a + row_width
			var d := c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))

	var terrain_mesh := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var terrain_material := _unique_material(Color.WHITE, 0.98)
	terrain_material.albedo_texture = WorldAssetCache.get_surface_texture("forest_floor", Color("#5c764c"), 20261220, 0.48)
	terrain_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	terrain_material.vertex_color_use_as_albedo = true
	terrain_mesh.surface_set_material(0, terrain_material)

	var terrain_instance := MeshInstance3D.new()
	terrain_instance.name = "TrialTerrainRelief"
	terrain_instance.mesh = terrain_mesh
	terrain_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(terrain_instance)

	var terrain_body := StaticBody3D.new()
	terrain_body.name = "TrialTerrainCollision"
	terrain_body.collision_layer = PhysicsLayers.WORLD
	terrain_body.collision_mask = PhysicsLayers.PLAYER
	var terrain_collision := CollisionShape3D.new()
	terrain_collision.name = "ReliefCollision"
	terrain_collision.shape = terrain_mesh.create_trimesh_shape()
	terrain_body.add_child(terrain_collision)
	add_child(terrain_body)

func _build_trial_tree_belt() -> void:
	# A second, more distant tree belt gives the starting valley a layered
	# silhouette. Trunks and branches are batched separately from leaf masses.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261258
	var tree_count := 88

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.17
	trunk_mesh.bottom_radius = 0.27
	trunk_mesh.height = 5.2
	trunk_mesh.radial_segments = 12
	var bark_material := _unique_material(Color.WHITE, 0.96)
	bark_material.albedo_texture = WorldAssetCache.get_surface_texture("wood_bark", Color("#76563b"), 20261258, 0.42)
	bark_material.vertex_color_use_as_albedo = true
	trunk_mesh.material = bark_material

	var branch_mesh := CylinderMesh.new()
	branch_mesh.top_radius = 0.045
	branch_mesh.bottom_radius = 0.11
	branch_mesh.height = 1.0
	branch_mesh.radial_segments = 8
	branch_mesh.material = bark_material

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.0
	crown_mesh.height = 1.9
	crown_mesh.radial_segments = 20
	crown_mesh.rings = 14
	crown_mesh.material = _create_foliage_wind_material()

	var pine_mesh := CylinderMesh.new()
	pine_mesh.top_radius = 0.0
	pine_mesh.bottom_radius = 1.0
	pine_mesh.height = 1.0
	pine_mesh.radial_segments = 10
	pine_mesh.rings = 2
	pine_mesh.material = _create_foliage_wind_material()

	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.use_colors = true
	trunks.mesh = trunk_mesh
	trunks.instance_count = tree_count
	var branches := MultiMesh.new()
	branches.transform_format = MultiMesh.TRANSFORM_3D
	branches.use_colors = true
	branches.mesh = branch_mesh
	branches.instance_count = tree_count * 2
	var broadleaf_canopies := MultiMesh.new()
	broadleaf_canopies.transform_format = MultiMesh.TRANSFORM_3D
	broadleaf_canopies.use_colors = true
	broadleaf_canopies.mesh = crown_mesh
	broadleaf_canopies.instance_count = (tree_count - int(tree_count / 4)) * 4
	var conifer_canopies := MultiMesh.new()
	conifer_canopies.transform_format = MultiMesh.TRANSFORM_3D
	conifer_canopies.use_colors = true
	conifer_canopies.mesh = pine_mesh
	conifer_canopies.instance_count = int(tree_count / 4) * 3

	var tree_collision := StaticBody3D.new()
	tree_collision.name = "TrialBackdropTreeCollision"
	tree_collision.collision_layer = PhysicsLayers.WORLD
	tree_collision.collision_mask = PhysicsLayers.PLAYER
	var branch_index := 0
	var broadleaf_index := 0
	var conifer_index := 0
	for index in range(tree_count):
		var side := -1.0 if index % 2 == 0 else 1.0
		var x_position := side * rng.randf_range(23.0, 92.0)
		var z_position := rng.randf_range(-158.0, 56.0)
		if Vector2(x_position, z_position).length() < 65.0 and z_position > -65.0:
			x_position = side * rng.randf_range(72.0, 92.0)
			z_position = rng.randf_range(-150.0, -72.0)
		var scale_value := rng.randf_range(0.78, 1.62)
		var ground_y := _trial_terrain_height(x_position, z_position) - 0.05
		var tree_base := Vector3(x_position, ground_y, z_position)
		var trunk_center := tree_base + Vector3(0.0, 2.6 * scale_value, 0.0)
		trunks.set_instance_transform(index, Transform3D(Basis().scaled(Vector3.ONE * scale_value), trunk_center))
		var bark_tint := rng.randf_range(0.78, 1.15)
		trunks.set_instance_color(index, Color(0.72, 0.56, 0.39, 1.0) * bark_tint)

		var collision_shape := CylinderShape3D.new()
		collision_shape.radius = 0.27 * scale_value
		collision_shape.height = 5.2 * scale_value
		var collision_node := CollisionShape3D.new()
		collision_node.name = "BackdropTrunk_%03d" % index
		collision_node.shape = collision_shape
		collision_node.position = trunk_center
		tree_collision.add_child(collision_node)

		for branch_side in range(2):
			var branch_angle := rng.randf_range(0.0, TAU)
			var direction := Vector3(cos(branch_angle), 0.0, sin(branch_angle))
			var branch_basis := Basis(Vector3.UP, branch_angle) * Basis(Vector3.RIGHT, -0.92)
			var branch_scale := Vector3(0.72, 1.38, 0.72) * scale_value
			var branch_position := tree_base + Vector3(0.0, 3.25 * scale_value, 0.0) + direction * (0.42 * scale_value)
			branches.set_instance_transform(branch_index, Transform3D(branch_basis.scaled(branch_scale), branch_position))
			branches.set_instance_color(branch_index, Color(0.74, 0.58, 0.42, 1.0) * rng.randf_range(0.86, 1.12))
			branch_index += 1

		var is_conifer := index % 4 == 0
		if is_conifer:
			var tier_widths: Array[float] = [1.32, 1.02, 0.68]
			var tier_heights: Array[float] = [1.50, 1.35, 1.20]
			var tier_positions: Array[float] = [3.65, 4.55, 5.35]
			for tier in range(3):
				var pine_basis := Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)).scaled(
					Vector3(tier_widths[tier], tier_heights[tier], tier_widths[tier]) * scale_value
				)
				var pine_position := tree_base + Vector3(
					rng.randf_range(-0.08, 0.08) * scale_value,
					tier_positions[tier] * scale_value,
					rng.randf_range(-0.08, 0.08) * scale_value
				)
				conifer_canopies.set_instance_transform(conifer_index, Transform3D(pine_basis, pine_position))
				conifer_canopies.set_instance_color(conifer_index, Color(0.16, 0.34, 0.22, 1.0) * rng.randf_range(0.82, 1.12))
				conifer_index += 1
		else:
			for cluster in range(4):
				var angle := rng.randf_range(0.0, TAU)
				var lobe_scale := rng.randf_range(0.82, 1.18)
				var lobe_basis := Basis(Vector3.UP, rng.randf_range(-0.65, 0.65)).scaled(
					Vector3(
						rng.randf_range(1.35, 1.92),
						rng.randf_range(1.15, 1.72),
						rng.randf_range(1.35, 1.92)
					) * scale_value * lobe_scale
				)
				var lobe_position := tree_base + Vector3(
					cos(angle) * rng.randf_range(0.85, 1.42) * scale_value,
					rng.randf_range(4.20, 5.60) * scale_value,
					sin(angle) * rng.randf_range(0.85, 1.42) * scale_value
				)
				broadleaf_canopies.set_instance_transform(broadleaf_index, Transform3D(lobe_basis, lobe_position))
				broadleaf_canopies.set_instance_color(broadleaf_index, Color(0.14, 0.31, 0.17, 1.0) * rng.randf_range(0.84, 1.18))
				broadleaf_index += 1

	var trunk_instance := MultiMeshInstance3D.new()
	trunk_instance.name = "TrialBackdropTrunks"
	trunk_instance.multimesh = trunks
	add_child(trunk_instance)
	var branch_instance := MultiMeshInstance3D.new()
	branch_instance.name = "TrialBackdropBranches"
	branch_instance.multimesh = branches
	add_child(branch_instance)
	var broadleaf_instance := MultiMeshInstance3D.new()
	broadleaf_instance.name = "TrialBackdropCanopies"
	broadleaf_instance.multimesh = broadleaf_canopies
	broadleaf_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(broadleaf_instance)
	var conifer_instance := MultiMeshInstance3D.new()
	conifer_instance.name = "TrialBackdropPines"
	conifer_instance.multimesh = conifer_canopies
	conifer_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(conifer_instance)
	add_child(tree_collision)

func _build_trial_nature_details() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261259

	var shrub_mesh := SphereMesh.new()
	shrub_mesh.radius = 1.0
	shrub_mesh.height = 1.35
	shrub_mesh.radial_segments = 16
	shrub_mesh.rings = 10
	shrub_mesh.material = _create_foliage_wind_material()
	var shrubs := MultiMesh.new()
	shrubs.transform_format = MultiMesh.TRANSFORM_3D
	shrubs.use_colors = true
	shrubs.mesh = shrub_mesh
	shrubs.instance_count = 260

	for index in range(shrubs.instance_count):
		var side := -1.0 if index % 2 == 0 else 1.0
		var x_position := side * rng.randf_range(12.0, 94.0)
		var z_position := rng.randf_range(-162.0, 72.0)
		if Vector2(x_position, z_position).length() < 65.0 and z_position > -65.0:
			x_position = side * rng.randf_range(72.0, 94.0)
			z_position = rng.randf_range(-152.0, -72.0)
		var scale_x := rng.randf_range(0.72, 1.72)
		var scale_y := rng.randf_range(0.48, 1.12)
		var scale_z := rng.randf_range(0.68, 1.65)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale_x, scale_y, scale_z))
		var ground_y := _trial_terrain_height(x_position, z_position) - 0.05
		shrubs.set_instance_transform(index, Transform3D(basis, Vector3(x_position, ground_y + scale_y * 0.48, z_position)))
		shrubs.set_instance_color(index, Color(0.25, 0.43, 0.23, 1.0) * rng.randf_range(0.78, 1.18))

	var shrub_instance := MultiMeshInstance3D.new()
	shrub_instance.name = "TrialMeadowShrubs"
	shrub_instance.multimesh = shrubs
	shrub_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shrub_instance)

	var boulder_mesh := SphereMesh.new()
	boulder_mesh.radius = 1.0
	boulder_mesh.height = 1.36
	boulder_mesh.radial_segments = 9
	boulder_mesh.rings = 6
	var boulder_material := _unique_material(Color.WHITE, 0.97)
	boulder_material.albedo_texture = WorldAssetCache.get_surface_texture("stone", Color("#9aa3a3"), 20261219, 0.42)
	boulder_material.vertex_color_use_as_albedo = true
	boulder_mesh.material = boulder_material
	var boulders := MultiMesh.new()
	boulders.transform_format = MultiMesh.TRANSFORM_3D
	boulders.use_colors = true
	boulders.mesh = boulder_mesh
	boulders.instance_count = 310
	for index in range(boulders.instance_count):
		var side := -1.0 if index % 2 == 0 else 1.0
		var x_position := side * rng.randf_range(12.0, 98.0)
		var z_position := rng.randf_range(-162.0, 78.0)
		if Vector2(x_position, z_position).length() < 62.0 and z_position > -65.0:
			x_position = side * rng.randf_range(72.0, 98.0)
			z_position = rng.randf_range(-152.0, -72.0)
		var scale_x := rng.randf_range(0.32, 1.85)
		var scale_y := rng.randf_range(0.28, 1.18)
		var scale_z := rng.randf_range(0.34, 1.62)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale_x, scale_y, scale_z))
		var ground_y := _trial_terrain_height(x_position, z_position) - 0.05
		boulders.set_instance_transform(index, Transform3D(basis, Vector3(x_position, ground_y + scale_y * 0.68, z_position)))
		boulders.set_instance_color(index, Color(0.66, 0.68, 0.65, 1.0) * rng.randf_range(0.68, 1.18))
	var boulder_instance := MultiMeshInstance3D.new()
	boulder_instance.name = "TrialMeadowBoulders"
	boulder_instance.multimesh = boulders
	boulder_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(boulder_instance)

	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.018
	stem_mesh.bottom_radius = 0.035
	stem_mesh.height = 0.56
	stem_mesh.radial_segments = 6
	var stem_material := _material(Color("#557b42"), 0.96)
	stem_mesh.material = stem_material
	var stems := MultiMesh.new()
	stems.transform_format = MultiMesh.TRANSFORM_3D
	stems.use_colors = true
	stems.mesh = stem_mesh
	stems.instance_count = 420

	var flower_mesh := SphereMesh.new()
	flower_mesh.radius = 0.13
	flower_mesh.height = 0.16
	flower_mesh.radial_segments = 8
	flower_mesh.rings = 5
	var flower_material := _material(Color("#e8d7b4"), 0.65)
	flower_material.vertex_color_use_as_albedo = true
	flower_mesh.material = flower_material
	var flowers := MultiMesh.new()
	flowers.transform_format = MultiMesh.TRANSFORM_3D
	flowers.use_colors = true
	flowers.mesh = flower_mesh
	flowers.instance_count = 420
	for index in range(flowers.instance_count):
		var side := -1.0 if index % 2 == 0 else 1.0
		var cluster_x := side * rng.randf_range(12.0, 90.0)
		var cluster_z := rng.randf_range(-158.0, 72.0)
		if Vector2(cluster_x, cluster_z).length() < 62.0 and cluster_z > -65.0:
			cluster_x = side * rng.randf_range(72.0, 90.0)
			cluster_z = rng.randf_range(-150.0, -72.0)
		var x_position := cluster_x + rng.randf_range(-0.32, 0.32)
		var z_position := cluster_z + rng.randf_range(-0.32, 0.32)
		var ground_y := _trial_terrain_height(x_position, z_position) - 0.05
		var stem_height := rng.randf_range(0.40, 0.72)
		var stem_scale := stem_height / 0.56
		stems.set_instance_transform(index, Transform3D(Basis().scaled(Vector3.ONE * stem_scale), Vector3(x_position, ground_y + stem_height * 0.5, z_position)))
		var head_scale := rng.randf_range(0.62, 1.15)
		flowers.set_instance_transform(index, Transform3D(Basis().scaled(Vector3.ONE * head_scale), Vector3(x_position, ground_y + stem_height, z_position)))
		var flower_palette: Array[Color] = [
			Color("#e9dfc6"),
			Color("#d7b8cc"),
			Color("#e2c47b"),
			Color("#b8c5d6")
		]
		flowers.set_instance_color(index, flower_palette[index % flower_palette.size()] * rng.randf_range(0.88, 1.08))

	var stem_instance := MultiMeshInstance3D.new()
	stem_instance.name = "TrialWildflowerStems"
	stem_instance.multimesh = stems
	stem_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stem_instance)
	var flower_instance := MultiMeshInstance3D.new()
	flower_instance.name = "TrialWildflowerHeads"
	flower_instance.multimesh = flowers
	flower_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flower_instance)

func _build_trial_stone_gateway() -> void:
	# A distant destination silhouette makes the first expedition feel like a
	# place rather than a fenced test lane. It remains beyond the finish trigger.
	var root := Node3D.new()
	root.name = "AncientTrialGateway"
	root.position = Vector3(0.0, _trial_terrain_height(0.0, -101.0) - 0.05, -101.0)
	add_child(root)

	var stone_material := _unique_material(Color.WHITE, 0.96)
	stone_material.albedo_texture = WorldAssetCache.get_surface_texture("stone", Color("#9aa3a3"), 20261219, 0.42)
	stone_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var pillar_mesh := CylinderMesh.new()
	pillar_mesh.top_radius = 0.58
	pillar_mesh.bottom_radius = 0.94
	pillar_mesh.height = 9.2
	pillar_mesh.radial_segments = 9
	pillar_mesh.material = stone_material
	for side in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		pillar.name = "StonePillar"
		pillar.mesh = pillar_mesh
		pillar.position = Vector3(side * 6.1, 4.6, 0.0)
		pillar.rotation.z = side * 0.045
		root.add_child(pillar)

	var lintel_mesh := BoxMesh.new()
	lintel_mesh.size = Vector3(14.8, 1.65, 2.25)
	lintel_mesh.material = stone_material
	var lintel := MeshInstance3D.new()
	lintel.name = "BrokenStoneLintel"
	lintel.mesh = lintel_mesh
	lintel.position = Vector3(0.0, 9.0, 0.0)
	lintel.rotation.z = -0.035
	root.add_child(lintel)

	var cap_mesh := BoxMesh.new()
	cap_mesh.size = Vector3(4.4, 0.8, 2.8)
	cap_mesh.material = stone_material
	for side in [-1.0, 1.0]:
		var cap := MeshInstance3D.new()
		cap.name = "WeatheredCapstone"
		cap.mesh = cap_mesh
		cap.position = Vector3(side * 6.3, 10.1, -0.12)
		cap.rotation.z = side * 0.08
		root.add_child(cap)

	var seal_mesh := TorusMesh.new()
	seal_mesh.inner_radius = 0.72
	seal_mesh.outer_radius = 0.90
	seal_mesh.rings = 10
	seal_mesh.ring_segments = 28
	var seal_material := _material(Color("#83c8ba"), 0.30, 0.12)
	seal_material.emission_enabled = true
	seal_material.emission = Color("#58b8a7") * 0.30
	var seal := MeshInstance3D.new()
	seal.name = "GatewaySeal"
	seal.mesh = seal_mesh
	seal.material_override = seal_material
	seal.position = Vector3(0.0, 6.2, 1.18)
	root.add_child(seal)
	var title := Label3D.new()
	title.name = "GatewayTitle"
	title.text = "EL UMBRAL DEL VALLE"
	title.position = Vector3(0.0, 11.2, 0.0)
	title.font_size = 34
	title.pixel_size = 0.006
	title.modulate = Color("#e8e2c9")
	title.outline_size = 8
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(title)

func _build_trial_ground_cover() -> void:
	# The old scene left nearly all terrain beyond the fence bare. Add a meadow
	# layer to the track shoulders and nearby clearings, using two MultiMeshes.
	var leaf_mesh := _create_trial_ground_cover_mesh()
	var leaf_shader := Shader.new()
	leaf_shader.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float height_mask = clamp(VERTEX.y / 0.74, 0.0, 1.0);
	float phase = TIME * 0.72 + float(INSTANCE_ID) * 0.47;
	float gust = 0.70 + 0.30 * sin(TIME * 0.17 + float(INSTANCE_ID) * 0.021);
	VERTEX.x += sin(phase + VERTEX.y * 2.6) * 0.070 * height_mask * gust;
	VERTEX.z += cos(phase * 0.79 + VERTEX.y * 2.1) * 0.050 * height_mask * gust;
}
void fragment() {
	vec3 lower = vec3(0.12, 0.21, 0.10);
	vec3 upper = vec3(0.34, 0.48, 0.21);
	ALBEDO = mix(lower, upper, clamp(UV.y, 0.0, 1.0)) * COLOR.rgb;
	ROUGHNESS = 0.97;
}
"""
	var leaf_material := ShaderMaterial.new()
	leaf_material.shader = leaf_shader
	leaf_mesh.surface_set_material(0, leaf_material)
	var plants := MultiMesh.new()
	plants.transform_format = MultiMesh.TRANSFORM_3D
	plants.use_colors = true
	plants.mesh = leaf_mesh
	plants.instance_count = 2500
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261248
	var index := 0
	var attempts := 0
	while index < plants.instance_count and attempts < plants.instance_count * 30:
		attempts += 1
		var x_position: float
		var z_position: float
		if index < 1150:
			var side := -1.0 if index % 2 == 0 else 1.0
			x_position = side * rng.randf_range(9.4, 25.0)
			z_position = rng.randf_range(-70.0, 18.0)
		else:
			x_position = rng.randf_range(-138.0, 138.0)
			z_position = rng.randf_range(-145.0, 140.0)
			var meadow_point := Vector2(x_position, z_position)
			if meadow_point.length() < 28.0:
				continue
			if absf(x_position) < 14.0 and z_position > -64.0 and z_position < 15.0:
				continue
		var scale_value := rng.randf_range(0.58, 1.48)
		var rotation := rng.randf_range(0.0, TAU)
		var lean := rng.randf_range(-0.08, 0.08)
		var basis := Basis(Vector3.UP, rotation).rotated(Vector3.FORWARD, lean).scaled(Vector3.ONE * scale_value)
		plants.set_instance_transform(index, Transform3D(basis, Vector3(x_position, _trial_terrain_height(x_position, z_position) - 0.038, z_position)))
		var green := rng.randf_range(0.78, 1.18)
		plants.set_instance_color(index, Color(0.90, green, 0.83, 1.0))
		index += 1
	var plant_instance := MultiMeshInstance3D.new()
	plant_instance.name = "TrialGroundCover"
	plant_instance.multimesh = plants
	plant_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plant_instance)

	# Small gravel fragments break up repeated dirt without adding physics.
	var pebble_mesh := SphereMesh.new()
	pebble_mesh.radius = 0.5
	pebble_mesh.height = 0.72
	pebble_mesh.radial_segments = 8
	pebble_mesh.rings = 5
	var pebble_material := _unique_material(Color.WHITE, 0.98)
	pebble_material.vertex_color_use_as_albedo = true
	pebble_mesh.material = pebble_material
	var pebbles := MultiMesh.new()
	pebbles.transform_format = MultiMesh.TRANSFORM_3D
	pebbles.use_colors = true
	pebbles.mesh = pebble_mesh
	pebbles.instance_count = 620
	for pebble_index: int in range(pebbles.instance_count):
		var x_position := rng.randf_range(-142.0, 142.0)
		var z_position := rng.randf_range(-148.0, 142.0)
		if absf(x_position) < 10.0 and z_position > -62.0 and z_position < 12.0:
			x_position = 12.0 if x_position >= 0.0 else -12.0
		var scale_x := rng.randf_range(0.18, 0.62)
		var scale_y := rng.randf_range(0.12, 0.28)
		var scale_z := rng.randf_range(0.20, 0.70)
		var rotation := rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, rotation).scaled(Vector3(scale_x, scale_y, scale_z))
		pebbles.set_instance_transform(pebble_index, Transform3D(basis, Vector3(x_position, _trial_terrain_height(x_position, z_position) - 0.05 + scale_y * 0.36, z_position)))
		var tint := rng.randf_range(0.72, 1.18)
		pebbles.set_instance_color(pebble_index, Color(0.68, 0.63, 0.53, 1.0) * tint)
	var pebble_instance := MultiMeshInstance3D.new()
	pebble_instance.name = "TrialPebbles"
	pebble_instance.multimesh = pebbles
	pebble_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pebble_instance)

func _build_checkpoints() -> void:
	_build_checkpoint(1, -30.5, -32.0)
	_build_checkpoint(2, -43.5, -45.0)
	_build_mountain_pass_checkpoint()

func _build_checkpoint(checkpoint_id: int, trigger_z: float, spawn_z: float) -> void:
	var area := Area3D.new()
	area.name = "CheckpointTrigger%d" % checkpoint_id
	area.set_meta("level_id", DEFAULT_LEVEL_ID)
	area.position = Vector3(0.0, 1.05, trigger_z)
	area.collision_layer = 0
	area.collision_mask = PhysicsLayers.PLAYER
	area.monitoring = true
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(13.2, 2.4, 1.5)
	collision.shape = shape
	area.add_child(collision)
	area.body_entered.connect(_on_checkpoint_body_entered.bind(checkpoint_id, Vector3(0.0, 0.0, spawn_z)))
	add_child(area)
	checkpoint_areas.append(area)

	var marker := Node3D.new()
	marker.name = "CheckpointMarker%d" % checkpoint_id
	marker.position = Vector3(-6.35, 0.0, trigger_z)
	add_child(marker)
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.055
	pole_mesh.bottom_radius = 0.075
	pole_mesh.height = 2.75
	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = Color("#d6d4c6")
	pole_material.metallic = 0.42
	pole_material.roughness = 0.48
	var pole := MeshInstance3D.new()
	pole.mesh = pole_mesh
	pole.material_override = pole_material
	pole.position.y = 1.375
	marker.add_child(pole)

	var flag_material := StandardMaterial3D.new()
	flag_material.albedo_color = Color("#526c74")
	flag_material.roughness = 0.7
	flag_material.emission_enabled = true
	flag_material.emission = Color("#253a42") * 0.16
	var flag_mesh := BoxMesh.new()
	flag_mesh.size = Vector3(0.92, 0.56, 0.07)
	var flag := MeshInstance3D.new()
	flag.mesh = flag_mesh
	flag.material_override = flag_material
	flag.position = Vector3(0.46, 2.36, 0.0)
	marker.add_child(flag)
	_checkpoint_materials.append(flag_material)

	var label := Label3D.new()
	label.text = "PUNTO DE CONTROL %02d" % checkpoint_id
	label.position = Vector3(0.65, 2.95, 0.0)
	label.font_size = 22
	label.pixel_size = 0.007
	label.modulate = Color("#f3ead4")
	label.outline_size = 6
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.add_child(label)

func _build_mountain_pass_checkpoint() -> void:
	var area := Area3D.new()
	area.name = "MountainPassCheckpointTrigger"
	area.position = Vector3(270.0, 25.4, -410.0)
	area.collision_layer = 0
	area.collision_mask = PhysicsLayers.PLAYER
	area.monitoring = false
	area.set_meta("level_id", MOUNTAIN_WIND_PASS_LEVEL_ID)
	var sensor := CollisionShape3D.new()
	sensor.name = "MountainPassCheckpointSensor"
	var sensor_shape := BoxShape3D.new()
	sensor_shape.size = Vector3(12.0, 3.2, 8.0)
	sensor.shape = sensor_shape
	area.add_child(sensor)
	area.body_entered.connect(_on_checkpoint_body_entered.bind(4, Vector3(270.0, 25.4, -410.0)))
	add_child(area)
	checkpoint_areas.append(area)

	var marker := Node3D.new()
	marker.name = "MountainPassCheckpointMarker"
	marker.position = Vector3(270.0, 24.9, -410.0)
	marker.visible = false
	add_child(marker)
	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.62
	base_mesh.bottom_radius = 0.82
	base_mesh.height = 0.32
	base_mesh.radial_segments = 10
	base_mesh.material = _material(Color("#7b817e"), 0.92)
	base.mesh = base_mesh
	base.position.y = 0.16
	marker.add_child(base)
	var beacon := MeshInstance3D.new()
	var beacon_mesh := SphereMesh.new()
	beacon_mesh.radius = 0.24
	beacon_mesh.height = 0.48
	beacon_mesh.radial_segments = 12
	var beacon_material := _material(Color("#f0c66f"), 0.24, 0.18)
	beacon_material.emission_enabled = true
	beacon_material.emission = Color("#ffc96b") * 0.52
	beacon.mesh = beacon_mesh
	beacon.material_override = beacon_material
	beacon.position.y = 0.72
	marker.add_child(beacon)
	var label := Label3D.new()
	label.text = "PUNTO DE CONTROL"
	label.position = Vector3(0.0, 1.45, 0.0)
	label.font_size = 20
	label.pixel_size = 0.006
	label.modulate = Color("#fff0cf")
	label.outline_size = 6
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.add_child(label)

func _build_forest_bridge_checkpoint() -> void:
	var area := Area3D.new()
	area.name = "ForestBridgeCheckpointTrigger"
	area.position = Vector3(-205.0, 1.0, -300.0)
	area.collision_layer = 0
	area.collision_mask = PhysicsLayers.PLAYER
	area.monitoring = false
	area.set_meta("level_id", FOREST_ROOT_BRIDGE_LEVEL_ID)
	var sensor := CollisionShape3D.new()
	sensor.name = "ForestBridgeCheckpointSensor"
	var sensor_shape := BoxShape3D.new()
	sensor_shape.size = Vector3(8.0, 2.4, 5.2)
	sensor.shape = sensor_shape
	area.add_child(sensor)
	area.body_entered.connect(_on_checkpoint_body_entered.bind(3, Vector3(-214.0, 0.0, -300.0)))
	add_child(area)
	checkpoint_areas.append(area)

	var marker := Node3D.new()
	marker.name = "ForestBridgeCheckpointMarker"
	marker.position = Vector3(-214.0, 0.0, -300.0)
	marker.visible = false
	add_child(marker)
	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.52
	base_mesh.bottom_radius = 0.68
	base_mesh.height = 0.34
	base_mesh.radial_segments = 8
	base_mesh.material = _material(Color("#777d70"), 0.94)
	base.mesh = base_mesh
	base.position.y = 0.18
	marker.add_child(base)
	var beacon := MeshInstance3D.new()
	var beacon_mesh := SphereMesh.new()
	beacon_mesh.radius = 0.20
	beacon_mesh.height = 0.40
	beacon_mesh.radial_segments = 10
	var beacon_material := _material(Color("#7ed7d0"), 0.28, 0.22)
	beacon_material.emission_enabled = true
	beacon_material.emission = Color("#58c3b9") * 0.42
	beacon.mesh = beacon_mesh
	beacon.material_override = beacon_material
	beacon.position.y = 0.78
	marker.add_child(beacon)

func set_active_level(level_id: String) -> void:
	if level_id == FOREST_ROOT_BRIDGE_LEVEL_ID:
		_active_level_id = FOREST_ROOT_BRIDGE_LEVEL_ID
	elif level_id == MOUNTAIN_WIND_PASS_LEVEL_ID:
		_active_level_id = MOUNTAIN_WIND_PASS_LEVEL_ID
	else:
		_active_level_id = DEFAULT_LEVEL_ID
	var target_heart_positions: Array[Vector3] = HEART_POSITIONS
	var target_finish_position := DEFAULT_FINISH_POSITION
	if _active_level_id == FOREST_ROOT_BRIDGE_LEVEL_ID:
		target_heart_positions = FOREST_ROOT_BRIDGE_HEART_POSITIONS
		target_finish_position = FOREST_ROOT_BRIDGE_FINISH_POSITION
	elif _active_level_id == MOUNTAIN_WIND_PASS_LEVEL_ID:
		target_heart_positions = MOUNTAIN_WIND_PASS_HEART_POSITIONS
		target_finish_position = MOUNTAIN_WIND_PASS_FINISH_POSITION
	for index: int in range(mini(heart_nodes.size(), target_heart_positions.size())):
		heart_nodes[index].position = target_heart_positions[index]
	if is_instance_valid(finish_area):
		var finish_trigger_y := target_finish_position.y if _active_level_id == MOUNTAIN_WIND_PASS_LEVEL_ID else 1.25
		finish_area.position = Vector3(target_finish_position.x, finish_trigger_y, target_finish_position.z)
		var finish_shape := finish_area.get_child(0) as CollisionShape3D
		var finish_box := finish_shape.shape as BoxShape3D if is_instance_valid(finish_shape) else null
		if is_instance_valid(finish_box):
			finish_box.size = Vector3(14.0, 2.5, 2.4) if _active_level_id != MOUNTAIN_WIND_PASS_LEVEL_ID else Vector3(20.0, 4.0, 20.0)
	var finish_line := get_node_or_null("FinishLine") as Node3D
	if is_instance_valid(finish_line):
		finish_line.position = Vector3(target_finish_position.x, 0.18 if _active_level_id != MOUNTAIN_WIND_PASS_LEVEL_ID else 49.0, target_finish_position.z)
		finish_line.scale = Vector3(0.55, 1.0, 1.0) if _active_level_id == FOREST_ROOT_BRIDGE_LEVEL_ID else Vector3.ONE
	_players_at_finish.clear()
	for checkpoint_area: Area3D in checkpoint_areas:
		if is_instance_valid(checkpoint_area):
			var should_monitor := String(checkpoint_area.get_meta("level_id", DEFAULT_LEVEL_ID)) == _active_level_id
			if checkpoint_area.monitoring != should_monitor:
				# Level changes can be requested while an Area3D body_entered
				# callback is still dispatching. Monitoring changes must be
				# deferred until the physics server is outside that signal.
				checkpoint_area.set_deferred("monitoring", should_monitor)
	var bridge_marker := get_node_or_null("ForestBridgeCheckpointMarker") as Node3D
	if is_instance_valid(bridge_marker):
		bridge_marker.visible = _active_level_id == FOREST_ROOT_BRIDGE_LEVEL_ID
	var mountain_marker := get_node_or_null("MountainPassCheckpointMarker") as Node3D
	if is_instance_valid(mountain_marker):
		mountain_marker.visible = _active_level_id == MOUNTAIN_WIND_PASS_LEVEL_ID
	set_active_checkpoint(0)

func get_level_spawn_position(level_id: String) -> Vector3:
	if level_id == FOREST_ROOT_BRIDGE_LEVEL_ID:
		return FOREST_ROOT_BRIDGE_SPAWN_POSITION
	if level_id == MOUNTAIN_WIND_PASS_LEVEL_ID:
		return MOUNTAIN_WIND_PASS_SPAWN_POSITION
	return DEFAULT_LEVEL_SPAWN_POSITION

func get_active_level_id() -> String:
	return _active_level_id

func get_camp_spawn_position(player_index: int = 0) -> Vector3:
	# Two safe spawn points sit in the open clearing beside the campfire, away
	# from tents, cabin walls and the expedition course entrance.
	return Vector3(-7.0 if player_index % 2 == 0 else 5.0, 0.0, 12.0)

func set_free_exploration_mode(enabled: bool) -> void:
	# Expeditions are optional activities inside the persistent world. In hub
	# mode, hide the artificial finish strip/plaza and disable the run trigger;
	# the actual terrain and all routes remain available to walk beyond them.
	if is_instance_valid(finish_area):
		finish_area.monitoring = not enabled
	var finish_line := get_node_or_null("FinishLine") as Node3D
	if is_instance_valid(finish_line):
		finish_line.visible = not enabled
	var finish_plaza := get_node_or_null("FinishPlaza") as Node3D
	if is_instance_valid(finish_plaza):
		finish_plaza.visible = not enabled
	if enabled:
		# Hide mission-only memories while roaming. When returning to a mission,
		# leave visibility untouched so the snapshot can restore collected IDs.
		for heart in heart_nodes:
			if is_instance_valid(heart):
				heart.visible = false
		set_gate_open(true)

func _on_checkpoint_body_entered(body: Node3D, checkpoint_id: int, respawn_position: Vector3) -> void:
	if not is_instance_valid(body) or not body.is_in_group("players"):
		return
	if checkpoint_id <= _active_checkpoint_id:
		return
	set_active_checkpoint(checkpoint_id)
	checkpoint_activated.emit(checkpoint_id, respawn_position)

func set_active_checkpoint(checkpoint_id: int) -> void:
	_active_checkpoint_id = maxi(checkpoint_id, 0)
	for index: int in range(_checkpoint_materials.size()):
		var active := index + 1 <= _active_checkpoint_id
		var material := _checkpoint_materials[index]
		material.albedo_color = Color("#e8bf66") if active else Color("#526c74")
		material.emission = (Color("#e8bf66") * 0.58) if active else (Color("#253a42") * 0.16)

func get_active_checkpoint_id() -> int:
	return _active_checkpoint_id

func _on_hazard_body_entered(body: Node3D) -> void:
	if is_instance_valid(body) and body.is_in_group("players"):
		hazard_contact.emit(body, 25)

func _build_item_pickups() -> void:
	_create_item_pickup(&"healing_herb", 0, Vector3(-2.2, 0.95, -20.0))
	_create_item_pickup(&"ancient_key", 1, Vector3(2.4, 1.05, -39.0))

func _create_item_pickup(item_id: StringName, pickup_id: int, pickup_position: Vector3) -> void:
	var area := Area3D.new()
	area.name = "Pickup_%s" % String(item_id)
	area.position = pickup_position
	area.collision_layer = 0
	area.collision_mask = PhysicsLayers.PLAYER
	area.monitoring = true
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.05
	collision.shape = shape
	area.add_child(collision)

	var visual_root := Node3D.new()
	visual_root.name = "Visual"
	area.add_child(visual_root)
	var material := StandardMaterial3D.new()
	material.roughness = 0.38
	material.metallic = 0.12
	var mesh_instance := MeshInstance3D.new()
	if item_id == &"healing_herb":
		material.albedo_color = Color("#74d58c")
		material.emission_enabled = true
		material.emission = Color("#2c9c62") * 0.24
		var leaf := SphereMesh.new()
		leaf.radius = 0.34
		leaf.height = 0.72
		mesh_instance.mesh = leaf
		mesh_instance.scale = Vector3(0.65, 1.35, 0.42)
	else:
		material.albedo_color = Color("#f3c65e")
		material.metallic = 0.78
		var ring := TorusMesh.new()
		ring.inner_radius = 0.12
		ring.outer_radius = 0.25
		mesh_instance.mesh = ring
		mesh_instance.scale = Vector3.ONE * 1.1
	mesh_instance.material_override = material
	visual_root.add_child(mesh_instance)
	area.body_entered.connect(_on_item_pickup_body_entered.bind(item_id, pickup_id))
	add_child(area)
	item_pickups[pickup_id] = area
	_animated_item_visuals.append(visual_root)

func _on_item_pickup_body_entered(body: Node3D, item_id: StringName, pickup_id: int) -> void:
	if is_instance_valid(body) and body.is_in_group("players"):
		item_collected.emit(body, item_id, pickup_id)

func _build_score_pickups() -> void:
	for pickup_id: int in range(SCORE_PICKUP_POSITIONS.size()):
		_create_score_pickup(pickup_id, SCORE_PICKUP_POSITIONS[pickup_id])

func _create_score_pickup(pickup_id: int, pickup_position: Vector3) -> void:
	var area := Area3D.new()
	area.name = "ScorePickup_%02d" % pickup_id
	area.position = pickup_position
	area.collision_layer = 0
	area.collision_mask = PhysicsLayers.PLAYER
	area.monitoring = true
	var collision := CollisionShape3D.new()
	var trigger := SphereShape3D.new()
	trigger.radius = 1.30
	collision.shape = trigger
	area.add_child(collision)

	var visual := Node3D.new()
	visual.name = "Visual"
	area.add_child(visual)
	var coin_material := StandardMaterial3D.new()
	coin_material.albedo_color = Color("#d8ad5a")
	coin_material.metallic = 0.62
	coin_material.roughness = 0.34
	coin_material.emission_enabled = true
	coin_material.emission = Color("#a8752d") * 0.10
	var coin_mesh := TorusMesh.new()
	coin_mesh.inner_radius = 0.16
	coin_mesh.outer_radius = 0.34
	coin_mesh.rings = 8
	coin_mesh.ring_segments = 12
	var coin := MeshInstance3D.new()
	coin.name = "ScoreCoin"
	coin.mesh = coin_mesh
	coin.material_override = coin_material
	coin.rotation.x = PI * 0.5
	visual.add_child(coin)
	var center_mesh := SphereMesh.new()
	center_mesh.radius = 0.13
	center_mesh.height = 0.26
	center_mesh.radial_segments = 8
	var center := MeshInstance3D.new()
	center.name = "ScoreCore"
	center.mesh = center_mesh
	center.material_override = coin_material
	visual.add_child(center)

	# Make the value readable from the normal third-person camera distance.
	var value_label := Label3D.new()
	value_label.name = "ScoreValue"
	value_label.text = "+%d" % SCORE_PICKUP_VALUE
	value_label.font_size = 42
	value_label.pixel_size = 0.0045
	value_label.position = Vector3(0.0, 0.76, 0.0)
	value_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	value_label.modulate = Color("#f0d39a")
	value_label.outline_size = 6
	value_label.outline_modulate = Color("#30271d", 0.92)
	visual.add_child(value_label)

	area.body_entered.connect(_on_score_pickup_body_entered.bind(pickup_id, SCORE_PICKUP_VALUE))
	add_child(area)
	score_pickups[pickup_id] = area
	_animated_score_visuals.append(visual)
	_score_visual_phase_offsets.append(float(pickup_id))

func _on_score_pickup_body_entered(body: Node3D, pickup_id: int, score_value: int) -> void:
	if is_instance_valid(body) and body.is_in_group("players"):
		score_pickup_collected.emit(body, pickup_id, score_value)

func set_score_pickup_collected(pickup_id: int) -> void:
	if not score_pickups.has(pickup_id):
		return
	var area := score_pickups[pickup_id] as Area3D
	if is_instance_valid(area):
		# Collection can originate inside body_entered. Physics monitoring
		# must be changed after the in/out signal has finished dispatching.
		area.set_deferred("monitoring", false)
		area.visible = false

func reset_score_pickups() -> void:
	for pickup_value: Variant in score_pickups.values():
		var area := pickup_value as Area3D
		if is_instance_valid(area):
			area.set_deferred("monitoring", true)
			area.visible = true

func get_visible_score_pickups() -> int:
	var count := 0
	for pickup_value: Variant in score_pickups.values():
		var area := pickup_value as Area3D
		if is_instance_valid(area) and area.visible:
			count += 1
	return count

func set_item_collected(pickup_id: int) -> void:
	if not item_pickups.has(pickup_id):
		return
	var area: Area3D = item_pickups[pickup_id]
	if is_instance_valid(area):
		area.set_deferred("monitoring", false)
		area.visible = false

func reset_item_pickups() -> void:
	for pickup_id: Variant in item_pickups.keys():
		var area: Area3D = item_pickups[pickup_id]
		if is_instance_valid(area):
			area.set_deferred("monitoring", true)
			area.visible = true

func _build_finish_area() -> void:
	finish_area = Area3D.new()
	finish_area.name = "FinishTrigger"
	finish_area.position = Vector3(0.0, 1.25, -54.0)
	finish_area.collision_layer = 0
	finish_area.collision_mask = PhysicsLayers.PLAYER
	finish_area.monitoring = true
	var trigger_shape := CollisionShape3D.new()
	var trigger_box := BoxShape3D.new()
	trigger_box.size = Vector3(14.0, 2.5, 2.4)
	trigger_shape.shape = trigger_box
	finish_area.add_child(trigger_shape)
	finish_area.body_entered.connect(_on_finish_body_entered)
	finish_area.body_exited.connect(_on_finish_body_exited)
	add_child(finish_area)

func _on_finish_body_entered(body: Node3D) -> void:
	if is_instance_valid(body) and body.is_in_group("players"):
		_players_at_finish[body.get_instance_id()] = true

func _on_finish_body_exited(body: Node3D) -> void:
	if is_instance_valid(body):
		_players_at_finish.erase(body.get_instance_id())

func is_player_at_finish(player: Node3D) -> bool:
	return is_instance_valid(player) and _players_at_finish.has(player.get_instance_id())

func set_pad_active(pad_index: int, active: bool) -> void:
	if pad_index < 0 or pad_index >= pad_visuals.size():
		return
	if _pad_active[pad_index] == active:
		return
	_pad_active[pad_index] = active
	var base_color := Color("#edbd55") if pad_index == 0 else Color("#62c8ca")
	var active_color := Color("#fff0a8") if pad_index == 0 else Color("#a5fff0")
	var target_color := active_color if active else base_color
	pad_materials[pad_index].albedo_color = target_color
	pad_materials[pad_index].emission = target_color * (0.65 if active else 0.10)
	var pad_visual := pad_visuals[pad_index]
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(pad_visual, "position:y", 0.045 if active else 0.0, 0.14)

func set_gate_open(open: bool) -> void:
	if gate_open == open:
		return
	gate_open = open
	if not open:
		set_pad_active(0, false)
		set_pad_active(1, false)
	if not is_instance_valid(gate_body):
		return
	gate_collision.set_deferred("disabled", open)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT if open else Tween.EASE_IN_OUT)
	tween.tween_property(gate_visual, "position:y", 5.8 if open else 0.0, 0.55)

func is_player_on_pad(player: Node3D, pad_index: int) -> bool:
	if pad_index < 0 or pad_index >= PAD_POSITIONS.size() or not is_instance_valid(player):
		return false
	var point := PAD_POSITIONS[pad_index]
	var flat_distance := Vector2(player.global_position.x - point.x, player.global_position.z - point.z).length()
	return flat_distance < 1.12 and player.global_position.y < 1.5

func is_player_touching_heart(player: Node3D, heart_index: int) -> bool:
	if heart_index < 0 or heart_index >= HEART_POSITIONS.size() or not is_instance_valid(player):
		return false
	if not heart_nodes[heart_index].visible:
		return false
	return player.global_position.distance_to(heart_nodes[heart_index].global_position) < 1.05

func set_heart_collected(heart_index: int) -> void:
	if heart_index >= 0 and heart_index < heart_nodes.size():
		heart_nodes[heart_index].visible = false

func reset_collectibles() -> void:
	for heart in heart_nodes:
		if is_instance_valid(heart):
			heart.visible = true

func get_visible_hearts() -> int:
	var count := 0
	for heart in heart_nodes:
		if is_instance_valid(heart) and heart.visible:
			count += 1
	return count

func _add_box(position_value: Vector3, size: Vector3, material: Material, solid: bool, node_name: String) -> Node3D:
	var root: Node3D
	if solid:
		var static_body := StaticBody3D.new()
		static_body.collision_layer = PhysicsLayers.WORLD
		static_body.collision_mask = PhysicsLayers.WORLD
		root = static_body
		var collision := CollisionShape3D.new()
		collision.name = "CollisionShape3D"
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		collision.shape = box_shape
		root.add_child(collision)
	else:
		root = Node3D.new()
	root.name = node_name
	root.position = position_value
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	root.add_child(mesh_instance)
	add_child(root)
	return root

func _add_label(text_value: String, position_value: Vector3, font_size: float, color: Color) -> void:
	var label := Label3D.new()
	label.text = text_value
	label.position = position_value
	label.font_size = int(36.0 * font_size)
	label.pixel_size = 0.006
	label.modulate = color
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

func _create_foliage_wind_material() -> ShaderMaterial:
	# GPU deformation breaks the perfect ellipsoid silhouette into irregular
	# leaf masses without new nodes, CPU animation or extra shadow casters.
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_back;
void vertex() {
	float height_mask = clamp(VERTEX.y * 0.48 + 0.52, 0.0, 1.0);
	float phase = TIME * 0.43 + float(INSTANCE_ID) * 1.71;
	float gust = 0.62 + 0.38 * sin(TIME * 0.19 + float(INSTANCE_ID) * 0.07);
	float broad_sway = sin(phase + VERTEX.z * 0.24) * 0.046 * gust;
	float cross_sway = cos(phase * 0.71 + VERTEX.x * 0.29) * 0.025 * gust;
	float lobe_a = sin(VERTEX.x * 4.2 + VERTEX.z * 2.8 + float(INSTANCE_ID) * 0.37);
	float lobe_b = cos(VERTEX.z * 5.1 - VERTEX.y * 3.2 + float(INSTANCE_ID) * 0.19);
	float crown_breakup = lobe_a * lobe_b * 0.205 + sin(VERTEX.y * 7.0 + VERTEX.x * 2.0) * 0.075 + cos(VERTEX.z * 8.0 - VERTEX.x * 3.0) * 0.035;
	VERTEX += NORMAL * crown_breakup;
	VERTEX.x += broad_sway * height_mask;
	VERTEX.z += cross_sway * height_mask;
}
void fragment() {
	float leaf_light = 0.90 + 0.08 * sin(VERTEX.x * 4.8 + VERTEX.z * 3.7) + 0.04 * cos(VERTEX.y * 7.0);
	ALBEDO = COLOR.rgb * leaf_light;
	ROUGHNESS = 0.93;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _unique_material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	# Use a private copy whenever the caller will assign a different texture,
	# UV scale or vertex-color mode. The shared cache remains useful for props,
	# but independent biome surfaces must never overwrite one another.
	return _material(color, roughness, metallic).duplicate() as StandardMaterial3D

func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [color.to_html(), roughness, metallic]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	_materials[key] = material
	return material

func _build_forest_edges() -> void:
	# Two distinct silhouettes share a small number of MultiMesh submissions:
	# rounded broadleaf crowns and layered conifers. Variation is generated once
	# with a fixed seed so every device sees the same forest layout.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261210

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.105
	trunk_mesh.bottom_radius = 0.205
	trunk_mesh.height = 3.15
	trunk_mesh.radial_segments = 12
	var trunk_material := _unique_material(Color.WHITE, 0.96)
	trunk_material.vertex_color_use_as_albedo = true
	trunk_mesh.material = trunk_material

	var broadleaf_mesh := SphereMesh.new()
	broadleaf_mesh.radius = 1.0
	broadleaf_mesh.height = 1.85
	broadleaf_mesh.radial_segments = 18
	broadleaf_mesh.rings = 12
	var broadleaf_material := _create_foliage_wind_material()
	broadleaf_mesh.material = broadleaf_material

	# Soft, layered conifer crowns read more naturally than stacked sharp
	# cones, while remaining one shared mesh and the same 42 MultiMesh tiers.
	var pine_mesh := SphereMesh.new()
	pine_mesh.radius = 1.0
	pine_mesh.height = 1.9
	pine_mesh.radial_segments = 18
	pine_mesh.rings = 12
	var pine_material := _create_foliage_wind_material()
	pine_mesh.material = pine_material

	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.use_colors = true
	trunks.mesh = trunk_mesh
	trunks.instance_count = 28

	var broadleaf_crowns := MultiMesh.new()
	broadleaf_crowns.transform_format = MultiMesh.TRANSFORM_3D
	broadleaf_crowns.use_colors = true
	broadleaf_crowns.mesh = broadleaf_mesh
	broadleaf_crowns.instance_count = 70

	var pathside_collision_faces := PackedVector3Array()
	var pine_tiers := MultiMesh.new()
	pine_tiers.transform_format = MultiMesh.TRANSFORM_3D
	pine_tiers.use_colors = true
	pine_tiers.mesh = pine_mesh
	pine_tiers.instance_count = 42

	var broadleaf_offsets: Array[Vector3] = [
		Vector3(0.0, 3.12, 0.0),
		Vector3(-0.58, 3.18, -0.22),
		Vector3(0.62, 3.36, 0.16),
		Vector3(-0.12, 3.82, 0.22),
		Vector3(0.18, 2.88, -0.38)
	]
	var broadleaf_scales: Array[Vector3] = [
		Vector3(1.04, 0.98, 1.02),
		Vector3(0.78, 0.84, 0.82),
		Vector3(0.76, 0.88, 0.80),
		Vector3(0.67, 0.72, 0.68),
		Vector3(0.70, 0.73, 0.72)
	]
	var pine_heights: Array[float] = [2.35, 3.18, 3.92]
	var pine_widths: Array[float] = [1.08, 0.86, 0.62]

	for row: int in range(14):
		var z_position := 8.0 - float(row) * 4.55 + rng.randf_range(-0.38, 0.38)
		for side_index: int in range(2):
			var side := -1.0 if side_index == 0 else 1.0
			var tree_index := row * 2 + side_index
			var species_index := row
			var scale_value := rng.randf_range(0.82, 1.18)
			var x_position := side * rng.randf_range(8.85, 10.20)
			var tree_position := Vector3(x_position, 0.0, z_position)
			var trunk_basis := Basis().scaled(Vector3.ONE * scale_value)
			var edge_trunk_transform := Transform3D(
				trunk_basis,
				tree_position + Vector3(0.0, 1.575 * scale_value, 0.0)
			)
			trunks.set_instance_transform(tree_index, edge_trunk_transform)
			pathside_collision_faces.append_array(
				_build_frustum_collision_faces(
					edge_trunk_transform.origin,
					0.205 * scale_value,
					0.105 * scale_value,
					3.15 * scale_value,
					8
				)
			)
			var bark_tint := rng.randf_range(0.88, 1.08)
			trunks.set_instance_color(tree_index, Color(0.78, 0.64, 0.49, 1.0) * bark_tint)

			if (row + side_index) % 2 == 0:
				for cluster_index: int in range(5):
					var instance_index := species_index * 5 + cluster_index
					var crown_scale: Vector3 = broadleaf_scales[cluster_index] * scale_value * rng.randf_range(0.88, 1.14)
					var crown_shape := crown_scale * Vector3(
						rng.randf_range(0.86, 1.12),
						rng.randf_range(0.90, 1.12),
						rng.randf_range(0.86, 1.12)
					)
					var crown_basis := Basis(Vector3.UP, rng.randf_range(-0.55, 0.55)).scaled(crown_shape)
					var crown_offset := broadleaf_offsets[cluster_index] + Vector3(
						rng.randf_range(-0.22, 0.22),
						rng.randf_range(-0.15, 0.15),
						rng.randf_range(-0.22, 0.22)
					)
					var crown_position := tree_position + crown_offset * scale_value
					var crown_transform := Transform3D(crown_basis, crown_position)
					broadleaf_crowns.set_instance_transform(instance_index, crown_transform)
					# Foliage remains visual-only: solid canopy hulls can trap
					# a jumping CharacterBody inside the crown. Trunks still collide.
					var foliage_tint := rng.randf_range(0.88, 1.12)
					var base_green := Color(0.16, 0.32, 0.17, 1.0)
					broadleaf_crowns.set_instance_color(instance_index, base_green * foliage_tint)
			else:
				for tier_index: int in range(3):
					var instance_index := species_index * 3 + tier_index
					var tier_width := pine_widths[tier_index] * scale_value
					var tier_height := scale_value * (1.0 if tier_index == 0 else 0.94)
					var tier_basis := Basis(Vector3.UP, rng.randf_range(-0.18, 0.18)).scaled(Vector3(tier_width, tier_height, tier_width))
					var tier_position := tree_position + Vector3(
						rng.randf_range(-0.06, 0.06),
						pine_heights[tier_index] * scale_value,
						rng.randf_range(-0.06, 0.06)
					)
					var tier_transform := Transform3D(tier_basis, tier_position)
					pine_tiers.set_instance_transform(instance_index, tier_transform)
					# Conifer foliage is visual-only for the same reason as
					# broadleaf crowns; the trunk is the physical obstacle.
					var pine_tint := rng.randf_range(0.82, 1.08)
					pine_tiers.set_instance_color(instance_index, Color(0.17, 0.34, 0.22, 1.0) * pine_tint)

	var trunk_instance := MultiMeshInstance3D.new()
	trunk_instance.name = "ForestTrunks"
	trunk_instance.multimesh = trunks
	add_child(trunk_instance)

	var broadleaf_instance := MultiMeshInstance3D.new()
	broadleaf_instance.name = "ForestCanopies"
	broadleaf_instance.multimesh = broadleaf_crowns
	broadleaf_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(broadleaf_instance)

	var pine_instance := MultiMeshInstance3D.new()
	pine_instance.name = "ForestConiferTiers"
	pine_instance.multimesh = pine_tiers
	pine_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pine_instance)

	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.7
	rock_mesh.height = 0.65
	rock_mesh.radial_segments = 12
	rock_mesh.rings = 6
	var rock_material := _unique_material(Color.WHITE, 0.98)
	rock_material.vertex_color_use_as_albedo = true
	rock_mesh.material = rock_material

	var rocks := MultiMesh.new()
	rocks.transform_format = MultiMesh.TRANSFORM_3D
	rocks.use_colors = true
	rocks.mesh = rock_mesh
	rocks.instance_count = 18
	for index: int in range(18):
		var side := -1.0 if index % 2 == 0 else 1.0
		var row := int(index / 2)
		var x_position := side * (8.0 + float((row * 5) % 3) * 0.35)
		var z_position := 6.0 - float(row) * 6.7
		var scale_value := 0.45 + float((row * 7) % 5) * 0.12
		var basis := Basis().scaled(Vector3(scale_value * 1.35, scale_value, scale_value))
		var rock_transform := Transform3D(basis, Vector3(x_position, 0.12 * scale_value, z_position))
		rocks.set_instance_transform(index, rock_transform)
		_append_octahedron_collision_faces(pathside_collision_faces, rock_transform, 0.65 / (2.0 * 0.7))
		var rock_tint := 0.78 + float((row * 3) % 5) * 0.055
		rocks.set_instance_color(index, Color(0.68, 0.72, 0.70, 1.0) * rock_tint)

	var rock_instance := MultiMeshInstance3D.new()
	rock_instance.name = "PathsideRocks"
	rock_instance.multimesh = rocks
	add_child(rock_instance)
	var pathside_collision := _create_batched_static_collision(
		"PathsideObstacleCollision",
		pathside_collision_faces
	)
	add_child(pathside_collision)

func _build_ground_texture() -> Texture2D:
	if is_instance_valid(_ground_texture):
		return _ground_texture
	_ground_texture = WorldAssetCache.get_surface_texture("ground", Color("#796447"), 20261240, 0.88)
	return _ground_texture

func _build_path_texture() -> Texture2D:
	if is_instance_valid(_path_texture):
		return _path_texture
	_path_texture = WorldAssetCache.get_surface_texture("path", Color("#8e7756"), 20261241, 0.92)
	return _path_texture


func get_map_world_size() -> float:
	return MAP_WORLD_SIZE

func get_region_centers() -> Dictionary:
	return {
		"camp": Vector2.ZERO,
		"forest": FOREST_CENTER,
		"mountains": MOUNTAIN_CENTER,
		"coast": COAST_CENTER,
		"depths": DEPTHS_CENTER
	}

func _build_open_world(ground_material: StandardMaterial3D, path_material: StandardMaterial3D, forest_material: StandardMaterial3D, stone_material: StandardMaterial3D) -> void:
	# One shared collision floor keeps the 1.2 km world continuous. Biome
	# overlays stay visual; only genuine paths, platforms and cave walls collide.
	_add_box(
		Vector3(0.0, -0.62, 0.0),
		Vector3(MAP_WORLD_SIZE, 1.14, MAP_WORLD_SIZE),
		ground_material,
		true,
		"WorldGround"
	)
	_build_distant_ridgeline()

	var camp_material := _material(Color("#bba98a"), 0.92)
	camp_material.albedo_texture = _build_path_texture()
	camp_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	camp_material.uv1_scale = Vector3(58.0, 58.0, 1.0)
	var mountain_floor := _unique_material(Color.WHITE, 0.96)
	mountain_floor.albedo_texture = WorldAssetCache.get_surface_texture("mountain_rock", Color("#8b8e88"), 20261221, 0.48)
	mountain_floor.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mountain_floor.uv1_scale = Vector3(44.0, 38.0, 1.0)
	var shore_material := _unique_material(Color.WHITE, 0.95)
	shore_material.albedo_texture = WorldAssetCache.get_surface_texture("shore_sand", Color("#d8c49b"), 20261222, 0.34)
	shore_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	shore_material.uv1_scale = Vector3(56.0, 48.0, 1.0)
	var depths_floor := _unique_material(Color.WHITE, 0.94)
	depths_floor.albedo_texture = WorldAssetCache.get_surface_texture("cave_rock", Color("#414e4e"), 20261223, 0.52)
	depths_floor.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	depths_floor.uv1_scale = Vector3(34.0, 30.0, 1.0)

	_add_organic_ground_patch(Vector3(0.0, -0.026, 0.0), Vector2(104.0, 100.0), camp_material, "CampClearing", 20261233)
	_add_organic_ground_patch(Vector3(FOREST_CENTER.x, -0.026, FOREST_CENTER.y), Vector2(310.0, 320.0), forest_material, "ForestRegion", 20261234)
	_add_organic_ground_patch(Vector3(MOUNTAIN_CENTER.x, -0.026, MOUNTAIN_CENTER.y), Vector2(310.0, 320.0), mountain_floor, "MountainRegion", 20261235)
	_add_organic_ground_patch(Vector3(COAST_CENTER.x, -0.026, COAST_CENTER.y), Vector2(320.0, 290.0), shore_material, "CoastRegion", 20261236)
	_add_organic_ground_patch(Vector3(DEPTHS_CENTER.x, -0.026, DEPTHS_CENTER.y), Vector2(320.0, 330.0), depths_floor, "DepthsRegion", 20261237)

	# The four routes are long, broad bearings from the camp. The shared floor
	# stays walkable between the visible trail segments and all biome boundaries.
	_add_world_route(Vector3(-38.0, 0.0, -24.0), Vector3(-230.0, 0.0, -170.0), 22.0, path_material, "RouteToForest")
	_add_world_route(Vector3(38.0, 0.0, -24.0), Vector3(225.0, 0.0, -205.0), 22.0, path_material, "RouteToMountains")
	_add_world_route(Vector3(38.0, 0.0, 24.0), Vector3(255.0, 0.0, 165.0), 22.0, path_material, "RouteToCoast")
	_add_world_route(Vector3(-38.0, 0.0, 24.0), Vector3(-250.0, 0.0, 190.0), 22.0, path_material, "RouteToDepths")

	_add_label("CAMPAMENTO CENTRAL", Vector3(0.0, 4.4, -40.0), 0.90, Color("#fff0c8"))
	_add_label("EL BOSQUE", Vector3(FOREST_CENTER.x, 8.0, FOREST_CENTER.y), 1.15, Color("#e8f0d7"))
	_add_label("LAS MONTAÑAS", Vector3(MOUNTAIN_CENTER.x, 8.0, MOUNTAIN_CENTER.y), 1.15, Color("#f0eee8"))
	_add_label("LA COSTA", Vector3(COAST_CENTER.x, 6.0, COAST_CENTER.y), 1.15, Color("#fff0d6"))
	_add_label("LAS PROFUNDIDADES", Vector3(DEPTHS_CENTER.x, 7.0, DEPTHS_CENTER.y - 70.0), 1.0, Color("#d6e6e2"))

	_report_build_progress("Construyendo el campamento…", 0.20)
	_build_central_camp()
	await get_tree().process_frame
	_report_build_progress("Plantando el gran bosque…", 0.30)
	await _build_forest_grove()
	_report_build_progress("Añadiendo vegetación del bosque…", 0.42)
	await _build_forest_understory()
	_report_build_progress("Descubriendo ruinas y senderos del bosque…", 0.49)
	_build_forest_landmarks()
	await get_tree().process_frame
	_report_build_progress("Levantando las montañas…", 0.53)
	await _build_mountain_range(stone_material)
	_report_build_progress("Preparando las laderas…", 0.64)
	await _build_mountain_foothills(stone_material)
	_report_build_progress("Construyendo la costa y el agua…", 0.73)
	await _build_coastline()
	_report_build_progress("Añadiendo espuma y orilla…", 0.84)
	await get_tree().process_frame
	_build_coast_foam()
	_report_build_progress("Abriendo las profundidades…", 0.88)
	await get_tree().process_frame
	_build_depths_entrance(stone_material)
	_build_depths_details(stone_material)
	_report_build_progress("Marcando lugares por descubrir…", 0.92)
	_build_discovery_sites()

func _build_distant_ridgeline() -> void:
	# A distant, low-contrast ridge gives the world a readable horizon instead
	# of letting the continuous ground plane dissolve into an empty beige void.
	# Every hill is a visual-only instance in one MultiMesh: no new colliders,
	# per-object nodes, animated work or shadow-map submissions are introduced.
	var ridge_mesh := SphereMesh.new()
	ridge_mesh.radius = 1.0
	ridge_mesh.height = 2.0
	ridge_mesh.radial_segments = 20
	ridge_mesh.rings = 12
	var ridge_material := _unique_material(Color.WHITE, 0.99)
	ridge_material.vertex_color_use_as_albedo = true
	ridge_mesh.material = ridge_material

	var ridges := MultiMesh.new()
	ridges.transform_format = MultiMesh.TRANSFORM_3D
	ridges.use_colors = true
	ridges.mesh = ridge_mesh
	ridges.instance_count = 40

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261232
	for index: int in range(ridges.instance_count):
		var angle := TAU * float(index) / float(ridges.instance_count) + rng.randf_range(-0.045, 0.045)
		var distance := rng.randf_range(505.0, 555.0)
		var width := rng.randf_range(132.0, 190.0)
		var height := rng.randf_range(58.0, 94.0)
		var depth := rng.randf_range(74.0, 118.0)
		var hill_basis := Basis(Vector3.UP, angle + PI * 0.5).scaled(Vector3(width, height, depth))
		var hill_position := Vector3(cos(angle) * distance, -13.0 + rng.randf_range(-7.0, 3.0), sin(angle) * distance)
		ridges.set_instance_transform(index, Transform3D(hill_basis, hill_position))
		var shade := rng.randf_range(0.88, 1.08)
		ridges.set_instance_color(index, Color(0.43, 0.56, 0.46, 1.0) * shade)

	var ridge_instance := MultiMeshInstance3D.new()
	ridge_instance.name = "DistantRidgeline"
	ridge_instance.multimesh = ridges
	ridge_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ridge_instance)

func _add_organic_ground_patch(
	center: Vector3,
	size: Vector2,
	source_material: StandardMaterial3D,
	node_name: String,
	seed_value: int
) -> void:
	# The biome overlays used to be large rectangles with visible hard seams.
	# This fan mesh keeps the same surface textures but gives each region an
	# irregular outline and fades its outer edge into the continuous ground.
	var segments := 64
	var ring_factors: Array[float] = [0.34, 0.66, 0.84, 0.94, 1.0]
	var ring_opacities: Array[float] = [1.0, 1.0, 1.0, 0.52, 0.0]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	vertices.append(Vector3.ZERO)
	normals.append(Vector3.UP)
	uvs.append(Vector2(0.5, 0.5))
	colors.append(Color.WHITE)

	var edge_variation: Array[float] = []
	for segment in range(segments):
		var angle := TAU * float(segment) / float(segments)
		var wave := sin(angle * 3.0 + float(seed_value) * 0.013) * 0.035
		wave += sin(angle * 7.0 + float(seed_value) * 0.021) * 0.022
		edge_variation.append(clampf(1.0 + wave + rng.randf_range(-0.018, 0.018), 0.91, 1.09))

	for ring_index in range(ring_factors.size()):
		var ring_radius := ring_factors[ring_index]
		var opacity := ring_opacities[ring_index]
		for segment in range(segments):
			var angle := TAU * float(segment) / float(segments)
			var radius := ring_radius * edge_variation[segment]
			var local_x := cos(angle) * size.x * 0.5 * radius
			var local_z := sin(angle) * size.y * 0.5 * radius
			vertices.append(Vector3(local_x, 0.0, local_z))
			normals.append(Vector3.UP)
			uvs.append(Vector2(0.5 + local_x / size.x, 0.5 + local_z / size.y))
			colors.append(Color(1.0, 1.0, 1.0, opacity))

	for segment in range(segments):
		var next_segment := (segment + 1) % segments
		var first_ring := 1
		indices.append_array(PackedInt32Array([
			0,
			first_ring + next_segment,
			first_ring + segment
		]))

	for ring_index in range(1, ring_factors.size()):
		var inner_start := 1 + (ring_index - 1) * segments
		var outer_start := 1 + ring_index * segments
		for segment in range(segments):
			var next_segment := (segment + 1) % segments
			var inner_a := inner_start + segment
			var inner_b := inner_start + next_segment
			var outer_a := outer_start + segment
			var outer_b := outer_start + next_segment
			indices.append_array(PackedInt32Array([
				inner_a, inner_b, outer_a,
				inner_b, outer_b, outer_a
			]))

	var patch_mesh := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	patch_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var patch_material := source_material.duplicate() as StandardMaterial3D
	patch_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	patch_material.vertex_color_use_as_albedo = true
	patch_mesh.surface_set_material(0, patch_material)

	var root := Node3D.new()
	root.name = node_name
	root.position = center
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "OrganicSurface"
	mesh_instance.mesh = patch_mesh
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh_instance)
	add_child(root)

func _build_discovery_sites() -> void:
	var zone_colors: Dictionary = {
		"camp": Color("#f1c66c"),
		"forest": Color("#a3d08b"),
		"mountains": Color("#9fc9e8"),
		"coast": Color("#7ed7d0"),
		"depths": Color("#b7a5ed")
	}
	var pedestal_material := _material(Color("#68645b"), 0.94)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.56
	ring_mesh.outer_radius = 0.70
	ring_mesh.rings = 8
	ring_mesh.ring_segments = 20
	for site: Dictionary in DISCOVERY_SITES:
		var discovery_id := String(site.get("id", ""))
		if discovery_id.is_empty():
			continue
		var zone_id := String(site.get("zone_id", "camp"))
		var accent: Color = zone_colors.get(zone_id, Color("#f1c66c"))
		var site_position: Vector3 = site.get("position", Vector3.ZERO)
		var marker := Node3D.new()
		marker.name = "Discovery_%s" % discovery_id
		marker.position = site_position
		marker.set_meta("discovery_id", discovery_id)
		marker.set_meta("zone_id", zone_id)
		add_child(marker)

		var pedestal_mesh := CylinderMesh.new()
		pedestal_mesh.top_radius = 0.42
		pedestal_mesh.bottom_radius = 0.56
		pedestal_mesh.height = 0.40
		pedestal_mesh.radial_segments = 9
		pedestal_mesh.material = pedestal_material
		var pedestal := MeshInstance3D.new()
		pedestal.name = "Pedestal"
		pedestal.mesh = pedestal_mesh
		pedestal.position.y = 0.20
		marker.add_child(pedestal)

		var ring_material := _material(accent, 0.36, 0.22)
		ring_material.emission_enabled = true
		ring_material.emission = accent * 0.22
		var ring := MeshInstance3D.new()
		ring.name = "GroundRing"
		ring.mesh = ring_mesh
		ring.material_override = ring_material
		ring.rotation.x = PI * 0.5
		ring.position.y = 0.055
		marker.add_child(ring)

		var crystal_mesh := CylinderMesh.new()
		crystal_mesh.top_radius = 0.0
		crystal_mesh.bottom_radius = 0.29
		crystal_mesh.height = 0.88
		crystal_mesh.radial_segments = 6
		crystal_mesh.rings = 2
		var crystal_material := _material(accent, 0.26, 0.30)
		crystal_material.emission_enabled = true
		crystal_material.emission = accent * 0.48
		crystal_mesh.material = crystal_material
		var crystal := MeshInstance3D.new()
		crystal.name = "Crystal"
		crystal.mesh = crystal_mesh
		crystal.position.y = 1.08
		marker.add_child(crystal)
		discovery_crystals[discovery_id] = crystal
		_animated_discovery_crystals.append(crystal)
		_discovery_visual_phase_offsets.append(float(crystal.get_instance_id() % 17))

		var hint := Label3D.new()
		hint.name = "DiscoveryHint"
		hint.text = "?"
		hint.position.y = 2.10
		hint.font_size = 40
		hint.pixel_size = 0.006
		hint.modulate = Color("#fff4d7")
		hint.outline_size = 8
		hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.add_child(hint)
		discovery_labels[discovery_id] = hint

		var area := Area3D.new()
		area.name = "DiscoveryArea"
		area.position.y = 0.92
		area.collision_layer = 0
		area.collision_mask = PhysicsLayers.PLAYER
		area.monitoring = true
		area.monitorable = false
		var sensor := CollisionShape3D.new()
		sensor.name = "DiscoverySensor"
		var sensor_shape := SphereShape3D.new()
		sensor_shape.radius = 5.0
		sensor.shape = sensor_shape
		area.add_child(sensor)
		area.body_entered.connect(_on_discovery_body_entered.bind(discovery_id))
		marker.add_child(area)
		discovery_areas[discovery_id] = area
		discovery_markers[discovery_id] = marker

func _on_discovery_body_entered(body: Node3D, discovery_id: String) -> void:
	if not is_instance_valid(body) or not body.is_in_group("players"):
		return
	if _discovered_locations.has(discovery_id):
		return
	location_discovered.emit(body, discovery_id)

func get_discovery_catalog() -> Array[Dictionary]:
	return DISCOVERY_SITES.duplicate(true)

func get_discovery_data(discovery_id: String) -> Dictionary:
	for site: Dictionary in DISCOVERY_SITES:
		if String(site.get("id", "")) == discovery_id:
			return site.duplicate(true)
	return {}

func get_discovery_total() -> int:
	return DISCOVERY_SITES.size()

func get_discovered_count() -> int:
	return _discovered_locations.size()

func get_discovered_ids() -> Array[String]:
	var result: Array[String] = []
	for discovery_id: Variant in _discovered_locations.keys():
		result.append(String(discovery_id))
	result.sort()
	return result

func set_location_discovered(discovery_id: String) -> void:
	if _discovered_locations.has(discovery_id):
		return
	_discovered_locations[discovery_id] = true
	var area := discovery_areas.get(discovery_id) as Area3D
	if is_instance_valid(area):
		area.set_deferred("monitoring", false)
	var hint := discovery_labels.get(discovery_id) as Label3D
	if is_instance_valid(hint):
		hint.text = "✓"
		hint.modulate = Color("#a9e3b4")
	var crystal := discovery_crystals.get(discovery_id) as MeshInstance3D
	if is_instance_valid(crystal) and crystal.material_override is StandardMaterial3D:
		var discovered_material := (crystal.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		discovered_material.emission = Color("#82d9a1") * 0.24
		crystal.material_override = discovered_material

func restore_discoveries(discovery_ids: Array[String]) -> void:
	for discovery_id: String in discovery_ids:
		set_location_discovered(discovery_id)

func _add_world_route(start: Vector3, finish: Vector3, width: float, material: Material, node_name: String) -> void:
	var direction := finish - start
	var midpoint := (start + finish) * 0.5
	var route := _add_box(
		Vector3(midpoint.x, -0.033, midpoint.z),
		Vector3(width, 0.035, direction.length() + width),
		material,
		false,
		node_name
	)
	route.rotation.y = atan2(direction.x, direction.z)

func _build_side_fence(side: float, node_name: String) -> StaticBody3D:
	# The open timber fence sits just outside the fifteen-metre playable lane.
	# Its rendered beams and simple convex colliders share one static body, so
	# players cannot occupy the rails and the camera can resolve against them.
	var fence_root := StaticBody3D.new()
	fence_root.name = node_name
	fence_root.position = Vector3(0.0, 0.0, -22.0)
	fence_root.collision_layer = PhysicsLayers.WORLD
	fence_root.collision_mask = PhysicsLayers.PLAYER
	var timber_material := _material(Color("#8d7452"), 0.88)

	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.065
	post_mesh.bottom_radius = 0.085
	post_mesh.height = 0.90
	post_mesh.radial_segments = 12
	post_mesh.material = timber_material
	var posts := MultiMesh.new()
	posts.transform_format = MultiMesh.TRANSFORM_3D
	posts.mesh = post_mesh
	posts.instance_count = 15
	for post_index: int in range(posts.instance_count):
		var local_z := -28.0 + float(post_index) * 4.0
		var post_position := Vector3(side * 8.0, 0.46, local_z)
		posts.set_instance_transform(post_index, Transform3D(Basis.IDENTITY, post_position))
		var post_shape := CylinderShape3D.new()
		post_shape.radius = 0.09
		post_shape.height = 0.92
		var post_collision := CollisionShape3D.new()
		post_collision.name = "FencePostCollision_%02d" % post_index
		post_collision.shape = post_shape
		post_collision.position = post_position
		fence_root.add_child(post_collision)
	var post_instance := MultiMeshInstance3D.new()
	post_instance.name = "FencePosts"
	post_instance.multimesh = posts
	fence_root.add_child(post_instance)

	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.16, 0.13, 56.0)
	rail_mesh.material = timber_material
	var rails := MultiMesh.new()
	rails.transform_format = MultiMesh.TRANSFORM_3D
	rails.mesh = rail_mesh
	rails.instance_count = 2
	var rail_collision_size := Vector3(0.20, 0.18, 56.2)
	for rail_index: int in range(2):
		var rail_height := 0.28 if rail_index == 0 else 0.72
		var rail_position := Vector3(side * 8.0, rail_height, 0.0)
		rails.set_instance_transform(rail_index, Transform3D(Basis.IDENTITY, rail_position))
		var rail_shape := BoxShape3D.new()
		rail_shape.size = rail_collision_size
		var rail_collision := CollisionShape3D.new()
		rail_collision.name = "FenceRailCollision_%d" % rail_index
		rail_collision.shape = rail_shape
		rail_collision.position = rail_position
		fence_root.add_child(rail_collision)
	var rail_instance := MultiMeshInstance3D.new()
	rail_instance.name = "FenceRails"
	rail_instance.multimesh = rails
	fence_root.add_child(rail_instance)

	# Diagonal timber braces finish the open fence without adding collision.
	var brace_mesh := BoxMesh.new()
	brace_mesh.size = Vector3(0.10, 0.11, 8.05)
	brace_mesh.material = timber_material
	var braces := MultiMesh.new()
	braces.transform_format = MultiMesh.TRANSFORM_3D
	braces.mesh = brace_mesh
	braces.instance_count = 14
	var brace_index := 0
	var brace_angle := atan2(0.42, 8.0)
	for span_index: int in range(7):
		var span_center_z := -24.0 + float(span_index) * 8.0
		braces.set_instance_transform(brace_index, Transform3D(Basis(Vector3.RIGHT, brace_angle), Vector3(side * 8.0, 0.50, span_center_z)))
		brace_index += 1
		braces.set_instance_transform(brace_index, Transform3D(Basis(Vector3.RIGHT, -brace_angle), Vector3(side * 8.0, 0.50, span_center_z)))
		brace_index += 1
	var brace_instance := MultiMeshInstance3D.new()
	brace_instance.name = "FenceDiagonalBraces"
	brace_instance.multimesh = braces
	brace_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fence_root.add_child(brace_instance)
	add_child(fence_root)
	return fence_root

func _build_central_camp() -> void:
	# Three shelter silhouettes and a lit fire make the hub readable from the
	# four approaches without a high node count or extra physics bodies.
	_create_camp_tent("CampTentNorth", Vector3(-18.0, 0.0, 21.0), Color("#8b9b80"))
	_create_camp_tent("CampTentEast", Vector3(18.0, 0.0, 21.0), Color("#b28a62"))
	_create_camp_tent("CampShelter", Vector3(0.0, 0.0, 35.0), Color("#777f83"))

	var fire_root := Node3D.new()
	fire_root.name = "Campfire"
	fire_root.position = Vector3(-2.0, 0.0, 15.0)
	add_child(fire_root)

	var fire_ring_mesh := TorusMesh.new()
	fire_ring_mesh.inner_radius = 1.05
	fire_ring_mesh.outer_radius = 1.42
	fire_ring_mesh.rings = 8
	fire_ring_mesh.ring_segments = 20
	var ring_material := _material(Color("#555b57"), 0.92)
	var fire_ring := MeshInstance3D.new()
	fire_ring.mesh = fire_ring_mesh
	fire_ring.material_override = ring_material
	fire_ring.rotation.x = PI * 0.5
	fire_ring.position.y = 0.12
	fire_root.add_child(fire_ring)

	var ember_material := _material(Color("#ff9a49"), 0.45)
	ember_material.emission_enabled = true
	ember_material.emission = Color("#ff632c") * 0.85
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.42
	flame_mesh.height = 1.25
	flame_mesh.radial_segments = 10
	flame_mesh.rings = 6
	var flame := MeshInstance3D.new()
	flame.name = "CampfireFlame"
	flame.mesh = flame_mesh
	flame.material_override = ember_material
	flame.scale = Vector3(0.64, 1.0, 0.64)
	flame.position.y = 0.78
	fire_root.add_child(flame)
	_campfire_flame = flame

	var fire_light := OmniLight3D.new()
	fire_light.name = "CampfireLight"
	fire_light.position = Vector3(0.0, 2.0, 0.0)
	fire_light.light_color = Color("#ffad68")
	fire_light.light_energy = 0.70
	fire_light.omni_range = 18.0
	fire_light.shadow_enabled = false
	fire_root.add_child(fire_light)
	_campfire_light = fire_light

	# The hub now reads as a small lived-in settlement around the original
	# tents and fire. Buildings use a handful of static wall colliders; roofs,
	# signs and market props remain visual-only to keep mobile physics light.
	_create_camp_cabin("CampMissionLodge", Vector3(-38.0, 0.0, -2.0), Color("#8d7452"), Color("#b46d45"), "CASA DE EXPEDICIONES")
	_create_camp_cabin("CampWorkshop", Vector3(38.0, 0.0, -2.0), Color("#68756f"), Color("#596e70"), "TALLER")
	_create_camp_market_stall(Vector3(45.0, 0.0, 15.0))
	_build_camp_paths()

	# Interactive stations are attached
func _create_camp_cabin(node_name: String, world_position: Vector3, wall_color: Color, roof_color: Color, sign_text: String) -> void:
	var root := Node3D.new()
	root.name = node_name
	root.position = world_position
	add_child(root)
	var wall_material := _material(wall_color, 0.92)
	var roof_material := _material(roof_color, 0.88)
	var trim_material := _material(Color("#d4b77d"), 0.62)
	var dark_material := _material(Color("#303b36"), 0.96)
	var facade_trim_material := _material(Color("#a98259"), 0.78)
	var wall_body := StaticBody3D.new()
	wall_body.name = "BuildingCollision"
	wall_body.collision_layer = PhysicsLayers.WORLD
	wall_body.collision_mask = PhysicsLayers.PLAYER
	root.add_child(wall_body)
	var wall_specs: Array[Dictionary] = [
		{"name": "WallLeft", "position": Vector3(-4.0, 2.0, 0.0), "size": Vector3(0.28, 4.0, 7.2)},
		{"name": "WallRight", "position": Vector3(4.0, 2.0, 0.0), "size": Vector3(0.28, 4.0, 7.2)},
		{"name": "WallBack", "position": Vector3(0.0, 2.0, -3.55), "size": Vector3(8.0, 4.0, 0.28)},
		{"name": "WallFrontLeft", "position": Vector3(-2.75, 2.0, 3.55), "size": Vector3(2.5, 4.0, 0.28)},
		{"name": "WallFrontRight", "position": Vector3(2.75, 2.0, 3.55), "size": Vector3(2.5, 4.0, 0.28)}
	]
	for wall_spec: Dictionary in wall_specs:
		var wall_mesh := BoxMesh.new()
		wall_mesh.size = wall_spec["size"]
		wall_mesh.material = wall_material
		var wall_visual := MeshInstance3D.new()
		wall_visual.name = String(wall_spec["name"])
		wall_visual.mesh = wall_mesh
		wall_visual.position = wall_spec["position"]
		root.add_child(wall_visual)
		var wall_shape := BoxShape3D.new()
		wall_shape.size = wall_spec["size"]
		var wall_collision := CollisionShape3D.new()
		wall_collision.name = String(wall_spec["name"]) + "Collision"
		wall_collision.shape = wall_shape
		wall_collision.position = wall_spec["position"]
		wall_body.add_child(wall_collision)
	for roof_side: int in range(2):
		var side := -1.0 if roof_side == 0 else 1.0
		var roof_mesh := BoxMesh.new()
		roof_mesh.size = Vector3(5.15, 0.30, 8.0)
		roof_mesh.material = roof_material
		var roof_panel := MeshInstance3D.new()
		roof_panel.name = "RoofPanelLeft" if roof_side == 0 else "RoofPanelRight"
		roof_panel.mesh = roof_mesh
		roof_panel.position = Vector3(side * 2.28, 4.12, 0.0)
		roof_panel.rotation.z = side * -0.48
		root.add_child(roof_panel)
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(1.45, 2.65, 0.10)
	door_mesh.material = dark_material
	var door := MeshInstance3D.new()
	door.name = "OpenDoorway"
	door.mesh = door_mesh
	door.position = Vector3(0.0, 1.32, 3.70)
	root.add_child(door)
	for window_side: int in range(2):
		var side := -1.0 if window_side == 0 else 1.0
		var window_mesh := BoxMesh.new()
		window_mesh.size = Vector3(0.92, 0.86, 0.08)
		var window_material := _material(Color("#d8b77c"), 0.34, 0.12)
		window_material.emission_enabled = true
		window_material.emission = Color("#d99b55") * 0.16
		var window := MeshInstance3D.new()
		window.name = "Window_%d" % window_side
		window.mesh = window_mesh
		window.material_override = window_material
		window.position = Vector3(side * 2.2, 2.35, 3.72)
		root.add_child(window)
	var sign_mesh_data := BoxMesh.new()
	sign_mesh_data.size = Vector3(4.8, 0.70, 0.18)
	sign_mesh_data.material = dark_material
	var sign_mesh := MeshInstance3D.new()
	sign_mesh.name = "BuildingSign"
	sign_mesh.mesh = sign_mesh_data
	sign_mesh.position = Vector3(0.0, 4.55, 3.80)
	root.add_child(sign_mesh)
	var sign_label := Label3D.new()
	sign_label.name = "BuildingSignText"
	sign_label.text = "CASA DE\nEXPEDICIONES" if sign_text == "CASA DE EXPEDICIONES" else sign_text
	# The front face of the sign is at Z=3.89. Keep the text just in front of it
	# so the board cannot occlude its own lettering from the third-person camera.
	sign_label.position = Vector3(0.0, 4.57, 3.94)
	sign_label.font_size = 20 if sign_text.length() > 15 else 24
	sign_label.pixel_size = 0.0048
	sign_label.modulate = Color("#fff0cf")
	sign_label.outline_size = 6
	sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(sign_label)
	var porch_mesh := BoxMesh.new()
	porch_mesh.size = Vector3(3.2, 0.18, 1.7)
	porch_mesh.material = trim_material
	var porch := MeshInstance3D.new()
	porch.name = "FrontPorch"
	porch.mesh = porch_mesh
	porch.position = Vector3(0.0, 0.12, 4.15)
	root.add_child(porch)

	# A few structural trims give the procedural cabin a clearer silhouette:
	# ridge cap, front fascia, and timber supports. These are shared-material
	# static meshes and do not add physics bodies or per-frame work.
	var ridge_mesh := BoxMesh.new()
	ridge_mesh.size = Vector3(0.24, 0.24, 8.15)
	ridge_mesh.material = facade_trim_material
	var ridge := MeshInstance3D.new()
	ridge.name = "RoofRidge"
	ridge.mesh = ridge_mesh
	ridge.position = Vector3(0.0, 5.18, 0.0)
	root.add_child(ridge)

	var fascia_mesh := BoxMesh.new()
	fascia_mesh.size = Vector3(9.0, 0.20, 0.18)
	fascia_mesh.material = facade_trim_material
	var fascia := MeshInstance3D.new()
	fascia.name = "FrontFascia"
	fascia.mesh = fascia_mesh
	fascia.position = Vector3(0.0, 3.06, 3.78)
	root.add_child(fascia)

	for support_index: int in range(2):
		var side := -1.0 if support_index == 0 else 1.0
		var support_mesh := BoxMesh.new()
		support_mesh.size = Vector3(0.18, 3.05, 0.18)
		support_mesh.material = facade_trim_material
		var support := MeshInstance3D.new()
		support.name = "FrontTimberSupport_%d" % support_index
		support.mesh = support_mesh
		support.position = Vector3(side * 3.78, 1.72, 3.77)
		root.add_child(support)

func _create_camp_market_stall(world_position: Vector3) -> void:
	var root := Node3D.new()
	root.name = "CampMarketStall"
	root.position = world_position
	add_child(root)
	var wood := _material(Color("#76533a"), 0.90)
	var canvas := _material(Color("#b9784c"), 0.88)
	var counter_material := _material(Color("#92714f"), 0.86)
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.09
	post_mesh.bottom_radius = 0.12
	post_mesh.height = 3.1
	post_mesh.radial_segments = 10
	post_mesh.material = wood
	var stall_body := StaticBody3D.new()
	stall_body.name = "MarketCollision"
	stall_body.collision_layer = PhysicsLayers.WORLD
	stall_body.collision_mask = PhysicsLayers.PLAYER
	root.add_child(stall_body)
	for index: int in range(4):
		var x := -3.2 if index < 2 else 3.2
		var z := -2.0 if index % 2 == 0 else 2.0
		var post_position := Vector3(x, 1.55, z)
		var post := MeshInstance3D.new()
		post.name = "MarketPost_%d" % index
		post.mesh = post_mesh
		post.position = post_position
		root.add_child(post)
		var shape := CylinderShape3D.new()
		shape.radius = 0.12
		shape.height = 3.1
		var collision := CollisionShape3D.new()
		collision.name = "MarketPostCollision_%d" % index
		collision.shape = shape
		collision.position = post_position
		stall_body.add_child(collision)
	var canopy_mesh := BoxMesh.new()
	canopy_mesh.size = Vector3(7.2, 0.24, 5.0)
	canopy_mesh.material = canvas
	var canopy := MeshInstance3D.new()
	canopy.name = "MarketCanopy"
	canopy.mesh = canopy_mesh
	canopy.position.y = 3.12
	root.add_child(canopy)
	var counter_mesh := BoxMesh.new()
	counter_mesh.size = Vector3(5.8, 1.05, 1.05)
	counter_mesh.material = counter_material
	var counter := MeshInstance3D.new()
	counter.name = "MarketCounter"
	counter.mesh = counter_mesh
	counter.position = Vector3(0.0, 0.62, 1.75)
	root.add_child(counter)
	var sign := Label3D.new()
	sign.name = "MarketSign"
	sign.text = "MERCADO"
	sign.position = Vector3(0.0, 3.85, 2.45)
	sign.font_size = 32
	sign.pixel_size = 0.006
	sign.modulate = Color("#fff0cf")
	sign.outline_size = 8
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(sign)

func _build_camp_paths() -> void:
	var path_material := _material(Color("#c5ad84"), 0.94)
	path_material.albedo_texture = _build_path_texture()
	path_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	path_material.uv1_scale = Vector3(5.0, 5.0, 1.0)
	_add_world_route(Vector3(-2.0, 0.0, 15.0), Vector3(-38.0, 0.0, 8.0), 4.2, path_material, "CampPathToLodge")
	_add_world_route(Vector3(-2.0, 0.0, 15.0), Vector3(38.0, 0.0, 8.0), 4.2, path_material, "CampPathToWorkshop")
	_add_world_route(Vector3(-2.0, 0.0, 15.0), Vector3(45.0, 0.0, 21.0), 4.2, path_material, "CampPathToMarket")

	# Interactive stations are attached to the visible facilities.
	_create_camp_station("expedition_board", "Tablón de expediciones", "Consulta las cinco regiones y los niveles disponibles o en preparación.", Vector3(-38.0, 0.0, 5.0), Color("#edbd55"), "EXPEDICIONES")
	_create_camp_station("discovery_map", "Mapa de recuerdos", "Revisa los lugares descubiertos y los secretos que todavía faltan.", Vector3(-12.0, 0.0, 7.0), Color("#76c9c4"), "RECUERDOS")
	_create_camp_station("market", "Mercado del campamento", "Consulta los suministros y los intercambios previstos para el refugio.", Vector3(45.0, 0.0, 21.0), Color("#e2a95e"), "MERCADO")
	_create_camp_station("workshop", "Taller de herramientas", "Consulta las mejoras y la fabricación previstas para las expediciones.", Vector3(38.0, 0.0, 5.0), Color("#80b6ad"), "TALLER")

func _create_camp_station(
	station_id: String,
	title: String,
	description: String,
	world_position: Vector3,
	accent: Color,
	board_text: String
) -> void:
	var station_root := Node3D.new()
	station_root.name = "CampStation_%s" % station_id
	station_root.position = world_position
	station_root.set_meta("station_id", station_id)
	add_child(station_root)

	var timber_material := _material(Color("#76533a"), 0.88)
	var board_material := _material(Color("#49382c"), 0.91)
	var trim_material := _material(accent, 0.46, 0.18)
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.09
	post_mesh.bottom_radius = 0.13
	post_mesh.height = 2.45
	post_mesh.radial_segments = 10
	post_mesh.material = timber_material
	var collision_body := StaticBody3D.new()
	collision_body.name = "StationCollision"
	collision_body.collision_layer = PhysicsLayers.WORLD
	collision_body.collision_mask = PhysicsLayers.PLAYER
	for post_index: int in range(2):
		var side := -1.0 if post_index == 0 else 1.0
		var post_position := Vector3(side * 1.43, 1.22, 0.0)
		var post := MeshInstance3D.new()
		post.name = "PostLeft" if post_index == 0 else "PostRight"
		post.mesh = post_mesh
		post.position = post_position
		station_root.add_child(post)
		var post_shape := CylinderShape3D.new()
		post_shape.radius = 0.13
		post_shape.height = 2.45
		var post_collision := CollisionShape3D.new()
		post_collision.shape = post_shape
		post_collision.position = post_position
		collision_body.add_child(post_collision)

	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(3.18, 1.52, 0.18)
	board_mesh.material = board_material
	var board := MeshInstance3D.new()
	board.name = "BoardSurface"
	board.mesh = board_mesh
	board.position = Vector3(0.0, 1.77, -0.035)
	station_root.add_child(board)
	var board_shape := BoxShape3D.new()
	board_shape.size = Vector3(3.22, 1.58, 0.24)
	var board_collision := CollisionShape3D.new()
	board_collision.name = "BoardCollision"
	board_collision.shape = board_shape
	board_collision.position = board.position
	collision_body.add_child(board_collision)
	station_root.add_child(collision_body)

	var header_mesh := BoxMesh.new()
	header_mesh.size = Vector3(3.34, 0.12, 0.25)
	header_mesh.material = trim_material
	var header := MeshInstance3D.new()
	header.name = "HeaderTrim"
	header.mesh = header_mesh
	header.position = Vector3(0.0, 2.56, -0.02)
	station_root.add_child(header)
	var heading := Label3D.new()
	heading.name = "StationTitle"
	heading.text = board_text
	heading.position = Vector3(0.0, 1.93, -0.155)
	heading.font_size = 32 if board_text.length() > 10 else 38
	heading.pixel_size = 0.0078
	heading.modulate = Color("#fff0cf")
	heading.outline_size = 8
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	station_root.add_child(heading)

	var marker_mesh := SphereMesh.new()
	marker_mesh.radius = 0.18
	marker_mesh.height = 0.36
	marker_mesh.radial_segments = 12
	var marker_material := _material(accent, 0.28, 0.24)
	marker_material.emission_enabled = true
	marker_material.emission = accent * 0.45
	var marker := MeshInstance3D.new()
	marker.name = "StationMarker"
	marker.mesh = marker_mesh
	marker.material_override = marker_material
	marker.position = Vector3(0.0, 2.27, -0.18)
	station_root.add_child(marker)

	var area := Area3D.new()
	area.name = "InteractionArea"
	area.position.y = 1.0
	area.collision_layer = 0
	area.collision_mask = PhysicsLayers.PLAYER
	area.monitoring = true
	area.monitorable = false
	var sensor := CollisionShape3D.new()
	sensor.name = "InteractionSensor"
	var sensor_shape := SphereShape3D.new()
	sensor_shape.radius = 4.4
	sensor.shape = sensor_shape
	area.add_child(sensor)
	area.body_entered.connect(_on_camp_station_body_entered.bind(station_id))
	area.body_exited.connect(_on_camp_station_body_exited.bind(station_id))
	station_root.add_child(area)
	camp_station_areas[station_id] = area
	camp_station_data[station_id] = {
		"id": station_id,
		"title": title,
		"description": description,
		"board_text": board_text
	}

func _on_camp_station_body_entered(body: Node3D, station_id: String) -> void:
	if is_instance_valid(body) and body.is_in_group("players"):
		camp_station_entered.emit(body, station_id)

func _on_camp_station_body_exited(body: Node3D, station_id: String) -> void:
	if is_instance_valid(body) and body.is_in_group("players"):
		camp_station_exited.emit(body, station_id)

func get_camp_station_data(station_id: String) -> Dictionary:
	var data: Variant = camp_station_data.get(station_id, {})
	return data.duplicate(true) if typeof(data) == TYPE_DICTIONARY else {}

func get_camp_station_catalog() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for station_value: Variant in camp_station_data.values():
		if typeof(station_value) == TYPE_DICTIONARY:
			result.append((station_value as Dictionary).duplicate(true))
	return result

func _create_camp_tent(node_name: String, world_position: Vector3, tint: Color) -> void:
	var root := Node3D.new()
	root.name = node_name
	root.position = world_position
	add_child(root)

	var canvas := _material(tint, 0.92)
	var tent_mesh := CylinderMesh.new()
	tent_mesh.top_radius = 0.08
	tent_mesh.bottom_radius = 3.6
	tent_mesh.height = 4.5
	tent_mesh.radial_segments = 5
	tent_mesh.rings = 1
	var tent := MeshInstance3D.new()
	tent.mesh = tent_mesh
	tent.material_override = canvas
	tent.position.y = 2.25
	root.add_child(tent)

	var entrance_material := _material(Color("#343a36"), 1.0)
	var entrance_mesh := BoxMesh.new()
	entrance_mesh.size = Vector3(0.92, 1.72, 0.08)
	var entrance := MeshInstance3D.new()
	entrance.mesh = entrance_mesh
	entrance.material_override = entrance_material
	entrance.position = Vector3(0.0, 0.86, 2.55)
	root.add_child(entrance)

	var tent_faces := _build_frustum_collision_faces(
		Vector3(0.0, 2.25, 0.0),
		3.6,
		0.08,
		4.5,
		5
	)
	root.add_child(_create_batched_static_collision(node_name + "Collision", tent_faces))

func _build_forest_landmarks() -> void:
	var path_material := _material(Color("#a69a78"), 0.94)
	path_material.albedo_texture = _build_path_texture()
	path_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	path_material.uv1_scale = Vector3(3.2, 3.2, 1.0)
	_add_world_route(Vector3(-230.0, 0.0, -170.0), Vector3(-205.0, 0.0, -300.0), 8.0, path_material, "ForestPathToRootBridge")
	_add_world_route(Vector3(-230.0, 0.0, -170.0), Vector3(-338.0, 0.0, -270.0), 7.0, path_material, "ForestPathToHiddenSpring")

	# A short raised timber crossing turns the root-bridge discovery into a
	# traversable landmark. Its deck has one simple collider; rails are visual.
	var bridge := StaticBody3D.new()
	bridge.name = "ForestRootBridge"
	bridge.position = Vector3(-205.0, 0.0, -300.0)
	bridge.collision_layer = PhysicsLayers.WORLD
	bridge.collision_mask = PhysicsLayers.PLAYER
	add_child(bridge)
	var timber := _material(Color("#76533a"), 0.90)
	var rope := _material(Color("#b69a70"), 0.92)
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(12.0, 0.28, 4.2)
	deck_mesh.material = timber
	var deck := MeshInstance3D.new()
	deck.name = "BridgeDeck"
	deck.mesh = deck_mesh
	deck.position.y = 0.18
	bridge.add_child(deck)
	var deck_shape := BoxShape3D.new()
	deck_shape.size = Vector3(12.0, 0.30, 4.2)
	var deck_collision := CollisionShape3D.new()
	deck_collision.name = "BridgeDeckCollision"
	deck_collision.shape = deck_shape
	deck_collision.position.y = 0.18
	bridge.add_child(deck_collision)
	for side_index: int in range(2):
		var side := -1.0 if side_index == 0 else 1.0
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(12.0, 0.14, 0.16)
		rail_mesh.material = rope
		var rail := MeshInstance3D.new()
		rail.name = "BridgeRail_%d" % side_index
		rail.mesh = rail_mesh
		rail.position = Vector3(0.0, 1.15, side * 1.95)
		bridge.add_child(rail)
		for post_index: int in range(5):
			var post_mesh := CylinderMesh.new()
			post_mesh.top_radius = 0.07
			post_mesh.bottom_radius = 0.09
			post_mesh.height = 1.15
			post_mesh.material = timber
			var post := MeshInstance3D.new()
			post.name = "BridgePost_%d_%d" % [side_index, post_index]
			post.mesh = post_mesh
			post.position = Vector3(-5.4 + float(post_index) * 2.7, 0.72, side * 1.95)
			bridge.add_child(post)

	# An old stone arch frames the hidden spring and gives the forest route a
	# visible destination. Two low-cost box colliders keep its pillars solid.
	var shrine := Node3D.new()
	shrine.name = "ForestRuinedArch"
	shrine.position = Vector3(-338.0, 0.0, -270.0)
	add_child(shrine)
	var stone := _material(Color("#777d70"), 0.96)
	var arch_body := StaticBody3D.new()
	arch_body.name = "ArchCollision"
	arch_body.collision_layer = PhysicsLayers.WORLD
	arch_body.collision_mask = PhysicsLayers.PLAYER
	shrine.add_child(arch_body)
	for side_index: int in range(2):
		var side := -1.0 if side_index == 0 else 1.0
		var pillar_mesh := BoxMesh.new()
		pillar_mesh.size = Vector3(1.05, 4.8, 1.15)
		pillar_mesh.material = stone
		var pillar := MeshInstance3D.new()
		pillar.name = "ArchPillar_%d" % side_index
		pillar.mesh = pillar_mesh
		pillar.position = Vector3(side * 3.3, 2.4, 0.0)
		shrine.add_child(pillar)
		var pillar_shape := BoxShape3D.new()
		pillar_shape.size = pillar_mesh.size
		var pillar_collision := CollisionShape3D.new()
		pillar_collision.name = "ArchPillarCollision_%d" % side_index
		pillar_collision.shape = pillar_shape
		pillar_collision.position = pillar.position
		arch_body.add_child(pillar_collision)
	var lintel_mesh := BoxMesh.new()
	lintel_mesh.size = Vector3(7.7, 1.0, 1.25)
	lintel_mesh.material = stone
	var lintel := MeshInstance3D.new()
	lintel.name = "ArchLintel"
	lintel.mesh = lintel_mesh
	lintel.position.y = 4.8
	shrine.add_child(lintel)
	var rune_material := _material(Color("#9bc9a0"), 0.34, 0.28)
	rune_material.emission_enabled = true
	rune_material.emission = Color("#83d59d") * 0.34
	var rune_mesh := TorusMesh.new()
	rune_mesh.inner_radius = 0.40
	rune_mesh.outer_radius = 0.52
	var rune := MeshInstance3D.new()
	rune.name = "SpringRune"
	rune.mesh = rune_mesh
	rune.material_override = rune_material
	rune.position = Vector3(0.0, 3.0, 0.68)
	shrine.add_child(rune)
	_add_label("MANANTIAL OCULTO", Vector3(-338.0, 6.1, -270.0), 0.55, Color("#d9ead0"))
	_build_forest_bridge_checkpoint()


func _build_forest_grove() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261212

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 4.0
	trunk_mesh.radial_segments = 12
	var trunk_material := _unique_material(Color.WHITE, 0.98)
	trunk_material.vertex_color_use_as_albedo = true
	trunk_mesh.material = trunk_material

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.0
	crown_mesh.height = 1.9
	crown_mesh.radial_segments = 24
	crown_mesh.rings = 16
	var crown_material := _create_foliage_wind_material()
	crown_mesh.material = crown_material

	var tree_count: int = 480
	# Foliage stays visual-only so a jumping player can never be enclosed
	# by a canopy. Trunks use simple convex cylinders attached to one static
	# body: this avoids one-sided concave-triangle contacts on mobile physics.
	var forest_collision_body := StaticBody3D.new()
	forest_collision_body.name = "ForestTreeCollision"
	forest_collision_body.collision_layer = PhysicsLayers.WORLD
	forest_collision_body.collision_mask = PhysicsLayers.PLAYER
	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.use_colors = true
	trunks.mesh = trunk_mesh
	trunks.instance_count = tree_count

	var crowns := MultiMesh.new()
	crowns.transform_format = MultiMesh.TRANSFORM_3D
	crowns.use_colors = true
	crowns.mesh = crown_mesh
	crowns.instance_count = tree_count

	var crown_clusters := MultiMesh.new()
	crown_clusters.transform_format = MultiMesh.TRANSFORM_3D
	crown_clusters.use_colors = true
	crown_clusters.mesh = crown_mesh
	crown_clusters.instance_count = tree_count * 4

	var route_start := Vector2(-38.0, -24.0)
	var route_end := Vector2(-230.0, -170.0)
	var route_delta := route_end - route_start
	var index := 0
	var attempts := 0
	while index < tree_count:
		attempts += 1
		if attempts % 64 == 0:
			await get_tree().process_frame
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(76.0, 152.0)
		var x_position := FOREST_CENTER.x + cos(angle) * radius
		var z_position := FOREST_CENTER.y + sin(angle) * radius
		# Preserve a navigable corridor from camp and a clear grove around the landmark.
		var tree_point := Vector2(x_position, z_position)
		var route_t := clampf((tree_point - route_start).dot(route_delta) / route_delta.length_squared(), 0.0, 1.0)
		var nearest_route_point := route_start + route_delta * route_t
		if tree_point.distance_to(nearest_route_point) < 15.0:
			continue
		var scale_value := rng.randf_range(0.82, 1.38)
		var tree_position := Vector3(x_position, 0.0, z_position)
		var tree_shape_variation := rng.randf_range(0.90, 1.12)
		var trunk_collision_shape := CylinderShape3D.new()
		trunk_collision_shape.radius = 0.24 * scale_value
		trunk_collision_shape.height = 4.0 * scale_value
		var trunk_collision_node := CollisionShape3D.new()
		trunk_collision_node.name = "TreeTrunk_%03d" % index
		trunk_collision_node.shape = trunk_collision_shape
		trunk_collision_node.position = tree_position + Vector3(0.0, 2.0 * scale_value, 0.0)
		forest_collision_body.add_child(trunk_collision_node)
		# The canopy is intentionally visual-only. The trunk below is the
		# physical obstacle; allowing the player to pass through leaves avoids
		# the enclosed-collider trap when jumping into the crown.
		var trunk_basis := Basis().scaled(Vector3.ONE * scale_value)
		trunks.set_instance_transform(index, Transform3D(trunk_basis, tree_position + Vector3(0.0, 2.0 * scale_value, 0.0)))
		var crown_rotation := rng.randf_range(-0.38, 0.38)
		crowns.set_instance_transform(
			index,
			Transform3D(
				Basis(Vector3.UP, crown_rotation).scaled(Vector3(
					rng.randf_range(3.25, 4.05),
					rng.randf_range(2.55, 3.25),
					rng.randf_range(3.35, 4.25)
				) * scale_value * tree_shape_variation),
				tree_position + Vector3(0.0, 4.85 * scale_value, 0.0)
			)
		)
		# Four overlapping, irregular foliage lobes make the silhouette read as
		# layered branches instead of a sphere with two side bumps. They share
		# one MultiMesh submission, so the extra shape detail adds no draw calls.
		for cluster_index: int in range(4):
			var cluster_angle := TAU * float(cluster_index) / 4.0 + rng.randf_range(-0.34, 0.34)
			var cluster_scale := rng.randf_range(0.84, 1.16)
			var cluster_width := rng.randf_range(1.55, 2.05)
			var cluster_height := rng.randf_range(1.30, 1.78)
			var cluster_depth := rng.randf_range(1.52, 2.02)
			var cluster_basis := Basis(Vector3.UP, rng.randf_range(-0.65, 0.65)).scaled(
				Vector3(cluster_width, cluster_height, cluster_depth) * scale_value * cluster_scale * tree_shape_variation
			)
			var cluster_position := tree_position + Vector3(
				cos(cluster_angle) * rng.randf_range(1.22, 1.62) * scale_value,
				rng.randf_range(4.10, 5.18) * scale_value,
				sin(cluster_angle) * rng.randf_range(1.22, 1.62) * scale_value
			)
			var cluster_id := index * 4 + cluster_index
			crown_clusters.set_instance_transform(cluster_id, Transform3D(cluster_basis, cluster_position))
			crown_clusters.set_instance_color(cluster_id, Color(0.19, 0.36, 0.21, 1.0) * rng.randf_range(0.84, 1.16))
		var bark_tint := rng.randf_range(0.84, 1.10)
		trunks.set_instance_color(index, Color(0.78, 0.63, 0.46, 1.0) * bark_tint)
		var leaf_tint := rng.randf_range(0.80, 1.16)
		crowns.set_instance_color(index, Color(0.22, 0.40, 0.23, 1.0) * leaf_tint)
		index += 1

	var trunk_instance := MultiMeshInstance3D.new()
	trunk_instance.name = "ForestRegionTrunks"
	trunk_instance.multimesh = trunks
	add_child(trunk_instance)

	var crown_instance := MultiMeshInstance3D.new()
	crown_instance.name = "ForestRegionCanopies"
	crown_instance.multimesh = crowns
	crown_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crown_instance)

	var cluster_instance := MultiMeshInstance3D.new()
	cluster_instance.name = "ForestCanopyClusters"
	cluster_instance.multimesh = crown_clusters
	cluster_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cluster_instance)

	# One oversized ancient oak gives the region a readable destination.
	var landmark := Node3D.new()
	landmark.name = "ForestAncientOak"
	landmark.position = Vector3(FOREST_CENTER.x, 0.0, FOREST_CENTER.y)
	add_child(landmark)
	var oak_trunk_mesh := CylinderMesh.new()
	oak_trunk_mesh.top_radius = 0.85
	oak_trunk_mesh.bottom_radius = 1.8
	oak_trunk_mesh.height = 15.0
	oak_trunk_mesh.radial_segments = 12
	var oak_trunk := MeshInstance3D.new()
	oak_trunk.mesh = oak_trunk_mesh
	oak_trunk.material_override = _material(Color("#67513b"), 0.98)
	oak_trunk.position.y = 7.5
	landmark.add_child(oak_trunk)
	# Use a simple convex cylinder for the ancient oak trunk. It is more
	# reliable for CharacterBody3D contacts than a narrow concave frustum and
	# prevents the landmark trunk from being passed through at oblique angles.
	landmark.add_child(_create_cylinder_static_collision(
		"AncientOakTrunkCollision",
		1.8,
		15.0,
		Vector3(0.0, 7.5, 0.0)
	))
	var oak_crown_mesh := SphereMesh.new()
	oak_crown_mesh.radius = 10.0
	oak_crown_mesh.height = 15.0
	oak_crown_mesh.radial_segments = 16
	oak_crown_mesh.rings = 9
	var oak_crown := MeshInstance3D.new()
	oak_crown.mesh = oak_crown_mesh
	oak_crown.material_override = _create_foliage_wind_material()
	oak_crown.position.y = 16.0
	landmark.add_child(oak_crown)
	# The ancient oak's crown stays non-solid; only its trunk blocks movement.
	_add_label("ROBLE ANTIGUO", Vector3(FOREST_CENTER.x, 30.0, FOREST_CENTER.y - 12.0), 0.72, Color("#eff4d9"))

	# A single static body owns all 480 convex trunk shapes. This keeps
	# the broadphase body count low while making every trunk reliably solid.
	add_child(forest_collision_body)

func _build_cone_collision_faces(
	center: Vector3,
	radius_x: float,
	radius_z: float,
	height: float,
	segments: int
) -> PackedVector3Array:
	var faces := PackedVector3Array()
	if segments < 3 or height <= 0.0 or radius_x <= 0.0 or radius_z <= 0.0:
		return faces
	var half_height := height * 0.5
	var bottom_center := center + Vector3.DOWN * half_height
	var tip := center + Vector3.UP * half_height
	for segment in range(segments):
		var angle_0 := TAU * float(segment) / float(segments)
		var angle_1 := TAU * float(segment + 1) / float(segments)
		var lower_0 := bottom_center + Vector3(cos(angle_0) * radius_x, 0.0, sin(angle_0) * radius_z)
		var lower_1 := bottom_center + Vector3(cos(angle_1) * radius_x, 0.0, sin(angle_1) * radius_z)
		faces.append_array(PackedVector3Array([
			lower_0, tip, lower_1,
			bottom_center, lower_1, lower_0
		]))
	return faces

func _create_cylinder_static_collision(
	node_name: String,
	radius: float,
	height: float,
	local_position: Vector3
) -> StaticBody3D:
	var cylinder_shape := CylinderShape3D.new()
	cylinder_shape.radius = radius
	cylinder_shape.height = height
	var collision_node := CollisionShape3D.new()
	collision_node.name = "CylinderCollisionShape"
	collision_node.shape = cylinder_shape
	collision_node.position = local_position
	var collision_body := StaticBody3D.new()
	collision_body.name = node_name
	collision_body.collision_layer = PhysicsLayers.WORLD
	collision_body.collision_mask = PhysicsLayers.PLAYER
	collision_body.add_child(collision_node)
	return collision_body

func _build_frustum_collision_faces(
	center: Vector3,
	bottom_radius: float,
	top_radius: float,
	height: float,
	segments: int
) -> PackedVector3Array:
	var faces := PackedVector3Array()
	if segments < 3 or height <= 0.0 or bottom_radius <= 0.0 or top_radius < 0.0:
		return faces
	var half_height := height * 0.5
	var bottom_center := center + Vector3.DOWN * half_height
	var top_center := center + Vector3.UP * half_height
	for segment in range(segments):
		var angle_0 := TAU * float(segment) / float(segments)
		var angle_1 := TAU * float(segment + 1) / float(segments)
		var lower_0 := bottom_center + Vector3(cos(angle_0) * bottom_radius, 0.0, sin(angle_0) * bottom_radius)
		var lower_1 := bottom_center + Vector3(cos(angle_1) * bottom_radius, 0.0, sin(angle_1) * bottom_radius)
		var upper_0 := top_center + Vector3(cos(angle_0) * top_radius, 0.0, sin(angle_0) * top_radius)
		var upper_1 := top_center + Vector3(cos(angle_1) * top_radius, 0.0, sin(angle_1) * top_radius)
		# Outward-facing sides plus closed top and bottom caps.
		faces.append_array(PackedVector3Array([
			lower_0, upper_1, lower_1,
			lower_0, upper_0, upper_1,
			bottom_center, lower_0, lower_1,
			top_center, upper_1, upper_0
		]))
	return faces

func _append_octahedron_collision_faces(
	faces: PackedVector3Array,
	instance_transform: Transform3D,
	vertical_ratio: float
) -> void:
	# A closed eight-triangle hull approximates each rounded boulder. Transforming
	# vertices into world space lets an entire MultiMesh share one static collider.
	var top := instance_transform * Vector3(0.0, vertical_ratio, 0.0)
	var bottom := instance_transform * Vector3(0.0, -vertical_ratio, 0.0)
	for sign_x in [-1.0, 1.0]:
		for sign_z in [-1.0, 1.0]:
			var x_point := instance_transform * Vector3(sign_x, 0.0, 0.0)
			var z_point := instance_transform * Vector3(0.0, 0.0, sign_z)
			faces.append_array(PackedVector3Array([
				top, z_point, x_point,
				bottom, x_point, z_point
			]))

func _create_batched_static_collision(node_name: String, faces: PackedVector3Array) -> StaticBody3D:
	var collision_shape := ConcavePolygonShape3D.new()
	collision_shape.set_faces(faces)
	var collision_node := CollisionShape3D.new()
	collision_node.name = "BatchedCollisionShape"
	collision_node.shape = collision_shape
	var collision_body := StaticBody3D.new()
	collision_body.name = node_name
	collision_body.collision_layer = PhysicsLayers.WORLD
	collision_body.collision_mask = PhysicsLayers.PLAYER
	collision_body.add_child(collision_node)
	return collision_body

func _build_mountain_range(stone_material: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261213

	var peak_mesh := CylinderMesh.new()
	peak_mesh.top_radius = 0.0
	peak_mesh.bottom_radius = 1.0
	peak_mesh.height = 1.0
	peak_mesh.radial_segments = 7
	peak_mesh.rings = 2
	peak_mesh.material = stone_material

	var peak_collision_faces := PackedVector3Array()
	var peaks := MultiMesh.new()
	peaks.transform_format = MultiMesh.TRANSFORM_3D
	peaks.mesh = peak_mesh
	peaks.use_colors = true
	peaks.instance_count = 38

	for index in range(peaks.instance_count):
		if index > 0 and index % 10 == 0:
			await get_tree().process_frame
		var angle := TAU * float(index) / float(peaks.instance_count) + rng.randf_range(-0.13, 0.13)
		var radius := rng.randf_range(68.0, 152.0)
		var height := rng.randf_range(40.0, 104.0)
		var width := rng.randf_range(20.0, 36.0)
		var depth := width * rng.randf_range(0.82, 1.22)
		var peak_xz := Vector2(
			MOUNTAIN_CENTER.x + cos(angle) * radius,
			MOUNTAIN_CENTER.y + sin(angle) * radius
		)
		var ramp_start := Vector2(MOUNTAIN_CENTER.x, MOUNTAIN_CENTER.y + 12.0)
		var ramp_end := Vector2(MOUNTAIN_CENTER.x, MOUNTAIN_CENTER.y - 232.0)
		var ramp_delta := ramp_end - ramp_start
		var ramp_t := clampf((peak_xz - ramp_start).dot(ramp_delta) / ramp_delta.length_squared(), 0.0, 1.0)
		var nearest_ramp_point := ramp_start + ramp_delta * ramp_t
		var ramp_clearance := width + 8.0
		if peak_xz.distance_to(nearest_ramp_point) < ramp_clearance:
			var ramp_side := -1.0 if cos(angle) < 0.0 else 1.0
			if absf(cos(angle)) < 0.05:
				ramp_side = -1.0 if index % 2 == 0 else 1.0
			peak_xz.x = MOUNTAIN_CENTER.x + ramp_side * ramp_clearance
		var position_value := Vector3(peak_xz.x, height * 0.5 - 0.02, peak_xz.y)
		var basis := Basis().scaled(Vector3(width, height, depth))
		peaks.set_instance_transform(index, Transform3D(basis, position_value))
		peak_collision_faces.append_array(
			_build_cone_collision_faces(position_value, width, depth, height, 7)
		)
		var variation := rng.randf_range(0.76, 1.14)
		peaks.set_instance_color(index, Color(0.65, 0.67, 0.66, 1.0) * variation)

	var peak_instance := MultiMeshInstance3D.new()
	peak_instance.name = "MountainPeaks"
	peak_instance.multimesh = peaks
	add_child(peak_instance)
	add_child(_create_batched_static_collision("MountainPeakCollision", peak_collision_faces))

	# A single broad, sloped collision ramp makes the summit route traversable
	# without adding one collider for every decorative peak.
	var climbing_path := _material(Color("#aaa697"), 0.94)
	var summit_ramp := _add_box(Vector3(MOUNTAIN_CENTER.x, 24.4, MOUNTAIN_CENTER.y - 110.0), Vector3(11.0, 1.1, 220.0), climbing_path, true, "MountainClimbRamp")
	summit_ramp.rotation.x = 0.22
	var summit_platform := _add_box(Vector3(MOUNTAIN_CENTER.x, 48.9, MOUNTAIN_CENTER.y - 220.0), Vector3(24.0, 1.2, 24.0), stone_material, true, "MountainSummitPlatform")
	var tower := Node3D.new()
	tower.name = "MountainWatchtower"
	tower.position = Vector3(MOUNTAIN_CENTER.x, 49.5, MOUNTAIN_CENTER.y - 220.0)
	add_child(tower)
	var tower_base := MeshInstance3D.new()
	var tower_base_mesh := CylinderMesh.new()
	tower_base_mesh.top_radius = 3.8
	tower_base_mesh.bottom_radius = 4.5
	tower_base_mesh.height = 2.0
	tower_base.mesh = tower_base_mesh
	tower_base.material_override = _material(Color("#77766f"), 0.9)
	tower_base.position.y = 1.4
	tower.add_child(tower_base)
	tower.add_child(_create_cylinder_static_collision(
		"MountainTowerCollision",
		4.5,
		2.0,
		Vector3(0.0, 1.4, 0.0)
	))
	var beacon_mesh := SphereMesh.new()
	beacon_mesh.radius = 1.8
	beacon_mesh.height = 3.6
	beacon_mesh.radial_segments = 10
	var beacon_material := _material(Color("#f2c56b"), 0.28, 0.2)
	beacon_material.emission_enabled = true
	beacon_material.emission = Color("#ffb84d") * 0.72
	var beacon := MeshInstance3D.new()
	beacon.mesh = beacon_mesh
	beacon.material_override = beacon_material
	beacon.position.y = 5.0
	tower.add_child(beacon)
	var beacon_light := OmniLight3D.new()
	beacon_light.name = "SummitBeaconLight"
	beacon_light.position.y = 5.0
	beacon_light.light_color = Color("#ffc66b")
	beacon_light.light_energy = 0.78
	beacon_light.omni_range = 36.0
	beacon_light.shadow_enabled = false
	tower.add_child(beacon_light)
	_add_label("MIRADOR DE LA CUMBRE", Vector3(MOUNTAIN_CENTER.x, 57.0, MOUNTAIN_CENTER.y - 220.0), 0.72, Color("#f0eee8"))
	# Keep a reference to the platform local so static analysis catches accidental
	# removal of its collision surface during later world-art passes.
	summit_platform.name = "MountainSummitPlatform"

func _build_coastline() -> void:
	var water_shader := Shader.new()
	water_shader.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float wave_a = sin((VERTEX.x + VERTEX.z * 0.42) * 0.035 + TIME * 0.66) * 0.115;
	float wave_b = cos((VERTEX.z - VERTEX.x * 0.31) * 0.052 - TIME * 0.48) * 0.070;
	float wave_c = sin(VERTEX.x * 0.12 + VERTEX.z * 0.085 + TIME * 1.05) * 0.018;
	VERTEX.y += wave_a + wave_b + wave_c;
}
void fragment() {
	vec2 surface = UV * vec2(270.0, 300.0);
	float swell_a = sin(dot(surface, vec2(0.090, 0.062)) + TIME * 0.72);
	float swell_b = cos(dot(surface, vec2(-0.048, 0.115)) - TIME * 0.51);
	float ripple = sin(surface.x * 0.42 + surface.y * 0.31 + TIME * 1.18) * 0.5 + 0.5;
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.2);
	vec3 deep_water = vec3(0.035, 0.18, 0.23);
	vec3 shallow_water = vec3(0.105, 0.39, 0.42);
	float color_mix = clamp(0.34 + swell_a * 0.075 + swell_b * 0.055, 0.12, 0.62);
	vec3 water_color = mix(deep_water, shallow_water, color_mix);
	water_color += vec3(0.025, 0.050, 0.055) * ripple;
	water_color += vec3(0.08, 0.15, 0.16) * fresnel;
	ALBEDO = water_color;
	ROUGHNESS = mix(0.28, 0.12, fresnel);
	METALLIC = 0.08;
	SPECULAR = 0.82;
}
"""
	var water_material := ShaderMaterial.new()
	water_material.shader = water_shader
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(270.0, 300.0)
	water_mesh.subdivide_width = 72
	water_mesh.subdivide_depth = 72
	var water := MeshInstance3D.new()
	water.name = "OceanSurface"
	water.mesh = water_mesh
	water.material_override = water_material
	# The local coastal ReflectionProbe affects only the water surface. The
	# probe capture mask deliberately excludes this layer to avoid feedback.
	water.layers = 2
	water.rotation_degrees = Vector3.ZERO
	water.position = Vector3(490.0, -0.025, 220.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

	var shore_rock_mesh := SphereMesh.new()
	shore_rock_mesh.radius = 0.9
	shore_rock_mesh.height = 0.85
	shore_rock_mesh.radial_segments = 10
	var shore_rock_material := _unique_material(Color.WHITE, 0.96)
	shore_rock_material.vertex_color_use_as_albedo = true
	shore_rock_mesh.material = shore_rock_material
	var shore_collision_faces := PackedVector3Array()
	var shore_rocks := MultiMesh.new()
	shore_rocks.transform_format = MultiMesh.TRANSFORM_3D
	shore_rocks.use_colors = true
	shore_rocks.mesh = shore_rock_mesh
	shore_rocks.instance_count = 64
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261214
	for index in range(shore_rocks.instance_count):
		if index > 0 and index % 16 == 0:
			await get_tree().process_frame
		var z_position := COAST_CENTER.y - 122.0 + float(index) * 3.9
		var x_position := 365.0 + rng.randf_range(-7.0, 7.0)
		var scale_value := rng.randf_range(0.8, 3.0)
		var basis := Basis().scaled(Vector3(scale_value * 1.5, scale_value, scale_value))
		var shore_transform := Transform3D(basis, Vector3(x_position, 0.55 * scale_value, z_position))
		shore_rocks.set_instance_transform(index, shore_transform)
		_append_octahedron_collision_faces(shore_collision_faces, shore_transform, 0.85 / (2.0 * 0.9))
		shore_rocks.set_instance_color(index, Color(0.48, 0.52, 0.51, 1.0) * rng.randf_range(0.78, 1.18))
	var shore_instance := MultiMeshInstance3D.new()
	shore_instance.name = "CoastShoreRocks"
	shore_instance.multimesh = shore_rocks
	add_child(shore_instance)
	var shore_collision := _create_batched_static_collision(
		"CoastRockCollision",
		shore_collision_faces
	)
	add_child(shore_collision)

	# A lighthouse marks the far edge of the coast and is visible from the sea.
	var lighthouse := Node3D.new()
	lighthouse.name = "CoastLighthouse"
	lighthouse.position = Vector3(338.0, 0.0, 220.0)
	add_child(lighthouse)
	var tower_mesh := CylinderMesh.new()
	tower_mesh.top_radius = 2.0
	tower_mesh.bottom_radius = 3.3
	tower_mesh.height = 18.0
	tower_mesh.radial_segments = 12
	var tower := MeshInstance3D.new()
	tower.mesh = tower_mesh
	tower.material_override = _material(Color("#e8dfc9"), 0.82)
	tower.position.y = 9.0
	lighthouse.add_child(tower)
	lighthouse.add_child(_create_cylinder_static_collision(
		"CoastTowerCollision",
		3.3,
		18.0,
		Vector3(0.0, 9.0, 0.0)
	))
	var lantern_mesh := CylinderMesh.new()
	lantern_mesh.top_radius = 2.3
	lantern_mesh.bottom_radius = 2.3
	lantern_mesh.height = 2.8
	lantern_mesh.radial_segments = 12
	var lantern_material := _material(Color("#d39b55"), 0.32, 0.18)
	lantern_material.emission_enabled = true
	lantern_material.emission = Color("#ffbd67") * 0.55
	var lantern := MeshInstance3D.new()
	lantern.mesh = lantern_mesh
	lantern.material_override = lantern_material
	lantern.position.y = 18.8
	lighthouse.add_child(lantern)
	var beacon := OmniLight3D.new()
	beacon.name = "CoastBeacon"
	beacon.position.y = 19.0
	beacon.light_color = Color("#ffd08a")
	beacon.light_energy = 0.74
	beacon.omni_range = 70.0
	beacon.shadow_enabled = false
	lighthouse.add_child(beacon)
	_coast_beacon_light = beacon

func _build_depths_entrance(stone_material: Material) -> void:
	var wall_material := _material(Color("#303b3d"), 0.96)
	var inner_material := _material(Color("#222d32"), 1.0)
	# The cave extends far beyond its entrance. One opening in the west wall
	# leads into a side gallery, all within the same continuous world scene.
	_add_box(Vector3(-321.0, 4.2, 255.0), Vector3(1.6, 8.4, 150.0), stone_material, true, "DepthsLeftWall")
	_add_box(Vector3(-321.0, 4.2, 418.0), Vector3(1.6, 8.4, 100.0), stone_material, true, "DepthsLeftWallSouth")
	_add_box(Vector3(-259.0, 4.2, 325.0), Vector3(1.6, 8.4, 290.0), stone_material, true, "DepthsRightWall")
	_add_box(Vector3(-290.0, 8.55, 325.0), Vector3(64.0, 1.3, 290.0), wall_material, true, "DepthsRoof")
	_add_box(Vector3(-290.0, 4.2, 472.0), Vector3(64.0, 8.4, 1.6), wall_material, true, "DepthsBackWall")
	_add_box(Vector3(-290.0, -0.035, 325.0), Vector3(60.0, 0.03, 286.0), inner_material, false, "DepthsInteriorFloor")

	# Side gallery: a second route branches west from the main passage.
	_add_box(Vector3(-360.0, -0.035, 350.0), Vector3(140.0, 0.03, 34.0), inner_material, false, "DepthsBranchFloor")
	_add_box(Vector3(-360.0, 4.2, 331.0), Vector3(140.0, 8.4, 1.6), stone_material, true, "DepthsBranchNorthWall")
	_add_box(Vector3(-360.0, 4.2, 369.0), Vector3(140.0, 8.4, 1.6), stone_material, true, "DepthsBranchSouthWall")
	_add_box(Vector3(-431.0, 4.2, 350.0), Vector3(1.6, 8.4, 39.0), stone_material, true, "DepthsBranchEndWall")
	_add_box(Vector3(-360.0, 8.55, 350.0), Vector3(140.0, 1.3, 38.0), wall_material, true, "DepthsBranchRoof")
	_add_box(Vector3(-390.0, -0.02, 350.0), Vector3(40.0, 0.02, 31.0), _material(Color("#3a484a"), 0.98), false, "DepthsLowerHall")

	var arch_mesh := TorusMesh.new()
	arch_mesh.inner_radius = 0.82
	arch_mesh.outer_radius = 1.0
	arch_mesh.rings = 12
	arch_mesh.ring_segments = 24
	var arch := MeshInstance3D.new()
	arch.name = "DepthsEntranceArch"
	arch.mesh = arch_mesh
	arch.material_override = _material(Color("#63777a"), 0.82, 0.08)
	arch.scale = Vector3(18.0, 11.0, 2.0)
	arch.position = Vector3(-290.0, 5.0, 178.0)
	add_child(arch)

	var crystal_mesh := SphereMesh.new()
	crystal_mesh.radius = 0.95
	crystal_mesh.height = 2.2
	crystal_mesh.radial_segments = 7
	crystal_mesh.rings = 4
	var crystal_material := _material(Color("#6dc9c6"), 0.28, 0.28)
	crystal_material.emission_enabled = true
	crystal_material.emission = Color("#2f9caa") * 0.45
	crystal_mesh.material = crystal_material
	var crystal_positions: Array[Vector3] = [
		Vector3(-310.0, 2.1, 215.0),
		Vector3(-270.0, 2.6, 255.0),
		Vector3(-310.0, 2.2, 300.0),
		Vector3(-270.0, 2.4, 342.0),
		Vector3(-374.0, 2.0, 350.0),
		Vector3(-410.0, 2.3, 350.0),
		Vector3(-374.0, 2.2, 360.0)
	]
	for index in range(crystal_positions.size()):
		var crystal := MeshInstance3D.new()
		crystal.name = "DepthCrystal%d" % index
		crystal.mesh = crystal_mesh
		crystal.position = crystal_positions[index]
		crystal.scale = Vector3(0.85, 1.25, 0.85)
		add_child(crystal)

	var crystal_light := OmniLight3D.new()
	crystal_light.name = "DepthCrystalLight"
	crystal_light.position = Vector3(-290.0, 3.0, 325.0)
	crystal_light.light_color = Color("#63c7d0")
	crystal_light.light_energy = 0.42
	crystal_light.omni_range = 42.0
	crystal_light.shadow_enabled = false
	add_child(crystal_light)
	_add_label("GALERÍA DE CRISTALES", Vector3(-390.0, 11.0, 350.0), 0.66, Color("#d6e6e2"))

func _build_forest_understory() -> void:
	# Understory fills the gaps between trunks while remaining a few batched
	# MultiMeshes. These instances are visual only and never add physics bodies.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261216

	var shrub_mesh := SphereMesh.new()
	shrub_mesh.radius = 0.78
	shrub_mesh.height = 1.2
	shrub_mesh.radial_segments = 16
	shrub_mesh.rings = 10
	var shrub_material := _create_foliage_wind_material()
	shrub_mesh.material = shrub_material

	var shrubs := MultiMesh.new()
	shrubs.transform_format = MultiMesh.TRANSFORM_3D
	shrubs.use_colors = true
	shrubs.mesh = shrub_mesh
	shrubs.instance_count = 720

	var route_start := Vector2(-38.0, -24.0)
	var route_end := Vector2(-230.0, -170.0)
	var route_delta := route_end - route_start
	var index := 0
	var attempts := 0
	while index < shrubs.instance_count and attempts < shrubs.instance_count * 40:
		attempts += 1
		if attempts % 128 == 0:
			await get_tree().process_frame
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(48.0, 158.0)
		var position_2d := Vector2(
			FOREST_CENTER.x + cos(angle) * radius,
			FOREST_CENTER.y + sin(angle) * radius
		)
		var route_t := clampf((position_2d - route_start).dot(route_delta) / route_delta.length_squared(), 0.0, 1.0)
		if position_2d.distance_to(route_start + route_delta * route_t) < 19.0:
			continue
		if position_2d.distance_to(FOREST_CENTER) < 25.0:
			continue

		var scale_value := rng.randf_range(0.72, 1.28)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(
			Vector3(rng.randf_range(1.0, 1.65), scale_value, rng.randf_range(0.95, 1.55))
		)
		var instance_position := Vector3(position_2d.x, 0.58 * scale_value, position_2d.y)
		shrubs.set_instance_transform(index, Transform3D(basis, instance_position))
		var green := rng.randf_range(0.78, 1.18)
		shrubs.set_instance_color(index, Color(0.24, 0.43, 0.25, 1.0) * green)
		index += 1

	var shrub_instance := MultiMeshInstance3D.new()
	shrub_instance.name = "ForestUnderstory"
	shrub_instance.multimesh = shrubs
	shrub_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shrub_instance)

	# Fallen trunks add scale cues and a sense of age without obstructing play.
	var log_mesh := BoxMesh.new()
	log_mesh.size = Vector3.ONE
	var log_material := _material(Color("#765b40"), 0.98)
	log_mesh.material = log_material
	var logs := MultiMesh.new()
	logs.transform_format = MultiMesh.TRANSFORM_3D
	logs.mesh = log_mesh
	logs.instance_count = 32
	for log_index: int in range(logs.instance_count):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(62.0, 150.0)
		var position_2d := Vector2(
			FOREST_CENTER.x + cos(angle) * radius,
			FOREST_CENTER.y + sin(angle) * radius
		)
		var rotation_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		var log_scale := Vector3(rng.randf_range(2.2, 4.8), 0.24, 0.34)
		logs.set_instance_transform(
			log_index,
			Transform3D(rotation_basis.scaled(log_scale), Vector3(position_2d.x, 0.18, position_2d.y))
		)
	var log_instance := MultiMeshInstance3D.new()
	log_instance.name = "ForestFallenLogs"
	log_instance.multimesh = logs
	add_child(log_instance)


func _build_mountain_foothills(stone_material: Material) -> void:
	# Low-poly boulder groups soften the transition from the central plain to
	# the high peaks. One simplified collider represents the whole instanced group.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261217
	var boulder_mesh := SphereMesh.new()
	boulder_mesh.radius = 1.0
	boulder_mesh.height = 1.15
	boulder_mesh.radial_segments = 8
	boulder_mesh.rings = 5
	boulder_mesh.material = stone_material
	var boulder_collision_faces := PackedVector3Array()
	var boulders := MultiMesh.new()
	boulders.transform_format = MultiMesh.TRANSFORM_3D
	boulders.mesh = boulder_mesh
	boulders.use_colors = true
	boulders.instance_count = 160

	var ramp_start := Vector2(MOUNTAIN_CENTER.x, MOUNTAIN_CENTER.y + 12.0)
	var ramp_end := Vector2(MOUNTAIN_CENTER.x, MOUNTAIN_CENTER.y - 232.0)
	var ramp_delta := ramp_end - ramp_start
	var index := 0
	var attempts := 0
	while index < boulders.instance_count and attempts < boulders.instance_count * 40:
		attempts += 1
		if attempts % 80 == 0:
			await get_tree().process_frame
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(58.0, 184.0)
		var xz := Vector2(
			MOUNTAIN_CENTER.x + cos(angle) * radius,
			MOUNTAIN_CENTER.y + sin(angle) * radius
		)
		var ramp_t := clampf((xz - ramp_start).dot(ramp_delta) / ramp_delta.length_squared(), 0.0, 1.0)
		if xz.distance_to(ramp_start + ramp_delta * ramp_t) < 14.0:
			continue
		var scale_value := rng.randf_range(1.2, 4.2)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(
			Vector3(scale_value * rng.randf_range(1.0, 1.65), scale_value * 0.72, scale_value)
		)
		var boulder_transform := Transform3D(basis, Vector3(xz.x, scale_value * 0.36, xz.y))
		boulders.set_instance_transform(index, boulder_transform)
		_append_octahedron_collision_faces(boulder_collision_faces, boulder_transform, 1.15 / 2.0)
		boulders.set_instance_color(index, Color(0.58, 0.61, 0.62, 1.0) * rng.randf_range(0.76, 1.18))
		index += 1

	var boulder_instance := MultiMeshInstance3D.new()
	boulder_instance.name = "MountainFoothillBoulders"
	boulder_instance.multimesh = boulders
	add_child(boulder_instance)
	var boulder_collision := _create_batched_static_collision(
		"MountainBoulderCollision",
		boulder_collision_faces
	)
	add_child(boulder_collision)


func _build_coast_foam() -> void:
	# Broken foam patches make the land/sea boundary readable from ground level.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261218
	var foam_mesh := SphereMesh.new()
	foam_mesh.radius = 1.0
	foam_mesh.height = 1.15
	foam_mesh.radial_segments = 8
	foam_mesh.rings = 5
	var foam_shader := Shader.new()
	foam_shader.code = """
shader_type spatial;
render_mode cull_back;
void vertex() {
	float phase = TIME * 0.72 + float(INSTANCE_ID) * 0.91;
	VERTEX.y += sin(phase + VERTEX.x * 0.35) * 0.34;
	VERTEX.x += cos(phase * 0.74 + VERTEX.z * 0.4) * 0.045;
}
void fragment() {
	float pulse = 0.88 + 0.12 * sin(TIME * 1.1 + UV.x * 14.0 + UV.y * 9.0);
	ALBEDO = COLOR.rgb * pulse;
	ROUGHNESS = 0.48;
	EMISSION = COLOR.rgb * 0.035;
}
"""
	var foam_material := ShaderMaterial.new()
	foam_material.shader = foam_shader
	foam_mesh.material = foam_material

	var foam := MultiMesh.new()
	foam.transform_format = MultiMesh.TRANSFORM_3D
	foam.use_colors = true
	foam.mesh = foam_mesh
	foam.instance_count = 104
	for index: int in range(foam.instance_count):
		var z_position := COAST_CENTER.y - 132.0 + float(index) * 2.55
		var x_position := 370.0 + rng.randf_range(-5.0, 5.0)
		var scale_x := rng.randf_range(1.35, 3.1)
		var scale_z := rng.randf_range(0.42, 0.88)
		var basis := Basis().scaled(Vector3(scale_x, rng.randf_range(0.07, 0.12), scale_z))
		foam.set_instance_transform(index, Transform3D(basis, Vector3(x_position, 0.12, z_position)))
		foam.set_instance_color(index, Color(0.76, 0.87, 0.84, 1.0) * rng.randf_range(0.88, 1.12))

	var foam_instance := MultiMeshInstance3D.new()
	foam_instance.name = "CoastFoamLine"
	foam_instance.multimesh = foam
	add_child(foam_instance)


func _build_depths_details(stone_material: Material) -> void:
	# Ceiling and floor formations add depth to the cave while leaving a wide,
	# uninterrupted walking lane down the centre of the passage.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261219
	var formation_mesh := CylinderMesh.new()
	formation_mesh.top_radius = 0.0
	formation_mesh.bottom_radius = 0.62
	formation_mesh.height = 1.0
	formation_mesh.radial_segments = 7
	formation_mesh.rings = 1
	formation_mesh.material = stone_material

	var stalagmites := MultiMesh.new()
	stalagmites.transform_format = MultiMesh.TRANSFORM_3D
	stalagmites.mesh = formation_mesh
	stalagmites.instance_count = 34
	var stalactites := MultiMesh.new()
	stalactites.transform_format = MultiMesh.TRANSFORM_3D
	stalactites.mesh = formation_mesh
	stalactites.instance_count = 34

	for index: int in range(34):
		var side_x := -314.0 if index % 2 == 0 else -266.0
		var z_position := 220.0 + float(index) * 6.55
		var height := rng.randf_range(0.8, 1.9)
		var width := rng.randf_range(0.72, 1.22)
		var shape_basis := Basis().scaled(Vector3(width, height, width))
		stalagmites.set_instance_transform(
			index,
			Transform3D(shape_basis, Vector3(side_x, height * 0.5, z_position))
		)
		var ceiling_basis := Basis(Vector3.RIGHT, PI).scaled(Vector3(width, height, width))
		stalactites.set_instance_transform(
			index,
			Transform3D(ceiling_basis, Vector3(side_x, 7.9 - height * 0.5, z_position + 2.8))
		)

	var floor_instance := MultiMeshInstance3D.new()
	floor_instance.name = "DepthsFloorDetails"
	floor_instance.multimesh = stalagmites
	add_child(floor_instance)
	var ceiling_instance := MultiMeshInstance3D.new()
	ceiling_instance.name = "DepthsCeilingDetails"
	ceiling_instance.multimesh = stalactites
	add_child(ceiling_instance)
