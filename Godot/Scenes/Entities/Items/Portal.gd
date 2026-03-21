extends Area2D
class_name Portal
const EntityMarker = preload("res://Godot/Scripts/EntityMarker.gd")

signal entered

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	EntityMarker.attach(self, "🌀", Vector2(-24.0, -54.0))

func _on_body_entered(body: Node2D):
	if body.is_in_group("player"):
		GameManager.next_level()
		entered.emit()
		# Transition effect
