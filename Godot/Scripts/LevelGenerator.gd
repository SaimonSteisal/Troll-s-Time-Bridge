extends Node

# Ссылки на сцены сущностей
const ENEMY_PEASANT_SCENE = preload("res://Godot/Scenes/Entities/Enemies/Peasant.tscn")
const ENEMY_METALIST_SCENE = preload("res://Godot/Scenes/Entities/Enemies/Metalist.tscn")
const ENEMY_BOSS_SCENE = preload("res://Godot/Scenes/Entities/Enemies/BossHead.tscn")
const ITEM_GOAT_SCENE = preload("res://Godot/Scenes/Entities/Items/Goat.tscn")
const ITEM_CHEESE_SCENE = preload("res://Godot/Scenes/Entities/Items/Cheese.tscn")
const PORTAL_SCENE = preload("res://Godot/Scenes/Entities/Items/Portal.tscn")
const SHRINE_SCENE = preload("res://Godot/Scenes/Entities/Items/UpgradeShrine.tscn")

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
	
	# Сброс позиции игрока
	player.position = Vector2(2, 2) * tile_size
	
	# Враги
	var enemy_count = 5 + GameManager.current_stage * 2
	for i in range(enemy_count):
		var enemy_scene = ENEMY_METALIST_SCENE if (GameManager.current_stage > 1 and randf() > 0.6) else ENEMY_PEASANT_SCENE
		var enemy = enemy_scene.instantiate()
		enemy.position = Vector2(randf_range(2, room_size - 2), randf_range(2, room_size - 2)) * tile_size
		entities_container.add_child(enemy)
	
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
