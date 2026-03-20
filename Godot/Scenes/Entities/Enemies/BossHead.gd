extends Enemy
class_name BossHead

@export var fireball_scene: PackedScene = preload("res://Godot/Scenes/Entities/Projectiles/Fireball.tscn")
@export var shoot_cooldown: float = 2.4

var shoot_timer: float = 0.0

func _ready() -> void:
	super._ready()
	max_hp = 80
	speed = 50.0
	damage = 4
	aggro_range = 600.0
	attack_range = 60.0

func _behavior(delta: float, dist: float) -> void:
	if dist < aggro_range:
		shoot_timer -= delta
		if shoot_timer <= 0.0:
			_shoot()
			shoot_timer = shoot_cooldown

		if dist < attack_range:
			_attack(delta)

func _shoot() -> void:
	if not fireball_scene or target == null:
		return

	var fireball := fireball_scene.instantiate()
	fireball.global_position = global_position
	fireball.direction = (target.global_position - global_position).normalized()
	get_parent().add_child(fireball)

func die() -> void:
	for i in range(5):
		var goat := preload("res://Godot/Scenes/Entities/Items/Goat.tscn").instantiate()
		goat.global_position = global_position + Vector2(randf_range(-50.0, 50.0), randf_range(-50.0, 50.0))
		get_parent().call_deferred("add_child", goat)

	super.die()
