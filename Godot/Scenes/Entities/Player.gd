extends CharacterBody2D

signal health_changed(new_hp: int, max_hp: int)

# Характеристики
@export var speed_base: float = 300.0
@export var attack_cooldown_time: float = 0.4

# Состояние
var attack_cooldown: float = 0.0
var size_change_cooldown: float = 0.0
const SIZE_CHANGE_COOLDOWN_TIME: float = 1.0
var facing_right: bool = true
var aim_dir: Vector2 = Vector2.RIGHT

# Ссылки на узлы
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var camera: Camera2D = $Camera2D

@export var placeholder_emoji: String = "🐭"
@export var emoji_marker_offset: Vector2 = Vector2(-24.0, -52.0)


func _ready() -> void:
	# Инициализация из глобального состояния
	scale = Vector2.ONE
	health_changed.emit(GameManager.current_hp, GameManager.player_stats.max_hp)

	# Настройка ввода для способностей
	if not InputMap.has_action("grow"):
		InputMap.add_action("grow")
		var ev: InputEventKey = InputEventKey.new()
		ev.keycode = KEY_E
		InputMap.action_add_event("grow", ev)
	if not InputMap.has_action("shrink"):
		InputMap.add_action("shrink")
		var ev: InputEventKey = InputEventKey.new()
		ev.keycode = KEY_Q
		InputMap.action_add_event("shrink", ev)
	if not InputMap.has_action("interact"):
		InputMap.add_action("interact")
		var interact_event: InputEventKey = InputEventKey.new()
		interact_event.keycode = KEY_F
		InputMap.action_add_event("interact", interact_event)

	# Настройка камеры
	camera.make_current()
	EntityMarker.attach(self, placeholder_emoji, emoji_marker_offset, 28)


func _physics_process(delta: float) -> void:
	_handle_movement(delta)
	_handle_attack(delta)
	_handle_abilities(delta)
	_update_cooldowns(delta)


func _handle_movement(_delta: float) -> void:
	# Получаем вектор ввода (поддерживает и клавиатуру, и геймпад, и виртуальный джойстик)
	# В Project Settings -> Input Map нужно настроить: move_left, move_right, move_up, move_down
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var aim_input: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")

	# Скорость зависит от размера (чем больше, тем медленнее)
	# scale.x - текущий масштаб
	var current_speed: float = speed_base * (1.5 - (scale.x * 0.1))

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
		var mouse_pos: Vector2 = get_global_mouse_position()
		aim_dir = (mouse_pos - global_position).normalized()
		attack_area.rotation = aim_dir.angle()
		if aim_dir.x > 0:
			facing_right = true
			sprite.flip_h = false
		elif aim_dir.x < 0:
			facing_right = false
			sprite.flip_h = true


func _handle_attack(_delta: float) -> void:
	if (
		(
			Input.is_action_just_pressed("attack")
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			or Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down") != Vector2.ZERO
		)
		and attack_cooldown <= 0
	):
		perform_attack()


func perform_attack() -> void:
	attack_cooldown = attack_cooldown_time

	# Визуальный эффект (Тряска экрана)
	_screen_shake(5.0 * scale.x)

	# Логика удара через Area2D
	var bodies: Array[Node2D] = attack_area.get_overlapping_bodies()
	for body in bodies:
		if body.has_method("take_damage"):
			# Урон зависит от размера и силы
			var damage: int = int(round(2.0 * scale.x * GameManager.player_stats.strength))
			body.take_damage(damage)

		# Разрушение стен
		if body.is_in_group("walls"):
			body.queue_free()
			_screen_shake(2.0)  # Доп тряска

	# Анимация атаки (можно через AnimationPlayer, здесь упрощенно твином)
	var tween: Tween = create_tween()
	var original_pos: Vector2 = sprite.position
	tween.tween_property(sprite, "position", original_pos + aim_dir * 20.0, 0.1)
	tween.tween_property(sprite, "position", original_pos, 0.1)


func _update_cooldowns(delta: float) -> void:
	if attack_cooldown > 0:
		attack_cooldown -= delta
	if size_change_cooldown > 0:
		size_change_cooldown -= delta


func _handle_abilities(_delta: float) -> void:
	if size_change_cooldown <= 0:
		if Input.is_action_just_pressed("grow"):
			if (
				GameManager.current_cheese >= 1
				and scale.x < GameManager.player_stats.max_size - 0.01
			):
				GameManager.current_cheese -= 1
				_change_size(0.5)
				size_change_cooldown = SIZE_CHANGE_COOLDOWN_TIME
		elif Input.is_action_just_pressed("shrink"):
			if scale.x > GameManager.player_stats.min_size + 0.01:
				_change_size(-0.5)
				size_change_cooldown = SIZE_CHANGE_COOLDOWN_TIME


