# LeanCheck iOS

This folder contains the SwiftUI app scaffold plus an `XcodeGen` spec.

## Active source tree

The active app target now builds from `ios/LeanCheck/App`, `Domain`, `Features`, `Infrastructure`, and `Shared` via `project.yml`.

## Generate on macOS

1. Install Xcode 16 or newer.
2. Install XcodeGen with Homebrew.
3. Run `xcodegen generate` from this folder.
4. Open the generated project in Xcode.
5. Set signing and replace `APIBaseURL` as needed for your backend environment.

## v1 architecture

- SwiftUI + SwiftData
- Local photo files in Application Support
- No CloudKit or account sync
- Thin JSON API client to the secure backend service
- Conservative privacy strings and deletion paths
