extends Node

# Ссылки на сцены сущностей
const ENEMY_PEASANT_SCENE = preload("res://Godot/Scenes/Entities/Enemies/Peasant.tscn")
const ENEMY_METALIST_SCENE = preload("res://Godot/Scenes/Entities/Enemies/Metalist.tscn")
const ENEMY_MAGE_SCENE = preload("res://Godot/Scenes/Entities/Enemies/Mage.tscn")
const ENEMY_THIEF_SCENE = preload("res://Godot/Scenes/Entities/Enemies/Thief.tscn")
const ENEMY_BOSS_SCENE = preload("res://Godot/Scenes/Entities/Enemies/BossHead.tscn")
const ITEM_GOAT_SCENE = preload("res://Godot/Scenes/Entities/Items/Goat.tscn")
const ITEM_CHEESE_SCENE = preload("res://Godot/Scenes/Entities/Items/Cheese.tscn")
const PORTAL_SCENE = preload("res://Godot/Scenes/Entities/Items/Portal.tscn")
const SHRINE_SCENE = preload("res://Godot/Scenes/Entities/Items/UpgradeShrine.tscn")
const LEVEL_SELECT_SHRINE_SCENE = preload("res://Godot/Scenes/Entities/Items/LevelSelectShrine.tscn")
const MERCHANT_SCENE = preload("res://Godot/Scenes/Entities/Items/Merchant.tscn")
const QUEST_BOARD_SCENE = preload("res://Godot/Scenes/Entities/Items/QuestBoard.tscn")
const ENEMY_KNIGHT_SCENE = preload("res://Godot/Scenes/Entities/Enemies/Knight.tscn")
const ENEMY_ARCHER_SCENE = preload("res://Godot/Scenes/Entities/Enemies/Archer.tscn")
const SECRET_WALL_SCENE = preload("res://Godot/Scenes/Entities/Items/SecretWall.tscn")
const PROP_SCENE = preload("res://Godot/Scenes/Entities/Items/Prop.tscn")

# Ссылки на узлы уровня
@export var tile_map: TileMap
@export var entities_container: Node2D
@export var player: CharacterBody2D

# Константы тайлов (ID в TileSet)
const LAYER_GROUND = 0
const LAYER_WALLS = 1
const TILE_GROUND = Vector2i(0, 0)
const TILE_WALL = Vector2i(1, 0)
const TILE_OBSTACLE = Vector2i(2, 0)
const DEFAULT_TILE_SIZE: float = 64.0

func _get_tile_size() -> float:
	if tile_map != null and tile_map.tile_set != null:
		return float(tile_map.tile_set.tile_size.x)
	return DEFAULT_TILE_SIZE

func _paint_cell(layer: int, coords: Vector2i, atlas_coords: Vector2i) -> void:
	if tile_map == null or tile_map.tile_set == null:
		return
	tile_map.set_cell(layer, coords, 0, atlas_coords)

func generate_level(is_hub: bool) -> void:
	_clear_level()
	
	if is_hub:
		_generate_hub()
	else:
		_generate_dungeon()

func _spawn_prop(pos: Vector2, emoji: String, is_solid: bool = true, is_destructible: bool = true) -> void:
	var prop = PROP_SCENE.instantiate()
	prop.position = pos
	prop.emoji = emoji
	prop.is_solid = is_solid
	prop.is_destructible = is_destructible
	entities_container.add_child(prop)

func _clear_level() -> void:
	if tile_map:
		tile_map.clear()
	for child in entities_container.get_children():
		child.queue_free()

