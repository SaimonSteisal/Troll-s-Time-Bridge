extends CanvasLayer

@onready var health_bar: ProgressBar = $HealthBar
@onready var score_label: Label = $Score

func _ready() -> void:
	if not EventBus.player_health_changed.is_connected(_on_player_health_changed):
		EventBus.player_health_changed.connect(_on_player_health_changed)
	if not EventBus.goat_collected.is_connected(_on_goat_collected):
		EventBus.goat_collected.connect(_on_goat_collected)

func _exit_tree() -> void:
	if EventBus.player_health_changed.is_connected(_on_player_health_changed):
		EventBus.player_health_changed.disconnect(_on_player_health_changed)
	if EventBus.goat_collected.is_connected(_on_goat_collected):
		EventBus.goat_collected.disconnect(_on_goat_collected)

func _on_player_health_changed(current: int, max_health: int) -> void:
	health_bar.max_value = max_health
	health_bar.value = current

func _on_goat_collected(total_goats: int) -> void:
	score_label.text = "Goats: %d" % total_goats
