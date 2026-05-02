extends Area2D
class_name Merchant

@export var cost: int = 5

@onready var label: Label = $Label

func _ready():
	body_entered.connect(_on_body_entered)
	_update_label()

func _update_label():
	label.text = "%d 🐐" % cost

func _on_body_entered(body: Node2D):
	if body.is_in_group("player"):
		_interact(body)

func _interact(player: Node2D):
	var current_goats: int = int(SaveManager.get_save_data(&"total_goats"))
	if current_goats >= cost:
		SaveManager.set_save_data(&"total_goats", current_goats - cost)
		GameManager.goats = int(SaveManager.get_save_data(&"total_goats"))
		
		var hud = get_tree().root.get_node_or_null("Hub/CanvasLayer/HUD")
		
		# Random buff
		if randf() > 0.5:
			var max_hp: int = GameManager.player_stats.max_hp
			GameManager.current_hp = min(GameManager.current_hp + 10, max_hp)
			GameManager.health_changed.emit(GameManager.current_hp, max_hp)
			if hud and hud.has_method("show_message"):
				hud.show_message("Purchased: Healing Potion!")
		else:
			var max_size: float = GameManager.player_stats.max_size
			player.scale = Vector2.ONE * min(player.scale.x + 0.5, max_size)
			if hud and hud.has_method("show_message"):
				hud.show_message("Purchased: Growth Elixir!")
		
		ParticleManager.spawn_explosion(global_position, Color.PURPLE, 2.0)
	else:
		var hud = get_tree().root.get_node_or_null("Hub/CanvasLayer/HUD")
		if hud and hud.has_method("show_message"):
			hud.show_message("Not enough goats!")
