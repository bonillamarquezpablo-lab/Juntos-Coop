extends Node
class_name HumanoidLocomotion

signal footstep(world_position: Vector3, intensity: float, side: int)

# Lightweight procedural body animation. Foot contacts are held in world space
# during stance, while the swing phase is driven by distance travelled.
const TAU_VALUE: float = TAU
const WALK_SWING_FRACTION: float = 0.42
const RUN_SWING_FRACTION: float = 0.64
const HIP_LENGTH: float = 0.46
const KNEE_LENGTH: float = 0.42
const FOOT_SOLE_OFFSET: float = 0.13
# The procedural Node3D rig is rendered at 90/120 Hz. Its diagnostic/future-skin
# Skeleton3D mirror does not drive the visible geometry, so 60 Hz synchronization
# preserves the full visual cadence without duplicating 53 bone writes per frame.
const SKELETON_SYNC_INTERVAL_SECONDS: float = 1.0 / 60.0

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
var _spine_lower: Node3D
var _spine_mid: Node3D
var _spine_upper: Node3D
var _neck: Node3D
var _left_clavicle: Node3D
var _right_clavicle: Node3D
var _left_wrist: Node3D
var _right_wrist: Node3D
var _left_toe: Node3D
var _right_toe: Node3D
var _left_toe_tip: Node3D
var _right_toe_tip: Node3D
var _left_fingers: Array[Dictionary] = []
var _right_fingers: Array[Dictionary] = []
var _skeleton: Skeleton3D
var _skeleton_bone_bindings: Array[Dictionary] = []
var _skeleton_bone_names: Array[String] = []
var _skeleton_sync_accumulator: float = 0.0
var _skeleton_pose_sync_count: int = 0

var _bound: bool = false
var _phase: float = 0.0
var _last_cycle_distance: float = 2.65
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
var _left_plant_normal: Vector3 = Vector3.UP
var _right_plant_normal: Vector3 = Vector3.UP
var _previous_local_velocity: Vector3 = Vector3.ZERO
var _has_velocity_sample: bool = false
var _takeoff_amount: float = 0.0
var _takeoff_spring_velocity: float = 0.0
var _left_contact_amount: float = 0.0
var _right_contact_amount: float = 0.0
var _start_amount: float = 0.0
var _stop_amount: float = 0.0
var _hit_amount: float = 0.0
var _hit_side: float = 1.0
var _previous_animation_state: StringName = &"Idle"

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
	_spine_lower = rig.get("spine_lower") as Node3D
	_spine_mid = rig.get("spine_mid") as Node3D
	_spine_upper = rig.get("spine_upper") as Node3D
	_neck = rig.get("neck") as Node3D
	_left_clavicle = rig.get("left_clavicle") as Node3D
	_right_clavicle = rig.get("right_clavicle") as Node3D
	_left_wrist = rig.get("left_wrist") as Node3D
	_right_wrist = rig.get("right_wrist") as Node3D
	_left_toe = rig.get("left_toe") as Node3D
	_right_toe = rig.get("right_toe") as Node3D
	_left_toe_tip = rig.get("left_toe_tip") as Node3D
	_right_toe_tip = rig.get("right_toe_tip") as Node3D
	for finger: Dictionary in rig.get("left_fingers", []):
		_left_fingers.append(finger)
	for finger: Dictionary in rig.get("right_fingers", []):
		_right_fingers.append(finger)

	_bound = true
	for node: Node3D in [
		_visual_root, _pelvis, _torso, _head,
		_left_hip, _right_hip, _left_knee, _right_knee,
		_left_ankle, _right_ankle, _left_shoulder, _right_shoulder,
		_left_elbow, _right_elbow, _spine_lower, _spine_mid, _spine_upper, _neck,
		_left_clavicle, _right_clavicle, _left_wrist, _right_wrist,
		_left_toe, _right_toe, _left_toe_tip, _right_toe_tip
	]:
		if not is_instance_valid(node):
			_bound = false
			break
	_left_planted = false
	_right_planted = false
	if _bound:
		_bound = _build_runtime_skeleton(rig.get("bones", []))
	return _bound

func get_step_cycle_distance() -> float:
	return _last_cycle_distance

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

func notify_hit(intensity: float = 1.0, impact_side: float = 0.0) -> void:
	_hit_amount = maxf(_hit_amount, clampf(intensity, 0.0, 1.0))
	if absf(impact_side) > 0.1:
		_hit_side = signf(impact_side)
		return
	var body := get_parent() as CharacterBody3D
	if is_instance_valid(body):
		var body_facing_yaw := float(body.get("facing_yaw"))
		var local_velocity := Basis(Vector3.UP, -body_facing_yaw) * Vector3(body.velocity.x, 0.0, body.velocity.z)
		_hit_side = -1.0 if local_velocity.x > 0.05 else 1.0

