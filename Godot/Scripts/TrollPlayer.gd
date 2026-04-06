# Scripts/TrollPlayer.gd
# Side-scrolling 2D Platformer Controller for Godot 4.x
# Implements: Horizontal movement, variable jump height, crouch, and combo attack system

extends CharacterBody2D

# ==================== SIGNALS ====================
signal health_changed(new_hp: int, max_hp: int)
signal cheese_changed(amount: int)
signal hunger_changed(level: float)
signal buff_added(buff_type: String, duration: float)
signal buff_removed(buff_type: String)
signal attack_performed(combo_index: int)  # Signal for attack animation/VFX

# ==================== CHARACTERISTICS ====================
@export_group("Movement")
@export var speed_base: float = 300.0          # Base horizontal movement speed
@export var speed_crouch: float = 150.0        # Reduced speed while crouching
@export var acceleration: float = 10.0         # How quickly player reaches max speed
@export var friction: float = 15.0             # How quickly player stops when no input

@export_group("Jump")
@export var jump_velocity: float = -400.0      # Initial jump velocity (negative = up)
@export var jump_cut_multiplier: float = 0.5   # Velocity multiplier when jump button released early
@export var gravity: float = 980.0             # Gravity force applied vertically

@export_group("Attack")
@export var attack_cooldown_time: float = 0.4  # Cooldown between attacks
@export var combo_window: float = 0.5          # Time window to continue combo (seconds)
@export var combo_max_hits: int = 3            # Maximum number of attacks in combo sequence

@export_group("Hunger")
@export var hunger_rate: float = 0.1           # Hunger increase per second
@export var max_hunger: float = 100.0

# ==================== STATE VARIABLES ====================
# Movement state
var facing_right: bool = true
var is_crouching: bool = false

# Jump state
var jump_pressed: bool = false
var jump_released: bool = false

# Attack combo state
var attack_cooldown: float = 0.0
var combo_counter: int = 0                     # Current combo hit (0 = no combo active)
var combo_timer: float = 0.0                   # Timer for combo window
var combo_active: bool = false                 # Whether combo sequence is in progress

# Hunger & resources
var hunger_level: float = 0.0
var current_cheese: int = 0

# ==================== NODE REFERENCES ====================
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var camera: Camera2D = $Camera2D
# Crouch collision shape (create a smaller shape for crouching)
@onready var crouch_collision_shape: CollisionShape2D = $CrouchCollisionShape2D if has_node("CrouchCollisionShape2D") else null

# ==================== STATE MACHINE ENUM ====================
enum PlayerState {
    IDLE,
    RUNNING,
    JUMPING,
    FALLING,
    CROUCHING,
    ATTACKING
}

var current_state: PlayerState = PlayerState.IDLE

# ==================== LIFECYCLE METHODS ====================
func _ready() -> void:
    _setup_input_mappings()
    hunger_level = 0.0
    
    if camera:
        camera.make_current()
    
    # Connect to BuffManager if available
    if GameManager.has_node("BuffManager"):
        var buff_manager = GameManager.get_node("BuffManager")
        buff_manager.buff_added.connect(_on_buff_added)
        buff_manager.buff_removed.connect(_on_buff_removed)
        buff_manager.stats_changed.connect(_on_buff_stats_changed)
    
    # Initialize collision shapes
    _setup_collision_shapes()

func _physics_process(delta: float) -> void:
    # Apply gravity first (always active unless on floor)
    _apply_gravity(delta)
    
    # Handle state transitions and inputs
    _handle_movement(delta)
    _handle_jump(delta)
    _handle_crouch(delta)
    _handle_attack(delta)
    
    # Update systems
    _update_hunger(delta)
    _update_cooldowns(delta)
    _update_combo_timer(delta)
    
    # Move the character
    move_and_slide()
    
    # Update visual state
    _update_sprite_direction()
    _update_state()

# ==================== MOVEMENT SYSTEM ====================
func _apply_gravity(delta: float) -> void:
    """Apply consistent gravity to vertical velocity"""
    if not is_on_floor():
        velocity.y += gravity * delta

