extends Node
class_name EntityMarker

const EMOJI_MARKER_SCRIPT: GDScript = preload("res://Godot/Scripts/EmojiMarker.gd")

static func attach(host: Node, emoji: String, marker_offset: Vector2 = Vector2(0.0, -36.0), font_size: int = 24) -> void:
	if emoji.is_empty() or host.has_node("EmojiMarker"):
		return

	var marker := EMOJI_MARKER_SCRIPT.new() as EmojiMarker
	if marker == null:
		return

	marker.name = "EmojiMarker"
	host.add_child(marker)
	marker.setup(emoji, marker_offset, font_size)