func get_skeleton_report() -> Dictionary:
	var finger_bone_count := 0
	for bone_name: String in _skeleton_bone_names:
		if bone_name.contains("Proximal") or bone_name.contains("Middle") or bone_name.contains("Distal"):
			finger_bone_count += 1
	return {
		"bone_count": _skeleton.get_bone_count() if is_instance_valid(_skeleton) else 0,
		"bone_names": _skeleton_bone_names.duplicate(),
		"pose_synced": is_instance_valid(_skeleton),
		"pose_sync_count": _skeleton_pose_sync_count,
		"pose_sync_limit_hz": 60,
		"finger_joints": _left_fingers.size() + _right_fingers.size(),
		"finger_bone_count": finger_bone_count,
		"animated_joint_count": _skeleton_bone_bindings.size(),
		"anatomy_hierarchy_valid": _validate_anatomical_hierarchy()
	}

func _validate_anatomical_hierarchy() -> bool:
	if not is_instance_valid(_skeleton):
		return false
	var expected_parent_by_bone: Dictionary = {
		"SpineLower": "Hips",
		"Spine": "SpineLower",
		"SpineMid": "Spine",
		"SpineUpper": "SpineMid",
		"Neck": "SpineUpper",
		"Head": "Neck",
		"LeftClavicle": "SpineUpper",
		"LeftUpperArm": "LeftClavicle",
		"LeftForearm": "LeftUpperArm",
		"LeftHand": "LeftForearm",
		"RightClavicle": "SpineUpper",
		"RightUpperArm": "RightClavicle",
		"RightForearm": "RightUpperArm",
		"RightHand": "RightForearm",
		"LeftUpperLeg": "Hips",
		"LeftLowerLeg": "LeftUpperLeg",
		"LeftFoot": "LeftLowerLeg",
		"RightUpperLeg": "Hips",
		"RightLowerLeg": "RightUpperLeg",
		"RightFoot": "RightLowerLeg"
	}
	for bone_name: String in expected_parent_by_bone:
		var bone_index := _skeleton.find_bone(bone_name)
		var parent_index := _skeleton.find_bone(String(expected_parent_by_bone[bone_name]))
		if bone_index < 0 or parent_index < 0 or _skeleton.get_bone_parent(bone_index) != parent_index:
			return false
	return true

func _build_runtime_skeleton(bindings: Array) -> bool:
	if not is_instance_valid(_visual_root) or bindings.size() < 40:
		return false
	_skeleton = Skeleton3D.new()
	_skeleton.name = "ProceduralSkeleton"
	_skeleton.show_rest_only = false
	_visual_root.add_child(_skeleton)
	var bone_indices: Dictionary = {}
	for binding: Dictionary in bindings:
		var bone_name: String = String(binding.get("name", ""))
		var parent_name: String = String(binding.get("parent", ""))
		var node := binding.get("node") as Node3D
		if bone_name.is_empty() or not is_instance_valid(node) or bone_indices.has(bone_name):
			push_error("JUNTOS_RIG: hueso inválido o duplicado (%s)." % bone_name)
			return false
		var bone_index := _skeleton.add_bone(bone_name)
		if bone_index < 0:
			push_error("JUNTOS_RIG: no se pudo crear el hueso %s." % bone_name)
			return false
		if not parent_name.is_empty():
			if not bone_indices.has(parent_name):
				push_error("JUNTOS_RIG: padre de hueso ausente (%s -> %s)." % [bone_name, parent_name])
				return false
			_skeleton.set_bone_parent(bone_index, int(bone_indices[parent_name]))
		var rest_transform: Transform3D = node.transform
		var inverse_rest_transform := rest_transform.affine_inverse()
		_skeleton.set_bone_rest(bone_index, rest_transform)
		_skeleton.set_bone_pose(bone_index, Transform3D.IDENTITY)
		_skeleton_bone_bindings.append({
			"index": bone_index,
			"node": node,
			"rest": rest_transform,
			"inverse_rest": inverse_rest_transform
		})
		_skeleton_bone_names.append(bone_name)
		bone_indices[bone_name] = bone_index
	_sync_skeleton_pose()
	return _skeleton.get_bone_count() == bindings.size()

func _sync_skeleton_pose() -> void:
	if not is_instance_valid(_skeleton):
		return
	for binding: Dictionary in _skeleton_bone_bindings:
		var node := binding.get("node") as Node3D
		if not is_instance_valid(node):
			continue
		var inverse_rest_transform: Transform3D = binding["inverse_rest"]
		var current_transform: Transform3D = node.transform
		var pose_transform := inverse_rest_transform * current_transform
		_skeleton.set_bone_pose(int(binding["index"]), pose_transform)
	_skeleton.force_update_all_bone_transforms()
	_skeleton_pose_sync_count += 1