func _handle_movement(delta: float) -> void:
    """Handle horizontal movement with acceleration and friction"""
    # Get horizontal input only (side-scrolling constraint)
    var input_dir := Input.get_axis("move_left", "move_right")
    
    # Apply buff-based speed modifier
    var speed_modifier := 1.0
    if GameManager.has_node("BuffManager"):
        var buff_manager = GameManager.get_node("BuffManager")
        speed_modifier = buff_manager.get_speed_modifier()
    
    # Determine current max speed based on crouch state
    var current_max_speed := speed_base * speed_modifier
    if is_crouching:
        current_max_speed = speed_crouch * speed_modifier
    
    # Apply acceleration or friction
    if input_dir != 0:
        # Accelerate towards input direction
        velocity.x = move_toward(velocity.x, input_dir * current_max_speed, acceleration * current_max_speed * delta)
    else:
        # Apply friction when no input
        velocity.x = move_toward(velocity.x, 0, friction * current_max_speed * delta)
    
    # Update facing direction based on movement
    if input_dir > 0:
        facing_right = true
    elif input_dir < 0:
        facing_right = false

# ==================== JUMP SYSTEM ====================
func _handle_jump(delta: float) -> void:
    """Handle jumping with variable jump height"""
    # Check if jump was just pressed
    jump_pressed = Input.is_action_just_pressed("jump")
    jump_released = Input.is_action_just_released("jump")
    
    # Perform jump if on floor and jump pressed
    if jump_pressed and is_on_floor():
        velocity.y = jump_velocity
        jump_pressed = false
    
    # Variable jump height: cut velocity if button released early
    if jump_released and velocity.y < jump_velocity * jump_cut_multiplier:
        velocity.y *= jump_cut_multiplier
        jump_released = false

# ==================== CROUCH SYSTEM ====================
func _handle_crouch(delta: float) -> void:
    """Handle crouching state"""
    var crouch_input := Input.is_action_pressed("crouch") or Input.is_action_pressed("move_down")
    
    if crouch_input and is_on_floor():
        if not is_crouching:
            is_crouching = true
            _enable_crouch_collision()
    else:
        if is_crouching:
            is_crouching = false
            _disable_crouch_collision()

func _enable_crouch_collision() -> void:
    """
    Enable crouch collision shape and disable normal collision.
    IMPORTANT: You need to create a smaller CollisionShape2D node named 'CrouchCollisionShape2D'
    as a child of the player. This shape should be shorter than the standing collision.
    """
    if collision_shape:
        collision_shape.set_deferred("disabled", true)
    if crouch_collision_shape:
        crouch_collision_shape.set_deferred("disabled", false)
    else:
        # Fallback: Scale down existing collision shape
        # TODO: Replace with proper dual collision setup
        pass

func _disable_crouch_collision() -> void:
    """Disable crouch collision and re-enable normal collision"""
    if collision_shape:
        collision_shape.set_deferred("disabled", false)
    if crouch_collision_shape:
        crouch_collision_shape.set_deferred("disabled", true)

# ==================== COMBO ATTACK SYSTEM ====================
func _handle_attack(delta: float) -> void:
    """Handle attack input and combo progression"""
    var attack_input := Input.is_action_just_pressed("attack")
    
    if attack_input and attack_cooldown <= 0:
        perform_attack()

func perform_attack() -> void:
    """Execute attack and manage combo progression"""
    attack_cooldown = attack_cooldown_time
    
    # Combo logic: increment counter or reset
    if combo_active and combo_timer > 0:
        combo_counter = (combo_counter % combo_max_hits) + 1
    else:
        combo_counter = 1
    
    combo_active = true
    combo_timer = combo_window
    
    # Screen shake effect
    _screen_shake(5.0)
    
    # Attack logic through Area2D
    var bodies = attack_area.get_overlapping_bodies()
    for body in bodies:
        if body.has_method("take_damage"):
            var damage = 2 * GameManager.player_stats.strength
            body.take_damage(damage)
        
        # Destroy walls
        if body.is_in_group("walls"):
            body.queue_free()
            _screen_shake(2.0)
    
    # Emit signal for animation/VFX
    attack_performed.emit(combo_counter)
    
    # Attack animation (simple tween)
    var tween = create_tween()
    var original_pos = sprite.position
    var attack_dir := Vector2.RIGHT if facing_right else Vector2.LEFT
    tween.tween_property(sprite, "position", original_pos + attack_dir * 15.0, 0.08)
    tween.tween_property(sprite, "position", original_pos, 0.08)

