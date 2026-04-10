# Godot/Scenes/Entities/Enemies/BossHead.gd
# Boss Head enemy for side-scrolling 2D platformer
# Large boss that shoots fireballs

extends "res://Godot/Scenes/Entities/Enemies/Enemy.gd"
class_name BossHead

@export var fireball_scene: PackedScene = preload("res://Godot/Scenes/Entities/Projectiles/Fireball.tscn")
@export var shoot_cooldown: float = 2.0

var shoot_timer: float = 0.0

func _ready() -> void:
	super._ready()
	max_hp = 100
	speed = 50.0 # Very slow
	damage = 5
	aggro_range = 600.0
	attack_range = 60.0 # Large melee range

func _behavior(delta: float, dist: float) -> void:
	if dist < aggro_range:
		# Shoot
		shoot_timer -= delta
		if shoot_timer <= 0:
			_shoot()
			shoot_timer = shoot_cooldown
	
	if dist < attack_range:
		_attack(delta)

func _shoot() -> void:
	if not fireball_scene:
		return
	
	var fireball = fireball_scene.instantiate()
	fireball.global_position = global_position
	# Calculate direction with arc for side-scroller
	var target_dir = (target.global_position - global_position).normalized()
	fireball.direction = Vector2(target_dir.x, max(-0.5, target_dir.y)).normalized()
	get_parent().add_child(fireball)

func die() -> void:
	# Drop lots of loot
	for i in range(5):
		var goat = preload("res://Godot/Scenes/Entities/Items/Goat.tscn").instantiate()
		goat.global_position = global_position + Vector2(randf_range(-50, 50), randf_range(-50, 50))
		get_parent().add_child(goat)
	
	super.die()
