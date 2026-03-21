extends Area2D
class_name QuestBoard

@onready var label: Label = $Label

var player_in_range: CharacterBody2D = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	label.visible = false
	EntityMarker.attach(self, "📜", Vector2(-24.0, -54.0))


func _process(_delta: float) -> void:
	if player_in_range != null and Input.is_action_just_pressed("interact"):
		_show_board()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_range = body as CharacterBody2D
		label.visible = true
		_show_hud_message("Press F to inspect the quest board.")


func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null
		label.visible = false


func _show_board() -> void:
	_show_hud_message(
		"Quest Board: bring goats home, grow stronger, and enter the portal when ready.", 3.0
	)


func _show_hud_message(text: String, duration: float = 2.0) -> void:
	var hud: CanvasLayer = get_tree().current_scene.get_node_or_null("CanvasLayer/HUD") as CanvasLayer
	if hud != null and hud.has_method("show_message"):
		hud.show_message(text, duration)
