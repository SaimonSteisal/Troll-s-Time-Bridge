extends CanvasLayer

@export var available_items: Array[ItemData] = []
@export var allow_empty_loadout: bool = true

@onready var item_grid: GridContainer = %ItemGrid
@onready var info_icon: TextureRect = %InfoIcon
@onready var info_name: Label = %InfoName
@onready var info_description: Label = %InfoDescription
@onready var start_button: Button = %StartButton
@onready var back_button: Button = %BackButton

var _selected_item_ids: Array[String] = []
var _cards_by_id: Dictionary[String, PanelContainer] = {}
var _placeholder_icon: PlaceholderTexture2D = PlaceholderTexture2D.new()

func _ready() -> void:
	_placeholder_icon.size = Vector2i(96, 96)
	start_button.pressed.connect(_on_start_pressed)
	back_button.pressed.connect(_on_back_pressed)
	_build_item_grid()
	_refresh_start_button_state()
	grab_focus.call_deferred()

func grab_focus() -> void:
	back_button.grab_focus()

func _build_item_grid() -> void:
	for child: Node in item_grid.get_children():
		child.queue_free()
	_cards_by_id.clear()
	for item: ItemData in available_items:
		var unlocked: bool = SaveManager.is_item_unlocked(item.item_id)
		var card: PanelContainer = _create_item_card(item, unlocked)
		item_grid.add_child(card)
		_cards_by_id[item.item_id] = card

func _create_item_card(item: ItemData, unlocked: bool) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(120, 140)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	var category_color: Color = Color(0.25, 0.45, 0.9, 1.0) if item.category == "Buff" else Color(0.52, 0.3, 0.8, 1.0)
	style.bg_color = category_color if unlocked else Color(0.12, 0.12, 0.12, 0.85)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.shadow_size = 4
	card.add_theme_stylebox_override("panel", style)
	var button: Button = Button.new()
	button.text = item.display_name
	button.disabled = not unlocked
	button.focus_mode = Control.FOCUS_ALL
	button.icon = item.icon if item.icon != null else _placeholder_icon
	button.pressed.connect(_on_item_pressed.bind(item))
	card.add_child(button)
	return card

func _on_item_pressed(item: ItemData) -> void:
	if not SaveManager.is_item_unlocked(item.item_id):
		return
	if _selected_item_ids.has(item.item_id):
		_selected_item_ids.erase(item.item_id)
	else:
		_selected_item_ids.append(item.item_id)
	_update_info_panel(item)
	_refresh_card_selection_state()
	_refresh_start_button_state()

func _update_info_panel(item: ItemData) -> void:
	info_icon.texture = item.icon if item.icon != null else _placeholder_icon
	info_name.text = item.display_name
	info_description.text = item.description

func _refresh_card_selection_state() -> void:
	for item_id: String in _cards_by_id.keys():
		var card: PanelContainer = _cards_by_id[item_id]
		var selected: bool = _selected_item_ids.has(item_id)
		var tween: Tween = create_tween()
		tween.tween_property(card, "scale", Vector2(1.04, 1.04) if selected else Vector2.ONE, 0.12)

func _refresh_start_button_state() -> void:
	start_button.disabled = (not allow_empty_loadout and _selected_item_ids.is_empty())

func _on_start_pressed() -> void:
	if start_button.disabled:
		return
	GameManager.confirm_loadout_and_start(_selected_item_ids)

func _on_back_pressed() -> void:
	GameManager.cancel_loadout_and_return_hub()
