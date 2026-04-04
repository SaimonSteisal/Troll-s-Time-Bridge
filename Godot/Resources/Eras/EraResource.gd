@tool
extends Resource

class_name EraResource

## EraResource.gd
## Data resource for era/time period configuration in the roguelike
## Used by DungeonComposer to theme levels based on current era

@export var era_name: String = "Ancient Pasture"
@export var era_description: String = "The Troll's first hunting grounds"
@export_multiline var lore_text: String = "In the beginning, there were only goats and cheese..."

@export var base_difficulty: int = 1
@export var enemy_types: Array[String] = ["Peasant", "Thief"]
@export var item_weights: Dictionary = {"Goat": 0.6, "Cheese": 0.3, "UpgradeShrine": 0.1}

@export var ground_texture_color: Color = Color(0.3, 0.5, 0.2)
@export var wall_texture_color: Color = Color(0.4, 0.3, 0.2)

@export var goat_spawn_multiplier: float = 1.2
@export var cheese_stain_density: float = 0.5

func _to_string() -> String:
	return "[EraResource: %s (Difficulty: %d)]" % [era_name, base_difficulty]

func get_enemy_pool() -> Array[String]:
	return enemy_types.duplicate()

func get_item_weight(item_type: String) -> float:
	return item_weights.get(item_type, 0.0)
