# Godot/Scripts/LevelGenerator.gd
# Side-Scrolling 2D Platformer Level Generator for Godot 4.6
# Implements: Procedural platform generation along X-axis, bridges, varying heights

extends Node2D
class_name LevelGenerator

signal level_generated()
signal platform_spawned(platform_id: int, height: float)
signal bridge_connected(start_x: float, end_x: float)

# ==================== SCENE REFERENCES ====================
const ENEMY_PEASANT_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Enemies/Peasant.tscn")
const ENEMY_KNIGHT_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Enemies/Knight.tscn")
const ENEMY_ARCHER_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Enemies/Archer.tscn")
const ENEMY_MAGE_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Enemies/Mage.tscn")
const ENEMY_METALIST_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Enemies/Metalist.tscn")
const ENEMY_BOSS_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Enemies/BossHead.tscn")
const ITEM_GOAT_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/Goat.tscn")
const ITEM_CHEESE_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/Cheese.tscn")
const PORTAL_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/Portal.tscn")
const SHRINE_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/UpgradeShrine.tscn")
const MERCHANT_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/Merchant.tscn")
const PROP_SCENE: PackedScene = preload("res://Godot/Scenes/Entities/Items/Prop.tscn")
const BRIDGE_SEGMENT_SCENE: PackedScene = preload("res://Godot/Scenes/LevelGenerator/BridgeSegment.tscn")

# ==================== PLATFORM CONSTANTS ====================
@export var tile_map: TileMapLayer
@export var entities_container: Node2D
@export var player: CharacterBody2D
@export var collision_layer_platforms: int = 2
@export var collision_layer_player: int = 1

# Platform generation settings (side-scroller: X-axis progression)
@export_group("Platform Settings")
@export var platform_min_width: float = 200.0
@export var platform_max_width: float = 400.0
@export var platform_min_height: float = -300.0
@export var platform_max_height: float = 100.0
@export var platform_gap_min: float = 100.0
@export var platform_gap_max: float = 250.0
@export var height_variation: float = 150.0

# Bridge settings
@export_group("Bridge Settings")
@export var bridge_spawn_chance: float = 0.3
@export var bridge_min_gap_for_bridge: float = 180.0

# Level settings
@export_group("Level Settings")
@export var initial_platforms: int = 5
@export var portal_spawn_distance: int = 10
@export var difficulty_curve: float = 1.0

# State variables
var current_platform_count: int = 0
var last_platform_end_x: float = 0.0
var last_platform_y: float = 0.0
var generated_platforms: Array[Dictionary] = []
var level_length: float = 0.0

# Tile constants
const TILE_SIZE: int = 32

func _ready() -> void:
	_initialize_level()

func _initialize_level() -> void:
	current_platform_count = 0
	last_platform_end_x = 0.0
	last_platform_y = 0.0
	generated_platforms.clear()

func generate_level(is_hub: bool) -> void:
	clear_level()
	if is_hub:
		_generate_hub()
	else:
		_generate_procedural_level()
	level_generated.emit()

func clear_level() -> void:
	if tile_map:
		tile_map.clear()
	if entities_container:
		for child in entities_container.get_children():
			child.queue_free()
	generated_platforms.clear()
	current_platform_count = 0
	last_platform_end_x = 0.0
	last_platform_y = 0.0

func _generate_hub() -> void:
	print("Generating Hub (Side-Scroller)...")
	player.position = Vector2(100.0, 0.0)
	var hub_width: float = 600.0
	var hub_y: float = 0.0
	_create_platform(0.0, hub_width, hub_y, true)
	_spawn_hub_entities(hub_width)
	generated_platforms.append({"start_x": 0.0, "end_x": hub_width, "y": hub_y, "width": hub_width, "is_hub": true})
	last_platform_end_x = hub_width
	last_platform_y = hub_y
	current_platform_count = 1

