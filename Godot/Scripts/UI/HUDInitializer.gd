# Godot/Scripts/UI/HUDInitializer.gd
## HUD Initialization Helper - Script-based UI recovery
## Use this when HUD.tscn is corrupted or has invalid parameters

extends Node
class_name HUDInitializer

static func create_hud_programmatically() -> CanvasLayer:
	var hud = CanvasLayer.new()
	hud.name = "HUD"
	
	# Create main control container
	var control = Control.new()
	control.name = "Control"
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(control)
	
	# Top-left container (Health/Size)
	var top_left = create_top_left_panel()
	control.add_child(top_left)
	
	# Top-right container (Stats)
	var top_right = create_top_right_panel()
	control.add_child(top_right)
	
	# Center message label
	var message_label = Label.new()
	message_label.name = "MessageLabel"
	message_label.set_anchors_preset(Control.PRESET_CENTER)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.modulate.a = 0.0
	control.add_child(message_label)
	
	# Pause button
	var pause_button = Button.new()
	pause_button.name = "PauseButton"
	pause_button.position = Vector2(10, 10)
	pause_button.text = "II"
	control.add_child(pause_button)
	
	# Abilities container
	var abilities_container = create_abilities_container()
	control.add_child(abilities_container)
	
	return hud

static func create_top_left_panel() -> Control:
	var container = VBoxContainer.new()
	container.name = "TopLeft"
	container.position = Vector2(20, 20)
	
	# HP Container
	var hp_container = _create_stat_container("HP", "HPContainer")
	container.add_child(hp_container)
	
	# Size Container
	var size_container = _create_stat_container("Size", "SizeContainer")
	container.add_child(size_container)
	
	return container

static func _create_stat_container(label_text: String, name: String) -> VBoxContainer:
	var vbox = VBoxContainer.new()
	vbox.name = name
	
	var label = Label.new()
	label.name = label_text + "Label"
	label.text = label_text + ": 100/100"
	vbox.add_child(label)
	
	var progress = ProgressBar.new()
	progress.name = label_text + "Bar"
	progress.max_value = 100
	progress.value = 100
	progress.custom_minimum_size.x = 150
	vbox.add_child(progress)
	
	return vbox

static func create_top_right_panel() -> Control:
	var container = VBoxContainer.new()
	container.name = "TopRight"
	container.position = Vector2(1100, 20)
	container.add_theme_constant_override("separation", 10)
	
	# Goats panel
	var goats_panel = _create_resource_panel("Goats", "🐐")
	container.add_child(goats_panel)
	
	# Cheese panel
	var cheese_panel = _create_resource_panel("Cheese", "🧀")
	container.add_child(cheese_panel)
	
	# Era panel
	var era_vbox = VBoxContainer.new()
	era_vbox.name = "EraPanel"
	
	var era_label = Label.new()
	era_label.name = "EraLabel"
	era_label.text = "Medieval"
	era_vbox.add_child(era_label)
	
	var stage_label = Label.new()
	stage_label.name = "StageLabel"
	stage_label.text = "CH 1 • LVL 1"
	era_vbox.add_child(stage_label)
	
	container.add_child(era_vbox)
	
	return container

static func _create_resource_panel(name: String, icon: String) -> HBoxContainer:
	var hbox = HBoxContainer.new()
	hbox.name = name + "Panel"
	
	var icon_label = Label.new()
	icon_label.name = "IconLabel"
	icon_label.text = icon
	hbox.add_child(icon_label)
	
	var value_label = Label.new()
	value_label.name = name + "Label"
	value_label.text = "0"
	hbox.add_child(value_label)
	
	return hbox

static func create_abilities_container() -> HBoxContainer:
	var container = HBoxContainer.new()
	container.name = "AbilitiesContainer"
	container.position = Vector2(20, 650)
	container.add_theme_constant_override("separation", 10)
	
	var grow_button = Button.new()
	grow_button.name = "GrowButton"
	grow_button.text = "Grow"
	grow_button.custom_minimum_size = Vector2(80, 40)
	container.add_child(grow_button)
	
	var shrink_button = Button.new()
	shrink_button.name = "ShrinkButton"
	shrink_button.text = "Shrink"
	shrink_button.custom_minimum_size = Vector2(80, 40)
	container.add_child(shrink_button)
	
	return container

static func attach_to_scene(scene: Node) -> CanvasLayer:
	var hud = create_hud_programmatically()
	scene.add_child(hud)
	
	# Attach HUDController script if not already present
	if not hud.has_node("Script"):
		var controller_script = load("res://Godot/Scripts/UI/HUDController.gd")
		if controller_script:
			hud.set_script(controller_script)
	
	return hud

static func show_message(hud: CanvasLayer, text: String, duration: float = 2.0) -> void:
	if hud == null:
		push_error("HUD is null!")
		return
	
	var message_label = hud.get_node_or_null("Control/MessageLabel")
	if message_label == null:
		push_error("MessageLabel not found in HUD!")
		return
	
	message_label.text = text
	message_label.modulate.a = 1.0
	message_label.visible = true
	
	# Simple fade out using tween
	var tween = hud.create_tween()
	tween.tween_interval(duration)
	tween.tween_property(message_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): message_label.visible = false)
