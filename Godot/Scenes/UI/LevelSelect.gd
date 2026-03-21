extends CanvasLayer

const TOTAL_CHAPTERS: int = 3
const STAGES_PER_CHAPTER: int = 10
const HUB_LABEL: String = "Hub"
const DEFAULT_STAGE_LABEL: String = "Stage"

@onready var panel: Panel = $Control/Panel
@onready var chapters_container: HBoxContainer = $Control/Panel/VBoxContainer/ScrollContainer/HBoxContainer
@onready var cancel_button: Button = $Control/Panel/VBoxContainer/CancelButton

var chapter_columns: Array[VBoxContainer] = []
var stage_button_style_normal: StyleBox = null
var stage_button_style_hover: StyleBox = null
var stage_button_style_pressed: StyleBox = null
var stage_button_style_focus: StyleBox = null


func _ready() -> void:
	visible = false
	_stage_button_style_cache()
	cancel_button.pressed.connect(_on_cancel_pressed)
	_build_stage_buttons()
	GameManager.progression_changed.connect(_on_progression_changed)


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide_menu()


func _stage_button_style_cache() -> void:
	var sample_button: Button = cancel_button
	stage_button_style_normal = sample_button.get_theme_stylebox("normal")
	stage_button_style_hover = sample_button.get_theme_stylebox("hover")
	stage_button_style_pressed = sample_button.get_theme_stylebox("pressed")
	stage_button_style_focus = sample_button.get_theme_stylebox("focus")


func _build_stage_buttons() -> void:
	chapter_columns.clear()
	for chapter_index: int in range(TOTAL_CHAPTERS):
		var chapter_node: VBoxContainer = (
			chapters_container.get_node("Chapter%d" % (chapter_index + 1)) as VBoxContainer
		)
		chapter_columns.append(chapter_node)
		for child: Node in chapter_node.get_children():
			if child is Button:
				child.queue_free()
		for stage: int in range(GameManager.HUB_STAGE, STAGES_PER_CHAPTER + 1):
			var button: Button = _create_stage_button(chapter_index + 1, stage)
			chapter_node.add_child(button)


func _create_stage_button(chapter: int, stage: int) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(0.0, 44.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.theme_override_styles.normal = stage_button_style_normal
	button.theme_override_styles.hover = stage_button_style_hover
	button.theme_override_styles.pressed = stage_button_style_pressed
	button.theme_override_styles.focus = stage_button_style_focus
	button.text = _get_stage_button_text(chapter, stage)
	button.set_meta("stage", stage)
	button.set_meta("chapter", chapter)
	button.pressed.connect(_on_stage_selected.bind(chapter, stage))
	return button


func show_menu() -> void:
	visible = true
	get_tree().paused = true
	_update_panel_size()
	_update_button_states()
	_focus_first_available_button()


func hide_menu() -> void:
	visible = false
	get_tree().paused = false


func _update_panel_size() -> void:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var panel_width: float = clampf(viewport_size.x * 0.72, 760.0, 1080.0)
	var panel_height: float = clampf(viewport_size.y * 0.82, 560.0, 860.0)
	panel.size = Vector2(panel_width, panel_height)
	panel.position = (viewport_size - panel.size) * 0.5


func _focus_first_available_button() -> void:
	for chapter_node: VBoxContainer in chapter_columns:
		for child: Node in chapter_node.get_children():
			if child is Button and not child.disabled:
				(child as Button).grab_focus()
				return
	cancel_button.grab_focus()


func _update_button_states() -> void:
	for chapter_index: int in range(chapter_columns.size()):
		var chapter_node: VBoxContainer = chapter_columns[chapter_index]
		for child: Node in chapter_node.get_children():
			if child is not Button:
				continue
			var button: Button = child as Button
			var stage: int = int(button.get_meta("stage", GameManager.HUB_STAGE))
			var chapter: int = chapter_index + 1
			var is_unlocked: bool = _is_stage_unlocked(chapter, stage)
			button.disabled = not is_unlocked
			button.text = _get_stage_button_text(chapter, stage)
			button.modulate = Color(1.0, 1.0, 1.0, 1.0 if is_unlocked else 0.45)
			if chapter == GameManager.current_bridge and stage == GameManager.current_stage:
				button.text += " • Current"


func _is_stage_unlocked(chapter: int, stage: int) -> bool:
	if chapter < GameManager.current_bridge:
		return true
	if chapter > GameManager.current_bridge:
		return false
	return stage <= GameManager.current_stage


func _on_cancel_pressed() -> void:
	hide_menu()


func _on_stage_selected(chapter: int, stage: int) -> void:
	hide_menu()
	GameManager.set_progression(chapter, stage)
	get_tree().reload_current_scene()


func _on_progression_changed(_new_bridge: int, _new_stage: int, _new_era_index: int) -> void:
	if visible:
		_update_button_states()


func _get_stage_button_text(_chapter: int, stage: int) -> String:
	if stage == GameManager.HUB_STAGE:
		return HUB_LABEL
	return "%s %d" % [DEFAULT_STAGE_LABEL, stage]
