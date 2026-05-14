extends Node2D

@export var particles: GPUParticles2D
@export var flash_rect: ColorRect
@export var flash_color: Color = Color(0.7, 0.95, 1.0, 0.85)
@export var flash_time: float = 0.18

func _ready() -> void:
	if not EventBus.era_changed.is_connected(_on_era_changed):
		EventBus.era_changed.connect(_on_era_changed)

func _exit_tree() -> void:
	if EventBus.era_changed.is_connected(_on_era_changed):
		EventBus.era_changed.disconnect(_on_era_changed)

func _on_era_changed(_new_era: String) -> void:
	if particles != null:
		particles.restart()
		particles.emitting = true

	if flash_rect == null:
		return

	flash_rect.color = flash_color
	flash_rect.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(flash_rect, "modulate:a", 1.0, flash_time * 0.5)
	tween.tween_property(flash_rect, "modulate:a", 0.0, flash_time * 0.5)
