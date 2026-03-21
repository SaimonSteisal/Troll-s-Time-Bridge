extends CanvasLayer

const TOTAL_CHAPTERS: int = 3
const STAGES_PER_CHAPTER: int = 10

@onready var chapters_container: HBoxContainer = $Control/Panel/VBoxContainer/HBoxContainer
@onready var cancel_button: Button = $Control/Panel/VBoxContainer/CancelButton

var chapter_columns: Array[VBoxContainer] = []


func _ready() -> void:
	visible = false
	cancel_button.pressed.connect(_on_cancel_pressed)
	_build_stage_buttons()
	GameManager.progression_changed.connect(_on_progression_changed)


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
		for stage: int in range(1, STAGES_PER_CHAPTER + 1):
			var button: Button = Button.new()
			button.custom_minimum_size = Vector2(0.0, 40.0)
			button.text = "Stage %d" % stage
			button.set_meta("stage", stage)
			button.pressed.connect(_on_stage_selected.bind(chapter_index + 1, stage))
			chapter_node.add_child(button)


func show_menu() -> void:
	visible = true
	get_tree().paused = true
	_update_button_states()
	_focus_first_available_button()


func hide_menu() -> void:
	visible = false
	get_tree().paused = false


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
			var stage: int = int(button.get_meta("stage", 1))
			var chapter: int = chapter_index + 1
			var is_unlocked: bool = (
				chapter < GameManager.current_bridge
				or (chapter == GameManager.current_bridge and stage <= GameManager.current_stage)
			)
			button.disabled = not is_unlocked
			button.text = (
				"Stage %d%s"
				% [
					stage,
					(
						" • Current"
						if (
							chapter == GameManager.current_bridge
							and stage == GameManager.current_stage
						)
						else ""
					)
				]
			)


func _on_cancel_pressed() -> void:
	hide_menu()


func _on_stage_selected(chapter: int, stage: int) -> void:
	hide_menu()
	GameManager.current_bridge = chapter
	GameManager.current_stage = stage
	GameManager.progression_changed.emit(
		GameManager.current_bridge, GameManager.current_stage, GameManager.current_era_index
	)
	GameManager.save_game()
	get_tree().reload_current_scene()


func _on_progression_changed(_new_bridge: int, _new_stage: int, _new_era_index: int) -> void:
	if visible:
		_update_button_states()
