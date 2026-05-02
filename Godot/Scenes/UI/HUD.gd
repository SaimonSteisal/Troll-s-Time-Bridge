extends CanvasLayer

@onready var hp_fill: ColorRect = %HealthFill
@onready var hp_label: Label = %HealthLabel
@onready var goat_label: Label = %GoatLabel
@onready var floating_layer: Control = %FloatingLayer

var _max_health: int = 100

func _ready() -> void:
	if not EventBus.player_health_changed.is_connected(_on_player_health_changed):
		EventBus.player_health_changed.connect(_on_player_health_changed)
	if not EventBus.goat_collected.is_connected(_on_goat_collected):
		EventBus.goat_collected.connect(_on_goat_collected)
	_refresh_from_save()

func _exit_tree() -> void:
	if EventBus.player_health_changed.is_connected(_on_player_health_changed):
		EventBus.player_health_changed.disconnect(_on_player_health_changed)
	if EventBus.goat_collected.is_connected(_on_goat_collected):
		EventBus.goat_collected.disconnect(_on_goat_collected)

func _refresh_from_save() -> void:
	_max_health = int(SaveManager.get_upgrade(&"base_health"))
	if _max_health <= 0:
		_max_health = 100
	_on_player_health_changed(_max_health, _max_health)
	goat_label.text = str(int(SaveManager.get_save_data(&"total_goats")))

func _on_player_health_changed(current_health: int, max_health: int) -> void:
	_max_health = maxi(max_health, 1)
	var ratio: float = clampf(float(current_health) / float(_max_health), 0.0, 1.0)
	hp_fill.scale.x = ratio
	hp_label.text = "%d / %d" % [current_health, _max_health]
	_pulse(hp_fill)

func _on_goat_collected(total_goats: int) -> void:
	goat_label.text = str(total_goats)
	_spawn_floating_text("+1 Goat", Color(1.0, 1.0, 1.0, 1.0))
	_pulse(goat_label)

func _spawn_floating_text(text: String, tint: Color) -> void:
	var label: Label = Label.new()
	label.text = text
	label.modulate = tint
	label.position = Vector2(24.0, 72.0)
	floating_layer.add_child(label)
	var tween: Tween = create_tween()
	tween.tween_property(label, "position", label.position + Vector2(0.0, -18.0), 0.4)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.4)
	tween.finished.connect(func() -> void:
		if is_instance_valid(label):
			label.queue_free()
	)

func _pulse(target: CanvasItem) -> void:
	target.scale = Vector2.ONE
	var tween: Tween = create_tween()
	tween.tween_property(target, "scale", Vector2(1.05, 1.05), 0.09)
	tween.tween_property(target, "scale", Vector2.ONE, 0.12)
