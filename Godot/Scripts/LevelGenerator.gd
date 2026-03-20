extends Node2D
class_name LevelGenerator

signal generation_completed(current_era: int, bridge_number: int)
signal player_spawn_ready(spawn_marker: Marker2D)
signal exit_ready(exit_node: Node)

const DEFAULT_TILE_SIZE: int = 48
const PLAYER_SPAWN_NAME: StringName = &"PlayerSpawn"
const EXIT_NODE_NAME: StringName = &"BridgeExit"
const GENERATED_META_KEY: StringName = &"generated_by_level_generator"

const DEFAULT_PEASANT_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Enemies/Peasant.tscn")
const DEFAULT_METALIST_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Enemies/Metalist.tscn")
const DEFAULT_BOSS_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Enemies/BossHead.tscn")
const DEFAULT_CHEESE_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/Cheese.tscn")
const DEFAULT_GOAT_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/Goat.tscn")
const DEFAULT_PORTAL_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/Portal.tscn")
const DEFAULT_OBSTACLE_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Props/BreakableObstacle.tscn")

@export_category("Generation")
@export var auto_generate_on_ready: bool = false
@export var random_seed: int = 0

@export_category("Tile Layers")
@export var floor_layer: TileMapLayer
@export var wall_layer: TileMapLayer

@export_category("Scene Containers")
@export var entity_container: Node2D
@export var marker_container: Node2D
@export var exit_anchor: Node2D

@export_category("Map Shape")
@export_range(16, 256, 1) var map_width: int = 36
@export_range(16, 256, 1) var map_height: int = 72
@export_range(0.0, 0.95, 0.01) var obstacle_density: float = 0.18
@export_range(0, 128, 1) var enemy_count: int = 8
@export_range(0, 64, 1) var goat_count: int = 3
@export_range(0, 64, 1) var cheese_count: int = 5
@export_range(0, 128, 1) var obstacle_count_override: int = 0
@export_range(2, 12, 1) var start_safe_rows: int = 6
@export_range(2, 12, 1) var exit_safe_rows: int = 5
@export_range(1, 8, 1) var spawn_margin_columns: int = 2

@export_category("Tile Sources")
@export var floor_source_id: int = 0
@export var floor_atlas_coords: Vector2i = Vector2i.ZERO
@export var wall_source_id: int = 0
@export var wall_atlas_coords: Vector2i = Vector2i(1, 0)
@export var floor_source_ids_by_era: PackedInt32Array = PackedInt32Array()
@export var wall_source_ids_by_era: PackedInt32Array = PackedInt32Array()

@export_category("Spawn Scenes")
@export var obstacle_scenes: Array[PackedScene] = []
@export var cheese_scenes: Array[PackedScene] = []
@export var goat_scenes: Array[PackedScene] = []
@export var fallback_enemy_scenes: Array[PackedScene] = []
@export var era_resources: Array[EraResource] = []
@export var normal_exit_scene: PackedScene
@export var time_portal_scene: PackedScene = DEFAULT_PORTAL_SCENE

@export_category("Exit Area")
@export var exit_size_in_tiles: Vector2i = Vector2i(3, 2)
@export_flags_2d_physics var exit_collision_layer: int = 0
@export_flags_2d_physics var exit_collision_mask: int = 0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _current_era: int = 0
var _current_bridge_number: int = 1
var _active_enemy_pool: Array[PackedScene] = []
var _reserved_cells: Dictionary = {}
var _start_marker: Marker2D = null
var _exit_node: Node = null


func _ready() -> void:
	_initialize_rng()
	_apply_default_scene_pools()
	if auto_generate_on_ready:
		generate_level()


func generate_level(current_era: int = 0, bridge_number: int = 1) -> void:
	if not _has_required_nodes():
		push_warning("LevelGenerator is missing required layer/container references.")
		return

	_current_era = maxi(0, current_era)
	_current_bridge_number = clampi(bridge_number, 1, 3)
	_apply_default_scene_pools()
	_apply_era_settings(_current_era, _current_bridge_number)
	_clear_previous_generation()
	_build_base_floor()
	_build_perimeter_walls()
	_create_spawn_points()
	_scatter_content()
	generation_completed.emit(_current_era, _current_bridge_number)


func set_progression(current_era: int, bridge_number: int) -> void:
	generate_level(current_era, bridge_number)


func get_player_spawn_marker() -> Marker2D:
	return _start_marker


func get_exit_node() -> Node:
	return _exit_node


func _initialize_rng() -> void:
	if random_seed != 0:
		_rng.seed = random_seed
	else:
		_rng.randomize()


