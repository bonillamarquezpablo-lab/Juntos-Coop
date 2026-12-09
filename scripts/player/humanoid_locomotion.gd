extends Node
class_name HumanoidLocomotion

# Lightweight procedural humanoid gait. The controller is deliberately separate
# from the visible mesh so a later GLB rig can bind the same motion profile.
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

func update_motion(delta: float, horizontal_speed: float, state: StringName) -> void:
	if not _bound or delta <= 0.0:
		return

	_idle_clock += delta
	var is_walking: bool = state == &"Walk" or state == &"Run"
	var target_gait: float = 1.0 if is_walking else 0.0
	_gait_blend = lerpf(_gait_blend, target_gait, 1.0 - exp(-delta * 9.0))
	_landing_amount = move_toward(_landing_amount, 0.0, delta * 4.8)

	var run_weight := clampf((horizontal_speed - 2.8) / 3.4, 0.0, 1.0)
	if is_walking:
		var cadence := lerpf(1.55, 2.45, run_weight)
		_phase = fposmod(_phase + delta * TAU_VALUE * cadence, TAU_VALUE)

	var left_step := sin(_phase)
	var right_step := sin(_phase + PI)
	var stride := lerpf(0.30, 0.47, run_weight)
	var gait := _gait_blend
	var double_bounce := absf(sin(_phase * 2.0))
	var idle_breath := sin(_idle_clock * 1.7) * 0.012
	var body_bob := double_bounce * lerpf(0.012, 0.038, run_weight) * gait
	var side_sway := sin(_phase) * 0.018 * gait

	var is_jumping: bool = state == &"Jump"
	var is_falling: bool = state == &"Fall"
	var air_blend: float = 1.0 if is_jumping or is_falling else 0.0
	var air_pitch: float = -0.13 if is_jumping else 0.12 if is_falling else 0.0

	# Pelvis and torso counter-rotate to reduce the mechanical "whole-body" swing.
	_pelvis.position.y = 0.92 + body_bob + idle_breath - 0.075 * _landing_amount
	_pelvis.rotation = Vector3(0.0, sin(_phase) * 0.026 * gait, side_sway * 0.65)

	_torso.rotation = Vector3(
		-0.075 * gait + air_pitch * air_blend + 0.105 * _landing_amount,
		-sin(_phase) * 0.018 * gait,
		-side_sway * 0.55
	)
	_head.rotation = Vector3(
		-_torso.rotation.x * 0.34 + sin(_idle_clock * 1.7) * 0.008,
		0.0,
		-_torso.rotation.z * 0.32
	)
	_visual_root.position.x = side_sway * 0.35

	# Two-segment legs: hip swing, knee lift and ankle compensation.
	var left_lift := maxf(0.0, left_step)
	var right_lift := maxf(0.0, right_step)
	_left_hip.rotation = Vector3(
		left_step * stride * gait + 0.13 * air_blend,
		0.0,
		-0.018 * gait
	)
	_right_hip.rotation = Vector3(
		right_step * stride * gait + 0.13 * air_blend,
		0.0,
		0.018 * gait
	)
	_left_knee.rotation = Vector3(
		-0.78 * left_lift * gait - 0.42 * air_blend - 0.22 * _landing_amount,
		0.0,
		0.0
	)
	_right_knee.rotation = Vector3(
		-0.78 * right_lift * gait - 0.42 * air_blend - 0.22 * _landing_amount,
		0.0,
		0.0
	)
	_left_ankle.rotation = Vector3(
		-_left_hip.rotation.x * 0.48 - _left_knee.rotation.x * 0.22,
		0.0,
		0.0
	)
	_right_ankle.rotation = Vector3(
		-_right_hip.rotation.x * 0.48 - _right_knee.rotation.x * 0.22,
		0.0,
		0.0
	)

	# Arms swing opposite to the legs; elbows stay softly flexed.
	var arm_swing := stride * 0.72
	_left_shoulder.rotation = Vector3(
		-right_step * arm_swing * gait - 0.12 * air_blend,
		0.0,
		-0.045 - 0.22 * air_blend
	)
	_right_shoulder.rotation = Vector3(
		-left_step * arm_swing * gait - 0.12 * air_blend,
		0.0,
		0.045 + 0.22 * air_blend
	)
	_left_elbow.rotation = Vector3(-0.10 - 0.20 * right_lift * gait, 0.0, 0.0)
	_right_elbow.rotation = Vector3(-0.10 - 0.20 * left_lift * gait, 0.0, 0.0)

	# A compact landing compression gives jumps a readable impact without
	# adding physics bodies, per-bone animation tracks or runtime allocations.
	if air_blend > 0.0:
		_pelvis.position.y -= 0.025 * air_blend
