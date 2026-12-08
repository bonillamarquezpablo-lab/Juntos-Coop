extends Control
class_name VirtualJoystick

signal value_changed(value: Vector2)

var value: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _mouse_active: bool = false
var _knob: Vector2 = Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(164.0, 164.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_update_from_position(event.position)
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			_set_value(Vector2.ZERO)
			accept_event()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_from_position(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_active = event.pressed
		if _mouse_active:
			_update_from_position(event.position)
		else:
			_set_value(Vector2.ZERO)
		accept_event()
	elif event is InputEventMouseMotion and _mouse_active:
		_update_from_position(event.position)
		accept_event()

func _update_from_position(local_position: Vector2) -> void:
	var radius := minf(size.x, size.y) * 0.36
	var center := size * 0.5
	var offset := (local_position - center) / maxf(radius, 1.0)
	_set_value(offset.limit_length(1.0))

func _set_value(next_value: Vector2) -> void:
	value = next_value
	_knob = value * minf(size.x, size.y) * 0.31
	value_changed.emit(value)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var base_radius := minf(size.x, size.y) * 0.39
	draw_circle(center, base_radius, Color(0.04, 0.10, 0.15, 0.58))
	draw_arc(center, base_radius, 0.0, TAU, 56, Color(0.55, 0.81, 0.78, 0.74), 3.0, true)
	draw_circle(center + _knob, base_radius * 0.37, Color("#8ed7ca"))
	draw_arc(center + _knob, base_radius * 0.37, 0.0, TAU, 40, Color("#e6fff6"), 2.0, true)
