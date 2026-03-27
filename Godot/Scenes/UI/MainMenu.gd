extends Control

@onready var play_button: Button = $VBoxContainer/PlayButton
@onready var settings_button: Button = $VBoxContainer/SettingsButton
@onready var exit_button: Button = $VBoxContainer/ExitButton

func _ready():
	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	exit_button.pressed.connect(_on_exit_pressed)

func _on_play_pressed():
	# Load Hub Level
	get_tree().change_scene_to_file("res://Godot/Scenes/Levels/Hub.tscn")

func _on_settings_pressed():
	print("Settings not implemented yet")

func _on_exit_pressed():
	get_tree().quit()
