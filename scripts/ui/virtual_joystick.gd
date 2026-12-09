extends Control
signal value_changed(value: Vector2)

@export_range(0.0, 0.30, 0.01) var deadzone: float = 0.12
@export_range(0.50, 2.00, 0.05) var response_curve: float = 1.0

const TRAVEL_RADIUS_RATIO: float = 0.36
const BASE_RADIUS_RATIO: float = 0.39
const KNOB_RADIUS_RATIO: float = 0.37
const KNOB_OFFSET_RATIO: float = 0.31
const CHANGE_EPSILON_SQUARED: float = 0.0004

var value: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _mouse_active: bool = false
var _knob: Vector2 = Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(164.0, 164.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_knob_position()
		queue_redraw()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all_inputs()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.index == _touch_index:
			if not touch.pressed or touch.canceled:
				_release_touch(touch.index)
			else:
				_update_from_position(touch.position)
			accept_event()
		elif touch.pressed and not touch.canceled and _touch_index == -1 and not _mouse_active:
			_touch_index = touch.index
			_update_from_position(touch.position)
			accept_event()

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index and _touch_index != -1:
			_update_from_position(drag.position)
			accept_event()

	elif event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			if mouse_button.pressed and not _mouse_active and _touch_index == -1:
				_mouse_active = true
				_update_from_position(mouse_button.position)
				accept_event()
			elif not mouse_button.pressed and _mouse_active:
				_release_mouse()
				accept_event()

	elif event is InputEventMouseMotion and _mouse_active:
		var mouse_motion := event as InputEventMouseMotion
		_update_from_position(mouse_motion.position)
		accept_event()

func _update_from_position(local_position: Vector2) -> void:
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
	var travel_radius := diameter * TRAVEL_RADIUS_RATIO
	var knob_radius := base_radius * KNOB_RADIUS_RATIO

	draw_circle(center, base_radius, Color(0.04, 0.10, 0.15, 0.62))
	draw_arc(center, base_radius, 0.0, TAU, 56, Color(0.55, 0.81, 0.78, 0.78), 3.0, true)
	draw_arc(center, travel_radius * deadzone, 0.0, TAU, 32, Color(0.80, 0.96, 0.90, 0.28), 1.2, true)
	draw_circle(center + _knob, knob_radius, Color("#8ed7ca"))
	draw_arc(center + _knob, knob_radius, 0.0, TAU, 40, Color("#e6fff6"), 2.0, true)
