extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")

var _rejected: bool = false
var _connected: bool = false

func _ready() -> void:
	_run_test()

func _run_test() -> void:
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	NetworkSession.connection_failed.connect(_on_rejected, CONNECT_ONE_SHOT)
	NetworkSession.connected_to_server.connect(_on_connected, CONNECT_ONE_SHOT)

	var result: Error = NetworkSession.join_online("ws://127.0.0.1:7778/game", "wrong-room-code")
	if result != OK:
		push_error("JUNTOS_AUTH_TEST: el cliente no pudo iniciar la conexión de prueba.")
		get_tree().quit(1)
		return

	await get_tree().create_timer(5.0).timeout
	if _connected or not _rejected:
		push_error("JUNTOS_AUTH_TEST: el servidor no rechazó el código privado incorrecto.")
		NetworkSession.shutdown(false)
		get_tree().quit(1)
		return

	print("JUNTOS_AUTH_TEST: PASS · código privado incorrecto rechazado.")
	NetworkSession.shutdown(false)
	await get_tree().create_timer(0.25).timeout
	get_tree().quit(0)

func _on_rejected() -> void:
	_rejected = true

func _on_connected() -> void:
	_connected = true
