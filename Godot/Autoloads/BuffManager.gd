# Godot/Autoloads/BuffManager.gd
extends Node

signal buff_added(buff_type: String, duration: float)
signal buff_removed(buff_type: String)
signal buff_expired(buff_type: String)
signal stats_changed()

enum BuffType { SPEED, TIME_SLOW, STRENGTH }

# Buff data structure
class BuffInstance:
	var buff_type: BuffType
	var duration: float
	var timer: float = 0.0
	var potency: float = 1.0
	var description: String = ""
	
	func _init(type: BuffType, dur: float, pot: float, desc: String) -> void:
		buff_type = type
		duration = dur
		potency = pot
		description = desc
		timer = 0.0

# Active buffs tracking
var active_buffs: Array[BuffInstance] = []
var buff_resources: Dictionary = {}

# Base stats (will be modified by buffs)
var base_speed_multiplier: float = 1.0
var base_time_dilation: float = 1.0
var base_strength_multiplier: float = 1.0

func _get_event_bus() -> Node:
	return get_node_or_null("/root/EventBus")

func _ready() -> void:
	_load_buff_resources()
	_reset_modifiers()

func _process(delta: float) -> void:
	update_buffs(delta)

func _load_buff_resources() -> void:
	# Load predefined buff resources with safe loading
	var resource_path: String = "res://Godot/Resources/goat_cheese.gd"
	var GoatCheeseScript: GDScript = null
	
	if ResourceLoader.exists(resource_path):
		GoatCheeseScript = load(resource_path)
	
	if GoatCheeseScript == null:
		push_error("BuffManager: Failed to load goat_cheese.gd resource!")
		return
	
	var speed_buff = GoatCheeseScript.new()
	speed_buff.buff_type = 0  # SPEED
	speed_buff.duration = 8.0
	speed_buff.potency = 1.5
	buff_resources[BuffType.SPEED] = speed_buff
	
	var time_slow_buff = GoatCheeseScript.new()
	time_slow_buff.buff_type = 1  # TIME_SLOW
	time_slow_buff.duration = 6.0
	time_slow_buff.potency = 1.8  # Higher potency for stronger time effect
	buff_resources[BuffType.TIME_SLOW] = time_slow_buff
	
	var strength_buff = GoatCheeseScript.new()
	strength_buff.buff_type = 2  # STRENGTH
	strength_buff.duration = 10.0
	strength_buff.potency = 2.0
	buff_resources[BuffType.STRENGTH] = strength_buff
	
	# Temporary resource instances are RefCounted and released automatically.

func _reset_modifiers() -> void:
	base_speed_multiplier = 1.0
	base_time_dilation = 1.0
	base_strength_multiplier = 1.0

func add_buff(buff_type: BuffType, duration: float = -1.0, potency: float = -1.0) -> void:
	var resource = buff_resources.get(buff_type)
	if not resource:
		push_error("Buff resource not found for type: %s" % buff_type)
		return
	
	# Use provided values or defaults from resource
	var final_duration = duration if duration > 0 else resource.duration
	var final_potency = potency if potency > 0 else resource.potency
	var description = resource.get_buff_description() if resource.has_method("get_buff_description") else "Unknown Buff"
	
	# Check if we already have this buff type active (refresh duration)
	var existing_index = -1
	for i in active_buffs.size():
		if active_buffs[i].buff_type == buff_type:
			existing_index = i
			break
	
	if existing_index != -1:
		# Refresh existing buff
		active_buffs[existing_index].timer = 0.0
		active_buffs[existing_index].duration = final_duration
		active_buffs[existing_index].potency = final_potency
	else:
		# Add new buff
		var new_buff = BuffInstance.new(buff_type, final_duration, final_potency, description)
		active_buffs.append(new_buff)
	
	_recalculate_modifiers()
	buff_added.emit(_buff_type_to_string(buff_type), final_duration)
	var event_bus: Node = _get_event_bus()
	if event_bus and event_bus.has_signal("buff_added"):
		event_bus.buff_added.emit(active_buffs[-1] if existing_index == -1 else active_buffs[existing_index])

func remove_buff(buff_type: BuffType) -> void:
	var index = -1
	for i in active_buffs.size():
		if active_buffs[i].buff_type == buff_type:
			index = i
			break
	
	if index != -1:
		var removed_buff: BuffInstance = active_buffs[index]
		active_buffs.remove_at(index)
		_recalculate_modifiers()
		buff_removed.emit(_buff_type_to_string(removed_buff.buff_type))
		var event_bus: Node = _get_event_bus()
		if event_bus and event_bus.has_signal("buff_expired"):
			event_bus.buff_expired.emit(_buff_type_to_string(removed_buff.buff_type))
		if removed_buff.timer < removed_buff.duration:
			buff_expired.emit(_buff_type_to_string(removed_buff.buff_type))
	else:
		pass

