extends Node

# Сигналы для обновления UI
signal goats_changed(new_amount: int)
signal cheese_changed(new_amount: int)
signal health_changed(new_hp: int, max_hp: int)
signal player_died
signal level_completed

# Константы сохранений
const SAVE_PATH = "user://save_game.dat"

# Глобальное состояние (Persistent)
var goats: int = 0:
	set(value):
		goats = value
		goats_changed.emit(goats)

var current_bridge: int = 1 # Chapter
var current_stage: int = 1  # Level inside chapter
var current_era_index: int = 0

# Характеристики игрока (прокачка в хабе)
var player_stats = {
	"max_hp": 20,
	"strength": 1.0,
	"max_size": 3.0,
	"min_size": 0.5
}

# Текущая сессия (сбрасывается при смерти)
var current_hp: int = 20
var current_cheese: int = 0:
	set(value):
		current_cheese = value
		cheese_changed.emit(current_cheese)

# Ресурсы Эпох (Task 5: Подготовка)
var eras: Array[Resource] = [] 

func _ready():
	load_game()

# --- Логика Прогрессии ---

func next_level():
	current_stage += 1
	if current_stage > 10:
		current_stage = 1
		current_bridge += 1
		_advance_era()
	
	save_game()
	level_completed.emit()

func _advance_era():
	current_era_index += 1
	if current_era_index >= eras.size():
		current_era_index = 0 # Loop back or specific logic for Time Loop
	print("Time Travel! Welcome to Era: ", current_era_index)

# --- Система Сохранений ---

func save_game():
	var data = {
		"goats": goats,
		"current_bridge": current_bridge,
		"current_era_index": current_era_index,
		"player_stats": player_stats
	}
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_var(data)

func load_game():
	if not FileAccess.file_exists(SAVE_PATH):
		return # Нет сохранений
	
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = file.get_var()
	
	goats = data.get("goats", 0)
	current_bridge = data.get("current_bridge", 1)
	current_era_index = data.get("current_era_index", 0)
	player_stats = data.get("player_stats", player_stats)

func reset_run():
	current_hp = player_stats.max_hp
	current_cheese = 0
	# Козы сохраняются (Roguelite механика)
