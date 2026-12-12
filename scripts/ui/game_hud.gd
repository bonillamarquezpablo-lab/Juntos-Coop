extends CanvasLayer
class_name GameHUD

signal jump_requested
signal pause_toggled(is_paused: bool)
signal return_to_menu_requested
signal continue_exploring_requested
signal return_to_camp_requested
signal use_healing_item_requested
signal camera_look_changed(delta: Vector2)
signal camp_interaction_requested
signal expedition_selected(level_id: String)

const JOYSTICK_SCRIPT = preload("res://scripts/ui/virtual_joystick.gd")
const NATIVE_JOYSTICK_SIZE := 210.0
const NATIVE_JOYSTICK_TIP_SIZE := 78.0

var move_vector: Vector2 = Vector2.ZERO
var sprint_active: bool = false
var is_paused: bool = false
var _jump_pending: bool = false
var jump_held: bool = false
var _jump_touch_index: int = -1
var _move_touch_index: int = -1
var _sprint_touch_index: int = -1
var _camera_touch_index: int = -1
var _camera_last_position: Vector2 = Vector2.ZERO
var _jump_mouse_active: bool = false
var _sprint_mouse_active: bool = false
var _camera_mouse_active: bool = false
var _status_label: Label
var _run_label: Label
var _metrics_label: Label
var _inventory_label: Label
var _score_label: Label
var _exploration_label: Label
var _discovery_panel: PanelContainer
var _discovery_zone_label: Label
var _discovery_title_label: Label
var _discovery_description_label: Label
var _discovery_progress_label: Label
var _discovery_timer: float = 0.0
var _camp_interact_button: Button
var _return_to_camp_button: Button
var _pause_return_camp_button: Button
var _world_exploration_mode: bool = false
var _camp_panel: PanelContainer
var _camp_panel_title: Label
var _camp_panel_subtitle: Label
var _camp_panel_content: VBoxContainer
var _camp_panel_open: bool = false
var _camp_station_prompt_text: String = ""
var _health_bar: ProgressBar
var _health_label: Label
var _healing_button: Button
var _objective_label: Label
var _pause_panel: PanelContainer
var _victory_panel: PanelContainer
var _victory_details: Label
var _root: Control
var _joystick: Control
var _native_move_joystick: VirtualJoystick
var _jump_button: Button
var _sprint_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var header := PanelContainer.new()
	header.position = Vector2(24.0, 20.0)
	header.custom_minimum_size = Vector2(390.0, 104.0)
	header.add_theme_stylebox_override("panel", _hud_panel_style())
	_root.add_child(header)
	var header_column := VBoxContainer.new()
	header_column.add_theme_constant_override("separation", 3)
	header.add_child(header_column)
	_status_label = Label.new()
	_status_label.text = "JUNTOS · NIVEL 01"
	_status_label.add_theme_font_size_override("font_size", 17)
	_status_label.add_theme_color_override("font_color", Color("#fff1d2"))
	header_column.add_child(_status_label)
	_run_label = Label.new()
	_run_label.name = "RunStatus"
	_run_label.text = "Tiempo 00:00 · Punto 0 · Recuerdos 0/3"
	_run_label.add_theme_font_size_override("font_size", 11)
	_run_label.add_theme_color_override("font_color", Color("#8ed7ca"))
	header_column.add_child(_run_label)
	_objective_label = Label.new()
	_objective_label.text = "Encuentra a tu compañero y activa los dos pulsadores."
	_objective_label.add_theme_font_size_override("font_size", 13)
	_objective_label.add_theme_color_override("font_color", Color("#b8d5d3"))
	header_column.add_child(_objective_label)

	var metrics_panel := PanelContainer.new()
	metrics_panel.name = "PerformancePanel"
	metrics_panel.position = Vector2(24.0, 130.0)
	metrics_panel.custom_minimum_size = Vector2(430.0, 30.0)
	metrics_panel.add_theme_stylebox_override("panel", _hud_panel_style())
	metrics_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(metrics_panel)
	_metrics_label = Label.new()
	_metrics_label.name = "PerformanceMetrics"
	_metrics_label.custom_minimum_size = Vector2(405.0, 24.0)
	_metrics_label.add_theme_font_size_override("font_size", 11)
	_metrics_label.add_theme_color_override("font_color", Color("#d4e4e0"))
	_metrics_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metrics_panel.add_child(_metrics_label)

	var inventory_panel := PanelContainer.new()
	inventory_panel.name = "InventoryPanel"
	inventory_panel.anchor_left = 1.0
	inventory_panel.anchor_right = 1.0
	inventory_panel.offset_left = -228.0
	inventory_panel.offset_right = -24.0
	inventory_panel.offset_top = 94.0
	inventory_panel.offset_bottom = 238.0
	inventory_panel.add_theme_stylebox_override("panel", _hud_panel_style())
	_root.add_child(inventory_panel)
	var inventory_column := VBoxContainer.new()
	inventory_column.add_theme_constant_override("separation", 4)
	inventory_panel.add_child(inventory_column)
	_score_label = Label.new()
	_score_label.name = "ScoreDisplay"
	_score_label.text = "PUNTOS  0"
	_score_label.add_theme_font_size_override("font_size", 15)
	_score_label.add_theme_color_override("font_color", Color("#f0c878"))
	inventory_column.add_child(_score_label)
	_exploration_label = Label.new()
	_exploration_label.name = "ExplorationStatus"
	_exploration_label.text = "DESCUBRIMIENTOS 0/15"
	_exploration_label.add_theme_font_size_override("font_size", 10)
	_exploration_label.add_theme_color_override("font_color", Color("#9ed9c1"))
	inventory_column.add_child(_exploration_label)
	_health_label = Label.new()
	_health_label.text = "VIDA 100%"
	_health_label.add_theme_font_size_override("font_size", 10)
	_health_label.add_theme_color_override("font_color", Color("#f3bd68"))
	inventory_column.add_child(_health_label)
	_health_bar = ProgressBar.new()
	_health_bar.name = "HealthBar"
	_health_bar.min_value = 0.0
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.custom_minimum_size.y = 8.0
	_health_bar.show_percentage = false
	inventory_column.add_child(_health_bar)
	_inventory_label = Label.new()
	_inventory_label.name = "InventoryStatus"
	_inventory_label.add_theme_font_size_override("font_size", 12)
	_inventory_label.add_theme_color_override("font_color", Color("#a8e7d4"))
	inventory_column.add_child(_inventory_label)
	_healing_button = Button.new()
	_healing_button.name = "UseHerbButton"
	_healing_button.text = "USAR HIERBA  ·  +40 VIDA"
	_healing_button.custom_minimum_size.y = 30.0
	_healing_button.add_theme_font_size_override("font_size", 10)
	_healing_button.add_theme_stylebox_override("normal", _hud_button_style())
	_healing_button.add_theme_stylebox_override("hover", _hud_button_style(true))
	_healing_button.pressed.connect(func() -> void: use_healing_item_requested.emit())
	inventory_column.add_child(_healing_button)
	update_inventory(InventoryService.get_inventory())
	update_health(100, 100)

	var pause_button := Button.new()
	pause_button.name = "PauseButton"
	pause_button.text = "Ⅱ"
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.offset_left = -86.0
	pause_button.offset_right = -24.0
	pause_button.offset_top = 22.0
	pause_button.offset_bottom = 84.0
	pause_button.add_theme_font_size_override("font_size", 26)
	pause_button.add_theme_stylebox_override("normal", _hud_button_style())
	pause_button.add_theme_stylebox_override("hover", _hud_button_style(true))
	pause_button.pressed.connect(_toggle_pause)
	_root.add_child(pause_button)
	_build_discovery_toast()

	# Godot 4.7 ships a native VirtualJoystick. On phones it accepts a
	# movement touch anywhere in the left 48% of the screen and places the
	# joystick base under that finger. The former custom fixed stick remains
	# available on desktop, where mouse/keyboard play is still supported.
	var is_mobile_platform := OS.get_name() == "Android" or OS.get_name() == "iOS"
	_native_move_joystick = _create_native_move_joystick()
	_native_move_joystick.visible = is_mobile_platform
	_native_move_joystick.mouse_filter = Control.MOUSE_FILTER_STOP if is_mobile_platform else Control.MOUSE_FILTER_IGNORE
	_root.add_child(_native_move_joystick)

	if not is_mobile_platform:
		_joystick = JOYSTICK_SCRIPT.new()
		_joystick.name = "VirtualJoystick"
		_joystick.anchor_left = 0.0
		_joystick.anchor_right = 0.0
		_joystick.anchor_top = 1.0
		_joystick.anchor_bottom = 1.0
		_joystick.offset_left = 30.0
		_joystick.offset_right = 234.0
		_joystick.offset_top = -234.0
		_joystick.offset_bottom = -30.0
		_joystick.value_changed.connect(_on_joystick_value_changed)
		_root.add_child(_joystick)

	_jump_button = Button.new()
	_jump_button.name = "JumpButton"
	_jump_button.text = "↑\nSALTAR"
	_jump_button.anchor_left = 1.0
	_jump_button.anchor_right = 1.0
	_jump_button.anchor_top = 1.0
	_jump_button.anchor_bottom = 1.0
	_jump_button.offset_left = -204.0
	_jump_button.offset_right = -30.0
	_jump_button.offset_top = -136.0
	_jump_button.offset_bottom = -30.0
	_jump_button.custom_minimum_size = Vector2(174.0, 106.0)
	_jump_button.add_theme_font_size_override("font_size", 19)
	_jump_button.add_theme_color_override("font_color", Color("#172934"))
	_jump_button.add_theme_stylebox_override("normal", _jump_style())
	_jump_button.add_theme_stylebox_override("hover", _jump_style(true))
	_jump_button.add_theme_stylebox_override("pressed", _jump_style(true))
	_jump_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jump_button.focus_mode = Control.FOCUS_NONE
	_root.add_child(_jump_button)

	_sprint_button = Button.new()
	_sprint_button.name = "SprintButton"
	_sprint_button.text = "⚡\nCORRER"
	_sprint_button.anchor_left = 1.0
	_sprint_button.anchor_right = 1.0
	_sprint_button.anchor_top = 1.0
	_sprint_button.anchor_bottom = 1.0
	_sprint_button.offset_left = -316.0
	_sprint_button.offset_right = -218.0
	_sprint_button.offset_top = -126.0
	_sprint_button.offset_bottom = -30.0
	_sprint_button.custom_minimum_size = Vector2(98.0, 96.0)
	_sprint_button.add_theme_font_size_override("font_size", 13)
	_sprint_button.add_theme_color_override("font_color", Color("#fff1d2"))
	_sprint_button.add_theme_stylebox_override("normal", _sprint_style(false))
	_sprint_button.add_theme_stylebox_override("hover", _sprint_style(true))
	_sprint_button.add_theme_stylebox_override("pressed", _sprint_style(true))
	# Let Godot's native Button handle Android touch-up/touch-down and mouse input.
	# The old hand-written hit test could miss taps after viewport/canvas scaling.
	_sprint_button.toggle_mode = true
	_sprint_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_sprint_button.focus_mode = Control.FOCUS_NONE
	_sprint_button.toggled.connect(_on_sprint_button_toggled)
	_root.add_child(_sprint_button)

	_build_pause_panel()
	_build_victory_panel()
	_build_camp_interaction_ui()

