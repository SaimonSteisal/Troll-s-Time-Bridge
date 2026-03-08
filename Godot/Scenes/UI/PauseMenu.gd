extends CanvasLayer

@onready var resume_button: Button = $Control/VBoxContainer/ResumeButton
@onready var restart_button: Button = $Control/VBoxContainer/RestartButton
@onready var quit_button: Button = $Control/VBoxContainer/QuitButton

func _ready():
	visible = false
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

func _input(event):
	if event.is_action_pressed("ui_cancel"): # Escape
		toggle_pause()

func toggle_pause():
	get_tree().paused = not get_tree().paused
	visible = get_tree().paused
	
	if visible:
		resume_button.grab_focus()

func _on_resume_pressed():
	toggle_pause()

func _on_restart_pressed():
	toggle_pause()
	GameManager.reset_run()
	get_tree().reload_current_scene()

func _on_quit_pressed():
	toggle_pause()
	get_tree().change_scene_to_file("res://Scenes/UI/MainMenu.tscn")
