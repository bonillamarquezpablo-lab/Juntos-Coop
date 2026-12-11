extends CanvasLayer
class_name MainMenu

signal play_solo_requested
signal continue_solo_requested
signal host_requested
signal join_requested(ip_address: String)
signal online_join_requested(server_url: String, room_code: String)

const COLOR_BACKGROUND := Color("#071522")
const COLOR_PANEL := Color("#102b3a")
const COLOR_PANEL_EDGE := Color("#315363")
const COLOR_TEXT := Color("#f4f3e8")
const COLOR_MUTED := Color("#a8bec3")
const COLOR_MINT := Color("#79dfc4")
const COLOR_AMBER := Color("#f3bd68")
const COLOR_CORAL := Color("#ef8c78")

var _root: Control
var _layout: BoxContainer
var _page: VBoxContainer
var _status_label: Label
var _ip_input: LineEdit
var _online_url_input: LineEdit
var _room_code_input: LineEdit
var _active_page: String = "home"
var _pending_status: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_background()
	_build_interface()
	_show_home()

func _build_background() -> void:
	var background := ColorRect.new()
	background.name = "Background"
	background.color = COLOR_BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([
		Color("#173b49"),
		Color("#0b2232"),
		COLOR_BACKGROUND
	])
	gradient.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	var gradient_texture := GradientTexture2D.new()
	gradient_texture.gradient = gradient
	gradient_texture.width = 512
	gradient_texture.height = 512
	gradient_texture.fill = GradientTexture2D.FILL_LINEAR
	gradient_texture.fill_from = Vector2(0.0, 0.0)
	gradient_texture.fill_to = Vector2(1.0, 1.0)

	var backdrop := TextureRect.new()
	backdrop.name = "Atmosphere"
	backdrop.texture = gradient_texture
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	_add_menu_landscape()
	_add_glow(Vector2(0.72, 0.18), 360.0, Color("#29b99d", 0.19))
	_add_glow(Vector2(0.12, 0.88), 300.0, Color("#e6a759", 0.12))
	_add_glow(Vector2(0.84, 0.55), 190.0, Color("#e8bc83", 0.08))

	var top_line := ColorRect.new()
	top_line.color = Color("#82d8c3")
	top_line.anchor_right = 1.0
	top_line.offset_bottom = 3.0
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_line)

func _add_menu_landscape() -> void:
	# The title screen needs a visual horizon rather than a blank gradient.
	# Layered low-contrast ridges and small tree silhouettes add depth while
	# remaining a tiny 2D background with no 3D scene, textures or runtime cost.
	var viewport_size := get_viewport().get_visible_rect().size
	var width := viewport_size.x
	var height := viewport_size.y
	if width < 2.0 or height < 2.0:
		return

	var landscape := Node2D.new()
	landscape.name = "MenuLandscape"
	landscape.z_index = 1
	landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE if landscape is Control else 0
	add_child(landscape)

	var far_ridge := Polygon2D.new()
	far_ridge.name = "FarMountainRidge"
	far_ridge.color = Color("#193643")
	far_ridge.polygon = PackedVector2Array([
		Vector2(0.0, height * 0.70),
		Vector2(width * 0.12, height * 0.56),
		Vector2(width * 0.22, height * 0.67),
		Vector2(width * 0.36, height * 0.49),
		Vector2(width * 0.49, height * 0.68),
		Vector2(width * 0.64, height * 0.53),
		Vector2(width * 0.78, height * 0.69),
		Vector2(width * 0.90, height * 0.54),
		Vector2(width, height * 0.66),
		Vector2(width, height),
		Vector2(0.0, height)
	])
	landscape.add_child(far_ridge)

	var middle_ridge := Polygon2D.new()
	middle_ridge.name = "MiddleForestRidge"
	middle_ridge.color = Color("#102b37")
	middle_ridge.polygon = PackedVector2Array([
		Vector2(0.0, height * 0.79),
		Vector2(width * 0.14, height * 0.70),
		Vector2(width * 0.29, height * 0.76),
		Vector2(width * 0.45, height * 0.68),
		Vector2(width * 0.61, height * 0.78),
		Vector2(width * 0.77, height * 0.69),
		Vector2(width * 0.91, height * 0.76),
		Vector2(width, height * 0.71),
		Vector2(width, height),
		Vector2(0.0, height)
	])
	landscape.add_child(middle_ridge)

	var foreground := Polygon2D.new()
	foreground.name = "ForegroundHills"
	foreground.color = Color("#0a202b")
	foreground.polygon = PackedVector2Array([
		Vector2(0.0, height * 0.88),
		Vector2(width * 0.16, height * 0.83),
		Vector2(width * 0.31, height * 0.89),
		Vector2(width * 0.50, height * 0.81),
		Vector2(width * 0.68, height * 0.88),
		Vector2(width * 0.84, height * 0.82),
		Vector2(width, height * 0.87),
		Vector2(width, height),
		Vector2(0.0, height)
	])
	landscape.add_child(foreground)

	for tree_index in range(9):
		var tree_root := Node2D.new()
		tree_root.name = "MenuPine_%02d" % tree_index
		var x_position := width * (0.055 + float(tree_index) * 0.112)
		var base_y := height * (0.91 + float(tree_index % 3) * 0.018)
		var tree_height := height * (0.105 + float((tree_index * 3) % 4) * 0.012)
		tree_root.position = Vector2(x_position, base_y)
		landscape.add_child(tree_root)

		var trunk := Polygon2D.new()
		trunk.color = Color("#102a31")
		trunk.polygon = PackedVector2Array([
			Vector2(-2.2, 0.0),
			Vector2(2.2, 0.0),
			Vector2(1.7, -tree_height * 0.52),
			Vector2(-1.7, -tree_height * 0.52)
		])
		tree_root.add_child(trunk)

		for tier in range(3):
			var crown := Polygon2D.new()
			crown.name = "Crown_%d" % tier
			crown.color = Color("#163a3c").darkened(float(tier) * 0.08)
			var tip_y := -tree_height * (0.50 + float(tier) * 0.23)
			var half_width := tree_height * (0.24 - float(tier) * 0.035)
			crown.polygon = PackedVector2Array([
				Vector2(0.0, tip_y - tree_height * 0.30),
				Vector2(-half_width, tip_y + tree_height * 0.16),
				Vector2(half_width, tip_y + tree_height * 0.16)
			])
			tree_root.add_child(crown)

	var trail := Line2D.new()
	trail.name = "DistantTrail"
	trail.width = maxf(2.0, height * 0.004)
	trail.default_color = Color("#b99a70", 0.22)
	trail.points = PackedVector2Array([
		Vector2(width * 0.78, height),
		Vector2(width * 0.74, height * 0.94),
		Vector2(width * 0.77, height * 0.88),
		Vector2(width * 0.72, height * 0.82)
	])
	landscape.add_child(trail)

