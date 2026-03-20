extends StaticBody2D
class_name BreakableObstacle

signal destroyed

@export var max_hp: int = 3
@export var shake_distance: float = 8.0

var current_hp: int = 0

@onready var polygon: Polygon2D = $Polygon2D


func _ready() -> void:
	current_hp = max_hp
	add_to_group("breakable_obstacle")


func take_damage(amount: int) -> void:
	current_hp -= maxi(1, amount)
	_play_hit_feedback()
	if current_hp <= 0:
		destroyed.emit()
		queue_free()


func _play_hit_feedback() -> void:
	var tween: Tween = create_tween()
	var original_position: Vector2 = position
	polygon.modulate = Color(1.0, 0.8, 0.8, 1.0)
	tween.tween_property(self, "position", original_position + Vector2(shake_distance, 0.0), 0.05)
	tween.tween_property(self, "position", original_position, 0.06)
	tween.parallel().tween_property(polygon, "modulate", Color.WHITE, 0.12)
