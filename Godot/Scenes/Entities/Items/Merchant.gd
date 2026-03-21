extends Area2D
class_name Merchant
const EntityMarker = preload("res://Godot/Scripts/EntityMarker.gd")

@export var cost: int = 5

@onready var label: Label = $Label

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_update_label()
	EntityMarker.attach(self, "🧙", Vector2(-24.0, -74.0))

func _update_label() -> void:
	label.text = "%d 🐐" % cost

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_interact(body)

func _interact(player: Node2D) -> void:
	if GameManager.goats >= cost:
		GameManager.goats -= cost
		
		var hud = get_tree().root.get_node_or_null("Hub/CanvasLayer/HUD")
		
		# Random buff
		if randf() > 0.5:
			GameManager.current_hp = min(GameManager.current_hp + 10, GameManager.player_stats.max_hp)
			GameManager.health_changed.emit(GameManager.current_hp, GameManager.player_stats.max_hp)
			if hud and hud.has_method("show_message"):
				hud.show_message("Purchased: Healing Potion!")
		else:
			player.scale = Vector2.ONE * min(player.scale.x + 0.5, GameManager.player_stats.max_size)
			if hud and hud.has_method("show_message"):
				hud.show_message("Purchased: Growth Elixir!")
		
		ParticleManager.spawn_explosion(global_position, Color.PURPLE, 2.0)
	else:
		var hud = get_tree().root.get_node_or_null("Hub/CanvasLayer/HUD")
		if hud and hud.has_method("show_message"):
			hud.show_message("Not enough goats!")
