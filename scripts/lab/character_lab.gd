extends Node3D

@onready var player: PlayerAvatar = $Player
@onready var camera: Camera3D = $Camera3D
@onready var status_label: Label = $HUD/Panel/VBox/Status


func _ready() -> void:
	camera.current = true
	status_label.text = "Personaje provisional activo. Añade un GLB desde el Inspector para probar tu modelo."


func _process(delta: float) -> void:
	var target := player.global_position + Vector3(0.0, 1.15, 0.0)
	var camera_target := target + Vector3(0.0, 3.2, 6.2)
	camera.global_position = camera.global_position.lerp(camera_target, minf(delta * 5.5, 1.0))
	camera.look_at(target, Vector3.UP)
