extends Node2D
class_name LevelBoundaryBuilder

@export var thickness: float = 64.0
@export_flags_2d_physics var collision_layer: int = 1
@export_flags_2d_physics var collision_mask: int = 0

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
	body.add_to_group("walls")
	body.position = wall_position

	var collision_shape: CollisionShape2D = CollisionShape2D.new()
	var rectangle_shape: RectangleShape2D = RectangleShape2D.new()
	rectangle_shape.size = wall_size
	collision_shape.shape = rectangle_shape
	body.add_child(collision_shape)
	add_child(body)
