extends Item
class_name Goat

func _ready() -> void:
	super._ready()
	type = "goat"
	value = 1

func _collect(player: Node2D) -> void:
	SaveManager.add_total_goats(value)
	GameManager.goats = int(SaveManager.get_save_data(&"total_goats"))
	# Emit signal via EventBus for decoupled communication
	EventBus.goat_collected.emit(GameManager.goats)
	
	# Drop cheese
	var cheese_scene = preload("res://Godot/Scenes/Entities/Items/Cheese.tscn")
	if cheese_scene:
		var cheese = cheese_scene.instantiate()
		cheese.global_position = global_position
		if is_instance_valid(get_parent()):
			get_parent().add_child(cheese)
	
	super._collect(player)
