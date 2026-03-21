extends Enemy
class_name Thief

func _ready():
	super._ready()
	max_hp = 10
	current_hp = max_hp
	speed = 250.0 # Very fast
	damage = 2
	aggro_range = 400.0
	attack_range = 40.0

func _behavior(delta: float, dist: float):
	# Thief behavior: Fast melee, chases player quickly
	if dist > attack_range:
		var dir = (target.global_position - global_position).normalized()
		velocity = dir * speed
		move_and_slide()
		
		if dir.x > 0:
			sprite.flip_h = false
		elif dir.x < 0:
			sprite.flip_h = true
	else:
		_attack(delta)
