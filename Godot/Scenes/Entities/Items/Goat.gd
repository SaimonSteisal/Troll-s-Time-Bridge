extends Item
class_name Goat

const CHEESE_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/Cheese.tscn")

func _ready() -> void:
	super._ready()
	type = "goat"
	value = 1

func _collect(player: Node2D) -> void:
	GameManager.goats += value
	var cheese := CHEESE_SCENE.instantiate() as Node2D
	if cheese != null:
		cheese.global_position = global_position
		get_parent().call_deferred("add_child", cheese)

	super._collect(player)
