extends Node

var _connected: bool = false
var _failed: bool = false
var _main: Node

func _wait_for_online_test_barrier() -> bool:
	var barrier_directory := OS.get_environment("JUNTOS_TEST_BARRIER_DIR").strip_edges()
	var client_id := OS.get_environment("JUNTOS_TEST_CLIENT_ID").strip_edges()
	if barrier_directory.is_empty() or client_id.is_empty():
		# Standalone local runs do not have a shared CI barrier; retain a short
		# grace period so a second manually launched client can finish sampling.
		await get_tree().create_timer(5.0).timeout
		return true
	if client_id != "one" and client_id != "two":
		push_error("JUNTOS_ONLINE_TEST: identificador de cliente de barrera no válido.")
		return false

	var directory_error := DirAccess.make_dir_recursive_absolute(barrier_directory)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		push_error("JUNTOS_ONLINE_TEST: no se pudo crear la barrera entre clientes (%s)." % error_string(directory_error))
		return false

	var own_marker_path := barrier_directory.path_join("%s.done" % client_id)
	var own_marker := FileAccess.open(own_marker_path, FileAccess.WRITE)
	if own_marker == null:
		push_error("JUNTOS_ONLINE_TEST: no se pudo marcar el fin del cliente %s." % client_id)
		return false
	own_marker.store_string("JUNTOS_ONLINE_TEST_COMPLETE")
	own_marker.close()

	var other_id := "two" if client_id == "one" else "one"
	var other_marker_path := barrier_directory.path_join("%s.done" % other_id)
	var barrier_timeout := get_tree().create_timer(60.0)
	while not FileAccess.file_exists(other_marker_path) and barrier_timeout.time_left > 0.0:
		await get_tree().process_frame
	if not FileAccess.file_exists(other_marker_path):
		push_error("JUNTOS_ONLINE_TEST: el otro cliente no terminó antes del timeout de sincronización.")
		return false

	# Exercise the real recovery path: client one disconnects first while
	# client two remains connected to receive the solo-recovery state and the
	# MultiplayerSpawner despawn notification. The second client closes only
	# after the server has had time to process the first close handshake.
	if client_id == "two":
		await get_tree().create_timer(1.5).timeout
	return true

