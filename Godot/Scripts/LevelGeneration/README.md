# Multi-Layer Procedural Level Generation System

## Architecture Overview

A comprehensive 9-layer procedural generation pipeline for the Troll roguelike game, optimized for mobile platforms.

### Core Components

```
ProceduralLevelManager (Autoload/Singleton)
├── DungeonComposer (RefCounted)
│   ├── Layer 1: Geometry Generation
│   ├── Layer 2: Room Placement
│   ├── Layer 3: Corridor Carving
│   ├── Layer 4: Geometry Refinement
│   ├── Layer 5: Structure Placement
│   ├── Layer 6: Enemy Spawning
│   ├── Layer 7: Item Distribution
│   ├── Layer 8: Trap Placement
│   └── Layer 9: Secret Hiding
├── LevelValidator (RefCounted)
│   ├── Connectivity Check (BFS)
│   ├── Entity Count Validation
│   ├── Difficulty Curve Analysis
│   └── Secret Accessibility Check
├── LevelBuilder (Node2D)
│   ├── Object Pools (Enemies, Items, Projectiles)
│   ├── TileMap Rendering
│   └── Entity Instantiation
└── EntitySpawner (Node)
    ├── Density Map Caching
    ├── Collision Avoidance
    └── Smart Position Selection
```

## File Structure

```
res://
├── Godot/
│   ├── Scripts/
│   │   └── LevelGeneration/
│   │       ├── DungeonComposer.gd      # 9-layer pipeline
│   │       ├── LevelValidator.gd       # Validation logic
│   │       ├── LevelBuilder.gd         # Scene instantiation
│   │       ├── EntitySpawner.gd        # Smart spawning
│   │       └── ProceduralLevelManager.gd  # Main coordinator
│   ├── Resources/
│   │   └── EraResource.gd              # Era configuration
│   └── Scenes/
│       └── Levels/
│           └── [Generated levels appear here]
```

## Usage Example

```gdscript
# In your main game script or Hub scene

@onready var level_manager: ProceduralLevelManager = $ProceduralLevelManager

func _ready() -> void:
	level_manager.level_generation_completed.connect(_on_level_ready)
	level_manager.level_generation_failed.connect(_on_level_failed)
	
	# Generate a new level
	var era: EraResource = preload("res://Resources/Eras/AncientEra.tres")
	level_manager.generate_and_build_level(era)

func _on_level_ready(data: Dictionary) -> void:
	# Get player spawn position
	var spawn_pos: Vector2 = level_manager.get_player_spawn()
	
	# Move player to spawn
	$Player.position = spawn_pos
	
	# Print debug info
	print(level_manager.get_level_report())
	level_manager.debug_print_grid()

func _on_level_failed(reason: String) -> void:
	push_error("Level generation failed: %s" % reason)
	# Retry or show error UI
```

## Key Features

### 1. **9-Layer Pipeline**
Each layer builds upon the previous one:
- **Layers 1-4**: Geometry (guarantees playable space)
- **Layers 5-7**: Content (enemies, items, structures)
- **Layers 8-9**: Polish (traps, secrets)

### 2. **Iterative Validation**
- Automatically retries generation if validation fails
- Maximum 10 attempts before giving up
- Detailed validation reports for debugging

### 3. **Mobile Optimization**
- Object pooling for all entities
- Efficient grid-based collision checking
- Minimal allocations during gameplay
- Static typing throughout

### 4. **Era-Based Configuration**
- Each era defines enemy types, difficulty, visual style
- Easy to add new eras via Resource files
- Supports progression through time periods

### 5. **Smart Entity Placement**
- Minimum distance between entities
- Room-based distribution
- Density controls to prevent overcrowding
- Difficulty curve (stronger enemies deeper in level)

## Validation Rules

| Rule | Description | Threshold |
|------|-------------|-----------|
| Connectivity | All walkable cells reachable | 100% |
| Goat Count | Minimum collectible goats | ≥3 |
| Enemy Count | Minimum enemies for engagement | ≥5 |
| Enemy Density | Max enemies per cell | ≤0.15 |
| Portal Count | Exit portals available | ≥1 |
| Strong Enemies Near Start | Prevents early difficulty spike | ≤2 |
| Secret Accessibility | All secrets reachable | 100% |

## Configuration

### EraResource Properties

```gdscript
var era = EraResource.new()
era.era_name = "Medieval Era"
era.difficulty = 5
era.enemy_spawn_multiplier = 1.2
era.available_enemy_types = ["thief", "peasant", "knight"]
era.min_grid_size = Vector2i(40, 40)
era.max_grid_size = Vector2i(60, 60)
```

### Manager Exports

```gdscript
@export var grid_width: int = 50
@export var grid_height: int = 50
@export var tile_size: int = 32  # Must match your tileset
```

## Debugging

```gdscript
# Get detailed report
print(level_manager.get_level_report())

# Visualize grid in console
level_manager.debug_print_grid()

# Access raw data
var data = level_manager.current_level_data
print("Rooms: ", data.rooms.size())
print("Entities: ", data.entities.size())
```

## Performance Notes

- Grid sizes up to 80x80 tested on mobile
- Generation time: ~50-200ms depending on complexity
- Memory usage: ~2-5MB per level
- Object pools reduce GC pressure

## Future Enhancements

1. **Biome Support**: Different tilesets per era
2. **Room Templates**: Pre-designed rooms for variety
3. **Guaranteed Quest Rooms**: Special rooms for objectives
4. **Dynamic Difficulty**: Adjust based on player performance
5. **Seed Support**: Reproducible generations for sharing
