# Godot/Scripts/GameSystems/DayNightCycle.gd
extends Node
class_name DayNightCycle

signal day_night_changed(is_night: bool)
signal cycle_progress_changed(progress: float)
signal sun_intensity_changed(intensity: float)
signal shadow_updated()

@export var day_duration: float = 60.0
@export var night_duration: float = 60.0
@export var dusk_duration: float = 10.0
@export var dawn_duration: float = 10.0

@export var max_sun_damage: float = 5.0
@export var sun_damage_cooldown: float = 1.0

var total_cycle_duration: float
var current_time: float = 0.0
var is_night: bool = false
var sun_intensity: float = 0.0
var sun_damage_timer: float = 0.0

var shadow_zones: Array[Rect2] = []
var shadow_cache: Dictionary = {}
var cache_timer: float = 0.0
var cache_duration: float = 0.5

enum CyclePhase { DAWN, DAY, DUSK, NIGHT }

func _ready() -> void:
	total_cycle_duration = dawn_duration + day_duration + dusk_duration + night_duration
	current_time = randf() * total_cycle_duration

func _process(delta: float) -> void:
	_update_cycle(delta)
	_update_sun_intensity()
	_update_shadow_cache(delta)
	_apply_sun_damage_to_player(delta)

func _update_cycle(delta: float) -> void:
	current_time += delta
	if current_time >= total_cycle_duration:
		current_time -= total_cycle_duration
	
	var previous_night = is_night
	var current_phase = _get_current_phase()
	
	is_night = current_phase in [CyclePhase.DUSK, CyclePhase.NIGHT]
	
	if previous_night != is_night:
		day_night_changed.emit(is_night)
	
	var progress = current_time / total_cycle_duration
	cycle_progress_changed.emit(progress)

func _get_current_phase() -> CyclePhase:
	var cycle_position = fmod(current_time, total_cycle_duration)
	
	if cycle_position < dawn_duration:
		return CyclePhase.DAWN
	elif cycle_position < dawn_duration + day_duration:
		return CyclePhase.DAY
	elif cycle_position < dawn_duration + day_duration + dusk_duration:
		return CyclePhase.DUSK
	else:
		return CyclePhase.NIGHT

func _update_sun_intensity() -> void:
	var cycle_position = fmod(current_time, total_cycle_duration)
	var current_phase = _get_current_phase()
	
	match current_phase:
		CyclePhase.DAWN:
			sun_intensity = lerp(0.0, 1.0, cycle_position / dawn_duration)
		CyclePhase.DAY:
			sun_intensity = 1.0
		CyclePhase.DUSK:
			sun_intensity = lerp(1.0, 0.0, (cycle_position - dawn_duration - day_duration) / dusk_duration)
		CyclePhase.NIGHT:
			sun_intensity = 0.0
	
	sun_intensity_changed.emit(sun_intensity)

func _update_shadow_cache(delta: float) -> void:
	cache_timer -= delta
	if cache_timer <= 0:
		_rebuild_shadow_cache()
		cache_timer = cache_duration

func _rebuild_shadow_cache() -> void:
	shadow_cache.clear()
	shadow_updated.emit()

func _apply_sun_damage_to_player(delta: float) -> void:
	if sun_intensity <= 0.1:
		return
	
	var player = _get_player()
	if not player:
		return
	
	sun_damage_timer += delta
	if sun_damage_timer >= sun_damage_cooldown:
		sun_damage_timer = 0.0
		
		if not is_position_in_shadow(player.global_position):
			var damage = int(sun_intensity * max_sun_damage)
			if player.has_method("take_damage"):
				player.take_damage(damage)

func _get_player() -> Node:
	if GameManager.has_node("Player"):
		return GameManager.get_node("Player")
	return null

func register_shadow_zone(zone: Rect2) -> void:
	if not shadow_zones.has(zone):
		shadow_zones.append(zone)

func unregister_shadow_zone(zone: Rect2) -> void:
	shadow_zones.erase(zone)

func set_shadow_zones(zones: Array[Rect2]) -> void:
	shadow_zones = zones.duplicate()
	shadow_cache.clear()

func is_position_in_shadow(pos: Vector2) -> bool:
	var check_radius = 10.0
	
	for zone in shadow_zones:
		if _rect_expanded_contains(zone, pos, check_radius):
			return true
	
	return _check_environment_shadow(pos)

func _rect_expanded_contains(rect: Rect2, pos: Vector2, expansion: float) -> bool:
	var expanded = Rect2(
		rect.position - Vector2(expansion, expansion),
		rect.size + Vector2(expansion * 2, expansion * 2)
	)
	return expanded.has_point(pos)

func _check_environment_shadow(pos: Vector2) -> bool:
	var query = PhysicsPointQueryParameters2D.new()
	query.position = pos
	query.collision_mask = 1
	
	var world_2d: World2D = get_viewport().get_world_2d()
	if world_2d == null:
		return false
	var space_state = world_2d.direct_space_state
	if space_state == null:
		return false
	var result = space_state.intersect_point(query, 1)
	
	return result.size() > 0

func get_day_night_cycle() -> Dictionary:
	return {
		"is_night": is_night,
		"cycle_progress": current_time / total_cycle_duration,
		"sun_intensity": sun_intensity,
		"phase": _get_current_phase()
	}

func get_current_phase_name() -> String:
	match _get_current_phase():
		CyclePhase.DAWN:
			return "Dawn"
		CyclePhase.DAY:
			return "Day"
		CyclePhase.DUSK:
			return "Dusk"
		CyclePhase.NIGHT:
			return "Night"
	return "Unknown"

func force_night() -> void:
	is_night = true
	sun_intensity = 0.0
	day_night_changed.emit(true)
	cycle_progress_changed.emit(0.75)

func force_day() -> void:
	is_night = false
	sun_intensity = 1.0
	day_night_changed.emit(false)
	cycle_progress_changed.emit(0.25)
