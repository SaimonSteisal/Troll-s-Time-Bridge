# Scripts/bridge_generator.gd
@tool
extends Node2D

@export var segment_length: float = 100.0
@export var segment_count: int = 5
@export var max_height_variance: float = 50.0
@export var base_time_dilation: float = 0.3  # Base time slow factor on bridge

# Reference to game systems
@onready var buff_manager: Node = null
@onready var day_night_cycle: Node = null
@onready var player: Node = null

# Bridge segment scene (should be set in inspector)
@export var bridge_segment_scene: PackedScene

func _ready() -> void:
    # Initialize references to game systems
    buff_manager = GameManager.get_node("BuffManager") if GameManager.has_node("BuffManager") else null
    day_night_cycle = GameManager.get_node("DayNightCycle") if GameManager.has_node("DayNightCycle") else null
    player = GameManager.get_node("Player") if GameManager.has_node("Player") else null
    
    generate_bridge()

func generate_bridge() -> void:
    # Clear existing bridge segments
    for child in get_children():
        if child.name.startswith("BridgeSegment_"):
            child.queue_free()
    
    # Generate new bridge segments
    var current_position = Vector2.ZERO
    var last_height_offset = 0.0
    
    for i in segment_count:
        var segment_instance = bridge_segment_scene.instantiate()
        segment_instance.name = "BridgeSegment_%d" % i
        
        # Calculate position with some variance for organic feel
        current_position.x += segment_length
        var height_offset = randf() * max_height_variance * 2 - max_height_variance
        # Smooth the height changes
        height_offset = lerp(last_height_offset, height_offset, 0.3)
        current_position.y = height_offset
        
        segment_instance.position = current_position
        add_child(segment_instance)
        
        last_height_offset = height_offset
        
        # Apply time dilation effect to this segment via buff system
        _apply_time_effect_to_segment(segment_instance, i)

func _apply_time_effect_to_segment(segment: Node, segment_index: int) -> void:
    # Apply time dilation effect through the buff system
    if buff_manager:
        # Calculate time dilation based on segment position (center of bridge = strongest effect)
        var segment_progress = float(segment_index) / float(segment_count - 1) if segment_count > 1 else 0.5
        var time_factor = base_time_dilation * sin(segment_progress * PI)  # Strongest in middle
        
        # Apply as a temporary buff that affects time perception
        # We'll use a special approach: directly modify how time flows for objects in this segment
        if segment.has_method("set_time_dilation_factor"):
            segment.set_time_dilation_factor(time_factor)
        elif segment.has_method("set_time_scale"):
            segment.set_time_scale(1.0 - time_factor)  # Reduce time scale (slow down time)

func _on_player_entered_bridge(segment_index: int) -> void:
    # Called when player enters a bridge segment
    # Apply time-based effects
    
    # Increase hunger based on time spent on bridge (more time dilation = slower hunger)
    if player and buff_manager:
        var time_dilation = buff_manager.get_time_dilation() if buff_manager.has_method("get_time_dilation") else 1.0
        var hunger_increase = 0.1 * time_dilation  # Slower time = slower hunger increase
        if player.has_method("increase_hunger"):
            player.increase_hunger(hunger_increase)
    
    # Apply temporary time buff when on bridge
    if buff_manager:
        var segment_progress = float(segment_index) / float(segment_count - 1) if segment_count > 1 else 0.5
        var time_factor = base_time_dilation * sin(segment_progress * PI)
        
        # Apply a time-slow buff while on this segment
        if time_factor > 0.05:  # Only apply meaningful time effects
            # Store original time dilation to restore later
            var original_dilation = buff_manager.get_time_dilation() if buff_manager.has_method("get_time_dilation") else 1.0
            var new_dilation = max(original_dilation, time_factor)  # Take the stronger effect
            # Actually, we'll apply it as a buff that stacks
            buff_manager.add_time_slow_buff(0.5, 1.0 + time_factor)  # Short duration, strength based on position

func get_bridge_progress() -> float:
    # Returns progress across the bridge (0.0 to 1.0)
    if player == null:
        return 0.0
    
    var player_x = player.position.x
    var total_length = segment_count * segment_length
    return clamp(player_x / total_length, 0.0, 1.0)

# For bridge segments that need to report when player enters/exits
func _on_area_entered(area: Node) -> void:
    if area.is_in_group("player"):
        # Find which segment this area belongs to
        var segment_index = 0
        for child in get_children():
            if child == area:
                break
            segment_index += 1
        _on_player_entered_bridge(segment_index)

func _on_area_exited(area: Node) -> void:
    if area.is_in_group("player"):
        # Player left the bridge area - could remove time effects here
        pass