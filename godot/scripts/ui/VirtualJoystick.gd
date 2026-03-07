extends Control
class_name VirtualJoystick

signal move_vector_changed(value: Vector2)

@export_range(0.0, 1.0, 0.01) var deadzone: float = 0.15

@onready var stick: Control = %Stick

var _active_touch_id: int = -1
var _radius: float = 1.0

func _ready() -> void:
	_radius = minf(size.x, size.y) * 0.5
	_reset_stick()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_radius = minf(size.x, size.y) * 0.5
		if _active_touch_id == -1:
			_reset_stick()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_screen_touch(event)
	elif event is InputEventScreenDrag:
		_handle_screen_drag(event)

func _handle_screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _active_touch_id != -1:
			return
		_active_touch_id = event.index
		_update_from_position(event.position)
	else:
		if event.index != _active_touch_id:
			return
		_active_touch_id = -1
		_reset_stick()
		move_vector_changed.emit(Vector2.ZERO)

func _handle_screen_drag(event: InputEventScreenDrag) -> void:
	if event.index != _active_touch_id:
		return
	_update_from_position(event.position)

func _update_from_position(global_pos: Vector2) -> void:
	var center: Vector2 = global_position + size * 0.5
	var delta: Vector2 = global_pos - center
	var length: float = delta.length()
	if length > _radius and length > 0.0:
		delta = delta / length * _radius

	stick.position = (size * 0.5) + delta - (stick.size * 0.5)

	var normalized: Vector2 = delta / maxf(_radius, 1.0)
	if normalized.length() < deadzone:
		normalized = Vector2.ZERO
	move_vector_changed.emit(normalized)

func _reset_stick() -> void:
	if stick == null:
		return
	stick.position = (size - stick.size) * 0.5
