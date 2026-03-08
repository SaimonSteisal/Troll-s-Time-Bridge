extends Control

# Настройки
@export var deadzone: float = 0.2
@export var clampzone: float = 1.0

# Внутренние переменные
var _touch_index: int = -1
var _start_pos: Vector2
var _current_pos: Vector2
@onready var _base: TextureRect = $Base
@onready var _tip: TextureRect = $Tip

func _input(event):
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

func _update_joystick():
	var diff = _current_pos - _start_pos
	var len = diff.length()
	var radius = _base.size.x / 2 * clampzone
	
	if len > radius:
		diff = diff.normalized() * radius
		_current_pos = _start_pos + diff
	
	_tip.global_position = _current_pos - _tip.size / 2
	
	# Отправляем вектор ввода в Input Map
	var vector = diff / radius
	if vector.length() < deadzone:
		vector = Vector2.ZERO
		
	# Эмуляция действий для CharacterBody2D
	Input.action_press("move_right", max(0, vector.x))
	Input.action_press("move_left", max(0, -vector.x))
	Input.action_press("move_down", max(0, vector.y))
	Input.action_press("move_up", max(0, -vector.y))

func _reset():
	_touch_index = -1
	_tip.position = _base.size / 2 - _tip.size / 2
	
	# Сброс ввода
	Input.action_release("move_right")
	Input.action_release("move_left")
	Input.action_release("move_down")
	Input.action_release("move_up")
