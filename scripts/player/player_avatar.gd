extends CharacterBody3D
class_name PlayerAvatar

signal health_changed(current_health: int, maximum_health: int)

@export var player_color: Color = Color("#55c9d8")
@export_range(0.0, 10.0, 0.01) var locomotion_speed: float = 0.0
@export var animation_state: StringName = &"Idle"
@export_range(-PI, PI, 0.001) var facing_yaw: float = 0.0
@export_range(0.0, 1.0, 0.01) var hit_reaction_weight: float = 0.0
@export_range(-1.0, 1.0, 0.01) var hit_reaction_side: float = 1.0

const WALK_SPEED: float = 3.8
const RUN_SPEED: float = 6.7
const JUMP_SPEED: float = 7.9
const JUMP_RELEASE_SPEED_RATIO: float = 0.42
const JUMP_HOLD_GRAVITY_SCALE: float = 0.56
const MAX_JUMP_HOLD_SECONDS: float = 0.18
const GROUND_ACCELERATION: float = 18.0
const GROUND_DECELERATION: float = 22.0
const GROUND_TURN_ACCELERATION: float = 24.0
const AIR_ACCELERATION: float = 5.8
const GRAVITY: float = 22.5
const MAX_FALL_SPEED: float = 25.0
const MAX_HEALTH: int = 100
const HUMANOID_LOCOMOTION_SCRIPT = preload("res://scripts/player/humanoid_locomotion.gd")

const JUMP_BUFFER_SECONDS: float = 0.24
const COYOTE_SECONDS: float = 0.12
const REMOTE_INTERPOLATION_DELAY_SECONDS: float = 0.085
const REMOTE_MAX_EXTRAPOLATION_SECONDS: float = 0.04
const REMOTE_TELEPORT_DISTANCE: float = 2.5
const REMOTE_MAX_VISUAL_SPEED_FACTOR: float = 1.40
const REMOTE_SNAPSHOT_CAPACITY: int = 8

var health: int = MAX_HEALTH
var _damage_cooldown: float = 0.0
var _move_input: Vector2 = Vector2.ZERO
var _move_camera_yaw: float = 0.0
var _sprint_input: bool = false
var checkpoint_position: Vector3 = Vector3(0.0, 0.0, 2.0)
var _jump_buffer_remaining: float = 0.0
var _jump_held: bool = false
var _jump_was_held: bool = false
var _jump_hold_remaining: float = 0.0
var _coyote_remaining: float = 0.0
var _was_airborne: bool = false
var _landing_timer: float = 0.0
var _rendered_facing_yaw: float = 0.0
var _facing_initialized: bool = false
var _visual_root: Node3D
var _locomotion: HumanoidLocomotion
var _synchronizer: MultiplayerSynchronizer
var _visual_sample_position: Vector3 = Vector3.ZERO
var _visual_sample_initialized: bool = false
var _remote_snapshot_buffer: Array[Dictionary] = []
var _remote_last_snapshot_position: Vector3 = Vector3.ZERO
var _remote_last_snapshot_yaw: float = 0.0
var _remote_snapshot_capture_initialized: bool = false
var _remote_render_position: Vector3 = Vector3.ZERO
var _remote_render_initialized: bool = false
var _remote_support_resample_remaining: float = 0.0
var _remote_support_normal: Vector3 = Vector3.UP
var _visual_grounded: bool = true
var _visual_support_normal: Vector3 = Vector3.UP
var _visual_distance_rate: float = 0.0
var _wall_blocked_seconds: float = 0.0
var _wall_escape_cooldown: float = 0.0
var _stuck_recovery_seconds: float = 0.0
var _last_safe_position: Vector3 = Vector3.ZERO

func _init() -> void:
	_create_synchronizer_before_tree_entry()

func _enter_tree() -> void:
	if is_instance_valid(_synchronizer):
		_synchronizer.set_multiplayer_authority(get_multiplayer_authority())

func _ready() -> void:
	health = MAX_HEALTH
	# Players collide with world geometry, while gameplay sensors query the player layer.
	# Player avatars intentionally do not collide with each other in cooperative play.
	collision_layer = PhysicsLayers.PLAYER
	collision_mask = PhysicsLayers.WORLD
	# A smaller snap and explicit contact margin reduce stair-edge sticking
	# while keeping a stable capsule on walkable slopes.
	safe_margin = 0.030
	max_slides = 12
	floor_snap_length = 0.36
	floor_max_angle = deg_to_rad(45.0)
	floor_constant_speed = true
	floor_stop_on_slope = true
	floor_block_on_wall = true
	_last_safe_position = global_position
	_build_character()
	reset_physics_interpolation()
	if is_instance_valid(_visual_root):
		_visual_root.reset_physics_interpolation()
	_visual_sample_position = global_position
	_visual_sample_initialized = true
	add_to_group("players")

func _process(delta: float) -> void:
	if not is_instance_valid(_visual_root):
		return
	if _is_remote_network_replica():
		# Dedicated servers do not render avatars. Clients render remote avatars
		# from a short snapshot buffer instead of snapping to each 30 Hz update.
		if not NetworkSession.is_online_server():
			_update_remote_interpolation(delta)
		return
	# Local avatars follow the physics body. Remote avatars use the independent
	# presentation transform updated by the snapshot interpolator above.
	# Render the visual rig at the interpolated physics transform. The capsule
	# remains authoritative at 60 Hz while the model can be displayed at 90/120.
	var interpolated_transform := get_global_transform_interpolated()
	_visual_root.global_position = interpolated_transform.origin
	if not _facing_initialized:
		_rendered_facing_yaw = facing_yaw
		_facing_initialized = true
	else:
		_rendered_facing_yaw = lerp_angle(_rendered_facing_yaw, facing_yaw, 1.0 - exp(-delta * 13.0))
	_visual_root.rotation.y = _rendered_facing_yaw

	# Solve the procedural rig at render frequency rather than 60 Hz physics.
	# Movement is still simulated by CharacterBody3D at fixed physics ticks;
	# only the visible skeleton is evaluated at the display's 90/120 Hz cadence.
	if is_instance_valid(_locomotion):
		_locomotion.update_motion(
			delta,
			locomotion_speed,
			animation_state,
			_rendered_facing_yaw,
			_visual_support_normal,
			_visual_grounded,
			_visual_distance_rate * delta
		)

func set_move_input(value: Vector2, camera_yaw: float = 0.0) -> void:
	_move_input = value.limit_length(1.0)
	_move_camera_yaw = wrapf(camera_yaw, -PI, PI)

