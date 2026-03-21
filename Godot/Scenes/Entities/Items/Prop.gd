extends StaticBody2D

@export var emoji: String = "📦"
@export var is_solid: bool = true
@export var is_destructible: bool = true

@onready var sprite = $Sprite2D
@onready var collision = $CollisionShape2D

func _ready():
	add_to_group("props")
	if is_solid:
		add_to_group("walls")
	else:
		collision.set_deferred("disabled", true)
		
	# Create a label for the emoji
	var label = Label.new()
	label.text = emoji
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.position = Vector2(-16, -16)
	label.size = Vector2(32, 32)
	add_child(label)
	
	if not is_destructible and is_in_group("walls"):
		remove_from_group("walls")
