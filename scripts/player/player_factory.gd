extends RefCounted
class_name PlayerFactory

static func create_player(peer_id: int) -> CharacterBody3D:
	var player := CharacterBody3D.new()
	player.name = "Player_%s" % peer_id

	var visual := MeshInstance3D.new()
	visual.name = "Visual"
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.4
	capsule.height = 1.6
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.HOT_PINK if peer_id == 1 else Color.DODGER_BLUE
	capsule.material = material
	visual.mesh = capsule
	player.add_child(visual)

	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.4
	capsule_shape.height = 1.6
	collision.shape = capsule_shape
	player.add_child(collision)

	_add_placeholder_animations(player)
	return player


static func _add_placeholder_animations(player: CharacterBody3D) -> void:
	var library := AnimationLibrary.new()

	var idle := Animation.new()
	idle.length = 1.2
	idle.loop_mode = Animation.LOOP_LINEAR
	var idle_track := idle.add_track(Animation.TYPE_VALUE)
	idle.track_set_path(idle_track, NodePath("Visual:position"))
	idle.track_insert_key(idle_track, 0.0, Vector3(0, 0, 0))
	idle.track_insert_key(idle_track, 0.6, Vector3(0, 0.025, 0))
	idle.track_insert_key(idle_track, 1.2, Vector3(0, 0, 0))
	library.add_animation("Idle", idle)

	var walk := Animation.new()
	walk.length = 0.48
	walk.loop_mode = Animation.LOOP_LINEAR
	var walk_position_track := walk.add_track(Animation.TYPE_VALUE)
	walk.track_set_path(walk_position_track, NodePath("Visual:position"))
	walk.track_insert_key(walk_position_track, 0.0, Vector3(0, 0, 0))
	walk.track_insert_key(walk_position_track, 0.12, Vector3(0, 0.09, 0))
	walk.track_insert_key(walk_position_track, 0.24, Vector3(0, 0, 0))
	walk.track_insert_key(walk_position_track, 0.36, Vector3(0, 0.09, 0))
	walk.track_insert_key(walk_position_track, 0.48, Vector3(0, 0, 0))
	var walk_rotation_track := walk.add_track(Animation.TYPE_VALUE)
	walk.track_set_path(walk_rotation_track, NodePath("Visual:rotation"))
	walk.track_insert_key(walk_rotation_track, 0.0, Vector3(0, 0, -0.07))
	walk.track_insert_key(walk_rotation_track, 0.24, Vector3(0, 0, 0.07))
	walk.track_insert_key(walk_rotation_track, 0.48, Vector3(0, 0, -0.07))
	library.add_animation("Walk", walk)

	var jump := Animation.new()
	jump.length = 0.18
	var jump_scale_track := jump.add_track(Animation.TYPE_VALUE)
	jump.track_set_path(jump_scale_track, NodePath("Visual:scale"))
	jump.track_insert_key(jump_scale_track, 0.0, Vector3.ONE)
	jump.track_insert_key(jump_scale_track, 0.09, Vector3(1.06, 0.92, 1.06))
	jump.track_insert_key(jump_scale_track, 0.18, Vector3.ONE)
	library.add_animation("Jump", jump)

	var animator := AnimationPlayer.new()
	animator.name = "AnimationPlayer"
	animator.add_animation_library("", library)
	player.add_child(animator)
	animator.play("Idle")
