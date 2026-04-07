# Godot/Scripts/LevelGenerator/GoatSpawner.gd
extends Node2D
class_name GoatSpawner

signal goat_spawned(goat: Node, spawn_point: Vector2)
signal goat_collected(goat: Node)

# Spawning configuration
@export var base_spawn_interval: float = 8.0  # Base seconds between spawns
@export var spawn_variance: float = 4.0      # Random variance in spawn timing
@export var max_goats_per_chunk: int = 3     # Maximum goats to spawn per chunk
@export var min_distance_from_player: float = 150.0  # Don't spawn too close
@export var max_distance_ahead: float = 600.0    # How far ahead to spawn

# Goat configuration
@export var goat_scene: PackedScene
@export var goat_variants: Array[PackedScene] = []  # Different goat types if needed

# Internal state
var time_since_last_spawn: float = 0.0
var goats_spawned_in_current_chunk: int = 0
var active_goats: Array[Node] = []
var last_chunk_processed: int = -1

@onready var chunk_generator: Node = null
@onready var player: Node = null
@onready var game_manager: Node = nil

func _ready() -> void:
	chunk_generator = GameManager.get_node("ChunkGenerator") if GameManager.has_node("ChunkGenerator") else null
	player = GameManager.get_node("Player") if GameManager.has_node("Player") else null
	game_manager = GameManager.get_node("GameManager") if GameManager.has_node("GameManager") else null
	
	# Preload goat scene if not set
	if not goat_scene:
		goat_scene = preload("res://Godot/Scenes/Entities/Items/Goat.tscn")
	
	# Connect to chunk generation signals
	if chunk_generator:
		if chunk_generator.has_signal("chunk_generated"):
			chunk_generator.chunk_generated.connect(_on_chunk_generated)
		if chunk_generator.has_signal("generation_complete"):
			chunk_generator.generation_complete.connect(_on_generation_complete)

func _process(delta: float) -> void:
	_update_spawn_timer(delta)
	_cleanup_inactive_goats()

func _update_spawn_timer(delta: float) -> void:
	time_since_last_spawn += delta
	
	var spawn_interval = _calculate_spawn_interval()
	if time_since_last_spawn >= spawn_interval:
		_attempt_spawn_goat()
		time_since_last_spawn = 0.0

func _calculate_spawn_interval() -> float:
	var base = base_spawn_interval
	
	# Modify interval based on game progress/difficulty
	if game_manager:
		var difficulty = 1.0
		if game_manager.has_method("get_difficulty"):
			difficulty = game_manager.get_difficulty()
		base *= (1.0 / difficulty)  # Spawn more frequently as difficulty increases
	
	# Modify based on current goat count (fewer goats = more frequent spawns)
	var goat_factor = 1.0
	if game_manager and game_manager.has_property("goats"):
		var current_goats = game_manager.goats
		if current_goats < 3:
			goat_factor = 0.5  # Spawn more often when we have few goats
		elif current_goats > 10:
			goat_factor = 2.0  # Spawn less often when we have many goats
	
	# Apply variance
	var variance = randf() * spawn_variance * 2 - spawn_variance
	return base * goat_factor + variance

func _attempt_spawn_goat() -> void:
	if not chunk_generator or not player:
		return
	
	# Check if we should spawn in current or upcoming chunks
	var target_chunk_index = _get_target_chunk_for_spawning()
	if target_chunk_index < 0:
		return
	
	# Get the chunk
	var chunk = _get_chunk_by_index(target_chunk_index)
	if not chunk:
		return
	
	# Reset chunk counter if we moved to a new chunk
	if last_chunk_processed != target_chunk_index:
		goats_spawned_in_current_chunk = 0
		last_chunk_processed = target_chunk_index
	
	# Check if we can spawn more goats in this chunk
	if goats_spawned_in_current_chunk >= max_goats_per_chunk:
		return
	
	# Try to find a valid spawn point
	var spawn_point = _get_valid_spawn_point(chunk)
	if spawn_point:
		_spawn_goat(spawn_point, chunk)
		goats_spawned_in_current_chunk += 1

func _get_target_chunk_for_spawning() -> int:
	if not chunk_generator or not player:
		return -1
	
	var player_x = player.global_position.x
	var chunk_width = chunk_generator.chunk_width if chunk_generator.has_property("chunk_width") else 800.0
	
	# Target chunk is slightly ahead of player
	var target_x = player_x + max_distance_ahead * 0.5
	var target_chunk_index = int(floor(target_x / chunk_width))
	
	# But don't spawn too far ahead
	var max_chunk_ahead = int(ceil(max_distance_ahead / chunk_width))
	var current_chunk_index = int(floor(player_x / chunk_width))
	
	if target_chunk_index > current_chunk_index + max_chunk_ahead:
		target_chunk_index = current_chunk_index + max_chunk_ahead
	
	return target_chunk_index

func _get_chunk_by_index(index: int) -> Node:
	if not chunk_generator:
		return null
	
	# Assuming chunks are named or stored in an accessible way
	if chunk_generator.has_method("get_chunk_at_index"):
		return chunk_generator.get_chunk_at_index(index)
	
	# Fallback: look through children
	if chunk_generator.has_node("ChunkContainer"):
		var container = chunk_generator.get_node("ChunkContainer")
		for child in container.get_children():
			if child.name.begins_with("Chunk_%d" % index):
				return child
	
	return null

