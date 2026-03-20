extends Node

signal goats_changed(new_amount: int)
signal cheese_changed(new_amount: int)
signal health_changed(new_hp: int, max_hp: int)
signal stage_changed(current_bridge: int, current_stage: int)
signal player_died
signal level_completed
signal game_state_changed(new_state: int)
signal event_logged(message: String)
signal debug_overlay_toggled(is_visible: bool)
signal window_mode_changed(is_fullscreen: bool)
signal master_volume_changed(linear_value: float)
signal player_registered(player: Node2D)
signal player_unregistered

enum GameState {
	MAIN_MENU,
	HUB,
	IN_LEVEL,
	PAUSED,
	DEAD,
}

const HUB_SCENE_PATH: String = "res://Godot/Scenes/Levels/Hub.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://Godot/Scenes/UI/MainMenu.tscn"
const SAVE_PATH: String = "user://save_game.dat"
const MASTER_BUS_NAME: StringName = &"Master"
const DEFAULT_PLAYER_STATS: Dictionary[String, Variant] = {
	"max_hp": 28,
	"strength": 1.35,
	"max_size": 2.4,
	"min_size": 0.85,
}
const MAX_EVENT_LOG_ENTRIES: int = 16
const MIN_VOLUME_DB: float = -80.0

var eras: Array[Resource] = []
var current_bridge: int = 1
var current_stage: int = 1
var current_era_index: int = 0
var player_stats: Dictionary[String, Variant] = DEFAULT_PLAYER_STATS.duplicate(true)
var event_log: PackedStringArray = PackedStringArray()
var tracked_player: Node2D = null

var _goats: int = 0
var _total_goats_collected: int = 0
var _current_cheese: int = 0
var _current_hp: int = int(DEFAULT_PLAYER_STATS["max_hp"])
var _master_volume_linear: float = 1.0
var _is_fullscreen: bool = false
var _debug_overlay_visible: bool = false
var _current_game_state: GameState = GameState.MAIN_MENU

var goats: int:
	get:
		return _goats
	set(value):
		_goats = maxi(0, value)
		goats_changed.emit(_goats)

var total_goats_collected: int:
	get:
		return _total_goats_collected
	set(value):
		_total_goats_collected = maxi(0, value)

var current_hp: int:
	get:
		return _current_hp
	set(value):
		var max_hp: int = get_max_hp()
		_current_hp = clampi(value, 0, max_hp)
		health_changed.emit(_current_hp, max_hp)

var current_cheese: int:
	get:
		return _current_cheese
	set(value):
		_current_cheese = maxi(0, value)
		cheese_changed.emit(_current_cheese)

var master_volume_linear: float:
	get:
		return _master_volume_linear
	set(value):
		_master_volume_linear = clampf(value, 0.0, 1.0)
		_apply_master_volume()
		master_volume_changed.emit(_master_volume_linear)

var is_fullscreen: bool:
	get:
		return _is_fullscreen
	set(value):
		_is_fullscreen = value
		_apply_window_mode()
		window_mode_changed.emit(_is_fullscreen)

var debug_overlay_visible: bool:
	get:
		return _debug_overlay_visible
	set(value):
		_debug_overlay_visible = value
		debug_overlay_toggled.emit(_debug_overlay_visible)

var current_game_state: GameState:
	get:
		return _current_game_state
	set(value):
		if _current_game_state == value:
			return
		_current_game_state = value
		game_state_changed.emit(_current_game_state)
		log_event("State changed to %s" % get_game_state_name())


func _ready() -> void:
	load_game()
	_apply_master_volume()
	_apply_window_mode()
	_emit_current_state_snapshot()


func _emit_current_state_snapshot() -> void:
	stage_changed.emit(current_bridge, current_stage)
	goats_changed.emit(goats)
	cheese_changed.emit(current_cheese)
	health_changed.emit(current_hp, get_max_hp())
	window_mode_changed.emit(is_fullscreen)
	master_volume_changed.emit(master_volume_linear)
	debug_overlay_toggled.emit(debug_overlay_visible)
	game_state_changed.emit(current_game_state)


func get_max_hp() -> int:
	return int(player_stats.get("max_hp", DEFAULT_PLAYER_STATS["max_hp"]))


func get_game_state_name() -> String:
	return GameState.keys()[current_game_state]


func set_game_state(state: GameState) -> void:
	current_game_state = state


func register_player(player: Node2D) -> void:
	tracked_player = player
	player_registered.emit(player)


func unregister_player(player: Node2D) -> void:
	if tracked_player != player:
		return
	tracked_player = null
	player_unregistered.emit()


func add_goats(amount: int) -> void:
	if amount <= 0:
		return

	goats += amount
	total_goats_collected += amount
	log_event("Collected %d goat(s). Run: %d | Total: %d" % [amount, goats, total_goats_collected])


func add_cheese(amount: int) -> void:
	if amount <= 0:
		return
	current_cheese += amount
	log_event("Collected %d cheese." % amount)


func next_level() -> void:
	current_stage += 1
	if current_stage > 10:
		current_stage = 1
		current_bridge += 1
		_advance_era()

	save_game()
	stage_changed.emit(current_bridge, current_stage)
	level_completed.emit()
	set_game_state(GameState.IN_LEVEL)
	log_event("Advanced to Bridge %d Stage %d" % [current_bridge, current_stage])


