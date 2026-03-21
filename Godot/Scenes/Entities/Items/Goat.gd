extends Item
class_name Goat

func _ready():
	super._ready()
	type = "goat"
	value = 1

func _collect(player: Node2D):
	GameManager.goats += value
	# Drop cheese
	var cheese_scene = preload("res://Godot/Scenes/Entities/Items/Cheese.tscn")
	if cheese_scene:
		var cheese = cheese_scene.instantiate()
		cheese.global_position = global_position
		get_parent().add_child(cheese)
		
	super._collect(player)
