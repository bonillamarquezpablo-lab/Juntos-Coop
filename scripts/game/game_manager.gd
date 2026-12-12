extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player_avatar.tscn")
const PERFORMANCE_MONITOR_SCRIPT = preload("res://scripts/core/performance_monitor.gd")
const ADAPTIVE_RENDER_QUALITY_SCRIPT = preload("res://scripts/core/adaptive_render_quality.gd")
const ZONE_LEVEL_CATALOG_SCRIPT = preload("res://scripts/core/zone_level_catalog.gd")
const MAX_PLAYERS: int = 2
const DEFAULT_LEVEL_ID: String = "forest_trial_01"
const OPEN_WORLD_LEVEL_ID: String = "open_world"
const CAMERA_COLLISION_INTERVAL: float = 1.0 / 30.0
const CAMERA_CLEARANCE_RADIUS: float = 0.22
const DEFAULT_CHECKPOINT_POSITION: Vector3 = Vector3(0.0, 0.0, 2.0)

@onready var world: WorldBuilder = $World
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner

var players: Dictionary = {}
var local_player: PlayerAvatar
var main_camera: Camera3D
var _camera_shapecast: ShapeCast3D
var menu: MainMenu
var hud: GameHUD
var performance_monitor: PerformanceMonitor
var adaptive_render_quality: AdaptiveRenderQuality
var is_solo_mode: bool = false
var _active_level_id: String = OPEN_WORLD_LEVEL_ID
var _game_started: bool = false
var _dedicated_server: bool = false
var _gate_open: bool = false
var _collected_hearts: Dictionary = {}
var _collected_pickups: Dictionary = {}
var _collected_score_pickups: Dictionary = {}
var _discovered_locations: Dictionary = {}
var _score_points: int = 0
var _victory_reached: bool = false
var _free_exploration_mode: bool = false
var _expedition_completed: bool = false
var _metric_timer: float = 0.0
var _pad_visual_state: Array[bool] = [false, false]
var _camera_look_target: Vector3 = Vector3.ZERO
var _camera_resolved_position: Vector3 = Vector3.ZERO
var _camera_obstruction_timer: float = 0.0
var _camera_has_obstruction: bool = false
var _camera_obstruction_distance: float = INF
var _camera_cast_excluded_player: Node3D
var _camera_yaw: float = 0.0
var _camera_pitch: float = 0.0
var _current_checkpoint_id: int = 0
var _current_checkpoint_position: Vector3 = DEFAULT_CHECKPOINT_POSITION
var _run_elapsed_seconds: float = 0.0
var _elapsed_save_timer: float = 0.0
var _run_timer_started: bool = false
var _world_loading_layer: CanvasLayer
var _world_loading_status: Label
var _world_loading_progress: ProgressBar
var _nearby_camp_station_id: String = ""

func _ready() -> void:
	_dedicated_server = NetworkSession.is_dedicated_server_requested()
	if not _dedicated_server:
		performance_monitor = PERFORMANCE_MONITOR_SCRIPT.new()
		performance_monitor.name = "PerformanceMonitor"
		add_child(performance_monitor)
		adaptive_render_quality = ADAPTIVE_RENDER_QUALITY_SCRIPT.new()
		adaptive_render_quality.name = "AdaptiveRenderQuality"
		add_child(adaptive_render_quality)
		var target_fps := MobilePerformanceProfile.get_target_fps()
		performance_monitor.set_target_fps(target_fps)
		adaptive_render_quality.set_target_fps(target_fps)
	player_spawner.spawn_function = Callable(self, "_spawn_player")
	_connect_network_signals()
	world.checkpoint_activated.connect(_on_checkpoint_activated)
	world.item_collected.connect(_on_world_item_collected)
	world.score_pickup_collected.connect(_on_score_pickup_collected)
	world.location_discovered.connect(_on_world_location_discovered)
	world.camp_station_entered.connect(_on_camp_station_entered)
	world.camp_station_exited.connect(_on_camp_station_exited)
	world.hazard_contact.connect(_on_hazard_contact)
	world.world_build_progress.connect(_on_world_build_progress)
	world.world_build_completed.connect(_on_world_build_completed, CONNECT_ONE_SHOT)

	if _dedicated_server:
		# Do not accept peers while the authoritative world is still being built.
		# This keeps server snapshots, spawn positions and collision state aligned
		# with the exact same ready barrier used by local players.
		if not world.is_world_ready():
			await world.world_build_completed
		_active_level_id = OPEN_WORLD_LEVEL_ID
		_free_exploration_mode = true
		_current_checkpoint_id = 1
		_current_checkpoint_position = world.get_camp_spawn_position(0)
		_run_timer_started = false
		world.set_active_level(DEFAULT_LEVEL_ID)
		world.set_free_exploration_mode(true)
		world.set_gate_open(true)
		ObjectiveTracker.begin_exploration(world.get_discovered_count(), world.get_discovery_total())
		var result := NetworkSession.start_online_server(
			NetworkSession.get_server_port_from_environment(),
			NetworkSession.get_server_bind_address_from_environment()
		)
		if result != OK:
			push_error("JUNTOS_SERVER: arranque cancelado por un error de configuración.")
			get_tree().quit(1)
			return
		_game_started = true
		return

	_build_camera()
	_build_menu()
	menu.visible = false
	_build_world_loading_overlay()
	if world.is_world_ready():
		_on_world_build_completed()

func _process(delta: float) -> void:
	if _game_started and is_instance_valid(performance_monitor):
		performance_monitor.record_frame(delta)
	if _game_started and _run_timer_started and not _victory_reached:
		# The authoritative dedicated server owns the session clock. Clients
		# advance a display clock locally, but receive the server value in snapshots
		# and use the authoritative value when the finish event is replicated.
		_run_elapsed_seconds += delta
		if not _dedicated_server:
			_elapsed_save_timer += delta
			if _elapsed_save_timer >= 10.0:
				_elapsed_save_timer = 0.0
				GameProfile.save_elapsed_seconds(_run_elapsed_seconds, _active_level_id)
				if _free_exploration_mode and is_instance_valid(local_player):
					_current_checkpoint_id = 1
					_current_checkpoint_position = local_player.global_position
					GameProfile.save_checkpoint_position(1, _current_checkpoint_position, OPEN_WORLD_LEVEL_ID)
	if not _game_started:
		return
	if not _dedicated_server and not is_instance_valid(local_player):
		local_player = players.get(_get_local_peer_id())
	if not _dedicated_server and is_instance_valid(local_player) and is_instance_valid(main_camera):
		# Closer shoulder camera: the character remains readable on a phone and
		# velocity look-ahead gives the player room to see where they are heading.
		var horizontal_velocity := Vector3(local_player.velocity.x, 0.0, local_player.velocity.z)
		var desired_camera_position := local_player.global_position + _camera_offset_for_yaw(_camera_yaw, _camera_pitch)
		desired_camera_position += horizontal_velocity * 0.10
		var support_normal := local_player.get_floor_normal() if local_player.is_on_floor() else Vector3.UP
		var vertical_lead := clampf(local_player.velocity.y * 0.025, -0.10, 0.12)
		var desired_look_target := local_player.global_position + Vector3(0.0, 1.28 + vertical_lead, 0.0)
		desired_look_target += horizontal_velocity * 0.17
		desired_look_target += (support_normal - Vector3.UP) * 0.12
		if _camera_look_target == Vector3.ZERO:
			_camera_look_target = desired_look_target
		else:
			_camera_look_target = _camera_look_target.lerp(desired_look_target, 1.0 - exp(-delta * 18.0))
		_camera_obstruction_timer -= delta
		if _camera_obstruction_timer <= 0.0:
			_camera_obstruction_timer = CAMERA_COLLISION_INTERVAL
			if is_instance_valid(_camera_shapecast):
				if _camera_cast_excluded_player != local_player:
					_camera_shapecast.clear_exceptions()
					_camera_shapecast.add_exception(local_player)
					_camera_cast_excluded_player = local_player
				_camera_shapecast.global_transform = Transform3D(Basis.IDENTITY, _camera_look_target)
				_camera_shapecast.target_position = desired_camera_position - _camera_look_target
				_camera_shapecast.force_shapecast_update()
				_camera_has_obstruction = _camera_shapecast.is_colliding()
				if _camera_has_obstruction:
					var safe_fraction := clampf(
						_camera_shapecast.get_closest_collision_safe_fraction(),
						0.0,
						1.0
					)
					_camera_obstruction_distance = maxf(
						_camera_look_target.distance_to(desired_camera_position) * safe_fraction - 0.055,
						0.28
					)
				else:
					_camera_obstruction_distance = INF
		var camera_target := desired_camera_position
		var camera_vector := desired_camera_position - _camera_look_target
		var camera_distance := camera_vector.length()
		if _camera_has_obstruction and camera_distance > _camera_obstruction_distance and camera_distance > 0.001:
			camera_target = _camera_look_target + camera_vector / camera_distance * _camera_obstruction_distance
		_camera_resolved_position = camera_target
		var camera_response := float(GameProfile.get_setting("camera_response", 9.0))
		var current_camera_distance := main_camera.global_position.distance_to(_camera_look_target)
		var resolved_camera_distance := camera_target.distance_to(_camera_look_target)
		var contracting_into_clearance := _camera_has_obstruction and current_camera_distance > resolved_camera_distance + 0.08
		if contracting_into_clearance:
			# Move inward promptly so the camera does not spend several frames
			# behind a wall after a new obstruction has been detected. Recovery
			# back to the preferred distance remains smoothly interpolated.
			var contraction := 1.0 - exp(-delta * maxf(camera_response * 3.5, 28.0))
			main_camera.global_position = main_camera.global_position.lerp(_camera_resolved_position, contraction)
		else:
			main_camera.global_position = main_camera.global_position.lerp(_camera_resolved_position, 1.0 - exp(-delta * camera_response))
		main_camera.look_at(_camera_look_target, Vector3.UP)
		var target_fov := _camera_fov_for_speed(local_player.locomotion_speed)
		main_camera.fov = lerpf(main_camera.fov, target_fov, 1.0 - exp(-delta * 3.2))
	if is_instance_valid(hud):
		_metric_timer += delta
		if _metric_timer >= 0.5:
			_metric_timer = 0.0
			performance_monitor.set_render_scale(adaptive_render_quality.get_render_scale() if is_instance_valid(adaptive_render_quality) else 1.0)
			var snapshot: Dictionary = performance_monitor.get_snapshot()
			hud.update_metrics(snapshot, players.size(), _collected_hearts.size())
			var progress: Dictionary = GameProfile.get_level_progress(_active_level_id)
			hud.update_run_status(_run_elapsed_seconds, _current_checkpoint_id, _collected_hearts.size(), float(progress.get("best_time_seconds", 0.0)), _score_points)

