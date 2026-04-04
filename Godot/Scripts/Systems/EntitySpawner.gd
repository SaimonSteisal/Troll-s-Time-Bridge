class_name EntitySpawner
extends Node

## EntitySpawner - Lore-Accurate Spawning System for the Troll Roguelike
## Handles intelligent placement of enemies, items, structures, and secrets
## Special focus on "The Guarded Pasture" room type: goats in center, sleeping guards on perimeter, hidden cheese/shrine

@export var enemy_scenes: Dictionary = {
	"thief": preload("res://Godot/Scenes/Entities/Enemies/Thief.tscn"),
	"peasant": preload("res://Godot/Scenes/Entities/Enemies/Peasant.tscn"),
	"archer": preload("res://Godot/Scenes/Entities/Enemies/Archer.tscn"),
	"knight": preload("res://Godot/Scenes/Entities/Enemies/Knight.tscn"),
	"mage": preload("res://Godot/Scenes/Entities/Enemies/Mage.tscn"),
	"boss_head": preload("res://Godot/Scenes/Entities/Enemies/BossHead.tscn")
}

@export var item_scenes: Dictionary = {
	"goat": preload("res://Godot/Scenes/Entities/Items/Goat.tscn"),
	"cheese": preload("res://Godot/Scenes/Entities/Items/Cheese.tscn"),
	"upgrade_shrine": preload("res://Godot/Scenes/Entities/Items/UpgradeShrine.tscn"),
	"merchant": preload("res://Godot/Scenes/Entities/Items/Merchant.tscn"),
	"portal": preload("res://Godot/Scenes/Entities/Items/Portal.tscn")
}

@export var structure_scenes: Dictionary = {
	"secret_wall": preload("res://Godot/Scenes/Entities/Items/SecretWall.tscn")
}

# Spawn configuration for different room types
var spawn_configurations: Dictionary = {}

signal spawning_complete
signal entity_spawned(entity: Node2D, spawn_type: String)

func _ready() -> void:
	_initialize_spawn_configurations()

## Initialize all spawn configuration templates including lore-specific room types
func _initialize_spawn_configurations() -> void:
	# THE GUARDED PASTURE - Core lore room: Troll steals goats while avoiding guards
	spawn_configurations["guarded_pasture"] = {
		"goat_cluster": {
			"count_min": 3,
			"count_max": 6,
			"pattern": "cluster",
			"cluster_radius": 40.0,
			"entity_type": "goat",
			"description": "Central grouping of goats - the Troll's primary target"
		},
		"perimeter_guards": {
			"count_min": 2,
			"count_max": 4,
			"pattern": "perimeter",
			"perimeter_distance": 120.0,
			"entity_types": ["peasant", "archer"],
			"state": "sleeping",  # Guards start asleep, wake on noise/proximity
			"description": "Sleeping peasants/archers on perimeter - stealth or aggressive approach"
		},
		"hidden_secret": {
			"count": 1,
			"pattern": "nearby_hidden",
			"distance_from_center": 50.0,
			"entity_type": "secret_wall",
			"contains": ["cheese_stash", "upgrade_shrine"],
			"description": "Hidden secret wall concealing cheese or upgrade - rewards exploration"
		}
	}
	
	# Standard room configurations
	spawn_configurations["enemy_camp"] = {
		"enemies": {
			"count_min": 2,
			"count_max": 5,
			"pattern": "scattered",
			"scatter_radius": 80.0,
			"entity_types": ["thief", "peasant", "knight"]
		}
	}
	
	spawn_configurations["treasure_room"] = {
		"items": {
			"count_min": 2,
			"count_max": 4,
			"pattern": "cluster",
			"cluster_radius": 30.0,
			"entity_types": ["cheese", "goat"]
		},
		"guard": {
			"count": 1,
			"pattern": "center",
			"entity_types": ["knight", "mage"]
		}
	}
	
	spawn_configurations["shrine_room"] = {
		"shrine": {
			"count": 1,
			"pattern": "center",
			"entity_type": "upgrade_shrine"
		},
		"guards": {
			"count_min": 1,
			"count_max": 2,
			"pattern": "flanking",
			"entity_types": ["archer"]
		}
	}