func update_buffs(delta: float) -> void:
	var expired_buffs: Array[BuffType] = []
	
	for buff in active_buffs:
		buff.timer += delta
		if buff.timer >= buff.duration:
			expired_buffs.append(buff.buff_type)
	
	for buff_type in expired_buffs:
		remove_buff(buff_type)

func get_active_buff_count() -> int:
	return active_buffs.size()

func get_active_buff(buff_type: BuffType) -> BuffInstance:
	for buff in active_buffs:
		if buff.buff_type == buff_type:
			return buff
	return null

func get_active_buffs() -> Array[BuffInstance]:
	return active_buffs.duplicate()

func get_speed_modifier() -> float:
	var modifier = base_speed_multiplier
	for buff in active_buffs:
		if buff.buff_type == BuffType.SPEED:
			modifier *= buff.potency
	return modifier

func get_time_dilation() -> float:
	var modifier = base_time_dilation
	for buff in active_buffs:
		if buff.buff_type == BuffType.TIME_SLOW:
			# Time slow reduces the modifier (values < 1.0 slow time)
			modifier *= (2.0 - buff.potency)  # Invert for proper slowing effect
	return clamp(modifier, 0.2, 2.0)  # Prevent extreme values

func get_strength_modifier() -> float:
	var modifier = base_strength_multiplier
	for buff in active_buffs:
		if buff.buff_type == BuffType.STRENGTH:
			modifier *= buff.potency
	return modifier

func get_buff_descriptions() -> Array[String]:
	var descriptions: Array[String] = []
	for buff in active_buffs:
		var time_left = max(0, buff.duration - buff.timer)
		descriptions.append("%s: %.1fs" % [buff.description, time_left])
	return descriptions

func clear_all_buffs() -> void:
	var cleared_types: Array[BuffType] = []
	for buff in active_buffs:
		cleared_types.append(buff.buff_type)
	active_buffs.clear()
	_reset_modifiers()
	for buff_type in cleared_types:
		buff_expired.emit(_buff_type_to_string(buff_type))

func _recalculate_modifiers() -> void:
	_reset_modifiers()
	
	# Speed buffs stack multiplicatively
	# Time slow buffs stack (but we use the strongest effect)
	# Strength buffs stack multiplicatively
	
	var time_slow_potency: float = 1.0  # Default (no effect)
	
	for buff in active_buffs:
		match buff.buff_type:
			BuffType.SPEED:
				base_speed_multiplier *= buff.potency
			BuffType.TIME_SLOW:
				# Keep the strongest time slow effect (highest potency)
				if buff.potency > time_slow_potency:
					time_slow_potency = buff.potency
			BuffType.STRENGTH:
				base_strength_multiplier *= buff.potency
	
	# Apply time slow calculation
	base_time_dilation = (2.0 - time_slow_potency)
	base_time_dilation = clamp(base_time_dilation, 0.2, 2.0)
	
	stats_changed.emit()

func _buff_type_to_string(buff_type: BuffType) -> String:
	match buff_type:
		BuffType.SPEED:
			return "Speed"
		BuffType.TIME_SLOW:
			return "TimeSlow"
		BuffType.STRENGTH:
			return "Strength"
		_:
			return "Unknown"

# Convenience methods for adding specific buff types
func add_speed_buff(duration: float = 8.0, potency: float = 1.5) -> void:
	add_buff(BuffType.SPEED, duration, potency)

func add_time_slow_buff(duration: float = 6.0, potency: float = 1.8) -> void:
	add_buff(BuffType.TIME_SLOW, duration, potency)

func add_strength_buff(duration: float = 10.0, potency: float = 2.0) -> void:
	add_buff(BuffType.STRENGTH, duration, potency)

# For integration with DayNightCycle
func apply_day_night_modifier(is_night: bool, cycle_progress: float) -> void:
	# Buffs can be affected by time of day
	var night_multiplier: float = 1.0
	if is_night:
		night_multiplier = 1.3  # Buffs last slightly longer at night
	
	# Apply to all active buff timers (slow them down at night)
	for buff in active_buffs:
		if is_night:
			# Actually, we don't modify the timer here as it's frame-rate independent
			# The time dilation effect is already handled in get_time_dilation()
			pass
