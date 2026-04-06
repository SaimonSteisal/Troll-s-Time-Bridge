# Mobile Optimization Settings for Godot 4

Here are 3 critical project settings to ensure stable 60 FPS on Android devices:

## 1. Rendering Settings
```
rendering/renderer/rendering_method = "mobile"
rendering/renderer/quality/driver = "gles3"
rendering/renderer/quality/dynamic_font_use_baking = true
rendering/renderer/quality/texture_compression = "etc2"
```

**Why**: Forces mobile-optimized renderer, enables font baking for better text rendering performance, and uses ETC2 texture compression which is widely supported on Android GPUs.

## 2. Physics and Processing Settings
```
physics/2d/active_pixel_snap = false
physics/2d/solver/solver_mode = "dilated"
thread/model = "thread_model_2d_3d"
```

**Why**: Disables expensive pixel snapping, uses a more efficient physics solver, and enables optimized threading model for 2D/3D mixed games.

## 3. Memory and Texture Settings
```
filesystem/scan_for_import_on_start = false
rendering/memory_limit/texture_max = 256
rendering/textures/default_filter = "nearest"
```

**Why**: Prevents costly filesystem scans at startup, limits texture memory usage to 256MB (adjust based on target device), and uses nearest filtering by default for pixel art styles which is faster than linear filtering.

Additional recommendations:
- Enable "Use Small Textures" in Project Settings > Display > Window
- Set texture max width/height to 1024 or lower for mobile
- Use GPUParticles2D instead of CPUParticles2D for better particle performance
- Enable occlusion culling in Project Settings > Rendering > Occlusion Culling