extends CanvasLayer
class_name MainMenu

signal play_solo_requested
signal host_requested
signal join_requested(ip_address: String)

var _ip_input: LineEdit
var _status_label: Label

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color("#0b1725")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var glow := ColorRect.new()
	glow.color = Color(0.13, 0.32, 0.38, 0.28)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(500.0, 570.0)
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)

	var margins := MarginContainer.new()
	margins.add_theme_constant_override("margin_left", 38)
	margins.add_theme_constant_override("margin_right", 38)
	margins.add_theme_constant_override("margin_top", 32)
	margins.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margins)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margins.add_child(column)

	var eyebrow := Label.new()
	eyebrow.text = "AVENTURA COOPERATIVA · ANDROID"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 13)
	eyebrow.add_theme_color_override("font_color", Color("#8dd3ca"))
	column.add_child(eyebrow)

	var title := Label.new()
	title.text = "JUNTOS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 62)
	title.add_theme_color_override("font_color", Color("#fff1d2"))
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Dos jugadores. Un mismo camino. Una aventura compartida."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color("#c7d4d7"))
	column.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 8.0
	column.add_child(spacer)

	_add_button(column, "PRÁCTICA INDIVIDUAL", Callable(self, "_emit_play_solo"), true)
	_add_button(column, "CREAR PARTIDA · ANFITRIÓN", Callable(self, "_emit_host"), false)

	_ip_input = LineEdit.new()
	_ip_input.placeholder_text = "IP local del anfitrión · 192.168.1.20"
	_ip_input.custom_minimum_size.y = 54.0
	_ip_input.add_theme_font_size_override("font_size", 17)
	_ip_input.add_theme_stylebox_override("normal", _input_style())
	_ip_input.add_theme_stylebox_override("focus", _input_style(true))
	column.add_child(_ip_input)
	_add_button(column, "UNIRSE A LA PARTIDA", _join_pressed, false)

	var controls := Label.new()
	controls.text = "MÓVIL: joystick izquierdo + botón de salto\nPC: flechas o WASD + espacio"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 12)
	controls.add_theme_color_override("font_color", Color("#93a9b0"))
	column.add_child(controls)

	_status_label = Label.new()
	_status_label.text = "Versión de desarrollo · Android primero"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size.y = 34.0
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", Color("#f0ce84"))
	column.add_child(_status_label)

func _emit_play_solo() -> void:
	play_solo_requested.emit()

func _emit_host() -> void:
	host_requested.emit()

func _join_pressed() -> void:
	join_requested.emit(_ip_input.text.strip_edges())

func show_status(message: String) -> void:
	if is_instance_valid(_status_label):
		_status_label.text = message

func _add_button(parent: VBoxContainer, text_value: String, callback: Callable, primary: bool) -> void:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size.y = 58.0
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color("#12212a") if primary else Color("#f3ead7"))
	button.add_theme_color_override("font_hover_color", Color("#12212a") if primary else Color("#ffffff"))
	button.add_theme_stylebox_override("normal", _button_style(primary, false))
	button.add_theme_stylebox_override("hover", _button_style(primary, true))
	button.add_theme_stylebox_override("pressed", _button_style(primary, true))
	button.pressed.connect(callback)
	parent.add_child(button)

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#142536")
	style.border_color = Color("#395563")
	style.set_border_width_all(1)
	style.set_corner_radius_all(24)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	style.shadow_size = 24
	return style

func _button_style(primary: bool, hovered: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#8ed7ca") if primary else (Color("#315267") if hovered else Color("#263f52"))
	style.border_color = Color("#b7eee0") if primary else Color("#486a7c")
	style.set_border_width_all(1)
	style.set_corner_radius_all(13)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	return style

func _input_style(focused: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0d1b29")
	style.border_color = Color("#82cfc2") if focused else Color("#405b6a")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	return style
