extends Area2D
class_name LevelSelectShrine
const EntityMarker = preload("res://Godot/Scripts/EntityMarker.gd")

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	EntityMarker.attach(self, "🗺️", Vector2(-24.0, -54.0))

func _on_body_entered(body: Node2D):
	if body.is_in_group("player"):
		# Show Level Select UI
		var level_select = get_tree().root.get_node_or_null("Hub/LevelSelect")
		if level_select and level_select.has_method("show_menu"):
			level_select.show_menu()