func set_sprint_input(enabled: bool) -> void:
	_sprint_input = enabled

func set_jump_hold(held: bool) -> void:
	_jump_held = held

func camera_relative_direction(input_value: Vector2, camera_yaw: float) -> Vector3:
	var stick := input_value.limit_length(1.0)
	var camera_basis := Basis(Vector3.UP, camera_yaw)
	var camera_right := camera_basis.x
	var camera_forward := -camera_basis.z
	return (camera_right * stick.x - camera_forward * stick.y).normalized() if stick.length_squared() > 0.0001 else Vector3.ZERO

func set_checkpoint(position: Vector3) -> void:
	checkpoint_position = position
	_last_safe_position = position

func request_jump() -> void:
	_jump_buffer_remaining = JUMP_BUFFER_SECONDS

func _physics_process(delta: float) -> void:
	_damage_cooldown = maxf(_damage_cooldown - delta, 0.0)
	# In solo mode the offline peer still simulates the local body. In a network
	# session only the owning peer applies movement and sends the replicated state.
	var active_peer: MultiplayerPeer = get_multiplayer().multiplayer_peer
	if NetworkSession.is_active() and active_peer != null and not is_multiplayer_authority():
		# Remote movement is rendered in _process from buffered network snapshots.
		return
	hit_reaction_weight = move_toward(hit_reaction_weight, 0.0, delta * 2.8)

	# Releasing a held jump early cuts the upward impulse for a short hop.
	# Holding it only modifies gravity for a bounded window, never indefinitely.
	if _jump_was_held and not _jump_held and velocity.y > 0.0:
		velocity.y = minf(velocity.y, JUMP_SPEED * JUMP_RELEASE_SPEED_RATIO)
		_jump_hold_remaining = 0.0
	_jump_was_held = _jump_held

	var direction_input := _move_input
	var controller_input := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.18)
	var keyboard_arrows := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down", 0.18)
	if keyboard_arrows.length_squared() > controller_input.length_squared():
		controller_input = keyboard_arrows
	if controller_input.length_squared() > direction_input.length_squared():
		direction_input = controller_input

	var input_strength := clampf(direction_input.length(), 0.0, 1.0)
	var move_direction := Vector3.ZERO
	if input_strength > 0.035:
		var input_direction := direction_input / input_strength
		# The stick is camera-relative. The camera heading is kept independent
		# from the avatar's facing direction, avoiding the turning feedback loop
		# that made a sustained right/left input curve around the character.
		move_direction = camera_relative_direction(input_direction, _move_camera_yaw)

	# The joystick controls direction and analog intensity only. Running is an
	# explicit mode: a fully tilted stick must not already reach RUN_SPEED, or
	# the CORRER button appears to do nothing at the exact moment it is pressed.
	var target_speed := (RUN_SPEED if _sprint_input else WALK_SPEED) * input_strength
	var grounded_before_move := is_on_floor()
	var support_normal := get_floor_normal() if grounded_before_move else Vector3.UP
	if grounded_before_move and move_direction.length_squared() > 0.001:
		move_direction = move_direction.slide(support_normal).normalized()

	var desired_horizontal := move_direction * target_speed
	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var acceleration := AIR_ACCELERATION
	if grounded_before_move:
		if input_strength <= 0.035:
			acceleration = GROUND_DECELERATION
		elif horizontal_velocity.length_squared() > 0.16 and desired_horizontal.length_squared() > 0.16 and horizontal_velocity.dot(desired_horizontal) < 0.0:
			acceleration = GROUND_TURN_ACCELERATION
		else:
			acceleration = GROUND_ACCELERATION * (1.25 if _sprint_input else 1.0)
	horizontal_velocity = horizontal_velocity.move_toward(desired_horizontal, acceleration * delta)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z

	if grounded_before_move:
		_coyote_remaining = COYOTE_SECONDS
		if velocity.y < 0.0:
			velocity.y = -1.0
	else:
		_coyote_remaining = maxf(_coyote_remaining - delta, 0.0)
		var gravity_scale := 1.0
		if velocity.y > 0.0 and _jump_held and _jump_hold_remaining > 0.0:
			gravity_scale = JUMP_HOLD_GRAVITY_SCALE
			_jump_hold_remaining = maxf(_jump_hold_remaining - delta, 0.0)
		velocity.y = maxf(velocity.y - GRAVITY * gravity_scale * delta, -MAX_FALL_SPEED)

	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept"):
		_jump_buffer_remaining = JUMP_BUFFER_SECONDS
	if _jump_buffer_remaining > 0.0 and (grounded_before_move or _coyote_remaining > 0.0):
		velocity.y = JUMP_SPEED
		_jump_hold_remaining = MAX_JUMP_HOLD_SECONDS if _jump_held else 0.0
		_jump_was_held = _jump_held
		_jump_buffer_remaining = 0.0
		_coyote_remaining = 0.0
		if is_instance_valid(_locomotion):
			_locomotion.notify_takeoff()
	else:
		_jump_buffer_remaining = maxf(_jump_buffer_remaining - delta, 0.0)

	if move_direction.length_squared() > 0.01:
		var target_yaw := atan2(-move_direction.x, -move_direction.z)
		var turn_response := 14.0 if grounded_before_move else 8.0
		facing_yaw = lerp_angle(facing_yaw, target_yaw, 1.0 - exp(-turn_response * delta))

	var impact_velocity := velocity.y
	var previous_position := global_position
	_wall_escape_cooldown = maxf(_wall_escape_cooldown - delta, 0.0)
	move_and_slide()
	# Remove only the velocity component that points into the contacted wall.
	# Tangential motion is preserved, so the player slides along fences, trunks
	# and rocks instead of storing a full-speed push that feels sticky on release.
	if is_on_wall():
		var horizontal_wall_normal := get_wall_normal()
		horizontal_wall_normal.y = 0.0
		if horizontal_wall_normal.length_squared() > 0.01:
			horizontal_wall_normal = horizontal_wall_normal.normalized()
			var resolved_horizontal := Vector3(velocity.x, 0.0, velocity.z)
			var inward_speed := resolved_horizontal.dot(horizontal_wall_normal)
			if inward_speed < 0.0:
				resolved_horizontal -= horizontal_wall_normal * inward_speed
				velocity.x = resolved_horizontal.x
				velocity.z = resolved_horizontal.z
	# The local visual rig is independent from the network body, but it must
	# follow the resolved physics transform before foot planting/IK is updated.
	_visual_root.global_position = global_position

	locomotion_speed = Vector2(velocity.x, velocity.z).length()
	var travelled_distance := Vector2(
		global_position.x - previous_position.x,
		global_position.z - previous_position.z
	).length()
	var grounded := is_on_floor()
	var is_blocked_by_wall := (
		move_direction.length_squared() > 0.12
		and input_strength > 0.25
		and is_on_wall()
		and travelled_distance < 0.015
	)
	if grounded and not is_on_wall() and travelled_distance > 0.002:
		_last_safe_position = global_position
	if is_blocked_by_wall:
		_wall_blocked_seconds += delta
		_stuck_recovery_seconds += delta
	else:
		_wall_blocked_seconds = maxf(_wall_blocked_seconds - delta * 2.0, 0.0)
		_stuck_recovery_seconds = maxf(_stuck_recovery_seconds - delta * 2.0, 0.0)
	if _wall_blocked_seconds >= 0.85 and _wall_escape_cooldown <= 0.0:
		# A sustained wall contact while the player is steering means the
		# capsule may be wedged against an awkward edge or tree hull. Apply a
		# brief normal impulse and a small hop so the player can regain control.
		var escape_normal := get_wall_normal()
		escape_normal.y = 0.0
		if escape_normal.length_squared() > 0.01:
			escape_normal = escape_normal.normalized()
			velocity.x = escape_normal.x * 3.2
			velocity.z = escape_normal.z * 3.2
			velocity.y = maxf(velocity.y, 2.2)
			global_position += escape_normal * 0.08
			_wall_escape_cooldown = 1.25
		_wall_blocked_seconds = 0.0
	# A final safety net for awkward concave contacts: if the character keeps
	# pressing into geometry despite the normal escape impulse, return them to
	# the last grounded, unobstructed position rather than leaving them trapped.
	if _stuck_recovery_seconds >= 2.2:
		var recovery_position := _last_safe_position
		if recovery_position.distance_to(global_position) > 12.0:
			recovery_position = checkpoint_position
		global_position = recovery_position + Vector3.UP * 0.08
		velocity = Vector3.ZERO
		move_and_slide()
		_visual_root.global_position = global_position
		_stuck_recovery_seconds = 0.0
		_wall_blocked_seconds = 0.0
		_wall_escape_cooldown = 0.0
		grounded = is_on_floor()
	if not grounded:
		_set_animation(&"Jump" if velocity.y > 0.0 else &"Fall")
	else:
		if _was_airborne:
			_landing_timer = clampf(absf(impact_velocity) / 45.0, 0.09, 0.24)
			if is_instance_valid(_locomotion):
				_locomotion.notify_landing(absf(impact_velocity))
		if _landing_timer > 0.0:
			_landing_timer = maxf(0.0, _landing_timer - delta)
			_set_animation(&"Land")
		elif locomotion_speed > 4.35 or (_sprint_input and locomotion_speed > 1.65):
			_set_animation(&"Run")
		elif locomotion_speed > 0.30:
			_set_animation(&"Walk")
		else:
			_set_animation(&"Idle")
	_was_airborne = not grounded

	# Publish solved ground data to the render-rate animation driver.
	_visual_grounded = grounded
	_visual_support_normal = get_floor_normal() if grounded else Vector3.UP
	_visual_distance_rate = travelled_distance / maxf(delta, 0.001)

	if global_position.y < -8.0:
		respawn(checkpoint_position)

