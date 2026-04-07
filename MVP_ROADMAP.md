# MVP Roadmap: Steal-Eat-Cross Loop

To achieve a playable "steal-eat-cross" loop, implement these 5 scripts in order:

## 1. Buff Manager System
**File:** `Scripts/BuffManager.gd`
**Purpose:** Manage active buffs from goat cheese, including stacking, duration timers, and effect application.
**Key Features:**
- Track active buffs with timers
- Apply/remove buff effects to player stats
- Handle buff stacking rules (same type refreshes duration, different types stack)
- Interface with TrollPlayer for stat modifications

## 2. Game Manager (Core Systems)
**File:** `Scripts/GameManager.gd` (Autoload)
**Purpose:** Centralize game state, bridge progression, and win/lose conditions.
**Key Features:**
- Player stats (HP, hunger, strength, etc.)
- Bridge progression tracking
- Win condition (reach end of bridge)
- Lose conditions (starvation, health depletion)
- Global references to player, bridge, UI

## 3. Bridge Segment Script
**File:** `Scripts/BridgeSegment.gd`
**Purpose:** Individual bridge segment behavior, time dilation effects, and visual feedback.
**Key Features:**
- Time dilation effect application
- Visual representation of time effects (shaders, animations)
- Collision detection for player entry/exit
- Procedural variation in appearance

## 4. UI/HUD Controller
**File:** `Scripts/UI/HUDController.gd`
**Purpose:** Display player status, buff timers, bridge progress, and goat/cheese counts.
**Key Features:**
- Hunger bar visualization
- Buff duration timers with icons
- Bridge progress indicator
- Goat and cheese counters
- Mobile-friendly touch controls overlay

## 5. Goat Spawner
**File:** `Scripts/GoatSpawner.gd`
**Purpose:** Procedurally spawn goats along the bridge with intelligent placement.
**Key Features:**
- Spawn goats at strategic locations
- Adjust spawn rate based on player progress
- Ensure goats are reachable but challenging
- Clean up off-screen goats for performance
- Spawn different goat variants (if implemented)

## Implementation Order & Dependencies:
1. GameManager (foundation for all other systems)
2. BuffManager (needed for cheese mechanics)
3. TrollPlayer (modify to use BuffManager)
4. BridgeGenerator/BridgeSegment (bridge mechanics)
5. GoatSpawner & GoatAI (collectibles)
6. UI/HUDController (feedback)
7. Integration testing of full loop

## MVP Success Criteria:
- Player can move Troll character
- Player can collect goats from bridge
- Collected goats drop cheese items
- Player can consume cheese to gain temporary buffs
- Buffs affect player movement or abilities
- Bridge progresses as player moves forward
- Player reaches end of bridge to "win"
- Hunger increases over time, creating pressure
- Visual feedback for all systems (UI, effects)

Each script should be tested individually before integration to ensure stability.