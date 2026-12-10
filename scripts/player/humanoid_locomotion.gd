extends Node
class_name HumanoidLocomotion

# Lightweight procedural body animation. Foot contacts are held in world space
# during stance, while the swing phase is driven by distance travelled.
const TAU_VALUE: float = TAU
const WALK_SWING_FRACTION: float = 0.42
const RUN_SWING_FRACTION: float = 0.64
const HIP_LENGTH: float = 0.46
const KNEE_LENGTH: float = 0.42
const FOOT_SOLE_OFFSET: float = 0.13

var _visual_root: Node3D
var _pelvis: Node3D
var _torso: Node3D
var _head: Node3D
var _left_hip: Node3D
var _right_hip: Node3D
var _left_knee: Node3D
var _right_knee: Node3D
var _left_ankle: Node3D
var _right_ankle: Node3D
var _left_shoulder: Node3D
var _right_shoulder: Node3D
var _left_elbow: Node3D
var _right_elbow: Node3D

var _bound: bool = false
var _phase: float = 0.0
var _idle_clock: float = 0.0
var _gait_blend: float = 0.0
var _run_weight: float = 0.0
var _landing_amount: float = 0.0
var _landing_spring_velocity: float = 0.0
var _previous_speed: float = 0.0
var _smoothed_speed: float = 0.0
var _previous_facing_yaw: float = 0.0
var _turn_blend: float = 0.0
var _left_planted: bool = false
var _right_planted: bool = false
var _left_plant_world: Vector3 = Vector3.ZERO
var _right_plant_world: Vector3 = Vector3.ZERO
var _previous_local_velocity: Vector3 = Vector3.ZERO
var _has_velocity_sample: bool = false
var _takeoff_amount: float = 0.0
var _takeoff_spring_velocity: float = 0.0
var _left_contact_amount: float = 0.0
var _right_contact_amount: float = 0.0

func bind_rig(rig: Dictionary) -> bool:
	_visual_root = rig.get("visual_root") as Node3D
	_pelvis = rig.get("pelvis") as Node3D
	_torso = rig.get("torso") as Node3D
	_head = rig.get("head") as Node3D
	_left_hip = rig.get("left_hip") as Node3D
	_right_hip = rig.get("right_hip") as Node3D
	_left_knee = rig.get("left_knee") as Node3D
	_right_knee = rig.get("right_knee") as Node3D
	_left_ankle = rig.get("left_ankle") as Node3D
	_right_ankle = rig.get("right_ankle") as Node3D
	_left_shoulder = rig.get("left_shoulder") as Node3D
	_right_shoulder = rig.get("right_shoulder") as Node3D
	_left_elbow = rig.get("left_elbow") as Node3D
	_right_elbow = rig.get("right_elbow") as Node3D

	_bound = true
	for node: Node3D in [
		_visual_root, _pelvis, _torso, _head,
		_left_hip, _right_hip, _left_knee, _right_knee,
		_left_ankle, _right_ankle, _left_shoulder, _right_shoulder,
		_left_elbow, _right_elbow
	]:
		if not is_instance_valid(node):
			_bound = false
			break
	_left_planted = false
	_right_planted = false
	return _bound

func notify_landing(impact_speed: float = 0.0) -> void:
	# A stronger initial compression and a critically damped recovery make
	# contact with the floor feel weighty without leaving the rig wobbling.
	_landing_amount = clampf(impact_speed / 13.0, 0.32, 1.0)
	_landing_spring_velocity = -3.0 * _landing_amount
	_left_planted = false
	_right_planted = false

func notify_takeoff() -> void:
	_takeoff_amount = 0.72
	_takeoff_spring_velocity = -2.2
	_left_planted = false
	_right_planted = false