func take_damage(amount: int = 25) -> bool:
	if amount <= 0 or _damage_cooldown > 0.0 or health <= 0:
		return false
	health = maxi(health - amount, 0)
	_damage_cooldown = 1.0
	hit_reaction_weight = maxf(hit_reaction_weight, clampf(float(amount) / 35.0, 0.45, 1.0))
	var local_impact_direction := Basis(Vector3.UP, -facing_yaw) * Vector3(velocity.x, 0.0, velocity.z)
	hit_reaction_side = -1.0 if local_impact_direction.x > 0.05 else 1.0
	if is_instance_valid(_locomotion):
		_locomotion.notify_hit(hit_reaction_weight, hit_reaction_side)
	health_changed.emit(health, MAX_HEALTH)
	if health <= 0:
		health = MAX_HEALTH
		health_changed.emit(health, MAX_HEALTH)
		call_deferred("respawn", checkpoint_position)
	return true

func heal(amount: int = 40) -> bool:
	if amount <= 0 or health >= MAX_HEALTH:
		return false
	health = mini(health + amount, MAX_HEALTH)
	health_changed.emit(health, MAX_HEALTH)
	return true

func respawn(at_position: Vector3) -> void:
	var active_peer: MultiplayerPeer = get_multiplayer().multiplayer_peer
	if NetworkSession.is_active() and active_peer != null and not is_multiplayer_authority():
		return
	global_position = at_position
	reset_physics_interpolation()
	if is_instance_valid(_visual_root):
		_visual_root.global_position = at_position
		_visual_root.reset_physics_interpolation()
	health = MAX_HEALTH
	_damage_cooldown = 0.0
	hit_reaction_weight = 0.0
	hit_reaction_side = 1.0
	health_changed.emit(health, MAX_HEALTH)
	velocity = Vector3.ZERO
	_sprint_input = false
	locomotion_speed = 0.0
	_visual_distance_rate = 0.0
	_visual_grounded = true
	_visual_support_normal = Vector3.UP
	_was_airborne = false
	_landing_timer = 0.0
	_jump_buffer_remaining = 0.0
	_jump_hold_remaining = 0.0
	_jump_held = false
	_jump_was_held = false
	_coyote_remaining = 0.0
	_wall_blocked_seconds = 0.0
	_wall_escape_cooldown = 0.0
	_stuck_recovery_seconds = 0.0
	_last_safe_position = global_position
	_visual_sample_position = global_position
	_visual_sample_initialized = true
	_leftover_reset()

func _leftover_reset() -> void:
	_set_animation(&"Idle")
	_move_input = Vector2.ZERO

func _set_animation(animation_name: StringName) -> void:
	if animation_state != animation_name:
		animation_state = animation_name

func _is_remote_network_replica() -> bool:
	var active_peer: MultiplayerPeer = get_multiplayer().multiplayer_peer
	return NetworkSession.is_active() and active_peer != null and not is_multiplayer_authority()

