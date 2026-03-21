extends Area2D
class_name Item
const EntityMarker = preload("res://Godot/Scripts/EntityMarker.gd")

signal collected

@export var value: int = 1
@export var type: String = "cheese"
@export var placeholder_emoji: String = "✨"
@export var emoji_marker_offset: Vector2 = Vector2(-20.0, -40.0)

func _ready() -> void:
	connect("body_entered", _on_body_entered)
	EntityMarker.attach(self, placeholder_emoji, emoji_marker_offset)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_collect(body)

func _collect(_player: Node2D) -> void:
	collected.emit()
	queue_free()
