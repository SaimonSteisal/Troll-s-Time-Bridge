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
	message_label.text = "YOU DIED\nReturning to Hub..."
	var timer: SceneTreeTimer = get_tree().create_timer(1.25)
	timer.timeout.connect(_hide_overlay)

func _hide_overlay() -> void:
	visible = false

func _on_restart_pressed() -> void:
	GameManager.go_to_hub()

func _on_quit_pressed() -> void:
	GameManager.go_to_main_menu()