func update_motion(
	delta: float,
	horizontal_speed: float,
	state: StringName,
	facing_yaw: float = 0.0,
	floor_normal: Vector3 = Vector3.UP,
	grounded: bool = true,
	travelled_distance: float = -1.0
) -> void:
	if not _bound or delta <= 0.0:
		return

	_idle_clock += delta
	var is_walking: bool = state == &"Walk" or state == &"Run"
	var is_jumping: bool = state == &"Jump"
	var is_falling: bool = state == &"Fall"
	var is_airborne: bool = is_jumping or is_falling or not grounded
	var air_amount: float = 1.0 if is_airborne else 0.0
	var target_gait: float = 1.0 if is_walking and grounded and horizontal_speed > 0.12 else 0.0
	_gait_blend = lerpf(_gait_blend, target_gait, 1.0 - exp(-delta * 8.5))

	# Springs are integrated in physics time so landings and takeoffs react
	# consistently at different frame rates.
	_landing_spring_velocity += (-48.0 * _landing_amount - 13.5 * _landing_spring_velocity) * delta
	_landing_amount = clampf(_landing_amount + _landing_spring_velocity * delta, 0.0, 1.0)
	_takeoff_spring_velocity += (-34.0 * _takeoff_amount - 11.0 * _takeoff_spring_velocity) * delta
	_takeoff_amount = clampf(_takeoff_amount + _takeoff_spring_velocity * delta, 0.0, 1.0)

	_smoothed_speed = lerpf(_smoothed_speed, horizontal_speed, 1.0 - exp(-delta * 9.0))
	var speed_ratio := clampf(_smoothed_speed / 6.7, 0.0, 1.0)
	var speed_run_weight := _smooth_step_01(clampf((_smoothed_speed - 2.4) / 3.6, 0.0, 1.0))
	# Sprint is an explicit movement mode. Do not let a partly tilted stick
	# leave the torso/arms in a walk pose after the gameplay state is already Run.
	var run_intent_weight := 0.62 if state == &"Run" and _smoothed_speed > 0.8 else 0.0
	_run_weight = maxf(speed_run_weight, run_intent_weight)
	var run_weight := _run_weight

	# Read acceleration in the character's local frame. Magnitude-only
	# acceleration misses lateral load and braking direction, both of which
	# are essential to convincing body weight shifts.
	var body := get_parent() as CharacterBody3D
	var world_velocity := Vector3.ZERO
	if is_instance_valid(body):
		world_velocity = Vector3(body.velocity.x, 0.0, body.velocity.z)
	var local_velocity := Basis(Vector3.UP, -facing_yaw) * world_velocity
	var local_acceleration := Vector3.ZERO
	if _has_velocity_sample:
		local_acceleration = (local_velocity - _previous_local_velocity) / maxf(delta, 0.001)
	local_acceleration.x = clampf(local_acceleration.x, -22.0, 22.0)
	local_acceleration.z = clampf(local_acceleration.z, -26.0, 26.0)
	_previous_local_velocity = local_velocity
	_has_velocity_sample = true
	var forward_acceleration := clampf(-local_acceleration.z, -26.0, 26.0)
	var lateral_acceleration := clampf(local_acceleration.x, -22.0, 22.0)
	var braking_amount := clampf(-forward_acceleration / 18.0, 0.0, 1.0)
	var acceleration_lean := clampf(forward_acceleration / 24.0, -1.0, 1.0) * 0.12
	var lateral_lean := clampf(lateral_acceleration / 20.0, -1.0, 1.0) * 0.105

	var yaw_delta := wrapf(facing_yaw - _previous_facing_yaw + PI, 0.0, TAU_VALUE) - PI
	var turn_rate := clampf(yaw_delta / delta, -6.0, 6.0)
	var target_turn_blend := clampf(turn_rate / 6.0, -1.0, 1.0)
	_turn_blend = lerpf(_turn_blend, target_turn_blend, 1.0 - exp(-delta * 8.0))

	# Advance the gait by actual distance travelled. The old fixed cadence
	# made the feet cycle at almost the same rate at every joystick pressure,
	# which caused visible skating during slow walks and acceleration.
	# Step length/cadence follows actual speed; the run pose blend is kept
	# separate so a low-intensity jog does not inherit a full-sprint stride.
	var cycle_distance := lerpf(1.65, 3.35, speed_ratio)
	var swing_fraction := lerpf(WALK_SWING_FRACTION, RUN_SWING_FRACTION, run_weight)
	# Advance the feet using measured displacement from move_and_slide(), not
	# an estimated speed. This is the key anti-skate correction: the gait phase
	# tracks the distance the capsule really covered this physics tick.
	var step_distance := travelled_distance if travelled_distance >= 0.0 else horizontal_speed * delta
	if grounded and step_distance > 0.0005:
		_phase = fposmod(_phase + (step_distance * TAU_VALUE / cycle_distance), TAU_VALUE)

	var left_phase := _phase
	var right_phase := fposmod(_phase + PI, TAU_VALUE)
	var left_cycle := fposmod(left_phase / TAU_VALUE, 1.0)
	var right_cycle := fposmod(right_phase / TAU_VALUE, 1.0)
	var left_lift := _swing_lift(left_cycle, swing_fraction)
	var right_lift := _swing_lift(right_cycle, swing_fraction)
	var left_step := sin(left_phase)
	var right_step := sin(right_phase)
	var left_stance_load := maxf(0.0, -left_step)
	var right_stance_load := maxf(0.0, -right_step)

	# Capture each ankle when it enters stance. The target stays fixed in world
	# space until the next swing, preventing the visible skating of a sliding foot.
	if not is_walking or not grounded or _gait_blend < 0.16:
		_left_planted = false
		_right_planted = false
	else:
		if left_cycle >= swing_fraction:
			if not _left_planted:
				_left_plant_world = _capture_ground_contact(_left_ankle)
				_left_contact_amount = 0.34
			_left_planted = true
		else:
			_left_planted = false
		if right_cycle >= swing_fraction:
			if not _right_planted:
				_right_plant_world = _capture_ground_contact(_right_ankle)
				_right_contact_amount = 0.34
			_right_planted = true
		else:
			_right_planted = false

	var gait := _gait_blend
	var double_support := 1.0 - absf(sin(_phase))
	var idle_breath := sin(_idle_clock * 1.45) * 0.016 * (1.0 - gait)
	var idle_weight_shift := sin(_idle_clock * 0.68) * 0.014 * (1.0 - gait)
	var run_bob := (0.5 - 0.5 * cos(_phase * 2.0)) * lerpf(0.018, 0.048, run_weight) * gait
	var pelvis_drop := 0.045 * double_support * gait
	var side_sway := sin(_phase) * lerpf(0.016, 0.030, run_weight) * gait
	var air_pitch := -0.19 if is_jumping else 0.15 if is_falling else 0.0
	var braking_counterbalance := braking_amount * 0.065
	var turn_weight := _turn_blend
	var idle_head_look := sin(_idle_clock * 0.43) * 0.035 * (1.0 - gait)
	var idle_head_nod := sin(_idle_clock * 1.45 + 0.6) * 0.010 * (1.0 - gait)
	var turn_load := clampf(turn_weight * speed_ratio, -1.0, 1.0)
	var jump_anticipation := _takeoff_amount
	var contact_squat := maxf(_left_contact_amount, _right_contact_amount) * 0.025

	# The pelvis carries the body's centre of mass. It shifts into a turn, drops
	# before takeoff and absorbs ground contact. The chest counterbalances the
	# pelvis so the body does not look like a single rigid capsule.
	_pelvis.position.y = 1.10 + run_bob + idle_breath - pelvis_drop - 0.105 * _landing_amount - 0.052 * jump_anticipation - contact_squat
	_pelvis.position.x = idle_weight_shift + side_sway * 0.18 + turn_load * 0.035
	var pelvis_rotation_target := Vector3(
		-acceleration_lean * 0.30 + 0.025 * jump_anticipation,
		sin(_phase) * 0.075 * gait + turn_weight * 0.13,
		side_sway * 1.10 + lateral_lean * 0.34 - turn_load * 0.10
	)
	var upper_body_response := 1.0 - exp(-delta * 12.0)
	_pelvis.rotation = _pelvis.rotation.lerp(pelvis_rotation_target, upper_body_response)
	_torso.position.y = 0.20 + idle_breath * 0.45
	var torso_rotation_target := Vector3(
		-0.025 * speed_ratio - acceleration_lean * 1.08 + braking_counterbalance - 0.052 * gait + air_pitch + 0.17 * _landing_amount - 0.055 * jump_anticipation,
		-sin(_phase + 0.18) * 0.075 * gait - turn_weight * 0.16,
		-side_sway * 1.04 - turn_weight * 0.20 - lateral_lean * 1.02
	)
	# The pelvis leads and the chest follows a fraction later. This small
	# rotational lag gives the spine weight instead of moving as one rigid block.
	_torso.rotation = _torso.rotation.lerp(torso_rotation_target, 1.0 - exp(-delta * 9.5))
	var breathing_scale := sin(_idle_clock * 1.45) * 0.014 * (1.0 - gait)
	_torso.scale = Vector3(
		1.0 + 0.018 * _landing_amount,
		1.0 + breathing_scale - 0.065 * _landing_amount - 0.025 * jump_anticipation,
		1.0 + 0.025 * _landing_amount
	)
	var head_rotation_target := Vector3(
		-_torso.rotation.x * 0.70 + idle_head_nod,
		-turn_weight * 0.24 + idle_head_look - sin(_phase + 0.34) * 0.026 * gait,
		-_torso.rotation.z * 0.62 - side_sway * 0.28
	)
	_head.rotation = _head.rotation.lerp(head_rotation_target, 1.0 - exp(-delta * 7.5))
	_visual_root.position.x = side_sway * 0.26 + lateral_lean * 0.012

	# Align the rendered body slightly to the supporting surface without tilting
	# the collision capsule. The character remains upright on steep surfaces.
	var safe_normal := floor_normal.normalized() if floor_normal.length_squared() > 0.1 else Vector3.UP
	var local_normal := Basis(Vector3.UP, -facing_yaw) * safe_normal
	var slope_pitch := clampf(atan2(local_normal.z, maxf(local_normal.y, 0.1)) * 0.34, -0.20, 0.20)
	var slope_roll := clampf(-atan2(local_normal.x, maxf(local_normal.y, 0.1)) * 0.34, -0.17, 0.17)
	_visual_root.rotation.x = lerpf(_visual_root.rotation.x, slope_pitch, 1.0 - exp(-delta * 8.0))
	_visual_root.rotation.z = lerpf(_visual_root.rotation.z, slope_roll, 1.0 - exp(-delta * 8.0))

	var stride := lerpf(0.38, 0.52, run_weight)
	var left_pose := _foot_pose_for_phase(left_cycle, stride, run_weight, swing_fraction)
	var right_pose := _foot_pose_for_phase(right_cycle, stride, run_weight, swing_fraction)
	# Blend the whole foot trajectory back to a neutral support pose as gait
	# fades out. Otherwise a stopped character can keep a foot suspended at
	# whichever swing phase happened to be active when input was released.
	var left_target := Vector3(0.0, -0.85 + left_pose.y * gait, left_pose.x * gait)
	var right_target := Vector3(0.0, -0.85 + right_pose.y * gait, right_pose.x * gait)
	_left_contact_amount = move_toward(_left_contact_amount, 0.0, delta * 3.8)
	_right_contact_amount = move_toward(_right_contact_amount, 0.0, delta * 3.8)
	if _left_planted:
		var left_anchor_local := _pelvis.to_local(_left_plant_world)
		left_target = left_anchor_local - Vector3(-0.16, -0.12, 0.0)
	if _right_planted:
		var right_anchor_local := _pelvis.to_local(_right_plant_world)
		right_target = right_anchor_local - Vector3(0.16, -0.12, 0.0)

	_apply_leg_pose(left_target, left_pose.z * gait, air_amount, _left_hip, _left_knee, _left_ankle, -0.025, left_stance_load, braking_amount, _landing_amount, _left_contact_amount, jump_anticipation)
	_apply_leg_pose(right_target, right_pose.z * gait, air_amount, _right_hip, _right_knee, _right_ankle, 0.025, right_stance_load, braking_amount, _landing_amount, _right_contact_amount, jump_anticipation)

	# Arms oppose the legs and tuck closer to the body while sprinting. Landing
	# opens the elbows to counterbalance the torso's downward compression.
	var arm_swing := lerpf(0.38, 0.82, run_weight)
	var shoulder_follow := 1.0 - exp(-delta * 10.5)
	var left_shoulder_target := Vector3(
		-right_step * arm_swing * gait - 0.22 * air_amount - 0.10 * jump_anticipation + braking_amount * 0.08,
		sin(_phase + 0.8) * 0.035 * gait + turn_weight * 0.035,
		-0.07 - turn_weight * 0.075 - 0.20 * air_amount + lateral_lean * 0.32 + sin(_phase + 0.3) * 0.045 * gait
	)
	var right_shoulder_target := Vector3(
		-left_step * arm_swing * gait - 0.22 * air_amount - 0.10 * jump_anticipation + braking_amount * 0.08,
		-sin(_phase + 0.8) * 0.035 * gait - turn_weight * 0.035,
		0.07 - turn_weight * 0.075 + 0.20 * air_amount + lateral_lean * 0.32 - sin(_phase + 0.3) * 0.045 * gait
	)
	_left_shoulder.rotation = _left_shoulder.rotation.lerp(left_shoulder_target, shoulder_follow)
	_right_shoulder.rotation = _right_shoulder.rotation.lerp(right_shoulder_target, shoulder_follow)
	var left_elbow_target := Vector3(
		-0.28 - 0.44 * right_lift * gait - 0.30 * air_amount - 0.24 * _landing_amount,
		0.08 * right_step * gait,
		-0.035 - turn_weight * 0.045
	)
	var right_elbow_target := Vector3(
		-0.28 - 0.44 * left_lift * gait - 0.30 * air_amount - 0.24 * _landing_amount,
		0.08 * left_step * gait,
		0.035 - turn_weight * 0.045
	)
	_left_elbow.rotation = _left_elbow.rotation.lerp(left_elbow_target, 1.0 - exp(-delta * 13.0))
	_right_elbow.rotation = _right_elbow.rotation.lerp(right_elbow_target, 1.0 - exp(-delta * 13.0))

	_previous_speed = _smoothed_speed
	_previous_facing_yaw = facing_yaw


