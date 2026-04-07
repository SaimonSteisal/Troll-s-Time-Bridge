# Godot/Scripts/LevelGenerator/ChunkGenerator.gd
extends Node2D
class_name ChunkGenerator

signal chunk_generated(chunk_id: int, chunk_type: String)
signal enemy_spawned(enemy: Node, spawn_point: Vector2)
signal generation_complete()

@export var chunk_scene: PackedScene
@export var initial_chunks: int = 3
@export var chunk_width: float = 800.0
@export var buffer_chunks: int = 2
@export var despawn_behind_player: bool = true
@export var max_active_chunks: int = 8

@export var enable_shadow_zones: bool = true
@export var shadow_zone_density: float = 0.5
@export var min_shadow_spacing: float = 200.0

var current_chunks: Array[LevelChunk] = []
var generated_chunk_count: int = 0
var last_chunk_end_x: float = 0.0

var difficulty_curve: float = 1.0
var era_pool: Array[String] = ["basic", "forest", "ruins", "tech"]
var weighted_era_pool: Dictionary = {}

var enemy_spawn_config: Dictionary = {
	"basic": {
		"fantasy_ent": 0.2,
		"cyber_drone": 0.0
	},
	"forest": {
		"fantasy_ent": 0.5,
		"cyber_drone": 0.0
	},
	"ruins": {
		"fantasy_ent": 0.3,
		"cyber_drone": 0.3
	},
	"tech": {
		"fantasy_ent": 0.1,
		"cyber_drone": 0.6
	}
}

var enemy_scene_cache: Dictionary = {}
var player_reference: Node = null

@onready var chunk_container: Node2D = $ChunkContainer

func _ready() -> void:
	_initialize_enemy_cache()
	_initialize_weighted_era_pool()
	_generate_initial_chunks()

func _initialize_enemy_cache() -> void:
	# Load enemy scenes with safe loading (avoid preload for missing files)
	enemy_scene_cache["fantasy_ent"] = load("res://Godot/Scenes/Entities/Enemies/FantasyEnt.tscn")
	enemy_scene_cache["cyber_drone"] = load("res://Godot/Scenes/Entities/Enemies/CyberDrone.tscn")

func _initialize_weighted_era_pool() -> void:
	for era in era_pool:
		weighted_era_pool[era] = 1.0

func _generate_initial_chunks() -> void:
	for i in initial_chunks:
		_generate_next_chunk()

func _process(_delta: float) -> void:
	_check_chunk_generation()
	_check_chunk_despawn()

func _check_chunk_generation() -> void:
	if player_reference == null:
		player_reference = _get_player()
		return
	
	var player_x = player_reference.global_position.x
	var generation_threshold = last_chunk_end_x - (buffer_chunks * chunk_width)
	
	if player_x > generation_threshold:
		_generate_next_chunk()

func _check_chunk_despawn() -> void:
	if not despawn_behind_player or player_reference == null:
		return
	
	var player_x = player_reference.global_position.x
	var despawn_threshold = player_x - (max_active_chunks * chunk_width)
	
	var chunks_to_remove: Array[LevelChunk] = []
	for chunk in current_chunks:
		if chunk.global_position.x + chunk_width < despawn_threshold:
			chunks_to_remove.append(chunk)
	
	for chunk in chunks_to_remove:
		_remove_chunk(chunk)

func _generate_next_chunk() -> void:
	if current_chunks.size() >= max_active_chunks:
		return
	
	var chunk_type = _select_chunk_type()
	var new_chunk = _instantiate_chunk(chunk_type, generated_chunk_count)
	
	new_chunk.global_position = Vector2(last_chunk_end_x, 0)
	new_chunk.name = "Chunk_%d" % generated_chunk_count
	
	chunk_container.add_child(new_chunk)
	current_chunks.append(new_chunk)
	
	_spawn_enemies_in_chunk(new_chunk)
	
	last_chunk_end_x += chunk_width
	generated_chunk_count += 1
	
	chunk_generated.emit(generated_chunk_count - 1, chunk_type)

func _select_chunk_type() -> String:
	var total_weight: float = 0.0
	for era in weighted_era_pool:
		total_weight += weighted_era_pool[era]
	
	var random_value = randf() * total_weight
	var cumulative: float = 0.0
	
	for era in weighted_era_pool:
		cumulative += weighted_era_pool[era]
		if random_value <= cumulative:
			return era
	
	return "basic"