## Main spawn function - handles a specific room type with EntityMarkers
func spawn_room(room_type: String, center_position: Vector2, markers: Array[EntityMarker] = []) -> Array[Node2D]:
	var spawned_entities: Array[Node2D] = []
	
	if not spawn_configurations.has(room_type):
		push_warning("Unknown room type: %s. Using default spawn." % room_type)
		return spawned_entities
	
	var config: Dictionary = spawn_configurations[room_type]
	
	# Process each spawn group in the configuration
	for group_name in config:
		var group_config: Dictionary = config[group_name]
		var entities: Array[Node2D] = _spawn_entity_group(group_name, group_config, center_position, markers)
		spawned_entities.append_array(entities)
	
	spawning_complete.emit()
	return spawned_entities

## Spawn a group of entities based on configuration
func _spawn_entity_group(group_name: String, config: Dictionary, center: Vector2, markers: Array[EntityMarker]) -> Array[Node2D]:
	var spawned: Array[Node2D] = []
	var pattern: String = config.get("pattern", "scattered")
	
	match pattern:
		"cluster":
			spawned = _spawn_cluster(config, center)
		"perimeter":
			spawned = _spawn_perimeter(config, center)
		"nearby_hidden":
			spawned = _spawn_hidden_nearby(config, center)
		"scattered":
			spawned = _spawn_scattered(config, center)
		"center":
			spawned = _spawn_at_center(config, center)
		"flanking":
			spawned = _spawn_flanking(config, center)
	
	# Emit signals for each spawned entity
	for entity in spawned:
		entity_spawned.emit(entity, group_name)
	
	return spawned

## Spawn entities in a tight cluster (used for goat groups in Guarded Pasture)
## Gameplay: Creates high-value targets that encourage risky but rewarding plays
func _spawn_cluster(config: Dictionary, center: Vector2) -> Array[Node2D]:
	var spawned: Array[Node2D] = []
	var count: int = randi_range(config.get("count_min", 1), config.get("count_max", 3))
	var radius: float = config.get("cluster_radius", 40.0)
	var entity_type: String = config.get("entity_type", "goat")
	var entity_types: Array[String] = config.get("entity_types", [entity_type])
	
	for i in range(count):
		# Random position within cluster radius
		var angle: float = (TAU / count) * i + randf_range(-0.3, 0.3)  # Slight randomization
		var distance: float = randf_range(radius * 0.3, radius)
		var spawn_pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * distance
		
		# Pick random entity type from available types
		var selected_type: String = entity_types[randi() % entity_types.size()]
		var entity: Node2D = _instantiate_entity(selected_type, spawn_pos)
		
		if entity:
			spawned.append(entity)
	
	return spawned

## Spawn entities in a perimeter pattern (sleeping guards around goats)
## Gameplay: Creates stealth challenge - Troll must navigate between sleeping guards
## Guards can be bypassed silently or eliminated (risk of alerting others)
func _spawn_perimeter(config: Dictionary, center: Vector2) -> Array[Node2D]:
	var spawned: Array[Node2D] = []
	var count: int = randi_range(config.get("count_min", 2), config.get("count_max", 4))
	var perimeter_distance: float = config.get("perimeter_distance", 120.0)
	var entity_types: Array[String] = config.get("entity_types", ["peasant", "archer"])
	var is_sleeping: bool = config.get("state", "sleeping") == "sleeping"
	
	for i in range(count):
		# Evenly distribute around perimeter with slight randomization
		var angle: float = (TAU / count) * i + randf_range(-0.2, 0.2)
		var spawn_pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * perimeter_distance
		
		# Alternate between peasant and archer for variety
		var selected_type: String = entity_types[i % entity_types.size()]
		var entity: Node2D = _instantiate_entity(selected_type, spawn_pos)
		
		if entity:
			# Set sleeping state (custom property on enemy)
			if entity.has_method("set_sleeping"):
				entity.set_sleeping(is_sleeping)
			elif entity.has_variable("is_sleeping"):
				entity.is_sleeping = is_sleeping
			
			# Reduce initial aggro range for sleeping guards
			if entity.has_variable("aggro_range"):
				entity.aggro_range = entity.aggro_range * 0.5  # Half awareness when sleeping
			
			spawned.append(entity)
	
	return spawned

