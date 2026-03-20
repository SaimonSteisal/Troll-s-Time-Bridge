extends Node2D

const LEVEL_GENERATOR_SCRIPT: GDScript = preload("res://Godot/Scripts/LevelGenerator.gd")

@onready var floor_layer: TileMapLayer = $FloorLayer
@onready var wall_layer: TileMapLayer = $WallLayer
@onready var entities_root: Node2D = $Entities
@onready var markers_root: Node2D = $Markers
@onready var exits_root: Node2D = $Exits
@onready var player: CharacterBody2D = $Player
@onready var hud: CanvasLayer = %HUD

var level_generator: LevelGenerator = null


func _ready() -> void:
	GameManager.set_game_state(GameManager.GameState.HUB if GameManager.current_stage == 1 else GameManager.GameState.IN_LEVEL)
	GameManager.level_completed.connect(_on_level_completed)
	GameManager.player_died.connect(_on_player_died)
	GameManager.stage_changed.connect(_on_stage_changed)

	level_generator = LEVEL_GENERATOR_SCRIPT.new() as LevelGenerator
	level_generator.floor_layer = floor_layer
	level_generator.wall_layer = wall_layer
	level_generator.entity_container = entities_root
	level_generator.marker_container = markers_root
	level_generator.exit_anchor = exits_root
	level_generator.player_spawn_ready.connect(_on_player_spawn_ready)
	add_child(level_generator)

	_generate_current_level()


func _generate_current_level() -> void:
	var bridge_number: int = ((GameManager.current_bridge - 1) % 3) + 1
	level_generator.generate_level(GameManager.current_era_index, bridge_number)
	if hud != null and hud.has_method("show_message"):
		hud.show_message("Bridge %d - Stage %d" % [bridge_number, GameManager.current_stage], 1.5)


func _on_player_spawn_ready(spawn_marker: Marker2D) -> void:
	player.global_position = spawn_marker.global_position
	GameManager.log_event("Bridge generated for era %d at %s" % [GameManager.current_era_index, spawn_marker.global_position])


func _on_level_completed() -> void:
	call_deferred("_generate_current_level")


func _on_player_died() -> void:
	for child: Node in entities_root.get_children():
		if is_instance_valid(child):
			child.set_physics_process(false)


func _on_stage_changed(_current_bridge: int, current_stage: int) -> void:
	if current_stage == 1:
		GameManager.set_game_state(GameManager.GameState.HUB)
	else:
		GameManager.set_game_state(GameManager.GameState.IN_LEVEL)
