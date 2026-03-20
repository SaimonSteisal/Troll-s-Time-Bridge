extends CharacterBody2D
class_name Enemy

signal died

@export var max_hp: int = 14
@export var speed: float = 95.0
@export var damage: int = 1
@export var aggro_range: float = 400.0
@export var attack_range: float = 40.0
@export var attack_cooldown: float = 0.9

var current_hp: int = 0
var target: CharacterBody2D = null
var _attack_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var nav_agent: NavigationAgent2D = get_node_or_null("NavigationAgent2D") as NavigationAgent2D

func _ready() -> void:
	current_hp = max_hp
	target = get_tree().get_first_node_in_group("player") as CharacterBody2D

func _physics_process(delta: float) -> void:
	if _attack_timer > 0.0:
		_attack_timer -= delta

	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as CharacterBody2D
		if target == null:
			velocity = Vector2.ZERO
			return

	var distance_to_target: float = global_position.distance_to(target.global_position)
	if distance_to_target < aggro_range:
		_behavior(delta, distance_to_target)
	else:
		velocity = Vector2.ZERO

func _behavior(delta: float, distance_to_target: float) -> void:
	if distance_to_target > attack_range:
		var direction: Vector2 = (target.global_position - global_position).normalized()
		velocity = direction * speed
		move_and_slide()
		_update_facing(direction)
	else:
		_attack(delta)

func _attack(_delta: float) -> void:
	if _attack_timer > 0.0:
		return
	_attack_timer = attack_cooldown
	if target != null and target.has_method("take_damage"):
		target.take_damage(damage)

func take_damage(amount: int) -> void:
	current_hp -= amount
	_flash_effect()
	ParticleManager.spawn_blood(global_position, global_position.direction_to(target.global_position) if target != null else Vector2.RIGHT)

	if target != null:
		var direction: Vector2 = (global_position - target.global_position).normalized()
		position += direction * 10.0

	if current_hp <= 0:
		die()

func _flash_effect() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "modulate", Color.RED, 0.08)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.08)

func _update_facing(direction: Vector2) -> void:
	if direction.x > 0.0:
		sprite.flip_h = false
	elif direction.x < 0.0:
		sprite.flip_h = true

func die() -> void:
	died.emit()
	queue_free()
