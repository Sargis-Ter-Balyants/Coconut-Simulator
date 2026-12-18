# Tropical Paradise visual benchmark

The playable benchmark opens Tropical Paradise at golden hour in Wander. The coconut starts on a stable sand shelf. Roll toward the pier and offshore to test the transition through wet sand, buoyancy and persistent shell wetness. The scene uses the same controller, input, collision and water clock as the shipped game.

Run `tools/visual-benchmark.sh` with Godot 4.7.2. In the editor, open `scenes/visual_benchmark.tscn` and press F6. The script isolates progression in a temporary profile. On desktop, `COCONUT_RENDERER=forward_plus tools/visual-benchmark.sh` enables the comparison renderer. Choose Ultra in Settings to see the desktop ambient occlusion and volumetric layer.

## Matched views

| Scene | Before | After |
|---|---|---|
| Vacation, stationary golden hour | [Baseline](visual-benchmark/before-vacation.png) | [Final](visual-benchmark/after-vacation.png) |
| Wander, golden-hour arrival after a short wait | [Baseline](visual-benchmark/before-wander.png) | [Final](visual-benchmark/after-wander.png) |

The original Wander coconut rolled down the spawn slope without input. The matched after image shows it settled on sand. The Vacation pair isolates art changes with the player kept in place.

- [Coconut close-up](visual-benchmark/coconut-detail.png) shows the shell weave, pores and contact with the sand.
- [Wide shore](visual-benchmark/shore-wide.png) shows the layered canopy, new rock group, flowers and pier.
- [Water interaction](visual-benchmark/shore-water.png) shows the shoreline with the live Wander camera.
- [Forward+ Ultra](visual-benchmark/forward-plus-ultra.png) uses the same scene with desktop ambient occlusion, subtle volumetric fog and 2× MSAA.

## Review

The first pass found a pale, detached hero, broad undifferentiated water and uniform palm geometry. The material pass added a stable arrival shelf, driven foliage, Fresnel color, depth-dependent water, caustic breakup, wet sand and a shaded shell. The close and wide pass exposed distant water aliasing and repetitive microdetail. The final pass attenuated detail with distance and screen derivatives, readjusted the ambient fill and checked framing in normal gameplay.

The water shader uses approximate bottom distortion and sky reflection, a pragmatic fit for Mobile at this scale. Motion cues, sand buildup, ripples and the splash emitter are driven by the physical coconut. Refraction through transparent submerged geometry, a continuous underwater camera, reactive foam trails, bent-normal foliage shadows and a full lighting bake remain outside this slice. The wide view still shows the simplified offshore rock silhouettes and LOD foliage edges. Small procedural stones and the drifty foreground debris warrant another pass before the benchmark is used as a store-wide commercial quality sign-off.

The next visual work is to verify the beach on the Mi 9, refine foliage silhouette and horizon shimmer under motion, and use the same material and lighting approach to give each remaining island a genuinely distinct first-minute route. See [measured performance](PERFORMANCE.md) and the [polish backlog](POLISH_BACKLOG.md).

Screen-texture refraction and a separate planar-reflection render were also considered. A screen copy would add bandwidth cost and can miss off-screen water content. A second planar render would redraw the world. The chosen depth approximation keeps the shoreline tone and camera-dependent reflection on the same portable shader path for all four presets. [Godot screen-reading shaders](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html)
