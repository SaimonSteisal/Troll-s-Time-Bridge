extends Node2D
class_name GameRoot

@export var world_root: Node2D
@export var pause_menu: Control
@export var hud: HUD
@export var player: TrollPlayer
@export var portal: TimePortal
@export var joystick: VirtualJoystick
@export var attack_button: TouchAttackButton
@export var default_era: EraConfig
@export var eras: Array[EraConfig] = []

var _era_map: Dictionary[StringName, EraConfig] = {}

func _ready() -> void:
	_build_era_map()
	GameManager.game_paused_changed.connect(_on_game_paused_changed)

	if player:
		player.goat_stolen.connect(on_goat_stolen)
		player.cheese_eaten.connect(_on_cheese_eaten)
	if portal:
		portal.portal_entered.connect(on_portal_entered)
	if joystick and player:
		joystick.move_vector_changed.connect(player.set_virtual_move)
	if attack_button and player:
		attack_button.attack_changed.connect(player.set_virtual_attack)

	if default_era:
		apply_era(default_era.era_id)
	else:
		GameManager.set_era(&"medieval")

	if hud != null:
		hud.sync_from_manager()

func _build_era_map() -> void:
	_era_map.clear()
	for era: EraConfig in eras:
		if era != null:
			_era_map[era.era_id] = era
	if default_era:
		_era_map[default_era.era_id] = default_era

func apply_era(era_id: StringName) -> void:
	var era: EraConfig = _era_map.get(era_id)
	if era == null:
		push_warning("EraConfig is missing for era_id='%s'" % era_id)
		return

	GameManager.set_era(era.era_id)
	if world_root != null:
		world_root.modulate = era.background_color

func on_goat_stolen(amount: int) -> void:
	GameManager.add_goats(amount)

func on_bridge_cleared() -> void:
	GameManager.advance_bridge()

func _on_cheese_eaten(_heal_amount: float, _size_gain: float) -> void:
	on_bridge_cleared()

func on_portal_entered(next_era_id: StringName) -> void:
	GameManager.current_bridge = GameManager.MIN_BRIDGE
	apply_era(next_era_id)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		GameManager.toggle_pause()

func _on_game_paused_changed(value: bool) -> void:
	if pause_menu != null:
		pause_menu.visible = value
