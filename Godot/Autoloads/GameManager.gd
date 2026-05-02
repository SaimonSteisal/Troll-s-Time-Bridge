extends Node
class_name GameManager

signal scene_change_started(from_scene: String, to_scene: String)
signal scene_change_finished(active_scene: String)

@export var main_menu_scene: String = "res://Godot/Scenes/UI/MainMenu.tscn"
@export var hub_scene: String = "res://Godot/Scenes/Levels/Hub.tscn"
@export var level_scene: String = "res://Godot/Scenes/Levels/Level.tscn"

var _current_scene_path: String = ""

func _ready() -> void:
	var current_scene: Node = get_tree().current_scene
	if current_scene != null:
		_current_scene_path = current_scene.scene_file_path

func go_to_main_menu() -> void:
	change_scene(main_menu_scene)

func go_to_hub() -> void:
	change_scene(hub_scene)

func start_run() -> void:
	change_scene(level_scene)

func return_to_hub_and_save() -> void:
	if SaveManager != null:
		SaveManager.save_progress()
	change_scene(hub_scene)

func change_scene(scene_path: String) -> void:
	if scene_path.is_empty():
		push_error("GameManager: requested scene path is empty.")
		return

	if not ResourceLoader.exists(scene_path):
		push_error("GameManager: scene does not exist at path %s" % scene_path)
		return

	if _current_scene_path == scene_path:
		return

	scene_change_started.emit(_current_scene_path, scene_path)
	var err: int = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("GameManager: failed scene change to %s with error %d" % [scene_path, err])
		return

	_current_scene_path = scene_path
	scene_change_finished.emit(_current_scene_path)
