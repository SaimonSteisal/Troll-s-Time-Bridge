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
		# Show heal effect
	
	# Grow (handled by Player listening to cheese_changed signal)
	
	super._collect(player)
