extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const PERFORMANCE_MONITOR_SCRIPT = preload("res://scripts/core/performance_monitor.gd")
const JOYSTICK_SCRIPT = preload("res://scripts/ui/virtual_joystick.gd")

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

	var joystick_layer := CanvasLayer.new()
	main.add_child(joystick_layer)
	var joystick: Control = JOYSTICK_SCRIPT.new()
	joystick_layer.add_child(joystick)
	joystick.size = Vector2(164.0, 164.0)
	var joystick_center := joystick.size * 0.5
	var joystick_radius := minf(joystick.size.x, joystick.size.y) * 0.36
	joystick.call("_update_from_position", joystick_center)
	var joystick_value: Vector2 = joystick.get("value")
	_expect(joystick_value.is_zero_approx(), "El centro del joystick no debe generar movimiento.")
	joystick.call("_update_from_position", joystick_center + Vector2(joystick_radius * 0.05, 0.0))
	joystick_value = joystick.get("value")
	_expect(joystick_value.is_zero_approx(), "La zona muerta debe filtrar pequeños movimientos involuntarios.")
	joystick.call("_update_from_position", joystick_center + Vector2(joystick_radius * 0.60, 0.0))
	joystick_value = joystick.get("value")
	_expect(joystick_value.x > 0.45 and absf(joystick_value.y) < 0.01, "El joystick debe conservar la dirección y dosificar el recorrido.")
	joystick.call("_update_from_position", joystick_center + Vector2(joystick_radius * 2.0, 0.0))
	joystick_value = joystick.get("value")
	_expect(absf(joystick_value.length() - 1.0) < 0.001, "El joystick debe limitar la salida al máximo sin exceder la unidad.")
	joystick.call("_update_from_position", joystick_center + Vector2(joystick_radius * 2.0, -joystick_radius * 2.0))
	joystick_value = joystick.get("value")
	_expect(absf(joystick_value.length() - 1.0) < 0.001 and joystick_value.x > 0.0 and joystick_value.y < 0.0, "La diagonal debe normalizarse sin perder dirección.")

	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 4
	touch_down.pressed = true
	touch_down.position = joystick_center + Vector2(joystick_radius * 0.7, 0.0)
	joystick.call("_gui_input", touch_down)
	_expect(int(joystick.get("_touch_index")) == 4, "El joystick debe capturar el primer dedo que lo toca.")
	var second_touch := InputEventScreenTouch.new()
	second_touch.index = 8
	second_touch.pressed = true
	second_touch.position = joystick_center + Vector2(0.0, -joystick_radius)
	joystick.call("_gui_input", second_touch)
	_expect(int(joystick.get("_touch_index")) == 4, "Un segundo dedo no debe robar el control del joystick.")
	var touch_drag := InputEventScreenDrag.new()
	touch_drag.index = 4
	touch_drag.position = joystick_center + Vector2(0.0, -joystick_radius * 2.0)
	joystick.call("_gui_input", touch_drag)
	joystick_value = joystick.get("value")
	_expect(joystick_value.y < -0.99, "El arrastre del dedo activo debe actualizar la dirección hasta el límite.")
	var unrelated_release := InputEventScreenTouch.new()
	unrelated_release.index = 8
	unrelated_release.pressed = false
	joystick.call("_gui_input", unrelated_release)
	_expect(int(joystick.get("_touch_index")) == 4, "Soltar otro dedo no debe liberar el joystick.")
	var touch_release := InputEventScreenTouch.new()
	touch_release.index = 4
	touch_release.pressed = false
	joystick.call("_gui_input", touch_release)
	joystick_value = joystick.get("value")
	_expect(int(joystick.get("_touch_index")) == -1 and joystick_value.is_zero_approx(), "Al levantar el dedo el joystick debe volver inmediatamente al centro.")
	var canceled_touch := InputEventScreenTouch.new()
	canceled_touch.index = 9
	canceled_touch.pressed = true
	canceled_touch.position = joystick_center + Vector2(joystick_radius, 0.0)
	joystick.call("_gui_input", canceled_touch)
	canceled_touch.pressed = false
	canceled_touch.canceled = true
	joystick.call("_gui_input", canceled_touch)
	joystick_value = joystick.get("value")
	_expect(int(joystick.get("_touch_index")) == -1 and joystick_value.is_zero_approx(), "Un toque cancelado debe liberar la dirección para evitar movimiento atascado.")
	joystick.call("_release_all_inputs")
	joystick_layer.queue_free()

	main.call("_start_solo")
	_expect(bool(main.get("_game_started")), "El modo práctica debe iniciar la partida.")
	_expect(is_instance_valid(main.get("local_player")), "El modo práctica debe crear el jugador local.")
	_expect(is_instance_valid(main.get("hud")), "El modo práctica debe crear el HUD.")

	var player: Node = main.get("local_player")
	_expect(player.get_node_or_null("HumanoidLocomotion") != null, "El avatar debe cargar el controlador de locomoción procedural.")
	_expect(player.get_node_or_null("VisualRoot/Pelvis/LeftHip/LeftKnee/LeftAnkle") != null, "La pierna debe contener cadera, rodilla y tobillo articulados.")
	_expect(player.get_node_or_null("VisualRoot/Pelvis/RightHip/RightKnee/RightAnkle") != null, "La segunda pierna debe contener la cadena articulada completa.")
	_expect(player.get_node_or_null("VisualRoot/Pelvis/TorsoPivot/LeftShoulder/LeftElbow") != null, "El brazo debe contener hombro y codo articulados.")
	_expect(player.get_node_or_null("VisualRoot/Pelvis/TorsoPivot/RightShoulder/RightElbow") != null, "El segundo brazo debe contener hombro y codo articulados.")
	var locomotion: Node = player.get_node("HumanoidLocomotion")
	var left_hip: Node3D = player.get_node("VisualRoot/Pelvis/LeftHip")
	var left_ankle: Node3D = player.get_node("VisualRoot/Pelvis/LeftHip/LeftKnee/LeftAnkle")
	var right_ankle: Node3D = player.get_node("VisualRoot/Pelvis/RightHip/RightKnee/RightAnkle")
	var torso: Node3D = player.get_node("VisualRoot/Pelvis/TorsoPivot")
	locomotion.call("update_motion", 0.1, 5.8, &"Run", 0.0)
	_expect(absf(left_hip.rotation.x) > 0.05, "La locomoción debe resolver una zancada visible al correr.")
	_expect(left_ankle.global_position.y > player.global_position.y + 0.13, "El pie en balanceo debe elevarse sobre el plano de contacto.")
	_expect(absf((right_ankle.global_position.y - player.global_position.y) - 0.13) < 0.05, "El pie opuesto debe mantenerse apoyado durante la fase de balanceo.")
	locomotion.call("update_motion", 0.1, 5.8, &"Run", 0.8)
	_expect(absf(torso.rotation.z) > 0.04, "El torso debe compensar visualmente un giro rápido.")
	player.set("facing_yaw", 0.8)
	player.call("_process", 0.016)
	var visual_root: Node3D = player.get_node("VisualRoot")
	_expect(absf(wrapf(visual_root.rotation.y - 0.8 + PI, 0.0, TAU) - PI) < 0.01, "El rig visual debe aplicar la orientación replicada.")
	# A sudden stop must add a controlled knee bend and backward torso counterbalance.
	locomotion.call("update_motion", 0.016, 0.0, &"Walk", 0.8)
	locomotion.call("update_motion", 0.016, 0.0, &"Walk", 0.8)
	_expect(torso.rotation.x > -0.08, "La frenada debe contrarrestar la inercia inclinando el torso hacia atrás.")

	# When movement stops, both feet must settle back onto the support plane.
	for _frame_index in range(24):
		locomotion.call("update_motion", 0.05, 0.0, &"Idle", 0.8)
	var left_contact_height: float = left_ankle.global_position.y - player.global_position.y
	var right_contact_height: float = right_ankle.global_position.y - player.global_position.y
	_expect(absf(left_contact_height - 0.13) < 0.04, "El pie izquierdo debe volver al plano del suelo al detenerse.")
	_expect(absf(right_contact_height - 0.13) < 0.04, "El pie derecho debe volver al plano del suelo al detenerse.")

	locomotion.call("notify_landing")
	locomotion.call("update_motion", 0.1, 0.0, &"Land", 0.8)
	var pelvis: Node3D = player.get_node("VisualRoot/Pelvis")
	_expect(pelvis.position.y < 0.92, "El aterrizaje debe producir una compresión corporal amortiguada.")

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
