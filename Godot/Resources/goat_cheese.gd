# Resources/goat_cheese.gd
@resource_class GoatCheeseResource

# Buff types enum
enum BuffType { SPEED, TIME_SLOW, STRENGTH }

@export var buff_type: BuffType = BuffType.SPEED
@export var duration: float = 10.0  # seconds
@export var potency: float = 1.5    # multiplier value

# Buff values based on type
func get_buff_value() -> float:
    match buff_type:
        BuffType.SPEED:
            return potency
        BuffType.TIME_SLOW:
            return 1.0 - (potency - 1.0) * 0.5  # Slows time by reducing potency effect
        BuffType.STRENGTH:
            return potency
        _:
            return 1.0

func get_buff_description() -> String:
    match buff_type:
        BuffType.SPEED:
            return "Movement Speed Increased by %d%%" % int((potency - 1.0) * 100)
        BuffType.TIME_SLOW:
            return "Time Slowed by %d%%" % int((potency - 1.0) * 50)
        BuffType.STRENGTH:
            return "Attack Strength Increased by %d%%" % int((potency - 1.0) * 100)
        _:
            return "Unknown Buff"