## Spawn hidden secret wall near the center (conceals cheese or shrine)
## Gameplay: Rewards observant players who explore - classic roguelike secret discovery
## Secret wall looks like normal wall until attacked or interacted with
func _spawn_hidden_nearby(config: Dictionary, center: Vector2) -> Array[Node2D]:
	var spawned: Array[Node2D] = []
	var distance: float = config.get("distance_from_center", 50.0)
	var entity_type: String = config.get("entity_type", "secret_wall")
	var contains_options: Array[String] = config.get("contains", ["cheese_stash"])
	
	# Pick a random direction for the secret
	var angle: float = randf_range(0, TAU)
	var spawn_pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * distance
	
	# Spawn the secret wall
	var entity: Node2D = _instantiate_entity(entity_type, spawn_pos)
	if entity:
		# Store what's hidden behind the secret wall
		var hidden_content: String = contains_options[randi() % contains_options.size()]
		if entity.has_variable("hidden_content"):
			entity.hidden_content = hidden_content
		elif entity.has_method("set_hidden_content"):
			entity.set_hidden_content(hidden_content)
		
		# Make it visually blend with regular walls
		if entity is Sprite2D or entity.has_node("Sprite2D"):
			var sprite: Sprite2D = entity.get_node_or_null("Sprite2D") if entity is Node else entity as Sprite2D
			if sprite:
				sprite.modulate = Color(0.9, 0.9, 0.9)  # Slightly different shade
		
		spawned.append(entity)
	
	return spawned

## Spawn entities in scattered pattern (standard enemy placement)
func _spawn_scattered(config: Dictionary, center: Vector2) -> Array[Node2D]:
	var spawned: Array[Node2D] = []
	var count: int = randi_range(config.get("count_min", 1), config.get("count_max", 3))
	var radius: float = config.get("scatter_radius", 80.0)
	var entity_types: Array[String] = config.get("entity_types", ["thief"])
	
	for i in range(count):
		var angle: float = randf_range(0, TAU)
		var distance: float = randf_range(radius * 0.2, radius)
		var spawn_pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * distance
		
		var selected_type: String = entity_types[randi() % entity_types.size()]
		var entity: Node2D = _instantiate_entity(selected_type, spawn_pos)
		
		if entity:
			spawned.append(entity)
	
	return spawned

## Spawn single entity at exact center
func _spawn_at_center(config: Dictionary, center: Vector2) -> Array[Node2D]:
	var spawned: Array[Node2D] = []
	var entity_type: String = config.get("entity_type", "")
	var entity_types: Array[String] = config.get("entity_types", [entity_type])
	
	if entity_types.is_empty():
		return spawned
	
	var selected_type: String = entity_types[randi() % entity_types.size()]
	var entity: Node2D = _instantiate_entity(selected_type, center)
	
	if entity:
		spawned.append(entity)
	
	return spawned

## Spawn entities in flanking positions (left and right of center)
func _spawn_flanking(config: Dictionary, center: Vector2) -> Array[Node2D]:
	var spawned: Array[Node2D] = []
	var count: int = randi_range(config.get("count_min", 1), config.get("count_max", 2))
	var offset_distance: float = config.get("offset_distance", 60.0)
	var entity_types: Array[String] = config.get("entity_types", ["archer"])
	
	for i in range(count):
		# Flank left (-1) or right (+1)
		var direction: int = -1 if i == 0 else 1
		var spawn_pos: Vector2 = center + Vector2(direction * offset_distance, randf_range(-20, 20))
		
		var selected_type: String = entity_types[i % entity_types.size()]
		var entity: Node2D = _instantiate_entity(selected_type, spawn_pos)
		
		if entity:
			spawned.append(entity)
	
	return spawned

