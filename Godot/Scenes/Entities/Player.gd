extends CharacterBody2D

signal player_hp_changed(new_hp: int, max_hp: int)
signal goats_stolen(run_goats: int)

@export var move_speed: float = 220.0
@export var max_hp: int = 20
@export var base_scale: Vector2 = Vector2.ONE
@export var cheese_growth_step: float = 0.08
@export var max_growth_scale: float = 2.0

@onready var body_sprite: Sprite2D = %BodySprite
@onready var interact_area: Area2D = %InteractArea

var current_hp: int = 20
var goats_in_run: int = 0

func _ready() -> void:
	current_hp = max_hp
	player_hp_changed.emit(current_hp, max_hp)
	EventBus.player_health_changed.emit(current_hp, max_hp)
	interact_area.body_entered.connect(_on_interact_body_entered)

func _physics_process(_delta: float) -> void:
	var input_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_vector * move_speed
	move_and_slide()

func _on_interact_body_entered(body: Node) -> void:
	if body.is_in_group("cheese"):
		_eat_cheese(body)
	elif body.is_in_group("goat"):
		_steal_goat(body)

func _eat_cheese(cheese: Node) -> void:
	var target_scale_value: float = min(scale.x + cheese_growth_step, max_growth_scale)
	var target_scale: Vector2 = Vector2.ONE * target_scale_value
	var grow_tween: Tween = create_tween()
	grow_tween.tween_property(self, "scale", target_scale, 0.15)
	if is_instance_valid(cheese):
		cheese.queue_free()

func _steal_goat(goat: Node) -> void:
	goats_in_run += 1
	SaveManager.add_goats(1)
	SaveManager.save_progress()
	goats_stolen.emit(goats_in_run)
	EventBus.goat_collected.emit(SaveManager.goats_collected)
	if is_instance_valid(goat):
		goat.queue_free()

func apply_damage(amount: int) -> void:
	current_hp = maxi(current_hp - amount, 0)
	player_hp_changed.emit(current_hp, max_hp)
	EventBus.player_health_changed.emit(current_hp, max_hp)
	if current_hp == 0:
		queue_free()
