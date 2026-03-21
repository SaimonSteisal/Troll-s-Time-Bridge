extends CharacterBody2D
class_name Enemy
const EntityMarker = preload("res://Godot/Scripts/EntityMarker.gd")

signal died

@export var max_hp: int = 20
@export var speed: float = 100.0
@export var damage: int = 1
@export var aggro_range: float = 400.0 # ~8-10 tiles
@export var attack_range: float = 40.0 # ~1 tile
@export var placeholder_emoji: String = "👾"
@export var emoji_marker_offset: Vector2 = Vector2(-20.0, -46.0)

var current_hp: int
var target: CharacterBody2D = null
var attack_cooldown: float = 0.0
const ATTACK_COOLDOWN_TIME: float = 1.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D # Optional: for smarter pathfinding

func _ready():
	current_hp = max_hp
	# Find player (assuming single player in group 'player')
	target = get_tree().get_first_node_in_group("player")
	EntityMarker.attach(self, placeholder_emoji, emoji_marker_offset)

func _physics_process(delta: float):
	if attack_cooldown > 0:
		attack_cooldown -= delta
		
	if not target:
		return
		
	var dist = global_position.distance_to(target.global_position)
	
	if dist < aggro_range:
		_behavior(delta, dist)

func _behavior(delta: float, dist: float):
	# Default behavior: Chase and Melee
	if dist > attack_range:
		var dir = (target.global_position - global_position).normalized()
		velocity = dir * speed
		move_and_slide()
		
		# Flip sprite
		if dir.x > 0:
			sprite.flip_h = false
		elif dir.x < 0:
			sprite.flip_h = true
	else:
		_attack(delta)

func _attack(_delta: float):
	# Simple melee hit check
	if attack_cooldown <= 0 and target.has_method("take_damage"):
		target.take_damage(damage)
		attack_cooldown = ATTACK_COOLDOWN_TIME

func take_damage(amount: int):
	current_hp -= amount
	_flash_effect()
	
	# Knockback
	if target:
		var dir = (global_position - target.global_position).normalized()
		position += dir * 10.0
	
	if current_hp <= 0:
		die()

func _flash_effect():
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color.RED, 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)

func die():
	died.emit()
	queue_free()