func _process(delta: float) -> void:
	if _discovery_timer > 0.0:
		_discovery_timer = maxf(_discovery_timer - delta, 0.0)
		if _discovery_timer <= 0.0 and is_instance_valid(_discovery_panel):
			_discovery_panel.visible = false
	# VirtualJoystick drives four dedicated analog InputMap actions. Polling
	# them here feeds the exact Vector2 consumed by GameManager and keeps the
	# touch stick independent from keyboard/gamepad actions.
	if is_instance_valid(_native_move_joystick) and _native_move_joystick.visible:
		if is_paused:
			move_vector = Vector2.ZERO
		else:
			move_vector = Input.get_vector(
				"touch_move_left",
				"touch_move_right",
				"touch_move_up",
				"touch_move_down",
				0.0
			)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clear_control_state()

func _create_native_move_joystick() -> VirtualJoystick:
	var joystick := VirtualJoystick.new()
	joystick.name = "NativeDynamicMoveJoystick"
	joystick.anchor_left = 0.0
	joystick.anchor_right = 0.48
	joystick.anchor_top = 0.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 0.0
	joystick.offset_right = 0.0
	joystick.offset_top = 0.0
	joystick.offset_bottom = 0.0
	joystick.joystick_mode = VirtualJoystick.JOYSTICK_DYNAMIC
	joystick.visibility_mode = VirtualJoystick.VISIBILITY_WHEN_TOUCHED
	joystick.initial_offset_ratio = Vector2(0.22, 0.76)
	joystick.joystick_size = NATIVE_JOYSTICK_SIZE
	joystick.tip_size = NATIVE_JOYSTICK_TIP_SIZE
	joystick.deadzone_ratio = 0.14
	joystick.clampzone_ratio = 1.0
	joystick.action_left = &"touch_move_left"
	joystick.action_right = &"touch_move_right"
	joystick.action_up = &"touch_move_up"
	joystick.action_down = &"touch_move_down"
	joystick.focus_mode = Control.FOCUS_NONE
	joystick.add_theme_stylebox_override(
		"normal_joystick",
		_make_joystick_style(Color(0.035, 0.085, 0.12, 0.82), Color("#6a9c99"), 108, 3, Color(0.0, 0.0, 0.0, 0.24), 6)
	)
	joystick.add_theme_stylebox_override(
		"pressed_joystick",
		_make_joystick_style(Color(0.045, 0.14, 0.16, 0.94), Color("#91d8c8"), 108, 3, Color(0.0, 0.0, 0.0, 0.28), 7)
	)
	joystick.add_theme_stylebox_override(
		"normal_tip",
		_make_joystick_style(Color("#70bfb3"), Color("#e6fff6"), 42, 2, Color(0.0, 0.0, 0.0, 0.22), 4)
	)
	joystick.add_theme_stylebox_override(
		"pressed_tip",
		_make_joystick_style(Color("#9ae9d8"), Color("#ffffff"), 42, 2, Color(0.0, 0.0, 0.0, 0.28), 5)
	)
	return joystick

