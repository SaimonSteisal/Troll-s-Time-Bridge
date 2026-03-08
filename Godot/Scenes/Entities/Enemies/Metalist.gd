extends Enemy
class_name Metalist

@export var projectile_scene: PackedScene = preload("res://Scenes/Entities/Projectiles/Note.tscn")
@export var shoot_range: float = 300.0
@export var shoot_cooldown: float = 1.0

var shoot_timer: float = 0.0

func _ready():
	super._ready()
	max_hp = 40
	speed = 100.0 # Slower
	damage = 2
	aggro_range = 500.0
	attack_range = 40.0
	
	# Load sprite if not set in scene
	if not sprite.texture:
		sprite.texture = preload("res://Assets/Sprites/metalist.png") # Placeholder path

func _behavior(delta: float, dist: float):
	if dist < aggro_range:
		# Chase if far, shoot if close enough
		if dist > shoot_range:
			var dir = (target.global_position - global_position).normalized()
			velocity = dir * speed
			move_and_slide()
			
			# Flip sprite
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

func _shoot():
	if not projectile_scene:
		return
		
	var projectile = projectile_scene.instantiate()
	projectile.global_position = global_position
	projectile.direction = (target.global_position - global_position).normalized()
	get_parent().add_child(projectile)
