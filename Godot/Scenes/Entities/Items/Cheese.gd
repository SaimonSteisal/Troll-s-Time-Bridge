extends Item
class_name Cheese

func _ready() -> void:
	super._ready()
	type = "cheese"
	value = 1

func _collect(player: Node2D) -> void:
	GameManager.current_cheese += value
	var max_hp: int = int(GameManager.player_stats["max_hp"])
	if GameManager.current_hp < max_hp:
		GameManager.current_hp = min(max_hp, GameManager.current_hp + 5)

	super._collect(player)
