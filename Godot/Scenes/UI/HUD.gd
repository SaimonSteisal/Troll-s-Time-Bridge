extends CanvasLayer

@onready var health_bar: TextureProgressBar = $Control/MarginContainer/VBoxContainer/HealthBar
@onready var goat_label: Label = $Control/MarginContainer2/HBoxContainer/GoatLabel
@onready var message_label: Label = $Control/CenterContainer/MessageLabel
@onready var stage_label: Label = $Control/MarginContainer3/StageLabel

func _ready() -> void:
	GameManager.goats_changed.connect(_on_goats_changed)
	GameManager.cheese_changed.connect(_on_cheese_changed)

	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_signal("health_changed"):
		player.health_changed.connect(_on_health_changed)
		health_bar.max_value = int(GameManager.player_stats["max_hp"])
		health_bar.value = GameManager.current_hp

	_on_goats_changed(GameManager.goats)
	_update_stage_label()

func _on_goats_changed(amount: int) -> void:
	goat_label.text = str(amount)

func _on_cheese_changed(_amount: int) -> void:
	pass

func _on_health_changed(new_hp: int, max_hp: int) -> void:
	health_bar.max_value = max_hp
	var tween := create_tween()
	tween.tween_property(health_bar, "value", new_hp, 0.2)

func show_message(text: String, duration: float = 2.0) -> void:
	message_label.text = text
	message_label.modulate.a = 1.0
	message_label.visible = true

	var tween := create_tween()
	tween.tween_interval(duration)
	tween.tween_property(message_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func() -> void: message_label.visible = false)

func _update_stage_label() -> void:
	stage_label.text = "Bridge %d - Stage %d" % [GameManager.current_bridge, GameManager.current_stage]
