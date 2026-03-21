extends Node

# Ссылки на сцены сущностей
const ENEMY_PEASANT_SCENE = preload("res://Godot/Scenes/Entities/Enemies/Peasant.tscn")
const ENEMY_METALIST_SCENE = preload("res://Godot/Scenes/Entities/Enemies/Metalist.tscn")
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

func generate_level(is_hub: bool):
	_clear_level()
	
	if is_hub:
		_generate_hub()
	else:
		_generate_dungeon()

func _clear_level():
	tile_map.clear()
	for child in entities_container.get_children():
		child.queue_free()

func _generate_hub():
	print("Generating Hub...")
	player.position = Vector2(10, 10) * tile_map.tile_set.tile_size.x
	
	# Генерация пола и стен
	for x in range(20):
		for y in range(20):
			tile_map.set_cell(LAYER_GROUND, Vector2i(x, y), 0, TILE_GROUND)
			
			if x == 0 or x == 19 or y == 0 or y == 19:
				tile_map.set_cell(LAYER_WALLS, Vector2i(x, y), 0, TILE_WALL)
	
	# Загон для коз
	for x in range(14, 18):
		for y in range(2, 6):
			if x == 14 or x == 17 or y == 2 or y == 5:
				if x != 15 or y != 5: # Ворота
					tile_map.set_cell(LAYER_WALLS, Vector2i(x, y), 0, TILE_OBSTACLE) # Используем препятствие как забор
	
	# Визуализация коз
	var display_goats = min(GameManager.goats, 10)
	for i in range(display_goats):
		var goat = ITEM_GOAT_SCENE.instantiate()
		goat.position = Vector2(15 + randf() * 1.5, 3 + randf() * 1.5) * tile_map.tile_set.tile_size.x
		entities_container.add_child(goat)
		
	# Upgrade Shrines
	var shrine_hp = SHRINE_SCENE.instantiate()
	shrine_hp.position = Vector2(4, 4) * tile_map.tile_set.tile_size.x
	shrine_hp.cost = 5
	shrine_hp.upgrade_type = "max_hp"
	shrine_hp.value = 5.0
	entities_container.add_child(shrine_hp)

	var shrine_str = SHRINE_SCENE.instantiate()
	shrine_str.position = Vector2(8, 4) * tile_map.tile_set.tile_size.x
	shrine_str.cost = 10
	shrine_str.upgrade_type = "strength"
	shrine_str.value = 0.2
	entities_container.add_child(shrine_str)

	# Merchant
	var merchant = MERCHANT_SCENE.instantiate()
	merchant.position = Vector2(6, 8) * tile_map.tile_set.tile_size.x
	entities_container.add_child(merchant)

	# Quest Board
	var quest_board = QUEST_BOARD_SCENE.instantiate()
	quest_board.position = Vector2(12, 8) * tile_map.tile_set.tile_size.x
	entities_container.add_child(quest_board)
		
	# Портал
	var portal = PORTAL_SCENE.instantiate()
	portal.position = Vector2(10, 15) * tile_map.tile_set.tile_size.x
	entities_container.add_child(portal)

func _generate_dungeon():
	print("Generating Dungeon Level ", GameManager.current_stage)
	var room_size = 40
	var tile_size = tile_map.tile_set.tile_size.x
	
	# Генерация стен и препятствий
	for x in range(-1, room_size + 1):
		for y in range(-1, room_size + 1):
			tile_map.set_cell(LAYER_GROUND, Vector2i(x, y), 0, TILE_GROUND)
			
			if x == -1 or x == room_size or y == -1 or y == room_size:
				tile_map.set_cell(LAYER_WALLS, Vector2i(x, y), 0, TILE_WALL)
			elif randf() < 0.08:
				tile_map.set_cell(LAYER_WALLS, Vector2i(x, y), 0, TILE_OBSTACLE)
	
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
				tile_map.set_cell(LAYER_WALLS, Vector2i(x, y), 0, TILE_WALL)
			else:
				tile_map.set_cell(LAYER_GROUND, Vector2i(x, y), 0, TILE_GROUND)
				
	# Сыр в секретной комнате
	var cheese = ITEM_CHEESE_SCENE.instantiate()
	cheese.position = Vector2(secret_x, secret_y) * tile_size
	entities_container.add_child(cheese)
	
	# Сброс позиции игрока
	player.position = Vector2(2, 2) * tile_size
	
	# Враги
	var enemy_count = 5 + GameManager.current_stage * 2
	for i in range(enemy_count):
		var rand = randf()
		var enemy_scene = ENEMY_PEASANT_SCENE
		
		if GameManager.current_stage > 1:
			if rand > 0.8:
				enemy_scene = ENEMY_METALIST_SCENE
			elif rand > 0.6:
				enemy_scene = ENEMY_KNIGHT_SCENE
			elif rand > 0.4:
				enemy_scene = ENEMY_ARCHER_SCENE
				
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

func _ensure_path(start: Vector2i, end: Vector2i):
	var current = start
	var safety = 0
	
	while current != end and safety < 1000:
		safety += 1
		
		# Убираем стену
		tile_map.set_cell(LAYER_WALLS, current, -1) # -1 удаляет тайл
		
		# Двигаемся к цели
		if current.x < end.x: current.x += 1
		elif current.x > end.x: current.x -= 1
		elif current.y < end.y: current.y += 1
		elif current.y > end.y: current.y -= 1
		
		# Расширяем путь (убираем соседа)
		tile_map.set_cell(LAYER_WALLS, Vector2i(current.x + 1, current.y), -1)