func _physics_process(_delta: float) -> void:
	if not _game_started:
		return
	if _victory_reached:
		if not _dedicated_server and is_instance_valid(local_player):
			local_player.set_move_input(Vector2.ZERO, _camera_yaw)
			local_player.set_sprint_input(false)
			local_player.set_jump_hold(false)
		return
	if not _dedicated_server and is_instance_valid(local_player) and is_instance_valid(hud):
		var camera_input := Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down", 0.18)
		if camera_input.length_squared() > 0.025:
			_apply_camera_axis_input(camera_input, _delta)
		local_player.set_move_input(
			hud.move_vector * float(GameProfile.get_setting("movement_sensitivity", 1.0)),
			_camera_yaw
		)
		local_player.set_sprint_input(hud.sprint_active or Input.is_action_pressed("sprint"))
		local_player.set_jump_hold(hud.jump_held or Input.is_action_pressed("jump"))
		if hud.consume_jump_request() or Input.is_action_just_pressed("jump"):
			local_player.request_jump()
	if not NetworkSession.is_active() or multiplayer.is_server():
		_update_objectives()

func _apply_camera_axis_input(camera_input: Vector2, delta: float) -> void:
	# Reverse both camera axes consistently for the touchscreen and gamepad.
	_camera_yaw = wrapf(_camera_yaw + camera_input.x * 2.4 * delta, -PI, PI)
	_camera_pitch = clampf(_camera_pitch + camera_input.y * 1.7 * delta, -0.25, 0.36)

func _camera_fov_for_speed(horizontal_speed: float) -> float:
	# A subtle, speed-linked lens change communicates acceleration without
	# widening the view enough to distort the phone-sized third-person framing.
	var sprint_blend := smoothstep(3.2, 5.8, clampf(horizontal_speed, 0.0, 7.0))
	return lerpf(58.0, 61.5, sprint_blend)

func _camera_offset_for_yaw(camera_yaw: float, camera_pitch: float = 0.0) -> Vector3:
	# Camera yaw is deliberately independent of avatar facing. Movement is
	# transformed through this stable heading, so holding right does not create
	# a circular path while the shoulder camera follows the character.
	var base_elevation := atan2(6.0, 7.45)
	var elevation := clampf(base_elevation + camera_pitch, 0.35, 0.96)
	var distance := sqrt(6.0 * 6.0 + 7.45 * 7.45)
	var offset := Vector3(0.38, sin(elevation) * distance, cos(elevation) * distance)
	return offset.rotated(Vector3.UP, camera_yaw)

func _on_camera_look_changed(delta: Vector2) -> void:
	# A right/down drag now rotates the view in the opposite direction
	# from the previous build, matching the inverted gamepad axes.
	_camera_yaw = wrapf(_camera_yaw + delta.x * 0.0065, -PI, PI)
	_camera_pitch = clampf(_camera_pitch + delta.y * 0.0045, -0.25, 0.36)

func _build_camera() -> void:
	main_camera = Camera3D.new()
	main_camera.name = "GameCamera"
	main_camera.position = Vector3(0.38, 6.0, 7.45)
	main_camera.current = true
	main_camera.fov = 58.0
	main_camera.near = 0.06
	main_camera.far = 1300.0
	add_child(main_camera)
	_camera_shapecast = ShapeCast3D.new()
	_camera_shapecast.name = "CameraObstructionCast"
	_camera_shapecast.collision_mask = PhysicsLayers.WORLD
	_camera_shapecast.collide_with_areas = false
	_camera_shapecast.collide_with_bodies = true
	_camera_shapecast.max_results = 1
	_camera_shapecast.margin = 0.03
	var camera_clearance_shape := SphereShape3D.new()
	camera_clearance_shape.radius = CAMERA_CLEARANCE_RADIUS
	_camera_shapecast.shape = camera_clearance_shape
	_camera_shapecast.enabled = true
	add_child(_camera_shapecast)

func _build_menu() -> void:
	menu = MainMenu.new()
	add_child(menu)
	menu.play_solo_requested.connect(_start_solo)
	menu.continue_solo_requested.connect(_continue_solo)
	menu.host_requested.connect(_start_host)
	menu.join_requested.connect(_join_host)
	menu.online_join_requested.connect(_join_online)


func _build_world_loading_overlay() -> void:
	_world_loading_layer = CanvasLayer.new()
	_world_loading_layer.name = "WorldLoadingOverlay"
	_world_loading_layer.layer = 100
	add_child(_world_loading_layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_world_loading_layer.add_child(root)

	var background := ColorRect.new()
	background.color = Color("#071522")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(310.0, 142.0)
	center.add_child(panel)

	var margins := MarginContainer.new()
	margins.add_theme_constant_override("margin_left", 22)
	margins.add_theme_constant_override("margin_right", 22)
	margins.add_theme_constant_override("margin_top", 20)
	margins.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margins)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margins.add_child(layout)

	var title := Label.new()
	title.text = "JUNTOS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#f4f3e8"))
	layout.add_child(title)

	_world_loading_status = Label.new()
	_world_loading_status.text = "Preparando el mundo…"
	_world_loading_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_loading_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_world_loading_status.add_theme_font_size_override("font_size", 13)
	_world_loading_status.add_theme_color_override("font_color", Color("#a8bec3"))
	layout.add_child(_world_loading_status)

	_world_loading_progress = ProgressBar.new()
	_world_loading_progress.min_value = 0.0
	_world_loading_progress.max_value = 100.0
	_world_loading_progress.value = 0.0
	_world_loading_progress.show_percentage = true
	_world_loading_progress.custom_minimum_size.y = 12.0
	layout.add_child(_world_loading_progress)

func _on_world_build_progress(stage: String, progress: float) -> void:
	if is_instance_valid(_world_loading_status):
		_world_loading_status.text = stage
	if is_instance_valid(_world_loading_progress):
		_world_loading_progress.value = clampf(progress, 0.0, 1.0) * 100.0

func _on_world_build_completed() -> void:
	_restore_world_discoveries(GameProfile.get_world_discoveries())
	if is_instance_valid(_world_loading_progress):
		_world_loading_progress.value = 100.0
	if is_instance_valid(_world_loading_status):
		_world_loading_status.text = "¡Todo preparado!"
	if is_instance_valid(menu):
		menu.visible = true
	if is_instance_valid(_world_loading_layer):
		_world_loading_layer.queue_free()
		_world_loading_layer = null


func _connect_network_signals() -> void:
	NetworkSession.peer_connected.connect(_on_peer_connected)
	NetworkSession.peer_disconnected.connect(_on_peer_disconnected)
	NetworkSession.connected_to_server.connect(_on_connected_to_server)
	NetworkSession.connection_failed.connect(_on_connection_failed)
	NetworkSession.server_disconnected.connect(_on_server_disconnected)
	NetworkSession.status_changed.connect(_on_network_status_changed)

func _start_solo() -> void:
	_active_level_id = OPEN_WORLD_LEVEL_ID
	GameProfile.begin_new_run(_active_level_id)
	GameProfile.record_checkpoint(1, world.get_camp_spawn_position(0), _active_level_id)
	_start_solo_from_profile(false)

