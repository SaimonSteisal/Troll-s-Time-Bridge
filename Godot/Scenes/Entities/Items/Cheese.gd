extends "res://Godot/Scenes/Entities/Items/Item.gd"
class_name Cheese

func _ready() -> void:
	super._ready()
	type = "cheese"
	value = 1

func _collect(player: Node2D) -> void:
	var game_manager: Node = get_node_or_null("/root/GameManager")
	if game_manager:
		if game_manager.has_method("add_cheese"):
			game_manager.add_cheese(value)
		else:
			game_manager.current_cheese += value
		# Heal
		if game_manager.get("current_hp") != null and game_manager.get("player_stats") != null:
			var current_hp: int = game_manager.get("current_hp")
			var player_stats: Object = game_manager.get("player_stats")
			if current_hp < player_stats.max_hp:
				game_manager.current_hp = min(player_stats.max_hp, current_hp + 5)
				if game_manager.has_signal("health_changed"):
					game_manager.health_changed.emit(game_manager.current_hp, player_stats.max_hp)
	
	super._collect(player)
