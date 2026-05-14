# Godot/Scripts/LevelGenerator/LevelChunk.gd
extends Node2D
class_name LevelChunk

@export var chunk_width: float = 800.0
@export var chunk_height: float = 600.0
@export var difficulty: int = 1

var chunk_id: int = -1
var chunk_type: String = "basic"
var spawn_points: Array[Vector2] = []
var shadow_zones: Array[Rect2] = []
var enemies_spawned: bool = false

@onready var ground_container: Node2D = $GroundContainer
@onready var platform_container: Node2D = $PlatformContainer
@onready var shadow_container: Node2D = $ShadowContainer
@onready var enemy_spawn_container: Node2D = $EnemySpawnContainer
@onready var collision_container: Node2D = $CollisionContainer

func _ready() -> void:
	spawn_points.clear()
	shadow_zones.clear()

func setup(chunk_id: int, type: String, diff: int) -> void:
	self.chunk_id = chunk_id
	self.chunk_type = type
	self.difficulty = diff
	_generate_chunk_layout()

func _generate_chunk_layout() -> void:
	match chunk_type:
		"basic":
			_generate_basic_layout()
		"forest":
			_generate_forest_layout()
		"ruins":
			_generate_ruins_layout()
		"tech":
			_generate_tech_layout()

func _generate_basic_layout() -> void:
	_create_ground_segment(0, chunk_height - 40, chunk_width, 40)
	_create_floating_platforms_basic()
	_create_basic_shadow_zones()

func _generate_forest_layout() -> void:
	_create_ground_segment(0, chunk_height - 40, chunk_width, 40)
	_create_forest_platforms()
	_create_forest_shadow_zones()

func _generate_ruins_layout() -> void:
	_create_ground_segment(0, chunk_height - 40, chunk_width, 40)
	_create_ruins_platforms()
	_create_ruins_shadow_zones()

func _generate_tech_layout() -> void:
	_create_ground_segment(0, chunk_height - 40, chunk_width, 40)
	_create_tech_platforms()
	_create_tech_shadow_zones()

func _create_ground_segment(x: float, y: float, width: float, height: float) -> void:
	var ground = StaticBody2D.new()
	ground.name = "Ground"
	ground.position = Vector2(x + width / 2, y + height / 2)

	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(width, height)
	collision.shape = shape
	ground.add_child(collision)

	var sprite = Sprite2D.new()
	sprite.modulate = Color(0.4, 0.3, 0.2)
	var texture: Texture2D = _load_texture_safe("res://Godot/Resources/Tiles/GroundTile.png")
	if texture != null:
		sprite.texture = texture
	ground.add_child(sprite)

	collision_container.add_child(ground)

func _create_floating_platforms_basic() -> void:
	var platform_count = 2 + randi() % 3
	
	for i in platform_count:
		var x_pos = 100 + (chunk_width - 200) * float(i) / float(platform_count)
		var y_pos = chunk_height * (0.4 + randf() * 0.3)
		var width = 80 + randf() * 60
		
		_create_one_way_platform(x_pos, y_pos, width)

func _create_one_way_platform(x: float, y: float, width: float) -> void:
	var platform = StaticBody2D.new()
	platform.name = "Platform_%d" % randi()
	platform.position = Vector2(x, y)
	platform.collision_layer = 0
	platform.collision_mask = 0
	
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(width, 10)
	collision.shape = shape
	platform.add_child(collision)
	
	var one_way = CollisionShape2D.new()
	var one_way_shape = RectangleShape2D.new()
	one_way_shape.size = Vector2(width, 5)
	one_way.position = Vector2(0, -5)
	one_way.shape = one_way_shape
	one_way.one_way_collision = true
	platform.add_child(one_way)
	
	var sprite = Sprite2D.new()
	sprite.modulate = Color(0.5, 0.4, 0.3)
	platform.add_child(sprite)
	
	platform_container.add_child(platform)

func _create_basic_shadow_zones() -> void:
	_add_shadow_zone(chunk_width * 0.2, chunk_height * 0.6, 100, 150)
	_add_shadow_zone(chunk_width * 0.7, chunk_height * 0.7, 80, 120)

