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
var _jump_requested: bool = false
var _visual_root: Node3D
var _animation_player: AnimationPlayer
var _synchronizer: MultiplayerSynchronizer

func _ready() -> void:
	_build_character()
	_build_animation_player()
	_build_synchronizer()
	add_to_group("players")

func set_move_input(value: Vector2) -> void:
	_move_input = value.limit_length(1.0)

func request_jump() -> void:
	_jump_requested = true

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

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif _jump_requested or Input.is_action_just_pressed("ui_accept"):
		velocity.y = JUMP_SPEED
	_jump_requested = false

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
	capsule_shape.radius = 0.36
	capsule_shape.height = 1.62
	collision.shape = capsule_shape
	collision.position.y = 0.81
	add_child(collision)

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = player_color
	body_material.roughness = 0.78
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.36
	body_mesh.height = 1.62
	body_mesh.material = body_material
	var body_instance := MeshInstance3D.new()
	body_instance.name = "Body"
	body_instance.mesh = body_mesh
	body_instance.position.y = 0.81
	_visual_root.add_child(body_instance)

	var head_material := StandardMaterial3D.new()
	head_material.albedo_color = Color("#f0c5a5")
	head_material.roughness = 0.88
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.25
	head_mesh.height = 0.5
	head_mesh.material = head_material
	var head_instance := MeshInstance3D.new()
	head_instance.name = "Head"
	head_instance.mesh = head_mesh
	head_instance.position = Vector3(0.0, 1.78, 0.0)
	_visual_root.add_child(head_instance)

	var accent_material := StandardMaterial3D.new()
	accent_material.albedo_color = player_color.lightened(0.28)
	accent_material.roughness = 0.72
	for side: float in [-1.0, 1.0]:
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.105
		arm_mesh.height = 0.76
		arm_mesh.material = accent_material
		var arm := MeshInstance3D.new()
		arm.name = "ArmLeft" if side < 0.0 else "ArmRight"
		arm.mesh = arm_mesh
		arm.position = Vector3(side * 0.39, 0.96, 0.0)
		arm.rotation.z = side * -0.12
		_visual_root.add_child(arm)

	var marker_mesh := SphereMesh.new()
	marker_mesh.radius = 0.06
	marker_mesh.height = 0.12
	var marker_material := StandardMaterial3D.new()
	marker_material.albedo_color = Color("#ffe18a")
	marker_material.emission_enabled = true
	marker_material.emission = Color("#8c6b24")
	marker_mesh.material = marker_material
	var marker := MeshInstance3D.new()
	marker.name = "PlayerMarker"
	marker.mesh = marker_mesh
	marker.position = Vector3(0.0, 2.12, 0.0)
	_visual_root.add_child(marker)

func _build_animation_player() -> void:
	_animation_player = AnimationPlayer.new()
	_animation_player.name = "AnimationPlayer"
	_animation_player.root_node = NodePath("../VisualRoot")
	add_child(_animation_player)

	var library := AnimationLibrary.new()
	var idle := Animation.new()
	idle.length = 1.4
	idle.loop_mode = Animation.LOOP_LINEAR
	var idle_track := idle.add_track(Animation.TYPE_VALUE)
	idle.track_set_path(idle_track, NodePath(".:position"))
	idle.track_insert_key(idle_track, 0.0, Vector3.ZERO)
	idle.track_insert_key(idle_track, 0.7, Vector3(0.0, 0.025, 0.0))
	idle.track_insert_key(idle_track, 1.4, Vector3.ZERO)
	library.add_animation("Idle", idle)

	var run := Animation.new()
	run.length = 0.42
	run.loop_mode = Animation.LOOP_LINEAR
	var run_track := run.add_track(Animation.TYPE_VALUE)
	run.track_set_path(run_track, NodePath(".:position"))
	run.track_insert_key(run_track, 0.0, Vector3.ZERO)
	run.track_insert_key(run_track, 0.21, Vector3(0.0, 0.075, 0.0))
	run.track_insert_key(run_track, 0.42, Vector3.ZERO)
	library.add_animation("Run", run)

	var jump := Animation.new()
	jump.length = 0.55
	jump.loop_mode = Animation.LOOP_NONE
	var jump_track := jump.add_track(Animation.TYPE_VALUE)
	jump.track_set_path(jump_track, NodePath(".:position"))
	jump.track_insert_key(jump_track, 0.0, Vector3.ZERO)
	jump.track_insert_key(jump_track, 0.25, Vector3(0.0, 0.09, 0.0))
	jump.track_insert_key(jump_track, 0.55, Vector3.ZERO)
	library.add_animation("Jump", jump)
	_animation_player.add_animation_library("", library)
	_animation_player.play("Idle")

func _build_synchronizer() -> void:
	_synchronizer = MultiplayerSynchronizer.new()
	_synchronizer.name = "Synchronizer"
	_synchronizer.root_path = NodePath("..")
	_synchronizer.replication_interval = 0.05
	var replication := SceneReplicationConfig.new()
	replication.add_property(NodePath(".:position"))
	replication.add_property(NodePath(".:rotation"))
	replication.add_property(NodePath(".:animation_state"))
	_synchronizer.replication_config = replication
	add_child(_synchronizer)
	_synchronizer.set_multiplayer_authority(get_multiplayer_authority())