func _make_joystick_style(
	background: Color,
	outline: Color,
	corner_radius: int,
	border_width: int,
	shadow: Color,
	shadow_size: int
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = outline
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(corner_radius)
	style.shadow_color = shadow
	style.shadow_size = shadow_size
	return style

# Touch is routed here before GUI dispatch so movement, jump and sprint
# can all be used at once with separate fingers on Android/iOS.
func _input(event: InputEvent) -> void:
	if is_paused or not is_instance_valid(_jump_button) or not _jump_button.is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.index == _sprint_touch_index:
			if not touch.pressed or touch.canceled:
				_sprint_touch_index = -1
			get_viewport().set_input_as_handled()
			return
		if touch.index == _move_touch_index:
			if not touch.pressed or touch.canceled:
				_move_touch_index = -1
				_joystick.call("release_external_touch")
			else:
				_joystick.call("update_from_viewport_position", touch.position)
			get_viewport().set_input_as_handled()
		elif touch.index == _jump_touch_index:
			if not touch.pressed or touch.canceled:
				_release_jump_touch(touch.index)
			get_viewport().set_input_as_handled()
		elif touch.index == _camera_touch_index:
			if not touch.pressed or touch.canceled:
				_camera_touch_index = -1
			get_viewport().set_input_as_handled()
		elif touch.pressed and not touch.canceled:
			if _sprint_touch_index == -1 and is_instance_valid(_sprint_button):
				var sprint_position := _sprint_button.make_canvas_position_local(touch.position)
				if Rect2(Vector2.ZERO, _sprint_button.size).has_point(sprint_position):
					_sprint_touch_index = touch.index
					_toggle_sprint_from_input()
					get_viewport().set_input_as_handled()
					return
			if _jump_touch_index == -1:
				var jump_position := _jump_button.make_canvas_position_local(touch.position)
				if Rect2(Vector2.ZERO, _jump_button.size).has_point(jump_position):
					_jump_touch_index = touch.index
					_press_jump()
					get_viewport().set_input_as_handled()
					return
			if _move_touch_index == -1 and is_instance_valid(_joystick):
				var stick_position := _joystick.make_canvas_position_local(touch.position)
				if Rect2(Vector2.ZERO, _joystick.size).has_point(stick_position):
					_move_touch_index = touch.index
					_joystick.call("set_external_touch_active", true)
					_joystick.call("update_from_viewport_position", touch.position)
					get_viewport().set_input_as_handled()
					return
			if _camera_touch_index == -1 and _is_camera_touch_position(touch.position):
				_camera_touch_index = touch.index
				_camera_last_position = touch.position
				get_viewport().set_input_as_handled()

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _move_touch_index and _move_touch_index != -1:
			_joystick.call("update_from_viewport_position", drag.position)
			get_viewport().set_input_as_handled()
		elif drag.index == _camera_touch_index and _camera_touch_index != -1:
			var look_delta := drag.position - _camera_last_position
			_camera_last_position = drag.position
			if look_delta.length_squared() > 0.0:
				camera_look_changed.emit(look_delta)
			get_viewport().set_input_as_handled()

	elif event is InputEventMouseButton and OS.get_name() != "Android" and OS.get_name() != "iOS":
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			if mouse_button.pressed:
				if not _sprint_mouse_active and is_instance_valid(_sprint_button):
					var sprint_position := _sprint_button.make_canvas_position_local(mouse_button.position)
					if Rect2(Vector2.ZERO, _sprint_button.size).has_point(sprint_position):
						_sprint_mouse_active = true
						_toggle_sprint_from_input()
						get_viewport().set_input_as_handled()
						return
				if not _jump_mouse_active:
					var jump_position := _jump_button.make_canvas_position_local(mouse_button.position)
					if Rect2(Vector2.ZERO, _jump_button.size).has_point(jump_position):
						_jump_mouse_active = true
						_press_jump()
						get_viewport().set_input_as_handled()
						return
			else:
				var handled_release := false
				if _sprint_mouse_active:
					_sprint_mouse_active = false
					handled_release = true
				if _jump_mouse_active:
					_release_jump_mouse()
					handled_release = true
				if handled_release:
					get_viewport().set_input_as_handled()
		elif mouse_button.button_index == MOUSE_BUTTON_RIGHT:
			if mouse_button.pressed and not _camera_mouse_active and _is_camera_touch_position(mouse_button.position):
				_camera_mouse_active = true
				_camera_last_position = mouse_button.position
				get_viewport().set_input_as_handled()
			elif not mouse_button.pressed and _camera_mouse_active:
				_camera_mouse_active = false
				get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion and _camera_mouse_active and OS.get_name() != "Android" and OS.get_name() != "iOS":
		var mouse_motion := event as InputEventMouseMotion
		var look_delta := mouse_motion.position - _camera_last_position
		_camera_last_position = mouse_motion.position
		if look_delta.length_squared() > 0.0:
			camera_look_changed.emit(look_delta)
		get_viewport().set_input_as_handled()

func _is_camera_touch_position(viewport_position: Vector2) -> bool:
	var viewport_size := get_viewport().get_visible_rect().size
	var camera_region := Rect2(
		Vector2(viewport_size.x * 0.48, viewport_size.y * 0.30),
		Vector2(viewport_size.x * 0.50, viewport_size.y * 0.48)
	)
	return camera_region.has_point(viewport_position)

func _set_sprint_active(active: bool) -> void:
	sprint_active = active
	if not is_instance_valid(_sprint_button):
		return
	_sprint_button.text = "⚡\nCORRIENDO" if active else "⚡\nCORRER"
	_sprint_button.add_theme_stylebox_override("normal", _sprint_style(active))
	_sprint_button.add_theme_stylebox_override("hover", _sprint_style(active))
	_sprint_button.add_theme_stylebox_override("pressed", _sprint_style(active))
	_sprint_button.set_pressed_no_signal(active)

func _toggle_sprint_from_input() -> void:
	# Explicit touch/mouse routing avoids relying on the GUI's single-pointer
	# button emulation while the other finger is holding the movement stick.
	_on_sprint_button_toggled(not sprint_active)

func _on_sprint_button_toggled(active: bool) -> void:
	if is_paused:
		_set_sprint_active(false)
		return
	_set_sprint_active(active)

func _press_jump() -> void:
	if is_paused:
		return
	jump_held = true
	_jump_pending = true
	_jump_button.modulate = Color(0.78, 1.0, 0.93, 1.0)
	jump_requested.emit()

func _release_jump_touch(index: int) -> void:
	if index != _jump_touch_index:
		return
	_jump_touch_index = -1
	jump_held = false
	_jump_button.modulate = Color.WHITE

func _release_jump_mouse() -> void:
	_jump_mouse_active = false
	jump_held = false
	_jump_button.modulate = Color.WHITE

func consume_jump_request() -> bool:
	var requested := _jump_pending
	_jump_pending = false
	return requested

func update_metrics(snapshot: Dictionary, player_count: int, hearts_collected: int) -> void:
	if not is_instance_valid(_metrics_label):
		return
	var fps := int(snapshot.get("fps", 0))
	var target_fps := int(snapshot.get("target_fps", fps))
	var target_achievement := float(snapshot.get("target_fps_achievement", 0.0))
	var render_scale := float(snapshot.get("render_scale", 1.0))
	var device_profile: Dictionary = snapshot.get("device_profile", {})
	var average_ms := float(snapshot.get("frame_ms_avg", 0.0))
	var p95_ms := float(snapshot.get("frame_ms_p95", 0.0))
	var p99_ms := float(snapshot.get("frame_ms_p99", 0.0))
	var max_ms := float(snapshot.get("frame_ms_max", 0.0))
	var engine_process_ms := float(snapshot.get("engine_process_ms", 0.0))
	var physics_process_ms := float(snapshot.get("physics_process_ms", 0.0))
	var actual_display_hz := float(device_profile.get("actual_display_hz", 0.0))
	var draw_calls := int(snapshot.get("draw_calls", 0))
	var memory_mb := float(snapshot.get("static_memory_mb", 0.0))
	# Keep the persistent HUD informative without laying a long diagnostics
	# sentence over the world. The complete sample remains available on demand
	# through the label tooltip and the Inspector report.
	_metrics_label.text = "%d/%d FPS · %.1f ms · P95 %.1f" % [fps, target_fps, average_ms, p95_ms]
	_metrics_label.tooltip_text = (
		"Rendimiento\nFPS reales: %d\nObjetivo del dispositivo: %d FPS\nPantalla actual: %.0f Hz · solicitada: %.0f Hz\nCumplimiento: %.0f %%\n"
		+ "Fotograma: %.2f ms · Motor: %.2f ms · Física: %.2f ms\nP95: %.2f ms\nP99: %.2f ms\nPico: %.2f ms\nEscala 3D: %.2f\n"
		+ "Objetos: %d\nDraw calls: %d\nPrimitivas: %d\nMemoria estática: %.1f MB"
	) % [
		fps,
		target_fps,
		actual_display_hz,
		float(device_profile.get("preferred_display_hz", 0.0)),
		target_achievement * 100.0,
		average_ms,
		engine_process_ms,
		physics_process_ms,
		p95_ms,
		p99_ms,
		max_ms,
		render_scale,
		int(snapshot.get("render_objects", 0)),
		draw_calls,
		int(snapshot.get("render_primitives", 0)),
		memory_mb
	]

func update_exploration(found: int, total: int) -> void:
	if is_instance_valid(_exploration_label):
		_exploration_label.text = "DESCUBRIMIENTOS %d/%d" % [clampi(found, 0, maxi(total, 0)), maxi(total, 0)]

func show_discovery(zone_name: String, title: String, description: String, found: int, total: int) -> void:
	if not is_instance_valid(_discovery_panel):
		return
	_discovery_zone_label.text = "NUEVO DESCUBRIMIENTO · %s" % zone_name.to_upper()
	_discovery_title_label.text = title
	_discovery_description_label.text = description
	_discovery_progress_label.text = "Exploración %d/%d" % [clampi(found, 0, maxi(total, 0)), maxi(total, 0)]
	update_exploration(found, total)
	_discovery_timer = 5.2
	_discovery_panel.visible = true

func _build_discovery_toast() -> void:
	_discovery_panel = PanelContainer.new()
	_discovery_panel.name = "DiscoveryToast"
	_discovery_panel.anchor_left = 0.5
	_discovery_panel.anchor_right = 0.5
	_discovery_panel.offset_left = -228.0
	_discovery_panel.offset_right = 228.0
	_discovery_panel.offset_top = 18.0
	_discovery_panel.offset_bottom = 132.0
	_discovery_panel.add_theme_stylebox_override("panel", _hud_panel_style())
	_discovery_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_discovery_panel.visible = false
	_root.add_child(_discovery_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	_discovery_panel.add_child(column)
	_discovery_zone_label = Label.new()
	_discovery_zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_discovery_zone_label.add_theme_font_size_override("font_size", 10)
	_discovery_zone_label.add_theme_color_override("font_color", Color("#8ed7ca"))
	column.add_child(_discovery_zone_label)
	_discovery_title_label = Label.new()
	_discovery_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_discovery_title_label.add_theme_font_size_override("font_size", 19)
	_discovery_title_label.add_theme_color_override("font_color", Color("#ffe1a3"))
	column.add_child(_discovery_title_label)
	_discovery_description_label = Label.new()
	_discovery_description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_discovery_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_discovery_description_label.add_theme_font_size_override("font_size", 12)
	_discovery_description_label.add_theme_color_override("font_color", Color("#d4e4e0"))
	column.add_child(_discovery_description_label)
	_discovery_progress_label = Label.new()
	_discovery_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_discovery_progress_label.add_theme_font_size_override("font_size", 10)
	_discovery_progress_label.add_theme_color_override("font_color", Color("#b8d5d3"))
	column.add_child(_discovery_progress_label)

func set_camp_interaction_available(station_title: String, prompt_text: String = "INTERACTUAR") -> void:
	_camp_station_prompt_text = station_title
	if is_instance_valid(_camp_interact_button):
		_camp_interact_button.text = "E  ·  %s" % prompt_text.to_upper()
		_camp_interact_button.tooltip_text = station_title
	_refresh_camp_action_visibility()

func clear_camp_interaction() -> void:
	_camp_station_prompt_text = ""
	_refresh_camp_action_visibility()
	if _camp_panel_open:
		close_camp_panel()

func is_camp_panel_open() -> bool:
	return _camp_panel_open

func _build_camp_interaction_ui() -> void:
	_camp_interact_button = Button.new()
	_camp_interact_button.name = "CampInteractButton"
	_camp_interact_button.anchor_left = 1.0
	_camp_interact_button.anchor_right = 1.0
	_camp_interact_button.anchor_top = 1.0
	_camp_interact_button.anchor_bottom = 1.0
	_camp_interact_button.offset_left = -472.0
	_camp_interact_button.offset_right = -326.0
	_camp_interact_button.offset_top = -112.0
	_camp_interact_button.offset_bottom = -30.0
	_camp_interact_button.custom_minimum_size = Vector2(146.0, 82.0)
	_camp_interact_button.add_theme_font_size_override("font_size", 12)
	_camp_interact_button.add_theme_color_override("font_color", Color("#fff1d2"))
	_camp_interact_button.add_theme_stylebox_override("normal", _hud_button_style())
	_camp_interact_button.add_theme_stylebox_override("hover", _hud_button_style(true))
	_camp_interact_button.pressed.connect(func() -> void: camp_interaction_requested.emit())
	_camp_interact_button.visible = false
	_root.add_child(_camp_interact_button)

	_return_to_camp_button = Button.new()
	_return_to_camp_button.name = "ReturnToCampButton"
	_return_to_camp_button.text = "⌂  CAMPAMENTO"
	_return_to_camp_button.anchor_left = 1.0
	_return_to_camp_button.anchor_right = 1.0
	_return_to_camp_button.anchor_top = 1.0
	_return_to_camp_button.anchor_bottom = 1.0
	_return_to_camp_button.offset_left = -472.0
	_return_to_camp_button.offset_right = -326.0
	_return_to_camp_button.offset_top = -112.0
	_return_to_camp_button.offset_bottom = -30.0
	_return_to_camp_button.custom_minimum_size = Vector2(146.0, 82.0)
	_return_to_camp_button.add_theme_font_size_override("font_size", 12)
	_return_to_camp_button.add_theme_color_override("font_color", Color("#fff1d2"))
	_return_to_camp_button.add_theme_stylebox_override("normal", _hud_button_style())
	_return_to_camp_button.add_theme_stylebox_override("hover", _hud_button_style(true))
	_return_to_camp_button.pressed.connect(func() -> void: return_to_camp_requested.emit())
	_return_to_camp_button.visible = false
	_root.add_child(_return_to_camp_button)

	_camp_panel = PanelContainer.new()
	_camp_panel.name = "CampHubPanel"
	_camp_panel.anchor_left = 0.5
	_camp_panel.anchor_right = 0.5
	_camp_panel.anchor_top = 0.5
	_camp_panel.anchor_bottom = 0.5
	_camp_panel.offset_left = -270.0
	_camp_panel.offset_right = 270.0
	_camp_panel.offset_top = -258.0
	_camp_panel.offset_bottom = 258.0
	_camp_panel.custom_minimum_size = Vector2(540.0, 516.0)
	_camp_panel.add_theme_stylebox_override("panel", _hud_panel_style())
	_camp_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_camp_panel.visible = false
	_root.add_child(_camp_panel)
	var margins := MarginContainer.new()
	margins.add_theme_constant_override("margin_left", 18)
	margins.add_theme_constant_override("margin_right", 18)
	margins.add_theme_constant_override("margin_top", 14)
	margins.add_theme_constant_override("margin_bottom", 14)
	_camp_panel.add_child(margins)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margins.add_child(column)
	_camp_panel_title = Label.new()
	_camp_panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_camp_panel_title.add_theme_font_size_override("font_size", 23)
	_camp_panel_title.add_theme_color_override("font_color", Color("#ffe1a3"))
	column.add_child(_camp_panel_title)
	_camp_panel_subtitle = Label.new()
	_camp_panel_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_camp_panel_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_camp_panel_subtitle.add_theme_font_size_override("font_size", 12)
	_camp_panel_subtitle.add_theme_color_override("font_color", Color("#c1d9d4"))
	column.add_child(_camp_panel_subtitle)
	var scroll := ScrollContainer.new()
	scroll.name = "CampHubScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_camp_panel_content = VBoxContainer.new()
	_camp_panel_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_camp_panel_content.add_theme_constant_override("separation", 6)
	scroll.add_child(_camp_panel_content)
	var close_button := Button.new()
	close_button.name = "CampHubCloseButton"
	close_button.text = "VOLVER AL MUNDO"
	close_button.custom_minimum_size.y = 42.0
	close_button.add_theme_stylebox_override("normal", _hud_button_style())
	close_button.add_theme_stylebox_override("hover", _hud_button_style(true))
	close_button.pressed.connect(close_camp_panel)
	column.add_child(close_button)

func _open_camp_panel(title_text: String, subtitle_text: String) -> void:
	if not is_instance_valid(_camp_panel):
		return
	_camp_panel_title.text = title_text
	_camp_panel_subtitle.text = subtitle_text
	for child in _camp_panel_content.get_children():
		_camp_panel_content.remove_child(child)
		child.queue_free()
	_camp_panel_open = true
	_camp_panel.visible = true
	_refresh_camp_action_visibility()

func _add_camp_panel_label(text_value: String, font_size: int = 13, color: Color = Color.WHITE, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = text_value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if bold:
		label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
	_camp_panel_content.add_child(label)
	return label

func set_level_title(title_text: String) -> void:
	if is_instance_valid(_status_label):
		_status_label.text = "JUNTOS · " + title_text.to_upper()

func _emit_expedition_selected(level_id: String) -> void:
	expedition_selected.emit(level_id)

func show_expedition_catalog(zones: Array[Dictionary]) -> void:
	var total_slots := 0
	var planned_slots := 0
	for zone: Dictionary in zones:
		var levels: Variant = zone.get("levels", [])
		if typeof(levels) == TYPE_ARRAY:
			total_slots += levels.size()
			for level_value: Variant in levels:
				if typeof(level_value) == TYPE_DICTIONARY and String((level_value as Dictionary).get("status", "planned")) == "planned":
					planned_slots += 1
	_open_camp_panel(
			"TABLÓN DE EXPEDICIONES",
			"%d regiones · %d expediciones previstas · %d disponibles ahora. Las demás se irán abriendo cuando construyamos sus niveles." % [zones.size(), total_slots, total_slots - planned_slots]
	)
	for zone: Dictionary in zones:
		var zone_name := String(zone.get("name", "Región"))
		_add_camp_panel_label(zone_name.to_upper(), 16, Color("#f0c878"), true)
		var levels: Variant = zone.get("levels", [])
		if typeof(levels) != TYPE_ARRAY:
			continue
		for level_value: Variant in levels:
			if typeof(level_value) != TYPE_DICTIONARY:
				continue
			var level: Dictionary = level_value
			var status := String(level.get("status", "planned"))
			var status_text := "DISPONIBLE" if status == "available" else "EN PREPARACIÓN"
			var status_color := Color("#9fe1ba") if status == "available" else Color("#abb8bb")
			var level_title := String(level.get("title", "Expedición"))
			_add_camp_panel_label("%s  ·  %s" % [level_title, status_text], 13, status_color, true)
			_add_camp_panel_label(String(level.get("description", "")), 11, Color("#b8c9c7"))
			if status == "available":
				var level_id := String(level.get("id", ""))
				if not level_id.is_empty():
					var play_button := Button.new()
					play_button.name = "ExpeditionButton_%s" % level_id
					play_button.text = "JUGAR · %s" % level_title.to_upper()
					play_button.custom_minimum_size.y = 42.0
					play_button.add_theme_font_size_override("font_size", 11)
					play_button.add_theme_color_override("font_color", Color("#fff1d2"))
					play_button.add_theme_stylebox_override("normal", _hud_button_style())
					play_button.add_theme_stylebox_override("hover", _hud_button_style(true))
					play_button.pressed.connect(_emit_expedition_selected.bind(level_id))
					_camp_panel_content.add_child(play_button)


func show_camp_service(title_text: String, description: String, service_lines: Array[String]) -> void:
	_open_camp_panel(title_text, description)
	for service_line: String in service_lines:
		_add_camp_panel_label("•  " + service_line, 13, Color("#d6e4dc"))
	_add_camp_panel_label("Este punto ya es interactivo. Sus funciones de compra y fabricación se habilitarán cuando implementemos el inventario económico y las recetas.", 11, Color("#9eb6b0"))

func show_discovery_journal(discoveries: Array[Dictionary], found_ids: Array[String]) -> void:
	var found_lookup: Dictionary = {}
	for discovery_id: String in found_ids:
		found_lookup[discovery_id] = true
	_open_camp_panel(
		"MAPA DE RECUERDOS",
		"Has encontrado %d de %d lugares. Los nombres y detalles de los secretos permanecen ocultos hasta que los descubras." % [found_ids.size(), discoveries.size()]
	)
	var zone_order: Array[String] = ["camp", "forest", "mountains", "coast", "depths"]
	var zone_names: Dictionary = {
		"camp": "Campamento Central",
		"forest": "Bosque Antiguo",
		"mountains": "Montañas y Cascadas",
		"coast": "Costa",
		"depths": "Profundidades"
	}
	for zone_id: String in zone_order:
		var zone_sites: Array[Dictionary] = []
		for site: Dictionary in discoveries:
			if String(site.get("zone_id", "")) == zone_id:
				zone_sites.append(site)
		if zone_sites.is_empty():
			continue
		var zone_found := 0
		for site: Dictionary in zone_sites:
			if found_lookup.has(String(site.get("id", ""))):
				zone_found += 1
		_add_camp_panel_label("%s  ·  %d/%d" % [String(zone_names.get(zone_id, zone_id)), zone_found, zone_sites.size()], 15, Color("#f0c878"), true)
		for site: Dictionary in zone_sites:
			var discovery_id := String(site.get("id", ""))
			if found_lookup.has(discovery_id):
				_add_camp_panel_label("✓  %s" % String(site.get("title", "Lugar encontrado")), 12, Color("#9fe1ba"))
				_add_camp_panel_label(String(site.get("description", "")), 10, Color("#b8c9c7"))
			else:
				_add_camp_panel_label("◇  Lugar por descubrir", 11, Color("#85999a"))

func close_camp_panel() -> void:
	_camp_panel_open = false
	if is_instance_valid(_camp_panel):
		_camp_panel.visible = false
	_refresh_camp_action_visibility()

func set_network_status(message: String) -> void:
	if is_instance_valid(_objective_label):
		_objective_label.text = message

func set_objective(message: String) -> void:
	set_network_status(message)

func bind_player(player: PlayerAvatar) -> void:
	if not is_instance_valid(player):
		return
	if not player.health_changed.is_connected(update_health):
		player.health_changed.connect(update_health)
	update_health(player.health, PlayerAvatar.MAX_HEALTH)

func update_score(points: int) -> void:
	if is_instance_valid(_score_label):
		_score_label.text = "PUNTOS  %d" % maxi(points, 0)

func update_health(current_health: int, maximum_health: int) -> void:
	if is_instance_valid(_health_bar):
		_health_bar.max_value = maxi(maximum_health, 1)
		_health_bar.value = clampi(current_health, 0, maximum_health)
	if is_instance_valid(_health_label):
		_health_label.text = "VIDA %d%%" % int(round(100.0 * float(current_health) / float(maximum_health)))
	if is_instance_valid(_healing_button):
		var available := InventoryService.get_count(&"healing_herb") > 0
		_healing_button.visible = available and current_health < maximum_health

func update_inventory(snapshot: Dictionary) -> void:
	if not is_instance_valid(_inventory_label):
		return
	var memories := int(snapshot.get("memory_fragment", 0))
	var herbs := int(snapshot.get("healing_herb", 0))
	var keys := int(snapshot.get("ancient_key", 0))
	_inventory_label.text = "✦ %d   🌿 %d   🗝 %d" % [memories, herbs, keys]
	if is_instance_valid(_healing_button):
		_healing_button.visible = herbs > 0 and (not is_instance_valid(_health_bar) or _health_bar.value < _health_bar.max_value)

func update_run_status(
	elapsed_seconds: float,
	checkpoint_id: int,
	collectibles_found: int,
	best_time_seconds: float,
	score_points: int = 0
) -> void:
	if not is_instance_valid(_run_label):
		return
	var current_text := _format_run_time(elapsed_seconds)
	var best_text := _format_run_time(best_time_seconds) if best_time_seconds > 0.0 else "--:--"
	_run_label.text = "Tiempo %s · Récord %s · Punto %d · Recuerdos %d/3" % [
		current_text,
		best_text,
		checkpoint_id,
		collectibles_found
	]
	update_score(score_points)

func show_victory(
	elapsed_seconds: float = 0.0,
	collectibles_found: int = 0,
	total_collectibles: int = 3,
	best_time_seconds: float = 0.0,
	rank: String = "BRONCE",
	score_points: int = 0
) -> void:
	# Results are informational, never a modal that freezes the character or
	# hides the touch controls. The manager has already returned the session
	# to the persistent open world before displaying this summary.
	_world_exploration_mode = true
	_status_label.text = "EXPEDICIÓN COMPLETADA · RANGO %s" % rank
	_objective_label.text = "Recuerdos %d/%d · %d puntos. Mundo libre: explora o pulsa CAMPAMENTO." % [
		collectibles_found, total_collectibles, maxi(score_points, 0)
	]
	update_run_status(elapsed_seconds, 2, collectibles_found, best_time_seconds, score_points)
	if is_instance_valid(_victory_details):
		var time_text := _format_run_time(elapsed_seconds)
		var best_text := _format_run_time(best_time_seconds) if best_time_seconds > 0.0 else "--:--"
		_victory_details.text = "Tiempo  %s     Récord  %s\nRecuerdos  %d/%d     Puntos  %d" % [
			time_text, best_text, collectibles_found, total_collectibles, maxi(score_points, 0)
		]
	if is_instance_valid(_victory_panel):
		_victory_panel.visible = false
	if is_instance_valid(_camp_panel):
		_camp_panel.visible = false
	_camp_panel_open = false
	move_vector = Vector2.ZERO
	sprint_active = false
	jump_held = false
	_jump_pending = false
	_refresh_camp_action_visibility()

func dismiss_victory() -> void:
	if is_instance_valid(_victory_panel):
		_victory_panel.visible = false
	move_vector = Vector2.ZERO
	sprint_active = false
	jump_held = false
	_jump_pending = false
	var is_mobile_platform := OS.get_name() == "Android" or OS.get_name() == "iOS"
	if is_instance_valid(_native_move_joystick):
		_native_move_joystick.visible = is_mobile_platform
	if is_instance_valid(_joystick):
		_joystick.visible = not is_mobile_platform
	if is_instance_valid(_jump_button):
		_jump_button.visible = true
	if is_instance_valid(_sprint_button):
		_sprint_button.visible = true
	_world_exploration_mode = true
	if is_instance_valid(_status_label):
		_status_label.text = "JUNTOS · MUNDO ABIERTO"
	if is_instance_valid(_objective_label):
		_objective_label.text = "Explora libremente las cinco regiones. Las expediciones se eligen en el tablón del campamento."
	_refresh_camp_action_visibility()

func set_world_exploration_mode(enabled: bool) -> void:
	_world_exploration_mode = enabled
	_refresh_camp_action_visibility()

func _refresh_camp_action_visibility() -> void:
	var actions_available := not is_paused and not _camp_panel_open
	var station_available := actions_available and not _camp_station_prompt_text.is_empty()
	if is_instance_valid(_camp_interact_button):
		_camp_interact_button.visible = station_available
	if is_instance_valid(_return_to_camp_button):
		_return_to_camp_button.visible = actions_available and _world_exploration_mode and not station_available
	if is_instance_valid(_pause_return_camp_button):
		_pause_return_camp_button.visible = _world_exploration_mode

func _build_victory_panel() -> void:
	_victory_panel = PanelContainer.new()
	_victory_panel.name = "VictoryPanel"
	_victory_panel.anchor_left = 0.5
	_victory_panel.anchor_right = 0.5
	_victory_panel.anchor_top = 0.5
	_victory_panel.anchor_bottom = 0.5
	_victory_panel.offset_left = -238.0
	_victory_panel.offset_right = 238.0
	_victory_panel.offset_top = -166.0
	_victory_panel.offset_bottom = 166.0
	_victory_panel.custom_minimum_size = Vector2(476.0, 332.0)
	_victory_panel.add_theme_stylebox_override("panel", _hud_panel_style())
	_victory_panel.visible = false
	_root.add_child(_victory_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_victory_panel.add_child(column)
	var title := Label.new()
	title.name = "VictoryTitle"
	title.text = "¡EXPEDICIÓN COMPLETADA!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("#ffe0a2"))
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.name = "VictorySubtitle"
	subtitle.text = "El progreso se ha guardado. El mundo continúa abierto."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color("#b8d5d3"))
	column.add_child(subtitle)
	_victory_details = Label.new()
	_victory_details.name = "VictoryDetails"
	_victory_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_details.add_theme_font_size_override("font_size", 15)
	_victory_details.add_theme_color_override("font_color", Color("#fff1d2"))
	_victory_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_victory_details)
	var continue_button := Button.new()
	continue_button.name = "VictoryContinueButton"
	continue_button.text = "CONTINUAR EXPLORANDO"
	continue_button.custom_minimum_size = Vector2(270.0, 44.0)
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_button.add_theme_font_size_override("font_size", 14)
	continue_button.add_theme_stylebox_override("normal", _hud_button_style(true))
	continue_button.add_theme_stylebox_override("hover", _hud_button_style(true))
	continue_button.pressed.connect(func() -> void: continue_exploring_requested.emit())
	column.add_child(continue_button)

	var camp_button := Button.new()
	camp_button.name = "VictoryCampButton"
	camp_button.text = "VOLVER AL CAMPAMENTO"
	camp_button.custom_minimum_size = Vector2(270.0, 40.0)
	camp_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	camp_button.add_theme_font_size_override("font_size", 13)
	camp_button.add_theme_stylebox_override("normal", _hud_button_style())
	camp_button.add_theme_stylebox_override("hover", _hud_button_style(true))
	camp_button.pressed.connect(func() -> void: return_to_camp_requested.emit())
	column.add_child(camp_button)

func _format_run_time(seconds: float) -> String:
	var total_seconds := maxi(int(floor(maxf(seconds, 0.0))), 0)
	return "%02d:%02d" % [int(total_seconds / 60), total_seconds % 60]

func _on_joystick_value_changed(value: Vector2) -> void:
	move_vector = value

func _on_jump_pressed() -> void:
	_press_jump()

func _toggle_pause() -> void:
	is_paused = not is_paused
	if is_paused:
		_clear_control_state()
	if is_instance_valid(_native_move_joystick) and _native_move_joystick.visible:
		_native_move_joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE if is_paused else Control.MOUSE_FILTER_STOP
	_refresh_camp_action_visibility()
	_pause_panel.visible = is_paused
	get_tree().paused = is_paused
	pause_toggled.emit(is_paused)

func _build_pause_panel() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.name = "PausePanel"
	_pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause_panel.position = Vector2(-220.0, -214.0)
	_pause_panel.custom_minimum_size = Vector2(440.0, 428.0)
	_pause_panel.add_theme_stylebox_override("panel", _hud_panel_style())
	_root.add_child(_pause_panel)
	var margins := MarginContainer.new()
	margins.add_theme_constant_override("margin_left", 22)
	margins.add_theme_constant_override("margin_right", 22)
	margins.add_theme_constant_override("margin_top", 18)
	margins.add_theme_constant_override("margin_bottom", 18)
	_pause_panel.add_child(margins)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margins.add_child(column)
	var title := Label.new()
	title.text = "PAUSA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 29)
	title.add_theme_color_override("font_color", Color("#fff1d2"))
	column.add_child(title)
	var resume := Button.new()
	resume.name = "ResumeButton"
	resume.text = "CONTINUAR"
	resume.custom_minimum_size.y = 46.0
	resume.pressed.connect(_toggle_pause)
	column.add_child(resume)
	_add_pause_setting_slider(column, "Sensibilidad del joystick", "MovementSensitivity", "movement_sensitivity", 0.65, 1.25, 0.05, 1.0)
	_add_pause_setting_slider(column, "Respuesta de cámara", "CameraResponse", "camera_response", 4.0, 14.0, 0.5, 9.0)
	_pause_return_camp_button = Button.new()
	_pause_return_camp_button.name = "PauseReturnToCampButton"
	_pause_return_camp_button.text = "REGRESAR AL CAMPAMENTO"
	_pause_return_camp_button.custom_minimum_size.y = 42.0
	_pause_return_camp_button.add_theme_stylebox_override("normal", _hud_button_style())
	_pause_return_camp_button.add_theme_stylebox_override("hover", _hud_button_style(true))
	_pause_return_camp_button.pressed.connect(func() -> void:
		pause_toggled.emit(false)
		is_paused = false
		_pause_panel.visible = false
		get_tree().paused = false
		return_to_camp_requested.emit()
	)
	column.add_child(_pause_return_camp_button)
	var exit_button := Button.new()
	exit_button.name = "ReturnToMenuButton"
	exit_button.text = "VOLVER AL MENÚ"
	exit_button.custom_minimum_size.y = 46.0
	exit_button.pressed.connect(_return_to_menu)
	column.add_child(exit_button)
	_pause_panel.visible = false

func _add_pause_setting_slider(
	parent: VBoxContainer,
	label_text: String,
	control_name: String,
	setting_key: String,
	minimum: float,
	maximum: float,
	step: float,
	fallback: float
) -> void:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("#d4e4e0"))
	parent.add_child(label)
	var slider := HSlider.new()
	slider.name = control_name
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = float(GameProfile.get_setting(setting_key, fallback))
	slider.custom_minimum_size.y = 28.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(value: float) -> void: GameProfile.set_setting(setting_key, value))
	parent.add_child(slider)