func _continue_solo() -> void:
	_active_level_id = GameProfile.get_resumable_level_id()
	if _active_level_id.is_empty() or not GameProfile.has_saved_run(_active_level_id):
		_start_solo()
		return
	if _active_level_id not in [OPEN_WORLD_LEVEL_ID, DEFAULT_LEVEL_ID, "forest_root_bridge", "mountain_wind_pass"]:
		_start_solo()
		return
	_start_solo_from_profile(true)

func _start_solo_from_profile(resume_saved_run: bool) -> void:
	NetworkSession.shutdown(false)
	var open_world := _active_level_id == OPEN_WORLD_LEVEL_ID
	world.set_active_level(DEFAULT_LEVEL_ID if open_world else _active_level_id)
	world.set_free_exploration_mode(open_world)
	_free_exploration_mode = open_world
	_expedition_completed = false
	is_solo_mode = true
	players.clear()
	_collected_hearts.clear()
	_collected_pickups.clear()
	_collected_score_pickups.clear()
	_score_points = GameProfile.get_score_points(_active_level_id) if resume_saved_run else 0
	_gate_open = true
	_victory_reached = false
	_current_checkpoint_id = GameProfile.get_checkpoint_id(_active_level_id) if resume_saved_run else (1 if open_world else 0)
	_current_checkpoint_position = (
		GameProfile.get_checkpoint_position(_active_level_id)
		if _current_checkpoint_id > 0
		else world.get_camp_spawn_position(0) if open_world
		else world.get_level_spawn_position(_active_level_id)
	)
	_run_elapsed_seconds = GameProfile.get_elapsed_seconds(_active_level_id) if resume_saved_run else 0.0
	_elapsed_save_timer = 0.0
	_run_timer_started = true
	if resume_saved_run:
		for collectible_id: int in GameProfile.get_collected_ids(_active_level_id):
			_collected_hearts[collectible_id] = true
		for pickup_id: int in GameProfile.get_collected_pickup_ids(_active_level_id):
			_collected_pickups[pickup_id] = true
		for score_pickup_id: int in GameProfile.get_collected_score_pickup_ids(_active_level_id):
			_collected_score_pickups[score_pickup_id] = true
	InventoryService.clear()
	if resume_saved_run:
		InventoryService.restore(GameProfile.get_inventory_snapshot(_active_level_id))
	InventoryService.set_count(&"memory_fragment", _collected_hearts.size())
	if open_world:
		ObjectiveTracker.begin_exploration(world.get_discovered_count(), world.get_discovery_total())
	else:
		ObjectiveTracker.begin_level(false, world.HEART_POSITIONS.size())
		ObjectiveTracker.restore_progress(_collected_hearts.size(), true, false)
		_apply_level_objective_text()
	world.reset_collectibles()
	world.reset_item_pickups()
	world.reset_score_pickups()
	world.set_free_exploration_mode(open_world)
	for collectible_id: Variant in _collected_hearts.keys():
		world.set_heart_collected(int(collectible_id))
	for pickup_id: Variant in _collected_pickups.keys():
		world.set_item_collected(int(pickup_id))
	for pickup_id: Variant in _collected_score_pickups.keys():
		world.set_score_pickup_collected(int(pickup_id))
	world.set_active_checkpoint(_current_checkpoint_id)
	world.set_gate_open(true)
	var player := _spawn_player(1) as PlayerAvatar
	player.position = _current_checkpoint_position + Vector3(-2.2, 0.0, 0.0)
	player.set_checkpoint(_current_checkpoint_position)
	add_child(player)
	local_player = player
	var status := (
		"Partida recuperada · Campamento central." if resume_saved_run and open_world
		else "Partida recuperada · Punto de control %d." % _current_checkpoint_id if resume_saved_run
		else "Bienvenido al campamento. Explora el mundo y elige expediciones en el tablón."
	)
	_start_game_ui(status)

func _start_host() -> void:
	_active_level_id = OPEN_WORLD_LEVEL_ID
	world.set_active_level(DEFAULT_LEVEL_ID)
	world.set_free_exploration_mode(true)
	_free_exploration_mode = true
	_expedition_completed = false
	var result: Error = NetworkSession.start_host()
	if result != OK:
		menu.show_status("No se pudo crear la partida. Prueba de nuevo.")
		return
	GameProfile.begin_new_run(_active_level_id)
	_current_checkpoint_position = world.get_camp_spawn_position(0)
	GameProfile.record_checkpoint(1, _current_checkpoint_position, _active_level_id)
	is_solo_mode = false
	players.clear()
	_collected_hearts.clear()
	_collected_pickups.clear()
	_collected_score_pickups.clear()
	_score_points = 0
	InventoryService.clear()
	world.reset_collectibles()
	world.reset_item_pickups()
	world.reset_score_pickups()
	world.set_free_exploration_mode(true)
	_current_checkpoint_id = 1
	_run_elapsed_seconds = 0.0
	_elapsed_save_timer = 0.0
	_run_timer_started = true
	ObjectiveTracker.begin_exploration(world.get_discovered_count(), world.get_discovery_total())
	world.set_active_checkpoint(0)
	_gate_open = true
	_victory_reached = false
	world.set_gate_open(true)
	player_spawner.spawn(multiplayer.get_unique_id())
	var addresses := NetworkSession.get_local_ipv4_addresses()
	var status := "Esperando a tu compañero…"
	if not addresses.is_empty():
		status += "\nIP: " + " / ".join(addresses) + " · Puerto %d" % NetworkSession.LAN_PORT
	_start_game_ui(status)

func _join_host(ip_address: String) -> void:
	var result: Error = NetworkSession.join_host(ip_address)
	if result != OK:
		menu.show_status("Escribe una IP válida y comprueba la misma Wi-Fi.")
	else:
		menu.show_status("Conectando por Wi-Fi local…")

func _join_online(server_url: String, room_code: String) -> void:
	var result: Error = NetworkSession.join_online(server_url, room_code)
	if result != OK:
		menu.show_status("Revisa la dirección segura y el código privado.")
	else:
		menu.show_status("Conectando al servidor online y validando el código…")

func _on_connected_to_server() -> void:
	_active_level_id = OPEN_WORLD_LEVEL_ID
	world.set_active_level(DEFAULT_LEVEL_ID)
	world.set_free_exploration_mode(true)
	_free_exploration_mode = true
	_expedition_completed = false
	GameProfile.begin_new_run(_active_level_id)
	_current_checkpoint_id = 1
	_current_checkpoint_position = world.get_camp_spawn_position(0)
	GameProfile.record_checkpoint(_current_checkpoint_id, _current_checkpoint_position, _active_level_id)
	_run_elapsed_seconds = 0.0
	_elapsed_save_timer = 0.0
	_run_timer_started = true
	InventoryService.clear()
	_collected_hearts.clear()
	_collected_pickups.clear()
	_collected_score_pickups.clear()
	_score_points = 0
	world.reset_collectibles()
	world.reset_item_pickups()
	world.reset_score_pickups()
	world.set_free_exploration_mode(true)
	world.set_gate_open(true)
	ObjectiveTracker.begin_exploration(world.get_discovered_count(), world.get_discovery_total())
	is_solo_mode = false
	_start_game_ui("Conectado al mundo abierto. Esperando a tu compañero…")
	call_deferred("_find_local_player")

func _on_peer_connected(peer_id: int) -> void:
	if not multiplayer.is_server() or players.size() >= MAX_PLAYERS:
		return
	if is_solo_mode:
		is_solo_mode = false
		if not _free_exploration_mode:
			ObjectiveTracker.begin_level(true, world.HEART_POSITIONS.size())
			ObjectiveTracker.restore_progress(_collected_hearts.size(), _gate_open, _victory_reached)
		if NetworkSession.is_active():
			rpc("apply_coop_rejoin_state")
	if _dedicated_server and not _run_timer_started:
		_run_elapsed_seconds = 0.0
		_run_timer_started = true
		_score_points = 0
		_collected_score_pickups.clear()
		world.reset_score_pickups()
		InventoryService.clear()
		if _free_exploration_mode:
			ObjectiveTracker.begin_exploration(world.get_discovered_count(), world.get_discovery_total())
		else:
			ObjectiveTracker.begin_level(true, world.HEART_POSITIONS.size())
	player_spawner.spawn(peer_id)
	_send_game_snapshot(peer_id)
	if is_instance_valid(hud):
		hud.set_network_status("Compañero conectado · Activad los dos pulsadores.")
	elif _dedicated_server:
		print("JUNTOS_SERVER: personaje creado para el jugador %d (%d/%d)." % [peer_id, players.size(), MAX_PLAYERS])

