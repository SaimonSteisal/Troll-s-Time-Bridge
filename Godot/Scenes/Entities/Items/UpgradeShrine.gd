extends Area2D
class_name UpgradeShrine

@export var cost: int = 5
@export var upgrade_type: String = "max_hp"
@export var value: float = 5.0

@onready var label: Label = $Label

var player_in_range: CharacterBody2D = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_update_label()
	_set_prompt_visible(false)
	EntityMarker.attach(self, "⛩️", Vector2(-24.0, -74.0))


func _process(_delta: float) -> void:
	if player_in_range != null and Input.is_action_just_pressed("interact"):
		_interact(player_in_range)


func _update_label() -> void:
	var title: String = upgrade_type.replace("_", " ").capitalize()
	label.text = "%s\n%d GOATS • [F]" % [title, cost]


func _set_prompt_visible(is_visible: bool) -> void:
	label.visible = is_visible


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_range = body as CharacterBody2D
		_set_prompt_visible(true)
		_show_hud_message("Press F to purchase %s." % upgrade_type.replace("_", " "))


func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null
		_set_prompt_visible(false)


func _interact(_player: CharacterBody2D) -> void:
	if GameManager.goats < cost:
		_show_hud_message("Not enough goats for this upgrade.")
		return

	GameManager.goats -= cost
	match upgrade_type:
		"max_hp":
			GameManager.player_stats.max_hp += int(value)
			GameManager.current_hp = int(GameManager.player_stats.max_hp)
			GameManager.health_changed.emit(
				GameManager.current_hp, int(GameManager.player_stats.max_hp)
			)
		"strength":
			GameManager.player_stats.strength += value
		"max_size":
			GameManager.player_stats.max_size += value
	cost = maxi(int(round(cost * 1.5)), cost + 1)
	_update_label()
	GameManager.save_game()
	ParticleManager.spawn_explosion(global_position, Color.GOLD, 2.0)
	_show_hud_message("Upgrade purchased: %s." % upgrade_type.replace("_", " ").capitalize())


func _show_hud_message(text: String) -> void:
	var hud: CanvasLayer = get_tree().current_scene.get_node_or_null("CanvasLayer/HUD") as CanvasLayer
	if hud != null and hud.has_method("show_message"):
		hud.show_message(text)
