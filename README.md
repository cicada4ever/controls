# Controls

A focused iOS app for creating and managing Control Center controls that run Apple Shortcuts automations or small action sequences such as timers.

## One screen

The app has a single controls list. The top-right plus menu creates a Shortcut Profile, an Action Sequence, or a quick preset. Search, edit, duplicate, delete, run, and setup help live alongside the saved controls. There are no Settings or Actions tabs and no Home Screen widgets.

## Apple Shortcuts in Control Center

Apple doesn't expose a public API for an app or Control Center control to enumerate a person's Shortcuts library or directly run an arbitrary personal shortcut. The app uses the supported Control Center path:

1. Create a Shortcut Profile in Controls.
2. In Shortcuts, create a personal automation that runs when Controls delivers a notification. Filter the notification body by that profile's token.
3. Choose the personal shortcut to run in that automation.
4. At the end of the automation, use Controls' Set Shortcut Control State App Shortcut to report completion or failure.
5. Add Shortcut Button or Shortcut Toggle from Controls to Control Center and select the profile.

The Control Center App Intent posts the profile's token notification without opening Controls. The person's automation runs their shortcut and can report its state back through Controls' App Intents. This is an automation bridge, not direct execution of an arbitrary shortcut by the app.

## Action sequences and presets

Action Sequences are Controls-owned App Intents that run from Control Center. The built-in actions include timers, media playback commands, notifications, network requests, text/file handling, and utilities. Quick presets include a 25-minute Focus Timer, a 5-minute Break Timer, Stop Timer, and Play/Pause Media.

Timers are app-owned countdowns with local notifications; they do not manipulate the private timers in Apple's Clock app. Timer notifications need notification permission.

## Native platform implementation

- App UI: SwiftUI NavigationStack, List, searchable, native sheets, menus, and system toolbar materials.
- Control Center: WidgetKit ControlWidgetButton and ControlWidgetToggle, configured through App Intents and live value providers.
- Data: SwiftData for action sequences; App Group storage for shortcut profile state shared with the Control Center extension.
- No Home Screen widget target or custom-drawn glass surfaces.
- Deployment target: iOS 27.0; Swift 6 strict concurrency.

Liquid Glass is kept on the system-managed functional layer (such as the navigation toolbar). Content remains a straightforward native list rather than applying glass to every row or card, in line with Apple's HIG.

## Verification

Source and project-file checks were performed for this change. Xcode builds, tests, Simulator checks, VoiceOver checks, and real device automation testing were not run.
