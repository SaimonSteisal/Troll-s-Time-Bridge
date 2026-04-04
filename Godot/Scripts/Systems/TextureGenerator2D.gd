class_name TextureGenerator2D
extends Node

## Generates procedural 2D textures for terrain using FastNoiseLite
## Optimized for mobile - creates visual guides for gameplay elements
## Specifically generates "Cheese Stain" and "Lush Grass" patterns around Goat spawn points

@export var output_directory: String = "res://generated_assets/"
@export var texture_size: Vector2i = Vector2i(512, 512)
@export var noise_scale: float = 0.02
@export var cheese_stain_intensity: float = 0.8
@export var grass_intensity: float = 0.6

# Noise generators for different terrain features
var _cheese_noise: FastNoiseLite
var _grass_noise: FastNoiseLite
var _blend_noise: FastNoiseLite

signal texture_generated(texture_path: String)
signal generation_complete(textures: Array[String])

func _ready() -> void:
	_setup_noise_generators()

## Initialize all noise generators with optimized settings for mobile
func _setup_noise_generators() -> void:
	# Cheese stain noise - warm, organic blobs
	_cheese_noise = FastNoiseLite.new()
	_cheese_noise.seed = randi()
	_cheese_noise.frequency = 0.03
	_cheese_noise.fractal_octaves = 2
	_cheese_noise.fractal_lacunarity = 2.0
	_cheese_noise.fractal_gain = 0.5
	
	# Grass noise - finer, more detailed pattern
	_grass_noise = FastNoiseLite.new()
	_grass_noise.seed = randi() + 1
	_grass_noise.frequency = 0.08
	_grass_noise.fractal_octaves = 3
	_grass_noise.fractal_lacunarity = 2.0
	_grass_noise.fractal_gain = 0.4
	
	# Blend noise for smooth transitions
	_blend_noise = FastNoiseLite.new()
	_blend_noise.seed = randi() + 2
	_blend_noise.frequency = 0.05
	_blend_noise.fractal_octaves = 1

## Generate terrain texture based on level data with goat spawn points
## Creates visual "cheese stains" and "lush grass" around goat areas to guide the Troll player
func generate_terrain_texture(level_data: Dictionary, goat_positions: Array[Vector2]) -> ImageTexture:
	var image := Image.create(texture_size.x, texture_size.y, false, Image.FORMAT_RGBA8)
	
	# Clear with base floor color (dirt/stone)
	var base_color := Color(0.35, 0.28, 0.22)  # Earthy brown
	image.fill(base_color)
	
	# Generate grass layer first (background vegetation)
	_generate_grass_layer(image, goat_positions)
	
	# Generate cheese stains around goat positions (visual gameplay cue)
	_generate_cheese_stains(image, goat_positions)
	
	# Create texture from image
	var texture := ImageTexture.create_from_image(image)
	
	return texture

## Generate lush grass patches - indicates areas where goats graze
## Visually guides the Troll to high-value goat hunting zones
func _generate_grass_layer(image: Image, goat_positions: Array[Vector2]) -> void:
	var grass_color := Color(0.2, 0.5, 0.15)  # Vibrant green
	
	for y in texture_size.y:
		for x in texture_size.x:
			var noise_val := _grass_noise.get_noise_2d(x * noise_scale, y * noise_scale)
			
			# Only apply grass where noise is above threshold
			if noise_val > 0.2:
				var intensity := grass_intensity * ((noise_val - 0.2) / 0.8)
				
				# Boost grass intensity near goat spawn points
				for goat_pos in goat_positions:
					var dist_to_goat := Vector2(x, y).distance_to(goat_pos)
					if dist_to_goat < 80.0:  # ~16 tiles radius
						var boost := 1.0 - (dist_to_goat / 80.0)
						intensity += boost * 0.4
				
				intensity = clamp(intensity, 0.0, 1.0)
				
				# Get current pixel color
				var current_color := image.get_pixel(x, y)
				
				# Blend grass color with base
				var blended := current_color.lerp(grass_color, intensity * 0.6)
				image.set_pixel(x, y, blended)

