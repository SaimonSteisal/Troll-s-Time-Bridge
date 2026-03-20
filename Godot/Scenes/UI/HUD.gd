extends CanvasLayer

@onready var health_bar: TextureProgressBar = $Control/MarginContainer/VBoxContainer/HealthBar
@onready var health_label: Label = $Control/MarginContainer/VBoxContainer/HealthValueLabel
@onready var goat_label: Label = $Control/MarginContainer2/VBoxContainer/HBoxContainer/GoatLabel
@onready var total_goats_label: Label = $Control/MarginContainer2/VBoxContainer/TotalGoatsLabel
@onready var message_label: Label = $Control/CenterContainer/MessageLabel
@onready var stage_label: Label = $Control/MarginContainer3/StageLabel

func _ready() -> void:
	GameManager.goats_changed.connect(_on_goats_changed)
	GameManager.health_changed.connect(_on_health_changed)
	GameManager.stage_changed.connect(_on_stage_changed)
	_on_goats_changed(GameManager.goats)
	_on_health_changed(GameManager.current_hp, GameManager.get_max_hp())
	_on_stage_changed(GameManager.current_bridge, GameManager.current_stage)

func _on_goats_changed(amount: int) -> void:
	goat_label.text = str(amount)
	total_goats_label.text = "Total: %d" % GameManager.total_goats_collected

func _on_health_changed(new_hp: int, max_hp: int) -> void:
	health_bar.max_value = max_hp
	var tween: Tween = create_tween()
	tween.tween_property(health_bar, "value", new_hp, 0.18)
	var health_ratio: float = 0.0 if max_hp <= 0 else float(new_hp) / float(max_hp)
	health_bar.tint_progress = _get_health_color(health_ratio)
	health_label.text = "HP %d / %d  (%d%%)" % [new_hp, max_hp, int(round(health_ratio * 100.0))]
	health_label.modulate = Color.WHITE if health_ratio > 0.35 else Color(1.0, 0.85, 0.65)

func _get_health_color(health_ratio: float) -> Color:
	if health_ratio > 0.65:
		return Color(0.29, 0.83, 0.43)
	if health_ratio > 0.35:
		return Color(0.96, 0.76, 0.27)
	return Color(0.93, 0.27, 0.27)

func _on_stage_changed(current_bridge: int, current_stage: int) -> void:
	stage_label.text = "Bridge %d - Stage %d" % [current_bridge, current_stage]

func show_message(text: String, duration: float = 2.0) -> void:
	message_label.text = text
	message_label.modulate.a = 1.0
	message_label.visible = true
	var tween: Tween = create_tween()
	tween.tween_interval(duration)
	tween.tween_property(message_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func() -> void: message_label.visible = false)
