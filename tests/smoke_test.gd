extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const PERFORMANCE_MONITOR_SCRIPT = preload("res://scripts/core/performance_monitor.gd")

var _failed: bool = false

func _ready() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	_expect(NetworkSession.join_host("esto-no-es-una-ip") == ERR_INVALID_PARAMETER, "La sesión debe rechazar IP inválidas antes de intentar conectar.")
	_expect(NetworkSession.join_host("999.0.0.1") == ERR_INVALID_PARAMETER, "La sesión debe rechazar octetos IPv4 fuera de rango.")
	_expect(NetworkSession.join_host("192.168.1") == ERR_INVALID_PARAMETER, "La sesión debe exigir cuatro octetos IPv4.")
	_expect(NetworkSession.join_online("https://servidor.example/game", "abcdef") == ERR_INVALID_PARAMETER, "La conexión online debe rechazar esquemas HTTP.")
	_expect(NetworkSession.join_online("wss://servidor.example/game", "12345") == ERR_INVALID_PARAMETER, "La conexión online debe rechazar códigos privados demasiado cortos.")
	_expect(NetworkSession.join_online("ws://servidor.example/game", "abcdef") == ERR_INVALID_PARAMETER, "La conexión online pública debe exigir TLS mediante wss://.")
	_expect(NetworkSession.LAN_PORT == 7777, "El puerto de la sesión LAN debe mantenerse estable.")
	_expect(NetworkSession.start_host() == OK, "La sesión LAN debe poder abrir un anfitrión ENet.")
	_expect(NetworkSession.is_active() and NetworkSession.is_host(), "El anfitrión debe quedar marcado como sesión activa.")
	NetworkSession.shutdown(false)
	_expect(not NetworkSession.is_active(), "Cerrar la sesión debe liberar el peer de red.")

	var main := MAIN_SCENE.instantiate()
	get_tree().root.add_child(main)

	_expect(main.get_node_or_null("World") != null, "La escena principal debe crear el mundo.")
	_expect(main.get_node_or_null("PlayerSpawner") != null, "La escena principal debe crear el spawner.")
	_expect(is_instance_valid(main.get("menu")), "El menú principal debe estar disponible.")

	var world: Node = main.get_node("World")
	main.call("apply_game_snapshot", true, PackedInt32Array([0, 2]), false)
	_expect(bool(main.get("_gate_open")), "El snapshot debe restaurar el estado de la puerta.")
	_expect(int(world.call("get_visible_hearts")) == 1, "El snapshot debe restaurar los coleccionables ya encontrados.")
	main.call("apply_game_snapshot", false, PackedInt32Array(), false)
	_expect(not bool(main.get("_gate_open")), "Un snapshot nuevo debe poder cerrar la puerta.")
	_expect(int(world.call("get_visible_hearts")) == 3, "Un snapshot vacío debe restaurar los tres coleccionables.")
	var hearts: Array = world.get("heart_nodes")
	_expect(hearts.size() == 3, "El recorrido debe crear los tres coleccionables.")
	world.call("set_heart_collected", 0)
	world.call("reset_collectibles")
	_expect(int(world.call("get_visible_hearts")) == 3, "Restablecer una sesión debe recuperar todos los coleccionables.")
	_expect(is_instance_valid(world.get("moving_bar")), "El obstáculo móvil debe existir.")
	_expect(is_instance_valid(world.get("gate_body")), "La puerta cooperativa debe existir.")
	_expect(main.get_node_or_null("World/ForestTrunks") != null, "El escenario debe crear troncos instanciados.")
	_expect(main.get_node_or_null("World/ForestCanopies") != null, "El escenario debe crear copas de árboles instanciadas.")
	_expect(main.get_node_or_null("World/PathsideRocks") != null, "El escenario debe crear rocas decorativas.")
	_expect(main.get_node_or_null("World/LanternCaps") != null, "Los faroles deben usar una instancia agrupada para reducir draw calls.")

	main.call("_start_solo")
	_expect(bool(main.get("_game_started")), "El modo práctica debe iniciar la partida.")
	_expect(is_instance_valid(main.get("local_player")), "El modo práctica debe crear el jugador local.")
	_expect(is_instance_valid(main.get("hud")), "El modo práctica debe crear el HUD.")
	var hud: GameHUD = main.get("hud")
	var joystick: Control = hud.find_child("VirtualJoystick", true, false) as Control
	_expect(is_instance_valid(joystick), "El HUD debe exponer el joystick táctil.")
	if is_instance_valid(joystick):
		var center: Vector2 = joystick.get_global_transform_with_canvas() * (joystick.size * 0.5)
		var touch := InputEventScreenTouch.new()
		touch.index = 41
		touch.pressed = true
		touch.position = center + Vector2(48.0, 0.0)
		joystick.call("_input", touch)
		_expect(float(joystick.get("value").x) > 0.1, "El joystick debe convertir un toque de pantalla en movimiento local.")
		var second_finger := InputEventScreenTouch.new()
		second_finger.index = 42
		second_finger.pressed = true
		second_finger.position = center + Vector2(220.0, 0.0)
		joystick.call("_input", second_finger)
		var drag := InputEventScreenDrag.new()
		drag.index = 41
		drag.position = center + Vector2(0.0, -48.0)
		joystick.call("_input", drag)
		_expect(float(joystick.get("value").y) < -0.1, "El joystick debe seguir el dedo fuera del punto inicial sin perder el control.")
		var release := InputEventScreenTouch.new()
		release.index = 41
		release.pressed = false
		release.position = center
		joystick.call("_input", release)
		_expect(joystick.get("value") == Vector2.ZERO, "El joystick debe volver al centro al soltar el dedo.")
	var avatar_for_jump: Node = main.get("local_player")
	avatar_for_jump.call("request_jump")
	_expect(float(avatar_for_jump.get("_jump_buffer_remaining")) > 0.0, "SALTAR debe guardar la pulsación para ejecutarla al tocar el suelo.")


	var player: Node = main.get("local_player")
	_expect(player.get_node_or_null("VisualRoot/ArmLeftPivot") != null, "El avatar temporal debe tener brazo articulado.")
	_expect(player.get_node_or_null("VisualRoot/LegLeftPivot") != null, "El avatar temporal debe tener pierna articulada.")
	_expect(player.get_node_or_null("AnimationPlayer") != null, "El avatar temporal debe tener reproductor de animaciones.")

	var monitor = PERFORMANCE_MONITOR_SCRIPT.new()
	monitor.record_frame(0.010)
	monitor.record_frame(0.020)
	monitor.record_frame(0.030)
	var snapshot: Dictionary = monitor.get_snapshot()
	_expect(int(snapshot["sample_count"]) == 3, "El monitor debe conservar las muestras.")
	_expect(absf(float(snapshot["frame_ms_avg"]) - 20.0) < 0.01, "La media de frame time debe calcularse correctamente.")
	_expect(absf(float(snapshot["frame_ms_p95"]) - 30.0) < 0.01, "El P95 debe calcularse correctamente.")
	monitor.reset()
	_expect(int(monitor.get_snapshot()["sample_count"]) == 0, "Reiniciar la telemetría debe descartar las muestras anteriores.")
	monitor.free()

	main.free()
	if _failed:
		push_error("JUNTOS_SMOKE_TEST: FAIL")
		get_tree().quit(1)
	else:
		print("JUNTOS_SMOKE_TEST: PASS")
		get_tree().quit(0)

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failed = true
	push_error("JUNTOS_SMOKE_TEST: " + message)
