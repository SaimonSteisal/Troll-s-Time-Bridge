extends Node

const ENEMY_PEASANT_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Enemies/Peasant.tscn")
const ENEMY_METALIST_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Enemies/Metalist.tscn")
const ENEMY_BOSS_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Enemies/BossHead.tscn")
const ITEM_GOAT_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/Goat.tscn")
const ITEM_CHEESE_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/Cheese.tscn")
const PORTAL_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/Portal.tscn")
const SHRINE_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/UpgradeShrine.tscn")
const DEFAULT_TILE_SIZE: int = 48

@export var tile_map: TileMap
@export var entities_container: Node2D
@export var player: CharacterBody2D

const LAYER_GROUND: int = 0
const LAYER_WALLS: int = 1
const TILE_GROUND: Vector2i = Vector2i(0, 0)
const TILE_WALL: Vector2i = Vector2i(1, 0)
const TILE_OBSTACLE: Vector2i = Vector2i(2, 0)

func generate_level(is_hub: bool) -> void:
	_clear_level()
	if is_hub:
		_generate_hub()
	else:
		_generate_dungeon()

func _clear_level() -> void:
	tile_map.clear()
	for child in entities_container.get_children():
		child.queue_free()

func _generate_hub() -> void:
	var tile_size: int = _get_tile_size()
	player.position = Vector2(10, 10) * tile_size

	for x in range(20):
		for y in range(20):
			_set_tile(LAYER_GROUND, Vector2i(x, y), TILE_GROUND)
			if x == 0 or x == 19 or y == 0 or y == 19:
				_set_tile(LAYER_WALLS, Vector2i(x, y), TILE_WALL)

	for x in range(14, 18):
		for y in range(2, 6):
			if x == 14 or x == 17 or y == 2 or y == 5:
				if x != 15 or y != 5:
					_set_tile(LAYER_WALLS, Vector2i(x, y), TILE_OBSTACLE)

	var display_goats: int = mini(GameManager.goats, 10)
	for i in range(display_goats):
		var goat := ITEM_GOAT_SCENE.instantiate() as Node2D
		if goat == null:
			continue
		goat.position = Vector2(15 + randf() * 1.5, 3 + randf() * 1.5) * tile_size
		entities_container.add_child(goat)

	var portal := PORTAL_SCENE.instantiate() as Node2D
	if portal != null:
		portal.position = Vector2(10, 15) * tile_size
		entities_container.add_child(portal)

func _generate_dungeon() -> void:
	var room_size: int = 40
	var tile_size: int = _get_tile_size()

	for x in range(-1, room_size + 1):
		for y in range(-1, room_size + 1):
			_set_tile(LAYER_GROUND, Vector2i(x, y), TILE_GROUND)
			if x == -1 or x == room_size or y == -1 or y == room_size:
				_set_tile(LAYER_WALLS, Vector2i(x, y), TILE_WALL)
			elif randf() < 0.08:
				_set_tile(LAYER_WALLS, Vector2i(x, y), TILE_OBSTACLE)

	_ensure_path(Vector2i(2, 2), Vector2i(room_size - 2, room_size - 2))
	player.position = Vector2(2, 2) * tile_size

	var enemy_count: int = 5 + GameManager.current_stage * 2
	for i in range(enemy_count):
		var enemy_scene: PackedScene = ENEMY_METALIST_SCENE if (GameManager.current_stage > 1 and randf() > 0.6) else ENEMY_PEASANT_SCENE
		var enemy := enemy_scene.instantiate() as Node2D
		if enemy == null:
			continue
		enemy.position = Vector2(randf_range(2, room_size - 2), randf_range(2, room_size - 2)) * tile_size
		entities_container.add_child(enemy)

	for i in range(8):
		var goat := ITEM_GOAT_SCENE.instantiate() as Node2D
		if goat == null:
			continue
		goat.position = Vector2(randf_range(2, room_size - 2), randf_range(2, room_size - 2)) * tile_size
		entities_container.add_child(goat)

	var portal := PORTAL_SCENE.instantiate() as Node2D
	if portal != null:
		portal.position = Vector2(room_size - 2, room_size - 2) * tile_size
		entities_container.add_child(portal)

func _ensure_path(start: Vector2i, end: Vector2i) -> void:
	var current: Vector2i = start
	var safety: int = 0
	while current != end and safety < 1000:
		safety += 1
		_clear_tile(LAYER_WALLS, current)
		if current.x < end.x:
			current.x += 1
		elif current.x > end.x:
			current.x -= 1
		elif current.y < end.y:
			current.y += 1
		elif current.y > end.y:
			current.y -= 1
		_clear_tile(LAYER_WALLS, Vector2i(current.x + 1, current.y))

func _get_tile_size() -> int:
	if tile_map.tile_set != null:
		return int(tile_map.tile_set.tile_size.x)
	return DEFAULT_TILE_SIZE

func _set_tile(layer: int, coords: Vector2i, atlas_coords: Vector2i) -> void:
	if tile_map.tile_set == null:
		return
	tile_map.set_cell(layer, coords, 0, atlas_coords)

func _clear_tile(layer: int, coords: Vector2i) -> void:
	if tile_map.tile_set == null:
		return
	tile_map.set_cell(layer, coords, -1)