func _capture_ground_contact(ankle: Node3D) -> Vector3:
	# Sample the support surface only when a foot enters stance, not every frame.
	# This keeps the IK grounded on ramps and small steps at negligible CPU cost.
	var fallback := ankle.global_position
	var body := get_parent() as CollisionObject3D
	if not is_instance_valid(body) or not is_inside_tree():
		return fallback
	var query := PhysicsRayQueryParameters3D.create(
		fallback + Vector3.UP * 0.48,
		fallback - Vector3.UP * 0.82
	)
	query.collision_mask = PhysicsLayers.WORLD
	query.collide_with_areas = false
	query.exclude = [body.get_rid()]
	var hit: Dictionary = _visual_root.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return fallback
	var support_point: Vector3 = hit.position
	var support_normal: Vector3 = hit.normal
	return support_point + support_normal * FOOT_SOLE_OFFSET

func _apply_leg_pose(
	target_from_hip: Vector3,
	foot_pitch: float,
	air_amount: float,
	hip: Node3D,
	knee: Node3D,
	ankle: Node3D,
	side_roll: float,
	stance_load: float,
	braking_amount: float,
	landing_amount: float = 0.0,
	contact_amount: float = 0.0,
	takeoff_amount: float = 0.0
) -> void:
	var target_y := target_from_hip.y
	var target_z := target_from_hip.z
	var target_x := target_from_hip.x
	var distance := Vector2(target_z, target_y).length()
	distance = clampf(distance, absf(HIP_LENGTH - KNEE_LENGTH) + 0.001, HIP_LENGTH + KNEE_LENGTH - 0.001)

	# Two-bone leg IK in the sagittal plane; lateral correction keeps the knee
	# tracking the planted foot when the character shifts or turns.
	var direction_angle := atan2(-target_z, -target_y)
	var hip_cosine := clampf(
		(HIP_LENGTH * HIP_LENGTH + distance * distance - KNEE_LENGTH * KNEE_LENGTH)
		/ (2.0 * HIP_LENGTH * distance),
		-1.0,
		1.0
	)
	var knee_cosine := clampf(
		(HIP_LENGTH * HIP_LENGTH + KNEE_LENGTH * KNEE_LENGTH - distance * distance)
		/ (2.0 * HIP_LENGTH * KNEE_LENGTH),
		-1.0,
		1.0
	)
	var ground_hip_angle := direction_angle + acos(hip_cosine)
	var ground_knee_angle := -(PI - acos(knee_cosine))
	# Keep the two-bone IK angles geometrically exact. Extra knee bending while
	# a foot is planted moves the ankle away from its world-space anchor and
	# recreates foot skating. Body compression above naturally bends the knee
	# while the IK preserves the contact point.
	var lateral_correction := clampf(atan2(target_x, maxf(-target_y, 0.16)), -0.20, 0.20)
	var ground_ankle_angle := -ground_hip_angle - ground_knee_angle + foot_pitch

	hip.rotation = Vector3(lerpf(ground_hip_angle, 0.12, air_amount), 0.0, side_roll - lateral_correction)
	knee.rotation = Vector3(lerpf(ground_knee_angle, -0.50, air_amount), 0.0, 0.0)
	ankle.position.y = lerpf(-0.42, -0.385, air_amount)
	ankle.rotation = Vector3(
		lerpf(ground_ankle_angle, -0.28, air_amount) + landing_amount * 0.10 - contact_amount * 0.08,
		0.0,
		side_roll * 0.65
	)

func _foot_pose_for_phase(cycle: float, stride: float, run_weight: float, swing_fraction: float) -> Vector3:
	if cycle < swing_fraction:
		var swing_progress := _smooth_step_01(cycle / swing_fraction)
		var foot_z := lerpf(stride, -stride, swing_progress)
		var foot_lift := pow(maxf(sin(PI * swing_progress), 0.0), 0.86) * lerpf(0.15, 0.25, run_weight)
		var foot_pitch := lerpf(-0.20, 0.16, swing_progress)
		return Vector3(foot_z, foot_lift, foot_pitch)

	var stance_progress := _smooth_step_01((cycle - swing_fraction) / (1.0 - swing_fraction))
	var stance_pitch := lerpf(0.15, -0.18, stance_progress)
	return Vector3(lerpf(-stride, stride, stance_progress), 0.0, stance_pitch)

func _swing_lift(cycle: float, swing_fraction: float) -> float:
	if cycle >= swing_fraction:
		return 0.0
	return sin(PI * _smooth_step_01(cycle / swing_fraction))

func _smooth_step_01(value: float) -> float:
	var t := clampf(value, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
