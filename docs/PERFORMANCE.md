# Performance

## Short desktop comparison

Godot 4.7.2, Metal, Apple M2 at 1280 × 720. Fixed tropical beach camera and golden-hour scene. Each primary comparison used eight seconds of main-loop deltas after warmup. Results are presentation-cadence samples. The window delivered about 60 frames per second even with the requested 180 FPS limit, so the results give no uncapped performance ceiling. The Godot viewport provided CPU submission timings for the updated runs and no usable GPU timings on this host.

| Scene | Samples | Frame p50 | Frame p95 | Frame p99 | Viewport CPU p50 / p95 |
|---|---:|---:|---:|---:|---:|
| Before, Mobile, Vacation | 483 | 16.67 ms | 16.83 ms | 18.06 ms | Unavailable |
| After, Mobile, Vacation | 485 | 16.67 ms | 16.67 ms | 17.25 ms | 0.61 / 0.98 ms |
| After, Mobile, Wander | 480 | 16.67 ms | 16.67 ms | 16.67 ms | 0.86 / 1.02 ms |
| After, Forward+ Ultra, Vacation | 480 | 16.67 ms | 16.67 ms | 16.67 ms | 1.07 / 1.25 ms |

## Renderer decisions

- **Mobile stays default.** Directional shadows, adjustable exposure, shoreline contact shading, shallow caustics, weather fog and a sky-gradient reflection keep the look coherent across devices. Near detailed palms switch to smaller meshes, foliage and shore gravel are batched, and the shader decreases high frequency detail with distance.
- **Forward+ Ultra is optional on desktop.** The visual comparison exercised ambient occlusion, volumetric fog and 2× MSAA. Short measured cadence was similar, but viewport CPU cost rose. The warm scene also became flatter around the horizon. Ultra on Mobile preserves the full material, vegetation and particle settings without desktop-only passes.
- **SDFGI and VoxelGI were evaluated against the renderer and scene requirements.** Forward+ is required for either. SDFGI is the broader dynamic candidate, while VoxelGI would need a baked voxel volume. Keep both off until there is a representative desktop need and GPU headroom is measured. [Godot renderer feature comparison](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html) · [VoxelGI setup](https://docs.godotengine.org/en/stable/tutorials/3d/global_illumination/using_voxel_gi.html)
- **Baked lightmaps remain a scoped option** for stable local landmark interiors. They suit mobile runtime cost, but the public island scene has rotating sunlight, changing weather and procedural meshes without lightmap UVs. A fixed exterior bounce bake could diverge visibly at night and in storms. [Godot LightmapGI](https://docs.godotengine.org/en/stable/tutorials/3d/global_illumination/using_lightmap_gi.html)

## Presets

| Preset | Resolution scale | Cap | Shadowing | Detail |
|---|---:|---:|---|---|
| Low | 65% | 30 | Soft contact | Reduced seabed, vegetation and particles |
| Medium | 83% | 60 | Directional and contact | Medium water and scene density |
| High | 100% | 60 | Directional and contact | High details and FXAA |
| Ultra | 100% | 60 | Directional and contact | Full details, plus desktop-only ambient occlusion, volumetric fog and 2× MSAA when launched with Forward+ |

The Android target is sustained 60 FPS where supported and steady 30 FPS at lower settings. ADB detected no device, so Android thermals, memory, battery, Vulkan driver behavior and touch latency remain unmeasured.

The Low preset held its 30 FPS cap in a separate 241-frame Mac capture at 33.33 ms median, p95 and p99. Viewport CPU submission was 0.64 ms median and 0.73 ms p95 for that run.
