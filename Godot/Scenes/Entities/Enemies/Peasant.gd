extends Enemy
class_name Peasant

func _ready() -> void:
	super._ready()
	max_hp = 12
	speed = 135.0
	damage = 1
	aggro_range = 400.0
	attack_range = 40.0

func _behavior(delta: float, dist: float) -> void:
	if dist < aggro_range:
		var dir: Vector2 = (target.global_position - global_position).normalized()
		velocity = dir * speed
		move_and_slide()

		if dir.x > 0.0:
			sprite.flip_h = false
		elif dir.x < 0.0:
			sprite.flip_h = true

		if dist < attack_range:
			_attack(delta)