func _animate_fingers(fingers: Array[Dictionary], curl: float, spread: float, delta: float, hand_side: float) -> void:
	# Each digit follows its own delayed flex cycle. The three phalanges do not
	# rotate as one rigid piece: proximal, middle and distal joints progressively
	# close, while the fingers fan and relax independently during each stride.
	for finger: Dictionary in fingers:
		var proximal := finger.get("proximal") as Node3D
		var middle := finger.get("middle") as Node3D
		var distal := finger.get("distal") as Node3D
		if not is_instance_valid(proximal) or not is_instance_valid(distal):
			continue
		var thumb: bool = bool(finger.get("thumb", false))
		var digit_index := int(finger.get("index", 2))
		var digit_profile := 1.0 + float(digit_index - 2) * 0.055
		var phase_offset := float(digit_index) * 0.83 + (0.31 if hand_side > 0.0 else -0.31)
		var flex_wave := sin(_phase * 0.82 + phase_offset) * (0.045 + _gait_blend * 0.095)
		var spread_wave := cos(_phase * 0.56 + phase_offset) * (0.018 + _gait_blend * 0.038)
		var digit_curl := clampf(curl * digit_profile + flex_wave, 0.015, 1.05)
		var proximal_target := digit_curl * (0.76 if thumb else 1.0)
		var middle_target := digit_curl * (0.76 + 0.045 * sin(phase_offset + _phase * 0.65))
		var distal_target := digit_curl * (0.54 + 0.055 * cos(phase_offset + _phase * 0.72))
		var spread_target := 0.0 if thumb else (
			float(digit_index - 2) * spread * 0.27 * hand_side + spread_wave * hand_side
		)
		var proximal_response := 1.0 - exp(-delta * 12.5)
		var middle_response := 1.0 - exp(-delta * 15.0)
		var distal_response := 1.0 - exp(-delta * 17.0)
		proximal.rotation.x = lerpf(proximal.rotation.x, proximal_target, proximal_response)
		proximal.rotation.z = lerpf(proximal.rotation.z, spread_target, proximal_response)
		if thumb:
			proximal.rotation.y = lerpf(
				proximal.rotation.y,
				-0.72 * hand_side + digit_curl * 0.16 * hand_side,
				1.0 - exp(-delta * 10.5)
			)
		elif is_instance_valid(middle):
			proximal.rotation.y = lerpf(proximal.rotation.y, spread_wave * hand_side * 0.35, proximal_response)
		if is_instance_valid(middle):
			middle.rotation.x = lerpf(middle.rotation.x, middle_target, middle_response)
			middle.rotation.z = lerpf(middle.rotation.z, spread_target * 0.34, middle_response)
		distal.rotation.x = lerpf(distal.rotation.x, distal_target, distal_response)
		distal.rotation.z = lerpf(distal.rotation.z, spread_target * 0.16, distal_response)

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
	if state == &"Hit" and _previous_animation_state != &"Hit":
		notify_hit(0.85)
	_previous_animation_state = state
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
	var speed_acceleration := (_smoothed_speed - _previous_speed) / maxf(delta, 0.001)
	if grounded and _previous_speed < 0.35 and _smoothed_speed > 0.55:
		_start_amount = 1.0
	if grounded and _previous_speed > 1.15 and speed_acceleration < -5.0:
		_stop_amount = maxf(_stop_amount, clampf(-speed_acceleration / 18.0, 0.0, 1.0))
	_start_amount = move_toward(_start_amount, 0.0, delta * 2.8)
	_stop_amount = move_toward(_stop_amount, 0.0, delta * 2.4)
	_hit_amount = move_toward(_hit_amount, 0.0, delta * 2.6)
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
	var vertical_velocity := 0.0
	if is_instance_valid(body):
		world_velocity = Vector3(body.velocity.x, 0.0, body.velocity.z)
		vertical_velocity = body.velocity.y
	var rising_balance := clampf(vertical_velocity / 8.0, 0.0, 1.0)
	var falling_balance := clampf(-vertical_velocity / 10.0, 0.0, 1.0)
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
	_last_cycle_distance = lerpf(2.65, 3.60, run_weight)
	var cycle_distance := _last_cycle_distance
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
				var left_contact: Dictionary = _capture_ground_contact(_left_ankle)
				_left_plant_world = left_contact.get("position", _left_ankle.global_position)
				_left_plant_normal = left_contact.get("normal", Vector3.UP).normalized()
				_left_contact_amount = 0.34
				var left_impact := clampf(0.28 + _smoothed_speed / 11.0, 0.28, 0.82)
				footstep.emit(_left_plant_world, left_impact, -1)
			_left_planted = true
		else:
			_left_planted = false
		if right_cycle >= swing_fraction:
			if not _right_planted:
				var right_contact: Dictionary = _capture_ground_contact(_right_ankle)
				_right_plant_world = right_contact.get("position", _right_ankle.global_position)
				_right_plant_normal = right_contact.get("normal", Vector3.UP).normalized()
				_right_contact_amount = 0.34
				var right_impact := clampf(0.28 + _smoothed_speed / 11.0, 0.28, 0.82)
				footstep.emit(_right_plant_world, right_impact, 1)
			_right_planted = true
		else:
			_right_planted = false

	var gait := _gait_blend
	var double_support := 1.0 - absf(sin(_phase))
	# Breathing continues while moving instead of disappearing as soon as the
	# gait blends in. Running shortens the breath cycle and transfers more of
	# it into chest expansion; idle breathing remains slower and softer.
	var breathing_rate := lerpf(1.45, 2.15, clampf(gait * 0.55 + run_weight * 0.45, 0.0, 1.0))
	var breath_wave := sin(_idle_clock * breathing_rate - 0.42)
	var breath_inhale := maxf(breath_wave, 0.0)
	var idle_breath := breath_wave * 0.012 * (1.0 - 0.18 * air_amount)
	var chest_expansion := breath_inhale * 0.020 * (1.0 - 0.20 * air_amount)
	var shoulder_breath := breath_inhale * 0.026 * (1.0 - 0.15 * air_amount)
	var idle_weight_shift := sin(_idle_clock * 0.68) * 0.014 * (1.0 - gait)
	var run_bob := (0.5 - 0.5 * cos(_phase * 2.0)) * lerpf(0.020, 0.066, run_weight) * gait
	var pelvis_drop := 0.045 * double_support * gait
	var side_sway := sin(_phase) * lerpf(0.016, 0.030, run_weight) * gait
	var air_pitch := -0.19 if is_jumping else 0.15 if is_falling else 0.0
	# The arms react to real vertical momentum: the jump opens the chest,
	# while a falling body reaches wider to prepare for the landing response.
	var air_reach := (0.035 + rising_balance * 0.04 + falling_balance * 0.16) * air_amount
	var braking_counterbalance := braking_amount * 0.065 + _stop_amount * 0.11
	var turn_weight := _turn_blend
	var idle_head_look := (
		sin(_idle_clock * 0.43) * 0.032
		+ sin(_idle_clock * 0.71 + 1.7) * 0.008
	) * (1.0 - gait)
	var idle_head_nod := (
		sin(_idle_clock * 1.45 + 0.6) * 0.010
		+ sin(_idle_clock * 2.15 + 1.2) * 0.003
	) * (1.0 - gait)
	# A very small breathing-linked posture drift keeps the neck and shoulders
	# from looking mechanically looped, without disturbing aiming or locomotion.
	var idle_breath_sway := sin(_idle_clock * 0.72 + 0.9) * 0.006 * (1.0 - gait)
	var turn_load := clampf(turn_weight * speed_ratio, -1.0, 1.0)
	var jump_anticipation := _takeoff_amount
	var contact_squat := maxf(_left_contact_amount, _right_contact_amount) * 0.025
	var hit_roll := _hit_amount * 0.13 * _hit_side
	var start_compression := _start_amount * 0.045

	# The pelvis carries the body's centre of mass. It shifts into a turn, drops
	# before takeoff and absorbs ground contact. The chest counterbalances the
	# pelvis so the body does not look like a single rigid capsule.
	_pelvis.position.y = 1.10 + run_bob + idle_breath - pelvis_drop - 0.105 * _landing_amount - 0.052 * jump_anticipation - contact_squat - start_compression - _stop_amount * 0.035
	_pelvis.position.x = idle_weight_shift + side_sway * 0.18 + turn_load * 0.035
	var pelvis_rotation_target := Vector3(
		-acceleration_lean * 0.30 + 0.025 * jump_anticipation,
		sin(_phase) * 0.075 * gait + turn_weight * 0.13,
		side_sway * 1.10 + lateral_lean * 0.34 - turn_load * 0.10 + hit_roll * 0.55
	)
	var upper_body_response := 1.0 - exp(-delta * 12.0)
	_pelvis.rotation = _pelvis.rotation.lerp(pelvis_rotation_target, upper_body_response)
	_torso.position.y = 0.08 + idle_breath * 0.45 + chest_expansion * 0.28
	var torso_rotation_target := Vector3(
		-0.025 * speed_ratio - acceleration_lean * 1.08 + braking_counterbalance - 0.052 * gait - 0.025 * breath_inhale + air_pitch + 0.17 * _landing_amount - 0.055 * jump_anticipation - _start_amount * 0.09 + hit_roll * 0.34,
		-sin(_phase + 0.18) * 0.105 * gait - turn_weight * 0.16 + idle_breath_sway,
		-side_sway * 1.04 - turn_weight * 0.20 - lateral_lean * 1.02 - hit_roll
	)
	# The pelvis leads and the chest follows a fraction later. This small
	# rotational lag gives the spine weight instead of moving as one rigid block.
	_torso.rotation = _torso.rotation.lerp(torso_rotation_target, 1.0 - exp(-delta * 9.5))
	_torso.scale = Vector3(
		1.0 + chest_expansion * 0.42 + 0.018 * _landing_amount,
		1.0 + idle_breath * 0.75 - 0.065 * _landing_amount - 0.025 * jump_anticipation,
		1.0 + chest_expansion * 0.70 + 0.025 * _landing_amount
	)
	var gait_head_stabilizer := sin(_phase * 2.0 + 0.35) * 0.012 * gait
	var neck_rotation_target := Vector3(
		-_torso.rotation.x * 0.22 + idle_head_nod * 0.40 + gait_head_stabilizer,
		idle_head_look * 0.42 - turn_weight * 0.08 - sin(_phase + 0.2) * 0.012 * gait,
		-_torso.rotation.z * 0.24 - hit_roll * 0.20
	)
	_neck.rotation = _neck.rotation.lerp(neck_rotation_target, 1.0 - exp(-delta * 9.0))
	var head_rotation_target := Vector3(
		-_torso.rotation.x * 0.70 + idle_head_nod - _neck.rotation.x * 0.55,
		-turn_weight * 0.24 + idle_head_look - sin(_phase + 0.34) * 0.026 * gait - _neck.rotation.y * 0.55,
		-_torso.rotation.z * 0.62 - side_sway * 0.28 + idle_breath_sway * 0.30 - _neck.rotation.z * 0.45
	)
	_head.rotation = _head.rotation.lerp(head_rotation_target, 1.0 - exp(-delta * 7.5))
	# VisualRoot is top-level so its transform is the interpolated world anchor.
	# Add lateral sway to the existing pelvis pose; preserve procedural height, turn and IK offsets.
	_pelvis.position.x += side_sway * 0.26 + lateral_lean * 0.012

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

	var left_support_normal := _left_plant_normal if _left_planted else floor_normal
	var right_support_normal := _right_plant_normal if _right_planted else floor_normal
	_apply_leg_pose(left_target, left_pose.z * gait, air_amount, _left_hip, _left_knee, _left_ankle, -0.025, left_stance_load, braking_amount, _landing_amount, _left_contact_amount, jump_anticipation, left_support_normal, delta, _left_planted)
	_apply_leg_pose(right_target, right_pose.z * gait, air_amount, _right_hip, _right_knee, _right_ankle, 0.025, right_stance_load, braking_amount, _landing_amount, _right_contact_amount, jump_anticipation, right_support_normal, delta, _right_planted)
	# At low speed the feet actively pivot into a turn instead of letting the
	# upper body rotate over two rigid, forward-facing legs.
	var turn_in_place_weight := clampf((1.05 - _smoothed_speed) / 1.05, 0.0, 1.0) * absf(turn_weight)
	var turn_direction := signf(turn_weight)
	_left_hip.rotation.y = lerpf(_left_hip.rotation.y, turn_direction * 0.13 * turn_in_place_weight, 1.0 - exp(-delta * 10.0))
	_right_hip.rotation.y = lerpf(_right_hip.rotation.y, -turn_direction * 0.13 * turn_in_place_weight, 1.0 - exp(-delta * 10.0))
	_left_ankle.rotation.y = lerpf(_left_ankle.rotation.y, -turn_direction * 0.075 * turn_in_place_weight, 1.0 - exp(-delta * 11.0))
	_right_ankle.rotation.y = lerpf(_right_ankle.rotation.y, turn_direction * 0.075 * turn_in_place_weight, 1.0 - exp(-delta * 11.0))

	# Arms oppose the legs and tuck closer to the body while sprinting. Landing
	# opens the elbows to counterbalance the torso's downward compression.
	var arm_swing := lerpf(0.40, 1.06, run_weight)
	var shoulder_follow := 1.0 - exp(-delta * 10.5)
	var shoulder_roll_wave := sin(_phase + 0.3) * 0.090 * gait
	var shoulder_twist_wave := sin(_phase * 0.52 + 0.8) * 0.065 * gait
	var left_shoulder_target := Vector3(
		-right_step * arm_swing * gait - 0.22 * air_amount - air_reach * 0.65 - 0.10 * jump_anticipation + braking_amount * 0.08 + _stop_amount * 0.09,
		shoulder_twist_wave + turn_weight * 0.055,
		-0.085 - turn_weight * 0.095 - 0.22 * air_amount - air_reach * 0.75 + lateral_lean * 0.36 + shoulder_roll_wave - shoulder_breath * 0.30 - _landing_amount * 0.045
	)
	var right_shoulder_target := Vector3(
		-left_step * arm_swing * gait - 0.22 * air_amount - air_reach * 0.65 - 0.10 * jump_anticipation + braking_amount * 0.08 + _stop_amount * 0.09,
		-shoulder_twist_wave - turn_weight * 0.055,
		0.085 - turn_weight * 0.095 + 0.22 * air_amount + air_reach * 0.75 + lateral_lean * 0.36 - shoulder_roll_wave + shoulder_breath * 0.30 + _landing_amount * 0.045
	)
	# Slower shoulder follow lets the clavicles and upper arms trail the chest
	# slightly, instead of snapping into a mirrored mechanical swing.
	_left_shoulder.rotation = _left_shoulder.rotation.lerp(left_shoulder_target, 1.0 - exp(-delta * 8.5))
	_right_shoulder.rotation = _right_shoulder.rotation.lerp(right_shoulder_target, 1.0 - exp(-delta * 8.5))
	var left_elbow_target := Vector3(
		-0.40 - 0.78 * right_lift * gait - 0.07 * run_weight * gait - 0.34 * air_amount - falling_balance * 0.09 - 0.28 * _landing_amount,
		0.12 * right_step * gait + sin(_phase * 0.52 + 0.2) * 0.035 * gait,
		-0.045 - turn_weight * 0.055
	)
	var right_elbow_target := Vector3(
		-0.40 - 0.78 * left_lift * gait - 0.07 * run_weight * gait - 0.34 * air_amount - falling_balance * 0.09 - 0.28 * _landing_amount,
		0.12 * left_step * gait - sin(_phase * 0.52 + 0.2) * 0.035 * gait,
		0.045 - turn_weight * 0.055
	)
	_left_elbow.rotation = _left_elbow.rotation.lerp(left_elbow_target, 1.0 - exp(-delta * 10.5))
	_right_elbow.rotation = _right_elbow.rotation.lerp(right_elbow_target, 1.0 - exp(-delta * 10.5))

	# Wrist articulation, digit flexion and toe-off add secondary motion without
	# changing the collision capsule or the established limb lengths.
	var wrist_secondary := sin(_phase * 2.0 + 0.65) * 0.038 * gait
	var left_wrist_target := Vector3(
		0.10 + right_step * 0.28 * gait - hit_roll * 0.25 + run_weight * 0.055 - falling_balance * 0.055 + wrist_secondary,
		sin(_phase * 0.52 + 0.4) * 0.045 * gait,
		-0.085 - turn_weight * 0.045 + shoulder_roll_wave * 0.35
	)
	var right_wrist_target := Vector3(
		0.10 + left_step * 0.28 * gait + hit_roll * 0.25 + run_weight * 0.055 - falling_balance * 0.055 - wrist_secondary,
		-sin(_phase * 0.52 + 0.4) * 0.045 * gait,
		0.085 - turn_weight * 0.045 - shoulder_roll_wave * 0.35
	)
	_left_wrist.rotation = _left_wrist.rotation.lerp(left_wrist_target, 1.0 - exp(-delta * 9.5))
	_right_wrist.rotation = _right_wrist.rotation.lerp(right_wrist_target, 1.0 - exp(-delta * 9.5))
	var idle_hand_motion := sin(_idle_clock * 1.7) * 0.030 * (1.0 - gait)
	var finger_curl := clampf(
		0.13 + run_weight * 0.48 + gait * 0.19 + _hit_amount * 0.24
			- air_amount * 0.035 + idle_hand_motion,
		0.04,
		0.82
	)
	var finger_spread := clampf(
		0.24 + air_amount * 0.20 + _hit_amount * 0.16
			+ (1.0 - run_weight) * 0.08 - run_weight * 0.05,
		0.08,
		0.56
	)
	_animate_fingers(_left_fingers, finger_curl + right_lift * 0.06 * gait, finger_spread, delta, -1.0)
	_animate_fingers(_right_fingers, finger_curl + left_lift * 0.06 * gait, finger_spread, delta, 1.0)
	var left_toe_target := -0.12 * left_stance_load + 0.28 * left_lift + 0.12 * _left_contact_amount
	var right_toe_target := -0.12 * right_stance_load + 0.28 * right_lift + 0.12 * _right_contact_amount
	_left_toe.rotation.x = lerpf(_left_toe.rotation.x, left_toe_target, 1.0 - exp(-delta * 16.0))
	_right_toe.rotation.x = lerpf(_right_toe.rotation.x, right_toe_target, 1.0 - exp(-delta * 16.0))
	var left_toe_tip_target := left_toe_target * 0.48 + left_lift * 0.12 - _left_contact_amount * 0.035
	var right_toe_tip_target := right_toe_target * 0.48 + right_lift * 0.12 - _right_contact_amount * 0.035
	_left_toe_tip.rotation.x = lerpf(_left_toe_tip.rotation.x, left_toe_tip_target, 1.0 - exp(-delta * 18.0))
	_right_toe_tip.rotation.x = lerpf(_right_toe_tip.rotation.x, right_toe_tip_target, 1.0 - exp(-delta * 18.0))

	# The segmented spine and clavicles provide extra deformation pivots for
	# the live skeleton and for future skinned character meshes.
	var spine_wave := sin(_phase * 0.50 + 0.55) * 0.050 * gait
	var spine_lower_target := Vector3(
		_pelvis.rotation.x * 0.24,
		_pelvis.rotation.y * 0.17 + turn_weight * 0.018,
		_pelvis.rotation.z * 0.20 + lateral_lean * 0.12
	)
	var spine_mid_target := Vector3(
		_torso.rotation.x * 0.30 + _pelvis.rotation.x * 0.10 + spine_wave * 0.55,
		_torso.rotation.y * 0.24 + turn_weight * 0.035,
		_torso.rotation.z * 0.26 + lateral_lean * 0.18 + spine_wave * 0.30
	)
	var spine_upper_target := Vector3(
		_torso.rotation.x * 0.29 - spine_wave * 0.35,
		_torso.rotation.y * 0.29 + turn_weight * 0.045,
		_torso.rotation.z * 0.25 + lateral_lean * 0.14 - spine_wave * 0.22
	)
	# Three staggered response rates create a visible travelling motion through
	# the spine: the hips lead, the mid-back follows, and the shoulders settle last.
	_spine_lower.rotation = _spine_lower.rotation.lerp(spine_lower_target, 1.0 - exp(-delta * 7.5))
	_spine_mid.rotation = _spine_mid.rotation.lerp(spine_mid_target, 1.0 - exp(-delta * 8.5))
	_spine_upper.rotation = _spine_upper.rotation.lerp(spine_upper_target, 1.0 - exp(-delta * 9.5))
	var clavicle_lift := air_amount * 0.13 + _hit_amount * 0.18 + _landing_amount * 0.06
	var clavicle_swing := sin(_phase * 0.5 + 0.8) * 0.045 * gait
	_left_clavicle.rotation = _left_clavicle.rotation.lerp(
		Vector3(-acceleration_lean * 0.12 + clavicle_swing, turn_weight * 0.055, -clavicle_lift - shoulder_roll_wave * 0.30),
		1.0 - exp(-delta * 9.0)
	)
	_right_clavicle.rotation = _right_clavicle.rotation.lerp(
		Vector3(-acceleration_lean * 0.12 - clavicle_swing, -turn_weight * 0.055, clavicle_lift + shoulder_roll_wave * 0.30),
		1.0 - exp(-delta * 9.0)
	)

	_skeleton_sync_accumulator = minf(_skeleton_sync_accumulator + delta, 0.10)
	if _skeleton_sync_accumulator >= SKELETON_SYNC_INTERVAL_SECONDS:
		_skeleton_sync_accumulator = fposmod(_skeleton_sync_accumulator, SKELETON_SYNC_INTERVAL_SECONDS)
		_sync_skeleton_pose()
	_previous_speed = _smoothed_speed
	_previous_facing_yaw = facing_yaw


