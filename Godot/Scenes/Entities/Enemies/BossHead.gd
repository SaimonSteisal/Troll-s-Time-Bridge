extends Enemy
class_name BossHead

@export var fireball_scene: PackedScene = preload("res://Scenes/Entities/Projectiles/Fireball.tscn")
@export var shoot_cooldown: float = 2.0

var shoot_timer: float = 0.0

func _ready():
	super._ready()
	max_hp = 100
	speed = 50.0 # Very slow
	damage = 5
	aggro_range = 600.0
	attack_range = 60.0 # Large melee range
	
	# Load sprite if not set in scene
	if not sprite.texture:
		sprite.texture = preload("res://Assets/Sprites/boss_head.png") # Placeholder path

func _behavior(delta: float, dist: float):
	if dist < aggro_range:
		# Shoot
		shoot_timer -= delta
		if shoot_timer <= 0:
			_shoot()
			shoot_timer = shoot_cooldown
			
		if dist < attack_range:
			_attack(delta)

func _shoot():
	if not fireball_scene:
		return
		
	var fireball = fireball_scene.instantiate()
	fireball.global_position = global_position
	fireball.direction = (target.global_position - global_position).normalized()
	get_parent().add_child(fireball)

func die():
	# Drop lots of loot
	for i in range(5):
		var goat = preload("res://Scenes/Entities/Items/Goat.tscn").instantiate()
		goat.global_position = global_position + Vector2(randf_range(-50, 50), randf_range(-50, 50))
		get_parent().add_child(goat)
		
	super.die()
