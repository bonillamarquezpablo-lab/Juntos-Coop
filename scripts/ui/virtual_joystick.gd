extends Control
signal value_changed(value: Vector2)

@export_range(0.0, 0.25, 0.01) var deadzone: float = 0.08
@export_range(0.50, 1.50, 0.05) var response_curve: float = 0.85

const CONTROL_SIZE := Vector2(204.0, 204.0)
const TRAVEL_RADIUS_RATIO: float = 0.34
const BASE_RADIUS_RATIO: float = 0.455
const KNOB_RADIUS_RATIO: float = 0.29
const KNOB_OFFSET_RATIO: float = 0.32
const CHANGE_EPSILON_SQUARED: float = 0.0004

var value: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _mouse_active: bool = false
var _knob: Vector2 = Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = CONTROL_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_knob_position()
		queue_redraw()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all_inputs()

# Screen touch positions are viewport coordinates, not this Control's local
# coordinates. Capture them here and explicitly transform them before mapping
# the stick. This also keeps tracking the owning finger after it leaves the pad.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not is_inside_tree():
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.index == _touch_index:
			if not touch.pressed or touch.canceled:
				_release_touch(touch.index)
			else:
				_update_from_viewport_position(touch.position)
			get_viewport().set_input_as_handled()
		elif touch.pressed and not touch.canceled and _touch_index == -1 and not _mouse_active:
			var local_position := make_canvas_position_local(touch.position)
			if Rect2(Vector2.ZERO, size).has_point(local_position):
				_touch_index = touch.index
				_update_from_local_position(local_position)
				get_viewport().set_input_as_handled()

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index and _touch_index != -1:
			_update_from_viewport_position(drag.position)
			get_viewport().set_input_as_handled()

	elif event is InputEventMouseButton and OS.get_name() != "Android" and OS.get_name() != "iOS":
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			if mouse_button.pressed and not _mouse_active and _touch_index == -1:
				var local_position := make_canvas_position_local(mouse_button.position)
				if Rect2(Vector2.ZERO, size).has_point(local_position):
					_mouse_active = true
					_update_from_local_position(local_position)
					get_viewport().set_input_as_handled()
			elif not mouse_button.pressed and _mouse_active:
				_release_mouse()
				get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion and _mouse_active and OS.get_name() != "Android" and OS.get_name() != "iOS":
		var mouse_motion := event as InputEventMouseMotion
		_update_from_viewport_position(mouse_motion.position)
		get_viewport().set_input_as_handled()

func _update_from_viewport_position(viewport_position: Vector2) -> void:
	_update_from_local_position(make_canvas_position_local(viewport_position))

func _update_from_local_position(local_position: Vector2) -> void:
	var radius := minf(size.x, size.y) * TRAVEL_RADIUS_RATIO
	var center := size * 0.5
	var normalized_offset := (local_position - center) / maxf(radius, 1.0)
	var raw_strength := minf(normalized_offset.length(), 1.0)

	if raw_strength <= deadzone:
		_set_value(Vector2.ZERO)
		return

	var direction := normalized_offset.normalized()
	var strength := inverse_lerp(deadzone, 1.0, raw_strength)
	strength = pow(clampf(strength, 0.0, 1.0), response_curve)
	_set_value(direction * strength)

func _set_value(next_value: Vector2) -> void:
	var clamped_value := next_value.limit_length(1.0)
	if value.distance_squared_to(clamped_value) <= CHANGE_EPSILON_SQUARED:
		return
	value = clamped_value
	_update_knob_position()
	value_changed.emit(value)
	queue_redraw()

func _update_knob_position() -> void:
	_knob = value * minf(size.x, size.y) * KNOB_OFFSET_RATIO

func _release_touch(index: int) -> void:
	if index != _touch_index:
		return
	_touch_index = -1
	_set_value(Vector2.ZERO)

func _release_mouse() -> void:
	_mouse_active = false
	_set_value(Vector2.ZERO)

func _release_all_inputs() -> void:
	_touch_index = -1
	_mouse_active = false
	_set_value(Vector2.ZERO)

func _draw() -> void:
	var diameter := minf(size.x, size.y)
	var center := size * 0.5
	var base_radius := diameter * BASE_RADIUS_RATIO
	var knob_radius := base_radius * KNOB_RADIUS_RATIO
	var track_radius := diameter * TRAVEL_RADIUS_RATIO

	draw_circle(center + Vector2(0.0, 4.0), base_radius, Color(0.0, 0.0, 0.0, 0.28))
	draw_circle(center, base_radius, Color(0.035, 0.085, 0.12, 0.84))
	draw_arc(center, base_radius, 0.0, TAU, 72, Color("#6a9c99"), 3.0, true)
	draw_arc(center, track_radius, 0.0, TAU, 64, Color(0.72, 0.91, 0.85, 0.18), 1.5, true)
	draw_arc(center, track_radius * deadzone, 0.0, TAU, 40, Color("#d9fff0"), 1.4, true)
	draw_line(center + Vector2(-track_radius * 0.55, 0.0), center + Vector2(track_radius * 0.55, 0.0), Color(0.78, 0.93, 0.88, 0.12), 1.0, true)
	draw_line(center + Vector2(0.0, -track_radius * 0.55), center + Vector2(0.0, track_radius * 0.55), Color(0.78, 0.93, 0.88, 0.12), 1.0, true)
	draw_circle(center, base_radius * 0.25, Color(0.05, 0.14, 0.16, 0.82))
	draw_circle(center + _knob, knob_radius, Color("#82d8c8"))
	draw_arc(center + _knob, knob_radius, 0.0, TAU, 56, Color("#e6fff6"), 2.6, true)
	draw_circle(center + _knob + Vector2(-knob_radius * 0.22, -knob_radius * 0.25), knob_radius * 0.16, Color(1.0, 1.0, 1.0, 0.42))
