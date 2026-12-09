extends Control

signal value_changed(value: Vector2)

@export_range(0.0, 0.25, 0.01) var deadzone: float = 0.12
@export_range(0.75, 1.75, 0.05) var response_curve: float = 1.30

const CONTROL_SIZE := Vector2(220.0, 220.0)
const TRAVEL_RADIUS_RATIO: float = 0.365
const BASE_RADIUS_RATIO: float = 0.445
const KNOB_RADIUS_RATIO: float = 0.30
const KNOB_OFFSET_RATIO: float = 0.355
const CHANGE_EPSILON_SQUARED: float = 0.0001

var value: Vector2 = Vector2.ZERO
var _visual_value: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _mouse_active: bool = false
var _external_touch_active: bool = false
var _active: bool = false
var _knob: Vector2 = Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = CONTROL_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	queue_redraw()

func _process(delta: float) -> void:
	# The gameplay value returns to zero immediately on release. Only the
	# rendered thumb eases home, so the control feels physical without adding
	# movement lag to the character.
	var next_visual := _visual_value.lerp(value, 1.0 - exp(-delta * 24.0))
	if next_visual.distance_squared_to(_visual_value) > 0.00001:
		_visual_value = next_visual
		_update_knob_position()
		queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_knob_position()
		queue_redraw()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all_inputs()

# GameHUD owns touch routing on mobile so a second finger can press jump or
# sprint while the movement finger remains attached to this stick.
func set_external_touch_active(active: bool) -> void:
	_external_touch_active = active
	_active = active
	queue_redraw()

func update_from_viewport_position(viewport_position: Vector2) -> void:
	_update_from_local_position(make_canvas_position_local(viewport_position))

func release_external_touch() -> void:
	_external_touch_active = false
	_active = false
	_set_value(Vector2.ZERO)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if _external_touch_active or not is_visible_in_tree() or not is_inside_tree():
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.index == _touch_index:
			if not touch.pressed or touch.canceled:
				_release_touch(touch.index)
			else:
				update_from_viewport_position(touch.position)
			get_viewport().set_input_as_handled()
		elif touch.pressed and not touch.canceled and _touch_index == -1 and not _mouse_active:
			var local_position := make_canvas_position_local(touch.position)
			if Rect2(Vector2.ZERO, size).has_point(local_position):
				_touch_index = touch.index
				_active = true
				update_from_viewport_position(touch.position)
				get_viewport().set_input_as_handled()

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index and _touch_index != -1:
			update_from_viewport_position(drag.position)
			get_viewport().set_input_as_handled()

	elif event is InputEventMouseButton and OS.get_name() != "Android" and OS.get_name() != "iOS":
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			if mouse_button.pressed and not _mouse_active and _touch_index == -1:
				var local_position := make_canvas_position_local(mouse_button.position)
				if Rect2(Vector2.ZERO, size).has_point(local_position):
					_mouse_active = true
					_active = true
					update_from_viewport_position(mouse_button.position)
					get_viewport().set_input_as_handled()
			elif not mouse_button.pressed and _mouse_active:
				_release_mouse()
				get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion and _mouse_active and OS.get_name() != "Android" and OS.get_name() != "iOS":
		update_from_viewport_position((event as InputEventMouseMotion).position)
		get_viewport().set_input_as_handled()

func _update_from_local_position(local_position: Vector2) -> void:
	var radius := minf(size.x, size.y) * TRAVEL_RADIUS_RATIO
	var center := size * 0.5
	var offset := local_position - center
	var raw_strength := clampf(offset.length() / maxf(radius, 1.0), 0.0, 1.0)

	if raw_strength <= deadzone:
		_set_value(Vector2.ZERO)
		return

	# A slightly convex curve gives finer control around the centre. The
	# previous sub-linear curve amplified tiny thumb movements and made it
	# difficult to walk carefully or line up with a cooperative switch.
	var direction := offset / maxf(offset.length(), 0.001)
	var remapped_strength := clampf((raw_strength - deadzone) / (1.0 - deadzone), 0.0, 1.0)
	var shaped_strength := pow(remapped_strength, response_curve)
	_set_value(direction * shaped_strength)

func _set_value(next_value: Vector2) -> void:
	var clamped_value := next_value.limit_length(1.0)
	if value.distance_squared_to(clamped_value) <= CHANGE_EPSILON_SQUARED:
		return
	value = clamped_value
	value_changed.emit(value)
	queue_redraw()

func _update_knob_position() -> void:
	_knob = _visual_value * minf(size.x, size.y) * KNOB_OFFSET_RATIO

func _release_touch(index: int) -> void:
	if index != _touch_index:
		return
	_touch_index = -1
	_active = false
	_set_value(Vector2.ZERO)
	queue_redraw()

func _release_mouse() -> void:
	_mouse_active = false
	_active = false
	_set_value(Vector2.ZERO)
	queue_redraw()

func _release_all_inputs() -> void:
	_touch_index = -1
	_mouse_active = false
	_external_touch_active = false
	_active = false
	_set_value(Vector2.ZERO)
	queue_redraw()

func _draw() -> void:
	var diameter := minf(size.x, size.y)
	var center := size * 0.5
	var base_radius := diameter * BASE_RADIUS_RATIO
	var knob_radius := base_radius * KNOB_RADIUS_RATIO
	var track_radius := diameter * TRAVEL_RADIUS_RATIO
	var base_alpha := 0.92 if _active else 0.78

	draw_circle(center + Vector2(0.0, 5.0), base_radius, Color(0.0, 0.0, 0.0, 0.30))
	draw_circle(center, base_radius, Color(0.035, 0.085, 0.12, base_alpha))
	draw_arc(center, base_radius, 0.0, TAU, 80, Color("#6a9c99"), 3.0, true)
	draw_arc(center, track_radius, 0.0, TAU, 72, Color(0.72, 0.91, 0.85, 0.24), 1.5, true)
	draw_arc(center, track_radius * deadzone, 0.0, TAU, 48, Color("#d9fff0"), 1.5, true)
	draw_line(center + Vector2(-track_radius * 0.72, 0.0), center + Vector2(track_radius * 0.72, 0.0), Color(0.78, 0.93, 0.88, 0.12), 1.0, true)
	draw_line(center + Vector2(0.0, -track_radius * 0.72), center + Vector2(0.0, track_radius * 0.72), Color(0.78, 0.93, 0.88, 0.12), 1.0, true)

	for angle_index in range(8):
		var angle := TAU * float(angle_index) / 8.0
		var inner := center + Vector2(cos(angle), sin(angle)) * (track_radius + 7.0)
		var outer := center + Vector2(cos(angle), sin(angle)) * (track_radius + 12.0)
		draw_line(inner, outer, Color(0.82, 0.96, 0.90, 0.26), 2.0, true)

	draw_circle(center, base_radius * 0.22, Color(0.05, 0.14, 0.16, 0.82))
	draw_circle(center + _knob, knob_radius + 3.0, Color(0.0, 0.0, 0.0, 0.20))
	draw_circle(center + _knob, knob_radius, Color("#82d8c8") if _active else Color("#70bfb3"))
	draw_arc(center + _knob, knob_radius, 0.0, TAU, 64, Color("#e6fff6"), 2.6, true)
	draw_circle(center + _knob + Vector2(-knob_radius * 0.22, -knob_radius * 0.25), knob_radius * 0.16, Color(1.0, 1.0, 1.0, 0.45))
