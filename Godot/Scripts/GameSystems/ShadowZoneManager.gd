# Godot/Scripts/GameSystems/ShadowZoneManager.gd
extends Node
class_name ShadowZoneManager

signal shadow_state_changed(is_in_shadow: bool)
signal shadow_zones_updated()

@export var debug_draw_zones: bool = false

var active_shadow_zones: Array[Rect2] = []
var current_shadow_state: bool = false
var check_radius: float = 20.0

var shadow_sprites: Array[Sprite2D] = []

@onready var debug_container: Node2D = $DebugContainer

func _ready() -> void:
	_setup_debug_container()

func _process(_delta: float) -> void:
	_update_shadow_state()

func register_shadow_zone(zone: Rect2) -> void:
	if not active_shadow_zones.has(zone):
		active_shadow_zones.append(zone)
		_spawn_debug_sprite(zone)
		shadow_zones_updated.emit()

func unregister_shadow_zone(zone: Rect2) -> void:
	active_shadow_zones.erase(zone)
	_spawn_debug_sprite(zone, true)

func set_shadow_zones(zones: Array[Rect2]) -> void:
	active_shadow_zones = zones.duplicate()
	_update_debug_visuals()
	shadow_zones_updated.emit()

func is_position_in_shadow(pos: Vector2) -> bool:
	for zone in active_shadow_zones:
		if _rect_contains_point_expanded(zone, pos, check_radius):
			return true
	
	return false

func get_shadow_intensity_at_position(pos: Vector2) -> float:
	var max_intensity: float = 0.0
	var check_count: int = 0
	
	var check_offsets = [
		Vector2.ZERO,
		Vector2(-10, -10),
		Vector2(10, -10),
		Vector2(-10, 10),
		Vector2(10, 10)
	]
	
	for offset in check_offsets:
		var check_pos = pos + offset
		for zone in active_shadow_zones:
			if zone.has_point(check_pos):
				check_count += 1
				break
	
	if check_count > 0:
		max_intensity = min(1.0, float(check_count) / float(check_offsets.size()))
	
	return max_intensity

func _rect_contains_point_expanded(rect: Rect2, point: Vector2, expansion: float) -> bool:
	var expanded_rect = Rect2(
		rect.position - Vector2(expansion, expansion),
		rect.size + Vector2(expansion * 2, expansion * 2)
	)
	return expanded_rect.has_point(point)

func _update_shadow_state() -> void:
	var player = _get_player()
	if not player:
		return
	
	var was_in_shadow = current_shadow_state
	current_shadow_state = is_position_in_shadow(player.global_position)
	
	if was_in_shadow != current_shadow_state:
		shadow_state_changed.emit(current_shadow_state)

func _get_player() -> Node:
	if GameManager.has_node("Player"):
		return GameManager.get_node("Player")
	return null

func _setup_debug_container() -> void:
	if not has_node("DebugContainer"):
		debug_container = Node2D.new()
		debug_container.name = "DebugContainer"
		add_child(debug_container)

func _spawn_debug_sprite(zone: Rect2, remove: bool = false) -> void:
	if not debug_draw_zones:
		return
	
	if remove:
		for sprite in shadow_sprites:
			if sprite.position == zone.position:
				sprite.queue_free()
				shadow_sprites.erase(sprite)
				break
		return
	
	var sprite = Sprite2D.new()
	sprite.position = zone.position + zone.size / 2
	sprite.modulate = Color(0.0, 0.0, 0.5, 0.3)
	
	# Try to load debug texture, fallback to label if not found
	var tex: Texture2D = null
	if ResourceLoader.exists("res://Godot/Resources/Textures/DebugShadow.png"):
		tex = load("res://Godot/Resources/Textures/DebugShadow.png")
	
	if tex:
		sprite.texture = tex
		sprite.scale = zone.size / tex.get_size()
	else:
		var label = Label.new()
		label.text = "Shadow"
		label.position = zone.position
		sprite.add_child(label)
	
	debug_container.add_child(sprite)
	shadow_sprites.append(sprite)

func _update_debug_visuals() -> void:
	if not debug_draw_zones:
		return
	
	for sprite in shadow_sprites:
		sprite.queue_free()
	shadow_sprites.clear()
	
	for zone in active_shadow_zones:
		_spawn_debug_sprite(zone)

func calculate_safe_zones(min_spacing: float) -> Array[Rect2]:
	var safe_zones: Array[Rect2] = []
	var processed_zones = active_shadow_zones.duplicate()
	
	processed_zones.sort_custom(func(a, b): return a.position.x < b.position.x)
	
	var last_end_x: float = -INF
	
	for zone in processed_zones:
		if zone.position.x - last_end_x >= min_spacing:
			var safe_zone = Rect2(
				last_end_x if last_end_x > -INF else zone.position.x,
				zone.position.y,
				zone.size.x,
				zone.size.y
			)
			safe_zones.append(safe_zone)
		
		last_end_x = max(last_end_x, zone.position.x + zone.size.x)
	
	return safe_zones

func get_closest_shadow_zone(pos: Vector2) -> Rect2:
	var closest: Rect2
	var min_distance: float = INF
	
	for zone in active_shadow_zones:
		var zone_center = zone.position + zone.size / 2
		var distance = pos.distance_to(zone_center)
		if distance < min_distance:
			min_distance = distance
			closest = zone
	
	return closest

func get_shadow_zones_in_range(pos: Vector2, range: float) -> Array[Rect2]:
	var in_range: Array[Rect2] = []
	
	for zone in active_shadow_zones:
		var zone_center = zone.position + zone.size / 2
		if pos.distance_to(zone_center) <= range:
			in_range.append(zone)
	
	return in_range

func enable_debug_mode() -> void:
	debug_draw_zones = true
	_update_debug_visuals()

func disable_debug_mode() -> void:
	debug_draw_zones = false
	for sprite in shadow_sprites:
		sprite.queue_free()
	shadow_sprites.clear()

func get_stats() -> Dictionary:
	return {
		"zone_count": active_shadow_zones.size(),
		"is_player_in_shadow": current_shadow_state,
		"total_shadow_area": _calculate_total_shadow_area()
	}

func _calculate_total_shadow_area() -> float:
	var total: float = 0.0
	for zone in active_shadow_zones:
		total += zone.size.x * zone.size.y
	return total
