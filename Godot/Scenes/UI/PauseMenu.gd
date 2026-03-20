extends CanvasLayer

@onready var resume_button: Button = $Control/VBoxContainer/ResumeButton
@onready var restart_button: Button = $Control/VBoxContainer/RestartButton
@onready var quit_button: Button = $Control/VBoxContainer/QuitButton


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		toggle_pause()
		get_viewport().set_input_as_handled()


func toggle_pause() -> void:
	var tree: SceneTree = get_tree()
	tree.paused = not tree.paused
	visible = tree.paused
	GameManager.set_game_state(GameManager.GameState.PAUSED if tree.paused else GameManager.GameState.IN_LEVEL)
	if visible:
		resume_button.grab_focus()


func _on_resume_pressed() -> void:
	toggle_pause()


func _on_restart_pressed() -> void:
	get_tree().paused = false
	GameManager.go_to_hub()


func _on_quit_pressed() -> void:
	get_tree().paused = false
	GameManager.go_to_main_menu()
