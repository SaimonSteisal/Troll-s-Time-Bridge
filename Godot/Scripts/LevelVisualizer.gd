@tool
class_name LevelVisualizer
extends Node2D

## LevelVisualizer.gd
## Hybrid 2D Level Texturing System for Mobile Roguelike
## 
## ARCHITECTURE:
## 1. Uses TileMapLayer for base grid (collisions & navigation)
## 2. Generates Polygon2D overlays with NoiseTexture2D for "flavor"
## 3. Creates "Cheese Stains" near Troll dens and "Lush Grass" near Goat spawns
## 4. Optimized for mobile: Uses CanvasGroup to batch draw calls
##
## LORE INTEGRATION:
## - Green noise = Lush grazing areas (guides Troll to goats)
## - Yellow/Gooey noise = Cheese stains (Troll's favorite scent)
## - Visual feedback helps players identify high-value zones subconsciously

# -- Configuration --

@export var tile_map_layer: TileMapLayer
@export var noise_texture_size: Vector2i = Vector2i(512, 512)
@export var noise_scale: float = 0.05
@export var cheese_threshold: float = 0.6
@export var grass_threshold: float = 0.5
@export var blend_smoothness: float = 0.3

# Noise instances for different terrain types
var cheese_noise: FastNoiseLite
var grass_noise: FastNoiseLite

# Cached textures
var cheese_texture: ImageTexture
var grass_texture: ImageTexture

# Overlay container for performance batching
var overlay_container: CanvasGroup
var generated_overlays: Array[Node2D] = []

# Reference to level data structure (from DungeonComposer)
var level_data: Dictionary = {}

# -- Signals --
signal texture_generation_completed
signal overlay_generation_completed

func _ready() -> void:
	_initialize_noises()
	_setup_overlay_container()
	
	if Engine.is_editor_hint():
		# Auto-generate in editor for preview
		generate_all_overlays()

func _initialize_noises() -> void:
	cheese_noise = FastNoiseLite.new()
	cheese_noise.seed = randi()
	cheese_noise.frequency = 0.03
	cheese_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	cheese_noise.domain_warp_enabled = true
	
	grass_noise = FastNoiseLite.new()
	grass_noise.seed = randi() + 1
	grass_noise.frequency = 0.04
	grass_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	grass_noise.domain_warp_enabled = true

func _setup_overlay_container() -> void:
	overlay_container = CanvasGroup.new()
	overlay_container.name = "TerrainOverlays"
	add_child(overlay_container)

## Main entry point: Accepts LevelData and generates all visual layers
func generate_visuals_from_level_data(data: Dictionary) -> void:
	level_data = data
	generate_all_overlays()

## Core generation function: Creates hybrid tiling with noise overlays
func generate_all_overlays() -> void:
	_clear_existing_overlays()
	
	if level_data.is_empty():
		push_warning("LevelVisualizer: No level data provided")
		return
	
	# Step 1: Generate base TileMap terrain if TileMapLayer is assigned
	if tile_map_layer != null:
		_generate_base_tilemap()
	
	# Step 2: Find hotspots using noise
	var goat_positions: Array[Vector2] = _extract_goat_positions()
	var troll_den_position: Vector2 = _extract_troll_den_position()
	
	# Step 3: Generate noise masks for hotspots
	if goat_positions.size() > 0:
		_spawn_grass_overlays(goat_positions)
	
	if troll_den_position != Vector2.ZERO:
		_spawn_cheese_overlays(troll_den_position)
	
	# Step 4: Blend overlapping areas
	_blend_overlay_edges()
	
	overlay_generation_completed.emit()

func _generate_base_tilemap() -> void:
	if level_data.has("grid"):
		var grid: Array = level_data["grid"]
		var floor_tile_id: int = 0  # Configure based on your TileSet
		var wall_tile_id: int = 1
		
		for y: int in range(grid.size()):
			for x: int in range(grid[y].size()):
				var cell_value = grid[y][x]
				if cell_value == 1:  # Floor
					tile_map_layer.set_cell(Vector2i(x, y), floor_tile_id)
				elif cell_value == 2:  # Wall
					tile_map_layer.set_cell(Vector2i(x, y), wall_tile_id)
		
		# Use terrain connection for smooth edges - requires proper autotile coordinates
		# Note: set_cells_terrain_connect needs tile_set, layer, and coordination array
		# This is a simplified version - full implementation requires TileSet configuration
		pass

func _extract_goat_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	if level_data.has("entities"):
		var entities: Array = level_data["entities"]
		for entity in entities:
			if entity.get("type") == "Goat" or entity.get("type") == "goat":
				positions.append(entity["position"])
	return positions