func _update_combo_timer(delta: float) -> void:
    """Update combo timer and reset combo if expired"""
    if combo_active:
        combo_timer -= delta
        if combo_timer <= 0 or combo_counter >= combo_max_hits:
            # Reset combo
            combo_active = false
            combo_counter = 0
            combo_timer = 0

# ==================== HUNGER & COOLDOWN SYSTEMS ====================
func _update_hunger(delta: float) -> void:
    """Increase hunger over time with time dilation support"""
    var time_dilation := 1.0
    if GameManager.has_node("BuffManager"):
        var buff_manager = GameManager.get_node("BuffManager")
        time_dilation = buff_manager.get_time_dilation()
    
    hunger_level = clamp(hunger_level + (hunger_rate / time_dilation) * delta, 0.0, max_hunger)
    hunger_changed.emit(hunger_level / max_hunger)

func _update_cooldowns(delta: float) -> void:
    """Update attack cooldown"""
    if attack_cooldown > 0:
        attack_cooldown -= delta

# ==================== UTILITY METHODS ====================
func _collect_goat() -> void:
    """Collect goat/cheese item"""
    current_cheese += 1
    cheese_changed.emit(current_cheese)
    
    var cheese_scene = preload("res://Godot/Scenes/Entities/Items/Cheese.tscn")
    if cheese_scene:
        var cheese = cheese_scene.instantiate()
        cheese.global_position = global_position
        get_parent().add_child(cheese)

func eat_cheese() -> void:
    """Consume cheese to apply random buff"""
    if current_cheese > 0:
        current_cheese -= 1
        cheese_changed.emit(current_cheese)
        
        if GameManager.has_node("BuffManager"):
            var buff_manager = GameManager.get_node("BuffManager")
            var buff_type = randi() % 3
            var duration = 5.0 + randf() * 5.0
            var potency = 1.2 + randf() * 0.8
            
            match buff_type:
                0: buff_manager.add_speed_buff(duration, potency)
                1: buff_manager.add_time_slow_buff(duration, potency)
                2: buff_manager.add_strength_buff(duration, potency)

func take_damage(amount: int) -> void:
    """Apply damage to player"""
    GameManager.current_hp -= amount
    GameManager.health_changed.emit(GameManager.current_hp, GameManager.player_stats.max_hp)
    
    if GameManager.current_hp <= 0:
        GameManager.player_died.emit()
        queue_free()

func _setup_input_mappings() -> void:
    """Ensure input actions exist for mobile and keyboard"""
    var actions = ["move_left", "move_right", "jump", "attack", "crouch"]
    for action in actions:
        if not InputMap.has_action(action):
            InputMap.add_action(action)

func _update_sprite_direction() -> void:
    """Flip sprite based on facing direction"""
    if sprite:
        sprite.flip_h = not facing_right

func _screen_shake(intensity: float) -> void:
    """Apply screen shake effect"""
    if camera:
        var tween = create_tween()
        tween.tween_property(camera, "offset", Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), 0.05)
        tween.tween_property(camera, "offset", Vector2.ZERO, 0.05)

func _setup_collision_shapes() -> void:
    """Initialize collision shapes for crouching"""
    # Ensure crouch collision starts disabled
    if crouch_collision_shape:
        crouch_collision_shape.disabled = true

# ==================== STATE MANAGEMENT ====================
func _update_state() -> void:
    """Update current player state for animation/state machine"""
    if is_crouching:
        current_state = PlayerState.CROUCHING
    elif not is_on_floor():
        if velocity.y < 0:
            current_state = PlayerState.JUMPING
        else:
            current_state = PlayerState.FALLING
    elif abs(velocity.x) > 10:
        current_state = PlayerState.RUNNING
    else:
        current_state = PlayerState.IDLE

# ==================== BUFF EVENT HANDLERS ====================
func _on_buff_added(buff_type: String, duration: float) -> void:
    """Handle buff activation (optional visual feedback)"""
    pass

func _on_buff_removed(buff_type: String) -> void:
    """Handle buff removal (optional visual feedback)"""
    pass

func _on_buff_stats_changed() -> void:
    """Handle buff stat changes (optional UI updates)"""
    pass