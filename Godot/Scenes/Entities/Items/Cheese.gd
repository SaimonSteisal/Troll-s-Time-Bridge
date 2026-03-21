extends Item
class_name Cheese

func _ready():
	super._ready()
	type = "cheese"
	value = 1

func _collect(player: Node2D):
	GameManager.current_cheese += value
	# Heal
	if GameManager.current_hp < GameManager.player_stats.max_hp:
		GameManager.current_hp = min(GameManager.player_stats.max_hp, GameManager.current_hp + 5)
		GameManager.health_changed.emit(GameManager.current_hp, GameManager.player_stats.max_hp)
	
	super._collect(player)