func _apply_default_scene_pools() -> void:
	if obstacle_scenes.is_empty():
		obstacle_scenes = [DEFAULT_OBSTACLE_SCENE]
	if cheese_scenes.is_empty():
		cheese_scenes = [DEFAULT_CHEESE_SCENE]
	if goat_scenes.is_empty():
		goat_scenes = [DEFAULT_GOAT_SCENE]
	if fallback_enemy_scenes.is_empty():
		fallback_enemy_scenes = [DEFAULT_PEASANT_SCENE, DEFAULT_METALIST_SCENE, DEFAULT_BOSS_SCENE]
	if time_portal_scene == null:
		time_portal_scene = DEFAULT_PORTAL_SCENE


func _has_required_nodes() -> bool:
	if floor_layer == null or wall_layer == null or entity_container == null:
		return false
	if marker_container == null:
		marker_container = self
	if exit_anchor == null:
		exit_anchor = entity_container
	return true


func _apply_era_settings(current_era: int, bridge_number: int) -> void:
	var era_index: int = clampi(current_era, 0, max(era_resources.size() - 1, 0))
	if era_index < floor_source_ids_by_era.size():
		floor_source_id = floor_source_ids_by_era[era_index]
	if era_index < wall_source_ids_by_era.size():
		wall_source_id = wall_source_ids_by_era[era_index]

	_active_enemy_pool.clear()
	if era_index < era_resources.size() and era_resources[era_index] != null:
		var era_resource: EraResource = era_resources[era_index]
		for enemy_scene: PackedScene in era_resource.enemy_pool:
			if enemy_scene != null:
				_active_enemy_pool.append(enemy_scene)
		if bridge_number == 3 and era_resource.boss_scene != null:
			_active_enemy_pool.append(era_resource.boss_scene)

	if _active_enemy_pool.is_empty():
		for enemy_scene: PackedScene in fallback_enemy_scenes:
			if enemy_scene != null:
				_active_enemy_pool.append(enemy_scene)


func _clear_previous_generation() -> void:
	floor_layer.clear()
	wall_layer.clear()
	_reserved_cells.clear()

	for child: Node in entity_container.get_children():
		if child.has_meta(GENERATED_META_KEY):
			child.queue_free()

	for child: Node in marker_container.get_children():
		if child.has_meta(GENERATED_META_KEY):
			child.queue_free()

	if exit_anchor != marker_container:
		for child: Node in exit_anchor.get_children():
			if child.has_meta(GENERATED_META_KEY):
				child.queue_free()

	_start_marker = null
	_exit_node = null


func _build_base_floor() -> void:
	if floor_layer.tile_set == null:
		push_warning("Floor TileMapLayer has no TileSet assigned; generated cells will not render correctly.")
	for y: int in range(map_height):
		for x: int in range(map_width):
			floor_layer.set_cell(Vector2i(x, y), floor_source_id, floor_atlas_coords)


func _build_perimeter_walls() -> void:
	for x: int in range(map_width):
		wall_layer.set_cell(Vector2i(x, 0), wall_source_id, wall_atlas_coords)
		wall_layer.set_cell(Vector2i(x, map_height - 1), wall_source_id, wall_atlas_coords)
	for y: int in range(1, map_height - 1):
		wall_layer.set_cell(Vector2i(0, y), wall_source_id, wall_atlas_coords)
		wall_layer.set_cell(Vector2i(map_width - 1, y), wall_source_id, wall_atlas_coords)


func _create_spawn_points() -> void:
	var center_x: int = int(map_width / 2)
	var spawn_cell: Vector2i = Vector2i(center_x, map_height - 2)
	var exit_cell: Vector2i = Vector2i(center_x, 1)

	_start_marker = Marker2D.new()
	_start_marker.name = PLAYER_SPAWN_NAME
	_start_marker.position = _cell_to_world(spawn_cell)
	_start_marker.set_meta(GENERATED_META_KEY, true)
	marker_container.add_child(_start_marker)
	player_spawn_ready.emit(_start_marker)

	_exit_node = _create_exit_node(exit_cell)
	if _exit_node == null:
		return
	_exit_node.name = EXIT_NODE_NAME
	_exit_node.set_meta(GENERATED_META_KEY, true)
	exit_anchor.add_child(_exit_node)
	exit_ready.emit(_exit_node)

	_mark_start_and_exit_zones(spawn_cell, exit_cell)


func _create_exit_node(exit_cell: Vector2i) -> Node:
	if _current_bridge_number == 3 and time_portal_scene != null:
		var portal_instance: Node = time_portal_scene.instantiate()
		_position_node_if_2d(portal_instance, exit_cell)
		return portal_instance

	if normal_exit_scene != null:
		var exit_instance: Node = normal_exit_scene.instantiate()
		_position_node_if_2d(exit_instance, exit_cell)
		return exit_instance

	var exit_area: Area2D = Area2D.new()
	exit_area.position = _cell_to_world(exit_cell)
	exit_area.collision_layer = exit_collision_layer
	exit_area.collision_mask = exit_collision_mask
	exit_area.monitoring = true
	exit_area.monitorable = true
	exit_area.add_to_group("bridge_exit")

	var collision_shape: CollisionShape2D = CollisionShape2D.new()
	var rectangle_shape: RectangleShape2D = RectangleShape2D.new()
	var tile_size: Vector2 = _get_tile_size()
	rectangle_shape.size = Vector2(float(exit_size_in_tiles.x) * tile_size.x, float(exit_size_in_tiles.y) * tile_size.y)
	collision_shape.shape = rectangle_shape
	exit_area.add_child(collision_shape)
	return exit_area