func _send_game_snapshot(peer_id: int) -> void:
	await get_tree().create_timer(0.1).timeout
	if not NetworkSession.can_send_to_peer(peer_id):
		return
	var collected := PackedInt32Array()
	for heart_id: Variant in _collected_hearts.keys():
		collected.append(int(heart_id))
	var collected_pickups := PackedInt32Array()
	for pickup_id: Variant in _collected_pickups.keys():
		collected_pickups.append(int(pickup_id))
	var collected_score_pickups := PackedInt32Array()
	for pickup_id: Variant in _collected_score_pickups.keys():
		collected_score_pickups.append(int(pickup_id))
	var discovered_locations := PackedStringArray()
	for discovery_id: Variant in _discovered_locations.keys():
		discovered_locations.append(String(discovery_id))
	rpc_id(peer_id, "apply_game_snapshot", _gate_open, collected, _victory_reached, _current_checkpoint_id, _current_checkpoint_position, _run_elapsed_seconds, collected_pickups, InventoryService.get_inventory(), _score_points, collected_score_pickups, discovered_locations, _active_level_id)

@rpc("authority", "call_remote", "reliable")
func apply_game_snapshot(
	gate_is_open: bool,
	collected_hearts: PackedInt32Array,
	victory_reached: bool,
	checkpoint_id: int = 0,
	checkpoint_position: Vector3 = DEFAULT_CHECKPOINT_POSITION,
	elapsed_seconds: float = 0.0,
	collected_pickups: PackedInt32Array = PackedInt32Array(),
	inventory_snapshot: Dictionary = {},
	score_points: int = 0,
	collected_score_pickups: PackedInt32Array = PackedInt32Array(),
	discovered_locations: PackedStringArray = PackedStringArray(),
	active_level_id: String = DEFAULT_LEVEL_ID
) -> void:
	var requested_level := String(active_level_id)
	_active_level_id = requested_level if requested_level in [OPEN_WORLD_LEVEL_ID, DEFAULT_LEVEL_ID, "forest_root_bridge", "mountain_wind_pass"] else OPEN_WORLD_LEVEL_ID
	_free_exploration_mode = _active_level_id == OPEN_WORLD_LEVEL_ID
	world.set_active_level(DEFAULT_LEVEL_ID if _free_exploration_mode else _active_level_id)
	world.set_free_exploration_mode(_free_exploration_mode)
	if not _dedicated_server and GameProfile.get_resumable_level_id() != _active_level_id:
		GameProfile.begin_new_run(_active_level_id)
	_gate_open = gate_is_open
	if _free_exploration_mode:
		ObjectiveTracker.begin_exploration(world.get_discovered_count(), world.get_discovery_total())
	else:
		ObjectiveTracker.begin_level(not is_solo_mode, world.HEART_POSITIONS.size())
		_apply_level_objective_text()
	_current_checkpoint_id = checkpoint_id
	_current_checkpoint_position = checkpoint_position if checkpoint_id > 0 else world.get_camp_spawn_position(0) if _free_exploration_mode else world.get_level_spawn_position(_active_level_id)
	_run_elapsed_seconds = maxf(elapsed_seconds, 0.0)
	_victory_reached = victory_reached and not _free_exploration_mode
	_expedition_completed = victory_reached
	_run_timer_started = not _victory_reached
	world.set_active_checkpoint(checkpoint_id)
	world.set_gate_open(gate_is_open)
	if not _dedicated_server:
		GameProfile.record_checkpoint(checkpoint_id, _current_checkpoint_position, _active_level_id)
	world.reset_collectibles()
	world.reset_item_pickups()
	world.reset_score_pickups()
	_collected_hearts.clear()
	_collected_pickups.clear()
	_collected_score_pickups.clear()
	_score_points = maxi(score_points, 0)
	for heart_id: int in collected_hearts:
		_collected_hearts[heart_id] = true
		world.set_heart_collected(heart_id)
		if not _dedicated_server:
			GameProfile.record_collectible(heart_id, _active_level_id)
	for pickup_id: int in collected_pickups:
		_collected_pickups[pickup_id] = true
		world.set_item_collected(pickup_id)
		if not _dedicated_server:
			GameProfile.record_item_pickup(pickup_id, _active_level_id)
	for pickup_id: int in collected_score_pickups:
		_collected_score_pickups[pickup_id] = true
		world.set_score_pickup_collected(pickup_id)
	world.set_free_exploration_mode(_free_exploration_mode)
	var restored_discovery_ids: Array[String] = []
	for discovery_id: String in discovered_locations:
		restored_discovery_ids.append(discovery_id)
	_restore_world_discoveries(restored_discovery_ids)
	if _free_exploration_mode:
		ObjectiveTracker.set_progress(&"discover_world", world.get_discovered_count())
	if not _dedicated_server:
		GameProfile.restore_score_state(_score_points, _score_pickup_ids_as_array(), _active_level_id)
	InventoryService.restore(inventory_snapshot)
	InventoryService.set_count(&"memory_fragment", _collected_hearts.size())
	if not _dedicated_server:
		for item_key: Variant in InventoryService.get_inventory().keys():
			GameProfile.set_inventory_item_count(StringName(String(item_key)), InventoryService.get_count(StringName(String(item_key))), _active_level_id)
	if _free_exploration_mode:
		ObjectiveTracker.set_progress(&"discover_world", world.get_discovered_count())
	else:
		ObjectiveTracker.restore_progress(_collected_hearts.size(), gate_is_open, victory_reached)
	var snapshot_peer_ids: Array = players.keys()
	snapshot_peer_ids.sort()
	for player_index: int in range(snapshot_peer_ids.size()):
		var player := players[snapshot_peer_ids[player_index]] as PlayerAvatar
		if not is_instance_valid(player):
			continue
		var side := -1.6 if player_index == 0 else 1.6
		player.velocity = Vector3.ZERO
		player.global_position = _current_checkpoint_position + Vector3(side, 0.0, 0.0)
		player.set_checkpoint(_current_checkpoint_position)
	if _victory_reached:
		var completed_progress := GameProfile.complete_level(_run_elapsed_seconds, _collected_hearts.size(), _active_level_id)
		var completed_best := float(completed_progress.get("best_time_seconds", _run_elapsed_seconds))
		var completed_rank := "ORO" if _collected_hearts.size() >= 3 and _run_elapsed_seconds <= 180.0 else "PLATA" if _collected_hearts.size() >= 2 else "BRONCE"
		_enter_open_world_mode(false)
		if is_instance_valid(hud):
			hud.show_victory(_run_elapsed_seconds, _collected_hearts.size(), world.HEART_POSITIONS.size(), completed_best, completed_rank, _score_points)
	elif is_instance_valid(hud):
		hud.set_level_title(_active_level_title())
		hud.set_world_exploration_mode(_free_exploration_mode)
		hud.set_objective(ObjectiveTracker.get_active_summary())
		hud.update_score(_score_points)

func _on_peer_disconnected(peer_id: int) -> void:
	var disconnected_player: Node = players.get(peer_id)
	if is_instance_valid(disconnected_player) and multiplayer.is_server():
		# Let the WebSocket peer finish its close/poll cycle before the
		# MultiplayerSpawner replicates the avatar removal to remaining peers.
		var cleanup_timer := get_tree().create_timer(0.15)
		cleanup_timer.timeout.connect(_free_disconnected_player.bind(disconnected_player), CONNECT_ONE_SHOT)
	players.erase(peer_id)
	if is_instance_valid(hud):
		hud.set_network_status("Tu compañero se ha desconectado. La partida sigue abierta; puedes continuar.")
	if local_player == disconnected_player:
		local_player = null
	if _dedicated_server:
		print("JUNTOS_SERVER: jugador %d desconectado." % peer_id)
		# The dedicated server remains the authority. Switch the surviving peer
		# to the same solo-recovery rules and tell it to unlock the gate locally.
		if players.size() == 1:
			_enable_solo_recovery_mode()
			# Recovery RPCs are delayed until the WebSocket close is processed.
			var recovery_timer := get_tree().create_timer(0.15)
			recovery_timer.timeout.connect(_broadcast_solo_recovery_state, CONNECT_ONE_SHOT)
	elif players.size() <= 1 and is_instance_valid(local_player):
		_enable_solo_recovery_mode()

func _free_disconnected_player(player: Node) -> void:
	if is_instance_valid(player) and multiplayer.is_server():
		player.queue_free()

func _broadcast_solo_recovery_state() -> void:
	if not _dedicated_server or not NetworkSession.is_active() or not multiplayer.is_server():
		return
	for remaining_peer_value: Variant in multiplayer.get_peers():
		var remaining_peer_id := int(remaining_peer_value)
		if NetworkSession.can_send_to_peer(remaining_peer_id):
			rpc_id(remaining_peer_id, "apply_solo_recovery_state")

@rpc("authority", "call_remote", "reliable")
func apply_solo_recovery_state() -> void:
	_enable_solo_recovery_mode()

@rpc("authority", "call_remote", "reliable")
func apply_coop_rejoin_state() -> void:
	is_solo_mode = false
	if _free_exploration_mode:
		ObjectiveTracker.begin_exploration(world.get_discovered_count(), world.get_discovery_total())
	else:
		ObjectiveTracker.begin_level(true, world.HEART_POSITIONS.size())
		ObjectiveTracker.restore_progress(_collected_hearts.size(), _gate_open, _victory_reached)
	if is_instance_valid(hud):
		hud.set_objective(ObjectiveTracker.get_active_summary())
		hud.set_network_status("Tu compañero ha vuelto. La aventura cooperativa continúa.")

