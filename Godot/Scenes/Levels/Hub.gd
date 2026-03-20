extends Node2D

const LEVEL_GENERATOR_SCRIPT: GDScript = preload("res://Godot/Scripts/LevelGenerator.gd")

@onready var tile_map: TileMap = $TileMap
@onready var entities_container: Node2D = $Entities
@onready var player: CharacterBody2D = $Player
@onready var hud: CanvasLayer = %HUD
@onready var level_boundaries: LevelBoundaryBuilder = $LevelBoundaries

var level_generator: Node = null

func _ready() -> void:
	GameManager.set_game_state(GameManager.GameState.HUB if GameManager.current_stage == 1 else GameManager.GameState.IN_LEVEL)
	GameManager.level_completed.connect(_on_level_completed)
	GameManager.player_died.connect(_on_player_died)
	GameManager.stage_changed.connect(_on_stage_changed)
	level_generator = LEVEL_GENERATOR_SCRIPT.new()
	add_child(level_generator)
	level_generator.tile_map = tile_map
	level_generator.entities_container = entities_container
	level_generator.player = player
	level_generator.level_boundaries = level_boundaries
	_generate_current_level()

func _generate_current_level() -> void:
	var is_hub: bool = GameManager.current_stage == 1
	level_generator.generate_level(is_hub)
	if hud != null and hud.has_method("show_message"):
		hud.show_message("Bridge %d - Stage %d" % [GameManager.current_bridge, GameManager.current_stage], 1.5)

func _on_level_completed() -> void:
	call_deferred("_generate_current_level")

func _on_player_died() -> void:
	for child: Node in entities_container.get_children():
		if is_instance_valid(child):
			child.set_physics_process(false)


func _on_stage_changed(_current_bridge: int, current_stage: int) -> void:
	if current_stage == 1:
		GameManager.set_game_state(GameManager.GameState.HUB)
	else:
		GameManager.set_game_state(GameManager.GameState.IN_LEVEL)
