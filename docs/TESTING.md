# Testing

Use `tools/test.sh` for the deterministic smoke suite or `tools/test.sh --extended` for 96 island and mode switches. The script makes a temporary profile and cleans it up at exit. Use `GODOT_TEST_FLAGS=--verbose` when tracing engine resource ownership.

The suite covers startup, all five islands, mode rules, physics recovery, discovery prompts and unlocks, cosmetic ownership, climate and time, survival warnings and best scores, inactive lifecycle behavior, save backup recovery and localization. Rendered QA and captures are reported in [visual benchmark](VISUAL_BENCHMARK.md) and [performance](PERFORMANCE.md).

Device checks still include first launch, both landscape orientations, cutout positioning, multi-touch while the stick is held, audio interruptions, screenshot saving, cold and warm starts, thermal steady state, and a genuine 16 KiB Android runtime.

Latest extended run completed 302 checks with zero failures across 96 island and mode switches. The suite also opened the standalone beach benchmark, checked the stable spawn shelf and verified that buoyant water entry wets the shell and sets the ripple origin. The headless macOS sandbox reported host certificate and editor settings access warnings. The project had no script errors or ObjectDB leak warning in this run.

The visual review captured settings at 120% Armenian text scale on a 1240 × 720 window. A missing Back label at that scale was fixed and confirmed in the [new capture](visual-qa/settings-hy-120.png). English achievements, Russian wardrobe, photo controls, postcard output, midday, golden hour, sunrise, night, rain and storm were inspected in the desktop renderer.

A separate rendered QA session invoked the real Photo action using an isolated game profile. It saved and reopened a [1280 × 720 PNG](visual-qa/saved-photo.png). Android app-private storage and gallery behavior still need a device check.