func _instantiate_chunk(type: String, id: int) -> LevelChunk:
	var chunk: LevelChunk
	
	if chunk_scene:
		chunk = chunk_scene.instantiate()
	else:
		chunk = LevelChunk.new()
	
	chunk.chunk_width = chunk_width
	chunk.chunk_height = 600
	chunk.setup(id, type, _calculate_difficulty())
	
	return chunk

func _calculate_difficulty() -> int:
	var base_difficulty = 1
	var progression_bonus = int(generated_chunk_count / 10)
	var random_bonus = randi() % 2
	
	return base_difficulty + progression_bonus + random_bonus

func _spawn_enemies_in_chunk(chunk: LevelChunk) -> void:
	if not chunk:
		return
	
	var spawn_points = chunk.get_spawn_points()
	var chunk_type = chunk.chunk_type
	var spawn_weights = enemy_spawn_config.get(chunk_type, {})
	
	var max_enemies = 2 + _calculate_difficulty() / 2
	
	for i in range(spawn_points.size()):
		if i >= max_enemies:
			break
		
		var spawn_point = spawn_points[i]
		var enemy_type = _select_enemy_type(spawn_weights)
		
		if enemy_type:
			_spawn_enemy(enemy_type, spawn_point, chunk)

func _select_enemy_type(weights: Dictionary) -> String:
	var total: float = 0.0
	for enemy_type in weights:
		total += weights[enemy_type]
	
	if total <= 0:
		return ""
	
	var random_value = randf() * total
	var cumulative: float = 0.0
	
	for enemy_type in weights:
		cumulative += weights[enemy_type]
		if random_value <= cumulative:
			return enemy_type
	
	return ""

func _spawn_enemy(enemy_type: String, spawn_point: Vector2, chunk: LevelChunk) -> void:
	var enemy_scene = enemy_scene_cache.get(enemy_type)
	if not enemy_scene:
		return
	
	var enemy = enemy_scene.instantiate()
	enemy.global_position = spawn_point + chunk.global_position
	enemy.name = "%s_%d" % [enemy_type, randi()]
	
	add_child(enemy)
	
	_apply_era_modifiers(enemy, chunk.chunk_type)
	
	enemy_spawned.emit(enemy, spawn_point)

func _apply_era_modifiers(enemy: Node, era: String) -> void:
	match era:
		"tech":
			if enemy.has_method("apply_tech_modifier"):
				enemy.apply_tech_modifier()
		"forest":
			if enemy.has_method("apply_forest_modifier"):
				enemy.apply_forest_modifier()
		"ruins":
			if enemy.has_method("apply_ruins_modifier"):
				enemy.apply_ruins_modifier()

func _remove_chunk(chunk: LevelChunk) -> void:
	current_chunks.erase(chunk)
	chunk.cleanup()
	chunk.queue_free()

func _get_player() -> Node:
	if GameManager.has_node("Player"):
		return GameManager.get_node("Player")
	return null

func set_era_pool(eras: Array[String]) -> void:
	era_pool = eras.duplicate()
	_initialize_weighted_era_pool()

func set_era_weight(era: String, weight: float) -> void:
	if era in weighted_era_pool:
		weighted_era_pool[era] = max(0.0, weight)

func set_enemy_spawn_config(config: Dictionary) -> void:
	enemy_spawn_config = config.duplicate(true)

func set_spawn_config_for_era(era: String, config: Dictionary) -> void:
	enemy_spawn_config[era] = config.duplicate()

func get_chunk_at_position(pos: Vector2) -> LevelChunk:
	for chunk in current_chunks:
		var bounds = chunk.get_chunk_bounds()
		if bounds.has_point(pos):
			return chunk
	return null

func get_active_chunk_count() -> int:
	return current_chunks.size()

func force_regenerate() -> void:
	for chunk in current_chunks:
		chunk.cleanup()
		chunk.queue_free()
	
	current_chunks.clear()
	generated_chunk_count = 0
	last_chunk_end_x = 0.0
	
	_generate_initial_chunks()

func get_generation_stats() -> Dictionary:
	return {
		"total_generated": generated_chunk_count,
		"active_chunks": current_chunks.size(),
		"next_chunk_x": last_chunk_end_x,
		"difficulty": _calculate_difficulty()
	}