func _spawn_hub_entities(hub_end_x: float) -> void:
	var shrine_hp: Node2D = SHRINE_SCENE.instantiate()
	shrine_hp.position = Vector2(hub_end_x * 0.3, -50.0)
	shrine_hp.cost = 5
	shrine_hp.upgrade_type = "max_hp"
	shrine_hp.value = 5.0
	entities_container.add_child(shrine_hp)

	var shrine_str: Node2D = SHRINE_SCENE.instantiate()
	shrine_str.position = Vector2(hub_end_x * 0.5, -50.0)
	shrine_str.cost = 10
	shrine_str.upgrade_type = "strength"
	shrine_str.value = 0.2
	entities_container.add_child(shrine_str)

	var merchant: Node2D = MERCHANT_SCENE.instantiate()
	merchant.position = Vector2(hub_end_x * 0.7, -50.0)
	entities_container.add_child(merchant)

	_spawn_prop(Vector2(hub_end_x * 0.2, -80.0), "🌳", false, false)
	_spawn_prop(Vector2(hub_end_x * 0.8, -80.0), "🪨", true, false)

func _generate_procedural_level() -> void:
	var target_platforms: int = initial_platforms + int(GameManager.current_stage * 1.5) if GameManager.has_method("get_current_stage") else initial_platforms + 5
	print("Generating Dungeon Level with ", target_platforms, " platforms")

	_create_platform(0.0, platform_min_width * 1.5, 0.0, true)
	generated_platforms.append({"start_x": 0.0, "end_x": platform_min_width * 1.5, "y": 0.0, "width": platform_min_width * 1.5, "is_start": true})

	last_platform_end_x = platform_min_width * 1.5
	last_platform_y = 0.0
	current_platform_count = 1

	while current_platform_count < target_platforms:
		_generate_next_platform()

	_spawn_portal_at_end()
	_spawn_enemies_across_level()
	_spawn_collectibles()

func _generate_next_platform() -> void:
	var gap: float = randf_range(platform_gap_min, platform_gap_max)
	var new_start_x: float = last_platform_end_x + gap
	var new_width: float = randf_range(platform_min_width, platform_max_width)
	var height_change: float = randf_range(-height_variation, height_variation)
	var new_y: float = clamp(last_platform_y + height_change, platform_min_height, platform_max_height)
	var should_spawn_bridge: bool = gap >= bridge_min_gap_for_bridge and randf() < bridge_spawn_chance

	_create_platform(new_start_x, new_width, new_y, false)

	if should_spawn_bridge:
		_spawn_bridge(last_platform_end_x, new_start_x, last_platform_y, new_y)

	generated_platforms.append({"start_x": new_start_x, "end_x": new_start_x + new_width, "y": new_y, "width": new_width, "gap_before": gap, "has_bridge": should_spawn_bridge})

	last_platform_end_x = new_start_x + new_width
	last_platform_y = new_y
	current_platform_count += 1
	platform_spawned.emit(current_platform_count, new_y)

func _create_platform(start_x: float, width: float, y_pos: float, _is_solid: bool) -> void:
	var start_tile: int = int(start_x / TILE_SIZE)
	var end_tile: int = int((start_x + width) / TILE_SIZE)
	var y_tile: int = int(y_pos / TILE_SIZE)

	for x in range(start_tile, end_tile + 1):
		if tile_map:
			tile_map.set_cell(
				Vector2i(x, y_tile),
				TileMapConfig.GROUND_SOURCE_ID,
				TileMapConfig.GROUND_TOP_ATLAS_COORDS,
				TileMapConfig.DEFAULT_ALTERNATIVE_TILE
			)
			for wy in range(1, 4):
				tile_map.set_cell(
					Vector2i(x, y_tile + wy),
					TileMapConfig.GROUND_SOURCE_ID,
					TileMapConfig.GROUND_FILL_ATLAS_COORDS,
					TileMapConfig.DEFAULT_ALTERNATIVE_TILE
				)

