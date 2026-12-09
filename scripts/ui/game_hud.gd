extends CanvasLayer
class_name GameHUD

signal jump_requested
signal pause_toggled(is_paused: bool)
signal return_to_menu_requested

const JOYSTICK_SCRIPT = preload("res://scripts/ui/virtual_joystick.gd")

var move_vector: Vector2 = Vector2.ZERO
var is_paused: bool = false
var _jump_pending: bool = false
var _jump_touch_index: int = -1
var _move_touch_index: int = -1
var _jump_mouse_active: bool = false
var _status_label: Label
var _metrics_label: Label
var _objective_label: Label
var _run_label: Label
var _pause_panel: PanelContainer
var _root: Control
var _joystick: Control
var _jump_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var header := PanelContainer.new()
	header.position = Vector2(24.0, 20.0)
	header.custom_minimum_size = Vector2(360.0, 86.0)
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
	_objective_label = Label.new()
	_objective_label.text = "Encuentra a tu compañero y activa los dos pulsadores."
	_objective_label.add_theme_font_size_override("font_size", 13)
	_objective_label.add_theme_color_override("font_color", Color("#b8d5d3"))
	header_column.add_child(_objective_label)
	_run_label = Label.new()
	_run_label.text = "TIEMPO 00:00 · PUNTO 0/2 · RECUERDOS 0/3"
	_run_label.add_theme_font_size_override("font_size", 11)
	_run_label.add_theme_color_override("font_color", Color("#e0c995"))
	header_column.add_child(_run_label)

	_metrics_label = Label.new()
	_metrics_label.custom_minimum_size = Vector2(680.0, 24.0)
	_metrics_label.offset_left = 26.0
	_metrics_label.offset_top = 114.0
	_metrics_label.add_theme_font_size_override("font_size", 12)
	_metrics_label.add_theme_color_override("font_color", Color("#d4e4e0"))
	_metrics_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_metrics_label)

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
	# Android touch is captured once by this HUD so the movement finger and
	# jump finger cannot compete with the joystick's own input callback.
	if OS.get_name() == "Android" or OS.get_name() == "iOS":
		_joystick.set_process_input(false)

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

	_build_pause_panel()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clear_control_state()

# Touch is handled explicitly in viewport coordinates. The jump button is
# visual-only so it works independently of mouse-emulation settings on Android.
func _input(event: InputEvent) -> void:
	if is_paused or not is_instance_valid(_jump_button) or not _jump_button.is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.index == _move_touch_index:
			if not touch.pressed or touch.canceled:
				_move_touch_index = -1
				_joystick.call("_release_all_inputs")
			else:
				_joystick.call("_update_from_viewport_position", touch.position)
			get_viewport().set_input_as_handled()
		elif touch.index == _jump_touch_index:
			if not touch.pressed or touch.canceled:
				_release_jump_touch(touch.index)
			get_viewport().set_input_as_handled()
		elif touch.pressed and not touch.canceled:
			if _move_touch_index == -1 and is_instance_valid(_joystick):
				var stick_position := _joystick.make_canvas_position_local(touch.position)
				if Rect2(Vector2.ZERO, _joystick.size).has_point(stick_position):
					_move_touch_index = touch.index
					_joystick.call("_update_from_viewport_position", touch.position)
					get_viewport().set_input_as_handled()
					return
			if _jump_touch_index == -1:
				var local_position := _jump_button.make_canvas_position_local(touch.position)
				if Rect2(Vector2.ZERO, _jump_button.size).has_point(local_position):
					_jump_touch_index = touch.index
					_press_jump()
					get_viewport().set_input_as_handled()

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _move_touch_index and _move_touch_index != -1:
			_joystick.call("_update_from_viewport_position", drag.position)
			get_viewport().set_input_as_handled()

	elif event is InputEventMouseButton and OS.get_name() != "Android" and OS.get_name() != "iOS":
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			if mouse_button.pressed and not _jump_mouse_active and _jump_touch_index == -1:
				var local_position := _jump_button.make_canvas_position_local(mouse_button.position)
				if Rect2(Vector2.ZERO, _jump_button.size).has_point(local_position):
					_jump_mouse_active = true
					_press_jump()
					get_viewport().set_input_as_handled()
			elif not mouse_button.pressed and _jump_mouse_active:
				_release_jump_mouse()
				get_viewport().set_input_as_handled()

func _press_jump() -> void:
	if is_paused:
		return
	_jump_pending = true
	_jump_button.modulate = Color(0.78, 1.0, 0.93, 1.0)
	jump_requested.emit()

func _release_jump_touch(index: int) -> void:
	if index != _jump_touch_index:
		return
	_jump_touch_index = -1
	_jump_button.modulate = Color.WHITE

func _release_jump_mouse() -> void:
	_jump_mouse_active = false
	_jump_button.modulate = Color.WHITE

func consume_jump_request() -> bool:
	var requested := _jump_pending
	_jump_pending = false
	return requested

