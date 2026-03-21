extends Area2D
class_name Merchant

@export var cost: int = 5

@onready var label: Label = $Label

var player_in_range: CharacterBody2D = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_update_label()
	_set_prompt_visible(false)
	EntityMarker.attach(self, "🧙", Vector2(-24.0, -74.0))


func _process(_delta: float) -> void:
	if player_in_range != null and Input.is_action_just_pressed("interact"):
		_interact(player_in_range)


func _update_label() -> void:
	label.text = "TRADE\n%d GOATS • [F]" % cost


func _set_prompt_visible(is_visible: bool) -> void:
	label.visible = is_visible


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_range = body as CharacterBody2D
		_set_prompt_visible(true)
		_show_hud_message("Press F to trade with the merchant.")


func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null
		_set_prompt_visible(false)


func _interact(player: CharacterBody2D) -> void:
	if GameManager.goats < cost:
		_show_hud_message("Not enough goats for this trade.")
		return

	GameManager.goats -= cost
	if randf() > 0.5:
		GameManager.current_hp = mini(
			GameManager.current_hp + 10, int(GameManager.player_stats.max_hp)
		)
		GameManager.health_changed.emit(
			GameManager.current_hp, int(GameManager.player_stats.max_hp)
		)
		_show_hud_message("Purchased: Healing Potion!")
	else:
		player.scale = (
			Vector2.ONE * minf(player.scale.x + 0.5, float(GameManager.player_stats.max_size))
		)
		_show_hud_message("Purchased: Growth Elixir!")
	ParticleManager.spawn_explosion(global_position, Color.PURPLE, 2.0)


func _show_hud_message(text: String) -> void:
	var hud: CanvasLayer = get_tree().current_scene.get_node_or_null("CanvasLayer/HUD") as CanvasLayer
	if hud != null and hud.has_method("show_message"):
		hud.show_message(text)