func _return_to_menu() -> void:
	_clear_control_state()
	get_tree().paused = false
	is_paused = false
	return_to_menu_requested.emit()

func _clear_control_state() -> void:
	move_vector = Vector2.ZERO
	_jump_pending = false
	jump_held = false
	_jump_touch_index = -1
	_move_touch_index = -1
	_sprint_touch_index = -1
	_camera_touch_index = -1
	_jump_mouse_active = false
	_sprint_mouse_active = false
	_camera_mouse_active = false
	_set_sprint_active(false)
	if is_instance_valid(_jump_button):
		_jump_button.modulate = Color.WHITE
	if is_instance_valid(_joystick):
		_joystick.call("release_external_touch")
	if is_instance_valid(_native_move_joystick):
		# The engine node resets its active finger and releases its four input
		# actions when its size changes. The tiny temporary delta is not visible,
		# and prevents a lost OS touch from leaving movement stuck after pause
		# or an application focus change.
		var native_size := _native_move_joystick.joystick_size
		_native_move_joystick.joystick_size = native_size + 0.01
		_native_move_joystick.joystick_size = native_size

func _hud_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.12, 0.17, 0.86)
	style.border_color = Color("#527980")
	style.set_border_width_all(1)
	style.set_corner_radius_all(16)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style

func _hud_button_style(hovered: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#355b69") if hovered else Color("#203e50")
	style.border_color = Color("#7ebbb1")
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	return style

func _jump_style(hovered: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#abe7d6") if hovered else Color("#8ed7ca")
	style.border_color = Color("#e0fff1")
	style.set_border_width_all(2)
	style.set_corner_radius_all(24)
	return style

func _sprint_style(active: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#d28a3b") if active else Color("#5d4a36")
	style.border_color = Color("#f4c77c")
	style.set_border_width_all(2 if active else 1)
	style.set_corner_radius_all(20)
	return style