func _enable_solo_recovery_mode() -> void:
	# Keep the world, checkpoints and collectibles in memory. Unlock the
	# two-player gate so a single remaining player can finish the current run.
	is_solo_mode = true
	if not _gate_open:
		_gate_open = true
		world.set_gate_open(true)
		_pad_visual_state = [true, true]
		world.set_pad_active(0, true)
		world.set_pad_active(1, true)
	if _free_exploration_mode:
		ObjectiveTracker.begin_exploration(world.get_discovered_count(), world.get_discovery_total())
	else:
		ObjectiveTracker.begin_level(false, world.HEART_POSITIONS.size())
		ObjectiveTracker.restore_progress(_collected_hearts.size(), _gate_open, _victory_reached)
	if is_instance_valid(hud):
		hud.set_objective(ObjectiveTracker.get_active_summary())
		hud.set_network_status("Modo de recuperación: sigues jugando sin perder la partida.")

func _on_connection_failed() -> void:
	NetworkSession.shutdown(false)
	_restore_menu("No se pudo conectar. Comprueba la dirección, el código y la conexión.")

func _on_server_disconnected() -> void:
	if _dedicated_server:
		return

	var previous_peer_id := multiplayer.get_unique_id()
	var retained_local := local_player
	if not is_instance_valid(retained_local):
		retained_local = players.get(previous_peer_id) as PlayerAvatar
	var retained_state: Dictionary = {}
	if is_instance_valid(retained_local):
		retained_state = {
			"position": retained_local.global_position,
			"velocity": retained_local.velocity,
			"facing_yaw": retained_local.facing_yaw,
			"health": retained_local.health,
			"hit_reaction_weight": retained_local.hit_reaction_weight,
			"hit_reaction_side": retained_local.hit_reaction_side
		}

	if NetworkSession.is_lan_client():
		var promotion_result := NetworkSession.promote_lan_client_to_host()
		if promotion_result == OK:
			# Re-spawn through the new host's MultiplayerSpawner so future peers
			# receive the migrated host avatar as part of the new session.
			for player_value in players.values():
				if is_instance_valid(player_value):
					(player_value as Node).free()
			players.clear()
			local_player = null
			var new_host_id := multiplayer.get_unique_id()
			var migrated_player := player_spawner.spawn(new_host_id) as PlayerAvatar
			if is_instance_valid(migrated_player):
				_restore_migrated_player(migrated_player, retained_state)
				local_player = migrated_player
				if is_instance_valid(hud):
					# The migrated avatar is a new node; reconnect the health UI
					# so healing and damage continue to update the visible HUD.
					hud.bind_player(migrated_player)
				_enable_solo_recovery_mode()
				var addresses := NetworkSession.get_local_ipv4_addresses()
				var address_text := " / ".join(addresses) if not addresses.is_empty() else "IP no disponible"
				if is_instance_valid(hud):
					hud.set_network_status("El anfitrión anterior se desconectó. Has conservado la partida y ahora eres anfitrión. Comparte %s · Puerto %d para que se reúna de nuevo." % [address_text, NetworkSession.LAN_PORT])
				return

	# Internet/server loss, or failed LAN promotion: keep the current local avatar
	# and convert this device to an offline continuation instead of returning to menu.
	NetworkSession.shutdown(false)
	for peer_id: Variant in players.keys().duplicate():
		var player_value: Node = players.get(peer_id)
		if not is_instance_valid(player_value):
			players.erase(peer_id)
			continue
		if player_value != retained_local:
			player_value.queue_free()
	players.clear()
	if is_instance_valid(retained_local):
		retained_local.set_session_authority(1)
		retained_local.name = "Player_1"
		players[1] = retained_local
		local_player = retained_local
	else:
		var fallback_player := _spawn_player(1) as PlayerAvatar
		fallback_player.position = _current_checkpoint_position + Vector3(-2.2, 0.0, 0.0)
		fallback_player.set_checkpoint(_current_checkpoint_position)
		add_child(fallback_player)
		local_player = fallback_player
	_enable_solo_recovery_mode()
	if is_instance_valid(hud):
		hud.set_network_status("Se perdió la conexión con el servidor. La partida sigue en este dispositivo; puedes continuar sin perder tu progreso.")

func _restore_migrated_player(player: PlayerAvatar, state: Dictionary) -> void:
	player.global_position = state.get("position", _current_checkpoint_position + Vector3(-2.2, 0.0, 0.0))
	player.velocity = state.get("velocity", Vector3.ZERO)
	player.facing_yaw = float(state.get("facing_yaw", 0.0))
	player.health = int(state.get("health", PlayerAvatar.MAX_HEALTH))
	player.hit_reaction_weight = float(state.get("hit_reaction_weight", 0.0))
	player.hit_reaction_side = float(state.get("hit_reaction_side", 1.0))
	player.set_checkpoint(_current_checkpoint_position)
	player.set_session_authority(multiplayer.get_unique_id())

func _on_network_status_changed(message: String) -> void:
	if is_instance_valid(menu) and not _game_started:
		menu.show_status(message)

func _start_game_ui(status: String) -> void:
	if is_instance_valid(performance_monitor):
		performance_monitor.reset()
	_metric_timer = 0.0
	_game_started = true
	if is_instance_valid(adaptive_render_quality):
		adaptive_render_quality.set_active(true)
	if is_instance_valid(menu):
		menu.queue_free()
		menu = null
	hud = GameHUD.new()
	add_child(hud)
	hud.update_score(_score_points)
	hud.return_to_menu_requested.connect(_return_to_menu)
	hud.continue_exploring_requested.connect(_on_continue_exploring_requested)
	hud.return_to_camp_requested.connect(_on_return_to_camp_requested)
	hud.set_world_exploration_mode(_free_exploration_mode)
	hud.pause_toggled.connect(_on_pause_toggled)
	hud.camera_look_changed.connect(_on_camera_look_changed)
	hud.use_healing_item_requested.connect(_use_healing_item)
	hud.camp_interaction_requested.connect(_interact_with_camp_station)
	hud.expedition_selected.connect(_start_level_from_catalog)
	hud.set_level_title(_active_level_title())
	hud.update_exploration(world.get_discovered_count(), world.get_discovery_total())
	var objective_summary := ObjectiveTracker.get_active_summary()
	hud.set_network_status(status + ("\n" + objective_summary if not objective_summary.is_empty() else ""))
	call_deferred("_find_local_player")

func _active_level_title() -> String:
	if _active_level_id == OPEN_WORLD_LEVEL_ID:
		return "MUNDO ABIERTO · CAMPAMENTO CENTRAL"
	if _active_level_id == "forest_root_bridge":
		return "NIVEL 02 · EL PUENTE DE RAÍCES"
	if _active_level_id == "mountain_wind_pass":
		return "NIVEL 03 · EL PASO DEL VIENTO"
	return "NIVEL 01 · EL PRIMER ENCUENTRO"

func _apply_level_objective_text() -> void:
	if _active_level_id == DEFAULT_LEVEL_ID:
		return
	ObjectiveTracker.set_completed(&"activate_gate", true)
	if _active_level_id == "forest_root_bridge":
		ObjectiveTracker.set_objective_copy(
			&"collect_memories",
			"Reúne los recuerdos",
			"Recupera los tres recuerdos repartidos entre el sendero, el puente y el manantial."
		)
		ObjectiveTracker.set_objective_copy(
			&"reach_finish",
			"Despierta el manantial",
			"Alcanza el arco del manantial oculto y completa la expedición."
		)
	elif _active_level_id == "mountain_wind_pass":
		ObjectiveTracker.set_objective_copy(
			&"collect_memories",
			"Recupera las señales del viento",
			"Encuentra los tres recuerdos repartidos por la rampa de ascenso."
		)
		ObjectiveTracker.set_objective_copy(
			&"reach_finish",
			"Alcanza la cumbre",
			"Llega al faro de señales en lo alto de la montaña para completar la expedición."
		)

func _is_level_catalog_available(level_id: String) -> bool:
	for zone: Dictionary in ZONE_LEVEL_CATALOG_SCRIPT.get_zones():
		for level_value: Variant in zone.get("levels", []):
			if typeof(level_value) != TYPE_DICTIONARY:
				continue
			var candidate: Dictionary = level_value
			if String(candidate.get("id", "")) == level_id:
				return (
					String(candidate.get("status", "")) == "available"
					and String(candidate.get("scene", "")) == "res://scenes/main.tscn"
				)
	return false

func _start_level_from_catalog(level_id: String) -> void:
	if not _is_level_catalog_available(level_id):
		if is_instance_valid(hud):
			hud.set_network_status("Esta expedición todavía está en preparación.")
		return
	if NetworkSession.is_active():
		if multiplayer.is_server():
			rpc("apply_level_transition", level_id)
		else:
			rpc_id(1, "request_level_transition", level_id)
			if is_instance_valid(hud):
				hud.set_network_status("Solicitud de expedición enviada al servidor…")
	else:
		apply_level_transition(level_id)