func _generate_hub() -> void:
	print("Generating Hub...")
	var tile_size: float = _get_tile_size()
	player.position = Vector2(10, 10) * tile_size
	
	# Генерация пола и стен
	for x in range(24):
		for y in range(20):
			_paint_cell(LAYER_GROUND, Vector2i(x, y), TILE_GROUND)
			
			if x == 0 or x == 23 or y == 0 or y == 19:
				_paint_cell(LAYER_WALLS, Vector2i(x, y), TILE_WALL)
	
	# Река и мост (визуализация)
	for x in range(1, 23):
		for y in range(1, 4):
			if y == 2 and x >= 8 and x <= 14:
				# Мост над рекой (проходимый)
				_spawn_prop(Vector2(x, y) * tile_size, "🌉", false, false)
			else:
				# Река непроходима
				_spawn_prop(Vector2(x, y) * tile_size, "🌊", true, false)
		
	# Опоры моста
	_spawn_prop(Vector2(8, 1) * tile_size, "🗿", true, false)
	_spawn_prop(Vector2(14, 1) * tile_size, "🗿", true, false)
	_spawn_prop(Vector2(8, 3) * tile_size, "🗿", true, false)
	_spawn_prop(Vector2(14, 3) * tile_size, "🗿", true, false)
	
	# Троллье логово (кровать, костер, сундук)
	_spawn_prop(Vector2(3, 16) * tile_size, "🛏️", false, false)
	_spawn_prop(Vector2(4, 15) * tile_size, "🔥", true, false)
	_spawn_prop(Vector2(2, 15) * tile_size, "📦", true, true)
	_spawn_prop(Vector2(2, 17) * tile_size, "🪵", true, true)
	
	# Загон для коз
	for x in range(16, 22):
		for y in range(12, 18):
			if x == 16 or x == 21 or y == 12 or y == 17:
				if x != 16 or y != 15: # Ворота
					_spawn_prop(Vector2(x, y) * tile_size, "🪵", true, false)
	
	# Визуализация коз
	var display_goats = min(GameManager.goats, 10)
	for i in range(display_goats):
		var goat = ITEM_GOAT_SCENE.instantiate()
		goat.position = Vector2(17 + randf() * 3.0, 13 + randf() * 3.0) * tile_size
		entities_container.add_child(goat)
		
	# Upgrade Shrines
	var shrine_hp = SHRINE_SCENE.instantiate()
	shrine_hp.position = Vector2(5, 8) * tile_size
	shrine_hp.cost = 5
	shrine_hp.upgrade_type = "max_hp"
	shrine_hp.value = 5.0
	entities_container.add_child(shrine_hp)

	var shrine_str = SHRINE_SCENE.instantiate()
	shrine_str.position = Vector2(9, 8) * tile_size
	shrine_str.cost = 10
	shrine_str.upgrade_type = "strength"
	shrine_str.value = 0.2
	entities_container.add_child(shrine_str)

	# Merchant
	var merchant = MERCHANT_SCENE.instantiate()
	merchant.position = Vector2(14, 7) * tile_size
	entities_container.add_child(merchant)

	# Quest Board
	var quest_board = QUEST_BOARD_SCENE.instantiate()
	quest_board.position = Vector2(18, 8) * tile_size
	entities_container.add_child(quest_board)

	var level_select_shrine = LEVEL_SELECT_SHRINE_SCENE.instantiate()
	level_select_shrine.position = Vector2(12, 8) * tile_size
	entities_container.add_child(level_select_shrine)
		
	# Портал
	var portal = PORTAL_SCENE.instantiate()
	portal.position = Vector2(12, 16) * tile_size
	entities_container.add_child(portal)

