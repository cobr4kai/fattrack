# Architecture Note

## App architecture

- Single SwiftUI app target
- `TabView` root with `Track`, `History`, and `Settings`
- Onboarding shown as a first-launch full-screen flow
- Feature-first structure instead of heavy modularization
- Local state in views where possible, with thin services for persistence and networking
- A shared semantic theme layer so the app stays dark-first while letting users switch between light and dark in Settings

## Data boundaries

- Photos are stored as local files in the app sandbox under Application Support.
- Saved metadata and analysis results are stored in SwiftData.
- The backend is stateless with respect to photos and results.
- The OpenAI API key lives only on the backend.

## Why this architecture

- It keeps the codebase small enough for a solo founder.
- It preserves a clear privacy story for App Review and users.
- It avoids early complexity like sync, accounts, or feature modules that do not materially improve v1.
- It creates a path to later additions like optional account sync or additional trend metrics without rebuilding the foundation.

## Mac-only steps deferred

- Generate the Xcode project from `ios/project.yml`
- Build, run, and debug in simulator
- Validate camera/photo permissions
- Check SwiftUI previews, light/dark appearance, and dynamic type behavior
- Prepare signing, archive, TestFlight, and screenshots
