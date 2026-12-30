# Controls (iOS 27+)

Native SwiftUI + WidgetKit + App Intents + SwiftData app for creating configurable Apple-native Control Center controls, with a genuine Liquid Glass redesign built only from official Apple frameworks, SF Symbols, system colors, and system materials.

## Product behavior

- Four root destinations: **Controls**, **Shortcuts**, **Actions**, and **Settings**, using SwiftUI's iOS 27 tab API with a minimizing Liquid Glass tab bar and sidebar-adaptable layout on iPad.
- The primary interactive layer uses Apple's real Liquid Glass APIs — `Glass`, `glassEffect(_:in:)`, `GlassEffectContainer`, `glassEffectID`, and the system `.glass` / `.glassProminent` button styles. Content cards use system materials; no custom blur, vibrancy, third-party package, or copied asset is used.
- Saved custom buttons and toggles can be run in the app and added to Control Center. They execute Controls-owned App Intents with `openAppWhenRun = false`.
- A short introduction appears on first launch and again when the app marketing version or build number changes.

## Running Apple Shortcuts from Control Center

Apple documents `RunSystemShortcutIntent` for **widget buttons**. It does not provide an app-controlled way to enumerate a person's Shortcuts library or invoke an arbitrary shortcut from a Control Center control. Controls therefore implements both official paths that Apple exposes:

### 1. Control Center Shortcut Button / Shortcut Toggle profiles

Each profile has a stable trigger token stored in the shared App Group container. Tapping the Control Center control runs a Controls App Intent with `openAppWhenRun = false`; the intent marks the profile as running, posts a local notification containing the token, and reloads the controls.

The person pairs the profile with their own Shortcuts personal automation:

1. Create the shortcut they want to run.
2. In **Shortcuts → Automations**, create a personal automation for **When I receive a notification from Controls**.
3. Set the notification **Body Contains** filter to the profile token shown in Controls.
4. Run their shortcut.
5. At the end of the shortcut, add Controls' **Set Shortcut Control State** action to report Completed, Needs Attention, Running, Ready, or a custom state with optional title/detail text.

The callback updates the shared profile state and reloads the Control Center templates, so the tile's symbol, tint, status text, Action Button hint, and toggle state change live — without opening Controls or Shortcuts for the App Intent callback itself.

### 2. Home Screen Shortcut Launcher widget

The iOS 27 `ShortcutLauncherWidget` lets a person choose an Apple Shortcut during widget configuration. Its button uses `RunSystemShortcutIntent(shortcut:)`, which Apple documents specifically for widget buttons, so the chosen shortcut runs directly from the widget. The same widget can also display a live Controls shortcut profile and trigger it through the bridge above.

`SystemShortcut` remains opaque: Controls never reads a shortcut's internal actions, parameters, or implementation details.

## Dynamic state and size

- **State:** Ready, Running, Completed, Needs Attention, and Custom. Each state drives the active symbol, tint, compact/expanded value text, momentary status, action hint, privacy redaction, and toggle on/off presentation. Running profiles automatically recover to Needs Attention after 15 minutes if no Shortcuts callback arrives.
- **Size:** Control Center renders each control template at the tile sizes the person chooses in Apple's Control Gallery (small, medium, large). A profile's information-density setting (Automatic, Compact, Regular, Detailed) selects how much text stays legible at each size; the app's live preview uses real Liquid Glass to show the same presentations.

## Project

- Open `ControlCenterBuilder.xcodeproj` in Xcode 27, or regenerate it with XcodeGen from `project.yml`.
- iOS deployment target: 27.0; Swift 6 language mode with strict concurrency; iPhone and iPad (`TARGETED_DEVICE_FAMILY = 1,2`).
- The app and `ControlsExtension` share SwiftData and the Shortcuts bridge state through the configured App Group.
- Only official Apple developer assets and resources are used: SwiftUI/WidgetKit/App Intents system components, SF Symbols, system colors, and Apple system materials.
- Build, test, and workflow execution were intentionally skipped for this revision, per the project instruction not to run builds.