func _extract_troll_den_position() -> Vector2:
	if level_data.has("troll_den"):
		return level_data["troll_den"]
	# Fallback: center of level
	if level_data.has("bounds"):
		var bounds: Rect2 = level_data["bounds"]
		return bounds.get_center()
	return Vector2.ZERO

func _spawn_grass_overlays(goat_positions: Array[Vector2]) -> void:
	for goat_pos in goat_positions:
		var hotspot_rect: Rect2 = Rect2(
			goat_pos - Vector2(150, 150),
			Vector2(300, 300)
		)
		
		var polygon: Polygon2D = _create_noise_polygon(
			hotspot_rect,
			grass_noise,
			grass_color_from_noise(),
			grass_threshold
		)
		
		if polygon != null:
			overlay_container.add_child(polygon)
			generated_overlays.append(polygon)

func _spawn_cheese_overlays(troll_den_pos: Vector2) -> void:
	var hotspot_rect: Rect2 = Rect2(
		troll_den_pos - Vector2(200, 200),
		Vector2(400, 400)
	)
	
	var polygon: Polygon2D = _create_noise_polygon(
		hotspot_rect,
		cheese_noise,
		cheese_color_from_noise(),
		cheese_threshold
	)
	
	if polygon != null:
		overlay_container.add_child(polygon)
		generated_overlays.append(polygon)

func _create_noise_polygon(rect: Rect2, noise: FastNoiseLite, color: Color, threshold: float) -> Polygon2D:
	var image: Image = Image.create(noise_texture_size.x, noise_texture_size.y, false, Image.FORMAT_RGBA8)
	
	var scale_factor: Vector2 = Vector2(
		float(noise_texture_size.x) / rect.size.x,
		float(noise_texture_size.y) / rect.size.y
	)
	
	for y: int in noise_texture_size.y:
		for x: int in noise_texture_size.x:
			var world_pos: Vector2 = rect.position + Vector2(
				float(x) / scale_factor.x,
				float(y) / scale_factor.y
			)
			
			var noise_value: float = noise.get_noise_2d(world_pos.x, world_pos.y)
			var normalized: float = (noise_value + 1.0) * 0.5
			
			if normalized > threshold:
				var alpha: float = smoothstep(threshold, threshold + blend_smoothness, normalized)
				var final_color: Color = color
				final_color.a = alpha
				image.set_pixel(x, y, final_color)
			else:
				image.set_pixel(x, y, Color.TRANSPARENT)
	
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	
	var polygon: Polygon2D = Polygon2D.new()
	polygon.polygon = PackedVector2Array([
		rect.position,
		rect.position + Vector2(rect.size.x, 0),
		rect.position + rect.size,
		rect.position + Vector2(0, rect.size.y)
	])
	polygon.texture = texture
	polygon.texture_scale = Vector2.ONE
	polygon.offset = rect.position
	
	return polygon

func grass_color_from_noise() -> Color:
	return Color(0.1, 0.6, 0.2, 0.7)

func cheese_color_from_noise() -> Color:
	return Color(0.9, 0.8, 0.1, 0.6)

func _blend_overlay_edges() -> void:
	for overlay in generated_overlays:
		if overlay is Polygon2D:
			overlay.material = _create_blend_shader_material()

func _create_blend_shader_material() -> ShaderMaterial:
	var shader: Shader = load("res://Godot/Shaders/cheese_stain_shader.gdshader")
	if shader == null:
		push_error("Blend shader not found!")
		return null
	
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("blend_factor", 0.5)
	
	return material

func _clear_existing_overlays() -> void:
	for overlay in generated_overlays:
		if is_instance_valid(overlay):
			overlay.queue_free()
	generated_overlays.clear()

## Utility: Generate standalone noise texture for debugging or pre-caching
func generate_standalone_noise_texture(noise: FastNoiseLite, size: Vector2i, threshold: float) -> ImageTexture:
	var image: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	
	for y: int in size.y:
		for x: int in size.x:
			var noise_value: float = noise.get_noise_2d(float(x), float(y))
			var normalized: float = (noise_value + 1.0) * 0.5
			
			if normalized > threshold:
				var alpha: float = smoothstep(threshold, threshold + blend_smoothness, normalized)
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
			else:
				image.set_pixel(x, y, Color.TRANSPARENT)
	
	return ImageTexture.create_from_image(image)

## Performance optimization: Batch all overlays into single draw call
func optimize_for_mobile() -> void:
	# Ensure all overlays are children of CanvasGroup for batching
	if overlay_container == null:
		_setup_overlay_container()
	
	for child in get_children():
		if child is Polygon2D and child.get_parent() != overlay_container:
			child.reparent(overlay_container)
