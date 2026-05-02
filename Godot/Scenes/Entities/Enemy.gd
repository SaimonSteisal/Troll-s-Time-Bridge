extends CharacterBody2D

enum EnemyState { IDLE, CHASE, ATTACK }

@export var base_hp: int = 15
@export var base_damage: int = 3
@export var move_speed: float = 120.0
@export var detection_radius: float = 260.0
@export var attack_range: float = 30.0
@export var attack_cooldown: float = 0.7

var state: EnemyState = EnemyState.IDLE
var current_hp: int = 1
var damage: int = 1
var _cooldown_timer: float = 0.0
var _player: CharacterBody2D = null

func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	var difficulty_multiplier: float = GameManager.run_difficulty
	current_hp = maxi(1, int(round(float(base_hp) * difficulty_multiplier)))
	damage = maxi(1, int(round(float(base_damage) * difficulty_multiplier)))

func _physics_process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
		velocity = Vector2.ZERO
		move_and_slide()
		return
	var dist: float = global_position.distance_to(_player.global_position)
	if dist > detection_radius:
		state = EnemyState.IDLE
	elif dist > attack_range:
		state = EnemyState.CHASE
	else:
		state = EnemyState.ATTACK
	match state:
		EnemyState.IDLE:
			velocity = Vector2.ZERO
		EnemyState.CHASE:
			velocity = (_player.global_position - global_position).normalized() * move_speed
		EnemyState.ATTACK:
			velocity = Vector2.ZERO
			_try_attack()
	move_and_slide()

func _try_attack() -> void:
	if _cooldown_timer > 0.0:
		return
	_cooldown_timer = attack_cooldown
	if _player.has_method("take_damage"):
		_player.take_damage(damage)