@rpc("any_peer", "call_remote", "reliable")
func request_level_transition(level_id: String) -> void:
	if not multiplayer.is_server() or not _is_level_catalog_available(level_id):
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id <= 1 or not players.has(sender_id):
		return
	rpc("apply_level_transition", level_id)

@rpc("authority", "call_local", "reliable")
func apply_level_transition(level_id: String) -> void:
	if level_id not in [DEFAULT_LEVEL_ID, "forest_root_bridge", "mountain_wind_pass"]:
		return
	if not _dedicated_server and _run_timer_started and not _victory_reached:
		GameProfile.save_elapsed_seconds(_run_elapsed_seconds, _active_level_id)
		if _free_exploration_mode and is_instance_valid(local_player):
			GameProfile.save_checkpoint_position(1, local_player.global_position, OPEN_WORLD_LEVEL_ID)
	_active_level_id = level_id
	_free_exploration_mode = false
	_expedition_completed = false
	if not _dedicated_server:
		GameProfile.begin_new_run(_active_level_id)
	world.set_active_level(_active_level_id)
	world.set_free_exploration_mode(false)
	_run_elapsed_seconds = 0.0
	_elapsed_save_timer = 0.0
	_run_timer_started = true
	_victory_reached = false
	_collected_hearts.clear()
	_collected_pickups.clear()
	_collected_score_pickups.clear()
	_score_points = 0
	InventoryService.clear()
	_current_checkpoint_id = 0
	_current_checkpoint_position = world.get_level_spawn_position(_active_level_id)
	world.reset_collectibles()
	world.reset_item_pickups()
	world.reset_score_pickups()
	world.set_active_checkpoint(0)
	_gate_open = is_solo_mode or _active_level_id != DEFAULT_LEVEL_ID
	world.set_gate_open(_gate_open)
	ObjectiveTracker.begin_level(not is_solo_mode, world.HEART_POSITIONS.size())
	_apply_level_objective_text()
	var peer_ids: Array = players.keys()
	peer_ids.sort()
	for player_index: int in range(peer_ids.size()):
		var player := players[peer_ids[player_index]] as PlayerAvatar
		if not is_instance_valid(player):
			continue
		var side := -1.6 if player_index == 0 else 1.6
		player.velocity = Vector3.ZERO
		player.global_position = _current_checkpoint_position + Vector3(side, 0.0, 0.0)
		player.set_checkpoint(_current_checkpoint_position)
	_nearby_camp_station_id = ""
	if is_instance_valid(hud):
		hud.close_camp_panel()
		hud.clear_camp_interaction()
		hud.set_level_title(_active_level_title())
		hud.update_score(0)
		hud.update_inventory(InventoryService.get_inventory())
		hud.update_exploration(world.get_discovered_count(), world.get_discovery_total())
		hud.set_network_status(ObjectiveTracker.get_active_summary())
		hud.update_run_status(0.0, 0, 0, float(GameProfile.get_level_progress(_active_level_id).get("best_time_seconds", 0.0)), 0)
	if is_instance_valid(local_player):
		call_deferred("_find_local_player")

func _on_pause_toggled(is_paused: bool) -> void:
	if is_instance_valid(adaptive_render_quality):
		adaptive_render_quality.set_active(not is_paused)
	if is_paused and _game_started and not _victory_reached:
		GameProfile.save_elapsed_seconds(_run_elapsed_seconds, _active_level_id)

func _get_local_peer_id() -> int:
	return multiplayer.get_unique_id() if NetworkSession.is_active() else 1

func _find_local_player() -> void:
	if _dedicated_server:
		return
	var local_id := _get_local_peer_id()
	local_player = players.get(local_id)
	if is_instance_valid(local_player) and is_instance_valid(hud):
		hud.bind_player(local_player)
	if is_instance_valid(local_player) and is_instance_valid(main_camera):
		_camera_yaw = local_player.facing_yaw
		_camera_pitch = 0.0
		main_camera.global_position = local_player.global_position + _camera_offset_for_yaw(_camera_yaw, _camera_pitch)
		_camera_resolved_position = main_camera.global_position
		_camera_look_target = local_player.global_position + Vector3(0.0, 1.14, 0.0)
		_camera_obstruction_timer = 0.0
		main_camera.look_at(_camera_look_target, Vector3.UP)

func _spawn_player(data: Variant) -> Node:
	var peer_id := int(data)
	var first_player := players.is_empty()
	var player := PLAYER_SCENE.instantiate() as PlayerAvatar
	player.name = "Player_%d" % peer_id
	player.set_multiplayer_authority(peer_id)
	player.player_color = Color("#f08d78") if first_player else Color("#62c8ca")
	player.position = _current_checkpoint_position + Vector3(-2.2 if first_player else 2.2, 0.0, 0.0)
	player.set_checkpoint(_current_checkpoint_position)
	players[peer_id] = player
	if peer_id == _get_local_peer_id():
		local_player = player
	player.tree_exited.connect(_on_player_tree_exited.bind(peer_id, player))
	return player

func _on_player_tree_exited(peer_id: int, exited_player: PlayerAvatar) -> void:
	# A delayed tree_exited signal from an old avatar must not erase a newly
	# reconnected avatar that now uses the same peer ID.
	if players.get(peer_id) == exited_player:
		players.erase(peer_id)
	if local_player == exited_player and _get_local_peer_id() == peer_id:
		local_player = null

func _on_checkpoint_activated(checkpoint_id: int, respawn_position: Vector3) -> void:
	if not _game_started or checkpoint_id <= _current_checkpoint_id:
		return
	if NetworkSession.is_active():
		if not multiplayer.is_server():
			return
		rpc("apply_checkpoint", checkpoint_id, respawn_position)
	else:
		apply_checkpoint(checkpoint_id, respawn_position)

@rpc("authority", "call_local", "reliable")
func apply_checkpoint(checkpoint_id: int, respawn_position: Vector3) -> void:
	if checkpoint_id <= _current_checkpoint_id:
		return
	_current_checkpoint_id = checkpoint_id
	_current_checkpoint_position = respawn_position
	AudioManager.play_checkpoint()
	world.set_active_checkpoint(checkpoint_id)
	if not _dedicated_server:
		GameProfile.record_checkpoint(checkpoint_id, respawn_position, _active_level_id)
	for player_value in players.values():
		if is_instance_valid(player_value):
			(player_value as PlayerAvatar).set_checkpoint(respawn_position)
	if is_instance_valid(hud):
		hud.set_objective("Punto de control %d guardado. Ya puedes volver aquí si caes." % checkpoint_id)

func _on_hazard_contact(body: Node3D, damage: int) -> void:
	if not body is PlayerAvatar:
		return
	var player := body as PlayerAvatar
	if NetworkSession.is_active() and not player.is_multiplayer_authority():
		return
	player.take_damage(damage)
	if player == local_player and is_instance_valid(hud):
		hud.update_health(player.health, PlayerAvatar.MAX_HEALTH)

func _use_healing_item() -> void:
	if not is_instance_valid(local_player) or local_player.health >= PlayerAvatar.MAX_HEALTH:
		return
	if InventoryService.get_count(&"healing_herb") <= 0:
		return
	InventoryService.remove_item(&"healing_herb", 1)
	local_player.heal(40)
	GameProfile.set_inventory_item_count(&"healing_herb", InventoryService.get_count(&"healing_herb"), _active_level_id)
	if is_instance_valid(hud):
		hud.update_inventory(InventoryService.get_inventory())

func _on_camp_station_entered(body: Node3D, station_id: String) -> void:
	if not is_instance_valid(local_player) or body != local_player:
		return
	_nearby_camp_station_id = station_id
	var station: Dictionary = world.get_camp_station_data(station_id)
	if not station.is_empty() and is_instance_valid(hud):
		var prompt_by_station: Dictionary = {
			"expedition_board": "VER EXPEDICIONES",
			"discovery_map": "VER RECUERDOS",
			"market": "CONSULTAR MERCADO",
			"workshop": "VER TALLER"
		}
		var prompt_text := String(prompt_by_station.get(station_id, "INTERACTUAR"))
		hud.set_camp_interaction_available(String(station.get("title", "Interactuar")), prompt_text)

func _on_camp_station_exited(body: Node3D, station_id: String) -> void:
	if body != local_player or station_id != _nearby_camp_station_id:
		return
	_nearby_camp_station_id = ""
	if is_instance_valid(hud):
		hud.clear_camp_interaction()

