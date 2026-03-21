extends Node
class_name EntityMarker

static func attach(host: Node, emoji: String, marker_offset: Vector2 = Vector2(0.0, -36.0), font_size: int = 24) -> void:
	var existing_marker: Node = host.get_node_or_null("EmojiMarker")
	if emoji.is_empty() or existing_marker != null:
		return

	var marker: EmojiMarker = EmojiMarker.new()
	marker.name = "EmojiMarker"
	host.add_child(marker)
	marker.setup(emoji, marker_offset, font_size)
