extends Enemy
class_name Peasant

func _ready():
	super._ready()
	max_hp = 20
	speed = 150.0 # Slightly faster than base
	damage = 1
	aggro_range = 400.0
	attack_range = 40.0
	
	# Load sprite if not set in scene
	if not sprite.texture:
		sprite.texture = preload("res://Assets/Sprites/peasant.png") # Placeholder path

func _behavior(delta: float, dist: float):
	# Default behavior: Chase and Melee
	if dist < aggro_range:
		var dir = (target.global_position - global_position).normalized()
		velocity = dir * speed
		move_and_slide()
		
		# Flip sprite
		if dir.x > 0:
			sprite.flip_h = false
		elif dir.x < 0:
			sprite.flip_h = true
			
		if dist < attack_range:
			_attack(delta)
