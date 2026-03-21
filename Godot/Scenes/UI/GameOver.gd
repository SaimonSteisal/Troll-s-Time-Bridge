extends CanvasLayer

@onready var restart_button: Button = $Control/VBoxContainer/RestartButton
@onready var quit_button: Button = $Control/VBoxContainer/QuitButton
@onready var message_label: Label = $Control/VBoxContainer/MessageLabel


func _ready() -> void:
	visible = false
	restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	GameManager.player_died.connect(_on_player_died)


func _on_player_died() -> void:
	visible = true
	var lost_goats: int = int(floor(float(GameManager.goats) / 2.0))
	message_label.text = "YOU DIED\nLost %d Goats\nRevive in Hub" % [lost_goats]
	GameManager.goats = lost_goats
	GameManager.save_game()
	get_tree().paused = true
	restart_button.grab_focus()


func _on_restart_pressed() -> void:
	visible = false
	get_tree().paused = false
	GameManager.revive_in_hub()
	get_tree().change_scene_to_file("res://Godot/Scenes/Levels/Hub.tscn")


func _on_quit_pressed() -> void:
	visible = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Godot/Scenes/UI/MainMenu.tscn")
