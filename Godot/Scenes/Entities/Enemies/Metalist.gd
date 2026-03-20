extends Enemy
class_name Metalist

@export var projectile_scene: PackedScene = preload("res://Godot/Scenes/Entities/Projectiles/Note.tscn")
@export var shoot_range: float = 300.0
@export var shoot_cooldown: float = 1.35

var shoot_timer: float = 0.0

func _ready() -> void:
	super._ready()
	max_hp = 24
	speed = 90.0
	damage = 2
	aggro_range = 500.0
	attack_range = 40.0

func _behavior(delta: float, dist: float) -> void:
	if dist < aggro_range:
		if dist > shoot_range:
			var dir: Vector2 = (target.global_position - global_position).normalized()
			velocity = dir * speed
			move_and_slide()
			if dir.x > 0.0:
				sprite.flip_h = false
			elif dir.x < 0.0:
				sprite.flip_h = true
		else:
			shoot_timer -= delta
			if shoot_timer <= 0.0:
				_shoot()
				shoot_timer = shoot_cooldown

		if dist < attack_range:
			_attack(delta)

func _shoot() -> void:
	if not projectile_scene or target == null:
		return

	var projectile := projectile_scene.instantiate()
	projectile.global_position = global_position
	projectile.direction = (target.global_position - global_position).normalized()
	get_parent().add_child(projectile)