func _create_forest_platforms() -> void:
	_create_floating_platforms_basic()
	_create_vertical_platforms()

func _create_vertical_platforms() -> void:
	var heights = [chunk_height * 0.3, chunk_height * 0.5, chunk_height * 0.7]
	
	for h in heights:
		var x_pos = 150 + randf() * (chunk_width - 300)
		_create_one_way_platform(x_pos, h, 60 + randf() * 40)

func _create_forest_shadow_zones() -> void:
	_add_shadow_zone(50, chunk_height * 0.5, 120, 200)
	_add_shadow_zone(chunk_width * 0.5, chunk_height * 0.4, 100, 180)
	_add_shadow_zone(chunk_width - 150, chunk_height * 0.6, 100, 150)

func _create_ruins_platforms() -> void:
	var positions = [
		Vector2(100, chunk_height * 0.6),
		Vector2(300, chunk_height * 0.4),
		Vector2(500, chunk_height * 0.7),
		Vector2(650, chunk_height * 0.5)
	]
	
	for pos in positions:
		_create_one_way_platform(pos.x, pos.y, 70 + randf() * 50)

func _create_ruins_shadow_zones() -> void:
	_add_shadow_zone(80, chunk_height * 0.5, 150, 180)
	_add_shadow_zone(chunk_width * 0.6, chunk_height * 0.3, 120, 200)
	_add_shadow_zone(chunk_width - 120, chunk_height * 0.4, 100, 170)

func _create_tech_platforms() -> void:
	var y_levels = [chunk_height * 0.35, chunk_height * 0.5, chunk_height * 0.65]
	
	for i in y_levels.size():
		var x_pos = 100 + i * 200
		_create_tech_platform(x_pos, y_levels[i], 100)

func _create_tech_platform(x: float, y: float, width: float) -> void:
	_create_one_way_platform(x, y, width)

func _create_tech_shadow_zones() -> void:
	_add_shadow_zone(50, chunk_height * 0.2, 140, 160)
	_add_shadow_zone(chunk_width * 0.4, chunk_height * 0.4, 130, 180)
	_add_shadow_zone(chunk_width - 100, chunk_height * 0.3, 110, 150)

func _add_shadow_zone(x: float, y: float, width: float, height: float) -> void:
	var zone = Rect2(x, y, width, height)
	shadow_zones.append(zone)
	
	var shadow_visual = ColorRect.new()
	shadow_visual.position = Vector2(x, y)
	shadow_visual.size = Vector2(width, height)
	shadow_visual.color = Color(0.1, 0.1, 0.2, 0.3)
	shadow_container.add_child(shadow_visual)
	
	if GameManager.has_node("DayNightCycle"):
		var cycle = GameManager.get_node("DayNightCycle")
		cycle.register_shadow_zone(zone)

func add_enemy_spawn_point(pos: Vector2) -> void:
	spawn_points.append(pos)
	
	var marker = Marker2D.new()
	marker.position = pos
	marker.name = "SpawnPoint_%d" % spawn_points.size()
	enemy_spawn_container.add_child(marker)

func get_spawn_points() -> Array[Vector2]:
	return spawn_points.duplicate()

func get_shadow_zones() -> Array[Rect2]:
	return shadow_zones.duplicate()

func get_chunk_bounds() -> Rect2:
	return Rect2(global_position, Vector2(chunk_width, chunk_height))

func cleanup() -> void:
	if GameManager.has_node("DayNightCycle"):
		var cycle = GameManager.get_node("DayNightCycle")
		for zone in shadow_zones:
			cycle.unregister_shadow_zone(zone)
	
	for child in get_children():
		child.queue_free()


func _load_texture_safe(path: String) -> Texture2D:
	var local_path: String = path.replace("res://", "")
	if FileAccess.file_exists(local_path):
		var resource: Resource = load(path)
		if resource is Texture2D:
			return resource as Texture2D
	push_warning("LevelChunk: Missing texture at %s" % path)
	return null
