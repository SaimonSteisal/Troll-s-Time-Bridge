extends Label
class_name EmojiMarker

const DEFAULT_FONT_SIZE: int = 24
const DEFAULT_OFFSET_Y: float = -36.0

func setup(emoji: String, marker_offset: Vector2 = Vector2(0.0, DEFAULT_OFFSET_Y), font_size: int = DEFAULT_FONT_SIZE) -> void:
	text = emoji
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100
	position = marker_offset
	size = Vector2(48.0, 32.0)
	add_theme_font_size_override("font_size", font_size)
