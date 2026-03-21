extends Control

@onready var play_button: Button = $VBoxContainer/PlayButton
@onready var settings_button: Button = $VBoxContainer/SettingsButton
@onready var exit_button: Button = $VBoxContainer/ExitButton


func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	exit_button.pressed.connect(_on_exit_pressed)


func _on_play_pressed() -> void:
	GameManager.start_new_game()
	get_tree().change_scene_to_file("res://Godot/Scenes/Levels/Hub.tscn")


func _on_settings_pressed() -> void:
	print("Settings not implemented yet")


func _on_exit_pressed() -> void:
	get_tree().quit()
