extends CharacterBody2D

@export var move_speed: float = 160.0
@export var contact_damage: int = 1
@export var detection_radius: float = 320.0

@onready var body_sprite: Sprite2D = %BodySprite

var player_ref: CharacterBody2D = null

func _ready() -> void:
	player_ref = get_tree().get_first_node_in_group("player") as CharacterBody2D

func _physics_process(_delta: float) -> void:
	if player_ref == null or is_instance_valid(player_ref) == false:
		player_ref = get_tree().get_first_node_in_group("player") as CharacterBody2D
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var to_player: Vector2 = player_ref.global_position - global_position
	if to_player.length() > detection_radius:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	velocity = to_player.normalized() * move_speed
	move_and_slide()

	if global_position.distance_to(player_ref.global_position) < 26.0:
		if player_ref.has_method("apply_damage"):
			player_ref.apply_damage(contact_damage)
