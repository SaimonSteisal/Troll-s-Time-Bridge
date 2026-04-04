# Multi-Layer Procedural Level Generation System

## Overview
A sophisticated, iterative level generation system for the Troll roguelike that layers multiple generation techniques to create deep, engaging levels with geometry, structures, enemies, items, traps, and secrets.

## Architecture

### Core Components

1. **GeometryBuilder** (`res://Godot/Scripts/Generation/GeometryBuilder.gd`)
   - Cellular automata-based cave generation
   - Creates organic, natural-looking floor/wall patterns
   - Ensures connectivity via flood-fill validation

2. **LevelGenerator** (`res://Godot/Scripts/Generation/LevelGenerator.gd`)
   - 9-layer sequential generation pipeline
   - BSP room overlay on cellular geometry
   - L-shaped corridor connections
   - Entity spawning with density controls
   - Secret wall creation

3. **DungeonComposer** (`res://Godot/Scripts/Generation/DungeonComposer.gd`)
   - **Iterative refinement**: Generates levels repeatedly until validation passes
   - Multi-technique composition (Cellular + BSP + Corridors)
   - Validation checks: connectivity, spawn positions, difficulty curve
   - Configurable iteration limits (min/max)

4. **EntitySpawner** (`res://Godot/Scripts/Generation/EntitySpawner.gd`)
   - Density map-based entity placement
   - Room-type-aware spawning (boss rooms, treasure rooms)
   - Difficulty-scaled enemy selection
   - Trap placement in corridors
   - Structure distribution

5. **LevelData** (`res://Godot/Scripts/Generation/LevelData.gd`)
   - Data container for generated levels
   - Stores grid, rooms, corridors, spawns, era info
   - Passed between generator and scene loader

## Generation Pipeline

```
┌─────────────────────────────────────────────────────────────┐
│                    DungeonComposer                          │
│  (Iterative Loop: 1-5 attempts until validation passes)     │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│  Layer 1: GeometryBuilder (Cellular Automata)               │
│  - Random noise initialization                              │
│  - 3-4 iterations of birth/death rules                      │
│  - Produces organic cave-like structures                    │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│  Layer 2: BSP Room Overlay                                  │
│  - Generate 8-15 rectangular rooms                          │
│  - Snap rooms to existing floor tiles (60% overlap rule)    │
│  - Designate special rooms (boss, treasure)                 │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│  Layer 3: Corridor Connection                               │
│  - L-shaped corridors between sequential rooms              │
│  - 2-tile wide passages                                     │
│  - Carved directly into grid                                │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│  Layer 4: Cellular Refinement                               │
│  - Apply cellular automata to non-room/corridor areas       │
│  - Smooths transitions, adds natural variation              │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│  Layer 5: EntitySpawner - Structures                        │
│  - Place shrines, merchants, quest boards                   │
│  - 30% chance per normal room                               │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│  Layer 6: EntitySpawner - Enemies                           │
│  - Density map influenced by room type                      │
│  - Difficulty-scaled enemy selection                        │
│  - Avoid player start area                                  │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┘
│  Layer 7: EntitySpawner - Items                             │
│  - Goats, cheese, upgrades                                  │
│  - Treasure rooms get 2x item weight                        │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│  Layer 8: EntitySpawner - Traps                             │
│  - Prefer corridor placement                                │
│  - Minimum spacing between traps                            │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│  Layer 9: Secrets                                           │
│  - 10% chance per room for secret wall                      │
│  - Hidden behind wall tiles with floor neighbors            │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│  Validation Phase                                           │
│  ✓ Connectivity: All rooms reachable?                       │
│  ✓ Spawn Positions: Enough floor tiles (>100)?              │
│  ✓ Difficulty Curve: Enemy density matches setting?         │
└─────────────────────────────────────────────────────────────┘
                            │
                    ┌───────┴───────┐
                    │               │
                  PASS            FAIL
                    │               │
                    │               └──► Retry (up to max_iterations)
                    ▼
            Return LevelData
```

## Usage Example

```gdscript
# In your level loading script
var composer: DungeonComposer = DungeonComposer.new(60, 40)
composer.composition_progress.connect(func(stage, pct): 
    print("Generation: ", stage, " (", pct * 100, "%)")
)

var level_data: LevelData = composer.compose_level(era_resource, 0.6)

# Apply to scene
var generator: LevelGenerator = $LevelGenerator
generator.apply_to_scene($LevelContainer, 16)

# Or use EntitySpawner directly
var spawner: EntitySpawner = EntitySpawner.new(0.6)
spawner.enemy_scenes = [preload("res://Godot/Scenes/Entities/Enemies/Thief.tscn")]
spawner.item_scenes = [preload("res://Godot/Scenes/Entities/Items/Goat.tscn")]
var spawns = spawner.spawn_all_entities(level_data.grid, level_data.rooms, level_data.corridors)
spawner.apply_spawns_to_scene(spawns, $LevelContainer, 16)
```

## Configuration

### Generation Parameters
```gdscript
# Map dimensions
map_width: int = 60          # Tiles wide
map_height: int = 40         # Tiles tall

# Room settings
min_room_size: int = 5
max_room_size: int = 15
room_count_min: int = 8
room_count_max: int = 15

# Cellular automata
cellular_iterations: int = 3
wall_probability: float = 0.4

# Entity densities (per floor tile)
enemy_density: float = 0.12
item_density: float = 0.08
trap_density: float = 0.05
secret_chance: float = 0.1

# Iteration limits
min_iterations: int = 1
max_iterations: int = 5
```

## Performance Optimizations

1. **RefCounted Base Classes**: All generators extend `RefCounted` for automatic memory management
2. **Static Typing**: Full type annotations for GDScript compiler optimizations
3. **Early Exit Validation**: Fails fast on invalid levels before expensive entity spawning
4. **Density Maps**: Pre-computed influence maps avoid repeated distance calculations
5. **Object Pooling Ready**: Entity instantiation separated from logic for future pooling

## Mobile Considerations

- Generation runs off main thread (can be moved to worker thread)
- Progress signals allow loading screen updates
- Configurable iteration limits balance quality vs. load time
- Tile-based approach minimizes draw calls with TileMapLayer

## Future Enhancements

1. **Biome Support**: Different tilesets per era/region
2. **Verticality**: Multi-floor dungeons with stairs
3. **Dynamic Difficulty**: Adjust based on player performance
4. **Seed Support**: Reproducible generations for daily challenges
5. **Room Templates**: Pre-designed rooms for key story moments