func _generate_dungeon() -> void:
	print("Generating Dungeon Level ", GameManager.current_stage)
	var room_size: int = 40
	var tile_size: float = _get_tile_size()
	
	# Генерация стен и препятствий
	for x in range(-1, room_size + 1):
		for y in range(-1, room_size + 1):
			_paint_cell(LAYER_GROUND, Vector2i(x, y), TILE_GROUND)
			
			if x == -1 or x == room_size or y == -1 or y == room_size:
				_paint_cell(LAYER_WALLS, Vector2i(x, y), TILE_WALL)
			elif x % 5 == 0 and y % 5 == 0 and x > 0 and y > 0 and x < room_size and y < room_size:
				# Колонны
				_paint_cell(LAYER_WALLS, Vector2i(x, y), TILE_WALL)
				_spawn_prop(Vector2(x, y) * tile_size, "🕯️", false, false) # Факел на колонне
			elif randf() < 0.06:
				if randf() < 0.4:
					_paint_cell(LAYER_WALLS, Vector2i(x, y), TILE_OBSTACLE)
				else:
					var props = ["📦", "🛢️", "🏺", "🪵", "🗿", "🕸️", "🦴", "🍄"]
					var prop_emoji = props[randi() % props.size()]
					var is_solid = prop_emoji not in ["🕸️", "🦴", "🍄"]
					var is_destructible = prop_emoji != "🗿"
					_spawn_prop(Vector2(x, y) * tile_size, prop_emoji, is_solid, is_destructible)
	
	# Добавим несколько случайных внутренних стен (перегородок)
	for i in range(5):
		var start_x = randi_range(2, room_size - 8)
		var start_y = randi_range(2, room_size - 8)
		var length = randi_range(3, 8)
		var is_horizontal = randf() > 0.5
		
		for j in range(length):
			var wx = start_x + (j if is_horizontal else 0)
			var wy = start_y + (0 if is_horizontal else j)
			_paint_cell(LAYER_WALLS, Vector2i(wx, wy), TILE_WALL)
			
			# Иногда ставим факел на стену
			if randf() < 0.2:
				_spawn_prop(Vector2(wx, wy) * tile_size, "🕯️", false, false)
	
	# Гарантированный путь
	_ensure_path(Vector2i(2, 2), Vector2i(room_size - 2, room_size - 2))
	
	# Секретная комната
	var secret_x = room_size + 2
	var secret_y = 5
	for x in range(room_size, room_size + 5):
		for y in range(2, 8):
			if x == room_size and y == 5:
				# Секретная стена (проходимая)
				var secret_wall = SECRET_WALL_SCENE.instantiate()
				secret_wall.position = Vector2(x, y) * tile_size
				entities_container.add_child(secret_wall)
			elif x == room_size or x == room_size + 4 or y == 2 or y == 7:
				_paint_cell(LAYER_WALLS, Vector2i(x, y), TILE_WALL)
			else:
				_paint_cell(LAYER_GROUND, Vector2i(x, y), TILE_GROUND)
				
	# Сыр в секретной комнате
	var cheese = ITEM_CHEESE_SCENE.instantiate()
	cheese.position = Vector2(secret_x, secret_y) * tile_size
	entities_container.add_child(cheese)
	
	# Сброс позиции игрока
	player.position = Vector2(2, 2) * tile_size
	
	# Враги
	var enemy_count = 5 + GameManager.current_stage * 2
	for i in range(enemy_count):
		var enemy_roll: float = randf()
		var enemy_scene: PackedScene = ENEMY_PEASANT_SCENE
		
		if GameManager.current_stage > 1:
			if enemy_roll > 0.85:
				enemy_scene = ENEMY_METALIST_SCENE
			elif enemy_roll > 0.7:
				enemy_scene = ENEMY_KNIGHT_SCENE
			elif enemy_roll > 0.55:
				enemy_scene = ENEMY_ARCHER_SCENE
			elif enemy_roll > 0.4:
				enemy_scene = ENEMY_MAGE_SCENE
			elif enemy_roll > 0.25:
				enemy_scene = ENEMY_THIEF_SCENE
				
		var enemy = enemy_scene.instantiate()
		enemy.position = Vector2(randf_range(2, room_size - 2), randf_range(2, room_size - 2)) * tile_size
		entities_container.add_child(enemy)
	
	# Boss Heads (Every 3rd level)
	if GameManager.current_stage % 3 == 0:
		for i in range(3):
			var boss = ENEMY_BOSS_SCENE.instantiate()
			boss.position = Vector2(room_size - 5, 5 + i * 5) * tile_size
			entities_container.add_child(boss)
		
		var hud = get_tree().current_scene.get_node_or_null("CanvasLayer/HUD")
		if hud and hud.has_method("show_message"):
			hud.show_message("BOSS BATTLE: THE THREE HEADS")
	
	# Козы
	for i in range(8):
		var goat = ITEM_GOAT_SCENE.instantiate()
		goat.position = Vector2(randf_range(2, room_size - 2), randf_range(2, room_size - 2)) * tile_size
		entities_container.add_child(goat)
		
	# Портал
	var portal = PORTAL_SCENE.instantiate()
	portal.position = Vector2(room_size - 2, room_size - 2) * tile_size
	entities_container.add_child(portal)

func _ensure_path(start: Vector2i, end: Vector2i) -> void:
	var current = start
	var safety: int = 0
	
	while current != end and safety < 1000:
		safety += 1
		
		# Убираем стену
		if tile_map != null:
			tile_map.set_cell(LAYER_WALLS, current, -1) # -1 удаляет тайл
		_clear_props_at(current * _get_tile_size())
		
		# Двигаемся к цели
		if current.x < end.x: current.x += 1
		elif current.x > end.x: current.x -= 1
		elif current.y < end.y: current.y += 1
		elif current.y > end.y: current.y -= 1
		
		# Расширяем путь (убираем соседа)
		if tile_map != null:
			tile_map.set_cell(LAYER_WALLS, Vector2i(current.x + 1, current.y), -1)
		_clear_props_at(Vector2(current.x + 1, current.y) * _get_tile_size())

func _clear_props_at(pos: Vector2) -> void:
	for child in entities_container.get_children():
		if child.is_in_group("props") and child.position.distance_to(pos) < 10.0:
			child.queue_free()
