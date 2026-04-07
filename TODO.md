# Side-Scroller Migration Task Checklist

## Phase 1: Physics & Gravity Sync ✅ COMPLETED
- [x] Implement constant gravity (980 pixels/s²) for all CharacterBody2D entities
- [x] Constrain player movement to X-axis only
- [x] Ensure `move_and_slide()` is called without arguments
- [x] Verify `is_on_floor()` is called AFTER `move_and_slide()`
- [x] Remove all Y-axis input handling from player controller
- [x] Update TrollPlayer.gd with proper gravity application

## Phase 2: Enemy AI Side-view Adaptation 🔄 IN PROGRESS
- [x] Apply gravity to all enemy classes (Enemy.gd, Peasant, Knight, Archer, Mage)
- [x] Constrain enemy horizontal movement to X-axis
- [x] Differentiate melee vs ranged behavior in 2D space
- [ ] Add edge detection using RayCast2D to prevent walking off platforms
- [ ] Implement platform-aware patrol paths
- [ ] Add jump logic for enemies to traverse gaps

## Phase 3: Procedural Platform Generation ✅ COMPLETED
- [x] Rewrite LevelGenerator.gd for X-axis sequential spawning
- [x] Implement varying platform heights (Y-axis variation)
- [x] Add bridge generation for large gaps
- [x] Spawn enemies on generated platforms
- [x] Spawn collectibles (goats, cheese) across platforms
- [x] Place portal at level end
- [x] Remove top-down room-based generation logic

## Phase 4: Input Map & Collision Layers Setup ⏳ PENDING
- [ ] Define input actions: `move_left`, `move_right`, `jump`, `attack`, `crouch`
- [ ] Configure collision layers (Player=1, Platforms=2, Enemies=3, Projectiles=4, Items=5)
- [ ] Set up collision exceptions where needed
- [ ] Test mobile virtual joystick integration

## Phase 5: Global Integration ⏳ PENDING
- [ ] Connect TrollPlayer.gd to GameManager inventory (Goats, Cheese)
- [ ] Link portal interaction to level transition logic
- [ ] Integrate buff system with player stats
- [ ] Connect hunger system to UI

## Phase 6: Error Correction & Verification ⏳ PENDING
- [ ] Scan for "Ghost Code" (TypeScript/React references)
- [ ] Remove any remaining top-down logic
- [ ] Verify all signals use Godot 4 syntax (`.emit()`)
- [ ] Confirm strict GDScript typing throughout
- [ ] Test all enemy types in side-scrolling context
- [ ] Validate projectile arc trajectories

## Phase 7: Documentation ✅ COMPLETED
- [x] Create STRUCTURE.md with architecture documentation
- [x] Document all script purposes and hierarchy
- [x] Define collision layer specifications
- [x] Record migration status

---

## Files Modified This Session

| File | Status | Changes |
|------|--------|---------|
| `Godot/Scripts/LevelGenerator.gd` | ✅ Rewritten | Complete rewrite for X-axis platform generation, bridge spawning, entity distribution |
| `STRUCTURE.md` | ✅ Created | Architecture documentation, script reference, collision layers |
| `TODO.md` | ✅ Created | Task checklist with phase tracking |

## Key Architecture Decisions

1. **Platform Generation**: Sequential X-axis spawning with height variation (-300 to 100 pixels)
2. **Gap Sizes**: 100-250 pixels (tunable jump distances)
3. **Bridge Threshold**: Gaps >= 180 pixels have 30% chance of bridge spawn
4. **Enemy Distribution**: Spread across platforms, weighted by difficulty
5. **Gravity Standard**: 980 pixels/s² applied consistently

## Remaining Work Priority

1. **HIGH**: Edge detection for enemies (prevent falling)
2. **HIGH**: Input map configuration verification
3. **MEDIUM**: Enemy jump logic for gap traversal
4. **MEDIUM**: Portal level-transition implementation
5. **LOW**: Additional visual polish (parallax backgrounds)
