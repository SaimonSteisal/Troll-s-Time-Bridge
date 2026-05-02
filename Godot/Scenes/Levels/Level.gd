extends Node2D

@export var arena_size: Vector2 = Vector2(1280.0, 720.0)
@export var wall_thickness: float = 32.0
@export var wall_segment_length: float = 64.0

@onready var walls_container: Node2D = %Walls

func _ready() -> void:
	_build_wall_perimeter()

func _build_wall_perimeter() -> void:
	for child: Node in walls_container.get_children():
		child.queue_free()

	var half_w: float = arena_size.x * 0.5
	var half_h: float = arena_size.y * 0.5

	var x_steps: int = int(ceil(arena_size.x / wall_segment_length))
	var y_steps: int = int(ceil(arena_size.y / wall_segment_length))

	for x_index: int in x_steps + 1:
		var x_pos: float = -half_w + float(x_index) * wall_segment_length
		_spawn_wall_segment(Vector2(x_pos, -half_h))
		_spawn_wall_segment(Vector2(x_pos, half_h))

	for y_index: int in y_steps + 1:
		var y_pos: float = -half_h + float(y_index) * wall_segment_length
		_spawn_wall_segment(Vector2(-half_w, y_pos))
		_spawn_wall_segment(Vector2(half_w, y_pos))

func _spawn_wall_segment(segment_position: Vector2) -> void:
	var wall_body: StaticBody2D = StaticBody2D.new()
	wall_body.position = segment_position
	wall_body.collision_layer = 1
	wall_body.collision_mask = 0

	var wall_shape: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(wall_thickness, wall_thickness)
	wall_shape.shape = shape
	wall_body.add_child(wall_shape)

	var wall_sprite: Sprite2D = Sprite2D.new()
	var wall_texture: PlaceholderTexture2D = PlaceholderTexture2D.new()
	wall_texture.size = Vector2i(int(wall_thickness), int(wall_thickness))
	wall_sprite.texture = wall_texture
	wall_sprite.modulate = Color(0.45, 0.45, 0.45, 1.0)
	wall_body.add_child(wall_sprite)

	walls_container.add_child(wall_body)
