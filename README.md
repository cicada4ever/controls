# Controls (iOS 18+)

Native SwiftUI + WidgetKit + App Intents + SwiftData app for creating configurable Apple-native Control Center controls.

## Product behavior

- One primary controls screen; settings and create actions live in the navigation toolbar.
- A short introduction appears on first launch and again when the app's marketing version changes.
- Saved controls can be run in the app and configured in Apple's Control Gallery.
- Native Control Center buttons and toggles execute the app's own supported App Intents.

## Important Shortcuts platform limitation

Apple does not expose a public API that lets an ordinary iOS app enumerate a person's arbitrary shortcuts or invoke them directly from its own UI. Apple's RunSystemShortcutIntent is explicitly limited to buttons in widgets and does not work as an in-app runner or as the execution mechanism for Control Center controls. Therefore this project cannot truthfully promise to run arbitrary Shortcuts-library workflows silently or expose their live internal step status.

The current action engine is app-owned; it is not a bridge to the Shortcuts app. Do not present it as such. A future integration can expose Controls' own App Intents as actions that people can add to their shortcuts, but that is the reverse direction.

## Project

- Open ControlCenterBuilder.xcodeproj in Xcode 16+ (or regenerate with XcodeGen from project.yml).
- iOS deployment target: 18.0; Swift 6 language mode.
- App and ControlsExtension share SwiftData through the configured App Group.
- No build, test, or workflow was run as part of the latest UI changes.
