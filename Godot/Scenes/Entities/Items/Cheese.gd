extends Item
class_name Cheese

func _ready():
	super._ready()
	type = "cheese"
	value = 1

func _collect(player: Node2D):
	GameManager.current_cheese += value
	# Heal
	var max_hp: int = GameManager.player_stats.max_hp
	if GameManager.current_hp < max_hp:
		GameManager.current_hp = min(max_hp, GameManager.current_hp + 5)
		GameManager.health_changed.emit(GameManager.current_hp, max_hp)
	
	super._collect(player)
