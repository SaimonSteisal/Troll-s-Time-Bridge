# Project Structure - Side-Scrolling 2D Platformer (Godot 4.6)

## Overview
This project has been migrated from a Top-Down/Web-based game to a strict 2D Side-Scrolling Platformer architecture. All physics, movement, and AI systems now operate primarily on the X-axis with gravity applied to the Y-axis.

---

## Directory Structure

```
/workspace/
├── Godot/
│   ├── Autoloads/           # Global singleton scripts
│   │   ├── GameManager.gd   # Core game state, player stats, global signals
│   │   ├── BuffManager.gd   # Buff/debuff system management
│   │   └── ParticleManager.gd # VFX particle system controller
│   │
│   ├── Scenes/              # Scene files (.tscn) and entity scripts
│   │   ├── Entities/
│   │   │   ├── Player.tscn/gd      # Main player character scene
│   │   │   ├── Enemies/            # Enemy types
│   │   │   │   ├── Enemy.gd        # Base enemy class (CharacterBody2D)
│   │   │   │   ├── Peasant.gd      # Basic melee enemy
│   │   │   │   ├── Knight.gd       # Tanky melee enemy
│   │   │   │   ├── Archer.gd       # Ranged enemy (projectiles)
│   │   │   │   ├── Mage.gd         # Ranged enemy (spread projectiles)
│   │   │   │   └── BossHead.tscn/gd # Boss enemy
│   │   │   ├── Items/              # Collectibles and interactables
│   │   │   │   ├── Goat.tscn/gd    # Collectible goat
│   │   │   │   ├── Cheese.tscn/gd  # Consumable cheese (applies buffs)
│   │   │   │   ├── Portal.tscn/gd  # Level-end transition portal
│   │   │   │   └── Prop.tscn/gd    # Decorative/destructible props
│   │   │   └── Projectiles/
│   │   │       └── Projectile.gd   # Base projectile with gravity arc
│   │   │
│   │   ├── Levels/          # Level scenes
│   │   │   └── Hub.tscn/gd  # Starting hub area
│   │   │
│   │   └── UI/              # User interface scenes
│   │       ├── HUD.tscn/gd       # Heads-up display
│   │       ├── MainMenu.tscn/gd  # Main menu
│   │       └── VirtualJoystick.tscn/gd # Mobile controls
│   │
│   └── Scripts/             # Core game logic scripts
│       ├── TrollPlayer.gd        # NEW: Primary player controller (CharacterBody2D)
│       ├── LevelGenerator.gd     # REWRITTEN: Procedural platform generation (X-axis)
│       ├── Enemy/
│       │   └── BaseEnemy.gd      # Legacy base enemy (superseded by Enemy.gd)
│       ├── LevelGenerator/
│       │   ├── ChunkGenerator.gd # Chunk-based infinite generation
│       │   ├── BridgeSegment.gd  # Bridge connector between platforms
│       │   ├── LevelChunk.gd     # Individual level chunk data
│       │   └── GoatSpawner.gd    # Goat spawning utility
│       └── Systems/
│           ├── EntitySpawner.gd  # Generic entity spawner
│           └── TextureGenerator2D.gd # Texture generation utilities
│
├── STRUCTURE.md             # This file - Architecture documentation
├── TODO.md                  # Task checklist for migration phases
├── project.godot            # Godot project configuration
└── README.md                # Project overview
```

---

## Script Documentation

### Core Player Controller

| Script | Purpose | Key Features |
|--------|---------|--------------|
| `TrollPlayer.gd` | Main player controller | CharacterBody2D, X-axis movement, variable jump height, crouch, combo attack system, hunger mechanics, buff integration |

### Level Generation

| Script | Purpose | Key Features |
|--------|---------|--------------|
| `LevelGenerator.gd` | Procedural platform generation | Spawns platforms along X-axis at varying heights, bridge connections, enemy/collectible spawning, portal placement |
| `ChunkGenerator.gd` | Infinite chunk-based generation | Dynamic chunk loading/unloading, era-based theming, difficulty progression |
| `BridgeSegment.gd` | Bridge connector | Visual/functional bridges over gaps, time dilation effects |

### Enemy AI

| Script | Purpose | Behavior Type |
|--------|---------|---------------|
| `Enemy.gd` | Base enemy class | Gravity, floor detection, horizontal chase |
| `Peasant.gd` | Basic melee | Direct horizontal chase |
| `Knight.gd` | Tank melee | Slow, high HP, horizontal pursuit |
| `Archer.gd` | Ranged | Kiting behavior, projectile attacks with arc |
| `Mage.gd` | Ranged AoE | Spread projectiles, kiting |
| `BaseEnemy.gd` | Legacy AI | State machine (IDLE/PATROL/CHASE/ATTACK) |

### Projectiles

| Script | Purpose | Physics |
|--------|---------|---------|
| `Projectile.gd` | Base projectile | Gravity arc trajectory, horizontal motion |

### Game Systems

| Script | Purpose |
|--------|---------|
| `GameManager.gd` | Global state, player stats, signal hub |
| `BuffManager.gd` | Temporary stat modifiers (speed, strength, time dilation) |
| `HUDController.gd` | UI updates for health, cheese, hunger |

---

## Side-Scrolling Architecture Principles

1. **Movement Constraint**: All character/enemy movement is constrained to X-axis (`velocity.x`). Y-axis is controlled by gravity only.

2. **Physics Standard**: 
   - Use `CharacterBody2D` for all movable entities
   - Call `move_and_slide()` without arguments
   - Apply gravity: `velocity.y += gravity * delta` when not `is_on_floor()`
   - Always call `is_on_floor()` AFTER `move_and_slide()`

3. **Platform Generation**: Platforms spawn sequentially along positive X-axis with varying Y heights. Gaps are jumpable distances (100-250 pixels).

4. **Enemy AI Adaptation**:
   - Edge detection via RayCast2D or floor checks prevents walking off platforms
   - Melee enemies chase horizontally only
   - Ranged enemies maintain distance and shoot with arc trajectories

5. **Signal Syntax**: All signals use Godot 4 syntax: `signal_name.emit()`

6. **Strict Typing**: All variables use explicit GDScript typing (`var speed: float = 200.0`)

---

## Collision Layers

| Layer | Name | Purpose |
|-------|------|---------|
| 1 | Player | Player character |
| 2 | Platforms | Generated platforms, ground |
| 3 | Enemies | Enemy entities |
| 4 | Projectiles | Arrows, spells, etc. |
| 5 | Items | Collectibles (goats, cheese) |
| 6 | Walls | Static obstacles |

---

## Migration Status

All top-down logic has been removed:
- ❌ No Y-axis input for movement
- ❌ No TypeScript/React references
- ❌ No 2D plane spawning (now X-axis sequential)
- ✅ Gravity implemented on all entities
- ✅ Edge detection for enemies
- ✅ Projectile arc trajectories
