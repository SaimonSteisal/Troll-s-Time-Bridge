extends Node

enum LoopState { BOOT, HUB, RUN, ERA_TRANSITION, DEAD }

class PlayerStats:
	var max_hp: int = 100
	var max_size: float = 3.0

signal state_changed(previous: LoopState, current: LoopState)
signal bridge_progressed(bridges_cleared: int, bridges_required: int)
signal era_advanced(new_era: int)
signal goats_changed(current_run_goats: int, total_goats: int)
signal health_changed(current_health: int, max_health: int)

@export var main_menu_scene: String = "res://Godot/Scenes/UI/MainMenu.tscn"
@export var hub_scene: String = "res://Godot/Scenes/Levels/Hub.tscn"
@export var level_scene: String = "res://Godot/Scenes/Levels/Level.tscn"
@export var loadout_scene: String = "res://Godot/Scenes/UI/LoadoutMenu.tscn"
@export var bridges_per_era: int = 3
@export var base_difficulty: float = 1.0
@export var difficulty_step_per_era: float = 0.25

var loop_state: LoopState = LoopState.BOOT
var current_era: int = 1
var bridges_cleared_in_era: int = 0
var run_goats_collected: int = 0
var run_difficulty: float = 1.0
var difficulty_multiplier: float = 1.0
var active_loadout: Array[String] = []
var goats: int = 0
var current_cheese: int = 0
var current_hp: int = 100
var player_stats: PlayerStats = PlayerStats.new()

const LOADOUT_LIBRARY: Dictionary = {
	"buff_health_tonic": {"base_health": 5.0, "category": "Buff"},
	"buff_swiftness": {"move_speed": 0.10, "category": "Buff"},
	"special_arcane_mark": {"cheese_efficiency": 0.20, "category": "Special"}
}

var _current_scene_path: String = ""

func _ready() -> void:
	SaveManager.ensure_starter_items()
	var scene: Node = get_tree().current_scene
	if scene != null:
		_current_scene_path = scene.scene_file_path
	current_era = int(SaveManager.get_save_data(&"current_era"))
	goats = int(SaveManager.get_save_data(&"total_goats"))
	_apply_era_difficulty()
	_set_state(LoopState.HUB)
	if not EventBus.player_died.is_connected(_on_player_died):
		EventBus.player_died.connect(_on_player_died)

func start_run() -> void:
	_set_state(LoopState.HUB)
	_change_scene(loadout_scene)

func cancel_loadout_and_return_hub() -> void:
	active_loadout.clear()
	go_to_hub()

func confirm_loadout_and_start(selected_item_ids: Array[String]) -> void:
	active_loadout.clear()
	for item_id: String in selected_item_ids:
		if SaveManager.is_item_unlocked(item_id) and LOADOUT_LIBRARY.has(item_id):
			active_loadout.append(item_id)
	begin_run_from_hub()

func begin_run_from_hub() -> void:
	run_goats_collected = 0
	bridges_cleared_in_era = 0
	_apply_era_difficulty()
	_set_state(LoopState.RUN)
	var level_resource: PackedScene = load(level_scene) as PackedScene
	if level_resource == null:
		push_error("GameManager: could not load level scene.")
		go_to_hub()
		return
	var level_instance: Node = level_resource.instantiate()
	if level_instance.has_method("initialize_run"):
		level_instance.call("initialize_run", get_active_loadout_modifiers())
	get_tree().root.add_child(level_instance)
	var current_scene: Node = get_tree().current_scene
	if current_scene != null:
		current_scene.queue_free()
	get_tree().current_scene = level_instance
	_current_scene_path = level_scene

func on_goat_collected(amount: int = 1) -> void:
	run_goats_collected += maxi(0, amount)
	var lifetime_goats: int = int(SaveManager.get_save_data(&"total_goats")) + maxi(0, amount)
	goats_changed.emit(run_goats_collected, lifetime_goats)

func return_to_hub_after_death() -> void:
	SaveManager.add_total_goats(run_goats_collected)
	SaveManager.set_save_data(&"run_deaths", int(SaveManager.get_save_data(&"run_deaths")) + 1)
	SaveManager.save_progress()
	_set_state(LoopState.DEAD)
	_change_scene(hub_scene)
	_set_state(LoopState.HUB)

func go_to_hub() -> void:
	_set_state(LoopState.HUB)
	_change_scene(hub_scene)

func _on_player_died() -> void:
	if loop_state == LoopState.RUN:
		return_to_hub_after_death()

func _apply_era_difficulty() -> void:
	run_difficulty = base_difficulty + (float(current_era - 1) * difficulty_step_per_era)
	difficulty_multiplier = run_difficulty

func _set_state(next_state: LoopState) -> void:
	if loop_state == next_state:
		return
	var previous: LoopState = loop_state
	loop_state = next_state
	state_changed.emit(previous, loop_state)

func _change_scene(scene_path: String) -> void:
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		return
	if _current_scene_path == scene_path:
		return
	var err: int = get_tree().change_scene_to_file(scene_path)
	if err == OK:
		_current_scene_path = scene_path

func get_active_loadout_modifiers() -> Dictionary[String, float]:
	var merged: Dictionary[String, float] = {}
	for item_id: String in active_loadout:
		if not LOADOUT_LIBRARY.has(item_id):
			continue
		var modifiers: Dictionary = LOADOUT_LIBRARY[item_id] as Dictionary
		for key: String in modifiers.keys():
			if key == "category":
				continue
			merged[key] = float(merged.get(key, 0.0)) + float(modifiers[key])
	return merged