func _capture_remote_snapshot() -> void:
	var current_position := global_position
	var current_yaw := facing_yaw
	var now_usec := Time.get_ticks_usec()
	if not _remote_snapshot_capture_initialized:
		_remote_snapshot_capture_initialized = true
		_remote_last_snapshot_position = current_position
		_remote_last_snapshot_yaw = current_yaw
		_remote_snapshot_buffer.clear()
		_remote_snapshot_buffer.append({
			"timestamp_usec": now_usec,
			"position": current_position,
			"yaw": current_yaw
		})
		_remote_render_position = current_position
		_remote_render_initialized = true
		return

	var travelled := _remote_last_snapshot_position.distance_to(current_position)
	var yaw_change := absf(wrapf(current_yaw - _remote_last_snapshot_yaw + PI, 0.0, TAU) - PI)
	if travelled < 0.001 and yaw_change < 0.001:
		return

	if travelled > REMOTE_TELEPORT_DISTANCE:
		# Respawns and checkpoint teleports are corrections, not movement to blend.
		_remote_snapshot_buffer.clear()
		_remote_render_position = current_position
		_remote_render_initialized = true
		_visual_root.global_position = current_position

	_remote_snapshot_buffer.append({
		"timestamp_usec": now_usec,
		"position": current_position,
		"yaw": current_yaw
	})
	while _remote_snapshot_buffer.size() > REMOTE_SNAPSHOT_CAPACITY:
		_remote_snapshot_buffer.pop_front()
	_remote_last_snapshot_position = current_position
	_remote_last_snapshot_yaw = current_yaw

func _sample_remote_snapshot_at(render_time_usec: int, snapshots: Array[Dictionary] = []) -> Dictionary:
	var sample_buffer: Array[Dictionary] = _remote_snapshot_buffer if snapshots.is_empty() else snapshots
	if sample_buffer.is_empty():
		return {}
	if sample_buffer.size() == 1:
		return sample_buffer[0]

	var first: Dictionary = sample_buffer[0]
	if render_time_usec <= int(first["timestamp_usec"]):
		return first

	for sample_index in range(sample_buffer.size() - 1):
		var older: Dictionary = sample_buffer[sample_index]
		var newer: Dictionary = sample_buffer[sample_index + 1]
		var older_time := int(older["timestamp_usec"])
		var newer_time := int(newer["timestamp_usec"])
		if render_time_usec <= newer_time:
			var span_usec := maxi(newer_time - older_time, 1)
			var blend := clampf(float(render_time_usec - older_time) / float(span_usec), 0.0, 1.0)
			var older_position: Vector3 = older["position"]
			var newer_position: Vector3 = newer["position"]
			return {
				"position": older_position.lerp(newer_position, blend),
				"yaw": lerp_angle(float(older["yaw"]), float(newer["yaw"]), blend)
			}

	var latest: Dictionary = sample_buffer[sample_buffer.size() - 1]
	var previous: Dictionary = sample_buffer[sample_buffer.size() - 2]
	var age_seconds := maxf(float(render_time_usec - int(latest["timestamp_usec"])) / 1000000.0, 0.0)
	var latest_position: Vector3 = latest["position"]
	if age_seconds <= REMOTE_MAX_EXTRAPOLATION_SECONDS:
		var sample_span := maxf(float(int(latest["timestamp_usec"]) - int(previous["timestamp_usec"])) / 1000000.0, 0.001)
		var previous_position: Vector3 = previous["position"]
		var estimated_velocity := ((latest_position - previous_position) / sample_span).limit_length(RUN_SPEED * 1.35)
		return {
			"position": latest_position + estimated_velocity * age_seconds,
			"yaw": float(latest["yaw"])
		}
	return latest

func _limit_remote_visual_step(current_position: Vector3, target_position: Vector3, delta: float) -> Vector3:
	var safe_delta := maxf(delta, 0.0)
	var horizontal := Vector2(
		target_position.x - current_position.x,
		target_position.z - current_position.z
	)
	var maximum_horizontal_step := RUN_SPEED * REMOTE_MAX_VISUAL_SPEED_FACTOR * safe_delta
	if horizontal.length() > maximum_horizontal_step and maximum_horizontal_step > 0.0:
		horizontal = horizontal.normalized() * maximum_horizontal_step

	# Falling can be much faster than running. Limit it independently so a
	# smooth horizontal correction never makes an airborne avatar appear to float.
	var maximum_vertical_step := MAX_FALL_SPEED * 1.15 * safe_delta
	var vertical := clampf(
		target_position.y - current_position.y,
		-maximum_vertical_step,
		maximum_vertical_step
	)
	return Vector3(
		current_position.x + horizontal.x,
		current_position.y + vertical,
		current_position.z + horizontal.y
	)

func _update_remote_interpolation(delta: float) -> void:
	_capture_remote_snapshot()
	if _remote_snapshot_buffer.is_empty():
		return
	var render_time_usec := Time.get_ticks_usec() - int(REMOTE_INTERPOLATION_DELAY_SECONDS * 1000000.0)
	var sample := _sample_remote_snapshot_at(render_time_usec)
	if sample.is_empty():
		return
	var target_position: Vector3 = sample["position"]
	if not _remote_render_initialized:
		_remote_render_position = target_position
		_remote_render_initialized = true

	# A delayed or burst-arriving packet must never pull the visible avatar
	# across a large distance in a single rendered frame. Horizontal travel is
	# bounded by run speed while falls retain their much higher natural speed.
	var next_position := _limit_remote_visual_step(_remote_render_position, target_position, delta)
	var travelled := Vector2(
		next_position.x - _remote_render_position.x,
		next_position.z - _remote_render_position.z
	).length()
	_remote_render_position = next_position
	_visual_root.global_position = next_position
	_rendered_facing_yaw = float(sample["yaw"])
	_facing_initialized = true
	_visual_root.rotation.y = _rendered_facing_yaw
	_update_remote_visuals(delta, travelled)

