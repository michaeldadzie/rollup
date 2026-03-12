# Rollup

Rollup is a SwiftUI iPhone app for turning transaction messages into simple spending totals for today, this week, and this month.

It is currently built around Ghanaian transaction alerts and local-first storage:

- Parse transaction SMS-style messages into structured records
- View daily, weekly, and monthly totals
- Import messages manually as pasted text
- Use App Intents / Shortcuts to ingest messages
- Show a compact home screen widget
- Lock the app with Face ID

## Status

This repository is now set up to be shareable as open source, but it is still an early-stage app rather than a polished SDK or template.

- The core iPhone app is the main supported surface
- Widget and Shortcut ingestion work best after you configure your own Apple capabilities
- CloudKit is disabled by default
- PDF and screenshot import entry points exist in the UI but are not wired through end-to-end yet
- There is not a formal automated test suite in the repo yet

## Tech Stack

- SwiftUI
- SwiftData
- App Intents
- WidgetKit
- Xcode project (no package manager dependencies)

## Getting Started

### Requirements

- A recent Xcode version with SwiftData/App Intents support
- iOS Simulator or an iPhone
- An Apple Developer team if you want working App Groups, widgets, or CloudKit on device

### Build

1. Open [`rollup.xcodeproj`](rollup.xcodeproj).
2. Select the `rollup` scheme.
3. For simulator-only exploration, you can build with the default repo settings.
4. For device builds, choose your own signing team in Xcode.

### Capability Configuration

The repo now uses configurable build settings instead of hardcoded personal IDs.

Default values:

- App bundle ID: `com.example.rollup`
- Widget bundle ID: `com.example.rollup.widgets`
- App Group: `group.com.example.rollup`
- CloudKit container: `iCloud.com.example.rollup`
- Shortcut install URL: placeholder
- CloudKit enabled: `NO`

To make widgets and shortcut ingestion share data correctly on your machine:

1. Open the project build settings.
2. Override `ROLLUP_APP_BUNDLE_IDENTIFIER` with a bundle ID you own.
3. Override `ROLLUP_APP_GROUP_IDENTIFIER` with an App Group you created in your Apple Developer account.
4. If you use CloudKit, set `ROLLUP_CLOUDKIT_CONTAINER_IDENTIFIER` and switch `ROLLUP_ENABLE_CLOUDKIT` to `YES`.
5. If you publish your own Shortcut, replace `ROLLUP_SHORTCUT_INSTALL_URL`.

Without a valid App Group, the app falls back to local app storage so the main app can still run, but the widget and shared ingestion flow will not behave like a production setup.

## Supported Message Sources

The parser currently contains heuristics for messages resembling:

- MTN MoMo
- Telecel Cash
- Standard Chartered / Instant Pay style alerts

The parsing logic is intentionally simple and rule-based today. Contributions that expand coverage with representative samples are welcome.

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md) for setup notes and contribution guidelines.

## Security

See [`SECURITY.md`](SECURITY.md) for responsible disclosure guidance.

## License

This project is available under the MIT License. See [`LICENSE`](LICENSE).
