# Godot/Scenes/Entities/Projectiles/Projectile.gd
# Projectile for side-scrolling 2D platformer
# Implements: Gravity arc, horizontal movement

extends Area2D
class_name Projectile

@export var speed: float = 300.0
@export var damage: int = 2
@export var lifetime: float = 3.0
@export var projectile_gravity: float = 980.0 # Gravity for projectile arc

var direction: Vector2 = Vector2.ZERO

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# Auto-destroy after lifetime
	var timer = Timer.new()
	timer.wait_time = lifetime
	timer.one_shot = true
	timer.timeout.connect(queue_free)
	add_child(timer)
	timer.start()

func _physics_process(delta: float) -> void:
	# Apply gravity to create arc (side-scroller projectile physics)
	direction.y += projectile_gravity * delta / speed
	position += direction * speed * delta

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
	elif body.is_in_group("walls"):
		queue_free()
	elif body.is_in_group("enemies"):
		# Projectiles can hit enemies too (for player projectiles)
		if body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
