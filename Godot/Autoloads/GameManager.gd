extends Node

signal goats_changed(new_amount: int)
signal cheese_changed(new_amount: int)
signal player_died
signal level_completed

const SAVE_PATH: String = "user://save_game.dat"

var goats: int = 0:
	set(value):
		goats = value
		goats_changed.emit(goats)

var current_bridge: int = 1
var current_stage: int = 1
var current_era_index: int = 0

var player_stats: Dictionary = {
	"max_hp": 20,
	"strength": 1.0,
	"max_size": 3.0,
	"min_size": 0.5,
}

var current_hp: int = 20
var current_cheese: int = 0:
	set(value):
		current_cheese = value
		cheese_changed.emit(current_cheese)

var eras: Array[Resource] = []

func _ready() -> void:
	load_game()

func next_level() -> void:
	current_stage += 1
	if current_stage > 10:
		current_stage = 1
		current_bridge += 1
		_advance_era()

	save_game()
	level_completed.emit()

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
		"player_stats": player_stats,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Failed to open save file for writing: %s" % SAVE_PATH)
		return

	file.store_var(data)

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("Failed to open save file for reading: %s" % SAVE_PATH)
		return

	var data_variant: Variant = file.get_var()
	if typeof(data_variant) != TYPE_DICTIONARY:
		push_warning("Save data is not a dictionary. Ignoring corrupted save.")
		return

	var data: Dictionary = data_variant
	goats = int(data.get("goats", 0))
	current_bridge = int(data.get("current_bridge", 1))
	current_stage = int(data.get("current_stage", 1))
	current_era_index = int(data.get("current_era_index", 0))
	player_stats = data.get("player_stats", player_stats)
	current_hp = int(player_stats.get("max_hp", 20))

func reset_run() -> void:
	current_hp = int(player_stats["max_hp"])
	current_cheese = 0