# --- Система Роста (Task 3) ---


func _change_size(amount: float) -> void:
	var target_scale: float = clampf(
		scale.x + amount, GameManager.player_stats.min_size, GameManager.player_stats.max_size
	)

	if scale.x != target_scale:
		var tween: Tween = create_tween()
		tween.set_trans(Tween.TRANS_ELASTIC)
		tween.set_ease(Tween.EASE_OUT)
		# Масштабирование самого узла (self.scale) автоматически и пропорционально
		# увеличивает дочерние CollisionShape2D и AttackArea (Area2D).
		tween.tween_property(self, "scale", Vector2.ONE * target_scale, 0.5)

		if amount > 0:
			_play_growth_effect()
		else:
			_play_shrink_effect()


func _play_shrink_effect() -> void:
	# Визуальный эффект 1: Вспышка (Flash)
	var flash_tween: Tween = create_tween()
	sprite.modulate = Color(0.5, 0.5, 1.5, 1.0)  # Делаем спрайт синеватым
	flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)

	# Звуковой эффект
	_play_synth_tone(720.0, 0.12, 0.22)


func _play_growth_effect() -> void:
	# Визуальный эффект 1: Вспышка (Flash)
	var flash_tween: Tween = create_tween()
	sprite.modulate = Color(1.5, 1.5, 1.5, 1.0)  # Делаем спрайт ярче
	flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)

	# Визуальный эффект 2: Расширяющееся кольцо (аура роста)
	var aura: Sprite2D = Sprite2D.new()
	aura.texture = sprite.texture
	aura.hframes = sprite.hframes
	aura.vframes = sprite.vframes
	aura.frame = sprite.frame
	aura.modulate = Color(0.4, 1.0, 0.4, 0.6)  # Зеленоватый оттенок
	aura.show_behind_parent = true
	add_child(aura)

	var aura_tween: Tween = create_tween()
	aura_tween.tween_property(aura, "scale", Vector2.ONE * 2.0, 0.4)
	aura_tween.parallel().tween_property(aura, "modulate", Color(0.4, 1.0, 0.4, 0.0), 0.4)
	aura_tween.tween_callback(aura.queue_free)

	# Звуковой эффект
	var growth_pitch: float = lerpf(
		660.0, 360.0, clampf(scale.x / max(1.0, GameManager.player_stats.max_size), 0.0, 1.0)
	)
	_play_synth_tone(growth_pitch, 0.18, 0.18)


func _play_synth_tone(frequency: float, duration: float, volume: float) -> void:
	var audio_stream: AudioStreamGenerator = AudioStreamGenerator.new()
	audio_stream.mix_rate = 22050.0
	audio_stream.buffer_length = maxf(duration, 0.1)

	var audio_player: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	audio_player.stream = audio_stream
	audio_player.volume_db = linear_to_db(clampf(volume, 0.01, 1.0))
	add_child(audio_player)
	audio_player.play()

	var playback: AudioStreamGeneratorPlayback = (
		audio_player.get_stream_playback() as AudioStreamGeneratorPlayback
	)
	if playback == null:
		audio_player.queue_free()
		return

	var total_frames: int = int(audio_stream.mix_rate * duration)
	for frame in range(total_frames):
		var progress: float = float(frame) / maxf(1.0, float(total_frames - 1))
		var envelope: float = sin(progress * PI)
		var sample_value: float = sin(TAU * frequency * progress * duration) * envelope
		playback.push_frame(Vector2.ONE * sample_value)

	get_tree().create_timer(duration + 0.1).timeout.connect(audio_player.queue_free)


# --- Утилиты ---


func _screen_shake(intensity: float) -> void:
	# Простая реализация тряски камеры
	var tween: Tween = create_tween()
	tween.tween_property(
		camera,
		"offset",
		Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)),
		0.05
	)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.05)


func take_damage(amount: int) -> void:
	GameManager.current_hp -= amount
	health_changed.emit(GameManager.current_hp, GameManager.player_stats.max_hp)
	GameManager.health_changed.emit(GameManager.current_hp, GameManager.player_stats.max_hp)

	# Уменьшение размера при получении урона (как в оригинале)
	if amount >= 2 and scale.x > GameManager.player_stats.min_size:
		var target_scale: float = maxf(GameManager.player_stats.min_size, scale.x - 0.5)
		var tween: Tween = create_tween()
		tween.tween_property(self, "scale", Vector2.ONE * target_scale, 0.2)

	if GameManager.current_hp <= 0:
		GameManager.player_died.emit()
		queue_free()  # Или логика Game Over
