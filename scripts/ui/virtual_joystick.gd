extends Control
signal value_changed(value: Vector2)

const DEAD_ZONE: float = 0.10
const RESPONSE_POWER: float = 1.18
const KNOB_TRAVEL: float = 0.31

var value: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _mouse_active: bool = false
var _knob: Vector2 = Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(176.0, 176.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touch_index == -1 and get_global_rect().has_point(event.position):
				_touch_index = event.index
				_update_from_screen_position(event.position)
				get_viewport().set_input_as_handled()
		elif event.index == _touch_index:
			_touch_index = -1
			_set_value(Vector2.ZERO)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_from_screen_position(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if get_global_rect().has_point(event.position):
				_mouse_active = true
				_update_from_screen_position(event.position)
				get_viewport().set_input_as_handled()
		elif _mouse_active:
			_mouse_active = false
			_set_value(Vector2.ZERO)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _mouse_active:
		_update_from_screen_position(event.position)
		get_viewport().set_input_as_handled()

func _update_from_screen_position(screen_position: Vector2) -> void:
	# InputEvent positions are viewport coordinates; convert them to this
	# Control's local coordinates so anchors, scaling and screen stretch work.
	var local_position := get_global_transform_with_canvas().affine_inverse() * screen_position
	var radius := maxf(minf(size.x, size.y) * 0.36, 1.0)
	var center := size * 0.5
	var raw := ((local_position - center) / radius).limit_length(1.0)
	var magnitude := raw.length()
	if magnitude <= DEAD_ZONE:
		_set_value(Vector2.ZERO)
		return
	var scaled_magnitude := pow((magnitude - DEAD_ZONE) / (1.0 - DEAD_ZONE), RESPONSE_POWER)
	_set_value(raw.normalized() * clampf(scaled_magnitude, 0.0, 1.0))

func _set_value(next_value: Vector2) -> void:
	value = next_value.limit_length(1.0)
	_knob = value * minf(size.x, size.y) * KNOB_TRAVEL
	value_changed.emit(value)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var base_radius := minf(size.x, size.y) * 0.39
	draw_circle(center, base_radius, Color(0.035, 0.085, 0.13, 0.72))
	draw_arc(center, base_radius, 0.0, TAU, 64, Color(0.55, 0.81, 0.78, 0.88), 3.0, true)
	draw_circle(center, base_radius * 0.16, Color(0.55, 0.81, 0.78, 0.22))
	draw_circle(center + _knob, base_radius * 0.38, Color("#8ed7ca"))
	draw_arc(center + _knob, base_radius * 0.38, 0.0, TAU, 48, Color("#e6fff6"), 2.5, true)