func _capture_ground_contact(ankle: Node3D) -> Dictionary:
	# Sample position and surface normal only when a foot enters stance, not
	# every frame. This preserves the inexpensive contact cache while letting
	# the ankle orient to ramps, rocks and uneven ground.
	var fallback := ankle.global_position
	var body := get_parent() as CollisionObject3D
	if not is_instance_valid(body) or not is_inside_tree():
		return {"position": fallback, "normal": Vector3.UP, "hit": false}
	var query := PhysicsRayQueryParameters3D.create(
		fallback + Vector3.UP * 0.48,
		fallback - Vector3.UP * 0.82
	)
	query.collision_mask = PhysicsLayers.WORLD
	query.collide_with_areas = false
	query.exclude = [body.get_rid()]
	var hit: Dictionary = _visual_root.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {"position": fallback, "normal": Vector3.UP, "hit": false}
	var support_point: Vector3 = hit.position
	var support_normal: Vector3 = hit.normal.normalized()
	return {
		"position": support_point + support_normal * FOOT_SOLE_OFFSET,
		"normal": support_normal,
		"hit": true
	}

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
	takeoff_amount: float = 0.0,
	support_normal: Vector3 = Vector3.UP,
	delta: float = 1.0 / 60.0,
	foot_locked: bool = false
) -> void:
	var target_vector := target_from_hip
	var distance := target_vector.length()
	distance = clampf(distance, absf(HIP_LENGTH - KNEE_LENGTH) + 0.001, HIP_LENGTH + KNEE_LENGTH - 0.001)
	var target_direction := target_vector.normalized()
	if target_direction.length_squared() < 0.1:
		target_direction = Vector3.DOWN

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
	var hip_angle := acos(hip_cosine)
	var ground_knee_angle := -(PI - acos(knee_cosine))

	# Solve the two bone links in 3D, not only in the sagittal plane. The knee
	# bend direction is projected onto the plane perpendicular to the actual
	# hip-to-ankle vector, so lateral foot placement is solved geometrically.
	var bend_direction := Vector3(0.0, 0.0, -1.0)
	bend_direction -= target_direction * bend_direction.dot(target_direction)
	if bend_direction.length_squared() < 0.001:
		bend_direction = Vector3.RIGHT - target_direction * target_direction.x
	bend_direction = bend_direction.normalized()
	var upper_leg_direction := (
		target_direction * cos(hip_angle) + bend_direction * sin(hip_angle)
	).normalized()
	var hip_axis_x := upper_leg_direction.cross(bend_direction).normalized()
	var hip_axis_y := -upper_leg_direction
	var hip_axis_z := hip_axis_x.cross(hip_axis_y).normalized()
	var ground_hip_basis := Basis(hip_axis_x, hip_axis_y, hip_axis_z)
	var ground_hip_angle := atan2(-upper_leg_direction.z, -upper_leg_direction.y)

	# This preserves the knee hinge plane and the exact leg lengths. When a
	# foot is planted, its world-space anchor remains the IK target rather than
	# being approximated by a lateral roll correction.
	var local_support_normal := _visual_root.global_transform.basis.inverse() * support_normal.normalized()
	if local_support_normal.length_squared() < 0.1:
		local_support_normal = Vector3.UP
	else:
		local_support_normal = local_support_normal.normalized()
	var support_pitch := clampf(atan2(local_support_normal.z, maxf(local_support_normal.y, 0.12)), -0.24, 0.24)
	var support_roll := clampf(-atan2(local_support_normal.x, maxf(local_support_normal.y, 0.12)), -0.20, 0.20)
	var ground_ankle_angle := -ground_hip_angle - ground_knee_angle + foot_pitch + support_pitch

	var pose_response := 1.0 if foot_locked else 1.0 - exp(-delta * 22.0)
	var air_hip_basis := Basis.from_euler(Vector3(0.12, 0.0, side_roll))
	var target_hip_basis := air_hip_basis.slerp(ground_hip_basis, 1.0 - air_amount)
	var target_knee := Vector3(lerpf(ground_knee_angle, -0.50, air_amount), 0.0, 0.0)
	var ankle_target := Vector3(
		lerpf(ground_ankle_angle, -0.28, air_amount) + landing_amount * 0.10 - contact_amount * 0.08,
		0.0,
		side_roll * 0.65 + support_roll
	)
	hip.quaternion = hip.quaternion.slerp(target_hip_basis.get_rotation_quaternion(), pose_response)
	knee.rotation = knee.rotation.lerp(target_knee, pose_response)
	ankle.position.y = lerpf(ankle.position.y, lerpf(-0.42, -0.385, air_amount), pose_response)
	ankle.rotation = ankle.rotation.lerp(ankle_target, pose_response)

