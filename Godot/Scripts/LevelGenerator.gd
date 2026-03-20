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
@export var level_boundaries: LevelBoundaryBuilder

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
	for child: Node in entities_container.get_children():
		child.queue_free()

func _generate_hub() -> void:
	var tile_size: int = _get_tile_size()
	player.position = Vector2(10, 10) * tile_size

	if level_boundaries != null:
		level_boundaries.rebuild_from_tile_bounds(Vector2i.ZERO, Vector2i(20, 20), tile_size)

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

	var display_goats: int = min(GameManager.goats, 10)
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
	var start_cell: Vector2i = Vector2i(2, 2)
	var end_cell: Vector2i = Vector2i(room_size - 2, room_size - 2)
	var blocked_cells: Dictionary = {}
	if level_boundaries != null:
		level_boundaries.rebuild_from_tile_bounds(Vector2i.ZERO, Vector2i(room_size, room_size), tile_size)

	for x in range(-1, room_size + 1):
		for y in range(-1, room_size + 1):
			var cell: Vector2i = Vector2i(x, y)
			_set_tile(LAYER_GROUND, cell, TILE_GROUND)
			if x == -1 or x == room_size or y == -1 or y == room_size:
				_set_tile(LAYER_WALLS, cell, TILE_WALL)
				blocked_cells[cell] = true

	_ensure_path(start_cell, end_cell, blocked_cells)
	_populate_obstacles(room_size, blocked_cells)
	player.position = Vector2(start_cell) * tile_size

	var reserved_cells: Dictionary = {
		start_cell: true,
		end_cell: true,
		Vector2i(start_cell.x + 1, start_cell.y): true,
		Vector2i(start_cell.x, start_cell.y + 1): true,
	}
	for cell: Vector2i in reserved_cells.keys():
		blocked_cells.erase(cell)

	var spawn_cells: Array[Vector2i] = _collect_spawn_cells(room_size, blocked_cells, reserved_cells)
	_spawn_entities_from_cells(spawn_cells, tile_size, room_size, end_cell)

func _populate_obstacles(room_size: int, blocked_cells: Dictionary) -> void:
	var obstacle_budget: int = 70 + (GameManager.current_stage * 8)
	var placed_obstacles: int = 0
	var attempts: int = 0
	while placed_obstacles < obstacle_budget and attempts < obstacle_budget * 10:
		attempts += 1
		var cell := Vector2i(randi_range(1, room_size - 1), randi_range(1, room_size - 1))
		if blocked_cells.has(cell) or _is_spawn_safe_cell(cell, room_size) == false:
			continue
		if randf() < 0.55:
			_set_tile(LAYER_WALLS, cell, TILE_OBSTACLE)
			blocked_cells[cell] = true
			placed_obstacles += 1

func _collect_spawn_cells(room_size: int, blocked_cells: Dictionary, reserved_cells: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(1, room_size):
		for y in range(1, room_size):
			var cell := Vector2i(x, y)
			if blocked_cells.has(cell) or reserved_cells.has(cell):
				continue
			cells.append(cell)
	cells.shuffle()
	return cells

func _spawn_entities_from_cells(spawn_cells: Array[Vector2i], tile_size: int, _room_size: int, portal_cell: Vector2i) -> void:
	var enemy_count: int = 5 + GameManager.current_stage * 2
	for i in range(enemy_count):
		var spawn_cell: Vector2i = _pop_spawn_cell(spawn_cells)
		if spawn_cell == Vector2i.ZERO:
			break
		var enemy_scene: PackedScene = ENEMY_METALIST_SCENE if (GameManager.current_stage > 1 and randf() > 0.55) else ENEMY_PEASANT_SCENE
		if GameManager.current_stage >= 10 and i == enemy_count - 1:
			enemy_scene = ENEMY_BOSS_SCENE
		var enemy := enemy_scene.instantiate() as Node2D
		if enemy == null:
			continue
		enemy.position = _cell_to_world(spawn_cell, tile_size)
		entities_container.add_child(enemy)

	var goat_count: int = 10
	for i in range(goat_count):
		var goat_cell: Vector2i = _pop_spawn_cell(spawn_cells)
		if goat_cell == Vector2i.ZERO:
			break
		var goat := ITEM_GOAT_SCENE.instantiate() as Node2D
		if goat == null:
			continue
		goat.position = _cell_to_world(goat_cell, tile_size)
		entities_container.add_child(goat)

	var cheese_count: int = 4
	for i in range(cheese_count):
		var cheese_cell: Vector2i = _pop_spawn_cell(spawn_cells)
		if cheese_cell == Vector2i.ZERO:
			break
		var cheese := ITEM_CHEESE_SCENE.instantiate() as Node2D
		if cheese == null:
			continue
		cheese.position = _cell_to_world(cheese_cell, tile_size)
		entities_container.add_child(cheese)

	if GameManager.current_stage % 3 == 0:
		var shrine_cell: Vector2i = _pop_spawn_cell(spawn_cells)
		if shrine_cell != Vector2i.ZERO:
			var shrine := SHRINE_SCENE.instantiate() as Node2D
			if shrine != null:
				shrine.position = _cell_to_world(shrine_cell, tile_size)
				entities_container.add_child(shrine)

	var portal := PORTAL_SCENE.instantiate() as Node2D
	if portal != null:
		portal.position = _cell_to_world(portal_cell, tile_size)
		entities_container.add_child(portal)

func _pop_spawn_cell(spawn_cells: Array[Vector2i]) -> Vector2i:
	if spawn_cells.is_empty():
		return Vector2i.ZERO
	return spawn_cells.pop_back()

func _cell_to_world(cell: Vector2i, tile_size: int) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * tile_size

func _is_spawn_safe_cell(cell: Vector2i, room_size: int) -> bool:
	var protected_cells: Array[Vector2i] = [
		Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3),
		Vector2i(room_size - 2, room_size - 2), Vector2i(room_size - 3, room_size - 2), Vector2i(room_size - 2, room_size - 3),
	]
	return not protected_cells.has(cell)

func _ensure_path(start: Vector2i, end: Vector2i, blocked_cells: Dictionary) -> void:
	var current: Vector2i = start
	var safety: int = 0
	while current != end and safety < 1000:
		safety += 1
		_clear_tile(LAYER_WALLS, current)
		blocked_cells.erase(current)
		if current.x < end.x:
			current.x += 1
		elif current.x > end.x:
			current.x -= 1
		elif current.y < end.y:
			current.y += 1
		elif current.y > end.y:
			current.y -= 1
		_clear_tile(LAYER_WALLS, current)
		blocked_cells.erase(current)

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
