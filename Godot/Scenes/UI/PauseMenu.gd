extends CanvasLayer

@onready var resume_button: Button = $Control/Panel/VBoxContainer/ResumeButton
@onready var save_button: Button = $Control/Panel/VBoxContainer/SaveButton
@onready var quit_button: Button = $Control/Panel/VBoxContainer/QuitButton

func _ready():
	visible = false
	resume_button.pressed.connect(_on_resume_pressed)
	save_button.pressed.connect(_on_save_pressed)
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

func _on_save_pressed():
	GameManager.save_game()
	# Optionally show a message that the game was saved
	var hud = get_tree().root.get_node_or_null("Hub/CanvasLayer/HUD")
	if hud and hud.has_method("show_message"):
		hud.show_message("GAME SAVED")
	toggle_pause()

func _on_quit_pressed():
	toggle_pause()
	get_tree().change_scene_to_file("res://Godot/Scenes/UI/MainMenu.tscn")