func _update_remote_visuals(delta: float, travelled_distance: float = -1.0) -> void:
	# The authoritative body receives network snapshots; only the visible rig is
	# interpolated locally. Its gait follows rendered displacement, not packet arrival.
	if not is_instance_valid(_locomotion):
		return
	if travelled_distance < 0.0:
		travelled_distance = 0.0
	var remote_grounded := animation_state != &"Jump" and animation_state != &"Fall"
	_remote_support_resample_remaining -= delta
	if _remote_support_resample_remaining <= 0.0 and is_inside_tree() and is_instance_valid(_visual_root):
		# The remote rig is animated at render frequency, but surface normals only
		# need a 30 Hz refresh. This avoids one physics ray per rendered frame.
		_remote_support_resample_remaining = 1.0 / 30.0
		var query := PhysicsRayQueryParameters3D.create(
			_visual_root.global_position + Vector3.UP * 0.35,
			_visual_root.global_position - Vector3.UP * 0.65
		)
		query.collision_mask = PhysicsLayers.WORLD
		query.collide_with_areas = false
		query.exclude = [get_rid()]
		var support_hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		if not support_hit.is_empty():
			var remote_support_value: Vector3 = support_hit["normal"]
			_remote_support_normal = remote_support_value.normalized()
	if hit_reaction_weight > 0.01:
		_locomotion.notify_hit(hit_reaction_weight, hit_reaction_side)
	_locomotion.update_motion(
		delta,
		locomotion_speed,
		animation_state,
		_rendered_facing_yaw,
		_remote_support_normal,
		remote_grounded,
		travelled_distance
	)

func set_session_authority(peer_id: int) -> void:
	set_multiplayer_authority(peer_id, true)
	if is_instance_valid(_synchronizer):
		_synchronizer.set_multiplayer_authority(peer_id)
	_remote_snapshot_buffer.clear()
	_remote_snapshot_capture_initialized = false
	_remote_render_initialized = false

