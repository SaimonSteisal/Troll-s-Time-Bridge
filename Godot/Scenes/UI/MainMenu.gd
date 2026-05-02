extends Control

@onready var play_button: Button = %PlayButton
@onready var settings_button: Button = %SettingsButton
@onready var status_label: Label = %StatusLabel

func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(_on_settings_pressed)

func _on_play_pressed() -> void:
	var click_tween: Tween = create_tween()
	click_tween.tween_property(play_button, "scale", Vector2(1.06, 1.06), 0.07)
	click_tween.tween_property(play_button, "scale", Vector2.ONE, 0.08)
	GameManager.go_to_hub()

func _on_settings_pressed() -> void:
	status_label.text = "Settings panel arrives in Step 2.5"
	status_label.modulate.a = 0.0
	var fade_tween: Tween = create_tween()
	fade_tween.tween_property(status_label, "modulate:a", 1.0, 0.2)
	fade_tween.tween_interval(1.0)
	fade_tween.tween_property(status_label, "modulate:a", 0.0, 0.25)
