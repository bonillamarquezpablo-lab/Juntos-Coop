extends Node3D
class_name WorldBuilder

signal build_progress(progress: float, stage: String)
signal world_ready
signal checkpoint_activated(checkpoint_id: int, respawn_position: Vector3)
signal item_collected(body: Node3D, item_id: StringName, pickup_id: int)
signal hazard_contact(body: Node3D, damage: int)

const PAD_POSITIONS: Array[Vector3] = [Vector3(-3.1, 0.0, -11.2), Vector3(3.1, 0.0, -11.2)]
const HEART_POSITIONS: Array[Vector3] = [Vector3(4.0, 0.85, -4.5), Vector3(-4.0, 0.85, -28.0), Vector3(4.2, 0.85, -42.0)]

const MAP_WORLD_SIZE: float = 1200.0
const DAY_CYCLE_SECONDS: float = 1800.0
const ENVIRONMENT_REFRESH_INTERVAL_SECONDS: float = 0.5
const INITIAL_DAY_PHASE: float = 0.36
const FOREST_CENTER: Vector2 = Vector2(-270.0, -220.0)
const MOUNTAIN_CENTER: Vector2 = Vector2(270.0, -300.0)
const COAST_CENTER: Vector2 = Vector2(320.0, 220.0)
const DEPTHS_CENTER: Vector2 = Vector2(-290.0, 275.0)

var gate_body: StaticBody3D
var gate_visual: MeshInstance3D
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
var _day_cycle_elapsed: float = 0.0
var _environment_update_remaining: float = 0.0
var _sun_light: DirectionalLight3D
var _moon_light: DirectionalLight3D
var _sky_material: ProceduralSkyMaterial
var _environment: Environment
var is_world_ready: bool = false
@export_storage var _is_cached_snapshot: bool = false

func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	if _is_cached_snapshot:
		if _restore_cached_references():
			call_deferred("_activate_cached_world")
			return
		_is_cached_snapshot = false
		_clear_cached_children()
		call_deferred("_build_level")
		return
	if _try_restore_cached_world():
		return
	call_deferred("_build_level")

func _try_restore_cached_world() -> bool:
	var snapshot := AssetCache.load_world_snapshot()
	if not is_instance_valid(snapshot):
		return false
	var restored_world := snapshot.instantiate() as WorldBuilder
	if not is_instance_valid(restored_world):
		push_warning("Juntos: la copia local no contiene un mundo compatible; se reconstruirá.")
		return false
	if not restored_world._is_cached_snapshot or not restored_world._is_valid_cached_world():
		restored_world.free()
		push_warning("Juntos: la copia local del mundo no está completa; se reconstruirá.")
		return false
	var parent := get_parent()
	if not is_instance_valid(parent):
		restored_world.free()
		return false
	var sibling_index := get_index()
	restored_world.name = name
	parent.remove_child(self)
	parent.add_child(restored_world)
	parent.move_child(restored_world, sibling_index)
	queue_free()
	return true

func _is_valid_cached_world() -> bool:
	return (
		get_node_or_null("WorldGround") is StaticBody3D
		and get_node_or_null("ForestRegionTrunks") is MultiMeshInstance3D
		and get_node_or_null("MountainPeaks") is MultiMeshInstance3D
		and get_node_or_null("OceanSurface") is MeshInstance3D
		and get_node_or_null("DepthsLowerHall") is Node3D
		and get_node_or_null("FinishTrigger") is Area3D
		and get_node_or_null("CoopGate/GateVisual") is MeshInstance3D
		and get_node_or_null("CoopGate/GateCollision") is CollisionShape3D
		and get_node_or_null("SwingObstacle/DamageArea") is Area3D
		and get_node_or_null("Sun") is DirectionalLight3D
		and get_node_or_null("Moon") is DirectionalLight3D
		and get_node_or_null("WorldEnvironment") is WorldEnvironment
		and get_node_or_null("CheckpointTrigger1") is Area3D
		and get_node_or_null("CheckpointTrigger2") is Area3D
		and get_node_or_null("Pickup_healing_herb") is Area3D
		and get_node_or_null("Pickup_ancient_key") is Area3D
	)

