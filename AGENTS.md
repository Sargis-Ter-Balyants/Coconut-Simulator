# Coconut Simulator

Develop **Coconut: Out of Office**, an original, premium paid indie game from AllMighties. The first few minutes should make the purchase feel worthwhile. Art, controls, performance and accessibility all contribute to that judgment.

## Durable project decisions

- Read [game vision](docs/GAME_VISION.md), [art direction](docs/ART_DIRECTION.md) and [quality standards](docs/QUALITY_STANDARDS.md) before major changes. Use the [polish backlog](docs/POLISH_BACKLOG.md) to prioritize work.
- Use Godot 4.x Mobile, strictly typed GDScript, native physics and audio, and versioned on-device storage. Keep package `com.allmighties.coconutoutofoffice` and maintain landscape support in both directions.
- Preserve the paid, complete, offline model. The project has no ad, account, analytics, tracking, in-app purchase, currency, waiting or engagement-pressure systems.
- Keep Zen free of forced overlays, challenges and notifications. Keep achievements and cosmetics optional. Prioritize discovery and play over time spent.
- Use original or documented commercially usable assets. Keep provenance in [asset licenses](docs/ASSET_LICENSES.md).
- For major features, internally explore at least three approaches. Assess gameplay value, artistic cohesion, technical feasibility and implementation effort before choosing. Challenge weak decisions and preserve working systems where they serve the vision.
- Complete the quality gate in the workspace and test the normal entry point. Clearly identify which behavior was measured, which was inspected and which still needs a device.

## Development progress reporting

For substantial development tasks, create a concise plan before implementation and use the native Codex plan tool when available. Mark steps Pending, In progress, Completed or Blocked. Share the current milestone, remaining work, approximate percentage and an estimated range when the evidence supports one.

Update [implementation status](docs/IMPLEMENTATION_STATUS.md) at milestones. Report significant blockers, failed tests, external dependencies and owner actions promptly. Explain unexpected scope changes before adjusting the plan. Provide concise updates during longer operations and close with actual results, unresolved issues and owner actions. Keep simple tasks light.
