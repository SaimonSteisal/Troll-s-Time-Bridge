# Godot/Scenes/Entities/Enemies/Metalist.gd
# Metalist enemy for side-scrolling 2D platformer
# Ranged enemy that shoots music notes

extends "res://Godot/Scenes/Entities/Enemies/Enemy.gd"
class_name Metalist

@export var projectile_scene: PackedScene = preload("res://Godot/Scenes/Entities/Projectiles/Note.tscn")
@export var shoot_range: float = 300.0
@export var shoot_cooldown: float = 1.0

var shoot_timer: float = 0.0

func _ready() -> void:
	super._ready()
	max_hp = 40
	speed = 100.0 # Slower
	damage = 2
	aggro_range = 500.0
	attack_range = 40.0

func _behavior(delta: float, dist: float) -> void:
	if dist < aggro_range:
		# Chase if far, shoot if close enough (horizontal only)
		if dist > shoot_range:
			var dir = (target.global_position - global_position).normalized()
			# Only move horizontally (side-scrolling)
			velocity.x = dir.x * speed
			
			# Flip sprite based on direction
			if dir.x > 0:
				sprite.flip_h = false
			elif dir.x < 0:
				sprite.flip_h = true
		else:
			# Shoot
			shoot_timer -= delta
			if shoot_timer <= 0:
				_shoot()
				shoot_timer = shoot_cooldown
		
		if dist < attack_range:
			_attack(delta)

func _shoot() -> void:
	if not projectile_scene:
		return
	
	var projectile = projectile_scene.instantiate()
	projectile.global_position = global_position
	# Calculate direction with arc for side-scroller
	var target_dir = (target.global_position - global_position).normalized()
	projectile.direction = Vector2(target_dir.x, max(-0.5, target_dir.y)).normalized()
	get_parent().add_child(projectile)
