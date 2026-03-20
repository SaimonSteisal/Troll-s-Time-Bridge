extends CharacterBody2D

signal health_changed(new_hp: int, max_hp: int)

# Характеристики
@export var speed_base: float = 300.0
@export var attack_cooldown_time: float = 0.4

# Состояние
var attack_cooldown: float = 0.0
var facing_right: bool = true
var aim_dir: Vector2 = Vector2.RIGHT

# Ссылки на узлы
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var camera: Camera2D = $Camera2D

func _ready():
	# Инициализация из глобального состояния
	scale = Vector2.ONE * float(GameManager.player_stats["min_size"])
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
	var aim_input = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	
	# Скорость зависит от размера (чем больше, тем медленнее)
	# scale.x - текущий масштаб
	var current_speed = speed_base * (1.5 - (scale.x * 0.1)) 
	
	velocity = input_dir * current_speed
	move_and_slide()
	
	if aim_input != Vector2.ZERO:
		aim_dir = aim_input.normalized()
		attack_area.rotation = aim_dir.angle()
		if aim_dir.x > 0:
			facing_right = true
			sprite.flip_h = false
		elif aim_dir.x < 0:
			facing_right = false
			sprite.flip_h = true
	elif input_dir != Vector2.ZERO:
		aim_dir = input_dir.normalized()
		# Поворачиваем зону атаки в сторону движения
		attack_area.rotation = aim_dir.angle()
		# Обновление направления спрайта
		if input_dir.x > 0:
			facing_right = true
			sprite.flip_h = false
		elif input_dir.x < 0:
			facing_right = false
			sprite.flip_h = true
			
	# Mouse aiming
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mouse_pos = get_global_mouse_position()
		aim_dir = (mouse_pos - global_position).normalized()
		attack_area.rotation = aim_dir.angle()
		if aim_dir.x > 0:
			facing_right = true
			sprite.flip_h = false
		elif aim_dir.x < 0:
			facing_right = false
			sprite.flip_h = true

func _handle_attack(_delta: float):
	if (Input.is_action_just_pressed("attack") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down") != Vector2.ZERO) and attack_cooldown <= 0:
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
			var damage: int = int(round(2.0 * scale.x * float(GameManager.player_stats["strength"])))
			body.take_damage(damage)
		
		# Разрушение стен
		if body.is_in_group("walls"):
			body.queue_free()
			_screen_shake(2.0) # Доп тряска

	# Анимация атаки (можно через AnimationPlayer, здесь упрощенно твином)
	var tween = create_tween()
	var original_pos = sprite.position
	tween.tween_property(sprite, "position", original_pos + aim_dir * 20.0, 0.1)
	tween.tween_property(sprite, "position", original_pos, 0.1)

func _update_cooldowns(delta: float):
	if attack_cooldown > 0:
		attack_cooldown -= delta

# --- Система Роста (Task 3) ---

func _on_cheese_collected(_new_amount: int):
	# Логика роста: каждые 5 сыров +0.1 к размеру
	var target_scale = min(float(GameManager.player_stats["max_size"]), scale.x + 0.1)
	
	if scale.x != target_scale:
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_ELASTIC)
		tween.set_ease(Tween.EASE_OUT)
		# Масштабирование самого узла (self.scale) автоматически и пропорционально 
		# увеличивает дочерние CollisionShape2D и AttackArea (Area2D).
		tween.tween_property(self, "scale", Vector2.ONE * target_scale, 0.5)
		
		_play_growth_effect()

func _play_growth_effect():
	# Визуальный эффект 1: Вспышка (Flash)
	var flash_tween = create_tween()
	sprite.modulate = Color(1.5, 1.5, 1.5, 1.0) # Делаем спрайт ярче
	flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)
	
	# Визуальный эффект 2: Расширяющееся кольцо (аура роста)
	var aura = Sprite2D.new()
	aura.texture = sprite.texture
	aura.hframes = sprite.hframes
	aura.vframes = sprite.vframes
	aura.frame = sprite.frame
	aura.modulate = Color(0.4, 1.0, 0.4, 0.6) # Зеленоватый оттенок
	aura.show_behind_parent = true
	add_child(aura)
	
	var aura_tween = create_tween()
	aura_tween.tween_property(aura, "scale", Vector2.ONE * 2.0, 0.4)
	aura_tween.parallel().tween_property(aura, "modulate", Color(0.4, 1.0, 0.4, 0.0), 0.4)
	aura_tween.tween_callback(aura.queue_free)
	
	# Звуковой эффект
	var audio = AudioStreamPlayer2D.new()
	# В полноценной игре здесь нужно назначить звук: audio.stream = preload("res://Assets/Sounds/grow.wav")
	# Питч зависит от размера: чем больше тролль, тем ниже звук
	audio.pitch_scale = max(0.5, 1.5 - (scale.x * 0.2)) 
	add_child(audio)
	audio.play()
	
	# Удаляем аудио-узел после завершения (с запасом в 1 секунду)
	get_tree().create_timer(1.0).timeout.connect(audio.queue_free)

# --- Утилиты ---

func _screen_shake(intensity: float):
	# Простая реализация тряски камеры
	var tween = create_tween()
	tween.tween_property(camera, "offset", Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), 0.05)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.05)

func take_damage(amount: int):
	GameManager.current_hp -= amount
	health_changed.emit(GameManager.current_hp, int(GameManager.player_stats["max_hp"]))
	
	# Уменьшение размера при получении урона (как в оригинале)
	if amount >= 2 and scale.x > float(GameManager.player_stats["min_size"]):
		var target_scale = max(float(GameManager.player_stats["min_size"]), scale.x - 0.5)
		var tween = create_tween()
		tween.tween_property(self, "scale", Vector2.ONE * target_scale, 0.2)
	
	if GameManager.current_hp <= 0:
		GameManager.player_died.emit()
		queue_free() # Или логика Game Over
