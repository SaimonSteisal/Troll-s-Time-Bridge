extends Node

signal save_loaded(success: bool)
signal save_written(success: bool)
signal meta_changed(key: StringName, value: Variant)
signal upgrade_changed(key: StringName, value: Variant)

const SAVE_PATH: String = "user://troll_time_bridge_save.json"
const SAVE_VERSION: int = 1

const DEFAULT_SAVE_DATA: Dictionary = {
	"version": SAVE_VERSION,
	"meta": {
		"total_goats": 0,
		"unlocked_items": PackedStringArray(["buff_health_tonic"]),
		"current_era": 1,
		"max_era_unlocked": 1,
		"best_bridge_streak": 0,
		"run_deaths": 0
	},
	"upgrades": {
		"base_health": 100,
		"cheese_efficiency": 1.0,
		"move_speed": 220.0,
		"goat_value_bonus": 0
	},
	"settings": {
		"master_volume": 1.0,
		"music_volume": 0.8,
		"sfx_volume": 1.0,
		"touch_controls": true
	}
}

var save_data: Dictionary = DEFAULT_SAVE_DATA.duplicate(true)

var goats_collected: int:
	get:
		return int(get_save_data(&"total_goats"))


func _ready() -> void:
	load_game()
	ensure_starter_items()

func ensure_starter_items() -> void:
	var unlocked: PackedStringArray = get_unlocked_items()
	if unlocked.is_empty():
		unlocked.append("buff_health_tonic")
		set_save_data(&"unlocked_items", unlocked)
		save_progress()

func get_save_data(key: StringName) -> Variant:
	return (save_data["meta"] as Dictionary).get(String(key), null)

func set_save_data(key: StringName, value: Variant) -> void:
	_set_value("meta", key, value)
	meta_changed.emit(key, value)

func get_upgrade(key: StringName) -> Variant:
	return (save_data["upgrades"] as Dictionary).get(String(key), null)

func set_upgrade(key: StringName, value: Variant) -> void:
	_set_value("upgrades", key, value)
	upgrade_changed.emit(key, value)

func add_total_goats(amount: int) -> void:
	var current: int = int(get_save_data(&"total_goats"))
	set_save_data(&"total_goats", maxi(0, current + amount))

func get_unlocked_items() -> PackedStringArray:
	var meta_dict: Dictionary = save_data["meta"] as Dictionary
	var raw: Variant = meta_dict.get("unlocked_items", PackedStringArray())
	if raw is PackedStringArray:
		return raw as PackedStringArray
	if raw is Array:
		var converted: PackedStringArray = PackedStringArray()
		for entry: Variant in raw:
			converted.append(String(entry))
		return converted
	return PackedStringArray()

func is_item_unlocked(item_id: String) -> bool:
	return get_unlocked_items().has(item_id)

func save_progress() -> bool:
	return save_game()

func save_game() -> bool:
	var valid_payload: Dictionary = _validated_save_payload(save_data)
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: could not open save file for writing.")
		save_written.emit(false)
		return false

	file.store_string(JSON.stringify(valid_payload, "\t"))
	file.flush()
	file.close()
	save_data = valid_payload
	save_written.emit(true)
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		save_data = DEFAULT_SAVE_DATA.duplicate(true)
		var created: bool = save_game()
		save_loaded.emit(created)
		return created

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("SaveManager: failed to open existing save; restoring defaults.")
		save_data = DEFAULT_SAVE_DATA.duplicate(true)
		save_loaded.emit(false)
		return false

	var raw_text: String = file.get_as_text()
	file.close()

	if raw_text.strip_edges().is_empty():
		push_warning("SaveManager: empty save file detected; restoring defaults.")
		save_data = DEFAULT_SAVE_DATA.duplicate(true)
		save_game()
		save_loaded.emit(false)
		return false

	var parsed: Variant = JSON.parse_string(raw_text)
	if parsed is not Dictionary:
		push_warning("SaveManager: invalid JSON root; restoring defaults.")
		save_data = DEFAULT_SAVE_DATA.duplicate(true)
		save_game()
		save_loaded.emit(false)
		return false

	save_data = _validated_save_payload(parsed as Dictionary)
	if not (save_data["meta"] as Dictionary).has("unlocked_items"):
		set_save_data(&"unlocked_items", PackedStringArray())
	ensure_starter_items()
	save_loaded.emit(true)
	return true

func _set_value(section_name: String, key: StringName, value: Variant) -> void:
	var section: Dictionary = save_data.get(section_name, {}) as Dictionary
	var defaults: Dictionary = DEFAULT_SAVE_DATA[section_name] as Dictionary
	var key_text: String = String(key)
	if not defaults.has(key_text):
		push_error("SaveManager: invalid key %s in section %s" % [key_text, section_name])
		return
	var sanitized: Variant = _sanitize_scalar(value, defaults[key_text], section_name, key_text)
	section[key_text] = sanitized
	save_data[section_name] = section

func _validated_save_payload(candidate: Dictionary) -> Dictionary:
	var validated: Dictionary = DEFAULT_SAVE_DATA.duplicate(true)
	validated["version"] = SAVE_VERSION

	for section_name: String in ["meta", "upgrades", "settings"]:
		var defaults: Dictionary = DEFAULT_SAVE_DATA[section_name] as Dictionary
		var source: Dictionary = {}
		if candidate.has(section_name) and candidate[section_name] is Dictionary:
			source = candidate[section_name] as Dictionary

		var target: Dictionary = {}
		for key: String in defaults.keys():
			var raw_value: Variant = source.get(key, defaults[key])
			target[key] = _sanitize_scalar(raw_value, defaults[key], section_name, key)
		validated[section_name] = target

	return validated

func _sanitize_scalar(value: Variant, default_value: Variant, section: String, key: String) -> Variant:
	var sanitized: Variant = default_value
	match typeof(default_value):
		TYPE_INT:
			sanitized = int(value)
		TYPE_FLOAT:
			sanitized = float(value)
		TYPE_BOOL:
			sanitized = bool(value)
		TYPE_STRING:
			sanitized = String(value)
		_:
			sanitized = default_value

	if section == "meta":
		match key:
			"total_goats", "best_bridge_streak", "run_deaths":
				return maxi(0, int(sanitized))
			"current_era", "max_era_unlocked":
				return maxi(1, int(sanitized))
			"unlocked_items":
				if value is PackedStringArray:
					return value
				if value is Array:
					var converted: PackedStringArray = PackedStringArray()
					for entry: Variant in value:
						converted.append(String(entry))
					return converted
				return PackedStringArray()
	if section == "upgrades":
		match key:
			"base_health":
				return maxi(1, int(sanitized))
			"cheese_efficiency":
				return clampf(float(sanitized), 0.1, 5.0)
			"move_speed":
				return clampf(float(sanitized), 100.0, 600.0)
			"goat_value_bonus":
				return maxi(0, int(sanitized))
	if section == "settings":
		match key:
			"master_volume", "music_volume", "sfx_volume":
				return clampf(float(sanitized), 0.0, 1.0)
	return sanitized
