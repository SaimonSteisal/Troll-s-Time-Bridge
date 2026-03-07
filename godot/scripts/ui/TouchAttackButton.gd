extends Control
class_name TouchAttackButton

signal attack_changed(pressed: bool)

var _active_touch_id: int = -1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _active_touch_id != -1:
				return
			_active_touch_id = event.index
			attack_changed.emit(true)
		else:
			if event.index != _active_touch_id:
				return
			_active_touch_id = -1
			attack_changed.emit(false)
