extends CharacterBody2D
class_name TrollPlayer

signal goat_stolen(amount: int)
signal cheese_eaten(heal_amount: float, size_gain: float)

@export var base_speed: float = 280.0
@export var min_size: float = 0.5
@export var max_size: float = 3.0
@export var base_attack_damage: float = 2.0
@export var attack_cooldown_duration: float = 0.4
@export var growth_tween_duration: float = 0.2

@onready var collision_shape: CollisionShape2D = %CollisionShape2D

var hp: float = 20.0
var max_hp: float = 20.0
var size_value: float = 1.0
var strength: float = 1.0
var facing_sign: int = 1
var attack_cooldown: float = 0.0

var _virtual_move: Vector2 = Vector2.ZERO
var _virtual_attack: bool = false

func _ready() -> void:
	_apply_scale_and_collision(size_value)
	GameManager.update_player_hp(hp, max_hp)
	GameManager.update_player_size(size_value)

func _physics_process(delta: float) -> void:
	if GameManager.game_paused:
		velocity = Vector2.ZERO
		return

	if attack_cooldown > 0.0:
		attack_cooldown -= delta

	var axis: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	axis += _virtual_move
	if axis.length() > 1.0:
		axis = axis.normalized()

	if axis.x < -0.1:
		facing_sign = -1
	elif axis.x > 0.1:
		facing_sign = 1

	var speed: float = maxf(60.0, (6.0 - size_value) * base_speed * 0.18)
	velocity = axis * speed
	move_and_slide()

	var attack_pressed: bool = Input.is_action_just_pressed("attack") or _virtual_attack
	if attack_pressed and attack_cooldown <= 0.0:
		perform_attack()
	_virtual_attack = false

func set_virtual_move(value: Vector2) -> void:
	_virtual_move = value

func set_virtual_attack(pressed: bool) -> void:
	_virtual_attack = pressed

func perform_attack() -> void:
	attack_cooldown = attack_cooldown_duration
	# Hook for hitbox / animation / vfx in subsequent slices.

func eat_cheese(heal_amount: float = 2.0, size_gain: float = 0.08) -> void:
	hp = clampf(hp + heal_amount, 0.0, max_hp)
	GameManager.update_player_hp(hp, max_hp)
	cheese_eaten.emit(heal_amount, size_gain)
	grow(size_gain)

func steal_goat(amount: int = 1) -> void:
	goat_stolen.emit(amount)

func take_damage(amount: float) -> void:
	hp = maxf(0.0, hp - amount)
	GameManager.update_player_hp(hp, max_hp)

func grow(size_gain: float) -> void:
	var target_size: float = clampf(size_value + size_gain, min_size, max_size)
	if is_equal_approx(target_size, size_value):
		return

	size_value = target_size
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_method(_apply_scale_and_collision, scale.x, size_value, growth_tween_duration)

func _apply_scale_and_collision(scale_factor: float) -> void:
	scale = Vector2.ONE * scale_factor
	if collision_shape and collision_shape.shape:
		if collision_shape.shape is CircleShape2D:
			var circle: CircleShape2D = collision_shape.shape as CircleShape2D
			circle.radius = 14.0 * scale_factor
		elif collision_shape.shape is CapsuleShape2D:
			var capsule: CapsuleShape2D = collision_shape.shape as CapsuleShape2D
			capsule.radius = 10.0 * scale_factor
			capsule.height = 18.0 * scale_factor
	GameManager.update_player_size(scale_factor)