func _interact_with_camp_station() -> void:
	if _nearby_camp_station_id.is_empty() or not is_instance_valid(hud):
		return
	match _nearby_camp_station_id:
		"expedition_board":
			hud.show_expedition_catalog(ZONE_LEVEL_CATALOG_SCRIPT.get_zones())
		"discovery_map":
			hud.show_discovery_journal(world.get_discovery_catalog(), world.get_discovered_ids())
		"market":
			hud.show_camp_service(
				"MERCADO DEL CAMPAMENTO",
				"El puesto de suministros ya está abierto como punto de encuentro. El comercio con inventario y precios llegará en una actualización posterior.",
				["Suministros: hierbas medicinales y objetos de expedición.", "Intercambios: sistema económico pendiente de implementación.", "Exploración: los recuerdos y puntos encontrados se conservan en tu perfil."]
			)
		"workshop":
			hud.show_camp_service(
				"TALLER DE HERRAMIENTAS",
				"Este taller será el centro de fabricación y mejoras del equipo.",
				["Fabricación: recetas y materiales por descubrir.", "Mejoras: herramientas y equipo para nuevas regiones.", "Cooperación: algunas mejoras requerirán materiales encontrados entre ambos jugadores."]
			)

func _restore_world_discoveries(discovery_ids: Array[String]) -> void:
	for discovery_id: String in discovery_ids:
		_discovered_locations[discovery_id] = true
	world.restore_discoveries(discovery_ids)
	if is_instance_valid(hud):
		hud.update_exploration(world.get_discovered_count(), world.get_discovery_total())

func _on_world_location_discovered(body: Node3D, discovery_id: String) -> void:
	if not is_instance_valid(body) or _discovered_locations.has(discovery_id):
		return
	if NetworkSession.is_active():
		if not multiplayer.is_server():
			return
		rpc("apply_world_discovery", discovery_id)
	else:
		apply_world_discovery(discovery_id)

@rpc("authority", "call_local", "reliable")
func apply_world_discovery(discovery_id: String) -> void:
	if _discovered_locations.has(discovery_id):
		return
	var discovery: Dictionary = world.get_discovery_data(discovery_id)
	if discovery.is_empty():
		return
	_discovered_locations[discovery_id] = true
	world.set_location_discovered(discovery_id)
	if not _dedicated_server:
		GameProfile.record_world_discovery(discovery_id)
	if _free_exploration_mode:
		ObjectiveTracker.set_progress(&"discover_world", world.get_discovered_count())
	if is_instance_valid(hud):
		hud.show_discovery(
			String(discovery.get("zone_name", "Mundo")),
			String(discovery.get("title", "Lugar descubierto")),
			String(discovery.get("description", "")),
			world.get_discovered_count(),
			world.get_discovery_total()
		)

func _on_score_pickup_collected(body: Node3D, pickup_id: int, score_value: int) -> void:
	if not is_instance_valid(body) or _collected_score_pickups.has(pickup_id):
		return
	if NetworkSession.is_active():
		if not multiplayer.is_server():
			return
		rpc("apply_score_pickup", pickup_id, score_value)
	else:
		apply_score_pickup(pickup_id, score_value)

@rpc("authority", "call_local", "reliable")
func apply_score_pickup(pickup_id: int, score_value: int) -> void:
	if _collected_score_pickups.has(pickup_id):
		return
	_collected_score_pickups[pickup_id] = true
	_score_points += clampi(score_value, 1, 1000)
	world.set_score_pickup_collected(pickup_id)
	AudioManager.play_pickup()
	if not _dedicated_server:
		GameProfile.record_score_pickup(pickup_id, clampi(score_value, 1, 1000), _active_level_id)
	if is_instance_valid(hud):
		hud.update_score(_score_points)

func _score_pickup_ids_as_array() -> Array[int]:
	var result: Array[int] = []
	for pickup_id: Variant in _collected_score_pickups.keys():
		result.append(int(pickup_id))
	result.sort()
	return result

func _on_world_item_collected(body: Node3D, item_id: StringName, pickup_id: int) -> void:
	if not is_instance_valid(body) or _collected_pickups.has(pickup_id):
		return
	if NetworkSession.is_active():
		if not multiplayer.is_server():
			return
		rpc("apply_item_collected", item_id, pickup_id)
	else:
		apply_item_collected(item_id, pickup_id)

@rpc("authority", "call_local", "reliable")
func apply_item_collected(item_id: StringName, pickup_id: int) -> void:
	if _collected_pickups.has(pickup_id):
		return
	_collected_pickups[pickup_id] = true
	world.set_item_collected(pickup_id)
	InventoryService.add_item(item_id, 1)
	AudioManager.play_pickup()
	if not _dedicated_server:
		GameProfile.set_inventory_item_count(item_id, InventoryService.get_count(item_id), _active_level_id)
		GameProfile.record_item_pickup(pickup_id, _active_level_id)
	if is_instance_valid(hud):
		hud.update_inventory(InventoryService.get_inventory())

func _update_objectives() -> void:
	# Once results are shown, objective polling must stop. Otherwise the last
	# active objective overwrites the victory summary on the next physics tick.
	if _victory_reached or _free_exploration_mode or _expedition_completed:
		return
	if not _gate_open and not is_solo_mode:
		var first_owner := -1
		var second_owner := -1
		for peer_id: int in players:
			var player: PlayerAvatar = players[peer_id]
			if not is_instance_valid(player):
				continue
			if world.is_player_on_pad(player, 0):
				first_owner = peer_id
			if world.is_player_on_pad(player, 1):
				second_owner = peer_id
		_set_pad_feedback(0, first_owner != -1)
		_set_pad_feedback(1, second_owner != -1)
		if first_owner != -1 and second_owner != -1 and first_owner != second_owner:
			if NetworkSession.is_active():
				rpc("apply_gate_open", true)
			else:
				apply_gate_open(true)

	for heart_index: int in range(world.HEART_POSITIONS.size()):
		if _collected_hearts.has(heart_index):
			continue
		for player_value in players.values():
			var player: PlayerAvatar = player_value
			if is_instance_valid(player) and world.is_player_touching_heart(player, heart_index):
				if NetworkSession.is_active():
					rpc("apply_heart_collected", heart_index)
				else:
					apply_heart_collected(heart_index)
				break

	var required_players: int = 1 if is_solo_mode else MAX_PLAYERS
	if not _victory_reached and not _free_exploration_mode and not _expedition_completed and players.size() >= required_players:
		var arrived := 0
		for player_value in players.values():
			var player: PlayerAvatar = player_value
			if is_instance_valid(player) and world.is_player_at_finish(player):
				arrived += 1
		if arrived >= required_players:
			if NetworkSession.is_active():
				rpc("apply_victory", _run_elapsed_seconds, _collected_hearts.size())
			else:
				apply_victory(_run_elapsed_seconds, _collected_hearts.size())

func _set_pad_feedback(pad_index: int, active: bool) -> void:
	if pad_index < 0 or pad_index >= _pad_visual_state.size():
		return
	if _pad_visual_state[pad_index] == active:
		return
	_pad_visual_state[pad_index] = active
	if NetworkSession.is_active():
		rpc("apply_pad_feedback", pad_index, active)
	else:
		apply_pad_feedback(pad_index, active)

@rpc("authority", "call_local", "reliable")
func apply_pad_feedback(pad_index: int, active: bool) -> void:
	world.set_pad_active(pad_index, active)

@rpc("authority", "call_local", "reliable")
func apply_gate_open(open: bool) -> void:
	_gate_open = open
	world.set_gate_open(open)
	ObjectiveTracker.set_completed(&"activate_gate", open)
	_pad_visual_state[0] = open
	_pad_visual_state[1] = open
	if open:
		world.set_pad_active(0, true)
		world.set_pad_active(1, true)
	if is_instance_valid(hud):
		hud.set_objective(ObjectiveTracker.get_active_summary())
		hud.update_inventory(InventoryService.get_inventory())

@rpc("authority", "call_local", "reliable")
func apply_heart_collected(heart_index: int) -> void:
	if _collected_hearts.has(heart_index):
		return
	_collected_hearts[heart_index] = true
	AudioManager.play_pickup()
	world.set_heart_collected(heart_index)
	InventoryService.add_item(&"memory_fragment", 1)
	ObjectiveTracker.set_progress(&"collect_memories", _collected_hearts.size())
	if not _dedicated_server:
		GameProfile.record_collectible(heart_index, _active_level_id)
		GameProfile.set_inventory_item_count(&"memory_fragment", InventoryService.get_count(&"memory_fragment"), _active_level_id)
	if is_instance_valid(hud):
		hud.set_objective(ObjectiveTracker.get_active_summary())
		hud.update_inventory(InventoryService.get_inventory())

