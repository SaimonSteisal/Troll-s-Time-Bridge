extends CanvasLayer

@onready var hp_value_label: Label = %HPValueLabel
@onready var goats_value_label: Label = %GoatsValueLabel
@onready var hp_panel: Panel = %HPPanel
@onready var goats_panel: Panel = %GoatsPanel

func _ready() -> void:
	if EventBus.player_health_changed.is_connected(_on_player_health_changed) == false:
		EventBus.player_health_changed.connect(_on_player_health_changed)
	if EventBus.goat_collected.is_connected(_on_goat_collected) == false:
		EventBus.goat_collected.connect(_on_goat_collected)

	_refresh_from_save()

func _exit_tree() -> void:
	if EventBus.player_health_changed.is_connected(_on_player_health_changed):
		EventBus.player_health_changed.disconnect(_on_player_health_changed)
	if EventBus.goat_collected.is_connected(_on_goat_collected):
		EventBus.goat_collected.disconnect(_on_goat_collected)

func _refresh_from_save() -> void:
	hp_value_label.text = "20 / 20"
	goats_value_label.text = str(SaveManager.goats_collected)

func _on_player_health_changed(new_health: int, max_health: int) -> void:
	hp_value_label.text = "%d / %d" % [new_health, max_health]
	_pulse_panel(hp_panel)

func _on_goat_collected(amount: int) -> void:
	goats_value_label.text = str(amount)
	_pulse_panel(goats_panel)

func _pulse_panel(panel: Panel) -> void:
	panel.scale = Vector2.ONE
	var pulse_tween: Tween = create_tween()
	pulse_tween.tween_property(panel, "scale", Vector2(1.05, 1.05), 0.08)
	pulse_tween.tween_property(panel, "scale", Vector2.ONE, 0.12)
