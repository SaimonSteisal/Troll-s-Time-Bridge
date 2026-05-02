extends CharacterBody2D

signal health_changed(current_health: int, max_health: int)
signal run_goats_changed(run_goats: int)

@export var move_speed: float = 220.0
@export var joy_deadzone: float = 0.18
@export var max_growth_scale: float = 1.8
@export var growth_tween_time: float = 0.18
@export var touch_drag_limit: float = 128.0

@onready var visual_root: Node2D = %VisualRoot
@onready var body_rect: ColorRect = %BodyRect
@onready var collision_shape: CollisionShape2D = %CollisionShape2D
@onready var interact_area: Area2D = %InteractArea
@onready var interact_shape: CollisionShape2D = %InteractShape

var max_health: int = 20
var current_health: int = 20
var cheese_efficiency: float = 1.0
var run_goats: int = 0
var _touch_vector: Vector2 = Vector2.ZERO
var _runtime_loadout_modifiers: Dictionary[String, float] = {}

func _ready() -> void:
	max_health = int(SaveManager.get_upgrade(&"base_health"))
	if max_health <= 0:
		max_health = 20
	cheese_efficiency = float(SaveManager.get_upgrade(&"cheese_efficiency"))
	if cheese_efficiency <= 0.0:
		cheese_efficiency = 0.1
	current_health = max_health
	move_speed = float(SaveManager.get_upgrade(&"move_speed"))
	if move_speed <= 0.0:
		move_speed = 220.0

	_apply_loadout_modifiers()

	health_changed.emit(current_health, max_health)
	EventBus.player_health_changed.emit(current_health, max_health)
	interact_area.body_entered.connect(_on_interact_body_entered)

func _physics_process(_delta: float) -> void:
	var move_input: Vector2 = _resolve_move_input()
	velocity = move_input * move_speed
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		_touch_vector = (drag.relative / touch_drag_limit).clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
	elif event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if not touch.pressed:
			_touch_vector = Vector2.ZERO

func _resolve_move_input() -> Vector2:
	var pad_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down", joy_deadzone)
	if pad_vector.length() > 0.0:
		return pad_vector.normalized()
	if _touch_vector.length() > joy_deadzone:
		return _touch_vector.normalized()
	return Vector2.ZERO

func _on_interact_body_entered(body: Node) -> void:
	if body.is_in_group("cheese"):
		_eat_cheese(body)
	elif body.is_in_group("goat"):
		_steal_goat(body)

func _eat_cheese(cheese: Node) -> void:
	var target_value: float = minf(scale.x + cheese_efficiency * 0.05, max_growth_scale)
	var target_scale: Vector2 = Vector2.ONE * target_value
	var grow_tween: Tween = create_tween()
	grow_tween.tween_property(self, "scale", target_scale, growth_tween_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if is_instance_valid(cheese):
		cheese.queue_free()
	_show_floating_text("+CHEESE", Color(1.0, 0.95, 0.65, 1.0))

func _steal_goat(goat: Node) -> void:
	run_goats += 1
	GameManager.on_goat_collected(1)
	SaveManager.add_total_goats(1)
	SaveManager.save_progress()
	run_goats_changed.emit(run_goats)
	EventBus.goat_collected.emit(int(SaveManager.get_save_data(&"total_goats")))
	_show_floating_text("+GOAT", Color(1.0, 1.0, 1.0, 1.0))
	if is_instance_valid(goat):
		goat.queue_free()

func take_damage(amount: int) -> void:
	current_health = maxi(current_health - maxi(amount, 0), 0)
	health_changed.emit(current_health, max_health)
	EventBus.player_health_changed.emit(current_health, max_health)
	if current_health == 0:
		EventBus.player_died.emit()
		GameManager.return_to_hub_after_death()

func _show_floating_text(message: String, text_color: Color) -> void:
	var label: Label = Label.new()
	label.text = message
	label.modulate = text_color
	label.position = Vector2(-28.0, -42.0)
	add_child(label)
	var tween: Tween = create_tween()
	tween.tween_property(label, "position", label.position + Vector2(0.0, -24.0), 0.45)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.45)
	tween.finished.connect(func() -> void:
		if is_instance_valid(label):
			label.queue_free()
	)

func set_loadout_modifiers(modifiers: Dictionary[String, float]) -> void:
	_runtime_loadout_modifiers = modifiers

func _apply_loadout_modifiers() -> void:
	var modifiers: Dictionary[String, float] = _runtime_loadout_modifiers if not _runtime_loadout_modifiers.is_empty() else GameManager.get_active_loadout_modifiers()
	for key: String in modifiers.keys():
		var value: float = modifiers[key]
		match key:
			"base_health":
				max_health += int(round(value))
				current_health = max_health
			"move_speed":
				move_speed *= 1.0 + value
			"cheese_efficiency":
				cheese_efficiency += value
