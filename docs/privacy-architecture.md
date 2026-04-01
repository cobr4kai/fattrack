# Privacy Architecture Note

## Privacy posture

- Body photos are treated as highly sensitive user content.
- v1 avoids cloud sync and avoids third-party analytics for photo/result payloads.
- Saved entries are written to app-private local storage on the device and are not synced to a LeanCheck cloud account in v1.
- Depending on the device's backup settings, local files may be included in encrypted device backups.
- The backend does not persist analysis images or results after responding.
- The backend does retain minimal device-integrity metadata for App Attest and short-lived verification challenges so the paid analysis API is harder to abuse.
- Camera capture is supported in-app, with photo library fallback if a camera is unavailable.

## Data flow

1. User captures or selects standardized photos on-device.
2. The app downsizes and compresses images locally for upload efficiency.
3. The app sends a single JSON request to the backend only when the user taps analyze.
4. The backend validates the request, calls OpenAI server-side, normalizes the JSON result, returns it, and discards the request body.
5. If the user chooses to save, the app stores the photos and result locally.

## Logging rules

- Do not log request bodies.
- Do not log base64 image payloads.
- Do not forward photo/result payloads to marketing, product analytics, or ad systems.
- Limit logs to request IDs, timing, status codes, and coarse operational errors.

## Deletion rules

- Deleting an entry removes the SwiftData record immediately and clears the local photo files, with any interrupted cleanup retried the next time the app opens.
- Delete-all removes every saved entry and every locally managed photo file, with any interrupted cleanup retried on the next launch.
- There is no server-side body-photo or analysis-result content to delete in v1.
- The backend may retain minimal App Attest metadata and short-lived verification challenges for abuse prevention, and that state can be purged by the operator if needed.
