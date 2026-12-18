# Premium quality audit and polish backlog

The first audit sampled the live menu and island spawns in Godot Mobile on macOS. It also reviewed the running feature paths and the first extended smoke suite. Scores are qualitative judgments for prioritization.

| Priority | Finding and player impact | Effort | Acceptance check |
|---|---|---|---|
| P0 | The original arrival camera showed similar beach views and placed the rainforest waterfall behind the camera. This weakens the island choice and first-minute payoff. | Medium | Each default view shows a distinct landmark and composition, with the coconut legible. |
| P0 | A single circular Survival warning didn't describe the path of a wave or wind gust. Players could move into the apparent safe area and still get hit. | Medium | Preview the actual lane during the warning, then play the matching spatial hazard. |
| P0 | The discovery list compiled but contained empty entries at runtime. This cut feedback from the game's most important optional action. | Small | Smoke tests verify item counts, the correct names and the hidden-item path. |
| P1 | The first lighting pass washed out sand and foliage and made the coconut appear suspended. | Small | The second and third captures show a contact shadow, calmer highlights and material contrast. |
| P1 | The shore landmarks included a geometric volcano and blocky skiff. Distinct silhouettes and more precise materials have more value than general prop volume. | Medium | Iterated landmark meshes and placement read at gameplay distance. |
| P1 | Device touch, thermal stability, safe area, stereo/earbud balance and Android audio interruptions lack physical evidence. | Medium | Signed installable QA build is played on a representative Android phone and deliberately backgrounded, resumed and rotated. |
| P2 | Content breadth leaves room to deepen interactions with crabs, shells and weather. A focused loop of animation, material sound and physical response would pay off repeatedly. | Medium | Each expanded interaction has a visible reaction and contextual sound, and works with reduced motion. |
| P2 | Each island needs one playtested route that rewards momentum, a small detour and a surprising return to the shoreline. | Medium | A first-time player finds each landmark and can describe a distinct journey or moment. |

## Scope guard

Start with arrival, controls, core loops and their feedback. Add depth to these before committing to new modes or systems. Revisit the ranked findings after release QA and player observation.

## Benchmark follow-up

- **P0, medium effort.** Profile ten-minute Wander sessions on the Mi 9 at High and Low. Include water entry, sustained orbit, rain and landscape rotation.
- **P1, medium effort.** Evaluate temporal stability of distant wave specular and palm silhouette on-device. Keep the short mobile frame budget and redesign the distant islands' shapes and frond transitions if they still read as uniform.
- **P1, medium effort.** Use the flat landing shelf, framed vista and close material treatment as the arrival quality bar for the other islands. Preserve their independent routes and landmarks.
- **P2, medium effort.** Add a depth-aware shallow refractive variant only if it visibly improves underwater objects with acceptable mobile GPU cost. Retain the approximation for low-end hardware.
