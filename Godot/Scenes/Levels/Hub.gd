extends Node2D

@export var max_visible_goats: int = 12

@onready var goat_pen_visuals: Node2D = %GoatPenVisuals
@onready var portal_area: Area2D = %RunPortalArea
@onready var status_label: Label = %StatusLabel

func _ready() -> void:
	portal_area.body_entered.connect(_on_portal_body_entered)
	_draw_goat_pen()
	_play_status_message("Hub ready. Bring goats home.")

func _on_portal_body_entered(body: Node) -> void:
	if body is CharacterBody2D == false:
		return
	if body.name != "Player" and body.is_in_group("player") == false:
		return

	_play_status_message("Crossing time bridge...")
	await get_tree().create_timer(0.2).timeout
	GameManager.start_run()

func _draw_goat_pen() -> void:
	for child: Node in goat_pen_visuals.get_children():
		child.queue_free()

	var goats_to_show: int = mini(SaveManager.goats_collected, max_visible_goats)
	for goat_index: int in goats_to_show:
		var goat_visual: Polygon2D = _create_goat_visual()
		var col: int = goat_index % 4
		var row: int = goat_index / 4
		goat_visual.position = Vector2(24.0 + float(col) * 36.0, 24.0 + float(row) * 30.0)
		goat_pen_visuals.add_child(goat_visual)

func _create_goat_visual() -> Polygon2D:
	var goat_visual: Polygon2D = Polygon2D.new()
	goat_visual.color = Color(0.95, 0.95, 0.95, 1.0)
	goat_visual.polygon = PackedVector2Array([
		Vector2(-10.0, -10.0),
		Vector2(10.0, -10.0),
		Vector2(10.0, 10.0),
		Vector2(-10.0, 10.0)
	])
	return goat_visual

func _play_status_message(text: String) -> void:
	status_label.text = text
	status_label.modulate.a = 0.0
	var status_tween: Tween = create_tween()
	status_tween.tween_property(status_label, "modulate:a", 1.0, 0.18)
	status_tween.tween_interval(0.9)
	status_tween.tween_property(status_label, "modulate:a", 0.0, 0.25)
