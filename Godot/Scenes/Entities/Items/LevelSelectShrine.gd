extends Area2D
class_name LevelSelectShrine

@onready var label: Label = $Label

var player_in_range: CharacterBody2D = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	label.visible = false
	EntityMarker.attach(self, "🗺️", Vector2(-24.0, -54.0))


func _process(_delta: float) -> void:
	if player_in_range != null and Input.is_action_just_pressed("interact"):
		var level_select: CanvasLayer = get_tree().current_scene.get_node_or_null("LevelSelect") as CanvasLayer
		if level_select != null and level_select.has_method("show_menu"):
			level_select.show_menu()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_range = body as CharacterBody2D
		label.visible = true
		var hud: CanvasLayer = get_tree().current_scene.get_node_or_null("CanvasLayer/HUD") as CanvasLayer
		if hud != null and hud.has_method("show_message"):
			hud.show_message("Press F to choose a chapter and stage.")


func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null
		label.visible = false
