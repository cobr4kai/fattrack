# LeanCheck

LeanCheck is a production-minded v1 scaffold for a paid iPhone app that estimates a body-composition range from standardized progress photos for wellness tracking only.

## Current status

- `backend/` is a runnable TypeScript service with strict request validation, OpenAI Responses API integration, normalization, rate limiting, and tests.
- `shared/` contains the analysis contracts and strict JSON schema used by both the backend and the iOS source tree.
- `ios/` contains a SwiftUI-first app scaffold plus an `XcodeGen` project spec that is ready to generate on macOS, with a dark-first visual system and a Settings toggle for light or dark appearance.
- `docs/` contains architecture notes, App Review posture, privacy docs, onboarding copy, App Store copy, launch materials, and a self-critique.
- `samples/` contains example backend and OpenAI payloads.

## Phase 1 decisions

- Final v1 scope: onboarding, standardized photo capture/import, analysis, results, local history, entry detail, settings/privacy.
- Stack: SwiftUI + SwiftData on iOS, Fastify + TypeScript on the backend, OpenAI Responses API server-side, no cloud sync for personal photo/result data.
- Primary architecture goal: small, premium-feeling, privacy-first, and conservative for App Review.

## Repo layout

```text
backend/   Thin API relay and OpenAI integration
docs/      Product, privacy, App Review, and launch materials
ios/       SwiftUI app scaffold and XcodeGen project
samples/   Example request and response payloads
shared/    Shared TypeScript schemas and JSON schema definitions
```

## Local setup

### Backend

1. Copy `.env.example` to `backend/.env`.
2. Add your `OPENAI_API_KEY`.
3. Set `APPLE_TEAM_IDENTIFIER`, and review the App Attest settings in `.env` for your deployment.
4. Tune `POW_DIFFICULTY_BITS` and `REQUEST_TOLERANCE_SECONDS` if you want stricter or looser abuse protection.
5. Set `TRUST_PROXY=true` only if your deployment is actually behind a trusted reverse proxy that preserves the real client IP.
6. Install dependencies with `npm.cmd install`.
7. Start the backend with `npm.cmd run dev --workspace @leancheck/backend`.
8. Run checks with:
   - `npm.cmd run test:backend`
   - `npm.cmd run typecheck:backend`
   - `npm.cmd run build:shared`
   - `npm.cmd run build:backend`

### iOS

The app source is scaffolded, but this Windows environment does not have Swift/Xcode tooling.

When you switch to the MacBook:

1. Install Xcode 16+.
2. Install XcodeGen.
3. From `ios/`, run `xcodegen generate`.
4. Open the generated project in Xcode.
5. Set the bundle identifier, signing team, `APIBaseURL`, and `APIPoWDifficulty` to match your backend settings.
6. For production/device builds, leave `APIRequiresAppAttest` enabled and set the backend `APPLE_TEAM_IDENTIFIER` to your Apple team.
7. For simulator-only local development, disable `APIRequiresAppAttest` because Apple App Attest is not available there.
8. Build and run on an iPhone simulator or device.
9. Validate both light and dark appearance, including the Settings theme toggle.

## Deployment recommendation

- Backend: Render web service or Fly.io app with a single region, environment variables, HTTPS, and request logging disabled for sensitive bodies.
- For v1, keep the backend on a single persistent instance so the local App Attest state file remains the source of truth.
- iOS: App Store paid app, no in-app purchases required for v1.

## Verification

- Backend install, tests, typecheck, and production build all pass in this Windows environment.
- iOS compile verification is intentionally deferred until macOS/Xcode is available.