func _restore_cached_references() -> bool:
	if not _is_valid_cached_world():
		push_warning("Juntos: la copia carece de nodos principales del mundo.")
		return false
	gate_body = get_node("CoopGate") as StaticBody3D
	gate_visual = gate_body.get_node("GateVisual") as MeshInstance3D
	gate_collision = gate_body.get_node("GateCollision") as CollisionShape3D
	moving_bar = get_node("SwingObstacle") as AnimatableBody3D
	finish_area = get_node("FinishTrigger") as Area3D
	heart_nodes.clear()
	for index in range(HEART_POSITIONS.size()):
		var heart := get_node_or_null("Collectible%d" % index) as MeshInstance3D
		if not is_instance_valid(heart):
			push_warning("Juntos: falta el coleccionable %d en la copia del mundo." % index)
			return false
		heart_nodes.append(heart)
	pad_visuals.clear()
	pad_materials.clear()
	for index in range(PAD_POSITIONS.size()):
		var pad_root := get_node_or_null("CoopPad%d" % index) as Node3D
		if not is_instance_valid(pad_root) or pad_root.get_child_count() == 0:
			push_warning("Juntos: falta la plataforma cooperativa %d en la copia del mundo." % index)
			return false
		var pad_visual := pad_root.get_child(0) as MeshInstance3D
		var pad_material := pad_visual.material_override as StandardMaterial3D if is_instance_valid(pad_visual) else null
		if not is_instance_valid(pad_visual) or not is_instance_valid(pad_material):
			push_warning("Juntos: faltan los materiales de la plataforma cooperativa %d." % index)
			return false
		pad_visuals.append(pad_visual)
		pad_materials.append(pad_material)
	checkpoint_areas.clear()
	_checkpoint_materials.clear()
	for checkpoint_id in [1, 2]:
		var checkpoint_area := get_node("CheckpointTrigger%d" % checkpoint_id) as Area3D
		var marker := get_node_or_null("CheckpointMarker%d" % checkpoint_id) as Node3D
		if not is_instance_valid(marker) or marker.get_child_count() < 2:
			push_warning("Juntos: falta el marcador del punto de control %d." % checkpoint_id)
			return false
		var flag := marker.get_child(1) as MeshInstance3D
		var flag_material := flag.material_override as StandardMaterial3D if is_instance_valid(flag) else null
		if not is_instance_valid(flag_material):
			push_warning("Juntos: falta el material de la bandera del punto de control %d." % checkpoint_id)
			return false
		checkpoint_areas.append(checkpoint_area)
		_checkpoint_materials.append(flag_material)
	item_pickups.clear()
	item_pickups[0] = get_node("Pickup_healing_herb") as Area3D
	item_pickups[1] = get_node("Pickup_ancient_key") as Area3D
	_sun_light = get_node("Sun") as DirectionalLight3D
	_moon_light = get_node("Moon") as DirectionalLight3D
	var world_environment := get_node("WorldEnvironment") as WorldEnvironment
	_environment = world_environment.environment
	if not is_instance_valid(_environment) or not is_instance_valid(_environment.sky):
		push_warning("Juntos: falta el entorno o el cielo en la copia del mundo.")
		return false
	_sky_material = _environment.sky.sky_material as ProceduralSkyMaterial
	if not is_instance_valid(_sky_material):
		push_warning("Juntos: falta el material del cielo en la copia del mundo.")
		return false
	_materials.clear()
	_players_at_finish.clear()
	_pad_active = [false, false]
	_active_checkpoint_id = 0
	_obstacle_phase = 0.0
	_day_cycle_elapsed = 0.0
	_environment_update_remaining = 0.0
	_connect_cached_world_signals()
	return true

func _connect_cached_world_signals() -> void:
	var damage_area := get_node("SwingObstacle/DamageArea") as Area3D
	var hazard_callback := Callable(self, "_on_hazard_body_entered")
	if not damage_area.body_entered.is_connected(hazard_callback):
		damage_area.body_entered.connect(hazard_callback)
	var finish_enter_callback := Callable(self, "_on_finish_body_entered")
	var finish_exit_callback := Callable(self, "_on_finish_body_exited")
	if not finish_area.body_entered.is_connected(finish_enter_callback):
		finish_area.body_entered.connect(finish_enter_callback)
	if not finish_area.body_exited.is_connected(finish_exit_callback):
		finish_area.body_exited.connect(finish_exit_callback)
	for checkpoint_index in range(checkpoint_areas.size()):
		var checkpoint_id := checkpoint_index + 1
		var spawn_z := -32.0 if checkpoint_id == 1 else -45.0
		var checkpoint_callback := Callable(self, "_on_checkpoint_body_entered").bind(checkpoint_id, Vector3(0.0, 0.0, spawn_z))
		if not checkpoint_areas[checkpoint_index].body_entered.is_connected(checkpoint_callback):
			checkpoint_areas[checkpoint_index].body_entered.connect(checkpoint_callback)
	for pickup_id in [0, 1]:
		var pickup := item_pickups[pickup_id] as Area3D
		var item_id: StringName = &"healing_herb" if pickup_id == 0 else &"ancient_key"
		var pickup_callback := Callable(self, "_on_item_pickup_body_entered").bind(item_id, pickup_id)
		if not pickup.body_entered.is_connected(pickup_callback):
			pickup.body_entered.connect(pickup_callback)

