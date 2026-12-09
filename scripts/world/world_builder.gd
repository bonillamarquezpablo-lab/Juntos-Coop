extends Node3D
class_name WorldBuilder

signal checkpoint_activated(checkpoint_id: int, respawn_position: Vector3)
signal item_collected(body: Node3D, item_id: StringName, pickup_id: int)
signal hazard_contact(body: Node3D, damage: int)

const PAD_POSITIONS: Array[Vector3] = [Vector3(-3.1, 0.0, -11.2), Vector3(3.1, 0.0, -11.2)]
const HEART_POSITIONS: Array[Vector3] = [Vector3(4.0, 0.85, -4.5), Vector3(-4.0, 0.85, -28.0), Vector3(4.2, 0.85, -42.0)]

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

func _ready() -> void:
	_build_level()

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

func _physics_process(delta: float) -> void:
	# The swinging obstacle has a collider, so update it on the physics tick
	# instead of writing its transform every rendered frame.
	_obstacle_phase += delta * 1.55
	if is_instance_valid(moving_bar):
		moving_bar.rotation.y = sin(_obstacle_phase) * 0.88

func _build_level() -> void:
	var ground_material := _material(Color("#b2c5a5"), 0.98)
	ground_material.albedo_texture = _build_ground_texture()
	ground_material.uv1_scale = Vector3(22.0, 22.0, 1.0)
	var path_material := _material(Color("#b8a987"), 0.96)
	path_material.albedo_texture = _build_path_texture()
	path_material.uv1_scale = Vector3(13.0, 13.0, 1.0)
	var forest_floor_material := _material(Color("#718b5b"), 0.98)
	forest_floor_material.albedo_texture = ground_material.albedo_texture
	forest_floor_material.uv1_scale = Vector3(22.0, 10.0, 1.0)
	var stone_material := _material(Color("#64747b"), 0.84)
	var gold_material := _material(Color("#edbd55"), 0.48, 0.08)
	var gate_material := _material(Color("#79523b"), 0.82)
	var trim_material := _material(Color("#e9d8ad"), 0.68)
	var obstacle_material := _material(Color("#d87553"), 0.62)
	var heart_material := _material(Color("#ef6d91"), 0.34)

	_add_box(Vector3(0.0, -0.55, -22.0), Vector3(15.0, 1.0, 58.0), ground_material, true, "MainPath")
	# Grass shoulders extend the forest floor beyond the playable path without
	# adding extra collision bodies or narrowing the course.
	_add_box(Vector3(-8.95, -0.55, -22.0), Vector3(3.0, 1.0, 58.0), forest_floor_material, false, "ForestBankLeft")
	_add_box(Vector3(8.95, -0.55, -22.0), Vector3(3.0, 1.0, 58.0), forest_floor_material, false, "ForestBankRight")
	_add_box(Vector3(0.0, -0.18, 3.8), Vector3(17.0, 0.28, 8.0), path_material, true, "StartPlaza")
	_add_box(Vector3(0.0, -0.18, -50.5), Vector3(17.0, 0.28, 8.0), path_material, true, "FinishPlaza")

	for side: float in [-1.0, 1.0]:
		_add_box(Vector3(side * 7.3, 0.55, -22.0), Vector3(0.32, 1.1, 56.0), trim_material, true, "SideRail")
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
	damage_area.collision_mask = 1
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
	_build_environment()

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
	light.light_energy = 1.08
	light.shadow_enabled = true
	light.shadow_blur = 1.25
	light.shadow_bias = 0.045
	# Keep the mobile-friendly two-cascade shadow setup, concentrating the
	# useful range around the playable route and softening its far transition.
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_max_distance = 44.0
	light.directional_shadow_split_1 = 0.24
	light.directional_shadow_fade_start = 0.72
	add_child(light)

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
	environment.ambient_light_energy = 0.82
	environment.ambient_light_color = Color("#c5d0bc")
	environment.ambient_light_sky_contribution = 0.88
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 1.12
	# Depth fog gives the forest a clearer foreground and a softer distant layer.
	# Volumetric fog is intentionally avoided on the Android mobile renderer.
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = sky_material.sky_horizon_color
	environment.fog_density = 0.0045
	environment.fog_depth_begin = 25.0
	environment.fog_depth_end = 98.0
	environment.fog_sky_affect = 0.06
	world_environment.environment = environment
	add_child(world_environment)
	_build_forest_edges()
	_build_grass_banks()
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
	area.collision_mask = 1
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
	area.collision_mask = 1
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
	finish_area.collision_mask = 1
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
		root = StaticBody3D.new()
		var collision := CollisionShape3D.new()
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
			trunks.set_instance_transform(
				tree_index,
				Transform3D(trunk_basis, tree_position + Vector3(0.0, 1.575 * scale_value, 0.0))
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
	add_child(broadleaf_instance)

	var pine_instance := MultiMeshInstance3D.new()
	pine_instance.name = "ForestConiferTiers"
	pine_instance.multimesh = pine_tiers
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
		rocks.set_instance_transform(index, Transform3D(basis, Vector3(x_position, 0.12 * scale_value, z_position)))
		var rock_tint := 0.78 + float((row * 3) % 5) * 0.055
		rocks.set_instance_color(index, Color(0.68, 0.72, 0.70, 1.0) * rock_tint)

	var rock_instance := MultiMeshInstance3D.new()
	rock_instance.name = "PathsideRocks"
	rock_instance.multimesh = rocks
	add_child(rock_instance)

func _build_ground_texture() -> Texture2D:
	if is_instance_valid(_ground_texture):
		return _ground_texture
	_ground_texture = _build_surface_texture(Color("#e0dbc9"), 20261209, 0.22)
	return _ground_texture

func _build_path_texture() -> Texture2D:
	if is_instance_valid(_path_texture):
		return _path_texture
	_path_texture = _build_surface_texture(Color("#ead8bd"), 20261211, 0.19)
	return _path_texture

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
	return ImageTexture.create_from_image(image)
