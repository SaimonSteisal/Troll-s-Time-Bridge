extends StaticBody2D
class_name SecretWall
const EntityMarker = preload("res://Godot/Scripts/EntityMarker.gd")

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("walls")
	EntityMarker.attach(self, "🧱", Vector2(-24.0, -54.0))

func take_damage(_amount: int) -> void:
	# Breakable secret wall
	queue_free()
