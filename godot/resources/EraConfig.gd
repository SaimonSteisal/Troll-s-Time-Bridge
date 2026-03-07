extends Resource
class_name EraConfig

@export var era_id: StringName = &"medieval"
@export var display_name: String = "Medieval Era"
@export var chapter: int = 1
@export var stage: int = 1
@export var background_color: Color = Color(0.08, 0.08, 0.09)
@export var enemy_scenes: Array[PackedScene] = []
@export var bridge_scene: PackedScene
@export var ambient_music: AudioStream
