# App Review Notes Draft

## Product framing

LeanCheck is a paid wellness and fitness tracking app. It estimates a body-fat range from user-supplied standardized photos for trend tracking only.

## Conservative posture

- No claims of diagnosis, treatment, prevention, or clinical accuracy
- No claims of exact body-fat measurement
- No ad SDKs
- No third-party marketing use of photo/body data
- No cloud sync of personal body photos or results in v1
- Clear local deletion path
- Age is optional in v1 and is only used to support estimate consistency when provided

## Suggested reviewer notes

- The app estimates a body-fat range for wellness tracking only and is not presented as a medical product.
- Results are framed as estimates with photo-led explanation bullets and limitations, not as exact or clinical measurements.
- Selected photos and body inputs are sent securely for one-time analysis only when the user requests an estimate.
- When the user chooses to save an entry, LeanCheck stores the record and photos locally in app-private storage on the device.
- The app can optionally use the camera for capture, with a photo library fallback.
- The backend keeps the API key off the device, does not retain photos or analysis results, and only stores minimal App Attest metadata plus short-lived verification challenges for abuse prevention.
- Users can delete individual entries or all local data from Settings.
