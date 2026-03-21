extends CanvasLayer

const ERAS: PackedStringArray = ["Medieval", "Future", "Cyberpunk", "Prehistoric"]

@onready var health_bar: ProgressBar = $Control/TopLeft/HBoxContainer/VBoxContainer/HPContainer/HealthBar
@onready var hp_label: Label = $Control/TopLeft/HBoxContainer/VBoxContainer/HPContainer/HPLabel
@onready var size_bar: ProgressBar = $Control/TopLeft/HBoxContainer/VBoxContainer/SizeContainer/SizeBar
@onready var icon_label: Label = $Control/TopLeft/HBoxContainer/IconBg/IconLabel
@onready var goat_label: Label = $Control/TopRight/VBoxContainer/GoatsPanel/HBoxContainer/GoatLabel
@onready var cheese_label: Label = $Control/TopRight/VBoxContainer/CheesePanel/HBoxContainer/CheeseLabel
@onready var era_label: Label = $Control/TopRight/VBoxContainer/EraPanel/VBoxContainer/EraLabel
@onready var stage_label: Label = $Control/TopRight/VBoxContainer/EraPanel/VBoxContainer/StageLabel
@onready var message_label: Label = $Control/CenterContainer/MessageLabel
@onready var pause_button: Button = $Control/PauseButton
@onready var grow_button: Button = $Control/AbilitiesContainer/GrowButton
@onready var shrink_button: Button = $Control/AbilitiesContainer/ShrinkButton

var player_node: Node2D = null
var button_refresh_accumulator: float = 0.0


func _ready() -> void:
	GameManager.goats_changed.connect(_on_goats_changed)
	GameManager.cheese_changed.connect(_on_cheese_changed)
	GameManager.health_changed.connect(_on_health_changed)
	GameManager.progression_changed.connect(_on_progression_changed)

	pause_button.pressed.connect(_on_pause_pressed)
	grow_button.button_down.connect(func() -> void: Input.action_press("grow"))
	grow_button.button_up.connect(func() -> void: Input.action_release("grow"))
	shrink_button.button_down.connect(func() -> void: Input.action_press("shrink"))
	shrink_button.button_up.connect(func() -> void: Input.action_release("shrink"))

	_refresh_player_reference()

	health_bar.max_value = float(GameManager.player_stats.max_hp)
	size_bar.max_value = float(GameManager.player_stats.max_size)
	_on_health_changed(GameManager.current_hp, int(GameManager.player_stats.max_hp))
	_on_goats_changed(GameManager.goats)
	_on_cheese_changed(GameManager.current_cheese)
	_on_progression_changed(
		GameManager.current_bridge, GameManager.current_stage, GameManager.current_era_index
	)
	_update_size_bar()
	_update_ability_buttons()


func _process(delta: float) -> void:
	button_refresh_accumulator += delta
	if button_refresh_accumulator < 0.1:
		return
	button_refresh_accumulator = 0.0
	_refresh_player_reference()
	_update_size_bar()
	_update_ability_buttons()


func _refresh_player_reference() -> void:
	if player_node != null and is_instance_valid(player_node):
		return
	player_node = get_tree().get_first_node_in_group("player") as Node2D


func _update_size_bar() -> void:
	if player_node != null and is_instance_valid(player_node):
		size_bar.value = player_node.scale.x


func _update_ability_buttons() -> void:
	if player_node == null or not is_instance_valid(player_node):
		grow_button.disabled = true
		shrink_button.disabled = true
		return

	grow_button.disabled = (
		GameManager.current_cheese < 1
		or player_node.scale.x >= float(GameManager.player_stats.max_size) - 0.01
	)
	shrink_button.disabled = player_node.scale.x <= float(GameManager.player_stats.min_size) + 0.01


func _on_goats_changed(amount: int) -> void:
	goat_label.text = str(amount)


func _on_cheese_changed(amount: int) -> void:
	cheese_label.text = str(amount)
	_update_ability_buttons()


func _on_health_changed(new_hp: int, max_hp: int) -> void:
	health_bar.max_value = max_hp
	var tween: Tween = create_tween()
	tween.tween_property(health_bar, "value", new_hp, 0.2)
	hp_label.text = "%d/%d" % [new_hp, max_hp]
	icon_label.text = "💀" if new_hp <= 0 else "👹"


func _on_progression_changed(new_bridge: int, new_stage: int, new_era_index: int) -> void:
	var stage_title: String = "HUB" if GameManager.is_in_hub() else "LVL %d" % new_stage
	stage_label.text = "CH %d • %s" % [new_bridge, stage_title]
	era_label.text = (
		ERAS[new_era_index] if new_era_index < ERAS.size() else "Era %d" % new_era_index
	)
	size_bar.max_value = float(GameManager.player_stats.max_size)
	_update_ability_buttons()


func show_message(text: String, duration: float = 2.0) -> void:
	message_label.text = text
	message_label.modulate.a = 1.0
	message_label.visible = true

	var tween: Tween = create_tween()
	tween.tween_interval(duration)
	tween.tween_property(message_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func() -> void: message_label.visible = false)


func _on_pause_pressed() -> void:
	var pause_menu: CanvasLayer = get_tree().current_scene.get_node_or_null("PauseMenu") as CanvasLayer
	if pause_menu != null and pause_menu.has_method("toggle_pause"):
		pause_menu.toggle_pause()
