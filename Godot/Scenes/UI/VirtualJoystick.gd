extends Control

signal input_vector_changed(vector: Vector2)

@export_range(0.0, 1.0, 0.01) var deadzone: float = 0.2
@export_range(0.25, 2.0, 0.05) var clampzone: float = 1.0

var _touch_index: int = -1
var _start_pos: Vector2 = Vector2.ZERO
var _current_pos: Vector2 = Vector2.ZERO

@onready var _base: TextureRect = $Base
@onready var _tip: TextureRect = $Base/Tip
@onready var _attack_button: TouchScreenButton = $AttackButton

func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available()
	_reset()
	_attack_button.visible = visible

func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventScreenTouch:
		_handle_screen_touch(event)
	elif event is InputEventScreenDrag:
		_handle_screen_drag(event)

func _handle_screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed and _touch_index == -1 and _base.get_global_rect().has_point(event.position):
		_touch_index = event.index
		_start_pos = _base.get_global_rect().get_center()
		_current_pos = event.position
		_update_joystick()
	elif not event.pressed and event.index == _touch_index:
		_reset()

func _handle_screen_drag(event: InputEventScreenDrag) -> void:
	if event.index == _touch_index:
		_current_pos = event.position
		_update_joystick()

func _update_joystick() -> void:
	var diff: Vector2 = _current_pos - _start_pos
	var drag_length: float = diff.length()
	var radius: float = (_base.size.x * 0.5) * clampzone

	if radius <= 0.0:
		return

	if drag_length > radius:
		diff = diff.normalized() * radius
		_current_pos = _start_pos + diff

	_tip.global_position = _current_pos - (_tip.size * 0.5)

	var vector: Vector2 = diff / radius
	if vector.length() < deadzone:
		vector = Vector2.ZERO

	_emit_input(vector)

func _emit_input(vector: Vector2) -> void:
	input_vector_changed.emit(vector)
	Input.action_press("move_right", maxf(0.0, vector.x))
	Input.action_press("move_left", maxf(0.0, -vector.x))
	Input.action_press("move_down", maxf(0.0, vector.y))
	Input.action_press("move_up", maxf(0.0, -vector.y))

func _reset() -> void:
	_touch_index = -1
	_start_pos = _base.get_global_rect().get_center()
	_current_pos = _start_pos
	_tip.position = (_base.size - _tip.size) * 0.5
	_emit_input(Vector2.ZERO)
	Input.action_release("move_right")
	Input.action_release("move_left")
	Input.action_release("move_down")
	Input.action_release("move_up")
