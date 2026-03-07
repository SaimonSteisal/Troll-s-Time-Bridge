# Troll's Time Bridge — Stage 0 Structure Analysis (React/Vite/TS → Godot 4.x)

## [SYSTEM_DESIGN]

### Core Architecture
- **Current (Web):** Monolithic in-memory `GameEngine` orchestrating input, simulation, rendering, level generation, and persistence; React is used as shell/UI and state mirror.
- **Target (Godot 4.x):** **Signal-driven scene architecture** with composition-first nodes:
  - `GameRoot.tscn` as orchestration layer.
  - `World.tscn` for runtime simulation (player, bridges, goats, cheese, enemies, portal).
  - `UI/HUD.tscn`, `UI/MainMenu.tscn`, `UI/PauseMenu.tscn` for interface.
  - `Autoload/GameManager.gd` as cross-scene runtime state singleton.
  - Resource-driven era config (`EraConfig.gd` as `Resource`) for theme/enemy swaps.

### Resource Pipeline
- **Textures/Sprites:** `res://assets/textures/...` loaded via `preload()` for critical HUD/player and `ResourceLoader.load_threaded_request()` for era bundles.
- **Audio (.wav/.ogg):** `res://assets/audio/sfx/` and `res://assets/audio/music/` via `AudioStreamPlayer` / `AudioStreamPlayer2D`.
- **Scene Prefabs:** `res://scenes/entities/*.tscn` and `res://scenes/ui/*.tscn`, loaded with `PackedScene` references in typed exported variables.
- **Era Resources:** `res://resources/eras/*.tres` with fields for tile set, ambient palette, enemy scene list, and bridge cosmetics.
- **Fallbacks:** If resource missing, use placeholder color rect/sprite and default enemy list to avoid hard crash on mobile.

### Data Flow
- **Signals up:** `Player`, `Bridge`, `Portal`, `CheesePickup`, `GoatEntity` emit gameplay events (`goat_stolen`, `cheese_eaten`, `bridge_cleared`, `portal_entered`).
- **Calls down:** `GameRoot` and managers invoke node APIs (`start_run()`, `apply_era(config)`, `spawn_wave()`).
- **Global state:** `GameManager.gd` stores goat currency, bridge index (1..3), era id, run flags, and save slot.
- **UI synchronization:** HUD subscribes to `GameManager` signals (`goats_changed`, `bridge_changed`, `era_changed`, `hp_changed`, `size_changed`) instead of polling.

### Potential Bottlenecks
- Mobile fill-rate spikes from full-screen transparency and excessive particles.
- Dynamic scaling of player can desync collisions if shape updates are not centralized.
- Frequent scene instantiation/destruction per era transition may cause frame hitching.
- Excessive signal chatter (per-frame emission) can generate GC pressure.
- If joystick is implemented with heavy Control tree + per-frame allocations, touch latency increases.

---

## [PROJECT_TREE]

### Current Web Project (observed)
```text
/workspace/Troll-s-Time-Bridge
├─ src/
│  ├─ App.tsx
│  ├─ main.tsx
│  ├─ index.css
│  ├─ components/
│  │  ├─ Game.tsx
│  │  ├─ MainMenu.tsx
│  │  └─ VirtualJoystick.tsx
│  └─ game/
│     ├─ engine.ts
│     ├─ input.ts
│     ├─ animation.ts
│     ├─ saveManager.ts
│     ├─ types.ts
│     ├─ entities/
│     │  └─ Player.ts
│     └─ systems/
│        ├─ Renderer.ts
│        ├─ Physics.ts
│        ├─ LevelGenerator.ts
│        └─ ParticleSystem.ts
└─ package.json
```

### Proposed Godot 4.x Target Skeleton
```text
res://
├─ autoload/
│  └─ GameManager.gd
├─ resources/
│  ├─ eras/
│  │  ├─ medieval.tres
│  │  ├─ industrial.tres
│  │  └─ cyberpunk.tres
│  └─ EraConfig.gd
├─ scenes/
│  ├─ GameRoot.tscn
│  ├─ world/
│  │  ├─ World.tscn
│  │  ├─ Bridge.tscn
│  │  ├─ TimePortal.tscn
│  │  └─ pickups/
│  │     ├─ Goat.tscn
│  │     └─ Cheese.tscn
│  ├─ entities/
│  │  ├─ TrollPlayer.tscn
│  │  └─ enemies/
│  └─ ui/
│     ├─ MainMenu.tscn
│     ├─ HUD.tscn
│     ├─ PauseMenu.tscn
│     └─ controls/
│        └─ VirtualJoystick.tscn
├─ scripts/
│  ├─ core/
│  │  ├─ GameRoot.gd
│  │  └─ EraService.gd
│  ├─ entities/
│  │  └─ TrollPlayer.gd
│  ├─ ui/
│  │  ├─ MainMenu.gd
│  │  └─ VirtualJoystick.gd
│  └─ world/
│     ├─ Bridge.gd
│     └─ TimePortal.gd
└─ assets/
```

---

## [CODE_IMPLEMENTATION]

### Stage-0 Mapping (Web → Godot)
- `src/components/Game.tsx` → `scenes/GameRoot.tscn` + `scripts/core/GameRoot.gd` + `scenes/ui/HUD.tscn`.
- `src/components/MainMenu.tsx` → `scenes/ui/MainMenu.tscn` + `scripts/ui/MainMenu.gd`.
- `src/components/VirtualJoystick.tsx` → `scenes/ui/controls/VirtualJoystick.tscn` + `scripts/ui/VirtualJoystick.gd` (using `gui_input(event)` with `InputEventScreenTouch`/`InputEventScreenDrag`).
- `src/game/engine.ts` → split into `GameRoot.gd`, `World.gd`, specialized services (`EraService`, `SpawnService`, `SaveService`).
- `src/game/input.ts` → Godot InputMap + touch controls; no custom per-frame browser input merger required.
- `src/game/entities/Player.ts` → `TrollPlayer.gd` (`CharacterBody2D`) with typed combat/movement state.
- `src/game/saveManager.ts` → `SaveService.gd` using `FileAccess` and JSON dictionary schema.

### Priority Refactor Units for next files
1. `Game.tsx` (highest orchestration impact).
2. `VirtualJoystick.tsx` (touch migration critical for mobile).
3. `Player.ts` (size scaling + collision updates).
4. `engine.ts` + `types.ts` (domain model split to Godot resources/state).
5. `MainMenu.tsx` and save slot flow.

### Step-Back Review
- More efficient alternative than hard scene reloading for era transitions: keep persistent `World` and hot-swap era data/resources via `EraConfig` + pooled enemy spawners. This avoids allocation spikes and reduces transition hitching on mid-tier phones.

---

## [DEPLOY_&_RUN]

### Current Stage (analysis only)
1. Validate current TS project structure (completed).
2. Approve migration skeleton (this document).
3. Next step: convert `src/components/Game.tsx` into initial Godot scene/script pair with typed signals and `GameManager` autoload contract.

### Suggested Godot bootstrap commands (for next stage)
1. Create a Godot 4.2+ project root in repository (or `/godot` subfolder).
2. Add `autoload/GameManager.gd` in Project Settings → AutoLoad.
3. Set `scenes/GameRoot.tscn` as main scene.
4. Configure InputMap actions for keyboard + touch fallback (`move_left/right/up/down`, `attack`, `pause`).
