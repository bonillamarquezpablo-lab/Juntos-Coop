extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const PERFORMANCE_MONITOR_SCRIPT = preload("res://scripts/core/performance_monitor.gd")

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var main := MAIN_SCENE.instantiate()
	root.add_child(main)
	await process_frame

	_expect(main.get_node_or_null("World") != null, "La escena principal debe crear el mundo.")
	_expect(main.get_node_or_null("PlayerSpawner") != null, "La escena principal debe crear el spawner.")
	_expect(is_instance_valid(main.get("menu")), "El menú principal debe estar disponible.")

	var world: Node = main.get_node("World")
	var hearts: Array = world.get("heart_nodes")
	_expect(hearts.size() == 3, "El recorrido debe crear los tres coleccionables.")
	_expect(is_instance_valid(world.get("moving_bar")), "El obstáculo móvil debe existir.")
	_expect(is_instance_valid(world.get("gate_body")), "La puerta cooperativa debe existir.")

	main.call("_start_solo")
	await process_frame
	_expect(bool(main.get("_game_started")), "El modo práctica debe iniciar la partida.")
	_expect(is_instance_valid(main.get("local_player")), "El modo práctica debe crear el jugador local.")
	_expect(is_instance_valid(main.get("hud")), "El modo práctica debe crear el HUD.")

	var monitor = PERFORMANCE_MONITOR_SCRIPT.new()
	monitor.record_frame(0.010)
	monitor.record_frame(0.020)
	monitor.record_frame(0.030)
	var snapshot: Dictionary = monitor.get_snapshot()
	_expect(int(snapshot["sample_count"]) == 3, "El monitor debe conservar las muestras.")
	_expect(absf(float(snapshot["frame_ms_avg"]) - 20.0) < 0.01, "La media de frame time debe calcularse correctamente.")
	_expect(absf(float(snapshot["frame_ms_p95"]) - 30.0) < 0.01, "El P95 debe calcularse correctamente.")
	monitor.free()

	main.queue_free()
	await process_frame
	if _failed:
		quit(1)
	else:
		print("JUNTOS_SMOKE_TEST: PASS")
		quit(0)

var _failed: bool = false

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failed = true
	push_error("JUNTOS_SMOKE_TEST: " + message)
