# Godot/Scripts/GameSystems/SystemValidator.gd
extends Node
class_name SystemValidator

## System Validator for Godot 4.6
## Checks for critical errors and missing dependencies

var validation_results: Dictionary = {}

func _ready() -> void:
	perform_validation()

func perform_validation() -> void:
	print("[SystemValidator] Starting validation...")
	validation_results.clear()
	
	# Check 1: Projectile class registration
	_check_projectile_class()
	
	# Check 2: DronePlasma.tscn existence
	_check_drone_plasma_scene()
	
	# Check 3: BuffManager autoload status
	_check_buff_manager()
	
	# Check 4: Resource class validity
	_check_resource_classes()
	
	# Print summary
	_print_validation_summary()

func _check_projectile_class() -> void:
	var is_valid: bool = _is_script_class_registered("Projectile")
	validation_results["projectile_class"] = {
		"valid": is_valid,
		"message": "Projectile class %s" % ("registered" if is_valid else "NOT registered")
	}
	if not is_valid:
		push_error("[SystemValidator] Projectile class is NOT registered!")

func _check_drone_plasma_scene() -> void:
	var scene_path: String = "res://Godot/Scenes/Entities/Projectiles/DronePlasma.tscn"
	var exists: bool = FileAccess.file_exists(scene_path)
	validation_results["drone_plasma_scene"] = {
		"valid": exists,
		"message": "DronePlasma.tscn %s" % ("exists" if exists else "MISSING")
	}
	if not exists:
		push_warning("[SystemValidator] %s does not exist!" % scene_path)

func _check_buff_manager() -> void:
	var is_valid: bool = false
	
	# Check if BuffManager is in autoload
	if Engine.has_singleton("BuffManager"):
		is_valid = true
	elif has_node("/root/BuffManager"):
		is_valid = true
	else:
		# Try to get via get_tree
		var tree = get_tree()
		if tree and tree.root:
			var buff_manager = tree.root.get_node_or_null("BuffManager")
			if buff_manager != null:
				is_valid = true
	
	validation_results["buff_manager"] = {
		"valid": is_valid,
		"message": "BuffManager %s" % ("active" if is_valid else "NOT active")
	}
	if not is_valid:
		push_error("[SystemValidator] BuffManager is NOT active!")

func _check_resource_classes() -> void:
	var goat_cheese_valid: bool = false
	var resource_path: String = "res://Godot/Resources/goat_cheese.gd"
	
	if FileAccess.file_exists(resource_path):
		var script = load(resource_path)
		if script != null:
			# Check if it extends Resource and has class_name
			var instance = script.new()
			if instance != null and instance is Resource:
				goat_cheese_valid = true
				instance.free()
	
	validation_results["goat_cheese_resource"] = {
		"valid": goat_cheese_valid,
		"message": "GoatCheeseResource %s" % ("valid" if goat_cheese_valid else "INVALID")
	}
	if not goat_cheese_valid:
		push_error("[SystemValidator] GoatCheeseResource is invalid!")

func _is_script_class_registered(p_class_name: String) -> bool:
	# Check if a custom class_name is registered by scanning script files
	var script_paths = [
		"res://Godot/Scenes/Entities/Projectiles/Projectile.gd"
	]
	
	for path in script_paths:
		if FileAccess.file_exists(path):
			var file = FileAccess.open(path, FileAccess.READ)
			if file:
				var source_code = file.get_as_text()
				file.close()
				
				if source_code.contains("class_name " + p_class_name):
					return true
	
	return false

func _print_validation_summary() -> void:
	print("\n[SystemValidator] === VALIDATION SUMMARY ===")
	var all_valid: bool = true
	for key in validation_results:
		var result = validation_results[key]
		var status_icon = "✓" if result.valid else "✗"
		print("[%s] %s: %s" % [status_icon, key, result.message])
		if not result.valid:
			all_valid = false
	
	if all_valid:
		print("[SystemValidator] All checks passed!")
	else:
		push_error("[SystemValidator] Some checks FAILED! See above for details.")
	print("======================================\n")

func get_validation_result(check_name: String) -> Dictionary:
	return validation_results.get(check_name, {"valid": false, "message": "Check not found"})

func is_all_valid() -> bool:
	for key in validation_results:
		if not validation_results[key].valid:
			return false
	return true
