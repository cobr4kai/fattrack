# Self-Critique

## App Review risks

- The subject matter is inherently sensitive, so copy and screenshots must avoid clinical framing and before-and-after energy.
- Camera/photo usage descriptions must stay tightly tied to wellness tracking and not imply medical screening.
- Any future analytics integration could quickly weaken the current privacy posture.

## Privacy risks

- Local photo storage still carries device-level privacy risk if the phone itself is compromised.
- Request logs, crash reporters, or observability tooling must be configured carefully to avoid leaking payloads.
- Support workflows should never ask users to email body photos casually.

## UX friction

- Three-photo capture is more effort than a single snapshot.
- Metric-only input in this first scaffold may create US-market friction until imperial support is added.
- Quality-fail recapture loops can frustrate users if the guidance is not specific and kind.

## Smallest pre-launch improvements

- Add imperial input/output support on iOS while keeping metric normalization server-side.
- Add a friendlier camera overlay to help users keep distance and framing consistent.
- Build a screenshot capture pass on macOS with final typography and spacing polish.
- Add one backend integration test using a mocked OpenAI client.

