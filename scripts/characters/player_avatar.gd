extends CharacterBody3D
class_name PlayerAvatar

## Shared controller for every playable avatar. The visual GLB is replaceable;
## collision, movement, camera targeting and gameplay identity remain stable.

@export_group("Movement")
@export_range(1.0, 12.0, 0.1) var move_speed: float = 4.8
@export_range(1.0, 40.0, 0.5) var acceleration: float = 18.0
@export_range(1.0, 12.0, 0.1) var jump_velocity: float = 5.8
@export_range(5.0, 30.0, 0.5) var gravity: float = 18.0
@export_range(1.0, 24.0, 0.5) var turn_speed: float = 12.0

@export_group("Character asset")
@export_file("*.glb") var character_glb_path: String = ""
@export var player_color: Color = Color(0.2, 0.65, 1.0, 1.0)
@export_range(-180.0, 180.0, 1.0) var model_yaw_offset_degrees: float = 0.0
@export var model_scale: Vector3 = Vector3.ONE

const CLIP_CANDIDATES := {
	"idle": ["Idle", "idle"],
	"walk": ["Walk", "walk"],
	"run": ["Run", "run"],
	"jump": ["Jump", "jump", "Jump_Loop", "Jump_Start"],
	"fall": ["Fall", "fall", "Jump_Loop", "Jump"],
	"land": ["Land", "land", "Idle"],
}

@onready var model_anchor: Node3D = $ModelAnchor

var _animation_player: AnimationPlayer
var _active_model: Node3D
var _placeholder_body: MeshInstance3D
var _placeholder_head: MeshInstance3D
var _current_animation: String = ""
var _time: float = 0.0


func _ready() -> void:
	floor_snap_length = 0.2
	if character_glb_path.is_empty() or not load_character_glb(character_glb_path):
		_create_placeholder()


func _physics_process(delta: float) -> void:
	var input_vector := _read_movement_input()
	var direction := Vector3(input_vector.x, 0.0, input_vector.y)
	if direction.length_squared() > 1.0:
		direction = direction.normalized()

	var desired_velocity := direction * move_speed
	velocity.x = move_toward(velocity.x, desired_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired_velocity.z, acceleration * delta)

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		if velocity.y < 0.0:
			velocity.y = 0.0
		if Input.is_action_just_pressed("ui_accept"):
			velocity.y = jump_velocity

	move_and_slide()
	_update_facing(direction, delta)
	_update_animation()


func _process(delta: float) -> void:
	_time += delta
	if _placeholder_body == null:
		return

	var moving := Vector2(velocity.x, velocity.z).length() > 0.15
	var frequency := 8.0 if moving else 2.2
	var amplitude := 0.035 if moving else 0.012
	var target_y := 0.95 + sin(_time * frequency) * amplitude
	_placeholder_body.position.y = lerp(_placeholder_body.position.y, target_y, minf(delta * 9.0, 1.0))
	if _placeholder_head != null:
		_placeholder_head.rotation.x = sin(_time * frequency * 0.5) * (0.04 if moving else 0.015)


func _read_movement_input() -> Vector2:
	# Arrow keys use Godot's built-in UI actions; WASD is added for desktop testing.
	var value := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A):
		value.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		value.x += 1.0
	if Input.is_key_pressed(KEY_W):
		value.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		value.y += 1.0
	return value.limit_length(1.0)


func _update_facing(direction: Vector3, delta: float) -> void:
	if direction.length_squared() < 0.0025:
		return
	var desired_yaw := atan2(-direction.x, -direction.z) + deg_to_rad(model_yaw_offset_degrees)
	model_anchor.rotation.y = lerp_angle(model_anchor.rotation.y, desired_yaw, minf(turn_speed * delta, 1.0))


