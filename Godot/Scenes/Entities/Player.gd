extends CharacterBody2D

signal health_changed(new_hp: int, max_hp: int)

@export var speed_base: float = 300.0
@export var attack_cooldown_time: float = 0.35
@export var attack_reach: float = 26.0
@export var attack_arc_half_width: float = 18.0
@export var base_damage: int = 4

var attack_cooldown: float = 0.0
var facing_right: bool = true
var aim_dir: Vector2 = Vector2.RIGHT
var _was_attack_mouse_pressed: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var attack_area: Area2D = $AttackArea
@onready var attack_shape: CollisionShape2D = $AttackArea/CollisionShape2D
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	scale = Vector2.ONE * float(GameManager.player_stats.get("min_size", 0.75))
	GameManager.register_player(self)
	GameManager.cheese_changed.connect(_on_cheese_collected)
	GameManager.health_changed.connect(_on_game_manager_health_changed)
	camera.make_current()
	attack_shape.disabled = true
	health_changed.emit(GameManager.current_hp, GameManager.get_max_hp())
	GameManager.log_event("Player spawned at %s" % global_position)

func _exit_tree() -> void:
	GameManager.unregister_player(self)

func _physics_process(delta: float) -> void:
	_handle_movement()
	_handle_attack()
	_update_cooldowns(delta)

func _handle_movement() -> void:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var aim_input: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	var current_speed: float = maxf(110.0, speed_base * (1.35 - (scale.x * 0.08)))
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
	var is_attack_requested: bool = Input.is_action_just_pressed("attack") or _consume_mouse_attack_press()
	if is_attack_requested and attack_cooldown <= 0.0:
		perform_attack()

func _consume_mouse_attack_press() -> bool:
	var is_mouse_pressed: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var is_new_press: bool = is_mouse_pressed and not _was_attack_mouse_pressed
	_was_attack_mouse_pressed = is_mouse_pressed
	return is_new_press

func _apply_aim_direction(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		return
	aim_dir = direction.normalized()
	attack_area.rotation = aim_dir.angle()
	if aim_dir.x > 0.05:
		facing_right = true
		sprite.flip_h = false
	elif aim_dir.x < -0.05:
		facing_right = false
		sprite.flip_h = true

func perform_attack() -> void:
	attack_cooldown = attack_cooldown_time
	_screen_shake(4.0 * scale.x)
	var attack_damage: int = int(round((base_damage + scale.x) * float(GameManager.player_stats.get("strength", 1.0))))
	for body: Node2D in _get_attack_targets():
		if body.has_method("take_damage"):
			body.take_damage(attack_damage)
		elif body.is_in_group("walls"):
			body.queue_free()
			_screen_shake(2.0)
	var tween: Tween = create_tween()
	var original_pos: Vector2 = sprite.position
	tween.tween_property(sprite, "position", original_pos + aim_dir * 18.0, 0.08)
	tween.tween_property(sprite, "position", original_pos, 0.1)

func _get_attack_targets() -> Array[Node2D]:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = Vector2(attack_reach * scale.x * 2.0, attack_arc_half_width * scale.x * 2.0)
	query.shape = rectangle
	query.transform = Transform2D(aim_dir.angle(), global_position + (aim_dir * attack_reach * scale.x))
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.collision_mask = attack_area.collision_mask
	query.exclude = [get_rid()]
	var hits: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(query, 16)
	var targets: Array[Node2D] = []
	var seen: Dictionary[int, bool] = {}
	for hit: Dictionary in hits:
		var collider: Node2D = hit.get("collider") as Node2D
		if collider == null:
			continue
		var collider_id: int = collider.get_instance_id()
		if seen.has(collider_id):
			continue
		seen[collider_id] = true
		targets.append(collider)
	return targets

func _update_cooldowns(delta: float) -> void:
	if attack_cooldown > 0.0:
		attack_cooldown -= delta

func _on_cheese_collected(_new_amount: int) -> void:
	var target_scale: float = minf(float(GameManager.player_stats.get("max_size", 2.4)), scale.x + 0.08)
	if not is_equal_approx(scale.x, target_scale):
		var tween: Tween = create_tween()
		tween.set_trans(Tween.TRANS_ELASTIC)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "scale", Vector2.ONE * target_scale, 0.45)
		_play_growth_effect()

func _play_growth_effect() -> void:
	var flash_tween: Tween = create_tween()
	sprite.modulate = Color(1.5, 1.5, 1.5, 1.0)
	flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)
	var aura: Sprite2D = Sprite2D.new()
	aura.texture = sprite.texture
	aura.hframes = sprite.hframes
	aura.vframes = sprite.vframes
	aura.frame = sprite.frame
	aura.modulate = Color(0.4, 1.0, 0.4, 0.6)
	aura.show_behind_parent = true
	add_child(aura)
	var aura_tween: Tween = create_tween()
	aura_tween.tween_property(aura, "scale", Vector2.ONE * 2.0, 0.4)
	aura_tween.parallel().tween_property(aura, "modulate", Color(0.4, 1.0, 0.4, 0.0), 0.4)
	aura_tween.tween_callback(aura.queue_free)

func _screen_shake(intensity: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(camera, "offset", Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), 0.05)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.05)

func take_damage(amount: int) -> void:
	GameManager.current_hp -= amount
	GameManager.log_event("Player took %d damage. HP: %d" % [amount, GameManager.current_hp])
	if amount >= 2 and scale.x > float(GameManager.player_stats.get("min_size", 0.75)):
		var target_scale: float = maxf(float(GameManager.player_stats.get("min_size", 0.75)), scale.x - 0.18)
		var tween: Tween = create_tween()
		tween.tween_property(self, "scale", Vector2.ONE * target_scale, 0.18)
	if GameManager.current_hp <= 0:
		GameManager.trigger_player_died()
		queue_free()

func _on_game_manager_health_changed(new_hp: int, max_hp: int) -> void:
	health_changed.emit(new_hp, max_hp)
