extends CanvasLayer

@onready var resume_button: Button = $Control/VBoxContainer/ResumeButton
@onready var restart_button: Button = $Control/VBoxContainer/RestartButton
@onready var quit_button: Button = $Control/VBoxContainer/QuitButton

func _ready() -> void:
	visible = false
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		toggle_pause()

func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	visible = get_tree().paused
	if visible:
		resume_button.grab_focus()

func _on_resume_pressed() -> void:
	toggle_pause()

func _on_restart_pressed() -> void:
	toggle_pause()
	GameManager.reset_run()
	get_tree().reload_current_scene()

func _on_quit_pressed() -> void:
	toggle_pause()
	get_tree().change_scene_to_file("res://Godot/Scenes/UI/MainMenu.tscn")
