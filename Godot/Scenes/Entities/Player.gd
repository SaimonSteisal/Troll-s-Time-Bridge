# Godot/Scenes/Entities/Player.gd
# Side-scrolling 2D Platformer Controller for Godot 4.x
# Implements: Horizontal movement, variable jump height, crouch, combo attack system,
#             Coyote Time, Jump Buffering, and State Machine

extends CharacterBody2D

# ==================== SIGNALS ====================
signal health_changed(new_hp: int, max_hp: int)
signal cheese_changed(amount: int)
signal hunger_changed(level: float)
signal buff_added(buff_type: String, duration: float)
signal buff_removed(buff_type: String)
signal attack_performed(combo_index: int)
signal state_changed(new_state: PlayerState)

# ==================== NODE REFERENCES ====================
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var camera: Camera2D = $Camera2D
@onready var crouch_collision_shape: CollisionShape2D = $CrouchCollisionShape2D if has_node("CrouchCollisionShape2D") else null
@onready var animation_player: AnimationPlayer = $AnimationPlayer if has_node("AnimationPlayer") else null

# Cached reference to BuffManager (avoid repeated get_node calls)
var _buff_manager: Node = null

# ==================== CHARACTERISTICS ====================
@export_group("Movement")
@export var speed_base: float = 300.0
@export var speed_crouch: float = 150.0
@export var acceleration: float = 10.0
@export var friction: float = 15.0

@export_group("Jump")
@export var jump_velocity: float = -400.0
@export var jump_cut_multiplier: float = 0.5
@export var gravity: float = 980.0
@export var coyote_time_duration: float = 0.15  # Time after leaving edge where jump is still allowed
@export var jump_buffer_duration: float = 0.1   # Time before landing where jump input is buffered

@export_group("Attack")
@export var attack_cooldown_time: float = 0.4
@export var combo_window: float = 0.5
@export var combo_max_hits: int = 3

@export_group("Hunger")
@export var hunger_rate: float = 0.1
@export var max_hunger: float = 100.0

# ==================== STATE MACHINE ENUM ====================
enum PlayerState { IDLE, RUNNING, JUMPING, FALLING, CROUCHING, ATTACKING }
var current_state: PlayerState = PlayerState.IDLE
var previous_state: PlayerState = PlayerState.IDLE

# ==================== STATE VARIABLES ====================
var facing_right: bool = true
var is_crouching: bool = false
var attack_cooldown: float = 0.0
var combo_counter: int = 0
var combo_timer: float = 0.0
var combo_active: bool = false
var hunger_level: float = 0.0
var current_cheese: int = 0

# Coyote Time & Jump Buffering
var coyote_time_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var can_use_coyote_time: bool = false

# ==================== LIFECYCLE METHODS ====================
func _ready() -> void:
	_setup_input_mappings()
	hunger_level = 0.0
	if camera:
		camera.make_current()
	
	# Cache BuffManager reference to avoid repeated get_node calls
	if GameManager.has_node("BuffManager"):
		_buff_manager = GameManager.get_node("BuffManager")
		_buff_manager.buff_added.connect(_on_buff_added)
		_buff_manager.buff_removed.connect(_on_buff_removed)
		_buff_manager.stats_changed.connect(_on_buff_stats_changed)
	
	_setup_collision_shapes()

func _exit_tree() -> void:
	# Disconnect signals to prevent memory leaks
	if _buff_manager and is_instance_valid(_buff_manager):
		if _buff_manager.buff_added.is_connected(_on_buff_added):
			_buff_manager.buff_added.disconnect(_on_buff_added)
		if _buff_manager.buff_removed.is_connected(_on_buff_removed):
			_buff_manager.buff_removed.disconnect(_on_buff_removed)
		if _buff_manager.stats_changed.is_connected(_on_buff_stats_changed):
			_buff_manager.stats_changed.disconnect(_on_buff_stats_changed)

func _physics_process(delta: float) -> void:
	_update_coyote_time(delta)
	_update_jump_buffer(delta)
	_apply_gravity(delta)
	_handle_movement(delta)
	_handle_jump(delta)
	_handle_crouch(delta)
	_handle_attack(delta)
	_update_hunger(delta)
	_update_cooldowns(delta)
	_update_combo_timer(delta)
	move_and_slide()
	_update_sprite_direction()
	_update_state()

