extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const PERFORMANCE_MONITOR_SCRIPT = preload("res://scripts/core/performance_monitor.gd")
const ZONE_LEVEL_CATALOG_SCRIPT = preload("res://scripts/core/zone_level_catalog.gd")

var _failed: bool = false

func _ready() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	_expect(int(ProjectSettings.get_setting("application/run/max_fps", 0)) >= 120, "El proyecto debe eliminar el límite global de 60 FPS y permitir hasta 120.")
	_expect(bool(ProjectSettings.get_setting("physics/common/physics_interpolation", false)), "El renderizado debe interpolar la física para suavizar 60 TPS en pantallas de 90/120 Hz.")
	_expect(MobilePerformanceProfile.get_target_fps() >= 60 and MobilePerformanceProfile.get_target_fps() <= 120, "El perfil móvil debe exponer un objetivo de FPS válido.")
	_expect(MobilePerformanceProfile.get_device_profile().has("actual_display_hz"), "El diagnóstico debe distinguir la frecuencia real de pantalla de la frecuencia solicitada.")

	# Procedural surface textures must be generated once, persisted to private
	# app storage, and reusable after the in-memory cache is cleared.
	var cache_key := "ci_surface_cache"
	var cache_path: String = WorldAssetCache.get_cache_file_path(cache_key)
	var cached_texture: Texture2D = WorldAssetCache.get_surface_texture(cache_key, Color("#e0dbc9"), 20261209, 0.22)
	_expect(is_instance_valid(cached_texture), "La caché debe crear la textura procedural del terreno.")
	if is_instance_valid(cached_texture):
		_expect(cached_texture.get_width() == 512 and cached_texture.get_height() == 512, "La textura cacheada debe conservar su resolución completa de 512 × 512.")
	_expect(FileAccess.file_exists(cache_path), "La textura generada debe persistir en el almacenamiento privado de la aplicación.")
	WorldAssetCache.clear_memory_cache()
	var disk_cached_texture: Texture2D = WorldAssetCache.get_surface_texture(cache_key, Color("#e0dbc9"), 20261209, 0.22)
	_expect(is_instance_valid(disk_cached_texture), "La textura debe poder recuperarse desde la caché del dispositivo tras limpiar la memoria.")
	_expect(int(WorldAssetCache.get_cache_report().get("disk_cache_hits", 0)) >= 1, "La segunda carga debe reutilizar la textura persistida en disco.")
	WorldAssetCache.clear_memory_cache()
	# The four biome surfaces are separate bundled assets, not a single beige
	# ground texture tinted differently. Validate each full-resolution import.
	for surface_key: String in ["forest_floor", "mountain_rock", "shore_sand", "cave_rock", "wood_bark"]:
		var surface_texture: Texture2D = WorldAssetCache.get_surface_texture(
			surface_key,
			Color("#808080"),
			20261220,
			0.4
		)
		_expect(is_instance_valid(surface_texture), "Debe incluirse la textura propia del bioma %s." % surface_key)
		if is_instance_valid(surface_texture):
			_expect(surface_texture.get_width() == 512 and surface_texture.get_height() == 512, "La textura del bioma %s debe conservar 512 × 512." % surface_key)
	WorldAssetCache.clear_memory_cache()

	# Inventory and objective services must support real session updates.
	InventoryService.clear()
	_expect(InventoryService.add_item(&"memory_fragment", 2) == 2, "El inventario debe añadir unidades de un objeto válido.")
	_expect(InventoryService.get_count(&"memory_fragment") == 2, "El inventario debe devolver la cantidad almacenada.")
	_expect(InventoryService.remove_item(&"memory_fragment", 1) == 1, "El inventario debe permitir consumir objetos.")
	_expect(InventoryService.remove_item(&"memory_fragment", 5) == 0, "El inventario nunca debe almacenar cantidades negativas.")
	InventoryService.clear()
	ObjectiveTracker.begin_level(true, 3)
	_expect(ObjectiveTracker.get_active_objective().get("id") == &"activate_gate", "El objetivo cooperativo inicial debe pedir activar la puerta.")
	ObjectiveTracker.set_completed(&"activate_gate", true)
	ObjectiveTracker.set_progress(&"collect_memories", 2)
	_expect(int(ObjectiveTracker.get_objective(&"collect_memories").get("progress", 0)) == 2, "El gestor de objetivos debe guardar el progreso de recogida.")
	ObjectiveTracker.restore_progress(3, true, true)
	_expect(ObjectiveTracker.get_active_objective().is_empty(), "La restauración de una sesión completada debe cerrar todos los objetivos.")
	ObjectiveTracker.reset()

	# World layout starts with five distinct zones and three level slots per zone.
	var zone_catalog: Array[Dictionary] = ZONE_LEVEL_CATALOG_SCRIPT.get_zones()
	_expect(zone_catalog.size() == 5, "La progresión debe organizar el mundo en cinco zonas.")
	_expect(ZONE_LEVEL_CATALOG_SCRIPT.get_total_level_slots() == 15, "Cada zona debe reservar tres espacios de nivel para futuras expediciones.")
	_expect(ZONE_LEVEL_CATALOG_SCRIPT.get_planned_level_count() == 12, "El catálogo debe conservar los doce niveles que todavía están en preparación.")
	_expect(ZONE_LEVEL_CATALOG_SCRIPT.get_available_levels().size() == 3, "El catálogo debe ofrecer el recorrido inicial, el puente de raíces y el paso del viento.")
	var initial_zone_level: Dictionary = ZONE_LEVEL_CATALOG_SCRIPT.get_level("camp", "forest_trial_01")
	_expect(String(initial_zone_level.get("status", "")) == "available" and String(initial_zone_level.get("scene", "")) == "res://scenes/main.tscn", "El catálogo debe conservar el nivel inicial realmente jugable.")
	var root_bridge_level: Dictionary = ZONE_LEVEL_CATALOG_SCRIPT.get_level("forest", "forest_root_bridge")
	_expect(String(root_bridge_level.get("status", "")) == "available" and String(root_bridge_level.get("scene", "")) == "res://scenes/main.tscn", "El puente de raíces debe figurar disponible solo cuando apunta a la escena jugable.")
	var mountain_level: Dictionary = ZONE_LEVEL_CATALOG_SCRIPT.get_level("mountains", "mountain_wind_pass")
	_expect(String(mountain_level.get("status", "")) == "available" and String(mountain_level.get("scene", "")) == "res://scenes/main.tscn", "El paso del viento debe figurar disponible en el catálogo de montaña.")
	var all_level_ids: Dictionary = {}
	for zone_entry: Dictionary in zone_catalog:
		var zone_levels: Array[Dictionary] = ZONE_LEVEL_CATALOG_SCRIPT.get_levels(String(zone_entry.get("id", "")))
		_expect(zone_levels.size() == 3, "Cada región debe tener tres espacios de nivel definidos.")
		for level_entry: Dictionary in zone_levels:
			var level_key := String(level_entry.get("id", ""))
			_expect(not level_key.is_empty() and not all_level_ids.has(level_key), "Los identificadores de nivel deben ser únicos.")
			all_level_ids[level_key] = true

	# Persistent profile lifecycle: new run, checkpoint, collectible, elapsed time,
	# completion record and bounded settings must all survive ConfigFile saves.
	# Keep the menu regression deterministic even when a developer's profile
	# contains a previously saved run.
	GameProfile.clear_level_progress("forest_root_bridge")
	GameProfile.clear_level_progress(GameProfile.DEFAULT_LEVEL_ID)
	GameProfile.begin_new_run("forest_root_bridge")
	_expect(GameProfile.get_resumable_level_id() == "forest_root_bridge", "El perfil debe permitir continuar el nuevo nivel si es la última expedición pendiente.")
	GameProfile.begin_new_run(GameProfile.DEFAULT_LEVEL_ID)
	_expect(GameProfile.get_resumable_level_id() == GameProfile.DEFAULT_LEVEL_ID, "El perfil debe actualizar el botón Continuar al último nivel iniciado.")
	GameProfile.clear_level_progress("forest_root_bridge")
	GameProfile.clear_level_progress(GameProfile.DEFAULT_LEVEL_ID)
	var profile_test_id := "ci_profile_lifecycle"
	GameProfile.clear_level_progress(profile_test_id)
	GameProfile.begin_new_run(profile_test_id)
	_expect(GameProfile.has_saved_run(profile_test_id), "El perfil debe permitir continuar una partida iniciada.")
	var saved_checkpoint := Vector3(1.0, 0.0, -18.0)
	_expect(GameProfile.record_checkpoint(1, saved_checkpoint, profile_test_id), "El perfil debe guardar el primer punto de control.")
	_expect(not GameProfile.record_checkpoint(1, saved_checkpoint, profile_test_id), "El mismo punto de control no debe guardarse repetidamente.")
	_expect(GameProfile.get_checkpoint_position(profile_test_id) == saved_checkpoint, "El perfil debe recuperar la posición del punto de control.")
	_expect(GameProfile.record_collectible(2, profile_test_id), "El perfil debe guardar un coleccionable.")
	_expect(GameProfile.record_item_pickup(1, profile_test_id), "El perfil debe guardar un objeto recogido.")
	GameProfile.begin_new_run(profile_test_id)
	_expect(GameProfile.get_inventory_snapshot(profile_test_id).is_empty(), "Una partida nueva debe vaciar el inventario persistido.")
	_expect(GameProfile.get_collected_pickup_ids(profile_test_id).is_empty(), "Una partida nueva debe reponer los objetos del escenario.")
	GameProfile.record_item_pickup(1, profile_test_id)
	_expect(GameProfile.get_collected_pickup_ids(profile_test_id).has(1), "El perfil debe restaurar los objetos ya recogidos.")
	GameProfile.set_inventory_item_count(&"healing_herb", 1, profile_test_id)
	_expect(int(GameProfile.get_inventory_snapshot(profile_test_id).get("healing_herb", 0)) == 1, "El inventario debe persistir los objetos del nivel.")
	_expect(GameProfile.record_score_pickup(3, 10, profile_test_id) == 10, "Recoger una ficha debe sumar diez puntos al marcador persistente.")
	_expect(GameProfile.get_collected_score_pickup_ids(profile_test_id).has(3), "El perfil debe recordar qué fichas de puntuación ya se recogieron.")
	_expect(GameProfile.record_score_pickup(3, 10, profile_test_id) == 10, "Una ficha ya recogida no debe volver a sumar puntos.")
	_expect(GameProfile.record_world_discovery("camp_compass"), "El perfil debe registrar un descubrimiento del mundo.")
	_expect(not GameProfile.record_world_discovery("camp_compass"), "Un lugar descubierto no debe volver a registrarse.")
	_expect(GameProfile.get_world_discoveries().has("camp_compass"), "El perfil debe devolver la lista de lugares descubiertos.")
	GameProfile.restore_score_state(30, [1, 4], profile_test_id)
	_expect(GameProfile.get_score_points(profile_test_id) == 30 and GameProfile.get_collected_score_pickup_ids(profile_test_id).size() == 2, "El perfil debe restaurar el marcador y las fichas recogidas al continuar.")
	_expect(GameProfile.record_collectible(2, profile_test_id), "El nuevo recorrido debe permitir volver a recoger los recuerdos.")
	_expect(not GameProfile.record_collectible(2, profile_test_id), "El perfil no debe duplicar coleccionables.")
	GameProfile.save_elapsed_seconds(45.0, profile_test_id)
	GameProfile.save_profile()
	GameProfile.load_profile()
	_expect(absf(GameProfile.get_elapsed_seconds(profile_test_id) - 45.0) < 0.01, "El tiempo de una partida debe recuperarse al volver a cargar el archivo de perfil.")
	_expect(GameProfile.get_world_discoveries().has("camp_compass"), "Los descubrimientos deben sobrevivir al cierre y recarga del perfil.")
	GameProfile.begin_new_run(profile_test_id)
	_expect(GameProfile.get_world_discoveries().has("camp_compass"), "Una nueva partida no debe borrar el progreso global de exploración.")
	_expect(absf(GameProfile.get_elapsed_seconds(profile_test_id)) < 0.01, "Una partida nueva debe reiniciar el cronómetro propio del nivel.")
	var completion: Dictionary = GameProfile.complete_level(38.0, 1, profile_test_id)
	_expect(bool(completion.get("completed", false)), "Completar el nivel debe cerrar la partida guardada.")
	_expect(absf(float(completion.get("best_time_seconds", 0.0)) - 38.0) < 0.01, "El perfil debe conservar el mejor tiempo del nivel.")
	_expect(not GameProfile.has_saved_run(profile_test_id), "Una partida completada no debe ofrecerse como partida pendiente.")
	GameProfile.clear_level_progress(profile_test_id)
	GameProfile.clear_level_progress("forest_root_bridge")
	GameProfile.clear_level_progress(GameProfile.DEFAULT_LEVEL_ID)
	GameProfile.set_setting("movement_sensitivity", 2.0)
	GameProfile.set_setting("camera_response", 20.0)
	_expect(absf(float(GameProfile.get_setting("movement_sensitivity")) - 1.25) < 0.001, "La sensibilidad debe limitarse a un intervalo seguro.")
	_expect(absf(float(GameProfile.get_setting("camera_response")) - 14.0) < 0.001, "La respuesta de cámara debe limitarse a un intervalo seguro.")
	GameProfile.set_setting("movement_sensitivity", 1.0)
	GameProfile.set_setting("camera_response", 9.0)
	_expect(InputMap.has_action("move_left") and InputMap.has_action("move_right") and InputMap.has_action("move_up") and InputMap.has_action("move_down"), "El esquema de entrada debe exponer movimiento digital y analógico para mando.")
	_expect(InputMap.has_action("touch_move_left") and InputMap.has_action("touch_move_right") and InputMap.has_action("touch_move_up") and InputMap.has_action("touch_move_down"), "El joystick nativo debe disponer de cuatro acciones analógicas táctiles independientes.")
	_expect(InputMap.has_action("jump") and InputMap.has_action("sprint"), "El esquema de entrada debe separar salto y sprint como acciones.")
	_expect(InputMap.has_action("ui_left") and InputMap.has_action("ui_right") and InputMap.has_action("ui_up") and InputMap.has_action("ui_down"), "Los cursores del teclado deben seguir siendo compatibles.")
	_expect(InputMap.has_action("camera_left") and InputMap.has_action("camera_right") and InputMap.has_action("camera_up") and InputMap.has_action("camera_down"), "El esquema debe reservar el stick derecho para controlar la cámara.")
	_expect(InputMap.action_get_events("move_left").size() >= 3, "Mover a la izquierda debe aceptar teclado, stick izquierdo y cruceta.")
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
	_expect(multiplayer.multiplayer_peer is OfflineMultiplayerPeer, "Cerrar una sesión debe restaurar el peer offline para que la práctica individual pueda simular física.")

	var main := MAIN_SCENE.instantiate()
	get_tree().root.add_child(main)

	_expect(main.get_node_or_null("World") != null, "La escena principal debe crear el mundo.")
	_expect(main.get_node_or_null("PlayerSpawner") != null, "La escena principal debe crear el spawner.")
	_expect(is_instance_valid(main.get("menu")), "El menú principal debe estar disponible.")
	var world: WorldBuilder = main.get_node("World") as WorldBuilder
	var loading_menu: MainMenu = main.get("menu") as MainMenu
	if is_instance_valid(loading_menu):
		_expect(not loading_menu.visible, "El menú de inicio debe permanecer oculto mientras el mundo se está preparando.")
	if not world.is_world_ready():
		await world.world_build_completed
	_expect(world.is_world_ready(), "El mundo solo debe anunciarse como listo tras construir todas las regiones y la vegetación.")
	var animated_item_visuals: Array = world.get("_animated_item_visuals")
	var animated_score_visuals: Array = world.get("_animated_score_visuals")
	var animated_discovery_crystals: Array = world.get("_animated_discovery_crystals")
	_expect(animated_item_visuals.size() == world.item_pickups.size(), "Los efectos de objetos deben cachearse una sola vez al construir el mundo.")
	_expect(animated_score_visuals.size() == world.score_pickups.size(), "Las monedas animadas deben usar referencias cacheadas y no búsquedas por NodePath cada fotograma.")
	_expect(animated_discovery_crystals.size() == world.discovery_crystals.size(), "Los cristales de descubrimiento deben usar una lista de animación preconstruida.")
	if is_instance_valid(loading_menu):
		_expect(loading_menu.visible, "El menú debe aparecer después de completar la preparación del mundo.")
	_expect(AudioManager != null, "El gestor de sonido debe estar disponible como servicio global.")
	AudioManager.play_ui()
	_expect(AudioManager.get_node_or_null("GameSFX").stream is AudioStreamWAV, "La interfaz debe generar un sonido de confirmación ligero sin depender de recursos externos.")

	main.call("apply_game_snapshot", true, PackedInt32Array([0, 2]), false, 1, Vector3(0.0, 0.0, -32.0), 47.5)
	_expect(absf(float(main.get("_run_elapsed_seconds")) - 47.5) < 0.01, "El snapshot de sesión debe sincronizar el cronómetro autoritativo para el cliente.")
	_expect(bool(main.get("_gate_open")), "El snapshot debe restaurar el estado de la puerta.")
	_expect(int(world.call("get_visible_hearts")) == 1, "El snapshot debe restaurar los coleccionables ya encontrados.")
	_expect(InventoryService.get_count(&"memory_fragment") == 2, "El inventario debe reconstruirse a partir de los recuerdos sincronizados.")
	_expect(int(ObjectiveTracker.get_objective(&"collect_memories").get("progress", 0)) == 2, "El snapshot debe reconstruir el progreso del objetivo de recuerdos.")
	_expect(bool(ObjectiveTracker.get_objective(&"activate_gate").get("completed", false)), "El snapshot debe restaurar el objetivo de puerta abierta.")
	main.call("apply_score_pickup", 0, 10)
	_expect(int(main.get("_score_points")) == 10, "Recoger una ficha durante una partida debe sumar diez puntos.")
	_expect(not (world.get("score_pickups")[0] as Area3D).visible, "La ficha recogida debe desaparecer en la sesión.")
	main.call("apply_score_pickup", 0, 10)
	_expect(int(main.get("_score_points")) == 10, "Una ficha no puede volver a puntuar si ya se recogió.")
	main.call("apply_game_snapshot", false, PackedInt32Array(), false)
	_expect(not bool(main.get("_gate_open")), "Un snapshot nuevo debe poder cerrar la puerta.")
	_expect(int(world.call("get_visible_hearts")) == 3, "Un snapshot vacío debe restaurar los tres coleccionables.")
	_expect(InventoryService.get_count(&"memory_fragment") == 0, "Un snapshot vacío debe limpiar el inventario de recuerdos.")
	_expect(int(main.get("_score_points")) == 0, "Un snapshot de partida nueva debe restaurar un marcador vacío.")
	_expect(world.get_visible_score_pickups() == world.SCORE_PICKUP_POSITIONS.size(), "Un snapshot vacío debe reponer todas las fichas de puntuación.")

	# Disconnect recovery must keep the surviving player, inventory and collected
	# progress, and a delayed exit from the old avatar must not erase a rejoin.
	InventoryService.add_item(&"memory_fragment", 2)
	main.set("_collected_hearts", {0: true})
	var recovery_local := main.call("_spawn_player", 1) as PlayerAvatar
	main.add_child(recovery_local)
	var old_remote := main.call("_spawn_player", 2) as PlayerAvatar
	main.add_child(old_remote)
	old_remote.queue_free()
	var rejoined_remote := main.call("_spawn_player", 2) as PlayerAvatar
	main.add_child(rejoined_remote)
	await get_tree().process_frame
	var recovery_players: Dictionary = main.get("players")
	var recovery_hearts: Dictionary = main.get("_collected_hearts")
	_expect(
		recovery_players.get(2) == rejoined_remote,
		"A la reconexión no debe borrarse el avatar nuevo por la salida retrasada del anterior."
	)
	main.set("_gate_open", false)
	main.set("is_solo_mode", false)
	main.call("_on_peer_disconnected", 2)
	_expect(
		recovery_players.size() == 1
			and recovery_players.get(1) == recovery_local,
		"Al desconectarse el compañero debe permanecer el jugador local."
	)
	_expect(bool(main.get("is_solo_mode")) and bool(main.get("_gate_open")), "La partida debe pasar a recuperación individual y abrir la puerta cooperativa.")
	_expect(InventoryService.get_count(&"memory_fragment") == 2, "La desconexión no debe vaciar el inventario.")
	_expect(recovery_hearts.has(0), "La desconexión no debe borrar los recuerdos recogidos.")
	recovery_local.queue_free()
	await get_tree().process_frame
	recovery_players.clear()
	main.set("local_player", null)
	main.set("is_solo_mode", false)
	main.set("_gate_open", false)
	world.set_gate_open(false)
	InventoryService.clear()
	ObjectiveTracker.begin_level(true, world.HEART_POSITIONS.size())
	ObjectiveTracker.restore_progress(0, false, false)

	# Host migration restores the in-memory state onto the newly spawned owner.
	var migrated_probe := PlayerAvatar.new()
	main.add_child(migrated_probe)
	var migrated_position := Vector3(7.0, 0.0, -19.0)
	var migrated_velocity := Vector3(1.5, 0.0, -3.0)
	main.call("_restore_migrated_player", migrated_probe, {
		"position": migrated_position,
		"velocity": migrated_velocity,
		"facing_yaw": 1.1,
		"health": 65,
		"hit_reaction_weight": 0.35,
		"hit_reaction_side": -1.0
	})
	_expect(migrated_probe.global_position.distance_to(migrated_position) < 0.001, "La migración debe conservar la posición del jugador.")
	_expect(migrated_probe.velocity.distance_to(migrated_velocity) < 0.001, "La migración debe conservar su velocidad.")
	_expect(migrated_probe.health == 65 and absf(migrated_probe.facing_yaw - 1.1) < 0.001, "La migración debe conservar la salud y la orientación.")
	migrated_probe.queue_free()
	await get_tree().process_frame

	# A dedicated server must also enable solo recovery for its remaining peer,
	# and switch the session back to co-op when another player reconnects.
	_expect(NetworkSession.start_host() == OK, "La prueba de recuperación debe poder iniciar un anfitrión LAN temporal.")
	main.set("_dedicated_server", true)
	main.set("_run_timer_started", true)
	main.set("is_solo_mode", false)
	main.set("_gate_open", false)
	world.set_gate_open(false)
	var server_survivor := main.call("_spawn_player", 20) as PlayerAvatar
	main.add_child(server_survivor)
	var server_departed := main.call("_spawn_player", 21) as PlayerAvatar
	main.add_child(server_departed)
	main.call("_on_peer_disconnected", 21)
	_expect(
		bool(main.get("is_solo_mode")) and bool(main.get("_gate_open")),
		"El servidor dedicado debe activar la continuación individual cuando queda un jugador."
	)
	main.call("apply_solo_recovery_state")
	_expect(
		bool(main.get("is_solo_mode")) and bool(main.get("_gate_open")),
		"El cliente debe poder aplicar el aviso de recuperación enviado por el servidor."
	)
	main.call("_on_peer_connected", 22)
	_expect(
		not bool(main.get("is_solo_mode")),
		"El servidor debe recuperar el modo cooperativo cuando vuelve a entrar el compañero."
	)
	main.call("apply_coop_rejoin_state")
	_expect(
		not bool(main.get("is_solo_mode")),
		"El cliente debe poder aplicar el aviso de regreso al modo cooperativo."
	)
	server_survivor.queue_free()
	var dedicated_test_players: Dictionary = main.get("players")
	var server_rejoined: PlayerAvatar = dedicated_test_players.get(22) as PlayerAvatar
	if is_instance_valid(server_rejoined):
		server_rejoined.queue_free()
	await get_tree().process_frame
	dedicated_test_players.clear()
	NetworkSession.shutdown(false)
	main.set("_dedicated_server", false)
	main.set("_run_timer_started", false)
	main.set("is_solo_mode", false)
	main.set("_gate_open", false)
	world.set_gate_open(false)

	var hearts: Array = world.get("heart_nodes")
	_expect(hearts.size() == 3, "El recorrido debe crear los tres coleccionables.")
	world.call("set_heart_collected", 0)
	world.call("reset_collectibles")
	_expect(int(world.call("get_visible_hearts")) == 3, "Restablecer una sesión debe recuperar todos los coleccionables.")
	world.set_active_level("forest_root_bridge")
	await get_tree().process_frame
	_expect(world.get_active_level_id() == "forest_root_bridge", "El mundo debe poder activar el nivel del puente de raíces.")
	_expect(world.get_level_spawn_position("forest_root_bridge") == Vector3(-230.0, 0.0, -176.0), "El nuevo nivel debe comenzar en el sendero de entrada del bosque.")
	var forest_level_hearts: Array = world.get("heart_nodes")
	_expect(forest_level_hearts.size() == 3, "El nuevo nivel debe conservar los tres recuerdos.")
	if forest_level_hearts.size() == 3:
		_expect((forest_level_hearts[0] as MeshInstance3D).position == Vector3(-220.0, 1.05, -235.0), "El primer recuerdo debe estar en el sendero del bosque.")
		_expect((forest_level_hearts[1] as MeshInstance3D).position == Vector3(-205.0, 1.05, -300.0), "El segundo recuerdo debe estar sobre el puente de raíces.")
		_expect((forest_level_hearts[2] as MeshInstance3D).position == Vector3(-286.0, 1.05, -222.0), "El tercer recuerdo debe guiar hacia el manantial.")
	var active_finish := world.get_node_or_null("FinishTrigger") as Area3D
	_expect(is_instance_valid(active_finish) and active_finish.position == Vector3(-338.0, 1.25, -270.0), "La meta del nuevo nivel debe estar en el manantial oculto.")
	var forest_checkpoint := world.get_node_or_null("ForestBridgeCheckpointTrigger") as Area3D
	_expect(is_instance_valid(forest_checkpoint) and forest_checkpoint.monitoring, "El puente debe activar su punto de control en este nivel.")
	world.set_active_level("forest_trial_01")
	await get_tree().process_frame
	_expect(world.get_active_level_id() == "forest_trial_01", "El mundo debe poder restaurar el recorrido inicial.")
	_expect(is_instance_valid(active_finish) and active_finish.position == Vector3(0.0, 1.25, -54.0), "El recorrido inicial debe recuperar su meta original.")
	_expect(is_instance_valid(forest_checkpoint) and not forest_checkpoint.monitoring, "El punto de control del bosque no debe interferir en el nivel inicial.")
	var camp_station_catalog: Array[Dictionary] = world.get_camp_station_catalog()
	_expect(camp_station_catalog.size() == 4, "El campamento debe ofrecer expediciones, recuerdos, mercado y taller como servicios interactivos.")
	_expect(world.get_node_or_null("CampStation_expedition_board/InteractionArea") is Area3D, "El tablón del campamento debe tener un sensor de proximidad real.")
	_expect(world.get_node_or_null("CampStation_discovery_map/InteractionArea") is Area3D, "El mapa de recuerdos debe tener un sensor de proximidad real.")
	_expect(world.get_node_or_null("CampStation_market/InteractionArea") is Area3D, "El mercado debe tener un sensor de interacción real.")
	_expect(world.get_node_or_null("CampStation_workshop/InteractionArea") is Area3D, "El taller debe tener un sensor de interacción real.")
	_expect(world.get_node_or_null("CampMissionLodge/BuildingCollision") is StaticBody3D, "La casa de expediciones debe ser una estructura física.")
	_expect(world.get_node_or_null("CampWorkshop/BuildingCollision") is StaticBody3D, "El taller debe tener paredes con colisión.")
	_expect(world.get_node_or_null("CampMarketStall/MarketCollision") is StaticBody3D, "El puesto de mercado debe bloquear sus postes físicos.")
	var lodge_sign := world.get_node_or_null("CampMissionLodge/BuildingSignText") as Label3D
	_expect(is_instance_valid(lodge_sign), "La casa de expediciones debe tener un rótulo legible.")
	if is_instance_valid(lodge_sign):
		_expect(lodge_sign.position.z > 3.89, "El texto de la casa debe estar delante de la tabla y no oculto por ella.")
		_expect(lodge_sign.text.contains("\n"), "El rótulo largo de la casa debe distribuirse en dos líneas.")
	var expedition_sign := world.get_node_or_null("CampStation_expedition_board/StationTitle") as Label3D
	_expect(is_instance_valid(expedition_sign), "El tablón de expediciones debe tener un rótulo visible.")
	if is_instance_valid(expedition_sign):
		_expect(expedition_sign.font_size >= 30 and expedition_sign.font_size <= 34, "Los rótulos largos de estaciones deben ser legibles a distancia.")
		_expect(expedition_sign.pixel_size >= 0.007 and expedition_sign.billboard == BaseMaterial3D.BILLBOARD_DISABLED, "El rótulo debe permanecer integrado en el tablón y no flotar orientado a cámara.")
	_expect(world.get_node_or_null("CampMarketStall/MarketSign") is Label3D, "El mercado debe estar identificado visualmente.")
	_expect(world.get_node_or_null("CampPathToLodge") != null and world.get_node_or_null("CampPathToWorkshop") != null and world.get_node_or_null("CampPathToMarket") != null, "Los servicios del campamento deben conectarse mediante senderos visibles.")
	_expect(world.get_node_or_null("ForestRootBridge/BridgeDeckCollision") is CollisionShape3D, "El puente de raíces debe ser transitable y tener colisión en su tablero.")
	_expect(world.get_node_or_null("ForestRuinedArch/ArchCollision") is StaticBody3D, "El arco de las ruinas debe conservar colisión física en sus pilares.")
	_expect(world.get_node_or_null("ForestPathToRootBridge") != null and world.get_node_or_null("ForestPathToHiddenSpring") != null, "El bosque debe conectar los senderos secundarios con el puente y el manantial.")
	var discovery_catalog: Array[Dictionary] = world.get_discovery_catalog()
	_expect(discovery_catalog.size() == 15 and world.get_discovery_total() == 15, "El mundo debe contener quince lugares descubribles repartidos en cinco regiones.")
	var discovery_zone_counts: Dictionary = {}
	for discovery_site: Dictionary in discovery_catalog:
		var discovery_id := String(discovery_site.get("id", ""))
		var zone_id := String(discovery_site.get("zone_id", ""))
		discovery_zone_counts[zone_id] = int(discovery_zone_counts.get(zone_id, 0)) + 1
		_expect(world.get_node_or_null("Discovery_%s/DiscoveryArea" % discovery_id) is Area3D, "Cada lugar debe tener un activador de proximidad real.")
	_expect(discovery_zone_counts.size() == 5, "Los descubrimientos deben cubrir todas las regiones.")
	for zone_id: String in ["camp", "forest", "mountains", "coast", "depths"]:
		_expect(int(discovery_zone_counts.get(zone_id, 0)) == 3, "Cada región debe contener tres lugares por descubrir.")
	_expect(world.get_discovered_count() >= 1, "El mundo debe restaurar los descubrimientos que ya guarda el perfil.")
	var discovered_marker := world.get_node_or_null("Discovery_camp_compass") as Node3D
	var discovered_hint := discovered_marker.get_node_or_null("DiscoveryHint") as Label3D if is_instance_valid(discovered_marker) else null
	_expect(is_instance_valid(discovered_hint) and discovered_hint.text == "✓", "Un lugar recuperado del perfil debe mostrarse como descubierto.")
	_expect(is_instance_valid(world.get("moving_bar")), "El obstáculo móvil debe existir.")
	var moving_bar_body := world.get("moving_bar") as AnimatableBody3D
	var world_physics_was_enabled := world.is_physics_processing()
	# Sample the deterministic target independently from the render-interpolated
	# pose exposed by an AnimatableBody3D between physics ticks.
	world.set_physics_process(false)
	world.set("_obstacle_phase", 0.0)
	var expected_swing_pose: Vector3 = world.call("_advance_swing_obstacle", 0.5)
	var sampled_phase := float(world.get("_obstacle_phase"))
	var solved_swing_pose: Vector3 = world.call("_swing_pose_for_phase", sampled_phase)
	_expect(absf(expected_swing_pose.z) > 0.10 and absf(expected_swing_pose.z) <= 0.46, "La trayectoria del péndulo debe calcular una oscilación vertical limitada y visible.")
	_expect(absf(sampled_phase - 0.775) < 0.001, "El péndulo debe avanzar según el delta físico, no según la frecuencia de renderizado.")
	_expect(expected_swing_pose.is_equal_approx(solved_swing_pose), "El cuerpo móvil debe recibir la pose calculada para su fase física.")
	_expect(moving_bar_body.sync_to_physics and moving_bar_body.collision_mask == PhysicsLayers.PLAYER, "La barra animable debe sincronizarse con física y mantener contacto con jugadores.")
	world.set_physics_process(world_physics_was_enabled)
	var sun := world.get_node_or_null("Sun") as DirectionalLight3D
	_expect(is_instance_valid(sun), "El mundo debe tener luz direccional.")
	_expect(absf(float(world.call("get_environment_refresh_interval")) - 0.5) < 0.001, "El cielo y el ambiente deben refrescarse dos veces por segundo durante el ciclo día/noche.")
	if is_instance_valid(sun):
		_expect(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "Las sombras deben usar dos cascadas para reducir trabajo en móviles.")
		_expect(absf(sun.directional_shadow_max_distance - 38.0) < 0.1, "Las sombras deben conservar un alcance móvil moderado para proteger el detalle.")
		_expect(absf(sun.directional_shadow_split_1 - 0.34) < 0.01, "La primera cascada debe priorizar el detalle de sombra cerca del jugador.")
		_expect(sun.shadow_blur >= 0.80 and sun.shadow_blur <= 0.90, "Las sombras deben conservar bordes definidos con suavizado moderado.")
		_expect(absf(sun.shadow_normal_bias - 1.35) < 0.02, "La luz solar debe usar el sesgo normal ajustado para reducir artefactos.")
		_expect(sun.light_energy > 0.75 and sun.light_color.r > sun.light_color.b, "La luz principal debe conservar un tono cálido de exterior.")
		_expect(sun.shadow_blur > 0.0, "Las sombras deben tener un borde suavizado.")
	var cooperative_gate := world.get("gate_body") as StaticBody3D
	_expect(is_instance_valid(cooperative_gate), "La puerta cooperativa debe existir.")
	var gate_leaf := cooperative_gate.get_node_or_null("GateVisual") as Node3D
	var gate_barrier := cooperative_gate.get_node_or_null("GateBarrierCollision") as CollisionShape3D
	_expect(is_instance_valid(gate_leaf) and gate_leaf.get_child_count() == 15, "La puerta debe usar una hoja de listones abiertos, no una plancha opaca gigante.")
	_expect(is_instance_valid(gate_barrier) and gate_barrier.shape is BoxShape3D, "La puerta de listones debe mantener una barrera física sólida mientras está cerrada.")
	_expect(cooperative_gate.get_node_or_null("GateFramePostLeft") is MeshInstance3D and cooperative_gate.get_node_or_null("GateFramePostRight") is MeshInstance3D, "La puerta debe conservar un marco visible a ambos lados.")
	var gate_header := world.get_node_or_null("GateHeader") as Node3D
	_expect(is_instance_valid(gate_header), "La entrada debe tener un rótulo integrado en el marco.")
	var gate_header_mesh := gate_header.get_child(0) as MeshInstance3D if is_instance_valid(gate_header) else null
	var gate_header_box := gate_header_mesh.mesh as BoxMesh if is_instance_valid(gate_header_mesh) else null
	_expect(is_instance_valid(gate_header_box) and gate_header_box.size.x <= 5.0 and gate_header_box.size.y <= 0.7, "El rótulo de la puerta debe ser compacto y no parecer una plancha flotante.")
	var gate_header_title := gate_header.get_node_or_null("GateHeaderTitle") as Label3D if is_instance_valid(gate_header) else null
	_expect(is_instance_valid(gate_header_title) and gate_header_title.text == "JUNTOS", "El título JUNTOS debe estar integrado en el rótulo de la puerta.")
	_expect(world.get_node_or_null("FinishTrigger") is Area3D, "La meta debe tener una zona física de llegada, no solo una línea decorativa.")
	var item_pickups: Dictionary = world.get("item_pickups")
	_expect(item_pickups.size() == 2, "El recorrido debe crear una hierba medicinal y una llave antigua.")
	world.call("set_item_collected", 0)
	_expect(not item_pickups[0].visible, "Recoger un objeto debe ocultar su pickup físico.")
	await get_tree().process_frame
	_expect(not item_pickups[0].monitoring, "El pickup recogido debe desactivar su sensor al terminar el paso físico.")
	world.call("reset_item_pickups")
	await get_tree().process_frame
	_expect(item_pickups[0].visible and item_pickups[0].monitoring, "Reiniciar la partida debe reponer los objetos y sus sensores.")
	var score_pickups: Dictionary = world.get("score_pickups")
	_expect(score_pickups.size() == WorldBuilder.SCORE_PICKUP_POSITIONS.size() and score_pickups.size() >= 19, "El mapa debe repartir fichas de puntuación por las rutas principales.")
	var first_score_visual := (score_pickups[0] as Area3D).get_node_or_null("Visual") as Node3D
	_expect(is_instance_valid(first_score_visual) and first_score_visual.get_node_or_null("ScoreValue") is Label3D, "Cada ficha debe mostrar claramente cuántos puntos concede.")
	world.call("set_score_pickup_collected", 0)
	_expect(not (score_pickups[0] as Area3D).visible, "Recoger una ficha debe retirarla del escenario.")
	await get_tree().process_frame
	_expect(not (score_pickups[0] as Area3D).monitoring, "La ficha debe desactivar su sensor tras la señal física.")
	world.call("reset_score_pickups")
	await get_tree().process_frame
	_expect((score_pickups[0] as Area3D).visible and (score_pickups[0] as Area3D).monitoring, "Una partida nueva debe reponer las fichas y sus sensores.")
	var checkpoint_areas: Array = world.get("checkpoint_areas")
	var initial_checkpoint_count := 0
	var forest_checkpoint_count := 0
	for checkpoint_value: Variant in checkpoint_areas:
		var checkpoint_area := checkpoint_value as Area3D
		if not is_instance_valid(checkpoint_area):
			continue
		var checkpoint_level_id := String(checkpoint_area.get_meta("level_id", "forest_trial_01"))
		if checkpoint_level_id == "forest_root_bridge":
			forest_checkpoint_count += 1
		elif checkpoint_level_id == "forest_trial_01":
			initial_checkpoint_count += 1
	_expect(initial_checkpoint_count == 2, "El recorrido inicial debe conservar sus dos puntos de control físicos.")
	_expect(forest_checkpoint_count == 1, "La expedición del puente debe aportar un punto de control físico independiente.")
	var mountain_checkpoint_count := 0
	for checkpoint_value: Variant in checkpoint_areas:
		var checkpoint_area := checkpoint_value as Area3D
		if is_instance_valid(checkpoint_area) and String(checkpoint_area.get_meta("level_id", "")) == "mountain_wind_pass":
			mountain_checkpoint_count += 1
	_expect(mountain_checkpoint_count == 1, "El paso del viento debe tener su propio punto de control en la rampa.")
	world.call("set_active_checkpoint", 2)
	_expect(int(world.call("get_active_checkpoint_id")) == 2, "El mundo debe activar el último punto de control alcanzado.")
	world.call("set_active_checkpoint", 0)
	_expect(int(world.call("get_active_checkpoint_id")) == 0, "El mundo debe poder reiniciar la señalización de puntos de control.")
	var pad_visual_list: Array = world.get("pad_visuals")
	_expect(pad_visual_list.size() == 2, "Los dos pulsadores deben tener indicadores visuales propios.")
	world.call("set_pad_active", 0, true)
	var first_pad: MeshInstance3D = pad_visual_list[0] as MeshInstance3D
	_expect((first_pad.material_override as StandardMaterial3D).emission.r > 0.30, "El pulsador debe iluminarse cuando se activa.")
	world.call("set_pad_active", 0, false)
	_expect(bool(world.get("moving_bar").get("sync_to_physics")), "La barra móvil debe sincronizar su movimiento con la física.")

	_expect(main.get_node_or_null("World/ForestTrunks") is MultiMeshInstance3D, "El escenario debe crear troncos instanciados.")
	_expect(main.get_node_or_null("World/ForestCanopies") is MultiMeshInstance3D, "El escenario debe crear copas de árboles frondosos.")
	_expect(main.get_node_or_null("World/ForestConiferTiers") is MultiMeshInstance3D, "El escenario debe crear copas escalonadas para coníferas.")
	var tree_trunks := world.get_node("ForestTrunks") as MultiMeshInstance3D
	var broadleaf_crowns := world.get_node("ForestCanopies") as MultiMeshInstance3D
	var conifer_crowns := world.get_node("ForestConiferTiers") as MultiMeshInstance3D
	_expect(tree_trunks.multimesh.instance_count == 28, "La densidad de troncos debe mantenerse en el bosque.")
	_expect(broadleaf_crowns.multimesh.instance_count == 70, "Los árboles frondosos deben conservar copas con volumen.")
	_expect(conifer_crowns.multimesh.instance_count == 42, "Las coníferas deben usar varias capas de follaje.")
	var broadleaf_wind := broadleaf_crowns.multimesh.mesh.surface_get_material(0) as ShaderMaterial
	var conifer_wind := conifer_crowns.multimesh.mesh.surface_get_material(0) as ShaderMaterial
	_expect(is_instance_valid(broadleaf_wind) and broadleaf_wind.shader.code.contains("TIME") and broadleaf_wind.shader.code.contains("INSTANCE_ID"), "Las copas frondosas deben animarse con viento en GPU y fase por instancia.")
	_expect(is_instance_valid(conifer_wind) and conifer_wind.shader.code.contains("TIME"), "Las coníferas deben recibir la misma animación de viento ligera.")
	_expect(main.get_node_or_null("World/PathsideRocks") != null, "El escenario debe crear rocas decorativas.")
	_expect(main.get_node_or_null("World/LanternCaps") != null, "Los faroles deben usar una instancia agrupada para reducir draw calls.")
	_expect(main.get_node_or_null("World/GrassBanks") is MultiMeshInstance3D, "La hierba debe usar una instancia agrupada para no crear miles de nodos.")
	var grass_instance := world.get_node_or_null("GrassBanks") as MultiMeshInstance3D
	_expect(is_instance_valid(grass_instance) and grass_instance.multimesh.instance_count >= 2500, "El entorno debe conservar una densidad visible de vegetación lateral.")
	if is_instance_valid(grass_instance):
		var grass_array_mesh := grass_instance.multimesh.mesh as ArrayMesh
		_expect(is_instance_valid(grass_array_mesh) and grass_array_mesh.get_surface_count() == 1, "La hierba debe usar una malla agrupada de hojas cruzadas.")
		if is_instance_valid(grass_array_mesh) and grass_array_mesh.get_surface_count() == 1:
			var grass_arrays := grass_array_mesh.surface_get_arrays(0)
			var grass_vertices: PackedVector3Array = grass_arrays[Mesh.ARRAY_VERTEX]
			var grass_normals: PackedVector3Array = grass_arrays[Mesh.ARRAY_NORMAL]
			_expect(grass_vertices.size() >= 72, "Cada mata de hierba debe conservar tres hojas con caras delanteras y traseras.")
			_expect(grass_normals.size() == grass_vertices.size(), "Las caras traseras de la hierba deben tener normales propias.")
			if grass_normals.size() >= 8:
				_expect(grass_normals[0].dot(grass_normals[4]) < -0.98, "Las caras traseras de las hojas deben invertir las normales para evitar superficies negras.")
	_expect(world.get_node_or_null("ForestBankLeft") != null and world.get_node_or_null("ForestBankRight") != null, "El camino debe integrarse visualmente con suelo de bosque a ambos lados.")
	var natural_environment := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_expect(is_instance_valid(natural_environment) and natural_environment.environment.fog_enabled, "El entorno debe añadir profundidad atmosférica ligera.")
	_expect(get_viewport().use_hdr_2d, "El viewport activo debe usar buffers HDR de precisión completa en el renderizador móvil.")
	_expect(natural_environment.environment.glow_enabled, "El entorno debe habilitar un bloom discreto para luces y emisivos.")
	_expect(absf(natural_environment.environment.glow_hdr_threshold - 1.32) < 0.01, "El umbral de bloom debe reservar el resplandor para las luces realmente intensas.")
	_expect(absf(natural_environment.environment.glow_intensity - 0.22) < 0.01, "El bloom debe ser sutil para evitar una imagen artificialmente brillante.")
	_expect(natural_environment.environment.get_glow_level(2) <= 0.05, "El bloom debe mantener un halo muy contenido.")
	_expect(natural_environment.environment.tonemap_exposure <= 0.80 and natural_environment.environment.tonemap_white > 1.3, "La exposición debe recuperar detalle en altas luces.")
	_expect(natural_environment.environment.ambient_light_energy <= 0.44, "La luz ambiental debe conservar sombras con profundidad.")
	_expect(natural_environment.environment.reflected_light_source == Environment.REFLECTION_SOURCE_SKY, "Los materiales deben reflejar el cielo dinámico del ciclo día/noche.")
	_expect(int(ProjectSettings.get_setting("rendering/reflections/reflection_atlas/reflection_size.mobile", 0)) == 128, "El atlas de reflejos móvil debe limitarse a 128 píxeles para ahorrar memoria y coste de captura.")
	var coast_probe := world.get_node_or_null("CoastReflectionProbe") as ReflectionProbe
	_expect(is_instance_valid(coast_probe), "La costa debe disponer de un probe de reflejos local.")
	if is_instance_valid(coast_probe):
		_expect(coast_probe.update_mode == ReflectionProbe.UPDATE_ONCE, "El reflejo local debe capturarse bajo demanda y no cada fotograma.")
		_expect(coast_probe.cull_mask == 1 and coast_probe.reflection_mask == 2, "El probe debe capturar el entorno sin reflejar el agua sobre sí misma.")
		_expect(not coast_probe.enable_shadows, "El probe del agua no debe duplicar el coste de las sombras.")
	var ocean_surface := world.find_child("OceanSurface", true, false) as MeshInstance3D
	_expect(is_instance_valid(ocean_surface) and ocean_surface.layers == 2, "La superficie del océano debe recibir el reflejo local sin alterar el resto de la escena.")
	if is_instance_valid(ocean_surface):
		_expect(ocean_surface.rotation_degrees.is_zero_approx(), "El PlaneMesh del océano debe permanecer horizontal sobre los ejes X/Z.")
		var ocean_material := ocean_surface.material_override as ShaderMaterial
		_expect(is_instance_valid(ocean_material) and ocean_material.shader.code.contains("VERTEX.y +="), "Las olas deben desplazar la superficie en altura y no empujarla lateralmente.")
		if is_instance_valid(ocean_material):
			_expect(ocean_material.shader.code.contains("VERTEX.z"), "El patrón de olas debe usar los dos ejes horizontales de la superficie.")
	_expect(natural_environment.environment.ambient_light_sky_contribution < 0.65, "La luz ambiental debe conservar contraste y no aplanar las sombras.")
	_expect(natural_environment.environment.ambient_light_energy <= 0.65, "La luz ambiente debe conservar detalle en luces y sombras.")
	_expect(natural_environment.environment.tonemap_mode == Environment.TONE_MAPPER_FILMIC, "La escena debe usar tonemapping filmic para comprimir altas luces.")
	_expect(natural_environment.environment.adjustment_enabled and natural_environment.environment.adjustment_contrast >= 1.05 and natural_environment.environment.adjustment_saturation <= 0.96, "La corrección de color debe evitar verdes y luces excesivamente saturados.")
	var quality_sun := world.get_node_or_null("Sun") as DirectionalLight3D
	_expect(is_instance_valid(quality_sun) and quality_sun.shadow_enabled, "La luz solar direccional debe proyectar sombras.")
	_expect(quality_sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS and quality_sun.directional_shadow_max_distance >= 36.0, "Las sombras deben conservar dos cascadas móviles con alcance útil.")
	var moon_light := world.get_node_or_null("Moon") as DirectionalLight3D
	_expect(is_instance_valid(moon_light) and not moon_light.shadow_enabled, "La luz lunar debe aportar relleno sin crear una segunda cascada de sombras.")
	if is_instance_valid(quality_sun) and is_instance_valid(moon_light):
		world.call("set_day_cycle_phase", 0.5)
		var noon_sky := world.get("_sky_material") as ProceduralSkyMaterial
		_expect(is_instance_valid(noon_sky) and noon_sky.sky_top_color.is_equal_approx(Color("#477fa5")), "El cielo de mediodía debe usar la nueva paleta azul más profunda.")
		_expect(is_instance_valid(noon_sky) and noon_sky.sky_horizon_color.is_equal_approx(Color("#d1e4e3")), "El horizonte diurno debe usar el nuevo tono atmosférico.")
		_expect(quality_sun.light_energy > 0.75 and moon_light.light_energy < 0.01, "Al mediodía debe dominar el sol y apagarse el relleno lunar.")
		var sun_direction := -quality_sun.global_basis.z
		var moon_direction := -moon_light.global_basis.z
		_expect(sun_direction.dot(moon_direction) < -0.98, "La luz lunar debe iluminar desde el lado opuesto al sol.")
		world.call("set_day_cycle_phase", 0.0)
		_expect(quality_sun.light_energy < 0.01 and moon_light.light_energy > 0.07, "A medianoche debe apagarse el sol y entrar la luz lunar.")
		world.call("set_day_cycle_phase", 0.36)
		_expect(absf(float(world.call("get_day_cycle_phase")) - 0.36) < 0.001, "El ciclo debe permitir fijar una fase reproducible.")

	# The expanded world must remain one continuous, walkable space.
	var world_ground := world.get_node_or_null("WorldGround") as StaticBody3D
	_expect(is_instance_valid(world_ground), "El mundo abierto debe disponer de un único suelo continuo con colisión.")
	_expect(not (world.get_node("MainPath") is StaticBody3D), "El camino principal no debe duplicar el colisionador del suelo continuo.")
	var main_path_mesh := world.get_node("MainPath").get_child(0) as MeshInstance3D
	var main_path_box := main_path_mesh.mesh as BoxMesh if is_instance_valid(main_path_mesh) else null
	var main_path_material := main_path_box.material as StandardMaterial3D if is_instance_valid(main_path_box) else null
	_expect(is_instance_valid(main_path_material) and main_path_material.albedo_texture == world.get("_path_texture"), "El recorrido principal debe usar una textura de camino diferenciada del terreno exterior.")
	var ground_top_mesh := world_ground.get_child(1) as MeshInstance3D if world_ground.get_child_count() > 1 else null
	var ground_top_box := ground_top_mesh.mesh as BoxMesh if is_instance_valid(ground_top_mesh) else null
	var ground_top_material := ground_top_box.material as StandardMaterial3D if is_instance_valid(ground_top_box) else null
	_expect(is_instance_valid(ground_top_material) and ground_top_material.uv1_scale.x >= 140.0, "El terreno abierto debe usar un tiling de textura más fino para evitar manchas enormes y borrosas.")
	_expect(not (world.get_node("StartPlaza") is StaticBody3D) and not (world.get_node("FinishPlaza") is StaticBody3D), "Las plazas sobre el suelo global deben ser overlays visuales, no colisionadores coplanares.")
	if is_instance_valid(world_ground):
		var ground_collision: CollisionShape3D = null
		for ground_child in world_ground.get_children():
			if ground_child is CollisionShape3D:
				ground_collision = ground_child as CollisionShape3D
				break
		var ground_shape := ground_collision.shape as BoxShape3D if is_instance_valid(ground_collision) else null
		_expect(is_instance_valid(ground_shape) and ground_shape.size.x >= 1200.0 and ground_shape.size.z >= 1200.0, "El suelo continuo debe abarcar al menos 1.200 metros en ambos ejes.")
	_expect(absf(float(world.call("get_map_world_size")) - 1200.0) < 0.01, "El mapa debe conservar la nueva escala abierta de 1.200 metros.")
	var world_ground_mesh := ground_top_mesh
	_expect(is_instance_valid(world_ground_mesh), "El suelo físico continuo debe contener una malla visual.")
	var ground_surface_material := ground_top_material
	_expect(is_instance_valid(ground_surface_material) and is_instance_valid(ground_surface_material.albedo_texture), "El terreno general debe usar una textura real de superficie.")
	var camp_clearing := world.get_node_or_null("CampClearing")
	var camp_clearing_mesh := camp_clearing.get_child(0) as MeshInstance3D if is_instance_valid(camp_clearing) and camp_clearing.get_child_count() > 0 else null
	var camp_surface_mesh := camp_clearing_mesh.mesh as ArrayMesh if is_instance_valid(camp_clearing_mesh) else null
	var camp_surface_material := camp_clearing_mesh.get_active_material(0) as StandardMaterial3D if is_instance_valid(camp_clearing_mesh) else null
	_expect(is_instance_valid(camp_surface_mesh) and camp_surface_mesh.get_surface_count() == 1, "El claro del campamento debe usar una superficie orgánica, no una placa rectangular.")
	_expect(is_instance_valid(camp_surface_material) and camp_surface_material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and camp_surface_material.vertex_color_use_as_albedo, "Los bordes del terreno deben fundirse gradualmente con el suelo general.")
	var forest_region := world.get_node_or_null("ForestRegion")
	var forest_floor_mesh := forest_region.get_child(0) as MeshInstance3D if is_instance_valid(forest_region) and forest_region.get_child_count() > 0 else null
	_expect(is_instance_valid(forest_floor_mesh) and forest_floor_mesh.mesh is ArrayMesh, "El bosque debe usar un borde orgánico sin esquinas rectangulares.")
	if is_instance_valid(forest_floor_mesh) and is_instance_valid(world_ground_mesh):
		var forest_surface_material := forest_floor_mesh.get_active_material(0) as StandardMaterial3D
		_expect(is_instance_valid(forest_surface_material) and forest_surface_material.albedo_texture != ground_surface_material.albedo_texture, "El bosque debe tener una textura propia, no limitarse a teñir el suelo general.")
	for region_name in ["CampClearing", "ForestRegion", "MountainRegion", "CoastRegion", "DepthsRegion"]:
		_expect(world.get_node_or_null(region_name) != null, "Debe existir la zona del mundo: " + region_name)
	for route_name in ["RouteToForest", "RouteToMountains", "RouteToCoast", "RouteToDepths"]:
		_expect(world.get_node_or_null(route_name) != null, "El campamento debe tener una ruta continua hacia " + route_name)
	var side_rail_count := 0
	for world_child in world.get_children():
		if String(world_child.name).begins_with("SideRail"):
			side_rail_count += 1
			var fence_body := world_child as StaticBody3D
			_expect(is_instance_valid(fence_body), "Las vallas abiertas deben tener un cuerpo físico para impedir que el jugador las atraviese.")
			if is_instance_valid(fence_body):
				_expect(fence_body.collision_layer == PhysicsLayers.WORLD and fence_body.collision_mask == PhysicsLayers.PLAYER, "Las vallas deben bloquear únicamente los cuerpos de jugador.")
			var fence_posts := world_child.get_node_or_null("FencePosts") as MultiMeshInstance3D
			var fence_rails := world_child.get_node_or_null("FenceRails") as MultiMeshInstance3D
			_expect(is_instance_valid(fence_posts) and fence_posts.multimesh.instance_count == 15, "Cada valla debe tener postes de madera espaciados.")
			_expect(is_instance_valid(fence_rails) and fence_rails.multimesh.instance_count == 2, "Cada valla debe conservar dos travesaños abiertos.")
			var fence_braces := world_child.get_node_or_null("FenceDiagonalBraces") as MultiMeshInstance3D
			_expect(is_instance_valid(fence_braces) and fence_braces.multimesh.instance_count == 14, "Las vallas deben añadir refuerzos diagonales agrupados sin alterar sus colisiones.")
			var post_collision_count := 0
			var rail_collision_count := 0
			for fence_child in world_child.get_children():
				if String(fence_child.name).begins_with("FencePostCollision_"):
					post_collision_count += 1
				elif String(fence_child.name).begins_with("FenceRailCollision_"):
					rail_collision_count += 1
			_expect(post_collision_count == 15 and rail_collision_count == 2, "Cada valla debe tener colisión para sus quince postes y sus dos travesaños.")
	_expect(side_rail_count == 2, "El recorrido central puede conservar sus referencias visuales sin cerrar el mundo.")
	_expect(world.get_node_or_null("Campfire/CampfireLight") is OmniLight3D, "El campamento debe tener un fuego central iluminado.")
	_expect(world.get_node_or_null("CampTentNorth") is Node3D and world.get_node_or_null("CampTentEast") is Node3D, "El campamento debe incluir refugios visibles.")
	var regional_forest := world.get_node_or_null("ForestRegionCanopies") as MultiMeshInstance3D
	_expect(is_instance_valid(regional_forest) and regional_forest.multimesh.instance_count >= 470, "La región del bosque debe tener al menos 480 copas principales agrupadas.")
	_expect(regional_forest.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Las copas de la región deben evitar el coste de sombras de follaje denso.")
	var canopy_clusters := world.get_node_or_null("ForestCanopyClusters") as MultiMeshInstance3D
	_expect(is_instance_valid(canopy_clusters) and canopy_clusters.multimesh.instance_count >= 1900, "Los árboles deben usar copas compuestas para evitar siluetas uniformes.")
	_expect(canopy_clusters.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Las copas decorativas deben evitar duplicar el coste de sombras de los troncos.")
	var distant_ridge := world.get_node_or_null("DistantRidgeline") as MultiMeshInstance3D
	_expect(is_instance_valid(distant_ridge) and distant_ridge.multimesh.instance_count >= 40, "El horizonte debe incorporar una línea montañosa de fondo agrupada.")
	_expect(is_instance_valid(distant_ridge) and distant_ridge.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "La línea de horizonte debe evitar sombras adicionales.")
	var trial_cover := world.get_node_or_null("TrialGroundCover") as MultiMeshInstance3D
	_expect(is_instance_valid(trial_cover) and trial_cover.multimesh.instance_count >= 2400, "El entorno debe rellenar el terreno con vegetación agrupada fuera del carril.")
	_expect(is_instance_valid(trial_cover) and trial_cover.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "La nueva cobertura debe evitar miles de sombras pequeñas.")
	var trial_pebbles := world.get_node_or_null("TrialPebbles") as MultiMeshInstance3D
	_expect(is_instance_valid(trial_pebbles) and trial_pebbles.multimesh.instance_count >= 600, "El terreno debe incluir fragmentos de grava agrupados.")
	var trial_terrain := world.get_node_or_null("TrialTerrainRelief") as MeshInstance3D
	var trial_terrain_body := world.get_node_or_null("TrialTerrainCollision") as StaticBody3D
	var trial_terrain_shape := trial_terrain_body.get_node_or_null("ReliefCollision") as CollisionShape3D if is_instance_valid(trial_terrain_body) else null
	_expect(is_instance_valid(trial_terrain) and trial_terrain.mesh is ArrayMesh, "El recorrido inicial debe tener un relieve de terreno real, no solo una textura plana.")
	_expect(is_instance_valid(trial_terrain_body) and is_instance_valid(trial_terrain_shape) and trial_terrain_shape.shape is ConcavePolygonShape3D, "Las laderas del valle deben tener colisión estática propia.")
	if is_instance_valid(trial_terrain) and trial_terrain.mesh is ArrayMesh:
		var relief_arrays := (trial_terrain.mesh as ArrayMesh).surface_get_arrays(0)
		var relief_vertices: PackedVector3Array = relief_arrays[Mesh.ARRAY_VERTEX]
		var relief_indices: PackedInt32Array = relief_arrays[Mesh.ARRAY_INDEX]
		_expect(relief_vertices.size() >= 9000 and relief_indices.size() >= 50000, "El relieve debe cubrir ambos márgenes y el horizonte con una malla continua de altura.")
	_expect(float(world.call("_trial_terrain_height", 0.0, -30.0)) < 0.10, "El centro del recorrido debe seguir nivelado para conservar el control del personaje.")
	_expect(float(world.call("_trial_terrain_height", 42.0, -35.0)) > 2.0, "Las laderas laterales deben tener desnivel real respecto al camino.")
	var backdrop_trunks := world.get_node_or_null("TrialBackdropTrunks") as MultiMeshInstance3D
	var backdrop_branches := world.get_node_or_null("TrialBackdropBranches") as MultiMeshInstance3D
	var backdrop_leaves := world.get_node_or_null("TrialBackdropCanopies") as MultiMeshInstance3D
	var backdrop_pines := world.get_node_or_null("TrialBackdropPines") as MultiMeshInstance3D
	_expect(is_instance_valid(backdrop_trunks) and backdrop_trunks.multimesh.instance_count >= 80, "El valle debe tener una segunda línea de árboles más allá de las vallas.")
	_expect(is_instance_valid(backdrop_branches) and backdrop_branches.multimesh.instance_count >= 160, "Los árboles del valle deben incluir ramas visibles, no solo troncos y copas.")
	_expect(is_instance_valid(backdrop_leaves) and backdrop_leaves.multimesh.instance_count >= 250, "El cinturón de bosque debe usar copas frondosas compuestas.")
	_expect(is_instance_valid(backdrop_pines) and backdrop_pines.multimesh.instance_count >= 60, "El horizonte debe mezclar árboles frondosos y coníferas.")
	var meadow_shrubs := world.get_node_or_null("TrialMeadowShrubs") as MultiMeshInstance3D
	var meadow_boulders := world.get_node_or_null("TrialMeadowBoulders") as MultiMeshInstance3D
	var wildflowers := world.get_node_or_null("TrialWildflowerHeads") as MultiMeshInstance3D
	_expect(is_instance_valid(meadow_shrubs) and meadow_shrubs.multimesh.instance_count >= 250, "El valle debe rellenar los claros con matorral instanciado.")
	_expect(is_instance_valid(meadow_boulders) and meadow_boulders.multimesh.instance_count >= 300, "El relieve debe incorporar rocas de varios tamaños.")
	_expect(is_instance_valid(wildflowers) and wildflowers.multimesh.instance_count >= 400, "Los prados deben incluir flores individuales agrupadas en GPU.")
	_expect(world.get_node_or_null("AncientTrialGateway") is Node3D, "El recorrido debe tener un hito de piedra visible al fondo del valle.")
	var lantern_glass := world.get_node_or_null("LanternGlass") as MultiMeshInstance3D
	_expect(is_instance_valid(lantern_glass) and lantern_glass.multimesh.instance_count == 8, "Los faroles deben incluir un núcleo cálido y dejar de parecer bloques dorados.")
	var forest_tree_collision := world.get_node_or_null("ForestTreeCollision") as StaticBody3D
	var forest_tree_collision_node := forest_tree_collision.get_node_or_null("TreeTrunk_000") as CollisionShape3D if is_instance_valid(forest_tree_collision) else null
	var forest_tree_collision_shape := forest_tree_collision_node.shape as CylinderShape3D if is_instance_valid(forest_tree_collision_node) else null
	_expect(is_instance_valid(forest_tree_collision), "Los troncos del bosque deben bloquear físicamente el paso.")
	_expect(is_instance_valid(forest_tree_collision_shape) and forest_tree_collision_shape.radius >= 0.19 and forest_tree_collision_shape.radius <= 0.34 and forest_tree_collision_shape.height >= 3.2, "Cada tronco debe utilizar una colisión cilíndrica convexa que coincida con su escala visual.")
	_expect(is_instance_valid(forest_tree_collision) and forest_tree_collision.get_child_count() == 480, "Los 480 troncos deben compartir un solo cuerpo estático con una forma convexa por árbol.")
	var forest_canopy_collision := world.get_node_or_null("ForestCanopyCollision") as StaticBody3D
	_expect(not is_instance_valid(forest_canopy_collision), "Las copas deben ser atravesables para que un salto no encierre al jugador dentro del árbol.")
	if is_instance_valid(forest_tree_collision):
		_expect(forest_tree_collision.collision_layer == PhysicsLayers.WORLD and forest_tree_collision.collision_mask == PhysicsLayers.PLAYER, "La colisión del bosque debe interactuar con los jugadores mediante las capas físicas correctas.")
		_expect(forest_tree_collision.get_child_count() == 480, "La colisión del bosque debe mantener un único cuerpo estático y 480 shapes convexos, no 480 cuerpos físicos independientes.")
	var forest_understory := world.get_node_or_null("ForestUnderstory") as MultiMeshInstance3D
	_expect(is_instance_valid(forest_understory) and forest_understory.multimesh.instance_count >= 700, "El bosque debe incluir sotobosque instanciado sin crear cuerpos físicos por planta.")
	_expect(forest_understory.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "El sotobosque debe conservar su volumen visual sin proyectar miles de sombras pequeñas.")
	_expect(world.get_node_or_null("ForestFallenLogs") is MultiMeshInstance3D, "El bosque debe incluir troncos caídos agrupados como detalle natural.")
	var pathside_collision := world.get_node_or_null("PathsideObstacleCollision") as StaticBody3D
	var pathside_collision_shape_node := pathside_collision.get_node_or_null("BatchedCollisionShape") as CollisionShape3D if is_instance_valid(pathside_collision) else null
	var pathside_collision_shape := pathside_collision_shape_node.shape as ConcavePolygonShape3D if is_instance_valid(pathside_collision_shape_node) else null
	_expect(is_instance_valid(pathside_collision_shape) and pathside_collision_shape.get_faces().size() >= 3000 and pathside_collision_shape.get_faces().size() < 4000, "La colisión agrupada del sendero debe contener troncos y rocas, no copas que puedan atrapar al jugador.")
	if is_instance_valid(pathside_collision):
		_expect(pathside_collision.collision_layer == PhysicsLayers.WORLD and pathside_collision.collision_mask == PhysicsLayers.PLAYER, "Los obstáculos del sendero deben usar las capas físicas WORLD/PLAYER.")
		_expect(pathside_collision.get_child_count() == 1, "Los obstáculos del sendero no deben crear un cuerpo físico independiente por elemento.")
	var foothill_boulders := world.get_node_or_null("MountainFoothillBoulders") as MultiMeshInstance3D
	_expect(is_instance_valid(foothill_boulders) and foothill_boulders.multimesh.instance_count >= 150, "La transición de montaña debe incluir bloques de roca instanciados.")
	var mountain_boulder_collision := world.get_node_or_null("MountainBoulderCollision") as StaticBody3D
	var mountain_boulder_shape_node := mountain_boulder_collision.get_node_or_null("BatchedCollisionShape") as CollisionShape3D if is_instance_valid(mountain_boulder_collision) else null
	var mountain_boulder_shape := mountain_boulder_shape_node.shape as ConcavePolygonShape3D if is_instance_valid(mountain_boulder_shape_node) else null
	_expect(is_instance_valid(mountain_boulder_shape) and mountain_boulder_shape.get_faces().size() >= 3840, "Las 160 rocas de montaña deben tener colisión aproximada agrupada.")
	if is_instance_valid(mountain_boulder_collision):
		_expect(mountain_boulder_collision.collision_layer == PhysicsLayers.WORLD and mountain_boulder_collision.collision_mask == PhysicsLayers.PLAYER, "Las rocas de montaña deben detectar a los jugadores.")
	var coast_shore_collision := world.get_node_or_null("CoastRockCollision") as StaticBody3D
	var coast_shore_shape_node := coast_shore_collision.get_node_or_null("BatchedCollisionShape") as CollisionShape3D if is_instance_valid(coast_shore_collision) else null
	var coast_shore_shape := coast_shore_shape_node.shape as ConcavePolygonShape3D if is_instance_valid(coast_shore_shape_node) else null
	_expect(is_instance_valid(coast_shore_shape) and coast_shore_shape.get_faces().size() >= 1536, "Las 64 rocas de costa deben tener colisión aproximada agrupada.")
	if is_instance_valid(coast_shore_collision):
		_expect(coast_shore_collision.collision_layer == PhysicsLayers.WORLD and coast_shore_collision.collision_mask == PhysicsLayers.PLAYER, "Las rocas de costa deben detectar a los jugadores.")
	var coast_foam := world.get_node_or_null("CoastFoamLine") as MultiMeshInstance3D
	_expect(is_instance_valid(coast_foam) and coast_foam.multimesh.instance_count >= 100, "La costa debe marcar visualmente la transición entre arena y mar.")
	var cave_floor := world.get_node_or_null("DepthsFloorDetails") as MultiMeshInstance3D
	var cave_ceiling := world.get_node_or_null("DepthsCeilingDetails") as MultiMeshInstance3D
	_expect(is_instance_valid(cave_floor) and cave_floor.multimesh.instance_count >= 30, "La cueva debe incorporar formaciones agrupadas en el suelo.")
	_expect(is_instance_valid(cave_ceiling) and cave_ceiling.multimesh.instance_count >= 30, "La cueva debe incorporar formaciones agrupadas en el techo.")
	var mountain_peaks := world.get_node_or_null("MountainPeaks") as MultiMeshInstance3D
	_expect(is_instance_valid(mountain_peaks) and mountain_peaks.multimesh.instance_count == 38, "La región de montaña debe conservar las 38 cumbres visibles.")
	var mountain_peak_collision := world.get_node_or_null("MountainPeakCollision") as StaticBody3D
	var mountain_peak_shape_node := mountain_peak_collision.get_node_or_null("BatchedCollisionShape") as CollisionShape3D if is_instance_valid(mountain_peak_collision) else null
	var mountain_peak_shape := mountain_peak_shape_node.shape as ConcavePolygonShape3D if is_instance_valid(mountain_peak_shape_node) else null
	_expect(is_instance_valid(mountain_peak_shape) and mountain_peak_shape.get_faces().size() >= 1596, "Las 38 cumbres deben tener una colisión agrupada de bajo detalle.")
	if is_instance_valid(mountain_peak_collision):
		_expect(mountain_peak_collision.collision_layer == PhysicsLayers.WORLD and mountain_peak_collision.collision_mask == PhysicsLayers.PLAYER, "Las cumbres deben usar las capas físicas WORLD/PLAYER.")
	if is_instance_valid(mountain_peaks):
		var ramp_start := Vector2(270.0, -288.0)
		var ramp_end := Vector2(270.0, -532.0)
		var ramp_delta := ramp_end - ramp_start
		for peak_index in range(mountain_peaks.multimesh.instance_count):
			var peak_transform := mountain_peaks.multimesh.get_instance_transform(peak_index)
			var peak_point := Vector2(peak_transform.origin.x, peak_transform.origin.z)
			var ramp_t := clampf((peak_point - ramp_start).dot(ramp_delta) / ramp_delta.length_squared(), 0.0, 1.0)
			var nearest_ramp_point := ramp_start + ramp_delta * ramp_t
			var ramp_clearance := peak_transform.basis.x.length() + 7.95
			_expect(peak_point.distance_to(nearest_ramp_point) >= ramp_clearance, "Las colisiones de las cumbres no deben invadir el corredor de la rampa.")
	_expect(world.get_node_or_null("OceanSurface") is MeshInstance3D, "La costa debe incluir una superficie de agua animada.")
	_expect(world.get_node_or_null("DepthsEntranceArch") is MeshInstance3D and world.get_node_or_null("DepthsRoof") is StaticBody3D, "Las profundidades deben tener una entrada visible y un túnel con colisión.")
	# Large-scale exploration checks: the regions must no longer cluster around camp.
	var region_centers: Dictionary = world.call("get_region_centers")
	var forest_center: Vector2 = region_centers.get("forest", Vector2.ZERO)
	var mountains_center: Vector2 = region_centers.get("mountains", Vector2.ZERO)
	var coast_center: Vector2 = region_centers.get("coast", Vector2.ZERO)
	var depths_center: Vector2 = region_centers.get("depths", Vector2.ZERO)
	_expect(forest_center.distance_to(mountains_center) > 500.0, "El bosque y las montañas deben ocupar regiones claramente separadas.")
	_expect(coast_center.distance_to(depths_center) > 500.0, "La costa y las profundidades deben quedar separadas por un territorio amplio.")
	_expect(absf(forest_center.x + 270.0) < 0.01 and absf(mountains_center.x - 270.0) < 0.01, "Los biomas deben conservar sus nuevas coordenadas de exploración.")
	_expect(world.get_node_or_null("ForestAncientOak") is Node3D, "El bosque debe tener un punto de referencia reconocible.")
	_expect(world.get_node_or_null("MountainWatchtower") is Node3D, "La cumbre debe tener un mirador visible.")
	var mountain_tower_collision := world.get_node_or_null("MountainWatchtower/MountainTowerCollision") as StaticBody3D
	var mountain_tower_shape_node := mountain_tower_collision.get_node_or_null("CylinderCollisionShape") as CollisionShape3D if is_instance_valid(mountain_tower_collision) else null
	var mountain_tower_shape := mountain_tower_shape_node.shape as CylinderShape3D if is_instance_valid(mountain_tower_shape_node) else null
	_expect(is_instance_valid(mountain_tower_shape) and absf(mountain_tower_shape.radius - 4.5) < 0.01, "La base del mirador debe tener colisión cilíndrica.")
	if is_instance_valid(mountain_tower_collision):
		_expect(mountain_tower_collision.collision_layer == PhysicsLayers.WORLD and mountain_tower_collision.collision_mask == PhysicsLayers.PLAYER, "El mirador debe usar las capas físicas WORLD/PLAYER.")
	var mountain_ramp := world.get_node_or_null("MountainClimbRamp") as StaticBody3D
	_expect(is_instance_valid(mountain_ramp) and mountain_ramp.rotation.x > 0.15, "La montaña debe incorporar una ruta física ascendente.")
	_expect(world.get_node_or_null("MountainSummitPlatform") is StaticBody3D, "La ruta de montaña debe terminar en una plataforma transitable.")
	_expect(world.get_node_or_null("CoastLighthouse") is Node3D, "La costa debe tener un faro como hito de orientación.")
	var coast_tower_collision := world.get_node_or_null("CoastLighthouse/CoastTowerCollision") as StaticBody3D
	var coast_tower_shape_node := coast_tower_collision.get_node_or_null("CylinderCollisionShape") as CollisionShape3D if is_instance_valid(coast_tower_collision) else null
	var coast_tower_shape := coast_tower_shape_node.shape as CylinderShape3D if is_instance_valid(coast_tower_shape_node) else null
	_expect(is_instance_valid(coast_tower_shape) and absf(coast_tower_shape.height - 18.0) < 0.01, "El fuste del faro debe tener colisión cilíndrica a toda su altura.")
	if is_instance_valid(coast_tower_collision):
		_expect(coast_tower_collision.collision_layer == PhysicsLayers.WORLD and coast_tower_collision.collision_mask == PhysicsLayers.PLAYER, "El faro debe usar las capas físicas WORLD/PLAYER.")
	for tent_name in ["CampTentNorth", "CampTentEast", "CampShelter"]:
		var tent_collision := world.get_node_or_null("%s/%sCollision" % [tent_name, tent_name]) as StaticBody3D
		var tent_shape_node := tent_collision.get_node_or_null("BatchedCollisionShape") as CollisionShape3D if is_instance_valid(tent_collision) else null
		var tent_shape := tent_shape_node.shape as ConcavePolygonShape3D if is_instance_valid(tent_shape_node) else null
		_expect(is_instance_valid(tent_shape) and tent_shape.get_faces().size() >= 30, "Cada tienda del campamento debe tener una colisión sencilla acorde a su cubierta.")
		if is_instance_valid(tent_collision):
			_expect(tent_collision.collision_layer == PhysicsLayers.WORLD and tent_collision.collision_mask == PhysicsLayers.PLAYER, "Las tiendas deben usar las capas físicas WORLD/PLAYER.")
	_expect(world.get_node_or_null("DepthsLowerHall") is Node3D and world.get_node_or_null("DepthsBranchRoof") is StaticBody3D, "Las profundidades deben incluir una galería lateral bajo techo.")
	var game_camera := main.get_node_or_null("GameCamera") as Camera3D
	_expect(is_instance_valid(game_camera) and game_camera.far >= 1200.0, "La cámara debe poder representar la nueva extensión del mundo.")

	var initial_menu: MainMenu = main.get("menu") as MainMenu
	_expect(initial_menu.find_child("PlayButton", true, false) is Button, "El menú inicial debe presentar una única acción principal para empezar.")
	_expect(initial_menu.find_child("MultiplayerButton", true, false) is Button, "El menú inicial debe ofrecer multijugador como una opción secundaria.")
	var quick_actions := initial_menu.find_child("QuickActions", true, false) as HBoxContainer
	_expect(is_instance_valid(quick_actions) and quick_actions.get_child_count() == 2, "La pantalla inicial debe agrupar cooperativo y ajustes en una única fila secundaria.")
	_expect(initial_menu.find_child("SettingsButton", true, false).text == "⚙", "Los ajustes deben ocupar un acceso compacto, no otro botón principal.")
	_expect(initial_menu.find_child("HostGameButton", true, false) == null and initial_menu.find_child("JoinLocalButton", true, false) == null, "Las opciones de red no deben saturar la pantalla inicial.")
	_expect(initial_menu.find_child("MenuLandscape", true, false) is Node2D, "La portada debe incorporar un horizonte visual en lugar de dejar toda la pantalla como un degradado vacío.")
	_expect(initial_menu.find_child("WorldOverview", true, false) is Label, "La portada debe resumir las cinco regiones y los descubrimientos del mundo.")
	initial_menu.call("_show_play_options")
	_expect(initial_menu.find_child("NewGameButton", true, false) is Button, "La pantalla de aventura debe ofrecer nueva partida.")
	initial_menu.call("_show_multiplayer_options")
	_expect(initial_menu.find_child("LocalNetworkButton", true, false) is Button and initial_menu.find_child("OnlineNetworkButton", true, false) is Button, "El submenú multijugador debe separar Wi-Fi local e Internet.")
	initial_menu.call("_show_lan_options")
	_expect(initial_menu.find_child("HostGameButton", true, false) is Button and initial_menu.find_child("HostAddress", true, false) is LineEdit, "El menú LAN debe exponer crear partida y la dirección del anfitrión.")
	initial_menu.call("_show_online_options")
	_expect(initial_menu.find_child("ConnectOnlineButton", true, false) is Button and initial_menu.find_child("OnlineRoomCode", true, false) is LineEdit, "El menú online debe exponer dirección segura y código de sala.")
	initial_menu.call("_show_settings")
	_expect(initial_menu.find_child("Setting_movement_sensitivity", true, false) is HSlider, "Los ajustes deben exponer la sensibilidad real del joystick.")
	_expect(initial_menu.find_child("Setting_camera_response", true, false) is HSlider, "Los ajustes deben exponer la respuesta real de la cámara.")
	initial_menu.call("_show_home")

	main.call("_start_solo")
	_expect(bool(main.get("_game_started")), "El modo aventura debe iniciar la partida.")
	_expect(is_instance_valid(main.get("local_player")), "El modo aventura debe crear el jugador local.")
	_expect(String(main.get("_active_level_id")) == "open_world", "Una partida nueva debe comenzar en el identificador persistente del mundo abierto.")
	_expect(bool(main.get("_free_exploration_mode")), "La primera sesión debe comenzar en modo de exploración libre.")
	_expect(ObjectiveTracker.get_active_objective().get("id") == &"discover_world", "El objetivo inicial debe ser descubrir el mundo, no completar una carrera obligatoria.")
	_expect(absf((main.get("local_player") as PlayerAvatar).global_position.distance_to(world.get_camp_spawn_position(0))) < 3.0, "El jugador debe aparecer junto al campamento central.")
	var open_world_finish := world.get_node_or_null("FinishTrigger") as Area3D
	_expect(is_instance_valid(open_world_finish) and not open_world_finish.monitoring, "La zona de meta artificial debe quedar desactivada durante la exploración libre.")
	_expect(not bool((world.get_node("FinishLine") as Node3D).visible), "La línea de meta no debe cortar la continuidad del mundo abierto.")
	_expect(not bool((world.get_node("FinishPlaza") as Node3D).visible), "La plataforma de meta debe desaparecer visualmente fuera de una expedición.")
	main.call("apply_level_transition", "forest_root_bridge")
	_expect(String(main.get("_active_level_id")) == "forest_root_bridge", "El selector debe cambiar el identificador de nivel activo.")
	_expect(world.get_active_level_id() == "forest_root_bridge", "El gestor debe activar el mundo y la meta de la expedición seleccionada.")
	main.call("apply_level_transition", "mountain_wind_pass")
	_expect(String(main.get("_active_level_id")) == "mountain_wind_pass", "El selector debe activar la tercera expedición.")
	_expect(world.get_active_level_id() == "mountain_wind_pass", "El mundo debe activar el recorrido de montaña y su meta.")
	var mountain_finish := world.get_node_or_null("FinishTrigger") as Area3D
	_expect(is_instance_valid(mountain_finish) and mountain_finish.global_position.distance_to(Vector3(270.0, 50.2, -520.0)) < 0.1, "La meta del paso del viento debe situarse en la plataforma de la cumbre.")
	var mountain_finish_shape := mountain_finish.get_child(0) as CollisionShape3D if is_instance_valid(mountain_finish) else null
	var mountain_finish_box := mountain_finish_shape.shape as BoxShape3D if is_instance_valid(mountain_finish_shape) else null
	_expect(is_instance_valid(mountain_finish_box) and mountain_finish_box.size.x >= 20.0 and mountain_finish_box.size.z >= 20.0, "La zona de llegada debe cubrir la plataforma de la cumbre.")
	var mountain_checkpoint_marker := world.get_node_or_null("MountainPassCheckpointMarker") as Node3D
	_expect(is_instance_valid(mountain_checkpoint_marker) and mountain_checkpoint_marker.visible, "El punto de control intermedio debe mostrarse al jugar la expedición de montaña.")
	var mountain_level_player := main.get("local_player") as PlayerAvatar
	if is_instance_valid(mountain_level_player):
		_expect(mountain_level_player.global_position.distance_to(Vector3(270.0, 1.2, -305.0)) < 2.0, "El jugador debe aparecer al pie de la rampa de montaña.")
	_expect(ObjectiveTracker.get_objective(&"collect_memories").get("title") == "Recupera las señales del viento", "La tercera expedición debe presentar su objetivo de recuerdos.")
	main.call("apply_level_transition", "forest_root_bridge")
	var forest_level_player := main.get("local_player") as PlayerAvatar
	if is_instance_valid(forest_level_player):
		_expect(forest_level_player.global_position.distance_to(Vector3(-230.0, 0.0, -176.0)) < 2.0, "El jugador debe aparecer en el punto de entrada del puente de raíces.")
	_expect(ObjectiveTracker.get_objective(&"collect_memories").get("title") == "Reúne los recuerdos", "El segundo nivel debe tener su objetivo propio de recuerdos.")
	main.call("apply_level_transition", "forest_trial_01")
	_expect(String(main.get("_active_level_id")) == "forest_trial_01" and world.get_active_level_id() == "forest_trial_01", "El selector debe poder volver al recorrido inicial sin recargar la escena.")
	_expect((world.get_node("FinishTrigger") as Area3D).monitoring, "Al iniciar una expedición, su zona de llegada debe reactivarse.")
	var adaptive_quality: Node = main.get("adaptive_render_quality") as Node
	_expect(is_instance_valid(adaptive_quality), "La partida debe crear el regulador adaptativo de resolución 3D.")
	if is_instance_valid(adaptive_quality):
		adaptive_quality.call("set_active", true)
		for _slow_frame in range(120):
			adaptive_quality.call("_process", 0.020)
		var reduced_scale := get_viewport().scaling_3d_scale
		var minimum_render_scale := float(adaptive_quality.call("get_min_render_scale"))
		_expect(reduced_scale < 1.0 and reduced_scale >= minimum_render_scale, "La resolución 3D debe poder bajar gradualmente hasta un mínimo acotado, sin tocar geometría ni contenido.")
		var target_frame_delta := 1.0 / float(adaptive_quality.call("get_target_fps"))
		var stable_frame_delta := target_frame_delta * 0.72
		for _stable_frame in range(240):
			adaptive_quality.call("_process", stable_frame_delta)
		_expect(get_viewport().scaling_3d_scale > reduced_scale, "La resolución 3D debe recuperarse cuando vuelve el margen de rendimiento.")
		adaptive_quality.call("set_active", false)
		_expect(absf(get_viewport().scaling_3d_scale - 1.0) < 0.001, "Al desactivar el regulador debe restaurarse la resolución nativa.")
	var test_player: PlayerAvatar = main.get("local_player") as PlayerAvatar
	_expect(test_player.health == PlayerAvatar.MAX_HEALTH, "El personaje debe comenzar con la vida completa.")
	_expect(test_player.take_damage(35) and test_player.health == 65, "El obstáculo debe poder reducir la vida del personaje.")
	_expect(test_player.heal(20) and test_player.health == 85, "La hierba medicinal debe restaurar vida.")
	InventoryService.add_item(&"healing_herb", 1)
	main.call("_use_healing_item")
	_expect(test_player.health == PlayerAvatar.MAX_HEALTH, "El botón de hierba debe curar al jugador.")
	_expect(InventoryService.get_count(&"healing_herb") == 0, "Usar la hierba debe consumir una unidad del inventario.")
	_expect(int(GameProfile.get_inventory_snapshot("forest_trial_01").get("healing_herb", 0)) == 0, "El consumo de una hierba debe guardarse para que no reaparezca al continuar.")

	_expect(is_instance_valid(main.get("hud")), "El modo práctica debe crear el HUD.")
	var gameplay_hud: GameHUD = main.get("hud") as GameHUD
	gameplay_hud.show_expedition_catalog(zone_catalog)
	_expect(gameplay_hud.find_child("ExpeditionButton_forest_trial_01", true, false) is Button, "El tablón debe permitir iniciar el recorrido inicial.")
	_expect(gameplay_hud.find_child("ExpeditionButton_forest_root_bridge", true, false) is Button, "El tablón debe ofrecer un botón para el puente de raíces.")
	gameplay_hud.close_camp_panel()
	_expect(gameplay_hud.find_child("PerformancePanel", true, false) is PanelContainer, "Las métricas de rendimiento deben aparecer en un panel discreto y legible.")
	var metrics_label := gameplay_hud.find_child("PerformanceMetrics", true, false) as Label
	_expect(is_instance_valid(metrics_label), "El panel de rendimiento debe conservar FPS, tiempos de fotograma y draw calls.")
	var metrics_panel := gameplay_hud.find_child("PerformancePanel", true, false) as PanelContainer
	if is_instance_valid(metrics_panel):
		_expect(metrics_panel.custom_minimum_size.x <= 440.0, "El panel técnico debe ocupar menos espacio horizontal durante la partida.")
	gameplay_hud.update_metrics({
		"fps": 60,
		"frame_ms_avg": 16.7,
		"frame_ms_p95": 17.1,
		"frame_ms_p99": 18.2,
		"frame_ms_max": 21.0,
		"draw_calls": 189,
		"render_objects": 210,
		"render_primitives": 84000,
		"static_memory_mb": 117.0
	}, 1, 0)
	if is_instance_valid(metrics_label):
		_expect(metrics_label.text.length() < 55, "La línea de rendimiento debe ser compacta para no tapar el escenario.")
		_expect(metrics_label.tooltip_text.contains("P99"), "El detalle de P99 debe seguir disponible sin ocupar permanentemente el HUD.")
	_expect(gameplay_hud.find_child("HealthBar", true, false) is ProgressBar, "El HUD debe mostrar la vida del personaje.")
	_expect(gameplay_hud.find_child("UseHerbButton", true, false) is Button, "El inventario debe ofrecer el uso de hierbas medicinales cuando estén disponibles.")
	_expect(gameplay_hud.find_child("ScoreDisplay", true, false) is Label, "El HUD debe mostrar los puntos recogidos durante la partida.")
	world.call("_on_score_pickup_body_entered", test_player, 0, WorldBuilder.SCORE_PICKUP_VALUE)
	_expect(int(main.get("_score_points")) == WorldBuilder.SCORE_PICKUP_VALUE, "Recoger una ficha debe sumar diez puntos a la partida activa.")
	_expect(not (score_pickups[0] as Area3D).visible, "La ficha recogida debe desaparecer inmediatamente del mundo.")
	_expect(GameProfile.get_score_points("forest_trial_01") == WorldBuilder.SCORE_PICKUP_VALUE, "Los puntos recogidos deben guardarse en el perfil.")
	world.call("_on_score_pickup_body_entered", test_player, 0, WorldBuilder.SCORE_PICKUP_VALUE)
	_expect(int(main.get("_score_points")) == WorldBuilder.SCORE_PICKUP_VALUE, "La misma ficha no puede conceder puntos dos veces.")
	_expect((gameplay_hud.get("_score_label") as Label).text.contains("10"), "El HUD debe reflejar inmediatamente los puntos recogidos.")
	gameplay_hud.call("update_score", 50)
	_expect((gameplay_hud.get("_score_label") as Label).text.contains("50"), "El marcador del HUD debe actualizarse al recoger puntos.")
	_expect(InventoryService.get_count(&"memory_fragment") == 0, "Una partida nueva debe empezar con el inventario vacío.")
	_expect(ObjectiveTracker.get_active_objective().get("id") == &"collect_memories", "Al entrar a una expedición desde el mundo abierto debe activarse su objetivo de recuerdos.")
	# Use an isolated HUD for the victory layout regression. show_victory()
	# deliberately hides gameplay controls, so it must not hide the live HUD
	# that the touch-input regression tests exercise later in this same run.
	var run_hud := GameHUD.new()
	run_hud.name = "VictoryHUDRegression"
	main.add_child(run_hud)
	await get_tree().process_frame
	run_hud.call("update_run_status", 65.0, 1, 2, 59.0, 40)
	var run_status: Label = run_hud.get("_run_label") as Label
	_expect(run_status.text.contains("01:05") and run_status.text.contains("00:59"), "El HUD debe mostrar el tiempo de la partida y el récord.")
	_expect((run_hud.get("_score_label") as Label).text.contains("40"), "El estado de la partida debe actualizar también el marcador.")
	run_hud.call("show_victory", 65.0, 2, 3, 59.0, "PLATA", 40)
	_expect(run_hud.get("_status_label").text.contains("PLATA"), "El aviso de resultado debe mostrar el rango obtenido.")
	_expect(run_hud.get("_objective_label").text.contains("2/3"), "El aviso de resultado debe mostrar cuántos coleccionables se consiguieron.")
	_expect(run_hud.get("_objective_label").text.contains("Mundo libre"), "El resultado debe aclarar que los recuerdos restantes son opcionales y no bloquean la finalización.")
	_expect(run_hud.get("_objective_label").text.contains("40"), "El aviso de resultado debe mostrar la puntuación final.")
	_expect(run_hud.find_child("VictoryPanel", true, false) is PanelContainer and not bool(run_hud.get("_victory_panel").visible), "El resultado debe ser no modal y no bloquear el mundo.")
	_expect((run_hud.get("_score_label") as Label).text.contains("40"), "El resumen de victoria no debe restablecer la puntuación a cero.")
	_expect(bool(run_hud.get("_jump_button").visible) and bool(run_hud.get("_sprint_button").visible), "Los controles deben seguir activos tras completar la expedición.")
	var return_camp_button := run_hud.find_child("ReturnToCampButton", true, false) as Button
	_expect(is_instance_valid(return_camp_button) and return_camp_button.visible, "El HUD debe ofrecer siempre una salida táctil al campamento durante la exploración.")
	_expect(run_hud.find_child("VictoryReturnButton", true, false) == null, "El resultado no debe expulsar al jugador al menú.")
	run_hud.call("set_camp_interaction_available", "Tablón de expediciones", "VER TABLERO")
	_expect(bool(run_hud.find_child("CampInteractButton", true, false).visible) and not return_camp_button.visible, "La interacción de una estación debe sustituir temporalmente al botón de retorno.")
	run_hud.call("clear_camp_interaction")
	_expect(return_camp_button.visible, "Al salir del alcance de una estación debe volver a aparecer el retorno al campamento.")
	run_hud.call("dismiss_victory")
	_expect(not bool(run_hud.get("_victory_panel").visible), "Cerrar el resumen no debe abrir una pantalla de bloqueo.")
	_expect(bool(run_hud.get("_jump_button").visible) and bool(run_hud.get("_sprint_button").visible), "Los controles deben permanecer disponibles.")
	_expect(str(run_hud.get("_status_label").text).contains("MUNDO ABIERTO"), "El HUD debe indicar que la partida continúa en mundo abierto.")
	var exploration_objective_text := str(run_hud.get("_objective_label").text)
	main.set("_victory_reached", true)
	main.call("_update_objectives")
	_expect(str(run_hud.get("_objective_label").text) == exploration_objective_text, "El refresco de objetivos no debe sobrescribir el estado del mundo abierto tras completar la expedición.")
	main.set("_victory_reached", false)
	run_hud.queue_free()
	await get_tree().process_frame

	_expect(is_instance_valid(main.get("main_camera")), "La cámara de juego debe estar disponible.")
	var camera_obstruction_cast := main.get("_camera_shapecast") as ShapeCast3D
	_expect(is_instance_valid(camera_obstruction_cast), "La cámara debe barrer un volumen para evitar atravesar paredes y troncos.")
	if is_instance_valid(camera_obstruction_cast):
		var camera_clearance := camera_obstruction_cast.shape as SphereShape3D
		_expect(is_instance_valid(camera_clearance) and absf(camera_clearance.radius - 0.22) < 0.001, "La cámara debe usar una esfera de despeje con volumen suficiente para evitar penetraciones.")
		_expect(absf(camera_obstruction_cast.margin - 0.03) < 0.001, "El margen del ShapeCast de cámara debe permanecer estable.")
		_expect(camera_obstruction_cast.collision_mask == PhysicsLayers.WORLD, "El volumen de cámara solo debe consultar la geometría del mundo.")
		_expect(camera_obstruction_cast.max_results == 1, "La consulta de cámara debe limitar resultados para contener su coste.")
		_expect(float(main.get("_camera_obstruction_timer")) >= 0.0, "El temporizador del barrido de cámara debe mantenerse válido.")
	if is_instance_valid(main.get("main_camera")):
		_expect(absf(float(main.get("main_camera").fov) - 58.0) < 0.1, "La cámara debe usar una lente más natural para la vista de juego.")
		_expect(absf(float(main.call("_camera_fov_for_speed", 0.0)) - 58.0) < 0.01, "La cámara debe conservar su lente base al estar quieto.")
		_expect(float(main.call("_camera_fov_for_speed", 5.8)) > 61.0, "La cámara debe ampliar suavemente el campo de visión al correr para comunicar velocidad.")
		_expect(float(main.get("main_camera").far) >= 500.0, "La cámara debe poder mostrar la extensión del nuevo mundo abierto.")
		var camera_offset_forward: Vector3 = main.call("_camera_offset_for_yaw", 0.0)
		var camera_offset_right: Vector3 = main.call("_camera_offset_for_yaw", -PI * 0.5)
		_expect(camera_offset_forward.z > 7.0, "La cámara debe colocarse detrás del personaje cuando avanza.")
		_expect(camera_offset_forward.y >= 5.9, "La cámara debe mantener una elevación suficiente para que el follaje no oculte tanto al personaje.")
		_expect(camera_offset_right.x < -7.0, "La cámara debe acompañar el giro del personaje y mantenerse detrás.")

	var player: PlayerAvatar = main.get("local_player") as PlayerAvatar
	var hud: GameHUD = main.get("hud") as GameHUD
	var camp_interact_button := hud.find_child("CampInteractButton", true, false) as Button
	_expect(is_instance_valid(camp_interact_button), "El HUD debe ofrecer un control táctil para interactuar en el campamento.")
	if is_instance_valid(camp_interact_button):
		hud.set_camp_interaction_available("Tablón de expediciones", "VER TABLERO")
		_expect(camp_interact_button.visible, "El botón de interacción debe aparecer al aproximarse a una estación.")
		hud.clear_camp_interaction()
		hud.show_expedition_catalog(zone_catalog)
		_expect(bool(hud.find_child("CampHubPanel", true, false).visible), "El tablón debe abrir el catálogo de regiones y expediciones.")
		_expect(hud.find_child("CampHubCloseButton", true, false) is Button, "El catálogo debe permitir regresar al mundo.")
		hud.show_discovery_journal(discovery_catalog, ["camp_compass"])
		_expect(bool(hud.find_child("CampHubPanel", true, false).visible), "El mapa debe abrir el diario persistente de descubrimientos.")
		hud.show_camp_service("MERCADO DEL CAMPAMENTO", "Puesto de suministros", ["Hierbas y objetos de expedición."])
		_expect(bool(hud.find_child("CampHubPanel", true, false).visible), "El mercado debe abrir su panel de servicio interactivo.")
		hud.show_camp_service("TALLER DE HERRAMIENTAS", "Fabricación", ["Recetas por descubrir."])
		_expect(bool(hud.find_child("CampHubPanel", true, false).visible), "El taller debe abrir su panel de servicio interactivo.")
		hud.close_camp_panel()
	_expect(player.find_child("HairCap", true, false) is MeshInstance3D, "El avatar debe incluir pelo visible y no conservar una cabeza completamente lisa.")
	_expect(player.find_child("LeftEye", true, false) is MeshInstance3D and player.find_child("RightEye", true, false) is MeshInstance3D, "El rostro del avatar debe mostrar ambos ojos.")
	_expect(player.find_child("Nose", true, false) is MeshInstance3D and player.find_child("Mouth", true, false) is MeshInstance3D, "El rostro del avatar debe incluir detalles de nariz y boca.")
	_expect(player.collision_layer == PhysicsLayers.PLAYER, "El jugador debe usar una capa física propia.")
	_expect(player.collision_mask == PhysicsLayers.WORLD, "El jugador debe colisionar con el mundo, no con el otro avatar.")
	var gait_driver := player.get_node_or_null("HumanoidLocomotion") as HumanoidLocomotion
	_expect(is_instance_valid(gait_driver), "La locomoción procedural debe estar enlazada al personaje.")
	if is_instance_valid(gait_driver):
		var walk_swing_pose: Vector3 = gait_driver.call("_foot_pose_for_phase", 0.21, 0.38, 0.0, 0.42)
		var run_swing_pose: Vector3 = gait_driver.call("_foot_pose_for_phase", 0.32, 0.52, 1.0, 0.64)
		var stance_heel_pose: Vector3 = gait_driver.call("_foot_pose_for_phase", 0.50, 0.38, 0.0, 0.42)
		var stance_toe_pose: Vector3 = gait_driver.call("_foot_pose_for_phase", 0.90, 0.38, 0.0, 0.42)
		_expect(walk_swing_pose.y > 0.14 and run_swing_pose.y > walk_swing_pose.y, "La zancada debe elevar más el pie al correr que al caminar.")
		_expect(stance_toe_pose.z > stance_heel_pose.z, "La pisada debe rodar desde el talón hasta el despegue de los dedos.")
	_expect(absf(player.safe_margin - 0.030) < 0.001 and player.max_slides >= 12, "El cuerpo debe tener margen y pasos de resolución suficientes para no atravesar obstáculos.")
	var physical_ground := world.get_node_or_null("WorldGround") as StaticBody3D
	_expect(is_instance_valid(physical_ground) and physical_ground.collision_layer == PhysicsLayers.WORLD, "El suelo debe pertenecer a la capa física del mundo.")
	var stone_block_mesh := world.get_node("LowStepA").get_child(1) as MeshInstance3D
	var stone_block_box := stone_block_mesh.mesh as BoxMesh if is_instance_valid(stone_block_mesh) else null
	var stone_block_material := stone_block_box.material as StandardMaterial3D if is_instance_valid(stone_block_box) else null
	_expect(is_instance_valid(stone_block_material) and stone_block_material.albedo_texture != null, "Los obstáculos de piedra deben tener detalle de superficie y no un gris plano.")
	if is_instance_valid(stone_block_material):
		_expect(stone_block_material.uv1_scale.x >= 2.0, "La textura de piedra debe conservar un tiling legible a escala de obstáculo.")
	var oak_trunk_body := world.get_node_or_null("ForestAncientOak/AncientOakTrunkCollision") as StaticBody3D
	var oak_trunk_shape_node := oak_trunk_body.get_node_or_null("CylinderCollisionShape") as CollisionShape3D if is_instance_valid(oak_trunk_body) else null
	var oak_trunk_shape := oak_trunk_shape_node.shape as CylinderShape3D if is_instance_valid(oak_trunk_shape_node) else null
	_expect(is_instance_valid(oak_trunk_shape) and absf(oak_trunk_shape.radius - 1.8) < 0.01, "El roble antiguo debe usar una colisión convexa sencilla y fiable para su tronco.")
	var saved_collision_transform := player.global_transform
	var right_fence := world.get_node_or_null("SideRailRight") as StaticBody3D
	_expect(is_instance_valid(right_fence), "La valla derecha debe tener colisión física real.")
	if is_instance_valid(right_fence):
		var fence_ray := PhysicsRayQueryParameters3D.create(
			Vector3(7.0, 0.72, -22.0),
			Vector3(9.0, 0.72, -22.0)
		)
		fence_ray.collision_mask = PhysicsLayers.WORLD
		fence_ray.exclude = [player.get_rid()]
		var fence_ray_hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(fence_ray)
		_expect(fence_ray_hit.get("collider") == right_fence, "La valla debe estar registrada como obstáculo físico en el espacio del mundo.")
		player.global_transform = Transform3D(Basis.IDENTITY, Vector3(7.2, 0.0, -22.0))
		await get_tree().physics_frame
		var fence_blocks_player := player.test_move(player.global_transform, Vector3(2.0, 0.0, 0.0))
		_expect(fence_blocks_player, "El jugador no debe atravesar los travesaños de la valla.")
	var sample_trunk_node := forest_tree_collision.get_node_or_null("TreeTrunk_000") as CollisionShape3D if is_instance_valid(forest_tree_collision) else null
	if is_instance_valid(sample_trunk_node):
		var sample_trunk_origin := sample_trunk_node.global_position
		var trunk_ray := PhysicsRayQueryParameters3D.create(
			Vector3(sample_trunk_origin.x + 3.0, sample_trunk_origin.y, sample_trunk_origin.z),
			Vector3(sample_trunk_origin.x - 3.0, sample_trunk_origin.y, sample_trunk_origin.z)
		)
		trunk_ray.collision_mask = PhysicsLayers.WORLD
		trunk_ray.exclude = [player.get_rid()]
		var trunk_ray_hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(trunk_ray)
		_expect(not trunk_ray_hit.is_empty(), "El tronco del bosque debe estar registrado en el espacio físico.")
		player.global_transform = Transform3D(Basis.IDENTITY, Vector3(sample_trunk_origin.x + 3.0, 0.5, sample_trunk_origin.z))
		await get_tree().physics_frame
		var sample_trunk_blocks := player.test_move(player.global_transform, Vector3(-5.0, 0.0, 0.0))
		_expect(sample_trunk_blocks, "Los troncos de los árboles del bosque deben detener físicamente al jugador.")
	player.velocity = Vector3.ZERO
	player.global_transform = Transform3D(Basis.IDENTITY, Vector3(-316.0, 0.0, 255.0))
	await get_tree().physics_frame
	var depth_wall_blocks_player := player.test_move(player.global_transform, Vector3(-8.0, 0.0, 0.0))
	_expect(depth_wall_blocks_player, "Un muro físico del mapa debe detener al jugador y no permitir atravesarlo.")
	player.global_transform = Transform3D(Basis.IDENTITY, Vector3(-264.0, 0.0, -220.0))
	await get_tree().physics_frame
	var oak_trunk_blocks_player := player.test_move(player.global_transform, Vector3(-7.0, 0.0, 0.0))
	_expect(oak_trunk_blocks_player, "El tronco del roble debe bloquear físicamente el paso.")
	player.global_transform = Transform3D(Basis.IDENTITY, Vector3(-257.0, 14.725, -220.0))
	await get_tree().physics_frame
	var oak_canopy_blocks_player := player.test_move(player.global_transform, Vector3(-6.0, 0.0, 0.0))
	_expect(not oak_canopy_blocks_player, "El follaje del roble no debe encerrar al personaje cuando salta dentro de la copa.")
	player.global_transform = saved_collision_transform
	await get_tree().physics_frame
	var moving_obstacle := world.get("moving_bar") as AnimatableBody3D
	_expect(is_instance_valid(moving_obstacle) and moving_obstacle.collision_layer == PhysicsLayers.WORLD, "El obstáculo móvil debe permanecer en la capa del mundo.")
	_expect(moving_obstacle.collision_mask == PhysicsLayers.PLAYER, "El obstáculo móvil debe resolver el contacto con los jugadores.")
	var damage_sensor := moving_obstacle.get_node_or_null("DamageArea") as Area3D
	_expect(is_instance_valid(damage_sensor) and damage_sensor.collision_mask == PhysicsLayers.PLAYER, "El daño debe detectar la capa del jugador.")
	var finish_sensor := world.get_node_or_null("FinishTrigger") as Area3D
	_expect(is_instance_valid(finish_sensor) and finish_sensor.collision_mask == PhysicsLayers.PLAYER, "La meta debe detectar jugadores aunque estén en una capa separada.")
	for checkpoint_sensor_value in world.get("checkpoint_areas"):
		var checkpoint_sensor := checkpoint_sensor_value as Area3D
		_expect(is_instance_valid(checkpoint_sensor) and checkpoint_sensor.collision_mask == PhysicsLayers.PLAYER, "Los checkpoints deben detectar la capa del jugador.")
	var pickup_sensor_map: Dictionary = world.get("item_pickups")
	for pickup_sensor_value in pickup_sensor_map.values():
		var pickup_sensor := pickup_sensor_value as Area3D
		_expect(is_instance_valid(pickup_sensor) and pickup_sensor.collision_mask == PhysicsLayers.PLAYER, "Los objetos recogibles deben detectar la capa del jugador.")
	for score_sensor_value in score_pickups.values():
		var score_sensor := score_sensor_value as Area3D
		_expect(is_instance_valid(score_sensor) and score_sensor.collision_mask == PhysicsLayers.PLAYER, "Las fichas de puntuación deben detectar la capa del jugador.")
	var forward_at_zero: Vector3 = player.camera_relative_direction(Vector2(0.0, -1.0), 0.0)
	var right_at_zero: Vector3 = player.camera_relative_direction(Vector2(1.0, 0.0), 0.0)
	var forward_at_quarter_turn: Vector3 = player.camera_relative_direction(Vector2(0.0, -1.0), PI * 0.5)
	_expect(forward_at_zero.z < -0.99, "Empujar hacia arriba debe avanzar según la orientación inicial de la cámara.")
	_expect(right_at_zero.x > 0.99, "Empujar a la derecha debe moverse a la derecha de la cámara.")
	_expect(forward_at_quarter_turn.x < -0.99, "Al girar la cámara, el avance del joystick debe seguir apuntando hacia delante en pantalla.")
	_expect(hud.find_child("SprintButton", true, false) is Button, "El HUD debe ofrecer una acción de sprint independiente para controles de juego.")
	_expect(hud.find_child("MovementSensitivity", true, false) is HSlider, "La pausa debe exponer el ajuste real de sensibilidad del joystick.")
	_expect(hud.find_child("CameraResponse", true, false) is HSlider, "La pausa debe exponer el ajuste real de respuesta de cámara.")
	_expect(player.get_node_or_null("HumanoidLocomotion") != null, "El avatar debe cargar el controlador de locomoción procedural.")
	var presentation_root := player.get_node("VisualRoot") as Node3D
	_expect(presentation_root.top_level, "El modelo visible debe estar separado de los cambios de posición recibidos por red.")
	var presentation_position_before := presentation_root.global_position
	player.global_position += Vector3(0.4, 0.0, 0.0)
	_expect(
		presentation_root.global_position.distance_to(presentation_position_before) < 0.001,
		"Un cambio instantáneo del cuerpo de red no debe arrastrar el modelo visible."
	)
	player.global_position -= Vector3(0.4, 0.0, 0.0)
	var limited_horizontal_step: Vector3 = player.call(
		"_limit_remote_visual_step",
		Vector3.ZERO,
		Vector3(20.0, 0.0, 0.0),
		1.0 / 60.0
	)
	_expect(
		Vector2(limited_horizontal_step.x, limited_horizontal_step.z).length()
			<= PlayerAvatar.RUN_SPEED * 1.40 / 60.0 + 0.001,
		"El avatar remoto debe limitar las correcciones horizontales por fotograma."
	)
	var limited_fall_step: Vector3 = player.call(
		"_limit_remote_visual_step",
		Vector3.ZERO,
		Vector3(0.0, -30.0, 0.0),
		1.0 / 60.0
	)
	_expect(
		absf(limited_fall_step.y) <= PlayerAvatar.MAX_FALL_SPEED * 1.15 / 60.0 + 0.001,
		"La suavización horizontal no debe impedir una caída vertical normal."
	)
	_expect(player.floor_constant_speed and player.floor_stop_on_slope, "La locomoción debe conservar velocidad y apoyo estable en pendientes.")
	_expect(absf(player.safe_margin - 0.030) < 0.001 and absf(player.floor_snap_length - 0.36) < 0.001, "La cápsula debe conservar margen y snap ampliados para resolver mejor escalones y terreno irregular.")
	_expect(player.max_slides >= 12, "El cuerpo debe disponer de iteraciones suficientes para resolver contactos encadenados.")
	_expect(absf(player.floor_max_angle - deg_to_rad(45.0)) < 0.01, "El límite de pendiente debe permitir laderas naturales sin tratar paredes como suelo.")
	# Continuous motion uses unreliable snapshots; discrete values use reliable on-change replication.
	var synchronizer := player.get_node("Synchronizer") as MultiplayerSynchronizer
	var replication_config := synchronizer.replication_config
	_expect(
		replication_config.property_get_replication_mode(NodePath(".:position")) == SceneReplicationConfig.REPLICATION_MODE_ALWAYS,
		"La posición debe usar actualizaciones continuas no fiables para evitar colas de retransmisión."
	)
	_expect(
		replication_config.property_get_replication_mode(NodePath(".:animation_state")) == SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE,
		"El estado de animación debe enviarse de forma fiable solo cuando cambia."
	)
	_expect(
		replication_config.property_get_replication_mode(NodePath(".:health")) == SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE,
		"La salud debe enviarse de forma fiable solo cuando cambia."
	)

	# Snapshot interpolation must produce positions between samples and interpolate heading without jumps.
	var remote_previous_position := player.global_position
	var interpolation_samples: Array[Dictionary] = [
		{"timestamp_usec": 1000000, "position": Vector3.ZERO, "yaw": 0.0},
		{"timestamp_usec": 2000000, "position": Vector3(10.0, 0.0, 0.0), "yaw": PI * 0.5}
	]
	var interpolated_snapshot: Dictionary = player.call("_sample_remote_snapshot_at", 1500000, interpolation_samples)
	var interpolated_position: Vector3 = interpolated_snapshot["position"]
	_expect(
		interpolated_position.distance_to(Vector3(5.0, 0.0, 0.0)) < 0.001,
		"El render remoto debe interpolar entre dos posiciones recibidas, no saltar al último paquete."
	)
	_expect(absf(float(interpolated_snapshot["yaw"]) - PI * 0.25) < 0.001, "La orientación remota debe interpolarse entre muestras.")
	player.animation_state = &"Run"
	player.locomotion_speed = 5.4
	player.global_position += Vector3(0.0, 0.0, -0.12)
	player.call("_update_remote_visuals", 1.0 / 30.0, 0.12)
	var remote_locomotion: Node = player.get_node("HumanoidLocomotion")
	_expect(float(remote_locomotion.get("_gait_blend")) > 0.0, "Un avatar remoto debe reproducir locomoción al recibir movimiento sincronizado.")
	_expect(float(remote_locomotion.get("_phase")) > 0.0, "La zancada remota debe avanzar con la distancia interpolada.")
	player.global_position = remote_previous_position
	player.animation_state = &"Idle"
	player.locomotion_speed = 0.0

	# Let the spawned body settle onto the ground before the movement/jump integration tests.
	for _settle_frame in range(12):
		await get_tree().physics_frame
	_expect(player.is_on_floor(), "El jugador de práctica debe quedar apoyado en el suelo al iniciar.")
	var integrated_checkpoint := Vector3(0.0, 0.0, -32.0)
	world.call("_on_checkpoint_body_entered", player, 1, integrated_checkpoint)
	_expect(int(main.get("_current_checkpoint_id")) == 1, "El evento físico del checkpoint debe llegar al GameManager.")
	_expect(player.checkpoint_position == integrated_checkpoint, "El checkpoint debe actualizar la posición real de reaparición del jugador.")
	_expect(GameProfile.get_checkpoint_position() == integrated_checkpoint, "El checkpoint alcanzado debe guardarse en el perfil local.")

	var left_knee_rest: Node3D = player.get_node("VisualRoot/Pelvis/LeftHip/LeftKnee")
	var right_knee_rest: Node3D = player.get_node("VisualRoot/Pelvis/RightHip/RightKnee")
	_expect(absf(left_knee_rest.rotation.x) < 0.70, "La rodilla izquierda debe quedar casi extendida al estar quieto, sin la flexión exagerada anterior.")
	_expect(absf(right_knee_rest.rotation.x) < 0.70, "La rodilla derecha debe quedar casi extendida al estar quieto, sin la flexión exagerada anterior.")


	# Godot 4.7's built-in VirtualJoystick must use Dynamic mode and route
	# analog strengths through its four dedicated InputMap actions. The native
	# Control handles the physical touchscreen events; this headless regression
	# verifies the analog action contract and the HUD-to-player input path.
	var native_joystick := hud.get("_native_move_joystick") as VirtualJoystick
	_expect(is_instance_valid(native_joystick), "El HUD debe preparar el nodo VirtualJoystick nativo de Godot 4.7.")
	if is_instance_valid(native_joystick):
		_expect(native_joystick.joystick_mode == VirtualJoystick.JOYSTICK_DYNAMIC, "El joystick móvil debe usar el modo dinámico de Godot.")
		_expect(native_joystick.visibility_mode == VirtualJoystick.VISIBILITY_WHEN_TOUCHED, "El joystick dinámico debe aparecer solo mientras se toca.")
		_expect(native_joystick.action_left == &"touch_move_left" and native_joystick.action_right == &"touch_move_right", "El joystick debe escribir en acciones laterales táctiles dedicadas.")
		_expect(native_joystick.action_up == &"touch_move_up" and native_joystick.action_down == &"touch_move_down", "El joystick debe escribir en acciones verticales táctiles dedicadas.")
		var previous_native_visibility := native_joystick.visible
		# Perform the analog action check synchronously before the next physics
		# tick; this prevents the test input from moving the practice avatar.
		native_joystick.visible = true
		native_joystick.mouse_filter = Control.MOUSE_FILTER_STOP
		Input.action_press(&"touch_move_up", 0.67)
		hud.call("_process", 0.0)
		var native_vector := Input.get_vector("touch_move_left", "touch_move_right", "touch_move_up", "touch_move_down", 0.0)
		_expect(native_vector.y < -0.63 and native_vector.y > -0.70, "La acción analógica nativa debe conservar la intensidad del eje vertical.")
		_expect(hud.move_vector.y < -0.63, "El HUD debe transformar la entrada analógica nativa en vector de movimiento.")
		# A test-only secondary touch action must not alter joystick axes or
		# leak a real gameplay action into the following jump-height regression.
		InputMap.add_action("test_second_touch_probe")
		Input.action_press(&"test_second_touch_probe")
		hud.call("_process", 0.0)
		var vector_after_second_action := Input.get_vector("touch_move_left", "touch_move_right", "touch_move_up", "touch_move_down", 0.0)
		_expect(vector_after_second_action.distance_to(native_vector) < 0.02, "Una acción táctil independiente no debe alterar el vector del joystick.")
		Input.action_release(&"test_second_touch_probe")
		InputMap.erase_action("test_second_touch_probe")
		Input.action_release(&"touch_move_up")
		hud.call("_process", 0.0)
		var native_released_vector := Input.get_vector("touch_move_left", "touch_move_right", "touch_move_up", "touch_move_down", 0.0)
		_expect(native_released_vector.is_zero_approx(), "Liberar el eje debe dejar las acciones analógicas del joystick a cero.")
		_expect(hud.move_vector.is_zero_approx(), "El vector del HUD debe volver a cero al liberar el joystick nativo.")
		native_joystick.visible = previous_native_visibility
		native_joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE if not previous_native_visibility else Control.MOUSE_FILTER_STOP
		Input.action_release(&"touch_move_left")
		Input.action_release(&"touch_move_right")
		Input.action_release(&"touch_move_down")

	var joystick: Control = hud.get("_joystick") as Control
	var sprint_button: Button = hud.get("_sprint_button") as Button
	var joystick_center := joystick.size * 0.5
	var joystick_radius := minf(joystick.size.x, joystick.size.y) * 0.365
	_expect(float(joystick.get("deadzone")) >= 0.10, "El joystick debe filtrar pequeñas vibraciones del dedo alrededor del centro.")
	_expect(float(joystick.get("response_curve")) > 1.0, "El joystick debe priorizar precisión cerca del centro en lugar de amplificar pequeños movimientos.")
	joystick.call("_update_from_local_position", joystick_center + Vector2(joystick_radius * 0.15, 0.0))
	var precision_value: Vector2 = joystick.get("value")
	_expect(precision_value.length() < 0.04, "Una inclinación mínima debe generar una respuesta muy pequeña y controlable.")
	joystick.call("_update_from_local_position", joystick_center)
	precision_value = joystick.get("value")
	_expect(precision_value.is_zero_approx(), "El centro del joystick debe producir una entrada neutral.")
	var start_position := player.global_position
	var move_touch := InputEventScreenTouch.new()
	move_touch.index = 21
	move_touch.pressed = true
	move_touch.position = _viewport_position_for(joystick, joystick_center)
	hud.call("_input", move_touch)
	var move_drag := InputEventScreenDrag.new()
	move_drag.index = 21
	move_drag.position = _viewport_position_for(joystick, joystick_center + Vector2(0.0, -joystick_radius * 1.15))
	hud.call("_input", move_drag)
	_expect(hud.move_vector.y < -0.8, "El toque convertido desde coordenadas de pantalla debe enviar avance al HUD.")
	for _move_frame in range(12):
		await get_tree().physics_frame
	_expect(player.global_position.z < start_position.z - 0.12, "El joystick real del HUD debe desplazar al jugador hacia delante.")
	var jump_button: Button = hud.get("_jump_button") as Button
	var second_finger := InputEventScreenTouch.new()
	second_finger.index = 23
	second_finger.pressed = true
	second_finger.position = _viewport_position_for(joystick, joystick_center + Vector2(joystick_radius, 0.0))
	hud.call("_input", second_finger)
	_expect(int(hud.get("_move_touch_index")) == 21, "Un segundo dedo no debe reemplazar la mano que controla el joystick.")
	var second_finger_release := InputEventScreenTouch.new()
	second_finger_release.index = 23
	second_finger_release.pressed = false
	hud.call("_input", second_finger_release)
	_expect(hud.move_vector.y < -0.8, "Liberar el segundo dedo no debe detener el joystick principal.")

	var jump_touch := InputEventScreenTouch.new()
	jump_touch.index = 22
	jump_touch.pressed = true
	jump_touch.position = _viewport_position_for(jump_button, jump_button.size * 0.5)
	hud.call("_input", jump_touch)
	_expect(hud.get("_jump_pending") == true, "Tocar el botón SALTAR debe crear una solicitud real de salto.")
	for _jump_frame in range(3):
		await get_tree().physics_frame
	_expect(player.velocity.y > 0.0, "La solicitud del botón SALTAR debe llegar al jugador y producir velocidad vertical positiva.")
	var jump_release := InputEventScreenTouch.new()
	jump_release.index = 22
	jump_release.pressed = false
	jump_release.position = _viewport_position_for(jump_button, jump_button.size * 0.5)
	hud.call("_input", jump_release)

	var move_release := InputEventScreenTouch.new()
	move_release.index = 21
	move_release.pressed = false
	move_release.position = _viewport_position_for(joystick, joystick_center)
	hud.call("_input", move_release)
	_expect(hud.move_vector.is_zero_approx(), "Soltar el joystick real debe cortar la entrada de movimiento.")
	# Let the jump finish, then verify analog walking, full-stick running and natural braking.
	var tap_jump_apex := player.global_position.y
	for _air_frame in range(65):
		await get_tree().physics_frame
		tap_jump_apex = maxf(tap_jump_apex, player.global_position.y)
	_expect(player.is_on_floor(), "El jugador debe completar el salto y volver al suelo.")
	# Holding jump for a short, bounded window must produce a higher arc than tapping.
	hud.jump_held = true
	player.request_jump()
	var held_jump_apex := player.global_position.y
	for _hold_frame in range(10):
		await get_tree().physics_frame
		held_jump_apex = maxf(held_jump_apex, player.global_position.y)
	hud.jump_held = false
	for _held_fall_frame in range(65):
		await get_tree().physics_frame
		held_jump_apex = maxf(held_jump_apex, player.global_position.y)
	_expect(player.is_on_floor(), "El salto con altura variable debe terminar y volver al suelo.")
	_expect(held_jump_apex > tap_jump_apex + 0.20, "Mantener el botón debe producir un salto más alto que tocarlo brevemente.")
	hud.move_vector = Vector2(0.0, -0.45)
	for _walk_frame in range(36):
		await get_tree().physics_frame
	_expect(player.locomotion_speed > 1.0 and player.locomotion_speed < 4.15, "Una inclinación parcial del joystick debe producir una marcha controlada.")
	_expect(player.animation_state == &"Walk", "La velocidad intermedia debe utilizar la animación de caminar.")
	# Exercise the real HUD touch-routing path, not a synthetic Button signal.
	# Keep one finger on the movement stick while a second finger taps CORRER.
	var sprint_joystick: Control = hud.get("_joystick") as Control
	var sprint_joystick_center := sprint_joystick.size * 0.5
	var sprint_joystick_radius := minf(sprint_joystick.size.x, sprint_joystick.size.y) * 0.365
	var sprint_move_touch := InputEventScreenTouch.new()
	sprint_move_touch.index = 31
	sprint_move_touch.pressed = true
	sprint_move_touch.position = _viewport_position_for(sprint_joystick, sprint_joystick_center + Vector2(0.0, -sprint_joystick_radius * 0.68))
	hud.call("_input", sprint_move_touch)
	_expect(int(hud.get("_move_touch_index")) == 31 and hud.move_vector.y < -0.35, "El primer dedo debe seguir controlando el joystick antes de activar CORRER.")
	for _walk_baseline_frame in range(20):
		await get_tree().physics_frame
	var walking_speed_before_sprint := player.locomotion_speed
	var sprint_touch := InputEventScreenTouch.new()
	sprint_touch.index = 32
	sprint_touch.pressed = true
	sprint_touch.position = _viewport_position_for(sprint_button, sprint_button.size * 0.5)
	hud.call("_input", sprint_touch)
	_expect(hud.sprint_active and sprint_button.button_pressed, "El toque real en CORRER debe activar y reflejar el estado de sprint.")
	_expect(int(hud.get("_sprint_touch_index")) == 32, "El HUD debe capturar el segundo dedo dedicado a CORRER.")
	_expect(int(hud.get("_move_touch_index")) == 31 and hud.move_vector.y < -0.35, "Activar CORRER no debe robar ni soltar el dedo del joystick.")
	for _sprint_frame in range(32):
		await get_tree().physics_frame
	_expect(bool(player.get("_sprint_input")), "El estado táctil de CORRER debe llegar al controlador físico del personaje.")
	_expect(player.locomotion_speed > walking_speed_before_sprint + 0.9, "El sprint debe aumentar claramente la velocidad con el joystick a media inclinación.")
	_expect(player.animation_state == &"Run", "El sprint parcial debe entrar en carrera, no quedarse visualmente en marcha.")
	var run_rig: Node = player.get_node("HumanoidLocomotion")
	_expect(float(run_rig.get("_run_weight")) >= 0.55, "La intención de sprint debe activar el estilo de carrera del torso y los brazos.")
	var sprint_release := InputEventScreenTouch.new()
	sprint_release.index = 32
	sprint_release.pressed = false
	hud.call("_input", sprint_release)
	_expect(hud.sprint_active, "Soltar el dedo de CORRER no debe cancelar el modo de carrera.")
	var sprint_second_tap := InputEventScreenTouch.new()
	sprint_second_tap.index = 33
	sprint_second_tap.pressed = true
	sprint_second_tap.position = _viewport_position_for(sprint_button, sprint_button.size * 0.5)
	hud.call("_input", sprint_second_tap)
	_expect(not hud.sprint_active and not sprint_button.button_pressed, "Un segundo toque real en CORRER debe desactivar la carrera.")
	for _slow_back_frame in range(20):
		await get_tree().physics_frame
	_expect(not bool(player.get("_sprint_input")) and player.locomotion_speed < 3.0, "Al desactivar el sprint debe volver la velocidad normal.")
	var sprint_second_release := InputEventScreenTouch.new()
	sprint_second_release.index = 33
	sprint_second_release.pressed = false
	hud.call("_input", sprint_second_release)
	var sprint_move_release := InputEventScreenTouch.new()
	sprint_move_release.index = 31
	sprint_move_release.pressed = false
	hud.call("_input", sprint_move_release)
	_expect(int(hud.get("_move_touch_index")) == -1, "Soltar el primer dedo debe liberar el joystick después del sprint.")
	hud.move_vector = Vector2(0.0, -1.0)
	for _full_walk_frame in range(36):
		await get_tree().physics_frame
	_expect(
		player.locomotion_speed > 3.1 and player.locomotion_speed < 4.15,
		"El joystick a fondo sin CORRER debe conservar la velocidad de marcha."
	)
	_expect(player.animation_state == &"Walk", "La inclinación máxima del joystick no debe activar el sprint por sí sola.")
	var full_sprint_touch := InputEventScreenTouch.new()
	full_sprint_touch.index = 34
	full_sprint_touch.pressed = true
	full_sprint_touch.position = _viewport_position_for(sprint_button, sprint_button.size * 0.5)
	hud.call("_input", full_sprint_touch)
	for _full_sprint_frame in range(36):
		await get_tree().physics_frame
	_expect(
		player.locomotion_speed > 5.4 and player.animation_state == &"Run",
		"Con el joystick a fondo, CORRER debe producir un aumento claro de velocidad y activar la carrera."
	)
	var full_sprint_release := InputEventScreenTouch.new()
	full_sprint_release.index = 34
	full_sprint_release.pressed = false
	hud.call("_input", full_sprint_release)
	var full_sprint_off := InputEventScreenTouch.new()
	full_sprint_off.index = 35
	full_sprint_off.pressed = true
	full_sprint_off.position = _viewport_position_for(sprint_button, sprint_button.size * 0.5)
	hud.call("_input", full_sprint_off)
	for _return_to_walk_frame in range(30):
		await get_tree().physics_frame
	_expect(
		player.locomotion_speed > 3.1 and player.locomotion_speed < 4.15
			and player.animation_state == &"Walk",
		"Desactivar CORRER debe devolver al instante el límite de velocidad de marcha."
	)
	var full_sprint_off_release := InputEventScreenTouch.new()
	full_sprint_off_release.index = 35
	full_sprint_off_release.pressed = false
	hud.call("_input", full_sprint_off_release)
	# While a foot is in stance, its ankle pivot must remain on the captured
	# world-space support target rather than skating with the moving pelvis.
	var grounded_locomotion: Node = player.get_node("HumanoidLocomotion")
	var contact_left_ankle: Node3D = player.get_node("VisualRoot/Pelvis/LeftHip/LeftKnee/LeftAnkle")
	var contact_right_ankle: Node3D = player.get_node("VisualRoot/Pelvis/RightHip/RightKnee/RightAnkle")
	var planted_foot_verified := false
	var best_foot_contact_error := INF
	for _contact_frame in range(24):
		await get_tree().physics_frame
		# Physics interpolation is resolved in the following process frame. Read
		# the rendered ankle only after the visual IK has consumed that transform.
		await get_tree().process_frame
		if bool(grounded_locomotion.get("_left_planted")):
			var left_anchor: Vector3 = grounded_locomotion.get("_left_plant_world")
			var left_contact_error := contact_left_ankle.global_position.distance_to(left_anchor)
			best_foot_contact_error = minf(best_foot_contact_error, left_contact_error)
			if left_contact_error < 0.12:
				planted_foot_verified = true
				break
		if bool(grounded_locomotion.get("_right_planted")):
			var right_anchor: Vector3 = grounded_locomotion.get("_right_plant_world")
			var right_contact_error := contact_right_ankle.global_position.distance_to(right_anchor)
			best_foot_contact_error = minf(best_foot_contact_error, right_contact_error)
			if right_contact_error < 0.12:
				planted_foot_verified = true
				break
	_expect(planted_foot_verified, "La zancada debe fijar el tobillo al suelo tras resolver la interpolación visual; mejor error %.3f m." % best_foot_contact_error)

	hud.move_vector = Vector2.ZERO
	for _brake_frame in range(45):
		await get_tree().physics_frame
	_expect(player.locomotion_speed < 0.55, "Soltar el joystick debe frenar el cuerpo sin dejarlo deslizar indefinidamente.")

	# A right-side swipe rotates the camera independently from avatar facing.
	var camera_yaw_before := float(main.get("_camera_yaw"))
	var camera_pitch_before := float(main.get("_camera_pitch"))
	main.call("_apply_camera_axis_input", Vector2(1.0, -1.0), 0.1)
	_expect(float(main.get("_camera_yaw")) > camera_yaw_before, "El stick derecho debe invertir horizontalmente el giro de cámara.")
	_expect(float(main.get("_camera_pitch")) < camera_pitch_before, "El stick derecho debe invertir verticalmente el giro de cámara.")
	main.set("_camera_yaw", 0.0)
	main.set("_camera_pitch", 0.0)
	camera_yaw_before = float(main.get("_camera_yaw"))
	camera_pitch_before = float(main.get("_camera_pitch"))
	var viewport_size := get_viewport().get_visible_rect().size
	var camera_touch := InputEventScreenTouch.new()
	camera_touch.index = 41
	camera_touch.pressed = true
	camera_touch.position = Vector2(viewport_size.x * 0.74, viewport_size.y * 0.50)
	hud.call("_input", camera_touch)
	_expect(int(hud.get("_camera_touch_index")) == 41, "El área libre de la derecha debe capturar el dedo para girar la cámara.")
	var camera_drag := InputEventScreenDrag.new()
	camera_drag.index = 41
	camera_drag.position = camera_touch.position + Vector2(44.0, -18.0)
	hud.call("_input", camera_drag)
	_expect(float(main.get("_camera_yaw")) > camera_yaw_before, "Deslizar a la derecha debe girar horizontalmente en el sentido invertido.")
	_expect(float(main.get("_camera_pitch")) < camera_pitch_before, "Deslizar hacia arriba debe inclinar verticalmente en el sentido invertido.")
	var camera_release := InputEventScreenTouch.new()
	camera_release.index = 41
	camera_release.pressed = false
	hud.call("_input", camera_release)
	main.set("_camera_yaw", 0.0)
	main.set("_camera_pitch", 0.0)


	_expect(player.get_node_or_null("HumanoidLocomotion") != null, "El avatar debe cargar el controlador de locomoción procedural.")
	_expect(player.get_node_or_null("VisualRoot/Pelvis/LeftHip/LeftKnee/LeftAnkle") != null, "La pierna debe contener cadera, rodilla y tobillo articulados.")
	_expect(player.get_node_or_null("VisualRoot/Pelvis/RightHip/RightKnee/RightAnkle") != null, "La segunda pierna debe contener la cadena articulada completa.")
	_expect(player.get_node_or_null("VisualRoot/Pelvis/SpineLowerPivot/TorsoPivot/SpineMidPivot/SpineUpperPivot/LeftClavicle/LeftShoulder/LeftElbow") != null, "El brazo debe contener hombro y codo articulados.")
	_expect(player.get_node_or_null("VisualRoot/Pelvis/SpineLowerPivot/TorsoPivot/SpineMidPivot/SpineUpperPivot/RightClavicle/RightShoulder/RightElbow") != null, "El segundo brazo debe contener hombro y codo articulados.")
	var locomotion: Node = player.get_node("HumanoidLocomotion")
	var footstep_events: Array[Dictionary] = []
	locomotion.footstep.connect(func(world_position: Vector3, intensity: float, side: int) -> void:
		footstep_events.append({"position": world_position, "intensity": intensity, "side": side})
	)
	var skeleton := player.get_node_or_null("VisualRoot/ProceduralSkeleton") as Skeleton3D
	_expect(is_instance_valid(skeleton), "El avatar debe construir un esqueleto Skeleton3D real.")
	var skeleton_report: Dictionary = locomotion.call("get_skeleton_report")
	_expect(int(skeleton_report.get("bone_count", 0)) >= 53, "El rig Android debe disponer de al menos 53 huesos articulados.")
	_expect(bool(skeleton_report.get("pose_synced", false)), "El esqueleto debe permanecer sincronizado con el rig procedural.")
	_expect(bool(skeleton_report.get("anatomy_hierarchy_valid", false)), "La columna, el cuello, los brazos y las piernas deben respetar una jerarquía anatómica continua.")
	if is_instance_valid(skeleton):
		_expect(skeleton.find_bone("SpineMid") >= 0 and skeleton.find_bone("SpineUpper") >= 0 and skeleton.find_bone("Neck") >= 0, "El esqueleto debe incluir tres segmentos de columna, cuello y cabeza.")
		_expect(skeleton.find_bone("LeftIndexMiddle") >= 0 and skeleton.find_bone("RightLittleMiddle") >= 0, "Los cuatro dedos largos de ambas manos deben tener una falange intermedia.")
		_expect(skeleton.find_bone("LeftThumbDistal") >= 0 and skeleton.find_bone("RightLittleDistal") >= 0, "Las dos manos deben conservar sus falanges distales.")
		_expect(skeleton.find_bone("LeftToeTip") >= 0 and skeleton.find_bone("RightToeTip") >= 0, "Ambos pies deben tener articulación distal adicional.")
		var hips_bone := skeleton.find_bone("Hips")
		var spine_lower_bone := skeleton.find_bone("SpineLower")
		var spine_bone := skeleton.find_bone("Spine")
		var neck_bone := skeleton.find_bone("Neck")
		var head_bone := skeleton.find_bone("Head")
		var left_clavicle_bone := skeleton.find_bone("LeftClavicle")
		var left_upper_arm_bone := skeleton.find_bone("LeftUpperArm")
		_expect(skeleton.get_bone_parent(spine_lower_bone) == hips_bone and skeleton.get_bone_parent(spine_bone) == spine_lower_bone, "La columna debe formar una cadena continua desde la pelvis.")
		_expect(skeleton.get_bone_parent(head_bone) == neck_bone, "La cabeza debe articularse desde el cuello y no colgar directamente del tórax.")
		_expect(skeleton.get_bone_parent(left_upper_arm_bone) == left_clavicle_bone, "El brazo superior debe articularse desde su clavícula.")
	var left_hip: Node3D = player.get_node("VisualRoot/Pelvis/LeftHip")
	var left_ankle: Node3D = player.get_node("VisualRoot/Pelvis/LeftHip/LeftKnee/LeftAnkle")
	var right_ankle: Node3D = player.get_node("VisualRoot/Pelvis/RightHip/RightKnee/RightAnkle")
	var torso: Node3D = player.get_node("VisualRoot/Pelvis/SpineLowerPivot/TorsoPivot")
	var neck: Node3D = player.get_node("VisualRoot/Pelvis/SpineLowerPivot/TorsoPivot/SpineMidPivot/SpineUpperPivot/NeckPivot")
	var head: Node3D = neck.get_node("HeadPivot") as Node3D
	var left_clavicle: Node3D = player.get_node("VisualRoot/Pelvis/SpineLowerPivot/TorsoPivot/SpineMidPivot/SpineUpperPivot/LeftClavicle") as Node3D
	var left_wrist: Node3D = player.get_node("VisualRoot/Pelvis/SpineLowerPivot/TorsoPivot/SpineMidPivot/SpineUpperPivot/LeftClavicle/LeftShoulder/LeftElbow/LeftHandWrist")
	var right_wrist: Node3D = player.get_node("VisualRoot/Pelvis/SpineLowerPivot/TorsoPivot/SpineMidPivot/SpineUpperPivot/RightClavicle/RightShoulder/RightElbow/RightHandWrist")
	var left_index: Node3D = left_wrist.get_node("IndexProximal") as Node3D
	var left_index_middle: Node3D = left_index.get_node("IndexMiddle") as Node3D
	var left_index_distal: Node3D = left_index_middle.get_node("IndexDistal") as Node3D
	var right_index: Node3D = right_wrist.get_node("IndexProximal") as Node3D
	var right_index_middle: Node3D = right_index.get_node("IndexMiddle") as Node3D
	var right_index_distal: Node3D = right_index_middle.get_node("IndexDistal") as Node3D
	var left_thumb: Node3D = left_wrist.get_node("ThumbProximal") as Node3D
	var right_thumb: Node3D = right_wrist.get_node("ThumbProximal") as Node3D
	var left_toe: Node3D = left_ankle.get_node("LeftToe") as Node3D
	var left_toe_tip: Node3D = left_toe.get_node("LeftToeTip") as Node3D
	var spine_mid: Node3D = player.get_node("VisualRoot/Pelvis/SpineLowerPivot/TorsoPivot/SpineMidPivot") as Node3D
	var left_max_height: float = -INF
	var right_max_height: float = -INF
	var left_min_height: float = INF
	var right_min_height: float = INF
	var left_shoulder: Node3D = left_clavicle.get_node("LeftShoulder") as Node3D
	var left_elbow: Node3D = left_shoulder.get_node("LeftElbow") as Node3D
	var run_shoulder_swing_peak := 0.0
	var run_elbow_flex_peak := 0.0
	var run_chest_width_min := INF
	var run_chest_width_max := -INF
	for _gait_frame in range(90):
		locomotion.call("update_motion", 0.016, 5.8, &"Run", 0.0)
		var left_height: float = left_ankle.global_position.y - player.global_position.y
		var right_height: float = right_ankle.global_position.y - player.global_position.y
		left_max_height = maxf(left_max_height, left_height)
		right_max_height = maxf(right_max_height, right_height)
		left_min_height = minf(left_min_height, left_height)
		right_min_height = minf(right_min_height, right_height)
		run_shoulder_swing_peak = maxf(run_shoulder_swing_peak, absf(left_shoulder.rotation.x))
		run_elbow_flex_peak = maxf(run_elbow_flex_peak, absf(left_elbow.rotation.x))
		run_chest_width_min = minf(run_chest_width_min, torso.scale.x)
		run_chest_width_max = maxf(run_chest_width_max, torso.scale.x)
	_expect(left_max_height > 0.20, "El pie izquierdo debe elevarse durante su fase de balanceo.")
	_expect(right_max_height > 0.20, "El pie derecho debe elevarse durante la fase alterna.")
	_expect(footstep_events.size() > 0, "Cada entrada del pie en apoyo debe emitir un evento de pisada.")
	_expect(run_shoulder_swing_peak > 0.45, "La carrera debe aumentar el recorrido alterno de hombros y brazos.")
	_expect(run_elbow_flex_peak > 0.45, "Los codos deben recoger los brazos durante la carrera.")
	_expect(run_chest_width_max - run_chest_width_min > 0.002, "La respiración debe seguir expandiendo el tórax mientras el personaje corre.")
	var planted_normal: Vector3 = locomotion.get("_left_plant_normal")
	_expect(absf(planted_normal.length() - 1.0) < 0.05, "El contacto de pie debe conservar una normal de superficie normalizada.")
	var audio_footsteps: Dictionary = AudioManager.get_footstep_report()
	_expect(int(audio_footsteps.get("variants", 0)) >= 2, "El audio 3D debe preparar variaciones reutilizables de pisada.")
	_expect(int(audio_footsteps.get("emitter_count", 0)) > 0, "Los contactos del rig deben crear emisores 3D de pasos.")
	_expect(absf(left_min_height - 0.13) < 0.08, "El pie izquierdo debe recuperar la altura de apoyo.")
	_expect(absf(right_min_height - 0.13) < 0.08, "El pie derecho debe recuperar la altura de apoyo.")
	_expect(absf(left_hip.rotation.x) > 0.05, "La locomoción debe resolver una zancada visible al correr.")
	locomotion.call("update_motion", 0.1, 5.8, &"Run", 0.8)
	# Check the immediate counter-rotation on the same simulation step that
	# changes heading, before advancing the turn-recovery frames below.
	_expect(absf(torso.rotation.z) > 0.04, "El torso debe compensar visualmente un giro rápido.")
	_expect(absf(left_wrist.rotation.x) > 0.01, "Las muñecas deben articularse durante la carrera.")
	_expect(absf(left_index.rotation.x) > 0.10, "La falange proximal debe flexionarse de forma visible al correr.")
	_expect(absf(left_index_middle.rotation.x) > 0.07, "La falange intermedia debe seguir a la proximal con una flexión propia.")
	_expect(absf(left_index_distal.rotation.x) > 0.04, "La falange distal también debe articularse durante la locomoción.")
	_expect(absf(right_index.rotation.x) > 0.10 and absf(right_index_middle.rotation.x) > 0.05, "La mano derecha debe animar sus propias falanges.")
	_expect(left_thumb.position.x > 0.0 and right_thumb.position.x < 0.0, "Los pulgares deben estar reflejados anatómicamente y orientados hacia el centro del cuerpo.")
	_expect(absf(left_index.rotation.z) > 0.04 and absf(right_index.rotation.z) > 0.04, "Los dedos deben abrirse y separarse, no limitarse a girar como una pieza rígida.")
	_expect(absf(spine_mid.rotation.x) + absf(spine_mid.rotation.y) + absf(spine_mid.rotation.z) > 0.001, "El segmento medio de columna debe recibir una pose aditiva.")
	_expect(absf(neck.rotation.x) + absf(neck.rotation.y) + absf(neck.rotation.z) > 0.001, "El cuello debe compensar la rotación del tórax durante la carrera.")
	_expect(absf(head.rotation.x) + absf(head.rotation.y) + absf(head.rotation.z) > 0.001, "La cabeza debe estabilizarse mediante su propia articulación.")
	_expect(is_instance_valid(left_clavicle), "La clavícula debe existir como articulación independiente del brazo.")
	_expect(int(skeleton_report.get("finger_bone_count", 0)) >= 28, "El informe debe contabilizar las falanges adicionales de ambas manos.")
	_expect(int(skeleton_report.get("animated_joint_count", 0)) >= 53, "Todas las articulaciones deben estar enlazadas al esqueleto runtime.")
	var toe_articulation_peak := 0.0
	var toe_tip_articulation_peak := 0.0
	for _toe_frame in range(24):
		locomotion.call("update_motion", 0.016, 5.8, &"Run", 0.8, Vector3.UP, true, 0.12)
		toe_articulation_peak = maxf(toe_articulation_peak, absf(left_toe.rotation.x))
		toe_tip_articulation_peak = maxf(toe_tip_articulation_peak, absf(left_toe_tip.rotation.x))
	_expect(toe_articulation_peak > 0.02, "Los dedos del pie deben participar en el despegue de cada zancada.")
	_expect(toe_tip_articulation_peak > 0.005, "La articulación distal del pie debe acompañar el despegue.")
	if is_instance_valid(skeleton):
		var forearm_bone := skeleton.find_bone("LeftForearm")
		_expect(forearm_bone >= 0 and skeleton.get_bone_count() >= int(skeleton_report.get("bone_count", 0)), "La cadena de antebrazo debe estar representada en el Skeleton3D.")
	player.set("facing_yaw", 0.8)
	player.call("_process", 1.0)
	var visual_root: Node3D = player.get_node("VisualRoot")
	_expect(absf(wrapf(visual_root.rotation.y - 0.8 + PI, 0.0, TAU) - PI) < 0.01, "El rig visual debe aplicar la orientación replicada.")
	# A sudden stop must add a controlled knee bend and backward torso counterbalance.
	locomotion.call("update_motion", 0.016, 0.0, &"Walk", 0.8)
	locomotion.call("update_motion", 0.016, 0.0, &"Walk", 0.8)
	_expect(torso.rotation.x > -0.08, "La frenada debe contrarrestar la inercia inclinando el torso hacia atrás.")

	# Breathing must remain visible at rest after the gait settles, moving the
	# chest volume rather than only bobbing the pelvis.
	var idle_chest_width_min := INF
	var idle_chest_width_max := -INF
	for _breath_frame in range(240):
		locomotion.call("update_motion", 0.016, 0.0, &"Idle", 0.8)
		idle_chest_width_min = minf(idle_chest_width_min, torso.scale.x)
		idle_chest_width_max = maxf(idle_chest_width_max, torso.scale.x)
	_expect(idle_chest_width_max - idle_chest_width_min > 0.002, "La respiración en reposo debe expandir y relajar el pecho con un ciclo visible.")

	# When movement stops, both feet must settle back onto the support plane.
	for _frame_index in range(24):
		locomotion.call("update_motion", 0.05, 0.0, &"Idle", 0.8)
	var left_contact_height: float = left_ankle.global_position.y - player.global_position.y
	var right_contact_height: float = right_ankle.global_position.y - player.global_position.y
	_expect(absf(left_contact_height - 0.13) < 0.10, "El pie izquierdo debe volver al plano del suelo al detenerse.")
	_expect(absf(right_contact_height - 0.13) < 0.10, "El pie derecho debe volver al plano del suelo al detenerse.")

	locomotion.call("notify_landing")
	locomotion.call("update_motion", 0.1, 0.0, &"Land", 0.8)
	locomotion.call("notify_hit", 0.9)
	locomotion.call("update_motion", 0.016, 0.0, &"Hit", 0.8)
	_expect(float(locomotion.get("_hit_amount")) > 0.5, "El rig debe activar una reacción amortiguada al recibir daño.")
	_expect(absf(float(locomotion.get("_hit_side"))) > 0.5, "La reacción al impacto debe conservar un lado de compensación.")
	var pelvis: Node3D = player.get_node("VisualRoot/Pelvis")
	_expect(pelvis.position.y < 1.10, "El aterrizaje debe producir una compresión corporal amortiguada.")
	var torso_scale_after_landing: Vector3 = torso.scale
	_expect(torso_scale_after_landing.y < 1.0, "El torso debe comprimirse al absorber el impacto del aterrizaje.")

	# The gait must follow measured capsule displacement, not a smoothed speed
	# estimate. A stationary body must not cycle its feet in place.
	var walk_cycle_distance := float(locomotion.call("get_step_cycle_distance"))
	_expect(walk_cycle_distance >= 2.65 and walk_cycle_distance <= 3.60, "La cadencia de la zancada debe usar distancias calibradas para caminar y correr.")
	var phase_before_step := float(locomotion.get("_phase"))
	locomotion.call("update_motion", 0.016, 6.0, &"Run", 0.0, Vector3.UP, true, 0.12)
	var phase_after_step := float(locomotion.get("_phase"))
	var smoothed_speed_after_step := float(locomotion.get("_smoothed_speed"))
	var speed_ratio_after_step := clampf(smoothed_speed_after_step / 6.7, 0.0, 1.0)
	var cycle_distance_after_step := float(locomotion.call("get_step_cycle_distance"))
	_expect(absf(wrapf(phase_after_step - phase_before_step, 0.0, TAU) - (0.12 * TAU / cycle_distance_after_step)) < 0.08, "La zancada debe avanzar en proporción a la distancia real recorrida.")
	var phase_before_stop := float(locomotion.get("_phase"))
	locomotion.call("update_motion", 0.016, 6.0, &"Run", 0.0, Vector3.UP, true, 0.0)
	_expect(absf(float(locomotion.get("_phase")) - phase_before_stop) < 0.0001, "Los pies no deben ciclar cuando el cuerpo no se desplaza.")

	# Forward acceleration leans the chest into the movement, while braking
	# shifts the torso backwards to counterbalance the body mass.
	player.velocity = Vector3.ZERO
	locomotion.call("update_motion", 0.016, 0.0, &"Idle", 0.0)
	player.velocity = Vector3(0.0, 0.0, -5.0)
	locomotion.call("update_motion", 0.12, 5.0, &"Run", 0.0)
	var acceleration_lean_pitch := torso.rotation.x
	_expect(acceleration_lean_pitch < 0.0, "La aceleración hacia delante debe inclinar el torso hacia delante.")
	player.velocity = Vector3.ZERO
	locomotion.call("update_motion", 0.12, 0.0, &"Idle", 0.0)
	_expect(torso.rotation.x > acceleration_lean_pitch, "La frenada debe desplazar el torso hacia atrás para compensar la inercia.")

	# Takeoff anticipation lifts and unloads the hips before the airborne pose.
	locomotion.call("notify_takeoff")
	locomotion.call("update_motion", 0.016, 0.0, &"Jump", 0.0, Vector3.UP, false)
	_expect(float(locomotion.get("_takeoff_amount")) > 0.0, "El salto debe iniciar una anticipación corporal amortiguada.")
	_expect(pelvis.position.y < 1.10, "La pelvis debe bajar brevemente para preparar la impulsión del salto.")

	# Enter the physical finish zone with the actual player body. The game loop
	# must detect the arrival and return to the persistent world automatically.
	player.global_position = Vector3(0.0, 0.0, -54.0)
	player.velocity = Vector3.ZERO
	player.force_update_transform()
	for _finish_frame in range(3):
		await get_tree().physics_frame
	_expect(bool(main.get("_expedition_completed")), "Entrar en la zona física de meta debe completar la expedición automáticamente.")
	_expect(not bool(main.get("_victory_reached")), "La finalización automática no debe dejar al jugador congelado por un panel modal.")
	_expect(String(main.get("_active_level_id")) == "open_world" and bool(main.get("_free_exploration_mode")), "Completar una expedición debe volver automáticamente al mundo abierto.")
	main.call("apply_open_world_transition", true)
	_expect(String(main.get("_active_level_id")) == "open_world" and bool(main.get("_free_exploration_mode")), "El retorno manual también debe mantener la partida dentro del mundo abierto.")
	_expect(not bool(main.get("_victory_reached")) and bool(main.get("_expedition_completed")), "La expedición debe quedar registrada sin mantener bloqueado al jugador.")
	_expect(not (world.get_node("FinishTrigger") as Area3D).monitoring, "En mundo abierto, la meta antigua no debe volver a activar el resultado.")
	_expect(not bool(gameplay_hud.get("_victory_panel").visible), "El regreso al mundo debe cerrar el panel de resultado.")
	_expect(bool(gameplay_hud.get("_jump_button").visible) and bool(gameplay_hud.get("_sprint_button").visible), "El regreso al mundo debe volver a habilitar los controles.")
	_expect((main.get("local_player") as PlayerAvatar).global_position.distance_to(world.get_camp_spawn_position(0)) < 0.1, "La opción de campamento debe devolver al jugador al centro de operaciones.")
	_expect(GameProfile.get_resumable_level_id() == "open_world", "Tras salir de una expedición, la partida reanudable debe volver a ser el mundo abierto.")
	_expect(GameProfile.get_checkpoint_position("open_world").distance_to(world.get_camp_spawn_position(0)) < 0.1, "El regreso al campamento debe actualizar la posición persistente, aunque conserve el mismo ID de punto de control.")
	var test_respawn_position := Vector3(0.0, 0.0, -32.0)
	player.set_checkpoint(test_respawn_position)
	player.respawn(test_respawn_position)
	_expect(player.global_position.distance_to(test_respawn_position) < 0.01, "El jugador debe reaparecer en el último punto de control guardado.")

	# Run the high-refresh mirror budget check after the hand/finger and gait
	# assertions so this diagnostic loop cannot change their procedural phase.
	var skeleton_syncs_before_high_refresh := int(locomotion.call("get_skeleton_report").get("pose_sync_count", 0))
	for _high_refresh_frame in range(120):
		locomotion.call("update_motion", 1.0 / 120.0, 5.8, &"Run", 0.0, Vector3.UP, true, 0.008)
	var skeleton_syncs_after_high_refresh := int(locomotion.call("get_skeleton_report").get("pose_sync_count", 0))
	_expect(
		skeleton_syncs_after_high_refresh - skeleton_syncs_before_high_refresh <= 62,
		"El rig visible puede animarse a 120 Hz sin volver a escribir las 53 articulaciones del esqueleto espejo a 120 Hz."
	)

	var monitor = PERFORMANCE_MONITOR_SCRIPT.new()
	monitor.record_frame(0.010)
	monitor.record_frame(0.020)
	monitor.record_frame(0.030)
	var snapshot: Dictionary = monitor.get_snapshot()
	_expect(int(snapshot["sample_count"]) == 3, "El monitor debe conservar las muestras.")
	_expect(absf(float(snapshot["frame_ms_avg"]) - 20.0) < 0.01, "La media de frame time debe calcularse correctamente.")
	_expect(absf(float(snapshot["frame_ms_p95"]) - 30.0) < 0.01, "El P95 debe calcularse correctamente.")
	_expect(absf(float(snapshot["frame_ms_p99"]) - 30.0) < 0.01, "El P99 debe calcularse correctamente para detectar picos tardíos.")
	_expect(snapshot.has("engine_process_ms") and snapshot.has("physics_process_ms"), "El diagnóstico debe separar el coste de motor y física del tiempo total de fotograma.")
	_expect(snapshot.get("engine_process_ms", -1.0) >= 0.0 and snapshot.get("physics_process_ms", -1.0) >= 0.0, "Los tiempos del motor y la física deben estar expresados como valores válidos.")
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


func _viewport_position_for(control: CanvasItem, local_position: Vector2) -> Vector2:
	return control.get_global_transform_with_canvas() * local_position

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failed = true
	push_error("JUNTOS_SMOKE_TEST: " + message)
