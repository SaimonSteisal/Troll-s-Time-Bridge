# Godot/Scripts/Enemy/CyberDrone.gd
extends BaseEnemy
class_name CyberDrone

@export var projectile_scene: PackedScene
@export var fire_rate: float = 1.5
@export var hover_height: float = 100.0
@export var hover_amplitude: float = 20.0
@export var hover_frequency: float = 2.0
@export var strafe_speed: float = 80.0
@export var strafe_distance: float = 100.0

var fire_cooldown: float = 0.0
var hover_offset: float = 0.0
var strafe_direction: int = 1
var strafe_origin: Vector2 = Vector2.ZERO
var is_strafing: bool = false
var original_y: float = 0.0

@onready var eye_glow: Sprite2D = $EyeGlow
@onready var laser_sight: Line2D = $LaserSight
@onready var thruster_left: GPUParticles2D = $ThrusterLeft
@onready var thruster_right: GPUParticles2D = $ThrusterRight

func _ready() -> void:
	super._ready()
	
	max_hp = 25
	speed = 120.0
	damage = 8
	detection_range = 280.0
	attack_range = 200.0
	patrol_distance = 80.0
	
	original_y = global_position.y
	
	if not projectile_scene:
		if ResourceLoader.exists("res://Godot/Scenes/Entities/Projectiles/DronePlasma.tscn"):
			projectile_scene = load("res://Godot/Scenes/Entities/Projectiles/DronePlasma.tscn")
	
	fire_cooldown = fire_rate

func _physics_process(delta: float) -> void:
	_update_hover_effect(delta)
	super._physics_process(delta)
	
	fire_cooldown -= delta
	_update_laser_sight()

func _calculate_day_night_modifier(is_night: bool, progress: float) -> float:
	if is_night:
		detection_range = 350.0
		fire_rate = 0.8
		return 1.8
	
	detection_range = 250.0
	fire_rate = 1.5
	return 1.0 + sin(progress * PI) * 0.2

func _on_day_night_cycle_changed(is_night: bool) -> void:
	if is_night:
		speed *= 1.4
		fire_rate *= 0.7
		_activate_night_mode()
	else:
		speed *= 0.72
		fire_rate *= 1.43
		_deactivate_night_mode()

func _activate_night_mode() -> void:
	if eye_glow:
		eye_glow.modulate = Color(1.0, 0.0, 0.0, 1.0)
	if laser_sight:
		laser_sight.default_color = Color(1.0, 0.0, 0.0, 0.6)
	if thruster_left:
		thruster_left.modulate = Color(1.0, 0.3, 0.0)
	if thruster_right:
		thruster_right.modulate = Color(1.0, 0.3, 0.0)

func _deactivate_night_mode() -> void:
	if eye_glow:
		eye_glow.modulate = Color(0.0, 1.0, 0.0, 1.0)
	if laser_sight:
		laser_sight.default_color = Color(0.0, 1.0, 0.0, 0.4)
	if thruster_left:
		thruster_left.modulate = Color(0.0, 0.5, 1.0)
	if thruster_right:
		thruster_right.modulate = Color(0.0, 0.5, 1.0)

func _update_hover_effect(delta: float) -> void:
	hover_offset += delta * hover_frequency * TAU
	var y_offset = sin(hover_offset) * hover_amplitude
	global_position.y = lerp(global_position.y, original_y + y_offset, delta * 3)

func _state_idle(_delta: float) -> void:
	velocity.x = 0
	
	if strafe_origin == Vector2.ZERO:
		strafe_origin = global_position
	
	if not is_strafing and global_position.distance_to(strafe_origin) > strafe_distance * 0.5:
		is_strafing = true
		strafe_direction = -1 if facing_right else 1
	
	if fire_cooldown <= 0 and _is_player_in_range():
		_change_state(State.ATTACK)

func _state_patrol(delta: float) -> void:
	var target = patrol_target if facing_right else patrol_origin
	var distance_to_target = global_position.distance_to(target)
	
	if distance_to_target < 10:
		facing_right = not facing_right
		patrol_target = patrol_origin + Vector2.RIGHT * patrol_distance * (-1 if facing_right else 1)
		patrol_wait_timer = patrol_wait_time * 0.5
		_change_state(State.IDLE)
	else:
		velocity.x = (1 if facing_right else -1) * speed * 0.5
		strafe_origin = global_position
		is_strafing = false
	
	move_and_slide()
	_update_facing_direction(velocity.x)

