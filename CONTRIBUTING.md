# Contributing to Rollup

Thanks for helping improve Rollup.

## Before You Start

- Keep changes focused and easy to review
- Prefer small PRs over broad rewrites
- If you change parsing behavior, include realistic sample messages and explain the expected outcome
- If you change product behavior, add or update documentation in [`README.md`](README.md)

## Local Setup

1. Open [`rollup.xcodeproj`](rollup.xcodeproj) in Xcode.
2. Select your signing team for device builds.
3. Override these build settings with values you control if you need shared capabilities:
4. `ROLLUP_APP_BUNDLE_IDENTIFIER`
5. `ROLLUP_APP_GROUP_IDENTIFIER`
6. `ROLLUP_CLOUDKIT_CONTAINER_IDENTIFIER`
7. `ROLLUP_ENABLE_CLOUDKIT`
8. `ROLLUP_SHORTCUT_INSTALL_URL`

If you do not configure an App Group, the app will still run using local fallback storage, but widget and shared Shortcuts flows will not mirror a real signed deployment.

## Areas Where Contributions Help Most

- Parser accuracy across more banks, wallets, and SMS formats
- Automated tests for parsing and persistence behavior
- UX polish around onboarding and import workflows
- Completing PDF / screenshot import flows
- Accessibility, localization, and documentation

## Pull Requests

- Describe the user-visible change clearly
- Mention any manual verification you performed
- Call out any Apple capability requirements for testing
- Avoid checking in personal team IDs, owned bundle identifiers, secrets, or provisioning artifacts

## Coding Notes

- The app is local-first and currently stores transactions with SwiftData
- The widget and App Intent flows rely on shared configuration values
- Parser behavior is rule-based, so regressions usually show up as missed or incorrect matches rather than crashes