func _activate_cached_world() -> void:
	if not is_inside_tree():
		return
	is_world_ready = true
	set_process(true)
	set_physics_process(true)
	_report_build_progress(1.0, "Mundo cargado desde el teléfono")
	world_ready.emit()

func _clear_cached_children() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

func _save_world_snapshot() -> void:
	_report_build_progress(0.99, "Guardando el mundo en el teléfono")
	_assign_cached_owners(self)
	_is_cached_snapshot = true
	var snapshot := PackedScene.new()
	var pack_error := snapshot.pack(self)
	_is_cached_snapshot = false
	if pack_error != OK:
		push_warning("Juntos: no se pudo preparar la copia del mundo (%s)." % error_string(pack_error))
		return
	if not AssetCache.save_world_snapshot(snapshot):
		push_warning("Juntos: se continuará con el mundo en memoria; la copia local no se ha podido guardar.")

func _assign_cached_owners(parent_node: Node) -> void:
	for child in parent_node.get_children():
		child.owner = self
		_assign_cached_owners(child)

func _process(delta: float) -> void:
	# Decorative collectibles do not participate in physics; animate them at render rate.
	for heart in heart_nodes:
		if is_instance_valid(heart) and heart.visible:
			heart.rotate_y(delta * 1.8)
	for pickup_value: Variant in item_pickups.values():
		var pickup := pickup_value as Area3D
		if is_instance_valid(pickup) and pickup.visible:
			var visual := pickup.get_node_or_null("Visual") as Node3D
			if is_instance_valid(visual):
				visual.rotate_y(delta * 1.35)

	# Refresh the 30-minute day cycle at 2 Hz. A half-second step is visually
	# imperceptible at this cycle speed, while avoiding repeated procedural-sky
	# and ambient-radiance refreshes ten times per second.
	_day_cycle_elapsed = fposmod(_day_cycle_elapsed + delta, DAY_CYCLE_SECONDS)
	_environment_update_remaining -= delta
	if _environment_update_remaining <= 0.0:
		_environment_update_remaining = ENVIRONMENT_REFRESH_INTERVAL_SECONDS
		_update_day_night()

func _physics_process(delta: float) -> void:
	# The swinging obstacle has a collider, so update it on the physics tick
	# instead of writing its transform every rendered frame.
	_obstacle_phase += delta * 1.55
	if is_instance_valid(moving_bar):
		moving_bar.rotation.y = sin(_obstacle_phase) * 0.88

func _build_level() -> void:
	_report_build_progress(0.02, "Preparando los recursos del terreno")
	var ground_material := _material(Color("#b2c5a5"), 0.94)
	ground_material.albedo_texture = _build_ground_texture()
	_report_build_progress(0.04, "Guardando los materiales del terreno")
	await get_tree().process_frame
	ground_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ground_material.uv1_scale = Vector3(22.0, 22.0, 1.0)
	var path_material := _material(Color("#b8a987"), 0.88)
	path_material.albedo_texture = _build_path_texture()
	path_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	path_material.uv1_scale = Vector3(13.0, 13.0, 1.0)
	var forest_floor_material := _material(Color("#718b5b"), 0.95)
	forest_floor_material.albedo_texture = ground_material.albedo_texture
	forest_floor_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	forest_floor_material.uv1_scale = Vector3(22.0, 10.0, 1.0)
	var stone_material := _material(Color("#64747b"), 0.84)
	var gold_material := _material(Color("#edbd55"), 0.48, 0.08)
	var gate_material := _material(Color("#79523b"), 0.82)
	var trim_material := _material(Color("#e9d8ad"), 0.68)
	var obstacle_material := _material(Color("#d87553"), 0.62)
	var heart_material := _material(Color("#ef6d91"), 0.34)

	# The original cooperative trial is retained inside a much larger continuous world.
	_report_build_progress(0.10, "Construyendo el mundo abierto")
	await get_tree().process_frame
	await _build_open_world(ground_material, path_material, forest_floor_material, stone_material)
	_report_build_progress(0.93, "Terminando el recorrido cooperativo")
	await get_tree().process_frame

	# WorldGround is the sole continuous floor collider. MainPath is only a
	# visual material overlay; a second coplanar StaticBody caused ambiguous contacts.
	# Lift the visual overlays slightly above WorldGround to avoid z-fighting;
	# they do not carry collision and do not alter the player support plane.
	_add_box(Vector3(0.0, -0.535, -22.0), Vector3(15.0, 1.0, 58.0), ground_material, false, "MainPath")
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
		_add_box(Vector3(side * 7.3, 0.55, -22.0), Vector3(0.32, 1.1, 56.0), trim_material, false, rail_name)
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
	var gate_mesh := BoxMesh.new()
	gate_mesh.size = Vector3(14.0, 5.3, 0.72)
	gate_mesh.material = gate_material
	gate_visual = MeshInstance3D.new()
	gate_visual.name = "GateVisual"
	gate_visual.mesh = gate_mesh
	gate_body.add_child(gate_visual)
	gate_collision = CollisionShape3D.new()
	gate_collision.name = "GateCollision"
	var gate_shape := BoxShape3D.new()
	gate_shape.size = gate_mesh.size
	gate_collision.shape = gate_shape
	gate_body.add_child(gate_collision)
	_add_box(Vector3(0.0, 5.55, -16.5), Vector3(14.6, 0.28, 1.0), gold_material, false, "GateHeader")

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
	_build_finish_area()
	_build_checkpoints()
	_build_item_pickups()
	_report_build_progress(0.95, "Preparando la iluminación y el entorno")
	await _build_environment()
	_report_build_progress(0.98, "Calentando gráficos y materiales")
	for _warmup_frame in range(3):
		await get_tree().process_frame
	_save_world_snapshot()
	is_world_ready = true
	set_process(true)
	set_physics_process(true)
	_report_build_progress(1.0, "Mundo preparado")
	world_ready.emit()

