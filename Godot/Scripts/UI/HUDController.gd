# Godot/Scripts/UI/HUDController.gd
extends CanvasLayer
class_name HUDController

signal hunger_changed(level: float)
signal cheese_changed(amount: int)
signal goats_changed(amount: int)
signal health_changed(current: int, maximum: int)
signal buff_updated(buff_type: String, time_left: float)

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
        game_manager.goats_changed.connect(_on_goats_changed)
        game_manager.cheese_changed.connect(_on_cheese_changed)
        game_manager.health_changed.connect(_on_health_changed)
        game_manager.player_died.connect(_on_player_died)
        game_manager.level_completed.connect(_on_level_completed)
    
    if buff_manager:
        buff_manager.buff_added.connect(_on_buff_added)
        buff_manager.buff_removed.connect(_on_buff_removed)
        buff_manager.buff_expired.connect(_on_buff_expired)
        buff_manager.stats_changed.connect(_on_buff_stats_changed)

func _process(_delta: float) -> void:
    _update_bridge_progress()
    _update_buff_timers(_delta)

func _on_goats_changed(amount: int) -> void:
    goats_label.text = str(amount)
    _animate_icon(goats_icon)

func _on_cheese_changed(amount: int) -> void:
    cheese_label.text = str(amount)
    _animate_icon(cheese_icon)

func _on_health_changed(current_hp: int, max_hp: int) -> void:
    var health_percent = float(current_hp) / float(max_hp)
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
    # Show game over overlay (would be implemented in a real game)
    pass

func _on_level_completed() -> void:
    # Show level complete animation
    pass

func _on_buff_added(buff_type: String, duration: float) -> void:
    _create_buff_ui(buff_type, duration)
    _update_buff_timers(0)  # Immediate update

func _on_buff_removed(buff_type: String) -> void:
    _remove_buff_ui(buff_type)

func _on_buff_expired(buff_type: String) -> void:
    _remove_buff_ui(buff_type)
    # Optional: Show expiration effect

func _on_buff_stats_changed() -> void:
    _update_buff_timers(0)  # Refresh all buff timers

func _create_buff_ui(buff_type: String, duration: float) -> void:
    # Check if we already have UI for this buff type (refresh instead of duplicate)
    var existing_buff = _find_buff_ui(buff_type)
    if existing_buff:
        # Update existing buff duration
        var timer_label = existing_buff.get_node("TimerLabel")
        if timer_label:
            timer_label.text = "%.1fs" % duration
        return
    
    # Create new buff UI element
    var buff_hud = VBoxContainer.new()
    buff_hud.name = "Buff_%s" % buff_type
    
    var icon = buff_icon_template.duplicate()
    icon.visible = true
    
    # Set buff icon based on type
    match buff_type:
        "Speed":
            icon.texture = preload("res://Godot/Resources/UI/Icons/speed_icon.png")
        "TimeSlow":
            icon.texture = preload("res://Godot/Resources/UI/Icons/time_icon.png")
        "Strength":
            icon.texture = preload("res://Godot/Resources/UI/Icons/strength_icon.png")
        _:
            # Fallback to colored shape
            icon.texture = null
            icon.modulate = Color(0.8, 0.8, 0.8)
    
    var label_container = HBoxContainer.new()
    var buff_label = buff_label_template.duplicate()
    buff_label.visible = true
    buff_label.text = buff_type
    var timer_label = Label.new()
    timer_label.name = "TimerLabel"
    timer_label.text = "%.1fs" % duration
    timer_label.add_font_override("font_size", 10)
    
    label_container.add_child(buff_label)
    label_container.add_child(timer_label)
    
    buff_hud.add_child(icon)
    buff_hud.add_child(label_container)
    buff_container.add_child(buff_hud)
    
    # Add entrance animation
    var tween = create_tween()
    tween.tween_property(buff_hud, "modulate:a", 0.0, 0.0)
    tween.tween_property(buff_hud, "modulate:a", 1.0, 0.3)

func _find_buff_ui(buff_type: String) -> Node:
    for child in buff_container.get_children():
        if child.name == "Buff_%s" % buff_type:
            return child
    return null

func _remove_buff_ui(buff_type: String) -> void:
    var buff_ui = _find_buff_ui(buff_type)
    if buff_ui:
        # Add exit animation
        var tween = create_tween()
        tween.tween_property(buff_ui, "modulate:a", 0.0, 0.2)
        tween.tween_property(buff_ui, "scale", Vector2(0.5, 0.5), 0.2)
        tween.tween_callback(buff_ui.queue_free)
    else:
        pass

func _update_buff_timers(delta: float) -> void:
    if not buff_manager:
        return
    
    var active_buffs = buff_manager.get_active_buffs()
    for buff in active_buffs:
        var buff_ui = _find_buff_ui(_buff_type_to_string(buff.buff_type))
        if buff_ui:
            var timer_label = buff_ui.get_node("TimerLabel")
            if timer_label:
                var time_left = max(0, buff.duration - buff.timer)
                timer_label.text = "%.1fs" % time_left
                # Change color when buff is about to expire
                if time_left < 2.0:
                    timer_label.modulate = Color(1.0, 0.3, 0.3)
                else:
                    timer_label.modulate = Color.WHITE
    # Also update HUD signals
    hunger_changed.emit(_get_hunger_level())
    cheese_changed.emit(_get_cheese_count())
    goats_changed.emit(_get_goats_count())

func _update_bridge_progress() -> void:
    if chunk_generator:
        var progress = chunk_generator.get_bridge_progress() if chunk_generator.has_method("get_bridge_progress") else 0.0
        bridge_progress_bar.value = progress * 100.0
        var percent = int(progress * 100)
        bridge_label.text = "%d%%" % percent
    elif game_manager:
        # Fallback to game manager progress
        var progress = float(game_manager.current_stage) / 10.0  # Assuming 10 stages per bridge
        bridge_progress_bar.value = clamp(progress, 0.0, 1.0) * 100.0
        bridge_label.text = "Stage %d/10" % [game_manager.current_stage]

func _animate_icon(icon: TextureRect) -> void:
    var tween = create_tween()
    tween.tween_property(icon, "scale", Vector2(1.3, 1.3), 0.1)
    tween.tween_property(icon, "scale", Vector2(1.0, 1.0), 0.2)

func _get_hunger_level() -> float:
    if game_manager:
        return game_manager.hunger_level if game_manager.has_property("hunger_level") else 0.0
    return 0.0

func _get_cheese_count() -> int:
    if game_manager:
        return game_manager.current_cheese if game_manager.has_property("current_cheese") else 0
    return 0

func _get_goats_count() -> int:
    if game_manager:
        return game_manager.goats if game_manager.has_property("goats") else 0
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

# Public methods for external updates
func set_hunger(level: float) -> void:
    hunger_level = clamp(level, 0.0, 1.0)
    hunger_bar.value = hunger_level * 100.0
    var percent = int(hunger_level * 100)
    hunger_label.text = "%d%% Hunger" % percent
    
    # Change color based on hunger level
    if hunger_level > 0.7:
        hunger_bar.modulate = Color(0.8, 0.2, 0.2)  # Red when hungry
    elif hunger_level > 0.4:
        hunger_bar.modulate = Color(0.8, 0.8, 0.2)  # Yellow
    else:
        hunger_bar.modulate = Color(0.2, 0.8, 0.2)  # Green

func show_message(message: String, duration: float = 2.0) -> void:
    # Would implement a message display system
    print("HUD Message: %s" % message)