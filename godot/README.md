# Godot 4 Refactor Bootstrap

This folder contains the first runnable migration slice from the React/Vite prototype to Godot 4.x.

## Included in this slice
- `autoload/GameManager.gd` — global run state (goats, bridge, era, pause, player hp/size) with signals.
- `resources/EraConfig.gd` + `resources/eras/*.tres` — resource-driven era system.
- `scripts/entities/TrollPlayer.gd` — typed `CharacterBody2D`, mobile-aware movement, attack cooldown, cheese growth via `create_tween()`, and collision shape updates.
- `scripts/ui/VirtualJoystick.gd` — touch input via `InputEventScreenTouch` and `InputEventScreenDrag`.
- `scripts/ui/TouchAttackButton.gd` — touch attack button.
- `scripts/world/TimePortal.gd` — portal transition gate by bridge progression.
- `scripts/core/GameRoot.gd` — signal wiring and era application.
- `scenes/GameRoot.tscn` — bootstrap scene.

## Run
1. Open this folder in Godot 4.2+.
2. Ensure `GameManager` autoload is present (already declared in `project.godot`).
3. Press play.

## Next migration step
- Convert `src/components/Game.tsx` HUD panels to dedicated `HUD.tscn` with binding to `GameManager` signals.
- Add save slot/load flow from `MainMenu`.
