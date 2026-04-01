# LeanCheck Assumptions

1. v1 targets `iOS 17+` to keep the SwiftUI codebase smaller and use modern Apple-native APIs like SwiftData, Charts, PhotosPicker, and Observation-friendly state patterns.
2. The current Windows environment cannot compile or run iOS code, so the repo includes a production-minded SwiftUI source tree plus an `XcodeGen` spec that should be generated and built on macOS.
3. The app stores entry metadata and locally managed photo files only on-device in v1. There is no account system, cloud sync, sharing layer, or analytics pipeline for sensitive photo/body data.
4. The backend does not persist photos or analysis responses. It validates the request, relays it to OpenAI, normalizes the response, returns JSON, and discards the request body after processing.
5. The app uses a paid-upfront App Store business model with no subscriptions, ads, ad SDKs, or referral loops in v1.
6. Height, weight, and sex are required for consistency; age and waist measurement remain optional.
7. Inputs are normalized to metric units for backend processing even if the eventual shipping UI adds imperial display/input affordances.
8. Support and legal contact copy uses placeholder brand contact details that should be replaced before launch.
9. The backend is designed for a small single-region deployment such as Render or Fly.io, with environment-variable configuration and memory-only request processing.
10. App Review posture takes priority over feature breadth, so anything that increases medical framing, precise-claim risk, or cloud retention risk is deliberately excluded from v1.

