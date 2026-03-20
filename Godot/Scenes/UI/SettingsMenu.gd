extends PanelContainer
class_name SettingsMenu

signal closed

@export_range(0.0, 1.0, 0.01) var default_volume: float = 1.0

@onready var volume_slider: HSlider = %VolumeSlider
@onready var volume_value_label: Label = %VolumeValueLabel
@onready var window_mode_check_button: CheckButton = %WindowModeCheckButton
@onready var close_button: Button = %CloseButton


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.01

	volume_slider.value_changed.connect(_on_volume_slider_value_changed)
	window_mode_check_button.toggled.connect(_on_window_mode_toggled)
	close_button.pressed.connect(_on_close_button_pressed)
	GameManager.master_volume_changed.connect(_sync_volume)
	GameManager.window_mode_changed.connect(_sync_window_mode)

	_sync_volume(GameManager.master_volume_linear if GameManager != null else default_volume)
	_sync_window_mode(GameManager.is_fullscreen)


func open() -> void:
	visible = true
	_set_scrim_visible(true)
	call_deferred("grab_focus")
	volume_slider.call_deferred("grab_focus")


func close() -> void:
	visible = false
	_set_scrim_visible(false)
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


func _sync_window_mode(is_fullscreen_enabled: bool) -> void:
	window_mode_check_button.set_pressed_no_signal(is_fullscreen_enabled)
	window_mode_check_button.text = "Fullscreen" if is_fullscreen_enabled else "Windowed"


func _set_scrim_visible(is_visible: bool) -> void:
	var scrim: CanvasItem = get_parent().get_node_or_null("SettingsScrim") as CanvasItem
	if scrim != null:
		scrim.visible = is_visible