func _add_glow(anchor: Vector2, diameter: float, glow_color: Color) -> void:
	var glow_gradient := Gradient.new()
	glow_gradient.colors = PackedColorArray([glow_color, Color(glow_color.r, glow_color.g, glow_color.b, 0.0)])
	glow_gradient.offsets = PackedFloat32Array([0.0, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = glow_gradient
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL

	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.size = Vector2.ONE * diameter
	image.position = Vector2(get_viewport().get_visible_rect().size.x * anchor.x, get_viewport().get_visible_rect().size.y * anchor.y) - image.size * 0.5
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(image)

func _build_interface() -> void:
	_root = Control.new()
	_root.name = "MenuRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_root)

	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 24)
	margins.add_theme_constant_override("margin_right", 24)
	margins.add_theme_constant_override("margin_top", 18)
	margins.add_theme_constant_override("margin_bottom", 18)
	_root.add_child(margins)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margins.add_child(center)

	_layout = BoxContainer.new()
	_layout.name = "MenuLayout"
	var viewport_size := get_viewport().get_visible_rect().size
	var compact_vertical := viewport_size.x < viewport_size.y * 1.05
	_layout.vertical = compact_vertical
	_layout.add_theme_constant_override("separation", 26)
	_layout.custom_minimum_size.x = minf(viewport_size.x - 48.0, 880.0)
	center.add_child(_layout)

	var brand := VBoxContainer.new()
	brand.name = "BrandPanel"
	brand.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_theme_constant_override("separation", 8)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand.custom_minimum_size.x = 0.0 if compact_vertical else 280.0
	_layout.add_child(brand)

	var brand_tag := Label.new()
	brand_tag.text = "AVENTURA COOPERATIVA"
	brand_tag.add_theme_font_size_override("font_size", 11)
	brand_tag.add_theme_color_override("font_color", COLOR_MINT)
	brand.add_child(brand_tag)

	var logo := Label.new()
	logo.name = "GameLogo"
	logo.text = "JUNTOS"
	logo.add_theme_font_size_override("font_size", 56 if compact_vertical else 68)
	logo.add_theme_color_override("font_color", COLOR_TEXT)
	logo.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.24))
	logo.add_theme_constant_override("shadow_offset_x", 2)
	logo.add_theme_constant_override("shadow_offset_y", 4)
	brand.add_child(logo)

	var accent := ColorRect.new()
	accent.custom_minimum_size = Vector2(82.0, 5.0)
	accent.color = COLOR_AMBER
	brand.add_child(accent)

	var tagline := Label.new()
	tagline.text = "Una aventura. Dos jugadores."
	tagline.add_theme_font_size_override("font_size", 18 if compact_vertical else 23)
	tagline.add_theme_color_override("font_color", COLOR_TEXT)
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brand.add_child(tagline)

	var brand_note := Label.new()
	brand_note.text = "EXPLORA · COOPERA · AVANZA"
	brand_note.add_theme_font_size_override("font_size", 10)
	brand_note.add_theme_color_override("font_color", COLOR_MUTED)
	brand.add_child(brand_note)

	var world_note := Label.new()
	world_note.name = "WorldOverview"
	world_note.text = "CINCO REGIONES · QUINCE DESCUBRIMIENTOS"
	world_note.add_theme_font_size_override("font_size", 9)
	world_note.add_theme_color_override("font_color", Color("#8ab2b0"))
	world_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brand.add_child(world_note)

	var card := PanelContainer.new()
	card.name = "MenuCard"
	card.custom_minimum_size = Vector2(0.0, 0.0) if compact_vertical else Vector2(390.0, 0.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _card_style())
	_layout.add_child(card)

	var card_margins := MarginContainer.new()
	card_margins.add_theme_constant_override("margin_left", 24)
	card_margins.add_theme_constant_override("margin_right", 24)
	card_margins.add_theme_constant_override("margin_top", 22)
	card_margins.add_theme_constant_override("margin_bottom", 20)
	card.add_child(card_margins)

	_page = VBoxContainer.new()
	_page.name = "MenuPage"
	_page.add_theme_constant_override("separation", 11)
	card_margins.add_child(_page)

