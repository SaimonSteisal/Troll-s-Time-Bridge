extends CharacterBody2D

signal health_changed(new_hp: int, max_hp: int)

# Характеристики
@export var speed_base: float = 300.0
@export var attack_cooldown_time: float = 0.4

# Состояние
var attack_cooldown: float = 0.0
var facing_right: bool = true

# Ссылки на узлы
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var camera: Camera2D = $Camera2D

func _ready():
	# Инициализация из глобального состояния
	scale = Vector2.ONE * GameManager.player_stats.min_size
	# Подписка на изменение сыра для роста
	GameManager.cheese_changed.connect(_on_cheese_collected)
	
	# Настройка камеры
	camera.make_current()

func _physics_process(delta: float):
	_handle_movement(delta)
	_handle_attack(delta)
	_update_cooldowns(delta)

func _handle_movement(_delta: float):
	# Получаем вектор ввода (поддерживает и клавиатуру, и геймпад, и виртуальный джойстик)
	# В Project Settings -> Input Map нужно настроить: move_left, move_right, move_up, move_down
	var input_dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	
	# Скорость зависит от размера (чем больше, тем медленнее)
	# scale.x - текущий масштаб
	var current_speed = speed_base * (1.5 - (scale.x * 0.1)) 
	
	velocity = input_dir * current_speed
	move_and_slide()
	
	# Обновление направления спрайта
	if input_dir.x > 0:
		facing_right = true
		sprite.flip_h = false
	elif input_dir.x < 0:
		facing_right = false
		sprite.flip_h = true

func _handle_attack(_delta: float):
	if Input.is_action_just_pressed("attack") and attack_cooldown <= 0:
		perform_attack()

func perform_attack():
	attack_cooldown = attack_cooldown_time
	
	# Визуальный эффект (Тряска экрана)
	_screen_shake(5.0 * scale.x)
	
	# Логика удара через Area2D
	var bodies = attack_area.get_overlapping_bodies()
	for body in bodies:
		if body.has_method("take_damage"):
			# Урон зависит от размера и силы
			var damage = 2 * scale.x * GameManager.player_stats.strength
			body.take_damage(damage)
		
		# Разрушение стен
		if body.is_in_group("walls"):
			body.queue_free()
			_screen_shake(2.0) # Доп тряска

	# Анимация атаки (можно через AnimationPlayer, здесь упрощенно твином)
	var tween = create_tween()
	var original_pos = sprite.position
	var lung_dir = 1 if facing_right else -1
	tween.tween_property(sprite, "position:x", original_pos.x + 20 * lung_dir, 0.1)
	tween.tween_property(sprite, "position:x", original_pos.x, 0.1)

func _update_cooldowns(delta: float):
	if attack_cooldown > 0:
		attack_cooldown -= delta

# --- Система Роста (Task 3) ---

func _on_cheese_collected(_new_amount: int):
	# Логика роста: каждые 5 сыров +0.1 к размеру
	var target_scale = min(GameManager.player_stats.max_size, scale.x + 0.1)
	
	if scale.x != target_scale:
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_ELASTIC)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "scale", Vector2.ONE * target_scale, 0.5)

# --- Утилиты ---

func _screen_shake(intensity: float):
	# Простая реализация тряски камеры
	var tween = create_tween()
	tween.tween_property(camera, "offset", Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), 0.05)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.05)

func take_damage(amount: int):
	GameManager.current_hp -= amount
	health_changed.emit(GameManager.current_hp, GameManager.player_stats.max_hp)
	
	# Уменьшение размера при получении урона (как в оригинале)
	if amount >= 2 and scale.x > GameManager.player_stats.min_size:
		var target_scale = max(GameManager.player_stats.min_size, scale.x - 0.5)
		var tween = create_tween()
		tween.tween_property(self, "scale", Vector2.ONE * target_scale, 0.2)
	
	if GameManager.current_hp <= 0:
		GameManager.player_died.emit()
		queue_free() # Или логика Game Over
