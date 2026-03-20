extends CanvasLayer

@onready var root_control: Control = $Root
@onready var play_button: Button = %PlayButton
@onready var settings_button: Button = %SettingsButton
@onready var exit_button: Button = %ExitButton
@onready var settings_menu: SettingsMenu = %SettingsMenu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameManager.set_game_state(GameManager.GameState.MAIN_MENU)
	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	settings_menu.closed.connect(_on_settings_closed)
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	play_button.call_deferred("grab_focus")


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
