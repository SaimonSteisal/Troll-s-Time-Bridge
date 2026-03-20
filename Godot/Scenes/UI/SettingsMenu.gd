extends PanelContainer
class_name SettingsMenu

signal closed

@onready var volume_slider: HSlider = %VolumeSlider
@onready var volume_value_label: Label = %VolumeValueLabel
@onready var window_mode_check_button: CheckButton = %WindowModeCheckButton
@onready var close_button: Button = %CloseButton

func _ready() -> void:
	visible = false
	volume_slider.value_changed.connect(_on_volume_slider_value_changed)
	window_mode_check_button.toggled.connect(_on_window_mode_toggled)
	close_button.pressed.connect(_on_close_button_pressed)
	GameManager.master_volume_changed.connect(_sync_volume)
	GameManager.window_mode_changed.connect(_sync_window_mode)
	_sync_volume(GameManager.master_volume_linear)
	_sync_window_mode(GameManager.is_fullscreen)

func open() -> void:
	visible = true
	volume_slider.grab_focus()

func close() -> void:
	visible = false
	closed.emit()

func _on_volume_slider_value_changed(value: float) -> void:
	GameManager.set_master_volume_from_slider(value)

func _on_window_mode_toggled(toggled_on: bool) -> void:
	GameManager.set_window_mode(toggled_on)

func _on_close_button_pressed() -> void:
	close()

func _sync_volume(value: float) -> void:
	if not is_equal_approx(volume_slider.value, value):
		volume_slider.set_value_no_signal(value)
	volume_value_label.text = "%d%%" % int(round(value * 100.0))

func _sync_window_mode(is_fullscreen: bool) -> void:
	window_mode_check_button.set_pressed_no_signal(is_fullscreen)
	window_mode_check_button.text = "Fullscreen" if is_fullscreen else "Windowed"
