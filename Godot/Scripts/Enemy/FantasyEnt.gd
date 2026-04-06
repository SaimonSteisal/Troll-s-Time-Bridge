# Godot/Scripts/Enemy/FantasyEnt.gd
extends BaseEnemy
class_name FantasyEnt

@export var branch_attack_range: float = 60.0
@export var charge_speed_multiplier: float = 2.0
@export var charge_duration: float = 0.8
@export var stun_resistance: float = 0.5

var is_charging: bool = false
var charge_timer: float = 0.0
var charge_target: Vector2 = Vector2.ZERO

@onready var branch_particles: GPUParticles2D = $BranchParticles
@onready var vine_area: Area2D = $VineArea

func _ready() -> void:
	super._ready()
	max_hp = 80
	speed = 60.0
	damage = 20
	detection_range = 180.0
	attack_range = branch_attack_range
	patrol_distance = 100.0

func _physics_process(delta: float) -> void:
	if is_charging:
		_update_charge(delta)
	else:
		super._physics_process(delta)

func _calculate_day_night_modifier(is_night: bool, progress: float) -> float:
	if is_night:
		return 1.5
	return 1.0 + sin(progress * PI) * 0.3

func _on_day_night_cycle_changed(is_night: bool) -> void:
	if is_night:
		speed *= 1.3
		damage = int(float(damage) * 1.25)
		sprite.modulate = Color(0.5, 0.3, 0.7, 1.0)
	else:
		speed *= 0.77
		damage = int(float(damage) * 0.8)
		sprite.modulate = Color(0.3, 0.7, 0.3, 1.0)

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
	
	var direction = (player.global_position - global_position).normalized()
	var distance_to_edge = _get_distance_to_patrol_edge(direction)
	
	if distance_to_edge < 50 and not is_in_shadow:
		_start_charge(player.global_position)
	else:
		_move_towards_target(player.global_position, delta, 0.7)

func _get_distance_to_patrol_edge(direction: Vector2) -> float:
	var check_pos = global_position + direction * 50
	var query = PhysicsPointQueryParameters2D.create(check_pos, 1)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	
	var result = get_world_2d().direct_space_state.intersect_point(query, 1)
	return result.size()

func _start_charge(target_pos: Vector2) -> void:
	is_charging = true
	charge_target = target_pos
	charge_timer = charge_duration
	
	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2(1.3, 0.7), 0.2)
	tween.tween_callback(_execute_charge)

func _execute_charge() -> void:
	var direction = (charge_target - global_position).normalized()
	velocity = direction * speed * charge_speed_multiplier
	is_charging = true

func _update_charge(delta: float) -> void:
	charge_timer -= delta
	
	move_and_slide()
	_update_facing_direction(velocity.x)
	
	if charge_timer <= 0 or _is_player_in_range():
		_end_charge()

func _end_charge() -> void:
	is_charging = false
	velocity = Vector2.ZERO
	
	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2.ONE, 0.3)
	
	if _is_player_in_range():
		_change_state(State.ATTACK)
	else:
		_change_state(State.PATROL)

func _perform_attack() -> void:
	var player = _get_player_reference()
	if not player:
		return
	
	var distance = _get_distance_to_player()
	if distance > attack_range * 1.5:
		_change_state(State.CHASE)
		return
	
	if vine_area:
		var bodies = vine_area.get_overlapping_bodies()
		for body in bodies:
			if body.is_in_group("player") and body.has_method("take_damage"):
				body.take_damage(damage)
	
	_play_branch_attack_effect()
	_change_state(State.IDLE)
	patrol_wait_timer = 1.0

func _play_branch_attack_effect() -> void:
	if branch_particles:
		branch_particles.emitting = true
		branch_particles.restart()
	
	var tween = create_tween()
	var original_scale = sprite.scale
	tween.tween_property(sprite, "scale", Vector2(1.2, 0.8), 0.1)
	tween.tween_property(sprite, "scale", original_scale, 0.15)

func take_damage(amount: int) -> void:
	if is_charging:
		amount = int(float(amount) * stun_resistance)
	
	super.take_damage(amount)

func _play_hurt_effect() -> void:
	var tween = create_tween()
	sprite.modulate = Color(0.8, 0.2, 0.2)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)
	
	var shake_tween = create_tween()
	shake_tween.tween_property(self, "position:x", position.x + randf_range(-5, 5), 0.05)
	shake_tween.tween_property(self, "position:x", position.x + randf_range(-5, 5), 0.05)
	shake_tween.tween_property(self, "position:x", position.x, 0.05)
