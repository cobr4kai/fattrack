# Phase 1 Scope

## Final v1 scope

- First-launch onboarding with clear wellness-only positioning
- Standardized capture guidance
- Three-photo capture/import flow: front, side, back
- Required inputs: height, weight, sex
- Optional inputs: age, waist measurement
- Server-side OpenAI analysis via a secure backend service
- Results screen with range, confidence, summary, limitations, and recapture guidance
- Local save to on-device history
- History list plus simple midpoint trend chart
- Entry detail view with local photo review and deletion
- Settings/privacy screen with delete-all-data path

## Explicit cuts

- No account system
- No CloudKit or iCloud photo/result sync
- No background processing queue
- No social sharing
- No subscriptions
- No ads
- No coach chat, nutrition planner, or workout features
- No medical, clinical, or diagnostic framing

## Stack choice

- iOS: SwiftUI, SwiftData, Charts, PhotosPicker, UIKit camera wrapper
- Backend: Fastify + TypeScript + Zod + OpenAI SDK
- Shared contract: TypeScript schema package in `shared/`
- Deployment: single backend service on Render or Fly.io

## Folder structure

```text
backend/
docs/
ios/
samples/
shared/
```

## Risks

- App Review may scrutinize sensitive body-photo handling and medical-like language.
- Uploading three images per analysis can be slow on weak connections unless the device downsizes images first.
- The current Windows environment cannot compile or test the iOS app; Xcode verification is deferred until macOS is available.
- Premium paid apps need excellent screenshots and trust signals to convert without a trial.
