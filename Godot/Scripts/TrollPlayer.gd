# Scripts/TrollPlayer.gd
extends CharacterBody2D

# Signals
signal health_changed(new_hp: int, max_hp: int)
signal cheese_changed(amount: int)
signal hunger_changed(level: float)
signal buff_added(buff_type: String, duration: float)
signal buff_removed(buff_type: String)

# Characteristics
@export var speed_base: float = 300.0
@export var attack_cooldown_time: float = 0.4
@export var hunger_rate: float = 0.1  # Hunger increase per second
@export var max_hunger: float = 100.0

# State
var attack_cooldown: float = 0.0
var hunger_level: float = 0.0
var facing_right: bool = true
var aim_dir: Vector2 = Vector2.RIGHT
var current_cheese: int = 0

# References
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
    # Initialize input mappings for mobile touch controls
    _setup_input_mappings()
    
    # Initialize hunger
    hunger_level = 0.0
    
    # Make camera follow player
    if camera:
        camera.make_current()
        
    # Connect to BuffManager if available
    if GameManager.has_node("BuffManager"):
        var buff_manager = GameManager.get_node("BuffManager")
        buff_manager.buff_added.connect(_on_buff_added)
        buff_manager.buff_removed.connect(_on_buff_removed)
        buff_manager.stats_changed.connect(_on_buff_stats_changed)

func _physics_process(delta: float) -> void:
    _handle_movement(delta)
    _handle_attack(delta)
    _update_hunger(delta)
    _update_cooldowns(delta)

func _handle_movement(delta: float) -> void:
    # Get input vector (supports keyboard, gamepad, and virtual joystick)
    var input_dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
    var aim_input = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
    
    # Apply buff-based speed modifier
    var speed_modifier = 1.0
    if GameManager.has_node("BuffManager"):
        var buff_manager = GameManager.get_node("BuffManager")
        speed_modifier = buff_manager.get_speed_modifier()
    
    var current_speed = speed_base * speed_modifier
    velocity = input_dir * current_speed
    move_and_slide()
    
    # Update aiming direction
    if aim_input != Vector2.ZERO:
        aim_dir = aim_input.normalized()
        _update_attack_area_rotation()
        _update_sprite_direction(aim_dir.x)
    elif input_dir != Vector2.ZERO:
        aim_dir = input_dir.normalized()
        _update_attack_area_rotation()
        _update_sprite_direction(input_dir.x)
    
    # Mouse/touch aiming
    if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_touchscreen_button_pressed(0):
        var screen_pos = get_viewport().get_mouse_position()
        var world_pos = get_global_mouse_position()
        aim_dir = (world_pos - global_position).normalized()
        _update_attack_area_rotation()
        _update_sprite_direction(aim_dir.x)

