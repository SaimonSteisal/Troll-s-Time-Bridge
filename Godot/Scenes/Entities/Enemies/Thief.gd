# Godot/Scenes/Entities/Enemies/Thief.gd
# Thief enemy for side-scrolling 2D platformer
# Fast melee enemy

extends "res://Godot/Scenes/Entities/Enemies/Enemy.gd"
class_name Thief

func _ready() -> void:
	super._ready()
	max_hp = 10
	current_hp = max_hp
	speed = 250.0 # Very fast
	damage = 2
	aggro_range = 400.0
	attack_range = 40.0

func _behavior(delta: float, dist: float) -> void:
	# Thief behavior: Fast melee, chases player horizontally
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