func _update_animation() -> void:
	if _animation_player == null:
		return

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var state := "idle"
	if not is_on_floor():
		state = "jump" if velocity.y > 0.0 else "fall"
	elif horizontal_speed > move_speed * 0.72:
		state = "run"
	elif horizontal_speed > 0.15:
		state = "walk"

	var clip := _resolve_clip(state)
	if clip.is_empty():
		clip = _resolve_clip("idle")
	if clip.is_empty() or clip == _current_animation:
		return

	var clip_resource := _animation_player.get_animation(clip)
	if state in ["idle", "walk", "run", "jump", "fall"] and clip_resource != null:
		clip_resource.loop_mode = Animation.LOOP_LINEAR

	var playback_speed := 1.0
	if state == "run":
		playback_speed = 1.15
	_animation_player.play(clip, 0.14, playback_speed)
	_current_animation = clip


func _resolve_clip(state: String) -> String:
	if _animation_player == null:
		return ""
	var candidates: Array = CLIP_CANDIDATES.get(state, [])
	for candidate in candidates:
		if _animation_player.has_animation(candidate):
			return candidate
	return ""


func load_character_glb(path: String) -> bool:
	## Loads a packaged GLB from res:// or a user-imported GLB from user://.
	## Do this in the character workshop/menu, not during active gameplay.
	if path.get_extension().to_lower() != "glb":
		push_warning("Juntos: solo se admiten archivos .glb para personajes.")
		return false

	var model_root: Node3D
	if path.begins_with("res://"):
		var packed_scene := ResourceLoader.load(path) as PackedScene
		if packed_scene == null:
			push_warning("Juntos: no se pudo cargar el GLB empaquetado: " + path)
			return false
		model_root = packed_scene.instantiate() as Node3D
	elif path.begins_with("user://"):
		if not FileAccess.file_exists(path):
			push_warning("Juntos: no existe el archivo del personaje: " + path)
			return false

		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			push_warning("Juntos: no se pudo abrir el archivo GLB.")
			return false
		var file_size := file.get_length()
		file.close()
		const MAX_RUNTIME_GLB_BYTES := 15 * 1024 * 1024
		if file_size > MAX_RUNTIME_GLB_BYTES:
			push_warning("Juntos: el GLB supera el límite inicial de 15 MB.")
			return false

		var document := GLTFDocument.new()
		var gltf_state := GLTFState.new()
		var absolute_path := ProjectSettings.globalize_path(path)
		var error := document.append_from_file(absolute_path, gltf_state)
		if error != OK:
			push_warning("Juntos: error leyendo GLB: " + error_string(error))
			return false
		model_root = document.generate_scene(gltf_state) as Node3D
	else:
		push_warning("Juntos: usa una ruta res:// o user:// para el personaje.")
		return false

	if model_root == null:
		push_warning("Juntos: la raíz del GLB debe ser un Node3D.")
		return false

	_clear_model()
	model_root.scale = model_scale
	model_anchor.add_child(model_root)
	_active_model = model_root
	_animation_player = _find_animation_player(model_root)
	_current_animation = ""

	if _animation_player == null:
		push_warning("Juntos: el modelo se ha cargado, pero no contiene AnimationPlayer.")
	elif not _animation_player.has_animation("Idle") or not _animation_player.has_animation("Walk"):
		push_warning("Juntos: se recomienda incluir las animaciones Idle y Walk.")

	return true


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


func _clear_model() -> void:
	for child in model_anchor.get_children():
		child.queue_free()
	_active_model = null
	_animation_player = null
	_placeholder_body = null
	_placeholder_head = null
	_current_animation = ""


func _create_placeholder() -> void:
	_clear_model()

	var material := StandardMaterial3D.new()
	material.albedo_color = player_color
	material.roughness = 0.82

	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.34
	body_mesh.height = 1.45
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.material_override = material
	body.position = Vector3(0.0, 0.95, 0.0)
	model_anchor.add_child(body)
	_placeholder_body = body

	var head_material := StandardMaterial3D.new()
	head_material.albedo_color = player_color.lightened(0.22)
	head_material.roughness = 0.8
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.24
	head_mesh.height = 0.48
	var head := MeshInstance3D.new()
	head.mesh = head_mesh
	head.material_override = head_material
	head.position = Vector3(0.0, 1.82, 0.0)
	model_anchor.add_child(head)
	_placeholder_head = head
