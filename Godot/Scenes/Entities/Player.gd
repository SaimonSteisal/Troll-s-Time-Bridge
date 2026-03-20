extends CharacterBody2D

signal health_changed(new_hp: int, max_hp: int)

@export var speed_base: float = 300.0
@export var attack_cooldown_time: float = 0.4

var attack_cooldown: float = 0.0
var facing_right: bool = true
var aim_dir: Vector2 = Vector2.RIGHT

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var attack_shape: CollisionShape2D = $AttackArea/CollisionShape2D
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	scale = Vector2.ONE * float(GameManager.player_stats.get("min_size", 0.5))
	GameManager.cheese_changed.connect(_on_cheese_collected)
	GameManager.health_changed.connect(_on_game_manager_health_changed)
	camera.make_current()
	attack_shape.disabled = false
	health_changed.emit(GameManager.current_hp, int(GameManager.player_stats.get("max_hp", 20)))

func _physics_process(delta: float) -> void:
	_handle_movement()
	_handle_attack()
	_update_cooldowns(delta)

func _handle_movement() -> void:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var aim_input: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	var current_speed: float = maxf(80.0, speed_base * (1.5 - (scale.x * 0.1)))

	velocity = input_dir * current_speed
	move_and_slide()

	if aim_input != Vector2.ZERO:
		_apply_aim_direction(aim_input.normalized())
	elif input_dir != Vector2.ZERO:
		_apply_aim_direction(input_dir.normalized())

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mouse_pos: Vector2 = get_global_mouse_position()
		if mouse_pos != global_position:
			_apply_aim_direction((mouse_pos - global_position).normalized())

func _handle_attack() -> void:
	var is_attack_requested: bool = Input.is_action_just_pressed("attack") \
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
		or Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down") != Vector2.ZERO
	if is_attack_requested and attack_cooldown <= 0.0:
		perform_attack()

func _apply_aim_direction(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		return

	aim_dir = direction
	attack_area.rotation = aim_dir.angle()
	if aim_dir.x > 0.0:
		facing_right = true
		sprite.flip_h = false
	elif aim_dir.x < 0.0:
		facing_right = false
		sprite.flip_h = true

func perform_attack() -> void:
	attack_cooldown = attack_cooldown_time
	_screen_shake(5.0 * scale.x)

	for body: Node2D in attack_area.get_overlapping_bodies():
		if body.has_method("take_damage"):
			var damage: int = int(round(2.0 * scale.x * float(GameManager.player_stats.get("strength", 1.0))))
			body.take_damage(damage)
		if body.is_in_group("walls"):
			body.queue_free()
			_screen_shake(2.0)

	var tween := create_tween()
	var original_pos: Vector2 = sprite.position
	tween.tween_property(sprite, "position", original_pos + aim_dir * 20.0, 0.1)
	tween.tween_property(sprite, "position", original_pos, 0.1)

func _update_cooldowns(delta: float) -> void:
	if attack_cooldown > 0.0:
		attack_cooldown -= delta

func _on_cheese_collected(_new_amount: int) -> void:
	var target_scale: float = minf(float(GameManager.player_stats.get("max_size", 3.0)), scale.x + 0.1)
	if not is_equal_approx(scale.x, target_scale):
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_ELASTIC)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "scale", Vector2.ONE * target_scale, 0.5)
		_play_growth_effect()

func _play_growth_effect() -> void:
	var flash_tween := create_tween()
	sprite.modulate = Color(1.5, 1.5, 1.5, 1.0)
	flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)

	var aura := Sprite2D.new()
	aura.texture = sprite.texture
	aura.hframes = sprite.hframes
	aura.vframes = sprite.vframes
	aura.frame = sprite.frame
	aura.modulate = Color(0.4, 1.0, 0.4, 0.6)
	aura.show_behind_parent = true
	add_child(aura)

	var aura_tween := create_tween()
	aura_tween.tween_property(aura, "scale", Vector2.ONE * 2.0, 0.4)
	aura_tween.parallel().tween_property(aura, "modulate", Color(0.4, 1.0, 0.4, 0.0), 0.4)
	aura_tween.tween_callback(aura.queue_free)

func _screen_shake(intensity: float) -> void:
	var tween := create_tween()
	tween.tween_property(camera, "offset", Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), 0.05)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.05)

func take_damage(amount: int) -> void:
	GameManager.current_hp -= amount
	if amount >= 2 and scale.x > float(GameManager.player_stats.get("min_size", 0.5)):
		var target_scale: float = maxf(float(GameManager.player_stats.get("min_size", 0.5)), scale.x - 0.5)
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector2.ONE * target_scale, 0.2)

	if GameManager.current_hp <= 0:
		GameManager.player_died.emit()
		queue_free()

func _on_game_manager_health_changed(new_hp: int, max_hp: int) -> void:
	health_changed.emit(new_hp, max_hp)