func _get_valid_spawn_point(chunk: Node) -> Vector2:
	var attempts = 0
	var max_attempts = 10
	
	while attempts < max_attempts:
		attempts += 1
		
		# Try to get spawn points from chunk
		var spawn_points: Array[Vector2] = []
		if chunk.has_method("get_spawn_points"):
			spawn_points = chunk.get_spawn_points()
		elif chunk.has_node("EnemySpawnContainer"):
			var spawn_container = chunk.get_node("EnemySpawnContainer")
			for child in spawn_container.get_children():
				if child is Marker2D:
					spawn_points.append(child.global_position)
		
		if spawn_points.size() == 0:
			# Generate random spawn points within chunk bounds
			var chunk_bounds = Rect2()
			if chunk.has_method("get_chunk_bounds"):
				chunk_bounds = chunk.get_chunk_bounds()
			else:
				# Estimate bounds
				chunk_bounds = Rect2(chunk.global_position, Vector2(chunk_generator.chunk_width, 600))
			
			spawn_points = [_generate_random_point_in_bounds(chunk_bounds) for _ in range(3)]
		
		# Filter points based on distance from player
		var valid_points: Array[Vector2] = []
		var player_pos = player.global_position if player else Vector2.ZERO
		
		for point in spawn_points:
			var world_point = point + chunk.global_position if point != Vector2.ZERO else point
			var distance_to_player = world_pos.distance_to(player_pos)
			
			if distance_to_player >= min_distance_from_player:
				valid_points.append(world_point)
		
		if valid_points.size() > 0:
			return valid_points[randi() % valid_points.size()]
	
	return Vector2.ZERO  # Invalid point

func _generate_random_point_in_bounds(bounds: Rect2) -> Vector2:
	var x = randf_range(bounds.position.x, bounds.position.x + bounds.size.x)
	var y = randf_range(bounds.position.y, bounds.position.y + bounds.size.y)
	return Vector2(x, y)

func _spawn_goat(spawn_point: Vector2, chunk: Node) -> void:
	if not goat_scene:
		push_error("Goat scene not set in GoatSpawner")
		return
	
	var goat = goat_scene.instantiate()
	goat.global_position = spawn_point
	
	# Apply era-specific modifiers if applicable
	var era = "basic"
	if chunk.has_property("chunk_type"):
		era = chunk.chunk_type
	_apply_era_modifiers(goat, era)
	
	# Add to active goats list
	active_goats.append(goat)
	
	# Connect to signals if goat supports them
	if goat.has_signal("collected"):
		goat.collected.connect(func(): _on_goat_collected(goat))
	elif goat.has_method("_collect"):
		# Override the collect method to track collection
		var original_collect = goat._collect
		goat._collect = func(player):
			_on_goat_collected(goat)
			if original_collect:
				original_collect.callv(goat, [player])
	
	# Add to scene (assuming spawner's parent is the main scene)
	get_parent().add_child(goat)
	
	goat_spawned.emit(goat, spawn_point)

func _apply_era_modifiers(goat: Node, era: String) -> void:
	match era:
		"forest":
			# Forest goats might be harder to spot or worth more
			if goat.has_method("set_forest_variant"):
				goat.set_forest_variant(true)
		"ruins":
			# Ruins goats might be mechanical or have different behavior
			if goat.has_method("set_mechanical_variant"):
				goat.set_mechanical_variant(true)
		"tech":
			# Tech goats might be robotic or faster
			if goat.has_method("set_tech_variant"):
				goat.set_tech_variant(true)

func _on_chunk_generated(chunk_id: int, chunk_type: String) -> void:
	# Reset spawn counter for new chunk if it's the current target
	if chunk_id == last_chunk_processed:
		goats_spawned_in_current_chunk = 0

func _on_generation_complete() -> void:
	# Called when initial generation is done
	time_since_last_spawn = base_spawn_interval  # Start fresh

func _cleanup_inactive_goats() -> void:
	var goats_to_remove: Array[Node] = []
	
	for goat in active_goats:
		if not is_instance_valid(goat):
			goats_to_remove.append(goat)
		elif goat.is_in_group("collected") or goat.is_in_group("removed"):
			goats_to_remove.append(goat)
	
	for goat in goats_to_remove:
		active_goats.erase(goat)
		if is_instance_valid(goat):
			goat.queue_free()

func _on_goat_collected(goat: Node) -> void:
	if goat in active_goats:
		active_goats.erase(goat)
	goat_collected.emit(goat)
	
	# Award goat to player via GameManager
	if game_manager:
		if game_manager.has_method("add_goat"):
			game_manager.add_goat(1)
		elif game_manager.has_property("goats"):
			game_manager.goats += 1
	
	# Optional: Spawn cheese at collection point
	_spawn_cheese_at_position(goat.global_position)

func _spawn_cheese_at_position(position: Vector2) -> void:
	var cheese_scene = preload("res://Godot/Scenes/Entities/Items/Cheese.tscn")
	if cheese_scene:
		var cheese = cheese_scene.instantiate()
		cheese.global_position = position
		get_parent().add_child(cheese)

# Public methods
func force_spawn_goat() -> void:
	time_since_last_spawn = base_spawn_interval  # Trigger immediate spawn attempt

func set_spawn_rate(multiplier: float) -> void:
	base_spawn_interval *= multiplier

func get_active_goat_count() -> int:
	var count = 0
	for goat in active_goats:
		if is_instance_valid(goat):
			count += 1
	return count

func get_goats_spawned_in_chunk() -> int:
	return goats_spawned_in_current_chunk

func reset_spawner() -> void:
	time_since_last_spawn = 0.0
	goats_spawned_in_current_chunk = 0
	last_chunk_processed = -1
	
	# Clear active goats
	for goat in active_goats:
		if is_instance_valid(goat):
			goat.queue_free()
	active_goats.clear()