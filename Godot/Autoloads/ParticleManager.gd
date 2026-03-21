extends Node

const EXPLOSION_SCENE = preload("res://Godot/Scenes/Effects/Explosion.tscn")
const BLOOD_SCENE = preload("res://Godot/Scenes/Effects/Blood.tscn")

func spawn_explosion(pos: Vector2, color: Color = Color.WHITE, scale: float = 1.0):
	var explosion = EXPLOSION_SCENE.instantiate()
	explosion.global_position = pos
	explosion.modulate = color
	explosion.scale = Vector2.ONE * scale
	add_child(explosion)

func spawn_blood(pos: Vector2, direction: Vector2):
	var blood = BLOOD_SCENE.instantiate()
	blood.global_position = pos
	blood.rotation = direction.angle()
	add_child(blood)
