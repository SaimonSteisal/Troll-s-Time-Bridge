extends Area2D
class_name Projectile
const EntityMarker = preload("res://Godot/Scripts/EntityMarker.gd")

@export var speed: float = 300.0
@export var damage: int = 2
@export var lifetime: float = 3.0
@export var placeholder_emoji: String = "💥"
@export var emoji_marker_offset: Vector2 = Vector2(-16.0, -26.0)

var direction: Vector2 = Vector2.ZERO

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	EntityMarker.attach(self, placeholder_emoji, emoji_marker_offset, 18)
	# Auto-destroy after lifetime
	var timer = Timer.new()
	timer.wait_time = lifetime
	timer.one_shot = true
	timer.connect("timeout", queue_free)
	add_child(timer)
	timer.start()

func _physics_process(delta: float):
	position += direction * speed * delta

func _on_body_entered(body: Node2D):
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
	elif body.is_in_group("walls"):
		queue_free()
