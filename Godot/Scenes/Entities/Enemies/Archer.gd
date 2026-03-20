extends Enemy
class_name Archer

@export var projectile_scene: PackedScene
@export var shoot_cooldown: float = 2.0
var current_shoot_cooldown: float = 0.0

func _ready():
	super._ready()
	max_hp = 15
	current_hp = max_hp
	speed = 120.0
	damage = 1
	aggro_range = 500.0
	attack_range = 250.0 # Ranged attack

func _physics_process(delta: float):
	if current_shoot_cooldown > 0:
		current_shoot_cooldown -= delta
	super._physics_process(delta)

func _behavior(delta: float, dist: float):
	var dir = (target.global_position - global_position).normalized()
	
	# Archer behavior: Kite the player
	if dist > attack_range:
		# Move towards player
		velocity = dir * speed
		move_and_slide()
	elif dist < attack_range * 0.5:
		# Move away from player (kiting)
		velocity = -dir * speed
		move_and_slide()
	else:
		# Stop and shoot
		velocity = Vector2.ZERO
		_attack(delta)
		
	if dir.x > 0:
		sprite.flip_h = false
	elif dir.x < 0:
		sprite.flip_h = true

func _attack(delta: float):
	if current_shoot_cooldown <= 0 and projectile_scene:
		current_shoot_cooldown = shoot_cooldown
		var proj = projectile_scene.instantiate() as Projectile
		if proj:
			proj.global_position = global_position
			proj.direction = (target.global_position - global_position).normalized()
			proj.rotation = proj.direction.angle()
			get_tree().current_scene.add_child(proj)