func _foot_pose_for_phase(cycle: float, stride: float, run_weight: float, swing_fraction: float) -> Vector3:
	if cycle < swing_fraction:
		var swing_progress := _smooth_step_01(cycle / swing_fraction)
		var foot_z := lerpf(stride, -stride, swing_progress)
		# Lift the toe immediately after push-off, keep clearance through the
		# middle of the swing and extend the heel before the next contact.
		var foot_lift := pow(maxf(sin(PI * swing_progress), 0.0), 0.78) * lerpf(0.17, 0.28, run_weight)
		var foot_pitch: float
		if swing_progress < 0.22:
			foot_pitch = lerpf(-0.22, 0.24, _smooth_step_01(swing_progress / 0.22))
		elif swing_progress < 0.76:
			foot_pitch = lerpf(0.24, 0.08, _smooth_step_01((swing_progress - 0.22) / 0.54))
		else:
			foot_pitch = lerpf(0.08, -0.18, _smooth_step_01((swing_progress - 0.76) / 0.24))
		return Vector3(foot_z, foot_lift, foot_pitch)

	# Stance starts with a soft heel load, rolls through the mid-foot and
	# finishes with a clearer toe-off instead of rotating the whole foot evenly.
	var stance_progress := _smooth_step_01((cycle - swing_fraction) / (1.0 - swing_fraction))
	var stance_pitch: float
	if stance_progress < 0.18:
		stance_pitch = lerpf(-0.18, 0.045, _smooth_step_01(stance_progress / 0.18))
	elif stance_progress < 0.78:
		stance_pitch = lerpf(0.045, -0.015, _smooth_step_01((stance_progress - 0.18) / 0.60))
	else:
		stance_pitch = lerpf(-0.015, 0.22, _smooth_step_01((stance_progress - 0.78) / 0.22))
	return Vector3(lerpf(-stride, stride, stance_progress), 0.0, stance_pitch)

func _swing_lift(cycle: float, swing_fraction: float) -> float:
	if cycle >= swing_fraction:
		return 0.0
	return sin(PI * _smooth_step_01(cycle / swing_fraction))

func _smooth_step_01(value: float) -> float:
	var t := clampf(value, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
