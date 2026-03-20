extends Control

@onready var play_button: Button = $MarginContainer/VBoxContainer/PlayButton
@onready var settings_button: Button = $MarginContainer/VBoxContainer/SettingsButton
@onready var exit_button: Button = $MarginContainer/VBoxContainer/ExitButton
@onready var settings_menu: SettingsMenu = $SettingsMenu

func _ready() -> void:
	GameManager.set_game_state(GameManager.GameState.MAIN_MENU)
	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	settings_menu.closed.connect(_on_settings_closed)

func _on_play_pressed() -> void:
	GameManager.go_to_hub()

func _on_settings_pressed() -> void:
	settings_menu.open()
	settings_button.disabled = true

func _on_settings_closed() -> void:
	settings_button.disabled = false
	settings_button.grab_focus()

func _on_exit_pressed() -> void:
	get_tree().quit()
