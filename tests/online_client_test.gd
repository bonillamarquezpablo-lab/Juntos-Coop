extends Node

var _connected: bool = false
var _failed: bool = false
var _main: Node

func _ready() -> void:
	_main = get_parent()
	if not is_instance_valid(_main) or _main.name != "Main":
		push_error("JUNTOS_ONLINE_TEST: la escena de prueba debe conservar Main como raíz.")
		get_tree().quit(1)
		return
	_run_online_test()

func _run_online_test() -> void:
	NetworkSession.connected_to_server.connect(_on_connected, CONNECT_ONE_SHOT)
	NetworkSession.connection_failed.connect(_on_failed, CONNECT_ONE_SHOT)

	var result: Error = NetworkSession.join_online("ws://127.0.0.1:7778/game", "juntos-ci-room")
	if result != OK:
		push_error("JUNTOS_ONLINE_TEST: no se pudo iniciar el cliente (%d)." % result)
		get_tree().quit(1)
		return

	var timeout := get_tree().create_timer(15.0)
	while not _connected and not _failed and timeout.time_left > 0.0:
		await get_tree().process_frame
	if not _connected or _failed:
		push_error("JUNTOS_ONLINE_TEST: el cliente no se autenticó antes del timeout.")
		NetworkSession.shutdown(false)
		get_tree().quit(1)
		return

	var replication_timeout := get_tree().create_timer(10.0)
	var players: Dictionary = _main.get("players")
	while players.size() < 2 and replication_timeout.time_left > 0.0:
		await get_tree().process_frame
		players = _main.get("players")
	if players.size() != 2:
		push_error("JUNTOS_ONLINE_TEST: se esperaban dos avatares replicados y llegaron %d." % players.size())
		NetworkSession.shutdown(false)
		get_tree().quit(1)
		return
	if not is_instance_valid(_main.get("hud")):
		push_error("JUNTOS_ONLINE_TEST: el HUD de partida no se creó tras autenticar.")
		NetworkSession.shutdown(false)
		get_tree().quit(1)
		return

	print("JUNTOS_ONLINE_TEST: PASS · cliente autenticado y dos avatares replicados.")
	NetworkSession.shutdown(false)
	await get_tree().create_timer(0.25).timeout
	get_tree().quit(0)

func _on_connected() -> void:
	_connected = true

func _on_failed() -> void:
	_failed = true
