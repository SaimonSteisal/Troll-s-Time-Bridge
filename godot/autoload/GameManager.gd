extends Node
class_name GameManager

signal goats_changed(value: int)
signal bridge_changed(value: int)
signal era_changed(value: StringName)
signal game_paused_changed(value: bool)
signal player_hp_changed(current_hp: float, max_hp: float)
signal player_size_changed(value: float)
signal save_slot_changed(slot: int)

const MIN_BRIDGE: int = 1
const MAX_BRIDGE: int = 3

var goats: int = 0:
	set(value):
		goats = max(0, value)
		goats_changed.emit(goats)

var current_bridge: int = MIN_BRIDGE:
	set(value):
		current_bridge = clampi(value, MIN_BRIDGE, MAX_BRIDGE)
		bridge_changed.emit(current_bridge)

var current_era: StringName = &"medieval":
	set(value):
		current_era = value
		era_changed.emit(current_era)

var game_paused: bool = false:
	set(value):
		game_paused = value
		game_paused_changed.emit(game_paused)
		get_tree().paused = game_paused

var selected_save_slot: int = 1:
	set(value):
		selected_save_slot = maxi(1, value)
		save_slot_changed.emit(selected_save_slot)

var player_hp: float = 20.0
var player_max_hp: float = 20.0
var player_size: float = 1.0

func _ready() -> void:
	reset_run_state()

func reset_run_state() -> void:
	goats = 0
	current_bridge = MIN_BRIDGE
	current_era = &"medieval"
	game_paused = false
	player_max_hp = 20.0
	player_hp = player_max_hp
	player_size = 1.0
	player_hp_changed.emit(player_hp, player_max_hp)
	player_size_changed.emit(player_size)

func add_goats(amount: int) -> void:
	goats += amount

func advance_bridge() -> void:
	current_bridge += 1

func set_era(era_id: StringName) -> void:
	current_era = era_id

func update_player_hp(value: float, max_value: float) -> void:
	player_hp = clampf(value, 0.0, max_value)
	player_max_hp = maxf(1.0, max_value)
	player_hp_changed.emit(player_hp, player_max_hp)

func update_player_size(value: float) -> void:
	player_size = value
	player_size_changed.emit(player_size)

func toggle_pause() -> void:
	game_paused = not game_paused