func _spawn_bridge(start_x: float, end_x: float, start_y: float, end_y: float) -> void:
	var bridge_mid_x: float = (start_x + end_x) / 2.0
	var bridge_y: float = max(start_y, end_y) - 30.0
	if BRIDGE_SEGMENT_SCENE:
		var bridge: Node2D = BRIDGE_SEGMENT_SCENE.instantiate()
		bridge.position = Vector2(bridge_mid_x, bridge_y)
		bridge.rotation = atan2(end_y - start_y, end_x - start_x)
		entities_container.add_child(bridge)
		bridge_connected.emit(start_x, end_x)

func _spawn_portal_at_end() -> void:
	if generated_platforms.is_empty():
		return
	var last_platform: Dictionary = generated_platforms[-1]
	var portal_x: float = last_platform["start_x"] + last_platform["width"] * 0.7
	var portal_y: float = last_platform["y"] - 50.0
	var portal: Node2D = PORTAL_SCENE.instantiate()
	portal.position = Vector2(portal_x, portal_y)
	entities_container.add_child(portal)
	print("Portal spawned at: ", Vector2(portal_x, portal_y))

func _spawn_enemies_across_level() -> void:
	var enemy_count: int = 3 + int(GameManager.current_stage * 2) if GameManager.has_method("get_current_stage") else 5
	for _i in range(enemy_count):
		if generated_platforms.size() < 2:
			break
		var platform_idx: int = randi_range(1, generated_platforms.size() - 1)
		var platform: Dictionary = generated_platforms[platform_idx]
		var enemy_x: float = platform["start_x"] + randf_range(platform["width"] * 0.2, platform["width"] * 0.8)
		var enemy_y: float = platform["y"] - 60.0
		var enemy_scene: PackedScene = _select_enemy_type()
		if enemy_scene:
			var enemy: Node2D = enemy_scene.instantiate()
			enemy.position = Vector2(enemy_x, enemy_y)
			entities_container.add_child(enemy)

func _select_enemy_type() -> PackedScene:
	var random_roll: float = randf()
	var stage: int = GameManager.current_stage if GameManager.has_member("current_stage") else 1
	if stage > 2 and random_roll > 0.8:
		return ENEMY_MAGE_SCENE
	elif stage > 1 and random_roll > 0.6:
		return ENEMY_ARCHER_SCENE
	elif random_roll > 0.4:
		return ENEMY_KNIGHT_SCENE
	return ENEMY_PEASANT_SCENE

func _spawn_collectibles() -> void:
	var goat_count: int = 5 + randi() % 3
	for _i in range(goat_count):
		if generated_platforms.is_empty():
			break
		var platform_idx: int = randi() % generated_platforms.size()
		var platform: Dictionary = generated_platforms[platform_idx]
		var goat_x: float = platform["start_x"] + randf_range(platform["width"] * 0.3, platform["width"] * 0.7)
		var goat_y: float = platform["y"] - 40.0
		var goat: Node2D = ITEM_GOAT_SCENE.instantiate()
		goat.position = Vector2(goat_x, goat_y)
		entities_container.add_child(goat)

	var cheese_count: int = 2 + randi() % 2
	for _j in range(cheese_count):
		if generated_platforms.size() < 3:
			break
		var platform_idx_c: int = randi_range(2, generated_platforms.size() - 1)
		var platform_c: Dictionary = generated_platforms[platform_idx_c]
		var cheese_x: float = platform_c["start_x"] + randf_range(platform_c["width"] * 0.4, platform_c["width"] * 0.6)
		var cheese_y: float = platform_c["y"] - 80.0
		var cheese: Node2D = ITEM_CHEESE_SCENE.instantiate()
		cheese.position = Vector2(cheese_x, cheese_y)
		entities_container.add_child(cheese)

func _spawn_prop(pos: Vector2, emoji: String, is_solid: bool = true, is_destructible: bool = true) -> void:
	if not PROP_SCENE:
		return
	var prop: Node2D = PROP_SCENE.instantiate()
	prop.position = pos
	prop.emoji = emoji
	prop.is_solid = is_solid
	prop.is_destructible = is_destructible
	entities_container.add_child(prop)