func _build_lantern_caps(material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.55, 0.55, 0.55)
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
	add_child(lanterns)

func _build_environment() -> void:
	var light := DirectionalLight3D.new()
	light.name = "Sun"
	light.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	light.light_color = Color("#fff1d9")
	light.light_energy = 1.38
	light.shadow_enabled = true
	light.shadow_blur = 0.75
	light.shadow_bias = 0.025
	_sun_light = light
	# Keep the mobile-friendly two-cascade shadow setup, concentrating the
	# useful range around the playable route and softening its far transition.
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	# Keep the established 38 m mobile shadow budget; improve edge softness
	# and nearby contrast instead of expanding the shadow-map coverage.
	light.directional_shadow_max_distance = 38.0
	light.directional_shadow_split_1 = 0.30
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
	sky_material.sky_top_color = Color("#527d91")
	sky_material.sky_horizon_color = Color("#d7c8aa")
	sky_material.ground_bottom_color = Color("#303c32")
	sky_material.ground_horizon_color = Color("#899a78")
	sky_material.sun_angle_max = 16.0
	sky_material.sun_curve = 0.18
	sky.sky_material = sky_material
	environment.sky = sky
	# Sky illumination lifts shadows without flattening the direction of the sun.
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.54
	environment.ambient_light_color = Color("#c2cbd4")
	environment.ambient_light_sky_contribution = 0.58
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 1.12
	# Low-cost color grading restores definition between sunlit and shaded areas.
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.08
	# Depth fog gives the forest a clearer foreground and a softer distant layer.
	# Volumetric fog is intentionally avoided on the Android mobile renderer.
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = sky_material.sky_horizon_color
	environment.fog_density = 0.0008
	environment.fog_depth_begin = 155.0
	environment.fog_depth_end = 1080.0
	environment.fog_sky_affect = 0.06
	world_environment.environment = environment
	add_child(world_environment)
	_sky_material = sky_material
	_environment = environment
	_update_day_night()
	_report_build_progress(0.965, "Preparando vegetación y cielo")
	await get_tree().process_frame
	_build_forest_edges()
	_report_build_progress(0.975, "Preparando los detalles del paisaje")
	await get_tree().process_frame
	_build_grass_banks()

func get_day_cycle_phase() -> float:
	return fposmod(_day_cycle_elapsed / DAY_CYCLE_SECONDS + INITIAL_DAY_PHASE, 1.0)

func get_environment_refresh_interval() -> float:
	return ENVIRONMENT_REFRESH_INTERVAL_SECONDS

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
	_sun_light.light_color = Color("#fff1d9").lerp(Color("#ffad78"), dusk)
	_sun_light.light_energy = 1.38 * daylight
	_sun_light.visible = daylight > 0.005
	_moon_light.light_energy = 0.14 * night
	_moon_light.visible = night > 0.08

	var sky_top := Color("#101d33").lerp(Color("#527d91"), daylight)
	var sky_horizon := Color("#101a2b").lerp(Color("#d7c8aa"), daylight)
	var ground_bottom := Color("#090f19").lerp(Color("#303c32"), daylight)
	var ground_horizon := Color("#202d3b").lerp(Color("#899a78"), daylight)
	var dusk_mix := dusk * 0.72
	_sky_material.sky_top_color = sky_top.lerp(Color("#46546d"), dusk_mix)
	_sky_material.sky_horizon_color = sky_horizon.lerp(Color("#df875b"), dusk_mix)
	_sky_material.ground_bottom_color = ground_bottom
	_sky_material.ground_horizon_color = ground_horizon.lerp(Color("#765447"), dusk_mix)
	_environment.ambient_light_color = Color("#52627a").lerp(Color("#c2cbd4"), daylight).lerp(Color("#e1ad87"), dusk_mix)
	_environment.ambient_light_energy = lerpf(0.20, 0.54, daylight)
	_environment.fog_light_color = _sky_material.sky_horizon_color