func _ready() -> void:
	_main = get_parent()
	if not is_instance_valid(_main) or _main.name != "Main":
		push_error("JUNTOS_ONLINE_TEST: la escena de prueba debe conservar Main como raíz.")
		get_tree().quit(1)
		return
	var world := _main.get_node_or_null("World") as WorldBuilder
	if not is_instance_valid(world):
		push_error("JUNTOS_ONLINE_TEST: no se pudo localizar el constructor del mundo.")
		get_tree().quit(1)
		return
	if not world.is_world_ready():
		await world.world_build_completed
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
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return

	var replication_timeout := get_tree().create_timer(30.0)
	var players: Dictionary = _main.get("players")
	while players.size() < 2 and replication_timeout.time_left > 0.0:
		await get_tree().process_frame
		players = _main.get("players")
	if players.size() != 2:
		push_error("JUNTOS_ONLINE_TEST: se esperaban dos avatares replicados y llegaron %d." % players.size())
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return
	var hud: GameHUD = _main.get("hud")
	if not is_instance_valid(hud):
		push_error("JUNTOS_ONLINE_TEST: el HUD de partida no se creó tras autenticar.")
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return

	var local_peer_id := multiplayer.get_unique_id()
	var local_player: PlayerAvatar = players.get(local_peer_id)
	var remote_player: PlayerAvatar
	for peer_id: Variant in players.keys():
		if int(peer_id) != local_peer_id:
			remote_player = players[peer_id]
	if not is_instance_valid(local_player) or not is_instance_valid(remote_player):
		push_error("JUNTOS_ONLINE_TEST: no se pudo identificar el jugador local y el remoto.")
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return

	var remote_locomotion := remote_player.get_node_or_null("HumanoidLocomotion") as HumanoidLocomotion
	var remote_skeleton := remote_player.get_node_or_null("VisualRoot/ProceduralSkeleton") as Skeleton3D
	if not is_instance_valid(remote_locomotion) or not is_instance_valid(remote_skeleton):
		push_error("JUNTOS_ONLINE_TEST: el avatar remoto no construyó su rig y esqueleto.")
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return
	if remote_skeleton.get_bone_count() < 40:
		push_error("JUNTOS_ONLINE_TEST: el esqueleto remoto no contiene la jerarquía ósea ampliada.")
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return

	# The second peer can still receive the authoritative spawn snapshot
	# after both MultiplayerSpawner entries exist. Let that initial transform
	# settle before opening the one-second velocity measurement window.
	await get_tree().create_timer(0.75).timeout
	var local_start_z := local_player.position.z
	var remote_start_z := remote_player.position.z
	hud.move_vector = Vector2(0.65, -0.75)
	var remote_locomotion_seen := false
	var remote_facing_seen := false
	var expected_facing_yaw := atan2(-0.65, 0.75)
	var remote_visual := remote_player.get_node_or_null("VisualRoot") as Node3D
	if not is_instance_valid(remote_visual) or not remote_visual.is_inside_tree():
		push_error("JUNTOS_ONLINE_TEST: el nodo visual remoto no está en el árbol.")
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return
	var previous_rendered_position := remote_visual.global_position
	var previous_render_time_usec := Time.get_ticks_usec()
	var maximum_render_step := 0.0
	var maximum_render_speed := 0.0
	var maximum_frame_interval := 0.0
	var movement_window := get_tree().create_timer(1.0)
	while movement_window.time_left > 0.0:
		if not is_instance_valid(remote_player) or not remote_player.is_inside_tree() or not is_instance_valid(remote_visual) or not remote_visual.is_inside_tree():
			push_error("JUNTOS_ONLINE_TEST: el avatar remoto se desconectó durante la medición de movimiento.")
			await NetworkSession.shutdown_gracefully(false)
			get_tree().quit(1)
			return
		if remote_player.locomotion_speed > 0.5 and (remote_player.animation_state == &"Walk" or remote_player.animation_state == &"Run"):
			remote_locomotion_seen = true
		var replicated_yaw_error := absf(wrapf(remote_player.facing_yaw - expected_facing_yaw + PI, 0.0, TAU) - PI)
		var visual_yaw_error := absf(wrapf(remote_visual.rotation.y - remote_player.facing_yaw + PI, 0.0, TAU) - PI)
		if replicated_yaw_error < 0.35 and visual_yaw_error < 0.08:
			remote_facing_seen = true
		var sample_time_usec := Time.get_ticks_usec()
		var frame_interval := maxf(float(sample_time_usec - previous_render_time_usec) / 1000000.0, 0.001)
		var render_step := remote_visual.global_position.distance_to(previous_rendered_position)
		maximum_render_step = maxf(maximum_render_step, render_step)
		maximum_render_speed = maxf(maximum_render_speed, render_step / frame_interval)
		maximum_frame_interval = maxf(maximum_frame_interval, frame_interval)
		previous_rendered_position = remote_visual.global_position
		previous_render_time_usec = sample_time_usec
		await get_tree().process_frame
	hud.move_vector = Vector2.ZERO
	if not remote_locomotion_seen:
		push_error("JUNTOS_ONLINE_TEST: la velocidad y el estado de locomoción no se replicaron al otro cliente.")
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return
	if not remote_facing_seen:
		push_error("JUNTOS_ONLINE_TEST: la orientación del avatar remoto no siguió la dirección de movimiento.")
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return
	var maximum_allowed_render_speed := PlayerAvatar.RUN_SPEED * 1.50
	if maximum_render_speed > maximum_allowed_render_speed:
		push_error(
			"JUNTOS_ONLINE_TEST: velocidad visual excesiva %.2f m/s (máximo %.2f m/s; paso %.3f m; intervalo %.3f s)."
			% [maximum_render_speed, maximum_allowed_render_speed, maximum_render_step, maximum_frame_interval]
		)
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return

	# Hit reaction is an additive replicated layer. It must not replace the
	# remote player's real movement state (Jump/Fall/Walk/Run).
	local_player.hit_reaction_weight = 0.95
	local_player.hit_reaction_side = -1.0
	var hit_sync_window := get_tree().create_timer(0.55)
	var remote_hit_seen := false
	while hit_sync_window.time_left > 0.0:
		if not is_instance_valid(remote_player) or not remote_player.is_inside_tree() or not is_instance_valid(remote_locomotion) or not remote_locomotion.is_inside_tree():
			push_error("JUNTOS_ONLINE_TEST: el avatar remoto se desconectó durante la sincronización de animación.")
			await NetworkSession.shutdown_gracefully(false)
			get_tree().quit(1)
			return
		if remote_player.hit_reaction_weight > 0.25 and float(remote_locomotion.get("_hit_amount")) > 0.20:
			remote_hit_seen = true
		await get_tree().process_frame
	local_player.hit_reaction_weight = 0.0
	if not is_instance_valid(remote_player) or not remote_player.is_inside_tree() or not is_instance_valid(remote_locomotion) or not remote_locomotion.is_inside_tree():
		push_error("JUNTOS_ONLINE_TEST: el avatar remoto se desconectó al terminar la sincronización de animación.")
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return
	if not remote_hit_seen:
		push_error("JUNTOS_ONLINE_TEST: la reacción al daño no se replicó como capa de animación.")
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return
	if remote_player.animation_state == &"Hit":
		push_error("JUNTOS_ONLINE_TEST: Hit no debe sustituir el estado real de locomoción.")
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return

	# Keep both test clients alive so each can finish its movement and receive
	# the other client's final authoritative transform before either disconnects.
	await get_tree().create_timer(5.0).timeout
	if not is_instance_valid(local_player) or not is_instance_valid(remote_player):
		push_error("JUNTOS_ONLINE_TEST: un avatar se desconectó durante la prueba de movimiento.")
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return
	var local_moved := absf(local_player.position.z - local_start_z)
	var remote_moved := absf(remote_player.position.z - remote_start_z)
	if local_moved < 0.5 or remote_moved < 0.5:
		push_error("JUNTOS_ONLINE_TEST: movimiento no replicado (local %.2f m, remoto %.2f m)." % [local_moved, remote_moved])
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return

	var barrier_ready := await _wait_for_online_test_barrier()
	if not barrier_ready:
		await NetworkSession.shutdown_gracefully(false)
		get_tree().quit(1)
		return

	print("JUNTOS_ONLINE_TEST: PASS · código válido, dos avatares y movimiento remoto replicado (local %.2f m, remoto %.2f m)." % [local_moved, remote_moved])
	await NetworkSession.shutdown_gracefully(false)
	print("JUNTOS_NETWORK_CLOSE: PASS")
	get_tree().quit(0)

func _on_connected() -> void:
	_connected = true

func _on_failed() -> void:
	_failed = true
