extends Node
class_name SaveManager

signal game_saved
signal game_loaded
signal data_changed(category: String, key: String, new_value: Variant)

const SAVE_PATH: String = "user://troll_time_bridge_save.json"

const DEFAULT_SAVE_DATA: Dictionary = {
	"meta": {
		"total_goats": 0,
		"highest_bridge_reached": 1,
		"max_era_unlocked": 1
	},
	"hub_upgrades": {
		"cheese_efficiency": 1.0,
		"base_health": 20,
		"goat_pen_capacity": 10
	},
	"settings": {
		"master_volume": 1.0,
		"fullscreen": false
	}
}

var save_data: Dictionary = DEFAULT_SAVE_DATA.duplicate(true)

func _ready() -> void:
	load_game()

func update_value(category: String, key: String, value: Variant) -> void:
	if save_data.has(category) == false:
		push_error("SaveManager: Invalid category -> %s" % category)
		return

	var section: Variant = save_data[category]
	if section is Dictionary == false:
		push_error("SaveManager: Category is not Dictionary -> %s" % category)
		return

	var section_dict: Dictionary = section
	if section_dict.has(key) == false:
		push_error("SaveManager: Invalid key -> %s/%s" % [category, key])
		return

	var default_value: Variant = DEFAULT_SAVE_DATA[category][key]
	var sanitized_value: Variant = _sanitize_value(category, key, value, default_value)
	section_dict[key] = sanitized_value
	save_data[category] = section_dict
	data_changed.emit(category, key, sanitized_value)

func save_game() -> bool:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: Failed to open save file for writing.")
		return false

	var json_string: String = JSON.stringify(save_data, "\t")
	file.store_string(json_string)
	file.close()
	game_saved.emit()
	return true

func load_game() -> bool:
	if FileAccess.file_exists(SAVE_PATH) == false:
		save_data = DEFAULT_SAVE_DATA.duplicate(true)
		return save_game()

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("SaveManager: Failed to open save file for reading.")
		save_data = DEFAULT_SAVE_DATA.duplicate(true)
		return false

	var json_string: String = file.get_as_text()
	file.close()
	if json_string.strip_edges().is_empty():
		push_warning("SaveManager: Save file is empty. Restoring defaults.")
		save_data = DEFAULT_SAVE_DATA.duplicate(true)
		save_game()
		game_loaded.emit()
		return false

	var parsed_data: Variant = JSON.parse_string(json_string)
	if parsed_data is Dictionary == false:
		push_warning("SaveManager: Corrupted JSON structure. Restoring defaults.")
		save_data = DEFAULT_SAVE_DATA.duplicate(true)
		save_game()
		game_loaded.emit()
		return false

	save_data = DEFAULT_SAVE_DATA.duplicate(true)
	_merge_dict(save_data, parsed_data, DEFAULT_SAVE_DATA)
	game_loaded.emit()
	return true

func _merge_dict(target: Dictionary, source: Dictionary, defaults: Dictionary) -> void:
	for key: Variant in source.keys():
		if target.has(key) == false:
			continue

		var target_value: Variant = target[key]
		var source_value: Variant = source[key]
		var default_value: Variant = defaults.get(key, target_value)

		if target_value is Dictionary and source_value is Dictionary and default_value is Dictionary:
			_merge_dict(target_value, source_value, default_value)
			target[key] = target_value
		else:
			target[key] = _sanitize_value_from_default(source_value, default_value)

func _sanitize_value(category: String, key: String, value: Variant, default_value: Variant) -> Variant:
	var sanitized_value: Variant = _sanitize_value_from_default(value, default_value)

	if category == "meta" and key == "total_goats":
		return maxi(int(sanitized_value), 0)
	if category == "meta" and key == "highest_bridge_reached":
		return maxi(int(sanitized_value), 1)
	if category == "meta" and key == "max_era_unlocked":
		return maxi(int(sanitized_value), 1)
	if category == "hub_upgrades" and key == "cheese_efficiency":
		return maxf(float(sanitized_value), 0.1)
	if category == "hub_upgrades" and key == "base_health":
		return maxi(int(sanitized_value), 1)
	if category == "hub_upgrades" and key == "goat_pen_capacity":
		return maxi(int(sanitized_value), 1)
	if category == "settings" and key == "master_volume":
		return clampf(float(sanitized_value), 0.0, 1.0)
	if category == "settings" and key == "fullscreen":
		return bool(sanitized_value)

	return sanitized_value

func _sanitize_value_from_default(value: Variant, default_value: Variant) -> Variant:
	match typeof(default_value):
		TYPE_INT:
			if value is int:
				return value
			if value is float:
				return int(value)
			if value is String and String(value).is_valid_int():
				return int(value)
			return default_value
		TYPE_FLOAT:
			if value is float or value is int:
				return float(value)
			if value is String and String(value).is_valid_float():
				return float(value)
			return default_value
		TYPE_BOOL:
			if value is bool:
				return value
			return default_value
		TYPE_STRING:
			if value is String:
				return value
			return default_value
		_:
			return value
