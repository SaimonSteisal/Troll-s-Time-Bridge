# Godot/Scripts/Enemy/BaseEnemy.gd
extends CharacterBody2D
class_name BaseEnemy

signal state_changed(new_state: String)
signal died()

enum State { IDLE, PATROL, CHASE, ATTACK, HURT, DEAD }

@export var max_hp: int = 30
@export var speed: float = 100.0
@export var damage: int = 10
@export var detection_range: float = 200.0
@export var attack_range: float = 50.0
@export var patrol_distance: float = 150.0
@export var patrol_wait_time: float = 1.5

var current_state: State = State.IDLE
var current_hp: int
var facing_right: bool = true

var patrol_origin: Vector2
var patrol_target: Vector2
var patrol_wait_timer: float = 0.0

var is_in_shadow: bool = false
var day_night_modifier: float = 1.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var detection_area: Area2D = $DetectionArea
@onready var attack_area: Area2D = $AttackArea
@onready var state_label: Label = $StateLabel

func _ready() -> void:
	current_hp = max_hp
	patrol_origin = global_position
	patrol_target = patrol_origin + Vector2.RIGHT * patrol_distance
	
	detection_area.body_entered.connect(_on_detection_body_entered)
	detection_area.body_exited.connect(_on_detection_body_exited)
	
	_connect_to_day_night_cycle()
	_change_state(State.IDLE)

func _physics_process(delta: float) -> void:
	_update_day_night_modifier()
	_update_shadow_state()
	
	match current_state:
		State.IDLE:
			_state_idle(delta)
		State.PATROL:
			_state_patrol(delta)
		State.CHASE:
			_state_chase(delta)
		State.ATTACK:
			_state_attack(delta)
		State.HURT:
			_state_hurt(delta)
		State.DEAD:
			pass

func _update_day_night_modifier() -> void:
	if GameManager.has_method("get_day_night_cycle"):
		var cycle_data = GameManager.get_day_night_cycle()
		var is_night = cycle_data.is_night
		var cycle_progress = cycle_data.cycle_progress
		
		day_night_modifier = _calculate_day_night_modifier(is_night, cycle_progress)
		detection_range = base_detection_range * day_night_modifier

func _calculate_day_night_modifier(is_night: bool, progress: float) -> float:
	return 1.0

func _update_shadow_state() -> void:
	if GameManager.has_method("is_position_in_shadow"):
		is_in_shadow = GameManager.is_position_in_shadow(global_position)
		_apply_shadow_effects()

func _apply_shadow_effects() -> void:
	if is_in_shadow:
		sprite.modulate = Color(0.7, 0.7, 0.9)
	else:
		sprite.modulate = Color.WHITE

func _connect_to_day_night_cycle() -> void:
	if GameManager.has_signal("day_night_changed"):
		GameManager.day_night_changed.connect(_on_day_night_changed)

func _on_day_night_changed(is_night: bool) -> void:
	_on_day_night_cycle_changed(is_night)

func _on_day_night_cycle_changed(is_night: bool) -> void:
	pass

func _change_state(new_state: State) -> void:
	if current_state == new_state:
		return
	
	current_state = new_state
	state_changed.emit(State.keys()[new_state])
	
	if state_label:
		state_label.text = State.keys()[new_state]

func _get_player_reference() -> Node:
	if GameManager.has_node("Player"):
		return GameManager.get_node("Player")
	return null

func _is_player_in_range() -> bool:
	var player = _get_player_reference()
	if not player:
		return false
	var distance = global_position.distance_to(player.global_position)
	return distance <= detection_range

func _get_distance_to_player() -> float:
	var player = _get_player_reference()
	if not player:
		return INF
	return global_position.distance_to(player.global_position)

func _move_towards_target(target_pos: Vector2, delta: float, speed_modifier: float = 1.0) -> void:
	var direction = (target_pos - global_position).normalized()
	velocity.x = direction.x * speed * speed_modifier * day_night_modifier
	move_and_slide()
	_update_facing_direction(direction.x)

func _update_facing_direction(direction_x: float) -> void:
	if direction_x > 0.1:
		facing_right = true
		sprite.flip_h = false
	elif direction_x < -0.1:
		facing_right = false
		sprite.flip_h = true

func _state_idle(delta: float) -> void:
	velocity.x = 0
	patrol_wait_timer -= delta
	
	if patrol_wait_timer <= 0:
		_change_state(State.PATROL)
	
	if _is_player_in_range():
		_change_state(State.CHASE)

func _state_patrol(delta: float) -> void:
	var target = patrol_target if facing_right else patrol_origin
	var distance_to_target = global_position.distance_to(target)
	
	if distance_to_target < 5:
		if facing_right:
			patrol_target = patrol_origin - Vector2.RIGHT * patrol_distance
		else:
			patrol_target = patrol_origin + Vector2.RIGHT * patrol_distance
		patrol_wait_timer = patrol_wait_time
		_change_state(State.IDLE)
	else:
		_move_towards_target(target, delta)
	
	if _is_player_in_range():
		_change_state(State.CHASE)

func _state_chase(delta: float) -> void:
	var player = _get_player_reference()
	if not player or not is_instance_valid(player):
		_change_state(State.PATROL)
		return
	
	var distance = _get_distance_to_player()
	
	if distance > detection_range * 1.5:
		_change_state(State.PATROL)
		return
	
	if distance <= attack_range:
		_change_state(State.ATTACK)
		return
	
	_move_towards_target(player.global_position, delta, 1.5)

func _state_attack(_delta: float) -> void:
	velocity.x = 0
	_perform_attack()

func _state_hurt(_delta: float) -> void:
	pass

func _perform_attack() -> void:
	pass

func _on_detection_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if current_state in [State.IDLE, State.PATROL]:
			_change_state(State.CHASE)

func _on_detection_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		if current_state == State.CHASE:
			_change_state(State.PATROL)

func take_damage(amount: int) -> void:
	if current_state == State.DEAD:
		return
	
	var actual_damage = amount
	if is_in_shadow:
		actual_damage = int(float(amount) * 0.5)
	
	current_hp -= actual_damage
	
	_play_hurt_effect()
	
	if current_hp <= 0:
		die()
	else:
		_change_state(State.HURT)
		await get_tree().create_timer(0.3).timeout
		if current_state == State.HURT:
			_change_state(State.CHASE)

func _play_hurt_effect() -> void:
	var tween = create_tween()
	sprite.modulate = Color.RED
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.2)

func die() -> void:
	_change_state(State.DEAD)
	died.emit()
	
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)

var base_detection_range: float

func _enter_tree() -> void:
	base_detection_range = detection_range