func _position_node_if_2d(node: Node, cell: Vector2i) -> void:
	if node is Node2D:
		(node as Node2D).position = _cell_to_world(cell)


func _mark_start_and_exit_zones(spawn_cell: Vector2i, exit_cell: Vector2i) -> void:
	var start_min_x: int = maxi(1, spawn_cell.x - 1)
	var start_max_x: int = mini(map_width - 2, spawn_cell.x + 1)
	for y: int in range(maxi(1, map_height - start_safe_rows), map_height - 1):
		for x: int in range(start_min_x, start_max_x + 1):
			_reserved_cells[Vector2i(x, y)] = true

	var exit_half_width: int = maxi(1, int(exit_size_in_tiles.x / 2))
	var exit_min_x: int = maxi(1, exit_cell.x - exit_half_width)
	var exit_max_x: int = mini(map_width - 2, exit_cell.x + exit_half_width)
	for y: int in range(1, mini(map_height - 1, 1 + exit_safe_rows)):
		for x: int in range(exit_min_x, exit_max_x + 1):
			_reserved_cells[Vector2i(x, y)] = true


func _scatter_content() -> void:
	var valid_cells: Array[Vector2i] = _collect_valid_floor_cells()
	if valid_cells.is_empty():
		return
	valid_cells.shuffle()

	var obstacle_target: int = _resolve_obstacle_count(valid_cells.size())
	var enemy_target: int = _resolve_enemy_count(valid_cells.size() - obstacle_target)
	var cheese_target: int = mini(cheese_count + _current_era, valid_cells.size())
	var goat_target: int = mini(goat_count + max(_current_bridge_number - 1, 0), valid_cells.size())

	_spawn_from_pool(obstacle_scenes, obstacle_target, valid_cells)
	_spawn_from_pool(cheese_scenes, cheese_target, valid_cells)
	_spawn_from_pool(goat_scenes, goat_target, valid_cells)
	_spawn_from_pool(_active_enemy_pool, enemy_target, valid_cells)


func _collect_valid_floor_cells() -> Array[Vector2i]:
	var valid_cells: Array[Vector2i] = []
	for y: int in range(1, map_height - 1):
		for x: int in range(spawn_margin_columns, map_width - spawn_margin_columns):
			var cell: Vector2i = Vector2i(x, y)
			if _reserved_cells.has(cell):
				continue
			valid_cells.append(cell)
	return valid_cells


func _resolve_obstacle_count(available_cells: int) -> int:
	if available_cells <= 0:
		return 0
	if obstacle_count_override > 0:
		return mini(obstacle_count_override, available_cells)
	var interior_cells: int = maxi(0, (map_width - 2) * (map_height - 2))
	var scaled_density: float = obstacle_density + (0.02 * float(_current_bridge_number - 1))
	var raw_count: int = int(round(float(interior_cells) * clampf(scaled_density, 0.0, 0.75)))
	return mini(raw_count, available_cells)


func _resolve_enemy_count(available_cells: int) -> int:
	if available_cells <= 0:
		return 0
	var scaled_enemy_count: int = enemy_count + (_current_era * 2) + (_current_bridge_number - 1)
	return mini(scaled_enemy_count, available_cells)


func _spawn_from_pool(scene_pool: Array[PackedScene], count: int, valid_cells: Array[Vector2i]) -> void:
	if count <= 0 or scene_pool.is_empty() or valid_cells.is_empty():
		return

	var spawn_total: int = mini(count, valid_cells.size())
	for _index: int in range(spawn_total):
		var scene: PackedScene = scene_pool[_rng.randi_range(0, scene_pool.size() - 1)]
		if scene == null:
			continue
		var instance: Node = scene.instantiate()
		if instance == null:
			continue
		if instance is Node2D == false:
			instance.queue_free()
			continue
		var spawn_cell: Vector2i = valid_cells.pop_back()
		var node_2d: Node2D = instance as Node2D
		node_2d.position = _cell_to_world(spawn_cell)
		node_2d.set_meta(GENERATED_META_KEY, true)
		entity_container.add_child(node_2d)


func _cell_to_world(cell: Vector2i) -> Vector2:
	var tile_size: Vector2 = _get_tile_size()
	return (Vector2(cell) + Vector2(0.5, 0.5)) * tile_size


func _get_tile_size() -> Vector2:
	if floor_layer != null and floor_layer.tile_set != null:
		return Vector2(floor_layer.tile_set.tile_size)
	return Vector2(DEFAULT_TILE_SIZE, DEFAULT_TILE_SIZE)
