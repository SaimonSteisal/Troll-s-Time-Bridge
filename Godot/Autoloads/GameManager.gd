extends Node

signal goats_changed(new_amount: int)
signal cheese_changed(new_amount: int)
signal health_changed(new_hp: int, max_hp: int)
signal player_died
signal level_completed
signal progression_changed(new_bridge: int, new_stage: int, new_era_index: int)

const SAVE_PATH: String = "user://save_game.dat"
const HUB_STAGE: int = 1
const MAX_STAGES_PER_BRIDGE: int = 10

var _goats: int = 0
var goats: int:
	get:
		return _goats
	set(value):
		_goats = max(value, 0)
		goats_changed.emit(_goats)

var current_bridge: int = 1
var current_stage: int = HUB_STAGE
var current_era_index: int = 0

var player_stats: Dictionary = {"max_hp": 20, "strength": 1.0, "max_size": 3.0, "min_size": 0.5}

var current_hp: int = 20
var _current_cheese: int = 0
var current_cheese: int:
	get:
		return _current_cheese
	set(value):
		_current_cheese = max(value, 0)
		cheese_changed.emit(_current_cheese)

var eras: Array[Resource] = []


func _ready() -> void:
	load_game()


func next_level() -> void:
	current_stage += 1
	if current_stage > MAX_STAGES_PER_BRIDGE:
		current_stage = HUB_STAGE
		current_bridge += 1
		_advance_era()

	save_game()
	progression_changed.emit(current_bridge, current_stage, current_era_index)
	level_completed.emit()


func is_in_hub() -> bool:
	return current_stage == HUB_STAGE


func get_stage_title() -> String:
	if is_in_hub():
		return "HUB"
	return "LVL %d" % current_stage


func set_progression(new_bridge: int, new_stage: int) -> void:
	current_bridge = maxi(new_bridge, 1)
	current_stage = clampi(new_stage, HUB_STAGE, MAX_STAGES_PER_BRIDGE)
	progression_changed.emit(current_bridge, current_stage, current_era_index)
	save_game()


func return_to_hub() -> void:
	current_stage = HUB_STAGE
	progression_changed.emit(current_bridge, current_stage, current_era_index)
	save_game()


func revive_in_hub() -> void:
	reset_run()
	return_to_hub()


func start_new_game() -> void:
	goats = 0
	current_bridge = 1
	current_stage = HUB_STAGE
	current_era_index = 0
	player_stats = {"max_hp": 20, "strength": 1.0, "max_size": 3.0, "min_size": 0.5}
	reset_run()
	save_game()
	progression_changed.emit(current_bridge, current_stage, current_era_index)


func _advance_era() -> void:
	current_era_index += 1
	if current_era_index >= eras.size() and not eras.is_empty():
		current_era_index = 0
	print("Time Travel! Welcome to Era: ", current_era_index)


func save_game() -> void:
	var data: Dictionary = {
		"goats": goats,
		"current_bridge": current_bridge,
		"current_stage": current_stage,
		"current_era_index": current_era_index,
		"player_stats": player_stats
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_var(data)


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		reset_run()
		progression_changed.emit(current_bridge, current_stage, current_era_index)
		return

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		reset_run()
		progression_changed.emit(current_bridge, current_stage, current_era_index)
		return

	var data: Dictionary = file.get_var()
	goats = int(data.get("goats", 0))
	current_bridge = int(data.get("current_bridge", 1))
	current_stage = int(data.get("current_stage", HUB_STAGE))
	current_era_index = int(data.get("current_era_index", 0))
	player_stats = data.get("player_stats", player_stats)
	reset_run()
	progression_changed.emit(current_bridge, current_stage, current_era_index)


func reset_run() -> void:
	current_hp = int(player_stats.get("max_hp", 20))
	current_cheese = 0
	health_changed.emit(current_hp, int(player_stats.get("max_hp", 20)))