func _clear_page() -> void:
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	_status_label = null
	_ip_input = null
	_online_url_input = null
	_room_code_input = null

func _add_page_heading(title_text: String, hint: String) -> void:
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	_page.add_child(title)

	if hint.is_empty():
		return
	var subtitle := Label.new()
	subtitle.text = hint
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", COLOR_MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_page.add_child(subtitle)

	var divider := ColorRect.new()
	divider.color = Color("#315563")
	divider.custom_minimum_size.y = 1.0
	_page.add_child(divider)

func _add_status() -> void:
	_status_label = Label.new()
	_status_label.name = "MenuStatus"
	_status_label.text = _pending_status
	_status_label.visible = not _pending_status.is_empty()
	_status_label.add_theme_font_size_override("font_size", 11)
	_status_label.add_theme_color_override("font_color", COLOR_AMBER)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_page.add_child(_status_label)

func _show_home() -> void:
	_active_page = "home"
	_clear_page()
	_add_page_heading("TU AVENTURA", "")
	var saved_run := GameProfile.has_saved_run(GameProfile.DEFAULT_LEVEL_ID)
	if saved_run:
		_add_action_button(_page, "CONTINUAR", _emit_continue_solo, "primary", "ContinueAdventureButton", 58.0, 17)
	else:
		_add_action_button(_page, "JUGAR", _show_play_options, "primary", "PlayButton", 58.0, 17)

	var quick_actions := HBoxContainer.new()
	quick_actions.name = "QuickActions"
	quick_actions.add_theme_constant_override("separation", 10)
	quick_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(quick_actions)
	_add_action_button(quick_actions, "COOPERATIVO", _show_multiplayer_options, "secondary", "MultiplayerButton", 44.0, 12)
	var settings_button := _add_action_button(quick_actions, "⚙", _show_settings, "quiet", "SettingsButton", 44.0, 18)
	settings_button.custom_minimum_size.x = 54.0
	settings_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	settings_button.tooltip_text = "Ajustes"
	_add_status()
	_add_footer("ANDROID  ·  PC")

func _show_play_options() -> void:
	_active_page = "play"
	_clear_page()
	_add_page_heading("AVENTURA", "Continúa donde lo dejaste o empieza de nuevo.")
	if GameProfile.has_saved_run(GameProfile.DEFAULT_LEVEL_ID):
		_add_action_button(_page, "CONTINUAR AVENTURA", _emit_continue_solo, "primary", "ContinueAdventureButton")
	_add_action_button(_page, "NUEVA PARTIDA", _emit_play_solo, "secondary", "NewGameButton")
	_add_action_button(_page, "VOLVER", _show_home, "quiet", "BackButton")
	_add_status()

func _show_multiplayer_options() -> void:
	_active_page = "multiplayer"
	_clear_page()
	_add_page_heading("JUGAR CON ALGUIEN", "Una persona crea la partida y la otra se une.")
	_add_action_button(_page, "MISMA WI-FI", _show_lan_options, "primary", "LocalNetworkButton")
	_add_action_button(_page, "POR INTERNET", _show_online_options, "secondary", "OnlineNetworkButton")
	_add_action_button(_page, "VOLVER", _show_home, "quiet", "BackButton")
	_add_status()

