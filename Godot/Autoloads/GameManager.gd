extends Node

signal goats_changed(new_amount: int)
signal cheese_changed(new_amount: int)
signal health_changed(new_hp: int, max_hp: int)
signal stage_changed(current_bridge: int, current_stage: int)
signal player_died
signal level_completed

const SAVE_PATH: String = "user://save_game.dat"
const DEFAULT_PLAYER_STATS: Dictionary = {
	"max_hp": 28,
	"strength": 1.35,
	"max_size": 2.4,
	"min_size": 0.85,
}

var _goats: int = 0
var _current_cheese: int = 0
var _current_hp: int = int(DEFAULT_PLAYER_STATS["max_hp"])

var goats: int:
	get:
		return _goats
	set(value):
		_goats = maxi(0, value)
		goats_changed.emit(_goats)

var current_bridge: int = 1
var current_stage: int = 1
var current_era_index: int = 0

var player_stats: Dictionary = DEFAULT_PLAYER_STATS.duplicate(true)

var current_hp: int:
	get:
		return _current_hp
	set(value):
		var max_hp: int = int(player_stats.get("max_hp", DEFAULT_PLAYER_STATS["max_hp"]))
		_current_hp = clampi(value, 0, max_hp)
		health_changed.emit(_current_hp, max_hp)

var current_cheese: int:
	get:
		return _current_cheese
	set(value):
		_current_cheese = maxi(0, value)
		cheese_changed.emit(_current_cheese)

var eras: Array[Resource] = []

func _ready() -> void:
	load_game()
	stage_changed.emit(current_bridge, current_stage)
	goats_changed.emit(goats)
	cheese_changed.emit(current_cheese)
	health_changed.emit(current_hp, int(player_stats.get("max_hp", DEFAULT_PLAYER_STATS["max_hp"])))

func next_level() -> void:
	current_stage += 1
	if current_stage > 10:
		current_stage = 1
		current_bridge += 1
		_advance_era()

	save_game()
	stage_changed.emit(current_bridge, current_stage)
	level_completed.emit()

func trigger_player_died() -> void:
	player_died.emit()

func _advance_era() -> void:
	current_era_index += 1
	if current_era_index >= eras.size():
		current_era_index = 0
	print("Time Travel! Welcome to Era: ", current_era_index)

func save_game() -> void:
	var data: Dictionary = {
		"goats": goats,
		"current_bridge": current_bridge,
		"current_stage": current_stage,
		"current_era_index": current_era_index,
		"player_stats": player_stats.duplicate(true),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Failed to open save file for writing: %s" % SAVE_PATH)
		return

	file.store_var(data)

func load_game() -> void:
	player_stats = DEFAULT_PLAYER_STATS.duplicate(true)
	if not FileAccess.file_exists(SAVE_PATH):
		reset_run()
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("Failed to open save file for reading: %s" % SAVE_PATH)
		reset_run()
		return

	var data_variant: Variant = file.get_var()
	if typeof(data_variant) != TYPE_DICTIONARY:
		push_warning("Save data is not a dictionary. Ignoring corrupted save.")
		reset_run()
		return

	var data: Dictionary = data_variant
	goats = int(data.get("goats", 0))
	current_bridge = maxi(1, int(data.get("current_bridge", 1)))
	current_stage = maxi(1, int(data.get("current_stage", 1)))
	current_era_index = maxi(0, int(data.get("current_era_index", 0)))
	var saved_stats: Variant = data.get("player_stats", DEFAULT_PLAYER_STATS)
	if typeof(saved_stats) == TYPE_DICTIONARY:
		player_stats.merge(saved_stats, true)
	current_hp = int(player_stats.get("max_hp", DEFAULT_PLAYER_STATS["max_hp"]))
	current_cheese = 0

func reset_run() -> void:
	current_hp = int(player_stats.get("max_hp", DEFAULT_PLAYER_STATS["max_hp"]))
	current_cheese = 0
	stage_changed.emit(current_bridge, current_stage)
