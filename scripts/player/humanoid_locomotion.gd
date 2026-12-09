extends Node
class_name HumanoidLocomotion

# Procedural gait controller. It only stores references to an already-built rig
# and updates a fixed set of transforms; it creates no nodes or arrays per frame.
const TAU_VALUE: float = TAU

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
var _landing_amount: float = 0.0
var _previous_speed: float = 0.0
var _smoothed_speed: float = 0.0
var _previous_facing_yaw: float = 0.0
var _turn_blend: float = 0.0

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
	return _bound

func notify_landing() -> void:
	_landing_amount = 1.0

func update_motion(delta: float, horizontal_speed: float, state: StringName, facing_yaw: float = 0.0) -> void:
	if not _bound or delta <= 0.0:
		return

	_idle_clock += delta
	var is_walking: bool = state == &"Walk" or state == &"Run"
	var is_jumping: bool = state == &"Jump"
	var is_falling: bool = state == &"Fall"
	var is_airborne: bool = is_jumping or is_falling
	var air_amount: float = 1.0 if is_airborne else 0.0
	var target_gait: float = 1.0 if is_walking else 0.0
	_gait_blend = lerpf(_gait_blend, target_gait, 1.0 - exp(-delta * 9.0))
	_landing_amount = move_toward(_landing_amount, 0.0, delta * 4.8)

	_smoothed_speed = lerpf(_smoothed_speed, horizontal_speed, 1.0 - exp(-delta * 12.0))
	var speed_ratio := clampf(_smoothed_speed / 6.2, 0.0, 1.0)
	var run_weight := clampf((_smoothed_speed - 2.8) / 3.4, 0.0, 1.0)
	var acceleration := clampf((_smoothed_speed - _previous_speed) / delta, -14.0, 14.0)
	var yaw_delta := wrapf(facing_yaw - _previous_facing_yaw + PI, 0.0, TAU_VALUE) - PI
	var turn_rate := clampf(yaw_delta / delta, -5.5, 5.5)
	var target_turn_blend := clampf(turn_rate / 5.5, -1.0, 1.0)
	_turn_blend = lerpf(_turn_blend, target_turn_blend, 1.0 - exp(-delta * 13.0))
	var turn_weight := _turn_blend

	# Cadence follows actual speed instead of switching between two fixed clips.
	if is_walking and _smoothed_speed > 0.05:
		var cadence := clampf(_smoothed_speed / 1.8, 0.75, 2.7)
		_phase = fposmod(_phase + delta * TAU_VALUE * cadence, TAU_VALUE)

	var left_phase := _phase
	var right_phase := fposmod(_phase + PI, TAU_VALUE)
	var left_step := sin(left_phase)
	var right_step := sin(right_phase)
	var left_lift := pow(maxf(0.0, left_step), 1.25)
	var right_lift := pow(maxf(0.0, right_step), 1.25)
	var left_stance_load := maxf(0.0, -left_step)
	var right_stance_load := maxf(0.0, -right_step)
	var braking_amount := clampf(-acceleration / 14.0, 0.0, 1.0)
	var stride := lerpf(0.22, 0.48, run_weight)
	var gait := _gait_blend
	var double_bounce := absf(sin(_phase * 2.0))
	var idle_breath := sin(_idle_clock * 1.65) * 0.012 * (1.0 - gait)
	var idle_weight_shift := sin(_idle_clock * 0.72) * 0.006 * (1.0 - gait)
	var body_bob := double_bounce * lerpf(0.008, 0.042, run_weight) * gait
	var side_sway := sin(_phase) * lerpf(0.012, 0.024, run_weight) * gait
	var air_pitch := -0.16 if is_jumping else 0.13 if is_falling else 0.0
	var acceleration_lean := clampf(acceleration / 14.0, -1.0, 1.0) * 0.055
	var braking_counterbalance := braking_amount * 0.045

	# Pelvis, torso and head counterbalance one another during each step and turn.
	_pelvis.position.y = 0.92 + body_bob + idle_breath - 0.075 * _landing_amount
	_pelvis.position.x = idle_weight_shift
	_pelvis.rotation = Vector3(
		0.0,
		sin(_phase) * 0.038 * gait + turn_weight * 0.035,
		side_sway * 0.72
	)
	_torso.position.y = 0.20 + idle_breath * 0.45
	_torso.rotation = Vector3(
		-0.035 * speed_ratio - acceleration_lean + braking_counterbalance - 0.065 * gait + air_pitch + 0.105 * _landing_amount,
		-sin(_phase) * 0.026 * gait - turn_weight * 0.045,
		-side_sway * 0.72 - turn_weight * 0.075
	)
	_torso.scale.y = 1.0 - 0.035 * _landing_amount
	_head.rotation = Vector3(
		-_torso.rotation.x * 0.28 + sin(_idle_clock * 1.65) * 0.006,
		-turn_weight * 0.12,
		-_torso.rotation.z * 0.26
	)
	_visual_root.position.x = side_sway * 0.35

	# Alternating thigh swing plus knee flexion lifts the foot clear of the floor.
	_left_hip.rotation = Vector3(
		left_step * stride * gait + 0.15 * air_amount,
		0.0,
		-0.018 * gait
	)
	_right_hip.rotation = Vector3(
		right_step * stride * gait + 0.15 * air_amount,
		0.0,
		0.018 * gait
	)
	_left_knee.rotation = Vector3(
		-0.84 * left_lift * gait - 0.10 * left_stance_load * braking_amount - 0.46 * air_amount - 0.24 * _landing_amount,
		0.0,
		0.0
	)
	_right_knee.rotation = Vector3(
		-0.84 * right_lift * gait - 0.10 * right_stance_load * braking_amount - 0.46 * air_amount - 0.24 * _landing_amount,
		0.0,
		0.0
	)

	# Ankles roll from heel contact through toe-off. During swing the foot tucks
	# up; during stance its pitch follows a smooth heel-to-toe progression.
	var left_foot_pitch := _foot_pitch_for_phase(left_phase)
	var right_foot_pitch := _foot_pitch_for_phase(right_phase)
	_left_ankle.position.y = -0.42 + left_lift * 0.105 * gait + 0.035 * air_amount
	_right_ankle.position.y = -0.42 + right_lift * 0.105 * gait + 0.035 * air_amount
	_left_ankle.rotation = Vector3(
		-_left_hip.rotation.x * 0.38 - _left_knee.rotation.x * 0.20 + left_foot_pitch * gait - 0.18 * air_amount,
		0.0,
		-0.025 * gait
	)
	_right_ankle.rotation = Vector3(
		-_right_hip.rotation.x * 0.38 - _right_knee.rotation.x * 0.20 + right_foot_pitch * gait - 0.18 * air_amount,
		0.0,
		0.025 * gait
	)

	# Arm swing is opposite to the legs; shoulder roll balances turns and elbows
	# stay flexed instead of rotating as rigid straight rods.
	var arm_swing := stride * 0.78
	_left_shoulder.rotation = Vector3(
		-right_step * arm_swing * gait - 0.16 * air_amount,
		0.0,
		-0.045 - turn_weight * 0.035 - 0.22 * air_amount
	)
	_right_shoulder.rotation = Vector3(
		-left_step * arm_swing * gait - 0.16 * air_amount,
		0.0,
		0.045 - turn_weight * 0.035 + 0.22 * air_amount
	)
	_left_elbow.rotation = Vector3(-0.12 - 0.22 * right_lift * gait - 0.12 * air_amount, 0.0, 0.0)
	_right_elbow.rotation = Vector3(-0.12 - 0.22 * left_lift * gait - 0.12 * air_amount, 0.0, 0.0)

	_previous_speed = _smoothed_speed
	_previous_facing_yaw = facing_yaw

func _foot_pitch_for_phase(phase: float) -> float:
	var cycle := fposmod(phase, TAU_VALUE)
	var progress: float
	if cycle < PI:
		progress = cycle / PI
		progress = progress * progress * (3.0 - 2.0 * progress)
		return lerpf(0.22, -0.16, progress)
	progress = (cycle - PI) / PI
	progress = progress * progress * (3.0 - 2.0 * progress)
	return lerpf(-0.16, 0.25, progress)
