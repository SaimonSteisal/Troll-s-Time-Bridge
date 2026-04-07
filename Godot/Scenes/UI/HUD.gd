extends CanvasLayer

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

func _ready() -> void:
	# Connect to EventBus signals for decoupled communication
	EventBus.player_health_changed.connect(_on_player_health_changed)
	EventBus.goat_collected.connect(_on_goat_collected)
	EventBus.era_changed.connect(_on_era_changed)
	
	pause_button.pressed.connect(_on_pause_pressed)
	
	grow_button.button_down.connect(func(): Input.action_press("grow"))
	grow_button.button_up.connect(func(): Input.action_release("grow"))
	shrink_button.button_down.connect(func(): Input.action_press("shrink"))
	shrink_button.button_up.connect(func(): Input.action_release("shrink"))
	
	# Find player to get initial values
	player_node = get_tree().get_first_node_in_group("player")
	if player_node and is_instance_valid(player_node):
		# Init values from GameManager
		health_bar.max_value = GameManager.player_stats.max_hp
		health_bar.value = GameManager.current_hp
		hp_label.text = "%d/%d" % [GameManager.current_hp, GameManager.player_stats.max_hp]
		
		size_bar.max_value = GameManager.player_stats.max_size
		size_bar.value = player_node.scale.x
	
	_on_goat_collected(GameManager.goats)
	_on_cheese_changed(GameManager.current_cheese)
	_update_stage_label()
	
	# Update Era label
	var eras = ["Medieval", "Future", "Cyberpunk", "Prehistoric"]
	if GameManager.current_era_index < eras.size():
		era_label.text = eras[GameManager.current_era_index]
	else:
		era_label.text = "Era " + str(GameManager.current_era_index)

func _exit_tree() -> void:
	# Disconnect signals to prevent memory leaks
	if EventBus.player_health_changed.is_connected(_on_player_health_changed):
		EventBus.player_health_changed.disconnect(_on_player_health_changed)
	if EventBus.goat_collected.is_connected(_on_goat_collected):
		EventBus.goat_collected.disconnect(_on_goat_collected)
	if EventBus.era_changed.is_connected(_on_era_changed):
		EventBus.era_changed.disconnect(_on_era_changed)

func _process(_delta: float) -> void:
	if player_node and is_instance_valid(player_node):
		size_bar.value = player_node.scale.x
		
		# Update button states
		if grow_button:
			grow_button.disabled = GameManager.current_cheese < 1 or player_node.scale.x >= GameManager.player_stats.max_size - 0.01
		if shrink_button:
			shrink_button.disabled = player_node.scale.x <= GameManager.player_stats.min_size + 0.01

# ==================== EVENT BUS SIGNAL HANDLERS ====================
func _on_player_health_changed(new_hp: int, max_hp: int) -> void:
	health_bar.max_value = max_hp
	var tween = create_tween()
	tween.tween_property(health_bar, "value", new_hp, 0.2)
	hp_label.text = "%d/%d" % [new_hp, max_hp]
	
	if new_hp <= 0:
		icon_label.text = "💀"
	else:
		icon_label.text = "👹"

func _on_goat_collected(amount: int) -> void:
	goat_label.text = str(amount)

func _on_era_changed(new_era_name: String) -> void:
	era_label.text = new_era_name

# ==================== LEGACY HANDLERS (for backward compatibility) ====================
func _on_goats_changed(amount: int) -> void:
	_on_goat_collected(amount)

func _on_cheese_changed(amount: int) -> void:
	cheese_label.text = str(amount)

func show_message(text: String, duration: float = 2.0):
	message_label.text = text
	message_label.modulate.a = 1.0
	message_label.visible = true
	
	var tween = create_tween()
	tween.tween_interval(duration)
	tween.tween_property(message_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): message_label.visible = false)

func _update_stage_label():
	stage_label.text = "CH %d • LVL %d" % [GameManager.current_bridge, GameManager.current_stage]

func _on_pause_pressed():
	var pause_menu = get_tree().root.get_node_or_null("Hub/PauseMenu")
	if pause_menu and pause_menu.has_method("toggle_pause"):
		pause_menu.toggle_pause()