@rpc("authority", "call_local", "reliable")
func apply_victory(elapsed_seconds: float = -1.0, collected_count: int = -1) -> void:
	if _victory_reached:
		return
	_victory_reached = true
	_expedition_completed = true
	_run_timer_started = false
	AudioManager.play_victory()
	ObjectiveTracker.set_completed(&"reach_finish", true)
	var final_time := _run_elapsed_seconds if elapsed_seconds < 0.0 else elapsed_seconds
	var final_collectibles := _collected_hearts.size() if collected_count < 0 else collected_count
	var best_time := final_time
	var final_score_points := _score_points
	if not _dedicated_server:
		var progress: Dictionary = GameProfile.complete_level(final_time, final_collectibles, _active_level_id)
		best_time = float(progress.get("best_time_seconds", final_time))
		# The mission medal is now permanent; a relaunch from this point should
		# resume the open world rather than reopen a closed finish corridor.
		if not GameProfile.has_saved_run(OPEN_WORLD_LEVEL_ID):
			GameProfile.begin_new_run(OPEN_WORLD_LEVEL_ID)
			GameProfile.record_checkpoint(1, world.get_camp_spawn_position(0), OPEN_WORLD_LEVEL_ID)
		GameProfile.activate_saved_run(OPEN_WORLD_LEVEL_ID)
	var rank := "ORO" if final_collectibles >= 3 and final_time <= 180.0 else "PLATA" if final_collectibles >= 2 else "BRONCE"
	# A completed expedition is a milestone inside the persistent adventure,
	# not a modal end state. Move everyone back into free roaming immediately;
	# the result remains visible in the HUD while movement stays enabled.
	_enter_open_world_mode(false)
	if is_instance_valid(hud):
		hud.show_victory(final_time, final_collectibles, world.HEART_POSITIONS.size(), best_time, rank, final_score_points)

func _on_continue_exploring_requested() -> void:
	_request_open_world_transition(false)

func _on_return_to_camp_requested() -> void:
	_request_open_world_transition(true)

func _request_open_world_transition(return_to_camp: bool) -> void:
	if not _free_exploration_mode and not _victory_reached:
		return
	if NetworkSession.is_active():
		if multiplayer.is_server():
			rpc("apply_open_world_transition", return_to_camp)
		else:
			rpc_id(1, "request_open_world_transition", return_to_camp)
			if is_instance_valid(hud):
				hud.set_network_status("Solicitud enviada al anfitrión…")
	else:
		apply_open_world_transition(return_to_camp)

@rpc("any_peer", "call_remote", "reliable")
func request_open_world_transition(return_to_camp: bool) -> void:
	if not multiplayer.is_server() or (not _free_exploration_mode and not _victory_reached):
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id <= 1 or not players.has(sender_id):
		return
	rpc("apply_open_world_transition", return_to_camp)

@rpc("authority", "call_local", "reliable")
func apply_open_world_transition(return_to_camp: bool = false) -> void:
	if not _free_exploration_mode and not _victory_reached:
		return
	_enter_open_world_mode(return_to_camp)

func _enter_open_world_mode(return_to_camp: bool) -> void:
	# The expedition result stays saved under its own ID. The open world has a
	# separate profile entry, so returning to exploration never overwrites a medal.
	_active_level_id = OPEN_WORLD_LEVEL_ID
	_free_exploration_mode = true
	# Keep the just-completed expedition recorded for this session. A new
	# mission clears the flag when its own objectives begin.
	_expedition_completed = true
	_victory_reached = false
	world.set_active_level(DEFAULT_LEVEL_ID)
	world.set_free_exploration_mode(true)
	world.set_gate_open(true)
	_gate_open = true

	if not _dedicated_server:
		if not GameProfile.has_saved_run(OPEN_WORLD_LEVEL_ID):
			GameProfile.begin_new_run(OPEN_WORLD_LEVEL_ID)
			GameProfile.record_checkpoint(1, world.get_camp_spawn_position(0), OPEN_WORLD_LEVEL_ID)
		_score_points = GameProfile.get_score_points(OPEN_WORLD_LEVEL_ID)
		_current_checkpoint_id = maxi(GameProfile.get_checkpoint_id(OPEN_WORLD_LEVEL_ID), 1)
		_current_checkpoint_position = GameProfile.get_checkpoint_position(OPEN_WORLD_LEVEL_ID)
		_run_elapsed_seconds = GameProfile.get_elapsed_seconds(OPEN_WORLD_LEVEL_ID)
		_collected_pickups.clear()
		_collected_score_pickups.clear()
		for pickup_id: int in GameProfile.get_collected_pickup_ids(OPEN_WORLD_LEVEL_ID):
			_collected_pickups[pickup_id] = true
		for pickup_id: int in GameProfile.get_collected_score_pickup_ids(OPEN_WORLD_LEVEL_ID):
			_collected_score_pickups[pickup_id] = true
		InventoryService.clear()
		InventoryService.restore(GameProfile.get_inventory_snapshot(OPEN_WORLD_LEVEL_ID))
	else:
		_current_checkpoint_id = 1
		_current_checkpoint_position = world.get_camp_spawn_position(0)

	_collected_hearts.clear()
	world.reset_collectibles()
	world.reset_item_pickups()
	world.reset_score_pickups()
	world.set_free_exploration_mode(true)
	for pickup_id: Variant in _collected_pickups.keys():
		world.set_item_collected(int(pickup_id))
	for pickup_id: Variant in _collected_score_pickups.keys():
		world.set_score_pickup_collected(int(pickup_id))

	_run_timer_started = true
	_elapsed_save_timer = 0.0
	ObjectiveTracker.begin_exploration(world.get_discovered_count(), world.get_discovery_total())
	world.set_active_checkpoint(0)
	var peer_ids: Array = players.keys()
	peer_ids.sort()
	if return_to_camp:
		for player_index: int in range(peer_ids.size()):
			var camp_player := players[peer_ids[player_index]] as PlayerAvatar
			if not is_instance_valid(camp_player):
				continue
			var camp_position := world.get_camp_spawn_position(player_index)
			camp_player.velocity = Vector3.ZERO
			camp_player.global_position = camp_position
			camp_player.set_checkpoint(camp_position)
			if player_index == 0:
				_current_checkpoint_position = camp_position
	else:
		var first_peer_id := int(peer_ids[0]) if not peer_ids.is_empty() else -1
		for peer_value: Variant in peer_ids:
			var roaming_player := players[int(peer_value)] as PlayerAvatar
			if is_instance_valid(roaming_player):
				roaming_player.velocity = Vector3.ZERO
				roaming_player.set_checkpoint(roaming_player.global_position)
				if int(peer_value) == first_peer_id:
					_current_checkpoint_position = roaming_player.global_position

	if is_instance_valid(local_player):
		_current_checkpoint_id = 1
		_current_checkpoint_position = local_player.global_position
		if not _dedicated_server:
			GameProfile.save_checkpoint_position(1, _current_checkpoint_position, OPEN_WORLD_LEVEL_ID)
	if not _dedicated_server:
		GameProfile.activate_saved_run(OPEN_WORLD_LEVEL_ID)
	if is_instance_valid(hud):
		hud.dismiss_victory()
		hud.set_world_exploration_mode(true)
		hud.set_level_title(_active_level_title())
		hud.set_objective(
			"Exploración libre · Descubre las cinco regiones y acepta nuevas expediciones en el tablón del campamento."
		)
		hud.update_score(_score_points)
		hud.update_inventory(InventoryService.get_inventory())
		hud.update_exploration(world.get_discovered_count(), world.get_discovery_total())
	if is_instance_valid(local_player) and is_instance_valid(main_camera):
		call_deferred("_find_local_player")

func _restore_menu(message: String) -> void:
	if _game_started and not _victory_reached and not _dedicated_server:
		GameProfile.save_elapsed_seconds(_run_elapsed_seconds, _active_level_id)
	get_tree().paused = false
	if is_instance_valid(adaptive_render_quality):
		adaptive_render_quality.set_active(false)
	NetworkSession.shutdown(false)
	for player_value in players.values():
		if is_instance_valid(player_value):
			player_value.queue_free()
	players.clear()
	local_player = null
	if is_instance_valid(hud):
		hud.queue_free()
	hud = null
	_game_started = false
	_run_timer_started = false
	_nearby_camp_station_id = ""
	is_solo_mode = false
	_gate_open = false
	_collected_hearts.clear()
	_collected_score_pickups.clear()
	_score_points = 0
	_victory_reached = false
	_free_exploration_mode = false
	_expedition_completed = false
	_pad_visual_state = [false, false]
	InventoryService.clear()
	ObjectiveTracker.reset()
	world.set_free_exploration_mode(false)
	world.set_active_checkpoint(_current_checkpoint_id)
	world.set_gate_open(false)
	world.reset_collectibles()
	world.reset_score_pickups()
	if not is_instance_valid(menu):
		_build_menu()
	menu.show_status(message)

func _return_to_menu(_message: String = "") -> void:
	_restore_menu("Elige cómo quieres jugar.")

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or not _game_started or _dedicated_server:
		return
	if event.keycode == KEY_ESCAPE:
		if is_instance_valid(hud):
			if hud.is_camp_panel_open():
				hud.close_camp_panel()
			else:
				hud.call("_toggle_pause")
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_E:
		if is_instance_valid(hud):
			if hud.is_camp_panel_open():
				hud.close_camp_panel()
			else:
				_interact_with_camp_station()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_M and _free_exploration_mode:
		_request_open_world_transition(true)
		get_viewport().set_input_as_handled()
