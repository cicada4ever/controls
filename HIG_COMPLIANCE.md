# Interface and HIG Review

Date: 2026-12-30

## Product scope

Controls is a single-screen iOS app for configuring and managing Control Center controls. The app does not add Home Screen widgets, Settings tabs, or a separate Actions tab.

## Interface decisions

| Area | Native implementation | Design decision | Verification |
|---|---|---|---|
| Main screen | SwiftUI NavigationStack, List, Section, searchable, Menu | One searchable list for Shortcut Profiles and Action Sequences. Native list separators and system typography; no cards or custom backgrounds. | Source reviewed; not rendered in Simulator. |
| Main actions | SwiftUI toolbar buttons, system menus, native sheets, confirmation dialog | Help on the leading side; create and presets in one trailing plus menu. Edit screens remain task-specific sheets. | Source reviewed; no accessibility audit. |
| Shortcut profiles | SwiftUI List rows + App Intents | Show the profile name and current state, with run/stop, edit and secondary actions. | Source reviewed; automation not run on device. |
| Action sequences | SwiftUI List rows + WidgetKit Control Widgets | Retain custom action sequences and timer presets without another destination. | Source reviewed; not built. |
| Control Center | ControlWidgetButton, ControlWidgetToggle, AppIntentControlConfiguration, AppIntentControlValueProvider | Configurable system controls execute App Intents, load shared state, and refresh via ControlCenter APIs. | API/source reviewed; not device verified. |
| Content styling | SF Symbols, system typography, default list backgrounds and separators | No faux-glass cards, gradients, or custom material stack. Native toolbars adopt the system Liquid Glass appearance. | Static review only. |

## Liquid Glass

Apple's HIG describes Liquid Glass as the functional layer for navigation and controls, and says not to apply it to the content layer. This screen therefore relies on the native navigation toolbar for system Liquid Glass and keeps list content simple. The symbol picker intentionally uses native GlassEffectContainer and glassEffect for its selectable symbol tiles. These are localized interactive controls, not a glass treatment applied to the content list.

## Shortcut execution boundary

Apple documents RunSystemShortcutIntent as effective only when triggered by a button placed in a widget. Since this app is Control Center-only, that API and its Home Screen widget have been removed. There is no public app API to enumerate or directly run arbitrary personal shortcuts from a Control Center control. Shortcut Profiles use a notification-triggered personal automation and a Controls App Intent callback to update live state.

## Control Center-only scope

The extension bundle registers only Control Center controls. The Home Screen Shortcut Launcher widget has been removed from the bundle, source tree, Xcode project, and App Intent configuration.

## Verification status

- Reviewed SwiftUI and WidgetKit source against Apple's developer documentation and HIG.
- Checked Xcode project references for deleted Home Screen widget and removed screens.
- No Xcode build, unit tests, Simulator, device, accessibility, or live Shortcuts automation test was run.
