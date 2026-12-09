extends CharacterBody3D
class_name PlayerAvatar

@export var player_color: Color = Color("#55c9d8")
@export var animation_state: StringName = &"Idle":
	set(value):
		animation_state = value
		if is_instance_valid(_animation_player) and _animation_player.current_animation != String(value):
			_animation_player.play(value)

const MOVE_SPEED: float = 6.2
const JUMP_SPEED: float = 8.2
const ACCELERATION: float = 24.0
const DECELERATION: float = 30.0
const GRAVITY: float = 20.0

var _move_input: Vector2 = Vector2.ZERO
var _jump_buffer_remaining: float = 0.0
var _coyote_remaining: float = 0.0
const JUMP_BUFFER_SECONDS: float = 0.22
const COYOTE_SECONDS: float = 0.10
var _visual_root: Node3D
var _animation_player: AnimationPlayer
var _synchronizer: MultiplayerSynchronizer

func _init() -> void:
	_create_synchronizer_before_tree_entry()

func _enter_tree() -> void:
	if is_instance_valid(_synchronizer):
		_synchronizer.set_multiplayer_authority(get_multiplayer_authority())

func _ready() -> void:
	_build_character()
	_build_animation_player()
	add_to_group("players")

func set_move_input(value: Vector2) -> void:
	_move_input = value.limit_length(1.0)

func request_jump() -> void:
	_jump_buffer_remaining = JUMP_BUFFER_SECONDS

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return

	var direction_input := _move_input
	var keyboard_input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var wasd_input := Vector2(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	)
	if wasd_input.length_squared() > keyboard_input.length_squared():
		keyboard_input = wasd_input.limit_length(1.0)
	if keyboard_input.length_squared() > direction_input.length_squared():
		direction_input = keyboard_input

	var direction := Vector3(direction_input.x, 0.0, direction_input.y)
	if direction.length_squared() > 1.0:
		direction = direction.normalized()

	var target_x := direction.x * MOVE_SPEED
	var target_z := direction.z * MOVE_SPEED
	var accel := ACCELERATION if direction.length_squared() > 0.01 else DECELERATION
	velocity.x = move_toward(velocity.x, target_x, accel * delta)
	velocity.z = move_toward(velocity.z, target_z, accel * delta)

	var grounded := is_on_floor()
	if grounded:
		_coyote_remaining = COYOTE_SECONDS
	else:
		_coyote_remaining = maxf(_coyote_remaining - delta, 0.0)
		velocity.y -= GRAVITY * delta

	if Input.is_action_just_pressed("ui_accept"):
		_jump_buffer_remaining = JUMP_BUFFER_SECONDS
	if _jump_buffer_remaining > 0.0 and (grounded or _coyote_remaining > 0.0):
		velocity.y = JUMP_SPEED
		_jump_buffer_remaining = 0.0
	else:
		_jump_buffer_remaining = maxf(_jump_buffer_remaining - delta, 0.0)

	if direction.length_squared() > 0.01:
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, atan2(-direction.x, -direction.z), 12.0 * delta)
	if not is_on_floor():
		_set_animation(&"Jump")
	elif direction.length_squared() > 0.01:
		_set_animation(&"Run")
	else:
		_set_animation(&"Idle")
	move_and_slide()

	if global_position.y < -8.0:
		var return_z := -20.0 if global_position.z < -17.0 else 2.0
		respawn(Vector3(0.0, 0.0, return_z))

func respawn(at_position: Vector3) -> void:
	if not is_multiplayer_authority():
		return
	global_position = at_position
	velocity = Vector3.ZERO

func _set_animation(animation_name: StringName) -> void:
	if animation_state == animation_name:
		return
	animation_state = animation_name

func _build_character() -> void:
	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.32
	capsule_shape.height = 1.92
	collision.shape = capsule_shape
	collision.position.y = 0.96
	add_child(collision)

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	var body_material := _make_material(player_color, 0.78)
	var skin_material := _make_material(Color("#efc3a2"), 0.88)
	var accent_material := _make_material(player_color.lightened(0.22), 0.76)
	var leg_material := _make_material(Color("#344a58"), 0.86)
	var shoe_material := _make_material(Color("#e6e8df"), 0.72)

	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.30
	torso_mesh.height = 1.12
	torso_mesh.material = body_material
	var torso := MeshInstance3D.new()
	torso.name = "Torso"
	torso.mesh = torso_mesh
	torso.position.y = 1.20
	_visual_root.add_child(torso)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.235
	head_mesh.height = 0.47
	head_mesh.material = skin_material
	var head := MeshInstance3D.new()
	head.name = "Head"
	head.mesh = head_mesh
	head.position = Vector3(0.0, 1.88, 0.0)
	_visual_root.add_child(head)

	_add_limb("ArmLeftPivot", "ArmLeft", Vector3(-0.34, 1.48, 0.0), 0.105, 0.78, accent_material, Vector3(0.0, -0.37, 0.0))
	_add_limb("ArmRightPivot", "ArmRight", Vector3(0.34, 1.48, 0.0), 0.105, 0.78, accent_material, Vector3(0.0, -0.37, 0.0))
	_add_limb("LegLeftPivot", "LegLeft", Vector3(-0.16, 0.78, 0.0), 0.13, 0.84, leg_material, Vector3(0.0, -0.40, 0.0))
	_add_limb("LegRightPivot", "LegRight", Vector3(0.16, 0.78, 0.0), 0.13, 0.84, leg_material, Vector3(0.0, -0.40, 0.0))
	_add_shoe("ShoeLeft", Vector3(-0.16, 0.08, -0.10), shoe_material)
	_add_shoe("ShoeRight", Vector3(0.16, 0.08, -0.10), shoe_material)

	var marker_mesh := SphereMesh.new()
	marker_mesh.radius = 0.055
	marker_mesh.height = 0.11
	marker_mesh.material = _make_material(Color("#ffe18a"), 0.5, 0.05)
	var marker := MeshInstance3D.new()
	marker.name = "PlayerMarker"
	marker.mesh = marker_mesh
	marker.position = Vector3(0.0, 2.18, 0.0)
	_visual_root.add_child(marker)

