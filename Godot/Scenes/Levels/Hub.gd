extends Node2D

@onready var tile_map: TileMap = $TileMap
@onready var entities_container: Node2D = $Entities
@onready var player: CharacterBody2D = $Player

var level_generator: Node = null

func _ready() -> void:
	GameManager.progression_changed.connect(_on_progression_changed)
	
	level_generator = preload("res://Godot/Scripts/LevelGenerator.gd").new()
	add_child(level_generator)
	level_generator.tile_map = tile_map
	level_generator.entities_container = entities_container
	level_generator.player = player
	
	_regenerate_current_space()

func _on_progression_changed(_new_bridge: int, _new_stage: int, _new_era_index: int) -> void:
	_regenerate_current_space()


func _regenerate_current_space() -> void:
	if level_generator == null:
		return
	level_generator.generate_level(GameManager.is_in_hub())
