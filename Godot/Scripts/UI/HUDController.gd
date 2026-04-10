# Godot/Scripts/UI/HUDController.gd
extends CanvasLayer
class_name HUDController

signal hunger_changed(level: float)
signal cheese_changed(amount: int)
signal goats_changed(amount: int)
signal health_changed(current: int, maximum: int)
signal buff_updated(buff_type: String, time_left: float)

const SPEED_ICON_PATH: String = "res://Godot/Resources/UI/Icons/speed_icon.png"
const TIME_ICON_PATH: String = "res://Godot/Resources/UI/Icons/time_icon.png"
const STRENGTH_ICON_PATH: String = "res://Godot/Resources/UI/Icons/strength_icon.png"

# UI References
@onready var hunger_bar: TextureProgressBar = $HungerBar
@onready var hunger_label: Label = $HungerLabel
@onready var cheese_icon: TextureRect = $CheeseIcon
@onready var cheese_label: Label = $CheeseLabel
@onready var goats_icon: TextureRect = $GoatsIcon
@onready var goats_label: Label = $GoatsLabel
@onready var health_bar: TextureProgressBar = $HealthBar
@onready var health_label: Label = $HealthLabel
@onready var buff_container: VBoxContainer = $BuffContainer
@onready var bridge_progress_bar: TextureProgressBar = $BridgeProgressBar
@onready var bridge_label: Label = $BridgeLabel

# Buff UI template
@onready var buff_icon_template: TextureRect = $BuffIconTemplate
@onready var buff_label_template: Label = $BuffLabelTemplate

# Game references
@onready var buff_manager: Node = null
@onready var game_manager: Node = null
@onready var chunk_generator: Node = null

var hunger_level: float = 0.0

func _ready() -> void:
	# Hide templates
	buff_icon_template.visible = false
	buff_label_template.visible = false

	# Get game system references
	buff_manager = GameManager.get_node("BuffManager") if GameManager.has_node("BuffManager") else null
	game_manager = GameManager.get_node("GameManager") if GameManager.has_node("GameManager") else null
	chunk_generator = GameManager.get_node("ChunkGenerator") if GameManager.has_node("ChunkGenerator") else null

	# Connect to signals
	_connect_game_signals()
	_update_all_displays()

func _connect_game_signals() -> void:
	if game_manager:
		if game_manager.has_signal("goats_changed"):
			game_manager.goats_changed.connect(_on_goats_changed)
		if game_manager.has_signal("cheese_changed"):
			game_manager.cheese_changed.connect(_on_cheese_changed)
		if game_manager.has_signal("health_changed"):
			game_manager.health_changed.connect(_on_health_changed)
		if game_manager.has_signal("player_died"):
			game_manager.player_died.connect(_on_player_died)
		if game_manager.has_signal("level_completed"):
			game_manager.level_completed.connect(_on_level_completed)

	if buff_manager:
		buff_manager.buff_added.connect(_on_buff_added)
		buff_manager.buff_removed.connect(_on_buff_removed)
		buff_manager.buff_expired.connect(_on_buff_expired)
		buff_manager.stats_changed.connect(_on_buff_stats_changed)

func _process(delta: float) -> void:
	_update_bridge_progress()
	_update_buff_timers(delta)

func _update_all_displays() -> void:
	set_hunger(_get_hunger_level())
	_on_cheese_changed(_get_cheese_count())
	_on_goats_changed(_get_goats_count())

	if game_manager and game_manager.has_method("get_health") and game_manager.has_method("get_max_health"):
		_on_health_changed(int(game_manager.get_health()), int(game_manager.get_max_health()))
	elif game_manager and game_manager.has_property("current_health") and game_manager.has_property("max_health"):
		_on_health_changed(int(game_manager.current_health), int(game_manager.max_health))

	_update_bridge_progress()
	_update_buff_timers(0.0)

func _on_goats_changed(amount: int) -> void:
	goats_label.text = str(amount)
	_animate_icon(goats_icon)

func _on_cheese_changed(amount: int) -> void:
	cheese_label.text = str(amount)
	_animate_icon(cheese_icon)

func _on_health_changed(current_hp: int, max_hp: int) -> void:
	if max_hp <= 0:
		return
	var health_percent: float = float(current_hp) / float(max_hp)
	health_bar.value = health_percent * 100.0
	health_label.text = "%d/%d" % [current_hp, max_hp]

	# Change color based on health
	if health_percent > 0.6:
		health_bar.modulate = Color(0.2, 0.8, 0.2)
	elif health_percent > 0.3:
		health_bar.modulate = Color(0.8, 0.8, 0.2)
	else:
		health_bar.modulate = Color(0.8, 0.2, 0.2)

func _on_player_died() -> void:
	pass

func _on_level_completed() -> void:
	pass

func _on_buff_added(buff_type: String, duration: float) -> void:
	_create_buff_ui(buff_type, duration)
	_update_buff_timers(0.0)

func _on_buff_removed(buff_type: String) -> void:
	_remove_buff_ui(buff_type)

func _on_buff_expired(buff_type: String) -> void:
	_remove_buff_ui(buff_type)

func _on_buff_stats_changed() -> void:
	_update_buff_timers(0.0)

