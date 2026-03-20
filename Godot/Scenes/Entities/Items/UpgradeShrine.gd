extends Area2D
class_name UpgradeShrine

@export var cost: int = 5
@export var upgrade_type: String = "max_hp"
@export var value: float = 5.0

@onready var label: Label = $Label

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_update_label()

func _update_label() -> void:
	label.text = "%d 🐐" % cost

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_interact(body)

func _interact(player: Node2D) -> void:
	if GameManager.goats < cost:
		return

	GameManager.goats -= cost

	match upgrade_type:
		"max_hp":
			GameManager.player_stats["max_hp"] = int(GameManager.player_stats["max_hp"]) + int(value)
			GameManager.current_hp = int(GameManager.player_stats["max_hp"])
			if player.has_signal("health_changed"):
				player.emit_signal("health_changed", GameManager.current_hp, int(GameManager.player_stats["max_hp"]))
		"strength":
			GameManager.player_stats["strength"] = float(GameManager.player_stats["strength"]) + value
		"max_size":
			GameManager.player_stats["max_size"] = float(GameManager.player_stats["max_size"]) + value

	cost = maxi(1, int(round(cost * 1.5)))
	_update_label()
	ParticleManager.spawn_explosion(global_position, Color.GOLD, 2.0)
