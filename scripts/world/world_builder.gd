extends RefCounted
class_name WorldBuilder

const BUTTON_POSITIONS := [Vector3(-3, 0, -6), Vector3(3, 0, -16)]

func build(parent: Node3D) -> Dictionary:
	var world := Node3D.new()
	world.name = "World"
	parent.add_child(world)

	_box(world, Vector3(0, -0.5, -8), Vector3(10, 1, 24), Color.SEA_GREEN)
	_box(world, Vector3(0, -0.5, -32), Vector3(10, 1, 18), Color.SEA_GREEN)

	for button_position in BUTTON_POSITIONS:
		_box(world, button_position + Vector3(0, 0.05, 0), Vector3(2, 0.1, 2), Color.GOLD, false)

	var door := _box(world, Vector3(0, 2.5, -12), Vector3(16, 5, 0.5), Color.SADDLE_BROWN)
	door.name = "CoopDoor"
	var moving_bar := _box(world, Vector3(0, 0.5, -30), Vector3(10, 0.4, 0.4), Color.RED, false)
	moving_bar.name = "MovingObstacle"
	_box(world, Vector3(0, 0.05, -39), Vector3(10, 0.1, 3), Color.WHITE, false)

	var hearts: Array[Node3D] = []
	for heart_position in [Vector3(3, 0.7, -3), Vector3(-3, 0.7, -18), Vector3(4, 0.7, -34)]:
		var heart := _box(world, heart_position, Vector3(0.5, 0.5, 0.5), Color.DEEP_PINK, false)
		heart.name = "CollectibleHeart"
		hearts.append(heart)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-55, 30, 0)
	world.add_child(sun)

	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	world_environment.environment = Environment.new()
	world_environment.environment.background_mode = Environment.BG_COLOR
	world_environment.environment.background_color = Color.SKY_BLUE
	world_environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_environment.environment.ambient_light_color = Color(0.5, 0.5, 0.5)
	world.add_child(world_environment)

	var camera := Camera3D.new()
	camera.name = "FollowCamera"
	camera.position = Vector3(0, 7, 9)
	camera.rotation_degrees.x = -35
	camera.current = true
	world.add_child(camera)

	return {
		"door": door,
		"bar": moving_bar,
		"hearts": hearts,
		"camera": camera,
		"button_positions": BUTTON_POSITIONS
	}


func _box(parent: Node3D, position: Vector3, size: Vector3, color: Color, solid := true) -> Node3D:
	var node: Node3D = StaticBody3D.new() if solid else Node3D.new()
	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	box_mesh.material = material
	mesh_instance.mesh = box_mesh
	node.add_child(mesh_instance)

	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		node.add_child(collision)

	node.position = position
	parent.add_child(node)
	return node
