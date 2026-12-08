extends CanvasLayer
class_name MainMenu

signal host_requested
signal join_requested(address: String)

var menu_panel: PanelContainer
var status_label: Label
var ip_input: LineEdit
var hints: HBoxContainer


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	menu_panel = PanelContainer.new()
	menu_panel.custom_minimum_size = Vector2(340, 0)
	center.add_child(menu_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.075, 0.11, 0.94)
	panel_style.border_color = Color(0.28, 0.78, 0.72, 0.9)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(18)
	panel_style.content_margin_left = 22
	panel_style.content_margin_right = 22
	panel_style.content_margin_top = 22
	panel_style.content_margin_bottom = 22
	menu_panel.add_theme_stylebox_override("panel", panel_style)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	menu_panel.add_child(stack)

	var title := Label.new()
	title.text = "JUNTOS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(0.48, 0.94, 0.84))
	stack.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Dos jugadores. Una aventura."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color(0.82, 0.89, 0.94))
	stack.add_child(subtitle)

	var host_button := Button.new()
	host_button.text = "Crear partida"
	host_button.custom_minimum_size.y = 54
	host_button.pressed.connect(func() -> void: host_requested.emit())
	stack.add_child(host_button)

	ip_input = LineEdit.new()
	ip_input.placeholder_text = "IP del otro jugador (misma Wi-Fi)"
	ip_input.custom_minimum_size.y = 48
	ip_input.clear_button_enabled = true
	stack.add_child(ip_input)

	var join_button := Button.new()
	join_button.text = "Unirse a una partida"
	join_button.custom_minimum_size.y = 54
	join_button.pressed.connect(func() -> void: join_requested.emit(ip_input.text.strip_edges()))
	stack.add_child(join_button)

	var note := Label.new()
	note.text = "Prototipo local · Cooperativo para 2"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.65, 0.75, 0.8))
	stack.add_child(note)

	status_label = Label.new()
	status_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	status_label.offset_left = 18
	status_label.offset_right = -18
	status_label.offset_top = 14
	status_label.offset_bottom = 58
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 20)
	root.add_child(status_label)

	hints = HBoxContainer.new()
	hints.anchor_left = 0
	hints.anchor_top = 1
	hints.anchor_right = 1
	hints.anchor_bottom = 1
	hints.offset_left = 18
	hints.offset_top = -64
	hints.offset_right = -18
	hints.offset_bottom = -12
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	hints.add_theme_constant_override("separation", 36)
	root.add_child(hints)

	var move_hint := Label.new()
	move_hint.text = "◉ Arrastra a la izquierda para moverte"
	move_hint.add_theme_font_size_override("font_size", 15)
	hints.add_child(move_hint)

	var jump_hint := Label.new()
	jump_hint.text = "Toca a la derecha para saltar"
	jump_hint.add_theme_font_size_override("font_size", 15)
	hints.add_child(jump_hint)

	hints.hide()


func set_status(message: String) -> void:
	status_label.text = message


func show_game(active: bool) -> void:
	menu_panel.visible = not active
	hints.visible = active
