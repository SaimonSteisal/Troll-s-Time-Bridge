extends Node2D

@onready var tile_map: TileMap = $TileMap
@onready var entities_container: Node2D = $Entities
@onready var player: CharacterBody2D = $Player

var level_generator: Node

func _ready() -> void:
	GameManager.level_completed.connect(_on_level_completed)
	
	level_generator = preload("res://Godot/Scripts/LevelGenerator.gd").new()
	add_child(level_generator)
	level_generator.tile_map = tile_map
	level_generator.entities_container = entities_container
	level_generator.player = player
	
	# Generate Hub initially
	if GameManager.current_stage == 1:
		level_generator.generate_level(true)
	else:
		level_generator.generate_level(false)

func _on_level_completed() -> void:
	level_generator.generate_level(false)
