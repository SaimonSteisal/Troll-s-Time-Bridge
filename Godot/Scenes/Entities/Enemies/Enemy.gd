# Godot/Scenes/Entities/Enemies/Enemy.gd
# Base Enemy class for side-scrolling 2D platformer (Godot 4.6)
# Implements: Gravity, floor detection, horizontal chase, edge detection

extends CharacterBody2D
class_name Enemy

signal died
signal edge_detected()

@export var max_hp: int = 20
@export var speed: float = 100.0
@export var damage: int = 1
@export var aggro_range: float = 400.0
@export var attack_range: float = 40.0
@export var gravity: float = 980.0
@export var edge_detection_distance: float = 20.0

var current_hp: int
var target: CharacterBody2D = null
var attack_cooldown: float = 0.0
const ATTACK_COOLDOWN_TIME: float = 1.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var edge_raycast: RayCast2D = $EdgeRayCast if has_node("EdgeRayCast") else null
@onready var floor_raycast: RayCast2D = $FloorRayCast if has_node("FloorRayCast") else null

func _ready() -> void:
	current_hp = max_hp
	target = get_tree().get_first_node_in_group("player") as CharacterBody2D
	_setup_edge_detection()

func _setup_edge_detection() -> void:
	if not edge_raycast:
		edge_raycast = RayCast2D.new()
		edge_raycast.name = "EdgeRayCast"
		edge_raycast.target_position = Vector2(edge_detection_distance, 0)
		add_child(edge_raycast)
	
	if not floor_raycast:
		floor_raycast = RayCast2D.new()
		floor_raycast.name = "FloorRayCast"
		floor_raycast.target_position = Vector2(edge_detection_distance, edge_detection_distance * 2)
		add_child(floor_raycast)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	
	if attack_cooldown > 0:
		attack_cooldown -= delta
	
	if not target or not is_instance_valid(target):
		move_and_slide()
		return
	
	var dist: float = global_position.distance_to(target.global_position)
	
	if dist < aggro_range:
		_behavior(delta, dist)
	
	move_and_slide()

func _behavior(delta: float, dist: float) -> void:
	if dist > attack_range:
		var dir: Vector2 = (target.global_position - global_position).normalized()
		
		if _is_edge_ahead():
			dir.x = -dir.x
		
		velocity.x = dir.x * speed
		
		if dir.x > 0.1:
			facing_right = true
			if sprite:
				sprite.flip_h = false
		elif dir.x < -0.1:
			facing_right = false
			if sprite:
				sprite.flip_h = true
	else:
		_attack(delta)

func _is_edge_ahead() -> bool:
	if facing_right:
		if edge_raycast:
			edge_raycast.target_position.x = abs(edge_detection_distance)
			edge_raycast.force_raycast_update()
		if floor_raycast:
			floor_raycast.target_position.x = abs(edge_detection_distance)
			floor_raycast.force_raycast_update()
	else:
		if edge_raycast:
			edge_raycast.target_position.x = -abs(edge_detection_distance)
			edge_raycast.force_raycast_update()
		if floor_raycast:
			floor_raycast.target_position.x = -abs(edge_detection_distance)
			floor_raycast.force_raycast_update()
	
	if floor_raycast and not floor_raycast.is_colliding():
		edge_detected.emit()
		return true
	
	return false

func _attack(_delta: float) -> void:
	velocity.x = 0.0
	if attack_cooldown <= 0 and target and target.has_method("take_damage"):
		target.take_damage(damage)
		attack_cooldown = ATTACK_COOLDOWN_TIME

func take_damage(amount: int) -> void:
	current_hp -= amount
	_flash_effect()
	
	if target:
		var dir: Vector2 = (global_position - target.global_position).normalized()
		velocity.x = dir.x * 50.0
	
	if current_hp <= 0:
		die()

func _flash_effect() -> void:
	if sprite:
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", Color.RED, 0.1)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)

func die() -> void:
	died.emit()
	queue_free()

var facing_right: bool = true
