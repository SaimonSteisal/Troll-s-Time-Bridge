extends Node2D
class_name EntityMarker

@export var marker_type: String = "generic"
@export var entity_scene: PackedScene
@export var spawn_data: Dictionary = {}

func get_spawn_data() -> Dictionary:
	return spawn_data

func get_marker_type() -> String:
	return marker_type

func should_autoremove() -> bool:
	return spawn_data.get("autoremove", true)
