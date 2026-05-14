# Godot/Scenes/Entities/Enemies/Knight.gd
# Knight enemy for side-scrolling 2D platformer
# Slow but tanky melee enemy

extends "res://Godot/Scenes/Entities/Enemies/Enemy.gd"
class_name Knight

func _ready():
	super._ready()
	max_hp = 40
	current_hp = max_hp
	speed = 60.0 # Slower
	damage = 2
	aggro_range = 300.0
	attack_range = 50.0

func _behavior(delta: float, dist: float):
	# Knight behavior: Slow but tanky, chases player horizontally
	if dist > attack_range:
		var dir = (target.global_position - global_position).normalized()
		# Only move horizontally (side-scrolling)
		velocity.x = dir.x * speed
		
		# Flip sprite based on direction
		if dir.x > 0:
			sprite.flip_h = false
		elif dir.x < 0:
			sprite.flip_h = true
	else:
		_attack(delta)
