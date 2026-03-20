extends CanvasLayer

@export var tracked_player_path: NodePath
@export var max_visible_log_entries: int = 8

@onready var fps_label: Label = %FpsLabel
@onready var player_position_label: Label = %PlayerPositionLabel
@onready var game_state_label: Label = %GameStateLabel
@onready var total_goats_label: Label = %TotalGoatsLabel
@onready var event_log_label: RichTextLabel = %EventLogLabel

var tracked_player: Node2D = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = GameManager.debug_overlay_visible
	GameManager.debug_overlay_toggled.connect(_on_debug_overlay_toggled)
	GameManager.game_state_changed.connect(_on_game_state_changed)
	GameManager.event_logged.connect(_on_event_logged)
	GameManager.goats_changed.connect(_on_goats_changed)
	GameManager.player_registered.connect(_on_player_registered)
	GameManager.player_unregistered.connect(_on_player_unregistered)

	tracked_player = _resolve_tracked_player()
	_on_game_state_changed(GameManager.current_game_state)
	_on_goats_changed(GameManager.goats)
	_rebuild_event_log()


func _process(_delta: float) -> void:
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	if tracked_player == null or not is_instance_valid(tracked_player):
		tracked_player = _resolve_tracked_player()
	var player_position: Vector2 = tracked_player.global_position if tracked_player != null else Vector2.ZERO
	player_position_label.text = "Player Position: (%.2f, %.2f)" % [player_position.x, player_position.y]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		GameManager.toggle_debug_overlay()
		get_viewport().set_input_as_handled()


func _on_debug_overlay_toggled(is_visible: bool) -> void:
	visible = is_visible


func _on_game_state_changed(_new_state: int) -> void:
	game_state_label.text = "Game State: %s" % GameManager.get_game_state_name()


func _on_event_logged(_message: String) -> void:
	_rebuild_event_log()


func _on_goats_changed(_amount: int) -> void:
	total_goats_label.text = "Goats: %d | Total: %d" % [GameManager.goats, GameManager.total_goats_collected]


func _on_player_registered(player: Node2D) -> void:
	tracked_player = player


func _on_player_unregistered() -> void:
	tracked_player = null


func _rebuild_event_log() -> void:
	event_log_label.clear()
	var event_entries: PackedStringArray = GameManager.event_log
	var start_index: int = maxi(0, event_entries.size() - max_visible_log_entries)
	for index: int in range(start_index, event_entries.size()):
		event_log_label.append_text("%s\n" % event_entries[index])


func _resolve_tracked_player() -> Node2D:
	if tracked_player_path != NodePath():
		var node: Node = get_node_or_null(tracked_player_path)
		if node is Node2D:
			return node as Node2D
	return GameManager.tracked_player