func _create_buff_ui(buff_type: String, duration: float) -> void:
	# Check if we already have UI for this buff type (refresh instead of duplicate)
	var existing_buff: Node = _find_buff_ui(buff_type)
	if existing_buff:
		var existing_timer: Node = existing_buff.get_node_or_null("LabelContainer/TimerLabel")
		if existing_timer is Label:
			(existing_timer as Label).text = "%.1fs" % duration
		return

	# Create new buff UI element
	var buff_hud: VBoxContainer = VBoxContainer.new()
	buff_hud.name = "Buff_%s" % buff_type

	var icon: TextureRect = buff_icon_template.duplicate()
	icon.visible = true

	# Set buff icon based on type
	match buff_type:
		"Speed":
			icon.texture = _load_texture_safe(SPEED_ICON_PATH)
		"TimeSlow":
			icon.texture = _load_texture_safe(TIME_ICON_PATH)
		"Strength":
			icon.texture = _load_texture_safe(STRENGTH_ICON_PATH)
		_:
			icon.texture = null
			icon.modulate = Color(0.8, 0.8, 0.8)

	if icon.texture == null:
		icon.modulate = Color(0.8, 0.8, 0.8)

	var label_container: HBoxContainer = HBoxContainer.new()
	label_container.name = "LabelContainer"
	var buff_label: Label = buff_label_template.duplicate()
	buff_label.visible = true
	buff_label.text = buff_type
	var timer_label: Label = Label.new()
	timer_label.name = "TimerLabel"
	timer_label.text = "%.1fs" % duration
	timer_label.add_theme_font_size_override("font_size", 10)

	label_container.add_child(buff_label)
	label_container.add_child(timer_label)

	buff_hud.add_child(icon)
	buff_hud.add_child(label_container)
	buff_container.add_child(buff_hud)

	# Add entrance animation
	var tween: Tween = create_tween()
	tween.tween_property(buff_hud, "modulate:a", 0.0, 0.0)
	tween.tween_property(buff_hud, "modulate:a", 1.0, 0.3)

func _find_buff_ui(buff_type: String) -> Node:
	for child in buff_container.get_children():
		if child.name == "Buff_%s" % buff_type:
			return child
	return null

func _remove_buff_ui(buff_type: String) -> void:
	var buff_ui: Node = _find_buff_ui(buff_type)
	if buff_ui:
		# Add exit animation
		var tween: Tween = create_tween()
		tween.tween_property(buff_ui, "modulate:a", 0.0, 0.2)
		tween.parallel().tween_property(buff_ui, "scale", Vector2(0.5, 0.5), 0.2)
		tween.tween_callback(buff_ui.queue_free)

func _update_buff_timers(_delta: float) -> void:
	if not buff_manager or not buff_manager.has_method("get_active_buffs"):
		return

	var active_buffs: Array = buff_manager.get_active_buffs()
	for buff in active_buffs:
		var buff_ui: Node = _find_buff_ui(_buff_type_to_string(int(buff.buff_type)))
		if buff_ui:
			var timer_node: Node = buff_ui.get_node_or_null("LabelContainer/TimerLabel")
			if timer_node is Label:
				var timer_label: Label = timer_node as Label
				var time_left: float = max(0.0, float(buff.duration) - float(buff.timer))
				timer_label.text = "%.1fs" % time_left
				if time_left < 2.0:
					timer_label.modulate = Color(1.0, 0.3, 0.3)
				else:
					timer_label.modulate = Color.WHITE

	hunger_changed.emit(_get_hunger_level())
	cheese_changed.emit(_get_cheese_count())
	goats_changed.emit(_get_goats_count())

func _update_bridge_progress() -> void:
	if chunk_generator:
		var progress: float = chunk_generator.get_bridge_progress() if chunk_generator.has_method("get_bridge_progress") else 0.0
		bridge_progress_bar.value = progress * 100.0
		bridge_label.text = "%d%%" % int(progress * 100.0)
	elif game_manager and game_manager.has_property("current_stage"):
		var progress_fallback: float = float(game_manager.current_stage) / 10.0
		bridge_progress_bar.value = clamp(progress_fallback, 0.0, 1.0) * 100.0
		bridge_label.text = "Stage %d/10" % [int(game_manager.current_stage)]

func _animate_icon(icon: TextureRect) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(icon, "scale", Vector2(1.3, 1.3), 0.1)
	tween.tween_property(icon, "scale", Vector2(1.0, 1.0), 0.2)

func _get_hunger_level() -> float:
	if game_manager and game_manager.has_property("hunger_level"):
		return float(game_manager.hunger_level)
	return hunger_level

func _get_cheese_count() -> int:
	if game_manager and game_manager.has_property("current_cheese"):
		return int(game_manager.current_cheese)
	return 0

func _get_goats_count() -> int:
	if game_manager and game_manager.has_property("goats"):
		return int(game_manager.goats)
	return 0

func _buff_type_to_string(buff_type: int) -> String:
	match buff_type:
		0:
			return "Speed"
		1:
			return "TimeSlow"
		2:
			return "Strength"
		_:
			return "Unknown"

func set_hunger(level: float) -> void:
	hunger_level = clamp(level, 0.0, 1.0)
	hunger_bar.value = hunger_level * 100.0
	hunger_label.text = "%d%% Hunger" % int(hunger_level * 100.0)

	if hunger_level > 0.7:
		hunger_bar.modulate = Color(0.8, 0.2, 0.2)
	elif hunger_level > 0.4:
		hunger_bar.modulate = Color(0.8, 0.8, 0.2)
	else:
		hunger_bar.modulate = Color(0.2, 0.8, 0.2)

func show_message(message: String, _duration: float = 2.0) -> void:
	print("HUD Message: %s" % message)

func _load_texture_safe(path: String) -> Texture2D:
	var local_path: String = path.replace("res://", "")
	if FileAccess.file_exists(local_path):
		var resource: Resource = load(path)
		if resource is Texture2D:
			return resource as Texture2D
	push_warning("HUDController: Missing texture at %s" % path)
	return null