func _handle_attack(delta: float) -> void:
    if (Input.is_action_just_pressed("attack") or 
        Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or 
        Input.is_touchscreen_button_pressed(1) or  # Assuming button 1 is attack
        Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down") != Vector2.ZERO) and attack_cooldown <= 0:
        perform_attack()

func perform_attack() -> void:
    attack_cooldown = attack_cooldown_time
    
    # Screen shake effect
    _screen_shake(5.0)
    
    # Attack logic through Area2D
    var bodies = attack_area.get_overlapping_bodies()
    for body in bodies:
        if body.has_method("take_damage"):
            var damage = 2 * GameManager.player_stats.strength  # Base damage
            body.take_damage(damage)
        
        # Destroy walls
        if body.is_in_group("walls"):
            body.queue_free()
            _screen_shake(2.0)  # Extra shake

    # Attack animation (simple tween)
    var tween = create_tween()
    var original_pos = sprite.position
    tween.tween_property(sprite, "position", original_pos + aim_dir * 15.0, 0.08)
    tween.tween_property(sprite, "position", original_pos, 0.08)

func _update_hunger(delta: float) -> void:
    # Apply time dilation to hunger rate (slower time = slower hunger increase)
    var time_dilation = 1.0
    if GameManager.has_node("BuffManager"):
        var buff_manager = GameManager.get_node("BuffManager")
        time_dilation = buff_manager.get_time_dilation()
    
    # Increase hunger over time (affected by time dilation)
    hunger_level = clamp(hunger_level + (hunger_rate / time_dilation) * delta, 0.0, max_hunger)
    hunger_changed.emit(hunger_level / max_hunger)  # Emit normalized value
    
    # Apply hunger effects
    if hunger_level >= max_hunger * 0.8:  # 80% hunger
        # Apply penalty - reduced speed (handled in _handle_movement via buff system)
        pass
    elif hunger_level >= max_hunger:  # Max hunger
        # Take damage over time when starving
        pass

func _update_cooldowns(delta: float) -> void:
    if attack_cooldown > 0:
        attack_cooldown -= delta

func _collect_goat() -> void:
    current_cheese += 1
    cheese_changed.emit(current_cheese)
    
    # Drop cheese item at current position
    var cheese_scene = preload("res://Godot/Scenes/Entities/Items/Cheese.tscn")
    if cheese_scene:
        var cheese = cheese_scene.instantiate()
        cheese.global_position = global_position
        get_parent().add_child(cheese)

func eat_cheese() -> void:
    if current_cheese > 0:
        current_cheese -= 1
        cheese_changed.emit(current_cheese)
        
        # Apply random cheese buff via BuffManager
        if GameManager.has_node("BuffManager"):
            var buff_manager = GameManager.get_node("BuffManager")
            var buff_type = randi() % 3  # 0: SPEED, 1: TIME_SLOW, 2: STRENGTH
            var duration = 5.0 + randf() * 5.0  # 5-10 seconds
            var potency = 1.2 + randf() * 0.8   # 1.2-2.0 multiplier
            
            match buff_type:
                0:  # SPEED
                    buff_manager.add_speed_buff(duration, potency)
                1:  # TIME_SLOW
                    buff_manager.add_time_slow_buff(duration, potency)
                2:  # STRENGTH
                    buff_manager.add_strength_buff(duration, potency)

func apply_cheese_buff(buff: GoatCheeseResource) -> void:
    # This method is kept for backward compatibility but now uses BuffManager
    if GameManager.has_node("BuffManager"):
        var buff_manager = GameManager.get_node("BuffManager")
        match buff.buff_type:
            0:  # SPEED
                buff_manager.add_speed_buff(buff.duration, buff.potency)
            1:  # TIME_SLOW
                buff_manager.add_time_slow_buff(buff.duration, buff.potency)
            2:  # STRENGTH
                buff_manager.add_strength_buff(buff.duration, buff.potency)
    else:
        # Fallback to original behavior if BuffManager not available
        print("Applied %s buff: %s" % [buff.buff_type, buff.get_buff_description()])

func take_damage(amount: int) -> void:
    GameManager.current_hp -= amount
    GameManager.health_changed.emit(GameManager.current_hp, GameManager.player_stats.max_hp)
    
    if GameManager.current_hp <= 0:
        GameManager.player_died.emit()
        queue_free()

# Helper methods
func _setup_input_mappings() -> void:
    # Ensure mobile-friendly input actions exist
    var actions = ["move_left", "move_right", "move_up", "move_down",
                  "aim_left", "aim_right", "aim_up", "aim_down",
                  "attack", "jump"]
                  
    for action in actions:
        if not InputMap.has_action(action):
            InputMap.add_action(action)

func _update_attack_area_rotation() -> void:
    if attack_area:
        attack_area.rotation = aim_dir.angle()

func _update_sprite_direction(x: float) -> void:
    if x > 0:
        facing_right = true
        sprite.flip_h = false
    elif x < 0:
        facing_right = false
        sprite.flip_h = true

func _screen_shake(intensity: float) -> void:
    if camera:
        var tween = create_tween()
        tween.tween_property(camera, "offset", Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), 0.05)
        tween.tween_property(camera, "offset", Vector2.ZERO, 0.05)

# Buff event handlers
func _on_buff_added(buff_type: String, duration: float) -> void:
    # Optional: Add visual feedback for buff activation
    pass

func _on_buff_removed(buff_type: String) -> void:
    # Optional: Add visual feedback for buff removal
    pass

func _on_buff_stats_changed() -> void:
    # Optional: Update UI or other systems when buff stats change
    pass