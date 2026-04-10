# Godot/Scenes/Entities/Enemies/Archer.gd
# Archer enemy for side-scrolling 2D platformer
# Ranged enemy that kites the player

extends "res://Godot/Scenes/Entities/Enemies/Enemy.gd"
class_name Archer

@export var projectile_scene: PackedScene
@export var shoot_cooldown: float = 2.0
var current_shoot_cooldown: float = 0.0

func _ready() -> void:
	super._ready()
	max_hp = 15
	current_hp = max_hp
	speed = 120.0
	damage = 1
	aggro_range = 500.0
	attack_range = 250.0 # Ranged attack

func _physics_process(delta: float) -> void:
	if current_shoot_cooldown > 0:
		current_shoot_cooldown -= delta
	super._physics_process(delta)

func _behavior(delta: float, dist: float) -> void:
	var dir = (target.global_position - global_position).normalized()
	
	# Archer behavior: Kite the player (horizontal only)
	if dist > attack_range:
		# Move towards player horizontally
		velocity.x = dir.x * speed
	elif dist < attack_range * 0.5:
		# Move away from player (kiting) horizontally
		velocity.x = -dir.x * speed
	else:
		# Stop and shoot
		velocity.x = 0
		_attack(delta)
		
	# Flip sprite based on direction
	if dir.x > 0:
		sprite.flip_h = false
	elif dir.x < 0:
		sprite.flip_h = true

func _attack(delta: float) -> void:
	if current_shoot_cooldown <= 0 and projectile_scene:
		current_shoot_cooldown = shoot_cooldown
		var proj: Node2D = projectile_scene.instantiate() as Node2D
		if proj:
			proj.global_position = global_position
			# Calculate direction with arc for side-scroller
			var target_dir: Vector2 = (target.global_position - global_position).normalized()
			# Add upward arc for projectile
			var projectile_direction: Vector2 = Vector2(target_dir.x, max(-0.5, target_dir.y)).normalized()
			if proj.get("direction") != null:
				proj.set("direction", projectile_direction)
			proj.rotation = projectile_direction.angle()
			get_parent().add_child(proj)
