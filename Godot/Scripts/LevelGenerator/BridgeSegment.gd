# Godot/Scripts/LevelGenerator/BridgeSegment.gd
extends Node2D

@export var segment_length: float = 100.0
@export var time_dilation_factor: float = 0.0  # Set by bridge generator

# For visualizing the time effect
@onready var time_effect_sprite: Sprite2D = $TimeEffect
@onready var segment_marker: Marker2D = $SegmentMarker

func _ready() -> void:
    _apply_visual_effect()

func set_time_dilation(factor: float) -> void:
    time_dilation_factor = factor
    _apply_visual_effect()

func _apply_visual_effect() -> void:
    if time_effect_sprite:
        # Visualize time dilation with a blue tint (stronger effect = more blue)
        var intensity = clamp(time_dilation_factor * 2.0, 0.0, 1.0)
        time_effect_sprite.modulate = Color(0.3, 0.5, 1.0, intensity * 0.3)
        time_effect_sprite.visible = intensity > 0.05

func get_time_dilation() -> float:
    return time_dilation_factor

# Optional: Apply time dilation to physics processes in this segment
func _physics_process(delta: float) -> void:
    # This would be used if we wanted to slow down physics in this segment
    # For now, we handle time effects through the buff system
    pass