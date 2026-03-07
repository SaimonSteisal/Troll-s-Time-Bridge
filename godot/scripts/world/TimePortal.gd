extends Area2D
class_name TimePortal

signal portal_entered(next_era_id: StringName)

@export var next_era_id: StringName = &"industrial"
@export var required_bridge: int = 3

func _on_body_entered(body: Node2D) -> void:
	if not body is TrollPlayer:
		return
	if GameManager.current_bridge < required_bridge:
		return
	portal_entered.emit(next_era_id)
