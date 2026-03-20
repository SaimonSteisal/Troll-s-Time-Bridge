extends Node2D

@onready var tile_map: TileMap = $TileMap
@onready var entities_container: Node2D = $Entities
@onready var player: CharacterBody2D = $Player
@onready var hud: CanvasLayer = $CanvasLayer/HUD

var level_generator: Node

func _ready() -> void:
	GameManager.level_completed.connect(_on_level_completed)
	GameManager.player_died.connect(_on_player_died)

	level_generator = preload("res://Godot/Scripts/LevelGenerator.gd").new()
	add_child(level_generator)
	level_generator.tile_map = tile_map
	level_generator.entities_container = entities_container
	level_generator.player = player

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
