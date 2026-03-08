extends CanvasLayer

@onready var health_bar: TextureProgressBar = $Control/MarginContainer/VBoxContainer/HealthBar
@onready var goat_label: Label = $Control/MarginContainer2/HBoxContainer/GoatLabel
@onready var message_label: Label = $Control/CenterContainer/MessageLabel
@onready var stage_label: Label = $Control/MarginContainer3/StageLabel

func _ready():
	# Connect signals
	GameManager.connect("goats_changed", _on_goats_changed)
	GameManager.connect("cheese_changed", _on_cheese_changed)
	
	# Find player to connect health signal
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.connect("health_changed", _on_health_changed)
		# Init values
		health_bar.max_value = GameManager.player_stats.max_hp
		health_bar.value = GameManager.current_hp
	
	_on_goats_changed(GameManager.goats)
	_update_stage_label()

func _on_goats_changed(amount: int):
	goat_label.text = str(amount)

func _on_cheese_changed(_amount: int):
	# Optional: Animate cheese icon or something
	pass

func _on_health_changed(new_hp: int, max_hp: int):
	health_bar.max_value = max_hp
	var tween = create_tween()
	tween.tween_property(health_bar, "value", new_hp, 0.2)

func show_message(text: String, duration: float = 2.0):
	message_label.text = text
	message_label.modulate.a = 1.0
	message_label.visible = true
	
	var tween = create_tween()
	tween.tween_interval(duration)
	tween.tween_property(message_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): message_label.visible = false)

func _update_stage_label():
	stage_label.text = "Bridge %d - Stage %d" % [GameManager.current_bridge, GameManager.current_stage]
