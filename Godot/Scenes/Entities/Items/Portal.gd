extends Area2D
class_name Portal

signal entered

func _ready():
	connect("body_entered", _on_body_entered)

func _on_body_entered(body: Node2D):
	if body.is_in_group("player"):
		GameManager.next_level()
		entered.emit()
		# Transition effect
