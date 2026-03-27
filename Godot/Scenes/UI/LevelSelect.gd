extends CanvasLayer

@onready var cancel_button: Button = $Control/Panel/VBoxContainer/CancelButton

func _ready():
	visible = false
	cancel_button.pressed.connect(_on_cancel_pressed)
	
	# Connect stage buttons
	for c in range(1, 4):
		var chapter_node = $Control/Panel/VBoxContainer/HBoxContainer.get_node("Chapter" + str(c))
		for s in range(1, 4):
			var btn = chapter_node.get_node("Btn" + str(c) + "_" + str(s)) as Button
			btn.pressed.connect(_on_stage_selected.bind(c, s))

func show_menu():
	visible = true
	get_tree().paused = true
	
	# Update button states based on progression
	var current_ch = GameManager.current_bridge
	var current_st = GameManager.current_stage
	
	for c in range(1, 4):
		var chapter_node = $Control/Panel/VBoxContainer/HBoxContainer.get_node("Chapter" + str(c))
		for s in range(1, 4):
			var btn = chapter_node.get_node("Btn" + str(c) + "_" + str(s)) as Button
			var is_unlocked = c < current_ch or (c == current_ch and s <= current_st)
			btn.disabled = not is_unlocked

func hide_menu():
	visible = false
	get_tree().paused = false

func _on_cancel_pressed():
	hide_menu()

func _on_stage_selected(chapter: int, stage: int):
	hide_menu()
	GameManager.current_bridge = chapter
	GameManager.current_stage = stage
	get_tree().reload_current_scene()