func _build_character() -> void:
	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.32
	capsule_shape.height = 2.55
	collision.shape = capsule_shape
	collision.position.y = 1.275
	add_child(collision)

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)
	# Keep the visual rig in the avatar's node tree, but prevent CharacterBody3D
	# network transform updates from moving it before the interpolation runs.
	_visual_root.top_level = true
	_visual_root.global_transform = global_transform

	var torso_material := _make_material(player_color, 0.78)
	var accent_material := _make_material(player_color.lightened(0.22), 0.76)
	var skin_material := _make_material(Color("#efc3a2"), 0.88)
	var leg_material := _make_material(Color("#344a58"), 0.86)
	var shoe_material := _make_material(Color("#e6e8df"), 0.72)
	var detail_material := _make_material(Color("#ffe18a"), 0.5, 0.05)
	var hair_material := _make_material(Color("#49362d"), 0.94)
	var eye_white_material := _make_material(Color("#f4eee0"), 0.42)
	var eye_dark_material := _make_material(Color("#392821"), 0.48)
	var mouth_material := _make_material(Color("#92574d"), 0.78)

	var pelvis := Node3D.new()
	pelvis.name = "Pelvis"
	pelvis.position = Vector3(0.0, 1.10, 0.0)
	_visual_root.add_child(pelvis)
	var pelvis_mesh := CapsuleMesh.new()
	pelvis_mesh.radius = 0.20
	pelvis_mesh.height = 0.48
	pelvis_mesh.material = leg_material
	var pelvis_instance := MeshInstance3D.new()
	pelvis_instance.name = "PelvisMesh"
	pelvis_instance.mesh = pelvis_mesh
	pelvis.add_child(pelvis_instance)

	var spine_lower := Node3D.new()
	spine_lower.name = "SpineLowerPivot"
	spine_lower.position = Vector3(0.0, 0.12, 0.0)
	pelvis.add_child(spine_lower)

	var torso := Node3D.new()
	torso.name = "TorsoPivot"
	torso.position = Vector3(0.0, 0.08, 0.0)
	spine_lower.add_child(torso)
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.30
	torso_mesh.height = 1.0
	torso_mesh.material = torso_material
	var torso_instance := MeshInstance3D.new()
	torso_instance.name = "TorsoMesh"
	torso_instance.mesh = torso_mesh
	torso_instance.position.y = 0.32
	torso.add_child(torso_instance)

	var spine_mid := Node3D.new()
	spine_mid.name = "SpineMidPivot"
	spine_mid.position = Vector3(0.0, 0.23, 0.0)
	torso.add_child(spine_mid)

	var spine_upper := Node3D.new()
	spine_upper.name = "SpineUpperPivot"
	spine_upper.position = Vector3(0.0, 0.23, 0.0)
	spine_mid.add_child(spine_upper)

	var neck_pivot := Node3D.new()
	neck_pivot.name = "NeckPivot"
	neck_pivot.position = Vector3(0.0, 0.26, 0.0)
	spine_upper.add_child(neck_pivot)
	var neck_mesh := CapsuleMesh.new()
	neck_mesh.radius = 0.09
	neck_mesh.height = 0.22
	neck_mesh.material = skin_material
	var neck := MeshInstance3D.new()
	neck.name = "Neck"
	neck.mesh = neck_mesh
	neck.position.y = 0.04
	neck_pivot.add_child(neck)

	var head := Node3D.new()
	head.name = "HeadPivot"
	head.position.y = 0.10
	neck_pivot.add_child(head)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.235
	head_mesh.height = 0.47
	head_mesh.radial_segments = 24
	head_mesh.rings = 16
	head_mesh.material = skin_material
	var head_instance := MeshInstance3D.new()
	head_instance.name = "HeadMesh"
	head_instance.mesh = head_mesh
	head_instance.position.y = 0.18
	head.add_child(head_instance)

	# Small face and hair features give the procedural avatar a readable,
	# friendly identity from the front and from the moving third-person camera.
	var hair_cap_mesh := SphereMesh.new()
	hair_cap_mesh.radius = 0.238
	hair_cap_mesh.height = 0.47
	hair_cap_mesh.radial_segments = 18
	hair_cap_mesh.rings = 10
	hair_cap_mesh.material = hair_material
	var hair_cap := MeshInstance3D.new()
	hair_cap.name = "HairCap"
	hair_cap.mesh = hair_cap_mesh
	hair_cap.position = Vector3(0.0, 0.355, 0.005)
	hair_cap.scale = Vector3(1.04, 0.43, 1.04)
	head.add_child(hair_cap)

	var hair_back_mesh := SphereMesh.new()
	hair_back_mesh.radius = 0.17
	hair_back_mesh.height = 0.27
	hair_back_mesh.radial_segments = 14
	hair_back_mesh.rings = 8
	hair_back_mesh.material = hair_material
	var hair_back := MeshInstance3D.new()
	hair_back.name = "HairBack"
	hair_back.mesh = hair_back_mesh
	hair_back.position = Vector3(0.0, 0.105, 0.075)
	hair_back.scale = Vector3(1.0, 0.90, 0.72)
	head.add_child(hair_back)

	var ear_mesh := SphereMesh.new()
	ear_mesh.radius = 0.052
	ear_mesh.height = 0.10
	ear_mesh.radial_segments = 10
	ear_mesh.rings = 7
	ear_mesh.material = skin_material
	for ear_side: int in range(2):
		var side := -1.0 if ear_side == 0 else 1.0
		var ear := MeshInstance3D.new()
		ear.name = "LeftEar" if ear_side == 0 else "RightEar"
		ear.mesh = ear_mesh
		ear.position = Vector3(side * 0.225, 0.155, 0.0)
		ear.scale = Vector3(0.68, 0.90, 0.72)
		head.add_child(ear)

	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.031
	eye_mesh.height = 0.054
	eye_mesh.radial_segments = 12
	eye_mesh.rings = 8
	eye_mesh.material = eye_white_material
	var pupil_mesh := SphereMesh.new()
	pupil_mesh.radius = 0.013
	pupil_mesh.height = 0.027
	pupil_mesh.radial_segments = 10
	pupil_mesh.rings = 7
	pupil_mesh.material = eye_dark_material
	var brow_mesh := CapsuleMesh.new()
	brow_mesh.radius = 0.012
	brow_mesh.height = 0.072
	brow_mesh.material = hair_material
	for eye_side: int in range(2):
		var side := -1.0 if eye_side == 0 else 1.0
		var eye := MeshInstance3D.new()
		eye.name = "LeftEye" if eye_side == 0 else "RightEye"
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.077, 0.205, -0.212)
		head.add_child(eye)
		var pupil := MeshInstance3D.new()
		pupil.name = "LeftPupil" if eye_side == 0 else "RightPupil"
		pupil.mesh = pupil_mesh
		pupil.position = Vector3(side * 0.077, 0.205, -0.239)
		head.add_child(pupil)
		var brow := MeshInstance3D.new()
		brow.name = "LeftEyebrow" if eye_side == 0 else "RightEyebrow"
		brow.mesh = brow_mesh
		brow.rotation.z = PI * 0.5
		brow.position = Vector3(side * 0.077, 0.255, -0.211)
		head.add_child(brow)

	var nose_mesh := SphereMesh.new()
	nose_mesh.radius = 0.025
	nose_mesh.height = 0.045
	nose_mesh.radial_segments = 10
	nose_mesh.rings = 7
	nose_mesh.material = skin_material
	var nose := MeshInstance3D.new()
	nose.name = "Nose"
	nose.mesh = nose_mesh
	nose.position = Vector3(0.0, 0.16, -0.235)
	head.add_child(nose)

	var mouth_mesh := BoxMesh.new()
	mouth_mesh.size = Vector3(0.060, 0.009, 0.008)
	mouth_mesh.material = mouth_material
	var mouth := MeshInstance3D.new()
	mouth.name = "Mouth"
	mouth.mesh = mouth_mesh
	mouth.position = Vector3(0.0, 0.118, -0.219)
	head.add_child(mouth)

	var left_clavicle := _add_clavicle(spine_upper, "LeftClavicle", -1.0, accent_material)
	var right_clavicle := _add_clavicle(spine_upper, "RightClavicle", 1.0, accent_material)
	var left_shoulder := _add_limb_segment(left_clavicle, "LeftShoulder", "LeftUpperArm", Vector3(-0.18, 0.0, -0.015), 0.105, 0.44, accent_material)
	var right_shoulder := _add_limb_segment(right_clavicle, "RightShoulder", "RightUpperArm", Vector3(0.18, 0.0, -0.015), 0.105, 0.44, accent_material)
	var left_elbow := _add_limb_segment(left_shoulder, "LeftElbow", "LeftForearm", Vector3(0.0, -0.42, 0.0), 0.085, 0.38, skin_material)
	var right_elbow := _add_limb_segment(right_shoulder, "RightElbow", "RightForearm", Vector3(0.0, -0.42, 0.0), 0.085, 0.38, skin_material)
	# Mirror the hand anatomy so both thumbs angle toward the body's centre.
	var left_hand_rig := _add_hand(left_elbow, "LeftHand", skin_material, -1.0)
	var right_hand_rig := _add_hand(right_elbow, "RightHand", skin_material, 1.0)
	var left_wrist: Node3D = left_hand_rig["wrist"]
	var right_wrist: Node3D = right_hand_rig["wrist"]
	var left_fingers: Array[Dictionary] = []
	var right_fingers: Array[Dictionary] = []
	for finger: Dictionary in left_hand_rig["fingers"]:
		left_fingers.append(finger)
	for finger: Dictionary in right_hand_rig["fingers"]:
		right_fingers.append(finger)

	var left_hip := _add_limb_segment(pelvis, "LeftHip", "LeftThigh", Vector3(-0.16, -0.12, 0.0), 0.13, 0.48, leg_material)
	var right_hip := _add_limb_segment(pelvis, "RightHip", "RightThigh", Vector3(0.16, -0.12, 0.0), 0.13, 0.48, leg_material)
	var left_knee := _add_limb_segment(left_hip, "LeftKnee", "LeftCalf", Vector3(0.0, -0.46, 0.0), 0.105, 0.43, leg_material)
	var right_knee := _add_limb_segment(right_hip, "RightKnee", "RightCalf", Vector3(0.0, -0.46, 0.0), 0.105, 0.43, leg_material)
	var left_ankle := _add_foot(left_knee, "LeftAnkle", "LeftFoot", shoe_material)
	var right_ankle := _add_foot(right_knee, "RightAnkle", "RightFoot", shoe_material)
	var left_toe := _add_toe(left_ankle, "LeftToe", shoe_material)
	var right_toe := _add_toe(right_ankle, "RightToe", shoe_material)

	var marker_mesh := SphereMesh.new()
	marker_mesh.radius = 0.055
	marker_mesh.height = 0.11
	marker_mesh.material = detail_material
	var marker := MeshInstance3D.new()
	marker.name = "PlayerMarker"
	marker.mesh = marker_mesh
	marker.position = Vector3(0.0, 2.30, 0.0)
	_visual_root.add_child(marker)

	var bone_bindings: Array[Dictionary] = [
		_bone_binding("Hips", "", pelvis),
		_bone_binding("SpineLower", "Hips", spine_lower),
		_bone_binding("Spine", "SpineLower", torso),
		_bone_binding("SpineMid", "Spine", spine_mid),
		_bone_binding("SpineUpper", "SpineMid", spine_upper),
		_bone_binding("Neck", "SpineUpper", neck_pivot),
		_bone_binding("Head", "Neck", head),
		_bone_binding("LeftClavicle", "SpineUpper", left_clavicle),
		_bone_binding("LeftUpperArm", "LeftClavicle", left_shoulder),
		_bone_binding("LeftForearm", "LeftUpperArm", left_elbow),
		_bone_binding("LeftHand", "LeftForearm", left_wrist)
	]
	for finger: Dictionary in left_fingers:
		var finger_name := String(finger["name"])
		bone_bindings.append(_bone_binding("Left%sProximal" % finger_name, "LeftHand", finger["proximal"]))
		var middle_joint := finger.get("middle") as Node3D
		if is_instance_valid(middle_joint):
			bone_bindings.append(_bone_binding("Left%sMiddle" % finger_name, "Left%sProximal" % finger_name, middle_joint))
			bone_bindings.append(_bone_binding("Left%sDistal" % finger_name, "Left%sMiddle" % finger_name, finger["distal"]))
		else:
			bone_bindings.append(_bone_binding("Left%sDistal" % finger_name, "Left%sProximal" % finger_name, finger["distal"]))
	bone_bindings.append_array([
		_bone_binding("RightClavicle", "SpineUpper", right_clavicle),
		_bone_binding("RightUpperArm", "RightClavicle", right_shoulder),
		_bone_binding("RightForearm", "RightUpperArm", right_elbow),
		_bone_binding("RightHand", "RightForearm", right_wrist)
	])
	for finger: Dictionary in right_fingers:
		var finger_name := String(finger["name"])
		bone_bindings.append(_bone_binding("Right%sProximal" % finger_name, "RightHand", finger["proximal"]))
		var middle_joint := finger.get("middle") as Node3D
		if is_instance_valid(middle_joint):
			bone_bindings.append(_bone_binding("Right%sMiddle" % finger_name, "Right%sProximal" % finger_name, middle_joint))
			bone_bindings.append(_bone_binding("Right%sDistal" % finger_name, "Right%sMiddle" % finger_name, finger["distal"]))
		else:
			bone_bindings.append(_bone_binding("Right%sDistal" % finger_name, "Right%sProximal" % finger_name, finger["distal"]))
	bone_bindings.append_array([
		_bone_binding("LeftUpperLeg", "Hips", left_hip),
		_bone_binding("LeftLowerLeg", "LeftUpperLeg", left_knee),
		_bone_binding("LeftFoot", "LeftLowerLeg", left_ankle),
		_bone_binding("LeftToe", "LeftFoot", left_toe),
		_bone_binding("LeftToeTip", "LeftToe", left_toe.get_node("LeftToeTip") as Node3D),
		_bone_binding("RightUpperLeg", "Hips", right_hip),
		_bone_binding("RightLowerLeg", "RightUpperLeg", right_knee),
		_bone_binding("RightFoot", "RightLowerLeg", right_ankle),
		_bone_binding("RightToe", "RightFoot", right_toe),
		_bone_binding("RightToeTip", "RightToe", right_toe.get_node("RightToeTip") as Node3D)
	])

	_locomotion = HUMANOID_LOCOMOTION_SCRIPT.new()
	_locomotion.name = "HumanoidLocomotion"
	add_child(_locomotion)
	_locomotion.bind_rig({
		"visual_root": _visual_root,
		"pelvis": pelvis,
		"torso": torso,
		"head": head,
		"spine_lower": spine_lower,
		"spine_mid": spine_mid,
		"spine_upper": spine_upper,
		"neck": neck_pivot,
		"left_clavicle": left_clavicle,
		"right_clavicle": right_clavicle,
		"left_wrist": left_wrist,
		"right_wrist": right_wrist,
		"left_fingers": left_fingers,
		"right_fingers": right_fingers,
		"left_toe": left_toe,
		"right_toe": right_toe,
		"left_toe_tip": left_toe.get_node("LeftToeTip"),
		"right_toe_tip": right_toe.get_node("RightToeTip"),
		"left_hip": left_hip,
		"right_hip": right_hip,
		"left_knee": left_knee,
		"right_knee": right_knee,
		"left_ankle": left_ankle,
		"right_ankle": right_ankle,
		"left_shoulder": left_shoulder,
		"right_shoulder": right_shoulder,
		"left_elbow": left_elbow,
		"right_elbow": right_elbow,
		"bones": bone_bindings
	})
	_locomotion.footstep.connect(_on_locomotion_footstep)