func _show_lan_options() -> void:
	_active_page = "lan"
	_clear_page()
	_add_page_heading("MISMA WI-FI", "Jugad conectados a la misma red.")
	_add_action_button(_page, "CREAR PARTIDA", _emit_host, "primary", "HostGameButton")
	_ip_input = _make_input("IP del anfitrión")
	_ip_input.name = "HostAddress"
	_page.add_child(_ip_input)
	_add_action_button(_page, "UNIRME", _join_lan_pressed, "secondary", "JoinLocalButton")
	_add_action_button(_page, "VOLVER", _show_multiplayer_options, "quiet", "BackButton")
	_add_status()

func _show_online_options() -> void:
	_active_page = "online"
	_clear_page()
	_add_page_heading("POR INTERNET", "Necesitáis la dirección del servidor y el código de sala.")
	_online_url_input = _make_input("Dirección segura · wss://...")
	_online_url_input.name = "OnlineServerAddress"
	_page.add_child(_online_url_input)
	_room_code_input = _make_input("Código de la sala")
	_room_code_input.name = "OnlineRoomCode"
	_room_code_input.secret = true
	_page.add_child(_room_code_input)
	_add_action_button(_page, "CONECTAR", _join_online_pressed, "primary", "ConnectOnlineButton")
	_add_action_button(_page, "VOLVER", _show_multiplayer_options, "quiet", "BackButton")
	_add_status()

func _show_settings() -> void:
	_active_page = "settings"
	_clear_page()
	_add_page_heading("AJUSTES", "Adapta los controles a tu forma de jugar.")

	_add_setting_slider("Sensibilidad del joystick", "movement_sensitivity", 0.65, 1.25, 0.05, 1.0)
	_add_setting_slider("Respuesta de cámara", "camera_response", 4.0, 14.0, 0.5, 9.0)
	_add_action_button(_page, "VOLVER", _show_home, "primary", "BackButton")
	_add_status()

func _add_setting_slider(label_text: String, setting_key: String, minimum: float, maximum: float, step: float, fallback: float) -> void:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", COLOR_TEXT)
	_page.add_child(label)

	var slider := HSlider.new()
	slider.name = "Setting_" + setting_key
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = float(GameProfile.get_setting(setting_key, fallback))
	slider.custom_minimum_size.y = 30.0
	slider.value_changed.connect(func(value: float) -> void: GameProfile.set_setting(setting_key, value))
	_page.add_child(slider)

func _add_action_button(parent: Container, title_text: String, callback: Callable, style_name: String, control_name: String, button_height: float = 52.0, font_size: int = 15) -> Button:
	var button := Button.new()
	button.name = control_name
	button.text = title_text
	button.custom_minimum_size.y = button_height
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", COLOR_BACKGROUND if style_name == "primary" else COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", COLOR_BACKGROUND if style_name == "primary" else COLOR_TEXT)
	button.add_theme_color_override("font_pressed_color", COLOR_BACKGROUND)
	button.add_theme_stylebox_override("normal", _button_style(style_name, false))
	button.add_theme_stylebox_override("hover", _button_style(style_name, true))
	button.add_theme_stylebox_override("pressed", _button_style(style_name, true))
	button.add_theme_stylebox_override("focus", _button_style(style_name, true))
	button.pressed.connect(AudioManager.play_ui)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _make_input(placeholder: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.custom_minimum_size.y = 48.0
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override("font_size", 14)
	field.add_theme_color_override("font_color", COLOR_TEXT)
	field.add_theme_color_override("font_placeholder_color", COLOR_MUTED)
	field.add_theme_stylebox_override("normal", _input_style(false))
	field.add_theme_stylebox_override("focus", _input_style(true))
	return field

func _add_footer(value: String) -> void:
	var footer := Label.new()
	footer.text = value
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 9)
	footer.add_theme_color_override("font_color", Color("#77929a"))
	_page.add_child(footer)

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
	_pending_status = message
	if is_instance_valid(_status_label):
		_status_label.text = message
		_status_label.visible = not message.is_empty()

func _card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#102b3a", 0.97)
	style.border_color = COLOR_PANEL_EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(22)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	style.shadow_size = 24
	return style

func _button_style(style_name: String, hovered: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	match style_name:
		"primary":
			style.bg_color = COLOR_AMBER.lightened(0.08) if hovered else COLOR_AMBER
			style.border_color = Color("#ffe0a6")
		"secondary":
			style.bg_color = Color("#26998b") if hovered else Color("#18776f")
			style.border_color = Color("#75ddc3")
		_:
			style.bg_color = Color("#23465a") if hovered else Color("#19394b")
			style.border_color = Color("#47798a")
	style.set_border_width_all(1)
	style.set_corner_radius_all(13)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 9.0
	style.content_margin_bottom = 9.0
	return style

func _input_style(focused: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#0a1d2b")
	style.border_color = COLOR_MINT if focused else Color("#315563")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 15.0
	style.content_margin_right = 15.0
	return style