func _smooth_transition(edge_start: float, edge_end: float, value: float) -> float:
	var t := clampf((value - edge_start) / (edge_end - edge_start), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _build_grass_banks() -> void:
	# Thousands of small blades share a single MultiMesh draw call. A minimal
	# vertex wind keeps the banks alive while avoiding per-blade scene nodes.
	var grass_mesh := CylinderMesh.new()
	grass_mesh.top_radius = 0.006
	grass_mesh.bottom_radius = 0.052
	grass_mesh.height = 0.38
	grass_mesh.radial_segments = 4
	grass_mesh.rings = 2

	var grass_shader := Shader.new()
	grass_shader.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float height_mask = clamp(VERTEX.y / 0.38 + 0.5, 0.0, 1.0);
	float phase = TIME * 1.15 + float(INSTANCE_ID) * 0.31;
	VERTEX.x += sin(phase) * 0.035 * height_mask;
	VERTEX.z += cos(phase * 0.83) * 0.018 * height_mask;
}
void fragment() {
	float height_mask = clamp(VERTEX.y / 0.38 + 0.5, 0.0, 1.0);
	vec3 lower = vec3(0.23, 0.36, 0.17);
	vec3 upper = vec3(0.52, 0.68, 0.34);
	ALBEDO = mix(lower, upper, height_mask) * COLOR.rgb;
	ROUGHNESS = 0.98;
}
"""
	var grass_material := ShaderMaterial.new()
	grass_material.shader = grass_shader
	grass_mesh.material = grass_material

	var grass_multimesh := MultiMesh.new()
	grass_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	grass_multimesh.use_colors = true
	grass_multimesh.mesh = grass_mesh
	grass_multimesh.instance_count = 2800

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261210
	for index: int in range(grass_multimesh.instance_count):
		var side := -1.0 if index % 2 == 0 else 1.0
		var x_position := rng.randf_range(7.65, 10.28) * side
		var z_position := rng.randf_range(-50.0, 7.5)
		var scale_value := rng.randf_range(0.65, 1.40)
		var angle := rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, angle).scaled(Vector3(scale_value, scale_value, scale_value))
		grass_multimesh.set_instance_transform(
			index,
			Transform3D(basis, Vector3(x_position, 0.19 * scale_value, z_position))
		)
		var green_variation := rng.randf_range(0.88, 1.10)
		grass_multimesh.set_instance_color(index, Color(0.96, green_variation, 0.84, 1.0))

	var grass_instance := MultiMeshInstance3D.new()
	grass_instance.name = "GrassBanks"
	grass_instance.multimesh = grass_multimesh
	grass_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass_instance)

func _build_checkpoints() -> void:
	_build_checkpoint(1, -30.5, -32.0)
	_build_checkpoint(2, -43.5, -45.0)

func _build_checkpoint(checkpoint_id: int, trigger_z: float, spawn_z: float) -> void:
	var area := Area3D.new()
	area.name = "CheckpointTrigger%d" % checkpoint_id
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

func _on_item_pickup_body_entered(body: Node3D, item_id: StringName, pickup_id: int) -> void:
	if is_instance_valid(body) and body.is_in_group("players"):
		item_collected.emit(body, item_id, pickup_id)

func set_item_collected(pickup_id: int) -> void:
	if not item_pickups.has(pickup_id):
		return
	var area: Area3D = item_pickups[pickup_id]
	if is_instance_valid(area):
		area.monitoring = false
		area.visible = false

func reset_item_pickups() -> void:
	for pickup_id: Variant in item_pickups.keys():
		var area: Area3D = item_pickups[pickup_id]
		if is_instance_valid(area):
			area.monitoring = true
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
	return player.global_position.distance_to(HEART_POSITIONS[heart_index]) < 1.05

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
	trunk_mesh.radial_segments = 10
	var trunk_material := _material(Color.WHITE, 0.96)
	trunk_material.vertex_color_use_as_albedo = true
	trunk_mesh.material = trunk_material

	var broadleaf_mesh := SphereMesh.new()
	broadleaf_mesh.radius = 1.0
	broadleaf_mesh.height = 1.85
	broadleaf_mesh.radial_segments = 16
	broadleaf_mesh.rings = 10
	var broadleaf_material := _material(Color.WHITE, 0.94)
	broadleaf_material.vertex_color_use_as_albedo = true
	broadleaf_mesh.material = broadleaf_material

	var pine_mesh := CylinderMesh.new()
	pine_mesh.top_radius = 0.0
	pine_mesh.bottom_radius = 0.95
	pine_mesh.height = 2.25
	pine_mesh.radial_segments = 11
	pine_mesh.rings = 3
	var pine_material := _material(Color.WHITE, 0.96)
	pine_material.vertex_color_use_as_albedo = true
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
					var crown_scale: Vector3 = broadleaf_scales[cluster_index] * scale_value
					var crown_basis := Basis().scaled(crown_scale)
					var crown_position := tree_position + broadleaf_offsets[cluster_index] * scale_value
					broadleaf_crowns.set_instance_transform(instance_index, Transform3D(crown_basis, crown_position))
					var foliage_tint := rng.randf_range(0.88, 1.12)
					var base_green := Color(0.31, 0.49, 0.29, 1.0)
					broadleaf_crowns.set_instance_color(instance_index, base_green * foliage_tint)
			else:
				for tier_index: int in range(3):
					var instance_index := species_index * 3 + tier_index
					var tier_width := pine_widths[tier_index] * scale_value
					var tier_height := scale_value * (1.0 if tier_index == 0 else 0.94)
					var tier_basis := Basis().scaled(Vector3(tier_width, tier_height, tier_width))
					var tier_position := tree_position + Vector3(
						rng.randf_range(-0.06, 0.06),
						pine_heights[tier_index] * scale_value,
						rng.randf_range(-0.06, 0.06)
					)
					pine_tiers.set_instance_transform(instance_index, Transform3D(tier_basis, tier_position))
					var pine_tint := rng.randf_range(0.82, 1.08)
					pine_tiers.set_instance_color(instance_index, Color(0.24, 0.42, 0.28, 1.0) * pine_tint)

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
	var rock_material := _material(Color.WHITE, 0.98)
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
	_ground_texture = AssetCache.load_or_build_texture("ground_surface", Callable(self, "_generate_ground_texture"))
	if not is_instance_valid(_ground_texture):
		_ground_texture = _generate_ground_texture()
	return _ground_texture


func _generate_ground_texture() -> Texture2D:
	return _build_surface_texture(Color("#e0dbc9"), 20261209, 0.22)

func _build_path_texture() -> Texture2D:
	if is_instance_valid(_path_texture):
		return _path_texture
	_path_texture = AssetCache.load_or_build_texture("path_surface", Callable(self, "_generate_path_texture"))
	if not is_instance_valid(_path_texture):
		_path_texture = _generate_path_texture()
	return _path_texture


func _generate_path_texture() -> Texture2D:
	return _build_surface_texture(Color("#ead8bd"), 20261211, 0.19)

func _build_surface_texture(base_color: Color, seed_value: int, contrast: float) -> Texture2D:
	# Layered seamless noise creates broad earth variation, compact soil grain
	# and scattered darker flecks without external image assets.
	const texture_size: int = 256
	var broad_noise := FastNoiseLite.new()
	broad_noise.seed = seed_value
	broad_noise.frequency = 0.026
	broad_noise.fractal_octaves = 4
	broad_noise.fractal_gain = 0.48
	var detail_noise := FastNoiseLite.new()
	detail_noise.seed = seed_value + 19
	detail_noise.frequency = 0.12
	detail_noise.fractal_octaves = 2
	var grain_noise := FastNoiseLite.new()
	grain_noise.seed = seed_value + 41
	grain_noise.frequency = 0.52
	var broad_image := broad_noise.get_seamless_image(texture_size, texture_size, false, false, 0.18, true)
	var detail_image := detail_noise.get_seamless_image(texture_size, texture_size, false, false, 0.18, true)
	var grain_image := grain_noise.get_seamless_image(texture_size, texture_size, false, false, 0.18, true)
	var image := Image.create(texture_size, texture_size, false, Image.FORMAT_RGBA8)
	for y in range(texture_size):
		for x in range(texture_size):
			var broad := broad_image.get_pixel(x, y).r - 0.5
			var detail := detail_image.get_pixel(x, y).r - 0.5
			var grain := grain_image.get_pixel(x, y).r
			var variation := broad * 0.54 + detail * 0.28 + (grain - 0.5) * 0.16
			var shade := clampf(0.94 + variation * (1.0 + contrast), 0.63, 1.20)
			var fleck := 1.0
			if grain > 0.79 and detail > 0.02:
				fleck = 0.76
			elif grain < 0.12 and broad < 0.0:
				fleck = 1.08
			var rgb := base_color * (shade * fleck)
			image.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, 1.0))
	# Mipmaps reduce shimmer on long oblique ground views; anisotropic filtering
	# keeps the terrain and paths sharp without increasing mesh or draw-call counts.
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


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

	var camp_material := _material(Color("#bba98a"), 0.92)
	camp_material.albedo_texture = _build_path_texture()
	camp_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	camp_material.uv1_scale = Vector3(34.0, 34.0, 1.0)
	var mountain_floor := _material(Color("#85847c"), 0.92)
	var shore_material := _material(Color("#d7c49b"), 0.94)
	var depths_floor := _material(Color("#4b5553"), 0.94)

	_add_box(Vector3(0.0, -0.038, 0.0), Vector3(104.0, 0.024, 100.0), camp_material, false, "CampClearing")
	_add_box(Vector3(FOREST_CENTER.x, -0.038, FOREST_CENTER.y), Vector3(310.0, 0.024, 320.0), forest_material, false, "ForestRegion")
	_add_box(Vector3(MOUNTAIN_CENTER.x, -0.038, MOUNTAIN_CENTER.y), Vector3(310.0, 0.024, 320.0), mountain_floor, false, "MountainRegion")
	_add_box(Vector3(COAST_CENTER.x, -0.038, COAST_CENTER.y), Vector3(320.0, 0.024, 290.0), shore_material, false, "CoastRegion")
	_add_box(Vector3(DEPTHS_CENTER.x, -0.038, DEPTHS_CENTER.y), Vector3(320.0, 0.024, 330.0), depths_floor, false, "DepthsRegion")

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

	_report_build_progress(0.14, "Creando el campamento central")
	await get_tree().process_frame
	_build_central_camp()
	_report_build_progress(0.22, "Preparando el bosque")
	await get_tree().process_frame
	_build_forest_grove()
	_report_build_progress(0.36, "Preparando la vegetación del bosque")
	await get_tree().process_frame
	_build_forest_understory()
	_report_build_progress(0.49, "Construyendo las montañas")
	await get_tree().process_frame
	_build_mountain_range(stone_material)
	_report_build_progress(0.61, "Terminando las rutas de montaña")
	await get_tree().process_frame
	_build_mountain_foothills(stone_material)
	_report_build_progress(0.70, "Construyendo la costa")
	await get_tree().process_frame
	_build_coastline()
	_report_build_progress(0.79, "Añadiendo agua y espuma")
	await get_tree().process_frame
	_build_coast_foam()
	_report_build_progress(0.85, "Abriendo las profundidades")
	await get_tree().process_frame
	_build_depths_entrance(stone_material)
	_report_build_progress(0.90, "Terminando el mundo")
	await get_tree().process_frame
	_build_depths_details(stone_material)

func _report_build_progress(progress: float, stage: String) -> void:
	build_progress.emit(clampf(progress, 0.0, 1.0), stage)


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

	var fire_light := OmniLight3D.new()
	fire_light.name = "CampfireLight"
	fire_light.position = Vector3(0.0, 2.0, 0.0)
	fire_light.light_color = Color("#ffad68")
	fire_light.light_energy = 1.35
	fire_light.omni_range = 18.0
	fire_light.shadow_enabled = false
	fire_root.add_child(fire_light)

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

func _build_forest_grove() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261212

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 4.0
	trunk_mesh.radial_segments = 9
	var trunk_material := _material(Color.WHITE, 0.98)
	trunk_material.vertex_color_use_as_albedo = true
	trunk_mesh.material = trunk_material

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.0
	crown_mesh.height = 1.9
	crown_mesh.radial_segments = 12
	crown_mesh.rings = 7
	var crown_material := _material(Color.WHITE, 0.96)
	crown_material.vertex_color_use_as_albedo = true
	crown_mesh.material = crown_material

	var tree_count: int = 480
	# All tree trunks share one static concave collider. Rendering remains fully
	# instanced and foliage stays non-colliding, avoiding hundreds of physics bodies.
	var trunk_collision_faces := PackedVector3Array()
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
	crown_clusters.instance_count = tree_count * 2

	var route_start := Vector2(-38.0, -24.0)
	var route_end := Vector2(-230.0, -170.0)
	var route_delta := route_end - route_start
	var index := 0
	while index < tree_count:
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
		trunk_collision_faces.append_array(
			_build_frustum_collision_faces(
				tree_position + Vector3(0.0, 2.0 * scale_value, 0.0),
				0.24 * scale_value,
				0.16 * scale_value,
				4.0 * scale_value,
				8
			)
		)
		var trunk_basis := Basis().scaled(Vector3.ONE * scale_value)
		trunks.set_instance_transform(index, Transform3D(trunk_basis, tree_position + Vector3(0.0, 2.0 * scale_value, 0.0)))
		crowns.set_instance_transform(
			index,
			Transform3D(
				Basis().scaled(Vector3(3.7, 2.9, 3.7) * scale_value),
				tree_position + Vector3(0.0, 4.85 * scale_value, 0.0)
			)
		)
		# Two offset foliage lobes break the repeated single-sphere silhouette.
		for cluster_index: int in range(2):
			var cluster_side := -1.0 if cluster_index == 0 else 1.0
			var cluster_scale := rng.randf_range(0.84, 1.12)
			var cluster_basis := Basis().scaled(Vector3(2.05, 1.78, 2.05) * scale_value * cluster_scale)
			var cluster_position := tree_position + Vector3(
				cluster_side * 1.72 * scale_value,
				4.68 * scale_value,
				rng.randf_range(-0.72, 0.72) * scale_value
			)
			var cluster_id := index * 2 + cluster_index
			crown_clusters.set_instance_transform(cluster_id, Transform3D(cluster_basis, cluster_position))
			crown_clusters.set_instance_color(cluster_id, Color(0.28, 0.47, 0.26, 1.0) * rng.randf_range(0.82, 1.15))
		var bark_tint := rng.randf_range(0.84, 1.10)
		trunks.set_instance_color(index, Color(0.78, 0.63, 0.46, 1.0) * bark_tint)
		var leaf_tint := rng.randf_range(0.80, 1.16)
		crowns.set_instance_color(index, Color(0.28, 0.47, 0.26, 1.0) * leaf_tint)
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
	trunk_collision_faces.append_array(
		_build_frustum_collision_faces(
			landmark.position + Vector3(0.0, 7.5, 0.0),
			1.8,
			0.85,
			15.0,
			12
		)
	)
	var oak_crown_mesh := SphereMesh.new()
	oak_crown_mesh.radius = 10.0
	oak_crown_mesh.height = 15.0
	oak_crown_mesh.radial_segments = 16
	oak_crown_mesh.rings = 9
	var oak_crown := MeshInstance3D.new()
	oak_crown.mesh = oak_crown_mesh
	oak_crown.material_override = _material(Color("#3d6740"), 0.96)
	oak_crown.position.y = 16.0
	landmark.add_child(oak_crown)
	_add_label("ROBLE ANTIGUO", Vector3(FOREST_CENTER.x, 30.0, FOREST_CENTER.y - 12.0), 0.72, Color("#eff4d9"))

	var forest_collision_shape := ConcavePolygonShape3D.new()
	forest_collision_shape.set_faces(trunk_collision_faces)
	var forest_collision_node := CollisionShape3D.new()
	forest_collision_node.name = "TreeTrunksShape"
	forest_collision_node.shape = forest_collision_shape
	var forest_collision_body := StaticBody3D.new()
	forest_collision_body.name = "ForestTreeCollision"
	forest_collision_body.collision_layer = PhysicsLayers.WORLD
	forest_collision_body.collision_mask = PhysicsLayers.PLAYER
	forest_collision_body.add_child(forest_collision_node)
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
	beacon_light.light_energy = 1.1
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
	float swell = sin(VERTEX.x * 0.075 + TIME * 0.82) * 0.055;
	swell += cos(VERTEX.y * 0.092 - TIME * 0.61) * 0.035;
	VERTEX.z += swell;
}
void fragment() {
	float ripple = sin(UV.x * 92.0 + TIME * 0.9) * 0.025;
	ALBEDO = vec3(0.075, 0.34, 0.39) + vec3(ripple, ripple * 1.4, ripple * 1.7);
	ROUGHNESS = 0.24;
	METALLIC = 0.08;
	SPECULAR = 0.62;
}
"""
	var water_material := ShaderMaterial.new()
	water_material.shader = water_shader
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(270.0, 300.0)
	water_mesh.subdivide_width = 56
	water_mesh.subdivide_depth = 56
	var water := MeshInstance3D.new()
	water.name = "OceanSurface"
	water.mesh = water_mesh
	water.material_override = water_material
	water.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	water.position = Vector3(490.0, -0.025, 220.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

	var shore_rock_mesh := SphereMesh.new()
	shore_rock_mesh.radius = 0.9
	shore_rock_mesh.height = 0.85
	shore_rock_mesh.radial_segments = 10
	var shore_rock_material := _material(Color.WHITE, 0.96)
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
	beacon.light_energy = 1.25
	beacon.omni_range = 70.0
	beacon.shadow_enabled = false
	lighthouse.add_child(beacon)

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
	crystal_light.light_energy = 0.65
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
	shrub_mesh.radial_segments = 8
	shrub_mesh.rings = 5
	var shrub_material := _material(Color.WHITE, 0.98)
	shrub_material.vertex_color_use_as_albedo = true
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
	var foam_material := _material(Color.WHITE, 0.58)
	foam_material.vertex_color_use_as_albedo = true
	foam_material.emission_enabled = true
	foam_material.emission = Color("#d4e7e5") * 0.12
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