func _on_locomotion_footstep(world_position: Vector3, intensity: float, side: int) -> void:
	if is_instance_valid(AudioManager):
		AudioManager.play_footstep(world_position, intensity, side)

func _bone_binding(bone_name: String, parent_name: String, node: Node3D) -> Dictionary:
	return {"name": bone_name, "parent": parent_name, "node": node}

func _add_limb_segment(parent: Node3D, pivot_name: String, mesh_name: String, pivot_position: Vector3, radius: float, height: float, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = pivot_name
	pivot.position = pivot_position
	parent.add_child(pivot)
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = mesh
	instance.position.y = -height * 0.5
	pivot.add_child(instance)
	return pivot

func _add_hand(parent: Node3D, node_name: String, material: Material, hand_side: float) -> Dictionary:
	var wrist := Node3D.new()
	wrist.name = "%sWrist" % node_name
	wrist.position.y = -0.36
	parent.add_child(wrist)

	var palm_mesh := BoxMesh.new()
	palm_mesh.size = Vector3(0.15, 0.11, 0.075)
	palm_mesh.material = material
	var palm := MeshInstance3D.new()
	palm.name = node_name
	palm.mesh = palm_mesh
	palm.position = Vector3(0.0, -0.015, -0.035)
	wrist.add_child(palm)

	var fingers: Array[Dictionary] = []
	var digit_layout: Array[Dictionary] = [
		{"name": "Thumb", "x": -0.082, "z": -0.015, "length": 0.092, "thumb": true, "index": 0},
		{"name": "Index", "x": -0.048, "z": -0.095, "length": 0.105, "thumb": false, "index": 1},
		{"name": "Middle", "x": -0.016, "z": -0.105, "length": 0.115, "thumb": false, "index": 2},
		{"name": "Ring", "x": 0.016, "z": -0.098, "length": 0.105, "thumb": false, "index": 3},
		{"name": "Little", "x": 0.047, "z": -0.080, "length": 0.086, "thumb": false, "index": 4}
	]
	for digit: Dictionary in digit_layout:
		var digit_name: String = String(digit["name"])
		var is_thumb: bool = bool(digit["thumb"])
		var proximal := Node3D.new()
		proximal.name = "%sProximal" % digit_name
		# The thumb points inward on both hands; mirror the digit row for the
		# opposite side instead of giving both palms the same anatomy.
		proximal.position = Vector3(float(digit["x"]) * hand_side, -0.02, float(digit["z"]))
		if is_thumb:
			proximal.rotation.y = -0.72 * hand_side
			proximal.rotation.x = -0.18
		wrist.add_child(proximal)

		var full_length: float = float(digit["length"])
		var proximal_length: float = full_length if is_thumb else full_length * 0.62
		var proximal_mesh := CapsuleMesh.new()
		proximal_mesh.radius = 0.016 if not is_thumb else 0.019
		proximal_mesh.height = proximal_length
		proximal_mesh.material = material
		var proximal_instance := MeshInstance3D.new()
		proximal_instance.name = "%sSegmentA" % digit_name
		proximal_instance.mesh = proximal_mesh
		proximal_instance.rotation.x = PI * 0.5
		proximal_instance.position.z = -proximal_length * 0.48
		proximal.add_child(proximal_instance)

		var middle: Node3D = null
		var distal_parent: Node3D = proximal
		var distal_offset: float = -proximal_length * 0.92
		var distal_length: float = full_length * 0.66
		if not is_thumb:
			middle = Node3D.new()
			middle.name = "%sMiddle" % digit_name
			middle.position.z = distal_offset
			proximal.add_child(middle)
			var middle_length := full_length * 0.52
			var middle_mesh := CapsuleMesh.new()
			middle_mesh.radius = 0.014
			middle_mesh.height = middle_length
			middle_mesh.material = material
			var middle_instance := MeshInstance3D.new()
			middle_instance.name = "%sSegmentB" % digit_name
			middle_instance.mesh = middle_mesh
			middle_instance.rotation.x = PI * 0.5
			middle_instance.position.z = -middle_length * 0.46
			middle.add_child(middle_instance)
			distal_parent = middle
			distal_offset = -middle_length * 0.92
			distal_length = full_length * 0.52

		var distal := Node3D.new()
		distal.name = "%sDistal" % digit_name
		distal.position.z = distal_offset
		distal_parent.add_child(distal)
		var distal_mesh := CapsuleMesh.new()
		distal_mesh.radius = 0.013 if not is_thumb else 0.016
		distal_mesh.height = distal_length
		distal_mesh.material = material
		var distal_instance := MeshInstance3D.new()
		distal_instance.name = "%sSegmentC" % digit_name
		distal_instance.mesh = distal_mesh
		distal_instance.rotation.x = PI * 0.5
		distal_instance.position.z = -distal_length * 0.46
		distal.add_child(distal_instance)
		fingers.append({
			"name": digit_name,
			"proximal": proximal,
			"middle": middle,
			"distal": distal,
			"thumb": is_thumb,
			"index": int(digit["index"])
		})
	return {"wrist": wrist, "fingers": fingers}

func _add_clavicle(parent: Node3D, pivot_name: String, side: float, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = pivot_name
	pivot.position = Vector3(side * 0.16, 0.16, 0.015)
	parent.add_child(pivot)
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.045
	mesh.height = 0.34
	mesh.material = material
	var segment := MeshInstance3D.new()
	segment.name = "%sBone" % pivot_name
	segment.mesh = mesh
	segment.rotation.z = PI * 0.5
	segment.position.x = side * 0.13
	pivot.add_child(segment)
	return pivot

func _add_toe(parent: Node3D, node_name: String, material: Material) -> Node3D:
	var toe := Node3D.new()
	toe.name = node_name
	toe.position = Vector3(0.0, -0.045, -0.255)
	parent.add_child(toe)
	var toe_mesh := BoxMesh.new()
	toe_mesh.size = Vector3(0.22, 0.075, 0.17)
	toe_mesh.material = material
	var toe_instance := MeshInstance3D.new()
	toe_instance.name = "%sMesh" % node_name
	toe_instance.mesh = toe_mesh
	toe_instance.position.z = -0.045
	toe.add_child(toe_instance)

	var toe_tip := Node3D.new()
	toe_tip.name = "%sTip" % node_name
	toe_tip.position = Vector3(0.0, 0.0, -0.105)
	toe.add_child(toe_tip)
	var tip_mesh := BoxMesh.new()
	tip_mesh.size = Vector3(0.14, 0.058, 0.075)
	tip_mesh.material = material
	var tip_instance := MeshInstance3D.new()
	tip_instance.name = "%sTipMesh" % node_name
	tip_instance.mesh = tip_mesh
	tip_instance.position.z = -0.026
	toe_tip.add_child(tip_instance)
	return toe

func _add_foot(parent: Node3D, pivot_name: String, mesh_name: String, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = pivot_name
	pivot.position.y = -0.42
	parent.add_child(pivot)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.28, 0.16, 0.42)
	mesh.material = material
	var foot := MeshInstance3D.new()
	foot.name = mesh_name
	foot.mesh = mesh
	foot.position = Vector3(0.0, -0.05, -0.10)
	pivot.add_child(foot)
	return pivot

func _make_material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _create_synchronizer_before_tree_entry() -> void:
	_synchronizer = MultiplayerSynchronizer.new()
	_synchronizer.name = "Synchronizer"
	_synchronizer.root_path = NodePath("..")
	_synchronizer.replication_interval = 1.0 / 30.0
	_synchronizer.delta_interval = 0.05
	var replication := SceneReplicationConfig.new()
	var continuous_properties: Array[NodePath] = [
		NodePath(".:position"),
		NodePath(".:facing_yaw"),
		NodePath(".:locomotion_speed"),
		NodePath(".:hit_reaction_weight")
	]
	for property_path: NodePath in continuous_properties:
		replication.add_property(property_path)
		replication.property_set_replication_mode(property_path, SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	var change_properties: Array[NodePath] = [
		NodePath(".:rotation"),
		NodePath(".:animation_state"),
		NodePath(".:hit_reaction_side"),
		NodePath(".:health")
	]
	for property_path: NodePath in change_properties:
		replication.add_property(property_path)
		replication.property_set_replication_mode(property_path, SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	_synchronizer.replication_config = replication
	# Authority is assigned in _enter_tree, before this child enters the scene tree.
	add_child(_synchronizer)