func update_metrics(snapshot: Dictionary, player_count: int, hearts_collected: int) -> void:
	if not is_instance_valid(_metrics_label):
		return
	var fps := int(snapshot.get("fps", 0))
	var p95_ms := float(snapshot.get("frame_ms_p95", 0.0))
	var max_ms := float(snapshot.get("frame_ms_max", 0.0))
	var render_objects := int(snapshot.get("render_objects", 0))
	var draw_calls := int(snapshot.get("draw_calls", 0))
	var memory_mb := float(snapshot.get("static_memory_mb", 0.0))
	_metrics_label.text = "%d FPS · P95 %.1f ms · Pico %.1f ms · Obj %d · Draw %d · %.0f MB · Jugadores %d/2 · Recuerdos %d/3" % [fps, p95_ms, max_ms, render_objects, draw_calls, memory_mb, player_count, hearts_collected]

func set_network_status(message: String) -> void:
	if is_instance_valid(_objective_label):
		_objective_label.text = message

func set_objective(message: String) -> void:
	set_network_status(message)

func update_run_status(elapsed_seconds: float, checkpoint_id: int, collectibles: int, best_time_seconds: float) -> void:
	if not is_instance_valid(_run_label):
		return
	var elapsed := _format_time(elapsed_seconds)
	var best := "--:--" if best_time_seconds <= 0.0 else _format_time(best_time_seconds)
	_run_label.text = "TIEMPO %s · MEJOR %s · PUNTO %d/2 · RECUERDOS %d/3" % [elapsed, best, checkpoint_id, collectibles]

func show_victory(elapsed_seconds: float = 0.0, collectibles: int = 0, total_collectibles: int = 3, best_time_seconds: float = 0.0, rank: String = "BRONCE") -> void:
	_status_label.text = "¡AVENTURA COMPLETADA!"
	_objective_label.text = "RANGO %s · %d/%d RECUERDOS · MEJOR TIEMPO %s" % [rank, collectibles, total_collectibles, _format_time(best_time_seconds)]
	_run_label.text = "TIEMPO DE ESTA PARTIDA %s · PARTIDA GUARDADA" % _format_time(elapsed_seconds)

func _format_time(seconds: float) -> String:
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
	_pause_panel.visible = is_paused
	get_tree().paused = is_paused
	pause_toggled.emit(is_paused)

func _build_pause_panel() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause_panel.position = Vector2(-210.0, -220.0)
	_pause_panel.custom_minimum_size = Vector2(420.0, 440.0)
	_pause_panel.add_theme_stylebox_override("panel", _hud_panel_style())
	_root.add_child(_pause_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	_pause_panel.add_child(column)
	var title := Label.new()
	title.text = "PAUSA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("#fff1d2"))
	column.add_child(title)
	var resume := Button.new()
	resume.text = "CONTINUAR"
	resume.custom_minimum_size.y = 52.0
	resume.pressed.connect(_toggle_pause)
	column.add_child(resume)

	var settings_title := Label.new()
	settings_title.text = "AJUSTES DE JUEGO"
	settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_title.add_theme_font_size_override("font_size", 16)
	settings_title.add_theme_color_override("font_color", Color("#8dd3ca"))
	column.add_child(settings_title)

	var movement_label := Label.new()
	movement_label.text = "Sensibilidad del joystick"
	movement_label.add_theme_color_override("font_color", Color("#dce8e4"))
	column.add_child(movement_label)
	var movement_slider := HSlider.new()
	movement_slider.name = "MovementSensitivity"
	movement_slider.min_value = 0.65
	movement_slider.max_value = 1.25
	movement_slider.step = 0.05
	movement_slider.value = float(GameProfile.get_setting("movement_sensitivity", 1.0))
	movement_slider.value_changed.connect(_on_movement_sensitivity_changed)
	column.add_child(movement_slider)

	var camera_label := Label.new()
	camera_label.text = "Respuesta de la cámara"
	camera_label.add_theme_color_override("font_color", Color("#dce8e4"))
	column.add_child(camera_label)
	var camera_slider := HSlider.new()
	camera_slider.name = "CameraResponse"
	camera_slider.min_value = 4.0
	camera_slider.max_value = 14.0
	camera_slider.step = 0.5
	camera_slider.value = float(GameProfile.get_setting("camera_response", 9.0))
	camera_slider.value_changed.connect(_on_camera_response_changed)
	column.add_child(camera_slider)

	var exit_button := Button.new()
	exit_button.text = "VOLVER AL MENÚ"
	exit_button.custom_minimum_size.y = 52.0
	exit_button.pressed.connect(_return_to_menu)
	column.add_child(exit_button)
	_pause_panel.visible = false

func _on_movement_sensitivity_changed(value: float) -> void:
	GameProfile.set_setting("movement_sensitivity", value)

func _on_camera_response_changed(value: float) -> void:
	GameProfile.set_setting("camera_response", value)

func _return_to_menu() -> void:
	_clear_control_state()
	get_tree().paused = false
	is_paused = false
	return_to_menu_requested.emit()

func _clear_control_state() -> void:
	move_vector = Vector2.ZERO
	_jump_pending = false
	_jump_touch_index = -1
	_move_touch_index = -1
	_jump_mouse_active = false
	if is_instance_valid(_jump_button):
		_jump_button.modulate = Color.WHITE
	if is_instance_valid(_joystick):
		_joystick.call("_release_all_inputs")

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