func _state_chase(delta: float) -> void:
	var player = _get_player_reference()
	if not player or not is_instance_valid(player):
		_change_state(State.PATROL)
		return
	
	var distance = _get_distance_to_player()
	
	if distance > detection_range * 1.3:
		_change_state(State.PATROL)
		return
	
	if distance <= attack_range and distance > attack_range * 0.4:
		_strafe_around_player(delta)
	elif distance > attack_range:
		_close_distance_to_player(player, delta)
	else:
		_retreat_from_player(player, delta)
	
	if fire_cooldown <= 0 and distance <= attack_range:
		_change_state(State.ATTACK)

func _strafe_around_player(delta: float) -> void:
	var player = _get_player_reference()
	if not player:
		return
	
	var to_player = player.global_position - global_position
	var perpendicular = Vector2(-to_player.y, to_player.x).normalized()
	
	velocity = perpendicular * strafe_direction * strafe_speed
	move_and_slide()
	
	_update_facing_direction((player.global_position - global_position).x)

func _close_distance_to_player(player: Node, delta: float) -> void:
	var direction = (player.global_position - global_position).normalized()
	global_position += direction * speed * 0.5 * delta
	_update_facing_direction(direction.x)
	strafe_direction = 1 if facing_right else -1

func _retreat_from_player(player: Node, delta: float) -> void:
	var direction = (global_position - player.global_position).normalized()
	global_position += direction * speed * 0.3 * delta
	_update_facing_direction(-direction.x)

func _state_attack(_delta: float) -> void:
	velocity.x = 0
	
	var player = _get_player_reference()
	if not player or not is_instance_valid(player):
		_change_state(State.PATROL)
		return
	
	var distance = _get_distance_to_player()
	if distance > attack_range * 1.5:
		_change_state(State.CHASE)
		return
	
	_update_facing_direction((player.global_position - global_position).x)
	_fire_projectile(player)

func _fire_projectile(player: Node) -> void:
	if not projectile_scene:
		return
	
	var projectile = projectile_scene.instantiate()
	projectile.global_position = global_position
	
	var direction = (player.global_position - global_position).normalized()
	var projectile_script = projectile.get_node_or_null("ProjectileComponent")
	
	if projectile_script:
		projectile_script.direction = direction
		projectile_script.speed = 400.0 * day_night_modifier
		projectile_script.damage = damage
	
	get_parent().add_child(projectile)
	
	fire_cooldown = fire_rate
	_change_state(State.CHASE)

func _update_laser_sight() -> void:
	if not laser_sight:
		return
	
	var player = _get_player_reference()
	if player and _is_player_in_range():
		laser_sight.points = [Vector2.ZERO, player.global_position - global_position]
		laser_sight.visible = true
	else:
		laser_sight.visible = false

func _perform_attack() -> void:
	var player = _get_player_reference()
	if player:
		_fire_projectile(player)

func take_damage(amount: int) -> void:
	var actual_damage = amount
	if is_in_shadow:
		actual_damage = int(float(amount) * 0.3)
		_show_shield_effect()
	
	current_hp -= actual_damage
	
	_play_hurt_effect()
	_brief_stun()
	
	if current_hp <= 0:
		die()

func _show_shield_effect() -> void:
	var shield = Sprite2D.new()
	shield.modulate = Color(0.0, 0.5, 1.0, 0.3)
	if ResourceLoader.exists("res://Godot/Resources/Shields/DroneShield.png"):
		shield.texture = load("res://Godot/Resources/Shields/DroneShield.png")
	shield.scale = Vector2(2, 2)
	add_child(shield)
	
	var tween = create_tween()
	tween.tween_interval(0.5)
	tween.tween_callback(shield.queue_free)

func _brief_stun() -> void:
	_change_state(State.HURT)
	await get_tree().create_timer(0.2).timeout
	if current_state == State.HURT:
		_change_state(State.CHASE)

func _play_hurt_effect() -> void:
	var tween = create_tween()
	sprite.modulate = Color(1.0, 0.5, 0.5)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)
	
	var shake_tween = create_tween()
	for i in 3:
		shake_tween.tween_property(self, "position:x", position.x + randf_range(-8, 8), 0.04)

func die() -> void:
	_change_state(State.DEAD)
	died.emit()
	
	_create_explosion_effect()
	
	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2.ZERO, 0.3)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)

func _create_explosion_effect() -> void:
	if thruster_left:
		thruster_left.emitting = true
	if thruster_right:
		thruster_right.emitting = true
	
	if ResourceLoader.exists("res://Godot/Scenes/Effects/Explosion.tscn"):
		var explosion = load("res://Godot/Scenes/Effects/Explosion.tscn")
		if explosion:
			var explosion_instance = explosion.instantiate()
			explosion_instance.global_position = global_position
			get_parent().add_child(explosion_instance)
