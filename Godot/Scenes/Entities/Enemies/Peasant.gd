# Godot/Scenes/Entities/Enemies/Peasant.gd
# Peasant enemy for side-scrolling 2D platformer
# Basic melee enemy

extends "res://Godot/Scenes/Entities/Enemies/Enemy.gd"
class_name Peasant

func _ready() -> void:
	super._ready()
	max_hp = 20
	speed = 150.0 # Slightly faster than base
	damage = 1
	aggro_range = 400.0
	attack_range = 40.0

func _behavior(delta: float, dist: float) -> void:
	# Default behavior: Chase and Melee (horizontal only)
	if dist < aggro_range:
		var dir = (target.global_position - global_position).normalized()
		# Only move horizontally (side-scrolling)
		velocity.x = dir.x * speed
		
		# Flip sprite based on direction
		if dir.x > 0:
			sprite.flip_h = false
		elif dir.x < 0:
			sprite.flip_h = true
		
		if dist < attack_range:
			_attack(delta)
