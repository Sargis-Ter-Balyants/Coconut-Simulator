# Quality standards

## Design review

Explore at least three practical approaches before major features. For each, consider play value, artistic fit, implementation cost and device performance. Pick the simplest approach that delivers the intended experience. Judge perceived quality and depth ahead of feature count.

Review each feature against these questions before calling it complete.

- Does the player understand what they can do and what changed?
- Is the action enjoyable and responsive? Do momentum, timing and follow-through make sense?
- Is the result visually cohesive and readable on a phone, including during motion?
- Does the sound fit the material and strength of the action? Is there space for quiet?
- Does the feature express the identity of the game and respect the player's time?
- Would an authentic screenshot or gameplay clip of it represent the game confidently?
- Could a small change remove a click, an interruption or a source of complexity?

## Engineering review

- Exercise the feature through its actual entry point, including dismissal, resume, retries and failure recovery.
- Preserve atomic, versioned local saves and check corruption recovery, focus changes and background suspensions. Count active time from the running session.
- Inspect first launch, menus, gameplay, overlays and localized layouts in rendered builds. Check multiple aspect ratios, UI scales and touch-safe areas. Exercise the two-thumb interaction on physical hardware.
- Use frame-time distributions, not FPS alone. Record hardware, renderer, resolution, scene and settings with any measurements. Keep desktop observations separate from Android measurements.
- Check that warning timing, relevant effects, UI contrast, audio transitions and reduced motion remain legible under different weather and lighting.
- Verify APK and bundle identity, permissions, native alignment and signing status before a handoff. Only call the game ready for a store submission once the checklist and owner release steps are satisfied.

## Visual change review

Capture a baseline and an updated image from the same camera and lighting. Review the hero asset close up, the normal player framing and the silhouette at a distance. Check moving foliage and water for aliasing, repeated patterns, clipping and loss of focus. Compare frame-time distributions using equivalent windows, camera, settings and workloads. Record both renderer and quality preset. Rework visuals that still feel unfinished, then keep any remaining compromise visible in the benchmark report. Maintain Low, Medium, High and Ultra settings with the same visual identity.
