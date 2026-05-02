extends Resource
class_name ItemData

@export var item_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var cost: int = 0
@export var initial_stat_modifiers: Dictionary[String, float] = {}
@export var category: String = "Buff"