# ==================== MOVEMENT SYSTEM ====================
func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta

func _handle_movement(delta: float) -> void:
	var input_dir := Input.get_axis("move_left", "move_right")
	var speed_modifier := 1.0
	if _buff_manager and is_instance_valid(_buff_manager):
		speed_modifier = _buff_manager.get_speed_modifier()
	var current_max_speed := speed_base * speed_modifier
	if is_crouching:
		current_max_speed = speed_crouch * speed_modifier
	if input_dir != 0:
		velocity.x = move_toward(velocity.x, input_dir * current_max_speed, acceleration * current_max_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, friction * current_max_speed * delta)
	if input_dir > 0:
		facing_right = true
	elif input_dir < 0:
		facing_right = false

# ==================== COYOTE TIME & JUMP BUFFERING ====================
func _update_coyote_time(delta: float) -> void:
	if is_on_floor():
		coyote_time_timer = coyote_time_duration
		can_use_coyote_time = true
	else:
		if can_use_coyote_time:
			coyote_time_timer -= delta
			if coyote_time_timer <= 0:
				can_use_coyote_time = false
				coyote_time_timer = 0

func _update_jump_buffer(delta: float) -> void:
	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = jump_buffer_duration
	else:
		if jump_buffer_timer > 0:
			jump_buffer_timer -= delta
			if jump_buffer_timer <= 0:
				jump_buffer_timer = 0

# ==================== JUMP SYSTEM ====================
func _handle_jump(delta: float) -> void:
	var jump_input_pressed := jump_buffer_timer > 0
	var can_jump := is_on_floor() or can_use_coyote_time
	
	if jump_input_pressed and can_jump and not is_crouching:
		velocity.y = jump_velocity
		jump_buffer_timer = 0
		can_use_coyote_time = false
		_play_animation("jump")
	
	if Input.is_action_just_released("jump") and velocity.y < jump_velocity * jump_cut_multiplier:
		velocity.y *= jump_cut_multiplier

# ==================== CROUCH SYSTEM ====================
func _handle_crouch(delta: float) -> void:
	var crouch_input := Input.is_action_pressed("crouch") or Input.is_action_pressed("move_down")
	if crouch_input and is_on_floor() and not combo_active:
		if not is_crouching:
			is_crouching = true
			_enable_crouch_collision()
			_play_animation("crouch")
	else:
		if is_crouching:
			is_crouching = false
			_disable_crouch_collision()

func _enable_crouch_collision() -> void:
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if crouch_collision_shape:
		crouch_collision_shape.set_deferred("disabled", false)

func _disable_crouch_collision() -> void:
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	if crouch_collision_shape:
		crouch_collision_shape.set_deferred("disabled", true)

# ==================== COMBO ATTACK SYSTEM ====================
func _handle_attack(delta: float) -> void:
	var attack_input := Input.is_action_just_pressed("attack")
	if attack_input and attack_cooldown <= 0 and not is_crouching:
		perform_attack()

func perform_attack() -> void:
	attack_cooldown = attack_cooldown_time
	if combo_active and combo_timer > 0:
		combo_counter = (combo_counter % combo_max_hits) + 1
	else:
		combo_counter = 1
	
	if combo_counter > combo_max_hits:
		combo_counter = 1
	
	combo_active = true
	combo_timer = combo_window
	
	_screen_shake(5.0)
	
	var bodies = attack_area.get_overlapping_bodies()
	for body in bodies:
		if body.has_method("take_damage"):
			var damage = 2 * GameManager.player_stats.strength
			body.take_damage(damage)
		if body.is_in_group("walls"):
			body.queue_free()
			_screen_shake(2.0)
	
	attack_performed.emit(combo_counter)
	_play_animation("attack" + str(combo_counter))
	
	var tween = create_tween()
	var original_pos = sprite.position
	var attack_dir := Vector2.RIGHT if facing_right else Vector2.LEFT
	tween.tween_property(sprite, "position", original_pos + attack_dir * 15.0, 0.08)
	tween.tween_property(sprite, "position", original_pos, 0.08)

