extends CanvasLayer
class_name MainMenu

signal play_solo_requested
signal continue_solo_requested
signal host_requested
signal join_requested(ip_address: String)
signal online_join_requested(server_url: String, room_code: String)

var _ip_input: LineEdit
var _online_url_input: LineEdit
var _room_code_input: LineEdit
var _status_label: Label

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color("#07131e")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var glow := ColorRect.new()
	glow.color = Color(0.10, 0.30, 0.32, 0.20)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_theme_constant_override("margin_left", 18)
	center.add_theme_constant_override("margin_right", 18)
	center.add_theme_constant_override("margin_top", 14)
	center.add_theme_constant_override("margin_bottom", 14)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560.0, 660.0)
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)

	var margins := MarginContainer.new()
	margins.add_theme_constant_override("margin_left", 28)
	margins.add_theme_constant_override("margin_right", 28)
	margins.add_theme_constant_override("margin_top", 22)
	margins.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margins)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	margins.add_child(scroll)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)

	var eyebrow := Label.new()
	eyebrow.text = "AVENTURA COOPERATIVA · DOS JUGADORES"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 12)
	eyebrow.add_theme_color_override("font_color", Color("#8dd3ca"))
	column.add_child(eyebrow)

	var title := Label.new()
	title.text = "JUNTOS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color("#fff1d2"))
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Dos jugadores. Un mismo camino. Una aventura compartida."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color("#c7d4d7"))
	column.add_child(subtitle)

	_add_section_label(column, "AVENTURA")
	if GameProfile.has_saved_run(GameProfile.DEFAULT_LEVEL_ID):
		var continue_button := _add_button(column, "CONTINUAR AVENTURA", Callable(self, "_emit_continue_solo"), true)
		continue_button.name = "ContinueAdventureButton"
	_add_button(column, "NUEVA PARTIDA · PRÁCTICA", Callable(self, "_emit_play_solo"), true)
	_add_button(column, "CREAR PARTIDA · MISMA WI-FI", Callable(self, "_emit_host"), false)

	_add_section_label(column, "UNIRSE POR WI-FI LOCAL")
	_ip_input = _make_input("IP local del anfitrión · 192.168.1.20")
	column.add_child(_ip_input)
	_add_button(column, "UNIRSE A LA PARTIDA LOCAL", _join_lan_pressed, false)

	_add_section_label(column, "UNIRSE POR INTERNET")
	_online_url_input = _make_input("Servidor seguro · wss://juegos.tudominio.es/game")
	column.add_child(_online_url_input)
	_room_code_input = _make_input("Código privado de la partida")
	_room_code_input.secret = true
	column.add_child(_room_code_input)
	_add_button(column, "CONECTAR A PARTIDA ONLINE", _join_online_pressed, true)

	var controls := Label.new()
	controls.text = "MÓVIL: joystick izquierdo + botón de salto  ·  PC: WASD + espacio\nOnline: ambas personas usan el mismo servidor y código privado."
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_theme_font_size_override("font_size", 11)
	controls.add_theme_color_override("font_color", Color("#93a9b0"))
	column.add_child(controls)

	_status_label = Label.new()
	_status_label.text = "Versión de desarrollo · La conexión online requiere un servidor desplegado."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size.y = 38.0
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color("#f0ce84"))
	column.add_child(_status_label)

func _emit_play_solo() -> void:
	play_solo_requested.emit()

func _emit_continue_solo() -> void:
	continue_solo_requested.emit()

func _emit_host() -> void:
	host_requested.emit()

func _join_lan_pressed() -> void:
	join_requested.emit(_ip_input.text.strip_edges())

func _join_online_pressed() -> void:
	online_join_requested.emit(_online_url_input.text.strip_edges(), _room_code_input.text.strip_edges())

func show_status(message: String) -> void:
	if is_instance_valid(_status_label):
		_status_label.text = message

func _add_section_label(parent: VBoxContainer, value: String) -> void:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color("#8dd3ca"))
	label.add_theme_constant_override("outline_size", 0)
	parent.add_child(label)

func _make_input(placeholder: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.custom_minimum_size.y = 48.0
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override("font_size", 14)
	field.add_theme_color_override("font_color", Color("#f2f5ef"))
	field.add_theme_color_override("font_placeholder_color", Color("#8297a0"))
	field.add_theme_stylebox_override("normal", _input_style())
	field.add_theme_stylebox_override("focus", _input_style(true))
	return field

func _add_button(parent: VBoxContainer, text_value: String, callback: Callable, primary: bool) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size.y = 50.0
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("#12212a") if primary else Color("#f3ead7"))
	button.add_theme_color_override("font_hover_color", Color("#12212a") if primary else Color("#ffffff"))
	button.add_theme_stylebox_override("normal", _button_style(primary, false))
	button.add_theme_stylebox_override("hover", _button_style(primary, true))
	button.add_theme_stylebox_override("pressed", _button_style(primary, true))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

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
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	return style
