extends Node
## EventBus (Шина событий)
## Центральная система коммуникации между узлами игры.
## Позволяет объектам общаться без прямых ссылок друг на друга.

# --- Сигналы Игрока ---
signal player_health_changed(new_health: int, max_health: int)
signal player_died
signal player_score_changed(new_score: int)

# --- Сигналы Коз и Предметов ---
signal goat_collected(amount: int)
signal item_collected(item_name: String, amount: int)

# --- Сигналы Окружения и Уровня ---
signal bridge_reached(index: int)
signal era_changed(new_era_name: String)
signal level_generated(seed: int)

# --- Сигналы Баффов и Статусов ---
signal buff_added(buff_instance: BuffInstance)
signal buff_expired(buff_name: String)
signal status_effect_applied(effect_name: String)

# --- Сигналы Врагов ---
signal enemy_defeated(enemy_type: String, score_value: int)