func _update_combo_timer(delta: float) -> void:
	if combo_active:
		combo_timer -= delta
		if combo_timer <= 0 or combo_counter >= combo_max_hits:
			combo_active = false
			combo_counter = 0
			combo_timer = 0

# ==================== HUNGER & COOLDOWN SYSTEMS ====================
func _update_hunger(delta: float) -> void:
	var time_dilation := 1.0
	if _buff_manager and is_instance_valid(_buff_manager):
		time_dilation = _buff_manager.get_time_dilation()
	hunger_level = clamp(hunger_level + (hunger_rate / time_dilation) * delta, 0.0, max_hunger)
	hunger_changed.emit(hunger_level / max_hunger)

func _update_cooldowns(delta: float) -> void:
	if attack_cooldown > 0:
		attack_cooldown -= delta

# ==================== UTILITY METHODS ====================
func _collect_goat() -> void:
	current_cheese += 1
	cheese_changed.emit(current_cheese)

func eat_cheese() -> void:
	if current_cheese > 0:
		current_cheese -= 1
		cheese_changed.emit(current_cheese)
		if _buff_manager and is_instance_valid(_buff_manager):
			var buff_type = randi() % 3
			var duration = 5.0 + randf() * 5.0
			var potency = 1.2 + randf() * 0.8
			match buff_type:
				0: _buff_manager.add_speed_buff(duration, potency)
				1: _buff_manager.add_time_slow_buff(duration, potency)
				2: _buff_manager.add_strength_buff(duration, potency)

func take_damage(amount: int) -> void:
	GameManager.current_hp -= amount
	# Emit signal via EventBus for decoupled communication
	EventBus.player_health_changed.emit(GameManager.current_hp, GameManager.player_stats.max_hp)
	if GameManager.current_hp <= 0:
		EventBus.player_died.emit()
		queue_free()

func _setup_input_mappings() -> void:
	var actions = ["move_left", "move_right", "jump", "attack", "crouch"]
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)

func _update_sprite_direction() -> void:
	if sprite:
		sprite.flip_h = not facing_right

func _screen_shake(intensity: float) -> void:
	if camera:
		var tween = create_tween()
		tween.tween_property(camera, "offset", Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), 0.05)
		tween.tween_property(camera, "offset", Vector2.ZERO, 0.05)

func _setup_collision_shapes() -> void:
	if crouch_collision_shape:
		crouch_collision_shape.disabled = true

func _play_animation(anim_name: String) -> void:
	if animation_player and animation_player.has_animation(anim_name):
		animation_player.play(anim_name)

# ==================== STATE MANAGEMENT ====================
func _update_state() -> void:
	previous_state = current_state
	
	var new_state: PlayerState
	
	if is_crouching:
		new_state = PlayerState.CROUCHING
	elif combo_active:
		new_state = PlayerState.ATTACKING
	elif not is_on_floor():
		if velocity.y < 0:
			new_state = PlayerState.JUMPING
		else:
			new_state = PlayerState.FALLING
	elif abs(velocity.x) > 10:
		new_state = PlayerState.RUNNING
	else:
		new_state = PlayerState.IDLE
	
	if new_state != current_state:
		current_state = new_state
		state_changed.emit(current_state)
		_play_animation_for_state(current_state)

func _play_animation_for_state(state: PlayerState) -> void:
	match state:
		PlayerState.IDLE:
			_play_animation("idle")
		PlayerState.RUNNING:
			_play_animation("run")
		PlayerState.JUMPING:
			pass  # Already played in _handle_jump
		PlayerState.FALLING:
			_play_animation("jump")  # Reuse jump animation or add separate fall animation
		PlayerState.CROUCHING:
			pass  # Already played when entering crouch
		PlayerState.ATTACKING:
			pass  # Already played in perform_attack

# ==================== BUFF EVENT HANDLERS ====================
func _on_buff_added(buff_type: String, duration: float) -> void:
	pass

func _on_buff_removed(buff_type: String) -> void:
	pass

func _on_buff_stats_changed() -> void:
	pass
