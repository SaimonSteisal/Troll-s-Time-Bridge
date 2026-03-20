extends CanvasLayer

@onready var health_bar: TextureProgressBar = $Control/MarginContainer/VBoxContainer/HealthBar
@onready var goat_label: Label = $Control/MarginContainer2/HBoxContainer/GoatLabel
@onready var message_label: Label = $Control/CenterContainer/MessageLabel
@onready var stage_label: Label = $Control/MarginContainer3/StageLabel

func _ready() -> void:
	GameManager.goats_changed.connect(_on_goats_changed)
	GameManager.health_changed.connect(_on_health_changed)
	GameManager.stage_changed.connect(_on_stage_changed)

	_on_goats_changed(GameManager.goats)
	_on_health_changed(GameManager.current_hp, int(GameManager.player_stats.get("max_hp", 20)))
	_on_stage_changed(GameManager.current_bridge, GameManager.current_stage)

func _on_goats_changed(amount: int) -> void:
	goat_label.text = str(amount)

func _on_health_changed(new_hp: int, max_hp: int) -> void:
	health_bar.max_value = max_hp
	var tween := create_tween()
	tween.tween_property(health_bar, "value", new_hp, 0.2)

func _on_stage_changed(current_bridge: int, current_stage: int) -> void:
	stage_label.text = "Bridge %d - Stage %d" % [current_bridge, current_stage]

func show_message(text: String, duration: float = 2.0) -> void:
	message_label.text = text
	message_label.modulate.a = 1.0
	message_label.visible = true

	var tween := create_tween()
	tween.tween_interval(duration)
	tween.tween_property(message_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func() -> void: message_label.visible = false)
