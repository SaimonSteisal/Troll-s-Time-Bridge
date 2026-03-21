extends Area2D
class_name Item

signal collected

@export var value: int = 1
@export var type: String = "cheese"

func _ready() -> void:
	connect("body_entered", _on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_collect(body)

func _collect(_player: Node2D) -> void:
	collected.emit()
	queue_free()
