extends CanvasLayer

@onready var resume_button: Button = $Control/Panel/VBoxContainer/ResumeButton
@onready var save_button: Button = $Control/Panel/VBoxContainer/SaveButton
@onready var quit_button: Button = $Control/Panel/VBoxContainer/QuitButton

func _ready() -> void:
	visible = false
	resume_button.pressed.connect(_on_resume_pressed)
	save_button.pressed.connect(_on_save_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"): # Escape
		toggle_pause()

func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	visible = get_tree().paused
	
	if visible:
		resume_button.grab_focus()

func _on_resume_pressed() -> void:
	toggle_pause()

func _on_save_pressed() -> void:
	GameManager.save_game()
	var hud: CanvasLayer = get_tree().current_scene.get_node_or_null("CanvasLayer/HUD") as CanvasLayer
	if hud and hud.has_method("show_message"):
		hud.show_message("GAME SAVED")
	toggle_pause()

func _on_quit_pressed() -> void:
	toggle_pause()
	get_tree().change_scene_to_file("res://Godot/Scenes/UI/MainMenu.tscn")
