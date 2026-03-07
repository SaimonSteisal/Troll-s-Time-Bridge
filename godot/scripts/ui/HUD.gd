extends Control
class_name HUD

@onready var goats_value_label: Label = %GoatsValue
@onready var bridge_value_label: Label = %BridgeValue
@onready var era_value_label: Label = %EraValue
@onready var hp_bar: ProgressBar = %HPBar
@onready var hp_value_label: Label = %HPValue

func _ready() -> void:
	GameManager.goats_changed.connect(_on_goats_changed)
	GameManager.bridge_changed.connect(_on_bridge_changed)
	GameManager.era_changed.connect(_on_era_changed)
	GameManager.player_hp_changed.connect(_on_player_hp_changed)
	sync_from_manager()

func sync_from_manager() -> void:
	_on_goats_changed(GameManager.goats)
	_on_bridge_changed(GameManager.current_bridge)
	_on_era_changed(GameManager.current_era)
	_on_player_hp_changed(GameManager.player_hp, GameManager.player_max_hp)

func _on_goats_changed(value: int) -> void:
	goats_value_label.text = str(value)

func _on_bridge_changed(value: int) -> void:
	bridge_value_label.text = "%d / %d" % [value, GameManager.MAX_BRIDGE]

func _on_era_changed(value: StringName) -> void:
	era_value_label.text = String(value).capitalize()

func _on_player_hp_changed(current_hp: float, max_hp: float) -> void:
	hp_bar.max_value = maxf(1.0, max_hp)
	hp_bar.value = clampf(current_hp, 0.0, hp_bar.max_value)
	hp_value_label.text = "%d / %d" % [int(round(current_hp)), int(round(hp_bar.max_value))]
