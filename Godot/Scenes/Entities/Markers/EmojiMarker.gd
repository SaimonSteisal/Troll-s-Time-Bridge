extends Node2D
class_name EmojiMarker

@export var emoji: String = "❓"
@export var marker_type: String = "generic"

func get_emoji() -> String:
	return emoji

func get_marker_type() -> String:
	return marker_type