## Instantiate an entity from the scene dictionary
func _instantiate_entity(entity_type: String, position: Vector2) -> Node2D:
	var scene: PackedScene = null
	
	# Check enemy scenes first
	if enemy_scenes.has(entity_type):
		scene = enemy_scenes[entity_type]
	# Then item scenes
	elif item_scenes.has(entity_type):
		scene = item_scenes[entity_type]
	# Then structure scenes
	elif structure_scenes.has(entity_type):
		scene = structure_scenes[entity_type]
	
	if not scene:
		push_error("No scene found for entity type: %s" % entity_type)
		return null
	
	var entity := scene.instantiate() as Node2D
	if entity:
		entity.global_position = position
		add_child(entity)
	
	return entity

## Use EntityMarkers to define spawn points - clean separation of data and logic
## Markers can be placed in editor or generated procedurally
func spawn_from_markers(markers: Array[EntityMarker]) -> Array[Node2D]:
	var spawned: Array[Node2D] = []
	
	for marker in markers:
		var spawn_data: Dictionary = marker.get_spawn_data()
		var marker_type: String = marker.get_marker_type()
		var position: Vector2 = marker.global_position
		
		# Override position from marker
		if spawn_data.has("position"):
			position = spawn_data.position
		
		var entity_type: String = spawn_data.get("entity_type", "")
		if entity_type.is_empty():
			entity_type = marker_type
		
		if not entity_type.is_empty():
			var entity: Node2D = _instantiate_entity(entity_type, position)
			if entity:
				# Apply any additional spawn data
				for key in spawn_data:
					if key != "position" and key != "entity_type" and entity.has_variable(key):
						entity.set(key, spawn_data[key])
				
				spawned.append(entity)
		
		# Remove marker after spawning (optional cleanup)
		if marker.should_autoremove():
			marker.queue_free()
	
	return spawned

## Specialized function for "The Guarded Pasture" room
## This is the signature room type for our Troll-goat-cheese lore
## Returns spawned entities organized by role for gameplay logic
func spawn_guarded_pasture(center: Vector2) -> Dictionary:
	var result: Dictionary = {
		"goats": [],
		"guards": [],
		"secrets": []
	}
	
	# 1. Spawn central goat cluster (the prize)
	var goat_config: Dictionary = spawn_configurations["guarded_pasture"]["goat_cluster"]
	result.goats = _spawn_cluster(goat_config, center)
	
	# 2. Spawn perimeter guards (the challenge)
	var guard_config: Dictionary = spawn_configurations["guarded_pasture"]["perimeter_guards"]
	result.guards = _spawn_perimeter(guard_config, center)
	
	# 3. Spawn hidden secret (the bonus reward)
	var secret_config: Dictionary = spawn_configurations["guarded_pasture"]["hidden_secret"]
	result.secrets = _spawn_hidden_nearby(secret_config, center)
	
	# Design notes for gameplay balance:
	# - Goats clustered = tempting target, forces commitment
	# - Sleeping guards = risk/reward stealth vs combat
	# - Hidden secret = rewards exploration, adds replayability
	# - Archer + Peasant mix = ranged and melee threats
	
	return result

## Utility: Get recommended spawn count based on era difficulty
func get_spawn_count_for_difficulty(difficulty: int, base_count: int) -> int:
	var multiplier: float = 1.0 + (float(difficulty) / 10.0) * 0.5
	return int(float(base_count) * multiplier)

## Utility: Clear all spawned entities (for level regeneration)
func clear_all_spawned() -> void:
	for child in get_children():
		if child is Node2D and child is not EntityMarker:
			child.queue_free()
