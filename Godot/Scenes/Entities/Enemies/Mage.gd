# Godot/Scenes/Entities/Enemies/Mage.gd
# Mage enemy for side-scrolling 2D platformer
# Ranged enemy that shoots spread projectiles

extends Enemy
class_name Mage

@export var projectile_scene: PackedScene
@export var shoot_cooldown: float = 3.0
var current_shoot_cooldown: float = 0.0

func _ready():
	super._ready()
	max_hp = 25
	current_hp = max_hp
	speed = 80.0
	damage = 1
	aggro_range = 600.0
	attack_range = 300.0 # Ranged attack

func _physics_process(delta: float):
	if current_shoot_cooldown > 0:
		current_shoot_cooldown -= delta
	super._physics_process(delta)

func _behavior(delta: float, dist: float):
	var dir = (target.global_position - global_position).normalized()
	
	# Mage behavior: Kite the player, shoot spread projectiles (horizontal only)
	if dist > attack_range:
		# Move towards player horizontally
		velocity.x = dir.x * speed
	elif dist < attack_range * 0.6:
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

func _attack(delta: float):
	if current_shoot_cooldown <= 0 and projectile_scene:
		current_shoot_cooldown = shoot_cooldown
		
		var dir = (target.global_position - global_position).normalized()
		var base_angle = atan2(dir.y, dir.x)
		
		# Shoot 3 projectiles in a spread (adjusted for side-scroller arc)
		var angles = [base_angle - 0.3, base_angle, base_angle + 0.3]
		
		for angle in angles:
			var proj = projectile_scene.instantiate() as Projectile
			if proj:
				proj.global_position = global_position
				# Ensure projectile has upward arc for side-scroller
				var dir_vec = Vector2(cos(angle), sin(angle))
				dir_vec.y = max(-0.5, dir_vec.y) # Limit downward angle
				proj.direction = dir_vec.normalized()
				proj.rotation = proj.direction.angle()
				get_tree().current_scene.add_child(proj)
