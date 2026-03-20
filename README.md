<div align="center">
<img width="1200" height="475" alt="GHBanner" src="https://github.com/user-attachments/assets/0aa67016-6eaf-458a-adb2-6e31a0763ed6" />
</div>

# Troll's Time Bridge

A dual-target project containing:
- a **Godot 4.2.x** native game project under `Godot/`, and
- a **React 19 + Vite 6** web build under `src/`.

## Release synchronization

| Surface | Version |
| --- | --- |
| Product release | `0.2.0` |
| Godot runtime target | `4.2.x` |
| Web runtime | `React 19` + `Vite 6` |
| Recommended Node.js | `20+` |

The Godot project is pinned via `project.godot` features to the Godot 4.2 line, while the web application package metadata is synchronized to the same release train (`0.2.0`) for launch tracking.

## Launch readiness status

### Verified
- TypeScript type-check passes.
- Production web build passes.
- Web preview command is exposed for QA/staging.
- Project metadata now records the shared release version and target runtimes.

### Manual launch checklist

#### Godot build
1. Install **Godot 4.2.x**.
2. Open the repository root and import `project.godot`.
3. Confirm the main scene is `res://Godot/Scenes/UI/MainMenu.tscn` and that the Play button transitions into `res://Godot/Scenes/Levels/Hub.tscn`.
4. Export desktop/web/mobile builds from the Godot editor as needed.
5. Smoke-test scene transitions, save/load, and procedural level generation before release.

#### Web build
1. Install dependencies:
   ```bash
   npm install
   ```
2. Run the full validation suite:
   ```bash
   npm run check
   ```
3. Start local development:
   ```bash
   npm run dev
   ```
4. Preview the production bundle:
   ```bash
   npm run preview
   ```

## Environment

If you use external services, place environment variables in `.env.local`. A template is provided in `.env.example`.
