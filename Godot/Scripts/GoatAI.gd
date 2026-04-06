# Scripts/GoatAI.gd
extends Node2D

# AI Parameters
@export var wander_speed: float = 50.0
@export var wander_timer: float = 2.0
@export var detection_radius: float = 150.0
@export var flee_speed: float = 150.0
@export var flee_duration: float = 3.0

# State
var state: String = "wander"  # wander, flee
var state_timer: float = 0.0
var wander_direction: Vector2 = Vector2.ZERO
var flee_direction: Vector2 = Vector2.ZERO

# References
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var visibility_notifier: VisibleOnScreenNotifier2D = $VisibleOnScreenNotifier2D

func _ready() -> void:
    randomize()
    _set_random_wander_direction()
    
    # Connect visibility notifier for culling
    if visibility_notifier:
        visibility_notifier.screen_exited.connect(_on_screen_exited)
        visibility_notifier.screen_entered.connect(_on_screen_entered)

func _physics_process(delta: float) -> void:
    _update_state_timer(delta)
    
    match state:
        "wander":
            _wander(delta)
        "flee":
            _flee(delta)
        "dead":
            pass  # Handled by animation or cleanup

func _update_state_timer(delta: float) -> void:
    if state_timer > 0:
        state_timer -= delta
        if state_timer <= 0:
            _change_state()

func _change_state() -> void:
    match state:
        "wander":
            state = "flee"
            state_timer = flee_duration
            _set_flee_direction()
        "flee":
            state = "wander"
            state_timer = wander_timer
            _set_random_wander_direction()

func _wander(delta: float) -> void:
    var velocity = wander_direction * wander_speed
    velocity = velocity.move_toward(Vector2.ZERO, 10.0 * delta)  # Add some drift
    if velocity.length() < 10.0:
        _set_random_wander_direction()
        velocity = wander_direction * wander_speed
    
    # Simple movement without CharacterBody2D
    global_position += velocity * delta
    
    # Update sprite direction
    if velocity.x > 0:
        sprite.flip_h = false
    elif velocity.x < 0:
        sprite.flip_h = true

func _flee(delta: float) -> void:
    var velocity = flee_direction * flee_speed
    global_position += velocity * delta
    
    # Update sprite direction
    if velocity.x > 0:
        sprite.flip_h = false
    elif velocity.x < 0:
        sprite.flip_h = true

func _set_random_wander_direction() -> void:
    wander_direction = Vector2(randf() * 2 - 1, randf() * 2 - 1).normalized()

func _set_flee_direction() -> void:
    # Flee away from player
    var player_pos = GameManager.player_position if GameManager.has_singleton("player_position") else Vector2.ZERO
    if player_pos != Vector2.ZERO:
        flee_direction = (global_position - player_pos).normalized()
    else:
        flee_direction = Vector2(randf() * 2 - 1, randf() * 2 - 1).normalized()

func _detect_player() -> bool:
    var player_pos = GameManager.player_position if GameManager.has_singleton("player_position") else Vector2.ZERO
    if player_pos == Vector2.ZERO:
        return false
    
    var distance_to_player = global_position.distance_to(player_pos)
    return distance_to_player < detection_radius

func _on_body_entered(body: Node2D) -> void:
    if body.is_in_group("player") and state == "wander":
        # Player touched goat - collect it
        _collect_goat(body)

func _collect_goat(player: Node2D) -> void:
    # Notify player to collect
    if player.has_method("_collect_goat"):
        player._collect_goat()
    
    # Play collection effect
    _play_collect_effect()
    
    # Remove goat
    queue_free()

func _play_collect_effect() -> void:
    # Simple scale tween effect
    var tween = create_tween()
    tween.tween_property(sprite, "scale", Vector2.ZERO, 0.2)
    tween.tween_callback(queue_free)

func _on_screen_exited() -> void:
    # Disable processing when off-screen for performance
    set_process(false)
    set_physics_process(false)

func _on_screen_entered() -> void:
    # Enable processing when on-screen
    set_process(true)
    set_physics_process(true)

# For compatibility with existing Item-based goat
func _collect(player: Node2D) -> void:
    _collect_goat(player)