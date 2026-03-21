extends Area2D
class_name QuestBoard
const EntityMarker = preload("res://Godot/Scripts/EntityMarker.gd")

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	EntityMarker.attach(self, "📜", Vector2(-24.0, -54.0))

func _on_body_entered(body: Node2D):
	if body.is_in_group("player"):
		# Show Quest Board UI
		var hud = get_tree().root.get_node_or_null("Hub/CanvasLayer/HUD")
		if hud and hud.has_method("show_message"):
			hud.show_message("Quest Board: No quests available yet.")
		else:
			print("Quest Board Interacted")
