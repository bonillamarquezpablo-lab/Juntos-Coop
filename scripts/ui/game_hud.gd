extends CanvasLayer
class_name GameHUD

signal jump_requested
signal pause_toggled(is_paused: bool)
signal return_to_menu_requested

const JOYSTICK_SCRIPT = preload("res://scripts/ui/virtual_joystick.gd")

var move_vector: Vector2 = Vector2.ZERO
var is_paused: bool = false
var _jump_pending: bool = false
var _status_label: Label
var _metrics_label: Label
var _objective_label: Label
var _pause_panel: PanelContainer
var _root: Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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

	_metrics_label = Label.new()
	_metrics_label.custom_minimum_size = Vector2(680.0, 24.0)
	_metrics_label.offset_left = 26.0
	_metrics_label.offset_top = 114.0
	_metrics_label.add_theme_font_size_override("font_size", 12)
	_metrics_label.add_theme_color_override("font_color", Color("#d4e4e0"))
	_root.add_child(_metrics_label)

	var pause_button := Button.new()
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

	var joystick = JOYSTICK_SCRIPT.new()
	joystick.name = "VirtualJoystick"
	joystick.anchor_left = 0.0
	joystick.anchor_right = 0.0
	joystick.anchor_top = 1.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 28.0
	joystick.offset_right = 192.0
	joystick.offset_top = -194.0
	joystick.offset_bottom = -30.0
	joystick.value_changed.connect(_on_joystick_value_changed)
	_root.add_child(joystick)

	var jump_button := Button.new()
	jump_button.name = "JumpButton"
	jump_button.text = "SALTAR"
	jump_button.anchor_left = 1.0
	jump_button.anchor_right = 1.0
	jump_button.anchor_top = 1.0
	jump_button.anchor_bottom = 1.0
	jump_button.offset_left = -178.0
	jump_button.offset_right = -30.0
	jump_button.offset_top = -118.0
	jump_button.offset_bottom = -30.0
	jump_button.add_theme_font_size_override("font_size", 19)
	jump_button.add_theme_color_override("font_color", Color("#172934"))
	jump_button.add_theme_stylebox_override("normal", _jump_style())
	jump_button.add_theme_stylebox_override("hover", _jump_style(true))
	jump_button.button_down.connect(_on_jump_pressed)
	_root.add_child(jump_button)

	_build_pause_panel()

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

func show_victory() -> void:
	_status_label.text = "¡LO HABÉIS CONSEGUIDO JUNTOS!"
	_objective_label.text = "La aventura acaba de empezar. Podéis repetir el recorrido."

func _on_joystick_value_changed(value: Vector2) -> void:
	move_vector = value

func _on_jump_pressed() -> void:
	_jump_pending = true
	jump_requested.emit()

func _toggle_pause() -> void:
	is_paused = not is_paused
	_pause_panel.visible = is_paused
	get_tree().paused = is_paused
	pause_toggled.emit(is_paused)

func _build_pause_panel() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause_panel.position = Vector2(-210.0, -145.0)
	_pause_panel.custom_minimum_size = Vector2(420.0, 290.0)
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
	var exit_button := Button.new()
	exit_button.text = "VOLVER AL MENÚ"
	exit_button.custom_minimum_size.y = 52.0
	exit_button.pressed.connect(_return_to_menu)
	column.add_child(exit_button)
	_pause_panel.visible = false

func _return_to_menu() -> void:
	get_tree().paused = false
	is_paused = false
	return_to_menu_requested.emit()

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
