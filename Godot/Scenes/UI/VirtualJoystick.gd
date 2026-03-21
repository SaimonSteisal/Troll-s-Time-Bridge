extends Control

@export var deadzone: float = 0.2
@export var clampzone: float = 1.0
@export var action_prefix: String = "move_"

var _touch_index: int = -1
var _start_pos: Vector2 = Vector2.ZERO
var _current_pos: Vector2 = Vector2.ZERO
@onready var _base: Panel = $Base
@onready var _tip: Panel = $Base/Tip

func _ready() -> void:
	_reset()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			if _base.get_global_rect().has_point(event.position):
				_touch_index = event.index
				_start_pos = event.position
				_current_pos = event.position
				_update_joystick()
		elif not event.pressed and event.index == _touch_index:
			_reset()
	
	elif event is InputEventScreenDrag:
		if event.index == _touch_index:
			_current_pos = event.position
			_update_joystick()

func _update_joystick() -> void:
	var diff = _current_pos - _start_pos
	var drag_distance: float = diff.length()
	var radius: float = (_base.size.x * 0.5) * clampzone
	if radius <= 0.0:
		return
	
	if drag_distance > radius:
		diff = diff.normalized() * radius
		_current_pos = _start_pos + diff
	
	_tip.global_position = _current_pos - (_tip.size * 0.5)
	
	var vector: Vector2 = diff / radius
	if vector.length() < deadzone:
		vector = Vector2.ZERO
		
	Input.action_press(action_prefix + "right", max(0, vector.x))
	Input.action_press(action_prefix + "left", max(0, -vector.x))
	Input.action_press(action_prefix + "down", max(0, vector.y))
	Input.action_press(action_prefix + "up", max(0, -vector.y))

func _reset() -> void:
	_touch_index = -1
	_start_pos = _base.global_position + (_base.size * 0.5)
	_current_pos = _start_pos
	_tip.position = (_base.size * 0.5) - (_tip.size * 0.5)
	
	Input.action_release(action_prefix + "right")
	Input.action_release(action_prefix + "left")
	Input.action_release(action_prefix + "down")
	Input.action_release(action_prefix + "up")
