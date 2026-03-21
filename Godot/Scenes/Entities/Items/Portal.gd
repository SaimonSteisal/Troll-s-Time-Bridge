extends Area2D
class_name Portal
const EntityMarker = preload("res://Godot/Scripts/EntityMarker.gd")

signal entered

var player_in_range: CharacterBody2D = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	EntityMarker.attach(self, "🌀", Vector2(-24.0, -54.0))


func _process(_delta: float) -> void:
	if player_in_range != null and Input.is_action_just_pressed("interact"):
		GameManager.next_level()
		entered.emit()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_in_range = body as CharacterBody2D
		var hud: CanvasLayer = get_tree().current_scene.get_node_or_null("CanvasLayer/HUD") as CanvasLayer
		if hud != null and hud.has_method("show_message"):
			var next_label: String = "first stage" if GameManager.is_in_hub() else "next stage"
			if GameManager.current_stage >= GameManager.MAX_STAGES_PER_BRIDGE:
				next_label = "hub"
			hud.show_message("Press F to enter the portal to the %s." % next_label)


func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null
