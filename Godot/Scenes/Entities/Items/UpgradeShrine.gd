extends Area2D
class_name UpgradeShrine
const EntityMarker = preload("res://Godot/Scripts/EntityMarker.gd")

@export var cost: int = 5
@export var upgrade_type: String = "max_hp" # max_hp, strength, max_size
@export var value: float = 5.0 # +5 HP, +0.2 Strength, +0.5 Size

@onready var label: Label = $Label

func _ready() -> void:
	connect("body_entered", _on_body_entered)
	_update_label()
	EntityMarker.attach(self, "⛩️", Vector2(-24.0, -74.0))

func _update_label() -> void:
	label.text = "%d 🐐" % cost

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_interact(body)

func _interact(_player: Node2D) -> void:
	if GameManager.goats >= cost:
		GameManager.goats -= cost
		
		match upgrade_type:
			"max_hp":
				GameManager.player_stats.max_hp += int(value)
				GameManager.current_hp = GameManager.player_stats.max_hp
				GameManager.health_changed.emit(GameManager.current_hp, GameManager.player_stats.max_hp)
			"strength":
				GameManager.player_stats.strength += value
			"max_size":
				GameManager.player_stats.max_size += value
		
		cost = int(cost * 1.5)
		_update_label()
		
		# Effect
		ParticleManager.spawn_explosion(global_position, Color.GOLD, 2.0)
	else:
		# Show "Not enough goats" message
		pass
