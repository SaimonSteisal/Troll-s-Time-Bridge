extends Node

const EXPLOSION_SCENE: PackedScene = preload("res://Godot/Scenes/Effects/Explosion.tscn")
const BLOOD_SCENE: PackedScene = preload("res://Godot/Scenes/Effects/Blood.tscn")

func spawn_explosion(pos: Vector2, color: Color = Color.WHITE, scale_factor: float = 1.0) -> void:
	var explosion := EXPLOSION_SCENE.instantiate() as GPUParticles2D
	if explosion == null:
		return

	explosion.global_position = pos
	explosion.modulate = color
	explosion.scale = Vector2.ONE * scale_factor
	add_child(explosion)

func spawn_blood(pos: Vector2, direction: Vector2) -> void:
	var blood := BLOOD_SCENE.instantiate() as GPUParticles2D
	if blood == null:
		return

	blood.global_position = pos
	blood.rotation = direction.angle()
	add_child(blood)
