extends Node2D

@onready var tile_map: TileMap = $TileMap
@onready var entities_container: Node2D = $Entities
@onready var player: CharacterBody2D = $Entities/Player

func _ready():
	# Initialize Level Generator
	var level_generator = preload("res://Godot/Scripts/LevelGenerator.gd").new()
	level_generator.tile_map = tile_map
	level_generator.entities_container = entities_container
	level_generator.player = player
	
	# Generate Hub
	level_generator.generate_level(true)
