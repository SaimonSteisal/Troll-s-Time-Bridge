extends Node2D
class_name LevelBoundaryBuilder

@export var thickness: float = 64.0
@export_flags_2d_physics var collision_layer: int = 1
@export_flags_2d_physics var collision_mask: int = 0
@export var auto_rebuild_on_ready: bool = false
@export var use_tile_layer_bounds: bool = true
@export var target_tile_layer_path: NodePath
@export var world_rect_override: Rect2 = Rect2(0.0, 0.0, 0.0, 0.0)


func _ready() -> void:
	if not auto_rebuild_on_ready:
		return

	if use_tile_layer_bounds:
		var tile_layer: TileMapLayer = get_node_or_null(target_tile_layer_path) as TileMapLayer
		if tile_layer != null:
			rebuild_from_tile_layer(tile_layer)
			return

	if world_rect_override.size.x > 0.0 and world_rect_override.size.y > 0.0:
		rebuild_from_world_rect(world_rect_override)


func rebuild_from_tile_layer(tile_layer: TileMapLayer) -> void:
	var used_rect: Rect2i = tile_layer.get_used_rect()
	if used_rect.size == Vector2i.ZERO:
		return

	var tile_size: Vector2 = Vector2(tile_layer.tile_set.tile_size) if tile_layer.tile_set != null else Vector2(64.0, 64.0)
	var world_rect: Rect2 = Rect2(Vector2(used_rect.position) * tile_size, Vector2(used_rect.size) * tile_size)
	rebuild_from_world_rect(world_rect)


func rebuild_from_world_rect(world_rect: Rect2) -> void:
	for child: Node in get_children():
		child.queue_free()
	if world_rect.size.x <= 0.0 or world_rect.size.y <= 0.0:
		return

	_create_wall(
		"TopWall",
		Vector2(world_rect.position.x + (world_rect.size.x * 0.5), world_rect.position.y - (thickness * 0.5)),
		Vector2(world_rect.size.x + (thickness * 2.0), thickness)
	)
	_create_wall(
		"BottomWall",
		Vector2(world_rect.position.x + (world_rect.size.x * 0.5), world_rect.end.y + (thickness * 0.5)),
		Vector2(world_rect.size.x + (thickness * 2.0), thickness)
	)
	_create_wall(
		"LeftWall",
		Vector2(world_rect.position.x - (thickness * 0.5), world_rect.position.y + (world_rect.size.y * 0.5)),
		Vector2(thickness, world_rect.size.y)
	)
	_create_wall(
		"RightWall",
		Vector2(world_rect.end.x + (thickness * 0.5), world_rect.position.y + (world_rect.size.y * 0.5)),
		Vector2(thickness, world_rect.size.y)
	)


func rebuild_from_tile_bounds(origin_cell: Vector2i, dimensions: Vector2i, tile_size: int) -> void:
	var world_rect: Rect2 = Rect2(Vector2(origin_cell) * tile_size, Vector2(dimensions) * tile_size)
	rebuild_from_world_rect(world_rect)


func _create_wall(wall_name: String, wall_position: Vector2, wall_size: Vector2) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = wall_name
	body.collision_layer = collision_layer
	body.collision_mask = collision_mask
	body.position = wall_position

	var collision_shape: CollisionShape2D = CollisionShape2D.new()
	var rectangle_shape: RectangleShape2D = RectangleShape2D.new()
	rectangle_shape.size = wall_size
	collision_shape.shape = rectangle_shape
	body.add_child(collision_shape)
	add_child(body)