func trigger_player_died() -> void:
	player_died.emit()
	handle_player_death()


func handle_player_death() -> void:
	set_game_state(GameState.DEAD)
	var retained_goats: int = int(floor(float(goats) * 0.5))
	log_event("Player died. Retained %d of %d goats." % [retained_goats, goats])
	goats = retained_goats
	current_cheese = 0
	reset_run_stats()
	save_game()
	go_to_hub()


func go_to_hub() -> void:
	set_game_state(GameState.HUB)
	current_stage = 1
	stage_changed.emit(current_bridge, current_stage)
	tracked_player = null
	get_tree().paused = false
	call_deferred("_change_scene_deferred", HUB_SCENE_PATH)


func go_to_main_menu() -> void:
	set_game_state(GameState.MAIN_MENU)
	get_tree().paused = false
	call_deferred("_change_scene_deferred", MAIN_MENU_SCENE_PATH)


func _change_scene_deferred(scene_path: String) -> void:
	var tree: SceneTree = get_tree()
	if tree.current_scene != null and tree.current_scene.scene_file_path == scene_path:
		var reload_result: Error = tree.reload_current_scene()
		if reload_result != OK:
			push_error("Failed to reload current scene %s (error %d)" % [scene_path, reload_result])
		return

	var result: Error = tree.change_scene_to_file(scene_path)
	if result != OK:
		push_error("Failed to change scene to %s (error %d)" % [scene_path, result])


func toggle_debug_overlay() -> void:
	debug_overlay_visible = not debug_overlay_visible
	log_event("Debug overlay %s" % ("enabled" if debug_overlay_visible else "disabled"))


func set_master_volume_from_slider(value: float) -> void:
	master_volume_linear = value
	save_game()


func set_window_mode(fullscreen_enabled: bool) -> void:
	is_fullscreen = fullscreen_enabled
	save_game()
	log_event("Window mode set to %s" % ("Fullscreen" if fullscreen_enabled else "Windowed"))


func log_event(message: String) -> void:
	if message.is_empty():
		return

	var timestamp: String = Time.get_time_string_from_system()
	var formatted_message: String = "[%s] %s" % [timestamp, message]
	event_log.append(formatted_message)
	while event_log.size() > MAX_EVENT_LOG_ENTRIES:
		event_log.remove_at(0)
	event_logged.emit(formatted_message)


func reset_run() -> void:
	current_bridge = 1
	current_stage = 1
	current_era_index = 0
	goats = 0
	reset_run_stats()
	save_game()
	stage_changed.emit(current_bridge, current_stage)
	set_game_state(GameState.HUB)
	log_event("Run reset.")


func reset_run_stats() -> void:
	current_hp = get_max_hp()
	current_cheese = 0


func _advance_era() -> void:
	current_era_index += 1
	if current_era_index >= eras.size() and not eras.is_empty():
		current_era_index = 0
	log_event("Time travel activated. Era index: %d" % current_era_index)


func save_game() -> void:
	var data: Dictionary[String, Variant] = {
		"goats": goats,
		"total_goats_collected": total_goats_collected,
		"current_bridge": current_bridge,
		"current_stage": current_stage,
		"current_era_index": current_era_index,
		"player_stats": player_stats.duplicate(true),
		"master_volume_linear": master_volume_linear,
		"is_fullscreen": is_fullscreen,
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Failed to open save file for writing: %s" % SAVE_PATH)
		return
	file.store_var(data)


func load_game() -> void:
	player_stats = DEFAULT_PLAYER_STATS.duplicate(true)
	if not FileAccess.file_exists(SAVE_PATH):
		reset_run_stats()
		return

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("Failed to open save file for reading: %s" % SAVE_PATH)
		reset_run_stats()
		return

	var data_variant: Variant = file.get_var()
	if typeof(data_variant) != TYPE_DICTIONARY:
		push_warning("Save data is not a dictionary. Ignoring corrupted save.")
		reset_run_stats()
		return

	var data: Dictionary = data_variant
	goats = int(data.get("goats", 0))
	total_goats_collected = int(data.get("total_goats_collected", goats))
	current_bridge = maxi(1, int(data.get("current_bridge", 1)))
	current_stage = maxi(1, int(data.get("current_stage", 1)))
	current_era_index = maxi(0, int(data.get("current_era_index", 0)))
	var saved_stats: Variant = data.get("player_stats", DEFAULT_PLAYER_STATS)
	if typeof(saved_stats) == TYPE_DICTIONARY:
		for key: Variant in saved_stats.keys():
			player_stats[str(key)] = saved_stats[key]
	master_volume_linear = float(data.get("master_volume_linear", 1.0))
	is_fullscreen = bool(data.get("is_fullscreen", false))
	reset_run_stats()


func _apply_master_volume() -> void:
	var bus_index: int = AudioServer.get_bus_index(MASTER_BUS_NAME)
	if bus_index == -1:
		return

	var db_value: float = MIN_VOLUME_DB if is_zero_approx(master_volume_linear) else linear_to_db(master_volume_linear)
	AudioServer.set_bus_volume_db(bus_index, db_value)


func _apply_window_mode() -> void:
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if is_fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)