func _add_limb(pivot_name: String, mesh_name: String, pivot_position: Vector3, radius: float, height: float, material: Material, mesh_offset: Vector3) -> void:
	var pivot := Node3D.new()
	pivot.name = pivot_name
	pivot.position = pivot_position
	_visual_root.add_child(pivot)
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = mesh
	instance.position = mesh_offset
	pivot.add_child(instance)

func _add_shoe(node_name: String, shoe_position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.28, 0.16, 0.42)
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = shoe_position
	_visual_root.add_child(instance)

func _make_material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _build_animation_player() -> void:
	_animation_player = AnimationPlayer.new()
	_animation_player.name = "AnimationPlayer"
	_animation_player.root_node = NodePath("../VisualRoot")
	add_child(_animation_player)

	var library := AnimationLibrary.new()

	var idle := Animation.new()
	idle.length = 1.8
	idle.loop_mode = Animation.LOOP_LINEAR
	_add_animation_track(idle, ".:position", [
		[0.0, Vector3.ZERO],
		[0.9, Vector3(0.0, 0.018, 0.0)],
		[1.8, Vector3.ZERO]
	])
	_add_animation_track(idle, "ArmLeftPivot:rotation", [
		[0.0, Vector3.ZERO],
		[0.9, Vector3(0.0, 0.0, -0.035)],
		[1.8, Vector3.ZERO]
	])
	_add_animation_track(idle, "ArmRightPivot:rotation", [
		[0.0, Vector3.ZERO],
		[0.9, Vector3(0.0, 0.0, 0.035)],
		[1.8, Vector3.ZERO]
	])
	library.add_animation("Idle", idle)

	var run := Animation.new()
	run.length = 0.48
	run.loop_mode = Animation.LOOP_LINEAR
	_add_animation_track(run, ".:position", [
		[0.0, Vector3.ZERO],
		[0.12, Vector3(0.0, 0.055, 0.0)],
		[0.24, Vector3.ZERO],
		[0.36, Vector3(0.0, 0.055, 0.0)],
		[0.48, Vector3.ZERO]
	])
	_add_animation_track(run, "ArmLeftPivot:rotation", [
		[0.0, Vector3(0.0, 0.0, -0.48)],
		[0.24, Vector3(0.0, 0.0, 0.48)],
		[0.48, Vector3(0.0, 0.0, -0.48)]
	])
	_add_animation_track(run, "ArmRightPivot:rotation", [
		[0.0, Vector3(0.0, 0.0, 0.48)],
		[0.24, Vector3(0.0, 0.0, -0.48)],
		[0.48, Vector3(0.0, 0.0, 0.48)]
	])
	_add_animation_track(run, "LegLeftPivot:rotation", [
		[0.0, Vector3(0.0, 0.0, 0.58)],
		[0.24, Vector3(0.0, 0.0, -0.58)],
		[0.48, Vector3(0.0, 0.0, 0.58)]
	])
	_add_animation_track(run, "LegRightPivot:rotation", [
		[0.0, Vector3(0.0, 0.0, -0.58)],
		[0.24, Vector3(0.0, 0.0, 0.58)],
		[0.48, Vector3(0.0, 0.0, -0.58)]
	])
	library.add_animation("Run", run)

	var jump := Animation.new()
	jump.length = 0.62
	jump.loop_mode = Animation.LOOP_NONE
	_add_animation_track(jump, ".:position", [
		[0.0, Vector3.ZERO],
		[0.24, Vector3(0.0, 0.10, 0.0)],
		[0.62, Vector3.ZERO]
	])
	_add_animation_track(jump, "ArmLeftPivot:rotation", [
		[0.0, Vector3.ZERO],
		[0.24, Vector3(0.0, 0.0, -0.72)],
		[0.62, Vector3.ZERO]
	])
	_add_animation_track(jump, "ArmRightPivot:rotation", [
		[0.0, Vector3.ZERO],
		[0.24, Vector3(0.0, 0.0, 0.72)],
		[0.62, Vector3.ZERO]
	])
	library.add_animation("Jump", jump)

	_animation_player.add_animation_library("", library)
	_animation_player.play("Idle")

func _add_animation_track(animation: Animation, property_path: String, keys: Array) -> void:
	var track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track, NodePath(property_path))
	for key: Array in keys:
		animation.track_insert_key(track, float(key[0]), key[1])

func _create_synchronizer_before_tree_entry() -> void:
	_synchronizer = MultiplayerSynchronizer.new()
	_synchronizer.name = "Synchronizer"
	_synchronizer.root_path = NodePath("..")
	_synchronizer.replication_interval = 0.05
	var replication := SceneReplicationConfig.new()
	replication.add_property(NodePath(".:position"))
	replication.add_property(NodePath(".:rotation"))
	replication.add_property(NodePath(".:animation_state"))
	_synchronizer.replication_config = replication
	# The authority is set in _enter_tree, before this child enters the scene tree.
	add_child(_synchronizer)