## Generate cheese stain patterns - visual indicator of goat activity
## These yellow-ish stains help the Troll identify where goats congregate
## Gameplay purpose: Subconscious guidance system for stealth/aggressive playstyles
func _generate_cheese_stains(image: Image, goat_positions: Array[Vector2]) -> void:
	var cheese_color := Color(0.9, 0.85, 0.3)  # Golden yellow/cheese color
	
	for goat_pos in goat_positions:
		# Create a concentrated cheese stain at each goat spawn point
		var stain_radius := 60.0  # ~12 tiles
		
		for y in range(max(0, int(goat_pos.y) - int(stain_radius)), 
					   min(texture_size.y, int(goat_pos.y) + int(stain_radius))):
			for x in range(max(0, int(goat_pos.x) - int(stain_radius)), 
						   min(texture_size.x, int(goat_pos.x) + int(stain_radius))):
				
				var pixel_pos := Vector2(x, y)
				var dist := pixel_pos.distance_to(goat_pos)
				
				if dist < stain_radius:
					# Use noise to create organic, irregular stain shape
					var noise_val := _cheese_noise.get_noise_2d(x * noise_scale * 0.5, y * noise_scale * 0.5)
					var threshold := (dist / stain_radius) * cheese_stain_intensity
					
					# Add some randomness for natural look
					if noise_val > threshold * 0.5:
						var intensity := cheese_stain_intensity * (1.0 - (dist / stain_radius))
						intensity *= (noise_val + 1.0) * 0.5  # Modulate by noise
						
						# Get current pixel (may already have grass)
						var current_color := image.get_pixel(x, y)
						
						# Blend cheese stain - stronger in center, fades at edges
						var stain_alpha := intensity * 0.5
						var blended := current_color.lerp(cheese_color, stain_alpha)
						
						image.set_pixel(x, y, blended)

## Save generated texture to disk for reuse (mobile optimization - cache generated assets)
func save_texture_to_disk(image: Image, filename: String) -> String:
	var full_path := output_directory.path_join(filename)
	
	# Ensure directory exists
	if not DirAccess.dir_exists_absolute(output_directory):
		var err := DirAccess.make_dir_recursive_absolute(output_directory)
		if err != OK:
			push_error("Failed to create directory: %s" % output_directory)
			return ""
	
	# Save as PNG
	var save_err := image.save_png(full_path)
	if save_err != OK:
		push_error("Failed to save image: %s" % full_path)
		return ""
	
	# Also save as Resource for Godot to use directly
	var texture := ImageTexture.create_from_image(image)
	var resource_path := full_path.replace(".png", ".tres")
	var resource_err := ResourceSaver.save(texture, resource_path)
	if resource_err != OK:
		push_warning("Could not save resource file, but PNG was saved")
	
	texture_generated.emit(full_path)
	return full_path

## Generate multiple terrain variations for different eras
## Returns array of saved texture paths
func generate_era_terrain_set(era_data: EraResource, goat_positions: Array[Vector2]) -> Array[String]:
	var saved_paths: Array[String] = []
	
	# Adjust noise parameters based on era
	match era_data.era_name:
		"Ancient Era":
			noise_scale = 0.015
			grass_intensity = 0.7
		"Medieval":
			noise_scale = 0.025
			grass_intensity = 0.5
		"Industrial":
			noise_scale = 0.03
			grass_intensity = 0.3  # Less grass, more industrial
	
	# Generate main terrain texture
	var terrain_texture := generate_terrain_texture({}, goat_positions)
	
	# Save to disk
	var filename := "terrain_%s.png" % era_data.era_name.to_lower().replace(" ", "_")
	var saved_path := save_texture_to_disk(terrain_texture.get_image(), filename)
	
	if not saved_path.is_empty():
		saved_paths.append(saved_path)
	
	generation_complete.emit(saved_paths)
	return saved_paths

## Utility: Generate a simple noise preview texture for debugging
func generate_noise_preview(noise_type: String = "cheese") -> ImageTexture:
	var image := Image.create(texture_size.x, texture_size.y, false, Image.FORMAT_RF)
	
	for y in texture_size.y:
		for x in texture_size.x:
			var val: float
			match noise_type:
				"cheese":
					val = _cheese_noise.get_noise_2d(x * noise_scale, y * noise_scale)
				"grass":
					val = _grass_noise.get_noise_2d(x * noise_scale, y * noise_scale)
				"blend":
					val = _blend_noise.get_noise_2d(x * noise_scale, y * noise_scale)
				_:
					val = 0.0
			
			image.set_pixel(x, y, Color(val, val, val, 1.0))
	
	return ImageTexture.create_from_image(image)

## Clear all generated assets from disk (useful for development/testing)
func clear_generated_assets() -> void:
	if DirAccess.dir_exists_absolute(output_directory):
		var dir := DirAccess.open(output_directory)
		if dir:
			dir.list_dir_begin()
			var file_name := dir.get_next()
			while file_name != "":
				if not dir.current_is_dir():
					dir.remove(file_name)
				file_name = dir.get_next()
			dir.list_dir_end()
